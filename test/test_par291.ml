(* par291: home/session-list/sidebar/footer/tabs rescan vs
   upstream v2.6.6 (packages/tui TS + cli-rs tui text only).

   Gaps fixed:
   - Session row footer reads project.canonical, not the current
     directory (dialog-session-list.tsx option / session_list.rs
     footer): a cross-project session at its own canonical root
     has no footer, a linked-worktree session carries the
     worktree basename even from inside it, and a session with
     no project row has none. project_info is plumbed from the
     cli env through data_of/sessions_of_store and the exact-id
     lookup hook.
   - Tab status reads the whole family (context/session-tabs.tsx
     status): a subagent's permission/form ask lights its root
     tab, and busy covers family drives and queued pending
     prompts, not just the root row.
   - Sidebar builtin sections paint in width-5: the scrollbox
     content box carries paddingRight 1 inside the sidebar
     padding 2/2 (routes/session/sidebar.tsx); only the footer
     keeps width-4. MCP rows still pad to the full width.
   - truncateFilePath UNC: the pair is \\ or //, never mixed,
     and the root separator normalizes to the pair's kind
     (ui/file-path.tsx).

   Checked with no gap: home footer segment order/gates and
   click geometry, logo forms, update notification text,
   session-list scope/pins/slots/date categories, sidebar
   context/limit/mcp/todo fold suffixes, tab model
   open/close/reopen/cycle/history/layout, tab indicator order,
   context-menu actions/geometry. *)

open Ocaml_opencode_lib

let check name cond = if not cond then failwith ("par291: " ^ name)

let contains hay needle =
  let lh = String.length hay and ln = String.length needle in
  let rec go i =
    i + ln <= lh && (String.sub hay i ln = needle || go (i + 1))
  in
  ln = 0 || go 0

let () =
  (* --- session row footer: canonical, not current directory --- *)
  let project_info = function
    | "proj_other" -> Some (None, "/other")
    | "proj_main" -> Some (None, "/repo")
    | _ -> None
  in
  let session ~project_id ~directory ?subpath () =
    Session.create_new ~projectID:project_id
      ~location:{ Session.directory; workspaceID = None }
      ?subpath ()
  in
  let footer_of ~current session =
    (Tui_wiring.session_entry_of ~directory:current ~project_info session)
      .Tui_dialog.footer
  in
  check "cross-project root session has no footer"
    (footer_of ~current:"/repo"
       (session ~project_id:"proj_other" ~directory:"/other/sub"
          ~subpath:"sub" ())
     = None);
  check "worktree session footer from inside the worktree"
    (footer_of ~current:"/repo-wt"
       (session ~project_id:"proj_main" ~directory:"/repo-wt" ())
     = Some "repo-wt");
  check "worktree subdir session footer climbs to worktree root"
    (footer_of ~current:"/repo"
       (session ~project_id:"proj_main" ~directory:"/repo-wt/pkg"
          ~subpath:"pkg" ())
     = Some "repo-wt");
  check "no project row, no footer"
    (footer_of ~current:"/repo"
       (session ~project_id:"proj_gone" ~directory:"/elsewhere" ())
     = None);
  check "canonical inside root gives .. footer"
    (footer_of ~current:"/repo"
       (session ~project_id:"proj_main" ~directory:"/" ())
     = Some "..");
  (* without a lookup the current-directory approximation stands *)
  let entry =
    Tui_wiring.session_entry_of ~directory:"/repo"
      (session ~project_id:"proj_other" ~directory:"/other" ())
  in
  check "no lookup keeps approximation" (entry.footer = Some "other");

  (* --- tab status: family attention/busy --- *)
  let empty = Session.create_new () in
  let tui = Tui.create ~directory:"/tmp/proj" ~color_enabled:false empty in
  let now = Message.now_ms () in
  let entry id ?parent_id () =
    Tui_dialog.make_session_entry ~id ~title:id ~directory:"/tmp/proj"
      ~project_id:"proj1" ?parent_id ~updated_ms:now ()
  in
  let state =
    Tui_app.create ~width:120 ~height:36 tui
    |> fun state ->
    Tui_app.set_sessions state
      [
        entry "ses_root" ();
        entry "ses_child" ~parent_id:"ses_root" ();
        entry "ses_other" ();
      ]
  in
  let state =
    {
      state with
      tabs =
        Tui_sidebar.create_tabs
          [
            Tui_sidebar.make_tab "ses_root";
            Tui_sidebar.make_tab "ses_other";
          ]
          "ses_other";
      queued =
        [
          {
            Tui_app.pending_session_id = "ses_child";
            pending_id = "pend1";
            pending_text = "later";
            pending_files = [];
            pending_mentions = [];
            pending_delivery = Tui_app.Queue;
            pending_admitted_at = now;
          };
        ];
      form_owner = Some "ses_child";
      form_prompt =
        Some (Form_present.create_view ~title:"Q" ~fields:[]);
    }
  in
  let tabs = (Tui_app.tabs_with_status state state.tabs).tabs in
  let tab_of id =
    List.find (fun (t : Tui_sidebar.tab) -> t.session_id = id) tabs
  in
  check "queued child prompt makes root tab busy"
    (tab_of "ses_root").busy;
  check "other tab not busy" (not (tab_of "ses_other").busy);
  check "child form ask lights root tab"
    ((tab_of "ses_root").attention
     = Some Tui_sidebar.Attention_question);
  check "other tab no attention" ((tab_of "ses_other").attention = None);

  (* --- sidebar sections paint in width-5, footer width-4 --- *)
  let long_name = String.make 40 'x' in
  let sidebar =
    Tui_sidebar.create_sidebar ~title:"T" ~tokens:1234
      ~mcp:
        [
          { Tui_sidebar.name = long_name; status = Tui_sidebar.Connected };
        ]
      ~todos:
        [
          {
            Tui_sidebar.content = String.make 40 'y';
            status = Tui_sidebar.Pending;
          };
        ]
      ~directory:("/" ^ String.make 37 'd')
      ~color_enabled:false ()
  in
  let lines =
    Tui_sidebar.render_sidebar ~color:false ~width:42 ~height:30 sidebar
  in
  check "sidebar rows pad to full width"
    (List.for_all (fun line -> Tui.text_width line = 42) lines);
  let joined = String.concat "\n" lines in
  (* MCP name: inner 37 - dot/space 2 - gap 1 - "Connected" 9 = 25 *)
  check "mcp name truncated to content inner"
    (contains joined (String.make 25 'x')
     && not (contains joined (String.make 26 'x')));
  (* todo text wraps at 37 - marker 4 = 33 *)
  check "todo wraps at content inner"
    (contains joined (String.make 33 'y')
     && not (contains joined (String.make 34 'y')));
  (* footer directory keeps the full width-4 = 38 *)
  check "footer directory keeps width-4"
    (contains joined ("/" ^ String.make 37 'd'));

  (* --- truncateFilePath UNC separator normalization --- *)
  check "UNC root separator follows the pair"
    (Tui_util.truncate_file_path "//host\\share\\a\\very\\long\\path\\file.txt"
       24
     = "//host/share/…/file.txt");
  check "UNC backslash pair normalizes host separator"
    (Tui_util.truncate_file_path "\\\\host/share/a/very/long/path/file.txt"
       24
     = "\\\\host\\share\\…\\file.txt");
  check "mixed pair is not UNC"
    (Tui_util.truncate_file_path "/\\host/share/a/very/long/path/file.txt" 24
     = "/…/v…/long/path/file.txt");
  print_endline "par291 ok"
