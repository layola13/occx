(* par257: TUI home/project/worktree picker 对版 (upstream v2.6.6
   component/dialog-open.tsx, dialog-workspaces.tsx,
   util/session-mention.ts, util/project.ts,
   util/session-title-fallback.ts).
   - Typing in DialogOpen widens recents (cap 8, open tabs
     excluded) to the whole session pool; the dialog rebuilds on
     filter change instead of searching only the capped rows.
   - The current session's attention tab never re-enters recents.
   - Session rows carry the status gutter (attention !/?,
     running spinner, open-tab ▪); empty project names fall back
     to the canonical basename in title and search text.
   - parseSessionID: raw ses_ ids need >20 chars/no whitespace,
     @session: mentions need exactly 26 alnum suffix chars.
   - Recent sessions come from session.list archived:false and
     title via withTimestampedFallback.
   - DialogWorkspaces actions/delete-confirm resolve through the
     dialog.move_session.* keybind registry. *)

open Ocaml_opencode_lib

let check name cond = if not cond then failwith ("par257: " ^ name)

let contains haystack needle =
  let h = String.length haystack and n = String.length needle in
  let rec go i =
    i + n <= h && (String.sub haystack i n = needle || go (i + 1))
  in
  n = 0 || go 0

let session id updated : Tui_screens.open_session =
  {
    session_id = id;
    title = "t-" ^ id;
    directory = "/home/u/proj";
    project_name = Some "proj";
    project_canonical = Some "/home/u/proj";
    updated_ms = updated;
    attention = false;
    running = false;
    in_tab = false;
    parent_id = None;
    archived = false;
  }

let () =
  (* --- parseSessionID --- *)
  check "raw id" (Tui_screens.open_parse_session_id "ses_1234567890abcdefg"
                  = Some "ses_1234567890abcdefg");
  check "short raw id is search"
    (Tui_screens.open_parse_session_id "ses_short" = None);
  check "raw id with space is search"
    (Tui_screens.open_parse_session_id "ses_1234567890 abcdef" = None);
  check "mention id"
    (Tui_screens.open_parse_session_id
       "@session:ses_1234567890abcdefghijklmnop"
     = Some "ses_1234567890abcdefghijklmnop");
  check "short mention is search"
    (Tui_screens.open_parse_session_id "@session:ses_123" = None);
  check "plain search" (Tui_screens.open_parse_session_id "zebra" = None);
  check "trimmed raw id"
    (Tui_screens.open_parse_session_id "  ses_1234567890abcdefg  "
     = Some "ses_1234567890abcdefg");

  (* --- recents: current attention tab excluded, others kept --- *)
  let current =
    { (session "cur" 300.) with attention = true; in_tab = true }
  in
  let other = { (session "oth" 200.) with attention = true; in_tab = true } in
  let plain = session "pln" 100. in
  let visible =
    Tui_screens.open_visible_sessions ~current_id:"cur" ~filter:""
      ~matched_id:None [ current; other; plain ]
    |> List.map (fun s -> s.Tui_screens.session_id)
  in
  check "current attention tab not in recents" (visible = [ "oth"; "pln" ]);
  (* typing widens to every session, current included *)
  let visible =
    Tui_screens.open_visible_sessions ~current_id:"cur" ~filter:"t"
      ~matched_id:None [ current; other; plain ]
    |> List.map (fun s -> s.Tui_screens.session_id)
  in
  check "filter widens pool" (List.length visible = 3);

  (* --- gutters + empty project name --- *)
  let dialog =
    Tui_screens.open_dialog ~color_enabled:false ~now_ms:1_000_000.
      ~home:"/home/u" ~current_directory:"/home/u/proj"
      ~current_session_id:None ~filter:"x" ~matched_id:None
      ~gutters:[ ("q", "?") ]
      [
        { (session "a" 400.) with attention = true };
        { (session "q" 300.) with attention = true };
        { (session "r" 200.) with running = true };
        { (session "t" 100.) with in_tab = true };
        session "n" 50.;
      ]
      [
        {
          project_id = Some "p1";
          canonical = "/home/u/emptyname";
          name = Some "";
          vcs_git = true;
        };
      ]
  in
  let gutter_of id =
    dialog.Tui_dialog.options
    |> List.find_opt (fun (item : Tui_dialog.item) ->
           item.value = "session:" ^ id)
    |> (function
         | Some (item : Tui_dialog.item) -> item.gutter
         | None -> None)
  in
  check "attention gutter" (gutter_of "a" = Some "!");
  check "question gutter override" (gutter_of "q" = Some "?");
  check "running gutter" (gutter_of "r" = Some "◐");
  check "tab gutter" (gutter_of "t" = Some "▪");
  check "plain no gutter" (gutter_of "n" = None);
  let project_item =
    dialog.Tui_dialog.options
    |> List.find_opt (fun (item : Tui_dialog.item) ->
           item.category = Some "Projects")
  in
  check "empty name title basename"
    (Option.map (fun (i : Tui_dialog.item) -> i.title) project_item
     = Some "emptyname");
  check "empty name search basename"
    (match project_item with
     | Some item -> contains item.search_text "emptyname"
     | None -> false);

  (* --- recent sessions feed: archived excluded, title fallback --- *)
  let store = Session_store.create_store () in
  let untitled =
    match Session_store.create store () with
    | Ok s -> s
    | Error _ -> failwith "create untitled"
  in
  let archived =
    match Session_store.create store ~title:"Archived one" () with
    | Ok s -> s
    | Error _ -> failwith "create archived"
  in
  archived.Session.time_archived <- Some 1L;
  let sessions = Tui_data.open_sessions_of_store ~directory:"/tmp" store in
  check "archived excluded from recents"
    (List.map (fun s -> s.Tui_screens.session_id) sessions = [ untitled.id ]);
  check "timestamped fallback title"
    (contains (List.hd sessions).title "New session - ");
  check "matched id needs parseable id"
    (Tui_data.open_matched_id_of_filter store "ses_x" = None);
  check "matched id exact"
    (Tui_data.open_matched_id_of_filter store untitled.id = Some untitled.id);

  (* --- DialogWorkspaces keybinds --- *)
  let roots : Worktree.directory_entry list =
    [
      { directory = "/repo"; strategy = None };
      { directory = "/repo-wt"; strategy = Some "git" };
    ]
  in
  let dialog =
    Tui_screens.workspaces_dialog ~color_enabled:false
      ~keybinds:
        [
          ("dialog.move_session.delete", [ "ctrl+x" ]);
          ("dialog.move_session.new", [ "ctrl+y" ]);
        ]
      ~roots ~current_directory:(Some "/repo") ~sessions:[] ~project_id:"p"
      ~home:"/home/u" ~to_delete:(Some "/repo-wt") ~removing:None ()
  in
  let rendered =
    Tui_dialog.render_lines ~width:120 ~height:30 dialog
    |> String.concat "\n"
  in
  check "delete confirm uses bound key"
    (contains rendered "Press ctrl+x again to confirm");
  check "footer uses bound keys"
    (contains rendered "ctrl+x" && contains rendered "ctrl+y");

  (* --- DialogOpen typing widens beyond the 8 recents --- *)
  let pool =
    List.init 11 (fun i ->
        {
          (session (Printf.sprintf "s%02d" i) (float_of_int (1000 - i))) with
          title = Printf.sprintf "recent-%02d" i;
        })
    @ [ { (session "old" 1.) with title = "zebra-oldest" } ]
  in
  let screens =
    {
      Tui_screens.default_data with
      home = "/home/u";
      open_sessions = pool;
      open_projects =
        [
          {
            project_id = Some "p1";
            canonical = "/home/u/proj";
            name = Some "proj";
            vcs_git = true;
          };
        ];
    }
  in
  let current = Session.create_new () in
  let tui =
    Tui.create ~agent:"build" ~model:"m" ~provider:"p"
      ~directory:"/home/u/proj" ~color_enabled:false current
  in
  let state = Tui_app.create ~width:100 ~height:40 ~screens tui in
  let state = Tui_app.open_dialog state Tui_app.Open in
  let rendered state =
    Tui_app.render_lines ~color:false ~width:100 ~height:40 state
    |> String.concat "\n"
  in
  check "recents capped before typing"
    (not (contains (rendered state) "zebra-oldest"));
  let state =
    List.fold_left
      (fun state c ->
        fst (Tui_app.step_term_event state (`Key (`ASCII c, []))))
      state [ 'z'; 'e'; 'b'; 'r'; 'a' ]
  in
  check "typing finds session beyond recents"
    (contains (rendered state) "zebra-oldest");
  print_endline "test_par257 ok"
