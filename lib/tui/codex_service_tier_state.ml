(* Service-tier selection and model-catalog helpers for
   ChatWidget.  Upstream:
   codex-rs/tui/src/chatwidget/service_tiers.rs at 52baeae,
   whole body (18 residual declarations).  Tier resolution
   itself is service_tier_resolution.rs (host callbacks
   here); selection state, fast-mode gating, command sync
   and cloud/local toggle routing are transcribed.
   ococ overlap: lib/tui_dialog.ml option-list shape. *)

let service_tier_default_request_value = "default"
let speed_tier_fast = "fast"
let openai_provider_id = "openai"
let flex_request_value = "flex"

type reasoning_effort =
  | Minimal
  | Low
  | Medium
  | High
  | Xhigh
  | Persistent

type model_service_tier = {
  tier_id : string;
  tier_name : string;
  tier_description : string;
}

type model_preset = {
  model : string;
  display_name : string;
  show_in_picker : bool;
  service_tiers : model_service_tier list;
}

type service_tier_command = {
  command_id : string;
  command_name : string;
  command_description : string;
}

type mode_kind = Default_mode | Plan_mode | Persistent_mode

type thread_params_mode = Local | Cloud

type settings_owner = Client | Server

let settings_owner = function Cloud -> Server | Local -> Client

type status_account_display = Api_key | Chatgpt_account

type cloud_selection = {
  selection_model : string;
  selection_effort : reasoning_effort option;
}

type state = {
  mutable config_service_tier : string option;
  mutable effective_service_tier : string option;
  mutable model_provider_id : string;
  fast_default_opt_out : bool;
  fast_mode_feature_enabled : bool;
  service_tier_feature_enabled : string -> bool;
  mutable current_model_name : string;
  mutable accepted_effort : reasoning_effort option;
  mutable cloud_picker_selection : cloud_selection option;
  mutable pending_cloud_model :
    (string -> cloud_selection option) option;
  thread_id : string option;
  thread_params_mode : thread_params_mode;
  active_mode_kind : mode_kind;
  status_account_display : status_account_display option;
  user_turn_pending_or_running : bool;
  no_modal_or_popup_active : bool;
  mutable models : model_preset list;
  mutable effort_before_persistent :
    (mode_kind * reasoning_effort) list;
  persistent_command_description : string option;
  model_display_name_for : string -> string;
  (* service_tier_resolution.rs bodies. *)
  resolve_effective_service_tier :
    configured:string option ->
    fast_default_opt_out:bool ->
    model:string ->
    models:model_preset list ->
    string option;
  resolve_service_tier_update_for_core :
    configured:string option ->
    fast_default_opt_out:bool ->
    model:string ->
    models:model_preset list ->
    string option option;
}

type effect =
  | Refresh_model_dependent_surfaces
  | Toggle_cloud_service_tier of {
      thread_id : string;
      tier : string;
    }
  | Add_error_message of string
  | Override_turn_context_service_tier of string option
  | Persist_service_tier_selection of string option
  | Set_persistent_command_description of string option
  | Refresh_goal_status_indicator
  | Set_service_tier_commands_enabled of bool
  | Set_model_commands of {
      description : string option;
      commands : service_tier_command list;
      speeds : (string option * string list) list;
    }

let service_tier_for state model =
  state.resolve_effective_service_tier
    ~configured:state.config_service_tier
    ~fast_default_opt_out:state.fast_default_opt_out ~model
    ~models:state.models

let refresh_effective_service_tier state =
  if settings_owner state.thread_params_mode = Server then
    state.effective_service_tier <- state.config_service_tier
  else
    state.effective_service_tier <-
      service_tier_for state state.current_model_name

let set_service_tier state service_tier =
  state.config_service_tier <- service_tier;
  refresh_effective_service_tier state;
  [ Refresh_model_dependent_surfaces ]

let current_service_tier state = state.effective_service_tier
let configured_service_tier state = state.config_service_tier

let service_tier_update_for_core state =
  state.resolve_service_tier_update_for_core
    ~configured:state.config_service_tier
    ~fast_default_opt_out:state.fast_default_opt_out
    ~model:state.current_model_name ~models:state.models

let fast_mode_enabled state = state.fast_mode_feature_enabled

let accepted_model state =
  match state.cloud_picker_selection with
  | Some selection -> selection.selection_model
  | None -> state.current_model_name

(* Cloud stages one selection per thread, shared across
   collaboration modes. *)
let persistent_effort_mode state =
  if state.thread_params_mode = Cloud then Default_mode
  else state.active_mode_kind

let selected_model_and_effort state =
  let pending =
    match (state.thread_id, state.pending_cloud_model) with
    | Some id, Some lookup -> lookup id
    | _ -> None
  in
  match pending with
  | Some selection ->
      (selection.selection_model, selection.selection_effort)
  | None -> (accepted_model state, state.accepted_effort)

let selected_model state = fst (selected_model_and_effort state)

let model_speed_tiers state model =
  List.filter
    (fun tier -> state.service_tier_feature_enabled tier.tier_id)
    model.service_tiers

(* The OpenAI API can accept explicit Flex requests even
   when the bundled catalog omits Flex.  Keep suggestions
   limited to advertised speeds. *)
let allows_unadvertised_speed state speed =
  speed = flex_request_value
  && state.model_provider_id = openai_provider_id
  && state.status_account_display = Some Api_key

let current_model_service_tier_commands state =
  let model, _ = selected_model_and_effort state in
  match List.find_opt (fun p -> p.model = model) state.models with
  | None -> []
  | Some preset ->
      List.map
        (fun tier ->
          { command_id = tier.tier_id;
            command_name = String.lowercase_ascii tier.tier_name;
            command_description = tier.tier_description })
        (model_speed_tiers state preset)

let current_model_fast_service_tier state =
  List.find_opt
    (fun tier ->
      String.lowercase_ascii tier.command_name = speed_tier_fast)
    (current_model_service_tier_commands state)

let can_toggle_fast_mode_from_keybinding state =
  fast_mode_enabled state
  && current_model_fast_service_tier state <> None
  && not state.user_turn_pending_or_running
  && state.no_modal_or_popup_active

let set_service_tier_selection state service_tier =
  set_service_tier state service_tier
  @ [ Override_turn_context_service_tier service_tier;
      Persist_service_tier_selection service_tier ]

let toggle_service_tier_from_ui state command =
  if settings_owner state.thread_params_mode = Server then
    match state.thread_id with
    | Some thread_id ->
        [ Toggle_cloud_service_tier
            { thread_id; tier = command.command_id } ]
    | None ->
        [ Add_error_message
            "Open the Cloud conversation before choosing a speed." ]
  else
    let next_tier =
      if current_service_tier state = Some command.command_id then
        Some service_tier_default_request_value
      else Some command.command_id
    in
    set_service_tier_selection state next_tier

let toggle_fast_mode_from_ui state =
  match current_model_fast_service_tier state with
  | None -> []
  | Some fast_tier -> toggle_service_tier_from_ui state fast_tier

let sync_model_commands state =
  let commands = current_model_service_tier_commands state in
  let selected_model, effort = selected_model_and_effort state in
  (* All selection paths, including shortcuts and staged
     Cloud choices, refresh here. *)
  (match effort with
   | Some effort when effort <> Persistent ->
       let mode = persistent_effort_mode state in
       state.effort_before_persistent <-
         (mode, effort)
         :: List.remove_assoc mode state.effort_before_persistent
   | _ -> ());
  let speeds = ref [] in
  List.iter
    (fun model ->
      let tiers =
        List.map
          (fun tier -> tier.tier_id)
          (model_speed_tiers state model)
      in
      if model.model = selected_model then
        speeds := (None, tiers) :: !speeds;
      if model.show_in_picker then
        speeds := (Some model.model, tiers) :: !speeds)
    state.models;
  let description =
    if selected_model = "" then None
    else
      Some
        (Printf.sprintf "%s \xc2\xb7 choose model and reasoning effort"
           (state.model_display_name_for selected_model))
  in
  [ Set_persistent_command_description
      state.persistent_command_description;
    Refresh_goal_status_indicator;
    Set_service_tier_commands_enabled (commands <> []);
    Set_model_commands
      { description; commands; speeds = List.rev !speeds } ]
