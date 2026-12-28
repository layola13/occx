(* App-server session surface: typed request wrappers for
   thread/turn/goal/review/skills methods, automatic naming
   gates, thread start/resume/fork parameter construction,
   permission-profile projection, started-thread/session
   state decoding and rate-limit snapshot flattening.
   Upstream: app_server_session.rs non-test residual body
   (55 declarations) at 52baeae.  Transport is a host hook
   taking (method, params association); error wrapping
   wording and guard order follow upstream.
   ococ overlap: sqrequest transport shape; session methods
   and parameter policy are codex. *)

let external_agent_config_import_in_progress_message =
  "A previous external agent import is still running. Wait for \
   it to finish before importing again."

type blank_unsubscribe = { unsubscribe_thread_id : string }
type unsupported_legacy_permission_profile = unit

type session = {
  mutable next_request_counter : int;
  mutable thread_settings_update_supported : bool;
  mutable pending_side_skills_refresh : string option;
  mutable automatic_name_writes : (string * bool ref) list;
  mutable side_chat_fork_names : string list;
  request_handle_is_cloud : bool;
  has_connection_owner : bool;
  mutable requests : (string * (string * string) list) list;
}

let session_new ~request_handle_is_cloud ~has_connection_owner =
  { next_request_counter = 0;
    thread_settings_update_supported = true;
    pending_side_skills_refresh = None;
    automatic_name_writes = [];
    side_chat_fork_names = [];
    request_handle_is_cloud;
    has_connection_owner;
    requests = [] }

let next_request_id session =
  session.next_request_counter <- session.next_request_counter + 1;
  "req-" ^ string_of_int session.next_request_counter

(* Typed request hook: Ok payload or Error (is_server_error,
   message). *)
type transport =
  string -> (string * string) list -> (string, bool * string) result

let request session transport method_name params wrap_message =
  let _request_id = next_request_id session in
  session.requests <- session.requests @ [ (method_name, params) ];
  match transport method_name params with
  | Ok payload -> Ok payload
  | Error (_, message) -> Error (wrap_message ^ ": " ^ message)

let thread_settings_update session transport params
    ~is_method_unsupported =
  if not session.thread_settings_update_supported then Ok false
  else
    let _request_id = next_request_id session in
    session.requests <-
      session.requests @ [ ("thread/settings/update", params) ];
    match transport "thread/settings/update" params with
    | Ok _ -> Ok true
    | Error (true, message) when is_method_unsupported message ->
        (* Older remote app servers can reject this
           experimental method as method-not-found,
           experimental-capability-gated, or an unknown
           request variant.  Treat those as a session-level
           capability downgrade so local TUI setting changes
           stay best-effort. *)
        session.thread_settings_update_supported <- false;
        Ok false
    | Error (_, message) ->
        Error ("thread/settings/update failed in TUI: " ^ message)

let thread_inject_items session transport thread_id items
    ~encode_item =
  let rec encode acc = function
    | [] -> Ok (List.rev acc)
    | item :: rest -> (
        match encode_item item with
        | Ok encoded -> encode (encoded :: acc) rest
        | Error _ ->
            Error "failed to encode thread/inject_items payload")
  in
  match encode [] items with
  | Error e -> Error e
  | Ok encoded ->
      request session transport "thread/inject_items"
        [ ("thread_id", thread_id);
          ("items", String.concat "," encoded) ]
        "thread/inject_items failed during TUI side conversation \
         setup"

let thread_prepare_approved_plan session transport params =
  request session transport "thread/prepareApprovedPlan" params
    "thread/prepareApprovedPlan failed in TUI"

type turn_start_input = {
  turn_thread_id : string;
  turn_trigger : string;
  client_user_message_id : string;
  turn_items : string list;
  turn_cwd : string;
  approval_policy : string option;
  approvals_reviewer : string option;
  model : string;
  effort : string option;
  summary : string option;
  service_tier : string option option;
  collaboration_mode : string option;
  output_schema : string option;
  cyber_access_program : string option;
  settings_owner_is_client : bool;
  cloud_selection : (string * string) list option;
  permissions_override : (string option * string option, string) result;
}

let turn_start session transport input =
  let params =
    [ ("thread_id", input.turn_thread_id);
      ("turn_trigger", input.turn_trigger);
      ("client_user_message_id", input.client_user_message_id);
      ("input", String.concat "," input.turn_items) ]
    @ (match input.output_schema with
       | Some schema -> [ ("output_schema", schema) ]
       | None -> [])
    @ (match input.cyber_access_program with
       | Some program -> [ ("cyber_access_program", program) ]
       | None -> [])
  in
  let params_result =
    if input.settings_owner_is_client then
      match input.permissions_override with
      | Error e -> Error e
      | Ok (sandbox_policy, permissions) ->
          (* Even an unchanged cwd would reset the thread's
             selected environments. *)
          Ok
            (params
             @ (match input.approval_policy with
                | Some v -> [ ("approval_policy", v) ]
                | None -> [])
             @ (match input.approvals_reviewer with
                | Some v -> [ ("approvals_reviewer", v) ]
                | None -> [])
             @ (match sandbox_policy with
                | Some v -> [ ("sandbox_policy", v) ]
                | None -> [])
             @ (match permissions with
                | Some v -> [ ("permissions", v) ]
                | None -> [])
             @ [ ("model", input.model) ]
             @ (match input.service_tier with
                | Some (Some v) -> [ ("service_tier", v) ]
                | Some None -> [ ("service_tier", "null") ]
                | None -> [])
             @ (match input.effort with
                | Some v -> [ ("effort", v) ]
                | None -> [])
             @ (match input.summary with
                | Some v -> [ ("summary", v) ]
                | None -> [])
             @ (match input.collaboration_mode with
                | Some v -> [ ("collaboration_mode", v) ]
                | None -> []))
    else
      Ok
        (params
         @ (match input.cloud_selection with
            | Some selection -> selection
            | None -> []))
  in
  match params_result with
  | Error e -> Error e
  | Ok params ->
      request session transport "turn/start" params
        "turn/start failed in TUI"

let turn_interrupt session transport thread_id turn_id =
  request session transport "turn/interrupt"
    [ ("thread_id", thread_id); ("turn_id", turn_id) ]
    "turn/interrupt failed in TUI"

let startup_interrupt session transport thread_id =
  turn_interrupt session transport thread_id ""

let turn_steer session transport thread_id turn_id
    client_user_message_id items =
  request session transport "turn/steer"
    [ ("thread_id", thread_id);
      ("client_user_message_id", client_user_message_id);
      ("input", String.concat "," items);
      ("expected_turn_id", turn_id) ]
    "turn/steer failed in TUI"

(* ---- automatic thread naming ---- *)

type automatic_thread_name = {
  writer_thread_id : string;
  writer_expected_name : string option;
}

let automatic_thread_name_writer session thread_id expected_name =
  (* Retain gates still referenced elsewhere (strong count
     > 1 upstream); here, gates marked held. *)
  session.automatic_name_writes <-
    List.filter (fun (_, held) -> !held) session.automatic_name_writes;
  (match List.assoc_opt thread_id session.automatic_name_writes with
   | Some _ -> ()
   | None ->
       session.automatic_name_writes <-
         session.automatic_name_writes @ [ (thread_id, ref true) ]);
  { writer_thread_id = thread_id;
    writer_expected_name = expected_name }

let retire_automatic_name session thread_id =
  match List.assoc_opt thread_id session.automatic_name_writes with
  | None -> None
  | Some gate ->
      session.automatic_name_writes <-
        List.remove_assoc thread_id session.automatic_name_writes;
      Some
        (fun () ->
          (* Acquire then close the gate. *)
          gate := false)

let thread_set_name session transport ~gate_available thread_id name =
  let gate = List.assoc_opt thread_id session.automatic_name_writes in
  let acquire_result =
    match gate with
    | Some _ when session.request_handle_is_cloud ->
        (* The UI awaits manual renames.  Never hold it up
           behind a native Cloud RPC. *)
        if gate_available then Ok ()
        else
          Error
            "An automatic title is still being saved. Try \
             renaming the thread again."
    | Some _ | None -> Ok ()
  in
  match acquire_result with
  | Error e -> Error e
  | Ok () -> (
      match
        request session transport "thread/name/set"
          [ ("thread_id", thread_id); ("name", name) ]
          "thread/name/set failed in TUI"
      with
      | Error e -> Error e
      | Ok _ ->
          session.side_chat_fork_names <-
            List.filter
              (fun id -> id <> thread_id)
              session.side_chat_fork_names;
          (match gate with
           | Some gate ->
               gate := false;
               session.automatic_name_writes <-
                 List.remove_assoc thread_id
                   session.automatic_name_writes
           | None -> ());
          Ok ())

(* ---- goals ---- *)

let thread_goal_get session transport thread_id =
  request session transport "thread/goal/get"
    [ ("thread_id", thread_id) ] "thread/goal/get failed in TUI"

let thread_goal_set session transport thread_id objective status
    token_budget =
  request session transport "thread/goal/set"
    ([ ("origin", "user"); ("thread_id", thread_id) ]
     @ (match objective with
        | Some v -> [ ("objective", v) ]
        | None -> [])
     @ (match status with Some v -> [ ("status", v) ] | None -> [])
     @ (match token_budget with
        | Some (Some v) -> [ ("token_budget", string_of_int v) ]
        | Some None -> [ ("token_budget", "null") ]
        | None -> []))
    "thread/goal/set failed in TUI"

let thread_goal_clear session transport thread_id =
  request session transport "thread/goal/clear"
    [ ("origin", "user"); ("thread_id", thread_id) ]
    "thread/goal/clear failed in TUI"

(* ---- misc thread methods ---- *)

let thread_unsubscribe session transport thread_id =
  request session transport "thread/unsubscribe"
    [ ("thread_id", thread_id) ]
    "thread/unsubscribe failed in TUI"

let blank_unsubscribe session thread_id =
  ignore session;
  { unsubscribe_thread_id = thread_id }

let thread_compact_start session transport thread_id =
  request session transport "thread/compact/start"
    [ ("thread_id", thread_id) ]
    "thread/compact/start failed in TUI"

let thread_shell_command session transport thread_id command =
  request session transport "thread/shellCommand"
    [ ("thread_id", thread_id); ("command", command) ]
    "thread/shellCommand failed in TUI"

let thread_approve_guardian_denied_action session transport
    ~serialize_event thread_id event =
  match serialize_event event with
  | Error _ -> Error "failed to serialize Auto Review denial event"
  | Ok serialized ->
      request session transport "thread/approveGuardianDeniedAction"
        [ ("thread_id", thread_id); ("event", serialized) ]
        "thread/approveGuardianDeniedAction failed in TUI"

let thread_background_terminals_clean session transport thread_id =
  request session transport "thread/backgroundTerminals/clean"
    [ ("thread_id", thread_id) ]
    "thread/backgroundTerminals/clean failed in TUI"

let review_start session transport thread_id target =
  request session transport "review/start"
    [ ("thread_id", thread_id); ("target", target);
      ("delivery", "inline") ]
    "review/start failed in TUI"

let skills_list session transport params =
  session.pending_side_skills_refresh <- None;
  request session transport "skills/list" params
    "skills/list failed in TUI"

let resolve_server_request session ~resolve request_id result =
  if not session.has_connection_owner then
    Error "request-only session cannot resolve server requests"
  else resolve request_id result

(* ---- thread start orchestration ---- *)

let confirm_added_directories ~runtime_workspace_roots additions =
  let rec go = function
    | [] -> Ok ()
    | path :: rest ->
        if List.mem path runtime_workspace_roots then go rest
        else
          Error
            (Printf.sprintf
               "The app server did not confirm --add-dir %s." path)
  in
  go additions

type start_thread_host = {
  persistent_available : bool;
  settings_owner_is_client : bool;
  daybreak_enabled : bool;
  ephemeral : bool;
  embedded_mode : bool;
  additional_dirs : string list;
  runtime_workspace_roots : string list;
}

let start_thread_with_request_handle state host ~build_params
    ~request_thread_start ~decode_cwd ~started_from_response =
  let params = build_params () in
  let params =
    if host.persistent_available then
      params @ [ ("goals", "disabled") ]
    else params
  in
  let params =
    if host.settings_owner_is_client then
      params
      @ (if host.daybreak_enabled && not host.ephemeral then
           [ ("daybreak_enabled", "true") ]
         else [])
    else params
  in
  match request_thread_start params with
  | Error err ->
      Error ("thread/start failed during TUI bootstrap: " ^ err)
  | Ok response -> (
      match decode_cwd response with
      | Error e -> Error e
      | Ok cwd -> (
          match started_from_response response cwd with
          | Error e -> Error e
          | Ok started ->
              if host.embedded_mode then
                match
                  confirm_added_directories
                    ~runtime_workspace_roots:
                      host.runtime_workspace_roots
                    host.additional_dirs
                with
                | Error e -> Error e
                | Ok () -> Ok started
              else Ok started))
  |> fun result ->
  ignore state;
  result

(* ---- display helpers ---- *)

let workspace_display name routing_account_id =
  let name =
    match name with
    | None -> None
    | Some name ->
        (* Rust str::trim (Unicode White_Space), not
           OCaml String.trim (ASCII only), matching
           app_server_session.rs workspace_display. *)
        let trimmed =
          Codex_markdown_table_render.trim_whitespace name
        in
        let has_control =
          String.exists (fun c -> Char.code c < 32) trimmed
        in
        if trimmed = "" || has_control then None else Some trimmed
  in
  match (name, routing_account_id) with
  | Some name, Some id -> Some (Printf.sprintf "%s (%s)" name id)
  | Some name, None -> Some name
  | None, id -> id

type status_account_display =
  | Display_api_key
  | Display_chatgpt of string option (* plan *)

let status_account_display_from_auth_mode auth_mode plan_type =
  match auth_mode with
  | Some "api_key" -> Some Display_api_key
  | Some ("chatgpt" | "chatgpt_auth_tokens" | "agent_identity"
         | "personal_access_token") ->
      Some (Display_chatgpt plan_type)
  | _ -> None

type api_model = {
  api_id : string;
  api_model : string;
  api_display_name : string;
  api_description : string;
  api_hidden : bool;
  api_is_default : bool;
  api_upgrade : string option;
  api_default_reasoning_effort : string option;
  api_supported_efforts : (string * string) list;
  api_service_tiers : (string * string * string) list;
  api_default_service_tier : string option;
  api_availability_nux : string option;
}

type model_preset = {
  preset_id : string;
  preset_model : string;
  preset_display_name : string;
  preset_description : string;
  preset_supports_personality : bool;
  preset_is_default : bool;
  preset_show_in_picker : bool;
  preset_supported_in_api : bool;
  preset_upgrade_id : string option;
  preset_availability_nux : string option;
}

let model_preset_from_api_model ~format_display_name model =
  { preset_id = model.api_id;
    preset_model = model.api_model;
    preset_display_name = format_display_name model.api_display_name;
    preset_description = model.api_description;
    preset_supports_personality = false;
    preset_is_default = model.api_is_default;
    preset_show_in_picker = not model.api_hidden;
    (* model/list already returns models filtered for the
       active client/auth context. *)
    preset_supported_in_api = true;
    preset_upgrade_id = model.api_upgrade;
    preset_availability_nux = model.api_availability_nux }

(* ---- permission profile projection ---- *)

let approvals_reviewer_override_from_config reviewer = Some reviewer

let remove_permission_config_overrides overrides =
  match overrides with
  | None -> None
  | Some entries ->
      let kept =
        List.filter
          (fun (key, _) ->
            not
              (List.mem key
                 [ "default_permissions"; "permissions"; "network";
                   "sandbox_workspace_write" ]))
          entries
      in
      if kept = [] then None else Some kept

type permission_profile =
  | Profile_disabled
  | Profile_external
  | Profile_managed of {
      full_disk_write : bool;
      can_write_cwd : bool;
      network_enabled : bool;
      any_write_entry : bool;
    }

type sandbox_mode =
  | Sandbox_read_only
  | Sandbox_workspace_write
  | Sandbox_danger_full_access

let sandbox_mode_from_permission_profile profile =
  match profile with
  | Profile_disabled -> Some Sandbox_danger_full_access
  | Profile_external -> None
  | Profile_managed managed ->
      if managed.full_disk_write then
        if managed.network_enabled then
          Some Sandbox_danger_full_access
        else None
      else if managed.can_write_cwd then
        Some Sandbox_workspace_write
      else Some Sandbox_read_only

let permission_profile_is_safely_represented_by_sandbox_mode
    ~network_equal ~fs_equivalent profile =
  match sandbox_mode_from_permission_profile profile with
  | None -> false
  | Some mode -> network_equal mode && fs_equivalent mode

let permission_profile_id_from_active_profile active_id = active_id

type thread_params_mode = Mode_embedded | Mode_remote | Mode_cloud

let settings_owner_is_server = function
  | Mode_cloud -> true
  | Mode_embedded | Mode_remote -> false

let permissions_selection_from_config mode launch_profile_id =
  if mode = Mode_remote then None else launch_profile_id

let reasoning_summary_from_config ~configured_summary
    ~provider_is_openai =
  match configured_summary with
  | Some summary -> Some summary
  | None -> if provider_is_openai then Some "auto" else None

let apply_prewarm_reasoning_summary params ~is_in_process
    ~configured_summary ~summary_from_config =
  if is_in_process && configured_summary = None then
    match summary_from_config with
    | Some summary ->
        params @ [ ("model_reasoning_summary", summary) ]
    | None -> params
  else params

let thread_cwd_from_config mode ~config_cwd ~remote_cwd_override =
  match mode with
  | Mode_embedded -> Some config_cwd
  | Mode_remote | Mode_cloud -> remote_cwd_override

(* ---- start/resume/fork params ---- *)

type launch_config = {
  launch_model : string option;
  launch_service_tier : string option;
  config_model_provider : string option;
  config_cwd : string;
  workspace_roots : string list option;
  approval_policy : string;
  approvals_reviewer : string;
  ephemeral : bool;
  developer_instructions : string option;
  base_instructions : string option;
  base_instructions_from_model : bool;
  effective_profile : permission_profile;
  launch_profile_id : string option;
  config_overrides : (string * string) list option;
}

type thread_params = (string * string) list

let opt_field name = function
  | Some value -> [ (name, value) ]
  | None -> []

let sandbox_name = function
  | Sandbox_read_only -> "read-only"
  | Sandbox_workspace_write -> "workspace-write"
  | Sandbox_danger_full_access -> "danger-full-access"

let sandbox_and_permissions config mode =
  match permissions_selection_from_config mode config.launch_profile_id with
  | Some name -> (None, Some name)
  | None ->
      (sandbox_mode_from_permission_profile config.effective_profile,
       None)

let thread_start_params_with_reviewer config mode
    ~remote_cwd_override ~session_start_source ~sandbox_choice
    ~approval_policy_choice ~reviewer_choice =
  if settings_owner_is_server mode then
    [ ("service_name", "codex_cloud") ]
    @ opt_field "model" config.launch_model
  else
    let sandbox, permissions =
      match sandbox_choice with
      | `Server -> (None, None)
      | `Mode mode -> (Some mode, None)
      | `Profile name -> (None, Some name)
      | `Resolved_config -> sandbox_and_permissions config mode
    in
    opt_field "model" config.launch_model
    @ opt_field "model_provider" config.config_model_provider
    @ opt_field "service_tier" config.launch_service_tier
    @ opt_field "cwd"
        (thread_cwd_from_config mode ~config_cwd:config.config_cwd
           ~remote_cwd_override)
    @ (match config.workspace_roots with
       | Some roots ->
           [ ("runtime_workspace_roots", String.concat "," roots) ]
       | None -> [])
    @ opt_field "approval_policy" approval_policy_choice
    @ opt_field "approvals_reviewer" reviewer_choice
    @ opt_field "sandbox"
        (Option.map sandbox_name sandbox)
    @ opt_field "permissions" permissions
    @ (match config.config_overrides with
       | Some overrides -> overrides
       | None -> [])
    @ [ ("ephemeral", string_of_bool config.ephemeral) ]
    @ (if not config.ephemeral then
         [ ("history_mode", "paginated") ]
       else [])
    @ opt_field "session_start_source" session_start_source
    @ [ ("thread_source", "user") ]
    @ opt_field "developer_instructions"
        config.developer_instructions

let thread_start_params_from_config config mode ~remote_cwd_override
    ~session_start_source =
  thread_start_params_with_reviewer config mode ~remote_cwd_override
    ~session_start_source ~sandbox_choice:`Resolved_config
    ~approval_policy_choice:(Some config.approval_policy)
    ~reviewer_choice:
      (approvals_reviewer_override_from_config
         config.approvals_reviewer)

type resume_model_settings =
  | Resume_launch of string option * string option
  | Resume_restore_from_thread
  | Resume_navigate
  | Resume_preserve_existing
  | Resume_reconnect
  | Resume_preserve_side_conversation

let thread_resume_params_from_config config mode thread_id
    ~remote_cwd_override ~model_settings
    ~permission_overrides:(override_policy, override_reviewer,
                           override_profile, override_roots) =
  if settings_owner_is_server mode
     || (match model_settings with
         | Resume_navigate | Resume_preserve_existing
         | Resume_reconnect | Resume_preserve_side_conversation ->
             true
         | _ -> false)
  then
    [ ("thread_id", thread_id) ]
    @ (if model_settings = Resume_navigate && mode = Mode_embedded
       then [ ("cwd", config.config_cwd) ]
       else [])
    @ (if model_settings = Resume_preserve_side_conversation then
         opt_field "developer_instructions"
           config.developer_instructions
       else [])
  else
    let permissions =
      permissions_selection_from_config mode config.launch_profile_id
    in
    let sandbox =
      if permissions = None then
        sandbox_mode_from_permission_profile config.effective_profile
      else None
    in
    let model, provider, _effort =
      match model_settings with
      | Resume_launch (model, effort) ->
          (model, config.config_model_provider, effort)
      | _ -> (None, None, None)
    in
    let params =
      [ ("thread_id", thread_id) ]
      @ opt_field "model" model
      @ opt_field "model_provider" provider
      @ opt_field "service_tier" config.launch_service_tier
      @ opt_field "cwd"
          (thread_cwd_from_config mode
             ~config_cwd:config.config_cwd ~remote_cwd_override)
      @ (match config.workspace_roots with
         | Some roots ->
             [ ("runtime_workspace_roots", String.concat "," roots) ]
         | None -> [])
      @ [ ("approval_policy", config.approval_policy);
          ("approvals_reviewer", config.approvals_reviewer) ]
      @ opt_field "sandbox" (Option.map sandbox_name sandbox)
      @ opt_field "permissions" permissions
      @ opt_field "developer_instructions"
          config.developer_instructions
    in
    let drop names params =
      List.filter (fun (key, _) -> not (List.mem key names)) params
    in
    let params =
      if mode = Mode_remote || not override_policy then
        drop [ "approval_policy" ] params
      else params
    in
    let params =
      if mode = Mode_remote || not override_reviewer then
        drop [ "approvals_reviewer" ] params
      else params
    in
    let params =
      if mode = Mode_remote || not override_profile then
        drop [ "sandbox"; "permissions" ] params
      else params
    in
    if not override_roots then
      drop [ "runtime_workspace_roots" ] params
    else params

let thread_fork_params_from_config config mode thread_id
    ~remote_cwd_override =
  let permissions =
    permissions_selection_from_config mode config.launch_profile_id
  in
  let sandbox =
    if permissions = None then
      sandbox_mode_from_permission_profile config.effective_profile
    else None
  in
  [ ("thread_id", thread_id) ]
  @ opt_field "model" config.launch_model
  @ opt_field "model_provider" config.config_model_provider
  @ opt_field "service_tier" config.launch_service_tier
  @ opt_field "cwd"
      (thread_cwd_from_config mode ~config_cwd:config.config_cwd
         ~remote_cwd_override)
  @ (match config.workspace_roots with
     | Some roots ->
         [ ("runtime_workspace_roots", String.concat "," roots) ]
     | None -> [])
  @ [ ("approval_policy", config.approval_policy);
      ("approvals_reviewer", config.approvals_reviewer) ]
  @ opt_field "sandbox" (Option.map sandbox_name sandbox)
  @ opt_field "permissions" permissions
  @ opt_field "base_instructions"
      (if config.base_instructions_from_model then None
       else config.base_instructions)
  @ opt_field "developer_instructions" config.developer_instructions
  @ [ ("ephemeral", string_of_bool config.ephemeral);
      ("thread_source", "user") ]

(* inherit_thread_start_settings *)
type resume_source = {
  source_model : string;
  source_service_tier : string option;
  source_workspace_roots : string list;
  source_approval_policy : string;
  source_approvals_reviewer : string;
  source_active_profile_id : string option;
  source_profile : permission_profile;
  source_sandbox_policy : string;
}

let inherit_thread_start_settings source =
  let base =
    [ ("model", source.source_model) ]
    @ opt_field "service_tier" source.source_service_tier
    @ [ ("runtime_workspace_roots",
         String.concat "," source.source_workspace_roots);
        ("approval_policy", source.source_approval_policy);
        ("approvals_reviewer", source.source_approvals_reviewer) ]
  in
  match source.source_active_profile_id with
  | Some profile_id ->
      Ok (base @ [ ("permissions", profile_id) ], [])
  | None -> (
      match source.source_profile with
      | Profile_disabled ->
          Ok
            ( base
              @ [ ("sandbox", sandbox_name Sandbox_danger_full_access) ],
              [ ("sandbox_policy", source.source_sandbox_policy) ] )
      | Profile_managed managed ->
          let mode =
            if managed.any_write_entry then Sandbox_workspace_write
            else Sandbox_read_only
          in
          Ok
            ( base @ [ ("sandbox", sandbox_name mode) ],
              (* Forward the server's writable roots in their
                 original path convention. *)
              [ ("sandbox_policy", source.source_sandbox_policy) ] )
      | Profile_external ->
          Error
            "Cannot inherit an external sandbox without a \
             permission profile")

let thread_started_with_read_only_sandbox sandbox_policy_kind =
  sandbox_policy_kind = "read_only"

(* ---- started thread / session state ---- *)

type thread_session_state = {
  session_thread_id : string;
  session_forked_from_id : string option;
  session_thread_name : string option;
  session_model : string;
  session_model_provider : string;
  session_service_tier : string option;
  session_approval_policy : string;
  session_approvals_reviewer : string;
  session_cwd : string;
  session_workspace_roots : string list;
  session_reasoning_effort : string option;
  mutable session_daybreak_enabled : bool;
  mutable session_collaboration_mode : string option;
  session_block_directory_fork : bool;
  session_read_only_history : bool;
  session_thread_settings_confirmed : bool;
}

type started_thread = {
  started_session : thread_session_state;
  started_turns : string list;
  started_blocks_direct_input : bool;
  mutable started_task_tools_available : bool;
}

let reported_workspace_roots ~environments ~roots =
  match environments with
  | Some envs when List.length envs > 1 -> (
      match
        List.find_opt (fun (id, _) -> id = "local") envs
      with
      | Some (_, env_roots) -> env_roots
      | None -> roots)
  | _ -> roots

let decode_workspace_roots ~decode_absolute ~decode_uri roots
    local_start =
  let rec go acc = function
    | [] -> Ok (List.rev acc)
    | root :: rest ->
        let is_absolute =
          String.length root > 0 && root.[0] = '/'
        in
        (* Native conversion preserves tabs and newlines that
           URL parsing would strip. *)
        let decoded =
          if local_start && is_absolute then decode_absolute root
          else decode_uri root
        in
        (match decoded with
         | Ok value -> go (value :: acc) rest
         | Error e -> Error e)
  in
  go [] roots

let decode_thread_cwd ~to_path_uri ~try_from cwd convention =
  match convention with
  | Some convention -> to_path_uri cwd convention
  | None -> try_from cwd

let thread_session_state_from_thread_response ~parse_thread_id
    ~thread_id ~forked_from_id ~thread_name ~model ~model_provider
    ~service_tier ~approval_policy ~approvals_reviewer ~cwd
    ~workspace_roots ~reasoning_effort =
  match parse_thread_id thread_id with
  | Error err ->
      Error
        (Printf.sprintf "thread id `%s` is invalid: %s" thread_id
           err)
  | Ok parsed_id -> (
      let forked_result =
        match forked_from_id with
        | None -> Ok None
        | Some id -> (
            match parse_thread_id id with
            | Ok parsed -> Ok (Some parsed)
            | Error err ->
                Error ("forked_from_id is invalid: " ^ err))
      in
      match forked_result with
      | Error e -> Error e
      | Ok forked ->
          Ok
            { session_thread_id = parsed_id;
              session_forked_from_id = forked;
              session_thread_name = thread_name;
              session_model = model;
              session_model_provider = model_provider;
              session_service_tier = service_tier;
              session_approval_policy = approval_policy;
              session_approvals_reviewer = approvals_reviewer;
              session_cwd = cwd;
              session_workspace_roots = workspace_roots;
              session_reasoning_effort = reasoning_effort;
              session_daybreak_enabled = false;
              session_collaboration_mode = None;
              session_block_directory_fork = false;
              session_read_only_history = false;
              (* Embedded execution settings can differ from
                 the server's confirmed profile. *)
              session_thread_settings_confirmed = true })

let started_thread_from_start_response ~blocks_direct_input
    ~session_result ~turns =
  match session_result with
  | Error e -> Error e
  | Ok session ->
      Ok
        { started_session = session; started_turns = turns;
          started_blocks_direct_input = blocks_direct_input;
          started_task_tools_available = false }

let started_thread_from_resume_response ~blocks_direct_input
    ~session_result ~turns ~history_legacy
    ~turns_backwards_cursor ~thread_active =
  (* Replay and interrupt routing both infer the active turn
     from hydrated history.  Match the server's
     interrupted-turn fallback when that history outlives the
     task. *)
  let turns =
    if (history_legacy || turns_backwards_cursor)
       && not thread_active
    then
      List.map
        (fun (id, status) ->
          ( id,
            if status = "in_progress" then "interrupted" else status ))
        turns
    else turns
  in
  match session_result with
  | Error e -> Error e
  | Ok session ->
      Ok
        { started_session = session;
          started_turns = List.map fst turns;
          started_blocks_direct_input = blocks_direct_input;
          started_task_tools_available = false }

let started_thread_from_fork_response =
  started_thread_from_start_response

let thread_session_state_from_thread_start_response
    ~session_result ~config_has_denied_read_restrictions
    ~thread_daybreak_enabled ~thread_ephemeral
    ~config_daybreak_enabled =
  match session_result with
  | Error e -> Error e
  | Ok session ->
      let session =
        if config_has_denied_read_restrictions then
          (* Even a confirmed built-in profile can inherit
             managed read denials. *)
          { session with session_block_directory_fork = true }
        else session
      in
      session.session_daybreak_enabled <-
        (match thread_daybreak_enabled with
         | Some enabled -> enabled
         | None -> thread_ephemeral && config_daybreak_enabled);
      Ok session

let thread_session_from_resume_response ~session_result
    ~collaboration_mode ~thread_daybreak_enabled =
  match session_result with
  | Error e -> Error e
  | Ok session ->
      session.session_collaboration_mode <- collaboration_mode;
      session.session_daybreak_enabled <-
        Option.value thread_daybreak_enabled ~default:false;
      Ok session

let thread_session_state_from_thread_fork_response ~session_result
    ~thread_daybreak_enabled =
  match session_result with
  | Error e -> Error e
  | Ok session ->
      session.session_daybreak_enabled <-
        Option.value thread_daybreak_enabled ~default:false;
      Ok session

(* ---- rate limit snapshots ---- *)

let app_server_rate_limit_snapshots primary by_limit_id =
  let primary_limit_id = fst primary in
  primary
  :: (match by_limit_id with
      | None -> []
      | Some entries ->
          List.filter_map
            (fun (limit_id, snapshot) ->
              if
                (match primary_limit_id with
                 | Some primary_id ->
                     primary_id = limit_id
                     || Some primary_id = fst snapshot
                 | None -> false)
              then None
              else Some snapshot)
            entries)
