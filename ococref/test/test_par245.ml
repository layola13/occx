open Ocaml_opencode_lib

(* par245 MCP dialog / image_preview / settings / theme picker
   scan vs original 2.6.6 (component/dialog-mcp.tsx,
   dialog-image-preview.tsx, dialog-config.tsx,
   dialog-theme-list.tsx, dialog-error-details.tsx,
   context/theme.tsx):
   - mcp footer view-error hint only for focusedError (failed,
     or needs_auth without integration); status footer colors
     (success+bold connected, error failed, warning needs_auth,
     muted pending/loading); detail is DialogErrorDetails
     (error-only body, c copy / i investigate / scroll, esc
     back to list, medium); open list rebuilds on status change
     preserving selection
   - settings rich_media defaults in display and cycling,
     theme.name shows/cycles from themes.selected and applies
     live (theme.mode too), DialogSelectChoice open footer and
     footerOverhang 2, detail only under new designs, copy
     behavior win32 default manual
   - theme alias opencode2 -> opencode; filter with no match
     keeps the previewed theme, clearing restores initial
   - image preview footer previous/next clickable (new band and
     legacy row), backdrop/esc close, inside click inert *)

let check name cond = if not cond then failwith ("test_par245: " ^ name)

let contains haystack needle =
  let h = String.length haystack and n = String.length needle in
  let rec go i =
    if i + n > h then false
    else if String.sub haystack i n = needle then true
    else go (i + 1)
  in
  n = 0 || go 0

let server name status ?error ?integration_id () : Tui_dialogs.mcp_server =
  { name; status; error; integration_id }

let () =
  (* --- MCP footer hints --- *)
  let gated =
    server "g" "needs_auth" ~error:"login" ~integration_id:"int_g" ()
  in
  check "needs_auth+integration: sign in only"
    (Tui_dialogs.mcp_footer_actions [ gated ] (Some "g")
    = [ ("sign in", "space") ]);
  let ungated = server "u" "needs_auth" ~error:"login" () in
  check "needs_auth no integration: view error"
    (Tui_dialogs.mcp_footer_actions [ ungated ] (Some "u")
    = [ ("sign in", "space"); ("view error", "enter") ]);
  let failed = server "f" "failed" ~error:"boom" () in
  check "failed: retry + view error"
    (Tui_dialogs.mcp_footer_actions [ failed ] (Some "f")
    = [ ("retry", "space"); ("view error", "enter") ]);
  let stale = server "s" "connected" ~error:"old" () in
  check "connected stale error: disconnect only"
    (Tui_dialogs.mcp_footer_actions [ stale ] (Some "s")
    = [ ("disconnect", "space") ]);
  check "no focus: connect, no view error (dialogs/mcp.rs focused)"
    (Tui_dialogs.mcp_footer_actions [ failed; gated ] None
    = [ ("connect", "space") ]);

  (* --- MCP status footer colors --- *)
  let dialog =
    Tui_dialogs.mcp_dialog ~loading:[ "load" ]
      [
        server "conn" "connected" ();
        server "fail" "failed" ~error:"x" ();
        server "auth" "needs_auth" ~error:"x" ();
        server "pend" "pending" ();
        server "load" "connected" ();
        server "off" "disabled" ();
      ]
  in
  let item name =
    List.find
      (fun (i : Tui_dialog.item) -> i.value = name)
      dialog.Tui_dialog.options
  in
  check "connected success, footer not bold (dialogs/mcp.rs)"
    ((item "conn").footer_success && not (item "conn").footer_bold);
  check "failed danger" (item "fail").footer_danger;
  check "needs_auth warning" (item "auth").footer_warning;
  check "pending muted"
    (not
       ((item "pend").footer_success || (item "pend").footer_danger
       || (item "pend").footer_warning));
  check "loading muted + Connecting"
    (not (item "load").footer_success
    && (item "load").footer = Some "Connecting …");
  check "disabled muted" (not (item "off").footer_warning);
  check "sorted by name"
    (List.map (fun (i : Tui_dialog.item) -> i.value) dialog.options
    = [ "auth"; "conn"; "fail"; "load"; "off"; "pend" ]);

  (* --- Settings registry / rich_media / copy default --- *)
  let by_id id =
    List.find (fun s -> Tui_dialogs.setting_id s = id) Tui_dialogs.settings
  in
  List.iter
    (fun id ->
      check ("rich_media display on " ^ id)
        (Tui_dialogs.setting_display ~rich_media:true None (by_id id)
        = "on");
      check ("plain display off " ^ id)
        (Tui_dialogs.setting_display None (by_id id) = "off");
      check ("rich_media cycle from on " ^ id)
        (Tui_dialogs.setting_change ~rich_media:true None (by_id id) 1
        = Some (Tui_dialogs.SBool false));
      check ("plain cycle from off " ^ id)
        (Tui_dialogs.setting_change None (by_id id) 1
        = Some (Tui_dialogs.SBool true)))
    [ "session.image_preview"; "prompt.image_preview" ];
  check "copy default win32"
    (Tui_dialogs.copy_behavior_default ~windows:true
    = Tui_dialogs.SString "manual");
  check "copy default posix"
    (Tui_dialogs.copy_behavior_default ~windows:false
    = Tui_dialogs.SString "select");
  check "copy registry default follows platform"
    ((by_id "terminal.copy").Tui_dialogs.default
    = Tui_dialogs.copy_behavior_default ~windows:Platform.is_windows);

  (* --- Settings dialog: theme value, choice footer, detail --- *)
  let dialog =
    Tui_dialogs.config_dialog ~theme_name:"dracula"
      ~selected_id:"theme.name"
      ~stored:(fun _ -> Some (Tui_dialogs.SString "stale-raw"))
      ()
  in
  let theme_item = List.hd dialog.Tui_dialog.options in
  check "theme footer is selected name, open choice"
    (theme_item.footer = Some "  dracula ↵");
  check "footer overhang 2" (theme_item.footer_overhang = 2);
  check "detail under new designs" (theme_item.detail <> None);
  let legacy =
    Tui_dialogs.config_dialog ~new_designs:false ~theme_name:"dracula"
      ~stored:(fun _ -> None) ()
  in
  check "legacy no detail"
    ((List.hd legacy.Tui_dialog.options).detail = None);
  check "legacy dialog flag" (not legacy.Tui_dialog.new_designs);
  check "legacy footer plain"
    ((List.hd legacy.Tui_dialog.options).footer = Some "dracula");
  check "legacy change hint"
    (legacy.Tui_dialog.footer_actions = [ ("change", "←/→") ]);

  (* --- theme alias --- *)
  let registry = Tui_themes.empty_registry in
  check "alias opencode2"
    (Tui_themes.alias_name registry "opencode2" = "opencode");
  check "has opencode2" (Tui_themes.has_theme registry "opencode2");
  (match Tui_themes.resolve registry "opencode2" Tui_theme.Dark with
   | Ok theme -> check "resolve alias name" (theme.Tui_theme.name = "opencode")
   | Error _ -> check "resolve alias" false);

  (* --- image preview hit geometry --- *)
  let hit ~count ~new_designs ~x ~y =
    Tui_screens.image_hit ~width:160 ~height:40 ~count ~new_designs ~x ~y
  in
  (* bw 116, box_x 22, img_h 32, new box_h 39 box_y 0, footer y 37 *)
  check "new next" (hit ~count:3 ~new_designs:true ~x:132 ~y:37 = Image_next);
  check "new prev" (hit ~count:3 ~new_designs:true ~x:118 ~y:37 = Image_prev);
  check "new inside" (hit ~count:3 ~new_designs:true ~x:60 ~y:10 = Image_inside);
  check "new backdrop" (hit ~count:3 ~new_designs:true ~x:0 ~y:10 = Image_close);
  check "new esc label" (hit ~count:3 ~new_designs:true ~x:133 ~y:1 = Image_close);
  check "single footer inert"
    (hit ~count:1 ~new_designs:true ~x:132 ~y:37 = Image_inside);
  (* legacy box_h 38 box_y 1, footer y 37 *)
  check "legacy prev"
    (hit ~count:3 ~new_designs:false ~x:25 ~y:37 = Image_prev);
  check "legacy next"
    (hit ~count:3 ~new_designs:false ~x:132 ~y:37 = Image_next);
  check "legacy inside"
    (hit ~count:3 ~new_designs:false ~x:80 ~y:37 = Image_inside);

  (* --- error panel size --- *)
  let details : Tui_screens.error_details =
    {
      error_title = "MCP server: f";
      source = None;
      error = "boom";
      context = Some "Status: failed";
      diagnostic_ref = None;
    }
  in
  let panel =
    Tui_screens.error_panel ~size:Tui_dialog.Medium ~copied:false ~width:160
      ~offset:0 details
  in
  check "error panel medium" (panel.Tui_dialogs.size = Tui_dialog.Medium);
  check "error panel body error only" (panel.lines = [ "boom" ]);
  check "error panel footer"
    (panel.footer_actions = [ ("investigate", "i"); ("copy details", "c") ]);

  (* --- app level --- *)
  let session = Session.create_new ~title:"par245" () in
  let tui =
    Tui.create ~model:"m" ~provider:"p" ~directory:"/tmp"
      ~color_enabled:false session
  in
  let make ?(mcp_servers = []) () =
    Tui_app.create ~width:160 ~height:40 ~mcp_servers tui
  in
  let key state event = Tui_app.step_term_event state event in
  let esc = `Key (`Escape, []) in
  let enter = `Key (`Enter, []) in
  let down = `Key (`Arrow `Down, []) in
  let right = `Key (`Arrow `Right, []) in
  let char c = `Key (`ASCII c, []) in

  (* MCP detail flow *)
  let servers =
    [ server "b" "failed" ~error:"boom-b" (); server "a" "connected" () ]
  in
  let state, _ = Tui_app.dispatch_command (make ~mcp_servers:servers ()) "mcp.list" in
  let state, _ = key state down in
  check "sorted selection b"
    (match state.Tui_app.dialog with
     | Some (_, dialog) ->
         Option.map
           (fun (i : Tui_dialog.item) -> i.value)
           (Tui_dialog.selected_option dialog)
         = Some "b"
     | None -> false);
  let state, _ = key state enter in
  check "detail panel open"
    (Option.map fst state.Tui_app.panel = Some Tui_app.Error_details
    && state.Tui_app.mcp_detail = Some "b");
  let text =
    Tui_app.render_lines ~color:false ~width:160 ~height:40 state
    |> String.concat "\n"
  in
  check "detail title+error" (contains text "MCP server: b" && contains text "boom-b");
  check "detail body hides context" (not (contains text "Configuration:"));
  let state, action = key state (char 'c') in
  check "detail copy carries context"
    (match action with
     | Tui_app.Error_copy text ->
         contains text "MCP server: b" && contains text "Status: failed"
         && contains text "Configuration: mcp.servers.b"
     | _ -> false);
  let state, _ = key state esc in
  check "esc back to list"
    (state.Tui_app.panel = None
    && Option.map fst state.Tui_app.dialog = Some Tui_app.Mcps
    && state.Tui_app.mcp_detail = None);
  check "back keeps selection"
    (match state.Tui_app.dialog with
     | Some (_, dialog) ->
         Option.map
           (fun (i : Tui_dialog.item) -> i.value)
           (Tui_dialog.selected_option dialog)
         = Some "b"
     | None -> false);
  (* status refresh rebuilds open list, selection preserved *)
  let state =
    Tui_app.set_mcp_servers state
      [ server "b" "connected" (); server "a" "connected" () ]
  in
  check "refresh footer connected"
    (match state.Tui_app.dialog with
     | Some (_, dialog) ->
         let b =
           List.find
             (fun (i : Tui_dialog.item) -> i.value = "b")
             dialog.Tui_dialog.options
         in
         b.footer = Some "Connected ✓"
         && Option.map
              (fun (i : Tui_dialog.item) -> i.value)
              (Tui_dialog.selected_option dialog)
            = Some "b"
     | None -> false);
  let state, _ = key state esc in
  check "esc closes list" (state.Tui_app.dialog = None);

  (* investigate closes everything *)
  let state, _ = Tui_app.dispatch_command (make ~mcp_servers:servers ()) "mcp.list" in
  let state, _ = key state down in
  let state, _ = key state enter in
  let state, action = key state (char 'i') in
  check "investigate action"
    (match action with
     | Tui_app.Error_investigate text -> contains text "boom-b"
     | _ -> false);
  check "investigate closes"
    (state.Tui_app.dialog = None && state.Tui_app.panel = None
    && state.Tui_app.mcp_detail = None);

  (* theme picker: no-match filter keeps preview, clear restores *)
  let state, _ = Tui_app.dispatch_command (make ()) "theme.switch" in
  let initial = state.Tui_app.theme_name in
  let state, _ = key state down in
  let previewed = state.Tui_app.theme_name in
  check "move previews" (previewed <> initial);
  let state, _ = key state (char 'q') in
  check "no-match keeps preview" (state.Tui_app.theme_name = previewed);
  let state, _ = key state (`Key (`Backspace, [])) in
  check "clear filter restores initial" (state.Tui_app.theme_name = initial);
  let state, _ = key state down in
  let state, _ = key state esc in
  check "esc restores initial" (state.Tui_app.theme_name = initial);

  (* settings: theme cycle applies live, mode cycle applies *)
  let state, _ = Tui_app.dispatch_command (make ()) "opencode.settings" in
  let before = state.Tui_app.theme_name in
  let state, action = key state right in
  check "theme cycle live" (state.Tui_app.theme_name <> before);
  check "theme cycle persists"
    (match action with
     | Tui_app.Setting_changed ("theme.name", Tui_dialogs.SString name) ->
         name = state.Tui_app.theme_name
     | _ -> false);
  let state, _ = key state down in
  let state, _ = key state right in
  check "mode dark" (state.Tui_app.theme_mode = Tui_theme.Dark);
  let state, action = key state right in
  check "mode light live" (state.Tui_app.theme_mode = Tui_theme.Light);
  check "mode persists"
    (match action with
     | Tui_app.Setting_changed ("theme.mode", Tui_dialogs.SString "light") ->
         true
     | _ -> false);

  (* image preview mouse: next click advances, backdrop closes *)
  let images : Tui_screens.image_item list =
    [
      { uri = "file:///a.png"; mention = Some "@a.png" };
      { uri = "file:///b.png"; mention = Some "@b.png" };
    ]
  in
  let screens = { Tui_screens.default_data with images } in
  let state = Tui_app.create ~width:160 ~height:40 ~screens tui in
  let panel =
    Tui_screens.image_panel ~failed:false ~index:0 images
  in
  let state =
    { state with Tui_app.panel = Some (Tui_app.Image_preview, panel) }
  in
  let click state x y =
    let state, _ = key state (`Mouse (`Press `Left, (x, y), [])) in
    fst (key state (`Mouse (`Release, (x, y), [])))
  in
  let state = click state 132 37 in
  check "footer next click" (state.Tui_app.image_index = 1);
  let state = click state 118 37 in
  check "footer prev click" (state.Tui_app.image_index = 0);
  let state = click state 60 10 in
  check "inside click inert"
    (state.Tui_app.image_index = 0 && state.Tui_app.panel <> None);
  let state = click state 0 10 in
  check "backdrop closes" (state.Tui_app.panel = None);

  print_endline "test_par245 ok"
