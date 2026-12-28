(* Onboarding auth widget: sign-in states/options, login
   attempt lifecycle, pick-mode and success rendering copy,
   API-key entry handling and account notifications.
   Upstream: onboarding/auth.rs non-test residual body (43
   declarations) at 52baeae.  Async app-server requests are
   host hooks returning response values; state transitions,
   guard order and wording follow upstream.
   ococ overlap: mini login prompt shape; auth flow and copy
   are codex. *)

module C = Codex_keymap_chord_context_surface
module S = Codex_onboarding_screen_surface

type api_key_input_state = {
  mutable api_key_value : string;
  mutable prepopulated_from_env : bool;
}

type continue_in_browser_state = {
  browser_login_id : string;
  auth_url : string;
}

type continue_with_device_code_state = {
  device_request_id : string;
  device_login_id : string option;
  verification_url : string option;
  user_code : string option;
}

let device_code_is_showing_copyable_auth state =
  (match state.verification_url with
   | Some url -> url <> ""
   | None -> false)
  && (match state.user_code with
      | Some code -> code <> ""
      | None -> false)

type bedrock_state = { bedrock_text_entry_active : bool }
type gcp_state = { gcp_text_entry_active : bool }

type sign_in_state =
  | Pick_mode
  | Chatgpt_continue_in_browser of continue_in_browser_state
  | Chatgpt_device_code of continue_with_device_code_state
  | Chatgpt_success_message
  | Chatgpt_success
  | Api_key_entry of api_key_input_state
  | Api_key_configured
  | Bedrock of bedrock_state
  | Bedrock_configured
  | Gcp of gcp_state
  | Gcp_configured
  | Gateway_selected of string
  | Gateway_oauth of string * string option
  | Gateway_oauth_failed of string * string
  | Gateway_configured

type sign_in_option =
  | Option_chatgpt
  | Option_device_code
  | Option_other_methods
  | Option_api_key
  | Option_bedrock
  | Option_gcp
  | Option_gateway

let option_is_alternative = function
  | Option_chatgpt | Option_device_code | Option_other_methods ->
      false
  | _ -> true

let api_key_disabled_message = "API key login is disabled."
let use_custom_provider = "Use a custom provider or gateway"

(* onboarding_request_id: fresh UUID request id (host hook). *)
let onboarding_request_id ~new_uuid = new_uuid ()

(* cancel_login_attempt: fire-and-forget cancel request. *)
let cancel_login_attempt ~request_cancel login_id =
  ignore (request_cancel login_id)

type auth_mode =
  | Auth_api_key
  | Auth_chatgpt
  | Auth_chatgpt_auth_tokens
  | Auth_headers
  | Auth_agent_identity
  | Auth_personal_access_token
  | Auth_bedrock_api_key
  | Auth_bedrock_access_keys

type login_status =
  | Not_authenticated
  | Auth_mode of auth_mode

let has_chatgpt_account = function
  | Auth_chatgpt | Auth_chatgpt_auth_tokens
  | Auth_personal_access_token ->
      true
  | _ -> false

type auth_mode_widget = {
  mutable highlighted_mode : sign_in_option;
  mutable activation_guard : C.key_binding option;
  mutable error : string option;
  mutable sign_in_state : sign_in_state;
  mutable login_status : login_status;
  app_server_target_remote : bool;
  api_login_allowed : bool;
  chatgpt_login_allowed : bool;
  bedrock_setup_enabled : bool;
  gcp_setup_enabled : bool;
  gateway_setup_enabled : bool;
  gateway_text_entry_active : bool option;
  animations_enabled : bool;
  mutable animations_suppressed : bool;
  mutable frame_requests : int;
  mutable effects : string list;
}

let schedule_frame widget =
  widget.frame_requests <- widget.frame_requests + 1

let set_animations_suppressed widget suppressed =
  widget.animations_suppressed <- suppressed

let should_suppress_animations widget =
  match widget.sign_in_state with
  | Chatgpt_continue_in_browser _ | Chatgpt_device_code _ -> true
  | _ -> false

let set_error widget message = widget.error <- message

let cancel_active_attempt ~request_cancel widget =
  let login_id =
    match widget.sign_in_state with
    | Chatgpt_continue_in_browser state ->
        Some state.browser_login_id
    | Chatgpt_device_code state -> state.device_login_id
    | _ -> None
  in
  match widget.sign_in_state with
  | Chatgpt_continue_in_browser _ | Chatgpt_device_code _ ->
      (match login_id with
       | Some login_id ->
           cancel_login_attempt ~request_cancel login_id
       | None -> ());
      widget.sign_in_state <- Pick_mode;
      set_error widget None;
      schedule_frame widget
  | _ -> ()

let is_text_entry_active widget =
  match widget.gateway_text_entry_active with
  | Some active -> active
  | None -> (
      match widget.sign_in_state with
      | Api_key_entry _ -> true
      | Bedrock state -> state.bedrock_text_entry_active
      | Gcp state -> state.gcp_text_entry_active
      | _ -> false)

let should_suppress_printable_quit widget =
  match widget.gateway_text_entry_active with
  | Some active -> active
  | None -> (
      match widget.sign_in_state with
      | Api_key_entry state -> state.api_key_value <> ""
      | Bedrock state -> state.bedrock_text_entry_active
      | Gcp state -> state.gcp_text_entry_active
      | _ -> false)

(* keys::CONFIRM[0] / keys::CANCEL[0] *)
let confirm_binding = C.plain C.Enter
let cancel_binding = C.plain C.Esc

let is_api_login_allowed widget = widget.api_login_allowed
let is_chatgpt_login_allowed widget = widget.chatgpt_login_allowed

let displayed_sign_in_options widget =
  if option_is_alternative widget.highlighted_mode then
    [ Option_api_key ]
    @ (if widget.bedrock_setup_enabled then [ Option_bedrock ]
       else [])
    @ (if widget.gcp_setup_enabled then [ Option_gcp ] else [])
    @ (if widget.gateway_setup_enabled then [ Option_gateway ]
       else [])
  else
    [ Option_chatgpt ]
    @ (if is_chatgpt_login_allowed widget then
         [ Option_device_code ]
       else [])
    @ (if is_api_login_allowed widget then
         [ Option_other_methods ]
       else [])

let disallow_api_login widget =
  widget.highlighted_mode <- Option_chatgpt;
  set_error widget (Some api_key_disabled_message);
  widget.sign_in_state <- Pick_mode;
  schedule_frame widget

let guard_activation widget key_event =
  (* Enter and printable shortcuts can repeat as plain
     presses without a release. *)
  widget.activation_guard <-
    Some
      { C.code = key_event.C.event_code;
        modifiers = key_event.C.event_modifiers }

(* start_* host effects are recorded by name; the async
   bodies below implement their response handling. *)
let record_effect widget effect =
  widget.effects <- widget.effects @ [ effect ]

let handle_sign_in_option ~start_chatgpt_login
    ~start_device_code_login ~start_api_key_entry
    ~start_bedrock_discovery ~start_gateway_picker widget option =
  match option with
  | Option_other_methods ->
      widget.highlighted_mode <- Option_api_key;
      set_error widget None
  | Option_chatgpt ->
      if is_chatgpt_login_allowed widget then
        start_chatgpt_login widget
  | Option_device_code ->
      if is_chatgpt_login_allowed widget then
        start_device_code_login widget
  | Option_api_key ->
      if is_api_login_allowed widget then
        start_api_key_entry widget
      else disallow_api_login widget
  | Option_bedrock ->
      if widget.bedrock_setup_enabled
         && is_api_login_allowed widget
      then start_bedrock_discovery widget
      else if not (is_api_login_allowed widget) then
        disallow_api_login widget
  | Option_gcp ->
      if widget.gcp_setup_enabled && is_api_login_allowed widget
      then begin
        widget.sign_in_state <-
          Gcp { gcp_text_entry_active = false };
        set_error widget None;
        schedule_frame widget
      end
      else if not (is_api_login_allowed widget) then
        disallow_api_login widget
  | Option_gateway ->
      if widget.gateway_setup_enabled
         && is_api_login_allowed widget
      then start_gateway_picker widget
      else if not (is_api_login_allowed widget) then
        disallow_api_login widget

let activate_highlighted_mode ~handle_option widget key_event =
  let option = widget.highlighted_mode in
  if option = Option_other_methods
     || option_is_alternative option
  then guard_activation widget key_event;
  handle_option widget option

let select_option_by_index ~handle_option widget index key_event =
  if widget.sign_in_state <> Pick_mode then ()
  else
    match List.nth_opt (displayed_sign_in_options widget) index with
    | Some option
      when option <> Option_chatgpt
           || is_chatgpt_login_allowed widget ->
        widget.highlighted_mode <- option;
        activate_highlighted_mode ~handle_option widget key_event
    | _ -> ()

(* ---- rendering copy (styled span lines) ---- *)

type span = string * string
type line = span list

let plain text = (text, "")
let dim text = (text, "dim")
let cyan text = (text, "cyan")
let cyan_dim text = (text, "cyan|dim")
let green text = (text, "green")
let red text = (text, "red")
let bold text = (text, "bold")

let render_pick_mode ~confirm_text ~cancel_text ~wrapped_line_count
    ~area_width ~area_height widget =
  let any_provider =
    widget.bedrock_setup_enabled || widget.gcp_setup_enabled
    || widget.gateway_setup_enabled
  in
  let header =
    if option_is_alternative widget.highlighted_mode then
      [ [ plain "  Sign in another way" ]; [] ]
    else if any_provider then
      [ [ plain "  Choose how you want to use Codex." ]; [] ]
    else
      [ [ plain "  ";
          plain
            "Sign in with ChatGPT to use Codex as part of your \
             paid plan" ];
        [ plain "  ";
          plain "or connect an API key for usage-based billing" ];
        [] ]
  in
  let options_start = List.length header in
  let compact_options = ref [] in
  let create_mode_item idx selected_mode text description =
    let is_selected = widget.highlighted_mode = selected_mode in
    let caret = if is_selected then ">" else " " in
    let line1 =
      if is_selected then
        [ cyan_dim (Printf.sprintf "%s %d. " caret (idx + 1));
          cyan text ]
      else [ plain (Printf.sprintf "  %d. %s" (idx + 1) text) ]
    in
    let line2 =
      if is_selected then
        [ cyan_dim ("     " ^ description) ]
      else [ dim ("     " ^ description) ]
    in
    compact_options := !compact_options @ [ line1 ];
    [ line1; line2 ]
  in
  let chatgpt_description =
    if not (is_chatgpt_login_allowed widget) then
      "ChatGPT login is disabled"
    else
      "Usage included with Plus, Pro, Business, and Enterprise \
       plans"
  in
  let option_lines =
    displayed_sign_in_options widget
    |> List.mapi (fun idx option ->
           let item =
             match option with
             | Option_other_methods ->
                 create_mode_item idx option "Sign in another way"
                   (if any_provider then
                      "Use an API key or another provider"
                    else "Use an OpenAI API key")
             | Option_chatgpt ->
                 create_mode_item idx option "Sign in with ChatGPT"
                   chatgpt_description
             | Option_device_code ->
                 create_mode_item idx option
                   "Sign in with Device Code"
                   "Sign in from another device with a one-time \
                    code"
             | Option_api_key ->
                 create_mode_item idx option
                   "Use an OpenAI API key" "Pay for what you use"
             | Option_bedrock ->
                 create_mode_item idx option "Use Amazon Bedrock"
                   "Connect using your AWS credentials"
             | Option_gcp ->
                 create_mode_item idx option
                   "Use Google Cloud Vertex AI"
                   "Connect using your Google Cloud credentials"
             | Option_gateway ->
                 create_mode_item idx option use_custom_provider
                   "Choose a saved configuration or create a new \
                    one"
           in
           item @ [ [] ])
    |> List.concat
  in
  let lines = header @ option_lines in
  let options_end = List.length lines in
  let lines =
    if not (is_api_login_allowed widget) then
      lines
      @ [ [ dim
              "  API key login is disabled by this workspace. \
               Sign in with ChatGPT to continue." ];
          [] ]
    else lines
  in
  let lines =
    lines
    @ [ [ dim "  Press "; plain confirm_text;
          dim " to continue" ] ]
  in
  let lines =
    if option_is_alternative widget.highlighted_mode then
      lines
      @ [ [ dim "  Press "; plain cancel_text;
            dim " to go back" ] ]
    else lines
  in
  let lines =
    match widget.error with
    | Some err -> lines @ [ []; [ red err ] ]
    | None -> lines
  in
  (* Keep the options and confirmation hint visible in short
     terminals. *)
  if wrapped_line_count lines area_width > area_height then
    List.filteri (fun i _ -> i < options_start) lines
    @ !compact_options
    @ List.filteri (fun i _ -> i >= options_end) lines
  else lines

let render_continue_in_browser ~copy_link_text ~cancel_text widget
    state =
  let animated =
    widget.animations_enabled && not widget.animations_suppressed
  in
  if animated then
    (* Schedule a follow-up frame to keep the shimmer
       animation going (100ms). *)
    record_effect widget "schedule_frame_in_100ms";
  let title =
    [ plain "  ";
      (if animated then
         ("Finish signing in via your browser", "shimmer")
       else plain "Finish signing in via your browser") ]
  in
  let lines = [ title; [] ] in
  if state.auth_url <> "" then
    lines
    @ [ [ plain "  If the link doesn't open automatically, press ";
          plain copy_link_text; plain " to copy it:" ] ]
    @ (match widget.error with
       | Some message -> [ [ dim ("  " ^ message) ] ]
       | None -> [])
    @ [ [];
        [ plain "  ";
          (state.auth_url, "cyan|underlined") ];
        [];
        [ plain "  On a remote or headless machine? Press ";
          plain cancel_text; plain " and choose ";
          cyan "Sign in with Device Code"; plain "." ];
        [];
        [ dim "  Press "; plain cancel_text; dim " to cancel" ] ]
  else
    lines
    @ [ [ dim "  Press "; plain cancel_text; dim " to cancel" ] ]

let render_chatgpt_success_message ~confirm_text _widget =
  [ [ green "✓ Signed in with your ChatGPT account" ];
    [];
    [ plain "  You're in control" ];
    [ dim "  Learn about permissions and approvals in the ";
      ("Codex docs", "underlined|https://developers.openai.com/codex/security") ];
    [];
    [ plain "  Codex can make mistakes" ];
    [ dim "  Review the code it writes and commands it runs" ];
    [];
    [ plain "  Included with your ChatGPT plan" ];
    [ dim "  Your plan's rate limits and ";
      ("training data preferences", "underlined|https://chatgpt.com/#settings");
      plain " apply" ];
    [];
    [ cyan "  Press "; plain confirm_text; cyan " to continue" ] ]

let render_chatgpt_success _widget =
  [ [ green "✓ Signed in with your ChatGPT account" ] ]

let render_api_key_configured _widget =
  [ [ green "✓ API key configured" ];
    [];
    [ plain
        "  Codex will use usage-based billing with your API key." ] ]

let render_api_key_entry ~confirm_text ~cancel_text widget state =
  let intro =
    [ [ plain "> ";
        bold "Use your own OpenAI API key for usage-based billing" ];
      [];
      [ plain "  Paste or type your API key below." ];
      [] ]
    @ (if state.prepopulated_from_env then
         [ [ plain
               "  Detected OPENAI_API_KEY environment variable." ];
           [ dim
               "  Paste a different key if you prefer to use \
                another account." ];
           [] ]
       else [])
  in
  let content =
    if state.api_key_value = "" then
      [ dim "Paste or type your API key" ]
    else [ plain state.api_key_value ]
  in
  let footer =
    [ [ dim "  Press "; plain confirm_text; dim " to save" ];
      [ dim "  Press "; plain cancel_text; dim " to go back" ] ]
    @ (match widget.error with
       | Some error -> [ []; [ red error ] ]
       | None -> [])
  in
  (intro, content, footer)

(* ---- API key entry handling ---- *)

let handle_api_key_entry_key_event ~is_cancel ~is_confirm
    ~save_api_key widget key_event =
  match widget.sign_in_state with
  | Api_key_entry state ->
      let should_save = ref None in
      let should_request_frame = ref false in
      if is_cancel key_event then begin
        widget.sign_in_state <- Pick_mode;
        set_error widget None;
        should_request_frame := true
      end
      else if key_event.C.event_kind = `Press
              && is_confirm key_event
      then begin
        let trimmed =
          Codex_markdown_table_render.trim_whitespace
            state.api_key_value
        in
        if trimmed = "" then begin
          set_error widget (Some "API key cannot be empty");
          should_request_frame := true
        end
        else should_save := Some trimmed
      end
      else begin
        match key_event.C.event_code with
        | C.Backspace ->
            if state.prepopulated_from_env then begin
              state.api_key_value <- "";
              state.prepopulated_from_env <- false
            end
            else if state.api_key_value <> "" then
              state.api_key_value <-
                String.sub state.api_key_value 0
                  (String.length state.api_key_value - 1);
            set_error widget None;
            should_request_frame := true
        | C.Char c
          when key_event.C.event_kind = `Press
               && key_event.C.event_modifiers
                  land (C.modifier_super lor C.modifier_control
                        lor C.modifier_alt)
                  = 0 ->
            if state.prepopulated_from_env then begin
              state.api_key_value <- "";
              state.prepopulated_from_env <- false
            end;
            state.api_key_value <-
              state.api_key_value ^ String.make 1 c;
            set_error widget None;
            should_request_frame := true
        | _ -> ()
      end;
      (match !should_save with
       | Some api_key -> save_api_key widget api_key
       | None ->
           if !should_request_frame then schedule_frame widget);
      true
  | _ -> false

let handle_api_key_entry_paste widget pasted =
  let trimmed =
    Codex_markdown_table_render.trim_whitespace pasted
  in
  if trimmed = "" then false
  else
    match widget.sign_in_state with
    | Api_key_entry state ->
        if state.prepopulated_from_env then begin
          state.api_key_value <- trimmed;
          state.prepopulated_from_env <- false
        end
        else state.api_key_value <- state.api_key_value ^ trimmed;
        set_error widget None;
        schedule_frame widget;
        true
    | _ -> false

let start_api_key_entry ~read_openai_api_key_from_env widget =
  if not (is_api_login_allowed widget) then
    disallow_api_login widget
  else begin
    set_error widget None;
    let prefill = read_openai_api_key_from_env () in
    (match widget.sign_in_state with
     | Api_key_entry state ->
         if state.api_key_value = "" then begin
           match prefill with
           | Some prefill ->
               state.api_key_value <- prefill;
               state.prepopulated_from_env <- true
           | None -> state.prepopulated_from_env <- false
         end
     | _ ->
         widget.sign_in_state <-
           Api_key_entry
             { api_key_value =
                 (match prefill with Some v -> v | None -> "");
               prepopulated_from_env = prefill <> None });
    schedule_frame widget
  end

type login_account_response =
  | Login_response_api_key
  | Login_response_chatgpt of string * string
  | Login_response_other of string

let save_api_key ~login_with_api_key widget api_key =
  if not (is_api_login_allowed widget) then
    disallow_api_login widget
  else begin
    set_error widget None;
    (match login_with_api_key api_key with
     | Ok Login_response_api_key ->
         widget.error <- None;
         widget.sign_in_state <- Api_key_configured
     | Ok other ->
         let shown =
           match other with
           | Login_response_other s -> s
           | _ -> "other"
         in
         widget.error <-
           Some
             (Printf.sprintf
                "Unexpected account/login/start response: %s"
                shown);
         widget.sign_in_state <-
           Api_key_entry
             { api_key_value = api_key;
               prepopulated_from_env = false }
     | Error err ->
         widget.error <-
           Some (Printf.sprintf "Failed to save API key: %s" err);
         widget.sign_in_state <-
           Api_key_entry
             { api_key_value = api_key;
               prepopulated_from_env = false });
    schedule_frame widget
  end

let handle_existing_chatgpt_login widget =
  match widget.login_status with
  | Auth_mode mode when has_chatgpt_account mode ->
      widget.sign_in_state <- Chatgpt_success;
      schedule_frame widget;
      true
  | _ -> false

(* show_chatgpt_login_in_browser: local daemons use a remote
   request handle, but their callback is local, so the
   browser is not opened for remote-workspace targets. *)
let show_chatgpt_login_in_browser ~uses_remote_workspace
    ~open_browser widget login =
  let url = login.auth_url in
  widget.sign_in_state <- Chatgpt_continue_in_browser login;
  schedule_frame widget;
  if uses_remote_workspace then ()
  else
    match open_browser url with
    | Ok () -> ()
    | Error _ -> record_effect widget "warn_open_browser_failed"

let start_chatgpt_login ~login_with_chatgpt ~open_browser widget =
  (* If already authenticated with ChatGPT, don't start a new
     login; proceed to the success message flow. *)
  if handle_existing_chatgpt_login widget then ()
  else begin
    set_error widget None;
    (match login_with_chatgpt () with
     | Ok (Login_response_chatgpt (login_id, auth_url)) ->
         widget.error <- None;
         show_chatgpt_login_in_browser
           ~uses_remote_workspace:widget.app_server_target_remote
           ~open_browser widget
           { browser_login_id = login_id; auth_url }
     | Ok other ->
         let shown =
           match other with
           | Login_response_other s -> s
           | _ -> "other"
         in
         widget.sign_in_state <- Pick_mode;
         widget.error <-
           Some
             (Printf.sprintf
                "Unexpected account/login/start response: %s"
                shown)
     | Error err ->
         widget.sign_in_state <- Pick_mode;
         widget.error <- Some err);
    schedule_frame widget
  end

let start_device_code_login ~start_headless widget =
  if handle_existing_chatgpt_login widget then ()
  else begin
    set_error widget None;
    start_headless widget
  end

let on_account_login_completed widget ~login_id ~success ~error =
  match login_id with
  | None -> ()
  | Some login_id ->
      let is_matching =
        match widget.sign_in_state with
        | Chatgpt_continue_in_browser state ->
            state.browser_login_id = login_id
        | Chatgpt_device_code state ->
            state.device_login_id = Some login_id
        | _ -> false
      in
      if not is_matching then ()
      else begin
        if success then begin
          set_error widget None;
          widget.sign_in_state <- Chatgpt_success_message
        end
        else begin
          set_error widget error;
          widget.sign_in_state <- Pick_mode
        end;
        schedule_frame widget
      end

let on_account_updated widget auth_mode =
  widget.login_status <-
    (match auth_mode with
     | Some mode -> Auth_mode mode
     | None -> Not_authenticated)

let get_step_state widget =
  match widget.sign_in_state with
  | Pick_mode | Api_key_entry _ | Chatgpt_continue_in_browser _
  | Chatgpt_device_code _ | Chatgpt_success_message | Bedrock _
  | Gcp _ | Gateway_oauth _ | Gateway_oauth_failed _ ->
      S.Step_in_progress
  | Chatgpt_success | Api_key_configured | Bedrock_configured
  | Gcp_configured | Gateway_selected _ | Gateway_configured ->
      S.Step_complete
