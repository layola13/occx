(* par233: TUI home/sidebar/footer/status 对版 (upstream 2.6.6).
   Original: routes/home.tsx, routes/session/sidebar.tsx,
   component/session-frame.tsx, feature-plugins/home/footer.tsx,
   feature-plugins/sidebar/{context,limit,mcp,todo,footer}.tsx,
   feature-plugins/prompt/footer.tsx, component/dialog-status.tsx,
   util/usage-limits.ts formatDollars,
   util/session-title-fallback.ts withTimestampedFallback. *)

open Ocaml_opencode_lib

let failures = ref 0

let check name condition =
  if condition then Printf.printf "ok %s\n%!" name
  else begin
    incr failures;
    Printf.printf "FAIL %s\n%!" name
  end

let check_eq name expected actual =
  if expected = actual then Printf.printf "ok %s\n%!" name
  else begin
    incr failures;
    Printf.printf "FAIL %s: expected %S got %S\n%!" name expected actual
  end

let contains haystack needle =
  let h = String.length haystack and n = String.length needle in
  let rec go i =
    if i + n > h then false
    else if String.sub haystack i n = needle then true
    else go (i + 1)
  in
  n = 0 || go 0

(* --- util/usage-limits.ts formatDollars (sidebar Limit) --- *)
let () =
  check_eq "dollars integer" "$5" (Tui_util.format_dollars 5.);
  check_eq "dollars zero" "$0" (Tui_util.format_dollars 0.);
  check_eq "dollars sub-cent" "<$0.01" (Tui_util.format_dollars 0.005);
  check_eq "dollars cents" "$5.50" (Tui_util.format_dollars 5.5);
  check_eq "dollars grouped" "$1,234" (Tui_util.format_dollars 1234.);
  check_eq "dollars negative integer" "-$5" (Tui_util.format_dollars (-5.));
  (* money (Context/prompt footer) keeps two fraction digits *)
  check_eq "money integer" "$5.00" (Tui_util.money 5.)

let () =
  let sidebar =
    Tui_sidebar.create_sidebar ~limit_left:5. ~color_enabled:false ()
  in
  let text =
    Tui_sidebar.render_sidebar ~height:20 sidebar |> String.concat "\n"
  in
  check "limit integer remaining" (contains text "$5 remaining");
  check "limit no .00" (not (contains text "$5.00 remaining"));
  let sidebar =
    Tui_sidebar.create_sidebar ~limit_left:0.001 ~color_enabled:false ()
  in
  let text =
    Tui_sidebar.render_sidebar ~height:20 sidebar |> String.concat "\n"
  in
  check "limit sub-cent remaining" (contains text "<$0.01 remaining")

(* --- session-frame sidebarVisible matrix --- *)
let () =
  let closed = Tui_sidebar.create_sidebar () in
  let opened = Tui_sidebar.create_sidebar ~open_:true () in
  let shown = Tui_sidebar.sidebar_shown in
  check "auto wide shown"
    (shown ~is_child:false ~config_hide:false ~wide:true closed);
  check "auto narrow hidden"
    (not (shown ~is_child:false ~config_hide:false ~wide:false closed));
  check "hide wide hidden"
    (not (shown ~is_child:false ~config_hide:true ~wide:true closed));
  check "open narrow shown (overlay)"
    (shown ~is_child:false ~config_hide:false ~wide:false opened);
  check "open beats hide"
    (shown ~is_child:false ~config_hide:true ~wide:true opened);
  check "child keeps sidebar like root (sidebar.rs wanted)"
    (shown ~is_child:true ~config_hide:false ~wide:true opened)

(* --- sidebar title: pending dim only when animations off --- *)
let () =
  let render sidebar =
    Tui_sidebar.render_sidebar ~height:10 sidebar |> String.concat "\n"
  in
  let pending_anim =
    Tui_sidebar.create_sidebar ~title:"New session - x"
      ~title_pending:true ~animations:true ()
  in
  let pending_no_anim =
    Tui_sidebar.create_sidebar ~title:"New session - x"
      ~title_pending:true ~animations:false ()
  in
  let settled =
    Tui_sidebar.create_sidebar ~title:"Hello" ~title_pending:false
      ~animations:false ()
  in
  check "pending+animations bold" (contains (render pending_anim) "\027[1");
  check "pending no-animations dim"
    (contains (render pending_no_anim) "\027[2");
  check "pending no-animations not bold"
    (not (contains (render pending_no_anim) "\027[1"));
  check "settled bold" (contains (render settled) "\027[1")

(* --- withTimestampedFallback --- *)
let () =
  let created = 1767225600123L in
  let root =
    Session.create ~time_created:created "ses_par233_root"
  in
  check_eq "fallback root"
    "New session - 2026-01-01T00:00:00.123Z"
    (Session.with_timestamped_fallback root);
  let child =
    Session.create ~parentID:"ses_par233_root" ~time_created:created
      "ses_par233_child"
  in
  check_eq "fallback child"
    "Child session - 2026-01-01T00:00:00.123Z"
    (Session.with_timestamped_fallback child);
  let titled =
    Session.create ~title:"Mine" ~time_created:created "ses_par233_t"
  in
  check_eq "fallback keeps title" "Mine"
    (Session.with_timestamped_fallback titled)

(* --- Tui_app integration --- *)

let make_state ?(width = 160) ?(height = 30) ?settings_stored ?screens
    ?(child = false) ?(home = false) ?(untitled = false) () =
  let session =
    if child then
      Session.create_new ~parentID:"ses_parent" ~title:"Child work" ()
    else if untitled then Session.create_new ()
    else Session.create_new ~title:"Fix the parser" ()
  in
  if not home then Session.add_user session "hello";
  let tui =
    Tui.create ~model:"test-model" ~provider:"test"
      ~directory:"/tmp/proj" ~color_enabled:false session
  in
  let tabs =
    Tui_sidebar.create_tabs ~color_enabled:false
      [
        Tui_sidebar.make_tab ~draft:home
          ?title:(if home then Some "New session" else Some "Fix the parser")
          (Session.id session);
      ]
      (Session.id session)
  in
  Tui_app.create ~width ~height ~tabs ?settings_stored ?screens tui

let leader_b state =
  let state, _ =
    Tui_app.step_term_event state (`Key (`ASCII 'X', [ `Ctrl ]))
  in
  Tui_app.step_term_event state (`Key (`ASCII 'b', []))

let render state =
  Tui_app.render_lines ~color:false ~width:(Tui_app.width state)
    ~height:(Tui_app.height state) state

let () =
  (* wide auto: docked 42; toggle hides + persists hide; toggle
     again shows + persists auto *)
  let state = make_state () in
  check "wide docked" ((Tui_app.layout state).sidebar_width = 42);
  check "wide no overlay" (not (Tui_app.layout state).sidebar_overlay);
  let state, action = leader_b state in
  check "toggle off width" ((Tui_app.layout state).sidebar_width = 0);
  check "toggle off persists hide"
    (action
    = Tui_app.Setting_changed
        ("session.sidebar", Tui_dialogs.SString "hide"));
  let state, action = leader_b state in
  check "toggle on width" ((Tui_app.layout state).sidebar_width = 42);
  check "toggle on persists auto"
    (action
    = Tui_app.Setting_changed
        ("session.sidebar", Tui_dialogs.SString "auto"));
  (* config hide: no docked sidebar until toggled on *)
  let settings_stored (setting : Tui_dialogs.setting) =
    if setting.path = [ "session"; "sidebar" ] then
      Some (Tui_dialogs.SString "hide")
    else None
  in
  let state = make_state ~settings_stored () in
  check "config hide wide" ((Tui_app.layout state).sidebar_width = 0);
  let state, _ = leader_b state in
  check "config hide toggle on"
    ((Tui_app.layout state).sidebar_width = 42);
  (* child session: sidebar.rs wanted() keeps the sidebar
     where the root would show it (par441) *)
  let state = make_state ~child:true () in
  check "child wide shown" ((Tui_app.layout state).sidebar_width = 42);
  (* leader keys are captured by the child composer strip in
     ococ (pre-existing); dispatch the toggle command itself *)
  let state, _ =
    Tui_app.dispatch_command state "session.sidebar.toggle"
  in
  check "child toggle hides"
    ((Tui_app.layout state).sidebar_width = 0
    && not (Tui_app.layout state).sidebar_overlay)

let () =
  (* narrow: no sidebar until explicit open, then overlay;
     esc and ctrl+c close it *)
  let state = make_state ~width:100 () in
  check "narrow no dock" ((Tui_app.layout state).sidebar_width = 0);
  check "narrow no overlay initially"
    (not (Tui_app.layout state).sidebar_overlay);
  let state, _ = leader_b state in
  check "narrow overlay after toggle"
    (Tui_app.layout state).sidebar_overlay;
  let lines = render state in
  check "overlay line count" (List.length lines = 30);
  List.iter
    (fun line -> check "overlay line width" (Tui.text_width line = 100))
    lines;
  let text = String.concat "\n" lines in
  check "overlay shows title" (contains text "Fix the parser");
  check "overlay title in right column"
    (List.exists
       (fun line ->
         String.length line >= 100
         && contains (String.sub line 58 42) "Fix the parser")
       lines);
  let state, action =
    Tui_app.step_term_event state (`Key (`Escape, []))
  in
  check "esc closes overlay"
    (not (Tui_app.layout state).sidebar_overlay);
  check "esc persists hide"
    (action
    = Tui_app.Setting_changed
        ("session.sidebar", Tui_dialogs.SString "hide"));
  let state, _ = leader_b state in
  check "overlay reopened" (Tui_app.layout state).sidebar_overlay;
  let state, _ =
    Tui_app.step_term_event state (`Key (`ASCII 'C', [ `Ctrl ]))
  in
  check "ctrl+c closes overlay"
    (not (Tui_app.layout state).sidebar_overlay)

let () =
  (* home footer: top padding from height 16, bottom 0, hidden
     under 14 (plugins/home_footer.rs) *)
  let version_row height =
    let state = make_state ~width:80 ~height ~home:true () in
    let lines = render state in
    check
      (Printf.sprintf "home height %d lines" height)
      (List.length lines = height);
    List.mapi (fun i line -> (i, line)) lines
    |> List.find_opt (fun (_, line) -> contains line "2.6.6")
    |> Option.map fst
  in
  check "home footer h16 last" (version_row 16 = Some 15);
  check "home footer h15 last" (version_row 15 = Some 14);
  check "home footer h14 last" (version_row 14 = Some 13);
  check "home footer h13 hidden" (version_row 13 = None);
  (* home prompt: page padding 2 + maxWidth 75, so at width 76
     the box is 72 wide and does not touch the right edge *)
  let state = make_state ~width:76 ~height:24 ~home:true () in
  let lines = render state in
  let prompt_line =
    List.find_opt (fun line -> contains line "Ask anything") lines
  in
  (match prompt_line with
   | None -> check "home placeholder present" false
   | Some line ->
       check "home placeholder present" true;
       let trailing =
         let rec go i =
           if i > 0 && line.[i - 1] = ' ' then go (i - 1) else i
         in
         String.length line - go (String.length line)
       in
       check "home prompt right padding" (trailing >= 2))

let () =
  (* config prompt.hints=false hides agents/commands hints *)
  let settings_stored (setting : Tui_dialogs.setting) =
    if setting.path = [ "prompt"; "hints" ] then
      Some (Tui_dialogs.SBool false)
    else None
  in
  let state = make_state ~width:80 ~height:24 ~home:true () in
  check "hints on by default"
    (contains (String.concat "\n" (render state)) "ctrl+p");
  let state =
    make_state ~width:80 ~height:24 ~home:true ~settings_stored ()
  in
  check "hints off hides ctrl+p"
    (not (contains (String.concat "\n" (render state)) "ctrl+p"))

let () =
  (* toggle replacing a plugin panel: panel closes, sidebar
     opens, and the config persist still fires *)
  let screens =
    {
      Tui_screens.default_data with
      plugin_panel = Some ("plug", "mypanel", "panel");
    }
  in
  let state = make_state ~screens () in
  let state, action = leader_b state in
  check "panel toggle closes panel"
    (state.Tui_app.screens.plugin_panel = None);
  check "panel toggle opens sidebar"
    ((Tui_app.layout state).sidebar_width = 42);
  check "panel toggle persists auto"
    (action
    = Tui_app.Plugin_panel_close_setting
        ("session.sidebar", Tui_dialogs.SString "auto"));
  (* config animations=false from the start: pending title dim *)
  let settings_stored (setting : Tui_dialogs.setting) =
    if setting.path = [ "animations" ] then
      Some (Tui_dialogs.SBool false)
    else None
  in
  let state = make_state ~untitled:true ~settings_stored () in
  check "initial animations off stored"
    (not state.Tui_app.sidebar.animations);
  check "initial title pending"
    state.Tui_app.sidebar.title_pending;
  check "initial title fallback"
    (contains state.Tui_app.sidebar.title "New session - ")

let () =
  if !failures > 0 then begin
    Printf.printf "%d failures\n%!" !failures;
    exit 1
  end
  else Printf.printf "all par233 checks passed\n%!"
