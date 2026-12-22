(* par358: composer/home/session parity vs opencode v2.6.6
   (routes/session/composer/{index,subagents-tab,shell-tab,
   scripts-tab,terminals-tab}.tsx, component/prompt/index.tsx
   footer location; read as text only).

   - picker mouse: row hover selects, row mouseUp navigates
     (subagents) / selects the terminal, tab labels switch on
     mouseUp, esc closes on mouseUp, entry scrollbox wheel
     scrolls the window with the selection staying put
   - tab selection stores: shell selection survives close and
     reopen and tab switches; activating Subagents re-lands on
     the current row instead of the remembered one
   - terminals keyboard movement has no scroll effect; the
     clamp only bounds the scroll offset (wheel can leave the
     selection off-window)
   - narrow composer header/footer clip inside the box, esc
     keeps the right edge
   - session prompt footer location hover/click while idle *)

open Ocaml_opencode_lib

let check name cond = if not cond then failwith ("par358: " ^ name)

let contains haystack needle =
  let h = String.length haystack and n = String.length needle in
  let rec go i =
    i + n <= h && (String.sub haystack i n = needle || go (i + 1))
  in
  n = 0 || go 0

let ends_with s suffix =
  let n = String.length suffix and m = String.length s in
  m >= n && String.sub s (m - n) n = suffix

(* (row, col) of the last rendered line containing [needle];
   needles here are ASCII after an ASCII prefix, so the byte
   offset is the cell column *)
let find_cell lines needle =
  let found = ref None in
  List.iteri
    (fun row line ->
      let n = String.length line and m = String.length needle in
      let rec go i =
        if i + m > n then ()
        else if String.sub line i m = needle then
          found := Some (row, Tui.text_width (String.sub line 0 i))
        else go (i + 1)
      in
      go 0)
    lines;
  match !found with
  | Some cell -> cell
  | None -> failwith ("par358: cell not found: " ^ needle)

let make_state ?(width = 100) ?(height = 30) session =
  let tui =
    Tui.create ~agent:"build" ~model:"m0" ~provider:"p0"
      ~directory:"/tmp/proj" ~color_enabled:false session
  in
  Tui_app.create ~width ~height tui

let lines_of state =
  Tui_app.render_lines ~color:false ~width:(Tui_app.width state)
    ~height:(Tui_app.height state) state

let step state event = Tui_app.step_term_event state event

let click state x y =
  let state, _ = step state (`Mouse (`Press `Left, (x, y), [])) in
  step state (`Mouse (`Release, (x, y), []))

let () =
  (* --- narrow composer header/footer stay inside the box --- *)
  let composer =
    Tui_sidebar.create_composer ~open_:true ~color_enabled:false
      ~registered:
        [
          Tui_sidebar.Subagents;
          Tui_sidebar.Shell;
          Tui_sidebar.Jobs;
          Tui_sidebar.Terminals;
        ]
      ~entries:[ (Tui_sidebar.Subagents, [ "Explore: scan" ]) ]
      ()
  in
  let lines = Tui_sidebar.render_composer ~width:30 composer in
  check "narrow composer rows fit"
    (List.for_all (fun line -> Tui.text_width line = 30) lines);
  check "narrow header esc right edge"
    (ends_with (List.nth lines 1) "esc  ");
  check "narrow header labels clipped"
    (contains (List.nth lines 1) "Subagents"
    && not (contains (List.nth lines 1) "Terminals"));
  let lines = Tui_sidebar.render_composer ~width:24 composer in
  check "narrower composer rows fit"
    (List.for_all (fun line -> Tui.text_width line = 24) lines);

  (* --- terminals movement does not scroll; clamp bounds only --- *)
  let many = List.init 9 (fun i -> "t" ^ string_of_int i) in
  let composer =
    Tui_sidebar.create_composer ~open_:true ~color_enabled:false
      ~registered:
        [ Tui_sidebar.Subagents; Tui_sidebar.Shell; Tui_sidebar.Terminals ]
      ~default_tab:Tui_sidebar.Terminals
      ~entries:[ (Tui_sidebar.Terminals, many) ]
      ()
  in
  let composer =
    List.fold_left
      (fun c _ -> fst (Tui_sidebar.step_composer c Tui_sidebar.Down))
      composer [ 1; 2; 3; 4; 5; 6 ]
  in
  check "terminals selection walks off window"
    (composer.selected = 6 && composer.scroll = 0);
  let text =
    String.concat "\n" (Tui_sidebar.render_composer ~width:40 composer)
  in
  check "terminals window unmoved"
    (contains text "t0" && not (contains text "t6"));
  let shell =
    Tui_sidebar.create_composer ~open_:true ~color_enabled:false
      ~default_tab:Tui_sidebar.Shell
      ~entries:[ (Tui_sidebar.Shell, many) ]
      ()
  in
  let clamped =
    Tui_sidebar.composer_clamp { shell with selected = 0; scroll = 3 }
  in
  check "clamp keeps wheel scroll away from selection"
    (clamped.selected = 0 && clamped.scroll = 3);

  (* --- picker mouse: hover, row click, tab click, esc click --- *)
  Background_jobs.clear ();
  let root = Session.create "ses_root" in
  Session.add_user root "first question";
  let state = make_state root in
  let entry id parent_id title =
    Tui_dialog.make_session_entry ~id ?parent_id ~title ()
  in
  let state =
    Tui_app.set_sessions state
      [
        entry "ses_root" None "Root";
        entry "ses_a" (Some "ses_root") "scan (@explore subagent)";
        entry "ses_b" (Some "ses_root") "write (@general subagent)";
      ]
  in
  let _job =
    Background_jobs.register ~session_id:"ses_a"
      ~kind:Background_jobs.Shell ~id:"shell_a" ~command:"sleep 9" ()
  in
  let _job =
    Background_jobs.register ~session_id:"ses_b"
      ~kind:Background_jobs.Shell ~id:"shell_b" ~command:"sleep 9" ()
  in
  let state, _ = Tui_app.dispatch_command state "session.child.first" in
  check "picker opens on subagents"
    (state.composer.open_
    && state.composer.active_tab = Tui_sidebar.Subagents
    && state.composer.selected = 0);
  let lines = lines_of state in
  let row, col = find_cell lines "write" in
  let state, _ = step state (`Hover (col, row)) in
  check "row hover selects" (state.composer.selected = 1);
  let state, action = click state col row in
  check "row click navigates"
    (action = Tui_app.Composer_select (Tui_sidebar.Subagents, 1));
  (* tab label click switches; back to Subagents re-lands on the
     current row, not the remembered selection *)
  let lines = lines_of state in
  let header_row, shell_col = find_cell lines "Shell" in
  let state, _ = click state shell_col header_row in
  check "tab label click switches"
    (state.composer.active_tab = Tui_sidebar.Shell);
  let lines = lines_of state in
  let header_row, sub_col = find_cell lines "Subagents" in
  let state, _ = click state sub_col header_row in
  check "subagents activation re-lands on current row"
    (state.composer.active_tab = Tui_sidebar.Subagents
    && state.composer.selected = 0);
  (* esc click closes *)
  let lines = lines_of state in
  let header_row, esc_col = find_cell lines "esc" in
  let state, _ = click state esc_col header_row in
  check "esc click closes" (not state.composer.open_);
  Background_jobs.clear ();

  (* --- shell selection survives close/reopen and tab switches;
     wheel scrolls the window, selection stays --- *)
  let root = Session.create "ses_root2" in
  Session.add_user root "first question";
  let state = make_state root in
  let state =
    Tui_app.set_sessions state [ entry "ses_root2" None "Root" ]
  in
  for i = 0 to 8 do
    ignore
      (Background_jobs.register ~session_id:"ses_root2"
         ~kind:Background_jobs.Shell
         ~id:("shell_" ^ string_of_int i)
         ~command:("cmd" ^ string_of_int i) ())
  done;
  let state, _ = Tui_app.dispatch_command state "session.child.first" in
  check "picker opens on shell"
    (state.composer.active_tab = Tui_sidebar.Shell
    && state.composer.selected = 0);
  let down = `Key (`Arrow `Down, []) in
  let state, _ = step state down in
  let state, _ = step state down in
  check "shell selection moves" (state.composer.selected = 2);
  let state, _ = step state (`Key (`Escape, [])) in
  check "escape closes" (not state.composer.open_);
  let state, _ = Tui_app.dispatch_command state "session.child.first" in
  check "shell selection survives reopen"
    (state.composer.active_tab = Tui_sidebar.Shell
    && state.composer.selected = 2);
  let state, _ = step state (`Key (`Arrow `Left, [])) in
  let state, _ = step state (`Key (`Arrow `Right, [])) in
  check "shell selection survives tab switch"
    (state.composer.active_tab = Tui_sidebar.Shell
    && state.composer.selected = 2);
  (* wheel over the entry rows scrolls, selection stays *)
  let lines = lines_of state in
  let row, col = find_cell lines "cmd0" in
  let state, _ =
    step state (`Mouse (`Press (`Scroll `Down), (col, row), []))
  in
  check "wheel scrolls window, selection stays"
    (state.composer.scroll > 0 && state.composer.selected = 2);
  let text = String.concat "\n" (lines_of state) in
  check "wheel window shows later rows"
    (contains text "cmd7" && not (contains text "cmd0"));
  Background_jobs.clear ();

  (* --- terminals row click selects / creates --- *)
  let root = Session.create "ses_root3" in
  Session.add_user root "first question";
  let state = make_state root in
  let state =
    Tui_app.set_terminal_entries state
      [ ("pty_1", "bash"); ("pty_2", "vim") ]
  in
  let state, _ = Tui_app.dispatch_command state "session.child.first" in
  let right = `Key (`Arrow `Right, []) in
  let state, _ = step state right in
  let state, _ = step state right in
  check "terminals tab active"
    (state.composer.active_tab = Tui_sidebar.Terminals);
  let lines = lines_of state in
  let row, col = find_cell lines "+ New terminal" in
  let state, _ = step state (`Hover (col, row)) in
  check "terminal row hover selects" (state.composer.selected = 2);
  let state, action = click state col row in
  check "new terminal click"
    (action = Tui_app.Command "session.terminal"
    && not state.composer.open_);

  (* --- session footer location hover/click while idle --- *)
  let root = Session.create "ses_root4" in
  Session.add_user root "first question";
  let state = make_state root in
  let lines = lines_of state in
  let row, col = find_cell lines "/tmp/proj" in
  let state, _ = step state (`Hover (col, row)) in
  check "session location hover" state.Tui_app.location_hovered;
  let state, _ = click state col row in
  check "session location click opens working directory"
    (match state.Tui_app.dialog with
     | Some (Tui_app.Working_directory, _) -> true
     | _ -> false);
  print_endline "par358 ok"
