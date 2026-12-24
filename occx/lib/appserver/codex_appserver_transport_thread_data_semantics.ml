(* Completeness deepening round 3 (appserver line): behavioral 1:1
   transcription of generic-note Partial modules transport/mod,
   transport/websocket, transport/unix_socket, protocol v2
   thread_data, turn, turn_metadata (openai/codex 52baeae).
   Listen-URL parsing, queue/overload decisions, websocket frame
   routing, control-socket guards and wire-shape conversions;
   live sockets/zstd codec stay in COVERAGE.md. *)

module J = Codex_json

let starts_with prefix s =
  let n = String.length prefix in
  String.length s >= n && String.sub s 0 n = prefix

let join_path parts =
  List.fold_left
    (fun acc part ->
      if acc = "" then part
      else if acc.[String.length acc - 1] = '/' then acc ^ part
      else acc ^ "/" ^ part)
    "" parts

(* ---------- transport/mod.rs ---------- *)

let channel_capacity = 128
let internal_error_code = -32603
let overloaded_error_code = -32001
let default_listen_url = "stdio://"

let daemon_recovery_file_path codex_home =
  join_path [ codex_home; "app-server-daemon"; "loaded-threads.json" ]

let app_server_control_socket_path codex_home =
  join_path
    [ codex_home; "app-server-control"; "app-server-control.sock" ]

let app_server_startup_lock_path codex_home =
  join_path
    [ codex_home; "app-server-control"; "app-server-startup.lock" ]

type transport =
  | Stdio
  | Unix_socket of string
  | Web_socket of string
  | Off

let transport_parse_error_display = function
  | `Unsupported url ->
      Printf.sprintf
        "unsupported --listen URL `%s`; expected `stdio://`, `unix://`, \
         `unix://PATH`, `ws://IP:PORT`, or `off`"
        url
  | `Invalid_unix (url, message) ->
      Printf.sprintf
        "invalid unix socket --listen URL `%s`; failed to resolve socket \
         path: %s"
        url message
  | `Invalid_websocket url ->
      Printf.sprintf
        "invalid websocket --listen URL `%s`; expected `ws://IP:PORT`" url

(* SocketAddr parse: IP:PORT with numeric port; hostnames rejected. *)
let valid_socket_addr s =
  match String.rindex_opt s ':' with
  | None -> false
  | Some i ->
      let host = String.sub s 0 i in
      let port =
        String.sub s (i + 1) (String.length s - i - 1)
      in
      let digits str =
        str <> ""
        && String.for_all (fun c -> c >= '0' && c <= '9') str
      in
      digits port
      && int_of_string port <= 65535
      &&
      if starts_with "[" host then
        String.length host > 2 && host.[String.length host - 1] = ']'
      else
        let parts = String.split_on_char '.' host in
        List.length parts = 4
        && List.for_all
             (fun p -> digits p && int_of_string p <= 255)
             parts

let transport_from_listen_url ~codex_home ~cwd url =
  if url = default_listen_url then Ok Stdio
  else if starts_with "unix://" url then
    let raw = String.sub url 7 (String.length url - 7) in
    if raw = "" then
      match codex_home with
      | Some home -> Ok (Unix_socket (app_server_control_socket_path home))
      | None ->
          Error
            (`Invalid_unix
               (url, "failed to resolve CODEX_HOME: CODEX_HOME is not set"))
    else if starts_with "/" raw then Ok (Unix_socket raw)
    else Ok (Unix_socket (join_path [ cwd; raw ]))
  else if url = "off" then Ok Off
  else if starts_with "ws://" url then
    let addr = String.sub url 5 (String.length url - 5) in
    if valid_socket_addr addr then Ok (Web_socket addr)
    else Error (`Invalid_websocket url)
  else Error (`Unsupported url)

type connection_origin = Stdio_origin | In_process | Web_socket_origin | Remote_control

let next_connection_id counter =
  let id = !counter in
  counter := id + 1;
  id

(* Enqueue: closed -> false; full+request -> overload error to
   writer (full writer drops it, still true; closed writer false);
   full+non-request waits (forwarded). *)
type enqueue_decision =
  | Enqueued
  | Closed
  | Overload_sent
  | Overload_dropped_writer_full
  | Overload_writer_closed
  | Wait_and_forward

let enqueue_decide ~queue ~is_request ~writer =
  match queue with
  | `Ok -> Enqueued
  | `Closed -> Closed
  | `Full ->
      if not is_request then Wait_and_forward
      else
        match writer with
        | `Ok -> Overload_sent
        | `Full -> Overload_dropped_writer_full
        | `Closed -> Overload_writer_closed

let overload_error id =
  J.Object
    [
      ("id", id);
      ( "error",
        J.Object
          [
            ("code", J.int overloaded_error_code);
            ("message", J.String "Server overloaded; retry later.");
          ] );
    ]

let response_serialization_error id err =
  J.Object
    [
      ("id", id);
      ( "error",
        J.Object
          [
            ("code", J.int internal_error_code);
            ( "message",
              J.String ("failed to serialize response: " ^ err) );
          ] );
    ]

(* Only Response serialization failure falls back to an error
   frame; other outgoing kinds drop. *)
let serialize_outgoing_fallback ~kind ~id ~err =
  match kind with
  | `Response -> Some (response_serialization_error id err)
  | `Notification | `Error | `Request -> None

(* ---------- transport/websocket.rs ---------- *)

let websocket_outbound_channel_capacity = 32 * 1024
let max_decompressed_message_size = 64 lsl 20

let websocket_banner addr ~loopback =
  [
    "codex app-server (WebSockets)";
    "  listening on: ws://" ^ addr;
    "  readyz: http://" ^ addr ^ "/readyz";
    "  healthz: http://" ^ addr ^ "/healthz";
    "  note: "
    ^ (if loopback then
         "binds localhost only (use SSH port-forwarding for remote access)"
       else "websocket auth is required for non-localhost listeners");
  ]

let websocket_origin_rejected ~has_origin = has_origin
let health_check_status path = if path = "/readyz" || path = "/healthz" then 200 else 404

let websocket_compression_negotiated ~server_zstd ~header_value =
  server_zstd && header_value = Some "zstd-stream-v1"

let websocket_non_loopback_refusal addr =
  Printf.sprintf
    "refusing to start non-loopback websocket listener %s without auth; \
     configure `--ws-auth capability-token` or `--ws-auth \
     signed-bearer-token`"
    addr

type incoming_ws =
  | Ws_text of string
  | Ws_binary of string
  | Ws_ping of string
  | Ws_pong
  | Ws_close
  | Ws_frame (* tungstenite raw frame: ignored *)

type ws_inbound_action =
  | Ws_enqueue of string
  | Ws_reply_pong of string
  | Ws_continue
  | Ws_break of string

let websocket_inbound_decide ~compressed message =
  match message with
  | Ws_text text ->
      if compressed then
        Ws_break "unexpected text on compressed websocket connection"
      else Ws_enqueue text
  | Ws_binary payload ->
      if compressed then Ws_enqueue payload
      else Ws_continue (* dropping unsupported binary websocket message *)
  | Ws_ping payload -> Ws_reply_pong payload
  | Ws_pong -> Ws_continue
  | Ws_close -> Ws_break "close"
  | Ws_frame -> Ws_continue

(* Ping reply through bounded control queue: closed/full breaks. *)
let websocket_ping_reply_decide = function
  | `Ok -> Ws_continue
  | `Closed -> Ws_break "control queue closed"
  | `Full ->
      Ws_break
        "websocket control queue full while replying to ping; closing \
         connection"

type ws_outbound_frame = Ws_out_text of string | Ws_out_binary of string

let websocket_outbound_frame ~compressed ~json ~encode =
  if not compressed then Ok (Ws_out_text json)
  else
    match encode json with
    | Ok payload -> Ok (Ws_out_binary payload)
    | Error err -> Error ("websocket compression error: " ^ err)

(* ---------- transport/unix_socket.rs ---------- *)

let control_socket_mode = 0o600
let control_socket_parent_mode = 0o700
let max_unfragmented_message_bytes_header =
  "x-codex-websocket-max-unfragmented-message-bytes"

let socket_parent_acceptable ~is_dir ~uid ~euid ~mode =
  is_dir
  && (uid = 0 || uid = euid)
  && not (mode land 0o022 <> 0 && mode land 0o1000 = 0)

let socket_parent_error =
  "socket parent must be owned by the user or root and prevent other \
   users from replacing socket entries"

type control_handshake =
  | Daemon_shutdown_request
  | Daemon_shutdown_forbidden
  | Control_websocket of bool (* negotiated zstd *)

let control_socket_handshake ~path ~shutdown_managed ~server_zstd
    ~header_value =
  if path = "/daemon/shutdown" then
    if shutdown_managed then Daemon_shutdown_request
    else Daemon_shutdown_forbidden
  else
    Control_websocket
      (websocket_compression_negotiated ~server_zstd ~header_value)

let daemon_shutdown_forbidden_body = "unmanaged server"
let daemon_shutdown_ack_wait_seconds = 2

(* Shutdown only when first text frame equals own pid exactly. *)
let daemon_shutdown_accepted ~pid ~first_frame =
  first_frame = Some (string_of_int pid)

type prepare_socket_decision =
  | Prepare_ok
  | Prepare_remove_stale
  | Prepare_remove_dangling_alias
  | Prepare_addr_in_use of string
  | Prepare_not_socket of string
  | Prepare_propagate_error

let prepare_control_socket_decide ~path ~connect ~exists ~is_own_alias
    ~is_stale_socket =
  match connect with
  | `Connected ->
      Prepare_addr_in_use
        ("app-server control socket is already in use at " ^ path)
  | `Not_found | `Connection_refused ->
      if is_own_alias then Prepare_remove_dangling_alias
      else if not exists then Prepare_ok
      else if not is_stale_socket then
        Prepare_not_socket
          ("app-server control socket path exists and is not a socket: "
         ^ path)
      else Prepare_remove_stale
  | `Other_error ->
      if not exists then Prepare_ok else Prepare_propagate_error

let verified_daemon_socket ~alias_points_to_protected ~dir_is_dir ~dir_uid
    ~euid ~dir_mode =
  alias_points_to_protected && dir_is_dir && dir_uid = euid
  && dir_mode land 0o777 = 0o700

let protected_socket_path_error = function
  | `No_parent -> "socket path must have a parent"
  | `No_filename -> "socket path must have a filename"

let startup_lock_retry_ms = 10

let startup_lock_matches ~locked_dev ~locked_ino ~path =
  match path with
  | None -> false
  | Some (dev, ino) -> locked_dev = dev && locked_ino = ino

let accept_error_recoverable kind =
  List.mem kind [ "connectionAborted"; "connectionReset"; "interrupted" ]

let accept_error_retry_seconds = 1

(* ---------- protocol v2 thread_data.rs ---------- *)
(* SessionSource wire camelCase with vscode rename, default
   VsCode, unknown -> Unknown; core Mcp <-> AppServer, Internal
   renders Unknown.  ThreadHistoryMode lowercase default legacy.
   ThreadSource string form, feature passthrough. *)

let session_source_default = "vscode"

let session_source_of_core = function
  | "cli" -> "cli"
  | "vscode" -> "vscode"
  | "exec" -> "exec"
  | "mcp" -> "appServer"
  | "internal" -> "unknown"
  | "unknown" -> "unknown"
  | custom -> custom

let session_source_to_core = function
  | "cli" -> "cli"
  | "vscode" -> "vscode"
  | "exec" -> "exec"
  | "appServer" -> "mcp"
  | _ -> "unknown"

let session_source_of_wire wire =
  if
    List.mem wire [ "cli"; "vscode"; "exec"; "appServer"; "unknown" ]
    || starts_with "custom" wire || starts_with "subAgent" wire
  then wire
  else "unknown"

let thread_history_mode_default = "legacy"

let thread_history_mode_of_wire = function
  | "legacy" -> Some "legacy"
  | "paginated" -> Some "paginated"
  | _ -> None

let thread_source_of_string = function
  | "user" -> `User
  | "subagent" -> `Subagent
  | "guardian_review" -> `Guardian_review
  | "memory_consolidation" -> `Memory_consolidation
  | other -> `Feature other

let thread_source_to_string = function
  | `User -> "user"
  | `Subagent -> "subagent"
  | `Guardian_review -> "guardian_review"
  | `Memory_consolidation -> "memory_consolidation"
  | `Feature feature -> feature

(* Thread compatibility decoder defaults: environments/section/
   sectionEnteredAt/projectId default null, historyMode legacy. *)
let thread_compat_defaults json =
  let ensure key value fields =
    if List.mem_assoc key fields then fields else fields @ [ (key, value) ]
  in
  match json with
  | J.Object fields ->
      J.Object
        (fields
        |> ensure "environments" J.Null
        |> ensure "section" J.Null
        |> ensure "sectionEnteredAt" J.Null
        |> ensure "projectId" J.Null
        |> ensure "historyMode" (J.String "legacy"))
  | other -> other

let turn_items_view_default = "full"

let turn_items_view_of_wire = function
  | "notLoaded" -> Some "notLoaded"
  | "summary" -> Some "summary"
  | "full" -> Some "full"
  | _ -> None

(* TurnError from core ErrorEvent: additionalDetails always None. *)
let turn_error_of_core ~message ~codex_error_info ~misalignment =
  J.Object
    [
      ("message", J.String message);
      ("codexErrorInfo", Option.value codex_error_info ~default:J.Null);
      ("additionalDetails", J.Null);
      ("misalignment", Option.value misalignment ~default:J.Null);
    ]

(* Misalignment debug redacts explanation/steer/review target. *)
let misalignment_debug ~error_type ~has_explanation ~has_steer
    ~has_review_target =
  Printf.sprintf
    "MisalignmentErrorDetails { error_type: %s, \
     has_detailed_explanation: %b, has_steer: %b, has_review_target: %b }"
    (Option.value error_type ~default:"None")
    has_explanation has_steer has_review_target

let misalignment_steer_debug = "MisalignmentSteer { message: \"[REDACTED]\" }"

(* ---------- protocol v2 turn.rs ---------- *)

let turn_status_of_wire = function
  | "completed" -> Some "completed"
  | "interrupted" -> Some "interrupted"
  | "failed" -> Some "failed"
  | "inProgress" -> Some "inProgress"
  | _ -> None

let turn_settings_update_status_of_wire = function
  | "applied" -> Some "applied"
  | "targetUnavailable" -> Some "targetUnavailable"
  | _ -> None

let additional_context_kind_of_wire = function
  | "untrusted" -> Some "untrusted"
  | "application" -> Some "application"
  | _ -> None

let cyber_access_program_roundtrip = function
  | "standard" -> Some "standard"
  | "daybreakBlue" -> Some "daybreakBlue"
  | "daybreakRed" -> Some "daybreakRed"
  | _ -> None

let turn_plan_step_status_of_core = function
  | "pending" -> Some "pending"
  | "inProgress" -> Some "inProgress"
  | "completed" -> Some "completed"
  | _ -> None

type text_element = {
  byte_range : int * int;
  mutable placeholder : string option;
}

let text_element_new byte_range placeholder = { byte_range; placeholder }
let text_element_set_placeholder el placeholder = el.placeholder <- placeholder

(* Untagged image/audio reference: url -> inline, fileId -> file. *)
let media_reference_of_json json =
  match (J.string_field "url" json, J.string_field "fileId" json) with
  | Some url, _ -> Some (`Inline url)
  | None, Some file_id -> Some (`File file_id)
  | None, None -> None

let user_input_type_of_wire = function
  | "text" | "image" | "localImage" | "audio" | "localAudio" | "skill"
  | "mention" as kind ->
      Some kind
  | _ -> None

(* text_char_count counts Unicode scalar values of text inputs. *)
let utf8_char_count s =
  let count = ref 0 in
  String.iter
    (fun c -> if Char.code c land 0xc0 <> 0x80 then incr count)
    s;
  !count

let user_input_text_char_count = function
  | `Text text -> utf8_char_count text
  | `Other -> 0

(* ---------- protocol v2 turn_metadata.rs ---------- *)

let metadata_resource_activity_of_wire = function
  | "read" -> Some "read"
  | "created" -> Some "created"
  | "updated" -> Some "updated"
  | _ -> None

let metadata_record_type_of_wire = function
  | "fileEdits" | "toolCard" | "mcpToolCall" | "agent" | "command"
  | "reasoning" | "commentary" | "steer" | "steerInlineImage"
  | "attachment" | "generatedImage" | "webSearch" as kind ->
      Some kind
  | _ -> None

let metadata_agent_activity_type_of_wire = function
  | "lifecycle" | "collaboration" | "participant" as kind -> Some kind
  | _ -> None

let metadata_tool_card_type_of_wire = function
  | "page" | "drive" | "siteSchedule" | "site" | "browserTool"
  | "environmentReview" | "createdTask" | "automationView"
  | "automationDelete" | "environmentSetup" as kind ->
      Some kind
  | _ -> None

let automation_delete_status_of_wire = function
  | "deleted" -> Some "deleted"
  | "not_found" -> Some "not_found"
  | _ -> None

let automation_kind_of_wire = function
  | "cron" -> Some "cron"
  | "heartbeat" -> Some "heartbeat"
  | _ -> None

let web_mcp_call_kind_of_wire = function
  | "listTools" -> Some "listTools"
  | "invokeTool" -> Some "invokeTool"
  | _ -> None

(* SteerInlineImage clientId only meaningful at content index 0;
   optional fields skipped when None. *)
let steer_inline_image_json ~image_ref ~detail ~content_index ~client_id =
  J.Object
    ([ ("type", J.String "steerInlineImage") ]
    @ (match image_ref with
       | Some value -> [ ("imageRef", value) ]
       | None -> [])
    @ (match detail with
       | Some value -> [ ("detail", J.String value) ]
       | None -> [])
    @ [ ("contentIndex", J.int content_index) ]
    @
    match client_id with
    | Some value when content_index = 0 -> [ ("clientId", J.String value) ]
    | _ -> [])

(* Collaboration assignmentPreviewDeferred skipped when false. *)
let collaboration_deferred_field deferred =
  if deferred then [ ("assignmentPreviewDeferred", J.Bool true) ] else []

let transcribed_modules =
  [
    ("app-server-transport/src/transport/websocket.rs", 486);
    ("app-server-protocol/src/protocol/v2/thread_data.rs", 541);
    ("app-server-transport/src/transport/unix_socket.rs", 544);
    ("app-server-protocol/src/protocol/v2/turn_metadata.rs", 559);
    ("app-server-transport/src/transport/mod.rs", 591);
    ("app-server-protocol/src/protocol/v2/turn.rs", 694);
  ]
