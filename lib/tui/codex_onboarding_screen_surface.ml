(* Onboarding screen: step list state, keyboard/paste
   handler contract, animation suppression, auth routing,
   text-entry quit suppression, gateway/gov-cloud runners,
   mouse-capture guard, event loop transitions and trust
   persistence.
   Upstream: onboarding/onboarding_screen.rs non-test
   residual body (28 declarations) at 52baeae.  Widgets are
   explicit state records with host hooks; the async loop is
   a transition function over abstract events producing
   ordered effects.  Guard order and wording follow
   upstream.
   ococ overlap: mini onboarding prompt shape; steps and
   flow are codex. *)

module C = Codex_keymap_chord_context_surface

type step_state = Step_hidden | Step_complete | Step_in_progress

(* KeyboardHandler trait: handle_paste defaults to no-op. *)
type keyboard_handler = {
  handle_key_event : C.key_event -> unit;
  handle_paste : string -> unit;
}

let keyboard_handler_default handle_key_event =
  { handle_key_event; handle_paste = (fun _ -> ()) }

(* StepStateProvider trait. *)
type step_state_provider = { get_step_state : unit -> step_state }

type auth_widget = {
  auth_step_state : step_state;
  auth_should_suppress_animations : bool;
  auth_is_text_entry_active : bool;
  auth_should_suppress_printable_quit : bool;
  mutable auth_error : string option;
  mutable auth_cancelled : bool;
  mutable auth_notifications : string list;
}

type trust_widget = {
  trust_step_state : step_state;
  mutable trust_selection : [ `Trust | `Dont_trust ] option;
  trust_restricted : bool;
  trust_target : string;
  mutable trust_error : string option;
  trust_cancel : [ `Startup_overview | `Quit ];
  trust_should_quit : bool;
}

type gateway_oauth_prompt = {
  verification_url : string;
  user_code : string;
}

type step =
  | Step_welcome of step_state
  | Step_auth of auth_widget
  | Step_trust_directory of trust_widget
  | Step_gov_cloud_guidance of bool (* acknowledged *)
  | Step_gateway_device of gateway_oauth_prompt

let step_get_step_state = function
  | Step_gateway_device _ -> Step_in_progress
  | Step_welcome state -> state
  | Step_auth widget -> widget.auth_step_state
  | Step_trust_directory widget -> widget.trust_step_state
  | Step_gov_cloud_guidance acknowledged ->
      if acknowledged then Step_complete else Step_in_progress

type onboarding_screen = {
  mutable steps : step list;
  remote_trust_key : string option;
  mutable is_done : bool;
  mutable should_exit : bool;
}

type onboarding_screen_args = {
  show_trust_screen : bool;
  remote_project_trust : string option;
  show_login_screen : bool;
  bedrock_setup_enabled : bool;
  gcp_setup_enabled : bool;
  gateway_setup_enabled : bool;
  login_status : string;
  app_server_target : string;
  has_app_server_request_handle : bool;
}

type onboarding_result = {
  directory_trust_persisted : bool;
  selected_gateway : string option;
  result_should_exit : bool;
}

let onboarding_result_default =
  { directory_trust_persisted = false; selected_gateway = None;
    result_should_exit = false }

type text_entry_context = {
  text_entry_active : bool;
  (* Whether printable quit shortcuts should be consumed as
     text input. *)
  text_entry_has_text : bool;
}

let text_entry_context_default =
  { text_entry_active = false; text_entry_has_text = false }

(* current_steps: complete steps plus the first in-progress
   step; hidden steps skipped. *)
let current_steps screen =
  let rec go acc = function
    | [] -> List.rev acc
    | step :: rest -> (
        match step_get_step_state step with
        | Step_hidden -> go acc rest
        | Step_complete -> go (step :: acc) rest
        | Step_in_progress -> List.rev (step :: acc))
  in
  go [] screen.steps

let current_steps_mut = current_steps

let should_suppress_animations screen =
  (* Freeze the whole onboarding screen when auth is showing
     copyable login material so terminal selection is not
     interrupted by redraws. *)
  List.exists
    (function
      | Step_auth widget ->
          widget.auth_should_suppress_animations
      | Step_gateway_device _ -> true
      | Step_welcome _ | Step_trust_directory _
      | Step_gov_cloud_guidance _ ->
          false)
    (current_steps screen)

let is_auth_in_progress screen =
  List.exists
    (fun step ->
      (match step with
       | Step_auth _ | Step_gateway_device _ -> true
       | _ -> false)
      && step_get_step_state step = Step_in_progress)
    screen.steps

let is_trust_step_active screen =
  match
    List.find_opt
      (fun step -> step_get_step_state step = Step_in_progress)
      screen.steps
  with
  | Some (Step_trust_directory _) -> true
  | _ -> false

let cancel_auth_if_active screen =
  List.iter
    (function
      | Step_auth widget -> widget.auth_cancelled <- true
      | _ -> ())
    screen.steps

let auth_widget_mut screen =
  List.find_map
    (function Step_auth widget -> Some widget | _ -> None)
    screen.steps

type server_notification =
  | Account_login_completed of string
  | Gateway_oauth_changed of string
  | Account_updated of string
  | Other_notification

let handle_app_server_notification screen notification =
  let tag =
    match notification with
    | Account_login_completed payload ->
        Some ("account_login_completed:" ^ payload)
    | Gateway_oauth_changed payload ->
        Some ("gateway_oauth_changed:" ^ payload)
    | Account_updated payload -> Some ("account_updated:" ^ payload)
    | Other_notification -> None
  in
  match (tag, auth_widget_mut screen) with
  | Some tag, Some widget ->
      widget.auth_notifications <-
        widget.auth_notifications @ [ tag ]
  | _ -> ()

let text_entry_context screen =
  match
    List.find_map
      (function
        | Step_auth widget ->
            Some
              { text_entry_active =
                  widget.auth_is_text_entry_active;
                text_entry_has_text =
                  widget.auth_should_suppress_printable_quit }
        | _ -> None)
      screen.steps
  with
  | Some context -> context
  | None -> text_entry_context_default

let suppress_quit_while_typing key_event context =
  context.text_entry_active && context.text_entry_has_text
  && (match key_event.C.event_code with
      | C.Char _ -> true
      | _ -> false)
  && key_event.C.event_modifiers
     land (C.modifier_control lor C.modifier_alt)
     = 0

(* used_rows: last row containing a non-empty symbol or a
   styled cell, plus 2 (one blank separator row). *)
type buffer_cell = {
  cell_symbol : string;
  cell_styled : bool;
}

let used_rows cells width height =
  if width = 0 || height = 0 then 0
  else
    let last_non_empty = ref None in
    for yy = 0 to height - 1 do
      let any = ref false in
      for xx = 0 to width - 1 do
        let cell = cells.(yy).(xx) in
        let symbol =
          String.trim cell.cell_symbol
        in
        if symbol <> "" || cell.cell_styled then any := true
      done;
      if !any then last_non_empty := Some yy
    done;
    match !last_non_empty with Some v -> v + 2 | None -> 0

(* render_gateway_device_prompt delegates to the device-code
   prompt with fixed copy; returns the render plan. *)
let render_gateway_device_prompt prompt =
  ( "  Sign in to your gateway",
    Some (prompt.verification_url, prompt.user_code),
    [ "  1. Open this link in a browser";
      "  2. Enter this one-time code when prompted" ],
    "cancel" )

(* ---- runners ---- *)

let startup_cancelled_error = "StartupCancelled"
let setup_connection_lost_error = "setup connection lost"

(* run_onboarding_screen: disable mouse capture so the
   terminal can select/copy login URLs and device codes,
   restore afterwards even on error. *)
let run_onboarding_screen ~mouse_capture ~set_mouse_capture
    ~run_inner screen =
  let previous = mouse_capture in
  let result =
    match set_mouse_capture `Disabled with
    | Ok () -> run_inner screen
    | Error error -> Error error
  in
  let restore = set_mouse_capture previous in
  match (result, restore) with
  | Ok value, Ok () -> Ok value
  | Ok _, Error error -> Error error
  | Error error, _ -> Error error

let run_gateway_device_login ~run_screen ~cancel_device_login
    prompt =
  let screen =
    { steps = [ Step_gateway_device prompt ];
      remote_trust_key = None; is_done = false;
      should_exit = false }
  in
  let result =
    match run_screen screen with
    | Ok result ->
        if result.result_should_exit then
          Error startup_cancelled_error
        else Ok ()
    | Error error -> Error error
  in
  if Result.is_error result then cancel_device_login ();
  result

let run_gov_cloud_guidance ~run_screen () =
  let screen =
    { steps = [ Step_gov_cloud_guidance false ];
      remote_trust_key = None; is_done = false;
      should_exit = false }
  in
  match run_screen screen with
  | Error error -> Error error
  | Ok result ->
      if result.result_should_exit then
        Error startup_cancelled_error
      else Ok ()

let run_onboarding_app ~new_screen ~run_screen args =
  let screen = new_screen args in
  run_screen screen

(* folder_input: biased select, closed wins over input. *)
type folder_input_result =
  | Folder_closed
  | Folder_event of string option

let folder_input ~closed ~input =
  if closed then Folder_closed else Folder_event input

(* ---- trust persistence ---- *)

let escape_project_key key =
  let buf = Buffer.create (String.length key) in
  String.iter
    (fun c ->
      if c = '\\' then Buffer.add_string buf "\\\\"
      else if c = '"' then Buffer.add_string buf "\\\""
      else Buffer.add_char buf c)
    key;
  Buffer.contents buf

(* persist_selected_trust.  Hooks perform the config write;
   on failure the selection is cleared and the widget error
   is set with upstream wording. *)
let persist_selected_trust ~has_request_handle
    ~config_batch_write ~write_trusted_project
    ~format_config_error screen =
  let found =
    List.find_map
      (fun step ->
        match step with
        | Step_trust_directory widget
          when widget.trust_selection = Some `Trust
               && not widget.trust_restricted ->
            Some widget
        | _ -> None)
      screen.steps
  in
  match found with
  | None -> false
  | Some widget ->
      let result =
        match (has_request_handle, screen.remote_trust_key) with
        | true, Some project_key ->
            let project_key = escape_project_key project_key in
            (match
               config_batch_write
                 (Printf.sprintf
                    "projects.\"%s\".trust_level" project_key)
                 "trusted"
             with
             | Ok () -> Ok ()
             | Error _ ->
                 Error
                   "config/batchWrite failed while persisting \
                    remote project trust")
        | true, None -> write_trusted_project widget.trust_target
        | false, _ -> Error "app server unavailable"
      in
      (match result with
       | Ok () -> true
       | Error error ->
           let error = format_config_error error in
           widget.trust_selection <- None;
           widget.trust_error <-
             Some
               (Printf.sprintf "Failed to set trust for %s: %s"
                  widget.trust_target error);
           false)

let discard_pending_input_on_trust_step_transition screen
    trust_step_was_active render_and_discard =
  let trust_step_is_active = is_trust_step_active screen in
  let result =
    if trust_step_is_active && not !trust_step_was_active then
      render_and_discard screen
    else Ok ()
  in
  trust_step_was_active := trust_step_is_active;
  result

(* ---- event loop transitions ---- *)

type onboarding_event =
  | Event_key of C.key_event
  | Event_paste of string
  | Event_draw
  | Event_resume
  | Event_resize
  | Event_focus_gained
  | Event_focus_lost
  | Event_mouse
  | Event_stream_closed
  | Event_folder_closed
  | Event_server_notification of server_notification
  | Event_server_disconnected of string
  | Event_server_other

type onboarding_effect =
  | Effect_draw
  | Effect_discard_pending_input
  | Effect_handle_key of C.key_event
  | Effect_handle_paste of string
  | Effect_copy_link of string
  | Effect_set_auth_error of string
  | Effect_schedule_frame
  | Effect_persist_trust
  | Effect_full_clear_after_success
  | Effect_dialog_status_trust
  | Effect_dialog_status_clear

type loop_state = {
  mutable directory_trust_persisted : bool;
  mutable did_full_clear_after_success : bool;
  mutable pending_copy : (int * string) option;
  mutable trust_step_was_active : bool;
}

let loop_state_new screen =
  { directory_trust_persisted = false;
    did_full_clear_after_success = false; pending_copy = None;
    trust_step_was_active = is_trust_step_active screen }

type loop_outcome =
  | Loop_continue of onboarding_effect list
  | Loop_return of onboarding_result
  | Loop_error of string

(* One iteration of run_onboarding_screen_inner's select:
   key/paste/draw/server routing with upstream guard order.
   Host state (copy-link availability, clipboard, success
   message, gateway selection) arrives via [host]. *)
type loop_host = {
  copy_link : (string * string) option;
  (* login_id, url when the copy shortcut applies *)
  clipboard_copy : string -> (string, string) result;
  (* Ok message or Error message, already worded *)
  auth_success_message_shown : bool;
  selected_gateway : string option;
  persist_trust : onboarding_screen -> bool;
}

let loop_step screen state host event =
  match event with
  | Event_folder_closed ->
      Loop_return
        { onboarding_result_default with result_should_exit = true }
  | Event_stream_closed -> Loop_error startup_cancelled_error
  | Event_server_disconnected message -> Loop_error message
  | Event_server_notification notification ->
      handle_app_server_notification screen notification;
      Loop_continue []
  | Event_server_other -> Loop_continue []
  | Event_mouse -> Loop_continue []
  | Event_paste text -> Loop_continue [ Effect_handle_paste text ]
  | Event_key key_event ->
      let effects = ref [] in
      (match host.copy_link with
       | Some (_login_id, url)
         when key_event.C.event_kind = `Press ->
           effects := [ Effect_copy_link url ];
           (match host.clipboard_copy url with
            | Ok message | Error message ->
                effects :=
                  !effects
                  @ [ Effect_set_auth_error message;
                      Effect_schedule_frame ])
       | _ -> effects := [ Effect_handle_key key_event ]);
      if state.trust_step_was_active
         && not (is_trust_step_active screen)
      then effects := !effects @ [ Effect_dialog_status_clear ];
      if not state.directory_trust_persisted then begin
        state.directory_trust_persisted <-
          host.persist_trust screen;
        effects := !effects @ [ Effect_persist_trust ]
      end;
      Loop_continue !effects
  | Event_draw | Event_resume | Event_resize | Event_focus_gained
  | Event_focus_lost ->
      let effects = ref [] in
      if (not state.did_full_clear_after_success)
         && host.auth_success_message_shown
      then begin
        state.did_full_clear_after_success <- true;
        effects := [ Effect_full_clear_after_success ]
      end;
      Loop_continue (!effects @ [ Effect_draw ])

(* Final result assembly after the loop: trust-cancel
   special case, gateway selection, exit flag. *)
let loop_finish screen state host ~alt_screen_active
    ~clear_terminal =
  if screen.should_exit then
    match screen.steps with
    | [ Step_trust_directory widget ]
      when widget.trust_cancel = `Startup_overview
           && not widget.trust_should_quit ->
        if not alt_screen_active then clear_terminal ();
        Error startup_cancelled_error
    | _ ->
        Ok
          { directory_trust_persisted =
              state.directory_trust_persisted;
            selected_gateway = host.selected_gateway;
            result_should_exit = screen.should_exit }
  else
    Ok
      { directory_trust_persisted =
          state.directory_trust_persisted;
        selected_gateway = host.selected_gateway;
        result_should_exit = screen.should_exit }
