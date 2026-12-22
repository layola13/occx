(* par280: settings/theme/MCP/status/LSP dialog rescan against
   v2.6.6 (packages/tui dialog-config/dialog-theme-list/
   dialog-mcp/dialog-status + cli-rs dialogs/{settings,
   theme_list,mcp,status}.rs; no LSP dialog exists upstream or
   here). Gaps fixed:
   - dialog.mcp.toggle follows config/keybind.ts (default
     space): the footer label is shortcuts.all, a rebound key
     toggles, and unbound hides the action so space types into
     the search filter (dialog-select visibleActions).
   - Settings Enter (change(1), preserveSelection) and MCP
     Enter on a no-op server keep the typed filter/selection
     instead of reopening fresh; a settings change also keeps
     the navigated flag.
   - DialogStatus honors new-designs=false (legacy bold header,
     ui/dialog.tsx DialogHeader) in both renderers, and a
     failed server without error text shows no invented
     "failed" detail. *)

open Ocaml_opencode_lib

let check name cond = if not cond then failwith ("par280: " ^ name)

let contains hay needle =
  let lh = String.length hay and ln = String.length needle in
  let rec go i =
    i + ln <= lh && (String.sub hay i ln = needle || go (i + 1))
  in
  ln = 0 || go 0

let server name status ?error ?integration_id () : Tui_dialogs.mcp_server =
  { name; status; error; integration_id }

let session = Session.create_new ~title:"par280" ()

let tui =
  Tui.create ~model:"m" ~provider:"p" ~directory:"/tmp"
    ~color_enabled:false session

let enter = `Key (`Enter, [])
let space = `Key (`ASCII ' ', [])
let char c = `Key (`ASCII c, [])

let step state event = Tui_app.step_term_event state event

let type_text state text =
  String.fold_left (fun state c -> fst (step state (char c))) state text

let dialog_of state =
  match state.Tui_app.dialog with
  | Some (_, dialog) -> dialog
  | None -> failwith "par280: expected dialog"

let selected_value state =
  match Tui_dialog.selected_option (dialog_of state) with
  | Some item -> item.Tui_dialog.value
  | None -> ""

let screens_with_keybinds pairs =
  {
    Tui_screens.default_data with
    Tui_screens.keybinds =
      Tui_keybind.resolve
        (Json.Object
           [
             ( "keybinds",
               Json.Object
                 (List.map (fun (k, v) -> (k, Json.String v)) pairs) );
           ]);
  }

let () =
  (* --- unit: toggle footer label / unbound --- *)
  let failed = server "f" "failed" ~error:"boom" () in
  check "default toggle footer"
    (Tui_dialogs.mcp_footer_actions [ failed ] (Some "f")
     = [ ("retry", "space"); ("view error", "enter") ]);
  check "rebound toggle footer"
    (Tui_dialogs.mcp_footer_actions ~toggle_key:(Some "ctrl+t")
       [ failed ] (Some "f")
     = [ ("retry", "ctrl+t"); ("view error", "enter") ]);
  check "unbound toggle hidden, hint kept"
    (Tui_dialogs.mcp_footer_actions ~toggle_key:None [ failed ]
       (Some "f")
     = [ ("view error", "enter") ]);
  let dialog =
    Tui_dialogs.mcp_dialog ~toggle_key:None [ failed ]
  in
  check "unbound dialog footer"
    (dialog.Tui_dialog.footer_actions = [ ("view error", "enter") ]);

  (* --- app: rebound toggle key --- *)
  let servers =
    [ server "alpha" "connected" (); server "beta" "disabled" () ]
  in
  let make ?screens () =
    Tui_app.create ~width:120 ~height:40 ?screens ~mcp_servers:servers
      tui
  in
  let screens =
    screens_with_keybinds [ ("dialog.mcp.toggle", "ctrl+t") ]
  in
  let state, _ =
    Tui_app.dispatch_command (make ~screens ()) "mcp.list"
  in
  check "footer label rebound"
    ((dialog_of state).Tui_dialog.footer_actions
     = [ ("disconnect", "ctrl+t") ]);
  (* space now types into the filter instead of toggling *)
  let state, action = step state space in
  check "space filters when rebound"
    ((dialog_of state).Tui_dialog.filter = " "
     && action = Tui_app.Continue);
  let state, _ = step state (`Key (`Backspace, [])) in
  let state, action = step state (`Key (`ASCII 't', [ `Ctrl ])) in
  check "ctrl+t toggles"
    (action = Tui_app.Mcp_toggle "alpha");
  check "toggle shows connecting"
    (match
       List.find_opt
         (fun (i : Tui_dialog.item) -> i.value = "alpha")
         (dialog_of state).Tui_dialog.options
     with
     | Some item -> item.footer = Some "Connecting …"
     | None -> false);

  (* --- app: unbound toggle --- *)
  let screens =
    screens_with_keybinds [ ("dialog.mcp.toggle", "none") ]
  in
  let state, _ =
    Tui_app.dispatch_command (make ~screens ()) "mcp.list"
  in
  check "unbound footer empty"
    ((dialog_of state).Tui_dialog.footer_actions = []);
  let state, action = step state space in
  check "unbound space filters"
    ((dialog_of state).Tui_dialog.filter = " "
     && action = Tui_app.Continue);

  (* --- MCP Enter no-op keeps filter/selection --- *)
  let state, _ = Tui_app.dispatch_command (make ()) "mcp.list" in
  let state = type_text state "beta" in
  check "mcp filter selects beta" (selected_value state = "beta");
  let state, _ = step state enter in
  check "mcp enter noop keeps filter"
    ((dialog_of state).Tui_dialog.filter = "beta"
     && selected_value state = "beta");

  (* --- Settings Enter keeps filter/selection --- *)
  let state, _ =
    Tui_app.dispatch_command (make ()) "opencode.settings"
  in
  let state = type_text state "mouse" in
  let before = selected_value state in
  let state, action = step state enter in
  check "settings enter cycles mouse"
    (action = Tui_app.Setting_changed ("mouse", Tui_dialogs.SBool false));
  check "settings enter keeps filter"
    ((dialog_of state).Tui_dialog.filter = "mouse"
     && selected_value state = before);
  (* left/right change keeps filter too *)
  let state, action = step state (`Key (`Arrow `Left, [])) in
  check "settings left cycles back"
    (action = Tui_app.Setting_changed ("mouse", Tui_dialogs.SBool true)
     && (dialog_of state).Tui_dialog.filter = "mouse");

  (* --- Status legacy designs + failed without error --- *)
  let screens =
    {
      Tui_screens.default_data with
      Tui_screens.experiments_config = [ ("new-designs", false) ];
    }
  in
  let state, _ =
    Tui_app.dispatch_command (make ~screens ()) "opencode.status"
  in
  check "status panel legacy"
    (match state.Tui_app.panel with
     | Some (Tui_app.Status, panel) -> not panel.Tui_dialogs.new_designs
     | _ -> false);
  let theme = Tui_theme.default in
  let broken = [ server "alpha" "failed" () ] in
  let legacy =
    Tui_pixel.status_image ~new_designs:false ~theme ~width:80
      ~height:24 broken
    |> Tui_notty.render_to_string ~cap:Notty.Cap.ansi ~width:80
         ~height:24
  in
  let modern =
    Tui_pixel.status_image ~new_designs:true ~theme ~width:80
      ~height:24 broken
    |> Tui_notty.render_to_string ~cap:Notty.Cap.ansi ~width:80
         ~height:24
  in
  check "status legacy header differs" (legacy <> modern);
  let plain =
    Tui_pixel.status_image ~theme ~width:80 ~height:24 broken
    |> Tui_notty.render_to_string ~width:80 ~height:24
  in
  check "failed without error invents nothing"
    (contains plain "alpha" && not (contains plain "alpha failed"));
  check "status detail empty"
    (Tui_dialogs.status_detail (List.hd broken) = "");
  let panel =
    Tui_dialogs.status_panel ~new_designs:false broken
  in
  check "status panel carries legacy" (not panel.new_designs)
