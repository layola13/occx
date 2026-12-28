(* Unit-test surface, tui support round 3 F pins
   (2026-12-27).  Semantic 1:1 pins for src/keymap.rs
   83 gross: shadowing/conflict rejection, legacy
   binding pruning of new defaults, explicit-binding
   conflicts, reserved keys, agents/pane/side-toggle
   yields, spec parsing and defaults.  Dual caliber:
   A+B semantic pins 83 (A 76 + B 7 config/session
   harness), D snapshot 0, C blocked 0 whole tests
   (cfg(windows) sub-arms skip-counted in the census,
   cfg(unix) suspend arms run here).  Assertions not
   weakened.  Fail-open first: ambiguous keys error
   naming both actions, printable permission keys and
   Vim count digits are reserved, fixed interrupt/
   paste/backtrack keys cannot be shadowed. *)

module S = Codex_keymap_config_resolution_state

let one ctx action spec : S.config_entry =
  { ctx; action; specs = [ spec ] }

let many ctx action specs : S.config_entry =
  { ctx; action; specs }

let unbind ctx action = many ctx action []

let err_contains result needles =
  match result with
  | Error err ->
      List.for_all (fun n -> S.contains err n) needles
  | Ok _ -> false

let is_err result =
  match result with Error _ -> true | Ok _ -> false

let bindings_eq result ctx action expected =
  match result with
  | Ok r -> S.bindings r ctx action = expected
  | Error _ -> false

let conflict entries first second =
  err_contains (S.resolve entries) [ first; second ]

let defaults ctx action =
  S.bindings S.defaults_resolved ctx action

let all_pins =
  [
    ( "mutating a fixture preserves shared defaults",
      (let fixture = S.clone_snapshot S.defaults_snapshot in
       S.same_identity S.defaults_snapshot fixture
       &&
       let fixture =
         S.clear_action fixture "composer" "submit"
       in
       S.snapshot_bindings fixture "composer" "submit" = []
       && S.snapshot_bindings S.defaults_snapshot "composer"
            "submit"
          <> []
       && S.same_identity S.defaults_snapshot
            S.defaults_snapshot) );
    ( "parses canonical binding",
      S.parse_binding "ctrl-alt-shift-super-a"
      = Some "ctrl-alt-shift-super-a" );
    ( "rejects shadowing composer binding in app scope",
      conflict
        [ one "global" "open_transcript" "ctrl-t";
          one "composer" "submit" "ctrl-t" ]
        "composer.submit" "open_transcript" );
    ( "rejects shadowing composer queue in app scope",
      conflict
        [ one "global" "open_external_editor" "ctrl-g";
          one "composer" "queue" "ctrl-g" ]
        "composer.queue" "open_external_editor" );
    ( "rejects shadowing composer toggle shortcuts in app scope",
      conflict
        [ one "global" "open_transcript" "ctrl-k";
          one "composer" "toggle_shortcuts" "ctrl-k" ]
        "composer.toggle_shortcuts" "open_transcript" );
    ( "rejects shadowing editor binding in main scope",
      conflict
        [ one "composer" "submit" "ctrl-j";
          one "editor" "insert_newline" "ctrl-j" ]
        "composer.submit" "editor.insert_newline" );
    ( "rejects shadowing editor binding from outer main handler",
      conflict
        [ one "global" "copy" "ctrl-y";
          one "editor" "yank" "ctrl-y" ]
        "copy" "editor.yank" );
    ( "rejects shadowing approval binding in app scope",
      conflict
        [ one "global" "open_transcript" "y" ]
        "approval.approve" "open_transcript" );
    ( "rejects shadowing list binding in app scope",
      conflict
        [ one "global" "copy" "down" ] "list.move_down" "copy" );
    ( "supports string or array bindings",
      err_contains
        (S.resolve
           [ many "composer" "submit"
               [ "ctrl-enter"; "meta-enter" ] ])
        [ "tui.keymap.composer.submit" ]
      && bindings_eq
           (S.resolve
              [ many "composer" "submit"
                  [ "ctrl-enter"; "ctrl-shift-enter" ] ])
           "composer" "submit"
           [ "ctrl-enter"; "ctrl-shift-enter" ] );
    ( "deduplicates repeated bindings preserving first seen order",
      bindings_eq
        (S.resolve
           [ many "composer" "submit"
               [ "ctrl-enter"; "ctrl-enter";
                 "ctrl-shift-enter" ] ])
        "composer" "submit"
        [ "ctrl-enter"; "ctrl-shift-enter" ] );
    ( "falls back to global binding when context override not set",
      bindings_eq
        (S.resolve [ one "global" "queue" "ctrl-q" ])
        "composer" "queue" [ "ctrl-q" ] );
    ( "invalid global open transcript reports global path",
      err_contains
        (S.resolve [ one "global" "open_transcript" "meta-t" ])
        [ "tui.keymap.global.open_transcript" ] );
    ( "invalid global open external editor reports global path",
      err_contains
        (S.resolve
           [ one "global" "open_external_editor" "meta-g" ])
        [ "tui.keymap.global.open_external_editor" ] );
    ( "permission shortcuts reserve plain text",
      List.for_all
        (fun binding ->
          List.for_all
            (fun action ->
              is_err
                (S.resolve [ one "chat" action binding ]))
            [ "previous_permission_mode";
              "next_permission_mode"; "skip_question";
              "prompt_stack_back" ]
          && err_contains
               (S.resolve
                  [ one "chat" "previous_permission_mode"
                      binding ])
               [ "printable keys" ])
        [ "a"; "shift-a"; "2"; "space" ]
      (* cfg(windows) ctrl-alt-q arm skip-counted *)
      && (match
            S.resolve
              [ one "chat" "previous_permission_mode" "f7";
                one "chat" "next_permission_mode"
                  "ctrl-x enter" ]
          with
          | Ok _ -> true
          | Error _ -> false) );
    ( "defaults include reassignable main surface actions",
      defaults "app" "clear_terminal" = [ "ctrl-l" ]
      && defaults "app" "toggle_fast_mode" = []
      && defaults "chat" "interrupt_turn" = [ "esc" ]
      && defaults "chat" "decrease_reasoning_effort"
         = [ "alt-,"; "shift-down" ]
      && defaults "chat" "increase_reasoning_effort"
         = [ "alt-."; "shift-up" ]
      && defaults "chat" "edit_queued_message"
         = [ "shift-left"; "alt-up" ]
      && defaults "composer" "history_search_previous"
         = [ "ctrl-r" ]
      && defaults "composer" "history_search_next" = [ "ctrl-s" ]
      && defaults "editor" "kill_whole_line" = [] );
    ( "defaults include list page and jump actions",
      defaults "list" "move_up"
      = [ "up"; "ctrl-p"; "ctrl-k"; "k" ]
      && defaults "list" "move_down"
         = [ "down"; "ctrl-n"; "ctrl-j"; "j" ]
      && defaults "list" "move_left" = [ "left"; "ctrl-h" ]
      && defaults "list" "move_right" = [ "right"; "ctrl-l" ]
      && defaults "list" "page_up" = [ "page-up"; "ctrl-b" ]
      && defaults "list" "page_down" = [ "page-down"; "ctrl-f" ]
      && defaults "list" "jump_top" = [ "home" ]
      && defaults "list" "jump_bottom" = [ "end" ] );
    ( "configured main surface bindings prune reasoning aliases",
      (let r =
         S.resolve
           [ one "editor" "move_up" "shift-up";
             one "vim_text_object" "word" "shift-down" ]
       in
       bindings_eq r "editor" "move_up" [ "shift-up" ]
       && bindings_eq r "vim_text_object" "word" [ "shift-down" ]
       && bindings_eq r "chat" "decrease_reasoning_effort"
            [ "alt-," ]
       && bindings_eq r "chat" "increase_reasoning_effort"
            [ "alt-." ]) );
    ( "explicit reasoning binding conflicts with editor binding",
      conflict
        [ one "editor" "move_up" "shift-up";
          one "chat" "increase_reasoning_effort" "shift-up" ]
        "chat.increase_reasoning_effort" "editor.move_up" );
    ( "configured legacy list bindings prune new default overlaps",
      (let r =
         S.resolve
           [ one "list" "move_up" "page-up";
             one "list" "move_down" "page-down" ]
       in
       bindings_eq r "list" "move_up" [ "page-up" ]
       && bindings_eq r "list" "move_down" [ "page-down" ]
       && bindings_eq r "list" "page_up" [ "ctrl-b" ]
       && bindings_eq r "list" "page_down" [ "ctrl-f" ]) );
    ( "configured legacy list bindings can prune all new keys",
      (let r =
         S.resolve
           [ many "list" "move_up" [ "page-up"; "ctrl-b" ] ]
       in
       bindings_eq r "list" "move_up" [ "page-up"; "ctrl-b" ]
       && bindings_eq r "list" "page_up" []) );
    ( "explicit new list bindings conflict with legacy bindings",
      conflict
        [ one "list" "move_up" "page-up";
          one "list" "page_up" "page-up" ]
        "move_up" "page_up" );
    ( "configured app bindings prune new list default overlaps",
      (let r = S.resolve [ one "global" "copy" "page-down" ] in
       bindings_eq r "app" "copy" [ "page-down" ]
       && bindings_eq r "list" "page_down" [ "ctrl-f" ]) );
    ( "configured approval bindings prune new list overlaps",
      (let r =
         S.resolve [ one "approval" "approve" "home" ]
       in
       bindings_eq r "approval" "approve" [ "home" ]
       && bindings_eq r "list" "jump_top" []) );
    ( "explicit new list bindings conflict with approval bindings",
      conflict
        [ one "approval" "approve" "home";
          one "list" "jump_top" "home" ]
        "list.jump_top" "approval.approve" );
    ( "legacy vim normal bindings prune change operator default",
      (let r =
         S.resolve [ one "vim_normal" "move_left" "c" ]
       in
       bindings_eq r "vim_normal" "move_left" [ "c" ]
       && bindings_eq r "vim_normal" "start_change_operator" []) );
    ( "explicit new vim normal binding conflicts with legacy",
      conflict
        [ one "vim_normal" "move_left" "c";
          one "vim_normal" "start_change_operator" "c" ]
        "move_left" "start_change_operator" );
    ( "explicit replace mode binding conflicts with legacy",
      conflict
        [ one "vim_normal" "move_left" "shift-r";
          one "vim_normal" "enter_replace_mode" "shift-r" ]
        "move_left" "enter_replace_mode" );
    ( "legacy vim normal bindings prune substitute default",
      (let r =
         S.resolve [ one "vim_normal" "move_left" "s" ]
       in
       bindings_eq r "vim_normal" "move_left" [ "s" ]
       && bindings_eq r "vim_normal" "substitute_char" []) );
    ( "explicit new vim substitute conflicts with legacy",
      conflict
        [ one "vim_normal" "move_left" "s";
          one "vim_normal" "substitute_char" "s" ]
        "move_left" "substitute_char" );
    ( "legacy vim normal bindings prune replace default",
      (let r =
         S.resolve [ one "vim_normal" "move_left" "r" ]
       in
       bindings_eq r "vim_normal" "move_left" [ "r" ]
       && bindings_eq r "vim_normal" "replace_char" []) );
    ( "configured substitute binding prunes replace default",
      (let r =
         S.resolve [ one "vim_normal" "substitute_char" "r" ]
       in
       bindings_eq r "vim_normal" "substitute_char" [ "r" ]
       && bindings_eq r "vim_normal" "replace_char" []) );
    ( "vim normal chord prefix prunes replace default",
      (let r =
         S.resolve [ one "vim_normal" "move_line_start" "r g" ]
       in
       bindings_eq r "vim_normal" "replace_char" []
       &&
       match r with
       | Ok resolved ->
           List.exists
             (fun (c, _, spec) ->
               c = "vim_normal"
               && S.contains spec "r ")
             resolved.chords
       | Error _ -> false) );
    ( "explicit new vim replace conflicts with legacy",
      conflict
        [ one "vim_normal" "move_left" "r";
          one "vim_normal" "replace_char" "r" ]
        "move_left" "replace_char" );
    ( "legacy vim normal bindings prune repeat default",
      bindings_eq
        (S.resolve [ one "vim_normal" "move_left" "." ])
        "vim_normal" "repeat_last_change" [] );
    ( "legacy vim bindings prune new navigation defaults",
      (let r =
         S.resolve
           [ one "vim_normal" "move_left" "f";
             one "vim_operator" "motion_left" "g";
             one "vim_normal" "move_right" "t";
             one "vim_normal" "move_up" "shift-f";
             one "vim_operator" "motion_right" "shift-t" ]
       in
       bindings_eq r "vim_normal" "find_forward" []
       && bindings_eq r "vim_normal" "find_backward" []
       && bindings_eq r "vim_operator" "motion_jump_top" []
       && bindings_eq r "vim_normal" "till_forward" []
       && bindings_eq r "vim_operator" "motion_till_backward" []) );
    ( "explicit vim navigation conflicts with legacy binding",
      List.for_all
        (fun (key, action) ->
          conflict
            [ one "vim_normal" "move_left" key;
              one "vim_normal" action key ]
            "move_left" action)
        [ ("f", "find_forward"); ("t", "till_forward") ] );
    ( "vim count digits reject bindings and chord prefixes",
      List.for_all
        (fun digit ->
          List.for_all
            (fun spec ->
              spec = "0"
              || List.for_all
                   (fun (ctx, action, path) ->
                     err_contains
                       (S.resolve [ one ctx action spec ])
                       [ path; "reserved for Vim counts" ])
                   [ ( "vim_normal", "move_left",
                       "tui.keymap.vim_normal.move_left" );
                     ( "vim_operator", "motion_left",
                       "tui.keymap.vim_operator.motion_left" );
                     ( "vim_search", "forward",
                       "tui.keymap.vim_search.forward" ) ])
            [ digit; digit ^ " g" ])
        [ "0"; "1"; "2"; "3"; "4"; "5"; "6"; "7"; "8"; "9" ]
      && List.for_all
           (fun spec ->
             match
               S.resolve
                 [ one "vim_normal" "move_line_start" spec;
                   one "vim_operator" "motion_line_start" spec ]
             with
             | Ok _ -> true
             | Error _ -> false)
           [ "0"; "ctrl-1"; "ctrl-0 z"; "g 1"; "g 0" ]
      && err_contains
           (S.resolve [ one "vim_text_object" "word" "0 z" ])
           [ "reserved for Vim counts" ]
      && (match
            S.resolve [ one "vim_text_object" "word" "0" ]
          with
          | Ok _ -> true
          | Error _ -> false)
      && (match
            S.resolve
              [ one "vim_text_object" "word" "1";
                one "list" "move_up" "2" ]
          with
          | Ok _ -> true
          | Error _ -> false) );
    ( "vim search preserves custom motion bindings",
      List.for_all
        (fun (ctx, action) ->
          bindings_eq
            (S.resolve [ one ctx action "n" ])
            "vim_search" "next" []
          && is_err
               (S.resolve
                  [ one ctx action "n";
                    one "vim_search" "next" "n" ]))
        [ ("vim_normal", "move_left");
          ("vim_operator", "motion_left") ] );
    ( "vim normal chord prefix prunes repeat default",
      (let r =
         S.resolve [ one "vim_normal" "move_line_start" ". g" ]
       in
       bindings_eq r "vim_normal" "repeat_last_change" []
       &&
       match r with
       | Ok resolved ->
           List.exists
             (fun (c, _, spec) ->
               c = "vim_normal" && S.contains spec ". ")
             resolved.chords
       | Error _ -> false) );
    ( "configured legacy bindings prune new vim defaults",
      List.for_all
        (fun (key, new_action) ->
          List.for_all
            (fun (ctx, action, suffix) ->
              let entries =
                [ one ctx action (key ^ suffix) ]
              in
              let entries =
                if
                  key = "ctrl-r"
                  && (suffix <> ""
                      || ctx = "composer" || ctx = "global")
                then
                  unbind "composer" "history_search_previous"
                  :: entries
                else entries
              in
              bindings_eq (S.resolve entries) "vim_normal"
                new_action [])
            [ ("vim_normal", "move_left", "");
              ("vim_normal", "move_left", " g");
              ("vim_search", "forward", "");
              ("vim_search", "forward", " g");
              ("composer", "submit", "");
              ("global", "submit", "");
              ("global", "queue", "");
              ("global", "toggle_shortcuts", "") ])
        [ ("u", "undo"); ("ctrl-r", "redo");
          ("shift-r", "enter_replace_mode");
          ("shift-p", "paste_before");
          ("shift-x", "delete_char_backward");
          ("shift-s", "substitute_line") ] );
    ( "configured vim actions resolve chords and unbindings",
      (let r =
         S.resolve
           [ many "vim_normal" "move_left" [ "~"; "ctrl-alt-~" ];
             one "vim_normal" "move_right" "shift-~ g";
             one "vim_normal" "paste_before" "z p";
             one "vim_normal" "delete_char_backward" "z x";
             unbind "vim_normal" "substitute_line" ]
       in
       bindings_eq r "vim_normal" "toggle_case" []
       && bindings_eq r "vim_normal" "substitute_line" []
       &&
       match r with
       | Ok resolved ->
           List.for_all
             (fun action ->
               S.chord_specs resolved "vim_normal" action <> [])
             [ "paste_before"; "delete_char_backward" ]
       | Error _ -> false) );
    ( "explicit vim history conflicts with legacy bindings",
      conflict
        [ one "vim_normal" "move_left" "u";
          one "vim_normal" "undo" "u" ]
        "move_left" "undo"
      && conflict
           [ one "vim_normal" "move_left" "ctrl-r";
             one "vim_normal" "redo" "ctrl-r" ]
           "move_left" "redo" );
    ( "explicit empty arrays unbind vim history actions",
      (let r =
         S.resolve
           [ unbind "vim_normal" "undo";
             unbind "vim_normal" "redo" ]
       in
       bindings_eq r "vim_normal" "undo" []
       && bindings_eq r "vim_normal" "redo" []) );
    ( "legacy vim operator bindings prune text object defaults",
      (let r =
         S.resolve
           [ one "vim_operator" "motion_left" "i";
             one "vim_operator" "motion_right" "a" ]
       in
       bindings_eq r "vim_operator" "motion_left" [ "i" ]
       && bindings_eq r "vim_operator" "motion_right" [ "a" ]
       && bindings_eq r "vim_operator"
            "select_inner_text_object" []
       && bindings_eq r "vim_operator"
            "select_around_text_object" []) );
    ( "explicit new vim operator conflicts with legacy",
      conflict
        [ one "vim_operator" "motion_left" "i";
          one "vim_operator" "select_inner_text_object" "i" ]
        "motion_left" "select_inner_text_object" );
    ( "invalid global copy binding reports global path",
      err_contains
        (S.resolve [ one "global" "copy" "meta-o" ])
        [ "tui.keymap.global.copy" ] );
    ( "rejects conflicting editor bindings",
      conflict
        [ one "editor" "move_left" "ctrl-h";
          one "editor" "move_right" "ctrl-h" ]
        "move_left" "move_right" );
    ( "rejects conflicting pager bindings",
      conflict
        [ one "pager" "scroll_up" "ctrl-u";
          one "pager" "scroll_down" "ctrl-u" ]
        "scroll_up" "scroll_down" );
    ( "rejects conflicting list bindings",
      conflict
        [ one "list" "move_up" "up";
          one "list" "move_down" "up" ]
        "move_up" "move_down"
      && conflict
           [ one "list" "move_left" "left";
             one "list" "move_right" "left" ]
           "move_left" "move_right" );
    ( "rejects conflicting list page and jump bindings",
      conflict
        [ one "list" "page_up" "home";
          one "list" "jump_top" "home" ]
        "page_up" "jump_top" );
    ( "rejects conflicting approval bindings",
      conflict
        [ one "approval" "approve" "y";
          one "approval" "decline" "y" ]
        "approve" "decline" );
    ( "rejects conflicting approval deny binding",
      conflict
        [ one "approval" "approve" "y";
          one "approval" "deny" "y" ]
        "approve" "deny" );
    ( "rejects conflicting approval overlay accept binding",
      conflict
        [ one "list" "accept" "y" ] "list.accept"
        "approval.approve" );
    ( "rejects conflicting approval overlay cancel binding",
      conflict
        [ one "list" "cancel" "c" ] "list.cancel"
        "approval.cancel" );
    ( "reassignable fixed shortcuts conflict until unbound",
      conflict
        [ one "global" "copy" "alt-." ] "copy"
        "chat.increase_reasoning_effort"
      && bindings_eq
           (S.resolve
              [ one "global" "copy" "alt-.";
                unbind "chat" "increase_reasoning_effort" ])
           "app" "copy" [ "alt-." ] );
    ( "kill whole line can be assigned without default",
      bindings_eq
        (S.resolve
           [ one "editor" "kill_whole_line" "ctrl-shift-u" ])
        "editor" "kill_whole_line" [ "ctrl-shift-u" ] );
    ( "kill whole line conflicts until kill line start unbound",
      conflict
        [ one "editor" "kill_whole_line" "ctrl-u" ]
        "kill_line_start" "kill_whole_line"
      && bindings_eq
           (S.resolve
              [ one "editor" "kill_whole_line" "ctrl-u";
                unbind "editor" "kill_line_start" ])
           "editor" "kill_whole_line" [ "ctrl-u" ] );
    ( "toggle fast mode can be assigned without default",
      bindings_eq
        (S.resolve
           [ one "global" "toggle_fast_mode" "ctrl-shift-f" ])
        "app" "toggle_fast_mode" [ "ctrl-shift-f" ] );
    ( "toggle fast mode conflicts with main surface bindings",
      conflict
        [ one "global" "toggle_fast_mode" "ctrl-l" ]
        "clear_terminal" "toggle_fast_mode" );
    ( "agents overview can be remapped and rejects conflicts",
      (let base =
         [ one "global" "open_agents" "f12";
           one "agents" "search" "f6";
           one "agents" "new_task" "f7";
           one "agents" "resume" "f5";
           one "agents" "rename" "f9";
           one "agents" "stop" "f10";
           one "agents" "toggle_grouping" "f8" ]
       in
       (let r = S.resolve base in
        bindings_eq r "app" "open_agents" [ "f12" ]
        && bindings_eq r "agents" "search" [ "f6" ]
        && bindings_eq r "agents" "new_task" [ "f7" ]
        && bindings_eq r "agents" "resume" [ "f5" ]
        && bindings_eq r "agents" "rename" [ "f9" ]
        && bindings_eq r "agents" "stop" [ "f10" ]
        && bindings_eq r "agents" "toggle_grouping" [ "f8" ])
       && conflict
            (one "agents" "resume" "f6" :: base) "resume"
            "search"
       && (let r =
             S.resolve
               (one "agents" "toggle_grouping" "right" :: base)
           in
           match r with
           | Ok resolved ->
               List.mem "right"
                 (S.bindings resolved "list" "move_right")
           | Error _ -> false)
       && conflict
            (one "agents" "stop" "f9" :: base) "rename" "stop"
       && conflict
            (one "global" "open_agents" "ctrl-t" :: base)
            "open_agents" "open_transcript"
       && conflict
            (one "agents" "stop" "ctrl-c" :: base) "stop"
            "fixed.interrupt_or_quit"
       && err_contains
            (S.resolve (one "agents" "stop" "ctrl-z" :: base))
            [ "suspend" ]
       && err_contains
            (S.resolve
               (one "global" "open_agents" "ctrl-z" :: base))
            [ "suspend" ]
       && (let r =
             S.resolve (one "agents" "search" "right" :: base)
           in
           bindings_eq r "agents" "search" [ "right" ]
           && bindings_eq r "list" "move_right"
                (defaults "list" "move_right"))
       && bindings_eq
            (S.resolve [ one "list" "move_right" "ctrl-r" ])
            "agents" "rename" [ "r" ]
       && (match S.resolve [ one "agents" "search" "s" ] with
           | Ok _ -> true
           | Error _ -> false)
       && err_contains
            (S.resolve [ one "agents" "stop" "backspace" ])
            [ "backspace" ]
       (* cfg(windows) AltGr arm skip-counted *)
       && err_contains
            (S.resolve
               [ one "agents" "stop" "backspace f10" ])
            [ "backspace" ]
       && List.for_all
            (fun binding ->
              match
                S.resolve [ one "agents" "stop" binding ]
              with
              | Ok _ -> true
              | Error _ -> false)
            [ "alt-backspace"; "ctrl-backspace" ]) );
    ( "grouping yields to workspace chord only when active",
      (let entries =
         [ unbind "global" "open_external_editor";
           one "global" "focus_main_composer" "ctrl-g c" ]
       in
       bindings_eq
         (S.resolve ~workspace:true entries)
         "agents" "toggle_grouping" []
       && bindings_eq (S.resolve entries) "agents"
            "toggle_grouping"
            (defaults "agents" "toggle_grouping")) );
    ( "agents resume default yields to custom shortcuts",
      List.for_all
        (fun binding ->
          bindings_eq
            (S.resolve [ one "agents" "search" binding ])
            "agents" "resume" []
          && is_err
               (S.resolve
                  [ one "agents" "search" binding;
                    one "agents" "resume" "o" ]))
        [ "o"; "o f6" ] );
    ( "toggle side conversation remapped and rejects conflicts",
      List.for_all
        (fun (pane, section, action) ->
          err_contains
            (S.resolve ~workspace:true
               [ one "global" pane "f8";
                 one section action "f8" ])
            [ "global." ^ pane; action ])
        [ ("hide_pane", "pager", "page_up");
          ("hide_pane", "list", "move_down");
          ("focus_main_composer", "pager", "page_up");
          ("focus_sidebar_content", "list", "move_down");
          ("focus_pane_left", "list", "move_down");
          ("focus_pane_right", "pager", "page_up");
          ("toggle_pane_zoom", "pager", "page_up") ]
      && List.for_all
           (fun action ->
             err_contains
               (S.resolve ~workspace:true
                  [ one "global" action "ctrl-z" ])
               [ "suspend" ])
           [ "hide_pane"; "focus_main_composer";
             "focus_sidebar_content"; "focus_pane_left";
             "focus_pane_right"; "toggle_pane_zoom" ]
      && bindings_eq
           (S.resolve
              [ one "global" "toggle_side_conversation" "f12" ])
           "app" "toggle_side_conversation" [ "f12" ]
      && conflict
           [ one "global" "toggle_side_conversation" "ctrl-l" ]
           "clear_terminal" "toggle_side_conversation" );
    ( "toggle side default yields to configured bindings",
      List.for_all
        (fun binding ->
          let r =
            S.resolve
              [ one "global" "open_transcript" binding ]
          in
          bindings_eq r "app" "open_transcript" [ binding ]
          && bindings_eq r "app" "toggle_side_conversation" [])
        [ "ctrl-/"; "ctrl-7" ]
      && (match
            S.resolve ~workspace:true
              [ one "global" "open_transcript" "leader left";
                one "global" "focus_pane_right" "f12 b";
                one "global" "toggle_pane_zoom" "f12 z" ]
          with
          | Ok resolved ->
              S.chord_specs resolved "app" "focus_pane_left"
              = [ "leader h" ]
              && S.chord_specs resolved "app" "focus_pane_right"
                 = [ "f12 b" ]
              && S.chord_specs resolved "app" "toggle_pane_zoom"
                 = [ "f12 z" ]
          | Error _ -> false)
      && bindings_eq
           (S.resolve
              [ one "global" "open_transcript" "ctrl-/";
                one "global" "copy" "ctrl-7" ])
           "app" "toggle_side_conversation" [] );
    ( "pane binding shadows side toggle only in workspace",
      List.for_all
        (fun action ->
          let entries = [ one "global" action "ctrl-/" ] in
          bindings_eq (S.resolve entries) "app"
            "toggle_side_conversation"
            (defaults "app" "toggle_side_conversation")
          && bindings_eq
               (S.resolve ~workspace:true entries)
               "app" "toggle_side_conversation" [])
        [ "focus_pane_right"; "focus_sidebar_tabs" ] );
    ( "explicit side toggle rejects legacy ctrl slash alias",
      conflict
        [ one "global" "open_transcript" "ctrl-7";
          one "global" "toggle_side_conversation" "ctrl-/" ]
        "open_transcript" "toggle_side_conversation" );
    ( "rejects main bindings colliding with fixed shortcuts",
      conflict
        [ one "composer" "submit" "ctrl-v" ] "composer.submit"
        "fixed.paste_image" );
    ( "interrupt turn allows escape and can be remapped",
      bindings_eq (S.resolve []) "chat" "interrupt_turn"
        [ "esc" ]
      && bindings_eq
           (S.resolve [ one "chat" "interrupt_turn" "f12" ])
           "chat" "interrupt_turn" [ "f12" ]
      && bindings_eq
           (S.resolve [ unbind "chat" "interrupt_turn" ])
           "chat" "interrupt_turn" [] );
    ( "interrupt turn rejects other fixed shortcuts",
      conflict
        [ one "chat" "interrupt_turn" "ctrl-v" ]
        "chat.interrupt_turn" "fixed.paste_image" );
    ( "interrupt rejects question navigation bindings",
      conflict
        [ one "chat" "interrupt_turn" "f12";
          one "list" "move_right" "f12" ]
        "chat.interrupt_turn" "list.move_right" );
    ( "interrupt rejects question back and skip bindings",
      List.for_all
        (fun (key, action) ->
          if key = "alt-down" then
            conflict
              [ one "chat" "interrupt_turn" key;
                one "chat" "prompt_stack_back" key ]
              "chat.interrupt_turn" action
          else
            bindings_eq
              (S.resolve [ one "chat" "interrupt_turn" key ])
              "chat" "skip_question" []
            && conflict
                 [ one "chat" "interrupt_turn" key;
                   one "chat" "skip_question" "ctrl-]" ]
                 "chat.interrupt_turn" action)
        [ ("alt-down", "chat.prompt_stack_back");
          ("ctrl-]", "chat.skip_question");
          ("ctrl-5", "chat.skip_question");
          ("ctrl-] x", "chat.skip_question");
          ("ctrl-5 x", "chat.skip_question") ] );
    ( "rejects pager bindings colliding with backtrack keys",
      conflict
        [ one "pager" "close" "left" ] "close"
        "fixed.transcript_edit_previous" );
    ( "parses function keys and rejects out of range",
      S.parse_binding "f1" = Some "f1"
      && S.parse_binding "f24" = Some "f24"
      && S.parse_binding "f25" = None );
    ( "parses all named non character keys",
      List.for_all
        (fun spec -> S.parse_binding spec = Some spec)
        [ "tab"; "backspace"; "esc"; "delete"; "up"; "down";
          "left"; "right"; "home"; "end"; "page-up";
          "page-down"; "space" ]
      && S.parse_binding "minus" = Some "-" );
    ( "rejects modifier only and nonnumeric function specs",
      S.parse_binding "ctrl" = None
      && S.parse_binding "ff" = None );
    ( "parses minus alias and legacy literal minus",
      S.parse_binding "alt-minus" = Some "alt--"
      && S.parse_binding "alt--" = Some "alt--"
      && S.parse_binding "-" = Some "-" );
    ( "explicit empty array unbinds action",
      bindings_eq
        (S.resolve [ unbind "composer" "toggle_shortcuts" ])
        "composer" "toggle_shortcuts" []
      &&
      match
        S.resolve ~workspace:true
          [ unbind "global" "hide_pane";
            unbind "global" "hide_all_sidebars";
            unbind "global" "focus_sidebar_content";
            unbind "global" "focus_pane_right" ]
      with
      | Ok resolved ->
          List.for_all
            (fun action ->
              S.primary_binding
                (S.bindings resolved "app" action)
              = None)
            [ "hide_pane"; "hide_all_sidebars";
              "focus_sidebar_content"; "focus_pane_right" ]
      | Error _ -> false );
    ( "raw output toggle defaults to alt r",
      defaults "app" "toggle_raw_output" = [ "alt-r" ] );
    ( "raw output toggle can be remapped",
      bindings_eq
        (S.resolve [ one "global" "toggle_raw_output" "f12" ])
        "app" "toggle_raw_output" [ "f12" ] );
    ( "default editor insert newline includes current aliases",
      defaults "editor" "insert_newline"
      = [ "ctrl-j"; "ctrl-m"; "enter"; "shift-enter";
          "alt-enter" ] );
    ( "primary binding returns first or none",
      S.primary_binding [ "ctrl-a"; "shift-b" ] = Some "ctrl-a"
      && S.primary_binding [] = None );
    ( "defaults pass conflict validation",
      S.validate_defaults ()
      && (let r =
            S.resolve [ one "global" "leader" "ctrl-r" ]
          in
          bindings_eq r "composer" "history_search_previous"
            [ "ctrl-r" ]
          && bindings_eq r "chat" "open_presets" []
          && bindings_eq r "app" "select_transcript" [])
      && List.for_all
           (fun leader ->
             let r =
               S.resolve [ one "global" "leader" leader ]
             in
             bindings_eq r "pager" "page_up"
               (defaults "pager" "page_up")
             && bindings_eq r "pager" "page_down"
                  (defaults "pager" "page_down")
             && bindings_eq r "chat" "open_presets" []
             && bindings_eq r "app" "select_transcript" [])
           [ "page-up"; "page-down" ] );
  ]
