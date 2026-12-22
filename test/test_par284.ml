(* par284: home / session-list / sidebar / footer / tabs rescan
   vs upstream v2.6.6 (packages/tui TS + cli-rs tui text only).

   Gaps fixed:
   - Terminal-size gates read the terminal, not the content
     column beside the tab rail / under the tab strip:
     home logo form (routes/home.rs paint_logo app.size),
     home footer visibility + /mcps /plugins / version labels
     (feature-plugins/home/footer.tsx dimensions,
     plugins/home_footer.rs info.size), prompt footer room
     budget + home/shell 44 and footer-cost 60 gates
     (feature-plugins/prompt/footer.tsx dimensions,
     plugins/prompt_footer.rs info.size), sidebar
     getting-started card (plugins/sidebar_footer.rs
     info.size.1 >= 22). The home prompt's hint gate keys on a
     session id, which home has none of. Home cursor
     geometry follows the same rendered logo form, page
     padding and footer row count.
   - Session list search is JS/Rust Unicode: trim (U+3000,
     U+FEFF) and toLowerCase (CAFÉ ~ café) in matches() /
     local_sessions; parseSessionID trims JS whitespace,
     rejects JS whitespace inside, and counts UTF-16 units.
     An exact-id child/archived row that is pinned still leads
     under Pinned (sessionMap / session_list.rs options), and
     its gutter reads the family of its root (tabs::status).
   - Session row footer: Locale.truncate counts UTF-16 units
     (a byte cut split CJK basenames) and the subpath climb
     counts every segment, empty and "." included
     (path.resolve(directory, ...subpath.split("/").map(".."))).

   Checked with no gap: sidebar MCP/Todo fold suffixes
   (sidebar_mcp.rs / sidebar_todo.rs), tab model
   open/close/reopen/cycle/history/layout (tabs/model.rs),
   tab indicator order (tabs/strip.rs indicator), home footer
   segment order and click commands. *)

open Ocaml_opencode_lib

let check name cond = if not cond then failwith ("par284: " ^ name)

let contains hay needle =
  let lh = String.length hay and ln = String.length needle in
  let rec go i =
    i + ln <= lh && (String.sub hay i ln = needle || go (i + 1))
  in
  ln = 0 || go 0

let () =
  (* --- prompt footer: terminal width gates, row width paints --- *)
  let empty = Session.create_new () in
  let tui =
    Tui.create ~directory:"/tmp/proj" ~color_enabled:false empty
  in
  let line =
    Tui.footer_line ~color:false ~home:true ~terminal_width:43 ~width:50
      tui
  in
  check "home hints hidden under terminal 44"
    (not (contains line "agents") && not (contains line "commands"));
  let line =
    Tui.footer_line ~color:false ~home:true ~terminal_width:44 ~width:50
      tui
  in
  check "home hints shown from terminal 44"
    (contains line "shift+tab agents" && contains line "ctrl+p commands");
  (* session budget from the terminal: at row 50 the agents hint
     fits beside commands when the terminal is wide *)
  let line =
    Tui.footer_line ~color:false ~terminal_width:120 ~width:50 tui
  in
  check "session agents fit by terminal budget"
    (contains line "agents" && contains line "commands");
  let line =
    Tui.footer_line ~color:false ~terminal_width:50 ~width:120 tui
  in
  check "session agents shed by terminal budget"
    (not (contains line "agents") && contains line "ctrl+p commands");
  (* shell label by terminal width *)
  let shell_tui = { tui with Tui.mode = Tui.Shell } in
  let line =
    Tui.footer_line ~color:false ~terminal_width:43 ~width:80 shell_tui
  in
  check "shell short label under terminal 44"
    (contains line "esc shell" && not (contains line "exit shell"));
  let line =
    Tui.footer_line ~color:false ~terminal_width:44 ~width:30 shell_tui
  in
  check "shell long label from terminal 44"
    (contains line "exit shell mode");

  (* --- home logo form by terminal size --- *)
  let logo =
    Tui.logo_block ~color:false ~terminal_width:80 ~terminal_height:24
      ~width:30 ~height:24 tui
  in
  check "logo full form in a narrow column" (List.length logo = 4);
  let logo =
    Tui.logo_block ~color:false ~terminal_width:30 ~terminal_height:24
      ~width:80 ~height:24 tui
  in
  check "logo stacked form on a narrow terminal"
    (List.length logo = 7);
  let logo =
    Tui.logo_block ~color:false ~terminal_width:80 ~terminal_height:11
      ~width:80 ~height:24 tui
  in
  check "logo hidden under terminal height 12" (logo = []);

  (* --- home footer labels by terminal size beside the rail --- *)
  let mcp : Tui_dialogs.mcp_server =
    {
      name = "srv";
      status = "connected";
      error = None;
      integration_id = None;
    }
  in
  let home_state ~width ~height =
    Tui_app.create ~width ~height ~session_tabs_enabled:true
      ~mcp_servers:[ mcp ] ~plugin_failed:1 tui
  in
  (* rail 42 + content 78: /plugins is a terminal-80 label *)
  let state = home_state ~width:120 ~height:40 in
  let text =
    Tui_app.render_lines ~color:false ~width:120 ~height:40 state
    |> String.concat "\n"
  in
  check "home footer /plugins by terminal width"
    (contains text "1 plugin failed /plugins");
  check "home footer /mcps by terminal width"
    (contains text "1 MCP /mcps");
  (* tab strip takes a row: terminal height 14 still shows it *)
  let state = home_state ~width:100 ~height:14 in
  let text =
    Tui_app.render_lines ~color:false ~width:100 ~height:14 state
    |> String.concat "\n"
  in
  check "home footer shown at terminal height 14 under strip"
    (contains text "1 MCP");

  (* --- sidebar getting-started by terminal height --- *)
  let sidebar =
    Tui_sidebar.create_sidebar ~color_enabled:false ~onboarding:true
      ~directory:"/tmp/proj" ()
  in
  let lines =
    Tui_sidebar.render_sidebar ~color:false ~terminal_height:22
      ~width:42 ~height:20 sidebar
    |> String.concat "\n"
  in
  check "getting started at terminal height 22"
    (contains lines "Getting started");
  let lines =
    Tui_sidebar.render_sidebar ~color:false ~terminal_height:21
      ~width:42 ~height:30 sidebar
    |> String.concat "\n"
  in
  check "getting started hidden under terminal height 22"
    (not (contains lines "Getting started"));

  (* --- session list: Unicode trim/lowercase search --- *)
  let now = Message.now_ms () in
  let entry id title =
    Tui_dialog.make_session_entry ~id ~title ~directory:"/tmp/proj"
      ~project_id:"proj1" ~updated_ms:now ()
  in
  let options filter sessions =
    Tui_dialog.session_options ~all_projects:true ~tabs_enabled:true
      ~directory:"/tmp/proj" ~project_id:"proj1" ~filter sessions
  in
  let sessions = [ entry "ses_cafe" "CAFÉ Fix"; entry "ses_other" "Other" ] in
  let found = options "\u{3000}café\u{feff}" sessions in
  check "unicode lowercase + JS trim search"
    (List.map (fun (item : Tui_dialog.item) -> item.value) found
     = [ "ses_cafe" ]);

  (* --- parseSessionID: JS trim/whitespace, UTF-16 length --- *)
  let raw = "ses_" ^ String.make 26 'a' in
  check "parse id JS-trimmed"
    (Tui_dialog.parse_session_id ("\u{3000}" ^ raw ^ "\u{00a0}")
     = Some raw);
  check "parse id rejects ideographic space inside"
    (Tui_dialog.parse_session_id ("ses_" ^ String.make 20 'a' ^ "\u{3000}b")
     = None);
  check "parse id UTF-16 length, not bytes"
    (Tui_dialog.parse_session_id
       ("ses_" ^ "\u{4e2d}\u{4e2d}\u{4e2d}\u{4e2d}\u{4e2d}\u{4e2d}")
     = None);

  (* --- exact-id pinned child/archived leads under Pinned --- *)
  let child =
    Tui_dialog.make_session_entry ~id:raw ~title:"Child work"
      ~directory:"/tmp/other" ~project_id:"proj2"
      ~parent_id:"ses_parent" ~archived:true ~updated_ms:now ()
  in
  let found =
    Tui_dialog.session_options ~all_projects:false ~tabs_enabled:false
      ~pinned:[ raw ] ~directory:"/tmp/proj" ~project_id:"proj1"
      ~filter:("\u{3000}@session:" ^ raw) [ child ]
  in
  check "exact pinned child under Pinned"
    (match found with
     | [ item ] ->
         item.value = raw && item.category = Some "Pinned"
     | _ -> false);
  (* unpinned, the same exact row keeps its date category *)
  let found =
    Tui_dialog.session_options ~all_projects:false ~tabs_enabled:false
      ~directory:"/tmp/proj" ~project_id:"proj1"
      ~filter:("@session:" ^ raw) [ child ]
  in
  check "exact unpinned child keeps date category"
    (match found with
     | [ item ] -> item.category = Some "Today"
     | _ -> false);

  (* --- exact child gutter reads its root family --- *)
  let parent =
    Tui_dialog.make_session_entry ~id:"ses_parent" ~title:"Parent"
      ~directory:"/tmp/proj" ~project_id:"proj1" ~updated_ms:now ()
  in
  let child =
    Tui_dialog.make_session_entry ~id:"ses_child" ~title:"Child"
      ~directory:"/tmp/proj" ~project_id:"proj1"
      ~parent_id:"ses_parent" ~gutter:"!" ~updated_ms:now ()
  in
  let state =
    Tui_app.create ~width:120 ~height:36 tui
    |> fun state -> Tui_app.set_sessions state [ parent; child ]
  in
  let gutter_of id =
    match
      List.find_opt
        (fun (entry : Tui_dialog.session_entry) -> entry.id = id)
        (Tui_app.sessions_with_gutters state)
    with
    | Some entry -> entry.gutter
    | None -> None
  in
  check "child row gutter from family" (gutter_of "ses_child" = Some "!");
  check "parent row gutter from family"
    (gutter_of "ses_parent" = Some "!");

  (* --- session row footer: UTF-16 truncate, subpath climb --- *)
  let cjk = String.concat "" (List.init 13 (fun _ -> "\u{4e2d}")) in
  let session =
    Session.create_new
      ~location:
        { Session.directory = "/tmp/elsewhere/" ^ cjk; workspaceID = None }
      ()
  in
  let entry = Tui_wiring.session_entry_of ~directory:"/tmp/proj" session in
  check "footer CJK basename untruncated at 13 units"
    (entry.Tui_dialog.footer = Some cjk);
  let session =
    Session.create_new
      ~location:{ Session.directory = "/a/b/c/d"; workspaceID = None }
      ~subpath:"x//y" ()
  in
  let entry = Tui_wiring.session_entry_of ~directory:"/tmp/proj" session in
  check "footer subpath climbs every segment"
    (entry.Tui_dialog.footer = Some "a");
  (* --- home cursor geometry follows the rendered logo/prompt --- *)
  let state =
    Tui_app.create ~width:40 ~height:30 ~session_tabs_enabled:false tui
  in
  let lines =
    Tui_app.render_lines ~color:false ~width:40 ~height:30 state
  in
  let placeholder_row =
    let rec go i = function
      | [] -> failwith "par284: placeholder not rendered"
      | line :: rest ->
          if contains line "Ask anything" then i else go (i + 1) rest
    in
    go 0 lines
  in
  (match Tui_app.cursor_of_state state with
   | Some (x, y) ->
       if y <> placeholder_row then
         failwith
           (Printf.sprintf
              "par284: home cursor (%d,%d) placeholder row %d" x y
              placeholder_row)
   | None -> check "home cursor present" false);
  print_endline "par284 ok"
