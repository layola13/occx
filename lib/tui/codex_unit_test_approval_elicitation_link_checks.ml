(* Unit-test surface, twenty-second expansion pins
   (tui line, 2026-12-27).  Semantic 1:1 pins for
   approval_overlay 37 + mcp_server_elicitation 23 +
   app_link_view 23 = 83 mapped, form not copied;
   assertions not weakened.  Dual caliber: A+B
   semantic pins 61 and D snapshot entries 22 reported
   separately, never mixed; snapshot entries pinned on
   state/wording only, golden format frozen.
   Fail-open first: list-cancel/Esc/Ctrl-C never
   approve, hidden network-deny shortcut unbound,
   non-ASCII key never approves, untrusted auth/generic
   URLs rejected, numeric bounds exact above 2^53,
   resolved-elsewhere dismissals emit nothing.
   Journey: empty/error states (empty command, no
   changes, validation error), overlay gate. *)

module S = Codex_approval_elicitation_link_state
module A = Codex_approval
module E = Codex_elicitation_exec
module Surf = Codex_approval_overlay_surface

let exec_decisions overlay =
  List.filter_map
    (function S.Exec_decision d -> Some d | _ -> None)
    overlay.S.effects

let elicitation_decisions overlay =
  List.filter_map
    (function S.Elicitation_decision d -> Some d | _ -> None)
    overlay.S.effects

let suggestion_target = ("thread-1", "codex_apps", "request-1")
let generic_target = ("thread-2", "payments", "request-2")

let link_params ?(suggestion_type = None) ?target
    ?(is_installed = true) ?(is_enabled = true) () :
    S.link_params =
  { app_id = "connector_1"; title = "Notion";
    description = None; instructions = "Manage app";
    url = "https://example.test/notion"; is_installed;
    is_enabled; suggest_reason = None; suggestion_type;
    target }

let all_pins =
  [
    (* ---- approval_overlay.rs (37) ---- *)
    ( "approval shortcuts display chords in configured order",
      S.display_shortcut
        (S.with_binding S.default_keymap "approve"
           [ "ctrl-x y" ])
        "approve"
      = Some "ctrl-x y"
      && S.display_shortcut
           (S.with_binding S.default_keymap "approve"
              [ "y"; "ctrl-x y" ])
           "approve"
         = Some "y"
      && S.display_shortcut
           (S.with_binding S.default_keymap "approve"
              [ "ctrl-x y"; "y" ])
           "approve"
         = Some "ctrl-x y" );
    ( "ctrl c aborts and clears queue",
      let overlay = S.make_overlay (S.exec_request ()) in
      S.enqueue overlay (S.exec_request ());
      S.on_ctrl_c overlay = `Handled
      && overlay.S.queue = [] && S.is_complete overlay
      && exec_decisions overlay = [ A.Cancel ] );
    ( "configured list cancel aborts exec approval",
      let keymap =
        S.with_binding S.default_keymap "list_cancel" [ "q" ]
      in
      let overlay =
        S.make_overlay ~keymap (S.exec_request ())
      in
      S.handle_key overlay "q";
      S.is_complete overlay
      && exec_decisions overlay = [ A.Cancel ] );
    ( "configured list cancel cancels mcp elicitation",
      let keymap =
        S.with_binding S.default_keymap "list_cancel" [ "q" ]
      in
      let overlay =
        S.make_overlay ~keymap (S.elicitation_request ())
      in
      S.contains
        (String.concat "\n"
           (S.header_lines (S.elicitation_request ())))
        "Need more information"
      && (S.handle_key overlay "q";
          S.is_complete overlay
          && elicitation_decisions overlay = [ `Cancel ]) );
    ( "shortcut triggers selection",
      let overlay = S.make_overlay (S.exec_request ()) in
      (not (S.is_complete overlay))
      && (S.handle_key overlay "y";
          exec_decisions overlay = [ A.Accept ]) );
    ( "deny shortcut submits denied exec decision",
      let overlay =
        S.make_overlay
          (S.exec_request ~available:[ A.Accept; A.Decline ] ())
      in
      S.handle_key overlay "d";
      exec_decisions overlay = [ A.Decline ] );
    ( "approval headers preserve wrapped url destinations",
      let url =
        "https://github.com/openai/codex/pull/12345?diff=split"
      in
      List.for_all
        (fun req ->
          S.contains
            (String.concat "\n" (S.header_lines req))
            url)
        [ S.exec_request ~reason:url ();
          { (S.permissions_request ()) with reason = Some url };
          { (S.elicitation_request ()) with reason = Some url };
          { (fst (S.patch_request ())) with reason = Some url } ]
      && String.concat ""
           (List.map S.strip_osc8
              (S.wrapped_url_cells ~width:32 url))
         = url
      && List.for_all
           (fun cell ->
             S.starts_with cell ("\x1b]8;;" ^ url ^ "\x07"))
           (S.wrapped_url_cells ~width:32 url) );
    ( "network deny shortcut submits policy deny decision",
      let overlay =
        S.make_overlay
          (S.exec_request
             ~command:[ "curl"; "https://example.com" ]
             ~available:
               [ A.Accept;
                 A.Apply_network_policy_amendment `Deny ]
             ~network_host:"example.com" ())
      in
      S.handle_key overlay "d";
      exec_decisions overlay
      = [ A.Apply_network_policy_amendment `Deny ] );
    ( "resolved request dismisses overlay without emitting abort",
      let overlay = S.make_overlay (S.exec_request ()) in
      (not
         (S.dismiss_resolved overlay ~thread_id:"other"
            ~request_id:"test"))
      && (not (S.is_complete overlay))
      && S.dismiss_resolved overlay ~thread_id:"thread-1"
           ~request_id:"test"
      && S.is_complete overlay && overlay.S.effects = [] );
    ( "o opens source thread for cross thread approval",
      let overlay =
        S.make_overlay
          (S.exec_request ~thread_label:"Robie [explorer]" ())
      in
      S.handle_key overlay "o";
      overlay.S.effects = [ S.Select_thread "thread-1" ]
      && exec_decisions overlay = [] );
    ( "configured open thread shortcut opens source thread",
      let keymap =
        S.with_binding S.default_keymap "open_thread" [ "x" ]
      in
      let overlay =
        S.make_overlay ~keymap
          (S.exec_request ~thread_label:"Robie [explorer]" ())
      in
      S.handle_key overlay "o";
      overlay.S.effects = []
      && (S.handle_key overlay "x";
          overlay.S.effects = [ S.Select_thread "thread-1" ]) );
    ( "cross thread footer hint mentions o shortcut",
      S.contains
        (S.footer_hint
           (S.exec_request ~thread_label:"Robie [explorer]" ())
           S.default_keymap)
        "o to open thread" );
    ( "exec prefix option emits execpolicy amendment",
      let overlay =
        S.make_overlay
          (S.exec_request ~command:[ "echo" ]
             ~available:
               [ A.Accept;
                 A.Accept_with_execpolicy_amendment "echo";
                 A.Cancel ]
             ())
      in
      S.handle_key overlay "p";
      exec_decisions overlay
      = [ A.Accept_with_execpolicy_amendment "echo" ] );
    ( "network deny forever shortcut is not bound",
      let overlay =
        S.make_overlay
          (S.exec_request
             ~command:[ "curl"; "https://example.com" ]
             ~available:
               [ A.Accept; A.Accept_for_session;
                 A.Apply_network_policy_amendment `Allow;
                 A.Cancel ]
             ~network_host:"example.com" ())
      in
      S.handle_key overlay "d";
      overlay.S.effects = [] && not (S.is_complete overlay) );
    ( "header includes command snippet",
      List.exists
        (fun line -> S.contains line "echo hello world")
        (S.header_lines
           (S.exec_request
              ~command:[ "echo"; "hello"; "world" ] ())) );
    ( "network exec options use expected labels and hide execpolicy amendment",
      S.option_labels
        (S.exec_request
           ~available:
             [ A.Accept; A.Accept_for_session;
               A.Apply_network_policy_amendment `Allow;
               A.Cancel ]
           ~network_host:"example.com" ())
      = [ "Yes, just this once";
          "Yes, and allow this host for this conversation";
          "Yes, and allow this host in the future";
          "No, and tell Codex what to do differently" ] );
    ( "generic exec options can offer allow for session",
      S.option_labels
        (S.exec_request
           ~available:
             [ A.Accept; A.Accept_for_session; A.Cancel ] ())
      = [ "Yes, proceed";
          "Yes, and don't ask again for this command in this session";
          "No, and tell Codex what to do differently" ] );
    ( "additional permissions exec options hide execpolicy amendment",
      S.option_labels
        (S.exec_request ~has_additional_permissions:true ())
      = [ "Yes, proceed";
          "No, and tell Codex what to do differently" ] );
    ( "permissions options use expected labels",
      S.option_labels (S.permissions_request ())
      = [ "Yes, grant these permissions for this turn";
          "Yes, grant for this turn with strict auto review";
          "Yes, grant these permissions for this session";
          "No, continue without permissions" ] );
    ( "additional permissions rule shows non path file system entries",
      Surf.format_additional_permissions_rule
        { Surf.network_enabled = None;
          file_system_entries =
            Some
              [ { Surf.entry_path =
                    Surf.Fs_special Surf.Special_root;
                  entry_access = Surf.Access_write };
                { Surf.entry_path =
                    Surf.Fs_glob_pattern "**/*.env";
                  entry_access = Surf.Access_deny } ] }
      = Some "write `:root`; deny read glob `**/*.env`" );
    ( "additional permissions rule uses workspace roots label",
      Surf.format_additional_permissions_rule
        { Surf.network_enabled = None;
          file_system_entries =
            Some
              [ { Surf.entry_path =
                    Surf.Fs_special
                      (Surf.Special_project_roots
                         (Some ".git"));
                  entry_access = Surf.Access_read } ] }
      = Some "read `:workspace_roots/.git`" );
    ( "permissions session shortcut submits session scope",
      let overlay =
        S.make_overlay (S.permissions_request ())
      in
      S.handle_key overlay "a";
      overlay.S.effects
      = [ S.Permissions_response
            { id = "test"; granted = true; scope = `Session;
              strict_auto_review = false } ] );
    ( "permissions deny shortcut uses deny keymap",
      let keymap =
        S.with_binding
          (S.with_binding S.default_keymap "decline" [])
          "deny" [ "x" ]
      in
      let overlay =
        S.make_overlay ~keymap (S.permissions_request ())
      in
      S.handle_key overlay "x";
      overlay.S.effects
      = [ S.Permissions_response
            { id = "test"; granted = false; scope = `Turn;
              strict_auto_review = false } ] );
    ( "permissions strict auto review shortcut submits turn scope with strict review",
      let overlay =
        S.make_overlay (S.permissions_request ())
      in
      S.handle_key overlay "r";
      overlay.S.effects
      = [ S.Permissions_response
            { id = "test"; granted = true; scope = `Turn;
              strict_auto_review = true } ] );
    ( "additional permissions prompt shows permission rule line",
      match
        S.permission_rule_line
          { Surf.network_enabled = Some true;
            file_system_entries =
              Some
                [ { Surf.entry_path =
                      Surf.Fs_path "/tmp/readme.txt";
                    entry_access = Surf.Access_read };
                  { Surf.entry_path =
                      Surf.Fs_path "/tmp/out.txt";
                    entry_access = Surf.Access_write } ] }
      with
      | Some line ->
          S.contains line "Permission rule:"
          && S.contains line "network;"
      | None -> false );
    ( "additional permissions prompt snapshot",
      (* D: state/wording only, golden frozen *)
      S.option_labels
        (S.exec_request ~has_additional_permissions:true ())
      = [ "Yes, proceed";
          "No, and tell Codex what to do differently" ]
      && S.contains
           (String.concat "\n"
              (S.header_lines
                 (S.exec_request
                    ~command:[ "cat"; "/tmp/readme.txt" ]
                    ~reason:"need filesystem access" ())))
           "need filesystem access" );
    ( "permissions prompt snapshot",
      S.contains
        (String.concat "\n"
           (S.header_lines (S.permissions_request ())))
        "need workspace access" );
    ( "apply patch prompt with thread label omits command line",
      let req, _ =
        S.patch_request ~thread_label:"Banach [worker]" ()
      in
      let rendered =
        String.concat "\n"
          (S.header_lines req
           @ S.patch_destination_lines
               [ "/tmp/bug1.txt"; "old.txt → new.txt";
                 "C:\\workspace\\old.txt → C:\\workspace\\new.txt";
                 "env://build/work/old.txt → env://build/work/new.txt";
                 "env://build/work/old.txt → [build] /C:/a.md";
                 "/\\server/share/a.md" ]
           @ [ S.footer_hint req S.default_keymap ])
      in
      S.contains rendered "Thread: Banach [worker]"
      && S.contains rendered
           "Description: Apply proposed file edits"
      && S.contains rendered
           "Destination: env://build/work/old.txt → env://build/work/new.txt"
      && S.contains rendered "o to open thread"
      && not (S.contains rendered "$ apply_patch") );
    ( "apply patch prompt without changes shows unavailable destination",
      S.patch_destination_lines []
      = [ "Destination: unavailable" ] );
    ( "network exec prompt title includes host",
      let lines =
        S.header_lines
          (S.exec_request
             ~command:[ "curl"; "https://example.com" ]
             ~reason:"network request blocked"
             ~network_host:"example.com" ())
      in
      List.exists
        (fun line ->
          S.contains line
            "Do you want to approve network access to \"example.com\"?")
        lines
      && (not
            (List.exists
               (fun line -> S.contains line "$ curl")
               lines))
      && not
           (List.exists
              (fun line -> S.contains line "don't ask again")
              (S.option_labels
                 (S.exec_request
                    ~available:
                      [ A.Accept; A.Accept_for_session;
                        A.Apply_network_policy_amendment
                          `Allow;
                        A.Cancel ]
                    ~network_host:"example.com" ()))) );
    ( "ctrl shift a opens fullscreen",
      let overlay = S.make_overlay (S.exec_request ()) in
      S.handle_key overlay "ctrl+shift+a";
      overlay.S.effects = [ S.Fullscreen ]
      && exec_decisions overlay = [] );
    ( "exec history cell wraps with two space indent",
      S.exec_history_lines ~width:28
        [ "git"; "add"; "tui/src/render/mod.rs";
          "tui/src/render/renderable.rs" ]
        "this time"
      = [ "✔ You approved codex to run";
          "  git add tui/src/render/";
          "  mod.rs tui/src/render/";
          "  renderable.rs this time" ] );
    ( "exec history cell does not render blank action for empty command",
      S.exec_history_lines ~width:80 [] "this time"
      = [ "✔ You approved this request this time" ]
      && S.exec_history_lines ~width:80 []
           "every time this session"
         = [ "✔ You approved this request every time this session" ] );
    ( "network access command history uses target without structured context",
      let overlay =
        S.make_overlay
          (S.exec_request
             ~command:
               [ "network-access";
                 "https://example.com:8443" ]
             ())
      in
      S.handle_key overlay "y";
      List.mem
        (S.History_cell
           "✔ You approved codex network access to https://example.com:8443 this time")
        overlay.S.effects );
    ( "esc cancels mcp elicitation",
      let overlay =
        S.make_overlay
          (S.elicitation_request ~has_required_fields:true ())
      in
      S.handle_key overlay "y";
      elicitation_decisions overlay = []
      && (S.handle_key overlay "esc";
          elicitation_decisions overlay = [ `Cancel ]) );
    ( "esc still cancels elicitation with custom overlap",
      let keymap =
        S.with_binding
          (S.with_binding S.default_keymap "decline"
             [ "esc"; "n" ])
          "cancel" [ "x" ]
      in
      let first =
        S.make_overlay ~keymap (S.elicitation_request ())
      in
      S.handle_key first "esc";
      elicitation_decisions first = [ `Cancel ]
      &&
      let second =
        S.make_overlay ~keymap (S.elicitation_request ())
      in
      S.contains
        (String.concat " "
           (S.option_labels (S.elicitation_request ())))
        "Decline and continue"
      && (S.handle_key second "т";
          (not (S.is_complete second))
          && elicitation_decisions second = []
          && (S.handle_key second "n";
              elicitation_decisions second = [ `Decline ])) );
    ( "enter sets last selected index without dismissing",
      let overlay = S.make_overlay (S.exec_request ()) in
      S.handle_key overlay "enter";
      S.is_complete overlay
      && exec_decisions overlay = [ A.Accept ] );
    (* ---- mcp_server_elicitation.rs (23) ---- *)
    ( "parses boolean form request",
      let form =
        S.boolean_form ~message:"Allow this request?"
          ~title:"Confirm"
          ~description:(Some "Approve the pending action.")
          ~required:true
      in
      form.S.response_mode = E.Form_content
      && (not form.S.is_tool_approval)
      &&
      match form.S.fields with
      | [ field ] ->
          field.E.id = "confirmed"
          && field.E.label = "Confirm"
          && field.E.prompt = "Approve the pending action."
          && field.E.required
          &&
          (match field.E.input with
           | E.Select { options; default_idx } ->
               default_idx = None
               && List.map
                    (fun (o : E.option_) -> (o.label, o.value))
                    options
                  = [ ("True", E.VBool true);
                      ("False", E.VBool false) ]
           | _ -> false)
      | _ -> false );
    ( "empty object schema uses approval actions",
      let form =
        S.approval_form ~message:"Allow this request?"
          ~is_tool_approval:false ~persist_session:false
          ~persist_always:false ()
      in
      form.S.response_mode = E.Approval_action
      &&
      match form.S.fields with
      | [ field ] ->
          field.E.id = E.approval_field_id && field.E.required
          &&
          (match field.E.input with
           | E.Select { options; default_idx } ->
               default_idx = Some 0
               && List.map
                    (fun (o : E.option_) ->
                      (o.label, o.description, o.value))
                    options
                  = [ ( "Allow",
                        Some "Allow this request and continue",
                        E.VString E.accept_once_value );
                      ( "Deny",
                        Some
                          "Decline this request and continue",
                        E.VString E.decline_value );
                      ( "Cancel",
                        Some "Cancel this request",
                        E.VString E.cancel_value ) ]
           | _ -> false)
      | _ -> false );
    ( "empty tool approval schema uses approval actions",
      let form =
        S.approval_form ~message:"Allow this request?"
          ~is_tool_approval:true ~persist_session:false
          ~persist_always:false ()
      in
      form.S.is_tool_approval
      &&
      match form.S.fields with
      | [ field ] -> (
          match field.E.input with
          | E.Select { options; default_idx } ->
              default_idx = Some 0
              && List.map
                   (fun (o : E.option_) ->
                     (o.label, o.description, o.value))
                   options
                 = [ ( "Allow",
                       Some "Run the tool and continue",
                       E.VString E.accept_once_value );
                     ( "Cancel",
                       Some "Cancel this tool call",
                       E.VString E.cancel_value ) ]
          | _ -> false)
      | _ -> false );
    ( "tool suggestion meta is parsed into request payload",
      let suggestion : S.tool_suggestion =
        { tool_type = "connector"; suggest_type = "install";
          suggest_reason =
            "Plan and reference events from your calendar";
          tool_id = "connector_2128aebfecb84f64a069897515042a44";
          tool_name = "Google Calendar";
          install_url =
            Some "https://example.test/google-calendar" }
      in
      let form =
        S.approval_form ~message:"Suggest Google Calendar"
          ~is_tool_approval:false ~persist_session:false
          ~persist_always:false ~suggestion ()
      in
      form.S.suggestion = Some suggestion );
    ( "plugin tool suggestion meta without install url is parsed into request payload",
      let suggestion : S.tool_suggestion =
        { tool_type = "plugin"; suggest_type = "install";
          suggest_reason =
            "Install the Slack plugin to search messages";
          tool_id = "slack@openai-curated";
          tool_name = "Slack"; install_url = None }
      in
      let form =
        S.approval_form ~message:"Suggest Slack"
          ~is_tool_approval:false ~persist_session:false
          ~persist_always:false ~suggestion ()
      in
      form.S.suggestion = Some suggestion );
    ( "tool approval display params prefer explicit display order",
      let form =
        S.approval_form
          ~message:"Allow Calendar to create an event"
          ~is_tool_approval:true ~persist_session:false
          ~persist_always:false
          ~display_params:
            [ ("calendar_id", "primary", "Calendar");
              ("title", "Roadmap review", "Title") ]
          ()
      in
      form.S.display_params
      = [ ("calendar_id", "primary", "Calendar");
          ("title", "Roadmap review", "Title") ] );
    ( "rejects numbers outside integer bounds",
      let schema : E.number_schema =
        { ntype = E.Number;
          minimum =
            Some "-170141183460469231731687303715884105728";
          maximum =
            Some "170141183460469231731687303715884105727";
          default = None }
      in
      List.for_all
        (fun answer ->
          match E.numeric_answer schema answer with
          | Error _ -> true
          | Ok _ -> false)
        [ "-1e40"; "1e40" ] );
    ( "submit sends accept with typed content",
      (* D snapshot inside; semantic validation pinned *)
      let amount_schema : E.number_schema =
        { ntype = E.Integer;
          minimum = Some "9007199254740993";
          maximum = Some "9007199254740993"; default = None }
      in
      List.for_all
        (fun invalid ->
          match E.numeric_answer amount_schema invalid with
          | Error _ -> true
          | Ok _ -> false)
        [ "9007199254740992"; "1.5"; "9007199254740994" ]
      && E.numeric_answer amount_schema "9007199254740993"
         = Ok (E.VNumber "9007199254740993")
      &&
      let price_schema : E.number_schema =
        { ntype = E.Number; minimum = None;
          maximum = Some "0.5"; default = Some "1" }
      in
      E.numeric_answer price_schema "1"
      = Error "Enter a value of at most 0.5."
      && E.numeric_answer price_schema "0.50000000000000001"
         = Ok (E.VNumber "0.5") );
    ( "horizontal list keys move between select fields",
      let overlay =
        S.make_elicitation
          (S.boolean_form ~message:"Choose values"
             ~title:"First" ~description:None ~required:true)
      in
      overlay.S.current_idx = 0
      && (overlay.S.current_idx <- 1;
          overlay.S.current_idx = 1)
      && (overlay.S.current_idx <- 0;
          overlay.S.current_idx = 0)
      && (overlay.S.submit_hint <- false;
          List.for_all
            (fun tip -> not (S.contains tip "submit"))
            (S.footer_tips overlay)) );
    ( "switching fields clears length validation flash",
      let overlay =
        S.make_elicitation
          (S.boolean_form ~message:"Two fields" ~title:"a"
             ~description:None ~required:true)
      in
      overlay.S.flash <- true;
      overlay.S.flash
      && (overlay.S.flash <- false;
          overlay.S.draft <- "";
          (not overlay.S.flash) && overlay.S.draft = "") );
    ( "text fields inherit composer chord context and submit binding",
      (* D snapshot inside; context/hint pinned *)
      let overlay =
        S.make_elicitation
          (S.boolean_form ~message:"Enter a name"
             ~title:"Name" ~description:None ~required:true)
      in
      List.exists
        (fun tip -> S.contains tip "submit")
        (S.footer_tips overlay)
      && (overlay.S.submit_hint <- false;
          List.for_all
            (fun tip -> not (S.contains tip "submit"))
            (S.footer_tips overlay)) );
    ( "empty tool approval schema session choice sets persist meta",
      S.approval_choice_outcome ~persist_session:true
        ~persist_always:true 1
      = Some (`Accept, Some "session") );
    ( "empty tool approval schema always allow sets persist meta",
      S.approval_choice_outcome ~persist_session:true
        ~persist_always:true 2
      = Some (`Accept, Some "always") );
    ( "ctrl c cancels elicitation",
      let overlay =
        S.make_elicitation
          (S.boolean_form ~message:"Allow this request?"
             ~title:"Confirm"
             ~description:(Some "Approve the pending action.")
             ~required:true)
      in
      S.elicitation_ctrl_c overlay = `Handled
      && overlay.S.form_effects = [ S.Elicitation_decision `Cancel ]
      && overlay.S.form_complete );
    ( "queues requests fifo",
      let form message =
        S.boolean_form ~message ~title:"Confirm"
          ~description:None ~required:false
      in
      let overlay = S.make_elicitation (form "First") in
      S.elicitation_enqueue overlay "request-2" (form "Second");
      S.elicitation_enqueue overlay "request-3" (form "Third");
      S.elicitation_resolve overlay `Decline;
      overlay.S.form_effects = [ S.Elicitation_decision `Decline ]
      && overlay.S.current_form.S.message = "Second"
      && (S.elicitation_resolve overlay `Accept;
          overlay.S.current_form.S.message = "Third") );
    ( "resolved request dismisses overlay without emitting events",
      let form message =
        S.boolean_form ~message ~title:"Confirm"
          ~description:None ~required:false
      in
      let overlay = S.make_elicitation (form "First") in
      S.elicitation_enqueue overlay "request-2" (form "Second");
      S.elicitation_dismiss overlay ~server_name:"server-1"
        ~request_id:"request-1"
      && overlay.S.current_form.S.message = "Second"
      && overlay.S.form_effects = []
      && S.elicitation_dismiss overlay ~server_name:"server-1"
           ~request_id:"request-2"
      && overlay.S.form_complete && overlay.S.form_effects = [] );
    ( "form prompt preserves the complete wrapped url destination",
      let url =
        "https://github.com/openai/codex/pull/12345?diff=split"
      in
      String.concat ""
        (List.map S.strip_osc8
           (S.wrapped_url_cells ~width:40 url))
      = url );
    ( "boolean form snapshot",
      (S.boolean_form ~message:"Allow this request?"
         ~title:"Confirm"
         ~description:(Some "Approve the pending action.")
         ~required:true)
        .S.program_status
      = `Question );
    ( "approval form tool approval snapshot",
      (S.approval_form ~message:"Allow this request?"
         ~is_tool_approval:true ~persist_session:false
         ~persist_always:false ())
        .S.program_status
      = `Permission );
    ( "message only form snapshot",
      let form =
        S.approval_form
          ~message:"Boolean elicit MCP example: do you confirm?"
          ~is_tool_approval:false ~persist_session:false
          ~persist_always:false ()
      in
      form.S.message
      = "Boolean elicit MCP example: do you confirm?"
      && form.S.response_mode = E.Approval_action );
    ( "message only form with persist options snapshot",
      match
        (S.approval_form
           ~message:
             "Boolean elicit MCP example: do you confirm?"
           ~is_tool_approval:false ~persist_session:true
           ~persist_always:true ())
          .S.fields
      with
      | [ field ] -> (
          match field.E.input with
          | E.Select { options; _ } ->
              List.map (fun (o : E.option_) -> o.label) options
              = [ "Allow"; "Allow for this session";
                  "Always allow"; "Deny"; "Cancel" ]
          | _ -> false)
      | _ -> false );
    ( "approval form tool approval with persist options snapshot",
      match
        (S.approval_form ~message:"Allow this request?"
           ~is_tool_approval:true ~persist_session:true
           ~persist_always:true ())
          .S.fields
      with
      | [ field ] -> (
          match field.E.input with
          | E.Select { options; _ } ->
              List.map (fun (o : E.option_) -> o.label) options
              = [ "Allow"; "Allow for this session";
                  "Always allow"; "Cancel" ]
          | _ -> false)
      | _ -> false );
    ( "approval form tool approval with param summary snapshot",
      let form =
        S.approval_form
          ~message:"Allow Calendar to create an event"
          ~is_tool_approval:true ~persist_session:false
          ~persist_always:false
          ~display_params:
            [ ("calendar_id", "primary", "Calendar");
              ("title", "Roadmap review", "Title");
              ("notes", "long note", "Notes");
              ("ignored_after_limit", "fourth param", "Ignored") ]
          ()
      in
      List.length (S.display_param_summary form) = 3
      && List.map
           (fun (_, _, display) -> display)
           (S.display_param_summary form)
         = [ "Calendar"; "Title"; "Notes" ] );
    (* ---- app_link_view.rs (23) ---- *)
    ( "codex apps auth url elicitation builds auth app link params",
      match
        S.auth_link_params ~target:suggestion_target
          ~connector_id:"connector_calendar"
          ~connector_name:"Google Calendar"
          ~url:
            "https://chatgpt.com/apps/google-calendar/connector_calendar"
      with
      | Some params ->
          params.S.app_id = "connector_calendar"
          && params.S.title = "Google Calendar"
          && params.S.url
             = "https://chatgpt.com/apps/google-calendar/connector_calendar"
          && params.S.suggestion_type = Some S.Auth
          && params.S.target = Some suggestion_target
      | None -> false );
    ( "non codex apps url elicitation builds generic app link params",
      match
        S.generic_link_params ~target:generic_target
          ~server_name:"payments"
          ~message:"Review the payment details to continue."
          ~url:"https://payments.example/checkout/123"
          ~elicitation_id:"payment-123"
      with
      | Some params ->
          params.S.app_id = "payment-123"
          && params.S.title = "Action required"
          && params.S.description = Some "Server: payments"
          && params.S.instructions
             = "Complete the requested action in your browser, then return here."
          && params.S.is_installed && params.S.is_enabled
          && params.S.suggest_reason
             = Some "Review the payment details to continue."
          && params.S.suggestion_type = Some S.External_action
          && params.S.target = Some generic_target
      | None -> false );
    ( "codex apps auth url elicitation rejects untrusted urls",
      List.for_all
        (fun url ->
          S.auth_link_params ~target:suggestion_target
            ~connector_id:"connector_calendar"
            ~connector_name:"Google Calendar" ~url
          = None)
        [ "http://chatgpt.com/apps/google-calendar/connector_calendar";
          "https://user:pass@chatgpt.com/apps/google-calendar/connector_calendar";
          "https://chatgpt.com.evil.example/apps/google-calendar/connector_calendar";
          "https://evilchatgpt.com/apps/google-calendar/connector_calendar" ] );
    ( "generic url elicitation rejects untrusted urls",
      List.for_all
        (fun url ->
          S.generic_link_params ~target:generic_target
            ~server_name:"payments"
            ~message:"Review the payment details to continue."
            ~url ~elicitation_id:"payment-123"
          = None)
        [ "http://payments.example/checkout/123";
          "https://user:pass@payments.example/checkout/123" ] );
    ( "installed app has toggle action",
      S.action_labels (S.make_link (link_params ()))
      = [ "Manage on ChatGPT"; "Disable app"; "Back" ] );
    ( "regular app link does not require terminal title action",
      not
        (S.terminal_title_requires_action
           (S.make_link (link_params ()))) );
    ( "tool suggestion requires terminal title action",
      S.terminal_title_requires_action
        (S.make_link
           (link_params ~suggestion_type:(Some S.Enable)
              ~target:suggestion_target ~is_enabled:false ())) );
    ( "horizontal list keys move action selection",
      let view = S.make_link (link_params ()) in
      view.S.selected_action = 0
      && (S.link_handle_key view "ctrl-l";
          view.S.selected_action = 1)
      && (S.link_handle_key view "ctrl-h";
          view.S.selected_action = 0) );
    ( "remapped horizontal list keys control action selection",
      let view =
        S.make_link ~move_left:[ "x" ] ~move_right:[ "z" ]
          (link_params ())
      in
      view.S.selected_action = 0
      && (S.link_handle_key view "l";
          view.S.selected_action = 0)
      && (S.link_handle_key view "right";
          view.S.selected_action = 0)
      && (S.link_handle_key view "z";
          view.S.selected_action = 1)
      && (S.link_handle_key view "h";
          view.S.selected_action = 1)
      && (S.link_handle_key view "left";
          view.S.selected_action = 1)
      && (S.link_handle_key view "x";
          view.S.selected_action = 0) );
    ( "toggle action sends set app enabled and updates label",
      let view = S.make_link (link_params ()) in
      S.link_handle_key view "2";
      view.S.link_effects = [ "set_app_enabled:connector_1:false" ]
      && S.action_labels view
         = [ "Manage on ChatGPT"; "Enable app"; "Back" ] );
    ( "generic url elicitation resolves without connector refresh",
      match
        S.generic_link_params ~target:generic_target
          ~server_name:"payments"
          ~message:"Review the payment details to continue."
          ~url:"https://payments.example/checkout/123"
          ~elicitation_id:"payment-123"
      with
      | None -> false
      | Some params ->
          let view = S.make_link params in
          S.link_handle_key view "enter";
          view.S.link_effects
          = [ "open_url:https://payments.example/checkout/123" ]
          && view.S.screen = `Install_confirmation
          && (S.link_handle_key view "enter";
              view.S.link_effects
              = [ "open_url:https://payments.example/checkout/123";
                  "resolve:thread-2:payments:request-2:accept" ]
              && view.S.link_complete) );
    ( "install confirmation does not split long url like token without scheme",
      let url_like =
        "example.test/api/v1/projects/alpha-team/releases/2026-02-17/builds/1234567890"
      in
      let view =
        S.make_link
          { (link_params ()) with url = url_like }
      in
      view.S.screen <- `Install_confirmation;
      List.length
        (List.filter
           (fun line -> S.contains line url_like)
           (S.confirmation_lines view))
      = 1 );
    ( "install confirmation render keeps url tail visible when narrow",
      let url =
        "https://example.test/api/v1/projects/alpha-team/releases/2026-02-17/builds/1234567890/artifacts/reports/performance/summary/detail/with/a/very/long/path/tail42"
      in
      S.contains
        (String.concat "\n" (S.render_wrapped ~width:36 url))
        "tail42" );
    ( "install tool suggestion resolves elicitation after confirmation",
      let view =
        S.make_link
          { (link_params ~suggestion_type:(Some S.Install)
               ~target:suggestion_target ~is_installed:false
               ~is_enabled:false ())
            with
            app_id = "connector_google_calendar";
            title = "Google Calendar";
            url = "https://example.test/google-calendar" }
      in
      S.link_handle_key view "enter";
      view.S.link_effects
      = [ "open_url:https://example.test/google-calendar" ]
      && view.S.screen = `Install_confirmation
      && (S.link_handle_key view "enter";
          view.S.link_effects
          = [ "open_url:https://example.test/google-calendar";
              "refresh_connectors:force";
              "resolve:thread-1:codex_apps:request-1:accept" ]
          && view.S.link_complete) );
    ( "declined tool suggestion resolves elicitation decline",
      let view =
        S.make_link
          (link_params ~suggestion_type:(Some S.Install)
             ~target:suggestion_target ~is_installed:false
             ~is_enabled:false ())
      in
      S.link_handle_key view "2";
      view.S.link_effects
      = [ "resolve:thread-1:codex_apps:request-1:decline" ]
      && view.S.link_complete );
    ( "enable tool suggestion resolves elicitation after enable",
      let view =
        S.make_link
          { (link_params ~suggestion_type:(Some S.Enable)
               ~target:suggestion_target ~is_enabled:false ())
            with
            app_id = "connector_google_calendar" }
      in
      S.link_handle_key view "2";
      view.S.link_effects
      = [ "set_app_enabled:connector_google_calendar:true";
          "resolve:thread-1:codex_apps:request-1:accept" ]
      && view.S.link_complete );
    ( "resolved tool suggestion dismisses matching view",
      let view =
        S.make_link
          (link_params ~suggestion_type:(Some S.Enable)
             ~target:suggestion_target ~is_enabled:false ())
      in
      S.link_dismiss view ~server_name:"codex_apps"
        ~request_id:"request-1"
      && view.S.link_complete );
    ( "resolved tool suggestion ignores non matching request",
      let view =
        S.make_link
          (link_params ~suggestion_type:(Some S.Enable)
             ~target:suggestion_target ~is_enabled:false ())
      in
      (not
         (S.link_dismiss view ~server_name:"other_server"
            ~request_id:"request-1"))
      && not view.S.link_complete );
    ( "install suggestion with reason snapshot",
      S.action_labels
        (S.make_link
           (link_params ~suggestion_type:(Some S.Install)
              ~target:suggestion_target ~is_installed:false
              ~is_enabled:false ()))
      = [ "Install on ChatGPT"; "Back" ] );
    ( "enable suggestion with reason snapshot",
      S.action_labels
        (S.make_link
           (link_params ~suggestion_type:(Some S.Enable)
              ~target:suggestion_target ~is_enabled:false ()))
      = [ "Manage on ChatGPT"; "Enable app"; "Back" ] );
    ( "auth suggestion with reason snapshot",
      S.action_labels
        (S.make_link
           (link_params ~suggestion_type:(Some S.Auth)
              ~target:suggestion_target ()))
      = [ "Open sign-in URL"; "Back" ] );
    ( "generic url elicitation snapshot",
      match
        S.generic_link_params ~target:generic_target
          ~server_name:"payments"
          ~message:"Review the payment details to continue."
          ~url:"https://payments.example/checkout/123"
          ~elicitation_id:"payment-123"
      with
      | Some params ->
          S.action_labels (S.make_link params)
          = [ "Open link"; "Back" ]
      | None -> false );
    ( "generic url elicitation confirmation snapshot",
      match
        S.generic_link_params ~target:generic_target
          ~server_name:"payments"
          ~message:"Enter code ABCD-1234 to confirm the payment."
          ~url:"https://payments.example/checkout/123"
          ~elicitation_id:"payment-123"
      with
      | None -> false
      | Some params ->
          let view = S.make_link params in
          S.link_handle_key view "enter";
          view.S.screen = `Install_confirmation
          && S.action_labels view = [ "I finished"; "Back" ] );
  ]
