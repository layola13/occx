(* App-server session + launch decision layer (tui
   line, unit-test twenty-first expansion,
   2026-12-27).  Upstream: app_server_session.rs and
   lib_tests.rs (lib.rs launch surface) at 52baeae.
   Fail-open first: legacy permission projection
   rejects non-cwd write roots and any restriction it
   would discard, remote/cloud thread params never
   carry local paths or local settings, cloud turns
   leave approval/permission/model settings
   server-owned, workload identity requires an
   embedded app server, a Guardian thread cannot be
   resumed directly, remote current-cwd resume
   requires an explicit override, and provider setup
   wizards never show for custom/forced/remote
   setups.  App-server, tempdir, socket and clock
   effects are host values passed in; assertions are
   not weakened.  ococ overlap registered only:
   mini/mini_live session loop and tui_dialog picker
   engines. *)

let contains haystack needle =
  let n = String.length needle and h = String.length haystack in
  if n = 0 then true
  else
    let rec go i =
      i + n <= h && (String.sub haystack i n = needle || go (i + 1))
    in
    go 0

let starts_with s prefix =
  String.length s >= String.length prefix
  && String.sub s 0 (String.length prefix) = prefix

let join_lines = String.concat "\n"

(* ---- session identity, request views, event stream ---- *)

type thread_params_mode = Embedded | Remote | Cloud

type session_event =
  | Disconnected of string
  | Agent_delta of {
      thread_id : string;
      turn_id : string;
      item_id : string;
      delta : string;
      delta_encoded : string option;
    }

type session = {
  backend_id : string;
  mode : thread_params_mode;
  namespace : string option;
  mutable next_id : int;
  mutable events : session_event list;
  mutable owner : bool;
}

let view_counter = ref 0

let make_session backend_id mode =
  { backend_id; mode; namespace = None; next_id = 1; events = [];
    owner = true }

(* A request view shares the backend and mode but owns
   no connection and mints request ids in its own
   namespace, so picker ids can never collide with the
   live session's. *)
let request_view session =
  incr view_counter;
  { session with
    namespace = Some ("view-" ^ string_of_int !view_counter);
    next_id = 1;
    events = [];
    owner = false }

let next_request_id session =
  let id = session.next_id in
  session.next_id <- id + 1;
  match session.namespace with
  | None -> string_of_int id
  | Some ns -> ns ^ ":" ^ string_of_int id

(* Shutting a request view down never touches the live
   session's event stream. *)
let shutdown_view view = view.owner <- false

let push_event session event =
  session.events <- session.events @ [ event ]

(* UI patches (encoded deltas with no text) are
   discarded before routing; a text delta keeps its
   text and drops the encoded patch.  An empty delta
   never signals disconnect: reading continues. *)
let rec next_event session =
  match session.events with
  | [] -> None
  | Agent_delta d :: rest ->
      session.events <- rest;
      if d.delta = "" then next_event session
      else
        Some
          ( session.backend_id,
            Agent_delta { d with delta_encoded = None } )
  | event :: rest ->
      session.events <- rest;
      Some (session.backend_id, event)

(* ---- bootstrap ---- *)

type account =
  | Chatgpt_account of { email : string option; plan : string }
  | Api_key_account
  | No_account

type catalog_model = {
  slug : string;
  access_programs : bool;
}

type bootstrap = {
  account_email : string option;
  auth_mode : string option;
  plan_type : string option;
  feedback_audience : string;
  has_chatgpt_account : bool;
  default_model : string option;
  available_models : catalog_model list;
  requests_made : int;
}

let empty_catalog_error =
  "No models are available. Set `model` explicitly or check your \
   model catalog configuration."

(* Access-program metadata reaches API-key and
   command-auth accounts only when forwarding is
   enabled; an explicit CLI override wins over the
   server setting in both directions. *)
let forwarding_enabled ~server_enabled ~cli_override =
  match cli_override with Some v -> v | None -> server_enabled

let constrain_access_programs ~forwarding models =
  if forwarding then models
  else
    List.map (fun m -> { m with access_programs = false }) models

let bootstrap ~mode ~prefetched ~account ~catalog ~config_model
    ~forwarding =
  let requests_made = if prefetched then 2 else 3 in
  let email, auth_mode, plan, audience, has_chatgpt =
    match account with
    | Chatgpt_account { email; plan } ->
        (email, Some "chatgpt", Some plan, "openai-employee", true)
    | Api_key_account -> (None, Some "api-key", None, "external", false)
    | No_account -> (None, None, None, "external", false)
  in
  match mode with
  | Cloud ->
      (* Cloud bootstrap waits for the thread to supply
         its model: no local model, no local catalog. *)
      Ok
        { account_email = email; auth_mode; plan_type = plan;
          feedback_audience = audience;
          has_chatgpt_account = has_chatgpt; default_model = None;
          available_models = []; requests_made }
  | Embedded | Remote ->
      if catalog = [] && config_model = None then
        Error empty_catalog_error
      else
        let models =
          match account with
          | Chatgpt_account _ -> catalog
          | Api_key_account | No_account ->
              constrain_access_programs ~forwarding catalog
        in
        Ok
          { account_email = email; auth_mode; plan_type = plan;
            feedback_audience = audience;
            has_chatgpt_account = has_chatgpt;
            default_model =
              (match config_model with
               | Some _ as m -> m
               | None ->
                   (match models with
                    | m :: _ -> Some m.slug
                    | [] -> None));
            available_models = models; requests_made }

(* ---- model preset / rate limits / compat errors ---- *)

(* A retirement timestamp outside the representable
   date range is dropped, never wrapped. *)
let upgrade_retirement_at timestamp =
  match timestamp with
  | None -> None
  | Some ts ->
      if ts >= -62_167_219_200 && ts <= 253_402_300_799 then Some ts
      else None

type upgrade = {
  upgrade_id : string;
  migration_config_key : string;
  retirement_at : int option;
}

let model_preset_upgrade ~current_model ~upgrade_model ~retirement_at =
  { upgrade_id = upgrade_model;
    migration_config_key = current_model;
    retirement_at = upgrade_retirement_at retirement_at }

(* The top-level limit wins; the by-id map contributes
   only the limits it adds. *)
let rate_limit_snapshots ~top ~by_id =
  top
  :: (by_id
      |> List.filter (fun (id, _) -> id <> top)
      |> List.sort (fun (a, _) (b, _) -> String.compare a b)
      |> List.map fst)

let jsonrpc_method_not_found = -32601
let jsonrpc_invalid_request = -32600
let jsonrpc_invalid_params = -32602

let is_method_unsupported ~code ~message ~method_name =
  code = jsonrpc_method_not_found
  || (code = jsonrpc_invalid_request
      && (contains message (method_name ^ " requires experimentalApi")
          || contains message
               ("unknown variant `" ^ method_name ^ "`")))

let is_history_pagination_unsupported ~code ~message =
  if contains message "paginated thread was not found" then false
  else if code = jsonrpc_method_not_found then true
  else
    contains message "unknown field `historyMode`"
    || contains message "excludeTurns requires experimentalApi"
    || contains message "unknown variant \"paginated\""
    || contains message "invalid enum value `paginated`"

(* ---- permission profiles and legacy projection ---- *)

type fs_access = Fs_read | Fs_write | Fs_deny

type fs_path =
  | Fs_root
  | Fs_project_roots
  | Fs_path of string
  | Fs_glob of string

type fs_entry = { path : fs_path; access : fs_access }

type permission_profile =
  | Profile_read_only
  | Profile_workspace_write
  | Profile_disabled
  | Profile_external
  | Profile_managed of {
      network_enabled : bool;
      entries : fs_entry list;
    }

type sandbox_mode =
  | Sandbox_read_only
  | Sandbox_workspace_write
  | Sandbox_danger_full_access

type sandbox_policy =
  | Policy_read_only of { network_access : bool }
  | Policy_workspace_write of {
      writable_roots : string list;
      network_access : bool;
      exclude_tmpdir_env_var : bool;
      exclude_slash_tmp : bool;
    }
  | Policy_danger_full_access

let is_under ~dir path =
  path = dir || starts_with path (dir ^ "/")

let profile_entries = function
  | Profile_read_only ->
      [ { path = Fs_root; access = Fs_read } ]
  | Profile_workspace_write ->
      [ { path = Fs_root; access = Fs_read };
        { path = Fs_project_roots; access = Fs_write } ]
  | Profile_managed { entries; _ } -> entries
  | Profile_disabled | Profile_external -> []

let profile_network_enabled = function
  | Profile_managed { network_enabled; _ } -> network_enabled
  | Profile_disabled -> true
  | _ -> false

let can_write_cwd profile cwd =
  List.exists
    (fun e ->
      e.access = Fs_write
      &&
      match e.path with
      | Fs_project_roots -> true
      | Fs_path p -> p = cwd
      | Fs_root -> true
      | Fs_glob _ -> false)
    (profile_entries profile)

let has_full_disk_write profile =
  match profile with
  | Profile_disabled -> true
  | _ ->
      List.exists
        (fun e -> e.access = Fs_write && e.path = Fs_root)
        (profile_entries profile)

(* Remote sandbox mode is a downgrade-only projection:
   write access that does not cover the destination
   cwd projects to read-only, never to workspace
   write. *)
let sandbox_mode_from_permission_profile profile cwd =
  match profile with
  | Profile_disabled -> Some Sandbox_danger_full_access
  | Profile_external -> None
  | _ ->
      if has_full_disk_write profile then
        if profile_network_enabled profile then
          Some Sandbox_danger_full_access
        else None
      else if can_write_cwd profile cwd then
        Some Sandbox_workspace_write
      else Some Sandbox_read_only

(* A profile is safely represented by a sandbox mode
   only when the projection is semantically identical:
   extra write roots (including workspace metadata
   such as .git), read/deny carve-outs inside the
   workspace, and glob restrictions would all be lost
   or widened by projection, so they are unsafe. *)
let permission_profile_is_safely_represented profile cwd =
  match sandbox_mode_from_permission_profile profile cwd with
  | None -> false
  | Some mode ->
      let entries_ok =
        List.for_all
          (fun e ->
            match (e.path, e.access) with
            | Fs_root, Fs_read -> true
            | Fs_project_roots, Fs_write ->
                mode = Sandbox_workspace_write
            | Fs_path p, Fs_write -> p = cwd
            | Fs_path p, Fs_read -> not (is_under ~dir:cwd p)
            | _ -> false)
          (profile_entries profile)
      in
      entries_ok
      &&
      (match mode with
       | Sandbox_read_only -> not (can_write_cwd profile cwd)
       | Sandbox_workspace_write -> can_write_cwd profile cwd
       | Sandbox_danger_full_access -> has_full_disk_write profile)
      && profile_network_enabled profile
         = (mode = Sandbox_danger_full_access)

let unsupported_legacy_message =
  "the selected permission profile cannot be safely represented by \
   the legacy app-server sandbox policy; select a named or \
   legacy-compatible permission profile"

type turn_permissions_override =
  | Preserve_permissions
  | Active_profile of string
  | Legacy_sandbox of permission_profile

(* Fail-open guard: a legacy override that cannot be
   projected exactly is an error, never a widened
   sandbox policy. *)
let turn_permissions_overrides override cwd =
  match override with
  | Preserve_permissions -> Ok (None, None)
  | Active_profile id -> Ok (None, Some id)
  | Legacy_sandbox profile ->
      if not (permission_profile_is_safely_represented profile cwd)
      then Error unsupported_legacy_message
      else
        (match sandbox_mode_from_permission_profile profile cwd with
         | Some Sandbox_read_only ->
             Ok
               ( Some
                   (Policy_read_only
                      { network_access =
                          profile_network_enabled profile }),
                 None )
         | Some Sandbox_workspace_write ->
             Ok
               ( Some
                   (Policy_workspace_write
                      { writable_roots = [];
                        network_access =
                          profile_network_enabled profile;
                        exclude_tmpdir_env_var = false;
                        exclude_slash_tmp = false }),
                 None )
         | Some Sandbox_danger_full_access ->
             Ok (Some Policy_danger_full_access, None)
         | None -> Error unsupported_legacy_message)

(* ---- thread lifecycle params ---- *)

type launch_config = {
  cwd : string;
  workspace_roots : string list;
  model : string option;
  explicit_launch_model : string option;
  ephemeral : bool;
  base_instructions : string option;
  base_instructions_custom : bool;
  developer_instructions : string option;
  terminal_visualization : bool;
  service_tier : string option;
  active_profile : string option;
  effective_profile : permission_profile;
  config_overrides : (string * string) list;
}

let default_launch_config =
  { cwd = "/workspace/project";
    workspace_roots = [ "/workspace/project" ];
    model = None;
    explicit_launch_model = None;
    ephemeral = false;
    base_instructions = None;
    base_instructions_custom = false;
    developer_instructions = None;
    terminal_visualization = false;
    service_tier = None;
    active_profile = None;
    effective_profile = Profile_read_only;
    config_overrides = [] }

type thread_params = {
  service_name : string option;
  thread_id : string option;
  model : string option;
  cwd : string option;
  runtime_workspace_roots : string list option;
  sandbox : sandbox_mode option;
  permissions : string option;
  model_provider : string option;
  thread_source : string option;
  dynamic_tools : string list option;
  ephemeral : bool option;
  history_mode : string option;
  session_start_source : string option;
  base_instructions : string option;
  developer_instructions : string option;
  config : (string * string) list option;
  service_tier : string option option;
  approval_policy : string option;
  approvals_reviewer : string option;
  exclude_turns : bool;
}

let default_thread_params =
  { service_name = None; thread_id = None; model = None; cwd = None;
    runtime_workspace_roots = None; sandbox = None;
    permissions = None; model_provider = None; thread_source = None;
    dynamic_tools = None; ephemeral = None; history_mode = None;
    session_start_source = None; base_instructions = None;
    developer_instructions = None; config = None;
    service_tier = None; approval_policy = None;
    approvals_reviewer = None; exclude_turns = false }

let terminal_visualization_instructions =
  "TERMINAL_VISUALIZATION_INSTRUCTIONS"

(* Developer instructions: start/resume carry them
   only when terminal-visualization instructions are
   gated on (appended after the override); fork always
   forwards the override. *)
let developer_instructions_for ~flow (config : launch_config) =
  if config.terminal_visualization then
    Some
      (match config.developer_instructions with
       | Some override ->
           override ^ "\n\n" ^ terminal_visualization_instructions
       | None -> terminal_visualization_instructions)
  else
    match flow with
    | `Fork -> config.developer_instructions
    | `Start | `Resume -> None

let config_option overrides =
  match overrides with [] -> None | _ -> Some overrides

let service_tier_option (config : launch_config) =
  match config.service_tier with
  | None -> None
  | Some tier -> Some (Some tier)

(* Cloud start/resume leave every setting server-owned:
   only the service name and an explicit launch model
   cross the wire. *)
let thread_start_params ~mode ~remote_cwd_override
    ~session_start_source (config : launch_config) =
  match mode with
  | Cloud ->
      { default_thread_params with
        service_name = Some "codex_cloud";
        model = config.explicit_launch_model }
  | Embedded ->
      { default_thread_params with
        cwd = Some config.cwd;
        runtime_workspace_roots = Some config.workspace_roots;
        sandbox =
          (match config.active_profile with
           | Some _ -> None
           | None ->
               sandbox_mode_from_permission_profile
                 config.effective_profile config.cwd);
        permissions = config.active_profile;
        thread_source = Some "user";
        ephemeral = (if config.ephemeral then Some true else None);
        history_mode = None;
        session_start_source;
        developer_instructions =
          developer_instructions_for ~flow:`Start config;
        config = config_option config.config_overrides;
        service_tier = service_tier_option config }
  | Remote ->
      { default_thread_params with
        cwd = remote_cwd_override;
        runtime_workspace_roots = None;
        sandbox =
          sandbox_mode_from_permission_profile
            config.effective_profile config.cwd;
        permissions = None;
        model_provider = None;
        thread_source = Some "user";
        ephemeral = (if config.ephemeral then Some true else None);
        session_start_source;
        developer_instructions =
          developer_instructions_for ~flow:`Start config;
        config = config_option config.config_overrides;
        service_tier = service_tier_option config }

type resume_model_settings =
  | Resume_launch of { model : string option; effort : string option }
  | Resume_restore_from_thread
  | Resume_preserve_existing

let thread_resume_params ~mode ~remote_cwd_override ~settings
    ~thread_id (config : launch_config) =
  match mode with
  | Cloud ->
      { default_thread_params with thread_id = Some thread_id }
  | Embedded | Remote ->
      (match settings with
       | Resume_preserve_existing ->
           { default_thread_params with thread_id = Some thread_id }
       | Resume_launch _ | Resume_restore_from_thread ->
           let model =
             match settings with
             | Resume_launch { model; _ } -> model
             | _ -> None
           in
           let effort =
             match settings with
             | Resume_launch { effort; _ } -> effort
             | _ -> None
           in
           let config_overrides =
             match effort with
             | Some e ->
                 ("model_reasoning_effort", e)
                 :: List.filter
                      (fun (k, _) -> k <> "model_reasoning_effort")
                      config.config_overrides
             | None ->
                 if settings = Resume_restore_from_thread then
                   (* Restore keeps only the web-search
                      override the launch layer resolved. *)
                   List.filter
                     (fun (k, _) -> k = "web_search")
                     config.config_overrides
                 else config.config_overrides
           in
           { default_thread_params with
             thread_id = Some thread_id;
             model;
             model_provider = None;
             cwd =
               (match mode with
                | Embedded -> Some config.cwd
                | Remote -> remote_cwd_override
                | Cloud -> None);
             runtime_workspace_roots =
               (match mode with
                | Embedded -> Some config.workspace_roots
                | _ -> None);
             sandbox = None;
             approval_policy = None;
             approvals_reviewer = None;
             permissions = None;
             developer_instructions =
               developer_instructions_for ~flow:`Resume config;
             config = config_option config_overrides;
             service_tier =
               (match settings with
                | Resume_restore_from_thread -> None
                | _ -> service_tier_option config) })

let thread_fork_params ~mode ~remote_cwd_override ~thread_id
    (config : launch_config) =
  match mode with
  | Cloud ->
      { default_thread_params with
        thread_id = Some thread_id; exclude_turns = true }
  | Embedded | Remote ->
      { default_thread_params with
        thread_id = Some thread_id;
        cwd =
          (match mode with
           | Embedded -> Some config.cwd
           | Remote -> remote_cwd_override
           | Cloud -> None);
        runtime_workspace_roots =
          (match mode with
           | Embedded -> Some config.workspace_roots
           | _ -> None);
        sandbox =
          (match mode with
           | Remote ->
               sandbox_mode_from_permission_profile
                 config.effective_profile config.cwd
           | _ -> None);
        permissions = None;
        model_provider = None;
        thread_source = Some "user";
        base_instructions =
          (if config.base_instructions_custom then
             config.base_instructions
           else None);
        developer_instructions =
          developer_instructions_for ~flow:`Fork config;
        config = config_option config.config_overrides;
        service_tier = service_tier_option config }

(* Cloud turn/start: input identity crosses, every
   local setting (cwd, approval, reviewer, permission
   profile, model, effort, summary, tier, plan mode)
   stays server-owned. *)
type turn_params = {
  turn_thread_id : string;
  client_user_message_id : string option;
  input : string list;
  turn_trigger : string option;
  output_schema : string option;
  cyber_access_program : string option;
  turn_cwd : string option;
  turn_approval_policy : string option;
  turn_permissions : string option;
  turn_model : string option;
}

let cloud_turn_params ~thread_id ~client_user_message_id ~input
    ~output_schema ~cyber_access_program =
  { turn_thread_id = thread_id;
    client_user_message_id = Some client_user_message_id;
    input;
    turn_trigger = Some "user";
    output_schema;
    cyber_access_program;
    turn_cwd = None;
    turn_approval_policy = None;
    turn_permissions = None;
    turn_model = None }

(* ---- launch overrides ---- *)

(* Explicit session overrides cross to a shared/remote
   server; bulk instruction text never does. *)
let filter_launch_overrides overrides =
  List.filter (fun (k, _) -> k <> "instructions") overrides

(* Summary/verbosity/web-search forwarding: CLI wins,
   then a selected profile; base config and project
   config values are not forwarded (project config
   suppresses the profile value).  Personality is
   forwarded only from the CLI. *)
let resolve_explicit_overrides ~profile ~project ~cli =
  let keys =
    [ "model_reasoning_summary"; "model_verbosity"; "web_search" ]
  in
  let lookup assoc k = List.assoc_opt k assoc in
  let resolved =
    List.filter_map
      (fun k ->
        match lookup cli k with
        | Some v -> Some (k, v)
        | None ->
            if lookup project k <> None then None
            else
              (match lookup profile k with
               | Some v -> Some (k, v)
               | None -> None))
      keys
  in
  match lookup cli "personality" with
  | Some v -> resolved @ [ ("personality", v) ]
  | None -> resolved

(* ---- service tier ---- *)

(* An explicit tier (flex, default) is preserved even
   without catalog support or the fast-mode feature;
   an implicit catalog default is never forwarded on
   persisted resume/fork. *)
let session_service_tier ~explicit ~catalog_default ~persisted =
  ignore catalog_default;
  if persisted then None else explicit

let request_service_tier ~explicit =
  match explicit with
  | Some tier -> Some (Some tier)
  | None -> None

(* ---- fork / history ---- *)

let history_item_page_limit = 100

type fork_outcome = {
  forked_from_id : string;
  turns : string list;
  fork_parent_title : string option;
  requests_made : int;
  loaded_items : int;
  has_older_history : bool;
  child_has_pagination : bool;
}

let fork_thread ~side ~ephemeral ~paginated ~source_id ~source_turns
    ~source_items ~parent_title =
  let loaded = min source_items history_item_page_limit in
  { forked_from_id = source_id;
    turns =
      (if side || (ephemeral && paginated) then [] else source_turns);
    fork_parent_title = (if side then None else parent_title);
    requests_made = 1;
    loaded_items = loaded;
    has_older_history = source_items > history_item_page_limit;
    child_has_pagination = false }

let is_uuid_shaped s =
  String.length s = 36
  && List.for_all
       (fun i -> s.[i] = '-')
       [ 8; 13; 18; 23 ]

(* Cloud fork opens only the child: an unparseable
   fork id is rejected, the provisional attachment
   excludes turns, and a failure reports the child id
   so it can be opened explicitly. *)
let cloud_fork ~parent_id ~returned_id ~prepare_error =
  ignore parent_id;
  if not (is_uuid_shaped returned_id) then
    Error "invalid fork ID returned by cloud fork"
  else
    let prepare =
      { default_thread_params with
        thread_id = Some returned_id; exclude_turns = true }
    in
    match prepare_error with
    | None -> Ok (returned_id, prepare)
    | Some cause ->
        Error
          ("Fork created. To open it, run codex --cloud resume "
           ^ returned_id ^ ".\n" ^ cause)

(* ---- resume response mapping ---- *)

type resumed_session = {
  forked_from_id : string option;
  runtime_workspace_roots : string list;
  instruction_source_paths : string list;
  permission_profile : permission_profile;
  confirmed_profile : permission_profile option;
  turns : string list;
  blocks_direct_input : bool;
  collaboration_mode : string option;
  cwd : string;
  cwd_convention : string;
  message_history : (int * int) option;
}

let resume_response ~forked_from_id ~response_roots ~environment_roots
    ~instruction_sources ~profile ~confirmed_profile ~turns
    ~turn_in_progress ~collaboration_mode ~cwd ~history_entries =
  { forked_from_id;
    runtime_workspace_roots =
      (match response_roots with
       | [] -> environment_roots
       | roots -> roots);
    instruction_source_paths = instruction_sources;
    permission_profile = profile;
    confirmed_profile;
    turns =
      (if turn_in_progress then
         List.map (fun t -> t ^ ":interrupted") turns
       else turns);
    blocks_direct_input = false;
    collaboration_mode;
    cwd;
    cwd_convention =
      (if starts_with cwd "/\\" then "windows" else "posix");
    message_history =
      (match history_entries with
       | [] -> None
       | entries -> Some (1, List.length entries)) }

(* Cloud history paging walks past hidden (empty)
   pages at the fixed page limit and remembers the
   oldest cursor for the next older page. *)
let cloud_history_page ~pages =
  let rec go = function
    | [] -> ([], None)
    | (items, next) :: rest ->
        if items = [] then go rest else (items, next)
  in
  go pages

let status_account_plan_label plan =
  match plan with
  | "enterprise_cbp_usage_based" -> Some "Enterprise"
  | "self_serve_business_usage_based" -> Some "Business"
  | "self_serve_business_prolite" -> Some "Business Premium"
  | "plus" -> Some "Plus"
  | "pro" -> Some "Pro"
  | _ -> None

(* ---- launch target selection (lib.rs) ---- *)

type app_server_target =
  | Target_embedded
  | Target_local_daemon of { allow_fallback : bool; socket : string }
  | Target_remote of string
  | Target_cloud

let target_uses_remote_workspace = function
  | Target_remote _ | Target_cloud -> true
  | Target_embedded | Target_local_daemon _ -> false

let target_thread_params_mode = function
  | Target_embedded | Target_local_daemon _ -> Embedded
  | Target_remote _ -> Remote
  | Target_cloud -> Cloud

let app_server_target_for_launch ~cloud ~explicit_endpoint
    ~default_socket ~can_reuse_daemon ~workload_identity
    ~exec_server_url =
  if cloud then
    if explicit_endpoint <> None || workload_identity then
      Error
        "--cloud cannot use a remote app-server endpoint or \
         workload identity"
    else Ok Target_cloud
  else if workload_identity then
    if explicit_endpoint <> None then
      Error
        "workload identity must be configured on the remote \
         app-server host"
    else Ok Target_embedded
  else
    Ok
      (match explicit_endpoint with
       | Some socket when Some socket = default_socket ->
           Target_local_daemon
             { allow_fallback = false; socket }
       | Some endpoint -> Target_remote endpoint
       | None ->
           if can_reuse_daemon && exec_server_url = None then
             match default_socket with
             | Some socket ->
                 Target_local_daemon
                   { allow_fallback = true; socket }
             | None -> Target_embedded
           else Target_embedded)

let should_load_configured_environments ~loader_overrides_default
    target =
  ignore loader_overrides_default;
  match target with Target_local_daemon _ -> true | _ -> false

(* ---- login / provider wizards ---- *)

type login_status = Not_authenticated | Authenticated of string

let should_show_login_screen status ~requires_openai_auth =
  requires_openai_auth && status = Not_authenticated

type wizard = Bedrock_wizard | Gcp_wizard | Gateway_wizard

let wizard_default_enabled _ = true

let should_show_provider_setup_wizard ~status ~requires_openai_auth
    ~provider_id ~forced_chatgpt ~required_provider ~feature_enabled
    ~target wizard =
  let supported_target =
    match target with
    | Target_embedded -> true
    | Target_local_daemon _ -> wizard = Bedrock_wizard
    | Target_remote _ | Target_cloud -> false
  in
  supported_target
  && should_show_login_screen status ~requires_openai_auth
  && feature_enabled
  && (wizard <> Gateway_wizard || not required_provider)
  && provider_id = "openai"
  && not forced_chatgpt

let account_error_message = function
  | `Rpc (code, message) ->
      "account/read failed: " ^ message ^ " (code "
      ^ string_of_int code ^ ")"
  | `Transport message -> "account/read transport error: " ^ message
  | `Decode field ->
      "account/read response decode error: missing field `" ^ field
      ^ "`"

(* ---- startup cwd resolution ---- *)

type resume_cwd_mode = Resume_cwd_current | Resume_cwd_session

type cwd_outcome =
  | Continue_cwd of string option
  | Continue_after_prompt
  | Exit_startup

let resolve_startup_cwd ~mode ~current_cwd ~session_cwd ~cwd_override
    ~uses_remote_workspace ~requires_remote_override =
  match cwd_override with
  | Some override ->
      (* A remote override names a path on the server;
         the local config cwd stays the launch cwd. *)
      if uses_remote_workspace then
        Ok (Continue_cwd (Some current_cwd))
      else Ok (Continue_cwd (Some override))
  | None ->
      (match mode with
       | Resume_cwd_current ->
           if requires_remote_override then
             Error
               "`tui.resume_cwd = \"current\"` requires `--cd` when \
                using a remote workspace"
           else Ok (Continue_cwd (Some current_cwd))
       | Resume_cwd_session ->
           (match session_cwd with
            | Some cwd -> Ok (Continue_cwd (Some cwd))
            | None ->
                Error
                  "failed to determine the working directory \
                   recorded for the selected session"))

let guardian_resume_error parent_id =
  "Cannot resume a Guardian review thread.\nResume its parent \
   session instead: codex resume " ^ parent_id

let determine_alt_screen_mode ~no_alt_screen ~mode
    ~prefer_inline_screen =
  if no_alt_screen then false
  else
    match mode with
    | `Always -> true
    | `Never -> false
    | `Auto -> not prefer_inline_screen

let session_target_display_label ~name ~thread_id =
  match name with
  | Some name -> name
  | None -> "thread " ^ thread_id

(* The default daemon is probed by socket only: a
   missing socket is skipped silently, a live private
   socket is selected.  (The windows elevated-listener
   arm is platform-blocked, registered in the census.) *)
let probe_default_daemon_socket ~socket_exists ~socket_path =
  if socket_exists then Some socket_path else None

(* ---- latest-session lookup ---- *)

type lookup_params = {
  model_providers : string list option;
  cwd_filter : string option;
  source_kinds : string list;
  use_state_db_only : bool;
  limit : int;
  archived : bool;
  current_account_only : bool;
}

let latest_session_lookup_params ~model_providers ~cwd_filter
    ~include_non_interactive ~scan_and_repair =
  { model_providers;
    cwd_filter;
    source_kinds =
      (if include_non_interactive then
         [ "cli"; "vscode"; "exec"; "app-server" ]
       else [ "cli"; "vscode" ]);
    use_state_db_only = not scan_and_repair;
    limit = 1;
    archived = false;
    current_account_only = true }

let latest_session_cwd_filter ~uses_remote_workspace
    ~remote_cwd_override ~config_cwd ~show_all =
  if show_all then None
  else if uses_remote_workspace then remote_cwd_override
  else Some config_cwd

type rollout_entry = {
  entry_thread_id : string;
  entry_cwd : string;
  entry_updated : int;
  in_state_db : bool;
}

(* Project-scoped lookup stays inside the project cwd
   (a linked worktree is a different cwd); show-all
   takes the newest overall.  A rollout missing from
   the state DB is found by the scan-and-repair
   fallback. *)
let lookup_latest_session ~entries ~cwd_filter =
  let scoped =
    match cwd_filter with
    | None -> entries
    | Some cwd -> List.filter (fun e -> e.entry_cwd = cwd) entries
  in
  let in_db = List.filter (fun e -> e.in_state_db) scoped in
  let pool = if in_db = [] then scoped else in_db in
  match
    List.sort
      (fun a b -> compare b.entry_updated a.entry_updated)
      pool
  with
  | e :: _ -> Some e.entry_thread_id
  | [] -> None

let cloud_startup_target ~backend_id ~thread_id =
  (backend_id, thread_id, None, None, None)

(* ---- config cwd for target ---- *)

let config_cwd_for_target ~cwd ~target ~default_env_remote
    ~canonicalize =
  match target with
  | Target_remote _ -> Ok None
  | Target_embedded | Target_local_daemon _
    when default_env_remote ->
      Ok None
  | Target_cloud | Target_embedded | Target_local_daemon _ ->
      (match cwd with
       | None -> Ok None
       | Some path ->
           (match canonicalize path with
            | Some canonical -> Ok (Some canonical)
            | None -> Error "not-found"))

let uses_remote_workspace_or_environment ~target ~default_env_remote =
  target_uses_remote_workspace target || default_env_remote

let backend_preference_local_cwd ~config_cwd ~target
    ~default_env_remote ~current_dir =
  if
    target <> Target_cloud
    && uses_remote_workspace_or_environment ~target
         ~default_env_remote
  then current_dir
  else Some config_cwd

let has_only_local_environments ~default_env_remote =
  not default_env_remote

(* ---- embedded startup failures / misc launch ---- *)

let embedded_start_failure cause =
  "failed to start embedded app server: " ^ cause

let state_db_failure ~path ~detail =
  (path, "failed to initialize state runtime: " ^ detail)

(* A corrupt logs database is rebuilt and the corrupt
   bytes are preserved in the backup, never silently
   discarded. *)
let rebuild_corrupt_logs_db ~contents ~is_sqlite =
  if is_sqlite contents then (`Kept, None)
  else (`Rebuilt, Some contents)

let approval_policy_for_trust ~trusted =
  if trusted then "on-request" else "unless-trusted"

let theme_warning ~final_theme ~known_themes =
  match final_theme with
  | None -> None
  | Some theme ->
      if List.mem theme known_themes then None
      else Some ("unknown theme: " ^ theme)

let remove_legacy_tui_log ~files =
  List.filter (fun f -> f <> "log/codex-tui.log") files

(* Managed (cloud) requirements win over local config
   for the HTTP proxy policy, and every startup
   service is built from the final policy. *)
let final_http_policy ~configured ~managed =
  match managed with Some m -> m | None -> configured

let startup_future_size_budget = 64 * 1024

(* Transcript loading for the resume picker returns
   the complete transcript in both history modes;
   hidden reasoning items do not become cells. *)
let transcript_cells ~messages ~hidden_reasoning =
  ignore hidden_reasoning;
  messages

let embedded_thread_start_id ~ephemeral =
  ignore ephemeral;
  "thread-1"
