(* Completeness deepening round 9 (overall round 8, appserver line):
   behavioral 1:1 transcription of the remote-control transport
   Partial modules that earlier rounds only noted generically
   (backend/long-tail notes): auth, client_tracker, clients,
   controller, desired_state, enroll, host_device, mod, persistence,
   protocol, segment, server_api under
   app-server-transport/src/transport/remote_control/
   (openai/codex 52baeae).  URL normalization/host gates, desired
   state and enrollment lifecycle decisions, pairing gates, segment
   reassembly/splitting state machines, client tracking liveness and
   dedupe, client-management validation, server-request error/retry
   classification and response-body redaction; live websocket/HTTP/
   sqlite/auth backends stay in COVERAGE.md.  Overlap registered
   only: websocket.rs body was deepened in
   codex_appserver_permissions_history_account_semantics.ml; no ococ
   code linked. *)

module J = Codex_json

let transcribed_modules =
  [
    ("app-server-transport/src/transport/remote_control/auth.rs", 488);
    ( "app-server-transport/src/transport/remote_control/client_tracker.rs",
      1008 );
    ("app-server-transport/src/transport/remote_control/clients.rs", 310);
    ( "app-server-transport/src/transport/remote_control/controller.rs",
      369 );
    ( "app-server-transport/src/transport/remote_control/desired_state.rs",
      155 );
    ("app-server-transport/src/transport/remote_control/enroll.rs", 761);
    ( "app-server-transport/src/transport/remote_control/host_device.rs",
      74 );
    ("app-server-transport/src/transport/remote_control/mod.rs", 1014);
    ( "app-server-transport/src/transport/remote_control/persistence.rs",
      165 );
    ("app-server-transport/src/transport/remote_control/protocol.rs", 417);
    ("app-server-transport/src/transport/remote_control/segment.rs", 469);
    ( "app-server-transport/src/transport/remote_control/server_api.rs",
      386 );
  ]

(* ---------- shared helpers ---------- *)

let starts_with prefix s =
  String.length s >= String.length prefix
  && String.sub s 0 (String.length prefix) = prefix

let ends_with suffix s =
  String.length s >= String.length suffix
  && String.sub s (String.length s - String.length suffix)
       (String.length suffix)
     = suffix

let contains_sub hay needle =
  let n = String.length needle and h = String.length hay in
  let rec go i = i + n <= h && (String.sub hay i n = needle || go (i + 1)) in
  n = 0 || go 0

let trim s =
  let n = String.length s in
  let i = ref 0 and j = ref (n - 1) in
  while !i < n && (s.[!i] = ' ' || s.[!i] = '\t' || s.[!i] = '\n' || s.[!i] = '\r') do
    incr i
  done;
  while !j >= !i && (s.[!j] = ' ' || s.[!j] = '\t' || s.[!j] = '\n' || s.[!j] = '\r') do
    decr j
  done;
  if !j < !i then "" else String.sub s !i (!j - !i + 1)

type io_kind =
  | Invalid_input
  | Permission_denied
  | Not_found
  | Invalid_data
  | Interrupted
  | Would_block
  | Timed_out
  | Other

let io_kind_name = function
  | Invalid_input -> "InvalidInput"
  | Permission_denied -> "PermissionDenied"
  | Not_found -> "NotFound"
  | Invalid_data -> "InvalidData"
  | Interrupted -> "Interrupted"
  | Would_block -> "WouldBlock"
  | Timed_out -> "TimedOut"
  | Other -> "Other"

(* ---------- mod.rs: policy, startup, errors ---------- *)

type policy = Allowed | Disabled_by_requirements

type startup_mode = Resolve_persisted | Disabled_ephemeral | Enabled_ephemeral

let remote_control_disabled_env_var =
  "CODEX_INTERNAL_APP_SERVER_REMOTE_CONTROL_DISABLED"

let take_disabled_env_decision value = value = Some "1"

let unavailable_message =
  "remote control cannot be enabled because sqlite state db is unavailable"

let disabled_by_requirements_message =
  "remote control is disabled by managed requirements"

let authentication_changed_message = "remote control authentication changed"

type enable_error =
  | Enable_unavailable
  | Enable_disabled_by_requirements
  | Enable_authentication_changed

let enable_error_message = function
  | Enable_unavailable -> unavailable_message
  | Enable_disabled_by_requirements -> disabled_by_requirements_message
  | Enable_authentication_changed -> authentication_changed_message

let enable_error_io_kind = function
  | Enable_unavailable -> Not_found
  | Enable_disabled_by_requirements -> Permission_denied
  | Enable_authentication_changed -> Interrupted

let ensure_allowed = function
  | Allowed -> Ok ()
  | Disabled_by_requirements -> Error disabled_by_requirements_message

(* ---------- desired_state.rs ---------- *)

type desired_state =
  | Unknown
  | Disabled
  | Enabled of bool option (* persistence_preference *)

let desired_is_enabled = function Enabled _ -> true | _ -> false

let desired_from_persisted remote_control_enabled =
  if remote_control_enabled = Some true then Enabled (Some true) else Disabled

let startup_desired_state = function
  | Resolve_persisted -> Unknown
  | Disabled_ephemeral -> Disabled
  | Enabled_ephemeral -> Enabled None

(* resolve_persisted_preference: managed-disable wins silently (Ok
   false); an already-resolved state is returned as-is; only Unknown
   consults the persisted row, and a missing state db is NotFound
   RemoteControlUnavailable. *)
type resolve_decision =
  | Resolve_managed_disabled
  | Resolve_already of bool
  | Resolve_needs_state_db
  | Resolve_unavailable

let resolve_persisted_decision ~policy ~state ~state_db_present =
  match policy with
  | Disabled_by_requirements -> Resolve_managed_disabled
  | Allowed -> (
      match state with
      | Enabled _ | Disabled -> Resolve_already (desired_is_enabled state)
      | Unknown ->
          if state_db_present then Resolve_needs_state_db
          else Resolve_unavailable)

(* enable_with_preference: policy, then state-db presence, then auth
   currency; a runtime-only enable (None) over a durable enable keeps
   Some true; Connected/Connecting status is returned unchanged,
   anything else publishes Connecting. *)
let enable_transition ~policy ~state_db_present ~auth_current ~state
    ~persistence_preference ~connection_status =
  match policy with
  | Disabled_by_requirements -> Error Enable_disabled_by_requirements
  | Allowed ->
      if not state_db_present then Error Enable_unavailable
      else if not auth_current then Error Enable_authentication_changed
      else
        let effective =
          if persistence_preference = None && state = Enabled (Some true)
          then Some true
          else persistence_preference
        in
        let next = Enabled effective in
        let publish =
          if connection_status = "connected" || connection_status = "connecting"
          then None
          else Some "connecting"
        in
        Ok (next, state <> next, publish)

let disable_transition state =
  (Disabled, state <> Disabled, Some "disabled")

(* publish_status: Disabled clears environment_id, other statuses
   keep it; unchanged status publishes nothing. *)
let status_with_connection ~status ~environment_id ~next_status =
  ( next_status,
    (if next_status = "disabled" then None else environment_id),
    status <> next_status
    || (next_status = "disabled" && environment_id <> None) )

(* ---------- protocol.rs: URL normalization ---------- *)

type target = {
  websocket_url : string;
  enroll_url : string;
  refresh_url : string;
  pair_url : string;
  pair_status_url : string;
}

let is_allowed_chatgpt_host host =
  host = "chatgpt.com" || host = "chatgpt-staging.com"
  || ends_with ".chatgpt.com" host
  || ends_with ".chatgpt-staging.com" host

let is_localhost_host host =
  host = "localhost" || host = "127.0.0.1" || host = "::1"
  || starts_with "127." host

(* Split scheme://authority/path; authority may carry :port and the
   host may be bracketed IPv6.  Returns (scheme, host, authority,
   path). *)
let split_url url =
  let find_sub_from needle start =
    let n = String.length needle and h = String.length url in
    let rec go i =
      if i + n > h then None
      else if String.sub url i n = needle then Some i
      else go (i + 1)
    in
    go start
  in
  match find_sub_from "://" 0 with
  | None -> None
  | Some i ->
      let scheme = String.sub url 0 i in
      let rest = String.sub url (i + 3) (String.length url - i - 3) in
      let slash =
        let rec go j =
          if j >= String.length rest then String.length rest
          else if rest.[j] = '/' then j
          else go (j + 1)
        in
        go 0
      in
      let authority = String.sub rest 0 slash in
      let path = String.sub rest slash (String.length rest - slash) in
      let host =
        if starts_with "[" authority then
          match String.index_opt authority ']' with
          | Some j -> String.sub authority 1 (j - 1)
          | None -> authority
        else
          match String.index_opt authority ':' with
          | Some j -> String.sub authority 0 j
          | None -> authority
      in
      if scheme = "" || authority = "" then None
      else Some (scheme, host, authority, path)

let normalize_base_url url =
  match split_url url with
  | None ->
      Error
        ( Invalid_input,
          Printf.sprintf "invalid remote control URL `%s`: relative URL \
                          without a base" url )
  | Some (scheme, host, authority, path) ->
      let allowed =
        (scheme = "https"
        && (is_localhost_host host || is_allowed_chatgpt_host host))
        || (scheme = "http" && is_localhost_host host)
      in
      if not allowed then
        Error
          ( Invalid_input,
            Printf.sprintf
              "invalid remote control URL `%s`; expected HTTPS URL for \
               chatgpt.com or chatgpt-staging.com, or HTTP/HTTPS URL for \
               localhost"
              url )
      else
        let path = if ends_with "/" path then path else path ^ "/" in
        Ok (scheme, authority, path)

let normalize_remote_control_url url =
  match normalize_base_url url with
  | Error e -> Error e
  | Ok (scheme, authority, path) ->
      let join suffix = scheme ^ "://" ^ authority ^ path ^ suffix in
      let ws_scheme = if scheme = "https" then "wss" else "ws" in
      Ok
        {
          websocket_url =
            ws_scheme ^ "://" ^ authority ^ path
            ^ "wham/remote/control/server";
          enroll_url = join "wham/remote/control/server/enroll";
          refresh_url = join "wham/remote/control/server/refresh";
          pair_url = join "wham/remote/control/server/pair";
          pair_status_url = join "wham/remote/control/server/pair/status";
        }

(* ---------- protocol.rs: wire shapes ---------- *)

let enroll_request_fields =
  [ "name"; "os"; "arch"; "app_server_version"; "installation_id" ]

let enroll_response_fields =
  [ "server_id"; "environment_id"; "remote_control_token"; "expires_at" ]

let refresh_request_fields = [ "server_id"; "installation_id" ]

let pairing_start_request_fields = [ "manual_code" ]

let pairing_start_response_fields =
  [
    "pairing_code"; "manual_pairing_code"; "server_id"; "environment_id";
    "expires_at";
  ]

let pairing_status_response_fields = [ "claimed" ]

(* PairingStatusRequest: both code fields skip_serializing_if none,
   so exactly one key is present on the wire. *)
type pairing_status_code = Pairing_code of string | Manual_pairing_code of string

let pairing_status_request_fields = function
  | Pairing_code code -> [ ("pairing_code", code) ]
  | Manual_pairing_code code -> [ ("manual_pairing_code", code) ]

let pairing_status_code_of_params ~pairing_code ~manual_pairing_code =
  match (pairing_code, manual_pairing_code) with
  | Some code, None -> Ok (Pairing_code code)
  | None, Some code -> Ok (Manual_pairing_code code)
  | Some _, Some _ ->
      Error
        ( Invalid_input,
          "remote control pairing status accepts either pairingCode or \
           manualPairingCode, not both" )
  | None, None ->
      Error
        ( Invalid_input,
          "remote control pairing status requires pairingCode or \
           manualPairingCode" )

let client_event_types =
  [ "client_message"; "client_message_chunk"; "ack"; "ping"; "client_closed" ]

let server_event_types =
  [ "server_message"; "server_message_chunk"; "ack"; "pong" ]

let pong_statuses = [ "active"; "unknown" ]

(* ClientEnvelope: event flattened, stream_id/seq_id/cursor skip when
   none; ServerEnvelope always carries client_id/stream_id/seq_id. *)
let client_envelope_fields ~stream_id ~seq_id ~cursor =
  [ "type"; "client_id" ]
  @ (if stream_id then [ "stream_id" ] else [])
  @ (if seq_id then [ "seq_id" ] else [])
  @ if cursor then [ "cursor" ] else []

let server_envelope_fields = [ "type"; "client_id"; "stream_id"; "seq_id" ]

let server_event_segment_id = function
  | "server_message_chunk", Some id -> Some id
  | _ -> None

let item_list_response_id ~event_type ~payload_kind =
  if event_type = "server_message" && payload_kind = "ThreadItemsList" then
    Some "response.id"
  else None

(* ---------- segment.rs ---------- *)

let segment_target_bytes = 100 * 1024
let segment_max_bytes = 150 * 1024
let reassembled_max_bytes = 100 * 1024 * 1024
let segment_count_max = 1024
let segment_assembly_max_count = 128

let base64_decode s =
  let value c =
    match c with
    | 'A' .. 'Z' -> Char.code c - Char.code 'A'
    | 'a' .. 'z' -> Char.code c - Char.code 'a' + 26
    | '0' .. '9' -> Char.code c - Char.code '0' + 52
    | '+' -> 62
    | '/' -> 63
    | _ -> -1
  in
  let n = String.length s in
  if n mod 4 <> 0 then Error `Invalid_base64
  else
    let buf = Buffer.create (n / 4 * 3) in
    let rec go i =
      if i >= n then Ok (Buffer.contents buf)
      else
        let pad =
          if s.[i + 3] = '=' then if s.[i + 2] = '=' then 2 else 1 else 0
        in
        let v j = if s.[i + j] = '=' then 0 else value s.[i + j] in
        let a, b, c, d = (v 0, v 1, v 2, v 3) in
        if a < 0 || b < 0 || (pad < 2 && c < 0) || (pad < 1 && d < 0) then
          Error `Invalid_base64
        else (
          Buffer.add_char buf (Char.chr ((a lsl 2) lor (b lsr 4)));
          if pad < 2 then
            Buffer.add_char buf (Char.chr (((b land 15) lsl 4) lor (c lsr 2)));
          if pad < 1 then
            Buffer.add_char buf (Char.chr (((c land 3) lsl 6) lor d));
          go (i + 4))
    in
    go 0

type chunk = {
  client_id : string;
  stream_id : string option;
  seq_id : int option;
  segment_id : int;
  segment_count : int;
  message_size_bytes : int;
  message_chunk_base64 : string;
}

type assembly = {
  a_stream_id : string;
  a_seq_id : int;
  a_segment_count : int;
  a_message_size_bytes : int;
  a_raw : string;
  a_next_segment_id : int;
  a_last_chunk_seen_at : int;
}

type observation = Forward_message of string | Pending | Dropped

let chunk_is_invalid c =
  c.segment_count = 0 || c.segment_count > segment_count_max
  || c.segment_id >= c.segment_count || c.message_size_bytes = 0
  || c.message_size_bytes > reassembled_max_bytes
  || c.message_chunk_base64 = ""

let should_ignore_chunk assembly ~stream_id ~seq_id ~segment_id =
  match assembly with
  | Some a ->
      a.a_stream_id = stream_id
      && (seq_id < a.a_seq_id
         || (seq_id = a.a_seq_id && segment_id < a.a_next_segment_id))
  | None -> false

(* observe(): non-chunk envelopes forward untouched (handled by the
   caller); a chunk without seq_id/stream_id drops; stale chunks
   (older seq, or already-seen segment of the current seq) drop
   without touching the assembly; invalid metadata drops and removes
   the assembly; a stream change or metadata mismatch resets; an
   out-of-order segment drops and removes; completion requires the
   reassembled length to equal message_size_bytes and valid JSON. *)
let observe_chunk ~now assembly c =
  match (c.seq_id, c.stream_id) with
  | None, _ -> (assembly, Dropped)
  | _, None -> (assembly, Dropped)
  | Some seq_id, Some stream_id ->
      if should_ignore_chunk assembly ~stream_id ~seq_id
           ~segment_id:c.segment_id
      then (assembly, Dropped)
      else if chunk_is_invalid c then (None, Dropped)
      else
        let assembly =
          match assembly with
          | Some a when a.a_stream_id = stream_id -> a
          | _ ->
              {
                a_stream_id = stream_id;
                a_seq_id = seq_id;
                a_segment_count = c.segment_count;
                a_message_size_bytes = c.message_size_bytes;
                a_raw = "";
                a_next_segment_id = 0;
                a_last_chunk_seen_at = now;
              }
        in
        if seq_id < assembly.a_seq_id then (Some assembly, Dropped)
        else if
          assembly.a_seq_id <> seq_id
          || assembly.a_segment_count <> c.segment_count
          || assembly.a_message_size_bytes <> c.message_size_bytes
        then (None, Dropped)
        else if c.segment_id < assembly.a_next_segment_id then
          (Some assembly, Pending)
        else if c.segment_id <> assembly.a_next_segment_id then (None, Dropped)
        else
          match base64_decode c.message_chunk_base64 with
          | Error _ -> (None, Dropped)
          | Ok decoded ->
              let raw = assembly.a_raw ^ decoded in
              if String.length raw > c.message_size_bytes then (None, Dropped)
              else
                let next = assembly.a_next_segment_id + 1 in
                if next < c.segment_count then
                  ( Some
                      {
                        assembly with
                        a_raw = raw;
                        a_next_segment_id = next;
                        a_last_chunk_seen_at = now;
                      },
                    Pending )
                else if String.length raw <> c.message_size_bytes then
                  (None, Dropped)
                else
                  match J.parse raw with
                  | Ok _ -> (None, Forward_message raw)
                  | Error _ -> (None, Dropped)

(* Eviction: while at capacity, drop the least-recently-seen
   assembly before inserting a new client. *)
let evict_assemblies assemblies =
  let rec go xs =
    if List.length xs < segment_assembly_max_count then xs
    else
      let oldest =
        List.fold_left
          (fun acc (id, a) ->
            match acc with
            | None -> Some (id, a.a_last_chunk_seen_at)
            | Some (_, t) when a.a_last_chunk_seen_at < t ->
                Some (id, a.a_last_chunk_seen_at)
            | some -> some)
          None xs
      in
      match oldest with
      | None -> xs
      | Some (id, _) -> go (List.filter (fun (id', _) -> id' <> id) xs)
  in
  go assemblies

(* split_server_envelope_for_transport decision: non-server-message
   and envelopes within the segment max pass through single; a
   message over the reassembled cap drops empty; otherwise chunk at
   ceil(size/target) segments (at least 2), growing the count until
   every serialized chunk fits the segment max. *)
type split_decision =
  | Split_single
  | Split_drop
  | Split_chunks of int (* segment_count *)

let split_decision ~is_server_message ~envelope_size_bytes
    ~message_size_bytes ~chunk_fits =
  if not is_server_message then Split_single
  else if envelope_size_bytes <= segment_max_bytes then Split_single
  else if message_size_bytes > reassembled_max_bytes then Split_drop
  else
    let rec go segment_count =
      let chunk_size = max 1 ((message_size_bytes + segment_count - 1) / segment_count) in
      let segment_count =
        (message_size_bytes + chunk_size - 1) / chunk_size
      in
      if chunk_fits ~segment_count ~chunk_size then Split_chunks segment_count
      else if chunk_size = 1 then Split_drop
      else
        let next = segment_count + 1 in
        let next_chunk = max 1 ((message_size_bytes + next - 1) / next) in
        go (if next_chunk = chunk_size then message_size_bytes else next)
    in
    go (max 2 ((message_size_bytes + segment_target_bytes - 1) / segment_target_bytes))

let build_chunk_gate segment_count =
  if segment_count > segment_count_max then
    Error (Invalid_data, "remote-control segment count exceeds maximum")
  else Ok ()

(* ---------- clients.rs ---------- *)

let client_management_timeout_secs = 30

let list_clients_gate ~environment_id ~limit =
  if environment_id = "" then
    Error (Invalid_input, "remote control client list requires environmentId")
  else if match limit with Some l -> l < 1 || l > 100 | None -> false then
    Error
      ( Invalid_input,
        "remote control client list limit must be between 1 and 100" )
  else Ok ()

let revoke_client_gate ~environment_id ~client_id =
  if environment_id = "" then
    Error (Invalid_input, "remote control client revoke requires environmentId")
  else if client_id = "" then
    Error (Invalid_input, "remote control client revoke requires clientId")
  else Ok ()

let environment_clients_url remote_control_url environment_id =
  match normalize_base_url remote_control_url with
  | Error e -> Error e
  | Ok (scheme, authority, path) ->
      Ok
        (scheme ^ "://" ^ authority ^ path
       ^ "wham/remote/control/environments/" ^ environment_id ^ "/clients")

(* Query pairs in cursor, limit, order order; absent params omitted. *)
let list_clients_query ~cursor ~limit ~order =
  (match cursor with Some c -> [ ("cursor", c) ] | None -> [])
  @ (match limit with Some l -> [ ("limit", string_of_int l) ] | None -> [])
  @ match order with
    | Some "Asc" -> [ ("order", "asc") ]
    | Some "Desc" -> [ ("order", "desc") ]
    | _ -> []

let client_management_status_kind status =
  match status with
  | 400 -> Invalid_input
  | 401 | 403 -> Permission_denied
  | 404 -> Not_found
  | _ -> Other

let client_management_error ~response_kind ~url ~status ~request_ids ~body =
  Printf.sprintf "remote control %s failed at `%s`: HTTP %d, request IDs: %s, \
                  body: %s"
    response_kind url status request_ids body

(* 401 retry: exactly one recovery attempt, then the request is
   resent once with fresh auth. *)
let client_management_retry_decision ~status ~recovered =
  status = 401 && recovered

let client_response_fields =
  [
    "client_id"; "display_name"; "device_type"; "platform"; "os_version";
    "device_model"; "app_version"; "last_seen_at";
  ]

(* last_seen_at converts RFC3339 to unix seconds; a parse failure is
   InvalidData naming the raw value.  Shape gate only here. *)
let last_seen_at_gate value =
  let digits s i n =
    let rec go j = j >= i + n || (s.[j] >= '0' && s.[j] <= '9' && go (j + 1)) in
    String.length s >= i + n && go i
  in
  if
    String.length value >= 20 && digits value 0 4 && value.[4] = '-'
    && digits value 5 2 && value.[7] = '-' && digits value 8 2
    && value.[10] = 'T'
  then Ok ()
  else
    Error
      ( Invalid_data,
        Printf.sprintf
          "failed to parse remote control client last_seen_at `%s`: \
           unexpected end of input"
          value )

(* ---------- enroll.rs / server_api.rs ---------- *)

let pairing_timeout_secs = 30
let enroll_timeout_secs = 30
let response_body_max_bytes = 4096
let server_token_refresh_skew_secs = 300
let retry_after_jitter_max_millis = 30_000
let refresh_backoff_min_secs = 24
let refresh_backoff_max_secs = 36
let installation_id_header = "x-codex-installation-id"

type refresh_requirement = Refresh_required | Refresh_proactive | Refresh_not_needed

(* No token/expiry or already expired: Required.  Expiry beyond the
   5-minute skew, or a scheduled next_refresh_at still ahead:
   NotNeeded.  Inside the skew window: Proactive. *)
let server_token_refresh_requirement ~has_token ~expires_at ~next_refresh_at
    ~now =
  match (has_token, expires_at) with
  | false, _ | _, None -> Refresh_required
  | true, Some expiry ->
      if expiry <= now then Refresh_required
      else if
        expiry > now + server_token_refresh_skew_secs
        || (match next_refresh_at with Some t -> t > now | None -> false)
      then Refresh_not_needed
      else Refresh_proactive

let pairing_status_kind status =
  match status with
  | 401 | 403 -> Permission_denied
  | 404 -> Not_found
  | _ -> Other

let pairing_status_check_kind status =
  match status with
  | 401 | 403 -> Permission_denied
  | 404 | 410 -> Invalid_input
  | _ -> Other

let enrollment_mismatch_message ~expected_server_id ~expected_environment_id
    ~got_server_id ~got_environment_id =
  Printf.sprintf
    "remote control pairing returned mismatched enrollment: expected \
     server_id=%s, environment_id=%s; got server_id=%s, environment_id=%s"
    expected_server_id expected_environment_id got_server_id
    got_environment_id

let refresh_mismatch_message ~expected_server_id ~expected_environment_id
    ~got_server_id ~got_environment_id =
  Printf.sprintf
    "remote control server refresh returned mismatched enrollment: expected \
     server_id=%s, environment_id=%s; got server_id=%s, environment_id=%s"
    expected_server_id expected_environment_id got_server_id
    got_environment_id

(* Response-body preview: trim, "<empty>" when blank, redact the
   three sensitive top-level fields, truncate at 4096 bytes on a
   char boundary with "..." appended. *)
let sensitive_body_fields =
  [ "remote_control_token"; "pairing_code"; "manual_pairing_code" ]

let preview_response_body body =
  let trimmed = trim body in
  if trimmed = "" then "<empty>"
  else
    let redacted =
      match J.parse trimmed with
      | Ok (J.Object fields) ->
          J.to_string
            (J.Object
               (List.map
                  (fun (k, v) ->
                    if List.mem k sensitive_body_fields then
                      (k, J.String "<redacted>")
                    else (k, v))
                  fields))
      | _ -> trimmed
    in
    if String.length redacted <= response_body_max_bytes then redacted
    else
      let cut = ref response_body_max_bytes in
      while
        !cut > 0
        && Char.code redacted.[!cut] land 0xC0 = 0x80
      do
        decr cut
      done;
      String.sub redacted 0 !cut ^ "..."

(* Server-request error classification: 401/403 PermissionDenied and
   404 NotFound win over timeout; a timeout with no status or a
   non-client-error status is TimedOut; transient means TimedOut, no
   status, 429, or 5xx. *)
let server_request_error_kind ~status ~timed_out =
  match status with
  | Some (401 | 403) -> Permission_denied
  | Some 404 -> Not_found
  | Some s when timed_out && not (s >= 400 && s < 500) -> Timed_out
  | None when timed_out -> Timed_out
  | _ -> Other

let server_request_is_transient ~kind ~status =
  kind = Timed_out || status = None
  || match status with Some s -> s = 429 || s >= 500 | None -> false

let retry_deferred_message retry_at =
  Printf.sprintf "remote control retry deferred until %s" retry_at

(* Retry-After: delta-seconds or HTTP date; a deadline already past
   is discarded; jitter only ever extends the server deadline, by
   at most 30s. *)
let parse_retry_after_delta ~value ~received_at =
  match int_of_string_opt value with
  | Some seconds when seconds >= 0 ->
      let retry_at = received_at + seconds in
      if retry_at >= received_at then Some retry_at else None
  | _ -> None

let retry_after_with_jitter ~retry_at ~jitter_millis =
  retry_at + (min (max jitter_millis 0) retry_after_jitter_max_millis / 1000)

let refresh_deferral ~retry_at ~now ~backoff_secs =
  match retry_at with
  | Some t when t > now -> (t - now, t)
  | _ ->
      let delay =
        min (max backoff_secs refresh_backoff_min_secs)
          refresh_backoff_max_secs
      in
      (delay, now + delay)

(* Pairing 429/503 route through the server-request error (so
   retry_at survives); other statuses keep the fallback kind. *)
let pairing_response_error_kind ~status ~fallback =
  if status = 429 || status = 503 then
    server_request_error_kind ~status:(Some status) ~timed_out:false
  else fallback

(* ---------- auth.rs ---------- *)

let account_id_header = "ChatGPT-Account-ID"

let load_auth_gate ~has_auth ~is_api_key ~has_account_id =
  if not has_auth then
    Error (Permission_denied, "remote control requires ChatGPT authentication")
  else if is_api_key then
    Error
      ( Permission_denied,
        "remote control requires ChatGPT authentication; API key auth is \
         not supported" )
  else if not has_account_id then
    Error
      ( Would_block,
        "remote control enrollment is waiting for a ChatGPT account id" )
  else Ok ()

let runtime_auth_gate ~initialized =
  if initialized then Ok ()
  else Error (Would_block, "runtime authentication is not initialized")

(* request_headers: provider account headers are replaced by exactly
   one selected-account header; other headers survive; an account id
   that is not a valid header value is InvalidInput. *)
let request_headers ~selected_account ~provider_headers =
  let valid =
    selected_account <> ""
    && not (contains_sub selected_account "\n")
    && not (contains_sub selected_account "\r")
  in
  if not valid then
    Error
      ( Invalid_input,
        "invalid remote control account id header: failed to parse header \
         value" )
  else
    Ok
      (List.filter
         (fun (k, _) -> String.lowercase_ascii k <> "chatgpt-account-id")
         provider_headers
      @ [ (account_id_header, selected_account) ])

let is_auth_error ~kind ~is_policy_denial =
  kind = Permission_denied && not is_policy_denial

(* ---------- persistence.rs ---------- *)

(* commit(): registration precedes the admission check, so shutdown
   either drains the write or rejects it Interrupted; an admitted
   write keeps its permit across caller cancellation. *)
let commit_admission ~tasks_closed =
  if tasks_closed then
    Error (Interrupted, "remote control is shutting down")
  else Ok "spawned-drained-on-shutdown"

(* save_enrollment reads the preference back out of the desired
   state at commit time; Disabled/Unknown abort the save. *)
let save_enrollment_preference = function
  | Enabled preference -> Ok preference
  | Disabled | Unknown ->
      Error (Interrupted, "remote control disabled during enrollment")

(* set_preference: the fallback enrollment row is written only when
   the preference update touched 0 rows and a fallback exists;
   disabling flips the desired state inside the same commit. *)
let set_preference_decision ~rows_updated ~has_fallback ~enabled =
  ( rows_updated = 0 && has_fallback,
    if enabled then None else Some Disabled )

let persistence_semaphore_permits = 1

(* ---------- mod.rs: pairing / enrollment selection ---------- *)

let pairing_disabled_error =
  ( Invalid_input,
    "remote control pairing requires remote control to be enabled" )

let pairing_unavailable_error =
  ( Invalid_input,
    "remote control pairing is unavailable until enrollment completes" )

let pairing_gate ~policy ~desired =
  match ensure_allowed policy with
  | Error msg -> Error (Permission_denied, msg)
  | Ok () ->
      if desired_is_enabled desired then Ok () else Error pairing_disabled_error

(* pairing_persistence_key: when required and unset, the first
   caller-supplied client name is latched; a missing name is the
   pairing-unavailable error; once latched it never changes. *)
let pairing_persistence_key ~required ~latched ~supplied =
  match latched with
  | Some name -> Ok (Some name)
  | None ->
      if not required then Ok None
      else
        match supplied with
        | Some name -> Ok (Some name)
        | None -> Error pairing_unavailable_error

type enrollment_identity = {
  account_id : string;
  server_id : string;
  environment_id : string;
}

(* A refresh rotates only the bearer: identity is account+server+
   environment. *)
let same_enrollment a b =
  a.account_id = b.account_id && a.server_id = b.server_id
  && a.environment_id = b.environment_id

let replace_current_enrollment current next =
  match current with
  | Some cur when same_enrollment cur next -> (Some next, true)
  | _ -> (current, false)

(* load_or_enroll selection + pairing recovery arms, by error kind:
   NotFound re-enrolls ReplaceExisting and reports unavailable;
   auth PermissionDenied clears the token; retry_at is recorded and
   returned; anything else propagates. *)
type pairing_recovery =
  | Recover_reenroll_unavailable
  | Recover_clear_token_unavailable
  | Recover_record_retry_after
  | Recover_propagate

let pairing_recovery_decision ~kind ~is_auth ~has_retry_at =
  if has_retry_at then Recover_record_retry_after
  else
    match kind with
    | Not_found -> Recover_reenroll_unavailable
    | Permission_denied when is_auth -> Recover_clear_token_unavailable
    | _ -> Recover_propagate

let account_changed_during_enrollment =
  (Interrupted, "remote control account changed during enrollment")

(* ---------- controller.rs ---------- *)

(* Session replacement: a new session inherits the previous desired
   state; the first session takes the startup mode's state. *)
let session_initial_desired ~previous ~startup =
  match previous with
  | Some state -> state
  | None -> startup_desired_state startup

let controller_operations =
  [
    "status"; "status_receiver"; "enable_ephemeral"; "disable_ephemeral";
    "enable"; "disable"; "resolve_persisted_preference"; "start_pairing";
    "pairing_status"; "list_clients"; "revoke_client";
  ]

(* run(): auth-owner invalidation interrupts the operation. *)
let controller_run_decision ~auth_invalidated =
  if auth_invalidated then
    Error (Interrupted, "remote control authentication changed")
  else Ok "operation"

(* ---------- client_tracker.rs ---------- *)

let client_idle_timeout_secs = 10 * 60
let idle_sweep_interval_secs = 30
let transport_event_send_timeout_secs = 5

let message_starts_connection method_ = method_ = "initialize"

let client_is_alive ~now ~last_activity_at =
  now - last_activity_at < client_idle_timeout_secs

(* The relay's own backend_ clients are not live controllers. *)
let is_live_controller ~client_id ~disconnect_cancelled ~now ~last_activity_at =
  (not (starts_with "backend_" client_id))
  && (not disconnect_cancelled)
  && client_is_alive ~now ~last_activity_at

(* begin_client_activity: retried_with_controller resets when no
   live controller remains at the sampled instant. *)
let begin_client_activity ~retried_with_controller ~has_live_controller =
  retried_with_controller && has_live_controller

(* Legacy stream resolution: initialize without stream_id consumes
   the remembered legacy stream (or a fresh one); other events reuse
   it, Ping mints a fresh stream, anything else resolves to the
   empty stream which is dropped. *)
type legacy_stream_decision =
  | Use_stream of string
  | Mint_stream
  | Drop_empty_stream

let resolve_stream_id ~stream_id ~is_initialize ~is_ping ~legacy_stream =
  match stream_id with
  | Some id -> Use_stream id
  | None when is_initialize -> (
      match legacy_stream with Some id -> Use_stream id | None -> Mint_stream)
  | None -> (
      match legacy_stream with
      | Some id -> Use_stream id
      | None -> if is_ping then Mint_stream else Drop_empty_stream)

(* Inbound seq dedupe: a non-initialize replay at or below the last
   delivered seq drops; an initialize replay on a live non-legacy
   stream just refreshes activity; otherwise initialize replaces the
   connection. *)
type inbound_decision =
  | Inbound_forward
  | Inbound_drop_replay
  | Inbound_refresh_only
  | Inbound_replace_connection

let inbound_decision ~is_initialize ~is_legacy ~replacing_live ~seq_id
    ~last_inbound_seq_id =
  let replay =
    match (seq_id, last_inbound_seq_id) with
    | Some seq, Some last -> last >= seq
    | _ -> false
  in
  if replay && not is_initialize then Inbound_drop_replay
  else if replay && (not is_legacy) && replacing_live then
    Inbound_refresh_only
  else if is_initialize then Inbound_replace_connection
  else Inbound_forward

(* Ping: a known client refreshes and pongs Active; an unknown one
   gets a spawned Pong Unknown and is not registered.  Chunk/Ack
   events are no-ops here; ClientClosed closes. *)
type tracker_event_decision =
  | Tracker_forward_message
  | Tracker_noop
  | Tracker_pong_active
  | Tracker_pong_unknown
  | Tracker_close

let tracker_event_decision ~event_type ~known_client =
  match event_type with
  | "client_message" -> Tracker_forward_message
  | "client_message_chunk" | "ack" -> Tracker_noop
  | "ping" -> if known_client then Tracker_pong_active else Tracker_pong_unknown
  | "client_closed" -> Tracker_close
  | _ -> Tracker_noop

let transport_event_names =
  [
    ("ConnectionOpened", "connection_opened");
    ("ConnectionClosed", "connection_closed");
    ("IncomingMessage", "incoming_message");
    ("DaemonShutdown", "daemon_shutdown");
  ]

(* Bookkeeping: a finished writer whose stream was reused by a newer
   connection is ignored. *)
let bookkeep_decision ~current_connection_id ~finished_connection_id =
  current_connection_id = finished_connection_id

(* ---------- host_device.rs ---------- *)

let host_device_kind_header = "x-codex-host-device-kind"
let mac_mini_host_device_kind = "mac_mini"
let host_device_probe_timeout_secs = 2
let host_device_probe_command =
  [ "/usr/sbin/system_profiler"; "-detailLevel"; "mini"; "SPHardwareDataType"; "-json" ]

(* Only the exact first-entry machine_name "Mac mini" qualifies;
   malformed profiles are an error (retryable), missing hardware is
   None. *)
let host_device_kind_of_profile profile =
  match J.parse profile with
  | Error _ -> Error "malformed hardware profile"
  | Ok json -> (
      match J.find "SPHardwareDataType" json with
      | Some (J.Array (first :: _)) ->
          Ok
            (if J.string_field "machine_name" first = Some "Mac mini" then
               Some mac_mini_host_device_kind
             else None)
      | Some (J.Array []) -> Ok None
      | _ -> Error "malformed hardware profile")

let host_device_kind_decision ~is_macos ~probe_ok ~kind =
  if not is_macos then None else if probe_ok then kind else None
