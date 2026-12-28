(* Shallow-surface deepening (2026-12-24): semantic 1:1 bodies
   for the 87 pub-fn occurrences (76 distinct names) an
   any-indent census over the 18 owning crates (upstream
   52baeae) found absent from occx/lib/tools text, grouped by
   upstream owner.  Pure surfaces direct; root-owned async/host
   surfaces take the host effect as a parameter and keep the
   upstream decision sequence, wording and state transitions. *)

module Json = Codex_json

let saturating_add a b =
  if a > max_int - b then max_int else a + b

let trim_ascii s =
  let is_space c =
    c = ' ' || c = '\t' || c = '\n' || c = '\r' || c = '\011'
    || c = '\012'
  in
  let n = String.length s in
  let rec first i = if i < n && is_space s.[i] then first (i + 1) else i in
  let rec last i =
    if i > 0 && is_space s.[i - 1] then last (i - 1) else i
  in
  let a = first 0 and b = last n in
  if b <= a then "" else String.sub s a (b - a)


(* core/src/tools/context.rs:384 FunctionCallOutput::from_content *)
module Core_tool_output = struct
  type 'item t = {
    body : 'item list;
    success : bool option;
    post_tool_use_response : Json.t option;
  }

  let from_content content success =
    { body = content; success; post_tool_use_response = None }
end

(* core/src/tools/executed_tool_calls.rs:200,651 *)
module Executed_tool_calls = struct
  type 'body retained = {
    owner : string;
    current : bool;
    by_id : (string * 'body) list;
  }

  (* [calls_of_item] is ResponseItem::executed_tool_call_metadata
     + executed_tool_calls; [tool_result_id] is the per-call id. *)
  let for_input retained ~selected_owner ~calls_of_item ~tool_result_id
      input =
    if retained.owner <> selected_owner || not retained.current then []
    else if retained.by_id = [] then []
    else
      List.concat
        (List.mapi
           (fun index item ->
             match calls_of_item item with
             | None -> []
             | Some calls ->
                 List.filter_map
                   (fun (row, call) ->
                     match tool_result_id call with
                     | None -> None
                     | Some id -> (
                         match List.assoc_opt id retained.by_id with
                         | None -> None
                         | Some body -> Some (index, row, body)))
                   (List.mapi (fun row call -> (row, call)) calls))
           input)

  let is_enabled enabled =
    enabled "ExecutedToolCallMetadata"
    || enabled "ConnectorToolResultPassthrough"
end

(* core/src/tools/metadata_metrics.rs:14 *)
module Metadata_metrics = struct
  let metadata_bytes ~bytes_of items =
    List.fold_left
      (fun bytes item -> saturating_add bytes (bytes_of item))
      0 items
end

(* core/src/tools/network_approval.rs:164,168 *)
module Network_approval = struct
  type 'proxy execution_proxy_holder = { proxy : 'proxy }

  type ('registration, 'token, 'proxy) active = {
    registration : 'registration;
    cancellation_token : 'token;
    execution_proxy : 'proxy execution_proxy_holder;
  }

  type ('registration, 'token, 'proxy) deferred = {
    deferred_registration : 'registration ref;
    deferred_cancellation_token : 'token;
    deferred_execution_proxy : 'proxy execution_proxy_holder option;
  }

  let execution_proxy active = active.execution_proxy.proxy

  let into_deferred active =
    {
      deferred_registration = ref active.registration;
      deferred_cancellation_token = active.cancellation_token;
      deferred_execution_proxy = Some active.execution_proxy;
    }
end

(* core/src/tools/parallel.rs:506 *)
module Parallel_tool_calls = struct
  type 'batch timing = { batch : 'batch }
  type 'batch t = { timing : 'batch timing option }

  let batch_timing t =
    Option.map (fun timing -> timing.batch) t.timing
end

(* core/src/tools/sandboxing.rs:52,501 *)
module Sandboxing = struct
  type ('key, 'value) approval_store = {
    map : ('key * 'value) list;
  }

  let is_empty store = store.map = []

  type ('command, 'permissions, 'roots, 'selection, 'network,
        'cwd, 'executables, 'level)
       transform_request = {
    command : 'command;
    permissions : 'permissions;
    workspace_roots : 'roots option;
    selection : 'selection;
    network : 'network;
    sandbox_policy_cwd : 'cwd;
    executables : 'executables;
    use_legacy_landlock : bool;
    windows_sandbox_level : 'level;
  }

  type ('manager, 'permissions, 'roots, 'selection, 'cwd,
        'sandbox_exe, 'level, 'override_)
       sandbox = {
    manager : 'manager;
    permissions : 'permissions;
    workspace_roots : 'roots;
    local_selection : 'selection;
    enforce_managed_network : bool;
    sandbox_cwd : 'cwd;
    sandbox_exe : 'sandbox_exe option;
    use_legacy_landlock : bool;
    windows_sandbox_level : 'level;
    sandbox_override : 'override_;
  }

  (* ExecRequest::prepare_local_sandbox is the root-owned host
     effect; the transform request assembly is upstream-exact:
     workspace_roots is always Some, the launcher executable is
     the optional sandbox exe path, and SandboxNetwork::new
     receives (enforce_managed_network, network, environment_id). *)
  let env_for sandbox ~prepare_local_sandbox ~sandbox_network_new
      ~launcher command options network environment_id =
    prepare_local_sandbox sandbox.manager
      {
        command;
        permissions = sandbox.permissions;
        workspace_roots = Some sandbox.workspace_roots;
        selection = sandbox.local_selection;
        network =
          sandbox_network_new sandbox.enforce_managed_network network
            environment_id;
        sandbox_policy_cwd = sandbox.sandbox_cwd;
        executables = launcher sandbox.sandbox_exe;
        use_legacy_landlock = sandbox.use_legacy_landlock;
        windows_sandbox_level = sandbox.windows_sandbox_level;
      }
      options sandbox.sandbox_override
end

(* core/src/tools/spec_plan_tests.rs:416 (test helper surface) *)
module Spec_plan_test_helper = struct
  type ('runtime, 'exposure) registered_tool = {
    runtime : 'runtime;
    exposure : 'exposure;
    native_review : string option;
    is_trusted : bool;
    model_spec : Json.t option;
  }

  let mcp_runtime ~mcp_tool ~new_handler server namespace name exposure =
    let handler =
      match new_handler (mcp_tool server namespace name) with
      | Ok handler -> handler
      | Error _ -> failwith "MCP tool spec should build"
    in
    {
      runtime = handler;
      exposure;
      native_review = None;
      is_trusted = false;
      model_spec = None;
    }
end

(* core/src/tools/code_mode/mod.rs:116,120,184 *)
module Code_mode_service = struct
  type t = {
    executed : bool ref;
    availability : (unit, string) result;
  }

  let has_executed t = !(t.executed)
  let is_available t = Result.is_ok t.availability

  (* join_all over active cells: a terminate error only warns;
     success finishes the cell dispatch.  No session: no-op. *)
  let interrupt_active_cells ~session ~active_cell_ids ~terminate
      ~finish_cell_dispatch ~warn =
    match session with
    | None -> ()
    | Some session ->
        List.iter
          (fun cell_id ->
            match terminate session cell_id with
            | Error error ->
                warn
                  (Printf.sprintf
                     "failed to terminate interrupted code-mode cell \
                      cell_id=%s error=%s"
                     cell_id error)
            | Ok () -> finish_cell_dispatch cell_id)
          (active_cell_ids ())
end

(* core/src/tools/handlers/unified_exec/exec_command.rs:138 *)
module Exec_command_handler = struct
  type lifetime = One_shot | Persistent
  type 'options t = { options : 'options; lifetime : lifetime }

  let one_shot options = { options; lifetime = One_shot }
end

(* core/src/unified_exec/oneshot.rs:49 *)
module Unified_exec_oneshot = struct
  type 'output completion = {
    result : ('output, string) result;
    outcome : string;
  }

  type ('output, 'process) host_run =
    | Completed of {
        result : ('output, string) result;
        timed_out : bool;
      }
    | Cancelled of { process : 'process option }
    | Spawn_failed of string

  (* [run] is the spawned task: exec_command_inner under
     ExecMode::OneShot, raced against the child cancellation
     token.  On cancellation an unexited process is
     terminate_confirmed'd (failure -> fail_and_terminate),
     its token cancelled, and the execution awaited before
     returning "command cancelled".  A timed-out completion
     clears process_id; outcome is timed_out/exited/failed,
     or cancelled/failed on the cancel/spawn paths. *)
  let exec_command_to_completion ~timeout_overflows ~run ~has_exited
      ~terminate_confirmed ~fail_and_terminate ~cancel_process_token
      ~await_execution ~clear_process_id =
    if timeout_overflows then
      {
        result = Error "timeout_ms is too large";
        outcome = "failed";
      }
    else
      match run () with
      | Spawn_failed error -> { result = Error error; outcome = "failed" }
      | Cancelled { process } ->
          (match process with
           | Some process ->
               if not (has_exited process) then (
                 match terminate_confirmed process with
                 | Error err -> fail_and_terminate process err
                 | Ok () -> ());
               cancel_process_token process;
               await_execution ()
           | None -> ());
          { result = Error "command cancelled"; outcome = "cancelled" }
      | Completed { result; timed_out } ->
          let outcome =
            if timed_out then "timed_out"
            else if Result.is_ok result then "exited"
            else "failed"
          in
          let result =
            Result.map
              (fun output ->
                if timed_out then clear_process_id output else output)
              result
          in
          { result; outcome }
end

(* core/src/unified_exec/process.rs:187,199 *)
module Unified_exec_process = struct
  type 'chunk broadcast = {
    subscribers : 'chunk list ref list ref;
  }

  type 'chunk t = {
    output_tx : 'chunk broadcast;
    interaction_lock : Mutex.t;
  }

  (* broadcast::Receiver: only chunks sent after subscribing. *)
  let output_receiver t =
    let queue = ref [] in
    t.output_tx.subscribers := !(t.output_tx.subscribers) @ [ queue ];
    queue

  let broadcast_send t chunk =
    List.iter (fun queue -> queue := !queue @ [ chunk ])
      !(t.output_tx.subscribers)

  let interaction_lock t = t.interaction_lock
end


(* tools/src/indirect_namespace_prefixes.rs:99 *)
module Indirect_namespace_prefixes = struct
  type t = { prefixes : string list; builtin_headers : string list }

  let is_empty t = t.prefixes = [] && t.builtin_headers = []
end

(* tools/src/output_schema.rs:27,39 + mcp_tool.rs:76 *)
module Tool_output_schema = struct
  type storage =
    | Json_storage of Json.t
    | Mcp_call_tool_result of (string * Json.t) list option

  type t = storage

  let mcp_call_tool_result_output_schema structured_content_schema =
    Json.Object
      [
        ("type", Json.String "object");
        ( "properties",
          Json.Object
            [
              ( "content",
                Json.Object
                  [
                    ("type", Json.String "array");
                    ( "items",
                      Json.Object [ ("type", Json.String "object") ] );
                  ] );
              ("structuredContent", structured_content_schema);
              ( "isError",
                Json.Object [ ("type", Json.String "boolean") ] );
              ("_meta", Json.Object [ ("type", Json.String "object") ]);
            ] );
        ("required", Json.Array [ Json.String "content" ]);
        ("additionalProperties", Json.Bool false);
      ]

  let to_value = function
    | Json_storage schema -> schema
    | Mcp_call_tool_result structured_content ->
        mcp_call_tool_result_output_schema
          (Json.Object (Option.value structured_content ~default:[]))

  let into_value = function
    | Json_storage schema -> schema
    | Mcp_call_tool_result structured_content ->
        mcp_call_tool_result_output_schema
          (Json.Object (Option.value structured_content ~default:[]))
end

(* tools/src/tool_config.rs:25,33 *)
module Tool_environment_mode = struct
  type t = None_mode | Single | Multiple

  let from_count = function 0 -> None_mode | 1 -> Single | _ -> Multiple
  let has_environment = function None_mode -> false | Single | Multiple -> true
end

(* tools/src/tool_definition.rs:21 *)
module Tool_definition = struct
  type 'schema t = {
    name : string;
    description : string;
    input_schema : 'schema;
    output_schema : Tool_output_schema.t option;
    defer_loading : bool;
  }

  let into_deferred t =
    { t with output_schema = None; defer_loading = true }
end

(* tools/src/tool_executor.rs:83,88,93 *)
module Tool_exposure = struct
  type t =
    | Direct
    | Deferred
    | Deferred_model_only
    | Direct_model_only
    | Code_mode_only
    | Hidden

  let is_direct = function
    | Direct | Direct_model_only -> true
    | Deferred | Deferred_model_only | Code_mode_only | Hidden -> false

  let is_deferred = function
    | Deferred | Deferred_model_only -> true
    | Direct | Direct_model_only | Code_mode_only | Hidden -> false

  let is_available_in_code_mode = function
    | Direct | Deferred | Code_mode_only -> true
    | Direct_model_only | Deferred_model_only | Hidden -> false
end

(* tools/src/tool_output.rs:200,208 *)
module Json_tool_output = struct
  type t = {
    value : Json.t;
    success : bool option;
    contains_external_context : bool;
  }

  let with_success value success =
    { value; success; contains_external_context = false }

  let with_external_context t = { t with contains_external_context = true }
end

(* tools/src/tool_search.rs:42 (normalize_search_spec:98) *)
module Tool_search_entry = struct
  type 'spec t = { search_text : string; spec : 'spec }

  let to_loadable_spec ~normalize_search_spec t =
    match normalize_search_spec t.spec with
    | Some output -> output
    | None -> failwith "search entries contain only loadable tools"
end

(* tools/src/json_schema/types.rs:151 *)
module Json_schema = struct
  type primitive =
    | String_type
    | Number_type
    | Boolean_type
    | Integer_type
    | Object_type
    | Array_type
    | Null_type

  type schema_type = Single of primitive | Multiple of primitive list

  type t = {
    mcp_input_schema_max_bytes : int option;
    code_mode_hints : string list;
    schema_ref : string option;
    schema_type : schema_type option;
    description : string option;
    encrypted : bool option;
    enum_values : Json.t list option;
    items : t option;
    min_items : int option;
    properties : (string * t) list option;
    required : string list option;
    additional_properties : Json.t option;
    any_of : t list option;
    one_of : t list option;
    all_of : t list option;
    defs : (string * t) list option;
    definitions : (string * t) list option;
  }

  let default =
    {
      mcp_input_schema_max_bytes = None;
      code_mode_hints = [];
      schema_ref = None;
      schema_type = None;
      description = None;
      encrypted = None;
      enum_values = None;
      items = None;
      min_items = None;
      properties = None;
      required = None;
      additional_properties = None;
      any_of = None;
      one_of = None;
      all_of = None;
      defs = None;
      definitions = None;
    }

  let string_enum values description =
    {
      default with
      schema_type = Some (Single String_type);
      description;
      enum_values = Some values;
    }
end


let default_mcp_server_environment_id = "local"
let codex_apps_mcp_server_name = "codex_apps"

(* codex-mcp/src/server_key.rs:32 (+ unscoped/name accessors) *)
module Mcp_server_key = struct
  type t = { name : string; scoped_environment_id : string option }

  let unscoped name = { name; scoped_environment_id = None }

  let in_environment environment name =
    { name; scoped_environment_id = Some environment }

  let name t = t.name
  let scoped_environment_id t = t.scoped_environment_id
end

(* codex-mcp/src/catalog.rs:84,112,178..305,449,457,792,824 *)
module Mcp_catalog = struct
  type plugin_attribution = {
    plugin_id : string;
    display_name : string;
    agent_plugin : bool;
    host_root : string option;
  }

  let attribution_is_agent_plugin attribution = attribution.agent_plugin

  type server_source =
    | Plugin of plugin_attribution
    | Selected_plugin of plugin_attribution
    | Config
    | Compatibility of { id : string }
    | Extension of { id : string; host_owned_apps : bool }

  let source_is_agent_plugin = function
    | Plugin attribution | Selected_plugin attribution ->
        attribution_is_agent_plugin attribution
    | Config | Compatibility _ | Extension _ -> false

  (* RegistrationPrecedence: Plugin(Reverse n) < SelectedPlugin
     (Reverse n) < Config < Compatibility < Extension(n). *)
  type precedence =
    | Plugin_precedence of int
    | Selected_plugin_precedence of int
    | Config_precedence
    | Compatibility_precedence
    | Extension_precedence of int

  type credential_policy = Host_fallback_allowed | Executor_only

  type server_config = {
    environment_id : string;
    transport_is_streamable_http : bool;
    enabled_tools : string list option;
    disabled_tools : string list option;
  }

  let config_is_local_environment config =
    config.environment_id = default_mcp_server_environment_id

  type registration = {
    key : Mcp_server_key.t;
    source : server_source;
    config : server_config;
    credential_policy : credential_policy;
    protocol_mode : string option;
    precedence : precedence;
    request_auth_provider : string option;
    request_hook : string option;
  }

  (* McpServerRegistration::new key scoping: plugin and
     executor-only config registrations are environment-scoped;
     config/compatibility/extension are unscoped. *)
  let new_registration name source config precedence credential_policy =
    let key =
      match source with
      | Plugin _ | Selected_plugin _ ->
          Mcp_server_key.in_environment config.environment_id name
      | Config when credential_policy = Executor_only ->
          Mcp_server_key.in_environment config.environment_id name
      | Config | Compatibility _ | Extension _ ->
          Mcp_server_key.unscoped name
    in
    {
      key;
      source;
      config;
      credential_policy;
      protocol_mode = None;
      precedence;
      request_auth_provider = None;
      request_hook = None;
    }

  let from_config name config =
    new_registration name Config config Config_precedence
      Host_fallback_allowed

  let from_executor_config name config =
    new_registration name Config config Config_precedence Executor_only

  let from_plugin name attribution plugin_order config =
    new_registration name (Plugin attribution) config
      (Plugin_precedence plugin_order) Host_fallback_allowed

  let from_selected_plugin name attribution selection_order
      source_environment_id config =
    let credential_policy =
      if
        source_environment_id <> default_mcp_server_environment_id
        && config.transport_is_streamable_http
      then Executor_only
      else Host_fallback_allowed
    in
    new_registration name (Selected_plugin attribution) config
      (Selected_plugin_precedence selection_order) credential_policy

  let from_compatibility name id config =
    new_registration name (Compatibility { id }) config
      Compatibility_precedence Host_fallback_allowed

  let from_extension name id contribution_order config =
    new_registration name
      (Extension { id; host_owned_apps = false })
      config
      (Extension_precedence contribution_order)
      Host_fallback_allowed

  let from_hosted_apps id contribution_order config =
    let host_owned_apps = config_is_local_environment config in
    new_registration codex_apps_mcp_server_name
      (Extension { id; host_owned_apps })
      config
      (Extension_precedence contribution_order)
      Host_fallback_allowed

  type catalog_action =
    | Register of registration
    | Remove of {
        name : string;
        source : server_source;
        precedence : precedence;
      }

  let action_key = function
    | Register registration -> registration.key
    | Remove { name; _ } -> Mcp_server_key.unscoped name

  let action_name = function
    | Register registration -> Mcp_server_key.name registration.key
    | Remove { name; _ } -> name

  type builder = { actions : catalog_action list ref }

  let remove_compatibility builder name id =
    builder.actions :=
      !(builder.actions)
      @ [
          Remove
            {
              name;
              source = Compatibility { id };
              precedence = Compatibility_precedence;
            };
        ]

  let remove_extension builder name id contribution_order =
    builder.actions :=
      !(builder.actions)
      @ [
          Remove
            {
              name;
              source = Extension { id; host_owned_apps = false };
              precedence = Extension_precedence contribution_order;
            };
        ]

  (* Resolved catalog: servers keyed by McpServerKey, plus the
     action list resolve_server_name falls back through. *)
  type 'server resolved = {
    servers : (Mcp_server_key.t * 'server) list;
    actions : catalog_action list;
  }

  let resolve_server_name resolved name =
    match
      List.find_opt
        (fun (key, _) -> key = Mcp_server_key.unscoped name)
        resolved.servers
    with
    | Some (key, _) -> Some key
    | None ->
        List.find_map
          (fun action ->
            if action_name action <> name then None
            else
              match
                List.find_opt
                  (fun (key, _) -> key = action_key action)
                  resolved.servers
              with
              | Some (key, _) -> Some key
              | None -> None)
          resolved.actions

  let legacy_server_name resolved key =
    match resolve_server_name resolved (Mcp_server_key.name key) with
    | Some resolved_key ->
        if resolved_key = key then
          Some (Mcp_server_key.name resolved_key)
        else None
    | None ->
        if Mcp_server_key.scoped_environment_id key = None then
          Some (Mcp_server_key.name key)
        else None
end

(* codex-mcp/src/connection_manager.rs:431 *)
module Mcp_connection_manager = struct
  let resolve_server_name ~catalog ~servers name =
    match catalog with
    | Some catalog -> (
        match Mcp_catalog.resolve_server_name catalog name with
        | Some _ as resolved -> resolved
        | None ->
            List.find_map
              (fun (key, _) ->
                if key = Mcp_server_key.unscoped name then Some key
                else None)
              servers)
    | None ->
        List.find_map
          (fun (key, _) ->
            if key = Mcp_server_key.unscoped name then Some key
            else None)
          servers
end

(* codex-mcp/src/elicitation.rs:134 *)
module Elicitation_registration = struct
  type 'policy t = { register : 'policy -> Obj.t }

  let with_policy register =
    { register = (fun policy -> Obj.repr (register policy)) }
end

(* codex-mcp/src/ema_auth.rs:133 *)
module Ema_auth = struct
  (* authority.check, then account_login_is_current (context:
     "enterprise MCP account credential validation failed");
     a stale account revokes the authority and fails with
     ReauthenticationRequired; authority is re-checked after. *)
  let check_account ~authority_check ~account_login_is_current ~revoke =
    match authority_check () with
    | Error _ as error -> error
    | Ok () -> (
        match account_login_is_current () with
        | Error error ->
            Error
              ("enterprise MCP account credential validation failed: "
              ^ error)
        | Ok false ->
            revoke ();
            Error "ReauthenticationRequired"
        | Ok true -> authority_check ())
end

(* codex-mcp/src/resource_client.rs:261 *)
module Mcp_resource_client = struct
  let server_cache_key ~resource_cache_key server =
    resource_cache_key server
end

(* codex-mcp/src/resource_origin.rs:52 (MAX_ORIGINS=64,
   MAX_ORIGIN_BYTES=1024, origin_bytes:247) *)
module Resource_origins = struct
  let max_origins = 64
  let max_origin_bytes = 1024

  type origin = {
    call_id : string;
    turn_id : string option;
    tool : string;
    connector_id : string;
    link_id : string option;
    uri : string;
  }

  type checkpoint = {
    origins : origin list;
    turns : string list;
    current_turn_id : string option;
  }

  type t = {
    mutable widgets : origin list;
    mutable links : origin list;
    mutable turns : string list;
    mutable current_turn_id : string option;
  }

  let default () =
    { widgets = []; links = []; turns = []; current_turn_id = None }

  let origin_bytes origin =
    String.length origin.call_id
    + Option.value ~default:0 (Option.map String.length origin.turn_id)
    + String.length origin.tool
    + String.length origin.connector_id
    + Option.value ~default:0 (Option.map String.length origin.link_id)
    + String.length origin.uri

  let restore_checkpoint t checkpoint =
    if
      List.length checkpoint.origins > max_origins
      || List.exists
           (fun origin ->
             origin_bytes origin > max_origin_bytes
             || trim_ascii origin.connector_id = "")
           checkpoint.origins
      || List.length checkpoint.turns > max_origins
      || List.exists
           (fun turn_id -> String.length turn_id > max_origin_bytes)
           checkpoint.turns
      || Option.value ~default:false
           (Option.map
              (fun turn_id -> String.length turn_id > max_origin_bytes)
              checkpoint.current_turn_id)
    then (
      let fresh = default () in
      t.widgets <- fresh.widgets;
      t.links <- fresh.links;
      t.turns <- fresh.turns;
      t.current_turn_id <- fresh.current_turn_id)
    else (
      t.widgets <- checkpoint.origins;
      t.links <- [];
      t.turns <- checkpoint.turns;
      t.current_turn_id <- checkpoint.current_turn_id)
end

(* codex-mcp/src/runtime.rs:632 *)
module Mcp_runtime = struct
  let current_binding ~current_binding_with_requirements =
    current_binding_with_requirements None [] [] []
end

(* codex-mcp/src/server.rs:162,456 *)
module Mcp_server = struct
  type 'credentials t = {
    agent_plugin : bool;
    oauth_credentials :
      ('credentials, string) result option;
  }

  let is_agent_plugin t = t.agent_plugin

  let oauth_credentials t =
    Option.map
      (fun credentials ->
        Result.map (fun snapshot -> snapshot) credentials)
      t.oauth_credentials
end

(* codex-mcp/src/tool_catalog_cache.rs:149,234 *)
module Tool_catalog_cache = struct
  type snapshot = {
    tools : string list;
    tool_list_revision_current : int option;
    published_elapsed_seconds : float;
  }

  type state = {
    snapshot : snapshot option;
    disabled_by_server : bool;
    last_catalog_generation : int;
    last_modern_discovery_generation : int;
  }

  type context = {
    before_stdio_discovery : bool;
    track_tool_list_changes : bool;
    state : state;
    next_fetch_generation : int ref;
    ttl_seconds : float;
  }

  let accepts_snapshot context state snapshot =
    if
      context.before_stdio_discovery
      && state.last_modern_discovery_generation
         > state.last_catalog_generation
    then false
    else
      match snapshot.tool_list_revision_current with
      | None -> not context.track_tool_list_changes
      | Some current -> current = 0

  let current_revision_if context accepts_tools =
    match context.state.snapshot with
    | None -> None
    | Some snapshot ->
        if
          (not context.state.disabled_by_server)
          && accepts_snapshot context context.state snapshot
          && snapshot.tools <> []
          && snapshot.published_elapsed_seconds <= context.ttl_seconds
          && accepts_tools snapshot.tools
        then Some context.state.last_catalog_generation
        else None

  let has_tools context =
    Option.is_some (current_revision_if context (fun _ -> true))

  type fetch_ticket = {
    tool_list_revision : int option;
    generation : int;
  }

  let begin_fetch context =
    let previous = !(context.next_fetch_generation) in
    context.next_fetch_generation := previous + 1;
    { tool_list_revision = None; generation = previous + 1 }
end

(* codex-mcp/src/tools.rs:132 *)
module Mcp_tool_filter = struct
  type t = {
    enabled : string list option;
    disabled : string list;
  }

  let dedup tools = List.sort_uniq String.compare tools

  let from_config (config : Mcp_catalog.server_config) =
    {
      enabled = Option.map dedup config.enabled_tools;
      disabled =
        dedup (Option.value config.disabled_tools ~default:[]);
    }
end


(* rmcp-client/src/ema_http_client.rs:70 *)
module Ema_http_client = struct
  type 'policy t = { policy : 'policy option }

  let with_policy _t policy = { policy }
end

(* rmcp-client/src/http_client_adapter.rs:213 *)
module Http_client_adapter = struct
  type 'cleanup t = { handshake_cleanup : 'cleanup option }

  let recovery_cleanup t = t.handshake_cleanup
end

(* rmcp-client/src/perform_oauth_login.rs:520 *)
module Oauth_login = struct
  type 'completion t = {
    authorization_url : string;
    completion : 'completion;
  }

  let into_parts t = (t.authorization_url, t.completion)
end

(* rmcp-client/src/request_hook.rs:137 (+211,241,255 helpers;
   X_CODEX_TURN_METADATA_HEADER, READ_ONLY_TOOLS_META_KEY) *)
module Mcp_request_edits = struct
  let x_codex_turn_metadata_header = "x-codex-turn-metadata"
  let read_only_tools_meta_key = "openai/readOnly"

  type metadata_edit =
    | Set of { path : string list; value : Json.t }
    | Remove of { path : string list }

  let edit_path = function Set { path; _ } -> path | Remove { path } -> path

  type t = { meta : metadata_edit list }

  let set_field fields key value =
    if List.mem_assoc key fields then
      List.map
        (fun (k, v) -> if k = key then (k, value) else (k, v))
        fields
    else fields @ [ (key, value) ]

  let validate_metadata_edit path original_turn_metadata =
    if List.length path > 128 || List.exists (fun k -> k = "") path then
      Error "Invalid MCP metadata path"
    else
      match path with
      | [] -> Error "Empty MCP metadata path"
      | key :: rest ->
          if key <> x_codex_turn_metadata_header then
            match String.index_opt key '/' with
            | None ->
                Error "MCP request hook changed protocol metadata"
            | Some slash ->
                let namespace = String.sub key 0 slash in
                let name =
                  String.sub key (slash + 1)
                    (String.length key - slash - 1)
                in
                if
                  namespace = "" || name = ""
                  || List.mem namespace
                       [
                         "codex";
                         "openai";
                         "ui";
                         "mcp";
                         "io.modelcontextprotocol";
                       ]
                then Error "MCP request hook changed protected metadata"
                else Ok ()
          else
            match rest with
            | [] -> Error "Cannot replace or remove the whole MCP turn"
            | field :: _ ->
                if
                  List.mem field
                    [ "mcp_request_meta"; "plugins"; "context_sources" ]
                  || Option.value ~default:true
                       (Option.map
                          (fun turn -> Json.member field turn = None)
                          original_turn_metadata)
                then Ok ()
                else Error "MCP request hook changed a Core turn field"

  let rec apply_at fields parents edit =
    match parents with
    | [] -> (
        match edit with
        | Set { path; value } ->
            let leaf = List.hd (List.rev path) in
            Ok (set_field fields leaf value)
        | Remove { path } ->
            let leaf = List.hd (List.rev path) in
            if List.mem_assoc leaf fields then
              Ok (List.remove_assoc leaf fields)
            else Error "Missing MCP metadata target")
    | key :: rest -> (
        match List.assoc_opt key fields with
        | None -> (
            match edit with
            | Set _ ->
                Result.map
                  (fun child ->
                    set_field fields key (Json.Object child))
                  (apply_at [] rest edit)
            | Remove _ -> Error "Missing MCP metadata parent")
        | Some (Json.Object child) ->
            Result.map
              (fun child -> set_field fields key (Json.Object child))
              (apply_at child rest edit)
        | Some _ -> Error "MCP metadata parent must be an object")

  let apply_metadata_edit fields edit =
    match List.rev (edit_path edit) with
    | [] -> Error "Empty MCP metadata path"
    | _ :: rev_parents -> apply_at fields (List.rev rev_parents) edit

  let read_only_marker = function
    | None -> Ok None
    | Some (Json.Object fields) ->
        Ok (List.assoc_opt read_only_tools_meta_key fields)
    | Some (Json.String encoded) -> (
        match Json.of_string encoded with
        | Ok (Json.Object fields) ->
            Ok (List.assoc_opt read_only_tools_meta_key fields)
        | Ok _ -> Error "Invalid MCP request metadata"
        | Error message -> Error message)
    | Some _ -> Error "Invalid MCP request metadata"

  let apply_meta t meta =
    if t.meta = [] then Ok meta
    else
      let original_fields = Option.value meta ~default:[] in
      let original_turn_metadata =
        List.assoc_opt x_codex_turn_metadata_header original_fields
      in
      let rec loop fields decoded = function
        | [] -> Ok (fields, decoded)
        | edit :: rest -> (
            let path = edit_path edit in
            let decoded_step =
              match (path, decoded, original_turn_metadata) with
              | key :: _, None, Some (Json.String text)
                when key = x_codex_turn_metadata_header -> (
                  match Json.of_string text with
                  | Ok turn ->
                      Ok
                        ( set_field fields
                            x_codex_turn_metadata_header turn,
                          Some turn )
                  | Error message -> Error message)
              | _ -> Ok (fields, decoded)
            in
            match decoded_step with
            | Error _ as error -> error
            | Ok (fields, decoded) -> (
                let original_for_validation =
                  match decoded with
                  | Some _ as decoded -> decoded
                  | None -> original_turn_metadata
                in
                match validate_metadata_edit path original_for_validation with
                | Error _ as error -> error
                | Ok () -> (
                    match apply_metadata_edit fields edit with
                    | Error _ as error -> error
                    | Ok fields -> loop fields decoded rest)))
      in
      match loop original_fields None t.meta with
      | Error _ as error -> error
      | Ok (next, decoded) ->
          let before_source =
            match decoded with
            | Some _ as decoded -> decoded
            | None -> original_turn_metadata
          in
          let before =
            Option.bind before_source (Json.member "mcp_request_meta")
          in
          let after =
            Option.bind
              (List.assoc_opt x_codex_turn_metadata_header next)
              (Json.member "mcp_request_meta")
          in
          if before = after then Ok (Some next)
          else
            match (read_only_marker before, read_only_marker after) with
            | Error _ as error, _ -> error
            | _, (Error _ as error) -> error
            | Ok original, Ok edited ->
                if original = None || original = edited then
                  Ok (Some next)
                else
                  Error
                    "MCP request hook changed a protected read-only \
                     marker"
end

(* rmcp-client/src/user_verification.rs:38,88 *)
module User_verification = struct
  type reason =
    | User_cancelled
    | User_declined
    | Credential_missing
    | Biometrics_unavailable
    | Provider_unavailable
    | Authentication_failed
    | Timeout
    | Provider_error
    | Service_error
    | Invalid_params
    | Invalid_proof
    | Invalid_response
    | Response_error
    | Response_channel_closed
    | Interrupted
    | Approval_unavailable

  let reason_to_string = function
    | User_cancelled -> "userCancelled"
    | User_declined -> "userDeclined"
    | Credential_missing -> "credentialMissing"
    | Biometrics_unavailable -> "biometricsUnavailable"
    | Provider_unavailable -> "providerUnavailable"
    | Authentication_failed -> "authenticationFailed"
    | Timeout -> "timeout"
    | Provider_error -> "providerError"
    | Service_error -> "serviceError"
    | Invalid_params -> "invalidParams"
    | Invalid_proof -> "invalidProof"
    | Invalid_response -> "invalidResponse"
    | Response_error -> "responseError"
    | Response_channel_closed -> "responseChannelClosed"
    | Interrupted -> "interrupted"
    | Approval_unavailable -> "approvalUnavailable"

  let reason_of_string = function
    | "userCancelled" -> Some User_cancelled
    | "userDeclined" -> Some User_declined
    | "credentialMissing" -> Some Credential_missing
    | "biometricsUnavailable" -> Some Biometrics_unavailable
    | "providerUnavailable" -> Some Provider_unavailable
    | "authenticationFailed" -> Some Authentication_failed
    | "timeout" -> Some Timeout
    | "providerError" -> Some Provider_error
    | "serviceError" -> Some Service_error
    | "invalidParams" -> Some Invalid_params
    | "invalidProof" -> Some Invalid_proof
    | "invalidResponse" -> Some Invalid_response
    | "responseError" -> Some Response_error
    | "responseChannelClosed" -> Some Response_channel_closed
    | "interrupted" -> Some Interrupted
    | "approvalUnavailable" -> Some Approval_unavailable
    | _ -> None

  let from_meta meta =
    Option.bind meta (fun meta ->
        Option.bind
          (Json.member "openai/userVerificationReason" meta)
          (function
            | Json.String text -> reason_of_string text | _ -> None))

  let into_meta reason =
    Json.Object
      [
        ( "openai/userVerificationReason",
          Json.String (reason_to_string reason) );
      ]

  (* URL_SAFE_NO_PAD base64: nonempty, encoded length bounded by
     ceil(max/3)*4, decodes to 1..=max bytes. *)
  let valid_bytes encoded max_decoded_bytes =
    let alphabet =
      "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789-_"
    in
    let value_of c =
      let rec find i =
        if i >= String.length alphabet then None
        else if alphabet.[i] = c then Some i
        else find (i + 1)
      in
      find 0
    in
    let n = String.length encoded in
    if n = 0 || n > ((max_decoded_bytes + 2) / 3) * 4 then false
    else if n mod 4 = 1 then false
    else
      let rec decode i acc bits bytes =
        if i = n then
          bytes <> [] && List.length bytes <= max_decoded_bytes
        else
          match value_of encoded.[i] with
          | None -> false
          | Some value ->
              let acc = (acc lsl 6) lor value in
              let bits = bits + 6 in
              if bits >= 8 then
                let bits = bits - 8 in
                let byte = (acc lsr bits) land 0xff in
                decode (i + 1) (acc land ((1 lsl bits) - 1)) bits
                  (byte :: bytes)
              else decode (i + 1) acc bits bytes
      in
      decode 0 0 0 []

  type action = Accept | Decline | Cancel | Other_action

  type response = {
    action : action;
    content : Json.t option;
    meta : Json.t option;
  }

  let proof_of_content = function
    | Json.Object fields -> (
        match
          ( List.assoc_opt "credentialId" fields,
            List.assoc_opt "signature" fields,
            List.length fields )
        with
        | Some (Json.String credential_id), Some (Json.String signature), 2
          ->
            Some (credential_id, signature)
        | _ -> None)
    | _ -> None

  let validate_response response =
    let reason = from_meta response.meta in
    let response = { response with meta = None } in
    match response.action with
    | Accept -> (
        let proof = Option.bind response.content proof_of_content in
        match proof with
        | Some (credential_id, signature)
          when credential_id <> ""
               && String.length credential_id <= 1024
               && valid_bytes signature 128 ->
            response
        | _ ->
            {
              action = Cancel;
              content = None;
              meta = Some (into_meta Invalid_proof);
            })
    | Decline | Cancel ->
        {
          response with
          content = None;
          meta = Option.map into_meta reason;
        }
    | Other_action ->
        {
          action = Cancel;
          content = None;
          meta = Some (into_meta Invalid_response);
        }
end


(* apply-patch/src/lib.rs:182,233,237,301; text_file.rs:75 *)
module Apply_patch_surface = struct
  type 'change action = {
    changes : (string * 'change) list;
    patch : string;
    cwd : string;
  }

  let action_is_empty action = action.changes = []

  type 'change delta = { delta_changes : 'change list; exact : bool }

  let delta_is_empty delta = delta.delta_changes = []
  let is_exact delta = delta.exact

  type ('error, 'change) failure = {
    error : 'error;
    delta : 'change delta;
  }

  let into_parts failure = (failure.error, failure.delta)

  type source_line = { text : string; ending : string option }
  type text_file = { lines : source_line list; preferred_ending : string }

  let line_texts file = List.map (fun line -> line.text) file.lines
end

(* file-watcher/src/lib.rs:358 *)
module File_watcher = struct
  type watch_path = { path : string; recursive : bool }

  let register_path ~register_paths path recursive =
    register_paths [ { path; recursive } ]
end


(* code-mode/src/grpc_session/state.rs:108 *)
module Code_mode_grpc_state = struct
  type 'client t = { client : 'client option; closed : bool }

  let default = { client = None; closed = false }
  let with_client client = { default with client = Some client }
end

(* code-mode-host/src/grpc/mod.rs:95 *)
module Code_mode_host = struct
  type 'collector t = { process_metrics : 'collector option }

  let new_host () = { process_metrics = None }

  let with_process_metrics ~new_process_metrics collector =
    { process_metrics = Some (new_process_metrics collector) }
end

(* code-mode-host/src/grpc/routing.rs:89 *)
module Code_mode_routing = struct
  let max_frame_bytes = 64 * 1024 * 1024
  let default_function_namespace = "functions"

  type tool_name = { name : string; namespace : string option }

  let with_default_namespace tool_name =
    match tool_name.namespace with
    | None | Some "" ->
        { tool_name with namespace = Some default_function_namespace }
    | Some _ -> tool_name

  type subscription = {
    id : int;
    filters : tool_name list;
    sender_closed : bool;
  }

  type execution = {
    mutable tool_call_sequence : int;
    traceparent : string option;
  }

  type state = {
    cells : (string * execution) list;
    subscriptions : subscription list;
    mutable next_subscription : int;
    mutable pending_invocations : (string * int) list;
    mutable seen_invocations : string list;
  }

  type invocation = {
    cell_id : string;
    tool_name : tool_name;
    runtime_tool_call_id : string option;
    tool_kind : string;
  }

  type message = {
    session_id : string;
    execution_id : string;
    cell_id : string;
    invocation_id : string;
    runtime_tool_call_id : string option;
    tool_name : tool_name;
    tool_kind : string;
    input_json : string option;
    sequence : int;
    traceparent : string option;
  }

  (* [reserve] is sender.reserve_owned per matched subscription,
     in round-robin order; [send] is permit.send.  Cancellation
     and session-close are checked before each reservation
     outcome is consumed, as in the biased select. *)
  let dispatch_tool state ~session_id ~current_traceparent
      ~encoded_len ~reserve ~send ~cancelled ~closed invocation
      execution_id invocation_id input_json =
    let cell_id = invocation.cell_id in
    let tool_name = invocation.tool_name in
    let canonical = with_default_namespace tool_name in
    match List.assoc_opt cell_id state.cells with
    | None -> Error "code-mode cell closed before dispatching its tool call"
    | Some execution ->
        if execution.tool_call_sequence = max_int then
          Error "code-mode execution tool-call sequence was exhausted"
        else
          let sequence = execution.tool_call_sequence + 1 in
          let count = List.length state.subscriptions in
          let ordered =
            List.init count (fun offset ->
                List.nth state.subscriptions
                  ((state.next_subscription + offset) mod count))
          in
          let matched =
            List.filter
              (fun subscription ->
                subscription.filters = []
                || List.exists
                     (fun filter ->
                       with_default_namespace filter = canonical)
                     subscription.filters)
              ordered
          in
          let traceparent =
            match current_traceparent () with
            | Some _ as current -> current
            | None -> execution.traceparent
          in
          if matched = [] then
            Error "no code-mode tool subscription matches the requested tool"
          else
            let message =
              {
                session_id;
                execution_id;
                cell_id;
                invocation_id;
                runtime_tool_call_id = invocation.runtime_tool_call_id;
                tool_name;
                tool_kind = invocation.tool_kind;
                input_json;
                sequence;
                traceparent;
              }
            in
            if encoded_len message > max_frame_bytes then
              Error
                (Printf.sprintf
                   "code-mode tool invocation exceeds the %d-byte gRPC \
                    message limit"
                   max_frame_bytes)
            else
              let rec loop = function
                | [] ->
                    Error
                      "matching code-mode tool subscriptions are \
                       unavailable"
                | subscription :: rest ->
                    if cancelled () then
                      Error "code mode delegate request cancelled"
                    else if closed () then
                      Error
                        "code-mode session closed before dispatching \
                         its tool call"
                    else
                      match reserve subscription with
                      | Error () -> loop rest
                      | Ok permit -> (
                          let index =
                            let rec find i = function
                              | [] -> None
                              | candidate :: _
                                when candidate.id = subscription.id
                                     && not candidate.sender_closed ->
                                  Some i
                              | _ :: rest -> find (i + 1) rest
                            in
                            find 0 state.subscriptions
                          in
                          match index with
                          | None -> loop rest
                          | Some subscription_index -> (
                              match List.assoc_opt cell_id state.cells with
                              | None ->
                                  Error
                                    "code-mode cell closed before \
                                     dispatching its tool call"
                              | Some execution ->
                                  if
                                    execution.tool_call_sequence
                                    = max_int
                                  then
                                    Error
                                      "code-mode execution tool-call \
                                       sequence was exhausted"
                                  else
                                    let sequence =
                                      execution.tool_call_sequence + 1
                                    in
                                    let message =
                                      { message with sequence }
                                    in
                                    if
                                      encoded_len message
                                      > max_frame_bytes
                                    then
                                      Error
                                        (Printf.sprintf
                                           "code-mode tool invocation \
                                            exceeds the %d-byte gRPC \
                                            message limit"
                                           max_frame_bytes)
                                    else (
                                      execution.tool_call_sequence <-
                                        sequence;
                                      state.pending_invocations <-
                                        (invocation_id, subscription.id)
                                        :: state.pending_invocations;
                                      state.seen_invocations <-
                                        invocation_id
                                        :: state.seen_invocations;
                                      state.next_subscription <-
                                        (subscription_index + 1)
                                        mod List.length
                                              state.subscriptions;
                                      send permit (Ok message);
                                      Ok ())))
              in
              loop matched
end

(* code-mode-host/src/grpc/session.rs:206 *)
module Code_mode_host_session = struct
  let request_permit ~limits_request_permit =
    match limits_request_permit () with
    | Ok permit -> Ok permit
    | Error () ->
        Error "code-mode host has too many in-flight requests"
end

(* code-mode-host/src/grpc/validation.rs:48
   (MAX_TOOL_FILTERS=64, MAX_IDENTIFIER_BYTES=256) *)
module Code_mode_validation = struct
  let max_tool_filters = 64
  let max_identifier_bytes = 256

  let bounded value maximum field =
    if String.length value > maximum then
      Error
        (Printf.sprintf "code-mode %s exceeds %d bytes" field maximum)
    else Ok ()

  let identifier value field =
    if value = "" then
      Error (Printf.sprintf "code-mode %s must not be empty" field)
    else bounded value max_identifier_bytes field

  let tool_name (name : Code_mode_routing.tool_name) =
    match identifier name.name "tool name" with
    | Error _ as error -> error
    | Ok () -> (
        match name.namespace with
        | None -> Ok ()
        | Some namespace ->
            bounded namespace max_identifier_bytes "tool namespace")

  let tool_filters filters =
    if List.length filters > max_tool_filters then
      Error
        (Printf.sprintf
           "code-mode tool subscription exceeds %d filters"
           max_tool_filters)
    else
      List.fold_left
        (fun acc filter ->
          match acc with Error _ -> acc | Ok () -> tool_name filter)
        (Ok ()) filters
end

(* code-mode-protocol/src/session.rs:35 *)
module Code_mode_protocol = struct
  type output = Json_output of Json.t | Mcp_call_tool_result of Json.t

  let into_json = function
    | Json_output value -> value
    | Mcp_call_tool_result value -> value
end

(* code-mode-runtime/src/service.rs:66,78 *)
module Code_mode_runtime_service = struct
  type 'limits options = {
    cell_execution_limits : 'limits;
    other_options_default : bool;
  }

  let with_options ~with_options_and_tool_preloads options
      task_failure_handler =
    with_options_and_tool_preloads options task_failure_handler []

  let with_limits ~with_options_and_tool_preloads ~default_limits
      cell_execution_limits =
    ignore default_limits;
    with_options ~with_options_and_tool_preloads
      { cell_execution_limits; other_options_default = true }
      None
end

(* code-mode-runtime/src/cell_actor/callbacks.rs:44 *)
module Cell_callbacks = struct
  type command =
    | Tool_response of { id : string; result : Json.t }
    | Tool_error of { id : string; error_text : string }

  (* catch_unwind over host.invoke_tool: panic becomes a
     ToolError plus a reported task failure. *)
  let spawn_tool ~spawn ~invoke_tool ~send_command
      ~report_task_failure invocation_id =
    spawn (fun () ->
        let callback =
          try Ok (invoke_tool ()) with _ -> Error ()
        in
        let command, failure_reason =
          match callback with
          | Ok (Ok result) ->
              (Tool_response { id = invocation_id; result }, None)
          | Ok (Error error_text) ->
              (Tool_error { id = invocation_id; error_text }, None)
          | Error () ->
              let failure_reason = "code mode tool task panicked" in
              ( Tool_error
                  { id = invocation_id; error_text = failure_reason },
                Some failure_reason )
        in
        send_command command;
        match failure_reason with
        | Some reason -> report_task_failure reason
        | None -> ())
end

(* code-mode-runtime/src/runtime/callbacks.rs:15,314 *)
module Runtime_callbacks = struct
  type enabled_tool = { tool_name : string; kind : string }

  type state = {
    exit_requested : bool;
    enabled_tools : enabled_tool list;
    mutable next_tool_call_id : int;
    mutable pending_tool_calls : (string * string) list;
  }

  type event = {
    id : string;
    name : string;
    kind : string;
    input : Json.t option;
  }

  (* V8 scope/args/retval are host effects: [data] is
     args.data().to_rust_string_lossy, [input] the converted
     first argument (None when args.length() = 0), [state]
     the RuntimeState slot, [new_resolver] PromiseResolver::new,
     [send_event] event_tx.blocking_send, [set_promise]
     retval.set.  Error strings are upstream verbatim. *)
  let tool_callback ~data ~input ~state ~new_resolver ~send_event
      ~set_promise ~throw_type_error =
    match int_of_string_opt data with
    | None -> throw_type_error "invalid tool callback data"
    | Some tool_index -> (
        match input with
        | Error error_text -> throw_type_error error_text
        | Ok input -> (
            match state with
            | None -> throw_type_error "runtime state unavailable"
            | Some state ->
                if state.exit_requested then ()
                else
                  match List.nth_opt state.enabled_tools tool_index with
                  | None ->
                      throw_type_error
                        "tool callback data is out of range"
                  | Some tool -> (
                      match new_resolver () with
                      | None ->
                          throw_type_error
                            "failed to create tool promise"
                      | Some promise ->
                          let id =
                            Printf.sprintf "tool-%d"
                              state.next_tool_call_id
                          in
                          state.next_tool_call_id <-
                            saturating_add state.next_tool_call_id 1;
                          state.pending_tool_calls <-
                            (id, promise) :: state.pending_tool_calls;
                          send_event
                            {
                              id;
                              name = tool.tool_name;
                              kind = tool.kind;
                              input;
                            };
                          set_promise promise)))

  let set_timeout_callback ~schedule_timeout ~set_number
      ~throw_type_error =
    match schedule_timeout () with
    | Ok (Some timeout_id) -> set_number (float_of_int timeout_id)
    | Ok None -> ()
    | Error error_text -> throw_type_error error_text
end

(* code-mode-runtime/src/session_runtime/mod.rs:230 *)
module Session_runtime = struct
  type 'event t = { initial_event : ('event, string) result }

  let initial_event t = t.initial_event
end

(* shell-command/src/shell_detect.rs:360 *)
module Shell_detect = struct
  type shell_type = Zsh | Bash | Power_shell | Sh | Cmd

  let get_shell ~get_zsh_shell ~get_bash_shell ~get_powershell_shell
      ~get_sh_shell ~get_cmd_shell = function
    | Zsh -> get_zsh_shell ()
    | Bash -> get_bash_shell ()
    | Power_shell -> get_powershell_shell ()
    | Sh -> get_sh_shell ()
    | Cmd -> get_cmd_shell ()
end

(* git-utils/src/baseline.rs:657 (test helper surface) *)
module Git_baseline = struct
  let lossy_utf8 bytes =
    let buf = Buffer.create (String.length bytes) in
    let n = String.length bytes in
    let rec loop i =
      if i < n then
        let c = Char.code bytes.[i] in
        let width =
          if c < 0x80 then 1
          else if c >= 0xc2 && c <= 0xdf then 2
          else if c >= 0xe0 && c <= 0xef then 3
          else if c >= 0xf0 && c <= 0xf4 then 4
          else 0
        in
        let valid =
          width > 0 && i + width <= n
          &&
          let rec cont j =
            j = i + width
            || (Char.code bytes.[j] land 0xc0 = 0x80 && cont (j + 1))
          in
          cont (i + 1)
        in
        if valid then (
          Buffer.add_substring buf bytes i width;
          loop (i + width))
        else (
          Buffer.add_string buf "\239\191\189";
          loop (i + 1))
    in
    loop 0;
    Buffer.contents buf

  let git_stdout root args =
    let argv = Array.of_list ("git" :: args) in
    let stdout_read, stdout_write = Unix.pipe () in
    let stderr_read, stderr_write = Unix.pipe () in
    let cwd = Unix.getcwd () in
    Unix.chdir root;
    let pid =
      Unix.create_process_env "git" argv (Unix.environment ())
        Unix.stdin stdout_write stderr_write
    in
    Unix.chdir cwd;
    Unix.close stdout_write;
    Unix.close stderr_write;
    let read_all fd =
      let buf = Buffer.create 4096 in
      let chunk = Bytes.create 4096 in
      let rec loop () =
        let read = Unix.read fd chunk 0 (Bytes.length chunk) in
        if read > 0 then (
          Buffer.add_subbytes buf chunk 0 read;
          loop ())
      in
      loop ();
      Unix.close fd;
      Buffer.contents buf
    in
    let stdout = read_all stdout_read in
    let stderr = read_all stderr_read in
    let _, status = Unix.waitpid [] pid in
    (match status with
     | Unix.WEXITED 0 -> ()
     | _ ->
         failwith
           (Printf.sprintf
              "git command failed: [%s]\nstdout:\n%s\nstderr:\n%s"
              (String.concat "; "
                 (List.map (Printf.sprintf "%S") args))
              (lossy_utf8 stdout) (lossy_utf8 stderr)));
    lossy_utf8 stdout
end

(* ================= ext/goal ================= *)

(* ext/goal/src/accounting.rs:91,175 *)
module Goal_accounting = struct
  type turn_accounting = {
    token_usage_at_start : int;
    account_tokens : bool;
    mutable has_activity : bool;
    mutable empty_final : bool;
  }

  type inner = {
    mutable current_turn_id : string option;
    mutable interrupted_turn_id : string option;
    mutable turns : (string * turn_accounting) list;
    mutable consecutive_empty_turns : int;
  }

  type collaboration_mode = Plan | Default_mode | Other_mode

  let start_turn inner turn_id collaboration_mode
      token_usage_at_turn_start =
    (match inner.interrupted_turn_id with
     | Some interrupted ->
         inner.interrupted_turn_id <- None;
         inner.turns <- List.remove_assoc interrupted inner.turns;
         inner.consecutive_empty_turns <- 0
     | None -> ());
    inner.current_turn_id <- Some turn_id;
    inner.turns <-
      ( turn_id,
        {
          token_usage_at_start = token_usage_at_turn_start;
          account_tokens = collaboration_mode <> Plan;
          has_activity = false;
          empty_final = false;
        } )
      :: List.remove_assoc turn_id inner.turns

  type agent_message = {
    texts : string list;
    has_questions : bool;
    phase_is_final_answer_or_none : bool;
  }

  type turn_item =
    | Agent_message of agent_message
    | Reasoning of string list
    | Other_item

  let record_item inner turn_id item =
    match List.assoc_opt turn_id inner.turns with
    | None -> ()
    | Some turn ->
        (match item with
         | Agent_message message ->
             let has_text =
               List.exists
                 (fun text -> trim_ascii text <> "")
                 message.texts
             in
             turn.has_activity <-
               turn.has_activity || has_text || message.has_questions;
             turn.empty_final <-
               turn.empty_final
               || ((not has_text)
                   && message.phase_is_final_answer_or_none)
         | Reasoning summary_text ->
             turn.has_activity <-
               turn.has_activity
               || List.exists
                    (fun text -> trim_ascii text <> "")
                    summary_text
         | Other_item -> turn.has_activity <- true);
        if turn.has_activity then inner.consecutive_empty_turns <- 0
end

(* ext/goal/src/api.rs:297,347; runtime.rs:121,145 *)
module Goal_service = struct
  (* Sequence: runtime lookup, goal-state permit, prepare
     external mutation (warn-only), record user instruction
     (propagates), delete goal row, clear pending options if
     cleared, drop permit/runtime, re-lookup runtime and apply
     external clear (warn-only). *)
  let clear_thread_goal ~runtime_for_thread ~goal_state_permit
      ~prepare_external_goal_mutation ~record_user_instruction
      ~delete_thread_goal ~clear_pending_turn_start_options
      ~apply_external_goal_clear ~warn thread_id =
    let runtime = runtime_for_thread thread_id in
    let permit =
      match runtime with
      | Some runtime -> (
          match goal_state_permit runtime with
          | Ok permit -> Some permit
          | Error error -> raise (Failure error))
      | None -> None
    in
    (match runtime with
     | Some runtime -> (
         match prepare_external_goal_mutation runtime with
         | Error err ->
             warn
               (Printf.sprintf
                  "failed to prepare external goal mutation: %s" err)
         | Ok () -> ())
     | None -> ());
    match record_user_instruction () with
    | Error _ as error -> error
    | Ok () -> (
        match delete_thread_goal thread_id with
        | Error err ->
            Error
              (Printf.sprintf "failed to clear thread goal: %s" err)
        | Ok cleared_goal ->
            let cleared = Option.is_some cleared_goal in
            (match (cleared, runtime) with
             | true, Some runtime ->
                 clear_pending_turn_start_options runtime
             | _ -> ());
            ignore permit;
            (match (runtime_for_thread thread_id, cleared_goal) with
             | Some runtime, Some goal -> (
                 match apply_external_goal_clear runtime goal with
                 | Error err ->
                     warn
                       (Printf.sprintf
                          "failed to apply external goal clear runtime \
                           effects: %s"
                          err)
                 | Ok () -> ())
             | _ -> ());
            Ok cleared)

  let register_runtime ~runtimes ~thread_id_of runtime =
    runtimes :=
      (thread_id_of runtime, runtime)
      :: List.remove_assoc (thread_id_of runtime) !runtimes

  type runtime_handle = { enabled : bool ref }

  let is_enabled handle = !(handle.enabled)

  let live_thread ~thread_manager ~get_thread thread_id =
    match thread_manager with
    | None -> None
    | Some manager -> (
        match get_thread manager thread_id with
        | Ok thread -> Some thread
        | Error _ -> None)
end

let deepened_occurrences = 87
let deepened_distinct_names = 76
let remaining_any_indent = 0
