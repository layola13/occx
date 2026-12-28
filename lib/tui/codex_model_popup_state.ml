(* Accept current account-scoped model replies and refresh
   present pickers without reopening them.  Preserve
   highlighted models by wire slug, independent of display
   names.  Upstream:
   codex-rs/tui/src/chatwidget/model_popup_state.rs at
   52baeae, whole body (17 residual declarations).
   Catalog/picker host operations are explicit state plus
   ordered effects.
   ococ overlap: lib/tui_dialog.ml picker refresh shape. *)

open Codex_service_tier_state

let persistent_model_view_id = "persistent-models"
let model_options_view_id = "model-options"
let model_loading_view_id = "model-loading"
let model_selection_view_id = "model-selection"
let all_models_selection_view_id = "all-models-selection"
let model_list_restart_hint =
  "Restart Codex to refresh /model. Use /exit, then run codex again."

type selection_item = {
  name : string;
  select_model : string option;
  select_effort : reasoning_effort option;
  dismiss_on_select : bool;
}

type selection_view_params = {
  view_id : string option;
  header : string;
  items : selection_item list;
  mutable initial_selected_idx : int option;
}

type catalog = {
  mutable provider : string option;
  mutable catalog_models : model_preset list;
  mutable snapshot_current : bool;
  mutable retained_for_routing : bool;
  mutable shares_cache : bool;
  mutable provider_may_have_changed : bool;
  mutable affected_by_provider_edit : string -> bool;
  mutable provider_write_locked : bool;
  mutable provider_write_blocks : bool;
}

type state = {
  mutable config_model_provider_id : string;
  thread_params_mode : thread_params_mode;
  thread_id : string option;
  backend : string option;
  provider_revision : int;
  mutable model_popup_request_id : string option;
  mutable daybreak_refresh_pending : bool;
  mutable pending_safety_rewrite : (string * string) option;
  mutable cloud_picker_selection_present : bool;
  mutable present_views : (string * int) list;
  mutable active_view_id : string option;
  mutable model_popup_model_ids : string list;
  mutable daybreak_enabled : bool;
  restrict_model_picker_to_luna_reserve : bool;
  daybreak_uses_api_key_auth : bool;
  daybreak_account_eligible : bool;
  current_model_name : string;
  persistent_models : model_preset list;
  mutable catalog : catalog;
  new_request_id : unit -> string;
}

type app_event =
  | Scoped_model_picker of {
      backend : string;
      provider_revision : int;
      thread_id : string option;
      event : app_event;
    }
  | Settings_selection_closed
  | Sync_model_catalog
  | Fetch_models of string
  | Other_event of string

type effect =
  | Dismiss_view of string
  | On_modal_or_popup_closed
  | Show_selection_view of selection_view_params
  | Replace_selection_view of string * selection_view_params
  | Restore_user_message_to_composer of string
  | Sync_model_commands
  | Send_app_event of app_event
  | Clear_pending_rate_limit_reset_requests
  | Sync_usage_command_enabled
  | Select_catalog_provider of string
  | Clear_catalog_models of string option
  | Set_catalog_models of model_preset list
  | Set_scoped_catalog_models of model_preset list
  | Set_daybreak_enabled of bool
  | Queue_unavailable_daybreak_disable of string
  | Refresh_effective_service_tier
  | Refresh_model_dependent_surfaces
  | Open_model_popup_with_presets of model_preset list
  | Open_all_models_popup
  | Add_error_message of string
  | Submit_initial_user_message_if_pending
  | Maybe_send_next_queued_input

let no_modal_or_popup_active state = state.present_views = []

let dismiss_view_by_id state view_id =
  if List.mem_assoc view_id state.present_views then (
    state.present_views <-
      List.remove_assoc view_id state.present_views;
    if state.active_view_id = Some view_id then
      state.active_view_id <- None;
    true)
  else false

let selected_index_for_present_view state view_id =
  List.assoc_opt view_id state.present_views

let show_model_selection_view state model_ids params =
  let selected_index =
    match params.view_id with
    | Some view_id -> selected_index_for_present_view state view_id
    | None -> None
  in
  let selected_model =
    match selected_index with
    | Some index -> List.nth_opt state.model_popup_model_ids index
    | None -> None
  in
  params.initial_selected_idx <-
    (let rec find index = function
       | [] -> None
       | model :: rest ->
           if Some model = selected_model then Some index
           else find (index + 1) rest
     in
     find 0 model_ids);
  state.model_popup_model_ids <- model_ids;
  match params.view_id with
  | Some view_id when selected_index <> None ->
      [ Replace_selection_view (view_id, params) ]
  | _ -> [ Show_selection_view params ]

let open_persistent_model_picker state =
  let model_ids =
    List.map (fun model -> model.model) state.persistent_models
  in
  let items =
    List.map
      (fun model ->
        { name = model.display_name;
          select_model = Some model.model;
          select_effort = Some Persistent; dismiss_on_select = true })
      state.persistent_models
  in
  if items = [] || state.restrict_model_picker_to_luna_reserve then
    if dismiss_view_by_id state persistent_model_view_id then
      [ Dismiss_view persistent_model_view_id;
        On_modal_or_popup_closed ]
    else []
  else
    show_model_selection_view state model_ids
      { view_id = Some persistent_model_view_id;
        header = "Select a Model for Persistent Mode"; items;
        initial_selected_idx = None }

let model_picker_unavailable state =
  if state.catalog.provider_write_locked then
    Some
      "Saving the default provider. Try /model after the save finishes."
  else if state.catalog.provider_write_blocks then
    Some model_list_restart_hint
  else None

let scope_model_picker_event state event =
  match state.backend with
  | Some backend ->
      Scoped_model_picker
        { backend; provider_revision = state.provider_revision;
          thread_id = state.thread_id; event }
  | None -> event

let dismiss_stale_model_picker state =
  state.model_popup_request_id <- None;
  state.daybreak_refresh_pending <- false;
  let effects = ref [] in
  (match state.pending_safety_rewrite with
   | Some (fork_id, prompt) ->
       state.pending_safety_rewrite <- None;
       if state.thread_id = Some fork_id then
         effects :=
           !effects @ [ Restore_user_message_to_composer prompt ]
   | None -> ());
  if state.cloud_picker_selection_present then (
    state.cloud_picker_selection_present <- false;
    effects := !effects @ [ Sync_model_commands ]);
  let had_popup = not (no_modal_or_popup_active state) in
  List.iter
    (fun id ->
      while dismiss_view_by_id state id do
        effects := !effects @ [ Dismiss_view id ]
      done)
    [ persistent_model_view_id; model_loading_view_id;
      model_options_view_id; all_models_selection_view_id;
      model_selection_view_id ];
  if had_popup && no_modal_or_popup_active state then
    effects :=
      !effects @ [ Send_app_event Settings_selection_closed ];
  !effects

let refresh_account_scoped_models state =
  if state.catalog.provider_may_have_changed then []
  else (
    if state.daybreak_uses_api_key_auth then (
      state.daybreak_refresh_pending <-
        state.daybreak_account_eligible;
      (* available_access_programs cleared per model upstream;
         presets here carry no access-program field. *)
      ());
    let request_id = state.new_request_id () in
    state.model_popup_request_id <- Some request_id;
    [ Send_app_event (Fetch_models request_id) ])

let select_thread_catalog state =
  if
    state.thread_params_mode = Cloud
    || state.catalog.provider = None
    || (state.catalog.provider
        = Some state.config_model_provider_id
        && state.catalog.snapshot_current)
  then []
  else
    let effects = dismiss_stale_model_picker state in
    state.catalog.provider <- Some state.config_model_provider_id;
    (* API-key access metadata is scoped to the thread and
       working directory. *)
    effects
    @ [ Select_catalog_provider state.config_model_provider_id ]
    @
    if state.catalog.catalog_models = []
       || state.daybreak_uses_api_key_auth
    then refresh_account_scoped_models state
    else [ Send_app_event Sync_model_catalog ]

let set_model_provider state provider =
  let effects = ref [] in
  if state.config_model_provider_id <> provider then (
    (* A menu or reset request from the previous provider may
       no longer apply. *)
    effects := [ Clear_pending_rate_limit_reset_requests ];
    state.config_model_provider_id <- provider);
  !effects @ [ Sync_usage_command_enabled ]
  @ select_thread_catalog state

let refresh_retained_model_catalog state catalog =
  (* Cloud and older servers have a single unscoped catalog.
     Adopt its latest snapshot here because
     select_thread_catalog only handles named providers. *)
  if state.catalog.provider = catalog.provider
     || not catalog.shares_cache
  then state.catalog <- catalog;
  select_thread_catalog state
  @ [ Set_daybreak_enabled state.daybreak_enabled;
      Queue_unavailable_daybreak_disable state.current_model_name;
      Refresh_effective_service_tier;
      Refresh_model_dependent_surfaces ]

let finish_daybreak_refresh state =
  let pending = state.daybreak_refresh_pending in
  state.daybreak_refresh_pending <- false;
  if pending && state.pending_safety_rewrite = None then
    [ Submit_initial_user_message_if_pending;
      Maybe_send_next_queued_input ]
  else []

let cancel_provider_model_requests state id =
  if state.catalog.affected_by_provider_edit id then
    finish_daybreak_refresh state
    @ dismiss_stale_model_picker state
    @ [ Sync_model_commands ]
  else []

let clear_account_models state except_provider =
  state.catalog.catalog_models <-
    (match except_provider with
     | Some _ -> state.catalog.catalog_models
     | None -> []);
  [ Clear_catalog_models except_provider; Sync_model_commands ]

let model_popup_view_id state =
  List.find_opt
    (fun view_id ->
      selected_index_for_present_view state view_id <> None)
    [ model_selection_view_id; all_models_selection_view_id;
      persistent_model_view_id ]

let model_popup_request_is_current state request_id =
  state.model_popup_request_id = Some request_id

let apply_model_list state result =
  let loading = state.active_view_id = Some model_loading_view_id in
  let effects = ref [] in
  if dismiss_view_by_id state model_loading_view_id then
    effects := [ Dismiss_view model_loading_view_id ];
  if loading then (
    (match result with
     | Ok presets ->
         effects :=
           !effects @ [ Open_model_popup_with_presets presets ]
     | Error _ ->
         effects :=
           !effects
           @ [ Add_error_message
                 "Could not load models. Try /model again." ]);
    if no_modal_or_popup_active state then
      effects := !effects @ [ On_modal_or_popup_closed ]);
  match result with
  | Error _ -> (false, !effects)
  | Ok presets ->
      (* A successful routing refresh supersedes the
         temporary list, even when there are no models.
         Ordinary picker discovery keeps its existing
         fallback. *)
      if
        (not state.catalog.retained_for_routing)
        && (presets = [] || state.catalog.catalog_models = presets)
      then (false, !effects)
      else (
        state.catalog.catalog_models <- presets;
        ( true,
          !effects
          @ [ (if state.daybreak_uses_api_key_auth then
                 Set_scoped_catalog_models presets
               else Set_catalog_models presets);
              Set_daybreak_enabled state.daybreak_enabled;
              Queue_unavailable_daybreak_disable
                state.current_model_name;
              Refresh_effective_service_tier;
              Refresh_model_dependent_surfaces ] ))

let on_models_loaded state request_id result =
  if not (model_popup_request_is_current state request_id) then
    (false, [])
  else (
    state.model_popup_request_id <- None;
    let updated, effects =
      if state.catalog.provider_may_have_changed then (false, [])
      else apply_model_list state result
    in
    (* A failed or empty discovery keeps automatic treatment.
       Only the current request can release input, after its
       forwarding policy has been applied. *)
    (updated, effects @ finish_daybreak_refresh state))

(* Keep a present model picker aligned with the active task,
   including Reserve entry/exit. *)
let refresh_open_model_picker state =
  (* Refresh an existing parent without reopening it or
     interrupting its reasoning child. *)
  match model_popup_view_id state with
  | Some id when id = model_selection_view_id ->
      [ Open_model_popup_with_presets state.catalog.catalog_models ]
  | Some id when id = persistent_model_view_id ->
      open_persistent_model_picker state
  | Some id when id = all_models_selection_view_id ->
      [ Open_all_models_popup ]
  | _ -> []
