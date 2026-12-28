(* par463: dialogs/palette/connect rescan vs opencode v2.6.6
   (read as text only: tui component/dialog-open.tsx matched
   resource + sessions(), cli-rs dialogs/open.rs matched;
   dialog-{agent,variant,status,skill,mcp,experiments,
   session-rename,worktree-name,model,model-free,integration}.tsx
   and cli-rs dialogs/{agent,variant,rename,pending_steer,
   queued,status,palette}.rs + ui/src/palette.rs rescanned
   without a further change; the TS/cli-rs trim and
   hidden-external divergences already settled in earlier par
   lines were not reopened).

   Gap fixed: DialogOpen's exact-id lookup never reached the
   pool. dialog-open.tsx appends the session.get match to the
   session pool (child/archived exempt), and dialogs/open.rs
   does the same with its matched session. ococ's pool was only
   the recent-50 root/unarchived snapshot and open_matched_id
   was never fed, so typing the exact id (or @session: mention)
   of a child, archived, or older session showed no row for it;
   only a match already in the pool was exempted. The matched
   session is now appended from the loaded session entries
   (deduped, first wins), and an empty parentID counts as a
   root row in the pool, as !session.parentID reads in the
   original and session_is_root already did for the session
   list.

   Left: a matched session outside the loaded entries snapshot
   (state.sessions, newest 500) still needs the remote
   session.get the command palette already runs; the open
   dialog has no such lookup plumbing yet. *)

open Ocaml_opencode_lib

let check name cond = if not cond then failwith ("par463: " ^ name)

let pool_session id updated : Tui_screens.open_session =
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

let entry ?parent_id ?(archived = false) ~id ~title ~updated_ms () =
  Tui_dialog.make_session_entry ~id ~title ~directory:"/home/u/other"
    ~project_id:"p-other" ?parent_id ~archived ~updated_ms ()

let projects : Tui_screens.open_project list =
  [
    {
      project_id = Some "p-other";
      canonical = "/home/u/other";
      name = Some "other";
      vcs_git = true;
    };
  ]

let child_id = "ses_child00000000000000001"
let archived_id = "ses_archived000000000000000001"

let entries =
  [
    entry ~id:child_id ~title:"Child session" ~updated_ms:500L
      ~parent_id:"ses_parent000000000000001" ();
    entry ~id:archived_id ~title:"Archived session" ~updated_ms:400L
      ~archived:true ();
  ]

let pool = [ pool_session "ses_recent0000000000000001" 900. ]

let ids sessions =
  List.map (fun (s : Tui_screens.open_session) -> s.session_id) sessions

let () =
  (* --- exact child id: appended to the pool, matched --- *)
  let sessions, matched =
    Tui_screens.open_pool_with_matched ~filter:child_id pool entries projects
  in
  check "child matched id" (matched = Some child_id);
  check "child appended after recents"
    (ids sessions = [ "ses_recent0000000000000001"; child_id ]);
  let child = List.nth sessions 1 in
  check "child keeps parent" (child.parent_id = Some "ses_parent000000000000001");
  check "child title/directory from entry"
    (child.title = "Child session" && child.directory = "/home/u/other");
  check "child project from projects"
    (child.project_name = Some "other"
    && child.project_canonical = Some "/home/u/other");
  check "child updated" (child.updated_ms = 500.);
  (* and it survives the child drop in the visible pool *)
  let visible =
    Tui_screens.open_visible_sessions ~filter:child_id ~matched_id:matched
      sessions
  in
  check "child visible under exact filter"
    (List.mem child_id (ids visible));
  (* the dialog row exists and searches by id *)
  let dialog =
    Tui_screens.open_dialog ~color_enabled:false ~now_ms:1_000_000.
      ~home:"/home/u" ~current_directory:"/home/u/proj"
      ~current_session_id:None ~filter:child_id ~matched_id:matched sessions
      projects
  in
  check "child dialog row"
    (List.exists
       (fun (item : Tui_dialog.item) ->
         item.value = "session:" ^ child_id && item.title = "Child session")
       dialog.Tui_dialog.options);

  (* --- exact archived id via @session: mention --- *)
  let mention = "@session:" ^ archived_id in
  let sessions, matched =
    Tui_screens.open_pool_with_matched ~filter:mention pool entries projects
  in
  check "archived matched id" (matched = Some archived_id);
  let visible =
    Tui_screens.open_visible_sessions ~filter:mention ~matched_id:matched
      sessions
  in
  check "archived visible under mention filter"
    (List.mem archived_id (ids visible));

  (* --- no lookup for a plain search, unknown id, or short id --- *)
  let sessions, matched =
    Tui_screens.open_pool_with_matched ~filter:"child" pool entries projects
  in
  check "plain search adds nothing" (sessions = pool && matched = None);
  let sessions, matched =
    Tui_screens.open_pool_with_matched
      ~filter:"ses_unknown000000000000001" pool entries projects
  in
  check "unknown id adds nothing" (sessions = pool && matched = None);
  let sessions, matched =
    Tui_screens.open_pool_with_matched ~filter:"ses_child" pool entries
      projects
  in
  check "short id is search" (sessions = pool && matched = None);

  (* --- already in the pool: exempt, not duplicated --- *)
  let pool_with_child =
    pool @ [ { (pool_session child_id 500.) with parent_id = Some "ses_p" } ]
  in
  let sessions, matched =
    Tui_screens.open_pool_with_matched ~filter:child_id pool_with_child
      entries projects
  in
  check "in-pool match not duplicated"
    (sessions = pool_with_child && matched = Some child_id);

  (* --- empty parentID is a root row, not a child --- *)
  let empty_parent =
    { (pool_session "ses_emptyparent0000000001" 800.) with parent_id = Some "" }
  in
  let visible =
    Tui_screens.open_visible_sessions ~filter:"x" ~matched_id:None
      [ empty_parent ]
  in
  check "empty parent visible" (ids visible = [ "ses_emptyparent0000000001" ]);
  let real_child =
    {
      (pool_session "ses_realchild000000000001" 800.) with
      parent_id = Some "ses_parent000000000000001";
    }
  in
  let visible =
    Tui_screens.open_visible_sessions ~filter:"x" ~matched_id:None
      [ real_child ]
  in
  check "real child still dropped" (visible = [])
