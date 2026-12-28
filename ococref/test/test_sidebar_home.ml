(* ctrl+x b (session.sidebar.toggle) route/width gating vs
   upstream 2.6.6: session-frame.tsx registers the command on
   the session route only, so on home it is a no-op (no layout
   persist, no explicit-open flag). In a session it toggles at
   every width: docked when wide, overlay when narrow, and the
   toggle writes layout.json "sidebar", not the config
   (routes/session/sidebar.rs set_shown, par453). *)

open Ocaml_opencode_lib

let failures = ref 0

let check name condition =
  if condition then Printf.printf "ok %s\n%!" name
  else begin
    incr failures;
    Printf.printf "FAIL %s\n%!" name
  end

let make_state ?(width = 160) ?(home = false) () =
  let session = Session.create_new ~title:"Fix the parser" () in
  if not home then Session.add_user session "hello";
  let tui =
    Tui.create ~model:"test-model" ~provider:"test"
      ~directory:"/tmp/proj" ~color_enabled:false session
  in
  let tabs =
    Tui_sidebar.create_tabs ~color_enabled:false
      [
        Tui_sidebar.make_tab ~draft:home
          ~title:(if home then "New session" else "Fix the parser")
          (Session.id session);
      ]
      (Session.id session)
  in
  Tui_app.create ~width ~height:30 ~tabs tui

let leader_b state =
  let state, _ =
    Tui_app.step_term_event state (`Key (`ASCII 'X', [ `Ctrl ]))
  in
  Tui_app.step_term_event state (`Key (`ASCII 'b', []))

let () =
  (* home, wide: no-op, twice; nothing persisted *)
  let state = make_state ~home:true () in
  let state, action = leader_b state in
  check "home toggle no persist" (action = Tui_app.Continue);
  check "home toggle no sidebar"
    ((Tui_app.layout state).sidebar_width = 0
    && not (Tui_app.layout state).sidebar_overlay);
  let _state, action = leader_b state in
  check "home toggle again no persist" (action = Tui_app.Continue);
  (* session, wide: docked auto, toggle hides+persists hide,
     toggle again shows+persists auto *)
  let state = make_state () in
  check "session wide docked" ((Tui_app.layout state).sidebar_width = 42);
  let state, action = leader_b state in
  check "session wide toggle off"
    ((Tui_app.layout state).sidebar_width = 0
    && action
       = Tui_app.Layout_changed [ ("sidebar", Json.String "hide") ]);
  let state, action = leader_b state in
  check "session wide toggle on"
    ((Tui_app.layout state).sidebar_width = 42
    && action
       = Tui_app.Layout_changed [ ("sidebar", Json.String "auto") ]);
  (* session, narrow (phone): auto hidden, toggle opens the
     overlay, toggle again closes it *)
  let state = make_state ~width:44 () in
  check "session narrow auto hidden"
    ((Tui_app.layout state).sidebar_width = 0
    && not (Tui_app.layout state).sidebar_overlay);
  let state, action = leader_b state in
  check "session narrow toggle overlay"
    ((Tui_app.layout state).sidebar_overlay
    && action
       = Tui_app.Layout_changed [ ("sidebar", Json.String "auto") ]);
  let state, action = leader_b state in
  check "session narrow toggle closes"
    (not (Tui_app.layout state).sidebar_overlay
    && action
       = Tui_app.Layout_changed [ ("sidebar", Json.String "hide") ]);
  if !failures > 0 then exit 1
