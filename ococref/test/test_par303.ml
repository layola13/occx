(* par303: home/session-list/session-tabs/sidebar/footer/header
   vs upstream v2.6.6 (packages/tui/src/component/session-tabs.tsx,
   context/session-tabs.tsx, context/session-tabs-model.ts,
   config/keybind.ts, app.tsx sessionTabBindingCommands).

   The promoted new-session (draft) slot is not a stored tab:
   cycle/cycleUnread/selectIndex/drag targets run over the real
   tabs only, navigating home records no tab history, and the
   vertical rail's number column counts real tabs only. Tab
   commands dispatch through the configured keybinds: a rebound
   or disabled binding moves/stops the key. Recently-closed menu
   titles refresh from the live session. *)

open Ocaml_opencode_lib

let check name cond = if not cond then failwith ("par303: " ^ name)

let contains hay needle =
  let lh = String.length hay and ln = String.length needle in
  let rec go i =
    i + ln <= lh && (String.sub hay i ln = needle || go (i + 1))
  in
  ln = 0 || go 0

let tab id = Tui_sidebar.make_tab ~title:id id

let draft =
  Tui_sidebar.make_tab ~title:Tui_sidebar.new_session_tab_title ~draft:true
    "draft"

let () =
  (* --- cycle skips the draft slot and wraps --- *)
  let state =
    Tui_sidebar.create_tabs [ tab "a"; tab "b"; draft ] "b"
  in
  let state, action = Tui_sidebar.step_tabs state Tui_sidebar.Ctrl_tab in
  check "cycle wraps past draft"
    (state.active = "a" && action = Tui_sidebar.Activate "a");
  let state =
    Tui_sidebar.create_tabs [ tab "a"; tab "b"; draft ] "a"
  in
  let state, _ = Tui_sidebar.step_tabs state Tui_sidebar.Ctrl_shift_tab in
  check "cycle previous wraps past draft" (state.active = "b");
  (* cycling from home enters at the first/last real tab *)
  let state =
    Tui_sidebar.create_tabs [ tab "a"; tab "b"; draft ] "draft"
  in
  let state, _ = Tui_sidebar.step_tabs state Tui_sidebar.Ctrl_tab in
  check "cycle from home first" (state.active = "a");
  let state =
    Tui_sidebar.create_tabs [ tab "a"; tab "b"; draft ] "draft"
  in
  let state, _ = Tui_sidebar.step_tabs state Tui_sidebar.Ctrl_shift_tab in
  check "cycle from home last" (state.active = "b");
  (* cycleUnread never lands on the draft slot *)
  let unread_b =
    { (tab "b") with Tui_sidebar.unread = Some Tui_sidebar.Activity }
  in
  let state =
    Tui_sidebar.create_tabs [ tab "a"; unread_b; draft ] "b"
  in
  let state, _ = Tui_sidebar.step_tabs state Tui_sidebar.Alt_shift_down in
  check "cycle unread wraps to itself past draft" (state.active = "b");
  (* selectIndex counts real tabs only *)
  let state =
    Tui_sidebar.create_tabs [ tab "a"; tab "b"; draft ] "a"
  in
  let state, action =
    Tui_sidebar.step_tabs state (Tui_sidebar.Leader_digit 3)
  in
  check "select 3 with draft is no-op"
    (state.active = "a" && action = Tui_sidebar.No_tab_action);
  let state, _ =
    Tui_sidebar.step_tabs state (Tui_sidebar.Leader_digit 2)
  in
  check "select 2 real tab" (state.active = "b");
  (* navigating home records no tab history *)
  let state =
    Tui_sidebar.create_tabs [ tab "a"; tab "b"; draft ] "a"
  in
  let state, _ = Tui_sidebar.activate state "b" in
  let state, _ = Tui_sidebar.activate state "draft" in
  check "draft activate keeps history"
    (state.history.entries = [ "b" ] && state.history.index = 0);
  (* history back from home returns to the latest entry *)
  let state, action = Tui_sidebar.step_tabs state Tui_sidebar.History_back in
  check "history back from home"
    (state.active = "b" && action = Tui_sidebar.Activate "b");
  let state, _ = Tui_sidebar.activate state "a" in
  let state, _ = Tui_sidebar.step_tabs state Tui_sidebar.History_back in
  check "history back" (state.active = "b");
  let state, _ = Tui_sidebar.step_tabs state Tui_sidebar.Ctrl_i in
  check "history forward" (state.active = "a");
  (* close with no current tab: history latest, else last tab *)
  let state = Tui_sidebar.create_tabs [ tab "a"; tab "b" ] "" in
  let state, _ = Tui_sidebar.activate state "a" in
  let state = { state with active = "" } in
  let state, action = Tui_sidebar.step_tabs state Tui_sidebar.Leader_w in
  check "close at home returns to history"
    (state.active = "a" && action = Tui_sidebar.Activate "a");
  let state = Tui_sidebar.create_tabs [ tab "a"; tab "b" ] "" in
  let state, _ = Tui_sidebar.step_tabs state Tui_sidebar.Leader_w in
  check "close at home falls back to last tab" (state.active = "b");
  (* --- drag targets clamp to the last real tab --- *)
  let state =
    Tui_sidebar.create_tabs [ tab "a"; tab "b"; draft ] "a"
  in
  check "vertical drag target clamps"
    (Tui_sidebar.drag_target_vertical ~height:40 ~width:42 state 39
     = Some 1);
  check "horizontal drag target clamps"
    (Tui_sidebar.drag_target_horizontal ~width:80 state 79 = Some 1);
  let only_draft = Tui_sidebar.create_tabs [ draft ] "draft" in
  check "drag target draft only vertical"
    (Tui_sidebar.drag_target_vertical ~height:40 ~width:42 only_draft 5
     = None);
  check "drag target draft only horizontal"
    (Tui_sidebar.drag_target_horizontal ~width:80 only_draft 5 = None);
  (* --- vertical number column counts real tabs only --- *)
  let many =
    Tui_sidebar.create_tabs ~color_enabled:false
      (tab "Alpha"
       :: List.init 98 (fun i -> tab ("ses_" ^ string_of_int i))
       @ [ draft ])
      "Alpha"
  in
  let lines =
    Tui_sidebar.render_tabs ~numbers:true ~width:42 ~height:10 many
  in
  check "vertical number width excludes draft"
    (contains (List.nth lines 1) " 1 Alpha"
     && not (contains (List.nth lines 1) "  1 Alpha"));
  (* --- app dispatch + keybind gating --- *)
  let session = Session.create_new ~title:"Alpha" () in
  Session.add_user session "hi";
  let tui =
    Tui.create ~model:"m" ~provider:"test" ~directory:"/tmp/proj"
      ~color_enabled:false session
  in
  let sid = Session.id session in
  let app = Tui_app.create ~width:160 ~height:40 tui in
  let app =
    {
      app with
      Tui_app.tabs =
        Tui_sidebar.create_tabs ~color_enabled:false
          [ Tui_sidebar.make_tab ~title:"Alpha" sid; tab "ses_beta"; draft ]
          sid;
    }
  in
  let app2, action = Tui_app.dispatch_command app "session.tab.next" in
  check "dispatch tab.next"
    (action = Tui_app.Activate_session "ses_beta"
     && app2.Tui_app.tabs.active = "ses_beta");
  let _, action = Tui_app.dispatch_command app2 "session.tab.next" in
  check "dispatch tab.next wraps past draft"
    (action = Tui_app.Activate_session sid);
  let _, action =
    Tui_app.dispatch_command app "session.tab.select.3"
  in
  check "dispatch select.3 draft no-op" (action = Tui_app.Continue);
  let _, action =
    Tui_app.dispatch_command app "session.tab.select.2"
  in
  check "dispatch select.2"
    (action = Tui_app.Activate_session "ses_beta");
  (* rebound tab.next: ctrl+tab stops, ctrl+n switches *)
  let keybinds =
    Tui_keybind.resolve
      (Json.Object
         [
           ( "keybinds",
             Json.Object
               [ ("session.tab.next", Json.String "ctrl+n") ] );
         ])
  in
  let rebound =
    { app with screens = { app.screens with keybinds } }
  in
  let _, action =
    Tui_app.step_term_event rebound (`Key (`Tab, [ `Ctrl ]))
  in
  check "rebound ctrl+tab inert" (action = Tui_app.Continue);
  let _, action =
    Tui_app.step_term_event rebound (`Key (`ASCII 'n', [ `Ctrl ]))
  in
  check "rebound ctrl+n switches"
    (action = Tui_app.Activate_session "ses_beta");
  (* disabled tab.next: neither key switches *)
  let keybinds =
    Tui_keybind.resolve
      (Json.Object
         [
           ( "keybinds",
             Json.Object
               [ ("session.tab.next", Json.String "none") ] );
         ])
  in
  let disabled =
    { app with screens = { app.screens with keybinds } }
  in
  let _, action =
    Tui_app.step_term_event disabled (`Key (`Tab, [ `Ctrl ]))
  in
  check "disabled ctrl+tab inert" (action = Tui_app.Continue);
  (* default ctrl+tab still switches *)
  let _, action =
    Tui_app.step_term_event app (`Key (`Tab, [ `Ctrl ]))
  in
  check "default ctrl+tab switches"
    (action = Tui_app.Activate_session "ses_beta");
  (* leader digit gating: select.1 without <leader>1 *)
  let keybinds =
    Tui_keybind.resolve
      (Json.Object
         [
           ( "keybinds",
             Json.Object
               [ ("session.tab.select.2", Json.String "ctrl+2") ] );
         ])
  in
  let rebound =
    { app with screens = { app.screens with keybinds } }
  in
  let rebound, _ =
    Tui_app.step_term_event rebound (`Key (`ASCII 'x', [ `Ctrl ]))
  in
  let _, action =
    Tui_app.step_term_event rebound (`Key (`ASCII '2', []))
  in
  check "leader+2 inert when rebound" (action = Tui_app.Continue);
  let _, action =
    Tui_app.step_term_event rebound (`Key (`ASCII '2', [ `Ctrl ]))
  in
  check "ctrl+2 selects" (action = Tui_app.Activate_session "ses_beta");
  (* default leader+2 selects *)
  let app3, _ =
    Tui_app.step_term_event app (`Key (`ASCII 'x', [ `Ctrl ]))
  in
  let _, action = Tui_app.step_term_event app3 (`Key (`ASCII '2', [])) in
  check "default leader+2 selects"
    (action = Tui_app.Activate_session "ses_beta");
  (* leader+w gating: close rebound away from <leader>w *)
  let keybinds =
    Tui_keybind.resolve
      (Json.Object
         [
           ( "keybinds",
             Json.Object
               [ ("session.tab.close", Json.String "ctrl+w") ] );
         ])
  in
  let rebound =
    { app with screens = { app.screens with keybinds } }
  in
  let rebound, _ =
    Tui_app.step_term_event rebound (`Key (`ASCII 'x', [ `Ctrl ]))
  in
  let state, action =
    Tui_app.step_term_event rebound (`Key (`ASCII 'w', []))
  in
  check "leader+w inert when rebound"
    (action = Tui_app.Continue
     && List.length state.Tui_app.tabs.tabs = 3);
  (* --- recently closed titles refresh from the live session --- *)
  let closed =
    Tui_sidebar.record_closed []
      (Tui_sidebar.make_tab ~title:"Old title" "ses_closed")
      0
  in
  let app =
    {
      app with
      Tui_app.tabs = { app.Tui_app.tabs with closed };
      tab_menu = Some (0, 0, None, None, None);
      sessions =
        [
          Tui_dialog.make_session_entry ~id:"ses_closed"
            ~title:"Renamed title" ();
        ];
    }
  in
  let titles =
    List.map
      (fun (action : Tui_app.tab_menu_action) -> action.menu_title)
      (Tui_app.tab_menu_actions app)
  in
  check "recently closed live title"
    (List.mem "Renamed title" titles
     && not (List.mem "Old title" titles));
  print_endline "test_par303 ok"
