(* par252: subagent/task/background/todo TUI parity vs upstream
   v2.6.6 (packages/tui/src/routes/session/composer/
   {subagents-tab,shell-tab,jobs-tab,terminals-tab,tabs,index},
   routes/session/index.tsx Subagent/TodoWrite/BackgroundToolHint,
   component/todo-item.tsx, util/{todo,session}.ts,
   config/keybind.ts composer keys).
   Fixes locked here:
   - subagents picker: active/inactive filter (initial active,
     ctrl+a toggles, selection/scroll reset), tree order with
     ├─/└─ prefixes, "{Agent}: {title}" labels (SessionInfo.agent,
     else the title's "@agent subagent" stripped, else Subagent),
     active = running or owning running jobs in its tree,
     selection lands on the current session's row.
   - composer navigation: up at the top closes (subagent/shell/
     script), down wraps, empty down is a no-op, selection clamps
     when the list shrinks, 5-row scroll window (subagents center,
     shell/jobs center only when leaving the viewport), hints
     (interrupt only for an active selection, show inactive/active
     on ctrl+a, shortcuts resolved through keybinds), composer.*
     keys resolve through keybinds.
   - todo row wraps content under the marker column; cancelled
     strikes the content only.
   - subagent row: an empty sessionID is not a continuation. *)

open Ocaml_opencode_lib

let check name cond = if not cond then failwith ("test_par252: " ^ name)

let contains haystack needle =
  let h = String.length haystack and n = String.length needle in
  let rec go i = i + n <= h && (String.sub haystack i n = needle || go (i + 1)) in
  n = 0 || go 0

let join = String.concat "\n"

let step composer key = fst (Tui_sidebar.step_composer composer key)

let () =
  (* --- composer filter / hints / empty text --- *)
  let composer =
    Tui_sidebar.create_composer ~open_:true ~color_enabled:false
      ~subagent_all:
        [
          ("ses_a", "Explore: scan", "", true);
          ("ses_b", "General: write", "", false);
          ("ses_c", "Explore: more", "", true);
        ]
      ()
  in
  check "filter initial active"
    (Tui_sidebar.composer_entries composer
    = [ "Explore: scan"; "Explore: more" ]);
  check "hints active"
    (Tui_sidebar.composer_hints composer
    = [ ("interrupt", "ctrl+d"); ("show inactive", "ctrl+a") ]);
  let composer = step composer Tui_sidebar.Ctrl_a in
  check "ctrl+a shows inactive"
    (Tui_sidebar.composer_entries composer = [ "General: write" ]
    && composer.selected = 0);
  check "hints inactive: no interrupt"
    (Tui_sidebar.composer_hints composer = [ ("show active", "ctrl+a") ]);
  let composer = step composer Tui_sidebar.Ctrl_a in
  check "ctrl+a back to active"
    (List.length (Tui_sidebar.composer_entries composer) = 2);
  (* ctrl+a on other tabs does not toggle *)
  let shell = step composer Tui_sidebar.Right in
  let shell = step shell Tui_sidebar.Ctrl_a in
  check "ctrl+a shell no toggle" shell.Tui_sidebar.subagents_active;
  (* empty texts follow the filter *)
  let empty_active =
    Tui_sidebar.create_composer ~open_:true ~color_enabled:false ()
  in
  check "empty active text"
    (contains
       (join (Tui_sidebar.render_composer ~width:60 empty_active))
       "No active subagents");
  let empty_inactive = step empty_active Tui_sidebar.Ctrl_a in
  check "empty inactive text"
    (contains
       (join (Tui_sidebar.render_composer ~width:60 empty_inactive))
       "No inactive subagents");
  (* hint shortcuts resolve through keybinds, "" when unbound *)
  let composer =
    Tui_sidebar.create_composer ~open_:true ~color_enabled:false
      ~hint_shortcuts:[ ("composer.subagent.interrupt", "") ]
      ~subagent_all:[ ("ses_a", "Explore: scan", "", true) ]
      ()
  in
  check "hint unbound shortcut empty"
    (Tui_sidebar.composer_hints composer
    = [ ("interrupt", ""); ("show inactive", "ctrl+a") ]);

  (* --- navigation: up closes at top, down wraps --- *)
  let composer =
    Tui_sidebar.create_composer ~open_:true ~color_enabled:false
      ~entries:[ (Tui_sidebar.Subagents, [ "a"; "b"; "c" ]) ]
      ()
  in
  let composer, action =
    Tui_sidebar.step_composer composer Tui_sidebar.Up
  in
  check "up at top closes"
    (action = Tui_sidebar.Close_composer && not composer.open_);
  let composer =
    Tui_sidebar.create_composer ~open_:true ~color_enabled:false
      ~entries:[ (Tui_sidebar.Subagents, [ "a"; "b"; "c" ]) ]
      ()
  in
  let composer = step composer Tui_sidebar.Down in
  let composer = step composer Tui_sidebar.Down in
  check "down moves" (composer.selected = 2);
  let composer = step composer Tui_sidebar.Down in
  check "down wraps" (composer.selected = 0);
  let composer = step composer Tui_sidebar.Down in
  let composer = step composer Tui_sidebar.Up in
  check "up moves back, stays open"
    (composer.selected = 0 && composer.open_);
  (* empty down is a no-op, empty up still closes *)
  let empty =
    Tui_sidebar.create_composer ~open_:true ~color_enabled:false ()
  in
  let empty = step empty Tui_sidebar.Down in
  check "empty down no-op" (empty.open_ && empty.selected = 0);
  let empty, action = Tui_sidebar.step_composer empty Tui_sidebar.Up in
  check "empty up closes"
    (action = Tui_sidebar.Close_composer && not empty.open_);
  (* selection clamps when the list shrinks *)
  let composer =
    {
      (Tui_sidebar.create_composer ~open_:true ~color_enabled:false
         ~entries:[ (Tui_sidebar.Subagents, [ "a"; "b" ]) ]
         ())
      with
      Tui_sidebar.selected = 7;
    }
  in
  let composer, action =
    Tui_sidebar.step_composer composer Tui_sidebar.Return
  in
  check "select clamps to last"
    (composer.selected = 1
    && action = Tui_sidebar.Select_entry (Tui_sidebar.Subagents, 1));

  (* --- 5-row scroll window --- *)
  let many = List.init 9 (fun i -> "entry" ^ string_of_int i) in
  let composer =
    Tui_sidebar.create_composer ~open_:true ~color_enabled:false
      ~entries:[ (Tui_sidebar.Subagents, many) ]
      ()
  in
  let text = join (Tui_sidebar.render_composer ~width:60 composer) in
  check "window shows 5"
    (contains text "entry4" && not (contains text "entry5"));
  (* subagents moveTo centers *)
  let composer =
    List.fold_left
      (fun c _ -> step c Tui_sidebar.Down)
      composer [ 1; 2; 3; 4; 5; 6 ]
  in
  check "subagent scroll centers"
    (composer.selected = 6 && composer.scroll = 4);
  let text = join (Tui_sidebar.render_composer ~width:60 composer) in
  check "window follows selection"
    (contains text "entry8" && not (contains text "entry3"));
  (* shell scrolls only when the selection leaves the viewport *)
  let shell =
    Tui_sidebar.create_composer ~open_:true ~color_enabled:false
      ~default_tab:Tui_sidebar.Shell
      ~entries:[ (Tui_sidebar.Shell, many) ]
      ()
  in
  let shell =
    List.fold_left (fun c _ -> step c Tui_sidebar.Down) shell [ 1; 2; 3; 4 ]
  in
  check "shell no scroll inside viewport"
    (shell.selected = 4 && shell.scroll = 0);
  let shell = step shell Tui_sidebar.Down in
  check "shell centers when leaving viewport"
    (shell.selected = 5 && shell.scroll = 3);

  (* each tab keeps its own selection across tab switches *)
  let composer =
    Tui_sidebar.create_composer ~open_:true ~color_enabled:false
      ~entries:
        [
          (Tui_sidebar.Subagents, [ "a"; "b"; "c" ]);
          (Tui_sidebar.Shell, [ "ls"; "pwd" ]);
        ]
      ()
  in
  let composer = step composer Tui_sidebar.Down in
  let composer = step composer Tui_sidebar.Down in
  let composer = step composer Tui_sidebar.Right in
  check "shell tab starts at top" (composer.selected = 0);
  let composer = step composer Tui_sidebar.Down in
  let composer = step composer Tui_sidebar.Left in
  check "subagents selection restored" (composer.selected = 2);
  let composer = step composer Tui_sidebar.Right in
  check "shell selection restored" (composer.selected = 1);

  (* --- app: family tree, labels, filter, current selection --- *)
  Background_jobs.clear ();
  let parent = Session.create "ses_root" in
  let state =
    Tui_wiring.create_state ~width:100 ~height:30 ~directory:"."
      ~data:Tui_wiring.empty_data parent
  in
  let entry id parent_id ?agent title =
    Tui_dialog.make_session_entry ~id ?parent_id ?agent ~title ()
  in
  let state =
    Tui_app.set_sessions state
      [
        entry "ses_root" None "Root";
        entry "ses_a" (Some "ses_root") "scan the tree (@explore subagent)";
        entry "ses_a1" (Some "ses_a") ~agent:"general" "nested work";
        entry "ses_b" (Some "ses_root") "idle child";
        entry "ses_other" None "Other root";
        entry "ses_x" (Some "ses_other") "foreign child";
      ]
  in
  (* a running shell job in the grandchild makes the whole chain
     active; the idle sibling stays inactive *)
  let _job =
    Background_jobs.register ~session_id:"ses_a1"
      ~kind:Background_jobs.Shell ~id:"shell_nested" ~command:"sleep 9" ()
  in
  let state, _ = Tui_app.dispatch_command state "session.child.first" in
  check "picker opens on subagents"
    (state.composer.open_
    && state.composer.active_tab = Tui_sidebar.Subagents);
  check "active filter hides idle + foreign"
    (List.assoc Tui_sidebar.Subagents state.composer.entry_ids
    = [ "ses_a"; "ses_a1" ]);
  check "labels: agent from title stripped, tree prefix"
    (List.assoc Tui_sidebar.Subagents state.composer.entries
    = [ "Explore: scan the tree ()"; "└─ General: nested work" ]);
  (* footer pill: the direct child counts once for the chain *)
  let text =
    join (Tui_app.render_lines ~color:false ~width:100 ~height:30 state)
  in
  check "footer pill counts direct chain once" (contains text "1 working");
  (* ctrl+a through the event layer shows the idle sibling *)
  let state, _ =
    Tui_app.step_term_event state (`Key (`ASCII 'a', [ `Ctrl ]))
  in
  check "ctrl+a inactive entries"
    (List.assoc Tui_sidebar.Subagents state.composer.entry_ids
    = [ "ses_b" ]
    && List.assoc Tui_sidebar.Subagents state.composer.entries
       = [ "Subagent: idle child" ]);
  let state, _ =
    Tui_app.step_term_event state (`Key (`ASCII 'a', [ `Ctrl ]))
  in
  check "ctrl+a back to active"
    (List.assoc Tui_sidebar.Subagents state.composer.entry_ids
    = [ "ses_a"; "ses_a1" ]);
  (* up at the top closes the picker *)
  let state, _ =
    Tui_app.step_term_event state (`Key (`Arrow `Up, []))
  in
  check "up at top closes picker" (not state.composer.open_);
  Background_jobs.clear ();

  (* selection lands on the current child row: a child session
     mounts the picker by default (par342 composerVisible), so
     the row is chosen at switch time, not by child.first *)
  let child = Session.create ~parentID:"ses_root" "ses_a1" in
  let _job =
    Background_jobs.register ~session_id:"ses_a1"
      ~kind:Background_jobs.Shell ~id:"shell_nested2" ~command:"sleep 9" ()
  in
  let state = Tui_app.switch_session state child in
  check "selection on current child" (state.composer.selected = 1);
  Background_jobs.clear ();

  (* --- todo row wrap + strike scope --- *)
  let tool name state =
    Message.Tool
      {
        id = "tool-1";
        name;
        executed = None;
        native = None;
        state;
        time_created = 0L;
        time_ran = None;
        time_completed = None;
      }
  in
  let str k v = (k, Message.String v) in
  let todo_part =
    tool "todowrite"
      (Message.Completed
         {
           input =
             [
               ( "todos",
                 Message.Array
                   [
                     Message.Object
                       [
                         str "content"
                           "a very long cancelled todo item that wraps";
                         str "status" "cancelled";
                       ];
                   ] );
             ];
           content = [];
           metadata = None;
         })
  in
  let text =
    join (Tui_message.tool_part_lines ~color:false ~width:36 todo_part)
  in
  check "todo wraps under marker"
    (contains text "[-] a very long cancelled"
    && contains text "    item that wraps");
  let colored =
    join (Tui_message.tool_part_lines ~color:true ~width:36 todo_part)
  in
  check "cancelled strikes content only"
    (contains colored "[-] " && contains colored "\027[9m"
    && not (contains colored "\027[9m[-]"));

  (* --- subagent row continuation --- *)
  let subagent_part session_id =
    tool "task"
      (Message.Completed
         {
           input =
             [
               str "description" "scan";
               str "agent" "explore";
               str "sessionID" session_id;
             ];
           content = [];
           metadata = None;
         })
  in
  let text =
    join
      (Tui_message.tool_part_lines ~color:false ~width:80
         (subagent_part ""))
  in
  check "empty sessionID not continuation"
    (contains text "Explore Subagent — scan");
  let text =
    join
      (Tui_message.tool_part_lines ~color:false ~width:80
         (subagent_part "ses_child"))
  in
  check "sessionID continuation"
    (contains text "Continue subagent — scan");
  (* session.background is a keybind-only command, dispatchable *)
  let _state, action = Tui_app.dispatch_command state "session.background" in
  check "session.background dispatch" (action = Tui_app.Background);
  print_endline "test_par252 ok"
