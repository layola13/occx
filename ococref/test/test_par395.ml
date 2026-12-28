(* par395: dialogs/palette/connect/model rescan vs opencode
   v2.6.6 (read as text only: tui component/dialog-open.tsx,
   command-palette.tsx, dialog-model.tsx, dialog-integration.tsx,
   ui/dialog-select.tsx; cli-rs dialogs/open.rs,
   dialogs/session_list.rs session_label/project_name/basename).

   Gaps fixed (DialogOpen):
   - session label name/basename comparison lowercases Unicode
     (session_label to_lowercase), not ASCII: "CAFÉ" over a "café"
     directory labels with the name alone.
   - basename drops every trailing separator (Node path.basename):
     "/a/b//" reads "b", not "".
   - project footers are truncateFilePath'd to the spare content
     width (large dialog capped at terminal - 2, minus title and
     the git arrow's two cells); search keeps the whole path.
   - worktree footers truncate to the width left by the widest
     title and pad back out to it; an empty stored project name
     falls back to the canonical basename for the row title and
     the header (projectName), "/" having no name. *)

open Ocaml_opencode_lib

let check name cond = if not cond then failwith ("par395: " ^ name)

let session ?project_name ?project_canonical ~directory () :
    Tui_screens.open_session =
  {
    session_id = "ses_1";
    title = "t";
    directory;
    project_name;
    project_canonical;
    updated_ms = 0.;
    attention = false;
    running = false;
    in_tab = false;
    parent_id = None;
    archived = false;
  }

let () =
  (* Unicode lowercase label comparison *)
  check "accented name equals basename"
    (Tui_screens.open_session_label
       (session ~project_name:"CAFÉ" ~project_canonical:"/x/proj"
          ~directory:"/x/café" ())
     = "CAFÉ");
  check "different basename still joins"
    (Tui_screens.open_session_label
       (session ~project_name:"CAFÉ" ~project_canonical:"/x/proj"
          ~directory:"/x/other" ())
     = "CAFÉ · other");
  check "final sigma equals basename"
    (Tui_screens.open_session_label
       (session ~project_name:"ΟΔΟΣ" ~project_canonical:"/x/proj"
          ~directory:"/x/οδος" ())
     = "ΟΔΟΣ");
  (* basename trailing separators *)
  check "double trailing slash basename"
    (Tui_screens.open_session_label (session ~directory:"/a/b//" ()) = "b");
  check "root basename empty"
    (Tui_screens.open_session_label (session ~directory:"/" ()) = "")

let project ?name ?(vcs_git = false) canonical : Tui_screens.open_project =
  { project_id = Some "p1"; canonical; name; vcs_git }

let open_projects ~terminal_width projects =
  (Tui_screens.open_dialog ~terminal_width ~now_ms:0. ~home:"/home/u"
     ~current_directory:"/elsewhere" ~current_session_id:None ~filter:""
     ~matched_id:None [] projects)
    .Tui_dialog.options

let () =
  (* terminal 50: content = min(88, 48) - 12 = 36; title "proj"
     and the git arrow leave a 30-cell path budget *)
  let items =
    open_projects ~terminal_width:50
      [
        project ~name:"proj" ~vcs_git:true
          "/home/u/alpha/beta/gamma/delta/epsilon/proj";
      ]
  in
  (match items with
   | [ item ] ->
       check "git project footer truncated to budget"
         (item.Tui_dialog.footer
          = Some "…/be…/gamma/delta/epsilon/proj →");
       check "search keeps whole footer"
         (item.Tui_dialog.search_text
          = "~/alpha/beta/gamma/delta/epsilon/proj proj")
   | _ -> check "one project row" false);
  (* without git the budget is 32 and the path keeps more *)
  let items =
    open_projects ~terminal_width:50
      [ project ~name:"proj" "/home/u/alpha/beta/gamma/delta/epsilon/proj" ]
  in
  (match items with
   | [ item ] ->
       check "plain project footer truncated to budget"
         (item.Tui_dialog.footer = Some "…/beta/gamma/delta/epsilon/proj")
   | _ -> check "one project row" false);
  (* a wide terminal leaves the footer whole *)
  let items =
    open_projects ~terminal_width:200
      [
        project ~name:"proj" ~vcs_git:true
          "/home/u/alpha/beta/gamma/delta/epsilon/proj";
      ]
  in
  (match items with
   | [ item ] ->
       check "wide terminal footer whole"
         (item.Tui_dialog.footer
          = Some "~/alpha/beta/gamma/delta/epsilon/proj →")
   | _ -> check "one project row" false);
  (* empty stored name falls back to the canonical basename,
     trailing separators included *)
  let items =
    open_projects ~terminal_width:200 [ project ~name:"" "/a/proj//" ]
  in
  match items with
  | [ item ] -> check "empty name title" (item.Tui_dialog.title = "proj")
  | _ -> check "one project row" false

let () =
  (* terminal 50: content 36, widest title "proj-feature-long"
     (17) leaves a 19-cell footer budget, padded back out *)
  let dialog =
    Tui_screens.open_worktrees_dialog ~terminal_width:50 ~home:"/home/u"
      ~project_name:(Some "") ~canonical:"/home/u/proj"
      ~current_directory:"/home/u/proj"
      [
        "/home/u/proj-feature-long";
        "/home/u/alpha/beta/gamma/delta";
      ]
  in
  check "empty name header" (dialog.Tui_dialog.title = "proj / Worktrees");
  match dialog.Tui_dialog.options with
  | [ canonical; feature; delta ] ->
      check "canonical title from basename"
        (canonical.Tui_dialog.title = "proj");
      check "canonical footer padded"
        (canonical.Tui_dialog.footer = Some "~/proj             ");
      check "feature footer exact"
        (feature.Tui_dialog.footer = Some "~/proj-feature-long");
      check "long footer truncated and padded"
        (delta.Tui_dialog.footer = Some "…/beta/gamma/delta ")
  | _ -> check "three worktree rows" false

let () =
  (* a "/" canonical has no project name: header reads Project,
     the canonical row title is the empty basename *)
  let dialog =
    Tui_screens.open_worktrees_dialog ~terminal_width:80 ~home:"/home/u"
      ~project_name:(Some "stored") ~canonical:"/"
      ~current_directory:"/" []
  in
  check "root header" (dialog.Tui_dialog.title = "Project / Worktrees");
  match dialog.Tui_dialog.options with
  | [ item ] -> check "root row title empty" (item.Tui_dialog.title = "")
  | _ -> check "one worktree row" false

let () = print_endline "par395 ok"
