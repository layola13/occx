(* Completeness deepening round 8 (2026-12-24, tools line):
   the pub-fn registry-only denominator reached 0 in round 7,
   so this round opens the next shallow layer: pub
   struct/enum/trait/type/const occurrences (any-indent census
   over the 18 owning crates: 1,048 occurrences, 383 absent
   from occx/lib/tools body text under either the upstream
   CamelCase name or its snake_case form).  This module bodies
   the 67 occurrences in the smaller crates that the pub-fn
   census had already closed: exec-server-protocol 55,
   apply-patch 1, file-system 4, file-search 3, file-watcher 3,
   shell-command 1 (upstream codex 52baeae).  Serde shapes are
   semantic 1:1: camelCase wire names in declaration order,
   #[serde(default)] fields decode when absent,
   skip_serializing_if = "Option::is_none" fields are omitted
   when None, plain Option fields serialize as null and decode
   absent-or-null as None, empty structs serialize as {}.
   Component types already bodied in Codex_exec_server_surface
   (sandbox type, write status, fs open mode, output stream,
   http header, capability files/discovery, executor skill,
   network protocol/decision, environment config stack,
   request id, JSON-RPC error) are reused, not redefined.
   Host-owned values (PathUri, FileSystemSandboxContext,
   WalkOptions/WalkOutcome, FileMetadata, W3cTraceContext,
   SelectedCapabilityRoot) cross as Json.t / string parameters.
   ococ overlap: registered only, no replacement. *)

module Json = Codex_json
module Surface = Codex_exec_server_surface

(* ---- serde field helpers ---- *)

let obj fields = Json.Object fields
let str name value = (name, Json.String value)
let boolean name value = (name, Json.Bool value)
let int name value = (name, Json.Int value)
let opt_str name = function
  | Some value -> [ str name value ]
  | None -> []

let opt_bool name = function
  | Some value -> [ boolean name value ]
  | None -> []

let null_or f = function Some value -> f value | None -> Json.Null

let member name = function
  | Json.Object fields -> List.assoc_opt name fields
  | _ -> None

let req_string name json =
  match member name json with
  | Some (Json.String value) -> Ok value
  | _ -> Error ("missing field `" ^ name ^ "`")

let req_bool name json =
  match member name json with
  | Some (Json.Bool value) -> Ok value
  | _ -> Error ("missing field `" ^ name ^ "`")

let req_int name json =
  match member name json with
  | Some value -> (
      match Json.to_int_opt value with
      | Some n -> Ok n
      | None -> Error ("missing field `" ^ name ^ "`"))
  | None -> Error ("missing field `" ^ name ^ "`")

let opt_string name json =
  match member name json with
  | Some (Json.String value) -> Some value
  | _ -> None

let opt_bool_value name json =
  match member name json with
  | Some (Json.Bool value) -> Some value
  | _ -> None

let default_bool name json =
  match member name json with Some (Json.Bool value) -> value | _ -> false

let default_string_list name json =
  match member name json with
  | Some (Json.Array items) ->
      List.filter_map (function Json.String s -> Some s | _ -> None) items
  | _ -> []

let string_list values = Json.Array (List.map (fun v -> Json.String v) values)

let ( let* ) = Result.bind

(* ---- apply-patch: AppliedPatch (file_update.rs) ---- *)

type applied_patch = { original_contents : string; new_contents : string }

(* derive_new_contents_from_chunks returns both sides so the
   caller can diff; an unchanged patch has equal sides. *)
let applied_patch_changed patch =
  patch.original_contents <> patch.new_contents

(* ---- file-system: FileSystemResult, ExecutorFileSystemFuture,
   FileSystemReadStream, EnvironmentAccessExt (lib.rs,
   environment_accessor.rs) ---- *)

type 'a file_system_result = ('a, string) result
type 'a executor_file_system_future = unit -> 'a file_system_result

(* Stream of immutable chunks; poll_next forwards to the inner
   stream, None ends it, an error chunk is yielded as-is. *)
type file_system_read_stream = {
  poll_next : unit -> string file_system_result option;
}

let file_system_read_stream_new poll_next = { poll_next }
let file_system_read_stream_poll_next stream = stream.poll_next ()

(* EnvironmentAccessExt::read_file_text blanket impl: read_file
   bytes, then String::from_utf8; invalid UTF-8 maps to
   io::ErrorKind::InvalidData carrying the Utf8Error display. *)
let environment_access_ext_read_file_text ~read_file path options =
  match read_file path options with
  | Error _ as error -> error
  | Ok bytes ->
      if String.is_valid_utf_8 bytes then Ok bytes
      else
        let rec first_invalid i =
          if i >= String.length bytes then i
          else
            let decode = String.get_utf_8_uchar bytes i in
            if Uchar.utf_decode_is_valid decode then
              first_invalid (i + Uchar.utf_decode_length decode)
            else i
        in
        Error
          (Printf.sprintf
             "invalid utf-8 sequence of 1 bytes from index %d"
             (first_invalid 0))

(* ---- file-search: SessionReporter, FileSearchSession,
   RecordingReporter (lib.rs, lib_tests.rs) ---- *)

type file_search_snapshot = Json.t

type session_reporter = {
  on_update : file_search_snapshot -> unit;
  on_complete : unit -> unit;
}

(* update_query sends WorkSignal::QueryUpdated (send failure is
   ignored); drop sets shutdown and sends WorkSignal::Shutdown. *)
type file_search_session = {
  send_query_updated : string -> unit;
  shutdown : bool ref;
  send_shutdown : unit -> unit;
}

let file_search_session_update_query session pattern_text =
  session.send_query_updated pattern_text

let file_search_session_drop session =
  session.shutdown := true;
  session.send_shutdown ()

(* RecordingReporter: records updates and completion instants;
   wait_until polls the predicate until the deadline, and a
   timed-out wait re-checks the predicate one last time. *)
type recording_reporter = {
  updates : file_search_snapshot list ref;
  complete_times : float list ref;
  now : unit -> float;
}

let recording_reporter_new now =
  { updates = ref []; complete_times = ref []; now }

let recording_reporter_on_update reporter snapshot =
  reporter.updates := !(reporter.updates) @ [ snapshot ]

let recording_reporter_on_complete reporter =
  reporter.complete_times := !(reporter.complete_times) @ [ reporter.now () ]

let recording_reporter_wait_until reporter ~timeout predicate =
  let deadline = reporter.now () +. timeout in
  let rec loop () =
    if predicate () then true
    else if deadline -. reporter.now () <= 0.0 then predicate ()
    else loop ()
  in
  loop ()

let recording_reporter_wait_for_complete reporter timeout =
  recording_reporter_wait_until reporter ~timeout (fun () ->
      !(reporter.complete_times) <> [])

let recording_reporter_clear reporter =
  reporter.updates := [];
  reporter.complete_times := []

(* ---- file-watcher: FileWatcherEvent, FileWatcherSubscriber,
   WatchRegistration (lib.rs) ---- *)

(* Changed paths delivered in sorted order, duplicates removed
   (the coalescing set is a BTreeSet upstream). *)
type file_watcher_event = { paths : string list }

let file_watcher_event_new paths =
  { paths = List.sort_uniq String.compare paths }

type watch_path = { path : string; recursive : bool }

(* RAII guard: default is unsuccessful, subscriber 0, no paths;
   drop unregisters only when the watcher is still alive. *)
type watch_registration = {
  registration_succeeded : bool;
  subscriber_id : int;
  watched_paths : (watch_path * bool) list;
  unregister : (int -> (watch_path * bool) list -> unit) option;
}

let watch_registration_default =
  {
    registration_succeeded = false;
    subscriber_id = 0;
    watched_paths = [];
    unregister = None;
  }

let watch_registration_drop registration =
  match registration.unregister with
  | Some unregister ->
      unregister registration.subscriber_id registration.watched_paths
  | None -> ()

(* register_paths dedupes requested paths, resolves each to its
   actual/matched pair through the host, registers, and keeps
   the (requested, matched) keys for unregistration. *)
type file_watcher_subscriber = {
  subscriber_id : int;
  register : (watch_path * string * bool) list -> bool;
  unregister_paths : int -> (watch_path * bool) list -> unit;
  remove_subscriber : int -> unit;
}

let dedupe_watched_paths paths =
  let rec go seen = function
    | [] -> []
    | path :: rest ->
        if List.mem path seen then go seen rest
        else path :: go (path :: seen) rest
  in
  go [] paths

let file_watcher_subscriber_register_paths ~actual_watch_path subscriber
    watched_paths =
  let resolved =
    List.map
      (fun requested ->
        let actual, matched, fallback = actual_watch_path requested in
        (requested, actual, matched, fallback))
      (dedupe_watched_paths watched_paths)
  in
  let registration_succeeded =
    subscriber.register
      (List.map
         (fun (requested, actual, _matched, fallback) ->
           (requested, actual, fallback))
         resolved)
  in
  {
    registration_succeeded;
    subscriber_id = subscriber.subscriber_id;
    watched_paths =
      List.map (fun (requested, _actual, matched, _fallback) ->
          (requested, matched)) resolved;
    unregister = Some subscriber.unregister_paths;
  }

let file_watcher_subscriber_drop subscriber =
  subscriber.remove_subscriber subscriber.subscriber_id

(* ---- shell-command: DangerousCommandPlatform
   (command_safety/is_dangerous_command.rs) ---- *)

type dangerous_command_platform = Posix | Windows

(* host(): cfg!(windows) selects Windows, otherwise Posix. *)
let dangerous_command_platform_host ~is_windows =
  if is_windows then Windows else Posix

(* ---- exec-server-protocol capabilities.rs ---- *)

(* ExecutorPlugin: id is "<name>@<marketplace>"; display_name
   falls back to name, then the installation directory (the
   fallback itself is resolved by the discoverer). *)
type executor_plugin = {
  id : string;
  display_name : string;
  remote_plugin_id : string option;
  version : string;
  root : string;
  files : Surface.discovered_plugin_files;
  skills : Surface.executor_skill list;
}

let executor_plugin_to_json plugin =
  obj
    [
      str "id" plugin.id;
      str "displayName" plugin.display_name;
      ("remotePluginId", null_or (fun v -> Json.String v) plugin.remote_plugin_id);
      str "version" plugin.version;
      str "root" plugin.root;
      ("files", Surface.discovered_plugin_files_to_json plugin.files);
      ("skills", Json.Array (List.map Surface.executor_skill_to_json plugin.skills));
    ]

(* SkillDiscoveryRoot *)
type skill_discovery_root = { id : string; path : string }

let skill_discovery_root_to_json root =
  obj [ str "id" root.id; str "path" root.path ]

(* DiscoverV2CapabilitiesResponse: warnings defaults to []. *)
type discover_v2_capabilities_response = {
  plugins : executor_plugin list;
  skills : Surface.executor_skill list;
  warnings : string list;
}

let discover_v2_capabilities_response_default =
  { plugins = []; skills = []; warnings = [] }

let discover_v2_capabilities_response_to_json response =
  obj
    [
      ("plugins", Json.Array (List.map executor_plugin_to_json response.plugins));
      ( "skills",
        Json.Array (List.map Surface.executor_skill_to_json response.skills) );
      ("warnings", string_list response.warnings);
    ]

let discover_v2_capabilities_response_warnings_of_json json =
  default_string_list "warnings" json

(* ExecutorCapabilityDiscoveryV2Snapshot: caller-bound, not
   serialized; result is the shared response or an error. *)
type executor_capability_discovery_v2_snapshot = {
  environment_id : string;
  result : (discover_v2_capabilities_response, string) result;
}

(* ---- exec-server-protocol environment_config.rs ---- *)

(* EnvironmentConfigReadResponse *)
type environment_config_read_response = {
  user_home_dir : string option;
  codex_home_dir : string;
  hostname : string option;
  config : Surface.environment_config_layer_stack;
  requirements : Surface.environment_config_layer_stack;
}

let environment_config_read_response_to_json response =
  obj
    [
      ("userHomeDir", null_or (fun v -> Json.String v) response.user_home_dir);
      str "codexHomeDir" response.codex_home_dir;
      ("hostname", null_or (fun v -> Json.String v) response.hostname);
      ("config", Surface.environment_config_layer_stack_to_json response.config);
      ( "requirements",
        Surface.environment_config_layer_stack_to_json response.requirements );
    ]

(* ---- exec-server-protocol network_policy.rs ---- *)

(* ExecServerNetworkPolicyRequest *)
type exec_server_network_policy_request = {
  protocol : Surface.exec_server_network_protocol;
  host : string;
  port : int;
}

let exec_server_network_policy_request_to_json request =
  obj
    [
      ( "protocol",
        Json.String
          (Surface.exec_server_network_protocol_to_string request.protocol) );
      str "host" request.host;
      int "port" request.port;
    ]

(* NetworkPolicyRequestParams *)
type network_policy_request_params = {
  process_id : string;
  request : exec_server_network_policy_request;
}

let network_policy_request_params_to_json params =
  obj
    [
      str "processId" params.process_id;
      ("request", exec_server_network_policy_request_to_json params.request);
    ]

(* NetworkPolicyDecisionNotification: method/client omitted
   when None; policy_override defaults to false. *)
type network_policy_decision_notification = {
  process_id : string;
  timestamp : string;
  scope : string;
  decision : string;
  source : string;
  reason : string;
  protocol : Surface.exec_server_network_protocol;
  host : string;
  port : int;
  method_ : string option;
  client : string option;
  policy_override : bool;
}

let network_policy_decision_notification_to_json notification =
  obj
    ([
       str "processId" notification.process_id;
       str "timestamp" notification.timestamp;
       str "scope" notification.scope;
       str "decision" notification.decision;
       str "source" notification.source;
       str "reason" notification.reason;
       ( "protocol",
         Json.String
           (Surface.exec_server_network_protocol_to_string
              notification.protocol) );
       str "host" notification.host;
       int "port" notification.port;
     ]
    @ opt_str "method" notification.method_
    @ opt_str "client" notification.client
    @ [ boolean "policyOverride" notification.policy_override ])

let network_policy_decision_notification_policy_override_of_json json =
  default_bool "policyOverride" json

(* NetworkPolicyRequestResponse *)
type network_policy_request_response = {
  decision : Surface.exec_server_network_policy_decision;
}

let network_policy_request_response_to_json response =
  obj [ ("decision", Surface.network_policy_decision_to_json response.decision) ]

(* ---- exec-server-protocol protocol.rs: exec responses ---- *)

(* ExecResponse: sandbox_type defaults to None on decode
   (peer did not report); current peers report "none". *)
type exec_response = {
  process_id : string;
  sandbox_type : Surface.process_sandbox_type option;
}

let exec_response_to_json response =
  obj
    [
      str "processId" response.process_id;
      ( "sandboxType",
        null_or
          (fun v -> Json.String (Surface.process_sandbox_type_to_string v))
          response.sandbox_type );
    ]

let exec_response_sandbox_type_of_json json =
  match opt_string "sandboxType" json with
  | Some "none" -> Some Surface.Sandbox_none
  | Some "macosSeatbelt" -> Some Surface.Macos_seatbelt
  | Some "linuxSeccomp" -> Some Surface.Linux_seccomp
  | Some "windowsRestrictedToken" -> Some Surface.Windows_restricted_token
  | Some "windowsMxc" -> Some Surface.Windows_mxc
  | _ -> None

(* WriteResponse *)
type write_response = { status : Surface.write_status }

let write_response_to_json response =
  obj [ str "status" (Surface.write_status_to_string response.status) ]

(* SignalResponse, FsWriteBlockResponse, FsCloseResponse,
   FsWriteFileResponse, FsCreateDirectoryResponse,
   FsRemoveResponse, FsCopyResponse: empty structs, {}. *)
type signal_response = unit
type fs_write_block_response = unit
type fs_close_response = unit
type fs_write_file_response = unit
type fs_create_directory_response = unit
type fs_remove_response = unit
type fs_copy_response = unit

let empty_response_to_json () = obj []

(* ---- protocol.rs: filesystem params/responses ----
   sandbox is Option<FileSystemSandboxContext>, serialized as
   null when None except where the wire type defaults it. *)

type fs_read_file_params = {
  path : string;
  follow_symlinks : bool option;
  sandbox : Json.t option;
}

let fs_read_file_params_to_json params =
  obj
    ([ str "path" params.path ]
    @ opt_bool "followSymlinks" params.follow_symlinks
    @ [ ("sandbox", null_or (fun v -> v) params.sandbox) ])

let fs_read_file_params_of_json json =
  let* path = req_string "path" json in
  Ok
    {
      path;
      follow_symlinks = opt_bool_value "followSymlinks" json;
      sandbox = member "sandbox" json;
    }

(* FsReadFileResponse *)
type fs_read_file_response = { data_base64 : string }

let fs_read_file_response_to_json response =
  obj [ str "dataBase64" response.data_base64 ]

(* FsOpenParams: mode defaults to Read. *)
type fs_open_params = {
  handle_id : string;
  path : string;
  mode : Surface.fs_open_mode;
  sandbox : Json.t option;
}

let fs_open_params_to_json params =
  obj
    [
      str "handleId" params.handle_id;
      str "path" params.path;
      str "mode" (Surface.fs_open_mode_to_string params.mode);
      ("sandbox", null_or (fun v -> v) params.sandbox);
    ]

let fs_open_params_mode_of_json json =
  match opt_string "mode" json with
  | Some "replace" -> Surface.Fs_replace
  | _ -> Surface.Fs_read

(* FsOpenResponse *)
type fs_open_response = { handle_id : string }

let fs_open_response_to_json response =
  obj [ str "handleId" response.handle_id ]

(* FsReadBlockResponse: chunk is a ByteChunk (base64). *)
type fs_read_block_response = { chunk : string; eof : bool }

let fs_read_block_response_to_json response =
  obj
    [
      ("chunk", Surface.byte_chunk_to_json response.chunk);
      boolean "eof" response.eof;
    ]

(* FsWriteFileParams *)
type fs_write_file_params = {
  path : string;
  data_base64 : string;
  follow_symlinks : bool option;
  sandbox : Json.t option;
}

let fs_write_file_params_to_json params =
  obj
    ([ str "path" params.path; str "dataBase64" params.data_base64 ]
    @ opt_bool "followSymlinks" params.follow_symlinks
    @ [ ("sandbox", null_or (fun v -> v) params.sandbox) ])

(* FsCreateDirectoryParams: recursive is a plain Option
   (null when None, no skip). *)
type fs_create_directory_params = {
  path : string;
  recursive : bool option;
  follow_symlinks : bool option;
  sandbox : Json.t option;
}

let fs_create_directory_params_to_json params =
  obj
    ([ str "path" params.path;
       ("recursive", null_or (fun v -> Json.Bool v) params.recursive) ]
    @ opt_bool "followSymlinks" params.follow_symlinks
    @ [ ("sandbox", null_or (fun v -> v) params.sandbox) ])

(* FsGetMetadataParams *)
type fs_get_metadata_params = {
  path : string;
  follow_symlinks : bool option;
  sandbox : Json.t option;
}

let fs_get_metadata_params_to_json params =
  obj
    ([ str "path" params.path ]
    @ opt_bool "followSymlinks" params.follow_symlinks
    @ [ ("sandbox", null_or (fun v -> v) params.sandbox) ])

(* FsGetMetadataResponse (same fields as file-system
   FileMetadata). *)
type fs_get_metadata_response = {
  is_directory : bool;
  is_file : bool;
  is_symlink : bool;
  size : int;
  created_at_ms : int;
  modified_at_ms : int;
}

let fs_get_metadata_response_to_json response =
  obj
    [
      boolean "isDirectory" response.is_directory;
      boolean "isFile" response.is_file;
      boolean "isSymlink" response.is_symlink;
      int "size" response.size;
      int "createdAtMs" response.created_at_ms;
      int "modifiedAtMs" response.modified_at_ms;
    ]

let fs_get_metadata_response_of_json json =
  let* is_directory = req_bool "isDirectory" json in
  let* is_file = req_bool "isFile" json in
  let* is_symlink = req_bool "isSymlink" json in
  let* size = req_int "size" json in
  let* created_at_ms = req_int "createdAtMs" json in
  let* modified_at_ms = req_int "modifiedAtMs" json in
  Ok
    {
      is_directory;
      is_file;
      is_symlink;
      size;
      created_at_ms;
      modified_at_ms;
    }

(* FsGetMetadataBatchResponse: per-path Result<FileMetadata,
   JSONRPCErrorError>; serde Result is {"Ok":..}/{"Err":..}. *)
type fs_get_metadata_batch_response = {
  results :
    (fs_get_metadata_response, Surface.jsonrpc_error_error) result list;
}

let fs_get_metadata_batch_response_to_json response =
  obj
    [
      ( "results",
        Json.Array
          (List.map
             (function
               | Ok metadata ->
                   obj [ ("Ok", fs_get_metadata_response_to_json metadata) ]
               | Error error ->
                   obj [ ("Err", Surface.jsonrpc_error_to_json error) ])
             response.results) );
    ]

(* FsWatchMissingResponse *)
type fs_watch_missing_response = { watching : bool }

let fs_watch_missing_response_to_json response =
  obj [ boolean "watching" response.watching ]

(* FsMissingChangedNotification *)
type fs_missing_changed_notification = { watch_id : int }

let fs_missing_changed_notification_to_json notification =
  obj [ int "watchId" notification.watch_id ]

(* FsCanonicalizeParams / FsCanonicalizeResponse *)
type fs_canonicalize_params = { path : string; sandbox : Json.t option }

let fs_canonicalize_params_to_json params =
  obj
    [
      str "path" params.path;
      ("sandbox", null_or (fun v -> v) params.sandbox);
    ]

type fs_canonicalize_response = { path : string }

let fs_canonicalize_response_to_json response =
  obj [ str "path" response.path ]

(* FsReadDirectoryParams *)
type fs_read_directory_params = { path : string; sandbox : Json.t option }

let fs_read_directory_params_to_json params =
  obj
    [
      str "path" params.path;
      ("sandbox", null_or (fun v -> v) params.sandbox);
    ]

(* FsReadDirectoryEntry *)
type fs_read_directory_entry = {
  file_name : string;
  is_directory : bool;
  is_file : bool;
}

let fs_read_directory_entry_to_json entry =
  obj
    [
      str "fileName" entry.file_name;
      boolean "isDirectory" entry.is_directory;
      boolean "isFile" entry.is_file;
    ]

(* FsReadDirectoryResponse *)
type fs_read_directory_response = { entries : fs_read_directory_entry list }

let fs_read_directory_response_to_json response =
  obj
    [
      ( "entries",
        Json.Array (List.map fs_read_directory_entry_to_json response.entries)
      );
    ]

(* FsWalkParams; FsWalkResponse is a type alias for the
   file-system WalkOutcome. *)
type fs_walk_params = {
  path : string;
  options : Json.t;
  sandbox : Json.t option;
}

let fs_walk_params_to_json params =
  obj
    [
      str "path" params.path;
      ("options", params.options);
      ("sandbox", null_or (fun v -> v) params.sandbox);
    ]

type fs_walk_response = Json.t

(* FsRemoveParams: recursive/force are plain Options. *)
type fs_remove_params = {
  path : string;
  recursive : bool option;
  force : bool option;
  follow_symlinks : bool option;
  sandbox : Json.t option;
}

let fs_remove_params_to_json params =
  obj
    ([ str "path" params.path;
       ("recursive", null_or (fun v -> Json.Bool v) params.recursive);
       ("force", null_or (fun v -> Json.Bool v) params.force) ]
    @ opt_bool "followSymlinks" params.follow_symlinks
    @ [ ("sandbox", null_or (fun v -> v) params.sandbox) ])

(* FsCopyParams: recursive is a plain bool. *)
type fs_copy_params = {
  source_path : string;
  destination_path : string;
  recursive : bool;
  sandbox : Json.t option;
}

let fs_copy_params_to_json params =
  obj
    [
      str "sourcePath" params.source_path;
      str "destinationPath" params.destination_path;
      boolean "recursive" params.recursive;
      ("sandbox", null_or (fun v -> v) params.sandbox);
    ]

(* ---- protocol.rs: capability discovery ---- *)

(* CapabilityRootDiscoverRequest: sandbox defaults to None. *)
type capability_root_discover_request = {
  id : string;
  path : string;
  sandbox : Json.t option;
}

let capability_root_discover_request_to_json request =
  obj
    [
      str "id" request.id;
      str "path" request.path;
      ("sandbox", null_or (fun v -> v) request.sandbox);
    ]

(* WireCapabilityRootDiscoverRequest: deserialize-only ingress
   shape with the legacy optional sandbox policy cwd; fields
   are private upstream, conversion resolves the wire sandbox. *)
type wire_capability_root_discover_request = {
  id : string;
  path : string;
  sandbox : Json.t option;
}

let wire_capability_root_discover_request_of_json json =
  let* id = req_string "id" json in
  let* path = req_string "path" json in
  Ok { id; path; sandbox = member "sandbox" json }

(* CapabilityRootsDiscoverParams *)
type capability_roots_discover_params = {
  roots : capability_root_discover_request list;
}

let capability_roots_discover_params_to_json params =
  obj
    [
      ( "roots",
        Json.Array
          (List.map capability_root_discover_request_to_json params.roots) );
    ]

(* CapabilityRootsDiscoverResponse: results in request order. *)
type capability_roots_discover_response = {
  roots : Surface.capability_root_discovery list;
}

let capability_roots_discover_response_to_json response =
  obj
    [
      ( "roots",
        Json.Array
          (List.map Surface.capability_root_discovery_to_json response.roots)
      );
    ]

(* DiscoveredSkillFiles: metadata defaults to None. *)
type discovered_skill_files = {
  instructions : Surface.capability_text_file;
  metadata : Surface.capability_text_file option;
}

let discovered_skill_files_to_json files =
  obj
    [
      ("instructions", Surface.capability_text_file_to_json files.instructions);
      ( "metadata",
        null_or Surface.capability_text_file_to_json files.metadata );
    ]

(* ExecutorCapabilityDiscoverySnapshotEntry *)
type executor_capability_discovery_snapshot_entry = {
  selected_root : Json.t;
  result : (Surface.capability_root_discovery, string) result;
}

(* ExecutorCapabilityDiscoverySnapshot: immutable selected-root
   results plus per-root sandbox contexts, keyed by root id. *)
type executor_capability_discovery_snapshot = {
  roots : executor_capability_discovery_snapshot_entry list;
  sandbox_contexts : (string * Json.t) list;
}

let executor_capability_discovery_snapshot_sandbox_context snapshot root_id =
  List.assoc_opt root_id snapshot.sandbox_contexts

(* ---- protocol.rs: http + exec notifications ---- *)

(* HttpRequestResponse: body renames to bodyBase64. *)
type http_request_response = {
  status : int;
  headers : Surface.http_header list;
  body : string;
}

let http_request_response_to_json response =
  obj
    [
      int "status" response.status;
      ("headers", Json.Array (List.map Surface.http_header_to_json response.headers));
      ("bodyBase64", Surface.byte_chunk_to_json response.body);
    ]

(* HttpRequestBodyDeltaNotification: delta renames to
   deltaBase64; done/error default. *)
type http_request_body_delta_notification = {
  request_id : string;
  seq : int;
  delta : string;
  done_ : bool;
  error : string option;
}

let http_request_body_delta_notification_to_json notification =
  obj
    [
      str "requestId" notification.request_id;
      int "seq" notification.seq;
      ("deltaBase64", Surface.byte_chunk_to_json notification.delta);
      boolean "done" notification.done_;
      ("error", null_or (fun v -> Json.String v) notification.error);
    ]

let http_request_body_delta_notification_defaults_of_json json =
  (default_bool "done" json, opt_string "error" json)

(* ExecOutputDeltaNotification *)
type exec_output_delta_notification = {
  process_id : string;
  seq : int;
  stream : Surface.exec_output_stream;
  chunk : string;
}

let exec_output_delta_notification_to_json notification =
  obj
    [
      str "processId" notification.process_id;
      int "seq" notification.seq;
      str "stream" (Surface.exec_output_stream_to_string notification.stream);
      ("chunk", Surface.byte_chunk_to_json notification.chunk);
    ]

(* ExecExitedNotification: sandbox_denied defaults to None. *)
type exec_exited_notification = {
  process_id : string;
  seq : int;
  exit_code : int;
  sandbox_denied : bool option;
}

let exec_exited_notification_to_json notification =
  obj
    [
      str "processId" notification.process_id;
      int "seq" notification.seq;
      int "exitCode" notification.exit_code;
      ( "sandboxDenied",
        null_or (fun v -> Json.Bool v) notification.sandbox_denied );
    ]

(* ExecClosedNotification *)
type exec_closed_notification = { process_id : string; seq : int }

let exec_closed_notification_to_json notification =
  obj
    [ str "processId" notification.process_id; int "seq" notification.seq ]

(* ---- rpc.rs: JSONRPCRequest, JSONRPCNotification,
   JSONRPCResponse, JSONRPCError (no rename_all; params/trace
   omitted when None; Result = serde_json::Value) ---- *)

type jsonrpc_request = {
  id : Surface.request_id;
  method_ : string;
  params : Json.t option;
  trace : Json.t option;
}

let jsonrpc_request_to_json request =
  obj
    ([ ("id", Surface.request_id_to_json request.id);
       str "method" request.method_ ]
    @ (match request.params with
       | Some params -> [ ("params", params) ]
       | None -> [])
    @ match request.trace with
      | Some trace -> [ ("trace", trace) ]
      | None -> [])

type jsonrpc_notification = { method_ : string; params : Json.t option }

let jsonrpc_notification_to_json notification =
  obj
    ([ str "method" notification.method_ ]
    @ match notification.params with
      | Some params -> [ ("params", params) ]
      | None -> [])

type jsonrpc_response = { id : Surface.request_id; result : Json.t }

let jsonrpc_response_to_json response =
  obj
    [ ("id", Surface.request_id_to_json response.id);
      ("result", response.result) ]

(* Field order is error, then id (declaration order). *)
type jsonrpc_error = {
  error : Surface.jsonrpc_error_error;
  id : Surface.request_id;
}

let jsonrpc_error_to_json error =
  obj
    [
      ("error", Surface.jsonrpc_error_to_json error.error);
      ("id", Surface.request_id_to_json error.id);
    ]

let bodied_occurrences = 67
