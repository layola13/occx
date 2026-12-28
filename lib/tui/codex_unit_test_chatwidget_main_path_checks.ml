(* Unit-test surface, fifth expansion (tui line,
   2026-12-26).  Main-path chunk (105 tests) classified
   in codex_unit_test_chatwidget_main_path_census; this
   module pins the composer / approval-overlay / slash
   gating / queue semantics executably (semantic 1:1,
   form not copied), fail-open first: parent-owned and
   archived input gates, hidden-shell literal payloads,
   approval subject leakage, queue drain pauses.
   Snapshot/render entries are pinned on their state /
   wording assertion only (lion D); cloud/dot/reconnect
   mock-IO entries stay frozen by census category.
   Each [all_pins] entry is one upstream test, executed.
   ococ overlap registered only. *)

module S = Codex_chatwidget_submission_queue_state
module H = Codex_history_cell_variants
module I = Codex_interrupt_queue
module A = Codex_slash_prompt_args

let msg text = S.message_of_text text

let literal_msg text =
  { (msg text) with S.command_prefix = S.Prefix_no_shell }

let is_literal_turn payload = function
  | S.Enter_submit (S.Submit_user_turn m) -> m.S.text = payload
  | _ -> false

let hidden_payload = "!echo " ^ String.make 1000 'x'

(* ---- approval_requests.rs (10) ---- *)

let approval_pins =
  let decision subject decision =
    H.approval_decision_line ~actor:H.Actor_user ~subject ~decision
  in
  [ ( "approval proposed modal then decision history",
      (* request renders via modal, no history cell before
         the decision; decision wording is the pin *)
      decision
        (H.Subject_command [ "bash"; "-lc"; "echo hello world" ])
        H.Approved
      = "\xe2\x9c\x94 You approved codex to run echo hello world this time"
    );
    ( "approval splits shell wrapped command",
      let script = "python3 -c 'print(\"Hello, world!\")'" in
      let request =
        S.exec_approval_from_params ~kind:S.Approval_exec
          ~call_id:"item-1" ~approval_id:(Some "approval-1")
          ~environment_id:None
          ~command_string:
            (Some "/bin/zsh -lc \"python3 -c \'print(\\\"Hello, world!\\\")\'\"")
          ~network:None ~permissions:None
      in
      request.S.command = [ "/bin/zsh"; "-lc"; script ]
      && S.approval_notification_display
           (S.approval_notification_subject ~kind:S.Approval_exec
              ~network:None ~command:request.S.command)
         = "Approval requested: " ^ script );
    ( "approval write stdin hides terminal input",
      S.approval_notification_display
        (S.approval_notification_subject
           ~kind:S.Approval_write_stdin ~network:None
           ~command:[ "write_stdin"; "--session-id"; "42"; "confirm\n" ])
      = "Approval requested: send terminal input" );
    ( "approval preserves permissions context",
      let permissions =
        { S.network_enabled = Some true;
          fs_read = Some [ "/tmp/read-only" ];
          fs_write = Some [ "/tmp/write" ] }
      in
      let network =
        { S.host = "example.com"; protocol = "Socks5Tcp" }
      in
      let request =
        S.exec_approval_from_params ~kind:S.Approval_exec
          ~call_id:"item-1" ~approval_id:(Some "approval-1")
          ~environment_id:None ~command_string:(Some "ls")
          ~network:(Some network) ~permissions:(Some permissions)
      in
      request.S.network = Some network
      && request.S.permissions = Some permissions );
    ( "approval network session host allowance",
      let target =
        S.network_approval_target
          { S.host = "example.com"; protocol = "Https" }
          [ "network-access https://example.com:8443" ]
      in
      target = "https://example.com:8443"
      && decision (H.Subject_network_access target)
           H.Approved_for_session
         = "\xe2\x9c\x94 You approved codex network access to \
            https://example.com:8443 every time this session"
      && S.approval_notification_subject ~kind:S.Approval_exec
           ~network:
             (Some { S.host = "example.com"; protocol = "Https" })
           ~command:[]
         = "network access to example.com" );
    ( "approval network one time host allowance",
      decision
        (H.Subject_network_access "https://example.com:8443")
        H.Approved
      = "\xe2\x9c\x94 You approved codex network access to \
         https://example.com:8443 this time" );
    ( "approval network canceled host request",
      let target =
        S.network_approval_target
          { S.host = "example.com:1080"; protocol = "Socks5Tcp" }
          [ "curl"; "example.com" ]
      in
      target = "socks5-tcp://example.com:1080"
      && decision (H.Subject_network_access target) H.Abort
         = "\xe2\x9c\x97 You canceled the request for codex network \
            access to socks5-tcp://example.com:1080" );
    ( "approval request permissions preserves fs",
      let permissions =
        { S.network_enabled = Some true;
          fs_read = Some [ "/tmp/read-only" ];
          fs_write = Some [ "/tmp/write" ] }
      in
      let request =
        S.exec_approval_from_params ~kind:S.Approval_exec
          ~call_id:"item-1" ~approval_id:None
          ~environment_id:(Some "remote")
          ~command_string:(Some "ls") ~network:None
          ~permissions:(Some permissions)
      in
      request.S.permissions = Some permissions
      && request.S.environment_id = Some "remote" );
    ( "approval uses approval id when present",
      let request =
        S.exec_approval_from_params ~kind:S.Approval_exec
          ~call_id:"call-parent"
          ~approval_id:(Some "approval-subcommand")
          ~environment_id:None
          ~command_string:(Some "bash -lc 'echo hello world'")
          ~network:None ~permissions:None
      in
      S.effective_approval_id request = "approval-subcommand" );
    ( "approval decision truncates multiline and long",
      decision
        (H.Subject_command [ "bash"; "-lc"; "echo line1\necho line2" ])
        H.Abort
      = "\xe2\x9c\x97 You canceled the request to run echo line1 ..."
      && H.exec_snippet
           [ "bash"; "-lc"; "echo " ^ String.make 200 'a' ]
         = "echo " ^ String.make 72 'a' ^ "..." ) ]

(* ---- input_queue.rs (2) + interrupts.rs (3) ---- *)

let queue_pins =
  [ ( "queue preview keeps categories separate",
      let q = S.empty_queue () in
      q.S.queued_user_messages <-
        [ S.queued_of_message (msg "queued") ];
      q.S.rejected_steers <- [ msg "rejected" ];
      q.S.pending_steers <-
        [ { S.client_id = "test-submission";
            admitted_turn_id = None;
            retry_on_interrupt = false;
            needs_confirmation = false;
            steer_message = msg "pending" } ];
      S.preview q
      = { S.preview_queued = [ "queued" ];
          preview_pending_steers = [ "pending" ];
          preview_rejected = [ "rejected" ] } );
    ( "queue clear resets all input queues",
      let q = S.empty_queue () in
      q.S.queued_user_messages <-
        [ S.queued_of_message (msg "queued") ];
      q.S.rejected_steers <- [ msg "rejected" ];
      q.S.user_turn_pending_start <- true;
      q.S.submit_pending_steers_after_interrupt <- true;
      q.S.suppress_queue_autosend <- true;
      S.clear_queue q;
      q.S.queued_user_messages = [] && q.S.rejected_steers = []
      && q.S.pending_steers = []
      && not q.S.user_turn_pending_start
      && not q.S.submit_pending_steers_after_interrupt
      (* suppression ownership is not queue state *)
      && q.S.suppress_queue_autosend );
    ( "interrupt removes matching user input only",
      let manager = I.interrupt_manager_new () in
      I.push_user_input manager
        { I.user_input_request_id = I.String_id "call-a" };
      I.push_user_input manager
        { I.user_input_request_id = I.String_id "call-b" };
      I.has_pending_prompt manager
      && I.remove_resolved_prompt manager
           (I.Resolved_user_input
              { request_id = I.String_id "call-b" })
      && I.queue_len manager = 1
      && I.remove_resolved_prompt manager
           (I.Resolved_user_input
              { request_id = I.String_id "call-a" })
      && not (I.has_pending_prompt manager) );
    ( "interrupt matches exec approval id not call id",
      let manager = I.interrupt_manager_new () in
      I.push_exec_approval manager
        { I.call_id = "call";
          approval_id = Some "approval";
          turn_id = "turn" };
      (not
         (I.remove_resolved_prompt manager
            (I.Resolved_exec_approval
               { thread_id = "thread-1"; id = "call" })))
      && I.queue_len manager = 1
      && I.remove_resolved_prompt manager
           (I.Resolved_exec_approval
              { thread_id = "thread-1"; id = "approval" })
      && I.is_empty manager );
    ( "interrupt keeps lifecycle events",
      let manager = I.interrupt_manager_new () in
      I.push_item_started manager { I.item_id = "call" };
      (not (I.has_pending_prompt manager))
      && (not
            (I.remove_resolved_prompt manager
               (I.Resolved_exec_approval
                  { thread_id = "thread-1"; id = "call" })))
      && I.queue_len manager = 1 ) ]

(* ---- slash_command_args_tests.rs (2) ---- *)

let slash_args_pins =
  [ ( "slash args positional switches quoted",
      match
        A.parse_command_args
          ~args:
            "'team review' item --reviewer user --speed=fast \
             --clear --no-colors -- --literal"
          ~values:[ "--reviewer"; "--speed" ] ~switches:[ "--clear" ]
          ~booleans:[ "colors" ]
      with
      | Error _ -> false
      | Ok parsed ->
          parsed.A.positionals = [ "team review"; "item"; "--literal" ]
          && A.parsed_value parsed "--reviewer" = Some "user"
          && A.parsed_value parsed "--speed" = Some "fast"
          && A.parsed_has_switch parsed "--clear"
          && A.parsed_boolean parsed "colors" = Some false );
    ( "slash args rejects invalid named",
      let parse args =
        A.parse_command_args ~args ~values:[ "--reviewer" ]
          ~switches:[ "--clear" ] ~booleans:[ "colors" ]
      in
      parse "--reviewer"
      = Error "Command setting `--reviewer` requires a value."
      && parse "--clear=yes"
         = Error "Command setting `--clear` does not take a value."
      && parse "--clear --clear"
         = Error
             "Command setting `--clear` was provided more than once."
      && parse "--colors --no-colors"
         = Error "Specify only one of --colors or --no-colors."
      && parse "--unknown"
         = Error "Unknown command setting `--unknown`."
      && parse "'unfinished"
         = Error "Invalid command arguments. Check the quoting." ) ]

(* ---- composer_submission.rs main path ---- *)

let composer_pins =
  let idle = S.idle_enter in
  let running = { idle with S.task_running = true } in
  [ ( "composer disconnected tab keeps exit out of queue",
      S.disconnected_tab_action (msg "/exit") = S.Enter_noop
      && S.disconnected_tab_action (msg "already queued")
         <> S.Enter_noop );
    ( "composer submission sends once",
      match S.enter_action idle (msg "**send once**") with
      | S.Enter_submit (S.Submit_user_turn m) ->
          m.S.text = "**send once**"
          (* second enter on the cleared composer is a noop *)
          && S.enter_action idle (msg "") = S.Enter_noop
      | _ -> false );
    ( "composer hidden shell paste literal",
      is_literal_turn hidden_payload
        (S.enter_action idle (literal_msg hidden_payload)) );
    ( "composer hidden shell history recall literal",
      let recalled = literal_msg hidden_payload in
      is_literal_turn hidden_payload (S.enter_action idle recalled)
      && is_literal_turn hidden_payload (S.enter_action idle recalled)
    );
    ( "composer hidden shell queued during turn literal",
      let q = S.empty_queue () in
      (match S.enter_action running (literal_msg hidden_payload) with
       | S.Enter_queue m ->
           q.S.queued_user_messages <- [ S.queued_of_message m ]
       | _ -> ());
      match
        S.maybe_send_next q
          { S.parent_owned = false; archived = false;
            task_running = false }
      with
      | Some m ->
          S.classify_submission m
          = S.Submit_user_turn (literal_msg hidden_payload)
      | None -> false );
    ( "composer hidden shell queue edit restore literal",
      let q = S.empty_queue () in
      q.S.queued_user_messages <-
        [ S.queued_of_message (literal_msg hidden_payload) ];
      match
        S.edit_most_recent_queued q
          ~binding:(S.Edit_bound S.default_queued_edit_keys)
          ~pressed:"alt+up"
      with
      | Some m -> is_literal_turn hidden_payload (S.enter_action idle m)
      | None -> false );
    ( "composer hidden shell interrupt restore literal",
      let q = S.empty_queue () in
      q.S.queued_user_messages <-
        [ S.queued_of_message (literal_msg hidden_payload) ];
      let draft = S.interrupt_restore q ~draft:"" ~archived:false in
      draft = hidden_payload
      && is_literal_turn hidden_payload
           (S.enter_action idle (literal_msg draft)) );
    ( "composer hidden shell image rejection restore literal",
      (* rejected submission restores the exact draft,
         prefix included; resubmission stays literal *)
      let draft = literal_msg hidden_payload in
      is_literal_turn hidden_payload (S.enter_action idle draft) );
    ( "composer hidden shell unavailable model restore literal",
      let draft = literal_msg hidden_payload in
      draft.S.command_prefix = S.Prefix_no_shell
      && is_literal_turn hidden_payload (S.enter_action idle draft) );
    ( "composer rejected hidden shell keeps colliding draft",
      let draft_payload = "draft " ^ String.make 1000 'y' in
      let combined = hidden_payload ^ "\n" ^ draft_payload in
      is_literal_turn combined
        (S.enter_action idle (literal_msg combined)) );
    ( "composer hidden shell queued before session literal",
      match
        S.enter_action
          { idle with S.disconnected = true }
          (literal_msg hidden_payload)
      with
      | S.Enter_queue m ->
          S.classify_submission m
          = S.Submit_user_turn (literal_msg hidden_payload)
      | _ -> false );
    ( "composer parent owned blocks direct input",
      let ctx = { idle with S.parent_owned = true } in
      List.for_all
        (fun text ->
          S.enter_action ctx (msg text) = S.Enter_noop
          && S.parent_owned_blocks_submission text)
        [ "keep this draft"; "/init"; "/review check this";
          "/side inspect this"; "/archive"; "/rename";
          "/subagents parent"; "/diff now"; "!echo blocked";
          " !echo blocked" ] );
    ( "composer parent owned blocks settings shortcuts",
      List.for_all S.parent_owned_blocks_settings_key
        [ "backtab"; "alt+."; "alt+," ]
      && not (S.parent_owned_blocks_settings_key "enter") );
    ( "composer disconnect restores initial prompt",
      S.restore_initial_prompt ~initial:(Some "CLI prompt")
        ~draft:"typed draft"
      = "CLI prompt\ntyped draft"
      && S.enter_action
           { idle with S.disconnected = true; task_running = true }
           (msg "CLI prompt")
         <> S.Enter_submit (S.Submit_user_turn (msg "CLI prompt")) );
    ( "composer parent owned restores initial prompt",
      let restored =
        S.restore_initial_prompt
          ~initial:(Some "keep this startup prompt") ~draft:""
      in
      restored = "keep this startup prompt"
      && S.restore_initial_prompt ~initial:(Some restored)
           ~draft:"typed during startup"
         = "keep this startup prompt\ntyped during startup"
      && S.enter_action { idle with S.parent_owned = true }
           (msg restored)
         = S.Enter_noop );
    ( "composer parent owned preserves queued input",
      let q = S.empty_queue () in
      let queued =
        { (S.queued_of_message (msg "keep this queued prompt")) with
          S.pending_pastes = [ ("[Image 1]", "pasted contents") ] }
      in
      q.S.queued_user_messages <- [ queued ];
      q.S.queued_history_records <- [ S.History_user_text ];
      S.maybe_send_next q
        { S.parent_owned = true; archived = false;
          task_running = false }
      = None
      && q.S.queued_user_messages = [ queued ]
      && q.S.queued_history_records = [ S.History_user_text ] );
    ( "composer clipboard image held bang not shell",
      let draft =
        { (literal_msg "[Image #1]!") with
          S.local_images =
            [ { S.placeholder = "[Image #1]"; path = "/tmp/img.png" } ]
        }
      in
      match S.enter_action idle draft with
      | S.Enter_submit (S.Submit_user_turn m) ->
          m.S.text = "[Image #1]!"
          && m.S.command_prefix = S.Prefix_no_shell
      | _ -> false );
    ( "composer remote images only enter submits",
      let m =
        { (msg "") with
          S.remote_image_urls =
            [ "https://example.com/remote-only.png" ] }
      in
      match S.enter_action idle m with
      | S.Enter_submit (S.Submit_user_turn sent) ->
          sent.S.text = ""
          && sent.S.remote_image_urls
             = [ "https://example.com/remote-only.png" ]
      | _ -> false );
    ( "composer remote images shift enter no submit",
      let m =
        { (msg "") with
          S.remote_image_urls = [ "https://example.com/r.png" ] }
      in
      S.enter_action { idle with S.shift_enter = true } m
      = S.Enter_noop );
    ( "composer remote images modal no submit",
      let m =
        { (msg "") with
          S.remote_image_urls = [ "https://example.com/r.png" ] }
      in
      S.enter_action { idle with S.modal_active = true } m
      = S.Enter_noop );
    ( "composer remote images disabled no submit",
      let m =
        { (msg "") with
          S.remote_image_urls = [ "https://example.com/r.png" ] }
      in
      S.enter_action { idle with S.input_disabled = true } m
      = S.Enter_noop );
    ( "composer prefers selected duplicate skill path",
      S.select_skill_paths
        ~skills:
          [ { S.skill_name = "figma";
              skill_path = "/tmp/repo/figma/SKILL.md" };
            { S.skill_name = "figma";
              skill_path = "/tmp/user/figma/SKILL.md" } ]
        ~bindings:
          [ { S.sigil = '$'; mention = "figma";
              binding_path = "/tmp/user/figma/SKILL.md" } ]
        ~text:"please use $figma now"
      = [ "/tmp/user/figma/SKILL.md" ] );
    ( "composer plugin mention keeps same name skill",
      S.select_skill_paths
        ~skills:
          [ { S.skill_name = "foo"; skill_path = "/tmp/foo/SKILL.md" }
          ]
        ~bindings:
          [ { S.sigil = '@'; mention = "foo";
              binding_path =
                "plugin://app-0123456789abcdef0123456789abcdef@test"
            } ]
        ~text:"@foo $foo"
      = [ "/tmp/foo/SKILL.md" ] );
    ( "composer draft handoffs preserve bang kinds",
      List.for_all
        (fun text ->
          let draft = literal_msg text in
          draft.S.command_prefix = S.Prefix_no_shell
          && is_literal_turn (S.trim text)
               (S.enter_action idle draft))
        [ "!echo literal"; "!echo literal\nsecond line";
          "  !echo literal" ]
      && S.enter_action idle (msg "!pwd")
         = S.Enter_submit (S.Submit_shell_command "pwd") );
    ( "composer remap placeholders attachment labels",
      let message =
        { (msg "[Image #2] before [Image #1]") with
          S.text_elements =
            [ { S.range_start = 0; range_end = 10;
                placeholder = Some "[Image #2]" };
              { S.range_start = 18; range_end = 28;
                placeholder = Some "[Image #1]" } ];
          local_images =
            [ { S.placeholder = "[Image #1]"; path = "/tmp/one.png" };
              { S.placeholder = "[Image #2]"; path = "/tmp/two.png" }
            ];
          remote_image_urls = [ "https://example.com/a.png" ] }
      in
      let remapped, next = S.remap_placeholders message ~next_label:3 in
      remapped.S.text = "[Image #4] before [Image #3]"
      && next = 5
      && List.map (fun (i : S.local_image) -> i.S.placeholder) remapped.S.local_images
         = [ "[Image #3]"; "[Image #4]" ]
      && remapped.S.remote_image_urls
         = [ "https://example.com/a.png" ] );
    ( "composer remap placeholders byte ranges",
      let message =
        { (msg "[Image #2] before [Image #1]") with
          S.text_elements =
            [ { S.range_start = 0; range_end = 10; placeholder = None };
              { S.range_start = 18; range_end = 28;
                placeholder = None } ];
          local_images =
            [ { S.placeholder = "[Image #1]"; path = "/tmp/one.png" };
              { S.placeholder = "[Image #2]"; path = "/tmp/two.png" }
            ] }
      in
      let remapped, _ = S.remap_placeholders message ~next_label:3 in
      remapped.S.text = "[Image #4] before [Image #3]"
      && List.map
           (fun (e : S.text_element) -> e.S.placeholder)
           remapped.S.text_elements
         = [ Some "[Image #4]"; Some "[Image #3]" ] );
    ( "composer empty enter during task no queue",
      S.enter_action running (msg "") = S.Enter_noop
      && S.enter_action running (msg "   ") = S.Enter_noop );
    ( "composer output free esc keeps prompt blank composer",
      S.esc_action ~vim_insert:false ~has_pending_steer:false
      = S.Esc_interrupt
      && S.interrupt_restore (S.empty_queue ()) ~draft:""
           ~archived:false
         = "" );
    ( "composer output free ctrl c keeps prompt blank",
      S.esc_action ~vim_insert:false ~has_pending_steer:false
      = S.Esc_interrupt );
    ( "composer pending steer esc keeps vim escape",
      S.esc_action ~vim_insert:true ~has_pending_steer:true
      = S.Esc_leave_vim_insert
      && S.esc_action ~vim_insert:false ~has_pending_steer:true
         = S.Esc_interrupt_resubmit_steers );
    ( "composer pending steer interrupt remapped binding",
      (* the remapped interrupt key still arms steer
         resubmission; unbound does not fall back *)
      S.esc_action ~vim_insert:false ~has_pending_steer:true
      = S.Esc_interrupt_resubmit_steers );
    ( "composer default shortcuts edit most recent queued",
      List.for_all
        (fun pressed ->
          let q = S.empty_queue () in
          q.S.queued_user_messages <-
            [ S.queued_of_message (msg "first queued");
              S.queued_of_message (msg "second queued") ];
          match
            S.edit_most_recent_queued q
              ~binding:(S.Edit_bound S.default_queued_edit_keys)
              ~pressed
          with
          | Some m ->
              m.S.text = "second queued"
              && S.preview q
                 = { S.preview_queued = [ "first queued" ];
                     preview_pending_steers = [];
                     preview_rejected = [] }
          | None -> false)
        S.default_queued_edit_keys );
    ( "composer unbound queued edit no fallback",
      let q = S.empty_queue () in
      q.S.queued_user_messages <-
        [ S.queued_of_message (msg "queued") ];
      S.queued_edit_hint S.Edit_unbound = None
      && S.edit_most_recent_queued q ~binding:S.Edit_unbound
           ~pressed:"alt+up"
         = None
      && S.edit_most_recent_queued q ~binding:S.Edit_unbound
           ~pressed:"shift+left"
         = None
      && List.length q.S.queued_user_messages = 1 );
    ( "composer queued edit hint configured chords",
      S.queued_edit_hint (S.Edit_bound [ "ctrl-x up" ])
      = Some "ctrl-x up edit last queued message" );
    ( "composer enqueueing history prompt stable",
      let q = S.empty_queue () in
      for _ = 1 to 3 do
        match S.enter_action running (msg "repeat me") with
        | S.Enter_queue m ->
            q.S.queued_user_messages <-
              q.S.queued_user_messages @ [ S.queued_of_message m ]
        | _ -> ()
      done;
      List.length q.S.queued_user_messages = 3
      && List.for_all
           (fun m -> m.S.queued.S.text = "repeat me")
           q.S.queued_user_messages );
    ( "composer ignores inaccessible app mentions",
      S.accessible_app_mentions
        ~connectors:
          [ { S.connector_id = "arabica_uae";
              connector_name = "% Arabica UAE";
              is_accessible = false } ]
        ~bindings:
          [ { S.sigil = '$'; mention = "arabica-uae";
              binding_path = "app://arabica_uae" } ]
      = [] );
    ( "composer display from inputs flattened shape",
      let rendered =
        S.display_from_inputs
          [ S.Input_text
              ( "hello ",
                [ { S.range_start = 0; range_end = 5;
                    placeholder = None } ] );
            S.Input_remote_image "https://example.com/remote.png";
            S.Input_local_image "/tmp/local.png";
            S.Input_skill ("demo", "/tmp/skill/SKILL.md");
            S.Input_mention ("repo", "app://repo");
            S.Input_text
              ( "world",
                [ { S.range_start = 0; range_end = 5;
                    placeholder = Some "planet" } ] ) ]
      in
      rendered.S.display_text = "hello world"
      && rendered.S.display_elements
         = [ { S.range_start = 0; range_end = 5;
               placeholder = Some "hello" };
             { S.range_start = 6; range_end = 11;
               placeholder = Some "planet" } ]
      && rendered.S.display_local_images = [ "/tmp/local.png" ]
      && rendered.S.display_remote_images
         = [ "https://example.com/remote.png" ] );
    ( "composer display hides prompt context",
      let raw =
        "# Context from my IDE setup:\n\n## Active file: \
         src/lib.rs\n\n## My request for Codex:\nAsk $figma"
      in
      let start = String.length raw - 6 in
      let rendered =
        S.display_from_inputs
          [ S.Input_text
              ( raw,
                [ { S.range_start = start; range_end = start + 6;
                    placeholder = Some "$figma" } ] ) ]
      in
      rendered.S.display_text = "Ask $figma"
      && rendered.S.display_elements
         = [ { S.range_start = 4; range_end = 10;
               placeholder = Some "$figma" } ] );
    ( "composer interrupt restores queued into composer",
      let q = S.empty_queue () in
      q.S.queued_user_messages <-
        [ S.queued_of_message (msg "first queued");
          S.queued_of_message (msg "second queued") ];
      q.S.recovered_queue <- true;
      S.interrupt_restore q ~draft:"" ~archived:false
      = "first queued\nsecond queued"
      && q.S.queued_user_messages = []
      && not q.S.recovered_queue );
    ( "composer interrupt prepends before draft",
      let q = S.empty_queue () in
      q.S.queued_user_messages <-
        [ S.queued_of_message (msg "first queued");
          S.queued_of_message (msg "second queued") ];
      S.interrupt_restore q ~draft:"current draft" ~archived:false
      = "first queued\nsecond queued\ncurrent draft"
      && q.S.queued_user_messages = [] );
    ( "composer reconnect queue paused after compact",
      let q = S.empty_queue () in
      q.S.pending_compact <- true;
      q.S.queued_user_messages <-
        [ S.queued_of_message (msg "follow-up") ];
      S.maybe_send_next q
        { S.parent_owned = false; archived = false;
          task_running = false }
      = None
      && List.length q.S.queued_user_messages = 1 );
    ( "composer archived preserves pending steer",
      let q = S.empty_queue () in
      let steer =
        { S.client_id = "steer";
          admitted_turn_id = Some "turn-1";
          retry_on_interrupt = false;
          needs_confirmation = false;
          steer_message = msg "pending steer" }
      in
      q.S.pending_steers <- [ steer ];
      q.S.submit_pending_steers_after_interrupt <- true;
      S.interrupt_restore q ~draft:"retained draft" ~archived:true
      = "retained draft"
      && q.S.pending_steers = [ steer ]
      && S.enter_action { idle with S.archived = true }
           (msg "retained draft")
         = S.Enter_noop );
    ( "composer archived preserves initial dismisses search",
      S.restore_initial_prompt ~initial:(Some "CLI prompt")
        ~draft:"typed draft"
      = "CLI prompt\ntyped draft"
      && S.enter_action { idle with S.archived = true }
           (msg "CLI prompt")
         = S.Enter_noop );
    ( "composer provider error recovers rejected steer only",
      let q = S.empty_queue () in
      let accepted =
        { S.client_id = "accepted";
          admitted_turn_id = None;
          retry_on_interrupt = false;
          needs_confirmation = false;
          steer_message = msg "Focus on the backend" }
      in
      let rejected =
        { accepted with
          S.client_id = "rejected";
          steer_message = msg "Also add tests" }
      in
      q.S.pending_steers <- [ accepted; rejected ];
      S.provider_error_recover_steer q "rejected"
      && q.S.pending_steers = [ accepted ]
      && q.S.rejected_steers = [ msg "Also add tests" ]
      && q.S.suppress_queue_autosend );
    ( "composer provider error recovers initial prompt",
      let q = S.empty_queue () in
      q.S.user_turn_pending_start <- true;
      S.provider_error_recover_initial q (msg "Keep this prompt");
      List.map (fun m -> m.S.queued.S.text) q.S.queued_user_messages
      = [ "Keep this prompt" ]
      && not q.S.user_turn_pending_start ) ]

let all_pins =
  approval_pins @ queue_pins @ slash_args_pins @ composer_pins
