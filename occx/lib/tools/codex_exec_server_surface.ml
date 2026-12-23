(* Exec-server tool surface: the JSON-RPC methods tools run
   through when an executor environment is attached.
   Upstream: exec-server-protocol/src/protocol.rs (method
   constants, ExecParams), exec-server/src/{process,local_process,
   local_file_system,fs_helper}.rs.
   ococ reuse: none — ococ has no exec-server; PTY/pipe execution
   itself is codex_exec.ml (forkpty from ococ), base64 from
   codex_plan_view_image_context_tools (ococ tool_read lineage). Wire surface:
   method table, rpc.rs envelopes, protocol.rs / capabilities.rs
   / network_policy.rs / environment_config.rs types. The RPC
   server/client, sandbox contexts and environment registry
   belong to OCCX-040. *)

module Json = Codex_json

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
let http_request_method = "http/request"
let http_request_body_delta_method = "http/request/bodyDelta"

let all_methods =
  [
    initialize_method; initialized_method; exec_method; exec_read_method;
    exec_write_method; exec_signal_method; exec_terminate_method;
    exec_output_delta_method; exec_exited_method; exec_closed_method;
    plugin_reconcile_method; environment_info_method;
    environment_status_method; fs_read_file_method; fs_open_method;
    fs_read_block_method; fs_write_block_method; fs_close_method;
    fs_write_file_method; fs_create_directory_method; fs_get_metadata_method;
    fs_get_metadata_batch_method; fs_watch_missing_method;
    fs_missing_changed_method; fs_canonicalize_method;
    fs_read_directory_method; fs_walk_method; fs_remove_method; fs_copy_method;
    capability_roots_discover_method; http_request_method;
    http_request_body_delta_method;
  ]

(* ExecParams (protocol.rs): process_id is a client-chosen
   logical handle, not an OS pid; cwd is a PathUri. *)
type exec_params = {
  process_id : string;
  argv : string list;
  cwd : string;
  tty : bool;
  env : (string * string) list;
}

let exec_params_to_json params =
  Json.Object
    [
      ("processId", Json.String params.process_id);
      ("argv", Json.Array (List.map (fun a -> Json.String a) params.argv));
      ("cwd", Json.String params.cwd);
      ("tty", Json.Bool params.tty);
      ( "env",
        Json.Object (List.map (fun (k, v) -> (k, Json.String v)) params.env) );
    ]

type process_event =
  | Output_delta of { process_id : string; chunk : string }
  | Exited of { process_id : string; exit_code : int option }
  | Closed of { process_id : string }

let process_event_method = function
  | Output_delta _ -> exec_output_delta_method
  | Exited _ -> exec_exited_method
  | Closed _ -> exec_closed_method

(* ---- rpc.rs: JSON-RPC wire envelopes (no "jsonrpc" field) ---- *)

let jsonrpc_version = "2.0"
let max_jsonrpc_value_nodes = 256 * 1024

type request_id = Request_string of string | Request_integer of int

let request_id_to_string = function
  | Request_string s -> s
  | Request_integer i -> string_of_int i

let request_id_to_json = function
  | Request_string s -> Json.String s
  | Request_integer i -> Json.Int i

type jsonrpc_error_error = {
  code : int;
  data : Json.t option;
  message : string;
}

type jsonrpc_message =
  | Rpc_request of {
      id : request_id;
      method_ : string;
      params : Json.t option;
      trace : Json.t option;
    }
  | Rpc_notification of { method_ : string; params : Json.t option }
  | Rpc_response of { id : request_id; result : Json.t }
  | Rpc_error of { error : jsonrpc_error_error; id : request_id }

let jsonrpc_error_to_json error =
  Json.Object
    (( "code", Json.Int error.code )
     ::
     (match error.data with
      | Some data -> [ ("data", data) ]
      | None -> [])
     @ [ ("message", Json.String error.message) ])

let jsonrpc_message_to_json = function
  | Rpc_request { id; method_; params; trace } ->
      Json.Object
        ([ ("id", request_id_to_json id); ("method", Json.String method_) ]
         @ (match params with Some p -> [ ("params", p) ] | None -> [])
         @ match trace with Some t -> [ ("trace", t) ] | None -> [])
  | Rpc_notification { method_; params } ->
      Json.Object
        (("method", Json.String method_)
         :: match params with Some p -> [ ("params", p) ] | None -> [])
  | Rpc_response { id; result } ->
      Json.Object [ ("id", request_id_to_json id); ("result", result) ]
  | Rpc_error { error; id } ->
      Json.Object
        [ ("error", jsonrpc_error_to_json error); ("id", request_id_to_json id) ]

(* Bounded node count + duplicate-key rejection (rpc.rs
   BoundedValueVisitor), then envelope discrimination:
   method+id = request, method = notification, result =
   response, otherwise error. *)
let rec jsonrpc_node_count value =
  match value with
  | Json.Array items ->
      1 + List.fold_left (fun acc v -> acc + jsonrpc_node_count v) 0 items
  | Json.Object fields ->
      1
      + List.fold_left
          (fun acc (_, v) -> acc + jsonrpc_node_count v)
          0 fields
  | _ -> 1

let rec jsonrpc_duplicate_key value =
  match value with
  | Json.Array items -> List.find_map jsonrpc_duplicate_key items
  | Json.Object fields ->
      let rec go seen = function
        | [] ->
            List.find_map (fun (_, v) -> jsonrpc_duplicate_key v) fields
        | (k, _) :: rest ->
            if List.mem k seen then Some k else go (k :: seen) rest
      in
      go [] fields
  | _ -> None

let request_id_of_json = function
  | Json.String s -> Some (Request_string s)
  | Json.Int i -> Some (Request_integer i)
  | _ -> None

let jsonrpc_message_of_json value =
  if jsonrpc_node_count value > max_jsonrpc_value_nodes then
    Error
      (Printf.sprintf "JSON-RPC message exceeds the limit of %d JSON values"
         max_jsonrpc_value_nodes)
  else
    match jsonrpc_duplicate_key value with
    | Some key -> Error (Printf.sprintf "duplicate JSON object key `%s`" key)
    | None -> (
        match value with
        | Json.Object fields -> (
            let member name = List.assoc_opt name fields in
            match (member "method", member "id") with
            | Some (Json.String method_), Some id -> (
                match request_id_of_json id with
                | Some id ->
                    Ok
                      (Rpc_request
                         {
                           id;
                           method_;
                           params = member "params";
                           trace = member "trace";
                         })
                | None -> Error "invalid request id")
            | Some (Json.String method_), None ->
                Ok (Rpc_notification { method_; params = member "params" })
            | _ -> (
                match (member "result", member "id") with
                | Some result, Some id -> (
                    match request_id_of_json id with
                    | Some id -> Ok (Rpc_response { id; result })
                    | None -> Error "invalid request id")
                | _ -> (
                    match (member "error", member "id") with
                    | Some (Json.Object error_fields), Some id -> (
                        match
                          ( List.assoc_opt "code" error_fields,
                            List.assoc_opt "message" error_fields,
                            request_id_of_json id )
                        with
                        | Some (Json.Int code), Some (Json.String message), Some id
                          ->
                            Ok
                              (Rpc_error
                                 {
                                   error =
                                     {
                                       code;
                                       data =
                                         List.assoc_opt "data" error_fields;
                                       message;
                                     };
                                   id;
                                 })
                        | _ -> Error "invalid JSON-RPC error object")
                    | _ -> Error "expected a JSON-RPC object")))
        | _ -> Error "expected a JSON-RPC object")

(* ---- protocol.rs types (camelCase wire) ---- *)

let capabilities_discover_v2_method = "capabilities/discoverV2"
let environment_config_read_method = "environmentConfig/read"
let network_policy_request_method = "network/policyRequest"
let network_policy_decision_method = "network/policyDecision"
let max_http_body_delta_bytes = 1024 * 1024
let max_network_policy_host_bytes = 253
let max_network_policy_process_id_bytes = 256
let max_network_policy_reason_bytes = 1024

let discoverable_plugin_manifest_paths =
  [
    ".codex-plugin/plugin.json";
    ".claude-plugin/plugin.json";
    ".cursor-plugin/plugin.json";
  ]

(* ByteChunk: base64 string on the wire. *)
let byte_chunk_to_json bytes =
  Json.String (Codex_plan_view_image_context_tools.base64_encode bytes)

type shell_info = { name : string; path : string }

let shell_info_to_json shell =
  Json.Object
    [ ("name", Json.String shell.name); ("path", Json.String shell.path) ]

type environment_capabilities = {
  network_proxy_launch : bool;
  network_proxy_review_domains : bool;
  network_proxy_transparent_tcp : bool;
  credential_masking : bool;
  credential_masking_custom_providers : bool;
  capability_discovery_sandbox : bool;
  fs_metadata_batch : bool;
  fs_watch_missing : bool;
  capability_discovery_v2 : bool;
  plugin_reconcile : bool;
  environment_config_read : bool;
  http_header_env_vars : bool;
  sandboxed_file_streaming : bool;
  file_write_streaming : bool;
  shell_snapshot_v2 : bool;
  windows_mxc : bool;
  linux_root_write_preserves_devices : bool;
  linux_approved_root_write_preserves_restrictions : bool;
}

let default_environment_capabilities =
  {
    network_proxy_launch = false;
    network_proxy_review_domains = false;
    network_proxy_transparent_tcp = false;
    credential_masking = false;
    credential_masking_custom_providers = false;
    capability_discovery_sandbox = false;
    fs_metadata_batch = false;
    fs_watch_missing = false;
    capability_discovery_v2 = false;
    plugin_reconcile = false;
    environment_config_read = false;
    http_header_env_vars = false;
    sandboxed_file_streaming = false;
    file_write_streaming = false;
    shell_snapshot_v2 = false;
    windows_mxc = false;
    linux_root_write_preserves_devices = false;
    linux_approved_root_write_preserves_restrictions = false;
  }

(* EnvironmentInfo::local on Linux: shell_snapshot_v2 and
   fs_watch_missing on, credential masking for bash/zsh. *)
let local_environment_capabilities ~shell_name =
  let credential_masking = shell_name = "bash" || shell_name = "zsh" in
  {
    network_proxy_launch = true;
    network_proxy_review_domains = true;
    network_proxy_transparent_tcp = true;
    credential_masking;
    credential_masking_custom_providers = credential_masking;
    capability_discovery_sandbox = true;
    fs_metadata_batch = true;
    fs_watch_missing = true;
    capability_discovery_v2 = true;
    plugin_reconcile = false;
    environment_config_read = true;
    http_header_env_vars = true;
    sandboxed_file_streaming = true;
    file_write_streaming = true;
    shell_snapshot_v2 = true;
    windows_mxc = false;
    linux_root_write_preserves_devices = true;
    linux_approved_root_write_preserves_restrictions = true;
  }

type remote_credential_masking =
  | Masking_disabled
  | Masking_built_in_only
  | Masking_with_configured_providers

let network_proxy_capabilities caps =
  ( caps.network_proxy_launch,
    if not caps.credential_masking then Masking_disabled
    else if caps.credential_masking_custom_providers then
      Masking_with_configured_providers
    else Masking_built_in_only )

let environment_capabilities_to_json caps =
  (* skip_serializing_if = Not::not on the marked fields;
     plain default fields always serialize. *)
  let always name value = (name, Json.Bool value) in
  let when_true name value =
    if value then [ (name, Json.Bool true) ] else []
  in
  Json.Object
    ([
       always "networkProxyLaunch" caps.network_proxy_launch;
     ]
     @ when_true "networkProxyReviewDomains" caps.network_proxy_review_domains
     @ when_true "networkProxyTransparentTcp"
         caps.network_proxy_transparent_tcp
     @ when_true "credentialMasking" caps.credential_masking
     @ when_true "credentialMaskingCustomProviders"
         caps.credential_masking_custom_providers
     @ [
         always "capabilityDiscoverySandbox" caps.capability_discovery_sandbox;
       ]
     @ when_true "fsMetadataBatch" caps.fs_metadata_batch
     @ when_true "fsWatchMissing" caps.fs_watch_missing
     @ [
         always "capabilityDiscoveryV2" caps.capability_discovery_v2;
       ]
     @ when_true "pluginReconcile" caps.plugin_reconcile
     @ [
         always "environmentConfigRead" caps.environment_config_read;
         always "httpHeaderEnvVars" caps.http_header_env_vars;
         always "sandboxedFileStreaming" caps.sandboxed_file_streaming;
         always "fileWriteStreaming" caps.file_write_streaming;
         always "shellSnapshotV2" caps.shell_snapshot_v2;
         always "windowsMxc" caps.windows_mxc;
       ]
     @ when_true "linuxRootWritePreservesDevices"
         caps.linux_root_write_preserves_devices
     @ when_true "linuxApprovedRootWritePreservesRestrictions"
         caps.linux_approved_root_write_preserves_restrictions)

type environment_info = {
  shell : shell_info;
  executor_version : string;
  provider_id : string option;
  cwd : string option;
  user_home_dir : string option;
  platform_os : string option;
  prepend_path_dirs : string list;
  temporary_directories : string list option;
  temp_dir : string option;
  capabilities : environment_capabilities;
}

let unknown_executor_version = "0.0.0"

let environment_info_to_json info =
  let opt name = function
    | Some v -> [ (name, Json.String v) ]
    | None -> []
  in
  Json.Object
    ([ ("shell", shell_info_to_json info.shell);
       ("executorVersion", Json.String info.executor_version) ]
     @ opt "providerId" info.provider_id
     @ [ ( "cwd",
           match info.cwd with
           | Some cwd -> Json.String cwd
           | None -> Json.Null ) ]
     @ opt "userHomeDir" info.user_home_dir
     @ opt "platformOs" info.platform_os
     @ (if info.prepend_path_dirs = [] then []
        else
          [
            ( "prependPathDirs",
              Json.Array
                (List.map (fun p -> Json.String p) info.prepend_path_dirs) );
          ])
     @ (match info.temporary_directories with
        | Some dirs ->
            [
              ( "temporaryDirectories",
                Json.Array (List.map (fun p -> Json.String p) dirs) );
            ]
        | None -> [])
     @ opt "tempDir" info.temp_dir
     @ [ ("capabilities", environment_capabilities_to_json info.capabilities) ])

type initialize_params = {
  client_name : string;
  resume_session_id : string option;
}

let initialize_params_to_json params =
  Json.Object
    ([ ("clientName", Json.String params.client_name) ]
     @ match params.resume_session_id with
       | Some id -> [ ("resumeSessionId", Json.String id) ]
       | None -> [ ("resumeSessionId", Json.Null) ])

type initialize_response = {
  session_id : string;
  environment_info : environment_info option;
}

let initialize_response_to_json response =
  Json.Object
    ([ ("sessionId", Json.String response.session_id) ]
     @ match response.environment_info with
       | Some info -> [ ("environmentInfo", environment_info_to_json info) ]
       | None -> [])

type environment_status_kind = Ready

let environment_status_kind_to_string = function Ready -> "ready"

type plugin_reconcile_response = {
  changed : bool;
  failed_remote_plugin_ids : string list;
}

let plugin_reconcile_response_to_json response =
  Json.Object
    [
      ("changed", Json.Bool response.changed);
      ( "failedRemotePluginIds",
        Json.Array
          (List.map (fun id -> Json.String id) response.failed_remote_plugin_ids)
      );
    ]

(* ExecParams full shape; sandbox/managed-network/proxy values
   are sandbox-line JSON passed through verbatim. *)
type exec_metadata = {
  thread_id : string option;
  tool_call_id : string option;
}

type exec_env_policy = {
  inherit_ : string;
  ignore_default_excludes : bool;
  exclude : string list;
  set : (string * string) list;
  include_only : string list;
}

type shell_snapshot_request = { scope_id : string; shell : shell_info }

type full_exec_params = {
  process_id : string;
  metadata : exec_metadata option;
  argv : string list;
  cwd : string;
  env_policy : exec_env_policy option;
  shell_snapshot : shell_snapshot_request option;
  env : (string * string) list;
  tty : bool;
  pipe_stdin : bool;
  arg0 : string option;
  sandbox : Json.t option;
  enforce_managed_network : bool;
  managed_network : Json.t option;
  network_proxy : Json.t option;
}

let exec_metadata_to_json metadata =
  Json.Object
    ((match metadata.thread_id with
      | Some id -> [ ("threadId", Json.String id) ]
      | None -> [])
     @ match metadata.tool_call_id with
       | Some id -> [ ("toolCallId", Json.String id) ]
       | None -> [])

let exec_env_policy_to_json policy =
  Json.Object
    [
      ("inherit", Json.String policy.inherit_);
      ("ignoreDefaultExcludes", Json.Bool policy.ignore_default_excludes);
      ("exclude", Json.Array (List.map (fun s -> Json.String s) policy.exclude));
      ( "set",
        Json.Object (List.map (fun (k, v) -> (k, Json.String v)) policy.set) );
      ( "includeOnly",
        Json.Array (List.map (fun s -> Json.String s) policy.include_only) );
    ]

let full_exec_params_to_json params =
  Json.Object
    ([ ("processId", Json.String params.process_id) ]
     @ (match params.metadata with
        | Some m -> [ ("metadata", exec_metadata_to_json m) ]
        | None -> [])
     @ [
         ("argv", Json.Array (List.map (fun a -> Json.String a) params.argv));
         ("cwd", Json.String params.cwd);
         ( "envPolicy",
           match params.env_policy with
           | Some policy -> exec_env_policy_to_json policy
           | None -> Json.Null );
       ]
     @ (match params.shell_snapshot with
        | Some snapshot ->
            [
              ( "shellSnapshot",
                Json.Object
                  [
                    ("scopeId", Json.String snapshot.scope_id);
                    ("shell", shell_info_to_json snapshot.shell);
                  ] );
            ]
        | None -> [])
     @ [
         ( "env",
           Json.Object
             (List.map (fun (k, v) -> (k, Json.String v)) params.env) );
         ("tty", Json.Bool params.tty);
         ("pipeStdin", Json.Bool params.pipe_stdin);
         ( "arg0",
           match params.arg0 with
           | Some arg0 -> Json.String arg0
           | None -> Json.Null );
         ( "sandbox",
           match params.sandbox with Some s -> s | None -> Json.Null );
         ("enforceManagedNetwork", Json.Bool params.enforce_managed_network);
         ( "managedNetwork",
           match params.managed_network with
           | Some m -> m
           | None -> Json.Null );
       ]
     @ match params.network_proxy with
       | Some proxy -> [ ("networkProxy", proxy) ]
       | None -> [])

type process_start_error_data =
  | Spawn_not_found
  | Spawn_permission_denied
  | Spawn_failed
  | Sandbox_unavailable
  | Sandbox_preparation

let process_start_error_data_to_json data =
  let kind =
    match data with
    | Spawn_not_found -> "spawnNotFound"
    | Spawn_permission_denied -> "spawnPermissionDenied"
    | Spawn_failed -> "spawnFailed"
    | Sandbox_unavailable -> "sandboxUnavailable"
    | Sandbox_preparation -> "sandboxPreparation"
  in
  Json.Object [ ("kind", Json.String kind) ]

let attach_process_start_error data error =
  { error with data = Some (process_start_error_data_to_json data) }

type process_sandbox_type =
  | Sandbox_none
  | Macos_seatbelt
  | Linux_seccomp
  | Windows_restricted_token
  | Windows_mxc

let process_sandbox_type_to_string = function
  | Sandbox_none -> "none"
  | Macos_seatbelt -> "macosSeatbelt"
  | Linux_seccomp -> "linuxSeccomp"
  | Windows_restricted_token -> "windowsRestrictedToken"
  | Windows_mxc -> "windowsMxc"

type exec_output_stream = Stdout | Stderr | Pty

let exec_output_stream_to_string = function
  | Stdout -> "stdout"
  | Stderr -> "stderr"
  | Pty -> "pty"

type write_status = Accepted | Unknown_process | Stdin_closed | Starting

let write_status_to_string = function
  | Accepted -> "accepted"
  | Unknown_process -> "unknownProcess"
  | Stdin_closed -> "stdinClosed"
  | Starting -> "starting"

type process_signal = Interrupt

let process_signal_to_string = function Interrupt -> "interrupt"

type fs_open_mode = Fs_read | Fs_replace

let fs_open_mode_to_string = function
  | Fs_read -> "read"
  | Fs_replace -> "replace"

type http_redirect_policy = Follow | Stop

let http_redirect_policy_to_string = function
  | Follow -> "follow"
  | Stop -> "stop"

(* Generic camelCase params/response records for the fs/http/
   capability surface: field lists transcribed per struct. *)
let fields_to_json fields = Json.Object fields

let opt_string_field name = function
  | Some v -> [ (name, Json.String v) ]
  | None -> []

let opt_bool_field name = function
  | Some v -> [ (name, Json.Bool v) ]
  | None -> []

let opt_int_field name = function
  | Some v -> [ (name, Json.Int v) ]
  | None -> []

let string_list_json values =
  Json.Array (List.map (fun v -> Json.String v) values)

type read_params = {
  process_id : string;
  after_seq : int option;
  max_bytes : int option;
  wait_ms : int option;
}

let read_params_to_json params =
  fields_to_json
    ([ ("processId", Json.String params.process_id) ]
     @ opt_int_field "afterSeq" params.after_seq
     @ opt_int_field "maxBytes" params.max_bytes
     @ opt_int_field "waitMs" params.wait_ms
     (* Option fields serialize as null upstream (no skip) *)
     |> fun fields ->
     let ensure name fields =
       if List.mem_assoc name fields then fields
       else fields @ [ (name, Json.Null) ]
     in
     fields |> ensure "afterSeq" |> ensure "maxBytes" |> ensure "waitMs")

type process_output_chunk = {
  seq : int;
  stream : exec_output_stream;
  chunk : string;
}

let process_output_chunk_to_json chunk =
  Json.Object
    [
      ("seq", Json.Int chunk.seq);
      ("stream", Json.String (exec_output_stream_to_string chunk.stream));
      ("chunk", byte_chunk_to_json chunk.chunk);
    ]

type read_response = {
  chunks : process_output_chunk list;
  next_seq : int;
  exited : bool;
  exit_code : int option;
  closed : bool;
  failure : string option;
  sandbox_denied : bool;
}

let read_response_to_json response =
  Json.Object
    [
      ("chunks", Json.Array (List.map process_output_chunk_to_json response.chunks));
      ("nextSeq", Json.Int response.next_seq);
      ("exited", Json.Bool response.exited);
      ( "exitCode",
        match response.exit_code with
        | Some code -> Json.Int code
        | None -> Json.Null );
      ("closed", Json.Bool response.closed);
      ( "failure",
        match response.failure with
        | Some failure -> Json.String failure
        | None -> Json.Null );
      ("sandboxDenied", Json.Bool response.sandbox_denied);
    ]

type http_header = {
  name : string;
  value : string;
  value_env_var : string option;
}

let http_header_to_json header =
  Json.Object
    ([ ("name", Json.String header.name); ("value", Json.String header.value) ]
     @ opt_string_field "valueEnvVar" header.value_env_var)

type http_request_params = {
  method_ : string;
  url : string;
  headers : http_header list;
  body : string option;
  timeout_ms : int option;
  redirect_policy : http_redirect_policy;
  request_id : string;
  stream_response : bool;
}

let http_request_params_to_json params =
  Json.Object
    ([
       ("method", Json.String params.method_);
       ("url", Json.String params.url);
       ("headers", Json.Array (List.map http_header_to_json params.headers));
       ( "bodyBase64",
         match params.body with
         | Some body -> byte_chunk_to_json body
         | None -> Json.Null );
     ]
     @ opt_int_field "timeoutMs" params.timeout_ms
     @ [
         ( "redirectPolicy",
           Json.String (http_redirect_policy_to_string params.redirect_policy) );
         ("requestId", Json.String params.request_id);
         ("streamResponse", Json.Bool params.stream_response);
       ])

type capability_text_file = { path : string; contents : string }

let capability_text_file_to_json file =
  Json.Object
    [ ("path", Json.String file.path); ("contents", Json.String file.contents) ]

type discovered_plugin_files = {
  manifest : capability_text_file;
  mcp_config : capability_text_file option;
  apps_config : capability_text_file option;
}

let discovered_plugin_files_to_json files =
  Json.Object
    [
      ("manifest", capability_text_file_to_json files.manifest);
      ( "mcpConfig",
        match files.mcp_config with
        | Some f -> capability_text_file_to_json f
        | None -> Json.Null );
      ( "appsConfig",
        match files.apps_config with
        | Some f -> capability_text_file_to_json f
        | None -> Json.Null );
    ]

type capability_root_discovery = {
  id : string;
  path : string;
  plugin : discovered_plugin_files option;
  skills : Json.t list;
  namespace_manifests : capability_text_file list;
  warnings : string list;
  error : string option;
}

let capability_root_discovery_to_json discovery =
  Json.Object
    [
      ("id", Json.String discovery.id);
      ("path", Json.String discovery.path);
      ( "plugin",
        match discovery.plugin with
        | Some plugin -> discovered_plugin_files_to_json plugin
        | None -> Json.Null );
      ("skills", Json.Array discovery.skills);
      ( "namespaceManifests",
        Json.Array
          (List.map capability_text_file_to_json discovery.namespace_manifests)
      );
      ("warnings", string_list_json discovery.warnings);
      ( "error",
        match discovery.error with
        | Some error -> Json.String error
        | None -> Json.Null );
    ]

(* capabilities.rs discoverV2 *)
type executor_skill = {
  name : string;
  description : string;
  short_description : string option;
  path : string;
  discovery_root : (string * string) option;
  dependencies : Json.t option;
  policy : Json.t option;
}

let executor_skill_to_json skill =
  Json.Object
    ([
       ("name", Json.String skill.name);
       ("description", Json.String skill.description);
       ( "shortDescription",
         match skill.short_description with
         | Some d -> Json.String d
         | None -> Json.Null );
       ("path", Json.String skill.path);
     ]
     @ (match skill.discovery_root with
        | Some (id, path) ->
            [
              ( "discoveryRoot",
                Json.Object
                  [ ("id", Json.String id); ("path", Json.String path) ] );
            ]
        | None -> [])
     @ [
         ( "dependencies",
           match skill.dependencies with Some d -> d | None -> Json.Null );
         ("policy", match skill.policy with Some p -> p | None -> Json.Null);
       ])

(* network_policy.rs *)
type exec_server_network_protocol =
  | Http
  | Https_connect
  | Socks5_tcp
  | Socks5_udp

let exec_server_network_protocol_to_string = function
  | Http -> "http"
  | Https_connect -> "https_connect"
  | Socks5_tcp -> "socks5_tcp"
  | Socks5_udp -> "socks5_udp"

type exec_server_network_policy_decision =
  | Allow
  | Deny of { reason : string }
  | Ask of { reason : string }

let network_policy_decision_to_json = function
  | Allow -> Json.Object [ ("type", Json.String "allow") ]
  | Deny { reason } ->
      Json.Object
        [ ("type", Json.String "deny"); ("reason", Json.String reason) ]
  | Ask { reason } ->
      Json.Object
        [ ("type", Json.String "ask"); ("reason", Json.String reason) ]

(* environment_config.rs *)
type environment_config_layer = {
  source : string;
  base_dir : string;
  toml : string;
}

let environment_config_layer_to_json layer =
  Json.Object
    [
      ("source", Json.String layer.source);
      ("baseDir", Json.String layer.base_dir);
      ("toml", Json.String layer.toml);
    ]

type environment_config_layer_stack = {
  layers : environment_config_layer list;
  cloud_insertion_index : int;
}

let environment_config_layer_stack_to_json stack =
  Json.Object
    [
      ( "layers",
        Json.Array (List.map environment_config_layer_to_json stack.layers) );
      ("cloudInsertionIndex", Json.Int stack.cloud_insertion_index);
    ]
