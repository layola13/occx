(* par331: dialogs/palette/select/connect/model/settings/MCP/
   status rescan vs opencode v2.6.6 (ui/dialog-export-options.tsx,
   ui/dialog-export-result.tsx,
   component/dialog-workspace-file-changes.tsx; read as text only).

   Gaps fixed:
   - DialogExportOptionsList is a DialogSelect: only the selected
     row's choice carries the ‹ › markers (the port marked every
     row and never showed the selection), Options is a category
     with its blank row, and the generic select navigation
     (dialog.select.prev/next/page_up/page_down/home/end with
     wrap, page keys to the opposite end) plus mouse move/down/up
     on rows and footer copy/save triggers apply. The port had
     hardcoded up/down only and no mouse at all.
   - legacy export radio/checkbox rows click (set active and
     select/toggle); only the Copy/Export buttons did.
   - export result footer clicks: legacy Close closes, and the
     new-designs copied ✓ action re-copies.
   - workspace file changes new-designs footer cancel/confirm
     actions click choose(no/yes); only legacy no/yes did. *)

open Ocaml_opencode_lib

let check name cond = if not cond then failwith ("par331: " ^ name)

let contains haystack needle =
  let h = String.length haystack and n = String.length needle in
  let rec go i =
    i + n <= h && (String.sub haystack i n = needle || go (i + 1))
  in
  n = 0 || go 0

let make_state ?(new_designs = true) () =
  let session = Session.create_new ~title:"Fix the parser" () in
  let tui =
    Tui.create ~model:"test-model" ~provider:"test"
      ~directory:"/tmp/proj" ~color_enabled:false session
  in
  let screens =
    {
      Tui_screens.default_data with
      experiments_config = [ ("new-designs", new_designs) ];
    }
  in
  Tui_app.create ~width:100 ~height:30 ~screens tui

let step state event = Tui_app.step_term_event state event
let panel_kind state = Option.map fst state.Tui_app.panel

let image_text state =
  Tui_notty.render_to_string ~width:(Tui_app.width state)
    ~height:(Tui_app.height state)
    (Tui_app.image_of_state state)

let find_label state label =
  let lines = String.split_on_char '\n' (image_text state) in
  let rec search y = function
    | [] -> failwith ("par331: label not found: " ^ label)
    | line :: rest ->
        let n = String.length line and m = String.length label in
        let rec go i =
          if i + m > n then None
          else if String.sub line i m = label then
            Some (Tui.text_width (String.sub line 0 i), y)
          else go (i + 1)
        in
        (match go 0 with Some hit -> hit | None -> search (y + 1) rest)
  in
  search 0 lines

let click state label =
  let x, y = find_label state label in
  let state, _ = step state (`Mouse (`Press `Left, (x + 1, y), [])) in
  step state (`Mouse (`Release, (x + 1, y), []))

(* --- export dialog construction --- *)
let () =
  let options =
    {
      Tui_screens.export_format = Tui_screens.Export_markdown;
      export_location = Tui_screens.Export_project;
      export_thinking = true;
      export_tools = true;
      export_sanitize = false;
      export_active = "markdown";
    }
  in
  let dialog : Tui_dialog.state =
    Tui_screens.export_dialog ~selected_row:"location" options
  in
  let values =
    List.map (fun (item : Tui_dialog.item) -> item.Tui_dialog.value) dialog.Tui_dialog.options
  in
  check "export rows" (values = [ "format"; "location"; "thinking"; "tools" ]);
  check "export selected index" (dialog.Tui_dialog.selected = 1);
  check "export no filter" (not dialog.Tui_dialog.render_filter);
  check "export footer actions"
    (dialog.Tui_dialog.footer_actions
     = [ ("copy", "c"); ("save to file", "enter") ]);
  let footers =
    List.map
      (fun (item : Tui_dialog.item) -> Option.value item.Tui_dialog.footer ~default:"")
      dialog.Tui_dialog.options
  in
  check "export choice markers only on selected"
    (footers
     = [ "  markdown  "; "‹ project ›"; "  include  "; "  include  " ]);
  let categories =
    List.map (fun (item : Tui_dialog.item) -> item.Tui_dialog.category) dialog.Tui_dialog.options
  in
  check "export options category"
    (categories = [ None; None; Some "Options"; Some "Options" ]);
  let json : Tui_dialog.state =
    Tui_screens.export_dialog ~selected_row:"sanitize"
      { options with export_format = Tui_screens.Export_json }
  in
  check "export json rows"
    (List.map (fun (item : Tui_dialog.item) -> item.Tui_dialog.value) json.Tui_dialog.options
     = [ "format"; "location"; "sanitize" ])

(* --- export render + keyboard navigation --- *)
let () =
  let state = Tui_app.open_export (make_state ()) in
  let text = image_text state in
  check "render selected choice" (contains text "‹ markdown ›");
  check "render unselected choice unmarked"
    (not (contains text "‹ project ›"));
  check "render options category" (contains text "Options");
  check "render footer" (contains text "copy c" && contains text "save to file enter");
  let state, _ = step state (`Key (`Arrow `Down, [])) in
  check "down row" (state.Tui_app.export_row = "location");
  let text = image_text state in
  check "render selection follows"
    (contains text "‹ project ›" && not (contains text "‹ markdown ›"));
  (* page keys wrap to the opposite end, not modulo *)
  let state, _ = step state (`Key (`Page `Down, [])) in
  check "page down to first" (state.Tui_app.export_row = "format");
  let state, _ = step state (`Key (`Page `Up, [])) in
  check "page up to last" (state.Tui_app.export_row = "tools");
  let state, _ = step state (`Key (`Home, [])) in
  check "home first" (state.Tui_app.export_row = "format");
  let state, _ = step state (`Key (`End, [])) in
  check "end last" (state.Tui_app.export_row = "tools");
  (* ctrl+n/ctrl+p are the default dialog.select bindings *)
  let state, _ = step state (`Key (`ASCII 'N', [ `Ctrl ])) in
  check "ctrl+n wraps" (state.Tui_app.export_row = "format");
  let state, _ = step state (`Key (`ASCII 'P', [ `Ctrl ])) in
  check "ctrl+p wraps" (state.Tui_app.export_row = "tools")

(* --- export mouse: row up changes, drag only selects, footer --- *)
let () =
  let state = Tui_app.open_export (make_state ()) in
  let state, _ = click state "Location" in
  check "click row selects" (state.Tui_app.export_row = "location");
  check "click row changes value"
    (state.Tui_app.export_options.export_location
     = Tui_screens.Export_temp);
  let x, y = find_label state "Thinking" in
  let state, _ = step state (`Mouse (`Drag, (x + 1, y), [])) in
  check "drag selects row" (state.Tui_app.export_row = "thinking");
  check "drag does not change value"
    state.Tui_app.export_options.export_thinking;
  let state, action = click state "save to file" in
  check "footer save"
    (match action with
     | Tui_app.Export_confirm (_, "export") -> true
     | _ -> false);
  check "footer save closes" (panel_kind state = None);
  let state = Tui_app.open_export (make_state ()) in
  let _, action = click state "copy c" in
  check "footer copy"
    (match action with
     | Tui_app.Export_confirm (_, "copy") -> true
     | _ -> false)

(* --- legacy export row clicks --- *)
let () =
  let state = Tui_app.open_export (make_state ~new_designs:false ()) in
  let state, _ = click state "JSON" in
  check "legacy radio click format"
    (state.Tui_app.export_options.export_format
     = Tui_screens.Export_json);
  check "legacy radio click active"
    (state.Tui_app.export_options.export_active = "json");
  let state, _ = click state "Sanitize sensitive data" in
  check "legacy checkbox click toggles"
    state.Tui_app.export_options.export_sanitize;
  check "legacy checkbox click active"
    (state.Tui_app.export_options.export_active = "sanitize")

(* --- export result footer clicks --- *)
let () =
  let state =
    Tui_app.open_export_result (make_state ~new_designs:false ())
      "/tmp/session-x.md"
  in
  let state, action = click state "Close" in
  check "legacy close click" (action = Tui_app.Export_result_close);
  check "legacy close closes" (panel_kind state = None);
  let state =
    Tui_app.open_export_result (make_state ()) "/tmp/session-x.md"
  in
  let state, action = step state (`Key (`ASCII 'c', [])) in
  check "new c copies"
    (action = Tui_app.Export_result_copy "/tmp/session-x.md");
  check "copied label" (contains (image_text state) "copied");
  let _, action = click state "copied" in
  check "copied click re-copies"
    (action = Tui_app.Export_result_copy "/tmp/session-x.md")

(* --- workspace changes new-designs footer clicks --- *)
let () =
  let files =
    [
      {
        Tui_screens.change_file = "lib/a.ml";
        change_status = "modified";
        change_additions = 3;
        change_deletions = 1;
      };
    ]
  in
  let state = Tui_app.open_workspace_changes (make_state ()) files in
  let _, action = click state "cancel esc" in
  check "workspace cancel click"
    (action = Tui_app.Workspace_changes_choice "no");
  let state = Tui_app.open_workspace_changes (make_state ()) files in
  let _, action = click state "confirm enter" in
  check "workspace confirm click"
    (action = Tui_app.Workspace_changes_choice "yes");
  let state =
    Tui_app.open_workspace_changes ~confirm:("delete", "d")
      (make_state ()) files
  in
  let _, action = click state "delete d" in
  check "workspace custom confirm click"
    (action = Tui_app.Workspace_changes_choice "yes")

let () = print_endline "test_par331 ok"
