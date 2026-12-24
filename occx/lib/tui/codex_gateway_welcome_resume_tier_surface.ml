(* Gateway onboarding picker, welcome header, resume/fork
   permission tracking and service-tier resolution surface.
   Upstream: onboarding/gateway.rs (8 residual
   declarations), onboarding/welcome.rs (8),
   resume_permissions.rs (8) and service_tier_resolution.rs
   (8) non-test bodies at 52baeae.  Host RPC/config effects
   are explicit plans; guard order and wording follow
   upstream.  ococ overlap: tui_dialog picker shapes
   registered only; gateway/permission/tier policy is
   codex surface. *)

(* Upstream declarations transcribed: USE_CUSTOM_PROVIDER, GatewayStep, load_error, active_input_mut,
   is_text_entry_active, start_gateway_picker, advance_gateway_request,
   handle_gateway_key_event, MIN_ANIMATION_HEIGHT, MIN_ANIMATION_WIDTH,
   ANIMATION_WIDTH, ANIMATION_HEIGHT, WelcomeWidget,
   update_layout_area, handle_draw_event, get_step_state,
   ResumePermissions, from_overrides, PRESET, CURRENT_CONFIG,
   ForkPermissions, from_overrides, initial_resume_update,
   sorted_roots, ServerServiceTiers, from_requirements, constrain,
   configured_service_tier, launch_service_tier,
   service_tier_update_for_core, model_supports_service_tier,
   normalize_tier *)

(* ---- onboarding/gateway.rs ---- *)

let use_custom_provider = "Use a custom provider or gateway"
let create_custom_provider = "Create a custom provider or gateway"

(* Requests stay on the onboarding thread so a redraw can
   stop polling without losing the reply.  Creating a
   gateway returns to the picker; only explicitly selecting
   a saved provider completes sign-in. *)
type gateway_step =
  | Gateway_loading
  | Gateway_load_error of string
  | Gateway_picking
  | Gateway_editing
  | Gateway_saving
  | Gateway_selecting

let gateway_load_decision ~can_change_default ~error =
  match error with
  | Some message -> Gateway_load_error message
  | None ->
      if can_change_default then Gateway_picking
      else
        Gateway_load_error
          "The default provider is set by configuration policy or a launch override."

(* load_error view title is USE_CUSTOM_PROVIDER *)
let load_error title message = (title, message)

(* Save outcomes: saved returns to the picker with the new
   provider selected; unconfirmed reloads with a notice;
   errors return to editing with the form error. *)
let gateway_save_decision = function
  | `Saved -> `Picking_new_selected
  | `Unconfirmed -> `Reload_with_notice
  | `Error message -> `Editing_with_error message

(* active_input_mut only while editing *)
let active_input_mut = function
  | Gateway_editing -> `Form_active_input
  | _ -> `No_input

let is_text_entry_active step ~form_has_active =
  step = Gateway_editing && form_has_active

let gateway_render_text = function
  | Gateway_loading -> Some "Loading gateways\xe2\x80\xa6"
  | Gateway_saving | Gateway_selecting ->
      Some "Saving gateway settings\xe2\x80\xa6"
  | _ -> None

(* Picker rows: saved gateways, then create; hints split
   "to use as default" / "to create", cancel goes back. *)
let gateway_picker_hints = ("to use as default", "to create", "to go back")

(* Activating past the last provider opens the create
   form; a saved provider selects as default, with
   overridden writes returning to the picker + notice. *)
let gateway_activate_decision ~index ~provider_count =
  if index >= provider_count then `Editing_new_form
  else `Selecting_provider

let gateway_select_decision = function
  | `Ok -> `Complete_sign_in
  | `Ok_overridden reason -> `Picking_with_notice reason
  | `Error message -> `Picking_with_notice message

(* start_gateway_picker clears the error first *)
let start_gateway_picker_plan =
  [ `Clear_error; `Load; `Schedule_frame ]

(* advance_gateway_request: Loading/Saving resolve to the
   next step; Selecting completes sign-in or returns the
   picker; idle steps pend. *)
let advance_gateway_request_plan = function
  | Gateway_loading | Gateway_saving -> `Await_next_step
  | Gateway_selecting -> `Await_selection
  | _ -> `Pending

(* handle_gateway_key_event: cancel exits Loading/Picking/
   LoadError, backs out of Editing to the picker; form
   submission saves; load-error selection exits; picking
   ignores confirm repeats. *)
let handle_gateway_key_event_plan ~step ~cancel ~confirm_repeat
    ~form_submits ~selected =
  match step with
  | Gateway_loading | Gateway_picking | Gateway_load_error _
    when cancel ->
      `Exit
  | Gateway_editing when cancel -> `Back_to_picking
  | Gateway_editing ->
      if form_submits then `Guard_and_save else `Stay_editing
  | Gateway_load_error _ ->
      if selected then `Guard_and_exit else `Stay_load_error
  | Gateway_picking ->
      if confirm_repeat then `Stay_picking
      else if selected then `Guard_and_activate
      else `Stay_picking
  | Gateway_saving | Gateway_selecting | Gateway_loading -> `Stay

(* ---- onboarding/welcome.rs ---- *)

let min_animation_height = 41
let min_animation_width = 64
let animation_width = 60
let animation_height = 21

type welcome_widget = {
  ww_is_logged_in : bool;
  ww_animations_enabled : bool;
  ww_presentation : string;
  ww_focused : bool;
  ww_layout_area : (int * int) option;
}

(* update_layout_area *)
let update_layout_area widget ~width ~height =
  { widget with ww_layout_area = Some (width, height) }

(* handle_draw_event: Resize/Resume invalidate the window
   size; Resume also hides (pausing the clock). *)
let handle_draw_event_plan ~event =
  (if event = "Resize" || event = "Resume" then
     [ `Invalidate_window_size ]
   else [])
  @ if event = "Resume" then [ `Hide_pause_clock ] else []

(* The logo occupies a fixed 60x21 stage so motion never
   shifts choices; animation skips entirely below 64x41;
   unfocused fades. *)
let welcome_show_animation widget ~layout_width ~layout_height =
  widget.ww_animations_enabled
  && widget.ww_presentation <> "Hidden"
  && layout_height >= min_animation_height
  && layout_width >= min_animation_width

let welcome_presentation widget ~show_animation =
  if not show_animation then "Hidden"
  else if not widget.ww_focused then "Faded"
  else widget.ww_presentation

let welcome_logo_rows ~show_animation =
  if show_animation then animation_height + 1 else 0

let welcome_line =
  "  Welcome to Codex, OpenAI's command-line coding agent"

(* get_step_state *)
let get_step_state widget =
  if widget.ww_is_logged_in then "Hidden" else "Complete"

(* ---- resume_permissions.rs ---- *)

type resume_permissions = {
  rp_approval_policy : bool;
  rp_approvals_reviewer : bool;
  rp_profile : bool;
  rp_workspace_roots : bool;
  rp_confirm_preset : bool;
}

let current_config_permissions =
  { rp_approval_policy = true; rp_approvals_reviewer = true;
    rp_profile = true; rp_workspace_roots = true;
    rp_confirm_preset = false }

let preset_permissions =
  { current_config_permissions with rp_confirm_preset = true }

(* from_overrides: direct launch choices only -- omitted
   choices let app-server restore saved settings.  A
   resume root list replaces every saved root; neither
   --cd nor --add-dir supplies that list. *)
let resume_permissions_from_overrides ~has_session_flag
    ~approval_policy_override ~reviewer_override
    ~sandbox_mode_override ~permission_profile_override
    ~default_permissions_override ~workspace_roots_override =
  { rp_confirm_preset = false;
    rp_approval_policy =
      approval_policy_override || has_session_flag "approval_policy";
    rp_approvals_reviewer =
      reviewer_override || has_session_flag "approvals_reviewer";
    rp_profile =
      sandbox_mode_override || permission_profile_override
      || default_permissions_override
      || has_session_flag "default_permissions"
      || has_session_flag "sandbox_mode"
      || has_session_flag "sandbox_workspace_write"
      || has_session_flag "permissions"
      || has_session_flag "network";
    rp_workspace_roots =
      workspace_roots_override
      || has_session_flag "sandbox_workspace_write.writable_roots" }

type fork_permissions = {
  fp_approval_policy : string option;
  fp_approvals_reviewer : string option;
  fp_profile_id : string option;
  fp_workspace_write : bool;
}

let fork_custom_rules_error =
  "Cannot verify custom rules or additional directories when forking a saved thread."

let fork_managed_override_error =
  "The requested fork permissions are overridden by managed settings."

let fork_local_rules_error =
  "Cannot verify local permission rules when forking."

let fork_select_custom_error =
  "Select the custom permission profile to use when forking."

(* ForkPermissions.from_overrides guard order: unverifiable
   custom rules/additional dirs, managed overrides of the
   requested choice, managed path/network rules the fork
   response cannot confirm, unselected custom profile. *)
let fork_permissions_guard ~unverifiable_custom
    ~managed_override ~explicit_with_managed_rules
    ~custom_from_profile_permissions
    ~permissions_flag_without_custom =
  if unverifiable_custom then Error fork_custom_rules_error
  else if managed_override then Error fork_managed_override_error
  else if explicit_with_managed_rules
          || custom_from_profile_permissions
  then Error fork_local_rules_error
  else if permissions_flag_without_custom then
    Error fork_select_custom_error
  else Ok ()

(* Selector precedence: a direct named choice wins across
   layers; otherwise only the highest selector
   (default_permissions before sandbox_mode per layer)
   is relevant.  Sandbox modes map to built-in profiles;
   workspace-write carries a legacy policy with cleared
   roots instead of a profile id. *)
let fork_profile_id ~sandbox_mode ~named =
  match sandbox_mode with
  | Some "ReadOnly" -> Some ":read-only"
  | Some "WorkspaceWrite" -> Some ":workspace"
  | Some "DangerFullAccess" -> Some ":danger-full-access"
  | _ -> named

(* initial_resume_update: the daemon may have rejoined an
   already-loaded thread and ignored overrides; workspace
   or root mismatch cannot apply the preset; unchanged
   settings need no update. *)
let initial_resume_update_decision ~cwd_matches ~active_subset
    ~has_profile ~roots_equal ~approval_matches ~reviewer_matches
    ~sandbox_changed ~profile_matches =
  if (not cwd_matches) || (not active_subset)
     || has_profile && not roots_equal
  then
    Error "Cannot apply --approve-for-me to a different workspace."
  else
    let permissions_update =
      has_profile && (sandbox_changed || not profile_matches)
    in
    let sandbox_update = (not has_profile) && sandbox_changed in
    if approval_matches && reviewer_matches
       && not permissions_update && not sandbox_update
    then Ok None
    else Ok (Some (permissions_update, sandbox_update))

(* sorted_roots sorts workspace-write writable roots for
   comparison *)
let sorted_roots roots = List.sort compare roots

(* ---- service_tier_resolution.rs ---- *)

type server_service_tiers = {
  sst_fast_disabled : bool;
  sst_ultrafast_disabled : bool;
}

(* from_requirements: older servers enforce Ultra Fast
   through the shared Fast gate. *)
let server_service_tiers_from_requirements ~features
    ~supports_independent =
  let get name = List.assoc_opt name features in
  let fast_disabled = get "fast_mode" = Some false in
  { sst_fast_disabled = fast_disabled;
    sst_ultrafast_disabled =
      get "ultrafast_mode" = Some false
      || supports_independent <> Some true && fast_disabled }

(* constrain: flex is never disabled; ultrafast follows
   its own gate, everything else the fast gate; a disabled
   default tier clears. *)
let constrain_service_tiers tiers ~tier_ids ~default_tier =
  if not tiers.sst_fast_disabled && not tiers.sst_ultrafast_disabled
  then (tier_ids, default_tier)
  else
    let disabled tier =
      match tier with
      | "flex" -> false
      | "ultrafast" -> tiers.sst_ultrafast_disabled
      | _ -> tiers.sst_fast_disabled
    in
    ( List.filter (fun tier -> not (disabled tier)) tier_ids,
      match default_tier with
      | Some tier when disabled tier -> None
      | other -> other )

let tier_default_request_value = "default"

(* configured_service_tier: explicit tier, else the
   fast-default opt-out reset value *)
let configured_service_tier ~tier ~fast_default_opt_out =
  match tier with
  | Some _ -> tier
  | None ->
      if fast_default_opt_out = Some true then
        Some tier_default_request_value
      else None

(* launch_service_tier keeps omission and explicit reset
   distinct; disabled tiers drop to the configured value. *)
let launch_service_tier ~tier ~fast_default_opt_out
    ~tier_enabled =
  let kept =
    match tier with
    | Some (Some value)
      when value <> tier_default_request_value
           && not (tier_enabled value) ->
        None
    | other -> other
  in
  match kept with
  | Some _ -> kept
  | None ->
      Option.map
        (fun value -> Some value)
        (configured_service_tier ~tier:None ~fast_default_opt_out)

(* model_supports_service_tier *)
let model_supports_service_tier ~tier_ids ~tier =
  List.mem tier tier_ids

(* effective_service_tier: flex passes through; unknown
   models keep an enabled configured tier; default and
   supported tiers keep, unsupported clears, unset uses a
   supported model default; feature gates apply last. *)
let effective_service_tier ~tier ~fast_default_opt_out
    ~tier_enabled ~model_found ~tier_ids ~default_tier =
  let configured =
    configured_service_tier ~tier ~fast_default_opt_out
  in
  if configured = Some "flex" then configured
  else if not model_found then
    match configured with
    | Some value when tier_enabled value -> configured
    | _ -> None
  else
    let resolved =
      match configured with
      | Some value when value = tier_default_request_value ->
          configured
      | Some value
        when model_supports_service_tier ~tier_ids ~tier:value ->
          configured
      | Some _ -> None
      | None ->
          (match default_tier with
           | Some value
             when model_supports_service_tier ~tier_ids ~tier:value ->
               default_tier
           | _ -> None)
    in
    match resolved with
    | Some value when tier_enabled value -> resolved
    | _ -> None

(* service_tier_update_for_core: an effective tier updates;
   with both speed features off or an unknown model there
   is no update; otherwise reset to default. *)
let service_tier_update_for_core ~effective ~fast_enabled
    ~ultrafast_enabled ~model_found =
  match effective with
  | Some _ -> Some effective
  | None ->
      if (not fast_enabled) && not ultrafast_enabled then None
      else if not model_found then None
      else Some (Some tier_default_request_value)

(* normalize_tier canonicalizes known request values *)
let normalize_tier ~known tier =
  match List.assoc_opt tier known with
  | Some canonical -> canonical
  | None -> tier
