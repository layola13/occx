(* Provider remote client home semantics.
   Scope: app-server-remote-client remote.rs worker bodies,
   codex-home instructions provider, utils/home-dir,
   build-info, utils/redacted-string, utils/rustls-provider.
   Reuse (iron rule, copy-style): no ocaml_opencode_lib link;
   Codex_json wire shapes, Codex_encoding_utilities sha256/trim/UTF-8
   executed, local_providers semver executed for BuildInfo versions,
   board_mcp URL decomposition and event types executed. Socket/
   TLS/filesystem engines stay behind verdict records except
   find_codex_home, which runs on the real filesystem exactly
   as upstream. Embedded upstream constants copied 1:1.
   Transcription only: no network/login/dialogue verification. *)
module J = Codex_json
module U = Codex_encoding_utilities
module Local_providers = Codex_local_providers_websocket
module Board_mcp = Codex_message_board_mcp_remote

(* ================================================================== *)
(* 1. remote.rs constants and endpoint/auth-token gate.              *)
(* ================================================================== *)
let rc_connect_timeout_secs = 10
let rc_initialize_timeout_secs = 10
let rc_max_websocket_message_size = 128 lsl 20
let rc_uds_handshake_url = "ws://localhost/rpc"
let rc_initialize_request_id = "initialize"
let rc_unsupported_request_code = -32601

type rc_endpoint =
  | Rc_websocket of string * string option (* url, auth token *)
  | Rc_unix_socket of string

(* websocket_url_supports_auth_token: wss with any host, or ws
   to loopback (localhost domain case-insensitive, IPv4/IPv6
   loopback). Everything else refuses bearer tokens. *)
let rc_websocket_url_supports_auth_token url =
  match Board_mcp.parse_url url with
  | None -> false
  | Some u -> (
      match (u.Board_mcp.pu_scheme, u.Board_mcp.pu_host) with
      | "wss", (Board_mcp.Host_domain _ | Board_mcp.Host_ipv4 _ | Board_mcp.Host_ipv6 _) ->
          true
      | "ws", Board_mcp.Host_domain domain ->
          String.lowercase_ascii domain = "localhost"
      | "ws", Board_mcp.Host_ipv4 (a, b, c, d) -> Board_mcp.ipv4_is_loopback (a, b, c, d)
      | "ws", Board_mcp.Host_ipv6 ip -> Board_mcp.ipv6_is_loopback ip
      | _ -> false)

(* ================================================================== *)
(* 2. Connect args and the initialize handshake shape.               *)
(* ================================================================== *)
type rc_connect_args = {
  rc_required_human_approval : bool;
  rc_endpoint : rc_endpoint;
  rc_client_name : string;
  rc_client_version : string;
  rc_experimental_api : bool;
  rc_mcp_form_elicitation : bool;
  rc_opt_out_methods : string list;
  rc_channel_capacity : int;
}

(* channel_capacity is clamped to at least 1 for both the event
   queue progress capacity and the command channel. *)
let rc_effective_channel_capacity args = max 1 args.rc_channel_capacity

(* initialize_params: explicit_gateway_oauth and
   request_attestation are always false, extensions always
   absent, title always absent, opt-out list absent when empty. *)
let rc_initialize_params_json args =
  J.obj
    [ ( "clientInfo",
        J.obj
          [ ("name", J.str args.rc_client_name);
            ("version", J.str args.rc_client_version) ] );
      ( "capabilities",
        J.obj
          ([ ("requiredHumanApproval", J.bool args.rc_required_human_approval);
             ("explicitGatewayOauth", J.bool false);
             ("experimentalApi", J.bool args.rc_experimental_api);
             ("requestAttestation", J.bool false) ]
          @ (match args.rc_opt_out_methods with
             | [] -> []
             | methods ->
                 [ ( "optOutNotificationMethods",
                     J.arr (List.map J.str methods) ) ])
          @ [ ( "mcpServerOpenaiFormElicitation",
                J.bool args.rc_mcp_form_elicitation ) ]) ) ]

(* Windows local-daemon policy: a non-Unix endpoint is
   InvalidInput with the fixed message before any dialing. *)
let rc_local_daemon_gate = function
  | Rc_unix_socket _ -> Ok ()
  | Rc_websocket _ -> Error "local daemon requires a Unix socket"

(* ================================================================== *)
(* 3. Endpoint connect plans and wording.                            *)
(* ================================================================== *)
(* WebSocket connect order: parse URL (InvalidInput naming the
   URL and parse error) -> auth-token gate (InvalidInput) ->
   build handshake request with the compression header ->
   Authorization Bearer header (invalid header value is
   InvalidInput) -> ensure rustls provider -> connect with
   10s timeout (TimedOut) -> failure is Other. Nagle stays on
   (disable_nagle false); frame and message caps are both
   128MiB. The endpoint label is the URL as supplied. *)
let rc_invalid_websocket_url_message url err =
  Printf.sprintf "invalid websocket URL `%s`: %s" url err

let rc_auth_token_gate_message url =
  Printf.sprintf
    "remote auth tokens require `wss://` or loopback `ws://` URLs; got `%s`"
    url

let rc_invalid_authorization_message err =
  Printf.sprintf "invalid remote authorization header value: %s" err

let rc_connect_timeout_message url =
  Printf.sprintf "timed out connecting to remote app server at `%s`" url

let rc_connect_failed_message url err =
  Printf.sprintf "failed to connect to remote app server at `%s`: %s" url err

let rc_websocket_connect_plan ~url ~has_auth_token =
  match Board_mcp.parse_url url with
  | None -> Error (`Invalid_input (rc_invalid_websocket_url_message url "parse error"))
  | Some _ ->
      if has_auth_token && not (rc_websocket_url_supports_auth_token url)
      then Error (`Invalid_input (rc_auth_token_gate_message url))
      else
        Ok
          ([ ("compression_header", Board_mcp.rc_zstd_stream_protocol) ]
          @ (if has_auth_token then [ ("authorization", "Bearer <token>") ]
             else [])
          @ [ ("ensure_rustls_crypto_provider", "once");
              ("connect_timeout_secs", string_of_int rc_connect_timeout_secs);
              ("disable_nagle", "false");
              ( "max_frame_size",
                string_of_int rc_max_websocket_message_size );
              ( "max_message_size",
                string_of_int rc_max_websocket_message_size ) ])

(* Unix connect: endpoint label unix://{path}; handshake request
   targets ws://localhost/rpc; connect and upgrade each get
   their own 10s timeout with distinct wording; the Windows
   peer check runs between connect and upgrade. *)
let rc_unix_endpoint_label path = "unix://" ^ path

let rc_upgrade_timeout_message endpoint =
  Printf.sprintf "timed out upgrading remote app server at `%s`" endpoint

let rc_upgrade_failed_message endpoint err =
  Printf.sprintf "failed to upgrade remote app server at `%s`: %s" endpoint
    err

(* ================================================================== *)
(* 4. Initialize exchange state machine.                             *)
(* ================================================================== *)
type rc_server_metadata = {
  rc_server_version : string option;
  rc_codex_home : string option;
  rc_platform_family : string option;
  rc_platform_os : string option;
}

let rc_empty_metadata =
  { rc_server_version = None;
    rc_codex_home = None;
    rc_platform_family = None;
    rc_platform_os = None }

(* server_version: userAgent split at the first '/', then the
   first whitespace-separated token of the rest. codexHome must
   be a non-empty string; platform fields any string. *)
let rc_metadata_of_result result =
  let server_version =
    match J.get_string "userAgent" result with
    | None -> None
    | Some user_agent -> (
        match Board_mcp.split_once user_agent "/" with
        | None -> None
        | Some (_, rest) ->
            let rest = U.trim rest in
            if rest = "" then None
            else
              let token =
                match
                  String.index_opt rest ' '
                with
                | Some i -> String.sub rest 0 i
                | None -> rest
              in
              if token = "" then None else Some token)
  in
  let codex_home =
    match J.get_string "codexHome" result with
    | Some home when home <> "" -> Some home
    | _ -> None
  in
  { rc_server_version = server_version;
    rc_codex_home = codex_home;
    rc_platform_family = J.get_string "platformFamily" result;
    rc_platform_os = J.get_string "platformOs" result }

(* Inbound frames during initialize: matching response completes
   (metadata captured, then the Initialized notification is
   written); matching error rejects with its message only;
   notifications and known server requests queue as events
   (progress coalescing spans the handshake); unknown server
   requests are rejected -32601 and the loop continues; other
   responses/errors are ignored; binary/ping/pong/frame are
   ignored; close/transport/EOF/timeout wording below. Invalid
   JSON is Other, not InvalidData, on this path. *)
type rc_initialize_frame =
  | Rc_init_response of string * J.t (* id, result *)
  | Rc_init_error of string * string (* id, message *)
  | Rc_init_notification of bool (* known notification *)
  | Rc_init_server_request of bool * string (* known, method *)
  | Rc_init_ignored_frame
  | Rc_init_close of string option
  | Rc_init_transport_error of string
  | Rc_init_eof
  | Rc_init_invalid_json of string

type rc_initialize_verdict =
  | Rc_init_complete of rc_server_metadata
  | Rc_init_failed of string * string (* error kind, message *)
  | Rc_init_queue_event
  | Rc_init_reject_unknown of string (* method *)
  | Rc_init_ignore

let rc_initialize_verdict ~endpoint = function
  | Rc_init_response (id, result) when id = rc_initialize_request_id ->
      Rc_init_complete (rc_metadata_of_result result)
  | Rc_init_error (id, message) when id = rc_initialize_request_id ->
      Rc_init_failed
        ( "other",
          Printf.sprintf "remote app server at `%s` rejected initialize: %s"
            endpoint message )
  | Rc_init_response _ | Rc_init_error _ -> Rc_init_ignore
  | Rc_init_notification true -> Rc_init_queue_event
  | Rc_init_notification false -> Rc_init_ignore
  | Rc_init_server_request (true, _) -> Rc_init_queue_event
  | Rc_init_server_request (false, method_) ->
      Rc_init_reject_unknown method_
  | Rc_init_ignored_frame -> Rc_init_ignore
  | Rc_init_close reason ->
      let reason =
        match reason with
        | Some reason when reason <> "" -> reason
        | _ -> "connection closed during initialize"
      in
      Rc_init_failed
        ( "connection_aborted",
          Printf.sprintf
            "remote app server at `%s` closed during initialize: %s"
            endpoint reason )
  | Rc_init_transport_error err ->
      Rc_init_failed
        ( "other",
          Printf.sprintf
            "remote app server at `%s` transport failed during initialize: %s"
            endpoint err )
  | Rc_init_eof ->
      Rc_init_failed
        ( "unexpected_eof",
          Printf.sprintf "remote app server at `%s` closed during initialize"
            endpoint )
  | Rc_init_invalid_json err ->
      Rc_init_failed
        ( "other",
          Printf.sprintf
            "remote app server at `%s` sent invalid initialize response: %s"
            endpoint err )

let rc_initialize_timeout_message endpoint =
  Printf.sprintf "timed out waiting for initialize response from `%s`"
    endpoint

let rc_unsupported_request_message method_ =
  Printf.sprintf "unsupported remote app-server request `%s`" method_

(* ================================================================== *)
(* 5. Worker state machine (commands + inbound routing).             *)
(* ================================================================== *)
(* Executable model of the worker loop: pending request ids,
   duplicate-id refusal, write-failure teardown (Disconnected
   event + BrokenPipe exit error), response/error routing by
   id (unknown ids dropped), notification conversion (unknown
   dropped, delivery failure breaks), server-request delivery
   or -32601 rejection, invalid JSON / close / transport / EOF
   teardown wording, and the final drain of pending requests
   with the exit error (default BrokenPipe worker-closed). *)
type rc_worker = {
  mutable rc_pending : string list;
  mutable rc_exit_error : (string * string) option;
  mutable rc_events : Board_mcp.rc_event list;
  rc_worker_endpoint : string;
}

let rc_worker_create endpoint =
  { rc_pending = [];
    rc_exit_error = None;
    rc_events = [];
    rc_worker_endpoint = endpoint }

let rc_worker_closed_message = "remote app-server worker channel is closed"

let rc_duplicate_request_message id =
  Printf.sprintf "duplicate remote app-server request id `%s`" id

let rc_write_failed_message endpoint err =
  Printf.sprintf "remote app server at `%s` write failed: %s" endpoint err

let rc_worker_teardown worker kind message =
  worker.rc_events <-
    worker.rc_events @ [ Board_mcp.Rc_disconnected message ];
  worker.rc_exit_error <- Some (kind, message)

(* Returns the immediate reply for the command, if any. *)
type rc_worker_reply =
  | Rc_reply_none
  | Rc_reply_error of string * string
  | Rc_reply_ok

let rc_worker_request worker ~id ~write_result =
  if List.mem id worker.rc_pending then
    Rc_reply_error ("invalid_input", rc_duplicate_request_message id)
  else begin
    worker.rc_pending <- id :: worker.rc_pending;
    match write_result with
    | Ok () -> Rc_reply_none
    | Error err ->
        worker.rc_pending <-
          List.filter (fun pending -> pending <> id) worker.rc_pending;
        let message =
          rc_write_failed_message worker.rc_worker_endpoint err
        in
        rc_worker_teardown worker "broken_pipe" message;
        Rc_reply_error ("other", err)
  end

(* Notify/resolve/reject write results surface to their caller
   only; the worker keeps running. Shutdown closes the stream;
   already-closed close errors are success, others are Other
   with the fixed wording; the worker then exits. Command
   channel closure closes the stream and exits silently. *)
let rc_close_failed_message endpoint err =
  Printf.sprintf "failed to close websocket app server `%s`: %s" endpoint err

let rc_close_error_is_already_closed = function
  | `Connection_closed | `Already_closed -> true
  | `Io "broken_pipe" | `Io "connection_reset" | `Io "not_connected" ->
      true
  | `Io _ | `Other _ -> false

let rc_worker_shutdown_reply ~endpoint close_result =
  match close_result with
  | Ok () -> Rc_reply_ok
  | Error err ->
      if rc_close_error_is_already_closed err then Rc_reply_ok
      else
        Rc_reply_error
          ("other", rc_close_failed_message endpoint "close error")

type rc_inbound_message =
  | Rc_msg_response of string
  | Rc_msg_error of string
  | Rc_msg_notification of bool (* known *)
  | Rc_msg_server_request of bool * string
  | Rc_msg_invalid_json of string
  | Rc_msg_close of string option
  | Rc_msg_ignored_frame
  | Rc_msg_transport_error of string
  | Rc_msg_eof

type rc_inbound_effect =
  | Rc_effect_resolve of string
  | Rc_effect_drop
  | Rc_effect_queue_event
  | Rc_effect_reject_unknown of string
  | Rc_effect_teardown of string * string
  | Rc_effect_ignore

let rc_worker_inbound worker = function
  | Rc_msg_response id | Rc_msg_error id ->
      if List.mem id worker.rc_pending then begin
        worker.rc_pending <-
          List.filter (fun pending -> pending <> id) worker.rc_pending;
        Rc_effect_resolve id
      end
      else Rc_effect_drop
  | Rc_msg_notification true -> Rc_effect_queue_event
  | Rc_msg_notification false -> Rc_effect_ignore
  | Rc_msg_server_request (true, _) -> Rc_effect_queue_event
  | Rc_msg_server_request (false, method_) ->
      Rc_effect_reject_unknown method_
  | Rc_msg_invalid_json err ->
      let message =
        Printf.sprintf "remote app server at `%s` sent invalid JSON-RPC: %s"
          worker.rc_worker_endpoint err
      in
      rc_worker_teardown worker "invalid_data" message;
      Rc_effect_teardown ("invalid_data", message)
  | Rc_msg_close reason ->
      let reason =
        match reason with
        | Some reason when reason <> "" -> reason
        | _ -> "connection closed"
      in
      let message =
        Printf.sprintf "remote app server at `%s` disconnected: %s"
          worker.rc_worker_endpoint reason
      in
      rc_worker_teardown worker "connection_aborted" message;
      Rc_effect_teardown ("connection_aborted", message)
  | Rc_msg_ignored_frame -> Rc_effect_ignore
  | Rc_msg_transport_error err ->
      let message =
        Printf.sprintf "remote app server at `%s` transport failed: %s"
          worker.rc_worker_endpoint err
      in
      rc_worker_teardown worker "invalid_data" message;
      Rc_effect_teardown ("invalid_data", message)
  | Rc_msg_eof ->
      let message =
        Printf.sprintf "remote app server at `%s` closed the connection"
          worker.rc_worker_endpoint
      in
      rc_worker_teardown worker "unexpected_eof" message;
      Rc_effect_teardown ("unexpected_eof", message)

(* Final drain: every still-pending request fails with the exit
   error; without one (command channel closed / shutdown) the
   default is BrokenPipe worker-closed. *)
let rc_worker_drain worker =
  let kind, message =
    match worker.rc_exit_error with
    | Some error -> error
    | None -> ("broken_pipe", rc_worker_closed_message)
  in
  let drained = List.map (fun id -> (id, kind, message)) worker.rc_pending in
  worker.rc_pending <- [];
  drained

(* Event delivery failure wording (consumer channel closed). *)
let rc_event_consumer_closed_message =
  "remote app-server event consumer channel is closed"

(* ================================================================== *)
(* 6. Client/handle surface wording and shutdown plan.               *)
(* ================================================================== *)
(* Each command path has its own channel-closed wording for the
   send side (shared worker-closed) and the reply side. *)
let rc_channel_closed_message = function
  | `Request -> "remote app-server request channel is closed"
  | `Notify -> "remote app-server notify channel is closed"
  | `Resolve -> "remote app-server resolve channel is closed"
  | `Reject -> "remote app-server reject channel is closed"

(* shutdown: admission of the Shutdown command is itself bounded
   by 5s (a stalled write may fill the queue), the close reply
   gets another 5s, a close error propagates immediately, then
   the worker gets 5s before abort; events stay deliverable
   until the worker has closed the websocket. Dropping the
   client aborts the worker. *)
let rc_shutdown_sequence =
  [ "send_shutdown_within_5s";
    "await_close_reply_within_5s";
    "propagate_close_error";
    "await_worker_within_5s_else_abort";
    "drop_event_receiver_last" ]

(* prefer_search_mcp starts false, is set on the client, and is
   captured by request handles made afterwards; platform_os is
   captured from initialize metadata into the handle. *)
type rc_handle_snapshot = {
  rc_handle_prefer_search_mcp : bool;
  rc_handle_platform_os : string option;
}

(* JSON-RPC encoding of client requests/notifications goes
   through serde Value round-trip; failure panics with these
   messages (programmer error, not a runtime error path). *)
let rc_request_serialize_panic err =
  Printf.sprintf "client request should serialize: %s" err

let rc_request_encode_panic err =
  Printf.sprintf "client request should encode as JSON-RPC request: %s" err

let rc_notification_serialize_panic err =
  Printf.sprintf "client notification should serialize: %s" err

let rc_notification_encode_panic err =
  Printf.sprintf
    "client notification should encode as JSON-RPC notification: %s" err

let rc_write_message_failed_message endpoint err =
  Printf.sprintf "failed to write websocket message to `%s`: %s" endpoint
    err

(* ================================================================== *)
(* 7. codex-home instructions provider.                              *)
(* ================================================================== *)
let home_agents_md_filename = "AGENTS.md"
let home_agents_override_filename = "AGENTS.override.md"
let home_instructions_candidates =
  [ home_agents_override_filename; home_agents_md_filename ]

let home_read_failed_message path err =
  Printf.sprintf "Failed to read global AGENTS.md instructions from `%s`: %s"
    path err

(* Candidate walk: override first, then AGENTS.md. A candidate
   that is not a file, or vanished (NotFound at metadata or
   read), is skipped silently; other metadata/read errors add
   a warning and continue. Contents are lossy UTF-8, trimmed;
   the first non-empty trimmed candidate wins with its path as
   source. Empty/whitespace candidates fall through. *)
(* String::from_utf8_lossy + str::trim: invalid sequences become
   U+FFFD (maximal-subpart replacement) and trimming removes
   Unicode White_Space, not only ASCII blanks. *)
let home_utf8_lossy bytes =
  let n = String.length bytes in
  let buf = Buffer.create (n + 8) in
  let replacement = "\xef\xbf\xbd" in
  let cont i = i < n && Char.code bytes.[i] land 0xc0 = 0x80 in
  let rec go i =
    if i < n then begin
      let b = Char.code bytes.[i] in
      if b < 0x80 then begin
        Buffer.add_char buf bytes.[i];
        go (i + 1)
      end
      else if b >= 0xc2 && b <= 0xdf && cont (i + 1) then begin
        Buffer.add_substring buf bytes i 2;
        go (i + 2)
      end
      else if
        b >= 0xe0 && b <= 0xef && cont (i + 1) && cont (i + 2)
        && (b <> 0xe0 || Char.code bytes.[i + 1] >= 0xa0)
        && (b <> 0xed || Char.code bytes.[i + 1] <= 0x9f)
      then begin
        Buffer.add_substring buf bytes i 3;
        go (i + 3)
      end
      else if
        b >= 0xf0 && b <= 0xf4 && cont (i + 1) && cont (i + 2)
        && cont (i + 3)
        && (b <> 0xf0 || Char.code bytes.[i + 1] >= 0x90)
        && (b <> 0xf4 || Char.code bytes.[i + 1] <= 0x8f)
      then begin
        Buffer.add_substring buf bytes i 4;
        go (i + 4)
      end
      else begin
        Buffer.add_string buf replacement;
        (* Consume the maximal valid subpart of the sequence. *)
        let advance =
          if b >= 0xc2 && b <= 0xdf then 1
          else if b >= 0xe0 && b <= 0xef && cont (i + 1) then 2
          else if
            b >= 0xf0 && b <= 0xf4 && cont (i + 1) && cont (i + 2)
          then 3
          else 1
        in
        go (i + advance)
      end
    end
  in
  go 0;
  Buffer.contents buf

let home_is_white_space cp =
  (cp >= 0x09 && cp <= 0x0d)
  || cp = 0x20 || cp = 0x85 || cp = 0xa0 || cp = 0x1680
  || (cp >= 0x2000 && cp <= 0x200a)
  || cp = 0x2028 || cp = 0x2029 || cp = 0x202f || cp = 0x205f
  || cp = 0x3000

let home_trim text =
  let n = String.length text in
  let decode i =
    let b = Char.code text.[i] in
    if b < 0x80 then (b, 1)
    else if b < 0xe0 && i + 1 < n then
      (((b land 0x1f) lsl 6) lor (Char.code text.[i + 1] land 0x3f), 2)
    else if b < 0xf0 && i + 2 < n then
      ( ((b land 0x0f) lsl 12)
        lor ((Char.code text.[i + 1] land 0x3f) lsl 6)
        lor (Char.code text.[i + 2] land 0x3f),
        3 )
    else if i + 3 < n then
      ( ((b land 0x07) lsl 18)
        lor ((Char.code text.[i + 1] land 0x3f) lsl 12)
        lor ((Char.code text.[i + 2] land 0x3f) lsl 6)
        lor (Char.code text.[i + 3] land 0x3f),
        4 )
    else (b, 1)
  in
  let lo = ref 0 in
  let continue = ref true in
  while !continue && !lo < n do
    let cp, len = decode !lo in
    if home_is_white_space cp then lo := !lo + len
    else continue := false
  done;
  let hi = ref n in
  continue := true;
  while !continue && !hi > !lo do
    (* Step back over continuation bytes to the scalar start. *)
    let start = ref (!hi - 1) in
    while
      !start > !lo && Char.code text.[!start] land 0xc0 = 0x80
    do
      decr start
    done;
    let cp, _ = decode !start in
    if home_is_white_space cp then hi := !start
    else continue := false
  done;
  String.sub text !lo (!hi - !lo)

type home_candidate_result =
  | Home_not_file
  | Home_not_found
  | Home_io_error of string
  | Home_contents of string

type home_loaded = {
  home_instructions : (string * string) option; (* text, source path *)
  home_warnings : string list;
}

let home_load ~codex_home results =
  let rec go warnings = function
    | [] -> { home_instructions = None; home_warnings = List.rev warnings }
    | (candidate, result) :: rest -> (
        let path = codex_home ^ "/" ^ candidate in
        match result with
        | Home_not_file | Home_not_found -> go warnings rest
        | Home_io_error err ->
            go (home_read_failed_message path err :: warnings) rest
        | Home_contents contents ->
            let trimmed = home_trim (home_utf8_lossy contents) in
            if trimmed = "" then go warnings rest
            else
              { home_instructions = Some (trimmed, path);
                home_warnings = List.rev warnings })
  in
  go [] (List.combine home_instructions_candidates results)

(* Provider state across clones: last successful instructions
   plus the active warning set. A load with instructions, or
   with no warnings, replaces the last-good value (confirmed
   absence clears it); a warnings-only load retains last-good.
   Warnings are reported once while active, and again if they
   return after a load without them. *)
type home_provider_state = {
  mutable home_last_successful : (string * string) option;
  mutable home_active_warnings : string list;
}

let home_provider_create () =
  { home_last_successful = None; home_active_warnings = [] }

let home_provider_apply state loaded =
  let instructions =
    if loaded.home_instructions <> None || loaded.home_warnings = [] then begin
      state.home_last_successful <- loaded.home_instructions;
      loaded.home_instructions
    end
    else state.home_last_successful
  in
  let previous = state.home_active_warnings in
  let active = ref [] in
  let reported =
    List.filter
      (fun warning ->
        if List.mem warning !active then false
        else begin
          active := warning :: !active;
          not (List.mem warning previous)
        end)
      loaded.home_warnings
  in
  state.home_active_warnings <- List.rev !active;
  { home_instructions = instructions; home_warnings = reported }

(* ================================================================== *)
(* 8. utils/home-dir find_codex_home.                                *)
(* ================================================================== *)
(* CODEX_HOME set and non-empty: must exist (NotFound wording),
   must be a directory (InvalidInput wording), canonicalized
   (failure wording keeps the io kind); the value is quoted
   with Rust Debug. Unset/empty: $HOME/.codex without existence
   checks; no home directory is NotFound with fixed wording. *)
let home_debug_quote value =
  let buf = Buffer.create (String.length value + 2) in
  Buffer.add_char buf '"';
  String.iter
    (fun c ->
      match c with
      | '"' -> Buffer.add_string buf "\\\""
      | '\\' -> Buffer.add_string buf "\\\\"
      | '\n' -> Buffer.add_string buf "\\n"
      | '\r' -> Buffer.add_string buf "\\r"
      | '\t' -> Buffer.add_string buf "\\t"
      | c -> Buffer.add_char buf c)
    value;
  Buffer.add_char buf '"';
  Buffer.contents buf

let home_env_missing_message value =
  Printf.sprintf "CODEX_HOME points to %s, but that path does not exist"
    (home_debug_quote value)

let home_env_read_failed_message value err =
  Printf.sprintf "failed to read CODEX_HOME %s: %s"
    (home_debug_quote value) err

let home_env_not_dir_message value =
  Printf.sprintf "CODEX_HOME points to %s, but that path is not a directory"
    (home_debug_quote value)

let home_env_canonicalize_message value err =
  Printf.sprintf "failed to canonicalize CODEX_HOME %s: %s"
    (home_debug_quote value) err

let home_no_home_message = "Could not find home directory"

type home_resolution =
  | Home_env_canonicalize of string
  | Home_default of string
  | Home_error of string * string (* kind, message *)

let home_resolve_plan ~codex_home_env ~home_dir =
  match codex_home_env with
  | Some value when value <> "" -> Home_env_canonicalize value
  | _ -> (
      match home_dir with
      | Some home -> Home_default (home ^ "/.codex")
      | None -> Home_error ("not_found", home_no_home_message))

(* Real filesystem execution, upstream order and wording. *)
let home_absolutize path =
  (* AbsolutePathBuf::from_absolute_path: relative paths resolve
     against the cwd and ./.. components normalize away (a .. at
     the root stays at the root). *)
  let joined =
    if path <> "" && path.[0] = '/' then path
    else Sys.getcwd () ^ "/" ^ path
  in
  let parts =
    List.fold_left
      (fun acc part ->
        match part with
        | "" | "." -> acc
        | ".." -> ( match acc with [] -> [] | _ :: rest -> rest)
        | part -> part :: acc)
      [] (String.split_on_char '/' joined)
  in
  "/" ^ String.concat "/" (List.rev parts)

let find_codex_home_from_env codex_home_env =
  let codex_home_env =
    match codex_home_env with
    | Some value when U.utf8_is_valid value -> Some value
    | _ -> None
  in
  match codex_home_env with
  | Some value when value <> "" -> (
      match Unix.stat value with
      | exception Unix.Unix_error (Unix.ENOENT, _, _) ->
          Error ("not_found", home_env_missing_message value)
      | exception Unix.Unix_error (err, _, _) ->
          Error
            ( "io",
              home_env_read_failed_message value (Unix.error_message err) )
      | stat ->
          if stat.Unix.st_kind <> Unix.S_DIR then
            Error ("invalid_input", home_env_not_dir_message value)
          else
            match Unix.realpath value with
            | canonical -> Ok canonical
            | exception Unix.Unix_error (err, _, _) ->
                Error
                  ( "io",
                    home_env_canonicalize_message value
                      (Unix.error_message err) ))
  | _ -> (
      match Sys.getenv_opt "HOME" with
      | Some home when home <> "" ->
          Ok (home_absolutize (home ^ "/.codex"))
      | _ -> Error ("not_found", home_no_home_message))

let find_codex_home () =
  find_codex_home_from_env (Sys.getenv_opt "CODEX_HOME")

(* ================================================================== *)
(* 9. build-info.                                                    *)
(* ================================================================== *)
(* Version is local_providers semver (strict parse). from_version: a parsed
   0.0.0 keeps the whole string as build_commit, any other
   parsed version gets commit "unknown", unparsable input is
   version 0.0.0 with the string as commit; target always None
   on this path. display_version: commit "dev" wins, then
   source builds show v{commit}, else v{version}. Display:
   source builds show the commit, else the bare version. *)
type build_info = {
  bi_version : Local_providers.semver;
  bi_build_commit : string;
  bi_target : string option;
}

let build_info_zero_version =
  { Local_providers.sv_major = 0; sv_minor = 0; sv_patch = 0; sv_pre = []; sv_build = [] }

let build_info_is_source info =
  info.bi_version.Local_providers.sv_major = 0
  && info.bi_version.Local_providers.sv_minor = 0
  && info.bi_version.Local_providers.sv_patch = 0

let build_info_from_version version =
  match Local_providers.semver_parse version with
  | Some parsed ->
      { bi_version = parsed;
        bi_build_commit =
          (if
             parsed.Local_providers.sv_major = 0 && parsed.Local_providers.sv_minor = 0
             && parsed.Local_providers.sv_patch = 0
           then version
           else "unknown");
        bi_target = None }
  | None ->
      { bi_version = build_info_zero_version;
        bi_build_commit = version;
        bi_target = None }

let build_info_display_version info =
  if info.bi_build_commit = "dev" then "dev"
  else if build_info_is_source info then "v" ^ info.bi_build_commit
  else "v" ^ Local_providers.semver_to_string info.bi_version

let build_info_display info =
  if build_info_is_source info then info.bi_build_commit
  else Local_providers.semver_to_string info.bi_version

(* resolve: package manifest version when present, else 0.0.0;
   commit is the stamped value ("dev" when STABLE_GIT_COMMIT
   is absent at the macro call site); target is the embedded
   CODEX_BUILD_TARGET. get/initialize share one OnceLock: the
   first resolution wins. Serde shape: version, build_commit,
   target skipped when None. *)
let build_info_resolve ~manifest_version ~build_commit ~target =
  { bi_version =
      (match manifest_version with
       | Some version -> version
       | None -> build_info_zero_version);
    bi_build_commit = build_commit;
    bi_target = Some target }

let build_info_to_json info =
  J.obj
    ([ ("version", J.str (Local_providers.semver_to_string info.bi_version));
       ("build_commit", J.str info.bi_build_commit) ]
    @ (match info.bi_target with
       | Some target -> [ ("target", J.str target) ]
       | None -> []))

(* build_id: 40 hex chars (any case) and a non-empty target, or
   None. Identity is git:{lowercase commit}:{target}; the id
   is sha256:{lowercase hex digest}. Version is excluded. *)
let build_id ~build_commit ~target =
  let is_hex c =
    (c >= '0' && c <= '9') || (c >= 'a' && c <= 'f')
    || (c >= 'A' && c <= 'F')
  in
  if
    String.length build_commit <> 40
    || not (String.for_all is_hex build_commit)
    || target = ""
  then None
  else
    let identity =
      Printf.sprintf "git:%s:%s"
        (String.lowercase_ascii build_commit)
        target
    in
    let digest = U.sha256 identity in
    let hex = Buffer.create 64 in
    String.iter
      (fun c -> Buffer.add_string hex (Printf.sprintf "%02x" (Char.code c)))
      digest;
    Some ("sha256:" ^ Buffer.contents hex)

(* build.rs: TARGET env is embedded as CODEX_BUILD_TARGET and
   the script reruns only when build.rs changes. *)
let build_rs_directives target =
  [ "cargo:rustc-env=CODEX_BUILD_TARGET=" ^ target;
    "cargo:rerun-if-changed=build.rs" ]

(* ================================================================== *)
(* 10. utils/redacted-string.                                        *)
(* ================================================================== *)
(* RedactedString: transparent serde (the real value
   serializes), Debug is the fixed placeholder, Deref/DerefMut
   expose the inner string. SerdeRedactedString: transparent
   deserialize, but Serialize always emits the placeholder;
   its derived Debug shows the inner RedactedString debug. *)
let redacted_debug = "<redacted>"
let serde_redacted_placeholder = "[redacted]"

type redacted_string = { mutable redacted_inner : string }

let redacted_of_string value = { redacted_inner = value }
let redacted_into_inner value = value.redacted_inner
let redacted_to_json value = J.str value.redacted_inner
let redacted_debug_string _value = redacted_debug
let serde_redacted_to_json _value = J.str serde_redacted_placeholder

let serde_redacted_debug_string _value =
  Printf.sprintf "SerdeRedactedString(%s)" redacted_debug

(* ================================================================== *)
(* 11. utils/rustls-provider.                                        *)
(* ================================================================== *)
let rustls_required_scheme = "ECDSA_NISTP521_SHA512"

let rustls_missing_provider_panic =
  "aws-lc-rs rustls crypto provider should be installed"

let rustls_scheme_assert_message =
  Printf.sprintf "installed rustls crypto provider must support %s"
    rustls_required_scheme

(* ensure runs once per process: install the aws-lc-rs default
   provider; if installation fails (a host already installed
   one) return silently without asserting; if it succeeds but
   no default is visible, panic; the installed provider must
   support ECDSA P-521/SHA-512 or the assert fires. *)
type rustls_ensure_verdict =
  | Rustls_already_ran
  | Rustls_host_provider_kept
  | Rustls_installed_ok
  | Rustls_panic of string

let rustls_ensure_verdict ~already_ran ~install_ok ~default_visible
    ~supported_schemes =
  if already_ran then Rustls_already_ran
  else if not install_ok then Rustls_host_provider_kept
  else if not default_visible then Rustls_panic rustls_missing_provider_panic
  else if not (List.mem rustls_required_scheme supported_schemes) then
    Rustls_panic rustls_scheme_assert_message
  else Rustls_installed_ok

let remote_home_stack =
  [ "remote_client_worker";
    "remote_client_initialize";
    "codex_home_instructions";
    "home_dir_resolution";
    "build_info";
    "redacted_string";
    "rustls_provider" ]
