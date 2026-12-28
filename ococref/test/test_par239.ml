(* par239 session list/timeline/fork/rename/delete dialogs and
   slash commands vs opencode 2.6.6:
   - dialog-session-list.tsx scope is the picker directory exactly
     (project + exact subpath), pins preserveSelection by value,
     footer only for a root outside the project tree with
     Locale.truncate, gutter reads the whole family
   - routes/session rename: bare /rename regenerates the title,
     only palette/ctrl+r opens the rename dialog; the dialog's
     mouse submit targets the renamed row
   - app.tsx /clear closes the current tab, /new keeps it *)
open Ocaml_opencode_lib

let check name cond =
  if not cond then failwith ("test_par239: " ^ name)

let contains haystack needle =
  let h = String.length haystack and n = String.length needle in
  let rec go i =
    i + n <= h && (String.sub haystack i n = needle || go (i + 1))
  in
  n = 0 || go 0

let now = Message.now_ms ()

let entry ?(directory = "/tmp/proj") ?(project_id = "proj1") ?parent_id
    ?gutter ?(updated = now) id title =
  Tui_dialog.make_session_entry ~id ~title ~directory ~project_id
    ?parent_id ?gutter ~created_ms:(Int64.sub updated 1000L)
    ~updated_ms:updated ()

let values options =
  List.map (fun (item : Tui_dialog.item) -> item.value) options

let selected_value state =
  match state.Tui_app.dialog with
  | Some (_, dialog) -> (
      match Tui_dialog.selected_option dialog with
      | Some item -> item.value
      | None -> "")
  | None -> ""

let () =
  (* scope: same project, sibling directory is out of scope;
     a legacy row with no directory still matches by project *)
  let sessions =
    [
      entry "ses_here" "Here";
      entry ~directory:"/tmp/proj-other" "ses_sibling" "Sibling";
      entry ~directory:"" "ses_legacy" "Legacy";
      entry ~directory:"/tmp/elsewhere" ~project_id:"proj2" "ses_far"
        "Far";
    ]
  in
  let options =
    Tui_dialog.session_options ~now_ms:now ~directory:"/tmp/proj"
      ~project_id:"proj1" ~filter:"" sessions
  in
  check "sibling directory out of scope"
    (List.sort String.compare (values options)
     = [ "ses_here"; "ses_legacy" ]);
  let options =
    Tui_dialog.session_options ~now_ms:now ~all_projects:true
      ~directory:"/tmp/proj" ~project_id:"proj1" ~filter:"" sessions
  in
  check "all projects includes sibling"
    (List.mem "ses_sibling" (values options));

  (* footer: root inside the current tree carries none; an outside
     root shows its basename, Locale.truncate 25 with ellipsis *)
  let footer_of session =
    (Tui_wiring.session_entry_of ~directory:"/tmp/proj" session)
      .Tui_dialog.footer
  in
  let sibling =
    Session.create_new
      ~location:
        { Session.directory = "/tmp/proj/packages/app"; workspaceID = None }
      ~subpath:"packages/app" ()
  in
  check "same-project subdir has no footer" (footer_of sibling = None);
  let root_session =
    Session.create_new
      ~location:{ Session.directory = "/tmp/proj"; workspaceID = None }
      ()
  in
  check "project root has no footer" (footer_of root_session = None);
  let outside =
    Session.create_new
      ~location:
        {
          Session.directory = "/elsewhere/a-very-long-project-name-here";
          workspaceID = None;
        }
      ()
  in
  check "outside footer truncated with ellipsis"
    (footer_of outside = Some "a-very-long-project-name\u{2026}");

  (* pin toggle keeps the cursor on the toggled session
     (dialog-session-list-actions.test.tsx) *)
  let pinned_sessions =
    List.mapi
      (fun index name ->
        entry
          ~updated:(Int64.sub now (Int64.of_int (index * 1000)))
          ("ses_" ^ name) ("session-" ^ name))
      [ "E"; "D"; "C"; "B"; "A" ]
  in
  let current = Session.create_new ~title:"Current" () in
  Session.add_user current "hi";
  let tui =
    Tui.create ~agent:"build" ~directory:"/tmp/proj" current
  in
  let screens =
    { Tui_screens.default_data with workspace_project_id = "proj1" }
  in
  let state =
    Tui_app.create ~width:120 ~height:40 ~sessions:pinned_sessions
      ~session_tabs_enabled:false ~screens tui
  in
  let state, _ = Tui_app.dispatch_command state "session.list" in
  let down state =
    fst (Tui_app.step_term_event state (`Key (`Arrow `Down, [])))
  in
  let state = down (down (down state)) in
  check "cursor on B before pin" (selected_value state = "ses_B");
  let state, action =
    Tui_app.step_term_event state (`Key (`ASCII 'f', [ `Ctrl ]))
  in
  check "pin action" (action = Tui_app.Session_pin_toggle "ses_B");
  check "cursor follows pinned row" (selected_value state = "ses_B");
  let text =
    Tui_app.render_lines ~color:false ~width:120 ~height:40 state
    |> String.concat "\n"
  in
  check "pinned category shown" (contains text "Pinned");
  let state, _ =
    Tui_app.step_term_event state (`Key (`ASCII 'f', [ `Ctrl ]))
  in
  check "cursor follows unpinned row" (selected_value state = "ses_B");
  let text =
    Tui_app.render_lines ~color:false ~width:120 ~height:40 state
    |> String.concat "\n"
  in
  check "pinned category gone" (not (contains text "Pinned"));

  (* gutter reads the family: a running/permission child marks
     the root row *)
  let family =
    [
      entry "ses_root" "Root";
      entry ~parent_id:"ses_root" ~gutter:"\u{25d0}" "ses_kid" "Kid";
      entry "ses_perm" "Perm root";
      entry ~parent_id:"ses_perm" ~gutter:"!" "ses_kid2" "Kid2";
    ]
  in
  let state =
    Tui_app.create ~width:120 ~height:40 ~sessions:family ~screens tui
  in
  let gutters = Tui_app.sessions_with_gutters state in
  let gutter id =
    (List.find
       (fun (e : Tui_dialog.session_entry) -> e.id = id)
       gutters)
      .gutter
  in
  check "family running gutter" (gutter "ses_root" = Some "\u{25d0}");
  check "family permission gutter" (gutter "ses_perm" = Some "!");

  (* bare /rename regenerates; /rename <title> renames;
     palette/ctrl+r form still opens the dialog *)
  let state =
    Tui_app.create ~width:120 ~height:40 ~sessions ~screens tui
  in
  let _, action = Tui_app.submit_prompt state "/rename" in
  check "bare /rename regenerates"
    (action = Tui_app.Rename_submit (Session.id current, ""));
  let _, action = Tui_app.submit_prompt state "/rename   " in
  check "blank /rename regenerates"
    (action = Tui_app.Rename_submit (Session.id current, ""));
  let _, action = Tui_app.submit_prompt state "/rename New name" in
  check "/rename with title"
    (action = Tui_app.Rename_submit (Session.id current, "New name"));
  let state, _ = Tui_app.dispatch_command state "session.rename" in
  let text =
    Tui_app.render_lines ~color:false ~width:120 ~height:40 state
    |> String.concat "\n"
  in
  check "palette rename opens dialog" (contains text "Rename session");

  (* rename dialog mouse submit targets the session-list row *)
  let state =
    Tui_app.create ~width:120 ~height:40 ~sessions ~screens tui
  in
  let state, _ = Tui_app.dispatch_command state "session.list" in
  let state = down state in
  check "rename row is ses_here" (selected_value state = "ses_here");
  let state, _ =
    Tui_app.step_term_event state (`Key (`ASCII 'r', [ `Ctrl ]))
  in
  let state, _ =
    Tui_app.step_term_event state (`Key (`ASCII 'X', []))
  in
  let lay = Tui_pixel.prompt_layout ~width:120 ~height:40 () in
  let button =
    (lay.Tui_pixel.prompt_button_x + 1, lay.prompt_button_y)
  in
  let state, _ =
    Tui_app.step_term_event state (`Mouse (`Press `Left, button, []))
  in
  let _, action =
    Tui_app.step_term_event state (`Mouse (`Release, button, []))
  in
  check "mouse rename targets row"
    (action = Tui_app.Rename_submit ("ses_here", "HereX"));

  (* /clear closes the current tab; /new keeps it *)
  let tab_ids state =
    List.map
      (fun (tab : Tui_sidebar.tab) -> tab.session_id)
      state.Tui_app.tabs.Tui_sidebar.tabs
  in
  let state =
    Tui_app.create ~width:120 ~height:40 ~sessions ~screens tui
  in
  check "current tab present"
    (List.mem (Session.id current) (tab_ids state));
  let cleared, _ = Tui_app.dispatch_command state "session.clear" in
  check "/clear closes current tab"
    (not (List.mem (Session.id current) (tab_ids cleared)));
  let fresh, _ = Tui_app.dispatch_command state "session.new" in
  check "/new keeps current tab"
    (List.mem (Session.id current) (tab_ids fresh));

  (* deleting the current session navigates home with a toast,
     list dialog stays open *)
  let with_current =
    entry (Session.id current) "Current"
    :: List.map
         (fun (e : Tui_dialog.session_entry) ->
           { e with updated_ms = Int64.sub now 5000L })
         sessions
  in
  let state =
    Tui_app.create ~width:120 ~height:40 ~sessions:with_current ~screens
      tui
  in
  let state, _ = Tui_app.dispatch_command state "session.list" in
  let state, _ =
    Tui_app.step_term_event state (`Key (`ASCII 'd', [ `Ctrl ]))
  in
  let state, action =
    Tui_app.step_term_event state (`Key (`ASCII 'd', [ `Ctrl ]))
  in
  check "delete current action"
    (action = Tui_app.Session_delete (Session.id current));
  check "delete current goes home"
    (Session.id (Tui_app.tui state).Tui.session <> Session.id current);
  let text =
    Tui_app.render_lines ~color:false ~width:120 ~height:40 state
    |> String.concat "\n"
  in
  (* toast z-order sits under the dialog (2600 < 3000), so it
     surfaces once the list closes *)
  check "delete current toast"
    (state.Tui_app.toast = Some "Session \"Current\" was deleted");
  check "list dialog stays open" (contains text "Search sessions");

  print_endline "test_par239 ok"
