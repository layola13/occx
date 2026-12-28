(* par269: dialogs/palette/settings/theme/status deep scan vs
   opencode v2.6.6 (component/command-palette.tsx,
   component/dialog-config.tsx, component/dialog-theme-list.tsx,
   component/dialog-status.tsx, context/theme.tsx, ui/dialog.tsx,
   ui/dialog-select.tsx, util/project.ts, util/locale.ts).

   Gaps fixed:
   - palette footer shortcuts were hardcoded defaults: commands
     whose binding was never hardcoded (session.rename ctrl+r,
     session.find, session.compact, ...) showed no footer, and a
     user rebind / "none" / leader change never showed. Footer is
     shortcuts.all(command.id) from the live registry now; the
     Help dialog label likewise expands <leader> and drops "none".
   - palette session label ignored util/project.ts projectName
     (canonical basename fallback, canonical "/" unnamed, missing
     project ".") and truncated by display width instead of
     Locale.truncate's UTF-16 length.
   - settings theme.name cycling sorted lowercase-ASCII instead of
     localeCompare sensitivity base (DialogThemeList order).
   - theme.switch_mode (setMode) did not pin/persist
     config theme.mode.
   - Themes picker backdrop/esc-label mouse close kept the
     previewed theme (onCleanup restore only ran on escape) and
     did not return to Settings.
   - open Status panel was a snapshot; dialog-status.tsx reads
     the live MCP list. *)

open Ocaml_opencode_lib

let check name cond = if not cond then failwith ("par269: " ^ name)

let contains haystack needle =
  let h = String.length haystack and n = String.length needle in
  let rec go i = i + n <= h && (String.sub haystack i n = needle || go (i + 1)) in
  n = 0 || go 0

let make_state ?(width = 120) ?(height = 40) () =
  let session = Session.create_new ~title:"Fix the parser" () in
  Session.add_user session "first question";
  let tui =
    Tui.create ~agent:"build" ~model:"big-pickle" ~provider:"opencode"
      ~directory:"/tmp/proj" ~color_enabled:false session
  in
  Tui_app.create ~width ~height tui

let lines_text state =
  Tui_app.render_lines ~color:false ~width:(Tui_app.width state)
    ~height:(Tui_app.height state) state
  |> String.concat "\n"

let with_keybinds state json =
  let keybinds =
    match Json.parse json with
    | Ok config -> Tui_keybind.resolve config
    | Error _ -> failwith "par269: bad keybind json"
  in
  { state with Tui_app.screens = { state.Tui_app.screens with keybinds } }

let palette_item state filter value =
  let state, _ = Tui_app.dispatch_command state "command.palette.show" in
  match state.Tui_app.dialog with
  | Some (_, dialog) ->
      let dialog =
        if filter = "" then dialog
        else fst (Tui_dialog.step dialog (Tui_dialog.Char filter))
      in
      List.find_opt
        (fun (item : Tui_dialog.item) -> item.value = value)
        (Tui_dialog.visible_options dialog)
  | None -> None

let () =
  (* --- palette footers from the live keybind registry --- *)
  let state = make_state () in
  (match palette_item state "rename" "session.rename" with
   | Some item ->
       check "rename footer ctrl+r" (item.footer = Some "ctrl+r");
       check "rename search footer"
         (item.search_footer = Some "Session \u{00b7} ctrl+r")
   | None -> check "rename row present" false);
  (match palette_item state "compact" "session.compact" with
   | Some item ->
       check "compact footer leader" (item.footer = Some "ctrl+x c")
   | None -> check "compact row present" false);
  (match palette_item state "queue" "prompt.queue" with
   | Some item ->
       check "queue footer enter token"
         (item.footer = Some "ctrl+x enter")
   | None -> check "queue row present" false);
  (* rebind + unbind + leader change all show *)
  let state =
    with_keybinds (make_state ())
      {|{"keybinds":{"leader":"ctrl+y","session.rename":"ctrl+alt+r","session.compact":"none"}}|}
  in
  (match palette_item state "rename" "session.rename" with
   | Some item ->
       check "rename rebound footer" (item.footer = Some "ctrl+alt+r")
   | None -> check "rename row present rebound" false);
  (match palette_item state "compact" "session.compact" with
   | Some item -> check "compact unbound no footer" (item.footer = None)
   | None -> check "compact row present unbound" false);
  (match palette_item state "timeline" "session.timeline" with
   | Some item ->
       check "timeline leader expanded" (item.footer = Some "ctrl+y g")
   | None -> check "timeline row present" false);

  (* --- Help shortcut label: leader expanded, none dropped --- *)
  let state =
    with_keybinds (make_state ())
      {|{"keybinds":{"leader":"ctrl+y","command.palette.show":"<leader>p"}}|}
  in
  let state, _ = Tui_app.dispatch_command state "help.show" in
  check "help leader label" (contains (lines_text state) "Press ctrl+y p to");
  let state =
    with_keybinds (make_state ())
      {|{"keybinds":{"command.palette.show":"none"}}|}
  in
  let state, _ = Tui_app.dispatch_command state "help.show" in
  check "help unbound label undefined"
    (contains (lines_text state) "Press undefined to see");

  (* --- palette session label: projectName + Locale.truncate --- *)
  let session_id = "ses_" ^ String.make 26 'b' in
  let entry directory =
    Tui_dialog.make_session_entry ~id:session_id ~title:"Remote fix"
      ~directory ~project_id:"proj_1" ()
  in
  let footer_of ~projects directory =
    let palette =
      Tui_dialog.command_palette ~sessions:[] ~projects
        ~filter:session_id ~remote_session:(entry directory) ()
    in
    match Tui_dialog.visible_options palette with
    | first :: _ -> first.search_footer
    | [] -> None
  in
  check "unnamed project canonical basename"
    (footer_of
       ~projects:[ ("proj_1", None, Some "/work/repo") ]
       "/work/repo/sub"
     = Some "Session \u{00b7} repo \u{00b7} sub");
  check "canonical root unnamed"
    (footer_of ~projects:[ ("proj_1", Some "Root", Some "/") ] "/elsewhere"
     = Some "Session \u{00b7} elsewhere");
  (* par295 superseded the "." label: session_list.rs
     session_label with no project name is the directory
     basename alone *)
  check "missing project basename label"
    (footer_of ~projects:[] "/work/repo"
     = Some "Session \u{00b7} repo");
  check "named project at canonical"
    (footer_of
       ~projects:[ ("proj_1", Some "Repo", Some "/work/repo") ]
       "/work/repo"
     = Some "Session \u{00b7} Repo");
  (* 20 CJK chars: UTF-16 length 20 <= 30, kept whole *)
  let cjk = String.concat "" (List.init 20 (fun _ -> "\u{4e2d}")) in
  check "cjk label not width-truncated"
    (footer_of
       ~projects:[ ("proj_1", Some cjk, Some "/work/repo") ]
       "/work/repo"
     = Some ("Session \u{00b7} " ^ cjk));
  let long = String.make 40 'a' in
  check "long label truncated to 29+ellipsis"
    (footer_of
       ~projects:[ ("proj_1", Some long, Some "/work/repo") ]
       "/work/repo"
     = Some ("Session \u{00b7} " ^ String.make 29 'a' ^ "\u{2026}"));

  (* --- settings theme cycle: localeCompare base order --- *)
  let theme_setting =
    List.find
      (fun (s : Tui_dialogs.setting) ->
        Tui_dialogs.setting_id s = "theme.name")
      Tui_dialogs.settings
  in
  (* ICU base order puts punctuation before letters; lowercase
     ASCII would put "a-theme" before "-theme" is false either
     way, so use digit/letter: base "2theme" < "atheme" and
     case-insensitively "Btheme" between them, while ASCII sort
     puts "Btheme" first *)
  (match
     Tui_dialogs.setting_change
       ~theme_names:[ "atheme"; "Btheme"; "2theme" ]
       (Some (Tui_dialogs.SString "2theme")) theme_setting 1
   with
   | Some (Tui_dialogs.SString next) ->
       check "theme cycle locale order" (next = "atheme")
   | _ -> check "theme cycle locale order" false);

  (* --- theme.switch_mode pins + persists --- *)
  let state = make_state () in
  let state, action =
    Tui_app.dispatch_command state "theme.switch_mode"
  in
  check "switch_mode to light" (state.Tui_app.theme_mode = Tui_theme.Light);
  check "switch_mode persists pin"
    (action
     = Tui_app.Setting_changed
         ("theme.mode", Tui_dialogs.SString "light"));
  let _state, action =
    Tui_app.dispatch_command state "theme.switch_mode"
  in
  check "switch_mode back persists dark"
    (action
     = Tui_app.Setting_changed ("theme.mode", Tui_dialogs.SString "dark"));

  (* --- Themes mouse close restores initial + returns --- *)
  let state = make_state () in
  let state, _ = Tui_app.dispatch_command state "theme.switch" in
  check "themes open" (state.Tui_app.dialog <> None);
  (* preview another theme by moving down *)
  let state, _ =
    Tui_app.step_term_event state (`Key (`Arrow `Down, []))
  in
  check "preview moved off opencode"
    (state.Tui_app.theme_name <> "opencode");
  (* backdrop mouse-up closes and restores *)
  let state, _ =
    Tui_app.step_term_event state (`Mouse (`Press `Left, (1, 1), []))
  in
  let state, _ =
    Tui_app.step_term_event state (`Mouse (`Release, (1, 1), []))
  in
  check "mouse close restores initial"
    (state.Tui_app.theme_name = "opencode");
  check "mouse close closed dialog" (state.Tui_app.dialog = None);
  (* from Settings: mouse close returns to Settings *)
  let state = make_state () in
  let state, _ = Tui_app.dispatch_command state "opencode.settings" in
  let state, _ = Tui_app.step_term_event state (`Key (`ASCII 'M', [ `Ctrl ])) in
  check "settings enter opens themes"
    (match state.Tui_app.dialog with
     | Some (Tui_app.Themes, _) -> true
     | _ -> false);
  let state, _ =
    Tui_app.step_term_event state (`Key (`Arrow `Down, []))
  in
  let state, _ =
    Tui_app.step_term_event state (`Mouse (`Press `Left, (1, 1), []))
  in
  let state, _ =
    Tui_app.step_term_event state (`Mouse (`Release, (1, 1), []))
  in
  check "mouse close returns to settings"
    (match state.Tui_app.dialog with
     | Some (Tui_app.Settings, _) -> true
     | _ -> false);
  check "mouse close from settings restores"
    (state.Tui_app.theme_name = "opencode");

  (* --- Status panel follows live MCP list --- *)
  let state = make_state () in
  let state, _ = Tui_app.dispatch_command state "opencode.status" in
  check "status empty" (contains (lines_text state) "No MCP servers");
  let server : Tui_dialogs.mcp_server =
    {
      name = "fs";
      status = "connected";
      error = None;
      integration_id = None;
    }
  in
  let state = Tui_app.set_mcp_servers state [ server ] in
  let text = lines_text state in
  check "status live count" (contains text "1 MCP server");
  check "status live row" (contains text "fs Connected");
  let state =
    Tui_app.set_mcp_servers state
      [ { server with status = "failed"; error = Some "boom" } ]
  in
  check "status live failure" (contains (lines_text state) "fs boom");
  print_endline "par269 ok"
