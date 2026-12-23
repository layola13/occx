(* Live exec-server execution backend body semantics (tools
   side, round 13): the handler/dispatcher/registry/local-
   process/local-filesystem bodies beneath round 9's live
   objects, round 10's host wiring and round 11's effect
   machines, transcribed 1:1 as pure steps over injected
   results. Nothing is spawned, opened, bound or run here
   (hard rule to 2026-12-24 07:36 CST); the integrator drives
   these machines with real processes/sockets/files.

   Upstream, by section:
   1. exec-server/src/server/handler.rs -- ExecServerHandler
      initialize/initialized gates, method-family wording,
      http body-stream reservation, terminate grace reply,
      plugin/reconcile gate, shutdown order.
   2. exec-server/src/server/request_dispatcher.rs -- lanes
      (ordinary/control semaphores, write chaining), inline
      vs concurrent, malformed/notification/response/error
      handling, unknown-method wording.
   3. exec-server/src/server/registry.rs -- build_router
      route table (request/notification/with-id/with-trace),
      conditional plugin route, fs/open reserve-at-setup,
      resolve_filesystem_sandbox cwd rule.
   4. exec-server/src/server/file_system_handler.rs +
      file_handle.rs -- handle id cap, read-directory cap,
      defaults, map_fs_error, handle table/slot lifecycle,
      positional read/write validation.
   5. exec-server/src/local_process.rs -- process table,
      start validation/order, retained output eviction,
      exec_read paging/wait, exec_write idempotence,
      signal/terminate, child_env/metadata, stream/exit/
      closed publication and retention cleanup.
   6. exec-server/src/server/missing_watch.rs -- one missing-
      path observation per connection, watch-id monotonicity,
      ancestor/fs-type gates, event-affects-target rule.
   7. Precision edges: semaphore permit ceiling, seq/read
      boundaries, retained caps, handle/block caps.

   ococ reuse: Codex_json and Codex_exec_server_surface wire
   names reused unchanged; Codex_fs_helper_image_codec_body base64 STANDARD
   codec reused for fs/writeFile+readFile. ococ
   lib/browser_rpc.ml / file_access.ml carry opencode shapes
   and are not reused. Real PTY/pipe execution remains the
   ococ forkpty engine in codex_exec.ml when wired. *)

module Json = Codex_json
module Surface = Codex_exec_server_surface
module Fs_image = Codex_fs_helper_image_codec_body

(* ============================================================ *)
(* 1. handler.rs                                                *)
(* ============================================================ *)

(* Method wire names (exec-server-protocol/src/protocol.rs). *)
let initialize_method = "initialize"
let initialized_method = "initialized"
let exec_method = "process/start"
let exec_read_method = "process/read"
let exec_write_method = "process/write"
let exec_signal_method = "process/signal"
let exec_terminate_method = "process/terminate"
let exec_output_delta_method = "process/output"
let exec_exited_method = "process/exited"
let exec_closed_method = "process/closed"
let plugin_reconcile_method = "plugin/reconcile"
let environment_info_method = "environment/info"
let environment_status_method = "environment/status"
let environment_config_read_method = "environmentConfig/read"
let fs_read_file_method = "fs/readFile"
let fs_open_method = "fs/open"
let fs_read_block_method = "fs/readBlock"
let fs_write_block_method = "fs/writeBlock"
let fs_close_method = "fs/close"
let fs_write_file_method = "fs/writeFile"
let fs_create_directory_method = "fs/createDirectory"
let fs_get_metadata_method = "fs/getMetadata"
let fs_get_metadata_batch_method = "fs/getMetadataBatch"
let fs_watch_missing_method = "fs/watchMissing"
let fs_missing_changed_method = "fs/missingChanged"
let fs_canonicalize_method = "fs/canonicalize"
let fs_read_directory_method = "fs/readDirectory"
let fs_walk_method = "fs/walk"
let fs_remove_method = "fs/remove"
let fs_copy_method = "fs/copy"
let capability_roots_discover_method = "capabilityRoots/discoverV1"
let capabilities_discover_v2_method = "capabilities/discoverV2"
let http_request_method = "http/request"
let http_request_body_delta_method = "http/request/bodyDelta"
let network_policy_request_method = "network/policyRequest"
let network_policy_decision_method = "network/policyDecision"

type rpc_error_kind =
  | Invalid_request
  | Invalid_params
  | Internal_error
  | Method_not_found
  | Not_found

type rpc_error = { kind : rpc_error_kind; message : string }

let invalid_request message = { kind = Invalid_request; message }
let invalid_params message = { kind = Invalid_params; message }
let internal_error message = { kind = Internal_error; message }
let method_not_found message = { kind = Method_not_found; message }
let not_found message = { kind = Not_found; message }

(* Handler object state: initialize_requested/initialized are
   SeqCst atomics; session is a poison-tolerant std Mutex;
   active_body_stream_ids a tokio Mutex<HashSet>; missing_watch
   shared Arc<Mutex>; background tasks a TaskTracker plus a
   CancellationToken. Sandbox helpers are shared across
   connections (capability_manager.file_system clone) while
   open file handles stay connection-local. *)
type handler_state = {
  mutable initialize_requested : bool;
  mutable initialized : bool;
  mutable session_attached : bool option;
      (* None = no session; Some b = session.is_session_attached *)
  mutable active_body_stream_ids : string list;
  mutable background_shutdown_cancelled : bool;
  mutable background_tasks_closed : bool;
  has_account_plugin_access : bool;
}

let new_handler ~has_account_plugin_access =
  { initialize_requested = false;
    initialized = false;
    session_attached = None;
    active_body_stream_ids = [];
    background_shutdown_cancelled = false;
    background_tasks_closed = false;
    has_account_plugin_access }

(* is_session_attached: no session counts as attached. *)
let handler_is_session_attached h =
  match h.session_attached with None -> true | Some b -> b

(* shutdown order: cancel token, close tracker, wait tasks,
   file_system.shutdown (close_all handles), detach session. *)
let handler_shutdown_steps =
  [ "cancel_background_shutdown"; "close_background_tasks";
    "wait_background_tasks"; "file_system_shutdown";
    "detach_session_if_present" ]

(* initialize: swap(true) first; a second initialize on the
   same connection is invalid_request even before attach.
   Attach failure resets initialize_requested to false so the
   client may retry; success stores the session and replies
   {session_id, environment_info: Some(connection info)}.
   connection_environment_info = local_environment_info with
   capabilities.plugin_reconcile := plugin_config.is_some(). *)
type initialize_outcome =
  | Initialize_attach of { resume_session_id : string option }
  | Initialize_rejected of rpc_error

let handler_initialize_begin h ~resume_session_id =
  if h.initialize_requested then
    Initialize_rejected
      (invalid_request "initialize may only be sent once per connection")
  else begin
    h.initialize_requested <- true;
    Initialize_attach { resume_session_id }
  end

let handler_initialize_failed h error =
  h.initialize_requested <- false;
  Error error

let handler_initialize_succeeded h =
  h.session_attached <- Some true;
  Ok ()

let connection_plugin_reconcile_capability h = h.has_account_plugin_access

(* initialized notification: error strings (not RPC errors --
   the dispatcher closes the connection on Err). Order:
   initialize_requested check, then require_session_attached,
   then initialized := true. *)
let handler_initialized h =
  if not h.initialize_requested then
    Error "received `initialized` notification before `initialize`"
  else
    match h.session_attached with
    | None -> Error "client must call initialize before using methods"
    | Some false ->
        Error "session has been resumed by another connection"
    | Some true ->
        h.initialized <- true;
        Ok ()

(* require_session_attached / require_initialized_for wording.
   Family names are fixed per handler method, not wire names:
   exec/read/write/signal/terminate -> "exec", environment
   info/config/status, http, filesystem, capability
   discovery, plugin reconciliation. *)
let require_session_attached h =
  match h.session_attached with
  | None ->
      Error
        (invalid_request "client must call initialize before using methods")
  | Some false ->
      Error
        (invalid_request "session has been resumed by another connection")
  | Some true -> Ok ()

let require_initialized_for h family =
  if not h.initialize_requested then
    Error
      (invalid_request
         (Printf.sprintf
            "client must call initialize before using %s methods" family))
  else
    match require_session_attached h with
    | Error e -> Error e
    | Ok () ->
        if not h.initialized then
          Error
            (invalid_request
               (Printf.sprintf
                  "client must send initialized before using %s methods"
                  family))
        else Ok ()

let method_family = function
  | m when m = exec_method || m = exec_read_method
           || m = exec_write_method || m = exec_signal_method
           || m = exec_terminate_method ->
      Some "exec"
  | m when m = environment_info_method -> Some "environment info"
  | m when m = environment_config_read_method ->
      Some "environment config"
  | m when m = environment_status_method -> Some "environment status"
  | m when m = http_request_method -> Some "http"
  | m when m = capability_roots_discover_method
           || m = capabilities_discover_v2_method ->
      Some "capability discovery"
  | m when m = plugin_reconcile_method -> Some "plugin reconciliation"
  | m
    when List.mem m
           [ fs_read_file_method; fs_open_method; fs_read_block_method;
             fs_write_block_method; fs_close_method; fs_write_file_method;
             fs_create_directory_method; fs_watch_missing_method;
             fs_get_metadata_batch_method; fs_get_metadata_method;
             fs_canonicalize_method; fs_read_directory_method;
             fs_walk_method; fs_remove_method; fs_copy_method ] ->
      Some "filesystem"
  | _ -> None

(* exec_read re-checks attachment AFTER the read (a resume by
   another connection during the wait invalidates the reply);
   exec_write/signal do not. environment_status is always
   Ready once initialized. environment_config_read maps
   InvalidParams -> invalid_params, Internal -> internal. *)
let exec_read_rechecks_attachment = true
let environment_status_ready = "ready"

type env_config_error = Env_invalid_params of string | Env_internal of string

let map_env_config_error = function
  | Env_invalid_params m -> invalid_params m
  | Env_internal m -> internal_error m

(* terminate: Complete replies inline; Graceful spawns a
   background task (terminate_gracefully, then reply
   TerminateResponse{running:true} raced against shutdown
   cancellation -- disconnect may cancel the reply but KILL
   still runs) and returns None to the dispatcher, so no
   dispatcher response is enqueued for the request itself. *)
type terminate_reply =
  | Terminate_inline of bool (* running *)
  | Terminate_background_graceful

let graceful_terminate_reply_running = true

(* http_request order: require "http"; if stream_response,
   reserve the requestId (duplicate active id ->
   invalid_params "http/request streamResponse requestId
   `{id}` is already active"); run via runner(redirect_policy);
   run error + streaming releases the reservation; serialize
   response (failure releases pending stream, internal_error);
   notifications.response (failure releases, propagates);
   record response_enqueued telemetry (bypasses dispatcher);
   start body stream. start_http_body_stream: shutdown
   already cancelled releases immediately; otherwise spawn
   select(shutdown, stream_body) then always release. *)
let reserve_http_body_stream h request_id =
  if List.mem request_id h.active_body_stream_ids then
    Error
      (invalid_params
         (Printf.sprintf
            "http/request streamResponse requestId `%s` is already active"
            request_id))
  else begin
    h.active_body_stream_ids <- request_id :: h.active_body_stream_ids;
    Ok ()
  end

let release_http_body_stream h request_id =
  h.active_body_stream_ids <-
    List.filter (fun id -> id <> request_id) h.active_body_stream_ids

let http_request_steps ~stream_response =
  [ "require_initialized_http" ]
  @ (if stream_response then [ "reserve_body_stream" ] else [])
  @ [ "run_route_aware"; "serialize_response"; "enqueue_response";
      "record_response_enqueued"; "start_body_stream_if_pending" ]

(* plugin_reconcile: require family, then plugin_config
   absent -> invalid_request "plugin/reconcile is not
   permitted on this executor"; prepare() error and
   commit_plugins error both internal_error(message). *)
let plugin_reconcile_gate h =
  match require_initialized_for h "plugin reconciliation" with
  | Error e -> Error e
  | Ok () ->
      if h.has_account_plugin_access then Ok ()
      else
        Error
          (invalid_request
             "plugin/reconcile is not permitted on this executor")

(* discover_capabilities_v2 error -> internal_error.
   fs_watch_missing runs register on spawn_blocking;
   try_lock failure replies {watching:false} (never queues);
   join error -> internal_error. reserve_fs_open checks the
   filesystem family before reserving; fs_open itself does
   NOT re-check (reservation already gated, route setup). *)
let fs_open_rechecks_family = false
let watch_missing_lock_busy_watching = false

(* ============================================================ *)
(* 2. request_dispatcher.rs                                     *)
(* ============================================================ *)

(* Tokio Semaphore::MAX_PERMITS = usize::MAX >> 3. *)
let semaphore_max_permits = Int64.shift_right_logical Int64.max_int 3

type concurrent_request_limit = int

(* ConcurrentRequestLimit::new: 2..=MAX_PERMITS only. *)
let concurrent_limit_new n =
  if n < 2 || Int64.of_int n > semaphore_max_permits then None else Some n

(* FromStr: parse NonZeroUsize (0 / non-numeric / overflow is
   ParseIntError); 1 -> Inline; else Concurrent with the
   limit clamped down to MAX_PERMITS (not rejected). CLI
   default --concurrent-requests is the string "32". *)
let default_concurrent_requests = "32"

type dispatch_mode = Inline | Concurrent of concurrent_request_limit

let parse_dispatch_mode value =
  match int_of_string_opt value with
  | None -> Error "invalid digit found in string"
  | Some 0 -> Error "number would be zero for non-zero type"
  | Some n when n < 0 -> Error "invalid digit found in string"
  | Some 1 -> Ok Inline
  | Some n ->
      let clamped =
        if Int64.of_int n > semaphore_max_permits then
          Int64.to_int semaphore_max_permits
        else n
      in
      Ok (Concurrent clamped)

type request_task_result = Completed | Connection_closed

(* Lanes: ordinary and control semaphores each get the full
   limit (control capacity is reserved, not carved out).
   Control methods: environment/info, environment/status,
   process/signal, process/terminate, fs/close. *)
let is_control_method m =
  List.mem m
    [ environment_info_method; environment_status_method;
      exec_signal_method; exec_terminate_method; fs_close_method ]

(* Write chaining: mutating fs methods chain on the single
   FileSystem target; process/write chains per processId.
   fs/open mutates only when mode == Replace (named "mode"
   or positional index 2; absent/invalid mode = read).
   process/write target is read from params "processId" or
   positional 0, only when lanes exist AND dispatcher
   initialized; unparseable id = no chaining. Chaining waits
   BEFORE taking a lane permit so queued writes leave room
   for reads; a previous write whose sender dropped without
   completing (result <> Completed) closes the connection
   for the waiter; permit acquire failure (semaphore closed)
   also ConnectionClosed. *)
type write_target = Write_filesystem | Write_stdin of string

let fs_mutates_files ~method_ ~open_mode =
  if method_ = fs_open_method then open_mode = Some "replace"
  else
    List.mem method_
      [ fs_write_file_method; fs_write_block_method;
        fs_create_directory_method; fs_remove_method; fs_copy_method ]

let stdin_write_target ~lanes ~dispatcher_initialized ~method_ ~process_id =
  if method_ = exec_write_method && lanes && dispatcher_initialized then
    Option.map (fun id -> Write_stdin id) process_id
  else None

let write_target_of ~mutates_files ~stdin =
  if mutates_files then Some Write_filesystem else stdin

(* Dispatch order per request: unknown method -> telemetry
   method "unknown", method_not_found "exec-server stub does
   not implement `{method}` yet", send_error raced biased
   against disconnect. Known method: extract stdin/mutates
   BEFORE route setup; route setup runs immediately (fs/open
   reservation happens here, before admission); task body
   races route vs disconnect, then response send vs
   disconnect (None message = success, nothing sent).
   Inline mode or initialize/not-yet-initialized: await the
   task inline (handshake finishes before concurrency).
   Otherwise spawn into JoinSet and return Completed
   immediately. join_next: task panic -> warn +
   ConnectionClosed; completed write tail entry removed only
   if the stored receiver is already completed (a later
   write may own the entry). shutdown: abort_all + drain. *)
let unknown_method_error method_ =
  method_not_found
    (Printf.sprintf "exec-server stub does not implement `%s` yet" method_)

let unknown_method_telemetry_name = "unknown"

type outbound_kind = Out_error | Out_request | Out_response
                   | Out_notification | Out_none

let request_result_name = function
  | Out_error -> "error"
  | Out_request | Out_response | Out_notification | Out_none -> "success"

let dispatch_inline ~lanes ~method_ ~dispatcher_initialized =
  (not lanes) || method_ = initialize_method || not dispatcher_initialized

(* Malformed message: warn, reply invalid_request(reason)
   with RequestId::Integer(-1); send failure closes.
   Notification: unknown route closes; route error closes;
   disconnect during handling closes; INITIALIZED success
   sets dispatcher.initialized. Response/Error: complete()
   false (unexpected id) closes the connection. *)
let malformed_reply_request_id = -1

type inbound_outcome = Inbound_completed | Inbound_close

let notification_outcome ~route_known ~route_ok =
  if (not route_known) || not route_ok then Inbound_close
  else Inbound_completed

let response_outcome ~completed = if completed then Inbound_completed
  else Inbound_close

(* ============================================================ *)
(* 3. registry.rs                                               *)
(* ============================================================ *)

type route_kind =
  | Route_notification
  | Route_request
  | Route_request_with_id
  | Route_request_with_trace

type route = {
  method_ : string;
  kind : route_kind;
  wire_params : string;
  resolves_sandbox : bool;
}

(* build_router registration order is the table order below.
   plugin/reconcile is registered only when
   account_plugin_access; without it the method is unknown
   to the dispatcher (method_not_found), even though the
   handler also gates. Wire params resolve the filesystem
   sandbox (try_into_request) for capability roots and the
   path-bearing fs methods; fs/readBlock, fs/writeBlock,
   fs/close, fs/getMetadataBatch, fs/watchMissing take
   resolved params directly. fs/open reserves the handle in
   route setup (before admission) so a later fs/close can
   cancel even a queued open; reservation error is delivered
   inside the task, sandbox resolution after it. *)
let router_routes ~account_plugin_access =
  let r method_ kind wire_params resolves_sandbox =
    { method_; kind; wire_params; resolves_sandbox }
  in
  [ r initialized_method Route_notification "Value" false;
    r initialize_method Route_request "InitializeParams" false;
    r http_request_method Route_request_with_id "HttpRequestParams" false;
    r exec_method Route_request_with_trace "WireExecParams" false;
    r environment_info_method Route_request "()" false;
    r environment_config_read_method Route_request
      "EnvironmentConfigReadParams" false;
    r environment_status_method Route_request "()" false;
    r capability_roots_discover_method Route_request
      "WireCapabilityRootsDiscoverParams" true ]
  @ (if account_plugin_access then
       [ r plugin_reconcile_method Route_request "PluginReconcileParams"
           false ]
     else [])
  @ [ r capabilities_discover_v2_method Route_request
        "DiscoverV2CapabilitiesRequest" false;
      r exec_read_method Route_request "ReadParams" false;
      r exec_write_method Route_request "WriteParams" false;
      r exec_signal_method Route_request "SignalParams" false;
      r exec_terminate_method Route_request_with_id "TerminateParams" false;
      r fs_read_file_method Route_request "WireFsReadFileParams" true;
      r fs_open_method Route_request "WireFsOpenParams" true;
      r fs_read_block_method Route_request "FsReadBlockParams" false;
      r fs_write_block_method Route_request "FsWriteBlockParams" false;
      r fs_close_method Route_request "FsCloseParams" false;
      r fs_write_file_method Route_request "WireFsWriteFileParams" true;
      r fs_create_directory_method Route_request
        "WireFsCreateDirectoryParams" true;
      r fs_watch_missing_method Route_request "FsWatchMissingParams" false;
      r fs_get_metadata_batch_method Route_request
        "FsGetMetadataBatchParams" false;
      r fs_get_metadata_method Route_request "WireFsGetMetadataParams" true;
      r fs_canonicalize_method Route_request "WireFsCanonicalizeParams" true;
      r fs_read_directory_method Route_request "WireFsReadDirectoryParams"
        true;
      r fs_walk_method Route_request "WireFsWalkParams" true;
      r fs_remove_method Route_request "WireFsRemoveParams" true;
      r fs_copy_method Route_request "WireFsCopyParams" true ]

(* resolve_filesystem_sandbox: explicit cwd wins; missing cwd
   + requires_cwd (dynamic permissions) -> invalid_params
   wording; otherwise executor current_dir resolved through
   resolve_existing_path + PathUri::from_host_native_path,
   failure internal_error. Legacy clients omitted cwd only
   for non-dynamic policies; the requested path is never the
   fallback cwd. *)
type sandbox_cwd =
  | Sandbox_cwd_explicit of string
  | Sandbox_cwd_requires
  | Sandbox_cwd_executor_default

let resolve_sandbox_cwd ~cwd ~requires_cwd =
  match cwd with
  | Some cwd -> Ok (Sandbox_cwd_explicit cwd)
  | None ->
      if requires_cwd then
        Error
          (invalid_params
             "file system sandbox context with dynamic permissions \
              requires cwd")
      else Ok Sandbox_cwd_executor_default

(* ============================================================ *)
(* 4. file_system_handler.rs + file_handle.rs                   *)
(* ============================================================ *)

let max_file_handle_id_bytes = 32
let max_read_directory_entries = 50_000
let max_open_files = 128
let file_read_chunk_size = 1024 * 1024
let file_write_chunk_size = 1024 * 1024

let validate_file_handle_id handle_id =
  if String.length handle_id > max_file_handle_id_bytes then
    Error
      (invalid_request
         (Printf.sprintf "file handle ID must not exceed %d bytes"
            max_file_handle_id_bytes))
  else Ok ()

(* map_fs_error: NotFound -> not_found, InvalidInput |
   PermissionDenied -> invalid_request, everything else
   internal_error; message is io::Error Display verbatim. *)
type io_error_kind =
  | Io_not_found
  | Io_invalid_input
  | Io_permission_denied
  | Io_write_zero
  | Io_interrupted
  | Io_unsupported
  | Io_other

let map_fs_error kind message =
  match kind with
  | Io_not_found -> not_found message
  | Io_invalid_input | Io_permission_denied -> invalid_request message
  | Io_write_zero | Io_interrupted | Io_unsupported | Io_other ->
      internal_error message

(* Defaults: follow_symlinks unwrap_or(true) on read/write/
   create-dir/metadata/batch/remove; recursive unwrap_or(true)
   create-dir/remove; force unwrap_or(true) remove; copy
   recursive passes through as Option (no default here).
   read_file replies STANDARD base64; write_file decodes
   first, failure invalid_request "{method} requires valid
   base64 dataBase64: {err}". *)
let default_follow_symlinks = function Some b -> b | None -> true
let default_recursive = function Some b -> b | None -> true
let default_force = function Some b -> b | None -> true

let fs_write_file_decode data_base64 =
  match Fs_image.base64_decode data_base64 with
  | Ok bytes -> Ok bytes
  | Error err ->
      Error
        (invalid_request
           (Printf.sprintf "%s requires valid base64 dataBase64: %s"
              fs_write_file_method err))

let fs_read_file_encode bytes = Fs_image.base64_encode bytes

(* read_directory: entries fetched first, then count checked;
   over cap is internal_error (producer bug), wording exact.
   Entry projection drops symlink flag: file_name,
   is_directory, is_file only. *)
let read_directory_cap_check count =
  if count > max_read_directory_entries then
    Error
      (internal_error
         (Printf.sprintf "%s returned %d entries; limit is %d"
            fs_read_directory_method count max_read_directory_entries))
  else Ok ()

(* get_metadata_batch: metadata_batch_fits precheck ->
   invalid_request "metadata batch exceeds size limit";
   Unsupported from the batch call falls back to per-path
   resolve_metadata_batch; other errors map directly. *)
let metadata_batch_too_large =
  invalid_request "metadata batch exceeds size limit"

let metadata_batch_fallback kind = kind = Io_unsupported

(* discover_capability_roots batching: batched sandboxed
   discovery only when the FIRST root has a sandbox that
   validates for this host, should_read_from_sandbox, (on
   Windows windows_sandbox_is_requested), and every root
   carries the identical sandbox; batched params clear each
   root sandbox; sandboxed() error or discovery error logs
   and falls through to per-root discovery, whose error maps
   to invalid_request. *)
let capability_batch_eligible ~first_sandbox_valid ~should_read
    ~is_windows ~windows_requested ~all_roots_same_sandbox
    ~root_count =
  root_count > 0 && first_sandbox_valid && should_read
  && ((not is_windows) || windows_requested)
  && all_roots_same_sandbox

(* FileHandleManager: per-connection table + 128-slot
   semaphore. reserve: duplicate id -> InvalidInput "file
   handle `{id}` already exists" (checked before slot);
   no slot -> InvalidInput "at most 128 file handles may be
   open per connection". Entry starts file=None; get() on a
   reserved-but-unopened or absent id -> NotFound "unknown
   file handle `{id}`". close removes immediately (id and
   slot freed even while open I/O is in flight; the started
   open keeps its slot Arc until it finishes or drops).
   close_all takes the whole table. Table locks never cross
   an await; poison is recovered via into_inner. *)
type handle_entry = { mutable opened : bool; slot : int }

type handle_table = {
  mutable entries : (string * handle_entry) list;
  mutable next_slot : int;
}

let new_handle_table () = { entries = []; next_slot = 0 }

let handle_reserve table handle_id =
  if List.mem_assoc handle_id table.entries then
    Error
      (Io_invalid_input,
       Printf.sprintf "file handle `%s` already exists" handle_id)
  else if List.length table.entries >= max_open_files then
    Error
      (Io_invalid_input,
       Printf.sprintf "at most %d file handles may be open per connection"
         max_open_files)
  else begin
    let slot = table.next_slot in
    table.next_slot <- slot + 1;
    table.entries <- (handle_id, { opened = false; slot }) :: table.entries;
    Ok slot
  end

let handle_get_open table handle_id =
  match List.assoc_opt handle_id table.entries with
  | Some entry when entry.opened -> Ok entry.slot
  | _ ->
      Error
        (Io_not_found,
         Printf.sprintf "unknown file handle `%s`" handle_id)

let handle_close table handle_id =
  table.entries <-
    List.filter (fun (id, _) -> id <> handle_id) table.entries

let handle_close_all table = table.entries <- []

(* FileOpenRegistration::open: upgrade weak slot first --
   closed while queued -> InvalidInput "file handle `{id}`
   was closed while opening" before any I/O; await open
   (dropping the future must not leave blocking I/O free to
   truncate a retry); re-lock and require the same slot Arc
   still registered, else the same closed error (the opened
   file is dropped); install file, disarm drop-cleanup,
   return the id. Drop of a still-armed registration removes
   the entry only if it is still unopened and slot-identical. *)
let handle_open_commit table handle_id slot =
  match List.assoc_opt handle_id table.entries with
  | Some entry when entry.slot = slot ->
      entry.opened <- true;
      Ok handle_id
  | _ ->
      Error
        (Io_invalid_input,
         Printf.sprintf "file handle `%s` was closed while opening"
           handle_id)

let handle_registration_drop table handle_id slot =
  match List.assoc_opt handle_id table.entries with
  | Some entry when (not entry.opened) && entry.slot = slot ->
      handle_close table handle_id
  | _ -> ()

(* read_block: len 1..=1MiB validated before lookup;
   positional loop retries Interrupted, short read at EOF
   ends with eof = bytes_read < len; offset checked_add
   overflow -> InvalidInput "file read offset overflowed";
   spawn_blocking join failure -> Other "file read task
   stopped unexpectedly: {err}"; ANY read error closes the
   handle. write_block: len 1..=1MiB, end = offset+len must
   fit i64 (Windows sentinel rule) else InvalidInput
   wording; write loop retries Interrupted, Ok(0) ->
   WriteZero "failed to write file block"; join failure
   wording mirrors read; write errors do NOT close. *)
let validate_read_block_len len =
  if len < 1 || len > file_read_chunk_size then
    Error
      (Io_invalid_input,
       Printf.sprintf "file read block length must be between 1 and %d"
         file_read_chunk_size)
  else Ok ()

let validate_write_block ~offset ~len =
  if len < 1 || len > file_write_chunk_size then
    Error
      (Io_invalid_input,
       Printf.sprintf "file write block length must be between 1 and %d"
         file_write_chunk_size)
  else
    let end_ = Int64.add offset (Int64.of_int len) in
    if offset < 0L || end_ < offset then
      Error
        (Io_invalid_input,
         "file write range exceeds the signed 64-bit file offset limit")
    else Ok end_

let read_error_closes_handle = true
let write_error_closes_handle = false
let read_block_eof ~bytes_read ~len = bytes_read < len

(* ============================================================ *)
(* 5. local_process.rs                                          *)
(* ============================================================ *)

let retained_output_bytes_per_process = 1024 * 1024
let retained_output_chunks_per_process = 50_000
let notification_channel_capacity = 256
let process_event_channel_capacity = 256
let retained_stdin_write_ids_per_process = 4096
let exited_process_retention_secs = 30
let max_network_policy_process_id_bytes = 256
let tool_call_id_max_len = 256

(* AcceptedStdinWriteIds: HashSet + FIFO order; remember is
   a no-op for a known id (does not refresh position);
   evict from the front while len > 4096. *)
type accepted_write_ids = { mutable ids : string list (* FIFO order *) }

let write_id_contains a id = List.mem id a.ids

let write_id_remember a id =
  if not (List.mem id a.ids) then begin
    a.ids <- a.ids @ [ id ];
    while List.length a.ids > retained_stdin_write_ids_per_process do
      match a.ids with _ :: rest -> a.ids <- rest | [] -> ()
    done
  end

(* Local stdin write ids (in-process backend): "local-{n}",
   AtomicU64 from 1, Relaxed fetch_add. *)
let local_write_id n = Printf.sprintf "local-%d" n
let first_local_write_id = 1

(* Telemetry correlation filter: tool_call_id kept only when
   non-empty, <= 256 bytes, all [A-Za-z0-9_\-.:]; thread_id
   stringified; launch_context kept only when valid. *)
let tool_call_id_accepted id =
  let n = String.length id in
  n > 0 && n <= tool_call_id_max_len
  &&
  let ok = ref true in
  String.iter
    (fun c ->
      let alnum =
        (c >= 'a' && c <= 'z') || (c >= 'A' && c <= 'Z')
        || (c >= '0' && c <= '9')
      in
      if not (alnum || c = '_' || c = '-' || c = '.' || c = ':') then
        ok := false)
    id;
  !ok

(* start_process validation order: policy timeout Some(0)
   -> invalid_params; callback-enabled (timeout present)
   process id empty or > 256 bytes -> invalid_params;
   non-unix shell_snapshot -> invalid_params "shell
   snapshots are unsupported on this platform"; prepare
   (sandbox/proxy/snapshot) errors propagate; duplicate id
   check happens AFTER prepare, inserting Starting; spawn
   stdin_open = tty || pipe_stdin; spawn failure removes
   the Starting entry only if still the same Arc, classifies
   io kind NotFound/PermissionDenied/other into
   ProcessStartErrorData attached to internal_error; start
   cancelled (entry replaced/removed during spawn) ->
   terminate spawned, metrics "terminated", invalid_request
   "process {id} start was cancelled". Running entry:
   next_seq = 1, open_streams = 2 (stdout+stderr tasks even
   for tty, both labelled Pty), exit_code None, closed
   false. exec() pre-check: transparent TCP without an
   executor-local managed proxy -> invalid_params (RPC
   callers only; in-process may reuse controller listener). *)
let validate_start ~policy_timeout_ms ~process_id ~is_unix
    ~has_shell_snapshot =
  match policy_timeout_ms with
  | Some 0 ->
      Error
        (invalid_params
           "network policy decision callback timeout must be nonzero")
  | Some _
    when process_id = ""
         || String.length process_id
            > max_network_policy_process_id_bytes ->
      Error
        (invalid_params
           (Printf.sprintf
              "callback-enabled process ID must be non-empty and at \
               most %d bytes"
              max_network_policy_process_id_bytes))
  | _ ->
      if (not is_unix) && has_shell_snapshot then
        Error
          (invalid_params
             "shell snapshots are unsupported on this platform")
      else Ok ()

let transparent_tcp_gate ~requests_transparent_tcp ~has_local_proxy =
  if requests_transparent_tcp && not has_local_proxy then
    Error
      (invalid_params
         "transparent TCP requires an executor-local managed proxy")
  else Ok ()

type spawn_error_data =
  | Spawn_not_found
  | Spawn_permission_denied
  | Spawn_failed

let classify_spawn_error = function
  | Some Io_not_found -> Spawn_not_found
  | Some Io_permission_denied -> Spawn_permission_denied
  | _ -> Spawn_failed

let duplicate_process_error id =
  invalid_request (Printf.sprintf "process %s already exists" id)

let start_cancelled_error id =
  invalid_request (Printf.sprintf "process %s start was cancelled" id)

let stdin_open ~tty ~pipe_stdin = tty || pipe_stdin
let initial_next_seq = 1
let initial_open_streams = 2

type sandbox_type =
  | Sandbox_none
  | Sandbox_macos_seatbelt
  | Sandbox_linux_seccomp
  | Sandbox_windows_restricted_token
  | Sandbox_windows_mxc

(* stream_output: per chunk, under the table lock assign
   seq = next_seq++, retained_bytes += len, push back, then
   evict from the front while retained_bytes > 1MiB OR
   chunks > 50,000 (saturating_sub on evict; a single chunk
   larger than the cap is evicted by its own insertion if
   it alone exceeds -- loop runs until within both caps or
   empty). wake_tx.send(seq), publish Output event, then
   notify_waiters and send process/output notification
   outside the lock. Entry missing/Starting breaks the
   stream task (then finish_output_stream). *)
type retained_chunk = { seq : int; stream : string; len : int }

type retained_output = {
  mutable chunks : retained_chunk list; (* front = oldest *)
  mutable retained_bytes : int;
  mutable next_seq : int;
}

let stream_output_push out ~stream ~len =
  let seq = out.next_seq in
  out.next_seq <- seq + 1;
  out.retained_bytes <- out.retained_bytes + len;
  out.chunks <- out.chunks @ [ { seq; stream; len } ];
  let rec evict () =
    if
      (out.retained_bytes > retained_output_bytes_per_process
      || List.length out.chunks > retained_output_chunks_per_process)
      && out.chunks <> []
    then begin
      match out.chunks with
      | oldest :: rest ->
          out.chunks <- rest;
          out.retained_bytes <- max 0 (out.retained_bytes - oldest.len);
          evict ()
      | [] -> ()
    end
  in
  evict ();
  seq

(* exec_read: after_seq default 0, max_bytes default MAX,
   wait_ms default 0. Unknown id -> invalid_request
   "unknown process id {id}"; Starting -> "process id {id}
   is starting". Paging: iterate retained seq > after_seq;
   first chunk always included even if it exceeds max_bytes
   (break only when chunks non-empty and total+len >
   max_bytes); stop after reaching total >= max_bytes;
   next_seq = last included seq + 1, or process next_seq
   when max_bytes absent (even if chunks were evicted past
   after_seq) or when nothing included. Return immediately
   when chunks non-empty, closed, a new terminal event
   exists (exited && after_seq < next_seq-1), or deadline
   reached; otherwise wait on output_notify (subscribed
   under the lock) up to the remaining deadline, then loop.
   failure is always None here; sandbox_denied copied. *)
type read_page = {
  page_chunks : retained_chunk list;
  page_next_seq : int;
  page_total_bytes : int;
}

let exec_read_page out ~after_seq ~max_bytes =
  let limit = match max_bytes with Some m -> m | None -> max_int in
  let rec go acc total next_seq = function
    | [] -> (List.rev acc, total, next_seq)
    | chunk :: rest ->
        if chunk.seq <= after_seq then go acc total next_seq rest
        else if acc <> [] && total + chunk.len > limit then
          (List.rev acc, total, next_seq)
        else
          let total = total + chunk.len in
          let acc = chunk :: acc in
          if total >= limit then (List.rev acc, total, chunk.seq + 1)
          else go acc total (chunk.seq + 1) rest
  in
  let chunks, total, next_seq = go [] 0 out.next_seq out.chunks in
  let next_seq =
    match max_bytes with None -> out.next_seq | Some _ -> next_seq
  in
  { page_chunks = chunks; page_next_seq = next_seq;
    page_total_bytes = total }

let exec_read_return_now ~has_chunks ~closed ~exited ~after_seq
    ~next_seq ~deadline_reached =
  has_chunks || closed
  || (exited && after_seq < next_seq - 1)
  || deadline_reached

let unknown_process_error id =
  invalid_request (Printf.sprintf "unknown process id %s" id)

let starting_process_error id =
  invalid_request (Printf.sprintf "process id %s is starting" id)

(* exec_write: empty writeId -> invalid_params before lookup.
   Unknown -> Ok UnknownProcess; Starting -> Ok Starting;
   !tty && !pipe_stdin -> Ok StdinClosed. Known write id ->
   Ok Accepted without writing (checked before reserve and
   again after reserve under the ids lock). Reserve failure
   -> internal_error "failed to write to process stdin".
   Send then remember BEFORE any further await, so a
   cancelled handler retry cannot double-write. *)
type write_status =
  | Write_accepted
  | Write_unknown_process
  | Write_starting
  | Write_stdin_closed

let write_status_name = function
  | Write_accepted -> "accepted"
  | Write_unknown_process -> "unknownProcess"
  | Write_starting -> "starting"
  | Write_stdin_closed -> "stdinClosed"

let exec_write_precheck ~write_id =
  if write_id = "" then
    Error (invalid_params "writeId must not be empty")
  else Ok ()

(* signal: only Interrupt exists; Running+not exited signals
   (error -> internal "failed to signal process: {err}");
   exited/Starting/unknown are silent Ok. begin_termination:
   cancel network-policy shutdown first; exited -> Complete
   running=false; graceful -> Graceful(session) with
   termination_requested set; non-graceful terminate() ->
   Complete running=true; Starting -> remove entry,
   Complete running=true (start later reports cancelled);
   unknown -> Complete running=false. terminate_process
   (in-process) spawns graceful and joins, join error ->
   internal "failed to stop process: {err}", reply
   running=true. shutdown: drain table (Starting dropped
   silently), per Running cancel policy, metrics
   "terminated", session.terminate(). set_notification_
   sender swaps sender+request sender and closes the
   previous request sender. *)
type termination =
  | Termination_complete of bool
  | Termination_graceful

let begin_termination ~entry ~exited ~graceful =
  match entry with
  | `Unknown -> Termination_complete false
  | `Starting -> Termination_complete true
  | `Running ->
      if exited then Termination_complete false
      else if graceful then Termination_graceful
      else Termination_complete true

(* child_env: env_policy Some -> create_env(policy) then
   overlay params.env (overlay wins); None -> params.env
   exactly. Then remove CODEX_EXEC_SERVER_EXIT_ON_STDIN_CLOSE
   var, retain non-inheritable filter, apply metadata.
   apply_exec_metadata: only when metadata present, thread
   id set-or-removed (Windows first retains away any
   case-insensitive CODEX_THREAD_ID); tool_call_id always
   set-or-removed via set_tool_call_id_env_var even without
   metadata. shell_environment_policy: patterns are
   case-insensitive, use_profile=false always. *)
let child_env_steps ~has_policy =
  (if has_policy then [ "create_env_from_policy"; "overlay_params_env" ]
   else [ "params_env_exact" ])
  @ [ "remove_exit_on_stdin_close"; "retain_inheritable";
      "apply_exec_metadata" ]

let shell_env_use_profile = false

(* watch_exit: exit_rx failure -> exit_code -1. First lock:
   report_exit, metrics finish terminated/success/error by
   termination_requested then code==0; sandbox processes
   with open streams wait up to 20ms for output close, then
   wait_for_graceful_termination, BEFORE publishing exit.
   Publish lock: seq assigned, exit_code set; non-zero +
   sandbox -> aggregate retained stdout/pty, stderr, all
   (lossy UTF-8) and SandboxDenial::detect sets
   sandbox_denied; wake, Exited event + process/exited
   notification {seq, exit_code, sandbox_denied: Some _}.
   finish_output_stream decrements open_streams (floor 0),
   notifies at 0 for sandbox. maybe_emit_closed requires
   !closed && open_streams==0 && exit published: closed :=
   true, cancel policy, seq, Closed event, proxy shutdown
   (warn on error), notify, spawn retention cleanup
   (rpc_output_retention or 30s; removes only if still the
   same closed entry by output_notify identity; records
   recovery-retention-expired when retention configured and
   no notification sender), then process/closed notify --
   cleanup timer is spawned BEFORE the closed notification
   is sent. *)
let exit_code_on_channel_failure = -1
let sandbox_output_close_wait_ms = 20

let metrics_finish_result ~termination_requested ~exit_code =
  if termination_requested then "terminated"
  else if exit_code = 0 then "success"
  else "error"

let maybe_emit_closed_gate ~closed ~open_streams ~exit_published =
  (not closed) && open_streams = 0 && exit_published

(* prewarm_shell_snapshot (unix): managed networking ->
   Protocol error wording; empty argv + no sandbox only
   validates native cwd + snapshot scope and returns;
   otherwise prepare + snapshot prepare CapturePurpose::
   Prewarm with no proxy. map_handler_error keeps code and
   message as ExecServerError::Server. *)
let prewarm_managed_network_error =
  "shell snapshot prewarming does not support managed networking"

(* ============================================================ *)
(* 6. missing_watch.rs                                          *)
(* ============================================================ *)

let max_watch_paths = 64

(* One observation per physical connection, no clock
   deadline. register: watch_id <= current id -> not
   watching (ids are monotonic, stale registrations never
   replace); else id := watch_id and drop the old listener
   FIRST (even if the new watch then fails validation);
   non-Linux, empty missing, or > 64 missing -> not
   watching; watch setup None/error -> not watching (error
   only debug-logged, live discovery retained); success
   spawns select(shutdown, changed) then notifies
   fs/missingChanged {watch_id}. Handler try_lock failure
   also replies watching=false without touching the id. *)
type missing_watch_state = { mutable watch_id : int64; mutable active : bool }

let missing_watch_register state ~watch_id ~is_linux ~missing_count
    ~setup_ok =
  if watch_id <= state.watch_id then false
  else begin
    state.watch_id <- watch_id;
    state.active <- false;
    if (not is_linux) || missing_count = 0
       || missing_count > max_watch_paths || not setup_ok
    then false
    else begin
      state.active <- true;
      true
    end
  end

(* watch_missing setup: parents = all ancestors (skip self)
   of missing + present, BTreeSet order (ancestors before
   descendants); > 64 parents -> None. Mount table
   (/proc/self/mounts, O_NONBLOCK, PRIORITY interest) armed
   before directory watches; unavailable mounts only debug.
   Watcher callback invalidates on: watcher error, need_
   rescan, or non-Access event with empty paths or a path
   that may affect a target; Access events never invalidate.
   Each parent: symlink_metadata dir -> Linux fs-type must
   be ext4/XFS/btrfs/tmpfs/overlayfs else None (network
   mounts may never report), watch NonRecursive; non-dir
   (incl. symlink) -> None; NotFound -> skip (already-
   watched grandparent catches creation); other error ->
   Err. Then verify: every missing path still NotFound
   (present -> None); present path exists and is not a
   symlink (symlink/missing -> None). *)
let watchable_fs_types =
  [ "ext4"; "xfs"; "btrfs"; "tmpfs"; "overlayfs" ]

let missing_event_invalidates ~is_error ~need_rescan ~is_access
    ~paths_empty ~may_affect =
  is_error || need_rescan
  || ((not is_access) && (paths_empty || may_affect))

(* event_may_affect_target: path components are a prefix of
   target components under ASCII case-insensitive equality,
   with any non-ASCII component on either side counting as
   a match (casefold/Unicode aliases resolved by rescan).
   A path longer than the target never matches; equal-length
   and ancestor paths match. *)
let split_components path =
  String.split_on_char '/' path |> List.filter (fun s -> s <> "")

let is_ascii s =
  let ok = ref true in
  String.iter (fun c -> if Char.code c >= 0x80 then ok := false) s;
  !ok

let event_may_affect_target ~path ~target =
  let rec go ps ts =
    match (ps, ts) with
    | [], _ -> true
    | _ :: _, [] -> false
    | p :: ps', t :: ts' ->
        (String.lowercase_ascii p = String.lowercase_ascii t
        || (not (is_ascii p)) || not (is_ascii t))
        && go ps' ts'
  in
  go (split_components path) (split_components target)

(* ============================================================ *)
(* 7. Precision edges                                           *)
(* ============================================================ *)

(* Concurrent limit 1 is inline, 2 is the smallest lane
   width; FromStr clamps above MAX_PERMITS instead of
   erroring, but ConcurrentRequestLimit::new rejects. *)
let precision_concurrent =
  [ (1, "inline"); (2, "concurrent-2"); (32, "concurrent-32-default") ]

(* Retained output: byte cap and chunk cap are independent;
   eviction is front-first and runs after insertion, so the
   newest chunk can evict itself. read paging includes an
   oversize first chunk whole (never splits a chunk). *)
let retained_caps_independent = true
let read_never_splits_chunk = true

(* Handle id cap is bytes, not chars; block len bounds are
   inclusive 1..=1048576; write end must fit i64 exactly
   (end == i64::MAX admitted, end == i64::MAX+1 rejected
   by try_from, offset alone may exceed i64 only if len
   validation already failed -- len >= 1 forces the check). *)
let handle_id_cap_is_bytes = true

(* seq space: first output/exit/closed seq is 1; wake value
   is the last assigned seq; terminal-event test uses
   after_seq < next_seq - 1 (strict), so reading exactly to
   the exit seq does not re-report terminal. *)
let terminal_event_strict = true

(* Watch ids: equal id is stale (<=), first valid id must
   exceed the default 0. *)
let first_watch_id_must_exceed_zero = true

let _ = Surface.max_jsonrpc_value_nodes
let _ = Json.Null
