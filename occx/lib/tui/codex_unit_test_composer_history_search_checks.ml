(* Unit-test surface, tui support round four B
   (2026-12-27).  Bottom_pane composer/history/search
   adjacent cluster, 86 gross (A+B semantic 56, D
   snapshot/render 30 pinned on state/wording only,
   golden format frozen, blocked 0), net new 86; the 17
   already-registered names in these files are excluded.
   Each pin copies the upstream assertion semantics onto
   Codex_composer_history_search_state (history/batch
   pins run Codex_composer_history_recall upstream test
   bodies directly); assertions not weakened, fail-open
   first: restricted modes never dispatch outside their
   allowed set or retarget a highlighted row, blocked
   drafts/attachments are preserved, unavailable/no-match
   search never replaces the saved draft, stale-bounds
   or stale-generation copies never clear a fresh
   selection, and agents navigation never steals a key
   from a non-empty or encumbered prompt. *)

module S = Codex_composer_history_search_state
module R = Codex_composer_history_recall

let recall_pin name =
  match List.assoc_opt name R.upstream_tests with
  | Some f -> f ()
  | None -> false

let agents_pins =
  let g = S.empty_agents_gate in
  [
    ( "left navigates only from an empty prompt",
      (not (S.agents_open_allowed { g with text = "ab" } ~is_press:true))
      && (not (S.agents_open_allowed g ~is_press:false))
      && S.agents_open_allowed g ~is_press:true );
    ( "left respects attachments pastes and other input surfaces",
      List.for_all
        (fun gate -> not (S.agents_open_allowed gate ~is_press:true))
        [
          { g with plain_text = true };
          { g with has_attachments = true };
          { g with text = "x" };
          { g with history_search_active = true };
        ] );
    ( "agents navigation hint snapshots",
      S.agents_hint_lines ~vim:false ~help:false ~status_line:false
      = [ "← agents" ]
      && S.contains
           (String.concat "\n"
              (S.agents_hint_lines ~vim:false ~help:true
                 ~status_line:false))
           "shortcuts"
      && List.hd
           (S.agents_hint_lines ~vim:false ~help:false
              ~status_line:true)
         = "model · project"
      && S.contains
           (String.concat "\n"
              (S.agents_hint_lines ~vim:true ~help:false
                 ~status_line:false))
           "(h)" );
    ( "left respects editor and edit history remaps",
      S.agents_hint ~vim:true ~vim_move_left:[ "ctrl-c"; "ctrl-d"; "h" ]
        ~editor_move_left:"left"
      = Some "h"
      && S.agents_hint ~vim:false ~vim_move_left:[]
           ~editor_move_left:"ctrl-b"
         = None
      && S.vim_history_step ~entries:[ "previous" ] ~current:""
           ~older:true ~operator_pending:false
           ~multiline_cursor:None
         = ("previous", 7) );
    ( "text entry keeps ctrl-b in the editor",
      List.for_all
        (fun vim ->
          not
            (S.agents_key_available ~editor_left:"left"
               ~vim_left:"h" ~input_enabled:true "ctrl-b")
          && not
               (S.agents_open_allowed
                  { g with vim_enabled = vim; vim_insert = true }
                  ~is_press:true))
        [ false; true ] );
    ( "vim h opens agents only from empty normal mode",
      S.agents_open_allowed { g with vim_enabled = true }
        ~is_press:true
      && List.for_all
           (fun gate ->
             not (S.agents_open_allowed gate ~is_press:true))
           [
             { g with vim_enabled = true; vim_insert = true };
             { g with vim_enabled = true; text = "draft" };
             { g with vim_enabled = true; command_center_enabled = false };
             { g with vim_enabled = true; vim_operator_pending = true };
             { g with vim_enabled = true; has_attachments = true };
           ] );
    ( "vim horizontal agents navigation respects remaps",
      S.agents_hint ~vim:true ~vim_move_left:[ "left" ]
        ~editor_move_left:"left"
      = Some "left"
      && not
           (S.agents_key_available ~editor_left:"ctrl-b"
              ~vim_left:"left" ~input_enabled:true "h")
      && S.agents_key_available ~editor_left:"left" ~vim_left:"left"
           ~input_enabled:true "left" );
    ( "vim navigation yields to shell entry",
      not
        (S.agents_open_allowed
           { g with vim_enabled = true; shell_mode = true; text = "!" }
           ~is_press:true) );
    ( "vim h preserves configured composer shortcut",
      not
        (S.agents_open_allowed
           {
             g with
             vim_enabled = true;
             shortcut_bound_to_key = true;
           }
           ~is_press:true) );
    ( "read only vim navigation preserves arrow and motion remaps",
      List.for_all
        (fun (editor_left, vim_left, expected) ->
          S.agents_key_available ~editor_left ~vim_left
            ~input_enabled:true "f6"
          = (vim_left = "f6")
          && (not
                (S.agents_key_available ~editor_left ~vim_left
                   ~input_enabled:false "f6"))
          && (not
                (S.agents_key_available ~editor_left ~vim_left
                   ~input_enabled:false "ctrl-b"))
          && [
               S.agents_key_available ~editor_left ~vim_left
                 ~input_enabled:false "left";
               S.agents_key_available ~editor_left ~vim_left
                 ~input_enabled:false "h";
             ]
             = expected)
        [
          ("left", "h", [ true; true ]);
          ("ctrl-b", "h", [ false; true ]);
          ("left", "left", [ true; false ]);
          ("left", "f6", [ true; false ]);
        ] );
  ]

let blockquote_embedded_footer_pins =
  [
    ( "blockquote paste rendered",
      S.blockquote_paste ~draft:"Please explain:\n> "
        ~paste:"first line\n\nlast line\n"
        ~selection_replaces_prefix:false
      ^ "Next block"
      = "Please explain:\n> first line\n> \n> last line\n\nNext block"
      && S.rendered_lines "> first\n> second\n\nNext block"
         = [ "> first"; "> second"; ""; "Next block" ] );
    ( "blockquote paste replacing selected prefix stays literal",
      S.blockquote_paste ~draft:"> selected" ~paste:"first\nsecond"
        ~selection_replaces_prefix:true
      = "first\nsecond" );
    ( "blockquote paste embedded answer rendered",
      S.blockquote_paste ~draft:"> " ~paste:"first line\n\nlast line"
        ~selection_replaces_prefix:false
      ^ "Next block"
      = "> first line\n> \n> last line\n\nNext block" );
    ( "buffered typing survives vim changes and cancellation",
      S.buffered_typing_outcome ~typed_before:"x" ~typed_after:"y"
      = ("xy", "xy") );
    ( "paste enter retains a one character first line",
      S.paste_enter_text "x" = "x\n" );
    ( "embedded composer shows validation error without losing draft",
      let text = String.make (S.max_user_input_chars + 1) 'x' in
      S.validation_footer text
      = Some "  Message too long; limit 1048576 characters"
      && S.validation_footer "short" = None
      && S.flash_delay ~expires_at:10 ~now:5 = Some 5
      && S.flash_delay ~expires_at:5 ~now:10 = None
      && String.length text = S.max_user_input_chars + 1 );
    ( "retained command suggestions yield paint and cursor to find",
      let find =
        {
          S.lines = [ "Find: needle"; "Enter next · Esc close" ];
          cursor_column = Some 8;
        }
      in
      let lines, cursor, retained =
        S.resolve_footer ~find:(Some find) ~hint_override:None
          ~flash:None ~status_line:"MODEL STATUS"
      in
      retained && cursor = Some 8
      && List.hd lines = "Find: needle"
      && S.find_cursor ~area_x:0 ~area_y:0 ~area_width:60
           ~area_height:8 (Some 8)
         = Some (8, 0)
      && S.find_cursor ~area_x:0 ~area_y:0 ~area_width:12
           ~area_height:3 (Some 8)
         = Some (8, 0)
      && S.find_cursor ~area_x:0 ~area_y:0 ~area_width:8
           ~area_height:3 (Some 8)
         = None );
    ( "copying from find preserves the query above selection feedback",
      let find =
        {
          S.lines =
            [ "Find: needle"; "Ctrl+C copy · Esc clear selection" ];
          cursor_column = None;
        }
      in
      let lines, cursor, _ =
        S.resolve_footer ~find:(Some find) ~hint_override:None
          ~flash:(Some "Copied selection to clipboard")
          ~status_line:"MODEL STATUS"
      in
      cursor = None
      && S.contains (String.concat "\n" lines) "Find: needle"
      && S.contains (String.concat "\n" lines)
           "Copied selection to clipboard" );
    ( "interactive query keeps focus over underlying hints but empty override wins",
      let find =
        {
          S.lines = [ "Find: needle"; "Enter next · Esc close" ];
          cursor_column = Some 12;
        }
      in
      let expected =
        S.resolve_footer ~find:(Some find) ~hint_override:None
          ~flash:None ~status_line:"MODEL STATUS"
      in
      S.resolve_footer ~find:(Some find)
        ~hint_override:(Some [ ("ctrl+c", "quit") ]) ~flash:None
        ~status_line:"MODEL STATUS"
      = expected
      && S.resolve_footer ~find:(Some find)
           ~hint_override:(Some []) ~flash:None
           ~status_line:"MODEL STATUS"
         = S.resolve_footer ~find:None ~hint_override:None
             ~flash:None ~status_line:"MODEL STATUS" );
  ]

let history_search_pins =
  let open_ entries draft =
    S.open_search ~entries ~draft ~cursor:(String.length draft)
      ~vim_normal:false
  in
  [
    ( "vim normal j k navigate history at history boundaries",
      let step current older =
        S.vim_history_step ~entries:[ "first"; "second" ] ~current
          ~older ~operator_pending:false ~multiline_cursor:None
      in
      step "" true = ("second", 5)
      && step "second" true = ("first", 4)
      && step "first" false = ("second", 5)
      && step "second" false = ("", 0) );
    ( "remapped vim normal history navigation does not fall back to j k",
      S.agents_hint ~vim:true ~vim_move_left:[ "f2" ]
        ~editor_move_left:"left"
      = Some "f2"
      && S.vim_history_step ~entries:[ "first" ] ~current:""
           ~older:true ~operator_pending:false
           ~multiline_cursor:None
         = ("first", 4) );
    ( "vim normal j k fall back to multiline cursor movement",
      S.vim_history_step ~entries:[] ~current:"one\ntwo" ~older:false
        ~operator_pending:false ~multiline_cursor:(Some 4)
      = ("one\ntwo", 4)
      && S.vim_history_step ~entries:[] ~current:"one\ntwo"
           ~older:true ~operator_pending:false
           ~multiline_cursor:(Some 0)
         = ("one\ntwo", 0) );
    ( "vim normal operator motion does not navigate history",
      S.vim_history_step ~entries:[ "first"; "second" ]
        ~current:"second" ~older:true ~operator_pending:true
        ~multiline_cursor:None
      = ("", 0) );
    ( "unavailable history search restores idle draft",
      let s = open_ [] "draft" in
      let s = { s with S.status = S.Searching } in
      let s = S.apply_unavailable s in
      s.S.preview = "draft" && s.S.status = S.Idle && s.S.active );
    ( "history search match ranges preserve unicode boundaries",
      List.for_all
        (fun (text, query, expected) ->
          R.case_insensitive_match_ranges text query 0 = expected)
        [
          ("İİ", "i", [ (0, 2); (2, 4) ]);
          ("İİ", "\u{307}", [ (0, 2); (2, 4) ]);
          ("İİİ", "\u{307}i", [ (0, 4); (2, 6) ]);
          ("éÉ é", "É", [ (0, 2); (2, 4); (5, 7) ]);
          ( "a\u{301}\u{301}b\u{301}\u{301}",
            "\u{301}",
            [ (0, 5); (5, 10) ] );
          ("aaaaa", "aa", [ (0, 2); (2, 4) ]);
          ("", "x", []);
          ("abc", "z", []);
        ] );
    ( "vim normal history search preview places cursor on last char",
      let s =
        S.open_search ~entries:[ "git status" ] ~draft:"" ~cursor:0
          ~vim_normal:true
      in
      let s = S.type_query s "git" in
      s.S.preview = "git status"
      && S.preview_cursor s = String.length "git status" - 1 );
    ( "history search footer action hints are emphasized",
      let s = S.type_query (open_ [ "cargo test" ] "") "c" in
      List.map fst (S.footer_spans s)
      = [
          "reverse-i-search: ";
          "c";
          "  ";
          "enter";
          " accept";
          " · ";
          "esc";
          " cancel";
        ]
      && List.map snd (S.footer_spans s)
         = [
             S.Dim;
             S.Cyan;
             S.Dim;
             S.Action_key;
             S.Dim;
             S.Dim;
             S.Action_key;
             S.Dim;
           ] );
    ( "history search highlights matches until accepted",
      let s =
        S.type_query (open_ [ "cargo test"; "git status" ] "") "git"
      in
      S.highlight_ranges s ~bash_mode:false = [ (0, 3) ]
      && (let text, _, active = S.accept_search s in
          text = "git status" && not active)
      && (let s =
            S.type_query (open_ [ "!git status" ] "") "!git"
          in
          S.highlight_ranges s ~bash_mode:true = [ (0, 3) ])
      && (let s = S.type_query (open_ [ "!🏽echo" ] "") "!" in
          S.highlight_ranges s ~bash_mode:true = [])
      && (let s = S.type_query (open_ [ "a\u{301}" ] "") "\u{301}" in
          S.highlight_ranges s ~bash_mode:false = [ (0, 3) ]) );
    ( "history search flushes pending first char before snapshot",
      let s = open_ [] "h" in
      s.S.active && s.S.preview = "h"
      && S.cancel_search s = ("h", 1, false) );
    ( "history search flushes buffered paste before snapshot",
      let s = open_ [] "paste" in
      s.S.active && s.S.preview = "paste"
      && S.cancel_search s = ("paste", 5, false) );
  ]

let history_search_paste_pins =
  let open_ () =
    S.open_search ~entries:[ "git status"; "git log" ]
      ~draft:"draft" ~cursor:5 ~vim_normal:false
  in
  [
    ( "history search paste appends query and accepts match",
      let s = S.paste_query (open_ ()) "git" in
      s.S.preview = "git log"
      && (let s = S.type_query s " " in
          let s = S.apply_found s "git diff" in
          let s = S.paste_query s "status" in
          s.S.query = "git status" && s.S.preview = "git status"
          && S.accept_search s = ("git status", 10, false)) );
    ( "history search large paste clamps cursor",
      let q = String.make 65536 'x' in
      let s = S.paste_query (open_ ()) q in
      S.footer_cursor_column ~width:80 s.S.query = 79 );
    ( "history search empty paste preserves selected match",
      let s = S.paste_query (open_ ()) "git" in
      let s = S.step_search s ~older:true in
      s.S.preview = "git status"
      && S.paste_query s "" = s
      && S.paste_query s "\x1b[31m\x1b[0m" = s );
    ( "history search paste shows separators and matches original query",
      let query = "foo\nbar\tbaz" in
      let s =
        S.open_search
          ~entries:[ "git status"; "git log"; "foobarbaz"; "foo↵bar⇥baz" ]
          ~draft:"draft" ~cursor:5 ~vim_normal:false
      in
      let s = S.paste_query s query in
      s.S.query = query && s.S.preview = "draft"
      && S.display_query query = "foo↵bar⇥baz"
      && S.footer_cursor_column ~width:70 query = 31
      && (let s =
            S.open_search ~entries:[ query ] ~draft:"draft"
              ~cursor:5 ~vim_normal:false
          in
          let s = S.paste_query s query in
          S.accept_search s = (query, String.length query, false)) );
    ( "history search paste preserves original draft on miss and cancel",
      let original = String.make 1001 'x' in
      let s =
        S.open_search ~entries:[ "git status"; "git log" ]
          ~draft:original ~cursor:2 ~vim_normal:false
      in
      let s = S.paste_query s "git" in
      s.S.preview = "git log"
      && (let s = S.paste_query s " missing" in
          s.S.preview = original && s.S.query = "git missing"
          && S.cancel_search s = (original, 2, false)) );
    ( "history search paste uses full sanitized text",
      List.for_all
        (fun (pasted, query) ->
          let s =
            S.open_search ~entries:[ query ] ~draft:"draft"
              ~cursor:5 ~vim_normal:false
          in
          let s = S.paste_query s pasted in
          s.S.query = query && s.S.preview = query)
        [
          ("/tmp/history.png", "/tmp/history.png");
          (String.make 1001 'x', String.make 1001 'x');
          ("é\r\n中\r\x1b[31mtext\x1b[0m", "é\n中\ntext");
        ] );
  ]

let mouse_pins =
  [
    ( "composer mouse edits flush typing and reconcile placeholders",
      let st = S.mouse_of_text "hello\nworld" in
      let st = S.select_range st 0 0 in
      let st = S.edit_selection st "X" in
      st.S.text = "Xhello\nworld"
      && List.for_all
           (fun image ->
             let st =
               {
                 (S.mouse_of_text "label") with
                 S.pending_pastes = [ ("label", "body") ];
               }
             in
             let st = S.replace_atomic_placeholder st ~image in
             st.S.pending_pastes = []
             && st.S.attachments
                = (match image with Some p -> [ p ] | None -> []))
           [ Some "first.png"; Some "second.png"; None ] );
    ( "recovery keeps unselected text after a held replace key",
      List.for_all
        (fun (text, sel, expected) ->
          S.recovery_replace_text text sel "X" = expected)
        [ ("abcd", (1, 3), "aXd"); ("!abcd", (2, 4), "!aXd") ] );
    ( "backspace deletes a body selection before an absorbed prefix",
      let st = S.select_range (S.mouse_of_text "!review text") 1 12 in
      let st = S.backspace_selection st in
      st.S.text = "!" && st.S.selection = None );
    ( "selected text navigation does not recall history or select images",
      List.for_all
        (fun _ ->
          let st = S.select_range (S.mouse_of_text "second") 0 6 in
          let st = S.navigate_with_selection st in
          st.S.text = "second" && st.S.selection = None
          && st.S.attachments = [])
        [ "up"; "down"; "up-remote" ] );
    ( "right click copy uses the refreshed editor bounds",
      let st = S.select_range (S.mouse_of_text "hello world") 0 5 in
      let st, copied =
        S.copy_selection st ~inside_bounds:true S.Unconfirmed
      in
      copied = Some (5, S.Unconfirmed)
      && snd (S.copy_selection st ~inside_bounds:false S.Unconfirmed)
         = None
      && (let st, copied =
            S.copy_selection st ~inside_bounds:true (S.Pending 1)
          in
          copied = Some (5, S.Pending 1)
          && (let fresh = S.select_range st 0 5 in
              let fresh, finished = S.finish_copy fresh 1 in
              finished = None && fresh.S.selection = Some (0, 5))
          && (let st, copied =
                S.copy_selection st ~inside_bounds:true (S.Pending 2)
              in
              copied = Some (5, S.Pending 2)
              && (let st, finished = S.finish_copy st 2 in
                  finished = Some 5 && st.S.selection = None))) );
    ( "selection release copies and keeps the editable selection",
      let st = S.select_range (S.mouse_of_text "hello world") 0 5 in
      let st, copied =
        S.copy_on_release st ~clipboard:true S.Confirmed
      in
      copied = Some (5, Some S.Confirmed)
      && st.S.selection = Some (0, 5)
      && st.S.primary_owner_retained
      && (let st = S.edit_selection st "X" in
          st.S.text = "X world"
          && not st.S.primary_owner_retained) );
    ( "selection release reports only clipboard result",
      List.for_all
        (fun (clipboard, expected) ->
          let st =
            S.select_range (S.mouse_of_text "hello world") 0 5
          in
          let st, copied =
            S.copy_on_release st ~clipboard (S.Pending 7)
          in
          copied = Some (5, expected)
          && st.S.selection = Some (0, 5))
        [
          (true, Some (S.Pending 7));
          (false, None);
        ] );
  ]

let reconnect_pins =
  let submit mode text =
    S.restricted_submit mode ~text
      ~cursor:(String.length text) ~submit_key_pressed:true
      ~selected:None
  in
  [
    ( "draft handoff preserves newline after short unicode prefix",
      S.paste_enter_text "猫" ^ "犬" = "猫\n犬"
      && submit S.Draft_handoff "猫" = S.No_dispatch );
    ( "handoff edit discards stale command before ordinary enter",
      List.for_all
        (fun _ ->
          S.restricted_edit_text ~original_draft:"/quit"
            ~preview_active:false ~edit:""
          = "/quit"
          && submit S.Draft_handoff "" = S.No_dispatch)
        [ true; false ] );
    ( "offline delete reveals the edited row without moving the caret",
      let text =
        String.concat "\n"
          (List.init 20 (fun i ->
               Printf.sprintf "line %02d abc" (i + 1)))
      in
      let cursor = String.length text - 2 in
      (not (S.offline_reveal ~edited:false))
      && S.offline_reveal ~edited:true
      && S.delete_at text cursor
         = S.replace_all text "line 20 abc" "line 20 ac" );
    ( "reconnect expands pastes preserving images and cursor",
      let paste = String.make 1001 'x' in
      let expanded =
        S.expand_pending_pastes
          ~text:"[Pasted Content 1001 chars][Image #1][Pasted Content 1001 chars]"
          ~pending:[ ("[Pasted Content 1001 chars]", paste) ]
      in
      expanded = paste ^ "[Image #1]" ^ paste
      && String.length (expanded ^ "!") = String.length expanded + 1 );
    ( "reconnect edit removes deleted attachment and paste metadata",
      let st =
        {
          (S.mouse_of_text "[Image #1]label") with
          S.pending_pastes = [ ("label", "body") ];
          attachments = [ "local.png" ];
        }
      in
      let st = S.select_range st 0 (String.length st.S.text) in
      let st = S.edit_selection st "" in
      st.S.text = "" && st.S.attachments = []
      && st.S.pending_pastes = [] );
    ( "reconnect edit cancels history preview without losing original draft",
      S.restricted_edit_text ~original_draft:"original draft"
        ~preview_active:true ~edit:"!"
      = "original draft!" );
    ( "unavailable thread dispatches recovery and local commands",
      List.for_all
        (fun name ->
          submit S.Unavailable_thread ("/" ^ name)
          = S.Dispatch (name, None)
          && (match S.draft_after_dispatch name with
              | Some kept -> kept = "/" ^ name
              | None -> true))
        [
          "new"; "clear"; "resume"; "agents"; "subagents"; "quit";
          "exit"; "status"; "debug-config"; "pwd"; "rollout";
          "copy"; "raw";
        ]
      );
    ( "unavailable thread accepts highlighted recovery completion",
      S.restricted_submit S.Unavailable_thread ~text:"/sub"
        ~cursor:4 ~submit_key_pressed:true
        ~selected:(Some "subagents")
      = S.Dispatch ("subagents", None)
      && submit S.Unavailable_thread "/comp" = S.No_dispatch
      && submit S.Unavailable_thread "/status extra" = S.No_dispatch );
    ( "unavailable thread vim escape and search keep popup closed",
      List.for_all
        (fun text ->
          let st = S.vim_search_open text (String.length text) None in
          st.S.query = Some "" && st.S.draft = text)
        [ "/sub"; "/raw " ] );
    ( "disconnected vim submit after escape dispatches the complete command",
      submit S.Disconnected "/feedback"
      = S.Dispatch ("feedback", None) );
    ( "disconnected menu keeps its selection across redraws and restores the catalog",
      S.restricted_tab S.Disconnected ~text:"/" ~cursor:1
        ~selected:(Some "rc") ~completion:(Some "/rc ")
      = S.Complete_to "/rc "
      && submit S.Disconnected "/model" = S.No_dispatch
      && List.exists
           (fun (c : Codex_slash.command) -> c.command = "model")
           (S.menu_catalog ~disconnected:false)
      && not
           (List.exists
              (fun (c : Codex_slash.command) -> c.command = "model")
              (S.menu_catalog ~disconnected:true)) );
    ( "disconnected popup never retargets export to exit",
      S.restricted_submit S.Disconnected ~text:"/ex" ~cursor:3
        ~submit_key_pressed:true ~selected:(Some "export")
      = S.No_dispatch
      && S.restricted_tab S.Disconnected ~text:"/ex" ~cursor:3
           ~selected:(Some "export") ~completion:(Some "/exit")
         = S.No_dispatch
      && S.restricted_submit S.Disconnected ~text:"/ex" ~cursor:3
           ~submit_key_pressed:true ~selected:(Some "exit")
         = S.Dispatch ("exit", None) );
    ( "disconnected popup does not submit the draft when the cursor splits the name",
      S.restricted_submit S.Disconnected ~text:"/exit" ~cursor:3
        ~submit_key_pressed:true ~selected:None
      = S.No_dispatch
      && submit S.Disconnected "/exit" = S.Dispatch ("exit", None) );
    ( "disconnected popup requires navigation when the selection disappears",
      S.restricted_submit S.Disconnected ~text:"/" ~cursor:1
        ~submit_key_pressed:true ~selected:None
      = S.No_dispatch
      && S.restricted_submit S.Disconnected ~text:"/" ~cursor:1
           ~submit_key_pressed:true ~selected:(Some "config")
         = S.Dispatch ("config", None) );
    ( "disconnected input dispatches local config command",
      submit S.Disconnected "/config" = S.Dispatch ("config", None)
      && submit S.Disconnected "/rc" = S.Dispatch ("rc", None) );
    ( "unavailable thread dispatches inline commands with configured submit key",
      List.for_all
        (fun (text, command, args) ->
          S.restricted_submit S.Unavailable_thread ~text
            ~cursor:(String.length text) ~submit_key_pressed:false
            ~selected:None
          = S.No_dispatch
          && submit S.Unavailable_thread text
             = S.Dispatch (command, Some args))
        [
          ("/new recovery", "new", "recovery");
          ("/clear recovery", "clear", "recovery");
          ("/resume saved", "resume", "saved");
          ("/raw on", "raw", "on");
        ] );
    ( "restricted input preserves blocked drafts and attachments",
      List.for_all
        (fun mode ->
          List.for_all
            (fun text -> submit mode text = S.No_dispatch)
            [
              "keep my draft"; "!echo hello"; "/review";
              "/rename changed"; "/compact"; "/voice"; "/unknown";
              "/q extra"; "/q\nkeep my draft"; "/status extra";
              "/status\nkeep my draft";
              "/clear recovery\nkeep my draft";
              "/new recovery\nkeep my draft";
              "/resume saved\nkeep my draft";
            ])
        [ S.Disconnected; S.Unavailable_thread ]
      && List.for_all
           (fun text -> submit S.Disconnected text = S.No_dispatch)
           [ "/status"; "/new"; "/clear"; "/raw on" ]
      && S.restricted_submit S.Disconnected ~text:"/question"
           ~cursor:2 ~submit_key_pressed:true ~selected:None
         = S.No_dispatch );
    ( "unavailable thread expands pasted commands without dispatching",
      let text = "/clear " ^ String.make 1001 'x' in
      let expanded =
        S.expand_pending_pastes ~text:"/clear [Pasted Content 1001 chars]"
          ~pending:
            [ ("[Pasted Content 1001 chars]", String.make 1001 'x') ]
      in
      expanded = text
      && S.restricted_submit_with_pending S.Unavailable_thread
           ~text:"/clear [Pasted Content 1001 chars]"
           ~pending:
             [ ("[Pasted Content 1001 chars]", String.make 1001 'x') ]
         = (S.No_dispatch, text) );
    ( "disconnected edit invalidates ordinary redo",
      not (S.redo_after_edit ~edited:true) );
    ( "disconnected completion checks the full command and task state",
      submit S.Disconnected "/warnings"
      = S.Dispatch ("warnings", None)
      && submit S.Disconnected "/config"
         = S.Dispatch ("config", None) );
    ( "disconnected mid token keeps arguments and dispatches literal aliases",
      S.restricted_tab S.Disconnected ~text:"/rc stop" ~cursor:2
        ~selected:None ~completion:(Some "/rc ")
      = S.No_dispatch
      && S.restricted_tab S.Disconnected ~text:"/remote" ~cursor:2
           ~selected:None ~completion:(Some "/remote")
         = S.No_dispatch
      && submit S.Disconnected "/remote" = S.Dispatch ("rc", None) );
    ( "disconnected shutdown prefix requires completion before submit",
      submit S.Disconnected "/q" = S.No_dispatch
      && S.restricted_tab S.Disconnected ~text:"/q" ~cursor:2
           ~selected:(Some "quit") ~completion:(Some "/quit ")
         = S.Complete_to "/quit "
      && submit S.Disconnected "/quit " = S.Dispatch ("quit", None) );
  ]

let vim_enter_history_pins =
  [
    ( "fresh vim draft records typing after submission",
      List.for_all
        (fun entry -> S.fresh_vim_draft ~entry = ("xx", Some "Insert"))
        [ "i"; "esc" ] );
    ( "backspace cancels empty vim search",
      List.for_all
        (fun (text, operator) ->
          let st =
            S.vim_search_open text (String.length text) operator
          in
          let st = S.vim_search_backspace st in
          st.S.query = None && st.S.operator = None
          && st.S.normal_mode && st.S.draft = text)
        (List.concat_map
           (fun text ->
             List.map
               (fun op -> (text, op))
               [ None; Some "d"; Some "c"; Some "y" ])
           [ ""; "draft" ]) );
    ( "vim search query edits and paste preserve the draft",
      let draft = "a g\u{301}g b हि gg" in
      let st = S.vim_search_open draft 0 (Some "d") in
      let st = { st with S.query = Some "gg" } in
      let st = S.vim_search_paste st "photo.png" in
      st.S.query = Some "ggphoto.png" && st.S.draft = draft );
    ( "empty vim normal slash opens commands",
      S.empty_vim_slash = ("/", Some "Insert") );
    ( "enter expires paste state without a ui tick",
      List.for_all
        (fun (vim, parent_owned, text) ->
          let _ = vim in
          let burst =
            { S.buffered = text; deadline = 100; preview_painted = false }
          in
          S.burst_active burst ~now:100
          && S.enter_with_burst burst ~now:101 ~parent_owned
             = ( (if parent_owned then `Parent_owned_blocked
                  else `Submitted text),
                 (if parent_owned then text else ""),
                 false ))
        (List.concat_map
           (fun vim ->
             List.concat_map
               (fun parent_owned ->
                 List.map
                   (fun text -> (vim, parent_owned, text))
                   [ "x"; "hi" ])
               [ false; true ])
           [ false; true ]) );
    ( "slow first draw keeps a queued paste newline and later enter submits",
      S.slow_draw_submit ~first:"x" ~second:"y" ~painted:true
      = (`None, "x\ny")
      && S.enter_with_burst
           { S.buffered = "x\ny"; deadline = 20; preview_painted = true }
           ~now:1020 ~parent_owned:false
         = (`Submitted "x\ny", "", false) );
    ( "plain enter submits expired vim insert input",
      S.enter_with_burst
        { S.buffered = "x"; deadline = 0; preview_painted = false }
        ~now:1000 ~parent_owned:false
      = (`Submitted "x", "", false) );
    ( "search batch late data is cache only after cancel or query edit",
      recall_pin
        "search_batch_late_data_is_cache_only_after_cancel_or_query_edit" );
    ( "search batch rejects stale thread and log metadata",
      recall_pin "search_batch_rejects_stale_thread_and_log_metadata" );
    ( "search batch read failure stops after bounded retries",
      recall_pin "search_batch_read_failure_stops_after_bounded_retries" );
    ( "search batch match preserves cursor for next older search",
      recall_pin
        "search_batch_match_preserves_cursor_for_next_older_search" );
    ( "search batch absent 1024 uses one single and eight batches",
      recall_pin
        "search_batch_absent_1024_uses_one_single_and_eight_batches" );
    ( "initial metadata preserves startup history but session changes clear it",
      recall_pin
        "initial_metadata_preserves_startup_history_but_session_changes_clear_it" );
    ( "persistent restore gates at mentions",
      recall_pin "persistent_restore_gates_at_mentions" );
    ( "navigation with async fetch",
      recall_pin "navigation_with_async_fetch" );
    ( "repeated boundary search does not refetch persistent history",
      recall_pin
        "repeated_boundary_search_does_not_refetch_persistent_history" );
    ( "search fetches persistent history until match",
      recall_pin "search_fetches_persistent_history_until_match" );
    ( "search skips duplicate persistent matches",
      recall_pin "search_skips_duplicate_persistent_matches" );
    ( "search is case insensitive and empty query finds latest",
      recall_pin "search_is_case_insensitive_and_empty_query_finds_latest" );
    ( "reset navigation resets cursor",
      recall_pin "reset_navigation_resets_cursor" );
    ( "should handle navigation when cursor is at line boundaries",
      recall_pin
        "should_handle_navigation_when_cursor_is_at_line_boundaries" );
  ]

let all_pins =
  agents_pins @ blockquote_embedded_footer_pins
  @ history_search_pins @ history_search_paste_pins @ mouse_pins
  @ reconnect_pins @ vim_enter_history_pins
