(* par266: TUI home / session list / project selection deep scan
   vs opencode v2.6.6 (routes/home.tsx,
   feature-plugins/home/footer.tsx, component/dialog-open.tsx,
   component/dialog-session-list.tsx,
   component/dialog-workspaces.tsx, ui/dialog-select.tsx,
   ui/dialog.tsx):
   - home footer MCP / failed-plugins segments dispatch
     mcp.list / plugins.list onMouseUp (hidden <44 wide or
     <14 tall, /mcps from 64, /plugins from 80)
   - DialogOpen empty/no-match views are its own ("No recent
     sessions or projects", "No matches · search all sessions
     with <shortcut>"), focusCurrent=false, current project /
     worktree rows carry a ● gutter, clearing the search keeps
     the selected row by value
   - session list: only onMove disarms delete (ctrl+a scope and
     pin toggle keep the arm, mouse hover/down disarm, a fresh
     open starts disarmed); footerHints are not clickable while
     footer actions fire under rebound keys
   - DialogWorkspaces actions resolve through the
     dialog.move_session.* keybinds and onMove disarms delete *)

open Ocaml_opencode_lib

let check name cond = if not cond then failwith ("par266: " ^ name)

let contains haystack needle =
  let h = String.length haystack and n = String.length needle in
  let rec go i = i + n <= h && (String.sub haystack i n = needle || go (i + 1)) in
  n = 0 || go 0

let render ?(width = 120) ?(height = 40) state =
  Tui_app.render_lines ~color:false ~width ~height state
  |> String.concat "\n"

let step state event = fst (Tui_app.step_term_event state event)
let key c = `Key (`ASCII c, [])
let ctrl c = `Key (`ASCII c, [ `Ctrl ])
let down = `Key (`Arrow `Down, [])
let backspace = `Key (`Backspace, [])
let escape = `Key (`Escape, [])

let type_text state text =
  String.fold_left (fun state c -> step state (key c)) state text

let click state x y =
  let state = step state (`Mouse (`Press `Left, (x, y), [])) in
  step state (`Mouse (`Release, (x, y), []))

(* cell x of [needle] on its rendered row, and the row *)
let find_cell ?(width = 120) ?(height = 40) state needle =
  let lines = Tui_app.render_lines ~color:false ~width ~height state in
  let rec go y = function
    | [] -> failwith ("par266: not rendered: " ^ needle)
    | line :: rest ->
        let rec find i =
          if i + String.length needle > String.length line then None
          else if String.sub line i (String.length needle) = needle then
            Some i
          else find (i + 1)
        in
        (match find 0 with
         | Some byte ->
             (Tui.text_width (String.sub line 0 byte), y)
         | None -> go (y + 1) rest)
  in
  go 0 lines

let now = Message.now_ms ()

let entry id title updated =
  Tui_dialog.make_session_entry ~id ~title ~directory:"/tmp/proj"
    ~project_id:"proj1" ~created_ms:(Int64.sub updated 1000L)
    ~updated_ms:updated ()

let sessions =
  [
    entry "ses_a" "Alpha" now;
    entry "ses_b" "Beta" (Int64.sub now 1000L);
    entry "ses_c" "Gamma" (Int64.sub now 2000L);
  ]

let current_session =
  Session.create_new ~title:"Current"
    ~location:{ Session.directory = "/tmp/proj"; workspaceID = None }
    ()

let () = Session.add_user current_session "hi"

let tui = Tui.create ~agent:"build" ~directory:"/tmp/proj" current_session

let screens =
  {
    Tui_screens.default_data with
    workspace_project_id = "proj1";
    workspace_current_directory = Some "/tmp/proj";
    home = "/tmp";
  }

let make_state ?(width = 120) ?(height = 40) ?(tabs = false)
    ?(pinned = []) ?(screens = screens) ?(mcp_servers = [])
    ?(plugin_failed = 0) ?(tui = tui) () =
  Tui_app.create ~width ~height ~sessions ~session_pinned:pinned
    ~session_tabs_enabled:tabs ~screens ~mcp_servers ~plugin_failed tui

let dialog_of state =
  match state.Tui_app.dialog with
  | Some (_, dialog) -> dialog
  | None -> failwith "par266: no dialog"

let selected_value state =
  Option.map
    (fun (item : Tui_dialog.item) -> item.value)
    (Tui_dialog.selected_option (dialog_of state))

let () =
  (* --- DialogOpen empty / no-match / gutter / focus --- *)
  let empty_dialog =
    Tui_screens.open_dialog ~color_enabled:false
      ~session_list_shortcut:"ctrl+x l" ~now_ms:1_000_000. ~home:"/tmp"
      ~current_directory:"/tmp/proj" ~current_session_id:None ~filter:""
      ~matched_id:None [] []
  in
  check "open empty view"
    (empty_dialog.Tui_dialog.empty_view
     = Some "No recent sessions or projects");
  check "open no-match view"
    (empty_dialog.Tui_dialog.no_match_view
     = Some "No matches · search all sessions with ctrl+x l");
  check "open focusCurrent false"
    (not empty_dialog.Tui_dialog.focus_current);
  let no_shortcut =
    Tui_screens.open_dialog ~color_enabled:false ~now_ms:1_000_000.
      ~home:"/tmp" ~current_directory:"/tmp/proj"
      ~current_session_id:None ~filter:"" ~matched_id:None [] []
  in
  check "open no-match without shortcut"
    (no_shortcut.Tui_dialog.no_match_view = Some "No matches");
  let project_dialog =
    Tui_screens.open_dialog ~color_enabled:false ~now_ms:1_000_000.
      ~home:"/tmp" ~current_directory:"/tmp/proj/sub"
      ~current_project_canonical:"/tmp/proj"
      ~current_session_id:(Some "ses_a") ~filter:"" ~matched_id:None []
      [
        {
          Tui_screens.project_id = Some "proj1";
          canonical = "/tmp/proj";
          name = Some "proj";
          vcs_git = true;
        };
        {
          Tui_screens.project_id = Some "proj2";
          canonical = "/tmp/other";
          name = Some "other";
          vcs_git = false;
        };
      ]
  in
  let gutter_of title =
    project_dialog.Tui_dialog.options
    |> List.find_opt (fun (item : Tui_dialog.item) -> item.title = title)
    |> Option.fold ~none:None
         ~some:(fun (item : Tui_dialog.item) -> item.gutter)
  in
  check "current project gutter" (gutter_of "proj" = Some "●");
  check "other project no gutter" (gutter_of "other" = None);
  check "open current is session target"
    (project_dialog.Tui_dialog.current = Some "session:ses_a");
  let worktrees =
    Tui_screens.open_worktrees_dialog ~color_enabled:false ~home:"/tmp"
      ~project_name:(Some "proj") ~canonical:"/tmp/proj"
      ~current_directory:"/tmp/proj-wt"
      [ "/tmp/proj"; "/tmp/proj-wt" ]
  in
  check "current worktree gutter"
    (worktrees.Tui_dialog.options
     |> List.exists (fun (item : Tui_dialog.item) ->
            item.gutter = Some "●"
            && contains item.value "/tmp/proj-wt"));

  (* --- DialogOpen: clearing search keeps the row by value --- *)
  let open_session id title updated : Tui_screens.open_session =
    {
      session_id = id;
      title;
      directory = "/tmp/proj";
      project_name = Some "proj";
      project_canonical = Some "/tmp/proj";
      updated_ms = updated;
      attention = false;
      running = false;
      in_tab = false;
      parent_id = None;
      archived = false;
    }
  in
  let open_screens =
    {
      screens with
      open_sessions =
        [
          open_session "ses_a" "Alpha" 300.;
          open_session "ses_b" "Beta" 200.;
          open_session "ses_c" "Gamma" 100.;
        ];
      open_projects =
        [
          {
            Tui_screens.project_id = Some "proj1";
            canonical = "/tmp/proj";
            name = Some "proj";
            vcs_git = true;
          };
        ];
    }
  in
  let state = make_state ~screens:open_screens () in
  let state, _ = Tui_app.dispatch_command state "open.menu" in
  check "open first row selected" (selected_value state = Some "session:ses_a");
  let state = type_text state "Beta" in
  check "open search selects match"
    (selected_value state = Some "session:ses_b");
  let state =
    List.fold_left (fun s _ -> step s backspace) state [ 1; 2; 3; 4 ]
  in
  check "open clear keeps row by value"
    (selected_value state = Some "session:ses_b");
  (* no-match text renders with the resolved session.list shortcut *)
  let state = type_text state "zzzzqq" in
  check "open no-match rendered"
    (contains (render state)
       "No matches · search all sessions with ctrl+x l");

  (* --- session list delete arm lifecycle --- *)
  let state = make_state () in
  let state, _ = Tui_app.dispatch_command state "session.list" in
  let armed = selected_value state in
  let state = step state (ctrl 'd') in
  check "delete armed" (state.Tui_app.session_to_delete = armed);
  check "arm title rendered" (contains (render state) "again to confirm");
  let state = step state (ctrl 'a') in
  check "ctrl+a toggles scope" state.Tui_app.session_all_projects;
  check "ctrl+a keeps arm" (state.Tui_app.session_to_delete = armed);
  let state = step state (ctrl 'f') in
  check "pin keeps arm" (state.Tui_app.session_to_delete = armed);
  (* mouse hover to another row disarms (onMove) *)
  let x, y = find_cell state "Gamma" in
  let state = step state (`Mouse (`Drag, (x + 1, y), [])) in
  check "hover disarms" (state.Tui_app.session_to_delete = None);
  check "hover moved selection" (selected_value state = Some "ses_c");
  (* keyboard move disarms too, esc + reopen starts disarmed *)
  let state = step state (ctrl 'd') in
  check "re-armed" (state.Tui_app.session_to_delete = Some "ses_c");
  let state = step state down in
  check "keyboard move disarms" (state.Tui_app.session_to_delete = None);
  let state = step state (ctrl 'd') in
  let state = step state escape in
  let state, _ = Tui_app.dispatch_command state "session.list" in
  check "fresh open disarmed" (state.Tui_app.session_to_delete = None);
  check "fresh open no arm title"
    (not (contains (render state) "again to confirm"));

  (* --- footer hint click is a no-op; rebound action click fires --- *)
  let x, y = find_cell state "current directory" in
  let state = click state (x + 1) y in
  check "scope hint click no-op" state.Tui_app.session_all_projects;
  let rebound_screens =
    {
      screens with
      keybinds =
        List.map
          (fun (name, keys) ->
            if name = "session.delete" then (name, [ "alt+d" ])
            else (name, keys))
          screens.keybinds;
    }
  in
  let state = make_state ~screens:rebound_screens () in
  let state, _ = Tui_app.dispatch_command state "session.list" in
  check "rebound delete label" (contains (render state) "delete alt+d");
  let x, y = find_cell state "delete alt+d" in
  let state = click state (x + 1) y in
  check "rebound footer delete click arms"
    (state.Tui_app.session_to_delete <> None);
  (* the rebound key itself works, the old default does not *)
  let state = make_state ~screens:rebound_screens () in
  let state, _ = Tui_app.dispatch_command state "session.list" in
  let state = step state (ctrl 'd') in
  check "old delete key inert" (state.Tui_app.session_to_delete = None);
  let state = step state (`Key (`ASCII 'd', [ `Meta ])) in
  check "rebound delete key arms"
    (state.Tui_app.session_to_delete <> None);

  (* --- DialogWorkspaces: registry keys + onMove disarm --- *)
  let workspace_screens =
    {
      rebound_screens with
      keybinds =
        List.map
          (fun (name, keys) ->
            if name = "dialog.move_session.delete" then (name, [ "alt+d" ])
            else (name, keys))
          rebound_screens.keybinds;
      workspace_roots =
        [
          { Worktree.directory = "/tmp/proj"; strategy = None };
          { Worktree.directory = "/tmp/proj-wt"; strategy = Some "git" };
          { Worktree.directory = "/tmp/proj-wt2"; strategy = Some "git" };
        ];
      workspace_sessions = [];
    }
  in
  let state = make_state ~screens:workspace_screens () in
  let state, _ = Tui_app.dispatch_command state "session.move" in
  let state = step state down in
  let state = step state (ctrl 'd') in
  check "workspaces old delete key inert"
    (state.Tui_app.workspace_to_delete = None);
  let state = step state (`Key (`ASCII 'd', [ `Meta ])) in
  check "workspaces rebound delete arms"
    (state.Tui_app.workspace_to_delete = Some "/tmp/proj-wt");
  let state = step state down in
  check "workspaces move disarms"
    (state.Tui_app.workspace_to_delete = None);

  (* --- home footer click + narrow hiding --- *)
  let home_session =
    Session.create_new
      ~location:{ Session.directory = "/tmp/proj"; workspaceID = None }
      ()
  in
  let home_tui =
    Tui.create ~agent:"build" ~directory:"/tmp/proj" home_session
  in
  let mcp : Tui_dialogs.mcp_server =
    {
      name = "srv";
      status = "connected";
      error = None;
      integration_id = None;
    }
  in
  let home_state ?(width = 100) ?(height = 40) () =
    make_state ~width ~height ~tui:home_tui ~mcp_servers:[ mcp ]
      ~plugin_failed:1 ()
  in
  let state = home_state () in
  check "home footer rendered"
    (contains (render ~width:100 state) "1 MCP /mcps");
  check "home footer plugins rendered"
    (contains (render ~width:100 state) "1 plugin failed /plugins");
  let x, y = find_cell ~width:100 state "1 MCP" in
  let state = click state (x + 1) y in
  check "home footer MCP click opens mcps"
    (contains (render ~width:100 state) "srv");
  let state = home_state () in
  let x, y = find_cell ~width:100 state "1 plugin failed" in
  let state = click state (x + 1) y in
  check "home footer plugins click opens plugins"
    (state.Tui_app.dialog <> None || state.Tui_app.panel <> None);
  (* narrow: footer hidden under width 44 / height 14 *)
  let state = home_state ~width:40 () in
  check "home footer hidden narrow"
    (not (contains (render ~width:40 state) "1 MCP"));
  let state = home_state ~height:13 () in
  check "home footer hidden short"
    (not (contains (render ~width:100 ~height:13 state) "1 MCP"));
  (* width 50: footer shows, /mcps and /plugins labels shed *)
  let state = home_state ~width:50 () in
  let text = render ~width:50 state in
  check "home footer narrow labels shed"
    (contains text "1 MCP" && not (contains text "/mcps")
     && not (contains text "/plugins"));
  let x, y = find_cell ~width:50 state "1 MCP" in
  let state = click state (x + 1) y in
  check "home footer narrow MCP click"
    (contains (render ~width:50 state) "srv");
  print_endline "par266 ok"
