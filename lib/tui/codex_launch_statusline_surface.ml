(* Model-welcome launch gates + provider statusline state
   projection surface.
   Upstream: app/model_welcome/launch.rs (16) and
   chatwidget/statusline_state.rs (16) non-test residual
   bodies at 52baeae.  Config/catalog/account facts are
   explicit inputs; gate order and wording follow upstream.
   ococ overlap: none named; launch policy is codex. *)

let astra = "gpt-6.3-astra"
let target = astra
let sol = "gpt-6.2-sol"
let plan_effort = "plan_mode_reasoning_effort"
let settings_keys = [ "model"; "model_reasoning_effort"; plan_effort ]
let openai_provider_id = "openai"

let consumer_or_business plan =
  (* plan: team-like flag folded into the tag by the host. *)
  List.mem plan
    [ "team_like"; "free"; "go"; "plus"; "pro"; "pro_lite"; "pro_max";
      "business" ]

type model_preset = {
  preset_model : string;
  show_in_picker : bool;
  model_specialty : string option;
  supported_reasoning_efforts : string list;
  default_reasoning_effort : string;
  is_default : bool;
}

let visible models id ~superseded =
  if id = astra && superseded then None
  else
    List.find_opt
      (fun m ->
        m.show_in_picker && m.preset_model = id
        && m.model_specialty = None)
      models

let supported preset effort =
  List.mem effort preset.supported_reasoning_efforts

let same_effort models source effort target_preset =
  let previous =
    List.find_opt (fun m -> m.preset_model = source) models
  in
  match previous with
  | Some m when m.model_specialty <> None -> None
  | _ ->
      let effort =
        match effort with
        | Some _ as e -> e
        | None -> (
            match previous with
            | None -> None
            | Some previous ->
                let default = previous.default_reasoning_effort in
                if default = "max" || default = "ultra" then None
                else Some default)
      in
      (match effort with
       | Some effort when supported target_preset effort -> Some effort
       | _ -> None)

let skipped_upgrade models model ~older_astra ~superseded =
  if older_astra model && visible models astra ~superseded <> None then
    Some astra
  else None

type config_layer = {
  layer_kind : string; (* user|session_flags|project|other *)
  layer_profile : string option;
  layer_keys : string list; (* dotted keys present *)
}

type user_defaults_facts = {
  model_provider_id : string;
  provider_is_openai : bool;
  provider_base_url : string option;
  model_catalog_present : bool;
  auto_review_required_for_astra : bool;
  managed_new_thread_model : bool;
  managed_new_thread_effort : bool;
  managed_present : bool;
  layers : config_layer list;
}

let has_key layer key = List.mem key layer.layer_keys

let user_defaults facts save ~older_astra =
  let opt_out =
    match save with Some save -> older_astra save | None -> false
  in
  facts.model_provider_id = openai_provider_id
  && facts.provider_is_openai && facts.provider_base_url = None
  && not facts.model_catalog_present
  && not facts.auto_review_required_for_astra
  && not (facts.managed_new_thread_model || facts.managed_new_thread_effort)
  && (save <> Some astra || not facts.managed_present)
  && List.for_all
       (fun layer ->
         let temporary () =
           List.exists (has_key layer)
             [ "service_tier"; "notice.fast_default_opt_out";
               "features.fast_mode"; "features.ultrafast_mode";
               "daybreak"; "features.cli_daybreak" ]
         in
         (layer.layer_kind = "user" && layer.layer_profile = None)
         || (opt_out
             && (layer.layer_kind = "session_flags"
                 || layer.layer_kind = "project"))
         || ((not (List.exists (has_key layer) settings_keys))
             && (save <> Some astra || not (temporary ()))))
       facts.layers

type new_thread_facts = {
  plan : string option;
  plan_is_workspace_account : bool;
  pinned_model : bool;
  pinned_effort : bool;
  user_defaults_ok : bool;
  config_model : string option;
  config_effort : string option;
  plan_mode_effort : string option;
  declined_old : bool;
  compatible : bool;
  light_effort : string option;
}

(* Returns (target model, effort) to stage, if any. *)
let new_thread models facts ~older_astra ~superseded =
  let plan =
    match facts.plan with
    | Some plan
      when consumer_or_business plan || facts.plan_is_workspace_account ->
        Some plan
    | _ -> None
  in
  match (plan, visible models astra ~superseded) with
  | Some plan, Some astra_preset ->
      if facts.pinned_model || facts.pinned_effort
         || not facts.user_defaults_ok
      then None
      else
        let selected =
          match facts.config_model with
          | Some old when older_astra old && not facts.declined_old ->
              Option.map
                (fun effort -> (astra_preset, effort))
                (same_effort models old facts.config_effort astra_preset)
          | Some _ -> None
          | None when consumer_or_business plan ->
              let effort =
                match facts.config_effort with
                | Some _ as e -> e
                | None -> facts.light_effort
              in
              Option.map (fun effort -> (astra_preset, effort)) effort
          | None ->
              Option.map
                (fun m ->
                  ( m,
                    Option.value facts.config_effort ~default:"medium" ))
                (visible models sol ~superseded)
        in
        (match selected with
         | Some (target_preset, effort)
           when facts.compatible && supported target_preset effort
                && (match facts.plan_mode_effort with
                    | None -> true
                    | Some p -> supported target_preset p) ->
             Some (target_preset.preset_model, effort)
         | _ -> None)
  | _ -> None

let previously_upgraded_limit = 16 * 1024 * 1024

(* History scan over rollout lines; parse facts are host hooks. *)
let previously_upgraded ~is_file ~len ~history ~head_ok ~applied_models =
  if (not is_file) || len >= previously_upgraded_limit then None
  else
    match history with
    | None -> None
    | Some history ->
        if String.length history = previously_upgraded_limit
           || not (String.ends_with ~suffix:"\n" history)
        then None
        else if not head_ok then None
        else Some (List.exists (fun model -> model = astra) applied_models)

type effective_config_facts = {
  provider : string option;
  custom_openai_base_url : bool;
  custom_model_catalog_json : bool;
  layers :
    (bool * string * string option * string list) list option;
    (* disabled, name type, profile, config keys *)
}

let can_promote facts =
  (match facts.provider with
   | None -> true
   | Some id -> id = openai_provider_id)
  && not (facts.custom_openai_base_url || facts.custom_model_catalog_json)
  && (match facts.layers with
      | None -> false
      | Some layers ->
          List.for_all
            (fun (disabled, name_type, profile, keys) ->
              disabled
              || (name_type = "user" && profile = None)
              || List.for_all
                   (fun key -> not (List.mem key keys))
                   settings_keys)
            layers)

type model_welcome = { blocked : bool; save_pinned : bool }

let refresh_model_policy welcome ~model_upgrades_blocked ~save_pinned
    ~managed_new_thread_defaults_present =
  Option.map
    (fun _ ->
      { blocked = model_upgrades_blocked;
        save_pinned =
          save_pinned || managed_new_thread_defaults_present })
    welcome

type can_choose_facts = {
  thread_params_embedded : bool;
  has_chatgpt_account : bool;
  welcome_blocked : bool;
  catalog_is_default_provider : bool;
  catalog_provider : string option;
  catalog_provider_may_have_changed : bool;
  plan : string option;
  plan_is_workspace_account : bool;
  user_config_profile : string option;
  harness_model : string option;
  harness_service_tier : string option;
  user_defaults_ok : bool;
}

let can_choose_launch_default facts save ~older_astra =
  let decline =
    match save with Some save -> older_astra save | None -> false
  in
  facts.thread_params_embedded && facts.has_chatgpt_account
  && (decline || not facts.welcome_blocked)
  && facts.catalog_is_default_provider
  && facts.catalog_provider = Some openai_provider_id
  && not facts.catalog_provider_may_have_changed
  && (match facts.plan with
      | Some plan ->
          consumer_or_business plan || facts.plan_is_workspace_account
      | None -> false)
  && facts.user_config_profile = None
  && (facts.harness_model = None || decline)
  && (save <> Some astra || facts.harness_service_tier = None)
  && facts.user_defaults_ok

type upgrade_outcome =
  | Upgrade_skip
  | Upgrade_already_tried
  | Upgrade_apply of string (* message on success *)

let upgrade_restored_model ~plan ~composer_empty
    ~thread_settings_update_supported ~candidate ~candidate_save_default
    ~candidate_backend_matches ~declined ~rollout_path_present
    ~history_tried ~live_check_ok ~candidate_name ~apply_succeeded =
  let eligible =
    (match plan with
     | Some plan -> consumer_or_business plan
     | None -> false)
    && composer_empty && thread_settings_update_supported
    && candidate && candidate_save_default && candidate_backend_matches
    && not declined && rollout_path_present
  in
  if not eligible then Upgrade_skip
  else
    match history_tried with
    | None -> Upgrade_skip (* timeout / unreadable *)
    | Some true -> Upgrade_already_tried
    | Some false ->
        if not live_check_ok then Upgrade_skip
        else if apply_succeeded then
          Upgrade_apply
            ("Upgraded this thread to " ^ candidate_name
             ^ ". Use /model to change it.")
        else Upgrade_skip

type save_outcome =
  | Save_saved
  | Save_session_only
  | Save_failed of string

let save_launch_choice ~model ~effort ~plan_effort ~default_effort
    ~build_edits ~persist_result =
  let effort =
    if effort = Some "ultra" then default_effort else effort
  in
  let plan =
    match plan_effort with
    | Some p when p <> "ultra" -> Some p
    | _ -> None
  in
  let edits =
    build_edits model effort
    @ (match plan with
       | Some plan -> [ (plan_effort, plan) ]
       | None -> [])
  in
  match persist_result edits with
  | Save_saved -> `Saved (model, effort, plan)
  | Save_session_only -> `Session_only
  | Save_failed error ->
      `Failed
        ("Changed this thread. Failed to save default model: " ^ error)

(* ---- statusline_state.rs ---- *)

type statusline_state_app = {
  cli_version : string;
  ui_extensions_version : int;
  display_mode : string;
}

type statusline_state_config = {
  statusline_items : string list;
  profile : string option;
}

type statusline_state_workspace = { cwd : string }
type statusline_state_agent = { agent_state : string }

type statusline_state_run_state =
  | Run_starting | Run_ready | Run_working | Run_waiting | Run_thinking

let run_state_label = function
  | Run_starting -> "starting" | Run_ready -> "ready"
  | Run_working -> "working" | Run_waiting -> "waiting"
  | Run_thinking -> "thinking"

type statusline_state_model = {
  access_program : string option;
  display_name : string;
  model_id : string option;
  provider : string;
  reasoning_level : string option;
  service_tier : string option;
  service_tier_display_name : string option;
}

type statusline_state_approval_policy =
  | Policy_untrusted | Policy_on_request | Policy_granular | Policy_never

type statusline_state_approval_reviewer =
  | Reviewer_user | Reviewer_auto_review

type statusline_state_approval = {
  policy : statusline_state_approval_policy;
  reviewer : statusline_state_approval_reviewer;
}

type statusline_state_file_system =
  | Fs_restricted | Fs_unrestricted

type statusline_state_enforcement =
  | Enforcement_managed of {
      file_system : statusline_state_file_system;
      network : string;
    }
  | Enforcement_disabled
  | Enforcement_external of { network : string }

type statusline_state_permissions = {
  permissions_display_name : string;
  profile_id : string option;
  enforcement : statusline_state_enforcement;
}

type statusline_state_thread = {
  thread_id : string;
  thread_name : string option;
  agent : statusline_state_agent;
  model : statusline_state_model;
  workspace : statusline_state_workspace;
  usage : string;
  approval : statusline_state_approval option;
  permissions : statusline_state_permissions option;
}

type statusline_state = {
  account : string;
  app : statusline_state_app;
  config : statusline_state_config;
  thread : statusline_state_thread;
}

let status_line_run_state ~mcp_startup_status_present ~is_task_running
    ~terminal_title_status =
  if mcp_startup_status_present then Run_starting
  else if not is_task_running then Run_ready
  else
    match terminal_title_status with
    | "waiting_for_background_terminal" -> Run_waiting
    | "thinking" -> Run_thinking
    | _ -> Run_working

let provider_statusline_state state ~snapshot_present
    ~live_permissions ~legacy_projection_matches =
  Option.map
    (fun state ->
      if state.thread.permissions = None && snapshot_present
         && live_permissions <> None && legacy_projection_matches
      then
        { state with
          thread = { state.thread with permissions = live_permissions } }
      else state)
    state
