(* Provider sqrequest engine capability frame semantics.

   Scope (COVERAGE long tail: "sqrequest engine speaking the
   four capabilities"): the frame half of the four additive
   engine surfaces. Codex_root_wiring transcribed the
   contracts (timeout knob, --ws proxy+head, client identity,
   HTTP/2+HPACK) and Codex_engine_acceptance the acceptance
   decisions (engine / parent-enforced / fail-closed); this
   module transcribes the NDJSON frame codec that carries
   them and the parent-side executors that produce the same
   observable semantics while an engine does not speak a
   capability: the deadline wheel behind timeout_ms, the
   accept-head validation behind ws_proxy_head, the identity
   presentation plan behind client_identity, and the ALPN /
   settings / GOAWAY codec behind h2_alpn.

   Frame discipline (sqrequest meta line, Codex_transport /
   Codex_wire_plan): one JSON object per line, unknown keys
   ignored by an older engine, which is exactly why sending
   a capability field alone never counts as enforcement.
   Credential-bearing fields (proxy_url, identity material
   references) cross only on the child's stdin, never in
   argv, logs or errors. No process is spawned here and no
   network is touched: executors are pure state machines
   over injected readings. Reuse: Codex_json, the acceptance
   layer, Codex_encoding_utilities SHA-1/base64 for the
   Sec-WebSocket-Accept computation. *)

module J = Codex_json
module U = Codex_encoding_utilities
module R = Codex_root_wiring
module E = Codex_engine_acceptance

(* ================================================================== *)
(* 1. Capability frame envelope                                       *)
(* ================================================================== *)

(* One request frame: the base meta fields the engine speaks
   today plus at most one field group per capability. Groups
   are present only when the caller holds the corresponding
   contract, so a plain request frame is byte-identical to
   today's meta line. *)
type capability_frame = {
  frame_id : int;
  frame_method : string;
  frame_url : string;
  frame_headers : (string * string) list;
  frame_timeout_ms : int option;
  frame_ws_proxy_url : string option;
  frame_ws_no_proxy : string option;
  frame_ws_present_head : bool;
  frame_client_identity : client_identity_ref option;
  frame_http2 : http2_request option;
}

and client_identity_ref = {
  identity_certificate_path : string;
  identity_private_key_path : string;
  identity_https_only : bool;
}

and http2_request = {
  http2_alpn_offer : string list;
  http2_prior_knowledge : bool;
}

let plain_frame ~id ~method_ ~url ~headers =
  { frame_id = id;
    frame_method = method_;
    frame_url = url;
    frame_headers = headers;
    frame_timeout_ms = None;
    frame_ws_proxy_url = None;
    frame_ws_no_proxy = None;
    frame_ws_present_head = false;
    frame_client_identity = None;
    frame_http2 = None }

let frame_to_json frame =
  let optional name value =
    match value with None -> [] | Some value -> [ (name, value) ]
  in
  J.obj
    ([ ("id", J.int frame.frame_id);
       ("method", J.str frame.frame_method);
       ("url", J.str frame.frame_url);
       ( "headers",
         J.obj
           (List.map
              (fun (name, value) -> (name, J.str value))
              frame.frame_headers) ) ]
     @ optional "timeout_ms"
         (Option.map J.int frame.frame_timeout_ms)
     @ optional "proxy_url"
         (Option.map J.str frame.frame_ws_proxy_url)
     @ optional "no_proxy" (Option.map J.str frame.frame_ws_no_proxy)
     @ (if frame.frame_ws_present_head then
          [ ("present_head", J.bool true) ]
        else [])
     @ (match frame.frame_client_identity with
        | None -> []
        | Some identity ->
            [ ( "client_identity",
                J.obj
                  [ ( "certificate_path",
                      J.str identity.identity_certificate_path );
                    ( "private_key_path",
                      J.str identity.identity_private_key_path );
                    ( "https_only",
                      J.bool identity.identity_https_only ) ] ) ])
     @ (match frame.frame_http2 with
        | None -> []
        | Some http2 ->
            [ ( "http2",
                J.obj
                  [ ( "alpn_offer",
                      J.arr (List.map J.str http2.http2_alpn_offer) );
                    ( "prior_knowledge",
                      J.bool http2.http2_prior_knowledge ) ] ) ]))

let frame_to_line frame = J.to_string (frame_to_json frame)

(* Decode keeps unknown keys by name: an engine that does
   not know a capability ignores its group, and the parent
   learns that only from the capability probe, never from
   silence on one request. *)
type decoded_frame = {
  decoded_frame : capability_frame;
  decoded_unknown_keys : string list;
}

let frame_known_keys =
  [ "id"; "method"; "url"; "headers"; "timeout_ms"; "proxy_url";
    "no_proxy"; "present_head"; "client_identity"; "http2" ]

let frame_of_json json =
  match
    ( J.get_int "id" json,
      J.get_string "method" json,
      J.get_string "url" json )
  with
  | Some id, Some method_, Some url ->
      let headers =
        match J.get "headers" json with
        | Some (J.Obj fields) ->
            List.filter_map
              (fun (name, value) ->
                match value with
                | J.Str text -> Some (name, text)
                | _ -> None)
              fields
        | _ -> []
      in
      let identity =
        match J.get "client_identity" json with
        | Some group -> (
            match
              ( J.get_string "certificate_path" group,
                J.get_string "private_key_path" group )
            with
            | Some certificate_path, Some private_key_path ->
                Some
                  { identity_certificate_path = certificate_path;
                    identity_private_key_path = private_key_path;
                    identity_https_only =
                      Option.value
                        (J.get_bool "https_only" group)
                        ~default:true }
            | _ -> None)
        | None -> None
      in
      let http2 =
        match J.get "http2" json with
        | Some group ->
            let offer =
              match J.get_list "alpn_offer" group with
              | Some items -> List.filter_map J.as_string items
              | None -> []
            in
            Some
              { http2_alpn_offer = offer;
                http2_prior_knowledge =
                  Option.value
                    (J.get_bool "prior_knowledge" group)
                    ~default:false }
        | None -> None
      in
      let unknown_keys =
        match json with
        | J.Obj fields ->
            List.filter_map
              (fun (name, _) ->
                if List.mem name frame_known_keys then None
                else Some name)
              fields
        | _ -> []
      in
      Some
        { decoded_frame =
            { frame_id = id;
              frame_method = method_;
              frame_url = url;
              frame_headers = headers;
              frame_timeout_ms = J.get_int "timeout_ms" json;
              frame_ws_proxy_url = J.get_string "proxy_url" json;
              frame_ws_no_proxy = J.get_string "no_proxy" json;
              frame_ws_present_head =
                Option.value (J.get_bool "present_head" json)
                  ~default:false;
              frame_client_identity = identity;
              frame_http2 = http2 };
          decoded_unknown_keys = unknown_keys }
  | _ -> None

let frame_of_line line =
  match J.of_string line with
  | Ok json -> frame_of_json json
  | Error _ -> None

(* Which capabilities a frame exercises, in probe order. A
   frame that exercises a capability the engine does not
   advertise is governed by the acceptance decision for that
   feature, evaluated before the frame is written. *)
let frame_capabilities frame =
  (if frame.frame_timeout_ms <> None then [ E.Feature_timeout_ms ]
   else [])
  @ (if frame.frame_ws_proxy_url <> None || frame.frame_ws_present_head
     then [ E.Feature_ws_proxy_head ]
     else [])
  @ (if frame.frame_client_identity <> None then
       [ E.Feature_client_identity ]
     else [])
  @ (if frame.frame_http2 <> None then [ E.Feature_h2_alpn ]
     else [])

type frame_admission =
  | Frame_admitted
  | Frame_admitted_parent_enforced of E.engine_feature list
  | Frame_refused of string

let frame_admission caps frame ~scheme =
  let decisions =
    List.map
      (fun feature ->
        let decision =
          match feature with
          | E.Feature_timeout_ms -> E.timeout_acceptance caps
          | E.Feature_ws_proxy_head ->
              E.ws_acceptance caps
                ~proxied:(frame.frame_ws_proxy_url <> None)
          | E.Feature_client_identity ->
              E.client_identity_acceptance caps ~identity_held:true
                ~scheme
          | E.Feature_h2_alpn ->
              let prior_knowledge =
                match frame.frame_http2 with
                | Some http2 -> http2.http2_prior_knowledge
                | None -> false
              in
              E.h2_acceptance caps ~prior_knowledge
        in
        (feature, decision))
      (frame_capabilities frame)
  in
  let refused =
    List.find_map
      (fun (_, decision) ->
        match decision with
        | E.Accept_fail_closed message -> Some message
        | _ -> None)
      decisions
  in
  match refused with
  | Some message -> Frame_refused message
  | None ->
      let parent_enforced =
        List.filter_map
          (fun (feature, decision) ->
            match decision with
            | E.Accept_parent_enforced -> Some feature
            | _ -> None)
          decisions
      in
      if parent_enforced = [] then Frame_admitted
      else Frame_admitted_parent_enforced parent_enforced

(* ================================================================== *)
(* 2. timeout_ms parent enforcement: the deadline wheel               *)
(* ================================================================== *)

(* Parent enforcement arms one deadline per in-flight frame.
   Host mode expiry sends the cancel frame and synthesizes
   the timeout error itself (the host emits no end/error for
   a cancelled id); one-shot expiry kills the child. The
   synthesized error classifies is_timeout, never a generic
   transport failure, and a response that arrives after
   expiry is discarded by id. Deadlines are monotonic
   readings supplied by the caller. *)
type deadline_entry = {
  deadline_id : int;
  deadline_at_ms : int64;
  deadline_shape : R.timeout_shape;
}

type deadline_wheel = { wheel_entries : deadline_entry list }

let empty_wheel = { wheel_entries = [] }

let wheel_arm wheel entry =
  let entries =
    entry
    :: List.filter
         (fun existing -> existing.deadline_id <> entry.deadline_id)
         wheel.wheel_entries
  in
  { wheel_entries =
      List.sort
        (fun left right ->
          Int64.compare left.deadline_at_ms right.deadline_at_ms)
        entries }

let wheel_disarm wheel id =
  { wheel_entries =
      List.filter
        (fun entry -> entry.deadline_id <> id)
        wheel.wheel_entries }

let wheel_next_deadline wheel =
  match wheel.wheel_entries with
  | [] -> None
  | entry :: _ -> Some entry.deadline_at_ms

type expiry_action =
  | Expire_cancel_frame of int (* host mode *)
  | Expire_kill_child of int (* one-shot mode *)

let wheel_expire wheel ~now_ms ~host_mode =
  let expired, remaining =
    List.partition
      (fun entry -> entry.deadline_at_ms <= now_ms)
      wheel.wheel_entries
  in
  ( { wheel_entries = remaining },
    List.map
      (fun entry ->
        if host_mode then Expire_cancel_frame entry.deadline_id
        else Expire_kill_child entry.deadline_id)
      expired )

let cancel_frame_line id =
  J.to_string
    (J.obj [ ("cancel", J.bool true); ("id", J.int id) ])

(* The synthesized timeout error line, shaped like an engine
   error frame so downstream classification is one path. *)
let timeout_error_line id =
  J.to_string
    (J.obj
       [ ("id", J.int id);
         ("error", J.str "request timed out");
         ("error_kind", J.str "timeout") ])

let remaining_budget_ms ~deadline_at_ms ~now_ms =
  let remaining = Int64.sub deadline_at_ms now_ms in
  if remaining < 0L then 0L else remaining

(* ================================================================== *)
(* 3. ws_proxy_head parent enforcement: accept-head validation        *)
(* ================================================================== *)

(* Sec-WebSocket-Accept = base64(sha1(key + GUID)). The GUID
   is the RFC 6455 constant upstream tungstenite uses. *)
let websocket_accept_guid = "258EAFA5-E914-47DA-95CA-C5AB0DC85B11"

let websocket_accept_key client_key =
  let digest = U.sha1 (client_key ^ websocket_accept_guid) in
  let encoded = U.base64url_encode digest in
  let translated =
    String.map
      (fun char ->
        if char = '-' then '+' else if char = '_' then '/' else char)
      encoded
  in
  match String.length translated mod 4 with
  | 2 -> translated ^ "=="
  | 3 -> translated ^ "="
  | _ -> translated

type head_verdict =
  | Head_accepted
  | Head_rejected_status of int
  | Head_invalid_accept
  | Head_not_presented (* engine without the extension *)

let head_header headers name =
  let wanted = String.lowercase_ascii name in
  List.find_map
    (fun (key, value) ->
      if String.lowercase_ascii key = wanted then Some value
      else None)
    headers

let head_headers_all headers name =
  let wanted = String.lowercase_ascii name in
  List.filter_map
    (fun (key, value) ->
      if String.lowercase_ascii key = wanted then Some value
      else None)
    headers

(* Validation order upstream: status first (101 accepts,
   anything else is a rejected upgrade whose head still
   feeds cookie storage), then on a 101 the upgrade tokens
   and the accept key: tungstenite requires Connection to
   carry the Upgrade token and Upgrade to carry the
   websocket token (comma lists, case-insensitive), not
   just a correct Sec-WebSocket-Accept. *)
let head_has_token headers name token =
  List.exists
    (fun value ->
      List.exists
        (fun part ->
          String.lowercase_ascii (String.trim part) = token)
        (String.split_on_char ',' value))
    (head_headers_all headers name)

let validate_accept_head ~client_key ~status ~headers =
  match status with
  | None -> Head_not_presented
  | Some 101 -> (
      match head_header headers "sec-websocket-accept" with
      | Some presented
        when String.trim presented
             = websocket_accept_key client_key
             && head_has_token headers "connection" "upgrade"
             && head_has_token headers "upgrade" "websocket" ->
          Head_accepted
      | _ -> Head_invalid_accept)
  | Some other -> Head_rejected_status other

(* Cookie storage from the head fires on accepted AND
   rejected upgrades; each Set-Cookie keeps its first
   name=value pair and its attributes verbatim for the jar. *)
type stored_cookie = {
  cookie_name : string;
  cookie_value : string;
  cookie_attributes : string list;
}

let parse_set_cookie header =
  let parts =
    List.map String.trim (String.split_on_char ';' header)
  in
  match parts with
  | [] -> None
  | first :: attributes -> (
      match String.index_opt first '=' with
      | None -> None
      | Some index ->
          Some
            { cookie_name = String.sub first 0 index;
              cookie_value =
                String.sub first (index + 1)
                  (String.length first - index - 1);
              cookie_attributes = attributes })

let cookies_from_head headers =
  List.filter_map parse_set_cookie
    (head_headers_all headers "set-cookie")

(* Routing affinity is extracted from the accepted head only;
   a rejected upgrade never pins affinity. *)
let affinity_from_head ~verdict ~headers ~header_name =
  match verdict with
  | Head_accepted -> head_header headers header_name
  | Head_rejected_status _ | Head_invalid_accept
  | Head_not_presented ->
      None

(* ================================================================== *)
(* 4. client_identity presentation plan                               *)
(* ================================================================== *)

(* The identity crosses the frame as file references, never
   key bytes. Presentation happens only when the server
   requests a certificate during the handshake; holding an
   identity the server never asks for sends nothing, and a
   request with no identity held proceeds anonymously unless
   policy required one. Plain http with an identity is
   refused before capability is consulted (https_only). *)
type identity_presentation =
  | Present_identity
  | Present_nothing_not_requested
  | Present_nothing_not_held
  | Refuse_plain_http_identity
  | Refuse_engine_inexpressible

let identity_presentation caps ~identity_held ~scheme
    ~certificate_requested =
  if not identity_held then Present_nothing_not_held
  else if scheme <> "https" then Refuse_plain_http_identity
  else if not (E.engine_supports caps E.Feature_client_identity)
  then Refuse_engine_inexpressible
  else if certificate_requested then Present_identity
  else Present_nothing_not_requested

(* PEM block splitting for the certificate chain the engine
   loads: blocks keep file order (leaf first), labels are
   the BEGIN/END markers, and a mismatched or unterminated
   block is a load error naming the block index, never a
   silently shortened chain. *)
type pem_block = { pem_label : string; pem_body : string }

let pem_split text =
  let lines = String.split_on_char '\n' text in
  let begins line =
    let prefix = "-----BEGIN " in
    String.length line > String.length prefix
    && String.sub line 0 (String.length prefix) = prefix
  in
  let ends line =
    let prefix = "-----END " in
    String.length line > String.length prefix
    && String.sub line 0 (String.length prefix) = prefix
  in
  let label_of line =
    let trimmed = String.trim line in
    let without_dashes =
      String.concat ""
        (List.filter
           (fun part -> part <> "")
           (String.split_on_char '-' trimmed))
    in
    match String.split_on_char ' ' without_dashes with
    | _ :: rest -> String.concat " " rest
    | [] -> ""
  in
  let rec go blocks current = function
    | [] -> (
        match current with
        | None -> Ok (List.rev blocks)
        | Some (label, _) ->
            Error ("unterminated PEM block: " ^ label))
    | line :: rest -> (
        match current with
        | None ->
            if begins line then
              go blocks (Some (label_of line, [])) rest
            else go blocks None rest
        | Some (label, body) ->
            if ends line then
              if label_of line = label then
                go
                  ({ pem_label = label;
                     pem_body =
                       String.concat "\n" (List.rev body) }
                   :: blocks)
                  None rest
              else
                Error
                  ("mismatched PEM END label: " ^ label_of line)
            else go blocks (Some (label, line :: body)) rest)
  in
  go [] None lines

let identity_chain_labels blocks =
  List.map (fun block -> block.pem_label) blocks

(* ================================================================== *)
(* 5. h2_alpn codec: ALPN selection, SETTINGS, PING, GOAWAY           *)
(* ================================================================== *)

(* ALPN offer order is preference order. Upstream macOS
   rustls offers h2 first; the engine today offers http/1.1
   only, so absence of the capability degrades to http/1.1
   exactly as non-macOS upstream does. Prior knowledge
   (h2c) skips ALPN and the connection preface is sent
   immediately; it never degrades. *)
let alpn_select ~offer ~server_supported =
  List.find_opt
    (fun protocol -> List.mem protocol server_supported)
    offer

type negotiated_protocol =
  | Negotiated_h2
  | Negotiated_http11
  | Negotiated_prior_knowledge_h2c
  | Negotiated_none

let negotiate_protocol caps ~prior_knowledge ~server_supported =
  if prior_knowledge then Negotiated_prior_knowledge_h2c
  else
    let offer =
      if E.engine_supports caps E.Feature_h2_alpn then
        [ "h2"; "http/1.1" ]
      else [ "http/1.1" ]
    in
    match alpn_select ~offer ~server_supported with
    | Some "h2" -> Negotiated_h2
    | Some "http/1.1" -> Negotiated_http11
    | _ -> Negotiated_none

(* Client connection preface and frame header: 24-byte magic,
   then 9-byte headers (24-bit length, type, flags, 31-bit
   stream id). *)
let h2_client_preface = "PRI * HTTP/2.0\r\n\r\nSM\r\n\r\n"

let h2_frame_header ~length ~frame_type ~flags ~stream_id =
  String.init 9 (fun index ->
      Char.chr
        (match index with
         | 0 -> (length lsr 16) land 0xff
         | 1 -> (length lsr 8) land 0xff
         | 2 -> length land 0xff
         | 3 -> frame_type land 0xff
         | 4 -> flags land 0xff
         | 5 -> (stream_id lsr 24) land 0x7f
         | 6 -> (stream_id lsr 16) land 0xff
         | 7 -> (stream_id lsr 8) land 0xff
         | _ -> stream_id land 0xff))

type h2_frame = {
  h2_length : int;
  h2_type : int;
  h2_flags : int;
  h2_stream_id : int;
  h2_payload : string;
}

let h2_decode_frame buffer =
  if String.length buffer < 9 then None
  else
    let byte index = Char.code buffer.[index] in
    let length =
      (byte 0 lsl 16) lor (byte 1 lsl 8) lor byte 2
    in
    if String.length buffer < 9 + length then None
    else
      Some
        ( { h2_length = length;
            h2_type = byte 3;
            h2_flags = byte 4;
            h2_stream_id =
              ((byte 5 land 0x7f) lsl 24)
              lor (byte 6 lsl 16) lor (byte 7 lsl 8) lor byte 8;
            h2_payload = String.sub buffer 9 length },
          String.sub buffer (9 + length)
            (String.length buffer - 9 - length) )

(* SETTINGS identifiers: HEADER_TABLE_SIZE=1 ENABLE_PUSH=2
   MAX_CONCURRENT_STREAMS=3 INITIAL_WINDOW_SIZE=4
   MAX_FRAME_SIZE=5 MAX_HEADER_LIST_SIZE=6. An ACK carries
   flag 0x1 and no payload; a SETTINGS frame on a non-zero
   stream or with a payload not a multiple of 6 is a
   connection error PROTOCOL_ERROR. *)
let h2_settings_ack =
  h2_frame_header ~length:0 ~frame_type:4 ~flags:1 ~stream_id:0

let h2_settings_encode settings =
  let payload =
    String.concat ""
      (List.map
         (fun (identifier, value) ->
           String.init 6 (fun index ->
               Char.chr
                 (match index with
                  | 0 -> (identifier lsr 8) land 0xff
                  | 1 -> identifier land 0xff
                  | 2 -> (value lsr 24) land 0xff
                  | 3 -> (value lsr 16) land 0xff
                  | 4 -> (value lsr 8) land 0xff
                  | _ -> value land 0xff)))
         settings)
  in
  h2_frame_header ~length:(String.length payload) ~frame_type:4
    ~flags:0 ~stream_id:0
  ^ payload

let h2_settings_decode frame =
  if frame.h2_type <> 4 || frame.h2_stream_id <> 0 then
    Error "SETTINGS on non-zero stream"
  else if frame.h2_flags land 1 = 1 then
    if frame.h2_length = 0 then Ok []
    else Error "SETTINGS ACK with payload"
  else if frame.h2_length mod 6 <> 0 then
    Error "SETTINGS length not a multiple of 6"
  else
    let count = frame.h2_length / 6 in
    Ok
      (List.init count (fun index ->
           let offset = index * 6 in
           let byte at = Char.code frame.h2_payload.[offset + at] in
           ( (byte 0 lsl 8) lor byte 1,
             (byte 2 lsl 24) lor (byte 3 lsl 16)
             lor (byte 4 lsl 8) lor byte 5 )))

(* PING is 8 opaque bytes on stream 0; the ACK echoes them
   with flag 0x1. GOAWAY carries last-stream-id and an error
   code; streams above the last id may be retried. *)
let h2_ping_encode ~ack opaque =
  h2_frame_header ~length:8 ~frame_type:6
    ~flags:(if ack then 1 else 0)
    ~stream_id:0
  ^ opaque

let h2_goaway_encode ~last_stream_id ~error_code ~debug =
  let payload =
    String.init 8 (fun index ->
        Char.chr
          (match index with
           | 0 -> (last_stream_id lsr 24) land 0x7f
           | 1 -> (last_stream_id lsr 16) land 0xff
           | 2 -> (last_stream_id lsr 8) land 0xff
           | 3 -> last_stream_id land 0xff
           | 4 -> (error_code lsr 24) land 0xff
           | 5 -> (error_code lsr 16) land 0xff
           | 6 -> (error_code lsr 8) land 0xff
           | _ -> error_code land 0xff))
    ^ debug
  in
  h2_frame_header ~length:(String.length payload) ~frame_type:7
    ~flags:0 ~stream_id:0
  ^ payload

let h2_goaway_decode frame =
  if frame.h2_type <> 7 || frame.h2_length < 8 then None
  else
    let byte index = Char.code frame.h2_payload.[index] in
    Some
      ( ((byte 0 land 0x7f) lsl 24)
        lor (byte 1 lsl 16) lor (byte 2 lsl 8) lor byte 3,
        (byte 4 lsl 24) lor (byte 5 lsl 16) lor (byte 6 lsl 8)
        lor byte 7,
        String.sub frame.h2_payload 8 (frame.h2_length - 8) )

let h2_error_name = function
  | 0 -> "NO_ERROR"
  | 1 -> "PROTOCOL_ERROR"
  | 2 -> "INTERNAL_ERROR"
  | 3 -> "FLOW_CONTROL_ERROR"
  | 4 -> "SETTINGS_TIMEOUT"
  | 5 -> "STREAM_CLOSED"
  | 6 -> "FRAME_SIZE_ERROR"
  | 7 -> "REFUSED_STREAM"
  | 8 -> "CANCEL"
  | 9 -> "COMPRESSION_ERROR"
  | 10 -> "CONNECT_ERROR"
  | 11 -> "ENHANCE_YOUR_CALM"
  | 12 -> "INADEQUATE_SECURITY"
  | 13 -> "HTTP_1_1_REQUIRED"
  | _ -> "UNKNOWN_ERROR"

(* ================================================================== *)
(* 6. Response and error frame classification                         *)
(* ================================================================== *)

(* Engine response lines: head (status + pair-form headers
   when the head extension fires), chunk, end, error.
   Classification feeds the same is_timeout / is_policy /
   status predicates upstream error mapping consumes. *)
type response_frame =
  | Response_head of {
      status : int;
      headers : (string * string) list;
    }
  | Response_chunk of string
  | Response_end
  | Response_error of { message : string; kind : string }
  | Response_unknown of string list

let response_frame_of_json json =
  match J.get_string "error" json with
  | Some message ->
      Response_error
        { message;
          kind =
            Option.value (J.get_string "error_kind" json)
              ~default:"transport" }
  | None -> (
      match J.get_int "status" json with
      | Some status ->
          let headers =
            match J.get_list "headers" json with
            | Some pairs ->
                List.filter_map
                  (fun pair ->
                    match pair with
                    | J.Arr [ J.Str name; J.Str value ] ->
                        Some (name, value)
                    | _ -> None)
                  pairs
            | None -> []
          in
          Response_head { status; headers }
      | None -> (
          match J.get_string "chunk" json with
          | Some chunk -> Response_chunk chunk
          | None ->
              if J.get_bool "end" json = Some true then Response_end
              else
                Response_unknown
                  (match json with
                   | J.Obj fields -> List.map fst fields
                   | _ -> [])))

let error_frame_is_timeout = function
  | Response_error { kind = "timeout"; _ } -> true
  | _ -> false

let error_frame_is_policy = function
  | Response_error { kind = "policy"; _ } -> true
  | _ -> false

(* Capability session: probe once per host generation, admit
   frames against the probed set, reset on restart. This is
   the composition the integrator binds at the root; the
   state itself is Codex_engine_acceptance's. *)
type capability_session = {
  session_state : E.capability_state;
  session_wheel : deadline_wheel;
}

let new_session =
  { session_state = E.Caps_unprobed; session_wheel = empty_wheel }

let session_on_probe session line =
  { session with
    session_state = E.capability_state_on_probe_response line }

let session_on_restart session =
  { session_state =
      E.capability_state_on_host_restart session.session_state;
    session_wheel = empty_wheel }

let session_admit session frame ~scheme =
  frame_admission
    (E.capabilities_of_state session.session_state)
    frame ~scheme

(* Precision checks, registered not executed this round. *)
let engine_capability_frames_checks =
  [ ( "plain frame round trip",
      match
        frame_of_line
          (frame_to_line
             (plain_frame ~id:1 ~method_:"GET"
                ~url:"https://example.invalid" ~headers:[]))
      with
      | Some decoded -> decoded.decoded_frame.frame_id = 1
      | None -> false );
    ( "websocket accept known vector",
      websocket_accept_key "dGhlIHNhbXBsZSBub25jZQ=="
      = "s3pPLMBiTxaQ9kYGzzhZRbK+xOo=" );
    ( "wheel expiry order",
      let wheel =
        wheel_arm
          (wheel_arm empty_wheel
             { deadline_id = 2;
               deadline_at_ms = 200L;
               deadline_shape = R.Timeout_request_head })
          { deadline_id = 1;
            deadline_at_ms = 100L;
            deadline_shape = R.Timeout_request_head }
      in
      snd (wheel_expire wheel ~now_ms:150L ~host_mode:true)
      = [ Expire_cancel_frame 1 ] );
    ( "settings round trip",
      match h2_decode_frame (h2_settings_encode [ (3, 100) ]) with
      | Some (frame, "") -> h2_settings_decode frame = Ok [ (3, 100) ]
      | _ -> false );
    ( "goaway round trip",
      match
        h2_decode_frame
          (h2_goaway_encode ~last_stream_id:5 ~error_code:7
             ~debug:"")
      with
      | Some (frame, "") -> h2_goaway_decode frame = Some (5, 7, "")
      | _ -> false );
    ( "preface length", String.length h2_client_preface = 24 );
    ( "cookie parse",
      parse_set_cookie "session=abc; Path=/; HttpOnly"
      = Some
          { cookie_name = "session";
            cookie_value = "abc";
            cookie_attributes = [ "Path=/"; "HttpOnly" ] } ) ]

let engine_capability_frames_checks_pass =
  List.for_all snd engine_capability_frames_checks
