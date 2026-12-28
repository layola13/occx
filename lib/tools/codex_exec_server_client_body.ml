(* Live exec-server client/remote body semantics, round
   16 (tools side). Rounds 9/13 transcribed the server
   object layer, dispatcher and fs/process handlers;
   this module transcribes the client and remote-relay
   bodies item by item: client.rs timeouts/caps and
   process-event reorder buffer, client/{accepted,
   connection_failure,http_response_body_stream,
   network_policy_audit,route_aware_http_client,
   rpc_http_client}.rs, noise_channel.rs,
   noise_relay/{message_framing,admission,
   ordered_ciphertext}.rs, environment_registry.rs,
   environment_provider.rs, remote/{reconnect_backoff,
   registration_retry,connection_diagnostics,direct}.rs
   decisions, forward.rs constants. Nothing is dialed,
   registered or decrypted here (hard rule to
   2026-12-24 07:36 CST): framing, ordering, admission
   and retry bodies are executable over injected bytes;
   Noise crypto itself (clatter hybrid IK) stays host
   injection behind the transcribed state order.

   ococ reuse (copy-style, no ocaml_opencode_lib link):
   Codex_http_client_tls_body URL/policy vocabulary,
   Codex_fs_helper_image_codec_body base64, Codex_exec_server_transport
   session constants, Codex_exec_server_surface method
   table reused unchanged. ococ browser_rpc/mcp shapes
   are opencode semantics and are not reused. Key
   material below is length/suite/redaction only. *)

module Http_client = Codex_http_client_tls_body
module Fs_image = Codex_fs_helper_image_codec_body
module Live_server = Codex_exec_server_transport

(* ============================================================ *)
(* 1. client.rs constants + process-event reorder buffer        *)
(* ============================================================ *)

let connect_timeout_secs = 10
let initialize_timeout_secs = 10
let environment_info_timeout_secs = 30
let environment_status_timeout_secs = 10
let stop_reply_timeout_secs = 10
let process_event_channel_capacity = 256
let process_event_retained_bytes = 1024 * 1024
let max_pending_process_events = 256
let max_pending_process_event_bytes = 1024 * 1024

let environment_connection_retired_message =
  "exec-server environment connection was retired"

(* Reorder buffer admission: an event that closes the
   sequence gap is exempt from the entry-count cap, but
   never from the per-event byte cap; buffered bytes
   over the cap reject only non-gap-closing events. *)
type pending_event_decision =
  | Pending_accept
  | Pending_reject_entries
  | Pending_reject_event_bytes
  | Pending_reject_buffer_bytes

let pending_event_decision ~closes_gap ~pending_len ~event_bytes
    ~pending_bytes =
  if (not closes_gap) && pending_len >= max_pending_process_events
  then Pending_reject_entries
  else if event_bytes > max_pending_process_event_bytes then
    Pending_reject_event_bytes
  else if
    (not closes_gap)
    && pending_bytes > max_pending_process_event_bytes
  then Pending_reject_buffer_bytes
  else Pending_accept

let pending_event_error = function
  | Pending_accept -> None
  | Pending_reject_entries ->
      Some
        (Printf.sprintf
           "process event reorder buffer exceeds %d entries"
           max_pending_process_events)
  | Pending_reject_event_bytes ->
      Some
        (Printf.sprintf "process event exceeds %d bytes"
           max_pending_process_event_bytes)
  | Pending_reject_buffer_bytes ->
      Some
        (Printf.sprintf
           "process event reorder buffer exceeds %d bytes"
           max_pending_process_event_bytes)

(* Client semaphore budgets wired at construction:
   queued HTTP body bytes, open files, inbound RPC
   server calls. *)
let client_semaphore_budgets ~max_open_files
    ~max_in_flight_server_calls =
  [ ("http_body_stream_byte_budget", 16 * 1024 * 1024);
    ("file_open_slots", max_open_files);
    ("rpc_inbound_request_slots", max_in_flight_server_calls) ]

(* ============================================================ *)
(* 2. client/connection_failure.rs                              *)
(* ============================================================ *)

type connection_failure =
  | Failure_disconnected of string
  | Failure_policy of Http_client.network_policy_denied
  | Failure_registry_auth of string

let connection_failure_display = function
  | Failure_disconnected message -> message
  | Failure_policy denied ->
      Http_client.network_policy_denied_display denied
  | Failure_registry_auth message ->
      "environment registry authentication error: " ^ message

(* application_network_policy_denial extraction: only
   ConnectionAttempt (recursive), ApplicationNetworkPolicy,
   registry-request Policy errors, and websocket connect
   sources carry a denial; every other variant is None,
   including registry HTTP/config/auth errors. *)
type exec_error_shape =
  | Shape_connection_attempt of exec_error_shape
  | Shape_application_network_policy of
      Http_client.network_policy_denied
  | Shape_registry_request_policy of
      Http_client.network_policy_denied
  | Shape_registry_request_other
  | Shape_websocket_connect of
      Http_client.network_policy_denied option
  | Shape_other

let rec application_network_policy_denial = function
  | Shape_connection_attempt inner ->
      application_network_policy_denial inner
  | Shape_application_network_policy denied -> Some denied
  | Shape_registry_request_policy denied -> Some denied
  | Shape_websocket_connect denial -> denial
  | Shape_registry_request_other | Shape_other -> None

(* can_retry_connection_attempt: a policy denial is
   always retryable (policy may be republished), plus
   the recovery module's retryable set. *)
let can_retry_connection_attempt shape ~recovery_retryable =
  application_network_policy_denial shape <> None
  || recovery_retryable

(* ============================================================ *)
(* 3. client/http_response_body_stream.rs                       *)
(* ============================================================ *)

let max_queued_http_body_bytes = 16 * 1024 * 1024
let http_body_delta_channel_capacity = 256

(* MAX_ENCODED_HTTP_BODY_DELTA_BYTES =
   div_ceil(MAX_HTTP_BODY_DELTA_BYTES, 3) * 4; the
   encoded check runs before the decoded check so an
   oversized base64 delta is rejected without decoding. *)
let max_encoded_http_body_delta_bytes max_delta =
  ((max_delta + 2) / 3) * 4

type body_delta_decision =
  | Delta_accept of int (* decoded bytes charged *)
  | Delta_reject_encoded
  | Delta_reject_decoded
  | Delta_reject_queued

let body_delta_decision ~max_delta ~encoded_len ~decoded_len
    ~queued_bytes =
  if encoded_len > max_encoded_http_body_delta_bytes max_delta then
    Delta_reject_encoded
  else if decoded_len > max_delta then Delta_reject_decoded
  else if queued_bytes + decoded_len > max_queued_http_body_bytes
  then Delta_reject_queued
  else Delta_accept decoded_len

let body_delta_error ~max_delta = function
  | Delta_accept _ -> None
  | Delta_reject_encoded | Delta_reject_decoded ->
      Some
        (Printf.sprintf "http response body delta exceeds %d bytes"
           max_delta)
  | Delta_reject_queued ->
      Some
        (Printf.sprintf "queued body deltas exceed %d bytes"
           max_queued_http_body_bytes)

(* Stream lifecycle: local streams wrap the response,
   remote streams register by request id; cancel_on
   arms cancellation, recv yields chunks then None,
   fail_all drains every registered stream with one
   message, registration guard disarms on clean finish
   so drop does not fail the stream. *)
type body_stream_state =
  | Stream_open
  | Stream_cancelled
  | Stream_failed of string
  | Stream_finished

let body_stream_recv state chunk =
  match state with
  | Stream_open -> (
      match chunk with
      | Some bytes -> (Stream_open, Ok (Some bytes))
      | None -> (Stream_finished, Ok None))
  | Stream_cancelled -> (Stream_cancelled, Ok None)
  | Stream_failed message -> (Stream_failed message, Error message)
  | Stream_finished -> (Stream_finished, Ok None)

(* ============================================================ *)
(* 4. client/route_aware_http_client.rs                         *)
(* ============================================================ *)

(* Executor environment variables a delegated
   http/request header may never read, compared
   case-insensitively. Names only; values never enter
   this module. *)
let http_header_env_denylist =
  [ "CODEX_EXEC_SERVER_NOISE_AUTH_TOKEN";
    "OPENAI_FEDERATION_RULE_ID";
    "OPENAI_IDENTITY_TOKEN_FILE";
    "OPENAI_WORKLOAD_IDENTITY_CONTEXT";
    "OPENAI_API_KEY";
    "CODEX_GUARDIAN_DECISIONS_API_KEY";
    "CODEX_API_KEY";
    "CODEX_ACCESS_TOKEN";
    "CODEX_CONNECTORS_TOKEN";
    "AWS_ACCESS_KEY_ID";
    "AWS_SECRET_ACCESS_KEY";
    "AWS_SESSION_TOKEN";
    "AZURE_CLIENT_SECRET";
    "AZURE_FEDERATED_TOKEN_FILE";
    "GOOGLE_APPLICATION_CREDENTIALS" ]

let header_env_denied env_var =
  List.exists
    (fun denied ->
      String.lowercase_ascii denied
      = String.lowercase_ascii env_var)
    http_header_env_denylist

type http_header_input = {
  name : string;
  value : string;
  value_env_var : string option;
}

(* build_headers: name validated first; env-backed
   values check denylist, presence, non-emptiness, then
   concatenate literal prefix + env value; final value
   validated as a header value; duplicates append. *)
let build_http_headers headers env =
  let rec go acc = function
    | [] -> Ok (List.rev acc)
    | header :: rest -> (
        let name_ok =
          header.name <> ""
          && String.for_all
               (fun c ->
                 let code = Char.code c in
                 code > 32 && code < 127
                 && not (String.contains "()<>@,;:\\\"/[]?={}" c))
               header.name
        in
        if not name_ok then
          Error
            (Printf.sprintf "http/request header name is invalid: %s"
               header.name)
        else
          match header.value_env_var with
          | Some env_var when header_env_denied env_var ->
              Error
                (Printf.sprintf
                   "http/request header %s cannot use executor \
                    environment variable %s"
                   header.name env_var)
          | Some env_var -> (
              match List.assoc_opt env_var env with
              | None ->
                  Error
                    (Printf.sprintf
                       "http/request header %s requires executor \
                        environment variable %s"
                       header.name env_var)
              | Some "" ->
                  Error
                    (Printf.sprintf
                       "http/request header %s requires a \
                        non-empty executor environment variable %s"
                       header.name env_var)
              | Some env_value ->
                  go
                    ((header.name, header.value ^ env_value) :: acc)
                    rest)
          | None -> go ((header.name, header.value) :: acc) rest)
  in
  go [] headers

(* run() validation order: method, URL parse, scheme
   http/https, headers, body, timeout; send errors are
   internal_error "http/request failed: ...", body read
   errors "failed to read http/request response body:
   ...". Request-id summary is recorded only when the
   FINAL response URL is a supported OpenAI URL. *)
let http_request_scheme_decision scheme =
  if scheme = "http" || scheme = "https" then Ok ()
  else
    Error
      (Printf.sprintf
         "http/request only supports http and https URLs, got %s"
         scheme)

let http_request_send_error message =
  "http/request failed: " ^ message

let http_request_body_error message =
  "failed to read http/request response body: " ^ message

let record_request_ids_for_response_url url =
  Http_client.is_openai_api_url url

(* stream_body: seq starts at 1, chunks split at
   MAX_HTTP_BODY_DELTA_BYTES, a failed delta send stops
   silently, stream error sends a terminal done delta
   carrying the error, clean end sends done with no
   error. The non-streaming path forces
   stream_response=false; streaming without a pending
   stream is a protocol error. *)
let body_delta_seq_start = 1

let stream_missing_error =
  "http request stream did not return a response body stream"

type body_delta = {
  seq : int;
  delta_len : int;
  done_ : bool;
  error : string option;
}

let chunk_body_deltas ~max_delta ~start_seq chunk_lens =
  let seq = ref start_seq in
  let deltas = ref [] in
  List.iter
    (fun len ->
      let remaining = ref len in
      while !remaining > 0 do
        let take = min max_delta !remaining in
        deltas :=
          { seq = !seq; delta_len = take; done_ = false; error = None }
          :: !deltas;
        incr seq;
        remaining := !remaining - take
      done)
    chunk_lens;
  (List.rev !deltas, !seq)

let terminal_body_delta ~seq error =
  { seq; delta_len = 0; done_ = true; error }

(* Response headers forward only readable values, in
   wire order, value_env_var always None. *)
let response_headers_forward headers =
  List.filter_map
    (fun (name, value) ->
      match Http_client.header_value_to_str value with
      | Some text ->
          Some { name; value = text; value_env_var = None }
      | None -> None)
    headers

(* log_send_error strips the URL from request errors
   before logging; other errors log whole. *)
let send_error_log_text ~is_request_error ~with_url ~without_url =
  if is_request_error then without_url else with_url

(* Redirect policy selects between two pools built from
   one factory; unix-socket pools share one pool for
   both policies. TLS fallback enables on both. *)
type http_client_pools = {
  follow_redirects : string;
  stop_redirects : string;
  shared : bool;
}

let http_client_pools ~unix_socket =
  if unix_socket then
    { follow_redirects = "unix"; stop_redirects = "unix";
      shared = true }
  else
    { follow_redirects = "follow"; stop_redirects = "stop";
      shared = false }

(* ============================================================ *)
(* 5. client/network_policy_audit.rs                            *)
(* ============================================================ *)

let max_network_policy_method_bytes = 32
let max_network_policy_client_bytes = 256
let max_network_policy_timestamp_bytes = 64

type network_policy_decision = {
  process_id : string;
  host : string;
  reason : string;
  scope : string;
  decision : string;
  source : string;
  timestamp : string;
  method_ : string option;
  client : string option;
  protocol : string;
  port : int;
}

let has_control text =
  String.exists (fun c -> Char.code c < 32 || Char.code c = 127) text

let has_whitespace text =
  String.exists
    (fun c -> c = ' ' || c = '\t' || c = '\n' || c = '\r')
    text

(* emit gate: any field violation drops the event
   silently (returns false); caps for process/host/
   reason come from the protocol crate. *)
let network_policy_decision_emittable ~max_process_id_bytes
    ~max_host_bytes ~max_reason_bytes decision =
  decision.process_id <> ""
  && String.length decision.process_id <= max_process_id_bytes
  && decision.host <> ""
  && String.length decision.host <= max_host_bytes
  && (not (has_control decision.host))
  && (not (has_whitespace decision.host))
  && String.length decision.reason <= max_reason_bytes
  && (not (has_control decision.reason))
  && (decision.scope = "domain" || decision.scope = "non_domain")
  && List.mem decision.decision [ "allow"; "deny"; "ask" ]
  && List.mem decision.source
       [ "baseline_policy"; "mode_guard"; "proxy_state"; "decider" ]
  && decision.timestamp <> ""
  && String.length decision.timestamp
     <= max_network_policy_timestamp_bytes
  && (not (has_control decision.timestamp))
  &&
  (match decision.method_ with
  | None -> true
  | Some method_ ->
      String.length method_ <= max_network_policy_method_bytes
      && (not (has_control method_))
      && not (has_whitespace method_))
  &&
  match decision.client with
  | None -> true
  | Some client ->
      String.length client <= max_network_policy_client_bytes
      && (not (has_control client))
      && not (has_whitespace client)

let network_protocol_wire = function
  | "Http" -> "http"
  | "HttpsConnect" -> "https_connect"
  | "Socks5Tcp" -> "socks5_tcp"
  | "Socks5Udp" -> "socks5_udp"
  | other -> other

let network_policy_event_name = "codex.network_proxy.policy_decision"

(* ============================================================ *)
(* 6. noise_channel.rs                                          *)
(* ============================================================ *)

let noise_channel_suite =
  "Noise_hybridIK_X25519+MLKEM768_AESGCM_SHA256"

let noise_prologue_domain = "codex-exec-server-relay-noise/v1"

let registry_auth_rejected_payload =
  "codex-registry-authentication-rejected/v1"

let noise_max_message_len = 65535
let aes_gcm_tag_len = 16
let x25519_public_key_len = 32
let mlkem768_public_key_len = 1184

type noise_public_key = {
  suite : string;
  x25519_public_key_b64 : string;
  mlkem768_public_key_b64 : string;
}

(* Debug redacts both key components. *)
let noise_public_key_debug key =
  Printf.sprintf
    "NoiseChannelPublicKey { suite: %S, x25519_public_key: \
     \"<redacted>\", mlkem768_public_key: \"<redacted>\" }"
    key.suite

type noise_error =
  | Noise_registry_authentication_rejected
  | Noise_key_generation of string
  | Noise_invalid_public_key of string
  | Noise_invalid_message of string
  | Noise_handshake of string
  | Noise_transport of string

let noise_error_display = function
  | Noise_registry_authentication_rejected ->
      "environment registry authentication rejected"
  | Noise_key_generation message ->
      "Noise channel key generation failed: " ^ message
  | Noise_invalid_public_key message ->
      "invalid Noise channel public key: " ^ message
  | Noise_invalid_message message ->
      "invalid Noise channel message: " ^ message
  | Noise_handshake message ->
      "Noise channel handshake failed: " ^ message
  | Noise_transport message ->
      "Noise channel transport failed: " ^ message

(* decode order: suite tag first (keys for another
   protocol are refused even at the right lengths),
   then X25519 base64, X25519 length, ML-KEM base64,
   ML-KEM length. *)
let noise_public_key_decode key =
  if key.suite <> noise_channel_suite then
    Error (Noise_invalid_public_key "unsupported Noise channel suite")
  else
    match Fs_image.base64_decode key.x25519_public_key_b64 with
    | Error _ ->
        Error (Noise_invalid_public_key "invalid X25519 public key")
    | Ok dh when String.length dh <> x25519_public_key_len ->
        Error
          (Noise_invalid_public_key "invalid X25519 public key length")
    | Ok dh -> (
        match Fs_image.base64_decode key.mlkem768_public_key_b64 with
        | Error _ ->
            Error
              (Noise_invalid_public_key "invalid ML-KEM-768 public key")
        | Ok kem
          when String.length kem <> mlkem768_public_key_len ->
            Error
              (Noise_invalid_public_key
                 "invalid ML-KEM-768 public key length")
        | Ok kem -> Ok (dh, kem))

let noise_public_key_encode dh kem =
  { suite = noise_channel_suite;
    x25519_public_key_b64 = Fs_image.base64_encode dh;
    mlkem768_public_key_b64 = Fs_image.base64_encode kem }

(* Prologue: domain, environment id, registration id,
   stream id, each u64 big-endian length-prefixed so
   component boundaries are unambiguous. *)
let noise_channel_prologue ~environment_id
    ~executor_registration_id ~stream_id =
  let buf = Buffer.create 128 in
  let append part =
    let len = String.length part in
    for shift = 7 downto 0 do
      Buffer.add_char buf
        (Char.chr ((len lsr (shift * 8)) land 0xff))
    done;
    Buffer.add_string buf part
  in
  append noise_prologue_domain;
  append environment_id;
  append executor_registration_id;
  append stream_id;
  Buffer.contents buf

let ensure_noise_frame_len frame_len message =
  if frame_len > noise_max_message_len then
    Error (Noise_invalid_message message)
  else Ok ()

(* Initiator start: pin responder key before writing;
   payload must fit MAX_MESSAGE_LEN minus handshake
   overhead. Finish: frame cap, then payload must be
   exactly the rejection sentinel (authenticated
   rejection, no transport) or empty. *)
let initiator_payload_decision ~payload_len ~overhead =
  if payload_len > noise_max_message_len - overhead then
    Error (Noise_invalid_message "handshake payload is too large")
  else Ok (payload_len + overhead)

type initiator_finish =
  | Finish_transport
  | Finish_registry_rejected
  | Finish_invalid of string

let initiator_finish_decision ~response_len payload =
  if response_len > noise_max_message_len then
    Finish_invalid "handshake response is too large"
  else if payload = registry_auth_rejected_payload then
    Finish_registry_rejected
  else if payload <> "" then
    Finish_invalid "handshake response payload must be empty"
  else Finish_transport

(* Responder: read_request recovers the authenticated
   initiator key; complete writes an empty payload;
   reject writes the sentinel and creates no transport
   on either peer. A pending handshake is not usable
   until the registry authorizes the harness key. *)
type responder_state =
  | Responder_pending
  | Responder_completed
  | Responder_rejected

let responder_transition state action =
  match (state, action) with
  | Responder_pending, `Complete -> Ok Responder_completed
  | Responder_pending, `Reject -> Ok Responder_rejected
  | _ -> Error "handshake already consumed"

let responder_missing_static_key =
  Noise_invalid_message
    "handshake request is missing initiator static key"

(* Transport: encrypt charges the AES-GCM tag before the
   frame cap; decrypt rejects short ciphertext before
   the cap. Nonces are implicit and ordered; a logical
   record must not be encrypted again for retry. *)
let noise_encrypt_decision plaintext_len =
  let frame_len = plaintext_len + aes_gcm_tag_len in
  ensure_noise_frame_len frame_len "transport plaintext is too large"

let noise_decrypt_decision ciphertext_len =
  if ciphertext_len < aes_gcm_tag_len then
    Error (Noise_invalid_message "transport ciphertext is too short")
  else
    ensure_noise_frame_len ciphertext_len
      "transport ciphertext is too large"

(* ============================================================ *)
(* 7. noise_relay/message_framing.rs                            *)
(* ============================================================ *)

let noise_length_prefix_bytes = 4
let max_noise_jsonrpc_message_len = 64 * 1024 * 1024
let noise_record_plaintext_len = 60 * 1024

let frame_message message =
  let len = String.length message in
  if len = 0 || len > max_noise_jsonrpc_message_len then
    Error "Noise relay JSON-RPC message exceeds maximum length"
  else
    let prefix =
      String.init 4 (fun i ->
          Char.chr ((len lsr ((3 - i) * 8)) land 0xff))
    in
    Ok (prefix ^ message)

(* Split a framed stream into bounded Noise records. *)
let split_noise_records framed =
  let rec go offset acc =
    if offset >= String.length framed then List.rev acc
    else
      let take =
        min noise_record_plaintext_len
          (String.length framed - offset)
      in
      go (offset + take)
        (String.sub framed offset take :: acc)
  in
  go 0 []

type message_decoder = { buffered : string }

let message_decoder_empty = { buffered = "" }

(* push: record cap first, then complete messages in
   order (one record may finish several, one message
   may span records), length validated before waiting
   for payload, reassembly bound checked last. On
   error the buffered state is unspecified upstream;
   callers drop the stream. *)
let message_decoder_push decoder record =
  if String.length record > noise_record_plaintext_len then
    Error "Noise relay plaintext record exceeds maximum length"
  else
    let buffer = ref (decoder.buffered ^ record) in
    let messages = ref [] in
    let error = ref None in
    let continue = ref true in
    while !continue && String.length !buffer >= 4 do
      let message_len =
        (Char.code !buffer.[0] lsl 24)
        lor (Char.code !buffer.[1] lsl 16)
        lor (Char.code !buffer.[2] lsl 8)
        lor Char.code !buffer.[3]
      in
      if message_len = 0 || message_len > max_noise_jsonrpc_message_len
      then (
        error :=
          Some "Noise relay JSON-RPC message has invalid length";
        continue := false)
      else if String.length !buffer < 4 + message_len then
        continue := false
      else (
        messages :=
          String.sub !buffer 4 message_len :: !messages;
        buffer :=
          String.sub !buffer (4 + message_len)
            (String.length !buffer - 4 - message_len))
    done;
    match !error with
    | Some message -> Error message
    | None ->
        if
          String.length !buffer
          > noise_length_prefix_bytes + max_noise_jsonrpc_message_len
        then
          Error
            "Noise relay JSON-RPC reassembly buffer exceeds maximum \
             length"
        else
          Ok ({ buffered = !buffer }, List.rev !messages)

(* Client decoder fast path: empty buffer and a record
   within the inbound cap skips per-message limit
   checks; otherwise each decoded message is checked
   against the client inbound request limit. *)
let client_decoder_fast_path ~buffered_empty ~record_len
    ~max_inbound =
  buffered_empty && record_len <= max_inbound

let client_message_limit_error max_len =
  Printf.sprintf
    "Noise relay JSON-RPC message exceeds maximum length of %d bytes"
    max_len

(* ============================================================ *)
(* 8. noise_relay/admission.rs + ordered_ciphertext.rs          *)
(* ============================================================ *)

let max_concurrent_handshakes = 16
let max_handshakes_per_second = 32
let handshake_window_secs = 1

(* Budget charged before parsing a hybrid handshake and
   held through registry validation. try_admit order:
   semaphore first (a rate-rejected attempt still held
   then drops its permit), prune attempts at least one
   window old, rate cap, record attempt. *)
type handshake_budget = {
  permits_held : int;
  attempts_ms : int list; (* oldest first *)
}

let handshake_budget_empty = { permits_held = 0; attempts_ms = [] }

let handshake_try_admit budget ~now_ms =
  if budget.permits_held >= max_concurrent_handshakes then
    (budget, false)
  else
    let attempts =
      List.filter
        (fun t -> now_ms - t < handshake_window_secs * 1000)
        budget.attempts_ms
    in
    if List.length attempts >= max_handshakes_per_second then
      ({ budget with attempts_ms = attempts }, false)
    else
      ( { permits_held = budget.permits_held + 1;
          attempts_ms = attempts @ [ now_ms ] },
        true )

let handshake_release budget =
  { budget with permits_held = max 0 (budget.permits_held - 1) }

let max_reorder_distance = 64
let max_pending_ciphertext_bytes = 1024 * 1024

(* OrderedCiphertextFrames: first copy wins, duplicates
   and already-released sequences return nothing, gap
   and byte bounds checked in that order, contiguous
   run released on gap close, sequence exhaustion is a
   protocol error. *)
type ordered_frames = {
  next_seq : int;
  pending : (int * string) list;
  pending_bytes : int;
}

let ordered_frames_empty =
  { next_seq = 0; pending = []; pending_bytes = 0 }

let ordered_frames_push state ~seq payload =
  if seq < state.next_seq || List.mem_assoc seq state.pending then
    Ok (state, [])
  else if seq > state.next_seq then
    if seq - state.next_seq > max_reorder_distance then
      Error "Noise relay ciphertext exceeds reorder window"
    else
      let pending_bytes = state.pending_bytes + String.length payload in
      if pending_bytes > max_pending_ciphertext_bytes then
        Error "Noise relay pending ciphertext buffer is full"
      else
        Ok
          ( { state with
              pending = state.pending @ [ (seq, payload) ];
              pending_bytes },
            [] )
  else
    let rec release state ready =
      let next = state.next_seq + 1 in
      if next < 0 then Error "Noise relay sequence number exhausted"
      else
        let state = { state with next_seq = next } in
        match List.assoc_opt next state.pending with
        | None -> Ok (state, List.rev ready)
        | Some buffered ->
            release
              { state with
                pending =
                  List.remove_assoc next state.pending;
                pending_bytes =
                  state.pending_bytes - String.length buffered }
              (buffered :: ready)
    in
    release state [ payload ]

(* ============================================================ *)
(* 9. environment_registry.rs + environment_provider.rs         *)
(* ============================================================ *)

let noise_relay_security_profile = "noise_hybrid_ik_v1"
let direct_transport_profile = "direct_jsonrpc_v1"

type registry_registration_request = {
  security_profile : string;
  executor_public_key : noise_public_key;
  executor_registration_id : string option;
}

(* executor_registration_id is skip_serializing_if None:
   initial registration omits it, conditional renewal
   includes it. *)
let registration_request_fields request =
  [ "security_profile"; "executor_public_key" ]
  @
  match request.executor_registration_id with
  | Some _ -> [ "executor_registration_id" ]
  | None -> []

type registry_connect_response = {
  environment_id : string;
  url : string;
  security_profile : string;
  executor_registration_id : string;
  executor_public_key : noise_public_key;
  harness_key_authorization : string;
}

(* Debug redacts url and harness_key_authorization. *)
let registry_connect_response_debug response =
  Printf.sprintf
    "EnvironmentRegistryConnectResponse { environment_id: %S, url: \
     \"<redacted>\", security_profile: %S, \
     executor_registration_id: %S, executor_public_key: %s, \
     harness_key_authorization: \"<redacted>\" }"
    response.environment_id response.security_profile
    response.executor_registration_id
    (noise_public_key_debug response.executor_public_key)

(* normalize_exec_server_url: trim; missing/empty is
   (None,false); "none" any case is (None,true) meaning
   local environment disabled; anything else is the
   trimmed URL. *)
let normalize_exec_server_url url =
  match url with
  | None -> (None, false)
  | Some raw ->
      let trimmed = String.trim raw in
      if trimmed = "" then (None, false)
      else if String.lowercase_ascii trimmed = "none" then
        (None, true)
      else (Some trimmed, false)

type environment_default =
  | Default_disabled
  | Default_environment of string

(* Default provider snapshot: missing URL includes local
   and defaults to it; "none" excludes local and
   disables the default; a URL adds the remote
   environment, excludes local, defaults to remote. *)
let default_provider_snapshot ~local_id ~remote_id url =
  match normalize_exec_server_url url with
  | None, false ->
      ([], Default_environment local_id, true)
  | None, true -> ([], Default_disabled, false)
  | Some websocket_url, _ ->
      ( [ (remote_id, websocket_url) ],
        Default_environment remote_id,
        false )

(* ============================================================ *)
(* 10. remote/reconnect_backoff.rs + registration_retry.rs      *)
(* ============================================================ *)

let reconnect_initial_backoff_ms = 1000
let reconnect_max_backoff_ms = 30000
let stable_connection_ms = 120000

(* Delay is uniform in [backoff/2, backoff] ms inclusive
   (sample modulo span+1); the stored backoff doubles
   capped at 30s AFTER computing the delay; a
   connection stable at least 120s resets to initial. *)
let reconnect_delay_ms ~backoff_ms ~random_sample =
  let lower = backoff_ms / 2 in
  lower + (random_sample mod (backoff_ms - lower + 1))

type reconnect_backoff = { delay_ms : int }

let reconnect_backoff_new = { delay_ms = reconnect_initial_backoff_ms }

let reconnect_connection_closed backoff ~connected_for_ms =
  if connected_for_ms >= stable_connection_ms then
    reconnect_backoff_new
  else backoff

let reconnect_next backoff ~random_sample =
  let delay =
    reconnect_delay_ms ~backoff_ms:backoff.delay_ms ~random_sample
  in
  ( { delay_ms =
        min reconnect_max_backoff_ms (backoff.delay_ms * 2) },
    delay )

(* Registration retry: only confirmed pre-write failures
   retry. RequestNotSent is credentials_unavailable;
   503 registration_conflict and 502
   authentication_service_unavailable always retry;
   503 registry_concurrency_limit and 409
   environment_conflict retry only for conditional
   renewal (registration id present). Attempt counter
   saturates; each loop uses one retry key. *)
let registry_concurrency_limit_code = "registry_concurrency_limit"

type registration_outcome =
  | Registration_ok
  | Registration_request_not_sent
  | Registration_http of { status : int; code : string option }
  | Registration_other_error

let registration_retry_reason ~has_registration_id = function
  | Registration_request_not_sent -> Some "credentials_unavailable"
  | Registration_http { status = 503; code = Some "registration_conflict" } ->
      Some "registration_conflict"
  | Registration_http
      { status = 502; code = Some "authentication_service_unavailable" } ->
      Some "authentication_service_unavailable"
  | Registration_http { status = 503; code = Some code }
    when code = registry_concurrency_limit_code
         && has_registration_id ->
      Some code
  | Registration_http { status = 409; code = Some "environment_conflict" }
    when has_registration_id ->
      Some "environment_conflict"
  | Registration_ok | Registration_http _ | Registration_other_error ->
      None

(* Rendezvous renewal: connect/timeout errors retry only
   for conditional renewal; reason wording splits
   timeout from connect_failed. *)
let renewal_retry_reason ~has_registration_id ~is_connect
    ~is_timeout =
  if has_registration_id && (is_connect || is_timeout) then
    Some (if is_timeout then "timeout" else "connect_failed")
  else None

(* ============================================================ *)
(* 11. remote/connection_diagnostics.rs + direct.rs             *)
(* ============================================================ *)

let rejection_reason_header = "x-codex-rendezvous-rejection-reason"

let known_rejection_reasons =
  [ "expired";
    "missing_role";
    "missing_expiry";
    "missing_signature";
    "missing_version";
    "missing_executor_registration_id";
    "unexpected_executor_registration_id";
    "malformed_query";
    "invalid_role";
    "invalid_expiry";
    "invalid_signature";
    "invalid_secret";
    "extra_query_param";
    "pod_draining";
    "unknown_route";
    "wrong_rendezvous_cluster";
    "route_unavailable" ]

(* Untrusted wire header: only known codes surface. *)
let rejection_reason_of_header value =
  if List.mem value known_rejection_reasons then Some value else None

let io_error_kind_name = function
  | "TimedOut" -> "timed_out"
  | "ConnectionRefused" -> "connection_refused"
  | "ConnectionReset" -> "connection_reset"
  | "ConnectionAborted" -> "connection_aborted"
  | "NotConnected" -> "not_connected"
  | "NetworkDown" -> "network_down"
  | "NetworkUnreachable" -> "network_unreachable"
  | "HostUnreachable" -> "host_unreachable"
  | "AddrNotAvailable" -> "addr_not_available"
  | "PermissionDenied" -> "permission_denied"
  | "BrokenPipe" -> "broken_pipe"
  | "UnexpectedEof" -> "unexpected_eof"
  | "Interrupted" -> "interrupted"
  | "WouldBlock" -> "would_block"
  | _ -> "other"

let tungstenite_error_kind = function
  | "Http" -> "http"
  | "Io" -> "io"
  | "Tls" -> "tls"
  | "Protocol" -> "protocol"
  | "ConnectionClosed" | "AlreadyClosed" -> "connection_closed"
  | _ -> "other"

(* require_tls_or_loopback: secure scheme always ok;
   plain scheme only for localhost / loopback IPs;
   anything else is a registry config error. *)
let is_loopback_host host =
  String.lowercase_ascii host = "localhost"
  || host = "127.0.0.1" || host = "::1"
  || String.starts_with ~prefix:"127." host

let require_tls_or_loopback ~url ~secure_scheme =
  match Http_client.parse_url url with
  | None ->
      Error
        "invalid remote endpoint URL: relative URL without a base"
  | Some parsed ->
      if parsed.Http_client.scheme = secure_scheme then Ok ()
      else
        let plain_scheme =
          if String.ends_with ~suffix:"s" secure_scheme then
            Some
              (String.sub secure_scheme 0
                 (String.length secure_scheme - 1))
          else None
        in
        let loopback =
          match parsed.Http_client.host with
          | Some host -> is_loopback_host host
          | None -> false
        in
        if loopback && plain_scheme = Some parsed.Http_client.scheme
        then Ok ()
        else
          Error
            (Printf.sprintf
               "remote transport requires %s for non-loopback \
                endpoints"
               secure_scheme)

(* Diagnostic URL drops query and fragment (signed
   rendezvous URLs carry credentials there). *)
let websocket_diagnostic_url url =
  let cut =
    List.fold_left
      (fun acc c ->
        match String.index_opt url c with
        | Some i -> min acc i
        | None -> acc)
      (String.length url) [ '?'; '#' ]
  in
  String.sub url 0 cut

(* direct_auth_error mapping: policy denials stay
   policy, build errors are registry auth, transient
   errors disconnect. *)
type auth_error_kind = Auth_policy | Auth_build | Auth_transient

let direct_auth_error_kind = function
  | Auth_policy -> `Application_network_policy
  | Auth_build -> `Environment_registry_auth
  | Auth_transient -> `Disconnected

let direct_auth_error_message message =
  "failed to resolve environment registry authentication: " ^ message

(* forward.rs constants: websocket fragments capped at
   8MiB, close handshake waits at most 1s. *)
let websocket_fragment_len = 8 * 1024 * 1024
let websocket_close_timeout_secs = 1

(* client/accepted.rs decision shape: an accepted
   websocket source yields connections one at a time;
   replacement swaps the live connection only after the
   new one initializes, the old one is retired with the
   retired message. *)
type accepted_source_state =
  | Accepted_waiting
  | Accepted_connected of int
  | Accepted_replacing of { current : int; candidate : int }

let accepted_replace state candidate =
  match state with
  | Accepted_connected current ->
      Accepted_replacing { current; candidate }
  | other -> other

let accepted_replace_commit = function
  | Accepted_replacing { candidate; _ } ->
      (Accepted_connected candidate, Some environment_connection_retired_message)
  | other -> (other, None)

let accepted_replace_abort = function
  | Accepted_replacing { current; _ } -> Accepted_connected current
  | other -> other

let live_verify_surfaces =
  [ "noise hybrid IK handshake against clatter";
    "registry registration retry against live ERS";
    "accepted websocket replacement";
    "http body delta streaming backpressure";
    "process event reorder under reconnect" ]

let _ = Live_server.default_listen_url
