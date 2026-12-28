(* par453: sidebar/diff/mini/form rescan vs opencode v2.6.6
   (read as text only: cli-rs tui frame/mod.rs + frame/resize.rs
   + frame/layout.rs, routes/session/sidebar.rs, local
   storage.rs; diffs/{viewer,view,tree,keys}.rs + ui/diff.rs,
   mini footers/{form,permission,mod}.rs + prompt/mod.rs and
   routes/session/form.rs rescanned without a further change).

   Gaps fixed (the layout.json state was not persisted at all):
   - pane widths: a sidebar/rail/right-pane drag resized only
     in-session and every restart fell back to 42/half. The
     committed widths now load from and save to
     state/<channel>/tui/layout.json (verticalTabsWidth,
     sidebarWidth, paneWidth with terminalWidth as its read
     fallback), widths reading as as_u64 cast to u16.
   - session.tabs.toggle (<leader>v, palette Show/Hide tabs)
     did not exist: the vertical rail could not hide. It now
     toggles tabsHidden in layout.json, the first hide toasts
     "Tabs hidden · ctrl+x v" with a Show tabs action and sets
     tabsHiddenHinted, a click on the shown rail handle hides
     it, a click/drag on the hidden left edge brings it back,
     and a drag below 3 columns hides it live (frame/resize.rs
     collapse form; the rail double-click reset is gone with
     it, as in the original).
   - the sidebar toggle wrote config session.sidebar; the
     original writes layout "sidebar" hide/auto, which then
     overrides the config until the config itself changes
     (follow_sidebar_setting clears it to null and closes the
     explicit open).

   Rescanned, already matching: sidebar context/limit/mcp/todo/
   footer, docked/overlay/wide and child-session visibility;
   diff viewer tree/image/menu/keys and ui/diff split/gutter;
   mini form/permission submitting gates and paint, form
   fields/validate/review. Still open: mini submitting needs
   the async reply plumbing to clear on failure, the form
   "1 of N" waiting count needs the pending-form list, a
   terminal-pane drag release still reports Terminal_resize
   instead of also committing paneWidth, and an external
   config edit does not yet clear the sidebar layout override
   (only the settings dialog does). *)

open Ocaml_opencode_lib

let check name cond = if not cond then failwith ("par453: " ^ name)

let layout_json text =
  match Json.parse text with
  | Ok json -> Tui_sidebar.layout_of_json (Some json)
  | Error _ -> failwith "par453: fixture parse"

let make_state ?(width = 200) ?layout ?(vertical = true)
    ?(config_sidebar = None) () =
  let session = Session.create_new ~title:"Fix the parser" () in
  Session.add_user session "hello";
  let tui =
    Tui.create ~model:"test-model" ~provider:"test"
      ~directory:"/tmp/proj" ~color_enabled:false session
  in
  let tabs =
    Tui_sidebar.create_tabs ~color_enabled:false
      [ Tui_sidebar.make_tab ~title:"Fix the parser" (Session.id session) ]
      (Session.id session)
  in
  Tui_app.create ~width ~height:40 ~tabs ?layout tui
  |> fun state ->
  Tui_app.set_settings_stored state (fun setting ->
      match setting.Tui_dialogs.path with
      | [ "tabs"; "layout" ] when vertical ->
          Some (Tui_dialogs.SString "vertical")
      | [ "session"; "sidebar" ] ->
          Option.map (fun value -> Tui_dialogs.SString value) config_sidebar
      | _ -> None)

let mouse state kind x y =
  Tui_app.step_term_event state (`Mouse (kind, (x, y), []))

let () =
  (* --- layout.json parsing (frame/mod.rs reload) --- *)
  let stored =
    layout_json
      {|{"verticalTabsWidth":30,"sidebarWidth":50,"paneWidth":70,
         "tabsHidden":true,"tabsHiddenHinted":true,"sidebar":"hide"}|}
  in
  check "widths load"
    (stored.Tui_sidebar.vertical_tabs_width = Some 30
    && stored.sidebar_stored_width = Some 50
    && stored.pane_stored_width = Some 70);
  check "hidden loads" (stored.tabs_hidden && stored.tabs_hidden_hinted);
  check "sidebar loads" (stored.sidebar_layout = Some "hide");
  let stored = layout_json {|{"terminalWidth":66}|} in
  check "terminalWidth fallback" (stored.pane_stored_width = Some 66);
  let stored =
    layout_json
      {|{"verticalTabsWidth":30.0,"sidebarWidth":-5,"paneWidth":"70",
         "tabsHidden":1,"sidebar":null}|}
  in
  check "as_u64 rejects float/negative/string"
    (stored.vertical_tabs_width = None
    && stored.sidebar_stored_width = None
    && stored.pane_stored_width = None);
  check "tabsHidden needs true" (not stored.tabs_hidden);
  check "sidebar null is no override" (stored.sidebar_layout = None);
  let stored = layout_json {|{"sidebarWidth":65578}|} in
  check "width wraps u16" (stored.sidebar_stored_width = Some 42);
  check "array is empty layout"
    (Tui_sidebar.layout_of_json (Some (Json.Array []))
     = Tui_sidebar.empty_layout);
  (* --- layout.json saving (storage.rs update) --- *)
  let path =
    Filename.concat (Filename.get_temp_dir_name ())
      ("par453-layout-" ^ string_of_int (Unix.getpid ()) ^ ".json")
  in
  (try Sys.remove path with _ -> ());
  Tui_sidebar.save_layout_value ~path "sidebarWidth" (Json.Number "50");
  Tui_sidebar.save_layout_value ~path "tabsHidden" (Json.Bool true);
  let stored = Tui_sidebar.load_layout ~path () in
  check "save merges keys"
    (stored.sidebar_stored_width = Some 50 && stored.tabs_hidden);
  Tui_sidebar.save_layout_value ~path "sidebar" Json.Null;
  check "save null clears override"
    ((Tui_sidebar.load_layout ~path ()).sidebar_layout = None
    && (Tui_sidebar.load_layout ~path ()).sidebar_stored_width = Some 50);
  let channel = open_out_bin path in
  output_string channel "[1,2]";
  close_out channel;
  Tui_sidebar.save_layout_value ~path "sidebarWidth" (Json.Number "50");
  let channel = open_in_bin path in
  let text = really_input_string channel (in_channel_length channel) in
  close_in channel;
  check "stored array takes no insert" (text = "[1,2]");
  Sys.remove path;
  (* --- stored layout reaches the frame --- *)
  let state =
    make_state
      ~layout:
        {
          Tui_sidebar.empty_layout with
          vertical_tabs_width = Some 30;
          sidebar_stored_width = Some 50;
          tabs_hidden = true;
          tabs_hidden_hinted = true;
        }
      ()
  in
  check "stored rail hidden" ((Tui_app.layout state).tabs_width = 0);
  check "stored sidebar width" ((Tui_app.layout state).sidebar_width = 50);
  let state, action = Tui_app.dispatch_command state "session.tabs.toggle" in
  check "toggle shows at stored width"
    ((Tui_app.layout state).tabs_width = 30
    && action = Tui_app.Layout_changed [ ("tabsHidden", Json.Bool false) ]);
  (* --- first hide toasts and hints once --- *)
  let state = make_state () in
  check "rail shown" ((Tui_app.layout state).tabs_width = 42);
  let state, action = Tui_app.dispatch_command state "session.tabs.toggle" in
  check "first hide writes hint"
    (action
     = Tui_app.Layout_changed
         [ ("tabsHidden", Json.Bool true);
           ("tabsHiddenHinted", Json.Bool true) ]);
  check "first hide toast"
    (state.Tui_app.toast = Some "Tabs hidden \u{00b7} ctrl+x v");
  check "hidden rail width 0" ((Tui_app.layout state).tabs_width = 0);
  let state, _ = Tui_app.dispatch_command state "session.tabs.toggle" in
  let _state, action = Tui_app.dispatch_command state "session.tabs.toggle" in
  check "second hide no hint write"
    (action = Tui_app.Layout_changed [ ("tabsHidden", Json.Bool true) ]);
  (* leader v reaches it; horizontal layout cannot toggle *)
  let state = make_state () in
  let state, _ =
    Tui_app.step_term_event state (`Key (`ASCII 'X', [ `Ctrl ]))
  in
  let state, _ = Tui_app.step_term_event state (`Key (`ASCII 'v', [])) in
  check "leader v hides" ((Tui_app.layout state).tabs_width = 0);
  let state = make_state ~vertical:false () in
  let _state, action =
    Tui_app.dispatch_command state "session.tabs.toggle"
  in
  check "horizontal cannot toggle" (action = Tui_app.Continue);
  (* --- rail handle: click hides, edge click shows, drag commits --- *)
  let state = make_state () in
  let state, _ = mouse state (`Press `Left) 41 5 in
  let state, action = mouse state `Release 41 5 in
  check "handle click hides"
    ((Tui_app.layout state).tabs_width = 0
    && match action with Tui_app.Layout_changed _ -> true | _ -> false);
  let state, _ = mouse state (`Press `Left) 0 5 in
  let state, _ = mouse state `Release 0 5 in
  check "edge click shows" ((Tui_app.layout state).tabs_width = 42);
  let state, _ = mouse state (`Press `Left) 41 5 in
  let state, _ = mouse state `Drag 29 5 in
  let state, action = mouse state `Release 29 5 in
  check "drag commits verticalTabsWidth"
    ((Tui_app.layout state).tabs_width = 30
    && action
       = Tui_app.Layout_changed
           [ ("verticalTabsWidth", Json.Number "30") ]);
  (* drag below 3 hides live and keeps the width for its return *)
  let state, _ = mouse state (`Press `Left) 29 5 in
  let state, _ = mouse state `Drag 1 5 in
  check "drag below 3 hides live" ((Tui_app.layout state).tabs_width = 0);
  let state, _ = mouse state `Release 1 5 in
  let state, _ = Tui_app.dispatch_command state "session.tabs.toggle" in
  check "width kept after collapse" ((Tui_app.layout state).tabs_width = 30);
  (* --- sidebar drag commits sidebarWidth --- *)
  let state = make_state ~vertical:false () in
  check "sidebar docked" ((Tui_app.layout state).sidebar_width = 42);
  let state, _ = mouse state (`Press `Left) (200 - 42) 5 in
  let state, _ = mouse state `Drag (200 - 55) 5 in
  let _state, action = mouse state `Release (200 - 55) 5 in
  check "drag commits sidebarWidth"
    (action
     = Tui_app.Layout_changed [ ("sidebarWidth", Json.Number "55") ]);
  (* --- sidebar layout override vs config --- *)
  let state =
    make_state ~vertical:false ~config_sidebar:(Some "hide")
      ~layout:
        { Tui_sidebar.empty_layout with sidebar_layout = Some "auto" }
      ()
  in
  check "layout auto beats config hide"
    ((Tui_app.layout state).sidebar_width = 42);
  let state =
    make_state ~vertical:false
      ~layout:
        { Tui_sidebar.empty_layout with sidebar_layout = Some "hide" }
      ()
  in
  check "layout hide beats config auto"
    ((Tui_app.layout state).sidebar_width = 0);
  (* --- palette gate and title --- *)
  let titles available hidden =
    Tui_dialog.command_palette ~tabs_toggle_available:available
      ~tabs_hidden:hidden ()
    |> fun dialog ->
    List.filter_map
      (fun (item : Tui_dialog.item) ->
        if item.value = "session.tabs.toggle" then Some item.title
        else None)
      (Tui_dialog.visible_options dialog)
  in
  check "palette hides when unavailable" (titles false false = []);
  check "palette Hide tabs" (titles true false = [ "Hide tabs" ]);
  check "palette Show tabs" (titles true true = [ "Show tabs" ]);
  print_endline "par453 ok"
