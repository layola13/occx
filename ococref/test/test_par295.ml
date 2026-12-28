(* par295: dialogs/palette/settings/theme/MCP/status/question/
   permission rescan vs opencode v2.6.6 (dialogs/{palette,
   settings,theme_list,mcp,status}.rs, ui/{dialog,select,palette,
   permission}.rs, routes/session/{permission,tools/question}.rs).

   Gaps fixed:
   - palette session row label follows session_list.rs
     session_label/project_name: basename("/") and basename("")
     are "", an empty project name labels with the directory
     basename alone (no " · base" / "." / "/").
   - ui/select.rs focusTarget + preserveSelection: clearing the
     Settings filter reselects the opening setting (no current
     marker under new designs); clearing the MCP filter keeps
     the selected server by value instead of jumping to row 0.
   - dialogs/mcp.rs footer_color only: the Connected footer is
     success-colored, never bold.
   - dialogs/settings.rs display: range formats and JS number
     text (a non-number stored value shows NaN / NaN% / NaN ms,
     leader timeout uses number_to_string, volume rounds halves
     up via floor(x*100+0.5)).
   - /mcps <name> (dialogs/mcp.rs show_server with details): a
     named failed server opens its error detail, any other name
     focuses that row in the list. *)

open Ocaml_opencode_lib

let check name cond = if not cond then failwith ("par295: " ^ name)

let contains haystack needle =
  let h = String.length haystack and n = String.length needle in
  let rec go i = i + n <= h && (String.sub haystack i n = needle || go (i + 1)) in
  n = 0 || go 0

let server name status ?error () : Tui_dialogs.mcp_server =
  { name; status; error; integration_id = None }

let selected_value dialog =
  Option.map
    (fun (item : Tui_dialog.item) -> item.value)
    (Tui_dialog.selected_option dialog)

let () =
  (* --- palette session label (dialogs/palette.rs session_option) --- *)
  let id = "ses_12345678901234567890" in
  let footer_of ?(projects = []) ~directory ?(archived = false) () =
    let session =
      Tui_dialog.make_session_entry ~directory ~project_id:"prj_1" ~archived
        ~id ~title:"Fix it" ()
    in
    let dialog =
      Tui_dialog.command_palette ~sessions:[ session ] ~projects ~filter:id ()
    in
    match Tui_dialog.visible_options dialog with
    | item :: _ -> item.Tui_dialog.search_footer
    | [] -> None
  in
  check "root directory, no project: bare Session"
    (footer_of ~directory:"/" () = Some "Session");
  check "empty directory, no project: bare Session"
    (footer_of ~directory:"" () = Some "Session");
  check "trailing slash basename"
    (footer_of ~directory:"/tmp/proj/" () = Some "Session · proj");
  check "canonical root has no project name"
    (footer_of ~directory:"/work" ~projects:[ ("prj_1", Some "Root", Some "/") ] ()
     = Some "Session · work");
  check "project name falls back to canonical basename"
    (footer_of ~directory:"/a/proj"
       ~projects:[ ("prj_1", None, Some "/a/proj") ] ()
     = Some "Session · proj");
  check "named project + subdir"
    (footer_of ~directory:"/a/proj/sub"
       ~projects:[ ("prj_1", Some "Proj", Some "/a/proj") ] ()
     = Some "Session · Proj · sub");
  check "archived kind"
    (footer_of ~directory:"/tmp/proj" ~archived:true ()
     = Some "Archived session · proj");

  (* --- MCP dialog: footer color, preserveSelection --- *)
  let dialog =
    Tui_dialogs.mcp_dialog
      [ server "conn" "connected" (); server "fail" "failed" ~error:"x" () ]
  in
  let conn =
    List.find (fun (i : Tui_dialog.item) -> i.value = "conn") dialog.options
  in
  check "connected footer success, not bold"
    (conn.footer_success && not conn.footer_bold);
  check "mcp preserve_selection" dialog.preserve_selection;
  let dialog = Tui_dialog.with_filter dialog "fail" in
  check "mcp filter selects fail" (selected_value dialog = Some "fail");
  let dialog = Tui_dialog.with_filter dialog "" in
  check "mcp filter clear keeps fail by value"
    (selected_value dialog = Some "fail");

  (* --- Settings: focusTarget reselect on filter clear --- *)
  let dialog =
    Tui_dialogs.config_dialog ~current:"session.thinking"
      ~stored:(fun _ -> None) ()
  in
  let thinking_index =
    let rec go i = function
      | [] -> -1
      | s :: rest ->
          if Tui_dialogs.setting_id s = "session.thinking" then i
          else go (i + 1) rest
    in
    go 0 Tui_dialogs.settings
  in
  check "settings focus_target is the opening setting"
    (dialog.focus_target = Some (string_of_int thinking_index));
  check "settings no current marker under new designs"
    (dialog.current = None);
  check "settings opens on the opening setting"
    (selected_value dialog = Some (string_of_int thinking_index));
  let dialog = Tui_dialog.with_filter dialog "scroll" in
  let dialog = Tui_dialog.with_filter dialog "" in
  check "settings filter clear reselects opening setting"
    (selected_value dialog = Some (string_of_int thinking_index));

  (* --- Settings numeric display (dialogs/settings.rs display) --- *)
  let by_id id =
    List.find (fun s -> Tui_dialogs.setting_id s = id) Tui_dialogs.settings
  in
  let display id stored =
    Tui_dialogs.setting_display (Some stored) (by_id id)
  in
  check "scroll speed two decimals"
    (display "scroll.speed" (Tui_dialogs.SNumber 2.5) = "2.50");
  check "scroll speed non-number is NaN"
    (display "scroll.speed" (Tui_dialogs.SString "fast") = "NaN");
  check "leader timeout JS number"
    (display "leader.timeout" (Tui_dialogs.SNumber 2250.) = "2250 ms");
  check "leader timeout small JS number, not %g"
    (display "leader.timeout" (Tui_dialogs.SNumber 0.00001)
     = "0.00001 ms");
  check "leader timeout non-number is NaN ms"
    (display "leader.timeout" (Tui_dialogs.SBool true) = "NaN ms");
  check "volume percent"
    (display "attention.volume" (Tui_dialogs.SNumber 0.4) = "40%");
  check "volume rounds halves up"
    (display "attention.volume" (Tui_dialogs.SNumber 0.405) = "41%");
  check "volume non-number is NaN%"
    (display "attention.volume" (Tui_dialogs.SString "loud") = "NaN%");

  (* --- status detail (dialogs/status.rs describe) --- *)
  check "status pending"
    (Tui_dialogs.status_detail (server "a" "pending" ()) = "pending");
  check "status unknown by name"
    (Tui_dialogs.status_detail (server "a" "starting" ()) = "starting");
  check "status needs_auth"
    (Tui_dialogs.status_detail
       (server "a" "needs_auth" ~error:"login" ())
     = "Needs authentication: login");

  (* --- /mcps <name> (dialogs/mcp.rs show_server details) --- *)
  let make_state () =
    let session = Session.create_new ~title:"Fix it" () in
    Session.add_user session "hi";
    let tui =
      Tui.create ~agent:"build" ~model:"big-pickle" ~provider:"opencode"
        ~directory:"/tmp/proj" ~color_enabled:false session
    in
    Tui_app.create ~width:100 ~height:30
      ~mcp_servers:
        [
          server "conn" "connected" ();
          server "fail" "failed" ~error:"boom" ();
        ]
      tui
  in
  let text state =
    Tui_app.render_lines ~color:false ~width:100 ~height:30 state
    |> String.concat "\n"
  in
  let state, _ = Tui_app.submit_prompt (make_state ()) "/mcps fail" in
  check "/mcps failed opens error detail"
    (contains (text state) "MCP server: fail" && contains (text state) "boom");
  let state, _ = Tui_app.submit_prompt (make_state ()) "/mcps conn" in
  check "/mcps connected opens the list"
    (contains (text state) "Search MCP servers"
    && contains (text state) "Connected");
  let state, _ = Tui_app.submit_prompt (make_state ()) "/mcps" in
  check "/mcps bare opens the list"
    (contains (text state) "Search MCP servers");

  print_endline "par295 ok"
