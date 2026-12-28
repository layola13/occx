(* Remote-control transport semantics, executable wiring.
   Upstream: app-server-transport/src/transport/remote_control/
   {protocol,segment,server_api,enroll,desired_state,websocket,
   host_device}.rs. The appserver track holds processor-side
   decisions; this module is the provider transport: target URL
   normalization, client/server envelope codec, message
   segmentation/reassembly, enroll/refresh/pair/pair-status
   POSTs with upstream error mapping and retry deferral, and
   the websocket reconnect policy.
   Reuse: Codex_transport sqrequest subprocess sends the POSTs
   (ococ engine, no opencode semantics); Codex_retry parses
   HTTP-dates. No ococ remote-control equivalent exists. *)

module J = Codex_json
module U = Codex_encoding_utilities
module T = Codex_transport

(* ---------- base64 STANDARD (segment chunks, x-codex-name) -- *)

let b64_alphabet =
  "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/"

let base64_encode data =
  let buf = Buffer.create ((String.length data + 2) / 3 * 4) in
  let len = String.length data in
  let rec go i =
    if i < len then begin
      let a = Char.code data.[i] in
      let b = if i + 1 < len then Char.code data.[i + 1] else 0 in
      let c = if i + 2 < len then Char.code data.[i + 2] else 0 in
      Buffer.add_char buf b64_alphabet.[a lsr 2];
      Buffer.add_char buf b64_alphabet.[((a land 3) lsl 4) lor (b lsr 4)];
      Buffer.add_char buf
        (if i + 1 < len then
           b64_alphabet.[((b land 15) lsl 2) lor (c lsr 6)]
         else '=');
      Buffer.add_char buf
        (if i + 2 < len then b64_alphabet.[c land 63] else '=');
      go (i + 3)
    end
  in
  go 0;
  Buffer.contents buf

let base64_decode data =
  let value = function
    | 'A' .. 'Z' as c -> Char.code c - Char.code 'A'
    | 'a' .. 'z' as c -> Char.code c - Char.code 'a' + 26
    | '0' .. '9' as c -> Char.code c - Char.code '0' + 52
    | '+' -> 62
    | '/' -> 63
    | _ -> -1
  in
  let len = String.length data in
  if len mod 4 <> 0 then None
  else
    let buf = Buffer.create (len / 4 * 3) in
    let rec go i =
      if i >= len then Some (Buffer.contents buf)
      else
        let last = i + 4 = len in
        let pad =
          if last && data.[i + 3] = '=' then
            if data.[i + 2] = '=' then 2 else 1
          else 0
        in
        let vals =
          List.map
            (fun j -> if j >= 4 - pad then 0 else value data.[i + j])
            [ 0; 1; 2; 3 ]
        in
        if List.exists (fun v -> v < 0) vals then None
        else begin
          match vals with
          | [ a; b; c; d ] ->
              Buffer.add_char buf
                (Char.chr ((a lsl 2) lor (b lsr 4)));
              if pad < 2 then
                Buffer.add_char buf
                  (Char.chr (((b land 15) lsl 4) lor (c lsr 2)));
              if pad < 1 then
                Buffer.add_char buf
                  (Char.chr (((c land 3) lsl 6) lor d));
              go (i + 4)
          | _ -> None
        end
    in
    go 0

(* ---------- protocol.rs: target normalization ---------- *)

type target = {
  websocket_url : string;
  enroll_url : string;
  refresh_url : string;
  pair_url : string;
  pair_status_url : string;
}

type io_kind =
  | Invalid_input
  | Permission_denied
  | Not_found
  | Timed_out
  | Would_block
  | Interrupted
  | Invalid_data
  | Other_kind

type rc_error = {
  kind : io_kind;
  message : string;
  status : int option;
  retry_at : float option;
}

let rc_error kind message = { kind; message; status = None; retry_at = None }

let is_allowed_chatgpt_host host =
  host = "chatgpt.com" || host = "chatgpt-staging.com"
  || U.ends_with ~suffix:".chatgpt.com" host
  || U.ends_with ~suffix:".chatgpt-staging.com" host

let is_localhost host =
  host = "localhost" || host = "127.0.0.1" || host = "::1"
  || (String.length host > 4 && String.sub host 0 4 = "127.")

(* normalize_remote_control_url: base path forced to end in '/',
   then wham/remote/control/server{,/enroll,/refresh,/pair,
   /pair/status} joined under it; websocket scheme follows
   https->wss, http->ws. Only HTTPS chatgpt(-staging) hosts or
   HTTP/HTTPS localhost are accepted. *)
let normalize_remote_control_url url =
  let scheme_error =
    Error
      (rc_error Invalid_input
         (Printf.sprintf
            "invalid remote control URL `%s`; expected HTTPS URL for \
             chatgpt.com or chatgpt-staging.com, or HTTP/HTTPS URL for \
             localhost"
            url))
  in
  let parse_error detail =
    Error
      (rc_error Invalid_input
         (Printf.sprintf "invalid remote control URL `%s`: %s" url detail))
  in
  match String.index_opt url ':' with
  | None -> parse_error "relative URL without a base"
  | Some colon -> (
      let scheme = String.sub url 0 colon in
      let rest =
        String.sub url (colon + 1) (String.length url - colon - 1)
      in
      if not (U.starts_with ~prefix:"//" rest) then
        parse_error "missing host"
      else
        let rest = String.sub rest 2 (String.length rest - 2) in
        let authority, path =
          match String.index_opt rest '/' with
          | Some i ->
              ( String.sub rest 0 i,
                String.sub rest i (String.length rest - i) )
          | None -> (rest, "/")
        in
        (* strip userinfo and port for the host check *)
        let hostport =
          match String.rindex_opt authority '@' with
          | Some at ->
              String.sub authority (at + 1)
                (String.length authority - at - 1)
          | None -> authority
        in
        let host =
          if String.length hostport > 0 && hostport.[0] = '[' then
            match String.index_opt hostport ']' with
            | Some i -> String.sub hostport 1 (i - 1)
            | None -> hostport
          else
            match String.rindex_opt hostport ':' with
            | Some i -> String.sub hostport 0 i
            | None -> hostport
        in
        let allowed =
          match scheme with
          | "https" -> is_localhost host || is_allowed_chatgpt_host host
          | "http" -> is_localhost host
          | _ -> false
        in
        if not allowed then scheme_error
        else
          let path =
            if U.ends_with ~suffix:"/" path then path else path ^ "/"
          in
          let base = Printf.sprintf "%s://%s%s" scheme authority path in
          let join suffix = base ^ suffix in
          Ok
            {
              websocket_url =
                Printf.sprintf "%s://%s%swham/remote/control/server"
                  (if scheme = "https" then "wss" else "ws")
                  authority path;
              enroll_url = join "wham/remote/control/server/enroll";
              refresh_url = join "wham/remote/control/server/refresh";
              pair_url = join "wham/remote/control/server/pair";
              pair_status_url =
                join "wham/remote/control/server/pair/status";
            })

(* ---------- protocol.rs: envelopes ---------- *)

type client_event =
  | Client_message of J.t
  | Client_message_chunk of {
      segment_id : int;
      segment_count : int;
      message_size_bytes : int;
      message_chunk_base64 : string;
    }
  | Client_ack of { segment_id : int option }
  | Client_ping
  | Client_closed

type client_envelope = {
  event : client_event;
  client_id : string;
  stream_id : string option;
  seq_id : int64 option;
  cursor : string option;
}

let client_envelope_to_json env =
  let event_fields =
    match env.event with
    | Client_message message ->
        [ ("type", J.str "client_message"); ("message", message) ]
    | Client_message_chunk c ->
        [
          ("type", J.str "client_message_chunk");
          ("segment_id", J.int c.segment_id);
          ("segment_count", J.int c.segment_count);
          ("message_size_bytes", J.int c.message_size_bytes);
          ("message_chunk_base64", J.str c.message_chunk_base64);
        ]
    | Client_ack { segment_id } ->
        [ ("type", J.str "ack") ]
        @ (match segment_id with
           | Some id -> [ ("segment_id", J.int id) ]
           | None -> [])
    | Client_ping -> [ ("type", J.str "ping") ]
    | Client_closed -> [ ("type", J.str "client_closed") ]
  in
  J.obj
    (event_fields
    @ [ ("client_id", J.str env.client_id) ]
    @ (match env.stream_id with
       | Some id -> [ ("stream_id", J.str id) ]
       | None -> [])
    @ (match env.seq_id with
       | Some id -> [ ("seq_id", J.int64 id) ]
       | None -> [])
    @ (match env.cursor with
       | Some cursor -> [ ("cursor", J.str cursor) ]
       | None -> []))

(* Serde derive strictness for the remote-control wire shapes
   (protocol.rs): a non-object payload fails; a duplicated known
   field fails instead of resolving last-wins (J.get is
   last-wins, so a duplicated client_id / seq_id / pairing_code /
   claimed must never pick the later value); a required field of
   the wrong type fails; an Option field may be absent or null
   but a present wrong-typed value fails instead of being masked
   as absent.  Unknown fields, duplicated or not, and fields
   belonging to another envelope variant are ignored, as serde
   ignores them.  usize/u64 fields read through Value::as_u64
   (-0 is zero; negatives, fractions, exponents and above-u64
   spellings fail) and saturate above the OCaml int/int64 range
   instead of wrapping. *)
let wire_fields = function J.Obj fields -> Some fields | _ -> None

let wire_values name fields =
  List.filter_map (fun (k, v) -> if k = name then Some v else None) fields

let wire_required_string fields name =
  match wire_values name fields with [ J.Str s ] -> Some s | _ -> None

let wire_optional_string fields name =
  match wire_values name fields with
  | [] | [ J.Null ] -> Some None
  | [ J.Str s ] -> Some (Some s)
  | _ -> None

let wire_required_bool fields name =
  match wire_values name fields with [ J.Bool b ] -> Some b | _ -> None

let wire_saturate_u64 value =
  if Int64.unsigned_compare value Int64.max_int > 0 then Int64.max_int
  else value

let wire_usize value =
  Option.map
    (fun n ->
      if Int64.unsigned_compare n (Int64.of_int max_int) > 0 then max_int
      else Int64.to_int n)
    (J.as_u64 value)

let wire_required_usize fields name =
  match wire_values name fields with [ value ] -> wire_usize value | _ -> None

let wire_optional_usize fields name =
  match wire_values name fields with
  | [] | [ J.Null ] -> Some None
  | [ value ] -> Option.map (fun n -> Some n) (wire_usize value)
  | _ -> None

let wire_optional_u64 fields name =
  match wire_values name fields with
  | [] | [ J.Null ] -> Some None
  | [ value ] ->
      Option.map (fun n -> Some (wire_saturate_u64 n)) (J.as_u64 value)
  | _ -> None

(* ClientEnvelope: #[serde(flatten)] internally-tagged ClientEvent
   plus client_id (required), stream_id / seq_id / cursor
   (Option).  The message payload itself is carried as JSON; its
   inner JSONRPCMessage validity is the app-server partition's
   decode, registered in COVERAGE.md. *)
let client_envelope_of_json json =
  match wire_fields json with
  | None -> None
  | Some fields -> (
      match
        ( wire_required_string fields "type",
          wire_required_string fields "client_id",
          wire_optional_string fields "stream_id",
          wire_optional_u64 fields "seq_id",
          wire_optional_string fields "cursor" )
      with
      | Some ty, Some client_id, Some stream_id, Some seq_id, Some cursor ->
          let event =
            match ty with
            | "client_message" -> (
                match wire_values "message" fields with
                | [ message ] -> Some (Client_message message)
                | _ -> None)
            | "client_message_chunk" -> (
                match
                  ( wire_required_usize fields "segment_id",
                    wire_required_usize fields "segment_count",
                    wire_required_usize fields "message_size_bytes",
                    wire_required_string fields "message_chunk_base64" )
                with
                | Some segment_id, Some segment_count, Some message_size_bytes,
                  Some message_chunk_base64 ->
                    Some
                      (Client_message_chunk
                         {
                           segment_id;
                           segment_count;
                           message_size_bytes;
                           message_chunk_base64;
                         })
                | _ -> None)
            | "ack" ->
                Option.map
                  (fun segment_id -> Client_ack { segment_id })
                  (wire_optional_usize fields "segment_id")
            | "ping" -> Some Client_ping
            | "client_closed" -> Some Client_closed
            | _ -> None
          in
          Option.map
            (fun event -> { event; client_id; stream_id; seq_id; cursor })
            event
      | _ -> None)

type pong_status = Pong_active | Pong_unknown

type server_event =
  | Server_message of J.t
  | Server_message_chunk of {
      segment_id : int;
      segment_count : int;
      message_size_bytes : int;
      message_chunk_base64 : string;
    }
  | Server_ack
  | Server_pong of pong_status

type server_envelope = {
  s_event : server_event;
  s_client_id : string;
  s_stream_id : string;
  s_seq_id : int64;
}

let server_envelope_to_json env =
  let event_fields =
    match env.s_event with
    | Server_message message ->
        [ ("type", J.str "server_message"); ("message", message) ]
    | Server_message_chunk c ->
        [
          ("type", J.str "server_message_chunk");
          ("segment_id", J.int c.segment_id);
          ("segment_count", J.int c.segment_count);
          ("message_size_bytes", J.int c.message_size_bytes);
          ("message_chunk_base64", J.str c.message_chunk_base64);
        ]
    | Server_ack -> [ ("type", J.str "ack") ]
    | Server_pong status ->
        [
          ("type", J.str "pong");
          ( "status",
            J.str (match status with Pong_active -> "active" | Pong_unknown -> "unknown") );
        ]
  in
  J.obj
    (event_fields
    @ [
        ("client_id", J.str env.s_client_id);
        ("stream_id", J.str env.s_stream_id);
        ("seq_id", J.int64 env.s_seq_id);
      ])

let server_event_segment_id = function
  | Server_message_chunk c -> Some c.segment_id
  | Server_message _ | Server_ack | Server_pong _ -> None

(* ---------- segment.rs ---------- *)

let segment_target_bytes = 100 * 1024
let segment_max_bytes = 150 * 1024
let reassembled_max_bytes = 100 * 1024 * 1024
let segment_count_max = 1024
let segment_assembly_max_count = 128

type segment_assembly = {
  a_stream_id : string;
  a_seq_id : int64;
  a_segment_count : int;
  a_message_size_bytes : int;
  mutable a_raw : string;
  mutable a_next_segment_id : int;
  mutable a_last_chunk_seen_at : float;
}

type reassembler = {
  assemblies : (string, segment_assembly) Hashtbl.t;
}

let reassembler_create () = { assemblies = Hashtbl.create 16 }

type segment_observation =
  | Forward of client_envelope
  | Pending
  | Dropped

let reassembler_remove r client_id stream_id =
  match Hashtbl.find_opt r.assemblies client_id with
  | Some assembly when assembly.a_stream_id = stream_id ->
      Hashtbl.remove r.assemblies client_id
  | _ -> ()

let reassembler_invalidate_stream r ~client_id ~stream_id =
  reassembler_remove r client_id stream_id

let reassembler_invalidate_client r ~client_id =
  Hashtbl.remove r.assemblies client_id

let reassembler_should_ignore r ~client_id ~stream_id ~seq_id ~segment_id =
  match Hashtbl.find_opt r.assemblies client_id with
  | Some assembly ->
      assembly.a_stream_id = stream_id
      && (seq_id < assembly.a_seq_id
          || (seq_id = assembly.a_seq_id
              && segment_id < assembly.a_next_segment_id))
  | None -> false

let reassembler_evict_if_full r =
  while Hashtbl.length r.assemblies >= segment_assembly_max_count do
    let oldest =
      Hashtbl.fold
        (fun client_id assembly acc ->
          match acc with
          | None -> Some (client_id, assembly.a_last_chunk_seen_at)
          | Some (_, t) when assembly.a_last_chunk_seen_at < t ->
              Some (client_id, assembly.a_last_chunk_seen_at)
          | some -> some)
        r.assemblies None
    in
    match oldest with
    | Some (client_id, _) -> Hashtbl.remove r.assemblies client_id
    | None -> ()
  done

(* ClientSegmentReassembler::observe. *)
let reassembler_observe ~now r env =
  match env.event with
  | Client_message_chunk
      { segment_id; segment_count; message_size_bytes; message_chunk_base64 }
    -> (
      match (env.seq_id, env.stream_id) with
      | None, _ -> Dropped
      | _, None -> Dropped
      | Some seq_id, Some stream_id ->
          if
            reassembler_should_ignore r ~client_id:env.client_id ~stream_id
              ~seq_id ~segment_id
          then Dropped
          else if
            segment_count = 0 || segment_count > segment_count_max
            || segment_id >= segment_count || message_size_bytes = 0
            || message_size_bytes > reassembled_max_bytes
            || message_chunk_base64 = ""
          then begin
            reassembler_remove r env.client_id stream_id;
            Dropped
          end
          else begin
            let fresh () =
              {
                a_stream_id = stream_id;
                a_seq_id = seq_id;
                a_segment_count = segment_count;
                a_message_size_bytes = message_size_bytes;
                a_raw = "";
                a_next_segment_id = 0;
                a_last_chunk_seen_at = now;
              }
            in
            (match Hashtbl.find_opt r.assemblies env.client_id with
             | Some assembly when assembly.a_stream_id <> stream_id ->
                 Hashtbl.replace r.assemblies env.client_id (fresh ())
             | Some _ -> ()
             | None ->
                 reassembler_evict_if_full r;
                 Hashtbl.add r.assemblies env.client_id (fresh ()));
            match Hashtbl.find_opt r.assemblies env.client_id with
            | None -> Dropped
            | Some assembly ->
                if seq_id < assembly.a_seq_id then Dropped
                else if
                  assembly.a_seq_id <> seq_id
                  || assembly.a_segment_count <> segment_count
                  || assembly.a_message_size_bytes <> message_size_bytes
                then begin
                  reassembler_remove r env.client_id stream_id;
                  Dropped
                end
                else if segment_id < assembly.a_next_segment_id then Pending
                else if segment_id <> assembly.a_next_segment_id then begin
                  reassembler_remove r env.client_id stream_id;
                  Dropped
                end
                else begin
                  assembly.a_last_chunk_seen_at <- now;
                  match base64_decode message_chunk_base64 with
                  | None ->
                      reassembler_remove r env.client_id stream_id;
                      Dropped
                  | Some chunk ->
                      if
                        String.length assembly.a_raw + String.length chunk
                        > message_size_bytes
                      then begin
                        reassembler_remove r env.client_id stream_id;
                        Dropped
                      end
                      else begin
                        assembly.a_raw <- assembly.a_raw ^ chunk;
                        assembly.a_next_segment_id <-
                          assembly.a_next_segment_id + 1;
                        if assembly.a_next_segment_id < segment_count then
                          Pending
                        else if
                          String.length assembly.a_raw <> message_size_bytes
                        then begin
                          reassembler_remove r env.client_id stream_id;
                          Dropped
                        end
                        else
                          match J.of_string assembly.a_raw with
                          | Ok message ->
                              reassembler_remove r env.client_id stream_id;
                              Forward
                                { env with event = Client_message message }
                          | Error _ ->
                              reassembler_remove r env.client_id stream_id;
                              Dropped
                      end
                end
          end)
  | _ -> Forward env

(* split_server_envelope_for_transport: non-message events and
   envelopes within the segment cap pass through; larger server
   messages split into base64 chunks sized to fit the cap,
   growing the segment count until every chunk fits. Messages
   over the reassembled cap, or that cannot fit even at the
   minimal chunking, are dropped (empty list). *)
let split_server_envelope env =
  match env.s_event with
  | Server_message message ->
      let envelope_size =
        String.length (J.to_string (server_envelope_to_json env))
      in
      if envelope_size <= segment_max_bytes then Ok [ env ]
      else
        let raw = J.to_string message in
        let message_size_bytes = String.length raw in
        if message_size_bytes > reassembled_max_bytes then Ok []
        else
          let build segment_id segment_count chunk =
            {
              env with
              s_event =
                Server_message_chunk
                  {
                    segment_id;
                    segment_count;
                    message_size_bytes;
                    message_chunk_base64 = base64_encode chunk;
                  };
            }
          in
          let chunk_len segment_id segment_count chunk =
            String.length
              (J.to_string
                 (server_envelope_to_json
                    (build segment_id segment_count chunk)))
          in
          let minimal_segment_count =
            min (max 1 message_size_bytes) segment_count_max
          in
          if
            chunk_len 0 minimal_segment_count
              (String.sub raw 0 (min 1 message_size_bytes))
            > segment_max_bytes
          then Ok []
          else
            let div_ceil a b = (a + b - 1) / b in
            let rec loop segment_count =
              let chunk_size =
                max 1 (div_ceil message_size_bytes segment_count)
              in
              let segment_count = div_ceil message_size_bytes chunk_size in
              if segment_count > segment_count_max then
                Error
                  (rc_error Invalid_data
                     "remote-control segment count exceeds maximum")
              else
                let chunks =
                  let rec collect off id acc =
                    if off >= message_size_bytes then List.rev acc
                    else
                      let len = min chunk_size (message_size_bytes - off) in
                      collect (off + len) (id + 1)
                        ((id, String.sub raw off len) :: acc)
                  in
                  collect 0 0 []
                in
                if
                  List.for_all
                    (fun (id, chunk) ->
                      chunk_len id segment_count chunk <= segment_max_bytes)
                    chunks
                then
                  Ok
                    (List.map
                       (fun (id, chunk) -> build id segment_count chunk)
                       chunks)
                else if chunk_size = 1 then Ok []
                else
                  let next_segment_count = segment_count + 1 in
                  let next_chunk_size =
                    max 1 (div_ceil message_size_bytes next_segment_count)
                  in
                  loop
                    (if next_chunk_size = chunk_size then message_size_bytes
                     else next_segment_count)
            in
            loop (max 2 (div_ceil message_size_bytes segment_target_bytes))
  | _ -> Ok [ env ]

(* ---------- enroll.rs: preview + refresh requirement ---------- *)

let pairing_timeout_secs = 30.0
let enroll_timeout_secs = 30.0
let response_body_max_bytes = 4096
let server_token_refresh_skew_secs = 5 * 60
let installation_id_header = "x-codex-installation-id"
let retry_after_jitter_max_millis = 30_000
let server_token_refresh_backoff_min_secs = 24
let server_token_refresh_backoff_max_secs = 36

let preview_response_body body =
  let trimmed = U.trim (U.utf8_lossy body) in
  if trimmed = "" then "<empty>"
  else
    let redacted =
      match J.of_string trimmed with
      | Ok (J.Obj fields) ->
          J.to_string
            (J.obj
               (List.map
                  (fun (k, v) ->
                    if
                      List.mem k
                        [
                          "remote_control_token";
                          "pairing_code";
                          "manual_pairing_code";
                        ]
                    then (k, J.str "<redacted>")
                    else (k, v))
                  fields))
      | _ -> trimmed
    in
    if String.length redacted <= response_body_max_bytes then redacted
    else
      let cut = ref response_body_max_bytes in
      while
        !cut > 0
        && Char.code redacted.[!cut] land 0xc0 = 0x80
      do
        decr cut
      done;
      String.sub redacted 0 !cut ^ "..."

type enrollment = {
  target : target;
  account_id : string;
  environment_id : string;
  server_id : string;
  server_name : string;
  mutable remote_control_token : string option;
  mutable expires_at : float option;
  mutable next_refresh_at : float option;
}

type refresh_requirement = Required | Proactive | Not_needed

(* server_token_refresh_requirement_at: missing token or expiry
   is Required; expired is Required; inside the 5-minute skew
   is Proactive unless a deferred next_refresh_at is still in
   the future. *)
let server_token_refresh_requirement_at ~now enrollment =
  match (enrollment.remote_control_token, enrollment.expires_at) with
  | Some _, Some expires_at ->
      if expires_at <= now then Required
      else if
        expires_at > now +. float_of_int server_token_refresh_skew_secs
        ||
        match enrollment.next_refresh_at with
        | Some next -> next > now
        | None -> false
      then Not_needed
      else Proactive
  | _ -> Required

let clear_server_token enrollment =
  enrollment.remote_control_token <- None;
  enrollment.expires_at <- None

let pairing_unavailable_error =
  rc_error Invalid_input
    "remote control pairing is unavailable until enrollment completes"

(* ---------- server_api.rs ---------- *)

let server_request_error ~message ~status ~retry_at ~timed_out =
  let kind =
    match status with
    | Some (401 | 403) -> Permission_denied
    | Some 404 -> Not_found
    | Some s when timed_out && not (s >= 400 && s < 500) -> Timed_out
    | None when timed_out -> Timed_out
    | _ -> Other_kind
  in
  { kind; message; status; retry_at }

let is_transient err =
  err.kind = Timed_out || err.status = None
  ||
  match err.status with
  | Some s -> s = 429 || (s >= 500 && s <= 599)
  | None -> false

let retry_deferred_error retry_at =
  {
    kind = Would_block;
    message =
      Printf.sprintf "remote control retry deferred until %s"
        (U.rfc3339_of_epoch retry_at);
    status = None;
    retry_at = Some retry_at;
  }

(* parse_retry_after + jitter: server deadline is a lower bound,
   spread over the next 30s, sampled once per response. Past
   deadlines are ignored. *)
let retry_after_with_jitter ~now ~jitter_ms headers =
  let value =
    List.find_map
      (fun (k, v) ->
        if String.lowercase_ascii k = "retry-after" then Some v else None)
      headers
  in
  match value with
  | None -> None
  | Some value ->
      let digits =
        value <> ""
        && String.for_all (fun c -> c >= '0' && c <= '9') value
      in
      let retry_at =
        if digits then
          Option.map (fun secs -> now +. secs) (float_of_string_opt value)
        else
          Option.map Int64.to_float (Codex_retry.parse_http_date value)
      in
      (match retry_at with
       | Some retry_at when retry_at >= now ->
           Some (retry_at +. (float_of_int (jitter_ms ()) /. 1000.0))
       | _ -> None)

let refresh_deferral ~now ~backoff_secs retry_at =
  match retry_at with
  | Some retry_at when retry_at > now -> (retry_at -. now, retry_at)
  | _ ->
      let delay = float_of_int (backoff_secs ()) in
      (delay, now +. delay)

(* Request-ID summary headers (http-client header_map). *)
let request_id_headers =
  [ "x-request-id"; "x-oai-request-id"; "cf-ray"; "x-amzn-requestid" ]

let request_id_summary headers =
  let found =
    List.filter_map
      (fun name ->
        match
          List.find_map
            (fun (k, v) ->
              if String.lowercase_ascii k = name && v <> "" then Some v
              else None)
            headers
        with
        | Some v -> Some (name ^ "=" ^ v)
        | None -> None)
      request_id_headers
  in
  match found with [] -> "<none>" | ids -> String.concat ", " ids

type send_result =
  | Responded of {
      status : int;
      headers : (string * string) list;
      body : string;
    }
  | Transport_failed of { message : string; timed_out : bool; policy : bool }

let default_send (req : T.http_request) =
  match T.Sqrequest_transport.send req with
  | Ok resp ->
      Responded
        { status = resp.status; headers = resp.headers; body = resp.body }
  | Error message ->
      let lower = String.lowercase_ascii message in
      Transport_failed
        {
          message;
          timed_out =
            U.contains_substring lower "timeout"
            || U.contains_substring lower "timed out";
          policy = false;
        }

(* send_remote_control_server_request: POST JSON with auth
   headers + installation id; non-success and decode failures
   carry status, request IDs and the redacted body preview. *)
let send_server_request ~send ~now ~jitter_ms ~url ~auth_headers
    ~installation_id ~request_json ~action ~response_kind =
  let req =
    {
      T.meth = "POST";
      url;
      headers =
        auth_headers
        @ [
            (installation_id_header, installation_id);
            ("content-type", "application/json");
          ];
      body = Some (J.to_string request_json);
    }
  in
  match send req with
  | Transport_failed { message; timed_out; policy } ->
      if policy then
        Error (rc_error Permission_denied message)
      else
        Error
          (server_request_error
             ~message:
               (Printf.sprintf "failed to %s remote control server at `%s`: %s"
                  action url message)
             ~status:None ~retry_at:None ~timed_out)
  | Responded { status; headers; body } ->
      let ids = request_id_summary headers in
      let retry_at = retry_after_with_jitter ~now:(now ()) ~jitter_ms headers in
      let body_preview = preview_response_body body in
      if status < 200 || status >= 300 then
        Error
          (server_request_error
             ~message:
               (Printf.sprintf
                  "remote control %s failed at `%s`: HTTP %d, request IDs: \
                   %s, body: %s"
                  response_kind url status ids body_preview)
             ~status:(Some status) ~retry_at ~timed_out:false)
      else
        (match J.of_string body with
         | Ok json -> Ok (json, status, ids, body_preview)
         | Error _ ->
             Error
               (rc_error Other_kind
                  (Printf.sprintf
                     "failed to parse remote control %s response from `%s`: \
                      HTTP %d, request IDs: %s, body: %s, decode error: \
                      invalid JSON"
                     response_kind url status ids body_preview)))

let update_server_token enrollment ~url ~token ~expires_at =
  match U.epoch_of_rfc3339 expires_at with
  | Some epoch ->
      enrollment.remote_control_token <- Some token;
      enrollment.expires_at <- Some epoch;
      enrollment.next_refresh_at <- None;
      Ok ()
  | None ->
      Error
        (rc_error Other_kind
           (Printf.sprintf
              "failed to parse remote control server token expiry from `%s`: \
               invalid RFC3339 timestamp"
              url))

(* EnrollRemoteServerResponse derive decode: all four fields
   required strings, duplicated known fields fail (a duplicated
   remote_control_token / server_id never resolves last-wins),
   unknown fields ignored. *)
let enroll_response_fields json =
  match wire_fields json with
  | None -> None
  | Some fields -> (
      match
        ( wire_required_string fields "server_id",
          wire_required_string fields "environment_id",
          wire_required_string fields "remote_control_token",
          wire_required_string fields "expires_at" )
      with
      | Some server_id, Some environment_id, Some token, Some expires_at ->
          Some (server_id, environment_id, token, expires_at)
      | _ -> None)

(* enroll_remote_control_server. *)
let enroll_server ~send ~now ~jitter_ms ~target ~auth_headers ~account_id
    ~installation_id ~server_name ~os ~arch ~app_server_version =
  let request =
    J.obj
      [
        ("name", J.str server_name);
        ("os", J.str os);
        ("arch", J.str arch);
        ("app_server_version", J.str app_server_version);
        ("installation_id", J.str installation_id);
      ]
  in
  match
    send_server_request ~send ~now ~jitter_ms ~url:target.enroll_url
      ~auth_headers ~installation_id ~request_json:request ~action:"enroll"
      ~response_kind:"server enrollment"
  with
  | Error err -> Error err
  | Ok (json, _, _, _) -> (
      match enroll_response_fields json with
      | None ->
          Error
            (rc_error Other_kind
               "failed to parse remote control server enrollment response: \
                missing fields")
      | Some (server_id, environment_id, token, expires_at) ->
          let enrollment =
            {
              target;
              account_id;
              environment_id;
              server_id;
              server_name;
              remote_control_token = None;
              expires_at = None;
              next_refresh_at = None;
            }
          in
          (match
             update_server_token enrollment ~url:target.enroll_url ~token
               ~expires_at
           with
           | Ok () -> Ok enrollment
           | Error err -> Error err))

(* refresh_remote_control_server: NotNeeded short-circuits;
   Required inside a deferred window is WouldBlock; transient
   failures defer (explicit server deadline beats valid-token
   fallback; proactive failure with a still-valid token keeps
   going); mismatched enrollment ids are an error. *)
let refresh_server ~send ~now ~jitter_ms ~backoff_secs ~auth_headers
    ~installation_id enrollment =
  let requirement =
    server_token_refresh_requirement_at ~now:(now ()) enrollment
  in
  if requirement = Not_needed then Ok ()
  else if
    requirement = Required
    &&
    match enrollment.next_refresh_at with
    | Some next -> next > now ()
    | None -> false
  then Error (retry_deferred_error (Option.get enrollment.next_refresh_at))
  else
    let request =
      J.obj
        [
          ("server_id", J.str enrollment.server_id);
          ("installation_id", J.str installation_id);
        ]
    in
    match
      send_server_request ~send ~now ~jitter_ms
        ~url:enrollment.target.refresh_url ~auth_headers ~installation_id
        ~request_json:request ~action:"refresh"
        ~response_kind:"server refresh"
    with
    | Ok (json, _, _, _) -> (
        match enroll_response_fields json with
        | None ->
            Error
              (rc_error Other_kind
                 "failed to parse remote control server refresh response: \
                  missing fields")
        | Some (server_id, environment_id, token, expires_at) ->
            if
              server_id <> enrollment.server_id
              || environment_id <> enrollment.environment_id
            then
              Error
                (rc_error Other_kind
                   (Printf.sprintf
                      "remote control server refresh returned mismatched \
                       enrollment: expected server_id=%s, \
                       environment_id=%s; got server_id=%s, \
                       environment_id=%s"
                      enrollment.server_id enrollment.environment_id server_id
                      environment_id))
            else
              update_server_token enrollment
                ~url:enrollment.target.refresh_url ~token ~expires_at)
    | Error err ->
        if not (is_transient err) then Error err
        else begin
          let current = now () in
          let refresh_is_required =
            server_token_refresh_requirement_at ~now:current enrollment
            = Required
          in
          let _delay, next_refresh_at =
            refresh_deferral ~now:current ~backoff_secs err.retry_at
          in
          enrollment.next_refresh_at <- Some next_refresh_at;
          if
            refresh_is_required
            ||
            match err.retry_at with
            | Some retry_at -> retry_at > current
            | None -> false
          then Error err
          else Ok ()
        end

let remote_control_retry_at err =
  if is_transient err then err.retry_at else None

(* ---------- pairing (enroll.rs) ---------- *)

let pairing_response_error ~message ~status ~retry_at ~fallback_kind =
  if status = 429 || status = 503 then
    server_request_error ~message ~status:(Some status) ~retry_at
      ~timed_out:false
  else { kind = fallback_kind; message; status = Some status; retry_at }

let pairing_precondition ~now enrollment =
  if server_token_refresh_requirement_at ~now enrollment = Required then
    Error pairing_unavailable_error
  else
    match enrollment.remote_control_token with
    | Some token -> Ok token
    | None -> Error pairing_unavailable_error

type pairing_start = {
  pairing_code : string;
  manual_pairing_code : string option;
  environment_id : string;
  expires_at : int64;
}

let start_pairing ~send ~now ~jitter_ms enrollment ~manual_code =
  match pairing_precondition ~now:(now ()) enrollment with
  | Error err -> Error err
  | Ok token -> (
      let url = enrollment.target.pair_url in
      let req =
        {
          T.meth = "POST";
          url;
          headers =
            [
              ("authorization", "Bearer " ^ token);
              ("content-type", "application/json");
            ];
          body =
            Some
              (J.to_string
                 (J.obj [ ("manual_code", J.bool manual_code) ]));
        }
      in
      match send req with
      | Transport_failed { message; _ } ->
          Error (rc_error Other_kind message)
      | Responded { status; headers; body } ->
          let ids = request_id_summary headers in
          let retry_at =
            retry_after_with_jitter ~now:(now ()) ~jitter_ms headers
          in
          let body_preview = preview_response_body body in
          if status < 200 || status >= 300 then
            let fallback_kind =
              match status with
              | 401 | 403 -> Permission_denied
              | 404 -> Not_found
              | _ -> Other_kind
            in
            Error
              (pairing_response_error
                 ~message:
                   (Printf.sprintf
                      "remote control pairing failed at `%s`: HTTP %d, \
                       request IDs: %s, body: %s"
                      url status ids body_preview)
                 ~status ~retry_at ~fallback_kind)
          else
            (match J.of_string body with
             | Ok json -> (
                 (* StartRemoteControlPairingResponse derive decode:
                    required strings plus Option manual_pairing_code;
                    duplicated known fields fail and a wrong-typed
                    manual code is a decode error, never silently
                    dropped. *)
                 let fields = Option.value (wire_fields json) ~default:[] in
                 match
                   ( wire_required_string fields "pairing_code",
                     wire_required_string fields "server_id",
                     wire_required_string fields "environment_id",
                     wire_required_string fields "expires_at",
                     wire_optional_string fields "manual_pairing_code" )
                 with
                 | Some pairing_code, Some server_id, Some environment_id,
                   Some expires_at, Some manual_pairing_code ->
                     if
                       server_id <> enrollment.server_id
                       || environment_id <> enrollment.environment_id
                     then
                       Error
                         (rc_error Other_kind
                            (Printf.sprintf
                               "remote control pairing returned mismatched \
                                enrollment: expected server_id=%s, \
                                environment_id=%s; got server_id=%s, \
                                environment_id=%s"
                               enrollment.server_id enrollment.environment_id
                               server_id environment_id))
                     else
                       (match U.epoch_of_rfc3339 expires_at with
                        | Some epoch ->
                            Ok
                              {
                                pairing_code;
                                manual_pairing_code;
                                environment_id;
                                expires_at = Int64.of_float epoch;
                              }
                        | None ->
                            Error
                              {
                                kind = Invalid_data;
                                message =
                                  Printf.sprintf
                                    "failed to parse remote control pairing \
                                     response from `%s`: HTTP %d, request \
                                     IDs: %s, body: %s, expires_at parse \
                                     error: invalid RFC3339 timestamp"
                                    url status ids body_preview;
                                status = Some status;
                                retry_at = None;
                              })
                 | _ ->
                     Error
                       (rc_error Other_kind
                          (Printf.sprintf
                             "failed to parse remote control pairing \
                              response from `%s`: HTTP %d, request IDs: %s, \
                              body: %s, decode error: missing fields"
                             url status ids body_preview)))
             | Error _ ->
                 Error
                   (rc_error Other_kind
                      (Printf.sprintf
                         "failed to parse remote control pairing response \
                          from `%s`: HTTP %d, request IDs: %s, body: %s, \
                          decode error: invalid JSON"
                         url status ids body_preview))))

type pairing_status_code =
  | Pairing_code of string
  | Manual_pairing_code of string

let pairing_status_request_json = function
  | Pairing_code code -> J.obj [ ("pairing_code", J.str code) ]
  | Manual_pairing_code code ->
      J.obj [ ("manual_pairing_code", J.str code) ]

let pairing_status ~send ~now ~jitter_ms enrollment code =
  match pairing_precondition ~now:(now ()) enrollment with
  | Error err -> Error err
  | Ok token -> (
      let url = enrollment.target.pair_status_url in
      let req =
        {
          T.meth = "POST";
          url;
          headers =
            [
              ("authorization", "Bearer " ^ token);
              ("content-type", "application/json");
            ];
          body = Some (J.to_string (pairing_status_request_json code));
        }
      in
      match send req with
      | Transport_failed { message; _ } ->
          Error (rc_error Other_kind message)
      | Responded { status; headers; body } ->
          let ids = request_id_summary headers in
          let retry_at =
            retry_after_with_jitter ~now:(now ()) ~jitter_ms headers
          in
          let body_preview = preview_response_body body in
          if status < 200 || status >= 300 then
            let fallback_kind =
              match status with
              | 401 | 403 -> Permission_denied
              | 404 | 410 -> Invalid_input
              | _ -> Other_kind
            in
            Error
              (pairing_response_error
                 ~message:
                   (Printf.sprintf
                      "remote control pairing status failed at `%s`: HTTP \
                       %d, request IDs: %s, body: %s"
                      url status ids body_preview)
                 ~status ~retry_at ~fallback_kind)
          else
            (match J.of_string body with
             | Ok json -> (
                 (* RemoteControlPairingStatusResponse derive decode:
                    claimed is a required bool; a duplicated claimed
                    never resolves last-wins. *)
                 match
                   Option.bind (wire_fields json) (fun fields ->
                       wire_required_bool fields "claimed")
                 with
                 | Some claimed -> Ok claimed
                 | None ->
                     Error
                       (rc_error Other_kind
                          (Printf.sprintf
                             "failed to parse remote control pairing status \
                              response from `%s`: HTTP %d, request IDs: %s, \
                              body: %s, decode error: missing field \
                              `claimed`"
                             url status ids body_preview)))
             | Error _ ->
                 Error
                   (rc_error Other_kind
                      (Printf.sprintf
                         "failed to parse remote control pairing status \
                          response from `%s`: HTTP %d, request IDs: %s, \
                          body: %s, decode error: invalid JSON"
                         url status ids body_preview))))

(* ---------- desired_state.rs ---------- *)

type desired_state =
  | Unknown_state
  | Disabled_state
  | Enabled_state of { persistence_preference : bool option }

let desired_state_is_enabled = function
  | Enabled_state _ -> true
  | Unknown_state | Disabled_state -> false

let desired_state_from_persisted remote_control_enabled =
  match remote_control_enabled with
  | Some true -> Enabled_state { persistence_preference = Some true }
  | _ -> Disabled_state

(* ---------- websocket.rs policy ---------- *)

let protocol_version = "3"
let subscribe_cursor_header = "x-codex-subscribe-cursor"
let host_device_kind_header = "x-codex-host-device-kind"
let websocket_ping_interval_secs = 10.0
let websocket_pong_timeout_secs = 60.0
let active_idle_timeout_secs = websocket_ping_interval_secs *. 3.0
let account_id_retry_interval_secs = 1.0
let reconnect_backoff_initial_secs = 5.0
let reconnect_backoff_reset_after_secs = 60.0
let reconnect_backoff_cap_secs = 30.0
let websocket_connect_timeout_secs = 30.0
let connection_shutdown_timeout_secs = 5.0
let remote_app_server_not_found_detail = "Remote app server not found"

(* build_remote_control_websocket_request headers, in order. *)
let websocket_request_headers enrollment ~installation_id ~subscribe_cursor
    ~host_device_kind =
  match enrollment.remote_control_token with
  | None -> Error (rc_error Other_kind "missing remote control server token")
  | Some token ->
      Ok
        ([
           ("x-codex-server-id", enrollment.server_id);
           ("x-codex-name", base64_encode enrollment.server_name);
           ("x-codex-protocol-version", protocol_version);
           ("authorization", "Bearer " ^ token);
           (installation_id_header, installation_id);
         ]
        @ (match host_device_kind with
           | Some kind -> [ (host_device_kind_header, kind) ]
           | None -> [])
        @ (match subscribe_cursor with
           | Some cursor -> [ (subscribe_cursor_header, cursor) ]
           | None -> []))

(* host_device.rs (macOS): Mac mini profile -> "mac_mini";
   other platforms have no host device kind. *)
let host_device_kind_of_profile profile_json =
  match J.of_string profile_json with
  | Ok json -> (
      match J.get_list "SPHardwareDataType" json with
      | Some (first :: _) ->
          if J.get_string "machine_name" first = Some "Mac mini" then
            Some "mac_mini"
          else None
      | _ -> None)
  | Error _ -> None

(* next_reconnect_delay: an attached controller gets five
   attempts at the initial jittered delay before backoff grows;
   backoff doubles from 5s capped at 30s, jittered to [0.5, 1.0]
   of the capped value. Returns (delay, next_attempt,
   retried_with_controller). *)
let next_reconnect_delay ~attempt ~has_controller ~retried_with_controller
    ~jitter =
  let attempt =
    if has_controller && not retried_with_controller then 0 else attempt
  in
  let extra_attempts = if has_controller then 4 else 0 in
  let exponent = max 0 (attempt - extra_attempts) in
  let backoff =
    min reconnect_backoff_cap_secs
      (reconnect_backoff_initial_secs *. (2.0 ** float_of_int exponent))
  in
  (backoff *. jitter (), attempt + 1, has_controller)
