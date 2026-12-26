(* Unit-test surface, fourth expansion (tui line,
   2026-12-26).  Second/final bottom_pane census chunk
   (573 tests, list_selection_view .. warnings_view) is
   classified in codex_unit_test_bottom_pane_tail_census;
   this module pins 123 pure-semantic tests executably
   (semantic 1:1, form not copied), fail-open first:
   MCP elicitation consent/persist/numeric bounds,
   request-user-input uncommitted answers, slash feature
   gating, user-verification cancellation, warnings
   unvisited-page retention.  Snapshot/mock/render
   entries and unpinned pure tests stay frozen by census
   category.  Each [all_pins] entry is one upstream test,
   executed.  ococ overlap registered only. *)

let contains haystack needle =
  let n = String.length needle and h = String.length haystack in
  let rec go i =
    i + n <= h && (String.sub haystack i n = needle || go (i + 1))
  in
  n = 0 || go 0

(* ---- bottom_pane/slash_commands.rs (16) ---- *)

module G = Codex_slash_command_gating

let variant_of = function
  | Some c -> Some c.Codex_slash.variant
  | None -> None

let slash_pins =
  let all = G.all_enabled_flags in
  let tier id name =
    { G.tier_id = id; tier_name = name; tier_description = "" }
  in
  [ ( "slash worktree lookup requires feature",
      variant_of (G.find_builtin_command "worktree" G.default_flags)
      = None
      && variant_of (G.find_builtin_command "worktree" all)
         = Some "Worktree" );
    ( "slash debug resolves for dispatch",
      variant_of (G.find_builtin_command "debug-config" all)
      = Some "DebugConfig" );
    ( "slash clear resolves for dispatch",
      variant_of (G.find_builtin_command "clear" all) = Some "Clear" );
    ( "slash goal extra os",
      variant_of (G.find_builtin_command "goooooooooooal" all)
      = Some "Goal" );
    ( "slash stop resolves",
      variant_of (G.find_builtin_command "stop" all) = Some "Stop" );
    ( "slash clean alias resolves",
      variant_of (G.find_builtin_command "clean" all) = Some "Stop" );
    ( "slash service tiers hidden when disabled",
      G.find_slash_command "fast"
        { all with G.service_tier_commands_enabled = false }
        [ tier "priority" "fast" ]
      = None );
    ( "slash service tiers after model",
      let tiers = [ tier "priority" "fast"; tier "batch" "slow" ] in
      let items = G.commands_for_popup all tiers in
      let rec after_model = function
        | G.Builtin c :: rest when c.Codex_slash.variant = "Model" ->
            List.filteri (fun i _ -> i < 2) rest
        | _ :: rest -> after_model rest
        | [] -> []
      in
      after_model items
      = List.map (fun t -> G.Service_tier t) tiers );
    ( "slash goal hidden when disabled",
      G.find_builtin_command "goal"
        { all with
          G.goal_command_enabled = false;
          persistent_command_description = None }
      = None );
    ( "slash dot requires opt in",
      G.find_builtin_command "dot" G.default_flags = None
      && variant_of
           (G.find_builtin_command "dot"
              { G.default_flags with G.dots_enabled = true })
         = Some "Dot" );
    ( "slash voice hidden when disabled",
      G.find_builtin_command "voice"
        { all with G.voice_command_enabled = false }
      = None );
    ( "slash usage hidden from input when token activity off",
      not
        (List.exists
           (fun c -> c.Codex_slash.variant = "Usage")
           (G.builtins_for_input
              { all with G.token_activity_command_enabled = false })) );
    ( "slash usage exact lookup still resolves",
      variant_of
        (G.find_builtin_command "usage"
           { all with G.token_activity_command_enabled = false })
      = Some "Usage" );
    ( "slash side conversation hides without side flag",
      List.map
        (fun c -> c.Codex_slash.variant)
        (G.builtins_for_input
           { all with G.side_conversation_active = true })
      = [ "Ide"; "Rename"; "Archive"; "Agents"; "Dot"; "Copy";
          "Export"; "Raw"; "Diff"; "Mention"; "Status"; "Daemon";
          "Rc"; "Warnings"; "Pwd"; "Usage" ] );
    ( "slash side exact lookup resolves hidden for dispatch error",
      variant_of
        (G.find_builtin_command "review"
           { all with G.side_conversation_active = true })
      = Some "Review" );
    ( "slash side exact lookup resolves service tier",
      let fast = tier "priority" "fast" in
      G.find_slash_command "fast"
        { all with G.side_conversation_active = true }
        [ fast ]
      = Some (G.Service_tier fast) ) ]

(* ---- bottom_pane/mcp_server_elicitation.rs (16) +
   consent tests (1) ---- *)

module M = Codex_mcp_elicitation_view

let bool_schema ?title ?description ?default () =
  M.P_boolean { title; description; default }

let form ?meta message properties required =
  M.request_of_form ~server_name:"server-1" ~request_id:"request-1"
    ~message ~schema:{ M.properties; required } ~meta ()

let empty_form ?meta message = form ?meta message [] []

let tool_approval_meta persist =
  M.Object
    ([ ("codex_approval_kind", M.String "mcp_tool_call") ]
    @
    match persist with
    | [] -> []
    | modes ->
        [ ( "persist",
            M.Array (List.map (fun m -> M.String m) modes) ) ])

let option_labels field =
  match field.M.input with
  | M.Select { options; _ } ->
      List.map
        (fun (o : M.option_) -> (o.M.label, o.M.description, o.M.value))
        options
  | _ -> []

let mcp_pins =
  [ ( "mcp parses boolean form",
      match
        form "Allow this request?"
          [ ( "confirmed",
              bool_schema ~title:"Confirm"
                ~description:"Approve the pending action." () ) ]
          [ "confirmed" ]
      with
      | Some req ->
          req.M.response_mode = M.Form_content
          && (not req.M.is_tool_approval)
          && req.M.approval_display_params = []
          && (match req.M.fields with
              | [ field ] ->
                  field.M.id = "confirmed" && field.M.label = "Confirm"
                  && field.M.prompt = "Approve the pending action."
                  && field.M.required
                  && option_labels field
                     = [ ("True", None, M.Bool true);
                         ("False", None, M.Bool false) ]
                  && (match field.M.input with
                      | M.Select { default_idx; _ } ->
                          default_idx = None
                      | _ -> false)
              | _ -> false)
      | None -> false );
    ( "mcp empty object approval actions",
      match empty_form "Allow this request?" with
      | Some req ->
          req.M.response_mode = M.Approval_action
          && (match req.M.fields with
              | [ field ] ->
                  field.M.id = "__approval" && field.M.required
                  && option_labels field
                     = [ ( "Allow",
                           Some "Allow this request and continue",
                           M.String "accept" );
                         ( "Deny",
                           Some "Decline this request and continue",
                           M.String "decline" );
                         ( "Cancel",
                           Some "Cancel this request",
                           M.String "cancel" ) ]
              | _ -> false)
      | None -> false );
    ( "mcp empty tool approval actions",
      match
        empty_form ~meta:(tool_approval_meta []) "Allow this request?"
      with
      | Some req ->
          req.M.is_tool_approval
          && (match req.M.fields with
              | [ field ] ->
                  option_labels field
                  = [ ( "Allow",
                        Some "Run the tool and continue",
                        M.String "accept" );
                      ( "Cancel",
                        Some "Cancel this tool call",
                        M.String "cancel" ) ]
              | _ -> false)
      | None -> false );
    ( "mcp tool suggestion meta parsed",
      let meta =
        M.Object
          [ ("codex_approval_kind", M.String "tool_suggestion");
            ("tool_type", M.String "connector");
            ("suggest_type", M.String "install");
            ( "suggest_reason",
              M.String "Plan and reference events from your calendar" );
            ( "tool_id",
              M.String "connector_2128aebfecb84f64a069897515042a44" );
            ("tool_name", M.String "Google Calendar");
            ( "install_url",
              M.String "https://example.test/google-calendar" ) ]
      in
      match empty_form ~meta "Suggest Google Calendar" with
      | Some req ->
          req.M.tool_suggestion
          = Some
              { M.tool_type = "connector";
                suggest_type = "install";
                suggest_reason =
                  "Plan and reference events from your calendar";
                tool_id = "connector_2128aebfecb84f64a069897515042a44";
                tool_name = "Google Calendar";
                install_url =
                  Some "https://example.test/google-calendar" }
      | None -> false );
    ( "mcp plugin suggestion without install url",
      let meta =
        M.Object
          [ ("codex_approval_kind", M.String "tool_suggestion");
            ("tool_type", M.String "plugin");
            ("suggest_type", M.String "install");
            ( "suggest_reason",
              M.String "Install the Slack plugin to search messages" );
            ("tool_id", M.String "slack@openai-curated");
            ("tool_name", M.String "Slack") ]
      in
      match empty_form ~meta "Suggest Slack" with
      | Some req -> (
          match req.M.tool_suggestion with
          | Some s ->
              s.M.tool_type = "plugin" && s.M.install_url = None
              && s.M.tool_id = "slack@openai-curated"
          | None -> false)
      | None -> false );
    ( "mcp display params explicit order",
      let meta =
        M.Object
          [ ("codex_approval_kind", M.String "mcp_tool_call");
            ( "tool_params",
              M.Object [ ("zeta", M.Int "3"); ("alpha", M.Int "1") ] );
            ( "tool_params_display",
              M.Array
                [ M.Object
                    [ ("name", M.String "calendar_id");
                      ("value", M.String "primary");
                      ("display_name", M.String "Calendar") ];
                  M.Object
                    [ ("name", M.String "title");
                      ("value", M.String "Roadmap review");
                      ("display_name", M.String "Title") ] ] ) ]
      in
      match empty_form ~meta "Allow Calendar to create an event" with
      | Some req ->
          List.map
            (fun p -> (p.M.param_name, p.M.param_value, p.M.display_name))
            req.M.approval_display_params
          = [ ("calendar_id", M.String "primary", "Calendar");
              ("title", M.String "Roadmap review", "Title") ]
      | None -> false );
    ( "mcp rejects numbers outside integer bounds",
      let schema =
        { M.kind = M.Number;
          minimum = Some (M.Int "-170141183460469231731687303715884105728");
          maximum = Some (M.Int "170141183460469231731687303715884105727");
          default = None }
      in
      Result.is_error (M.numeric_answer schema "-1e40")
      && Result.is_error (M.numeric_answer schema "1e40") );
    ( "mcp submit typed content",
      let amount = "9007199254740993" in
      let num kind ?minimum ?maximum ?default () =
        M.P_number
          { title = None; description = None;
            schema = { M.kind; minimum; maximum; default } }
      in
      match
        form "Complete your order"
          [ ( "amount",
              num M.Integer ~minimum:(M.Int amount)
                ~maximum:(M.Int amount) () );
            ( "price",
              num M.Number ~maximum:(M.Float 0.5)
                ~default:(M.Int "1") () );
            ( "reference",
              num M.Integer ~default:(M.Int "1000000000000000129") () );
            ("tip", num M.Number ~default:(M.Int "1") ());
            ( "confirmed",
              bool_schema ~title:"Confirm"
                ~description:"Approve the pending action." () ) ]
          [ "amount"; "confirmed" ]
      with
      | None -> false
      | Some req ->
          let overlay = M.create req in
          let invalid_ok =
            List.for_all
              (fun invalid ->
                M.clear_current_draft overlay;
                ignore (M.handle_paste overlay invalid);
                M.handle_key overlay M.Enter;
                overlay.M.events = []
                && overlay.M.validation_error <> None)
              [ "9007199254740992"; "1.5"; "9007199254740994" ]
          in
          M.handle_key overlay M.Backspace;
          M.handle_key overlay (M.Char_key '3');
          M.handle_key overlay M.Enter;
          M.handle_key overlay M.Repeat_enter;
          M.handle_key overlay M.Enter;
          M.handle_key overlay M.Ctrl_n;
          M.handle_key overlay M.Ctrl_n;
          M.handle_key overlay M.Backspace;
          M.handle_key overlay M.Repeat_enter;
          let flash_clear = overlay.M.validation_error = None in
          M.handle_key overlay M.Enter;
          let price_error =
            overlay.M.events = []
            && overlay.M.validation_error
               = Some "Enter a value of at most 0.5."
          in
          M.clear_current_draft overlay;
          ignore (M.handle_paste overlay "0.50000000000000001");
          M.handle_key overlay M.Ctrl_n;
          M.handle_key overlay M.Ctrl_n;
          M.handle_key overlay M.Enter;
          invalid_ok && flash_clear && price_error
          && (match overlay.M.events with
              | [ event ] ->
                  event.M.decision = M.Accept
                  && event.M.content
                     = Some
                         (M.Object
                            [ ("amount", M.Int amount);
                              ("confirmed", M.Bool true);
                              ("price", M.Float 0.5);
                              ( "reference",
                                M.Int "1000000000000000129" ) ])
                  && event.M.meta = None
              | _ -> false) );
    ( "mcp horizontal keys move select fields",
      match
        form "Choose values"
          [ ("first", bool_schema ~title:"First" ());
            ("second", bool_schema ~title:"Second" ()) ]
          [ "first"; "second" ]
      with
      | None -> false
      | Some req ->
          let overlay = M.create ~accept_keymap_cleared:true req in
          let start = overlay.M.current_idx = 0 in
          M.handle_key overlay M.Ctrl_l;
          let moved = overlay.M.current_idx = 1 in
          M.handle_key overlay M.Ctrl_h;
          start && moved && overlay.M.current_idx = 0
          && List.for_all
               (fun tip -> not (contains tip "submit"))
               (M.footer_tips overlay) );
    ( "mcp switching clears length validation flash",
      match
        form "Two fields"
          [ ("a", M.P_string { title = None; description = None });
            ("b", M.P_string { title = None; description = None }) ]
          [ "a"; "b" ]
      with
      | None -> false
      | Some req ->
          let overlay = M.create req in
          ignore
            (M.handle_paste overlay
               (String.make (M.max_user_input_text_chars + 1) 'x'));
          M.handle_key overlay M.Enter;
          let flash = M.next_frame_delay overlay <> None in
          M.handle_key overlay M.Ctrl_n;
          flash && M.next_frame_delay overlay = None
          && (match M.current_answer overlay with
              | Some answer -> answer.M.draft = ""
              | None -> false) );
    ( "mcp text fields chord context and submit binding",
      match
        form "Enter a name"
          [ ( "name",
              M.P_string
                { title = Some "Name"; description = None } ) ]
          [ "name" ]
      with
      | None -> false
      | Some req ->
          let overlay =
            M.create ~submit_keys:[ "ctrl-x enter" ]
              ~submit_hint_cleared:true req
          in
          List.mem "composer" (M.keymap_contexts overlay)
          && List.for_all
               (fun tip -> not (contains tip "submit"))
               (M.footer_tips overlay) );
    ( "mcp session choice persist meta",
      match
        empty_form
          ~meta:(tool_approval_meta [ "session"; "always" ])
          "Allow this request?"
      with
      | None -> false
      | Some req ->
          let overlay = M.create req in
          (match M.current_answer overlay with
           | Some answer -> answer.M.selected_idx <- Some 1
           | None -> ());
          M.select_current_option overlay true;
          M.submit_answers overlay;
          (match overlay.M.events with
           | [ event ] ->
               event.M.decision = M.Accept && event.M.content = None
               && event.M.meta
                  = Some (M.Object [ ("persist", M.String "session") ])
           | _ -> false) );
    ( "mcp always choice persist meta",
      match
        empty_form
          ~meta:(tool_approval_meta [ "session"; "always" ])
          "Allow this request?"
      with
      | None -> false
      | Some req ->
          let overlay = M.create req in
          (match M.current_answer overlay with
           | Some answer -> answer.M.selected_idx <- Some 2
           | None -> ());
          M.select_current_option overlay true;
          M.submit_answers overlay;
          (match overlay.M.events with
           | [ event ] ->
               event.M.decision = M.Accept && event.M.content = None
               && event.M.meta
                  = Some (M.Object [ ("persist", M.String "always") ])
           | _ -> false) );
    ( "mcp ctrl-c cancels",
      match
        form "Allow this request?"
          [ ( "confirmed",
              bool_schema ~title:"Confirm"
                ~description:"Approve the pending action." () ) ]
          [ "confirmed" ]
      with
      | None -> false
      | Some req ->
          let overlay = M.create req in
          M.on_ctrl_c overlay = `Handled
          && (match overlay.M.events with
              | [ event ] ->
                  event.M.decision = M.Cancel
                  && event.M.content = None && event.M.meta = None
              | _ -> false) );
    ( "mcp queues fifo",
      let make message =
        form message
          [ ("confirmed", bool_schema ~title:"Confirm" ()) ]
          []
      in
      match (make "First", make "Second", make "Third") with
      | Some first, Some second, Some third ->
          let overlay = M.create first in
          M.try_consume overlay second;
          M.try_consume overlay third;
          M.handle_key overlay M.F6;
          let declined =
            match overlay.M.events with
            | [ event ] ->
                event.M.decision = M.Decline && event.M.content = None
            | _ -> false
          in
          let second_shown = overlay.M.request.M.message = "Second" in
          M.select_current_option overlay true;
          M.submit_answers overlay;
          declined && second_shown
          && overlay.M.request.M.message = "Third"
      | _ -> false );
    ( "mcp resolved dismisses without events",
      let make id message =
        M.request_of_form ~server_name:"server-1" ~request_id:id
          ~message
          ~schema:
            { M.properties =
                [ ("confirmed", bool_schema ~title:"Confirm" ()) ];
              required = [] }
          ~meta:None ()
      in
      match (make "request-1" "First", make "request-2" "Second") with
      | Some first, Some second ->
          let overlay = M.create first in
          M.try_consume overlay second;
          M.dismiss_resolved overlay ~server_name:"server-1"
            ~request_id:"request-1"
          && overlay.M.request.M.message = "Second"
          && overlay.M.events = []
          && M.dismiss_resolved overlay ~server_name:"server-1"
               ~request_id:"request-2"
          && M.is_complete overlay && overlay.M.events = []
      | _ -> false );
    ( "mcp consent ambiguous binding cannot accept",
      let cyrillic_es = "\xd1\x81" in
      Result.is_error (M.validate_submit_binding ("ctrl-" ^ cyrillic_es))
      && Result.is_ok (M.validate_submit_binding "alt-y")
      &&
      match
        form "Enter a name"
          [ ("name", M.P_string { title = None; description = None }) ]
          [ "name" ]
      with
      | None -> false
      | Some req ->
          let overlay = M.create ~submit_keys:[ "alt-y" ] req in
          ignore (M.handle_paste overlay "Alice");
          let context =
            List.mem "composer" (M.keymap_contexts overlay)
          in
          M.handle_key overlay M.Ctrl_ambiguous;
          let not_accepted =
            (not (M.is_complete overlay)) && overlay.M.events = []
          in
          M.handle_key overlay M.Alt_y;
          context && not_accepted && M.is_complete overlay
          && (match overlay.M.events with
              | [ event ] ->
                  event.M.decision = M.Accept
                  && event.M.content
                     = Some (M.Object [ ("name", M.String "Alice") ])
              | _ -> false) ) ]

(* ---- bottom_pane/request_user_input/mod.rs (34) ---- *)

module R = Codex_request_user_input_overlay
module E = Codex_elicitation_surface

let question_options ?(is_other = false) id =
  { E.question_id = id;
    question_header = id;
    question_text = "Pick one";
    question_is_other = is_other;
    question_is_secret = false;
    question_options =
      List.map
        (fun label ->
          { E.option_label = label; option_description = "" })
        [ "Option 1"; "Option 2"; "Option 3" ] }

let question_free id =
  { E.question_id = id;
    question_header = id;
    question_text = "Share details.";
    question_is_other = false;
    question_is_secret = false;
    question_options = [] }

let request ?(blocking = true) id questions =
  { R.request_id = id; questions; is_blocking = blocking }

let answer_of overlay question_id =
  match overlay.R.events with
  | [ R.Answer (_, answers) ] -> List.assoc_opt question_id answers
  | _ -> None

let request_pins =
  [ ( "rui queued fifo",
      let overlay =
        R.create (request "turn-1" [ question_options "q1" ])
      in
      R.try_consume overlay (request "turn-2" [ question_options "q2" ]);
      R.try_consume overlay (request "turn-3" [ question_options "q3" ]);
      R.submit_answers overlay;
      let second = overlay.R.request.R.request_id = "turn-2" in
      R.submit_answers overlay;
      second && overlay.R.request.R.request_id = "turn-3" );
    ( "rui interrupt discards queue",
      let overlay =
        R.create (request "turn-1" [ question_options "q1" ])
      in
      R.try_consume overlay (request "call-2" [ question_options "q2" ]);
      R.try_consume overlay (request "call-3" [ question_options "q3" ]);
      R.handle_key overlay R.Esc;
      R.is_complete overlay && overlay.R.events = [ R.Interrupt ] );
    ( "rui auto resolution absent no timer",
      let overlay =
        R.create (request "turn-1" [ question_options "q1" ])
      in
      R.auto_resolution_timing_at overlay 0 = R.Disabled
      && R.auto_resolution_next_frame_delay_at overlay 0 = None
      && R.auto_resolution_countdown_text_at overlay 0 = None );
    ( "rui auto resolution expiry empty answer",
      let overlay =
        R.create ~started_at_ms:0
          (request ~blocking:false "turn-1" [ question_options "q1" ])
      in
      R.pre_draw_tick_at overlay 120_000
      && R.is_complete overlay
      && overlay.R.events = [ R.Answer ("turn-1", []) ] );
    ( "rui resolved dismisses without events",
      let overlay =
        R.create (request "call-1" [ question_options "q1" ])
      in
      R.dismiss_resolved overlay "call-1"
      && R.is_complete overlay && overlay.R.events = [] );
    ( "rui resolved current advances same turn",
      let overlay =
        R.create (request "call-1" [ question_free "q1" ])
      in
      R.try_consume overlay (request "call-2" [ question_free "q2" ]);
      String.iter
        (fun c -> R.handle_key overlay (R.Char_key c))
        "private answer";
      R.dismiss_resolved overlay "call-1"
      && R.composer_text overlay = ""
      && (not (R.is_complete overlay))
      && overlay.R.request.R.request_id = "call-2"
      && overlay.R.events = [] );
    ( "rui resolved queued removes only that",
      let overlay =
        R.create (request "call-1" [ question_options "q1" ])
      in
      R.try_consume overlay (request "call-2" [ question_options "q2" ]);
      R.try_consume overlay (request "call-3" [ question_options "q3" ]);
      let dismissed = R.dismiss_resolved overlay "call-2" in
      let current = overlay.R.request.R.request_id = "call-1" in
      let silent = overlay.R.events = [] in
      R.submit_answers overlay;
      dismissed && current && silent
      && overlay.R.request.R.request_id = "call-3"
      && List.length overlay.R.events = 1 );
    ( "rui options submit empty unanswered",
      let overlay =
        R.create (request "turn-1" [ question_options "q1" ])
      in
      R.submit_answers overlay;
      answer_of overlay "q1" = Some [] );
    ( "rui enter commits default last",
      let overlay =
        R.create (request "turn-1" [ question_options "q1" ])
      in
      R.handle_key overlay R.Enter;
      answer_of overlay "q1" = Some [ "Option 1" ] );
    ( "rui enter commits default non-last",
      let overlay =
        R.create
          (request "turn-1"
             [ question_options "q1"; question_options "q2" ])
      in
      R.handle_key overlay R.Enter;
      let advanced =
        R.current_index overlay = 1 && overlay.R.events = []
        && (match overlay.R.answers with
            | first :: _ ->
                first.R.committed && first.R.selected_idx = Some 0
            | [] -> false)
      in
      R.handle_key overlay R.Enter;
      advanced
      && (match overlay.R.events with
          | [ R.Answer (_, answers) ] ->
              answers
              = [ ("q1", [ "Option 1" ]); ("q2", [ "Option 1" ]) ]
          | _ -> false) );
    ( "rui vim keys move selection",
      let overlay =
        R.create (request "turn-1" [ question_options "q1" ])
      in
      let selected () =
        Option.bind (R.current_answer overlay) (fun a ->
            a.R.selected_idx)
      in
      let start = selected () = Some 0 in
      R.handle_key overlay (R.Char_key 'j');
      let down = selected () = Some 1 in
      R.handle_key overlay (R.Char_key 'k');
      start && down && selected () = Some 0 );
    ( "rui typing options does not open notes",
      let overlay =
        R.create
          (request "turn-1"
             [ question_options "q1"; question_options "q2" ])
      in
      R.handle_key overlay (R.Char_key 'x');
      R.current_index overlay = 0
      && (not (R.notes_ui_visible overlay))
      && overlay.R.focus = R.Options && R.composer_text overlay = "" );
    ( "rui h l move questions",
      let overlay =
        R.create
          (request "turn-1"
             [ question_options "q1"; question_options "q2" ])
      in
      R.handle_key overlay (R.Char_key 'l');
      let next = R.current_index overlay = 1 in
      R.handle_key overlay (R.Char_key 'h');
      next && R.current_index overlay = 0 );
    ( "rui left right move questions",
      let overlay =
        R.create
          (request "turn-1"
             [ question_options "q1"; question_options "q2" ])
      in
      R.handle_key overlay R.Right;
      let next = R.current_index overlay = 1 in
      R.handle_key overlay R.Left;
      next && R.current_index overlay = 0 );
    ( "rui tab opens notes",
      let overlay =
        R.create (request "turn-1" [ question_options "q1" ])
      in
      (match R.current_answer overlay with
       | Some a -> a.R.selected_idx <- Some 1
       | None -> ());
      let hidden = not (R.notes_ui_visible overlay) in
      R.handle_key overlay R.Tab;
      hidden && R.notes_ui_visible overlay
      && overlay.R.focus = R.Notes );
    ( "rui esc notes without options interrupts",
      let overlay = R.create (request "turn-1" [ question_free "q1" ]) in
      R.handle_key overlay R.Esc;
      R.is_complete overlay && overlay.R.events = [ R.Interrupt ] );
    ( "rui esc options interrupts",
      let overlay =
        R.create (request "turn-1" [ question_options "q1" ])
      in
      R.handle_key overlay R.Esc;
      R.is_complete overlay && overlay.R.events = [ R.Interrupt ] );
    ( "rui esc notes clears and hides",
      let overlay =
        R.create (request "turn-1" [ question_options "q1" ])
      in
      (match R.current_answer overlay with
       | Some a ->
           a.R.selected_idx <- Some 0;
           a.R.committed <- true
       | None -> ());
      R.handle_key overlay R.Tab;
      R.handle_key overlay R.Esc;
      (not (R.is_complete overlay))
      && overlay.R.focus = R.Options
      && (not (R.notes_ui_visible overlay))
      && R.composer_text overlay = ""
      && (match R.current_answer overlay with
          | Some a ->
              a.R.draft = "" && a.R.selected_idx = Some 0
              && not a.R.committed
          | None -> false)
      && overlay.R.events = [] );
    ( "rui esc notes with text clears",
      let overlay =
        R.create (request "turn-1" [ question_options "q1" ])
      in
      (match R.current_answer overlay with
       | Some a ->
           a.R.selected_idx <- Some 0;
           a.R.committed <- true
       | None -> ());
      R.handle_key overlay R.Tab;
      R.handle_key overlay (R.Char_key 'a');
      R.handle_key overlay R.Esc;
      (not (R.is_complete overlay))
      && (not (R.notes_ui_visible overlay))
      && R.composer_text overlay = ""
      && (match R.current_answer overlay with
          | Some a -> a.R.selected_idx = Some 0 && not a.R.committed
          | None -> false)
      && overlay.R.events = [] );
    ( "rui esc drops committed answers",
      let overlay =
        R.create
          (request "turn-1"
             [ question_options "q1"; question_free "q2" ])
      in
      R.handle_key overlay R.Enter;
      let silent = overlay.R.events = [] in
      R.handle_key overlay R.Esc;
      silent && overlay.R.events = [ R.Interrupt ] );
    ( "rui backspace options clears selection",
      let overlay =
        R.create (request "turn-1" [ question_options "q1" ])
      in
      (match R.current_answer overlay with
       | Some a -> a.R.selected_idx <- Some 1
       | None -> ());
      R.handle_key overlay R.Backspace;
      (match R.current_answer overlay with
       | Some a -> a.R.selected_idx = None
       | None -> false)
      && (not (R.notes_ui_visible overlay))
      && overlay.R.events = [] );
    ( "rui backspace empty notes closes",
      let overlay =
        R.create (request "turn-1" [ question_options "q1" ])
      in
      (match R.current_answer overlay with
       | Some a -> a.R.selected_idx <- Some 0
       | None -> ());
      R.handle_key overlay R.Tab;
      let open_ =
        overlay.R.focus = R.Notes && R.notes_ui_visible overlay
      in
      R.handle_key overlay R.Backspace;
      open_ && overlay.R.focus = R.Options
      && (not (R.notes_ui_visible overlay))
      && (match R.current_answer overlay with
          | Some a -> a.R.selected_idx = Some 0
          | None -> false)
      && overlay.R.events = [] );
    ( "rui tab notes clears and hides",
      let overlay =
        R.create (request "turn-1" [ question_options "q1" ])
      in
      (match R.current_answer overlay with
       | Some a -> a.R.selected_idx <- Some 0
       | None -> ());
      R.handle_key overlay R.Tab;
      R.set_draft overlay "Some notes";
      R.handle_key overlay R.Tab;
      overlay.R.focus = R.Options
      && (not (R.notes_ui_visible overlay))
      && R.composer_text overlay = ""
      && (match R.current_answer overlay with
          | Some a -> a.R.draft = "" && a.R.selected_idx = Some 0
          | None -> false)
      && overlay.R.events = [] );
    ( "rui switching to options resets notes focus",
      let overlay =
        R.create
          (request "turn-1"
             [ question_free "q1"; question_options "q2" ])
      in
      let notes = overlay.R.focus = R.Notes in
      R.move_question overlay true;
      notes && overlay.R.focus = R.Options
      && not (R.notes_ui_visible overlay) );
    ( "rui skipped count unanswered",
      let overlay =
        R.create (request "turn-1" [ question_options "q1" ])
      in
      R.unanswered_count overlay = 1 );
    ( "rui highlighted unanswered",
      let overlay =
        R.create (request "turn-1" [ question_options "q1" ])
      in
      (match R.current_answer overlay with
       | Some a -> a.R.selected_idx <- Some 0
       | None -> ());
      R.unanswered_count overlay = 1 );
    ( "rui freeform enter text marks answered",
      let overlay =
        R.create
          (request "turn-1" [ question_free "q1"; question_free "q2" ])
      in
      R.set_draft overlay "Draft";
      let before = R.unanswered_count overlay = 2 in
      R.handle_key overlay R.Enter;
      before
      && (match overlay.R.answers with
          | first :: _ -> first.R.committed
          | [] -> false)
      && R.unanswered_count overlay = 1 );
    ( "rui freeform enter empty unanswered",
      let overlay =
        R.create
          (request "turn-1" [ question_free "q1"; question_free "q2" ])
      in
      R.handle_key overlay R.Enter;
      (match overlay.R.answers with
       | first :: _ -> not first.R.committed
       | [] -> false)
      && R.unanswered_count overlay = 2 );
    ( "rui freeform submit empty",
      let overlay = R.create (request "turn-1" [ question_free "q1" ]) in
      R.submit_answers overlay;
      answer_of overlay "q1" = Some [] );
    ( "rui freeform draft not submitted without enter",
      let overlay = R.create (request "turn-1" [ question_free "q1" ]) in
      R.set_draft overlay "Draft text";
      R.submit_answers overlay;
      answer_of overlay "q1" = Some [] );
    ( "rui freeform commit resets when draft changes",
      let overlay =
        R.create
          (request "turn-1" [ question_free "q1"; question_free "q2" ])
      in
      R.set_draft overlay "Committed";
      R.handle_key overlay R.Enter;
      let committed =
        match overlay.R.answers with
        | first :: _ -> first.R.committed
        | [] -> false
      in
      R.move_question overlay false;
      R.set_draft overlay "Edited";
      R.move_question overlay true;
      let reset =
        match overlay.R.answers with
        | first :: _ -> not first.R.committed
        | [] -> false
      in
      R.submit_answers overlay;
      committed && reset
      && (match overlay.R.events with
          | [ R.Answer (_, answers) ] ->
              List.assoc_opt "q1" answers = Some []
          | _ -> false) );
    ( "rui notes captured for selected option",
      let overlay =
        R.create (request "turn-1" [ question_options "q1" ])
      in
      (match R.current_answer overlay with
       | Some a ->
           a.R.selected_idx <- Some 1;
           a.R.draft <- "Notes for option 2";
           a.R.committed <- true
       | None -> ());
      R.submit_answers overlay;
      answer_of overlay "q1"
      = Some [ "Option 2"; "user_note: Notes for option 2" ] );
    ( "rui notes submission commits selected",
      let overlay =
        R.create
          (request "turn-1"
             [ question_options "q1"; question_options "q2" ])
      in
      R.handle_key overlay R.Down;
      R.handle_key overlay R.Tab;
      R.set_draft overlay "Notes";
      R.handle_key overlay R.Enter;
      R.current_index overlay = 1
      && (match overlay.R.answers with
          | first :: _ ->
              first.R.selected_idx = Some 1 && first.R.committed
          | [] -> false) );
    ( "rui is other adds none of the above",
      let question = question_options ~is_other:true "q1" in
      let rows = R.option_rows question in
      let overlay = R.create (request "turn-1" [ question ]) in
      (match R.current_answer overlay with
       | Some a ->
           a.R.selected_idx <- Some (List.length rows - 1);
           a.R.draft <- "Custom answer";
           a.R.committed <- true
       | None -> ());
      R.submit_answers overlay;
      (match List.rev rows with
       | last :: _ ->
           last.E.option_label = "None of the above"
           && last.E.option_description
              = "Optionally, add details in notes (tab)"
       | [] -> false)
      && answer_of overlay "q1"
         = Some [ "None of the above"; "user_note: Custom answer" ] ) ]

(* ---- status_line_setup.rs (11) + title_setup.rs (11) ---- *)

module S = Codex_statusline

let status_variant id =
  Option.map (fun i -> i.S.status_variant) (S.status_item_of_id id)

let status_canonical variant =
  List.find_opt (fun i -> i.S.status_variant = variant) S.status_items
  |> Option.map (fun i -> i.S.status_id)

let title_variant id =
  Option.map (fun i -> i.S.variant) (S.title_item_of_id id)

let title_canonical variant =
  List.find_opt (fun i -> i.S.variant = variant) S.title_items
  |> Option.map (fun i -> i.S.id)

let status_title_pins =
  [ ( "status configured aliases first position",
      S.picker_enabled_ids
        [ "project"; "model-name"; "project-name"; "invalid" ]
      = [ "project-name"; "model" ] );
    ( "status context used legacy id",
      status_canonical "ContextUsed" = Some "context-used"
      && status_variant "context-used" = Some "ContextUsed"
      && status_variant "context-usage" = Some "ContextUsed" );
    ( "status context remaining selectable",
      status_variant "context-remaining" = Some "ContextRemaining"
      && status_canonical "ContextRemaining"
         = Some "context-remaining" );
    ( "status thread usage independently selectable",
      status_variant "thread-credits" = Some "ThreadCredits"
      && status_variant "estimated-thread-cost"
         = Some "EstimatedThreadCost" );
    ( "status project name canonical legacy",
      status_canonical "ProjectRoot" = Some "project-name"
      && status_variant "project-name" = Some "ProjectRoot"
      && status_variant "project" = Some "ProjectRoot"
      && status_variant "project-root" = Some "ProjectRoot" );
    ( "status model canonical legacy",
      status_canonical "ModelName" = Some "model"
      && status_variant "model" = Some "ModelName"
      && status_variant "model-name" = Some "ModelName" );
    ( "status reasoning selectable",
      status_canonical "Reasoning" = Some "reasoning"
      && status_variant "reasoning" = Some "Reasoning" );
    ( "status run state canonical legacy",
      status_canonical "Status" = Some "run-state"
      && status_variant "run-state" = Some "Status"
      && status_variant "status" = Some "Status" );
    ( "status git summary selectable",
      status_variant "pull-request-number"
      = Some "PullRequestNumber"
      && status_variant "branch-changes" = Some "BranchChanges" );
    ( "status parse title only variants",
      List.map status_variant [ "run-state"; "task-progress" ]
      = [ Some "Status"; Some "TaskProgress" ] );
    ( "status preview placeholders",
      S.preview_status_line
        [ ("ModelName", "gpt-5"); ("ThreadTitle", "Roadmap cleanup") ]
        [ "ModelName"; "GitBranch"; "ThreadTitle" ]
      = "gpt-5 \xc2\xb7 feat/awesome-feature \xc2\xb7 Roadmap cleanup" );
    ( "title parse preserves order",
      Option.map
        (List.map (fun i -> i.S.variant))
        (S.parse_terminal_title_items
           [ "project-name"; "activity"; "run-state"; "thread-title" ])
      = Some [ "Project"; "Spinner"; "Status"; "Thread" ] );
    ( "title parse rejects invalid",
      S.parse_terminal_title_items [ "project"; "not-a-title-item" ]
      = None );
    ( "title activity canonical spinner legacy",
      title_canonical "Spinner" = Some "activity"
      && title_variant "activity" = Some "Spinner"
      && title_variant "spinner" = Some "Spinner" );
    ( "title project canonical legacy",
      title_canonical "Project" = Some "project-name"
      && title_variant "project-name" = Some "Project"
      && title_variant "project" = Some "Project" );
    ( "title thread canonical legacy",
      title_canonical "Thread" = Some "thread-title"
      && title_variant "thread-title" = Some "Thread"
      && title_variant "thread" = Some "Thread" );
    ( "title model canonical legacy",
      title_canonical "Model" = Some "model"
      && title_variant "model" = Some "Model"
      && title_variant "model-name" = Some "Model" );
    ( "title run state canonical legacy",
      title_canonical "Status" = Some "run-state"
      && title_variant "run-state" = Some "Status"
      && title_variant "status" = Some "Status" );
    ( "title model with reasoning distinct",
      title_canonical "ModelWithReasoning"
      = Some "model-with-reasoning"
      && title_variant "model-with-reasoning"
         = Some "ModelWithReasoning" );
    ( "title reasoning selectable",
      title_canonical "Reasoning" = Some "reasoning"
      && title_variant "reasoning" = Some "Reasoning" );
    ( "title thread usage independently selectable",
      title_variant "thread-credits" = Some "ThreadCredits"
      && title_variant "estimated-thread-cost"
         = Some "EstimatedThreadCost" );
    ( "title parse kebab variants",
      Option.map
        (List.map (fun i -> i.S.variant))
        (S.parse_terminal_title_items
           [ "app-name"; "context-remaining"; "context-used";
             "five-hour-limit"; "git-branch"; "activity";
             "current-dir"; "project-name"; "model";
             "model-with-reasoning"; "reasoning"; "weekly-limit";
             "codex-version"; "used-tokens"; "total-input-tokens";
             "total-output-tokens"; "thread-credits";
             "estimated-thread-cost"; "session-id"; "fast-mode" ])
      = Some
          [ "AppName"; "ContextRemaining"; "ContextUsed";
            "FiveHourLimit"; "GitBranch"; "Spinner"; "CurrentDir";
            "Project"; "Model"; "ModelWithReasoning"; "Reasoning";
            "WeeklyLimit"; "CodexVersion"; "UsedTokens";
            "TotalInputTokens"; "TotalOutputTokens"; "ThreadCredits";
            "EstimatedThreadCost"; "SessionId"; "FastMode" ] ) ]

(* ---- list_selection_view.rs (11) ---- *)

module L = Codex_list_selection_surface

let list_view ?(searchable = false) ?tabs ?initial_tab_id ?on_cancel
    ?on_selection_changed ?initial_selected_idx items =
  L.list_selection_view_new
    { L.selection_view_params_default with
      L.items;
      is_searchable = searchable;
      tabs = Option.value tabs ~default:[];
      initial_tab_id;
      on_cancel;
      on_selection_changed;
      initial_selected_idx }
    L.list_keymap_default

let key code = L.key_event_of_code code

let char_key c =
  { L.code = String.make 1 c; char = Some c; ctrl = false; alt = false }

let ctrl_key c =
  { L.code = "ctrl+" ^ String.make 1 c;
    char = Some c;
    ctrl = true;
    alt = false }

let list_pins =
  [ ( "list paste appends search filters",
      let item name search =
        { (L.selection_item_default name) with
          L.search_value = Some search }
      in
      let view =
        list_view ~searchable:true
          [ item "main -> feature/other" "feature/other";
            item "main -> feature/paste-support"
              "feature/paste-support" ]
      in
      L.handle_key_event view (char_key 'f');
      L.handle_paste view "eature/paste-support\n"
      && view.L.search_query = "feature/paste-support"
      && view.L.filtered_indices = [ 1 ]
      && L.selected_actual_idx view = Some 1 );
    ( "list whitespace paste ignored",
      let view =
        list_view ~searchable:true
          [ { (L.selection_item_default "main") with
              L.search_value = Some "main" } ]
      in
      (not (L.handle_paste view " \n\t "))
      && view.L.search_query = "" && view.L.filtered_indices = [ 0 ] );
    ( "list switching tabs clears search",
      let tab id label item =
        { L.tab_id = id;
          tab_label = label;
          tab_items =
            [ { (L.selection_item_default item) with
                L.dismiss_on_select = true } ];
          tab_header = [];
          tab_header_height = (fun _ -> 0) }
      in
      let view =
        list_view ~searchable:true
          ~tabs:
            [ tab "alpha" "Alpha" "Alpha Item";
              tab "beta" "Beta" "Beta Item" ]
          ~initial_tab_id:"beta" []
      in
      L.set_search_query view "beta";
      L.handle_key_event view (key "left");
      let alpha =
        L.active_tab_id view = Some "alpha" && view.L.search_query = ""
      in
      L.handle_key_event view (ctrl_key 'l');
      let beta = L.active_tab_id view = Some "beta" in
      L.handle_key_event view (ctrl_key 'h');
      alpha && beta && L.active_tab_id view = Some "alpha"
      && List.map (fun i -> i.L.name) (L.active_items view)
         = [ "Alpha Item" ] );
    ( "list space appends search not toggle",
      let view =
        list_view ~searchable:true
          [ { (L.selection_item_default "Plugin") with
              L.toggle =
                Some
                  { L.toggle_is_on = false;
                    toggle_action = (fun _ -> "toggled") } } ]
      in
      L.set_search_query view "plugin";
      L.handle_key_event view (char_key ' ');
      view.L.search_query = "plugin "
      && (match L.active_items view with
          | [ item ] -> (
              match item.L.toggle with
              | Some toggle -> not toggle.L.toggle_is_on
              | None -> false)
          | _ -> false)
      && view.L.effects = [] );
    ( "list enter no matches cancel callback",
      let view =
        list_view ~searchable:true
          ~on_cancel:(fun () -> "cancelled")
          [ { (L.selection_item_default "Read Only") with
              L.dismiss_on_select = true } ]
      in
      L.set_search_query view "no-matches";
      L.handle_key_event view (key "enter");
      L.is_complete view && view.L.effects = [ "cancelled" ] );
    ( "list move down no change no callback",
      let view =
        list_view
          ~on_selection_changed:(fun _ -> "changed")
          [ { (L.selection_item_default "Only choice") with
              L.dismiss_on_select = true } ]
      in
      view.L.effects <- [];
      L.handle_key_event view (key "down");
      view.L.effects = [] );
    ( "list disabled rows skip selection shortcuts",
      let view =
        list_view
          [ { (L.selection_item_default "Unavailable") with
              L.is_current = true; is_disabled = true };
            { (L.selection_item_default "Alpha") with
              L.dismiss_on_select = true };
            { (L.selection_item_default "Busy") with
              L.disabled_reason = Some "Try again later." };
            { (L.selection_item_default "Beta") with
              L.dismiss_on_select = true } ]
      in
      let selected = L.selected_actual_idx view = Some 1 in
      let prefixes =
        List.map (fun r -> r.L.row_prefix) (L.build_rows view)
      in
      L.handle_key_event view (char_key '2');
      selected
      && List.exists (fun p -> contains p "1.") prefixes
      && L.take_last_selected_index view = Some 3 );
    ( "list automatic shortcuts stop at nine",
      let view =
        list_view ~initial_selected_idx:8
          (List.init 10 (fun i ->
               L.selection_item_default
                 (Printf.sprintf "Row %d" (i + 1))))
      in
      let rows = L.build_rows view in
      let ninth =
        contains (List.nth rows 8).L.row_prefix "9."
      in
      let tenth =
        not (contains (List.nth rows 9).L.row_prefix "10.")
      in
      L.handle_key_event view (key "down");
      L.handle_key_event view (key "enter");
      ninth && tenth && L.take_last_selected_index view = Some 9 );
    ( "list page jump navigation keymap",
      let keymap =
        { L.list_keymap_default with
          L.page_down = [ "ctrl+d" ];
          page_up = [ "ctrl+u" ];
          jump_bottom = [ "ctrl+e" ];
          jump_top = [ "ctrl+a" ] }
      in
      let view =
        L.list_selection_view_new
          { L.selection_view_params_default with
            L.items =
              List.init 12 (fun i ->
                  L.selection_item_default
                    (Printf.sprintf "Item %d" i)) }
          keymap
      in
      L.handle_key_event view (key "pagedown");
      let unbound = L.selected_actual_idx view = Some 0 in
      L.handle_key_event view (ctrl_key 'd');
      let paged = L.selected_actual_idx view = Some 8 in
      L.handle_key_event view (ctrl_key 'u');
      let back = L.selected_actual_idx view = Some 0 in
      L.handle_key_event view (ctrl_key 'e');
      let bottom = L.selected_actual_idx view = Some 11 in
      L.handle_key_event view (ctrl_key 'a');
      unbound && paged && back && bottom
      && L.selected_actual_idx view = Some 0 );
    ( "list side layout half exact split",
      let view =
        L.list_selection_view_new
          { L.selection_view_params_default with
            L.items = [ L.selection_item_default "Item 1" ];
            side_content = L.renderable_of_lines [ "W" ];
            side_content_width = L.Half;
            side_content_min_width = 10 }
          L.list_keymap_default
      in
      L.side_layout_width view 120
      = Some ((120 - L.side_content_gap) / 2) );
    ( "list side layout half fallback narrow",
      let view =
        L.list_selection_view_new
          { L.selection_view_params_default with
            L.items = [ L.selection_item_default "Item 1" ];
            side_content = L.renderable_of_lines [ "W" ];
            side_content_width = L.Half;
            side_content_min_width = 50 }
          L.list_keymap_default
      in
      L.side_layout_width view 80 = None ) ]

(* ---- textarea.rs (10) ---- *)

module T = Codex_textarea

let textarea_pins =
  [ ( "textarea insert replace cursor text",
      let t = T.of_text "hello" in
      let t = T.insert t "!" in
      let a = t.T.text = "hello!" && t.T.cursor = 6 in
      let t = T.insert_str_at t 0 "X" in
      let b = t.T.text = "Xhello!" && t.T.cursor = 7 in
      let t = T.set_cursor t 1 in
      let t = T.insert_str_at t (String.length t.T.text) "Y" in
      let c = t.T.text = "Xhello!Y" && t.T.cursor = 1 in
      let t = T.set_cursor (T.of_text "abcd") 1 in
      let t = T.replace_range t 2 3 "Z" in
      let d = t.T.text = "abZd" && t.T.cursor = 1 in
      let t = T.set_cursor (T.of_text "abcd") 2 in
      let t = T.replace_range t 1 3 "Q" in
      let e = t.T.text = "aQd" && t.T.cursor = 2 in
      let t = T.set_cursor (T.of_text "abcd") 4 in
      let t = T.replace_range t 0 1 "AA" in
      a && b && c && d && e && t.T.text = "AAbcd" && t.T.cursor = 5 );
    ( "textarea insert str at clamps boundary",
      let t = T.insert T.empty "\xe4\xbd\xa0" in
      let t = T.set_cursor t 0 in
      let t = T.insert_str_at t 1 "A" in
      t.T.text = "A\xe4\xbd\xa0" && t.T.cursor = 1 );
    ( "textarea set text clamps cursor boundary",
      let t = T.insert T.empty "abcd" in
      let t = T.set_cursor t 1 in
      let t = T.set_text_clearing_elements t "\xe4\xbd\xa0" in
      let clamped = t.T.cursor = 0 in
      let t = T.insert t "a" in
      clamped && t.T.text = "a\xe4\xbd\xa0" );
    ( "textarea delete backward forward edges",
      let t = T.set_cursor (T.of_text "abc") 1 in
      let t = T.delete_backward t in
      let a = t.T.text = "bc" && t.T.cursor = 0 in
      let t = T.delete_backward (T.set_cursor t 0) in
      let b = t.T.text = "bc" && t.T.cursor = 0 in
      let t = T.delete_forward (T.set_cursor t 1) in
      let c = t.T.text = "b" && t.T.cursor = 1 in
      let t = T.delete_forward (T.set_cursor t (String.length t.T.text)) in
      a && b && c && t.T.text = "b" );
    ( "textarea yank restores last kill",
      let t = T.kill_line_end (T.set_cursor (T.of_text "hello") 0) in
      let a = t.T.text = "" && t.T.cursor = 0 in
      let t = T.yank t in
      let b = t.T.text = "hello" && t.T.cursor = 5 in
      let t =
        T.delete_backward_word
          (T.set_cursor (T.of_text "hello world") 11)
      in
      let c = t.T.text = "hello " && t.T.cursor = 6 in
      let t = T.yank t in
      let d = t.T.text = "hello world" && t.T.cursor = 11 in
      let t = T.kill_line_start (T.set_cursor (T.of_text "hello") 5) in
      let t = T.yank t in
      a && b && c && d && t.T.text = "hello" && t.T.cursor = 5 );
    ( "textarea kill buffer persists set text",
      let t =
        T.kill_line_end (T.set_cursor (T.of_text "restore me") 0)
      in
      let empty = t.T.text = "" in
      let t = T.set_text_clearing_elements t "/diff" in
      let t = T.set_text_clearing_elements t "" in
      let t = T.yank t in
      empty && t.T.text = "restore me"
      && t.T.cursor = String.length "restore me" );
    ( "textarea cursor graphemes",
      let text = "a\xf0\x9f\x91\x8db" in
      let t = T.set_cursor (T.of_text text) (String.length text) in
      let t1 = T.move_left t in
      let t2 = T.move_left t1 in
      let t3 = T.move_left t2 in
      t1.T.cursor < String.length text
      && t2.T.cursor < t1.T.cursor && t3.T.cursor < t2.T.cursor
      && (T.move_right (T.move_right (T.move_right t3))).T.cursor
         = String.length text );
    ( "textarea vertical movement bounds",
      let t =
        T.set_cursor (T.of_text "short\nloooooooooong\nmid") 11
      in
      let t = T.move_up t in
      let a = t.T.cursor = 5 in
      let t = T.move_up t in
      let b = t.T.cursor = 0 in
      let t = T.move_down t in
      let c = t.T.cursor >= 6 in
      let t = T.move_down t in
      let d = t.T.cursor >= 20 && t.T.cursor <= 23 in
      let t = T.move_down t in
      a && b && c && d && t.T.cursor = String.length t.T.text );
    ( "textarea home end emacs variants",
      let t = T.set_cursor (T.of_text "one\ntwo\nthree") 5 in
      let t = T.move_line_start_or_up t false in
      let a = t.T.cursor = 4 in
      let t = T.move_line_start_or_up t true in
      let b = t.T.cursor = 0 in
      let t = T.move_line_end_or_down t false in
      let c = t.T.cursor = 3 in
      let t = T.move_line_end_or_down t true in
      a && b && c && t.T.cursor = 7 );
    ( "textarea word navigation helpers",
      let t = T.of_text "  alpha  beta   gamma" in
      let t = T.set_cursor t 7 in
      let a = T.beginning_of_previous_word t = 2 in
      let t = T.set_cursor t 9 in
      let b = T.end_of_next_word t = 13 in
      let t = T.set_cursor t (String.length t.T.text) in
      a && b && T.end_of_next_word t = String.length t.T.text ) ]

(* ---- multi_select_picker (3), mentions search_catalog
   (3), user_verification (3), warnings_view (3),
   pending_thread_approvals (1) ---- *)

module P = Codex_multi_select_picker_surface

let picker_of items =
  { P.items;
    state = { P.selected_idx = Some 0; scroll_top = 0 };
    complete = false;
    search_query = "";
    filtered_indices = List.mapi (fun i _ -> i) items;
    ordering_enabled = true;
    require_selection = false;
    accepts_input_when_disconnected_flag = false;
    preview_builder = None;
    preview_line = None;
    on_change = None;
    on_confirm = None;
    on_cancel = None }

let picker_item id orderable section_break_after =
  { P.multi_select_item_default with
    P.id; name = id; orderable; section_break_after }

let ids picker = List.map (fun i -> i.P.id) picker.P.items

let misc_pins =
  [ ( "multi non orderable cannot move or crossed",
      let picker =
        picker_of
          [ picker_item "theme-colors" false true;
            picker_item "model" true false;
            picker_item "branch" true false ]
      in
      let disconnected =
        not (P.accepts_input_when_disconnected picker)
      in
      let picker =
        P.move_selected_item picker P.Direction_down ~sender:"test"
          ~match_item_fn:(fun _ _ _ -> None)
      in
      let a = ids picker = [ "theme-colors"; "model"; "branch" ] in
      let picker =
        { picker with
          P.state = { picker.P.state with P.selected_idx = Some 1 } }
      in
      let picker =
        P.move_selected_item picker P.Direction_up ~sender:"test"
          ~match_item_fn:(fun _ _ _ -> None)
      in
      disconnected && a
      && ids picker = [ "theme-colors"; "model"; "branch" ] );
    ( "multi horizontal keys reorder orderable",
      let picker =
        picker_of
          [ picker_item "model" true false;
            picker_item "branch" true false ]
      in
      (* ctrl-l = move down, ctrl-h = move up in the
         horizontal list keymap *)
      let picker =
        P.move_selected_item picker P.Direction_down ~sender:"test"
          ~match_item_fn:(fun _ _ _ -> None)
      in
      let swapped = ids picker = [ "branch"; "model" ] in
      let picker =
        P.move_selected_item picker P.Direction_up ~sender:"test"
          ~match_item_fn:(fun _ _ _ -> None)
      in
      swapped && ids picker = [ "model"; "branch" ] );
    ( "multi section break separator row",
      let picker =
        picker_of
          [ picker_item "theme-colors" false true;
            picker_item "model" true false ]
      in
      let rows = P.build_rows picker in
      List.map (fun r -> r.P.row_name) rows.P.rows
      = [ "\xe2\x80\xba [ ] theme-colors"; P.section_break_row;
          "  [ ] model" ]
      && rows.P.state.P.selected_idx = Some 0 );
    ( "mentions plugin name display segments",
      let name =
        Codex_composer_reconnect_mentions_surface.plugin_mention_name
          ~is_common_env_var:
            Codex_composer_completion_paste.is_common_env_var
      in
      name "mcp-search" "MCP Search" = "MCP-Search"
      && name "google_calendar" "Google Calendar" = "Google_Calendar"
      && name "app-6a6b12e06c5c8191ac5d5252fa5f92c8"
           "app_6a6b12e06c5c8191ac5d5252fa5f92c8"
         = "app-6a6b12e06c5c8191ac5d5252fa5f92c8" );
    ( "mentions generated app bounded display names",
      let name =
        Codex_composer_reconnect_mentions_surface.plugin_mention_name
          ~is_common_env_var:
            Codex_composer_completion_paste.is_common_env_var
      in
      let plugin = "app-6a6b12e06c5c8191ac5d5252fa5f92c8" in
      List.for_all
        (fun display -> name plugin display = display)
        [ "Postman"; "foo-bar_baz"; String.make 64 'a' ]
      && List.for_all
           (fun display ->
             name plugin display
             = "App-6a6b12e06c5c8191ac5d5252fa5f92c8")
           [ ""; "Foo Bar"; "Caf\xc3\xa9"; "PATH";
             "XDG_CONFIG_HOME"; String.make 65 'a' ] );
    ( "mentions plugin name title case fallback",
      let name =
        Codex_composer_reconnect_mentions_surface.plugin_mention_name
          ~is_common_env_var:
            Codex_composer_completion_paste.is_common_env_var
      in
      name "sample" "Sample Plugin" = "Sample"
      && name "browser-use" "Browser Use" = "Browser-Use"
      && List.for_all
           (fun (plugin, expected) -> name plugin "Vault" = expected)
           [ ("1vault", "1vault");
             ("app-short", "App-Short");
             ( "app-6a6b12e06c5c8191ac5d5252fa5f92cg",
               "App-6a6b12e06c5c8191ac5d5252fa5f92cg" );
             ( "app-6A6B12E06C5C8191AC5D5252FA5F92C8",
               "App-6A6B12E06C5C8191AC5D5252FA5F92C8" ) ] );
    ( "verification cancellation before and during",
      List.for_all
        (fun state ->
          List.for_all
            (fun cancel_key ->
              let view =
                Codex_user_verification_view.create
                  ~cancel_keys:
                    (if cancel_key = "x" then [ "esc"; "x" ]
                     else [ "esc"; "c" ])
                  ~server_name:"deployments" ~request_id:"12"
                  ~description:"Verify" ()
              in
              view.Codex_user_verification_view.state <- state;
              Codex_user_verification_view.handle_key view cancel_key;
              view.Codex_user_verification_view.events
              = [ Codex_user_verification_view.Decision
                    Codex_user_verification_view.Cancel ]
              && Codex_user_verification_view.completion view
                 = Some `Cancelled)
            [ "esc"; "c"; "x" ])
        [ Codex_user_verification_view.Prompt;
          Codex_user_verification_view.Waiting ] );
    ( "verification resolved dismisses matching waiting",
      let view =
        Codex_user_verification_view.create ~server_name:"deployments"
          ~request_id:"12" ~description:"Verify" ()
      in
      view.Codex_user_verification_view.state <-
        Codex_user_verification_view.Waiting;
      (not
         (Codex_user_verification_view.dismiss_resolved view
            ~server_name:"other" ~request_id:"12"))
      && Codex_user_verification_view.dismiss_resolved view
           ~server_name:"deployments" ~request_id:"12"
      && Codex_user_verification_view.is_complete view );
    ( "verification fullscreen before and during",
      List.for_all
        (fun state ->
          let view =
            Codex_user_verification_view.create
              ~fullscreen_keys:[ "ctrl+v" ] ~server_name:"deployments"
              ~request_id:"12" ~description:"Verify this" ()
          in
          view.Codex_user_verification_view.state <- state;
          Codex_user_verification_view.handle_key view "ctrl+v";
          view.Codex_user_verification_view.events
          = [ Codex_user_verification_view.Full_screen_request
                "Verify this" ]
          && (not (Codex_user_verification_view.is_complete view))
          && Codex_user_verification_view
             .terminal_title_requires_action view)
        [ Codex_user_verification_view.Prompt;
          Codex_user_verification_view.Waiting ] );
    ( "warnings copy only current diagnostic",
      let entries =
        [ { Codex_warnings_view.id = "a"; source = "Startup";
            details = "First details" };
          { Codex_warnings_view.id = "b"; source = "Startup";
            details = "Second details" } ]
      in
      let view =
        Codex_warnings_view.create ~move_right_keys:[ "x" ] entries
      in
      ignore (Codex_warnings_view.handle_key view "x");
      let page = Codex_warnings_view.draw view in
      ignore (Codex_warnings_view.handle_key view "copy");
      let first =
        page = "2 of 2"
        && view.Codex_warnings_view.events
           = [ Codex_warnings_view.Copy_warning "Second details" ]
      in
      ignore (Codex_warnings_view.handle_key view "left");
      let page = Codex_warnings_view.draw view in
      ignore (Codex_warnings_view.handle_key view "copy");
      first && page = "1 of 2"
      && view.Codex_warnings_view.events
         = [ Codex_warnings_view.Copy_warning "Second details";
             Codex_warnings_view.Copy_warning "First details" ]
      && Codex_warnings_view.handle_key view "esc" );
    ( "warnings dismiss only drawn pages",
      let entries =
        [ { Codex_warnings_view.id = "a"; source = "Startup";
            details = "First" };
          { Codex_warnings_view.id = "b"; source = "Startup";
            details = "Second" };
          { Codex_warnings_view.id = "later"; source = "Startup";
            details = "Not yet viewed" } ]
      in
      let view = Codex_warnings_view.create entries in
      let first = Codex_warnings_view.draw view = "1 of 3" in
      let nav =
        (not (Codex_warnings_view.handle_key view "right"))
        && not (Codex_warnings_view.handle_key view "right")
      in
      let third = Codex_warnings_view.draw view = "3 of 3" in
      ignore (Codex_warnings_view.handle_key view "left");
      let close_key = Codex_warnings_view.handle_key view "F2" in
      Codex_warnings_view.close view;
      first && nav && third && close_key
      && (match view.Codex_warnings_view.events with
          | [ Codex_warnings_view.Update_warnings { dismissed; _ } ] ->
              List.map (fun e -> e.Codex_warnings_view.id) dismissed
              = [ "a"; "later" ]
          | _ -> false) );
    ( "warnings keep current next unvisited kept",
      let entries =
        [ { Codex_warnings_view.id = "a"; source = "Startup";
            details = "First" };
          { Codex_warnings_view.id = "b"; source = "Startup";
            details = "Second" };
          { Codex_warnings_view.id = "later"; source = "Startup";
            details = "Not yet viewed" } ]
      in
      let view = Codex_warnings_view.create entries in
      let keep = not (Codex_warnings_view.handle_key view "k") in
      let page = Codex_warnings_view.draw view = "2 of 3" in
      let repeat =
        not (Codex_warnings_view.handle_key view ~repeat:true "k")
      in
      let still = Codex_warnings_view.draw view = "2 of 3" in
      ignore (Codex_warnings_view.handle_key view "left");
      let close_key = Codex_warnings_view.handle_key view "F2" in
      Codex_warnings_view.close view;
      keep && page && repeat && still && close_key
      && (match view.Codex_warnings_view.events with
          | [ Codex_warnings_view.Update_warnings
                { dismissed; kept } ] ->
              List.map (fun e -> e.Codex_warnings_view.id) dismissed
              = [ "b" ]
              && List.map (fun e -> e.Codex_warnings_view.id) kept
                 = [ "a" ]
          | _ -> false) );
    ( "pending thread approvals height empty",
      Codex_warnings_view.pending_thread_approvals_desired_height []
      = 0 ) ]

let all_pins =
  slash_pins @ mcp_pins @ request_pins @ status_title_pins
  @ list_pins @ textarea_pins @ misc_pins
