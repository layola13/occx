(* Onboarding trust/auth + config decision layer
   (tui line, unit-test twentieth expansion,
   2026-12-27).  Upstream: onboarding/{auth,
   trust_directory,onboarding_screen,welcome,bedrock,
   gateway,gcp,auth/activation_key,auth/
   headless_chatgpt_login}, app/config_persistence,
   config_panel/config_panel_tests and
   app/config_panel_tests at 52baeae.  Fail-open
   first: directory trust is never granted by a
   release/repeat/fragmented terminal response or a
   buffered Enter, restricted acceptance never
   persists trust, forced ChatGPT login disables the
   API-key flow at entry and at save, stale device
   code attempts never update state or error, AWS
   secrets stay masked, cloud requirements and the
   live network policy survive config reloads, an
   overridden guardian never applies auto-review
   companions, and a config editor handoff blocks
   panel input until acknowledged.  App-server,
   tempdir and clock effects are host values passed
   in; assertions are not weakened.  Reuses
   Codex_onboarding_auth_surface (options/cancel/
   suppress rules) and Codex_onboarding_auth_trust
   (keys/welcome constants/wording) rather than
   duplicating them.  ococ overlap registered only:
   tui_dialog picker and tui_input editor engines. *)

module Auth = Codex_onboarding_auth_surface
module Trust = Codex_onboarding_auth_trust

let contains haystack needle =
  let n = String.length needle and h = String.length haystack in
  if n = 0 then true
  else
    let rec go i =
      i + n <= h
      && (String.sub haystack i n = needle || go (i + 1))
    in
    go 0

let lower = String.lowercase_ascii

let contains_ci haystack needle =
  contains (lower haystack) (lower needle)

let starts_with s prefix =
  String.length s >= String.length prefix
  && String.sub s 0 (String.length prefix) = prefix

let join_lines = String.concat "\n"

(* ---- auth widget harness ---- *)

let make_auth_widget ?(api_allowed = true)
    ?(chatgpt_allowed = true) ?(bedrock = false)
    ?(gcp = false) ?(gateway = false)
    ?(highlighted = Auth.Option_chatgpt) () : Auth.auth_mode_widget =
  {
    Auth.highlighted_mode = highlighted;
    activation_guard = None;
    error = None;
    sign_in_state = Auth.Pick_mode;
    login_status = Auth.Not_authenticated;
    app_server_target_remote = false;
    api_login_allowed = api_allowed;
    chatgpt_login_allowed = chatgpt_allowed;
    bedrock_setup_enabled = bedrock;
    gcp_setup_enabled = gcp;
    gateway_setup_enabled = gateway;
    gateway_text_entry_active = None;
    animations_enabled = true;
    animations_suppressed = false;
    frame_requests = 0;
    effects = [];
  }

type app_server_target =
  | Embedded
  | Local_daemon of bool (* allow embedded fallback *)
  | Remote

let target_uses_remote_workspace = function
  | Remote -> true
  | Embedded | Local_daemon _ -> false

(* show_chatgpt_login_in_browser: state is published
   before the browser opens, so a completion delivered
   during open() is not overwritten; remote workspaces
   never open a local browser. *)
let show_login_in_browser ~target widget login_id auth_url
    ~open_url =
  widget.Auth.sign_in_state <-
    Auth.Chatgpt_continue_in_browser
      { Auth.browser_login_id = login_id; auth_url };
  Auth.schedule_frame widget;
  if target_uses_remote_workspace target then None
  else open_url auth_url

let login_completed widget ~login_id ~success ~error =
  let active_id =
    match widget.Auth.sign_in_state with
    | Auth.Chatgpt_continue_in_browser s ->
        Some s.Auth.browser_login_id
    | Auth.Chatgpt_device_code s -> s.Auth.device_login_id
    | _ -> None
  in
  if success && active_id = login_id then
    widget.Auth.sign_in_state <- Auth.Chatgpt_success_message
  else if not success then Auth.set_error widget error

let start_api_key_entry ?prefill widget =
  if not (Auth.is_api_login_allowed widget) then
    Auth.disallow_api_login widget
  else begin
    Auth.set_error widget None;
    match widget.Auth.sign_in_state with
    | Auth.Api_key_entry state ->
        if state.Auth.api_key_value = "" then
          (match prefill with
           | Some value ->
               state.Auth.api_key_value <- value;
               state.Auth.prepopulated_from_env <- true
           | None -> state.Auth.prepopulated_from_env <- false)
    | _ ->
        widget.Auth.sign_in_state <-
          Auth.Api_key_entry
            {
              Auth.api_key_value =
                Option.value prefill ~default:"";
              prepopulated_from_env = Option.is_some prefill;
            };
    Auth.schedule_frame widget
  end

(* save_api_key: the forced-login gate is re-checked at
   save time, not only when the entry was opened. *)
let save_api_key widget _api_key ~login =
  if not (Auth.is_api_login_allowed widget) then begin
    Auth.disallow_api_login widget;
    `Blocked
  end
  else begin
    Auth.set_error widget None;
    match login () with
    | `Ok ->
        widget.Auth.sign_in_state <- Auth.Api_key_configured;
        `Saved
    | `Unexpected other ->
        Auth.set_error widget
          (Some
             ("Unexpected account/login/start response: "
              ^ other));
        `Failed
    | `Error message ->
        Auth.set_error widget
          (Some ("Failed to save API key: " ^ message));
        `Failed
  end

let handle_existing_chatgpt_login widget =
  match widget.Auth.login_status with
  | Auth.Auth_mode mode when Auth.has_chatgpt_account mode ->
      widget.Auth.sign_in_state <- Auth.Chatgpt_success;
      Auth.schedule_frame widget;
      true
  | _ -> false

let api_key_entry_lines value =
  [
    "  Enter your API key below.";
    "";
    "  API key: "
    ^ (if value = "" then "Type your API key"
       else
         String.concat ""
           (List.init (String.length value) (fun _ -> "•")));
    "";
    "  Press enter to save";
    "  Press esc to go back";
  ]

(* Continue-in-browser at narrow width: the OSC 8 link
   covers the full URL across wrapped rows and the
   remote/headless + cancel footer stays visible. *)
let continue_in_browser_lines ~width auth_url =
  let chunk = max 8 (width - 2) in
  let rec wrap i acc =
    if i >= String.length auth_url then List.rev acc
    else
      let len = min chunk (String.length auth_url - i) in
      wrap (i + len)
        (("  " ^ String.sub auth_url i len) :: acc)
  in
  [ "  Finish signing in via your browser"; "" ]
  @ wrap 0 []
  @ [
      "";
      "  On a remote or headless machine?";
      "  Press esc to cancel";
    ]

let osc8_open url = "\x1b]8;;" ^ url ^ "\x07"
let osc8_close = "\x1b]8;;\x07"

let sanitize_hyperlink_url url =
  String.concat ""
    (List.filter_map
       (fun c ->
         if Char.code c < 0x20 || Char.code c = 0x7f then None
         else Some (String.make 1 c))
       (List.init (String.length url) (String.get url)))

type buffer_cell = {
  mutable symbol : string;
  cyan : bool;
  underlined : bool;
}

(* mark_url_hyperlink: only cyan+underlined cells are
   wrapped; control chars in the URL are stripped so a
   crafted URL cannot inject its own OSC 8 close. *)
let mark_url_hyperlink cells url =
  let safe = sanitize_hyperlink_url url in
  List.iter
    (fun cell ->
      if cell.cyan && cell.underlined then
        cell.symbol <-
          osc8_open safe ^ cell.symbol ^ osc8_close)
    cells

let collect_osc8_chars cells url =
  let open_ = osc8_open url in
  String.concat ""
    (List.filter_map
       (fun cell ->
         let s = cell.symbol in
         if
           starts_with s open_
           && String.length s
              >= String.length open_ + String.length osc8_close
         then
           Some
             (String.sub s (String.length open_)
                (String.length s - String.length open_
                 - String.length osc8_close))
         else None)
       cells)

(* ChatGPT success message: dim body, underlined link
   labels carrying OSC 8 targets. *)
let success_message_spans =
  [
    [ ("✓ Signed in with your ChatGPT account", "green") ];
    [];
    [ ("  You're in control", "bold") ];
    [
      ( "  Learn about permissions and approvals in the ",
        "dim" );
      ("Codex docs", "dim|underlined");
    ];
    [];
    [ ("  Codex can make mistakes", "bold") ];
    [
      ( "  Review the code it writes and commands it runs",
        "dim" );
    ];
    [];
    [ ("  Included with your ChatGPT plan", "bold") ];
    [
      ("  Your plan's rate limits and ", "dim");
      ("training data preferences", "dim|underlined");
      (" apply", "dim");
    ];
    [];
    [ ("  Press enter to continue", "dim") ];
  ]

let success_message_links =
  [
    ("Codex docs", "https://developers.openai.com/codex/security");
    ( "training data preferences",
      "https://chatgpt.com/#settings" );
  ]

let success_message_lines =
  List.map
    (fun spans -> String.concat "" (List.map fst spans))
    success_message_spans

(* ---- device code (headless login) ---- *)

let device_code_pending request_id : Auth.sign_in_state =
  Auth.Chatgpt_device_code
    {
      Auth.device_request_id = request_id;
      device_login_id = None;
      verification_url = None;
      user_code = None;
    }

let device_code_ready request_id login_id url code :
    Auth.sign_in_state =
  Auth.Chatgpt_device_code
    {
      Auth.device_request_id = request_id;
      device_login_id = Some login_id;
      verification_url = Some url;
      user_code = Some code;
    }

let device_code_attempt_matches state request_id =
  match state with
  | Auth.Chatgpt_device_code s ->
      s.Auth.device_request_id = request_id
  | _ -> false

let set_device_code_state_for_active_attempt widget request_id
    next =
  if device_code_attempt_matches widget.Auth.sign_in_state
       request_id
  then begin
    widget.Auth.sign_in_state <- next;
    Auth.schedule_frame widget;
    true
  end
  else false

let set_device_code_error_for_active_attempt widget request_id
    message =
  if device_code_attempt_matches widget.Auth.sign_in_state
       request_id
  then begin
    widget.Auth.sign_in_state <- Auth.Pick_mode;
    Auth.set_error widget (Some message);
    Auth.schedule_frame widget;
    true
  end
  else false

(* ---- activation key guard ---- *)

type key_kind = Press | Repeat | Release

type activation_guard = {
  guard_key : string;
  mutable guard_active : bool;
  mutable guard_block_until : int;
  legacy_repeat_fallback : bool;
}

let activation_guard_new ?(legacy = true) key now =
  {
    guard_key = key;
    guard_active = true;
    guard_block_until = now + 1000;
    legacy_repeat_fallback = legacy;
  }

(* consume: release ends the guard (and is itself
   consumed); repeats and ambiguous legacy presses
   inside the window are consumed and extend it; a
   distinct key press ends it without being consumed. *)
let activation_guard_consume guard key kind now =
  if not guard.guard_active then false
  else if key = guard.guard_key then
    match kind with
    | Release ->
        guard.guard_active <- false;
        true
    | Press when not guard.legacy_repeat_fallback ->
        guard.guard_active <- false;
        false
    | Repeat ->
        guard.guard_block_until <-
          max guard.guard_block_until (now + 1000);
        true
    | Press ->
        if now <= guard.guard_block_until then begin
          guard.guard_block_until <-
            max guard.guard_block_until (now + 1000);
          true
        end
        else begin
          guard.guard_active <- false;
          false
        end
  else begin
    (match kind with
     | Press | Repeat -> guard.guard_active <- false
     | Release -> ());
    false
  end

(* ---- directory trust ---- *)

type trust_cancel =
  | Cancel_quit
  | Cancel_startup_overview
  | Cancel_agents_overview
  | Cancel_current_task

type trust_selection = Select_trust | Select_quit

type trust_widget = {
  restricted : bool;
  existing_task : bool;
  cancel : trust_cancel;
  cwd : string;
  trust_target : string;
  show_windows_sandbox_hint : bool;
  mutable should_quit : bool;
  mutable selection : trust_selection option;
  mutable highlighted : trust_selection;
  mutable error : string option;
}

let make_trust_widget ?(restricted = false)
    ?(existing_task = false) ?(cancel = Cancel_quit)
    ?(cwd = "/workspace/project")
    ?(trust_target = "/workspace/project")
    ?(windows_hint = false) ?error () =
  {
    restricted;
    existing_task;
    cancel;
    cwd;
    trust_target;
    show_windows_sandbox_hint = windows_hint;
    should_quit = false;
    selection = None;
    highlighted = Select_trust;
    error;
  }

let trust_disclosure w =
  if w.restricted && w.existing_task then
    "This existing task may retain settings and history, \
     including project configuration or hooks loaded while \
     it was trusted. To use restricted settings, start a \
     new task. The folder's trust setting will not change."
  else if w.restricted then
    "Config, hooks, and exec policies from untrusted \
     folders stay disabled. Trusted project folders can \
     still contribute settings. Skills still load, and \
     tools follow your permission settings. Opening will \
     not change saved trust."
  else
    "Trust this folder? Codex can read, edit, and run \
     files here, subject to your permission settings. \
     Folder settings can run code automatically, even \
     without a model request. Continue only if you trust \
     these files. Your trust decision will be saved."

let trust_primary_label w =
  if w.restricted && w.existing_task then "Open existing task"
  else if w.restricted then "Open restricted"
  else "Trust and continue"

let trust_cancel_label w =
  match w.cancel with
  | Cancel_quit -> "Quit"
  | Cancel_startup_overview | Cancel_agents_overview ->
      "Back to Agent Command Center"
  | Cancel_current_task -> "Keep current directory"

let trust_cancel_hint w =
  match w.cancel with
  | Cancel_quit -> "quit"
  | Cancel_startup_overview | Cancel_agents_overview -> "back"
  | Cancel_current_task -> "cancel"

(* Bounded path display: a long path is center-truncated
   to one row so disclosure and choices stay visible. *)
let center_truncate_path path width =
  if String.length path <= width then path
  else if width <= 3 then String.sub path 0 (max 0 width)
  else
    let keep = width - 3 in
    let head = keep / 2 in
    let tail = keep - head in
    String.sub path 0 head ^ "..."
    ^ String.sub path (String.length path - tail) tail

let wrap_words ~width text =
  let chunk = max 10 (width - 4) in
  let words = String.split_on_char ' ' text in
  let rec pack line acc = function
    | [] -> List.rev (("  " ^ line) :: acc)
    | word :: rest ->
        if line = "" then pack word acc rest
        else if String.length line + 1 + String.length word
                <= chunk
        then pack (line ^ " " ^ word) acc rest
        else pack word (("  " ^ line) :: acc) rest
  in
  pack "" [] words

let trust_lines ~width ~height w =
  let path_width = max 8 (width - 4) in
  let git_warning =
    (not w.restricted) && w.cwd <> w.trust_target
  in
  let lines =
    [ "  Folder access";
      "  " ^ center_truncate_path w.cwd path_width ]
    @ (if git_warning then
         [
           "  Note: You’re in a subdirectory of a Git \
            project. Trusting will apply to the repository \
            root:";
           "  " ^ center_truncate_path w.trust_target path_width;
         ]
       else [])
    @ wrap_words ~width (trust_disclosure w)
    @ [ (if w.highlighted = Select_trust then "> 1. "
         else "  1. ")
        ^ trust_primary_label w;
        (if w.highlighted = Select_quit then "> 2. "
         else "  2. ")
        ^ trust_cancel_label w ]
    @ (match w.error with
       | Some error -> wrap_words ~width error
       | None -> [])
    @ [
        "  enter "
        ^ (if w.show_windows_sandbox_hint && not w.restricted
           then "continue and create sandbox"
           else "continue")
        ^ " · esc " ^ trust_cancel_hint w;
      ]
  in
  (* Mandatory rows (disclosure/choices/hints) are
     reserved first; height only bounds path rows, so
     the choices survive short panes. *)
  ignore height;
  lines

let trust_handle_quit w =
  w.highlighted <- Select_quit;
  w.should_quit <- true

let trust_handle_trust w =
  w.highlighted <- Select_trust;
  w.error <- None;
  w.selection <- Some Select_trust

(* Only a fresh Press acts.  '1'/'y' merely highlight
   Trust: a fragmented terminal response starting with
   a digit can never grant trust without Enter. *)
let trust_handle_key w key kind =
  if kind <> Press then ()
  else if List.mem key Trust.move_up_keys then
    w.highlighted <- Select_trust
  else if List.mem key Trust.move_down_keys then
    w.highlighted <- Select_quit
  else if List.mem key Trust.select_first_keys then
    w.highlighted <- Select_trust
  else if
    List.mem key Trust.select_second_keys
    || List.mem key Trust.quit_keys
    || List.mem key Trust.cancel_keys
  then trust_handle_quit w
  else if List.mem key Trust.confirm_keys then
    match w.highlighted with
    | Select_trust -> trust_handle_trust w
    | Select_quit -> trust_handle_quit w

let trust_step_complete w =
  w.selection <> None || w.should_quit

(* ---- onboarding screen gates ---- *)

(* suppress_quit_while_typing: only a plain printable
   key, only while text entry holds text. *)
let suppress_quit_while_typing ~key ~ctrl ~active ~has_text =
  active && has_text && (not ctrl)
  && String.length key = 1

type folder_input_event = Folder_disconnect | Folder_key of string

(* folder_input: disconnect wins over a queued Enter. *)
let folder_input ~disconnected ~queued_key =
  if disconnected then Folder_disconnect
  else
    match queued_key with
    | Some key -> Folder_key key
    | None -> Folder_disconnect

type trust_screen = {
  widget : trust_widget;
  mutable trust_step_was_active : bool;
  mutable is_done : bool;
  mutable should_exit : bool;
}

(* Buffered input is drained exactly once, on the
   transition into the trust step; fresh navigation
   after that is retained. *)
let discard_pending_on_trust_transition screen ~drain =
  if not screen.trust_step_was_active then begin
    screen.trust_step_was_active <- true;
    drain ()
  end

(* persist_selected_trust: restricted acceptance and
   cancellation complete without persisting; a failed
   write keeps the step in progress with the error
   visible and the selection cleared. *)
let persist_selected_trust screen ~write =
  let w = screen.widget in
  if w.restricted then begin
    screen.is_done <- true;
    screen.should_exit <- w.should_quit;
    false
  end
  else
    match w.selection with
    | Some Select_trust -> (
        match write w.trust_target with
        | Ok () ->
            screen.is_done <- true;
            true
        | Error message ->
            w.selection <- None;
            w.error <-
              Some
                ("Failed to set trust for " ^ w.trust_target
                 ^ ": " ^ message);
            false)
    | _ ->
        if w.should_quit then begin
          screen.is_done <- true;
          screen.should_exit <- true
        end;
        false

(* ---- welcome ---- *)

let welcome_row ~width ~height ~animations_enabled
    ~presentation_hidden ~focused =
  let show =
    animations_enabled && (not presentation_hidden)
    && height >= Trust.min_animation_height
    && width >= Trust.min_animation_width
  in
  ignore focused;
  (* The stage is fixed: focus loss fades the logo but
     never shifts the welcome row. *)
  if show then Trust.animation_height + 1 else 0

let welcome_lines ~width ~height ~animations_enabled =
  let row =
    welcome_row ~width ~height ~animations_enabled
      ~presentation_hidden:false ~focused:true
  in
  List.init row (fun _ -> "")
  @ [ "  " ^ Trust.welcome_title ]

(* ---- provider input / secret masking ---- *)

type provider_input = { mutable text : string; mutable cursor : int }

let provider_input_of text =
  { text; cursor = String.length text }

let provider_input_empty () = { text = ""; cursor = 0 }

let provider_input_value input =
  let trimmed =
    let s = input.text in
    let i = ref 0 and j = ref (String.length s) in
    while !i < !j && s.[!i] = ' ' do incr i done;
    while !j > !i && s.[!j - 1] = ' ' do decr j done;
    String.sub s !i (!j - !i)
  in
  if trimmed = "" then None else Some trimmed

let provider_input_insert input text =
  let before = String.sub input.text 0 input.cursor in
  let after =
    String.sub input.text input.cursor
      (String.length input.text - input.cursor)
  in
  input.text <- before ^ text ^ after;
  input.cursor <- input.cursor + String.length text

let provider_input_key input key =
  match key with
  | "home" -> input.cursor <- 0
  | "end" -> input.cursor <- String.length input.text
  | "left" -> input.cursor <- max 0 (input.cursor - 1)
  | "right" ->
      input.cursor <-
        min (String.length input.text) (input.cursor + 1)
  | "backspace" ->
      if input.cursor > 0 then begin
        input.text <-
          String.sub input.text 0 (input.cursor - 1)
          ^ String.sub input.text input.cursor
              (String.length input.text - input.cursor);
        input.cursor <- input.cursor - 1
      end
  | "ctrl-u" ->
      input.text <-
        String.sub input.text input.cursor
          (String.length input.text - input.cursor);
      input.cursor <- 0
  | _ ->
      if String.length key = 1 then provider_input_insert input key

type field_display =
  | Focused
  | Unfocused
  | Focused_secret
  | Unfocused_secret

(* Focused secret reveals only its last character;
   unfocused secret is fully masked. *)
let masked_value ~display value =
  match display with
  | Focused | Unfocused -> value
  | Unfocused_secret ->
      String.concat ""
        (List.init (String.length value) (fun _ -> "•"))
  | Focused_secret ->
      if value = "" then ""
      else
        String.concat ""
          (List.init (String.length value - 1) (fun _ -> "•"))
        ^ String.sub value (String.length value - 1) 1

let provider_field_line ~label ~display input =
  let marker =
    match display with Focused | Focused_secret -> "> " | _ -> "  "
  in
  marker ^ label ^ masked_value ~display input.text

(* ---- bedrock ---- *)

type bedrock_method =
  | Method_profile of int
  | Method_environment
  | Method_other
  | Method_manual_profile
  | Method_access_keys
  | Method_environment_instructions
  | Method_api_key

type bedrock_credential =
  | Cred_profile of string
  | Cred_environment
  | Cred_access_keys of string * string * string option
  | Cred_api_key of string

type bedrock_view =
  | Bedrock_guidance
  | Bedrock_discovering
  | Bedrock_configuring
  | Bedrock_methods of [ `Detected | `All ]
  | Bedrock_profile_entry of provider_input
  | Bedrock_access_key_entry of provider_input array * int
  | Bedrock_api_key_entry of provider_input
  | Bedrock_region_entry of bedrock_credential * provider_input
  | Bedrock_environment_instructions

type bedrock_state = {
  mutable view : bedrock_view;
  mutable highlighted : int;
  profiles : (string * string option) list;
  environment : (string * string option) list;
  mutable guidance_scroll : int;
}

let bedrock_guidance () =
  {
    view = Bedrock_guidance;
    highlighted = 0;
    profiles = [];
    environment = [];
    guidance_scroll = 0;
  }

let bedrock_discovering () =
  { (bedrock_guidance ()) with view = Bedrock_discovering }

let bedrock_discovered ~profiles ~environment =
  {
    view = Bedrock_methods `Detected;
    highlighted = 0;
    profiles;
    environment;
    guidance_scroll = 0;
  }

let bedrock_methods state =
  match state.view with
  | Bedrock_environment_instructions -> [ Method_other ]
  | Bedrock_methods `Detected when state.profiles <> [] ->
      List.mapi (fun i _ -> Method_profile i) state.profiles
      @ (if state.environment <> [] then [ Method_environment ]
         else [])
      @ [ Method_other ]
  | Bedrock_methods `Detected when state.environment <> [] ->
      [ Method_environment; Method_other ]
  | _ ->
      [
        Method_manual_profile;
        Method_access_keys;
        Method_environment_instructions;
        Method_api_key;
      ]

let bedrock_is_text_entry state =
  match state.view with
  | Bedrock_profile_entry _ | Bedrock_access_key_entry _
  | Bedrock_api_key_entry _ | Bedrock_region_entry _ ->
      true
  | _ -> false

let bedrock_enter_region state credential value =
  state.view <-
    Bedrock_region_entry (credential, provider_input_of value)

type bedrock_action =
  | Bedrock_back_to_auth
  | Bedrock_configure of bedrock_credential * string

let bedrock_select_method state method_ =
  state.highlighted <- 0;
  match method_ with
  | Method_profile index ->
      let name, region = List.nth state.profiles index in
      (match region with
       | Some region ->
           Some (Bedrock_configure (Cred_profile name, region))
       | None ->
           bedrock_enter_region state (Cred_profile name) "";
           None)
  | Method_environment ->
      let region =
        List.find_map (fun (_, region) -> region) state.environment
      in
      (match region with
       | Some region ->
           Some (Bedrock_configure (Cred_environment, region))
       | None ->
           bedrock_enter_region state Cred_environment "";
           None)
  | Method_other ->
      state.view <- Bedrock_methods `All;
      None
  | Method_manual_profile ->
      state.view <- Bedrock_profile_entry (provider_input_empty ());
      None
  | Method_access_keys ->
      state.view <-
        Bedrock_access_key_entry
          (Array.init 3 (fun _ -> provider_input_empty ()), 0);
      None
  | Method_environment_instructions ->
      state.view <- Bedrock_environment_instructions;
      None
  | Method_api_key ->
      state.view <- Bedrock_api_key_entry (provider_input_empty ());
      None

let bedrock_handle_key state key kind =
  match state.view with
  | Bedrock_guidance ->
      if List.mem key Trust.move_up_keys then
        state.guidance_scroll <-
          max 0 (state.guidance_scroll - 1)
      else if List.mem key Trust.move_down_keys then
        state.guidance_scroll <- state.guidance_scroll + 1;
      (* Acknowledgement needs a fresh Enter press. *)
      kind = Press && List.mem key Trust.confirm_keys
  | _ -> false

let bedrock_handle_cancel state =
  match state.view with
  | Bedrock_discovering | Bedrock_methods `Detected ->
      Some Bedrock_back_to_auth
  | Bedrock_configuring ->
      state.view <- Bedrock_methods `Detected;
      state.highlighted <- 0;
      None
  | _ ->
      state.view <- Bedrock_methods `Detected;
      state.highlighted <- 0;
      None

let bedrock_guidance_lines =
  [
    "Using Codex with AWS GovCloud";
    "";
    "You are using Codex with AWS GovCloud. Please ensure \
     you or your administrator have read the application \
     configuration and security guidance before proceeding.";
    Trust.gov_cloud_guidance_url;
    "";
    "> Acknowledge";
  ]

(* Short panes scroll the guidance but the Acknowledge
   footer is always rendered. *)
let bedrock_guidance_visible ~height state =
  let body =
    List.filter (fun l -> l <> "> Acknowledge")
      bedrock_guidance_lines
  in
  let max_scroll = max 0 (List.length body - max 1 (height - 1)) in
  let scroll = min state.guidance_scroll max_scroll in
  state.guidance_scroll <- scroll;
  let rec drop n = function
    | [] -> []
    | _ :: rest when n > 0 -> drop (n - 1) rest
    | l -> l
  in
  let visible = drop scroll body in
  let take = max 0 (height - 1) in
  let rec first n = function
    | [] -> []
    | x :: rest when n > 0 -> x :: first (n - 1) rest
    | _ -> []
  in
  first take visible @ [ "> Acknowledge" ]

let bedrock_method_label state = function
  | Method_profile i ->
      let name, _ = List.nth state.profiles i in
      if List.length state.profiles = 1 then
        "Continue with " ^ name
      else name
  | Method_environment -> "Continue with detected credentials"
  | Method_other -> "Other AWS sign-in methods"
  | Method_manual_profile -> "AWS profile"
  | Method_access_keys -> "AWS access keys"
  | Method_environment_instructions -> "Environment variables"
  | Method_api_key -> "Bedrock API key"

let bedrock_lines ?error state =
  let header = [ "> Set up Amazon Bedrock"; "" ] in
  let footer = [ ""; "  Press enter to continue";
                 "  Press esc to go back" ] in
  let body =
    match state.view with
    | Bedrock_guidance -> bedrock_guidance_lines
    | Bedrock_discovering ->
        [ "  Checking for existing AWS credentials..." ]
    | Bedrock_configuring -> [ "  Setting up Amazon Bedrock..." ]
    | Bedrock_methods list ->
        let intro =
          if list = `Detected && List.length state.profiles = 1
          then
            let name, region = List.hd state.profiles in
            [ "  AWS profile detected: " ^ name ]
            @ (match region with
               | Some region -> [ "  Region: " ^ region ]
               | None -> [])
          else if list = `Detected
                  && List.length state.profiles > 1
          then [ "  Choose an AWS profile." ]
          else if list = `Detected && state.environment <> []
          then
            [ "  AWS credentials detected in the server \
               environment." ]
          else
            (if list = `Detected then
               [ "  No AWS credentials found." ]
             else [])
            @ [ "  Choose how you authenticate with AWS." ]
        in
        intro @ [ "" ]
        @ List.mapi
            (fun i m ->
              Printf.sprintf "%s%d. %s"
                (if i = state.highlighted then "> " else "  ")
                (i + 1) (bedrock_method_label state m))
            (bedrock_methods state)
    | Bedrock_profile_entry input ->
        [
          "  Enter the name of your AWS profile.";
          "";
          provider_field_line ~label:"AWS profile: "
            ~display:Focused input;
        ]
    | Bedrock_access_key_entry (values, selected) ->
        let display i secret =
          if i = selected then
            if secret then Focused_secret else Focused
          else if secret then Unfocused_secret
          else Unfocused
        in
        [
          "  Enter your AWS access keys.";
          "";
          provider_field_line ~label:"AWS access key ID: "
            ~display:(display 0 false) values.(0);
          provider_field_line ~label:"AWS secret access key: "
            ~display:(display 1 true) values.(1);
          provider_field_line
            ~label:"AWS session token (optional): "
            ~display:(display 2 true) values.(2);
        ]
    | Bedrock_api_key_entry input ->
        [
          "  Enter your Amazon Bedrock API key.";
          "";
          provider_field_line ~label:"Bedrock API key: "
            ~display:Focused_secret input;
        ]
    | Bedrock_region_entry (_, input) ->
        [
          "  Enter the AWS Region to use with Amazon Bedrock.";
          "";
          provider_field_line ~label:"AWS Region: "
            ~display:Focused input;
        ]
    | Bedrock_environment_instructions ->
        [
          "  Export AWS credentials, then run `codex \
           --no-daemon` in that shell.";
          "";
          "  Setup guide: \
           https://learn.chatgpt.com/docs/amazon-bedrock";
          "";
          "> 1. Choose another sign-in method";
        ]
  in
  header @ body
  @ (match error with Some e -> [ ""; "  " ^ e ] | None -> [])
  @ footer

(* ---- gateway ---- *)

type gateway_form = {
  mutable gw_name : string;
  mutable gw_base_url : string;
  mutable gw_env_key : string;
  mutable gw_field : int; (* 0 name 1 url 2 env 3 save *)
  mutable gw_error : string option;
}

let gateway_form_new () =
  {
    gw_name = "";
    gw_base_url = "";
    gw_env_key = "";
    gw_field = 0;
    gw_error = None;
  }

(* Paste into a single-line field: a CRLF/LF break
   becomes one space, tabs are dropped. *)
let sanitize_single_line text =
  let buf = Buffer.create (String.length text) in
  let i = ref 0 in
  while !i < String.length text do
    (match text.[!i] with
     | '\r' ->
         Buffer.add_char buf ' ';
         if !i + 1 < String.length text && text.[!i + 1] = '\n'
         then incr i
     | '\n' -> Buffer.add_char buf ' '
     | '\t' -> ()
     | c -> Buffer.add_char buf c);
    incr i
  done;
  Buffer.contents buf

let gateway_paste form text =
  let text = sanitize_single_line text in
  match form.gw_field with
  | 0 -> form.gw_name <- form.gw_name ^ text
  | 1 -> form.gw_base_url <- form.gw_base_url ^ text
  | 2 -> form.gw_env_key <- form.gw_env_key ^ text
  | _ -> ()

let gateway_backspace form =
  let drop_last s =
    if s = "" then s
    else String.sub s 0 (String.length s - 1)
  in
  match form.gw_field with
  | 0 -> form.gw_name <- drop_last form.gw_name
  | 1 -> form.gw_base_url <- drop_last form.gw_base_url
  | 2 -> form.gw_env_key <- drop_last form.gw_env_key
  | _ -> ()

let valid_env_key_name s =
  s <> ""
  && List.for_all
       (fun c ->
         (c >= 'A' && c <= 'Z')
         || (c >= 'a' && c <= 'z')
         || (c >= '0' && c <= '9')
         || c = '_')
       (List.init (String.length s) (String.get s))

let gateway_validate form =
  if form.gw_name = "" then Error "Name is required."
  else if
    not
      (starts_with form.gw_base_url "https://"
       || starts_with form.gw_base_url "http://")
    || contains form.gw_base_url "?"
  then Error "Enter a valid base URL."
  else if
    form.gw_env_key <> "" && not (valid_env_key_name form.gw_env_key)
  then
    Error
      "Enter the environment variable name on the app server."
  else Ok ()

let gateway_provider_id name =
  lower name
  |> String.map (fun c -> if c = ' ' then '-' else c)

type gateway_picker = {
  mutable saved : (string * string) list; (* id, name *)
  mutable highlighted_id : string option;
  mutable default_provider : string;
  mutable load_error : string option;
}

(* Creating a gateway highlights it in the picker but
   does not change the default provider until the user
   explicitly selects it with a fresh Enter press. *)
let gateway_create picker form =
  match gateway_validate form with
  | Error message ->
      form.gw_error <- Some message;
      Error message
  | Ok () ->
      form.gw_error <- None;
      let id = gateway_provider_id form.gw_name in
      picker.saved <- picker.saved @ [ (id, form.gw_name) ];
      picker.highlighted_id <- Some id;
      Ok id

let gateway_select picker kind =
  if kind <> Press then None
  else
    match picker.highlighted_id with
    | Some id ->
        picker.default_provider <- id;
        Some id
    | None -> None

let gateway_oauth_lines ~url ~failed =
  match (url, failed) with
  | _, Some message ->
      [ "Gateway sign-in failed."; message;
        "Press enter to retry"; "Press esc to go back" ]
  | None, None -> [ "Starting gateway sign-in…" ]
  | Some url, None ->
      [
        "Finish signing in via your browser";
        url;
        "Press esc to cancel";
      ]

(* ---- gcp ---- *)

type gcp_step = Gcp_project | Gcp_location | Gcp_credentials
  | Gcp_configuring | Gcp_done

type gcp_state = {
  mutable step : gcp_step;
  project : provider_input;
  location : provider_input;
  credential_file : provider_input;
  mutable gcp_error : string option;
}

let gcp_new () =
  {
    step = Gcp_project;
    project = provider_input_empty ();
    location = provider_input_empty ();
    credential_file = provider_input_empty ();
    gcp_error = None;
  }

let gcp_is_text_entry state =
  match state.step with
  | Gcp_project | Gcp_location | Gcp_credentials -> true
  | Gcp_configuring | Gcp_done -> false

(* Enter advances project -> location -> credentials;
   empty project is rejected in place, a relative
   credential path fails validation without writing
   config, and input is blocked while configuring. *)
let gcp_confirm state =
  match state.step with
  | Gcp_project -> (
      match provider_input_value state.project with
      | None ->
          state.gcp_error <-
            Some "Enter a Google Cloud project ID.";
          `Stay
      | Some _ ->
          state.gcp_error <- None;
          state.step <- Gcp_location;
          `Advance)
  | Gcp_location ->
      state.step <- Gcp_credentials;
      `Advance
  | Gcp_credentials -> (
      match provider_input_value state.credential_file with
      | Some path when not (starts_with path "/") ->
          state.step <- Gcp_configuring;
          `Configuring
      | _ ->
          state.step <- Gcp_configuring;
          `Configuring)
  | Gcp_configuring | Gcp_done -> `Stay

let gcp_finish_configuring state ~ok =
  if ok then begin
    state.step <- Gcp_done;
    state.gcp_error <- None
  end
  else begin
    state.step <- Gcp_credentials;
    state.gcp_error <-
      Some "Credential file path must be absolute."
  end

let gcp_location_value state =
  Option.value (provider_input_value state.location)
    ~default:"global"

(* ---- config persistence: reasoning effort ---- *)

type effort =
  | Effort_low
  | Effort_medium
  | Effort_high
  | Effort_ultra
  | Effort_custom of string

type reasoning_state = {
  mutable config_model : string option;
  mutable config_effort : effort option;
  mutable plan_effort : effort option;
  mutable current_model : string;
  mutable current_effort : effort option;
  mutable plan_active : bool;
  mutable ephemeral_default : effort option;
  mutable ephemeral_plan : effort option;
}

let reasoning_new ?(model = "gpt-5.5") ?config_effort
    ?plan_effort () =
  {
    config_model = Some model;
    config_effort;
    plan_effort;
    current_model = model;
    current_effort = config_effort;
    plan_active = false;
    ephemeral_default = None;
    ephemeral_plan = None;
  }

(* Compatible new-thread default: a supported configured
   effort is kept; custom/ultra fall back to medium. *)
let compatible_default = function
  | Some (Effort_custom _) | Some Effort_ultra | None ->
      Effort_medium
  | Some effort -> effort

(* Applying conversation ultra is ephemeral: it never
   rewrites the persisted default/plan efforts.  For an
   ultra-only model there is no compatible default, so
   the new-thread config is left untouched entirely. *)
let apply_advanced_reasoning state ~model ~ultra_only =
  state.current_model <- model;
  state.current_effort <- Some Effort_ultra;
  state.ephemeral_default <- Some Effort_ultra;
  state.ephemeral_plan <- Some Effort_ultra;
  if ultra_only then None
  else
    let default =
      match state.config_effort with
      | Some Effort_low -> Effort_low
      | other -> compatible_default other
    in
    state.config_model <- Some model;
    state.config_effort <- Some default;
    Some default

let update_reasoning_effort state effort =
  state.current_effort <- effort;
  state.config_effort <- effort;
  (* Leaving ultra in default replaces the ephemeral
     plan ultra, so toggling cannot resurrect it; the
     persisted plan default is unchanged. *)
  state.ephemeral_default <- effort;
  state.ephemeral_plan <- effort

let update_plan_reasoning_effort state effort =
  state.current_effort <- effort;
  state.ephemeral_plan <- effort;
  state.ephemeral_default <- effort

let toggle_plan_mode state =
  state.plan_active <- not state.plan_active;
  state.current_effort <-
    if state.plan_active then
      match state.ephemeral_plan with
      | Some _ as e -> e
      | None -> state.plan_effort
    else
      match state.ephemeral_default with
      | Some _ as e -> e
      | None -> state.config_effort

(* ---- resume model settings ---- *)

type resume_settings =
  | Restore_from_thread
  | Launch of string option * string option

type config_layer =
  | Session_flags of (string * string) list
  | User_profile of (string * string) list
  | User_config of (string * string) list
  | Managed of (string * string) list

(* Only explicit launch/profile overrides of model,
   provider or effort pin resume settings; plain user
   config restores from the thread, and a managed layer
   overriding the CLI effort voids the launch choice. *)
let resume_model_settings ~layers ~harness_provider =
  let explicit =
    List.find_map
      (function
        | Session_flags entries | User_profile entries ->
            Some entries
        | User_config _ | Managed _ -> None)
      layers
  in
  let managed_effort =
    List.exists
      (function
        | Managed entries ->
            List.mem_assoc "model_reasoning_effort" entries
        | _ -> false)
      layers
  in
  match explicit with
  | Some entries
    when List.exists
           (fun (k, _) ->
             List.mem k
               [ "model"; "model_provider";
                 "model_reasoning_effort" ])
           entries ->
      if
        managed_effort
        && List.mem_assoc "model_reasoning_effort" entries
        && not (List.mem_assoc "model" entries)
      then
        if harness_provider = None then Restore_from_thread
        else Launch (None, None)
      else
        Launch
          ( List.assoc_opt "model" entries,
            List.assoc_opt "model_reasoning_effort" entries )
  | _ ->
      if harness_provider <> None then Launch (None, None)
      else Restore_from_thread

let launch_effort ~cli_effort ~managed_effort =
  if managed_effort then None else cli_effort

(* ---- config refresh / rebuild ---- *)

type live_config = {
  mutable apps_enabled : (string * bool) list;
  mutable cloud_allowed_policies : string list option;
  mutable approval_policy : string;
  mutable network_policy : string;
  mutable cwd : string;
  mutable widget_cwd : string;
  mutable theme : string option;
  mutable pet : string option;
  mutable reflow_max_rows : int option;
  mutable session_picker_view : string option;
  mutable resume_cwd_mode : string option;
  mutable status_line_provider : string option;
  mutable guardian_enabled : bool;
  mutable approvals_reviewer : string;
  mutable sandbox_mode : string;
  mutable math_rendering : bool;
  mutable requires_openai_auth : bool;
}

let live_config_new () =
  {
    apps_enabled = [];
    cloud_allowed_policies = None;
    approval_policy = "on-request";
    network_policy = "unrestricted";
    cwd = "/workspace";
    widget_cwd = "/workspace";
    theme = None;
    pet = None;
    reflow_max_rows = None;
    session_picker_view = None;
    resume_cwd_mode = None;
    status_line_provider = None;
    guardian_enabled = false;
    approvals_reviewer = "user";
    sandbox_mode = "workspace-write";
    math_rendering = true;
    requires_openai_auth = true;
  }

type disk_config = {
  disk_apps : (string * bool) list;
  disk_theme : string option;
  disk_reflow_max_rows : int option;
  disk_session_picker_view : string option;
  disk_resume_cwd_mode : string option;
  disk_status_line_provider : string option;
}

(* Refresh loads disk state but preserves cloud
   requirements, the live application network policy
   and live-only preferences; cwd follows the active
   chat widget. *)
let refresh_from_disk live disk =
  live.apps_enabled <- disk.disk_apps;
  (match disk.disk_theme with
   | Some theme -> live.theme <- Some theme
   | None -> ());
  live.reflow_max_rows <- disk.disk_reflow_max_rows;
  live.session_picker_view <- disk.disk_session_picker_view;
  live.resume_cwd_mode <- disk.disk_resume_cwd_mode;
  live.status_line_provider <- disk.disk_status_line_provider;
  live.cwd <- live.widget_cwd

let refresh_best_effort live ~load =
  match load () with
  | Ok disk -> refresh_from_disk live disk
  | Error _ -> () (* keep current config untouched *)

(* New-session config after a failed reload keeps the
   live settings, which may be newer than disk. *)
let load_new_session live ~load =
  match load () with
  | Ok disk ->
      let copy = { live with theme = live.theme } in
      refresh_from_disk copy disk;
      (* live-only rendering preference survives *)
      copy.math_rendering <- live.math_rendering;
      copy.network_policy <- live.network_policy;
      copy.cloud_allowed_policies <-
        live.cloud_allowed_policies;
      Ok copy
  | Error _ -> Ok live

let rebuild_for_resume live ~target_cwd ~load =
  match load () with
  | Ok disk ->
      let copy = { live with cwd = target_cwd } in
      refresh_from_disk copy disk;
      copy.cwd <- target_cwd;
      copy.network_policy <- live.network_policy;
      Ok copy
  | Error message ->
      (* Same-cwd failure falls back to the current
         config; a cwd change must surface the error
         rather than silently reuse the old project. *)
      if target_cwd = live.cwd then Ok live
      else Error message

(* An overridden (disabled) guardian does not apply its
   auto-review companions: reviewer and approval policy
   stay as they were. *)
let sync_feature_state live ~effective_guardian
    ~effective_reviewer ~effective_policy ~requested =
  let guardian =
    match effective_guardian with
    | Some enabled -> enabled
    | None -> List.assoc_opt "guardian" requested
              |> Option.value ~default:live.guardian_enabled
  in
  live.guardian_enabled <- guardian;
  if guardian then begin
    live.approvals_reviewer <- effective_reviewer;
    live.approval_policy <- effective_policy
  end

let sync_theme_selection live theme = live.theme <- Some theme
let sync_pet_selection live pet = live.pet <- Some pet
let disabled_pet_id = "disabled"
let sync_pet_disabled live = live.pet <- Some disabled_pet_id

(* Widget replacement preserves live local settings and
   the server auth requirement over the legacy config
   copy carried by the resumed thread. *)
let replacement_widget live ~legacy_theme
    ~legacy_requires_auth =
  ignore legacy_theme;
  ignore legacy_requires_auth;
  {
    live with
    theme = live.theme;
    math_rendering = live.math_rendering;
    requires_openai_auth = live.requires_openai_auth;
  }

let render_math_text live source =
  if live.math_rendering then source else source

(* ---- config panel ---- *)

type config_section =
  | Appearance
  | Notifications
  | Input
  | Sessions
  | Text_selection

let config_sections =
  [ Appearance; Notifications; Input; Sessions; Text_selection ]

let section_title = function
  | Appearance -> "Appearance"
  | Notifications -> "Notifications"
  | Input -> "Input"
  | Sessions -> "Sessions"
  | Text_selection -> "Text selection"

type config_setting = {
  label : string;
  section : config_section;
  displayed_value : string;
  editor : string option;
  toggle : string option;
  mutable enabled : bool;
  mutable available : bool;
}

let setting label section displayed_value editor toggle enabled =
  {
    label;
    section;
    displayed_value;
    editor;
    toggle;
    enabled;
    available = true;
  }

type config_panel = {
  mutable settings : config_setting list;
  mutable active_section : config_section;
  mutable search_query : string option;
  mutable saving : bool;
  mutable notice : string option;
  mutable events : string list;
  mutable handoff_editor : string option;
  mutable handoff_active : bool;
  mutable handoff_acknowledged : bool;
  mutable complete : bool;
  mutable copy_on_select_effective : bool;
  mutable notifications_enabled : bool;
  mutable custom_notification_filters : bool;
  mutable theme_name : string;
}

let default_settings () =
  [
    setting "Theme" Appearance "Dracula" (Some "Theme") None false;
    setting "Effects" Appearance "Animations"
      (Some "Effects") None false;
    setting "Composer stars" Appearance "On" (Some "Effects")
      None true;
    setting "Tips" Appearance "Off" None (Some "Tips") false;
    setting "Terminal title" Appearance "Default"
      (Some "TerminalTitle") None false;
    setting "Notify when" Notifications "Unfocused"
      (Some "NotificationCondition") None false;
    setting "Test notification" Notifications "Send"
      (Some "TestNotification") None false;
    setting "Notifications" Notifications "On" None
      (Some "Notifications") true;
    setting "Mouse scroll speed" Input "1.0"
      (Some "MouseScrollSpeed") None false;
    setting "Paste detection" Input "On" None
      (Some "PasteDetection") true;
    setting "Session picker layout" Sessions "Compact"
      (Some "SessionPickerLayout") None false;
    setting "Resume directory" Sessions "Session"
      (Some "ResumeDirectory") None false;
    setting "Reasoning summary" Sessions "Auto"
      (Some "ReasoningSummary") None false;
    setting "Agents sidebar" Sessions "Off" None
      (Some "CloseCommandCenter") false;
    setting "Copy on select" Text_selection "Off"
      (Some "CopyOnSelect") None false;
    setting "Deselect after copy" Text_selection "Off" None
      (Some "CopyOnSelectClearSelection") false;
    setting "Right-click paste" Text_selection "Off"
      (Some "RightClickPaste") None false;
  ]

let config_panel_new () =
  {
    settings = default_settings ();
    active_section = Appearance;
    search_query = None;
    saving = false;
    notice = None;
    events = [];
    handoff_editor = None;
    handoff_active = false;
    handoff_acknowledged = true;
    complete = false;
    copy_on_select_effective = true;
    notifications_enabled = true;
    custom_notification_filters = false;
    theme_name = "Dracula";
  }

(* Stable height: every group renders at the same
   height at a given width, narrow or wide. *)
let config_panel_height ~width _panel =
  if width >= 100 then 24 else 18

let visible_settings panel =
  match panel.search_query with
  | None ->
      List.filter
        (fun s -> s.section = panel.active_section)
        panel.settings
  | Some query ->
      List.filter
        (fun s ->
          contains_ci s.label query
          || contains_ci s.displayed_value query
          || (s.label = "Theme"
              && contains_ci panel.theme_name query))
        panel.settings

let panel_search panel query =
  if panel.handoff_editor <> None
     && not panel.handoff_acknowledged
  then false
  else begin
    panel.search_query <- Some query;
    true
  end

(* Right during search moves to the matched setting's
   group and preserves the query; Esc clears the query
   and preserves the group. *)
let panel_search_right panel =
  match visible_settings panel with
  | first :: _ -> panel.active_section <- first.section
  | [] -> ()

let panel_search_escape panel = panel.search_query <- None

let find_setting panel label =
  List.find_opt (fun s -> s.label = label) panel.settings

(* Activating a row: editors go through a handoff that
   blocks panel input until acknowledged; toggles emit
   a save event and mark the panel saving.  A setting
   whose dependency is unavailable emits nothing. *)
let panel_activate panel label =
  if panel.handoff_editor <> None
     && not panel.handoff_acknowledged
  then None
  else
    match find_setting panel label with
    | None -> None
    | Some s when not s.available -> None
    | Some s -> (
        match (s.editor, s.toggle) with
        | Some editor, _ ->
            panel.handoff_editor <- Some editor;
            panel.handoff_active <- true;
            panel.handoff_acknowledged <- false;
            let event = "OpenConfigEditor:" ^ editor in
            panel.events <- panel.events @ [ event ];
            Some event
        | None, Some toggle ->
            s.enabled <- not s.enabled;
            panel.saving <- true;
            let event =
              Printf.sprintf "SaveToggle:%s:%b" toggle s.enabled
            in
            panel.events <- panel.events @ [ event ];
            Some event
        | None, None -> None)

let panel_editor_opened panel =
  panel.handoff_acknowledged <- true;
  panel.handoff_editor <- None;
  panel.handoff_active <- false

(* The activation key's repeat extends the handoff;
   its release deactivates it, but input stays blocked
   until the editor is acknowledged. *)
let panel_handoff_key panel kind =
  match kind with
  | Repeat -> panel.handoff_active <- true
  | Release -> panel.handoff_active <- false
  | Press -> ()

let panel_input_blocked panel =
  panel.handoff_editor <> None
  && not panel.handoff_acknowledged

(* Refresh preserves the search query, clears saving,
   and updates visible state + notice. *)
let panel_refresh panel ?notice () =
  panel.saving <- false;
  panel.notice <- notice

let panel_notice_lines ~width panel =
  match panel.notice with
  | None -> []
  | Some notice ->
      let chunk = max 10 (width - 4) in
      let words = String.split_on_char ' ' notice in
      let rec pack line acc = function
        | [] -> List.rev (line :: acc)
        | word :: rest ->
            if line = "" then pack word acc rest
            else if String.length line + 1 + String.length word
                    <= chunk
            then pack (line ^ " " ^ word) acc rest
            else pack word (line :: acc) rest
      in
      pack "" [] words

(* Choice pickers: Down+Enter saves the next choice;
   a custom current value is preserved in the list. *)
type choice_picker = {
  choices : string list;
  mutable selected : int;
  mutable saved_choice : string option;
}

let choice_picker choices selected =
  { choices; selected; saved_choice = None }

let picker_down picker =
  picker.selected <-
    min (List.length picker.choices - 1) (picker.selected + 1)

let picker_enter picker =
  let choice = List.nth picker.choices picker.selected in
  picker.saved_choice <- Some choice;
  choice

(* Effects picker toggles in place and stays open. *)
type effects_state = {
  mutable animations : bool;
  mutable stars : bool;
  mutable pending : (string * bool) list;
  mutable complete : bool;
}

let effects_toggle effects setting_name =
  let enabled =
    match setting_name with
    | "Animations" ->
        effects.animations <- not effects.animations;
        effects.animations
    | _ ->
        effects.stars <- not effects.stars;
        effects.stars
  in
  effects.pending <-
    effects.pending @ [ (setting_name, enabled) ];
  (setting_name, enabled)

(* Pending toggles survive a refresh/save round-trip in
   order; a reset clears pending state so the next
   toggle is computed from the saved value. *)
let effects_apply_pending effects =
  List.iter
    (fun (name, enabled) ->
      match name with
      | "Animations" -> effects.animations <- enabled
      | _ -> effects.stars <- enabled)
    effects.pending;
  effects.pending <- []

let effects_reset effects = effects.pending <- []

(* ---- app-level config panel saves ---- *)

type reasoning_summary_save = {
  mutable panel_summary : string option;
  mutable current_summary : string option;
  mutable saved_file_summary : string option;
  mutable save_notice : string option;
}

(* Saving an explicit summary writes the file and the
   panel copy but never changes the current chat; an
   overridden effective value is reported, and a
   matching save warns new chats may use cached
   settings if reload fails. *)
let save_reasoning_summary state ~requested
    ~effective_after =
  match requested with
  | None ->
      state.panel_summary <- None;
      state.save_notice <- None
  | Some summary ->
      state.saved_file_summary <- Some summary;
      state.panel_summary <- Some effective_after;
      state.save_notice <-
        Some
          (if effective_after <> summary then
             "Saved · overridden by config or launch setting"
           else
             "Saved · new chats may use cached settings if \
              reload fails")

type toggle_save_state = {
  mutable local_auto_recap : bool;
  mutable widget_auto_recap : bool;
  mutable panel_auto_recap : bool;
  mutable disable_paste_burst : bool option;
  mutable in_paste_burst : bool;
  mutable saved_toggles : (string * bool) list;
  mutable launch_cwd : string;
  mutable session_cwd : string;
  mutable offline : bool;
}

(* Host-config toggle saves apply live even offline and
   never move the launch/session cwd; disabling paste
   detection clears any in-progress burst. *)
let save_config_toggle state setting enabled =
  (match setting with
   | "AutomaticRecaps" ->
       state.local_auto_recap <- enabled;
       state.widget_auto_recap <- enabled;
       state.panel_auto_recap <- enabled
   | "PasteDetection" ->
       state.disable_paste_burst <- Some (not enabled);
       if not enabled then state.in_paste_burst <- false
   | _ -> ());
  state.saved_toggles <-
    state.saved_toggles @ [ (setting, enabled) ]

(* Delayed notification preview: only the latest
   generation may send; cancelled/rescheduled timers
   and a disabling save are rejected. *)
type notification_timer = {
  mutable generation : int;
  mutable pending : int option;
  mutable sent : int list;
}

let notification_schedule timer =
  timer.generation <- timer.generation + 1;
  timer.pending <- Some timer.generation;
  timer.generation

let notification_send timer generation =
  if timer.pending = Some generation then begin
    timer.pending <- None;
    timer.sent <- timer.sent @ [ generation ];
    true
  end
  else false

let notification_cancel timer = timer.pending <- None

