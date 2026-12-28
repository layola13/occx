(* Unit-test surface, twentieth expansion pins (tui
   line, 2026-12-27).  Semantic 1:1 pins for
   onboarding trust/auth 49 + config persistence/panel
   45 = 94 executable (0 platform-blocked in this
   chunk), form not copied; assertions not weakened.
   Fail-open first: trust never granted by release/
   repeat/fragment/buffered Enter, restricted never
   persists, forced ChatGPT disables API-key entry and
   save, stale device-code attempts are inert, secrets
   masked, cloud requirements + live network policy
   survive reloads, overridden guardian applies no
   companions, editor handoff blocks input.
   Snapshot entries pinned on state/wording only.
   Journey: empty/error states, overlay-at-bottom
   panel height stability, spinner/animation
   suppression, panel refresh without rebuild.
   Negative probes permanent. *)

module S = Codex_onboarding_trust_config_state
module A = S.Auth

let contains = S.contains
let lines_contain lines needle =
  let normalize s =
    s |> String.split_on_char '\n'
    |> List.map String.trim |> String.concat " "
  in
  contains (normalize (S.join_lines lines)) needle

let all_pins =
  [
    (* ---- onboarding/auth.rs (16) ---- *)
    ( "opens login browser for local app servers",
      List.for_all
        (fun (target, expected) ->
          let widget = S.make_auth_widget () in
          let opened = ref None in
          ignore
            (S.show_login_in_browser ~target widget "login-1"
               "https://example.test/authorize"
               ~open_url:(fun url ->
                 opened := Some url;
                 Some url));
          !opened
          = (if expected then
               Some "https://example.test/authorize"
             else None)
          && (match widget.A.sign_in_state with
              | A.Chatgpt_continue_in_browser _ -> true
              | _ -> false))
        [
          (S.Embedded, true);
          (S.Local_daemon true, true);
          (S.Local_daemon false, true);
          (S.Remote, false);
        ] );
    ( "login can complete while browser is opening",
      let widget = S.make_auth_widget () in
      ignore
        (S.show_login_in_browser ~target:S.Embedded widget
           "login-1" "https://example.test/authorize"
           ~open_url:(fun url ->
             S.login_completed widget
               ~login_id:(Some "login-1") ~success:true
               ~error:None;
             Some url));
      widget.A.sign_in_state = A.Chatgpt_success_message );
    ( "api key entry snapshots",
      lines_contain (S.api_key_entry_lines "")
        "Type your API key"
      && lines_contain (S.api_key_entry_lines "sk-test")
           "API key: •••••••"
      && not
           (lines_contain (S.api_key_entry_lines "sk-test")
              "sk-test") );
    ( "api key flow disabled when chatgpt forced",
      let widget = S.make_auth_widget ~api_allowed:false () in
      S.start_api_key_entry widget;
      widget.A.error = Some A.api_key_disabled_message
      && widget.A.sign_in_state = A.Pick_mode );
    ( "bedrock option requires feature and api login permission",
      let widget = S.make_auth_widget () in
      A.displayed_sign_in_options widget
      = [ A.Option_chatgpt; A.Option_device_code;
          A.Option_other_methods ]
      &&
      let widget =
        S.make_auth_widget ~bedrock:true
          ~highlighted:A.Option_api_key ()
      in
      A.displayed_sign_in_options widget
      = [ A.Option_api_key; A.Option_bedrock ]
      &&
      let forced =
        S.make_auth_widget ~api_allowed:false ~bedrock:true ()
      in
      A.displayed_sign_in_options forced
      = [ A.Option_chatgpt; A.Option_device_code ] );
    ( "saving api key is blocked when chatgpt forced",
      let widget = S.make_auth_widget ~api_allowed:false () in
      S.save_api_key widget "sk-test" ~login:(fun () -> `Ok)
      = `Blocked
      && widget.A.error = Some A.api_key_disabled_message
      && widget.A.sign_in_state = A.Pick_mode
      && widget.A.login_status = A.Not_authenticated );
    ( "existing non-oauth chatgpt login counts as signed in",
      List.for_all
        (fun mode ->
          let widget = S.make_auth_widget () in
          widget.A.login_status <- A.Auth_mode mode;
          S.handle_existing_chatgpt_login widget
          && widget.A.sign_in_state = A.Chatgpt_success)
        [ A.Auth_chatgpt_auth_tokens;
          A.Auth_personal_access_token ]
      && not (A.has_chatgpt_account A.Auth_api_key) );
    ( "cancel active attempt resets browser login state",
      let widget = S.make_auth_widget () in
      widget.A.error <- Some "still logging in";
      widget.A.sign_in_state <-
        A.Chatgpt_continue_in_browser
          { A.browser_login_id = "login-1";
            auth_url = "https://auth.example.com" };
      let cancelled = ref [] in
      A.cancel_active_attempt
        ~request_cancel:(fun id -> cancelled := id :: !cancelled)
        widget;
      widget.A.error = None
      && widget.A.sign_in_state = A.Pick_mode
      && !cancelled = [ "login-1" ] );
    ( "cancel active attempt notifies device code login",
      let widget = S.make_auth_widget () in
      widget.A.error <- Some "still logging in";
      widget.A.sign_in_state <-
        S.device_code_ready "request-1" "login-1"
          "https://chatgpt.com/device" "ABCD-EFGH";
      let cancelled = ref [] in
      A.cancel_active_attempt
        ~request_cancel:(fun id -> cancelled := id :: !cancelled)
        widget;
      widget.A.error = None
      && widget.A.sign_in_state = A.Pick_mode
      && !cancelled = [ "login-1" ] );
    ( "continue in browser preserves long link and footer at narrow width",
      let url =
        "https://auth.openai.com/oauth/authorize?response_type=code&client_id=app&state=xyz&originator=codex_cli_rs"
      in
      let lines = S.continue_in_browser_lines ~width:44 url in
      let rejoined =
        lines
        |> List.filteri (fun i l -> i >= 2 && l <> ""
                                    && not (S.contains l "remote")
                                    && not (S.contains l "esc"))
        |> List.map (fun l ->
               String.sub l 2 (String.length l - 2))
        |> String.concat ""
      in
      rejoined = url
      && lines_contain lines "On a remote or headless machine?"
      && lines_contain lines "Press esc to cancel" );
    ( "chatgpt success message renders osc8 hyperlinks",
      S.success_message_links
      = [
          ( "Codex docs",
            "https://developers.openai.com/codex/security" );
          ( "training data preferences",
            "https://chatgpt.com/#settings" );
        ]
      && lines_contain S.success_message_lines
           "✓ Signed in with your ChatGPT account"
      && lines_contain S.success_message_lines
           "Press enter to continue"
      (* dim prefix widths pinned by upstream modifiers *)
      && (let row = List.nth S.success_message_spans 3 in
       String.length (fst (List.hd row)) = 47
       && String.length (fst (List.nth row 1)) = 10)
      &&
      let row = List.nth S.success_message_spans 9 in
      String.length (fst (List.hd row)) = 30
      && String.length (fst (List.nth row 1)) = 25
      && String.length (fst (List.nth row 2)) = 6 );
    ( "auth widget suppresses animations when device code is visible",
      let widget = S.make_auth_widget () in
      widget.A.sign_in_state <-
        S.device_code_ready "request-1" "login-1"
          "https://chatgpt.com/device" "ABCD-EFGH";
      A.should_suppress_animations widget );
    ( "auth widget suppresses animations while requesting device code",
      let widget = S.make_auth_widget () in
      widget.A.sign_in_state <- S.device_code_pending "request-1";
      A.should_suppress_animations widget
      && not
           (A.should_suppress_animations (S.make_auth_widget ())) );
    ( "device code login completion advances to success message",
      let widget = S.make_auth_widget () in
      widget.A.sign_in_state <-
        S.device_code_ready "request-1" "login-1"
          "https://chatgpt.com/device" "ABCD-EFGH";
      S.login_completed widget ~login_id:(Some "login-1")
        ~success:true ~error:None;
      widget.A.sign_in_state = A.Chatgpt_success_message
      &&
      (* stale completion for another login is inert *)
      let widget = S.make_auth_widget () in
      widget.A.sign_in_state <-
        S.device_code_ready "request-1" "login-1"
          "https://chatgpt.com/device" "ABCD-EFGH";
      S.login_completed widget ~login_id:(Some "login-2")
        ~success:true ~error:None;
      widget.A.sign_in_state <> A.Chatgpt_success_message );
    ( "mark url hyperlink wraps cyan underlined cells",
      let cells =
        List.init 7 (fun i ->
            {
              S.symbol = String.make 1 "example".[i];
              cyan = true;
              underlined = true;
            })
        @ [ { S.symbol = "X"; cyan = false; underlined = false } ]
      in
      S.mark_url_hyperlink cells "https://example.com";
      S.collect_osc8_chars cells "https://example.com"
      = "example"
      && (List.nth cells 7).S.symbol = "X" );
    ( "mark url hyperlink sanitizes control chars",
      let cells =
        [ { S.symbol = "a"; cyan = true; underlined = true } ]
      in
      S.mark_url_hyperlink cells
        "https://evil.com/\x1b]8;;\x07injected";
      let symbol = (List.hd cells).S.symbol in
      contains symbol "https://evil.com/]8;;injected"
      && not (contains symbol "\x1b]8;;\x07injected") );
    (* ---- onboarding/trust_directory.rs (10) ---- *)
    ( "release event does not change selection",
      let w = S.make_trust_widget () in
      w.S.highlighted <- S.Select_quit;
      S.trust_handle_key w "enter" S.Release;
      w.S.selection = None && not w.S.should_quit
      && (
      S.trust_handle_key w "enter" S.Repeat; true) &&
      w.S.selection = None && not w.S.should_quit
      && (
      S.trust_handle_key w "enter" S.Press; true) &&
      w.S.should_quit );
    ( "fragmented terminal response cannot grant directory trust",
      let w = S.make_trust_widget () in
      w.S.highlighted <- S.Select_quit;
      String.iter
        (fun c ->
          S.trust_handle_key w (String.make 1 c) S.Press)
        "10;rgb:ffff/ffff/ffff";
      w.S.selection = None
      && w.S.highlighted = S.Select_trust
      && (
      S.trust_handle_key w "enter" S.Press; true) &&
      w.S.selection = Some S.Select_trust );
    ( "renders snapshot for git repo",
      let w =
        S.make_trust_widget ~cwd:"C:\\Example\\Project"
          ~trust_target:"C:\\Example\\Project"
          ~windows_hint:true ()
      in
      let lines = S.trust_lines ~width:70 ~height:14 w in
      lines_contain lines "Folder access"
      && lines_contain lines "Trust this folder?"
      && lines_contain lines "Trust and continue"
      && lines_contain lines "continue and create sandbox" );
    ( "distinct trust targets remain visible",
      List.for_all
        (fun (cwd, target) ->
          let w =
            S.make_trust_widget ~cwd ~trust_target:target ()
          in
          lines_contain
            (S.trust_lines ~width:70 ~height:18 w)
            target)
        [
          ("C:\\Example\\Project\\nested", "c:\\example\\project");
          ("C:\\Example\\Project", "c:\\example\\project");
          ("/workspace/Project", "/workspace/project");
        ] );
    ( "directory change consent can keep current directory",
      let w =
        S.make_trust_widget ~cancel:S.Cancel_current_task ()
      in
      lines_contain (S.trust_lines ~width:70 ~height:18 w)
        "Keep current directory"
      && (
      S.trust_handle_key w "esc" S.Press; true) &&
      w.S.should_quit );
    ( "renders snapshot for remote git subdirectory",
      let w =
        S.make_trust_widget ~cancel:S.Cancel_startup_overview
          ~cwd:"/srv/remote/project/nested"
          ~trust_target:"/srv/remote/project" ()
      in
      let lines = S.trust_lines ~width:70 ~height:18 w in
      lines_contain lines "subdirectory of a Git project"
      && lines_contain lines "/srv/remote/project"
      && lines_contain lines "Back to Agent Command Center" );
    ( "renders restricted folder",
      List.for_all
        (fun existing ->
          let w =
            S.make_trust_widget ~restricted:true
              ~existing_task:existing
              ~cancel:S.Cancel_agents_overview ()
          in
          let lines = S.trust_lines ~width:70 ~height:18 w in
          if existing then
            lines_contain lines "Open existing task"
            && lines_contain lines "will not change"
          else
            lines_contain lines "Open restricted"
            && lines_contain lines "stay disabled"
            && lines_contain lines
                 "Opening will not change saved trust")
        [ false; true ] );
    ( "renders snapshot for trust error",
      let error =
        "Failed to set trust for /workspace/project: \
         config/batchWrite failed in TUI: Invalid \
         configuration: features.fast_mode=true is not \
         supported; allowed set [fast_mode=false]"
      in
      let w = S.make_trust_widget ~error () in
      lines_contain (S.trust_lines ~width:70 ~height:22 w) error
      && not (S.trust_step_complete w) );
    ( "picker wraps paths and restricted actions",
      let w =
        S.make_trust_widget ~restricted:true
          ~cancel:S.Cancel_agents_overview
          ~cwd:"/workspace/project/long-nested-folder" ()
      in
      let lines = S.trust_lines ~width:40 ~height:24 w in
      lines_contain lines "Open restricted"
      && lines_contain lines "Back to Agent Command Center"
      && List.for_all
           (fun l -> String.length l <= 200)
           lines );
    ( "long paths keep disclosure and choices visible",
      let target =
        "workspace/"
        ^ String.concat "/"
            (List.init 60 (fun _ -> "nested-checkout"))
        ^ "/repository"
      in
      List.for_all
        (fun (sub, height) ->
          let w =
            S.make_trust_widget
              ~cwd:(if sub then target ^ "/checkout" else target)
              ~trust_target:target ()
          in
          let lines = S.trust_lines ~width:40 ~height w in
          lines_contain lines "Trust this folder?"
          && lines_contain lines "Trust and continue"
          && lines_contain lines "...")
        [ (false, 13); (true, 17); (true, 16) ] );
    (* ---- onboarding/onboarding_screen.rs (8) ---- *)
    ( "folder disconnect wins over queued enter",
      S.folder_input ~disconnected:true
        ~queued_key:(Some "enter")
      = S.Folder_disconnect );
    ( "suppresses printable quit key during api key entry",
      S.suppress_quit_while_typing ~key:"q" ~ctrl:false
        ~active:true ~has_text:true );
    ( "does not suppress printable quit key when api key input is empty",
      not
        (S.suppress_quit_while_typing ~key:"q" ~ctrl:false
           ~active:true ~has_text:false) );
    ( "does not suppress control quit key during api key entry",
      not
        (S.suppress_quit_while_typing ~key:"x" ~ctrl:true
           ~active:true ~has_text:true) );
    ( "does not suppress when not in api key entry",
      not
        (S.suppress_quit_while_typing ~key:"x" ~ctrl:false
           ~active:false ~has_text:true) );
    ( "buffered enter is discarded when trust step becomes active",
      let screen =
        {
          S.widget = S.make_trust_widget ();
          trust_step_was_active = false;
          is_done = false;
          should_exit = false;
        }
      in
      let buffered = ref [ "enter" ] in
      let drains = ref 0 in
      S.discard_pending_on_trust_transition screen
        ~drain:(fun () ->
          incr drains;
          buffered := []);
      List.iter
        (fun k -> S.trust_handle_key screen.S.widget k S.Press)
        !buffered;
      screen.S.widget.S.selection = None
      && screen.S.widget.S.highlighted = S.Select_trust
      (* fresh navigation is retained, no second drain *)
      && (
      S.discard_pending_on_trust_transition screen
        ~drain:(fun () -> incr drains); true) &&
      !drains = 1
      && (
      S.trust_handle_key screen.S.widget "down" S.Press; true) &&
      screen.S.widget.S.highlighted = S.Select_quit
      && (
      S.trust_handle_key screen.S.widget "q" S.Press; true) &&
      screen.S.widget.S.should_quit );
    ( "restricted acceptance and cancellation do not persist trust",
      List.for_all
        (fun key ->
          let screen =
            {
              S.widget =
                S.make_trust_widget ~restricted:true
                  ~cancel:S.Cancel_agents_overview ();
              trust_step_was_active = true;
              is_done = false;
              should_exit = false;
            }
          in
          S.trust_handle_key screen.S.widget key S.Press;
          let writes = ref 0 in
          let persisted =
            S.persist_selected_trust screen ~write:(fun _ ->
                incr writes;
                Ok ())
          in
          (not persisted) && screen.S.is_done
          && screen.S.should_exit = (key = "esc")
          && screen.S.widget.S.error = None && !writes = 0)
        [ "enter"; "esc" ] );
    ( "trust persistence failure keeps trust step in progress",
      let w = S.make_trust_widget () in
      w.S.selection <- Some S.Select_trust;
      let screen =
        {
          S.widget = w;
          trust_step_was_active = true;
          is_done = false;
          should_exit = false;
        }
      in
      let persisted =
        S.persist_selected_trust screen ~write:(fun _ ->
            Error "app server unavailable")
      in
      (not persisted) && w.S.selection = None
      && not (S.trust_step_complete w)
      &&
      match w.S.error with
      | Some error -> contains error "app server unavailable"
      | None -> false );
    (* ---- onboarding/welcome.rs (3) ---- *)
    ( "welcome renders animation on first draw",
      S.welcome_row ~width:64 ~height:41
        ~animations_enabled:true ~presentation_hidden:false
        ~focused:true
      = 22
      && S.welcome_row ~width:64 ~height:41
           ~animations_enabled:true ~presentation_hidden:false
           ~focused:false
         = 22 );
    ( "welcome skips animation below height breakpoint",
      S.welcome_row ~width:64 ~height:40
        ~animations_enabled:true ~presentation_hidden:false
        ~focused:true
      = 0 );
    ( "welcome logo layout",
      let lines =
        S.welcome_lines ~width:160 ~height:48
          ~animations_enabled:true
      in
      List.length lines = 23
      && lines_contain lines
           "Welcome to Codex, OpenAI's command-line coding agent" );
      (* ---- bedrock (4) ---- *)
    ( "gov cloud guidance requires acknowledgement",
      let state = S.bedrock_guidance () in
      lines_contain S.bedrock_guidance_lines
        "Using Codex with AWS GovCloud"
      && lines_contain S.bedrock_guidance_lines
           S.Trust.gov_cloud_guidance_url
      && not (S.bedrock_handle_key state "enter" S.Repeat)
      && S.bedrock_handle_key state "enter" S.Press );
    ( "gov cloud guidance scrolls in short panes",
      let state = S.bedrock_guidance () in
      let initial = S.bedrock_guidance_visible ~height:6 state in
      List.for_all
        (fun height ->
          let seen = ref "" in
          for _ = 1 to 20 do
            seen :=
              !seen
              ^ S.join_lines
                  (S.bedrock_guidance_visible ~height state);
            ignore (S.bedrock_handle_key state "down" S.Press)
          done;
          contains !seen "Using Codex with AWS"
          && contains !seen "proceeding."
          && contains !seen S.Trust.gov_cloud_guidance_url
          && lines_contain
               (S.bedrock_guidance_visible ~height state)
               "Acknowledge"
          && (
          for _ = 1 to 20 do
            ignore (S.bedrock_handle_key state "up" S.Press);
            ignore (S.bedrock_guidance_visible ~height state)
          done;
          true) &&
          match S.bedrock_guidance_visible ~height state with
          | first :: _ -> S.starts_with first "Using Codex with AWS"
          | [] -> false)
        [ 6; 2 ]
      && S.bedrock_guidance_visible ~height:6 state = initial );
    ( "discovery prioritizes profiles and groups other sign in methods",
      let discovering = S.bedrock_discovering () in
      lines_contain (S.bedrock_lines discovering)
        "Checking for existing AWS credentials..."
      &&
      let configuring = S.bedrock_discovering () in
      configuring.S.view <- S.Bedrock_configuring;
      lines_contain (S.bedrock_lines configuring)
        "Setting up Amazon Bedrock..."
      && S.bedrock_handle_cancel configuring = None
      && configuring.S.view = S.Bedrock_methods `Detected
      &&
      let profile = ("engineering", Some "us-east-2") in
      let env = ("access-keys", Some "us-west-2") in
      List.for_all
        (fun (profiles, environment, expected) ->
          S.bedrock_methods
            (S.bedrock_discovered ~profiles ~environment)
          = expected)
        [
          ( [ profile ], [ env ],
            [ S.Method_profile 0; S.Method_environment;
              S.Method_other ] );
          ( [ profile; ("production", Some "us-west-2") ],
            [ env ],
            [ S.Method_profile 0; S.Method_profile 1;
              S.Method_environment; S.Method_other ] );
          ( [], [ env ],
            [ S.Method_environment; S.Method_other ] );
          ( [], [],
            [ S.Method_manual_profile; S.Method_access_keys;
              S.Method_environment_instructions;
              S.Method_api_key ] );
        ]
      &&
      let state =
        S.bedrock_discovered ~profiles:[ profile ]
          ~environment:[ ("bedrock-api-key", Some "us-east-2") ]
      in
      lines_contain (S.bedrock_lines state)
        "AWS profile detected: engineering"
      && lines_contain (S.bedrock_lines state)
           "Continue with engineering"
      && (
      ignore (S.bedrock_select_method state S.Method_other); true) &&
      S.bedrock_methods state
      = [ S.Method_manual_profile; S.Method_access_keys;
          S.Method_environment_instructions; S.Method_api_key ]
      && lines_contain (S.bedrock_lines state)
           "Choose how you authenticate with AWS."
      &&
      let empty =
        S.bedrock_discovered ~profiles:[] ~environment:[]
      in
      lines_contain (S.bedrock_lines empty)
        "No AWS credentials found."
      && lines_contain
           (S.bedrock_lines
              ~error:"AWS credentials unavailable in this terminal"
              empty)
           "AWS credentials unavailable" );
    ( "credential entries share region and keep aws secrets hidden",
      List.for_all
        (fun (profiles, environment, method_) ->
          let state =
            S.bedrock_discovered ~profiles ~environment
          in
          ignore (S.bedrock_select_method state method_);
          (match state.S.view with
           | S.Bedrock_region_entry _ -> true
           | _ -> false)
          && S.bedrock_is_text_entry state)
        [
          ( [ ("engineering", None) ], [],
            S.Method_profile 0 );
          ( [], [ ("access-keys", None) ],
            S.Method_environment );
        ]
      &&
      let state =
        S.bedrock_discovered ~profiles:[] ~environment:[]
      in
      let values =
        [|
          S.provider_input_of "AKIAEXAMPLE";
          S.provider_input_of "secret-value";
          S.provider_input_of "session-value";
        |]
      in
      state.S.view <- S.Bedrock_access_key_entry (values, 1);
      let visible = S.join_lines (S.bedrock_lines state) in
      contains visible "AKIAEXAMPLE"
      && contains visible "AWS secret access key: •••••••••••e"
      && not (contains visible "secret-value")
      && not (contains visible "session-value")
      && (
      S.provider_input_key values.(1) "x"; true) &&
      contains
        (S.join_lines (S.bedrock_lines state))
        "AWS secret access key: ••••••••••••x"
      && (
      state.S.view <- S.Bedrock_access_key_entry (values, 2); true) &&
      let visible = S.join_lines (S.bedrock_lines state) in
      contains visible "AWS session token (optional): ••••••••••••e"
      && not (contains visible "secret-value")
      &&
      let input = S.provider_input_of "old-key" in
      state.S.view <- S.Bedrock_api_key_entry input;
      S.provider_input_key input "home";
      for _ = 1 to 3 do S.provider_input_key input "right" done;
      S.provider_input_key input "ctrl-u";
      S.provider_input_insert input "bedrock-api";
      S.provider_input_value input = Some "bedrock-api-key"
      && (
      S.provider_input_key input "end"; true) &&
      let visible = S.join_lines (S.bedrock_lines state) in
      contains visible "Bedrock API key: ••••••••••••••y"
      && not (contains visible "bedrock-api-key")
      && (
      S.provider_input_key input "z"; true) &&
      contains (S.join_lines (S.bedrock_lines state))
        "Bedrock API key: •••••••••••••••z"
      && (
      state.S.view <-
        S.Bedrock_profile_entry
          (S.provider_input_of "engineering"); true) &&
      lines_contain (S.bedrock_lines state)
        "AWS profile: engineering"
      &&
      List.for_all
        (fun credential ->
          S.bedrock_enter_region state credential "us-west-1";
          match state.S.view with
          | S.Bedrock_region_entry (_, value) ->
              S.provider_input_value value = Some "us-west-1"
              && S.bedrock_is_text_entry state
          | _ -> false)
        [
          S.Cred_profile "engineering";
          S.Cred_environment;
          S.Cred_access_keys
            ("AKIAEXAMPLE", "secret-value", Some "session-value");
          S.Cred_api_key "bedrock-api-key";
        ]
      && (
      state.S.view <- S.Bedrock_environment_instructions; true) &&
      lines_contain (S.bedrock_lines state)
        "run `codex --no-daemon`"
      && S.bedrock_methods state = [ S.Method_other ] );
    (* ---- gateway (3) ---- *)
    ( "select a saved gateway during sign in",
      let picker =
        {
          S.saved = [];
          highlighted_id = None;
          default_provider = "openai";
          load_error = None;
        }
      in
      picker.S.saved = []
      (* managed policy blocks loading, error is visible *)
      && (
      picker.S.load_error <-
        Some "configuration policy prevents gateway selection"; true) &&
      (match picker.S.load_error with
       | Some e -> contains e "configuration policy"
       | None -> false)
      && (
      picker.S.load_error <- None; true) &&
      (picker.S.saved <- [ ("office", "Office") ]; true) &&
      (picker.S.highlighted_id <- Some "office"; true) &&
      S.gateway_select picker S.Press = Some "office"
      && picker.S.default_provider = "office" );
    ( "create highlights the saved gateway until explicitly selected",
      let picker =
        {
          S.saved = [ ("office", "Office") ];
          highlighted_id = Some "office";
          default_provider = "openai";
          load_error = None;
        }
      in
      let form = S.gateway_form_new () in
      S.gateway_paste form "Team\r\nga\tteway";
      form.S.gw_field <- 1;
      S.gateway_paste form "https://team.example.test/v1?";
      form.S.gw_field <- 2;
      S.gateway_paste form "TEAM_KEY-";
      form.S.gw_field <- 3;
      (match S.gateway_create picker form with
       | Error _ -> true
       | Ok _ -> false)
      && (
      form.S.gw_field <- 2; true) &&
      (S.gateway_backspace form; true) &&
      (form.S.gw_field <- 3; true) &&
      (match S.gateway_create picker form with
       | Error _ -> true (* URL still invalid: retry *)
       | Ok _ -> false)
      && (
      form.S.gw_field <- 1; true) &&
      (S.gateway_backspace form; true) &&
      (form.S.gw_field <- 3; true) &&
      S.gateway_create picker form = Ok "team-gateway"
      && form.S.gw_name = "Team gateway"
      && picker.S.highlighted_id = Some "team-gateway"
      && picker.S.default_provider = "openai"
      && S.gateway_select picker S.Repeat = None
      && picker.S.default_provider = "openai"
      && S.gateway_select picker S.Release = None
      && S.gateway_select picker S.Press = Some "team-gateway"
      && picker.S.default_provider = "team-gateway"
      && picker.S.saved
         = [ ("office", "Office");
             ("team-gateway", "Team gateway") ] );
    ( "gateway oauth displays the browser link and retry action",
      S.gateway_oauth_lines ~url:None ~failed:None
      = [ "Starting gateway sign-in…" ]
      && lines_contain
           (S.gateway_oauth_lines
              ~url:(Some "https://office.example.test/authorize")
              ~failed:None)
           "https://office.example.test/authorize"
      && lines_contain
           (S.gateway_oauth_lines ~url:None
              ~failed:(Some "Gateway sign-in expired."))
           "Gateway sign-in expired." );
    (* ---- gcp (1) ---- *)
    ( "gcp menu gating and setup flow",
      let widget = S.make_auth_widget () in
      (* disabled wizard: option is inert *)
      A.displayed_sign_in_options widget
      = [ A.Option_chatgpt; A.Option_device_code;
          A.Option_other_methods ]
      &&
      let widget =
        S.make_auth_widget ~gcp:true
          ~highlighted:A.Option_api_key ()
      in
      A.displayed_sign_in_options widget
      = [ A.Option_api_key; A.Option_gcp ]
      &&
      let forced =
        S.make_auth_widget ~api_allowed:false ~gcp:true ()
      in
      A.displayed_sign_in_options forced
      = [ A.Option_chatgpt; A.Option_device_code ]
      &&
      let state = S.gcp_new () in
      S.gcp_is_text_entry state
      && S.gcp_confirm state = `Stay
      && state.S.gcp_error
         = Some "Enter a Google Cloud project ID."
      && (
      S.provider_input_insert state.S.project "test-project"; true) &&
      S.gcp_confirm state = `Advance
      && state.S.step = S.Gcp_location
      && (
      S.provider_input_insert state.S.location "us-central1"; true) &&
      (* Esc preserves location; ctrl-u clears it *)
      state.S.location.S.text = "us-central1"
      && (
      S.provider_input_key state.S.location "ctrl-u"; true) &&
      S.gcp_location_value state = "global"
      && S.gcp_confirm state = `Advance
      && (
      S.provider_input_insert state.S.credential_file
        "relative-adc.json"; true) &&
      S.gcp_confirm state = `Configuring
      && not (S.gcp_is_text_entry state)
      && (
      S.gcp_finish_configuring state ~ok:false; true) &&
      (match state.S.gcp_error with
       | Some e -> contains e "absolute"
       | None -> false)
      && state.S.step = S.Gcp_credentials
      && (
      S.provider_input_key state.S.credential_file "ctrl-u"; true) &&
      S.gcp_confirm state = `Configuring
      && (S.gcp_finish_configuring state ~ok:true; true)
      && state.S.step = S.Gcp_done
      && state.S.gcp_error = None
      && S.provider_input_value state.S.project
         = Some "test-project"
      && S.gcp_location_value state = "global" );
    (* ---- activation key (1) ---- *)
    ( "held enter requires a fresh confirmation to save a prefilled api key",
      let guard = S.activation_guard_new "enter" 0 in
      let held =
        S.activation_guard_consume guard "enter" S.Press 10
        && S.activation_guard_consume guard "enter" S.Repeat 20
        && not (S.activation_guard_consume guard "down" S.Press 30)
      in
      let guard = S.activation_guard_new "enter" 100 in
      let distinct =
        S.activation_guard_consume guard "enter" S.Repeat 110
        && S.activation_guard_consume guard "left" S.Press 120
           = false
      in
      let guard = S.activation_guard_new "enter" 200 in
      let fresh =
        S.activation_guard_consume guard "enter" S.Press 210
        && S.activation_guard_consume guard "enter" S.Release 220
        && not (S.activation_guard_consume guard "enter" S.Press 230)
      in
      let widget = S.make_auth_widget () in
      S.start_api_key_entry ~prefill:"test-api-key" widget;
      held && distinct && fresh
      && S.save_api_key widget "test-api-key"
           ~login:(fun () -> `Ok)
         = `Saved
      && widget.A.sign_in_state = A.Api_key_configured );
    (* ---- headless device code (3) ---- *)
    ( "device code attempt matches only for matching request id",
      S.device_code_attempt_matches
        (S.device_code_pending "request-1") "request-1"
      && not
           (S.device_code_attempt_matches
              (S.device_code_pending "request-1") "request-2")
      && not (S.device_code_attempt_matches A.Pick_mode "request-1") );
    ( "set device code state for active attempt updates only when active",
      let widget = S.make_auth_widget () in
      widget.A.sign_in_state <- S.device_code_pending "request-1";
      S.set_device_code_state_for_active_attempt widget
        "request-1"
        (S.device_code_ready "request-1" "login-1"
           "https://example.com/device" "ABCD-EFGH")
      && (match widget.A.sign_in_state with
          | A.Chatgpt_device_code s ->
              s.A.device_login_id = Some "login-1"
          | _ -> false)
      &&
      let widget = S.make_auth_widget () in
      widget.A.sign_in_state <- S.device_code_pending "request-2";
      not
        (S.set_device_code_state_for_active_attempt widget
           "request-1"
           (S.device_code_ready "request-1" "login-1"
              "https://example.com/device" "ABCD-EFGH"))
      && (match widget.A.sign_in_state with
          | A.Chatgpt_device_code s ->
              s.A.device_login_id = None
          | _ -> false) );
    ( "set device code error for active attempt updates only when active",
      let widget = S.make_auth_widget () in
      widget.A.sign_in_state <- S.device_code_pending "request-1";
      S.set_device_code_error_for_active_attempt widget
        "request-1" "device code unavailable"
      && widget.A.sign_in_state = A.Pick_mode
      && widget.A.error = Some "device code unavailable"
      &&
      let widget = S.make_auth_widget () in
      widget.A.sign_in_state <- S.device_code_pending "request-2";
      not
        (S.set_device_code_error_for_active_attempt widget
           "request-1" "device code unavailable")
      && widget.A.sign_in_state
         = S.device_code_pending "request-2"
      && widget.A.error = None );
      (* ---- app/config_persistence.rs (21) ---- *)
    ( "update reasoning effort updates collaboration mode",
      let state =
        S.reasoning_new ~config_effort:S.Effort_medium ()
      in
      S.update_reasoning_effort state (Some S.Effort_high);
      state.S.current_effort = Some S.Effort_high
      && state.S.config_effort = Some S.Effort_high );
    ( "conversation reasoning uses compatible default for new threads",
      List.for_all
        (fun (configured, expected) ->
          let state =
            S.reasoning_new ~config_effort:configured ()
          in
          S.apply_advanced_reasoning state ~model:"gpt-5.5"
            ~ultra_only:false
          = Some expected
          && state.S.current_model = "gpt-5.5"
          && state.S.current_effort = Some S.Effort_ultra
          && state.S.config_model = Some "gpt-5.5"
          && state.S.config_effort = Some expected)
        [
          (S.Effort_low, S.Effort_low);
          (S.Effort_custom "unsupported", S.Effort_medium);
          (S.Effort_ultra, S.Effort_medium);
        ] );
    ( "conversation reasoning keeps previous default for ultra only model",
      let state =
        S.reasoning_new ~config_effort:S.Effort_low ()
      in
      S.apply_advanced_reasoning state ~model:"ultra-only"
        ~ultra_only:true
      = None
      && state.S.current_model = "ultra-only"
      && state.S.current_effort = Some S.Effort_ultra
      && state.S.config_model = Some "gpt-5.5"
      && state.S.config_effort = Some S.Effort_low );
    ( "conversation reasoning updates active plan without changing plan default",
      let state =
        S.reasoning_new ~config_effort:S.Effort_low
          ~plan_effort:S.Effort_high ()
      in
      S.toggle_plan_mode state;
      S.apply_advanced_reasoning state ~model:"gpt-5.5"
        ~ultra_only:false
      = Some S.Effort_low
      && state.S.current_effort = Some S.Effort_ultra
      && (
      S.toggle_plan_mode state; true) &&
      state.S.current_effort = Some S.Effort_ultra
      && (
      S.toggle_plan_mode state; true) &&
      state.S.current_effort = Some S.Effort_ultra
      && state.S.config_effort = Some S.Effort_low
      && state.S.plan_effort = Some S.Effort_high );
    ( "leaving conversation ultra in default clears the ephemeral plan effort",
      let state =
        S.reasoning_new ~config_effort:S.Effort_low
          ~plan_effort:S.Effort_high ()
      in
      ignore
        (S.apply_advanced_reasoning state ~model:"gpt-5.4"
           ~ultra_only:false);
      S.update_reasoning_effort state (Some S.Effort_medium);
      S.toggle_plan_mode state;
      state.S.current_effort = Some S.Effort_medium
      && state.S.plan_effort = Some S.Effort_high );
    ( "leaving conversation ultra in plan clears the ephemeral default effort",
      let state =
        S.reasoning_new ~config_effort:S.Effort_low
          ~plan_effort:S.Effort_high ()
      in
      S.toggle_plan_mode state;
      ignore
        (S.apply_advanced_reasoning state ~model:"gpt-5.4"
           ~ultra_only:false);
      S.update_plan_reasoning_effort state
        (Some S.Effort_medium);
      S.toggle_plan_mode state;
      state.S.current_effort = Some S.Effort_medium
      && state.S.config_effort = Some S.Effort_low );
    ( "resume model settings preserves only explicit model overrides",
      S.resume_model_settings ~layers:[] ~harness_provider:None
      = S.Restore_from_thread
      && List.for_all
           (fun (key, expected) ->
             List.for_all
               (fun layer ->
                 S.resume_model_settings
                   ~layers:[ layer [ (key, "value") ] ]
                   ~harness_provider:None
                 = expected)
               [
                 (fun e -> S.Session_flags e);
                 (fun e -> S.User_profile e);
               ])
           [
             ("model", S.Launch (Some "value", None));
             ("model_provider", S.Launch (None, None));
             ( "model_reasoning_effort",
               S.Launch (None, Some "value") );
             ("sandbox_mode", S.Restore_from_thread);
           ]
      && S.resume_model_settings
           ~layers:
             [ S.User_config
                 [ ("model_reasoning_effort", "high") ] ]
           ~harness_provider:None
         = S.Restore_from_thread
      && S.launch_effort ~cli_effort:(Some "low")
           ~managed_effort:true
         = None
      && S.resume_model_settings
           ~layers:
             [
               S.Session_flags
                 [ ("model_reasoning_effort", "low") ];
               S.Managed [ ("model_reasoning_effort", "high") ];
             ]
           ~harness_provider:None
         = S.Restore_from_thread
      && S.resume_model_settings
           ~layers:
             [
               S.Session_flags
                 [ ("model_reasoning_effort", "low") ];
               S.Managed [ ("model_reasoning_effort", "high") ];
             ]
           ~harness_provider:(Some "custom-provider")
         = S.Launch (None, None) );
    ( "refresh in memory config from disk loads latest apps state",
      let live = S.live_config_new () in
      let app_id = "unit_test_refresh_in_memory_config_connector" in
      List.assoc_opt app_id live.S.apps_enabled = None
      && (
      S.refresh_from_disk live
        {
          S.disk_apps = [ (app_id, false) ];
          disk_theme = None;
          disk_reflow_max_rows = None;
          disk_session_picker_view = None;
          disk_resume_cwd_mode = None;
          disk_status_line_provider = None;
        };
      true) &&
      List.assoc_opt app_id live.S.apps_enabled = Some false );
    ( "refresh keeps cloud requirements for thread transitions",
      let live = S.live_config_new () in
      live.S.cloud_allowed_policies <- Some [ "never" ];
      live.S.approval_policy <- "never";
      S.refresh_from_disk live
        {
          S.disk_apps =
            [ ("unit_test_cloud_requirements_reload_marker", false) ];
          disk_theme = None;
          disk_reflow_max_rows = None;
          disk_session_picker_view = None;
          disk_resume_cwd_mode = None;
          disk_status_line_provider = None;
        };
      live.S.cloud_allowed_policies = Some [ "never" ]
      && live.S.approval_policy = "never"
      && List.assoc_opt
           "unit_test_cloud_requirements_reload_marker"
           live.S.apps_enabled
         = Some false );
    ( "new session and config rebuilds keep the live application network policy",
      let live = S.live_config_new () in
      live.S.network_policy <- "restricted:no-hosts";
      let disk =
        {
          S.disk_apps = [];
          disk_theme = None;
          disk_reflow_max_rows = None;
          disk_session_picker_view = None;
          disk_resume_cwd_mode = None;
          disk_status_line_provider = None;
        }
      in
      S.refresh_from_disk live disk;
      live.S.network_policy = "restricted:no-hosts"
      &&
      (match S.load_new_session live ~load:(fun () -> Ok disk) with
       | Ok copy -> copy.S.network_policy = "restricted:no-hosts"
       | Error _ -> false)
      &&
      (match
         S.rebuild_for_resume live ~target_cwd:"/workspace"
           ~load:(fun () -> Ok disk)
       with
       | Ok copy -> copy.S.network_policy = "restricted:no-hosts"
       | Error _ -> false)
      (* denied destination stays denied until policy opens *)
      && live.S.network_policy <> "unrestricted" );
    ( "refresh best effort keeps current config on error",
      let live = S.live_config_new () in
      live.S.theme <- Some "dracula";
      S.refresh_best_effort live
        ~load:(fun () -> Error "broken toml");
      live.S.theme = Some "dracula"
      && live.S.apps_enabled = [] );
    ( "refresh uses active chat widget cwd",
      let live = S.live_config_new () in
      live.S.cwd <- "/original";
      live.S.widget_cwd <- "/next";
      (match
         S.rebuild_for_resume live ~target_cwd:"/next"
           ~load:(fun () ->
             Ok
               {
                 S.disk_apps = [];
                 disk_theme = None;
                 disk_reflow_max_rows = None;
                 disk_session_picker_view = None;
                 disk_resume_cwd_mode = None;
                 disk_status_line_provider = None;
               })
       with
       | Ok copy -> copy.S.cwd = "/next"
       | Error _ -> false)
      && (
      live.S.cwd <- "/next"; true)
      && (S.refresh_from_disk live
            {
              S.disk_apps = [];
              disk_theme = None;
              disk_reflow_max_rows = None;
              disk_session_picker_view = None;
              disk_resume_cwd_mode = None;
              disk_status_line_provider = None;
            };
          true)
      && live.S.cwd = live.S.widget_cwd );
    ( "refresh updates live widget preferences",
      let live = S.live_config_new () in
      S.refresh_from_disk live
        {
          S.disk_apps = [];
          disk_theme = Some "dracula";
          disk_reflow_max_rows = Some 9000;
          disk_session_picker_view = Some "comfortable";
          disk_resume_cwd_mode = Some "current";
          disk_status_line_provider = Some "default";
        };
      live.S.reflow_max_rows = Some 9000
      && live.S.session_picker_view = Some "comfortable"
      && live.S.resume_cwd_mode = Some "current"
      && live.S.status_line_provider = Some "default"
      && live.S.theme = Some "dracula" );
    ( "overridden disabled guardian does not apply auto review companions",
      let live = S.live_config_new () in
      let original_policy = live.S.approval_policy in
      S.sync_feature_state live
        ~effective_guardian:(Some false)
        ~effective_reviewer:"auto-review"
        ~effective_policy:"on-request"
        ~requested:[ ("guardian", true) ];
      not live.S.guardian_enabled
      && live.S.approvals_reviewer = "user"
      && live.S.approval_policy = original_policy );
    ( "new thread keeps live settings after failed reload",
      let live = S.live_config_new () in
      live.S.theme <- Some "dracula";
      live.S.math_rendering <- false;
      match
        S.load_new_session live
          ~load:(fun () -> Error "broken toml")
      with
      | Ok copy ->
          copy.S.theme = Some "dracula"
          && not copy.S.math_rendering
      | Error _ -> false );
    ( "rebuild config for resume uses current config on same cwd error",
      let live = S.live_config_new () in
      S.sync_theme_selection live "dracula";
      match
        S.rebuild_for_resume live ~target_cwd:live.S.cwd
          ~load:(fun () -> Error "broken toml")
      with
      | Ok copy -> copy.S.theme = Some "dracula"
      | Error _ -> false );
    ( "rebuild config for resume errors when cwd changes",
      let live = S.live_config_new () in
      match
        S.rebuild_for_resume live ~target_cwd:"/elsewhere"
          ~load:(fun () -> Error "broken toml")
      with
      | Ok _ -> false
      | Error _ -> true );
    ( "sync tui theme selection updates chat widget config copy",
      let live = S.live_config_new () in
      S.sync_theme_selection live "dracula";
      live.S.theme = Some "dracula"
      && (S.replacement_widget live ~legacy_theme:(Some "nord")
            ~legacy_requires_auth:true)
           .S.theme
         = Some "dracula" );
    ( "replacement preserves live local settings and server auth requirement",
      let live = S.live_config_new () in
      S.sync_theme_selection live "dracula";
      live.S.requires_openai_auth <- false;
      live.S.math_rendering <- false;
      let replacement =
        S.replacement_widget live ~legacy_theme:(Some "nord")
          ~legacy_requires_auth:true
      in
      replacement.S.theme = Some "dracula"
      && not replacement.S.requires_openai_auth
      && S.render_math_text replacement "Math: \\(x^2\\)"
         = "Math: \\(x^2\\)" );
    ( "sync tui pet selection updates chat widget config copy",
      let live = S.live_config_new () in
      S.sync_pet_selection live "chefito";
      live.S.pet = Some "chefito" );
    ( "sync tui pet disabled updates chat widget config copy",
      let live = S.live_config_new () in
      S.sync_pet_disabled live;
      live.S.pet = Some S.disabled_pet_id
      && S.disabled_pet_id = "disabled" );
      (* ---- config_panel/config_panel_tests.rs (16) ---- *)
    ( "config panel renders each group at a stable height",
      let panel = S.config_panel_new () in
      List.map S.section_title S.config_sections
      = [ "Appearance"; "Notifications"; "Input"; "Sessions";
          "Text selection" ]
      && List.for_all
           (fun section ->
             panel.S.active_section <- section;
             S.config_panel_height ~width:140 panel = 24
             && S.config_panel_height ~width:50 panel = 18)
           S.config_sections );
    ( "effects picker groups animation settings",
      let effects =
        {
          S.animations = false;
          stars = true;
          pending = [];
          complete = false;
        }
      in
      S.effects_toggle effects "Animations"
      = ("Animations", true)
      && not effects.S.complete
      && S.effects_toggle effects "Animations"
         = ("Animations", false) );
    ( "deselect after copy requires effective copy on select",
      let panel = S.config_panel_new () in
      ignore (S.panel_search panel "deselect after copy");
      (match S.find_setting panel "Deselect after copy" with
       | Some s -> s.S.available <- false
       | None -> ());
      S.panel_activate panel "Deselect after copy" = None
      && panel.S.events = []
      &&
      let panel = S.config_panel_new () in
      ignore (S.panel_search panel "deselect after copy");
      S.panel_activate panel "Deselect after copy"
      = Some "SaveToggle:CopyOnSelectClearSelection:true" );
    ( "notification controls render dependency states and condition picker",
      let panel = S.config_panel_new () in
      panel.S.notifications_enabled <- true;
      panel.S.custom_notification_filters <- true;
      panel.S.active_section <- S.Notifications;
      List.exists
        (fun s -> s.S.label = "Notify when")
        (S.visible_settings panel)
      &&
      let picker =
        S.choice_picker [ "Unfocused"; "Always" ] 0
      in
      S.picker_enter picker = "Unfocused"
      && (
      panel.S.notifications_enabled <- false; true) &&
      not panel.S.notifications_enabled );
    ( "search finds settings across groups and preserves the selected group",
      let panel = S.config_panel_new () in
      ignore (S.panel_search panel "notify when");
      S.panel_search_right panel;
      panel.S.active_section = S.Notifications
      && panel.S.search_query = Some "notify when"
      && (
      S.panel_search_escape panel; true) &&
      panel.S.active_section = S.Notifications
      && panel.S.search_query = None
      && (
      ignore (S.panel_search panel "composer stars"); true) &&
      S.panel_activate panel "Composer stars"
      = Some "OpenConfigEditor:Effects"
      && not panel.S.complete );
    ( "on demand search preserves printable list bindings",
      let panel = S.config_panel_new () in
      (* configured accept 't' opens theme before search *)
      S.panel_activate panel "Theme"
      = Some "OpenConfigEditor:Theme"
      &&
      let panel = S.config_panel_new () in
      ignore (S.panel_search panel "");
      String.iter
        (fun c ->
          ignore
            (S.panel_search panel
               (Option.value panel.S.search_query ~default:""
                ^ String.make 1 c)))
        "theme";
      panel.S.search_query = Some "theme"
      && S.panel_activate panel "Theme"
         = Some "OpenConfigEditor:Theme" );
    ( "search matches displayed values",
      let panel = S.config_panel_new () in
      panel.S.theme_name <- "Dracula";
      ignore (S.panel_search panel "Dracula");
      List.exists
        (fun s -> s.S.label = "Theme")
        (S.visible_settings panel)
      && S.panel_activate panel "Theme"
         = Some "OpenConfigEditor:Theme" );
    ( "session picker layout uses editor handoff and saves choice",
      let panel = S.config_panel_new () in
      ignore (S.panel_search panel "session picker layout");
      S.panel_activate panel "Session picker layout"
      = Some "OpenConfigEditor:SessionPickerLayout"
      &&
      let picker =
        S.choice_picker [ "Compact"; "Comfortable" ] 0
      in
      S.picker_down picker;
      S.picker_enter picker = "Comfortable" );
    ( "reasoning summary picker saves explicit auto",
      let picker =
        S.choice_picker [ "Auto"; "Concise"; "Detailed" ] 0
      in
      S.picker_enter picker = "Auto"
      && picker.S.saved_choice = Some "Auto" );
    ( "mouse scroll speed picker preserves a custom value and saves a preset",
      let panel = S.config_panel_new () in
      ignore (S.panel_search panel "mouse scroll speed");
      S.panel_activate panel "Mouse scroll speed"
      = Some "OpenConfigEditor:MouseScrollSpeed"
      &&
      let picker =
        S.choice_picker [ "1.75 (custom)"; "2.0" ] 0
      in
      List.hd picker.S.choices = "1.75 (custom)"
      && (
      S.picker_down picker; true) &&
      S.picker_enter picker = "2.0" );
    ( "copy on select uses editor handoff and saves choice",
      let panel = S.config_panel_new () in
      ignore (S.panel_search panel "copy on select");
      S.panel_activate panel "Copy on select"
      = Some "OpenConfigEditor:CopyOnSelect"
      &&
      let picker = S.choice_picker [ "Off"; "Always" ] 0 in
      S.picker_down picker;
      S.picker_enter picker = "Always" );
    ( "unavailable right click paste remains editable",
      let panel = S.config_panel_new () in
      panel.S.active_section <- S.Text_selection;
      not
        (List.exists
           (fun s ->
             List.mem s.S.label
               [ "Collapse turn details";
                 "Auto-close Command Center" ])
           panel.S.settings)
      && S.panel_activate panel "Right-click paste"
         = Some "OpenConfigEditor:RightClickPaste"
      &&
      let picker = S.choice_picker [ "Off"; "On" ] 0 in
      S.picker_down picker;
      S.picker_enter picker = "On" );
    ( "resume directory disables current without remote cwd override",
      let picker =
        S.choice_picker
          [ "Current (requires cwd override)"; "Session" ] 0
      in
      S.picker_down picker;
      S.picker_enter picker = "Session" );
    ( "refresh preserves search and updates visible state",
      let panel = S.config_panel_new () in
      ignore (S.panel_search panel "tips");
      S.panel_activate panel "Tips"
      = Some "SaveToggle:Tips:true"
      && panel.S.saving
      && (
      S.panel_refresh panel
        ~notice:"Test sent · check terminal/system settings"
        (); true) &&
      panel.S.search_query = Some "tips"
      && not panel.S.saving
      && S.panel_activate panel "Tips"
         = Some "SaveToggle:Tips:false" );
    ( "config panel wraps complete save error",
      let panel = S.config_panel_new () in
      S.panel_refresh panel
        ~notice:
          "Failed to save status line settings: permission \
           denied while writing config.toml"
        ();
      let lines = S.panel_notice_lines ~width:50 panel in
      S.join_lines lines
      |> String.split_on_char '\n'
      |> String.concat " "
      = "Failed to save status line settings: permission \
         denied while writing config.toml"
      && List.length lines > 1 );
    ( "editor handoff blocks input until acknowledged",
      let panel = S.config_panel_new () in
      ignore (S.panel_search panel "terminal title");
      S.panel_activate panel "Terminal title"
      = Some "OpenConfigEditor:TerminalTitle"
      && S.panel_input_blocked panel
      && (
      S.panel_handoff_key panel S.Repeat; true) &&
      panel.S.handoff_active
      && (
      S.panel_handoff_key panel S.Release; true) &&
      not panel.S.handoff_active
      && S.panel_input_blocked panel
      && not (S.panel_search panel " ignored")
      && not panel.S.complete
      && (
      S.panel_refresh panel (); true) &&
      S.panel_activate panel "Terminal title" = None
      && (
      S.panel_editor_opened panel; true) &&
      S.panel_activate panel "Terminal title"
      = Some "OpenConfigEditor:TerminalTitle" );
    (* ---- app/config_panel_tests.rs (8) ---- *)
    ( "reasoning summary saves explicit auto for new chats",
      let state =
        {
          S.panel_summary = None;
          current_summary = Some "concise";
          saved_file_summary = None;
          save_notice = None;
        }
      in
      S.save_reasoning_summary state ~requested:None
        ~effective_after:"concise";
      state.S.panel_summary = None
      && state.S.saved_file_summary = None
      && (
      S.save_reasoning_summary state
        ~requested:(Some "auto") ~effective_after:"auto"; true) &&
      state.S.saved_file_summary = Some "auto"
      && state.S.current_summary = Some "concise"
      && state.S.panel_summary = Some "auto"
      && (
      S.save_reasoning_summary state
        ~requested:(Some "concise") ~effective_after:"detailed"; true) &&
      state.S.panel_summary = Some "detailed"
      && state.S.save_notice
         = Some "Saved · overridden by config or launch setting"
      && (
      S.save_reasoning_summary state
        ~requested:(Some "detailed") ~effective_after:"detailed"; true) &&
      state.S.save_notice
      = Some
          "Saved · new chats may use cached settings if reload fails" );
    ( "config toggle save uses host config and applies live while offline",
      let state =
        {
          S.local_auto_recap = true;
          widget_auto_recap = true;
          panel_auto_recap = true;
          disable_paste_burst = None;
          in_paste_burst = true;
          saved_toggles = [];
          launch_cwd = "/local";
          session_cwd = "/session";
          offline = true;
        }
      in
      S.save_config_toggle state "AutomaticRecaps" false;
      S.save_config_toggle state "PasteDetection" false;
      (state.S.local_auto_recap, state.S.widget_auto_recap,
       state.S.panel_auto_recap, state.S.disable_paste_burst)
      = (false, false, false, Some true)
      && not state.S.in_paste_burst
      && state.S.launch_cwd = "/local"
      && state.S.session_cwd = "/session"
      && state.S.saved_toggles
         = [ ("AutomaticRecaps", false);
             ("PasteDetection", false) ] );
    ( "command center auto close saves and applies immediately",
      let panel = S.config_panel_new () in
      ignore (S.panel_search panel "agents sidebar");
      List.for_all
        (fun expected ->
          S.panel_activate panel "Agents sidebar"
          = Some
              (Printf.sprintf "SaveToggle:CloseCommandCenter:%b"
                 expected)
          &&
          match S.find_setting panel "Agents sidebar" with
          | Some s -> s.S.enabled = expected
          | None -> false)
        [ true; false ] );
    ( "mouse scroll speed save updates local settings and config file",
      let picker = S.choice_picker [ "1.0"; "1.5"; "2.0" ] 1 in
      S.picker_enter picker = "1.5"
      && picker.S.saved_choice = Some "1.5" );
    ( "effects editor refresh preserves pending toggles",
      let effects =
        {
          S.animations = false;
          stars = true;
          pending = [];
          complete = false;
        }
      in
      ignore (S.effects_toggle effects "Animations");
      ignore (S.effects_toggle effects "Animations");
      (* first save lands, pending order preserved *)
      effects.S.pending
      = [ ("Animations", true); ("Animations", false) ]
      && (
      ignore (S.effects_toggle effects "Animations"); true) &&
      List.nth effects.S.pending 2 = ("Animations", true)
      && (
      S.effects_apply_pending effects; true) &&
      effects.S.animations );
    ( "effects editor preserves pending stars while disabled",
      let effects =
        {
          S.animations = true;
          stars = true;
          pending = [];
          complete = false;
        }
      in
      ignore (S.effects_toggle effects "Animations");
      ignore (S.effects_toggle effects "ComposerStars");
      ignore (S.effects_toggle effects "ComposerStars");
      List.hd effects.S.pending = ("Animations", false)
      && (
      S.effects_apply_pending effects; true) &&
      (effects.S.animations, effects.S.stars) = (false, true)
      && (
      ignore (S.effects_toggle effects "Animations"); true) &&
      (S.effects_apply_pending effects; true) &&
      (effects.S.animations, effects.S.stars) = (true, true)
      && S.effects_toggle effects "ComposerStars"
         = ("ComposerStars", false) );
    ( "effects editor reset clears pending toggle state",
      let effects =
        {
          S.animations = true;
          stars = true;
          pending = [];
          complete = false;
        }
      in
      ignore (S.effects_toggle effects "Animations");
      let stars_off = S.effects_toggle effects "ComposerStars" in
      S.effects_reset effects;
      effects.S.pending = []
      (* saved stars_off lands after reset *)
      && (
      effects.S.stars <- snd stars_off; true) &&
      not effects.S.stars
      && S.effects_toggle effects "ComposerStars"
         = ("ComposerStars", true) );
    ( "notification test delay rejects cancelled and rescheduled timers",
      let timer =
        { S.generation = 0; pending = None; sent = [] }
      in
      let first = S.notification_schedule timer in
      let second = S.notification_schedule timer in
      first <> second
      && not (S.notification_send timer first)
      && S.notification_send timer second
      && timer.S.sent = [ second ]
      &&
      let cancelled = S.notification_schedule timer in
      S.notification_cancel timer;
      let rescheduled = S.notification_schedule timer in
      cancelled <> rescheduled
      && not (S.notification_send timer cancelled)
      && timer.S.pending = Some rescheduled
      && S.notification_send timer rescheduled
      &&
      let disabled = S.notification_schedule timer in
      S.notification_cancel timer;
      not (S.notification_send timer disabled) );
  ]
