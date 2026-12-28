(* par279: terminal pane / diff / review rescan vs opencode
   v2.6.6 (feature-plugins/system/diff-viewer.tsx +
   diff-viewer-file-menu.tsx, cli-rs plugins/diffs/{mod,viewer,
   file_menu}.rs, ui/pane-resize.ts, routes/session/composer/
   terminals-tab.tsx, context/session-terminals.tsx).

   Gaps fixed:
   - file menu toggle is toggleFileReviewed: toggling another
     file does not navigate away from the current one (reading
     position anchored), toggling the current file in
     single-patch advances/exhausts; ctrl+c closes the menu
     only, one level.
   - diff help is a dialog: esc/ctrl+c close it only, the help
     key does not toggle it shut.
   - re-picking the shown diff source, or a base that changes
     nothing / that the source does not need, loads nothing
     and resets nothing; Last turn is not offered on home;
     the Base row names the base, not "vs <base>".
   - pane resize: a no-move boundary click never resizes, and
     a second press within 300ms resets the pane to its
     default width.
   - terminals tab: preselects the visible terminal (or
     nothing), up/down wrap through entries + "+ New
     terminal", select with nothing selected is a no-op. *)

open Ocaml_opencode_lib

let check name cond = if not cond then failwith ("par279: " ^ name)

let contains haystack needle =
  let h = String.length haystack and n = String.length needle in
  let rec go i = i + n <= h && (String.sub haystack i n = needle || go (i + 1)) in
  n = 0 || go 0

let make_state ?(width = 160) ?(height = 40) ?(home = false) () =
  let session =
    if home then Session.create_new ()
    else Session.create_new ~title:"Fix the parser" ()
  in
  if not home then Session.add_user session "first question";
  let tui =
    Tui.create ~agent:"build" ~model:"big-pickle" ~provider:"opencode"
      ~directory:"/tmp/proj" ~color_enabled:false session
  in
  Tui_app.create ~width ~height tui

let lines_text state =
  Tui_app.render_lines ~color:false ~width:(Tui_app.width state)
    ~height:(Tui_app.height state) state
  |> String.concat "\n"

let step state event = Tui_app.step_term_event state event
let key c = `Key (`ASCII c, [])
let enter = `Key (`ASCII 'M', [ `Ctrl ])
let ctrl_c = `Key (`ASCII 'c', [ `Ctrl ])
let escape = `Key (`Escape, [])

let diff_file file patch : Tui_feature.diff_file =
  { file; patch; additions = 1; deletions = 1; status = "modified" }

let files =
  [
    diff_file "src/a.ml" "@@ -1 +1 @@\n-old\n+new\n";
    diff_file "src/b.ml" "@@ -1 +1 @@\n-x\n+y\n";
  ]

let with_diff ?home ?height ?(source = "working") ?detail ?base
    ?(diff_files = files) () =
  let state = make_state ?home ?height () in
  let state =
    Tui_app.set_screens state
      {
        Tui_screens.default_data with
        diff_files;
        diff_source = source;
        diff_source_detail = detail;
        diff_base = base;
      }
  in
  fst (Tui_app.dispatch_command state "diff.open")

let () =
  (* --- file menu: toggling another file does not navigate --- *)
  let long_patch =
    "@@ -1,30 +1,30 @@\n"
    ^ String.concat ""
        (List.init 30 (fun i -> Printf.sprintf " line %d\n" i))
  in
  let state =
    with_diff ~height:20
      ~diff_files:
        [ diff_file "src/a.ml" long_patch; diff_file "src/b.ml" long_patch ]
      ()
  in
  let state =
    { state with Tui_app.diff_selected = Some 0; diff_scroll = 5 }
  in
  let state = { state with Tui_app.diff_menu = Some (1, 90, 4) } in
  let state, _ = step state enter in
  check "menu marks other file"
    (state.Tui_app.diff_reviewed = [ "src/b.ml" ]);
  check "menu keeps selection" (state.Tui_app.diff_selected = Some 0);
  check "menu keeps scroll" (state.Tui_app.diff_scroll = 5);
  (* reopening a file above keeps the selected card in place:
     scroll shifts by the reopened card's growth *)
  let state =
    {
      state with
      Tui_app.diff_selected = Some 1;
      diff_scroll = 30;
      diff_menu = Some (0, 90, 4);
    }
  in
  let state, _ = step state enter in
  check "menu reopen above marks"
    (List.sort compare state.Tui_app.diff_reviewed
     = [ "src/a.ml"; "src/b.ml" ]);
  check "menu reopen keeps selection" (state.Tui_app.diff_selected = Some 1);
  check "menu closed" (state.Tui_app.diff_menu = None);
  (* ctrl+c closes the menu only *)
  let state = { state with Tui_app.diff_menu = Some (0, 90, 4) } in
  let state, _ = step state ctrl_c in
  check "ctrl+c closes menu" (state.Tui_app.diff_menu = None);
  check "ctrl+c keeps diff"
    (match state.Tui_app.panel with Some (Tui_app.Diff, _) -> true | _ -> false);
  check "ctrl+c did not toggle"
    (List.sort compare state.Tui_app.diff_reviewed
     = [ "src/a.ml"; "src/b.ml" ]);

  (* --- single-patch menu toggle advances, then exhausts --- *)
  let state = with_diff () in
  let state =
    {
      state with
      Tui_app.diff_single = true;
      diff_selected = Some 0;
      diff_menu = Some (0, 90, 4);
    }
  in
  let state, _ = step state enter in
  check "single menu advances" (state.Tui_app.diff_selected = Some 1);
  check "single menu marked" (state.Tui_app.diff_reviewed = [ "src/a.ml" ]);
  let state = { state with Tui_app.diff_menu = Some (1, 90, 4) } in
  let state, _ = step state enter in
  check "single menu exhausts" (state.Tui_app.diff_exhausted = Some 1);
  let state, _ = step state (key 'm') in
  check "exhausted mark is a no-op"
    (List.sort compare state.Tui_app.diff_reviewed
     = [ "src/a.ml"; "src/b.ml" ]);

  (* --- diff help is a dialog over the viewer --- *)
  let state = with_diff () in
  let state, _ = step state (key '?') in
  check "help opens" state.Tui_app.diff_help;
  let state, _ = step state (key '?') in
  check "help key does not toggle shut" state.Tui_app.diff_help;
  let state, _ = step state escape in
  check "esc closes help only"
    ((not state.Tui_app.diff_help)
     &&
     match state.Tui_app.panel with
     | Some (Tui_app.Diff, _) -> true
     | _ -> false);
  let state, _ = step state (key '?') in
  let state, _ = step state ctrl_c in
  check "ctrl+c closes help only"
    ((not state.Tui_app.diff_help)
     &&
     match state.Tui_app.panel with
     | Some (Tui_app.Diff, _) -> true
     | _ -> false);
  let state, _ = step state escape in
  check "esc then closes diff" (state.Tui_app.panel = None);

  (* --- source/base picks that change nothing load nothing --- *)
  let state = with_diff ~source:"working" ~detail:"vs HEAD" () in
  let state =
    {
      state with
      Tui_app.diff_reviewed = [ "src/a.ml" ];
      diff_selected = Some 0;
      diff_scroll = 1;
    }
  in
  let state, action =
    Tui_app.select_dialog state Tui_app.Diff_source "working"
  in
  check "same source no load" (action = Tui_app.Continue);
  check "same source keeps reviewed"
    (state.Tui_app.diff_reviewed = [ "src/a.ml" ]
     && state.Tui_app.diff_selected = Some 0);
  let state, action =
    Tui_app.select_dialog state Tui_app.Diff_base "main"
  in
  check "base pick under working no load" (action = Tui_app.Continue);
  check "base pick remembered" (state.Tui_app.screens.diff_base = Some "main");
  check "base pick keeps reviewed"
    (state.Tui_app.diff_reviewed = [ "src/a.ml" ]);
  let state = with_diff ~source:"branch" ~detail:"vs main" ~base:"main" () in
  let state = { state with Tui_app.diff_reviewed = [ "src/a.ml" ] } in
  let state, action = Tui_app.select_dialog state Tui_app.Diff_base "main" in
  check "same base no load" (action = Tui_app.Continue);
  check "same base keeps reviewed"
    (state.Tui_app.diff_reviewed = [ "src/a.ml" ]);
  let state, action = Tui_app.select_dialog state Tui_app.Diff_base "dev" in
  check "changed base loads" (action = Tui_app.Command "diff.base:dev");
  check "changed base resets reviewed" (state.Tui_app.diff_reviewed = []);
  let _, action =
    Tui_app.select_dialog (with_diff ~source:"working" ())
      Tui_app.Diff_source "branch"
  in
  check "changed source loads" (action = Tui_app.Command "diff.source:branch");

  (* --- source dialog: no Last turn on home, Base named --- *)
  let state = with_diff ~home:true ~source:"branch" ~detail:"vs main" () in
  let state, _ = step state (key 'd') in
  let text = lines_text state in
  check "home has no last turn" (not (contains text "Last turn"));
  check "home has uncommitted" (contains text "Uncommitted");
  check "base row names the base"
    (contains text "Base" && contains text "main"
     && not (contains text "vs main"));
  let state = with_diff ~source:"branch" ~detail:"vs main" () in
  let state, _ = step state (key 'd') in
  check "session has last turn" (contains (lines_text state) "Last turn");
  (* esc from the source dialog returns to the viewer intact *)
  let state = with_diff ~source:"working" () in
  let state = { state with Tui_app.diff_reviewed = [ "src/a.ml" ] } in
  let state, _ = step state (key 'd') in
  let state, _ = step state escape in
  check "source dialog esc returns to diff"
    ((match state.Tui_app.panel with
      | Some (Tui_app.Diff, _) -> true
      | _ -> false)
     && state.Tui_app.diff_reviewed = [ "src/a.ml" ]
     && state.Tui_app.diff_docked);

  (* --- pane resize double-click reset --- *)
  let state = make_state () in
  let state =
    Tui_app.open_terminal_pane state ~title:"Terminal" ~cols:80 ~rows:40
  in
  let step_at now state event = Tui_app.step_term_event ~now state event in
  (* a no-move click on the handle does not resize *)
  let state, _ = step_at 1000. state (`Mouse (`Press `Left, (79, 5), [])) in
  let state, _ = step_at 1000.05 state (`Mouse (`Release, (80, 5), [])) in
  check "no-move click keeps width" (state.Tui_app.pane_width = None);
  (* drag the pane narrower, then double-click the handle *)
  let state, _ = step_at 1001. state (`Mouse (`Press `Left, (79, 5), [])) in
  let state, _ = step_at 1001.05 state (`Mouse (`Drag, (100, 5), [])) in
  let state, _ = step_at 1001.1 state (`Mouse (`Release, (100, 5), [])) in
  check "dragged narrower" (state.Tui_app.pane_width = Some 59);
  let state, _ = step_at 1002. state (`Mouse (`Press `Left, (100, 5), [])) in
  let state, _ = step_at 1002.05 state (`Mouse (`Release, (100, 5), [])) in
  check "boundary click keeps dragged width"
    (state.Tui_app.pane_width = Some 59);
  let state, action =
    step_at 1002.2 state (`Mouse (`Press `Left, (100, 5), []))
  in
  check "double click resets pane" (state.Tui_app.pane_width = Some 80);
  check "reset claims terminal size"
    (match action with Tui_app.Terminal_resize _ -> true | _ -> false);
  check "reset does not start a drag" (state.Tui_app.pane_resizing = None);

  (* --- terminals tab selection --- *)
  let entries = [ ("pty_1", "Terminal"); ("pty_2", "vim") ] in
  let state = make_state () in
  let state = Tui_app.set_terminal_entries state entries in
  let state =
    Tui_app.open_terminal_pane ~id:"pty_2" state ~title:"vim" ~cols:80
      ~rows:40
  in
  let state = Tui_app.set_terminal_entries state entries in
  let state, _ = Tui_app.dispatch_command state "terminal.select" in
  check "visible terminal preselected" (state.Tui_app.composer.Tui_sidebar.selected = 1);
  let down = `Key (`Arrow `Down, []) in
  let up = `Key (`Arrow `Up, []) in
  let state, _ = step state down in
  check "down to new terminal" (state.Tui_app.composer.Tui_sidebar.selected = 2);
  let state, _ = step state down in
  check "down wraps to first" (state.Tui_app.composer.Tui_sidebar.selected = 0);
  let state, _ = step state up in
  check "up wraps to new terminal" (state.Tui_app.composer.Tui_sidebar.selected = 2);
  (* nothing visible: nothing selected, select is a no-op *)
  let state = make_state () in
  let state = Tui_app.set_terminal_entries state entries in
  let state, _ = Tui_app.dispatch_command state "terminal.select" in
  check "no visible terminal, no selection" (state.Tui_app.composer.Tui_sidebar.selected = -1);
  let state, action = step state enter in
  check "select with no selection is a no-op" (action = Tui_app.Continue);
  let state, _ = step state up in
  check "up from none lands on new terminal"
    (state.Tui_app.composer.Tui_sidebar.selected = 2);
  print_endline "test_par279 ok"
