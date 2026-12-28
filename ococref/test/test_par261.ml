open Ocaml_opencode_lib

let assert_ cond msg = if not cond then failwith msg

let contains hay needle =
  let lh = String.length hay and ln = String.length needle in
  let rec go i =
    i + ln <= lh && (String.sub hay i ln = needle || go (i + 1))
  in
  ln = 0 || go 0

let ids tabs =
  List.map (fun (t : Tui_sidebar.tab) -> t.session_id) tabs

let tab id = Tui_sidebar.make_tab ~title:id id

let () =
  (* --- session-tabs-model.ts --- *)
  assert_
    (Tui_sidebar.tab_detail ~project:"opencode" ~current:(Some "")
       ~default_branch:(Some "main") ~worktree:true
     = "")
    "empty branch detail";
  let tabs', next = Tui_sidebar.close_tab ~last_index:1 [ tab "a"; tab "c" ] "b" in
  assert_ (ids tabs' = [ "a"; "c" ] && next = Some "c") "close removed neighbour";
  let _, next = Tui_sidebar.close_tab ~last_index:2 [ tab "a"; tab "c" ] "d" in
  assert_ (next = Some "c") "close removed clamp";
  let opened =
    Tui_sidebar.open_tab [ Tui_sidebar.make_tab ~title:"Old" "a" ]
      (Tui_sidebar.make_tab ~title:"" "a")
  in
  assert_ ((List.hd opened).title = Some "Old") "open empty title keeps";
  (* reopen consumes already-open entries even when nothing reopens *)
  let stack =
    Tui_sidebar.record_closed
      (Tui_sidebar.record_closed [] (tab "a") 0)
      (tab "b") 1
  in
  let stack', reopened, _ = Tui_sidebar.reopen_tab stack [ tab "a"; tab "b" ] in
  assert_ (stack' = [] && reopened = None) "reopen consumes open entries";
  (* history: no-active returns entry at index; active duplicates skipped *)
  let history =
    List.fold_left Tui_sidebar.record_history Tui_sidebar.empty_history
      [ "a"; "b"; "c"; "b" ]
  in
  let _, target =
    Tui_sidebar.move_history ~active:"b" history [ tab "a"; tab "b" ] (-1)
  in
  assert_ (target = Some "a") "history skips closed and duplicates";
  let history2 =
    List.fold_left Tui_sidebar.record_history Tui_sidebar.empty_history
      [ "a"; "b" ]
  in
  let _, target = Tui_sidebar.move_history history2 [ tab "a"; tab "b" ] (-1) in
  assert_ (target = Some "b") "history no-active latest";
  (* adaptive layout: original model test vectors. The strip
     reserves 3 for the add button, so width = available + 3. *)
  let layout_of ids active available =
    Tui_sidebar.horizontal_layout ~width:(available + 3)
      (Tui_sidebar.create_tabs (List.map tab ids) active)
  in
  let layout =
    layout_of [ "a"; "b"; "c"; "d"; "e"; "f"; "g" ] "d" 76
  in
  assert_
    (layout.hl_widths = [ 9; 9; 9; 22; 9; 9; 9 ] && layout.hl_total = 76)
    "adaptive expands active";
  let layout = layout_of [ "a"; "b"; "c" ] "a" 100 in
  assert_ (layout.hl_widths = [ 32; 32; 32 ] && layout.hl_total = 96)
    "adaptive roomy cap";
  let layout = layout_of [ "a" ] "a" 100 in
  assert_ (layout.hl_widths = [ 32 ]) "adaptive single cap";
  let layout = layout_of [ "a"; "b"; "c"; "d" ] "b" 100 in
  assert_ (layout.hl_widths = [ 25; 25; 25; 25 ]) "adaptive roomy equal";
  let layout = layout_of [ "a"; "b"; "c"; "d"; "e" ] "c" 100 in
  assert_ (layout.hl_widths = [ 19; 19; 24; 19; 19 ])
    "adaptive compact pressure";
  (* sticky window: previous_start kept while active inside *)
  let many = List.init 10 (fun i -> tab (string_of_int i)) in
  let selected =
    Tui_sidebar.horizontal_layout ~width:73
      (Tui_sidebar.create_tabs many "7")
  in
  assert_ (selected.hl_start > 0) "window moves to active";
  let home =
    Tui_sidebar.horizontal_layout
      ~previous_start:selected.hl_start ~width:73
      (Tui_sidebar.create_tabs many "")
  in
  assert_ (home.hl_start = selected.hl_start) "window stable no active";
  (* drag targets: overflow marker / past-end clamp to visible slot *)
  let state = Tui_sidebar.create_tabs many "7" in
  assert_
    (Tui_sidebar.drag_target_horizontal ~width:73 state 0
     = Some selected.hl_start)
    "drag over marker targets first visible";
  assert_
    (Tui_sidebar.drag_target_horizontal ~width:73 state 72
     = Some (selected.hl_start + selected.hl_count - 1))
    "drag past end targets last visible";
  (* --- indicator / render --- *)
  let busy_unread =
    Tui_sidebar.make_tab ~title:"Busy" ~busy:true
      ~unread:Tui_sidebar.Activity "busy"
  in
  assert_
    (Tui_sidebar.tab_marker ~animations:false busy_unread
     = List.hd Tui_sidebar.tab_spinner_frames)
    "busy spinner first frame";
  assert_ (not (Tui_sidebar.tab_complete busy_unread)) "complete busy";
  assert_
    (Tui_sidebar.tab_marker
       (Tui_sidebar.make_tab ~unread:Tui_sidebar.Error_unread "e")
     = "\u{2022}")
    "unread small-dot default";
  let state =
    Tui_sidebar.create_tabs ~color_enabled:false
      [
        Tui_sidebar.make_tab ~title:"First" ~detail:"project" "first";
        Tui_sidebar.make_tab ~title:"Second" ~detail:"project" "second";
      ]
      "first"
  in
  let rows = Tui_sidebar.render_tabs ~width:42 ~height:8 state in
  assert_ (contains (List.nth rows 1) "   First") "vertical status title col";
  assert_ (contains (List.nth rows 2) "   project") "vertical detail col";
  let rows =
    Tui_sidebar.render_tabs ~numbers:true ~width:42 ~height:8 state
  in
  assert_ (contains (List.nth rows 1) " 1 First") "vertical numbers";
  assert_ (contains (String.concat "\n" rows) " + New session")
    "vertical add slot";
  (* compact rail frame (session-tabs-rail.test.tsx) *)
  let compact_state =
    Tui_sidebar.create_tabs ~color_enabled:false
      [
        Tui_sidebar.make_tab ~title:"First session" "first";
        Tui_sidebar.make_tab ~title:"Second session" "second";
        Tui_sidebar.make_tab ~title:"Third session" "third";
      ]
      "first"
  in
  let rows =
    Tui_sidebar.render_tabs ~width:5 ~height:11 compact_state
    |> List.map (fun row -> String.sub row 0 (min 5 (String.length row)))
  in
  (* compare by trimmed content; half rows are 3-byte glyphs *)
  let trimmed = List.map String.trim rows in
  assert_
    (List.nth trimmed 1 = "\u{2315}" && List.nth trimmed 3 = "F"
     && List.nth trimmed 5 = "S" && List.nth trimmed 7 = "T"
     && List.nth trimmed 9 = "+")
    "compact rail rows";
  assert_ (contains (List.nth rows 0) "\u{2584}") "compact half row top";
  assert_ (contains (List.nth rows 4) "\u{2580}") "compact half row below";
  let rows =
    Tui_sidebar.render_tabs ~numbers:true ~width:5 ~height:11
      compact_state
  in
  assert_
    (String.trim (List.nth rows 3) = "1"
     && String.trim (List.nth rows 5) = "2")
    "compact numbers";
  (* horizontal: status prefix, untitled default, add button *)
  let state =
    Tui_sidebar.create_tabs ~color_enabled:false
      [ Tui_sidebar.make_tab "a"; tab "b" ] "a"
  in
  let line = Tui_sidebar.render_tabs_horizontal ~width:80 state in
  assert_ (contains line "   Untitled session") "horizontal untitled";
  assert_ (contains line " + ") "horizontal add";
  (* --- close semantics --- *)
  let state =
    Tui_sidebar.create_tabs [ tab "a"; tab "b"; tab "c" ] "a"
  in
  let state, _ = Tui_sidebar.activate state "c" in
  let state, _ = Tui_sidebar.activate state "b" in
  let state, action = Tui_sidebar.step_tabs state Tui_sidebar.Leader_w in
  assert_ (action = Tui_sidebar.Closed "b") "close action";
  assert_ (state.active = "c") "close selects history previous";
  assert_ (ids state.tabs = [ "a"; "c" ]) "close keeps order";
  (* draft slot close: not recorded, returns to history latest *)
  let state =
    Tui_sidebar.create_tabs
      [
        tab "a";
        Tui_sidebar.make_tab ~title:"New session" ~draft:true "draft";
      ]
      "a"
  in
  let state, _ = Tui_sidebar.activate state "draft" in
  let state, _ = Tui_sidebar.step_tabs state Tui_sidebar.Leader_w in
  assert_ (state.active = "a" && state.closed = []) "draft close history";
  (* --- app wiring --- *)
  let session = Session.create_new ~title:"Alpha" () in
  Session.add_user session "hi";
  let tui =
    Tui.create ~model:"m" ~provider:"test" ~directory:"/tmp/proj"
      ~color_enabled:false session
  in
  let app = Tui_app.create ~width:160 ~height:40 tui in
  let sid = Session.id session in
  let app =
    {
      app with
      Tui_app.tabs =
        Tui_sidebar.create_tabs ~color_enabled:false
          [ Tui_sidebar.make_tab ~title:"Alpha" sid; tab "ses_beta" ]
          sid;
    }
  in
  let mouse kind x y = `Mouse (kind, (x, y), []) in
  (* middle-click closes without selecting *)
  let app2, action =
    Tui_app.step_term_event app (mouse (`Press `Middle) 40 0)
  in
  assert_
    (ids app2.Tui_app.tabs.tabs = [ sid ]
     && action = Tui_app.Command "session.tab.closed:ses_beta")
    "middle click close";
  (* close glyph without hover selects instead of closing *)
  let _, _, close_x =
    match Tui_sidebar.tab_at_horizontal ~width:160 app.Tui_app.tabs 40 with
    | Some hit -> hit
    | None -> failwith "no tab"
  in
  let app3, _ = Tui_app.step_term_event app (mouse (`Press `Left) close_x 0) in
  let app3, action =
    Tui_app.step_term_event app3 (mouse `Release close_x 0)
  in
  assert_
    (action = Tui_app.Activate_session "ses_beta"
     && List.length app3.Tui_app.tabs.tabs = 2)
    "unhovered close glyph selects";
  (* closing the viewed tab navigates to the neighbour *)
  let app4, _ = Tui_app.step_term_event app (mouse (`Press `Middle) 5 0) in
  assert_ (ids app4.Tui_app.tabs.tabs = [ "ses_beta" ]) "middle close active";
  print_endline "test_par261 ok"
