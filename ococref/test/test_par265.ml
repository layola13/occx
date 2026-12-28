(* par265: terminal pane / diff / review remaining gaps vs
   opencode v2.6.6 (frame/mod.rs+layout.rs, terminal/mod.rs+
   pane.rs, plugins/diffs/{mod,viewer,view,file_menu,help}.rs,
   dialogs/image_preview.rs):
   - terminal and diff are right-pane splits, not full screen
   - pane.focus.left/right, click focus, leader sequence
   - diff file right-click menu (Mark complete/incomplete)
   - diff image card preview + click to enlarge + return *)

open Ocaml_opencode_lib

let check name cond = if not cond then failwith ("par265: " ^ name)

let contains haystack needle =
  let h = String.length haystack and n = String.length needle in
  let rec go i = i + n <= h && (String.sub haystack i n = needle || go (i + 1)) in
  n = 0 || go 0

let make_state ?(width = 160) ?(height = 40) ?(directory = "/tmp/proj") () =
  let session = Session.create_new ~title:"Fix the parser" () in
  Session.add_user session "first question";
  let tui =
    Tui.create ~agent:"build" ~model:"big-pickle" ~provider:"opencode"
      ~directory ~color_enabled:false session
  in
  Tui_app.create ~width ~height tui

let lines_text state =
  Tui_app.render_lines ~color:false ~width:(Tui_app.width state)
    ~height:(Tui_app.height state) state
  |> String.concat "\n"

let step state event = Tui_app.step_term_event state event
let key c = `Key (`ASCII c, [])
let ctrl_x = `Key (`ASCII 'x', [ `Ctrl ])

let diff_file file patch additions deletions status : Tui_feature.diff_file =
  { file; patch; additions; deletions; status }

let with_diff ?width ?height ?directory files =
  let state = make_state ?width ?height ?directory () in
  let state =
    Tui_app.set_screens state
      {
        Tui_screens.default_data with
        diff_files = files;
        diff_source = "working";
        diff_source_detail = Some "vs HEAD";
      }
  in
  fst (Tui_app.dispatch_command state "diff.open")

let () =
  (* --- terminal: right split, session stays visible --- *)
  let state = make_state () in
  let cols, rows = Tui_app.terminal_pane_size state in
  check "pane default half minus inset" (cols = 78 && rows = 39);
  let state =
    Tui_app.open_terminal_pane state ~title:"Terminal" ~cols:(cols + 2)
      ~rows
  in
  let state = Tui_app.feed_terminal state "hello-term" in
  let text = lines_text state in
  check "terminal in right pane" (contains text "hello-term");
  check "session composer still visible" (contains text "first question");
  check "no terminal title row" (not (contains text "┃ Terminal"));
  (* cursor inside the pane: pane_x 80 + inset 1 + cx 10 *)
  check "pane cursor" (Tui_app.cursor_of_state state = Some (91, 1));
  (* keys go to the pty while focused *)
  let state, action = step state (key 'x') in
  check "focused key to pty" (action = Tui_app.Terminal_input "x");
  (* leader+left focuses the session; typing edits the composer *)
  let state, _ = step state ctrl_x in
  let state, _ = step state (`Key (`Arrow `Left, [])) in
  check "leader left unfocuses" (not state.Tui_app.terminal_focused);
  let state, action = step state (key 'y') in
  check "unfocused key not pty" (action = Tui_app.Continue);
  check "composer got the key" (contains state.Tui_app.input.text "y");
  (* leader+right focuses the pane again *)
  let state, _ = step state ctrl_x in
  let state, _ = step state (`Key (`Arrow `Right, [])) in
  check "leader right refocuses" state.Tui_app.terminal_focused;
  (* leader+t toggles (closes) from inside the pane *)
  let state, _ = step state ctrl_x in
  let state, _ = step state (key 't') in
  check "leader t closes" (not state.Tui_app.terminal_active);
  (* click in the session unfocuses, click in the pane focuses *)
  let state =
    Tui_app.open_terminal_pane (make_state ()) ~title:"Terminal" ~cols:80
      ~rows:40
  in
  let state, _ = step state (`Mouse (`Press `Left, (10, 5), [])) in
  check "session click unfocuses" (not state.Tui_app.terminal_focused);
  let state, _ = step state (`Mouse (`Press `Left, (100, 5), [])) in
  check "pane click focuses" state.Tui_app.terminal_focused;
  (* mouse reporting coordinates are pane-relative *)
  let state = Tui_app.feed_terminal state "\027[?1000h\027[?1006h" in
  let _, action =
    step state (`Mouse (`Press `Left, (90, 5), []))
  in
  check "SGR mouse pane-relative"
    (action = Tui_app.Terminal_input "\027[<0;10;5M");
  (* drag the handle: pane width follows the pointer, clamped *)
  let state =
    Tui_app.open_terminal_pane (make_state ()) ~title:"Terminal" ~cols:80
      ~rows:40
  in
  let state, _ = step state (`Mouse (`Press `Left, (79, 5), [])) in
  let state, action = step state (`Mouse (`Drag, (100, 5), [])) in
  check "drag claims new size"
    (action = Tui_app.Terminal_resize (57, 39));
  let state, _ = step state (`Mouse (`Release, (100, 5), [])) in
  check "pane width stored" (state.Tui_app.pane_width = Some 59);
  check "session wider after drag"
    (contains (lines_text state) "first question");

  (* --- diff: docked right pane in a session --- *)
  let files =
    [
      diff_file "src/a.ml" "@@ -1 +1 @@\n-old\n+new\n" 1 1 "modified";
      diff_file "src/b.ml" "@@ -1 +1 @@\n-x\n+y\n" 1 1 "modified";
    ]
  in
  let state = with_diff files in
  check "diff docked" state.Tui_app.diff_docked;
  check "diff focused" state.Tui_app.diff_focused;
  let text = lines_text state in
  check "diff in right pane" (contains text "src/a.ml");
  check "session visible beside diff" (contains text "first question");
  check "docked footer focus prompt" (contains text "focus prompt");
  check "docked is compact (no tree)" (not (contains text "▾"));
  (* diff.open again closes *)
  let state2, _ = Tui_app.dispatch_command state "diff.open" in
  check "diff.open toggles closed" (state2.Tui_app.panel = None);
  (* f toggles fullscreen and remembers it *)
  let state, action = step state (key 'f') in
  check "f fullscreen" (not state.Tui_app.diff_docked);
  check "fullscreen remembered"
    (action
    = Tui_app.Setting_changed ("diffs.fullscreen", Tui_dialogs.SBool true));
  let state, _ = step state (key 'f') in
  check "f back to docked" state.Tui_app.diff_docked;
  (* pane.focus.left: composer keys work, diff keys do not *)
  let state, _ = Tui_app.dispatch_command state "pane.focus.left" in
  check "diff unfocused" (not state.Tui_app.diff_focused);
  let state, _ = step state (key 'z') in
  check "composer key beside diff" (contains state.Tui_app.input.text "z");
  let state, _ = Tui_app.dispatch_command state "pane.focus.right" in
  check "diff refocused" state.Tui_app.diff_focused;
  (* narrow frame forces fullscreen, f is ignored *)
  let narrow = with_diff ~width:100 files in
  check "narrow not docked"
    (not (contains (lines_text narrow) "focus prompt"));
  let narrow, action = step narrow (key 'f') in
  check "forced fullscreen ignores f" (action = Tui_app.Continue);
  ignore narrow;

  (* --- diff right-click file menu --- *)
  let state = with_diff files in
  (* heading of src/a.ml: pane_x 80, header rows 2, first card *)
  let state, _ = step state (`Mouse (`Press `Right, (90, 3), [])) in
  check "menu opens on heading" (state.Tui_app.diff_menu <> None);
  check "menu label complete" (contains (lines_text state) "Mark complete");
  (* enter runs it *)
  let state, _ = step state (`Key (`ASCII 'M', [ `Ctrl ])) in
  check "menu enter marks reviewed"
    (state.Tui_app.diff_reviewed = [ "src/a.ml" ]
    && state.Tui_app.diff_menu = None);
  (* right-click again: Mark incomplete; right-click row closes *)
  let state, _ = step state (`Mouse (`Press `Right, (90, 3), [])) in
  check "menu label incomplete"
    (contains (lines_text state) "Mark incomplete");
  let state, _ = step state (`Mouse (`Press `Right, (91, 4), [])) in
  check "right-click menu row closes" (state.Tui_app.diff_menu = None);
  check "still reviewed" (state.Tui_app.diff_reviewed = [ "src/a.ml" ]);
  (* left-click the menu row runs it *)
  let state, _ = step state (`Mouse (`Press `Right, (90, 3), [])) in
  let state, _ = step state (`Mouse (`Press `Left, (91, 4), [])) in
  let state, _ = step state (`Mouse (`Release, (91, 4), [])) in
  check "menu click unmarks" (state.Tui_app.diff_reviewed = []);

  (* --- diff image card preview + enlarge --- *)
  let dir = Filename.temp_file "par265" "" in
  Sys.remove dir;
  Unix.mkdir dir 0o755;
  let png =
    "\x89PNG\r\n\x1a\n\x00\x00\x00\x0dIHDR\x00\x00\x00\x02\x00\x00\x00\x03"
  in
  let oc = open_out_bin (Filename.concat dir "pic.png") in
  output_string oc png;
  close_out oc;
  let image_files =
    [ diff_file "pic.png" "" 0 0 "added" ]
  in
  let state = with_diff ~directory:dir image_files in
  let text = lines_text state in
  check "working tree preview label" (contains text "Working tree preview");
  check "image size + enlarge" (contains text "2 x 3  Click to enlarge");
  check "image heading" (contains text "pic.png" && contains text "Image");
  (* click the picture slot (heading y2, label y3, slot y5..) *)
  let state, _ = step state (`Mouse (`Press `Left, (90, 7), [])) in
  let state, _ = step state (`Mouse (`Release, (90, 7), [])) in
  check "enlarge opens preview"
    (match state.Tui_app.panel with
     | Some (Tui_app.Image_preview, _) -> true
     | _ -> false);
  check "preview title" (contains (lines_text state) "Image 1 of 1");
  (* esc returns to the diff *)
  let state, _ = step state (`Key (`Escape, [])) in
  check "esc returns to diff"
    (match state.Tui_app.panel with
     | Some (Tui_app.Diff, _) -> true
     | _ -> false);
  (* missing file: Could not load image, no enlarge row *)
  let state =
    with_diff ~directory:dir [ diff_file "gone.png" "" 0 0 "added" ]
  in
  let text = lines_text state in
  check "failed preview line" (contains text "Could not load image");
  check "no enlarge on failure" (not (contains text "Click to enlarge"));
  (* deleted image: explanatory line even with a patch *)
  check "deleted image fallback"
    (Tui_feature.diff_file_fallback ~mode:"working"
       (diff_file "x.png" "@@ -1 +1 @@\n-a\n" 0 1 "deleted")
    = Some
        "Deleted image. The previous revision is not available for preview.");
  print_endline "test_par265 ok"
