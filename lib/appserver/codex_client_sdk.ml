(* Client SDK semantic surface: app-server client crates +
   language SDKs, as pure decisions / state machines / wording
   (no socket is opened and no login/dialogue flow runs; hard
   rule to 2026-12-24 07:36 CST).  Upstream baseline
   openai/codex 52baeae, modules:
   - codex-rs/app-server-remote-client/src/{lib,remote,
     event_queue,remote_websocket,websocket_compression}.rs
     (TypedRequestError, decode_typed_response, AppServerEvent,
     RemoteAppServerClient worker routing, initialize
     handshake + metadata extraction, event-queue MCP-progress
     coalescing)
   - codex-rs/app-server-client/src/{lib,server_request,
     remote_addr,path}.rs (InProcessAppServerClient facade,
     AppServerClient / AppServerRequestHandle dispatch over
     Cloud|InProcess|Remote, AppServerReplyHandle single-use
     claim, apply_search_preference, resolve_remote_addr /
     resolve_remote_endpoint, AppServerPath)
   - sdk/python/src/openai_codex/{errors,retry,api,_sandbox,
     _approval_mode}.py (map_jsonrpc_error classification,
     is_retryable_error, retry_on_overload schedule, public
     API surface, Sandbox/ApprovalMode presets)
   - sdk/typescript/src/{index,codex,thread,events,items,
     threadOptions,turnOptions,codexOptions}.ts (public export
     surface, Thread.run aggregation semantics)
   The async runtime behind the decisions (tokio worker tasks,
   websocket dial, in-process MessageProcessor) and the cloud
   backend (app-server-client/src/cloud*.rs, cloud_backend/)
   are the integrator/live backends behind this surface; the
   Cloud arm is represented in dispatch decisions and error
   wording only.
   Reuse note (iron rule): Codex_json / Codex_rpc /
   Codex_responses (typed response decode) / Codex_methods
   reused in-directory (ococ lib/mcp.ml + lib/acp.ml
   JSON-RPC framing ancestry, see COVERAGE.md); ococ has no
   app-server client, so the SDK surface is new write. *)

module J = Codex_json
module R = Codex_rpc

(* ================= constants (verbatim) ================= *)

let shutdown_timeout_secs = 5 (* remote-client SHUTDOWN_TIMEOUT *)
let in_process_shutdown_timeout_secs = 45
let connect_timeout_secs = 10
let initialize_timeout_secs = 10
let remote_max_websocket_message_size = 128 lsl 20
let uds_websocket_handshake_url = "ws://localhost/rpc"
let initialize_request_id = R.String_id "initialize"

(* ================= TypedRequestError ================= *)

(* remote-client lib.rs: layered error keeping transport,
   server JSON-RPC, and response-decode failures distinct. *)
type typed_request_error =
  | Transport of { method_ : string; source : string }
  | Server of { method_ : string; source : R.error }
  | Deserialize of { method_ : string; source : string }

let typed_request_error_to_string = function
  | Transport { method_; source } ->
      Printf.sprintf "%s transport error: %s" method_ source
  | Server { method_; source } ->
      let base =
        Printf.sprintf "%s failed: %s (code %d)" method_ source.R.message
          source.R.code
      in
      (match source.R.data with
      | Some data -> base ^ ", data: " ^ J.to_string data
      | None -> base)
  | Deserialize { method_; source } ->
      Printf.sprintf "%s response decode error: %s" method_ source

(* decode_typed_response: transport error first, then server
   error, then serde_json::from_value::<T> decode of the result
   (here: the method's response descriptor, codex_responses). *)
type request_result = (J.t, R.error) result

let decode_typed_response ~method_ (response : (request_result, string) result) :
    (J.t, typed_request_error) result =
  match response with
  | Error source -> Error (Transport { method_; source })
  | Ok (Error source) -> Error (Server { method_; source })
  | Ok (Ok result) -> (
      match Codex_responses.decode_client_response method_ result with
      | Ok decoded -> Ok decoded
      | Error source -> Error (Deserialize { method_; source }))

(* ================= events ================= *)

(* InProcessServerEvent / AppServerEvent (remote-client lib.rs).
   Lagged is a transport health marker, not an application
   event.  Cloud-only variants ride as named payloads. *)
type in_process_event =
  | In_server_request of J.t (* boxed ServerRequest *)
  | In_server_notification of J.t
  | In_lagged of { skipped : int }

type app_server_event =
  | Lagged of { skipped : int }
  | Server_notification of J.t
  | Server_request of J.t
  | Cloud_inventory_changed of J.t option
  | Thread_stream_disconnected of J.t (* ErrorNotification *)
  | Thread_stream_reconnected of string
  | Disconnected of { message : string }

let app_server_event_of_in_process = function
  | In_lagged { skipped } -> Lagged { skipped }
  | In_server_notification n -> Server_notification n
  | In_server_request r -> Server_request r

(* ================= event queue coalescing ================= *)

(* event_queue.rs: unbounded queue; only McpToolCallProgress
   notifications are bounded/coalesced.  The first update for
   a (threadId, turnId, itemId) key reserves a queue position
   with its message taken out; later updates replace the
   pending message in place and enqueue nothing; a new key
   beyond progress_capacity is dropped silently (send still
   succeeds).  recv restores the latest message into the
   dequeued progress event (empty string if somehow absent).
   All other events pass through unchanged, so unread events
   never block request replies. *)
module Event_queue = struct
  type key = string * string * string

  type 'e t = {
    mutable queue : 'e list;
    mutable pending : (key * string) list;
    progress_capacity : int;
  }

  let create progress_capacity =
    { queue = []; pending = []; progress_capacity }

  (* progress_of extracts (key, message) from an event whose
     notification is McpToolCallProgress, else None.  The
     caller supplies it per event type (InProcess/AppServer),
     mirroring the upstream Event trait. *)
  let send t ~progress_of event =
    match progress_of event with
    | Some (key, message) ->
        if
          List.length t.pending >= t.progress_capacity
          && not (List.mem_assoc key t.pending)
        then () (* dropped, send succeeds *)
        else if List.mem_assoc key t.pending then
          t.pending <-
            List.map
              (fun (k, m) -> if k = key then (k, message) else (k, m))
              t.pending
        else begin
          t.pending <- t.pending @ [ (key, message) ];
          t.queue <- t.queue @ [ event ]
        end
    | None -> t.queue <- t.queue @ [ event ]

  let recv t ~progress_of ~with_message =
    match t.queue with
    | [] -> None
    | event :: rest ->
        t.queue <- rest;
        (match progress_of event with
        | Some (key, _) ->
            let message =
              Option.value (List.assoc_opt key t.pending) ~default:""
            in
            t.pending <- List.remove_assoc key t.pending;
            Some (with_message event message)
        | None -> Some event)
end

(* McpToolCallProgress notification shape for progress_of:
   {method:"item/mcpToolCall/progress", params:{threadId,
   turnId, itemId, message}} on the wire; the typed event
   carries the same fields. *)
let progress_of_notification (notification : J.t) :
    (Event_queue.key * string) option =
  match J.string_field "method" notification with
  | Some "item/mcpToolCall/progress" -> (
      match J.find "params" notification with
      | Some params -> (
          match
            ( J.string_field "threadId" params,
              J.string_field "turnId" params,
              J.string_field "itemId" params,
              J.string_field "message" params )
          with
          | Some thread_id, Some turn_id, Some item_id, Some message ->
              Some ((thread_id, turn_id, item_id), message)
          | _ -> None)
      | None -> None)
  | _ -> None

(* ================= initialize params ================= *)

(* InProcessClientStartArgs::initialize_params and
   RemoteAppServerConnectArgs::initialize_params build the
   identical shape: clientInfo {name, title:null, version},
   capabilities {requiredHumanApproval, explicitGatewayOauth:
   false, experimentalApi, requestAttestation: false,
   extensions: null, optOutNotificationMethods (None when
   empty), mcpServerOpenaiFormElicitation}. *)
let initialize_params ~client_name ~client_version ~required_human_approval
    ~experimental_api ~mcp_server_openai_form_elicitation
    ~opt_out_notification_methods : J.t =
  J.Object
    [
      ( "clientInfo",
        J.Object
          [
            ("name", J.String client_name);
            ("title", J.Null);
            ("version", J.String client_version);
          ] );
      ( "capabilities",
        J.Object
          [
            ("requiredHumanApproval", J.Bool required_human_approval);
            ("explicitGatewayOauth", J.Bool false);
            ("experimentalApi", J.Bool experimental_api);
            ("requestAttestation", J.Bool false);
            ("extensions", J.Null);
            ( "optOutNotificationMethods",
              match opt_out_notification_methods with
              | [] -> J.Null
              | methods -> J.Array (List.map (fun m -> J.String m) methods) );
            ( "mcpServerOpenaiFormElicitation",
              J.Bool mcp_server_openai_form_elicitation );
          ] );
    ]

(* channel_capacity is clamped to at least 1 on both clients *)
let clamp_channel_capacity n = max 1 n

(* ================= search preference ================= *)

(* prefer_search_mcp (in-process start): experimental_api &&
   session_source in {Cli, Exec} && Feature::PreferSearchMcp.
   Remote: explicit prefer_search_mcp() opt-in on the client,
   captured into request handles at creation. *)
let in_process_prefer_search_mcp ~experimental_api ~session_source
    ~feature_enabled =
  experimental_api
  && (session_source = "cli" || session_source = "exec")
  && feature_enabled

(* apply_search_preference: thread/start|resume, and
   thread/fork unless experimental_prediction_mode, get
   useSearchMcp = true inserted only when unset
   (get_or_insert).  thread/start with a Feature thread_source
   and explicitly empty environments is exempt.  Applied once
   at dispatch (in-process worker / remote request handle),
   never for Cloud. *)
let apply_search_preference ~method_ (params : J.t) : J.t =
  let set_if_unset fields =
    match List.assoc_opt "useSearchMcp" fields with
    | Some (J.Bool _) -> params
    | _ ->
        J.Object
          (List.filter (fun (k, _) -> k <> "useSearchMcp") fields
          @ [ ("useSearchMcp", J.Bool true) ])
  in
  match (method_, params) with
  | "thread/start", J.Object fields ->
      let feature_source =
        match J.find "threadSource" params with
        | Some (J.Object source) -> List.mem_assoc "feature" source
        | _ -> false
      in
      let empty_environments =
        match J.find "environments" params with
        | Some (J.Array []) -> true
        | _ -> false
      in
      if feature_source && empty_environments then params
      else set_if_unset fields
  | "thread/resume", J.Object fields -> set_if_unset fields
  | "thread/fork", J.Object fields ->
      if J.bool_field "experimentalPredictionMode" params = Some true then
        params
      else set_if_unset fields
  | _ -> params

(* ================= reply handle ================= *)

(* AppServerReplyHandle (server_request.rs): clones share a
   single-use claim; only the first resolve/reject is
   submitted, later attempts fail InvalidInput with the
   verbatim wording.  Dropping sends nothing; a stale
   connection returns its normal I/O error; no retries; the
   reply always targets the originating connection (request
   ids may be reused by other connections). *)
module Reply_handle = struct
  type t = { request_id : R.request_id; claimed : bool ref }

  let create request_id = { request_id; claimed = ref false }
  let clone t = t (* clones share the claim *)

  let claim t : (unit, string) result =
    if !(t.claimed) then Error "app-server reply handle already used"
    else begin
      t.claimed := true;
      Ok ()
    end

  let resolve t result =
    match claim t with
    | Error _ as err -> err
    | Ok () ->
        Ok
          (J.Object
             [
               ("id", R.request_id_to_json t.request_id);
               ("result", result);
             ])

  let reject t (error : R.error) =
    match claim t with
    | Error _ as err -> err
    | Ok () -> Ok (Codex_responses.server_reject_to_json ~request_id:t.request_id error)

  let debug_string = "AppServerReplyHandle([redacted])"
end

(* ================= in-process facade decisions ================= *)

(* Worker command channel closed wordings (lib.rs), by
   operation: the send side reports the worker channel, the
   await side the per-operation channel. *)
let in_process_worker_closed = "in-process app-server worker channel is closed"

let in_process_channel_closed = function
  | "request" -> "in-process app-server request channel is closed"
  | "notify" -> "in-process app-server notify channel is closed"
  | "resolve" -> "in-process app-server resolve channel is closed"
  | "reject" -> "in-process app-server reject channel is closed"
  | "shutdown" -> "in-process app-server shutdown channel is closed"
  | other -> "in-process app-server " ^ other ^ " channel is closed"

(* Requests whose detached worker future is cancelled when the
   caller's response receiver drops (drop guard cancels
   verification and search). *)
let in_process_cancellable_methods =
  [
    "userVerification/status";
    "userVerification/enroll";
    "userVerification/delete";
    "userVerification/verify";
    "thread/search";
    "thread/search/stream";
  ]

let in_process_request_cancellable method_ =
  List.mem method_ in_process_cancellable_methods

(* ChatgptAuthTokensRefresh server requests are rejected
   in-worker on the in-process client (never delivered as
   events), code -32000 -- a client-side code, not part of
   the server error table. *)
let in_process_auth_refresh_rejection : R.error =
  {
    R.code = -32000;
    message =
      "chatgpt auth token refresh is not supported for in-process \
       app-server clients";
    data = None;
  }

(* AppServerClient / AppServerRequestHandle dispatch:
   platform_family/os: InProcess = local consts, Remote =
   initialize metadata, Cloud = None.  codex_home likewise.
   Cloud-only operations bail with verbatim wording on the
   other transports. *)
type transport = Cloud | In_process | Remote

let transport_name = function
  | Cloud -> "cloud"
  | In_process -> "inProcess"
  | Remote -> "remote"

let cloud_account_skills_error = function
  | Cloud -> None
  | In_process | Remote ->
      Some "Account skill discovery requires the native Cloud transport."

let cloud_environment_selection_error = function
  | Cloud -> None
  | In_process | Remote ->
      Some "Selecting an environment requires the native Cloud transport."

(* ================= remote endpoint ================= *)

type remote_endpoint =
  | Web_socket of { websocket_url : string; auth_token : string option }
  | Unix_socket of { socket_path : string }

(* websocket_url_supports_auth_token: wss with any host, or
   ws loopback only (localhost domain case-insensitive, IPv4/
   IPv6 loopback).  Bearer tokens never go over plaintext
   remote ws. *)
let is_loopback_host host =
  let host = String.lowercase_ascii host in
  host = "localhost" || host = "::1"
  ||
  match String.split_on_char '.' host with
  | [ "127"; _; _; _ ] -> true
  | _ -> false

let parse_url url =
  match String.index_opt url ':' with
  | None -> None
  | Some i ->
      let scheme = String.sub url 0 i in
      let rest = String.sub url (i + 3) (String.length url - i - 3) in
      if String.length url < i + 3 || String.sub url (i + 1) 2 <> "//" then
        None
      else
        let authority_end =
          let rec find j =
            if j >= String.length rest then j
            else if rest.[j] = '/' || rest.[j] = '?' || rest.[j] = '#' then j
            else find (j + 1)
          in
          find 0
        in
        let authority = String.sub rest 0 authority_end in
        let path_and_rest =
          String.sub rest authority_end (String.length rest - authority_end)
        in
        let host_port =
          match String.rindex_opt authority '@' with
          | Some at ->
              String.sub authority (at + 1) (String.length authority - at - 1)
          | None -> authority
        in
        let host, port =
          if String.length host_port > 0 && host_port.[0] = '[' then
            match String.index_opt host_port ']' with
            | Some close ->
                let host = String.sub host_port 1 (close - 1) in
                let port =
                  if
                    close + 1 < String.length host_port
                    && host_port.[close + 1] = ':'
                  then
                    int_of_string_opt
                      (String.sub host_port (close + 2)
                         (String.length host_port - close - 2))
                  else None
                in
                (host, port)
            | None -> (host_port, None)
          else
            match String.rindex_opt host_port ':' with
            | Some colon -> (
                match
                  int_of_string_opt
                    (String.sub host_port (colon + 1)
                       (String.length host_port - colon - 1))
                with
                | Some port -> (String.sub host_port 0 colon, Some port)
                | None -> (host_port, None))
            | None -> (host_port, None)
        in
        Some (scheme, host, port, path_and_rest, authority)

let websocket_url_supports_auth_token url =
  match parse_url url with
  | Some ("wss", host, _, _, _) -> host <> ""
  | Some ("ws", host, _, _, _) -> is_loopback_host host
  | _ -> false

(* resolve_remote_addr: unix://[PATH] (empty = CODEX_HOME
   control socket, resolved by caller), else ws/wss URL with
   explicit port (default port counts only when written out),
   path exactly "/", no query/fragment. *)
let invalid_remote_addr addr =
  Printf.sprintf
    "invalid remote address `%s`; expected `ws://host:port`, \
     `wss://host:port`, `unix://`, or `unix://PATH`"
    addr

let resolve_remote_addr ~control_socket_path addr :
    (remote_endpoint, string) result =
  let prefix = "unix://" in
  if
    String.length addr >= String.length prefix
    && String.sub addr 0 (String.length prefix) = prefix
  then
    let path =
      String.sub addr (String.length prefix)
        (String.length addr - String.length prefix)
    in
    Ok
      (Unix_socket
         { socket_path = (if path = "" then control_socket_path else path) })
  else
    match parse_url addr with
    | Some ((("ws" | "wss") as scheme), host, port, path, _)
      when host <> "" && port <> None && (path = "/" || path = "") ->
        (* explicit port present in the spelling (parse_url only
           reports a written port); path "/" only *)
        if path = "" then Error (invalid_remote_addr addr)
        else
          let _ = scheme in
          Ok (Web_socket { websocket_url = addr; auth_token = None })
    | _ -> Error (invalid_remote_addr addr)

(* resolve_remote_endpoint: --remote-auth-token-env requires
   --remote and a token-capable endpoint; the env var must be
   set and non-empty after trimming. *)
let resolve_remote_endpoint ~control_socket_path ~remote
    ~remote_auth_token_env ~get_env : (remote_endpoint option, string) result =
  let endpoint =
    match remote with
    | None -> Ok None
    | Some addr -> (
        match resolve_remote_addr ~control_socket_path addr with
        | Ok endpoint -> Ok (Some endpoint)
        | Error _ as err -> err)
  in
  match (endpoint, remote_auth_token_env) with
  | (Error _ as err), _ -> err
  | Ok endpoint, None -> Ok endpoint
  | Ok None, Some _ ->
      Error "`--remote-auth-token-env` requires `--remote`."
  | Ok (Some (Unix_socket _)), Some _ ->
      Error
        "`--remote-auth-token-env` requires a `wss://` or loopback `ws://` \
         remote."
  | Ok (Some (Web_socket { websocket_url; _ })), Some env_var ->
      if not (websocket_url_supports_auth_token websocket_url) then
        Error
          "`--remote-auth-token-env` requires a `wss://` or loopback `ws://` \
           remote."
      else
        match get_env env_var with
        | None ->
            Error
              (Printf.sprintf "environment variable `%s` is not set" env_var)
        | Some raw ->
            let token = String.trim raw in
            if token = "" then
              Error
                (Printf.sprintf "environment variable `%s` is empty" env_var)
            else
              Ok
                (Some
                   (Web_socket
                      { websocket_url; auth_token = Some token }))

(* connect_websocket_endpoint validation order: URL parse,
   then auth-token scheme gate, then header value. *)
let remote_auth_token_scheme_error url =
  Printf.sprintf
    "remote auth tokens require `wss://` or loopback `ws://` URLs; got `%s`"
    url

let remote_worker_closed = "remote app-server worker channel is closed"

let remote_channel_closed = function
  | "request" -> "remote app-server request channel is closed"
  | "notify" -> "remote app-server notify channel is closed"
  | "resolve" -> "remote app-server resolve channel is closed"
  | "reject" -> "remote app-server reject channel is closed"
  | other -> "remote app-server " ^ other ^ " channel is closed"

(* ================= remote worker routing ================= *)

(* Worker decisions over inbound frames (remote.rs):
   Response/Error route to the pending request by id (unknown
   ids dropped silently); Notification converts via
   ServerNotification::try_from (unknown dropped); Request
   converts via ServerRequest::try_from, unknown methods are
   rejected -32601 with verbatim wording and the connection
   stays up; invalid JSON-RPC text disconnects; Close frame
   reason (or default) disconnects; Binary/Ping/Pong/Frame
   ignored.  Duplicate outbound request id is rejected
   locally without touching the pending entry. *)
type remote_inbound_decision =
  | Deliver_result of R.request_id * request_result
  | Deliver_event of app_server_event
  | Reject_unknown_server_request of {
      request_id : R.request_id;
      error : R.error;
    }
  | Disconnect of { message : string }
  | Ignore_frame

let duplicate_remote_request_id_error request_id =
  Printf.sprintf "duplicate remote app-server request id `%s`"
    (R.request_id_to_string request_id)

let unknown_remote_server_request_error method_ =
  {
    R.code = -32601;
    message =
      Printf.sprintf "unsupported remote app-server request `%s`" method_;
    data = None;
  }

let remote_disconnect_message ~endpoint reason =
  Printf.sprintf "remote app server at `%s` disconnected: %s" endpoint reason

let remote_invalid_jsonrpc_message ~endpoint err =
  Printf.sprintf "remote app server at `%s` sent invalid JSON-RPC: %s"
    endpoint err

let remote_transport_failed_message ~endpoint err =
  Printf.sprintf "remote app server at `%s` transport failed: %s" endpoint
    err

let remote_closed_message ~endpoint =
  Printf.sprintf "remote app server at `%s` closed the connection" endpoint

let remote_write_failed_message ~endpoint err =
  Printf.sprintf "remote app server at `%s` write failed: %s" endpoint err

let remote_event_consumer_closed =
  "remote app-server event consumer channel is closed"

(* On worker exit every pending request fails with the exit
   error (default BrokenPipe worker-channel-closed). *)
let remote_worker_exit_default =
  ("BrokenPipe", "remote app-server worker channel is closed")

(* ================= remote initialize handshake ================= *)

(* initialize_remote_connection: request id "initialize";
   notifications/server-requests arriving before the response
   keep queue position (unknown server requests rejected
   -32601 as in the worker); stray Response/Error with other
   ids ignored; metadata extracted from the result:
   server_version from userAgent "<name>/<version> ...",
   codexHome (non-empty), platformFamily, platformOs; then
   the Initialized notification is sent. *)
type remote_metadata = {
  server_version : string option;
  codex_home : string option;
  platform_family : string option;
  platform_os : string option;
}

let metadata_of_initialize_result result =
  let server_version =
    match J.string_field "userAgent" result with
    | Some user_agent -> (
        match String.index_opt user_agent '/' with
        | Some slash ->
            let rest =
              String.sub user_agent (slash + 1)
                (String.length user_agent - slash - 1)
            in
            (match String.split_on_char ' ' rest with
            | version :: _ when version <> "" -> Some version
            | _ -> None)
        | None -> None)
    | None -> None
  in
  {
    server_version;
    codex_home =
      (match J.string_field "codexHome" result with
      | Some "" | None -> None
      | Some home -> Some home);
    platform_family = J.string_field "platformFamily" result;
    platform_os = J.string_field "platformOs" result;
  }

let initialize_rejected_message ~endpoint message =
  Printf.sprintf "remote app server at `%s` rejected initialize: %s" endpoint
    message

let initialize_invalid_response_message ~endpoint err =
  Printf.sprintf
    "remote app server at `%s` sent invalid initialize response: %s" endpoint
    err

let initialize_closed_message ~endpoint reason =
  Printf.sprintf "remote app server at `%s` closed during initialize: %s"
    endpoint reason

let initialize_timeout_message ~endpoint =
  Printf.sprintf "timed out waiting for initialize response from `%s`"
    endpoint

(* ================= AppServerPath ================= *)

(* path.rs: host-platform path rules; windows absolute =
   drive-letter or UNC, separators / and \\ there, / only
   elsewhere. *)
let is_windows_absolute_path path =
  let len = String.length path in
  (len >= 3
  && ((path.[0] >= 'a' && path.[0] <= 'z')
     || (path.[0] >= 'A' && path.[0] <= 'Z'))
  && path.[1] = ':'
  && (path.[2] = '\\' || path.[2] = '/'))
  || (len >= 2 && String.sub path 0 2 = "\\\\")
  || (len >= 2 && String.sub path 0 2 = "//")

let app_server_path_of_absolute_str raw =
  if (String.length raw > 0 && raw.[0] = '/') || is_windows_absolute_path raw
  then Some raw
  else None

let app_server_path_components path =
  let separators =
    if is_windows_absolute_path path then [ '/'; '\\' ] else [ '/' ]
  in
  let rec split acc current i =
    if i >= String.length path then
      List.rev (if current = "" then acc else current :: acc)
    else if List.mem path.[i] separators then
      split (if current = "" then acc else current :: acc) "" (i + 1)
    else split acc (current ^ String.make 1 path.[i]) (i + 1)
  in
  split [] "" 0

let app_server_path_join path segment =
  let windows = is_windows_absolute_path path in
  let trimmed =
    let rec trim s =
      if s = "" then s
      else
        let last = s.[String.length s - 1] in
        if last = '/' || (windows && last = '\\') then
          trim (String.sub s 0 (String.length s - 1))
        else s
    in
    trim path
  in
  trimmed ^ (if windows then "\\" else "/") ^ segment

(* ================= Python SDK errors ================= *)

(* sdk/python errors.py map_jsonrpc_error: standard codes map
   to typed classes; the -32099..-32000 server-error range
   maps by data/message inspection (server_overloaded marker
   anywhere in data, retry-limit wording); everything else
   stays the raw JsonRpcError.  Note -32700 ParseError exists
   in the SDK mapping even though the app-server never emits
   it. *)
type python_sdk_error_class =
  | Py_parse_error
  | Py_invalid_request
  | Py_method_not_found
  | Py_invalid_params
  | Py_internal_rpc
  | Py_server_busy
  | Py_retry_limit_exceeded
  | Py_codex_rpc
  | Py_json_rpc

let python_sdk_error_class_name = function
  | Py_parse_error -> "ParseError"
  | Py_invalid_request -> "InvalidRequestError"
  | Py_method_not_found -> "MethodNotFoundError"
  | Py_invalid_params -> "InvalidParamsError"
  | Py_internal_rpc -> "InternalRpcError"
  | Py_server_busy -> "ServerBusyError"
  | Py_retry_limit_exceeded -> "RetryLimitExceededError"
  | Py_codex_rpc -> "CodexRpcError"
  | Py_json_rpc -> "JsonRpcError"

let contains_substring haystack needle =
  let h = String.length haystack and n = String.length needle in
  let rec go i =
    if i + n > h then false
    else if String.sub haystack i n = needle then true
    else go (i + 1)
  in
  n = 0 || go 0

let contains_retry_limit_text message =
  let lowered = String.lowercase_ascii message in
  contains_substring lowered "retry limit"
  || contains_substring lowered "too many failed attempts"

let rec is_server_overloaded_data = function
  | None -> false
  | Some (J.String s) -> String.lowercase_ascii s = "server_overloaded"
  | Some (J.Object fields) ->
      let direct =
        List.find_map
          (fun key -> List.assoc_opt key fields)
          [ "codex_error_info"; "codexErrorInfo"; "errorInfo" ]
      in
      let direct_hit =
        match direct with
        | Some (J.String s) -> String.lowercase_ascii s = "server_overloaded"
        | Some (J.Object inner) ->
            List.exists
              (fun (_, v) ->
                match v with
                | J.String s -> String.lowercase_ascii s = "server_overloaded"
                | _ -> false)
              inner
        | _ -> false
      in
      direct_hit
      || List.exists (fun (_, v) -> is_server_overloaded_data (Some v)) fields
  | Some (J.Array items) ->
      List.exists (fun v -> is_server_overloaded_data (Some v)) items
  | Some _ -> false

let map_jsonrpc_error (error : R.error) : python_sdk_error_class =
  match error.R.code with
  | -32700 -> Py_parse_error
  | -32600 -> Py_invalid_request
  | -32601 -> Py_method_not_found
  | -32602 -> Py_invalid_params
  | -32603 -> Py_internal_rpc
  | code when code >= -32099 && code <= -32000 ->
      if is_server_overloaded_data error.R.data then
        if contains_retry_limit_text error.R.message then
          Py_retry_limit_exceeded
        else Py_server_busy
      else if contains_retry_limit_text error.R.message then
        Py_retry_limit_exceeded
      else Py_codex_rpc
  | _ -> Py_json_rpc

(* is_retryable_error: ServerBusyError (incl.
   RetryLimitExceededError subclass) or any JsonRpcError whose
   data carries the server_overloaded marker. *)
let python_is_retryable_error (error : R.error) =
  match map_jsonrpc_error error with
  | Py_server_busy | Py_retry_limit_exceeded -> true
  | _ -> is_server_overloaded_data error.R.data

let python_jsonrpc_error_message (error : R.error) =
  Printf.sprintf "JSON-RPC error %d: %s" error.R.code error.R.message

(* retry.py retry_on_overload schedule: max_attempts 3,
   initial_delay 0.25s doubling capped at max_delay 2.0s,
   jitter +-20% of the pre-cap delay added to the capped
   delay, sleep skipped when <= 0, non-retryable raises
   immediately, max_attempts < 1 is a ValueError.  This is
   the deterministic delay sequence before jitter. *)
let retry_delay_schedule ~max_attempts ~initial_delay_s ~max_delay_s =
  if max_attempts < 1 then Error "max_attempts must be >= 1"
  else
    let rec go attempt delay acc =
      if attempt >= max_attempts then Ok (List.rev acc)
      else
        go (attempt + 1)
          (min max_delay_s (delay *. 2.0))
          (min max_delay_s delay :: acc)
    in
    go 1 initial_delay_s []

(* Python Sandbox / ApprovalMode presets (_sandbox.py,
   _approval_mode.py). *)
let python_sandbox_presets =
  [
    ("read_only", "read-only", "read-only", "readOnly");
    ("workspace_write", "workspace-write", "workspace-write", "workspaceWrite");
    ("full_access", "full-access", "danger-full-access", "dangerFullAccess");
  ]

let python_approval_mode_settings = function
  | "auto_review" -> Ok ("on-request", Some "auto_review")
  | "deny_all" -> Ok ("never", None)
  | other ->
      Error
        (Printf.sprintf "approval_mode must be one of: auto_review, deny_all (%s)"
           other)

(* Python public API surface (api.py): class -> methods, with
   the app-server wire each ultimately drives. *)
let python_api_surface =
  [
    ( "Codex",
      [
        ("metadata", "initialize");
        ("login_api_key", "account/login/start");
        ("login_chatgpt", "account/login/start");
        ("login_chatgpt_device_code", "account/login/start");
        ("account", "account/read");
        ("logout", "account/logout");
        ("thread_start", "thread/start");
        ("thread_list", "thread/list");
        ("thread_resume", "thread/resume");
        ("thread_fork", "thread/fork");
        ("thread_archive", "thread/archive");
        ("thread_unarchive", "thread/unarchive");
        ("models", "model/list");
      ] );
    ( "Thread",
      [
        ("run", "turn/start");
        ("turn", "turn/start");
        ("read", "thread/read");
        ("set_name", "thread/name/set");
        ("compact", "thread/compact/start");
      ] );
    ( "TurnHandle",
      [
        ("steer", "turn/steer");
        ("interrupt", "turn/interrupt");
        ("stream", "");
        ("run", "");
      ] );
  ]

let python_exports =
  [
    "__version__";
    "CodexConfig";
    "Codex";
    "AsyncCodex";
    "ApprovalMode";
    "Sandbox";
    "ChatgptLoginHandle";
    "DeviceCodeLoginHandle";
    "AsyncChatgptLoginHandle";
    "AsyncDeviceCodeLoginHandle";
    "Thread";
    "AsyncThread";
    "TurnHandle";
    "AsyncTurnHandle";
    "ParsedTurnResult";
    "TurnResult";
    "Input";
    "InputItem";
    "RunInput";
    "ExternalMessage";
    "TextInput";
    "ImageInput";
    "LocalImageInput";
    "MentionInput";
    "SkillInput";
    "CodexError";
    "JsonRpcError";
    "CodexRpcError";
    "ParseError";
    "InvalidRequestError";
    "MethodNotFoundError";
    "InvalidParamsError";
    "InternalRpcError";
    "ServerBusyError";
    "RetryLimitExceededError";
    "TransportClosedError";
    "is_retryable_error";
    "retry_on_overload";
  ]

(* ================= TypeScript SDK surface ================= *)

(* sdk/typescript/src/index.ts exports (verbatim names). *)
let typescript_exports =
  [
    "ThreadEvent";
    "ThreadStartedEvent";
    "TurnStartedEvent";
    "TurnCompletedEvent";
    "TurnFailedEvent";
    "ItemStartedEvent";
    "ItemUpdatedEvent";
    "ItemCompletedEvent";
    "ThreadError";
    "ThreadErrorEvent";
    "Usage";
    "ThreadItem";
    "AgentMessageItem";
    "MessagePhase";
    "ReasoningItem";
    "CommandExecutionItem";
    "FileChangeItem";
    "McpToolCallItem";
    "ToolCallItem";
    "CollabToolCallItem";
    "FunctionCallOutputItem";
    "WebSearchItem";
    "TodoListItem";
    "ErrorItem";
    "Thread";
    "RunResult";
    "RunStreamedResult";
    "Input";
    "UserInput";
    "FunctionTool";
    "Codex";
    "CodexOptions";
    "ThreadOptions";
    "ApprovalMode";
    "SandboxMode";
    "ModelReasoningEffort";
    "WebSearchMode";
    "CyberAccessProgram";
    "TurnOptions";
  ]

(* ThreadOptions / TurnOptions vocabularies (threadOptions.ts,
   turnOptions.ts). *)
let typescript_approval_modes = [ "never"; "on-request"; "on-failure"; "untrusted" ]
let typescript_sandbox_modes = [ "read-only"; "workspace-write"; "danger-full-access" ]
let typescript_web_search_modes = [ "disabled"; "cached"; "indexed"; "live" ]

(* Thread.run aggregation (thread.ts): finalResponse resets on
   turn.started, takes the text of each completed
   agent_message item (last wins); items collect every
   item.completed; usage sums across turn.completed events
   (first event seeds, later events add field-wise). *)
type usage = {
  input_tokens : int;
  cached_input_tokens : int;
  cache_write_input_tokens : int;
  output_tokens : int;
  reasoning_output_tokens : int;
}

let add_usage a b =
  {
    input_tokens = a.input_tokens + b.input_tokens;
    cached_input_tokens = a.cached_input_tokens + b.cached_input_tokens;
    cache_write_input_tokens =
      a.cache_write_input_tokens + b.cache_write_input_tokens;
    output_tokens = a.output_tokens + b.output_tokens;
    reasoning_output_tokens =
      a.reasoning_output_tokens + b.reasoning_output_tokens;
  }

type thread_event =
  | Thread_started of string
  | Turn_started
  | Turn_completed of usage
  | Turn_failed
  | Item_completed of J.t (* ThreadItem; agent_message carries text *)
  | Other_event

let aggregate_run events =
  let items = ref [] in
  let final_response = ref "" in
  let usage = ref None in
  List.iter
    (function
      | Turn_started -> final_response := ""
      | Item_completed item ->
          if J.string_field "type" item = Some "agent_message" then
            final_response :=
              Option.value (J.string_field "text" item) ~default:"";
          items := item :: !items
      | Turn_completed event_usage ->
          usage :=
            Some
              (match !usage with
              | None -> event_usage
              | Some total -> add_usage total event_usage)
      | Thread_started _ | Turn_failed | Other_event -> ())
    events;
  (List.rev !items, !final_response, !usage)

(* Codex.startThread/resumeThread: a Thread with no id starts
   fresh on first run; with an id it resumes.  The id is
   populated from the thread.started event; registered tools
   are only captured for a newly started thread (a resume
   response omits saved schemas). *)
let thread_id_after_event current = function
  | Thread_started id -> Some id
  | _ -> current
