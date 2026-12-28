(* par231: TUI dialogs/pickers/slash 对版 (upstream 2.6.6).
   - ui/dialog-select.tsx sectionNavigation + dialog-open.tsx:
     alt+up/down jump to the first row of the previous/next
     category section, wrapping (Open dialog only).
   - command-palette rows: routes/session session.timeline,
     messages.copy (last assistant) vs session.copy (transcript),
     session.child.first; component/session-frame.tsx
     sidebar/terminal palette commands with dynamic titles and
     enabled gating; prompt/index.tsx prompt.images.view gated on
     attachments, title follows rich-media. Groups: app.tsx
     docs.open/app.exit/app.console are System; queued prompts
     group is Prompt.
   - config/keybind.ts defaults at v2.6.6 (unchanged):
     command.palette.show ctrl+p,ctrl+shift+p,super+k;
     session.message.user.next/previous super+alt+]/[. *)

open Ocaml_opencode_lib

let check name cond =
  if not cond then failwith ("par231: " ^ name)

let palette ?home ?sidebar_open ?terminal_open ?terminal_available
    ?has_image_attachments ?rich_media () =
  Tui_dialog.command_palette ?home ?sidebar_open ?terminal_open
    ?terminal_available ?has_image_attachments ?rich_media ()
  |> Tui_dialog.visible_options

let find options value =
  List.find_opt (fun (item : Tui_dialog.item) -> item.value = value) options

let title_of options value =
  Option.map (fun (item : Tui_dialog.item) -> item.title) (find options value)

let category_of options value =
  Option.bind (find options value) (fun item -> item.category)

let () =
  (* --- section navigation --- *)
  let item value category =
    Tui_dialog.make_item ~value ~title:value ~category ()
  in
  let dialog =
    Tui_dialog.create ~kind:Tui_dialog.Commands ~title:"Open"
      ~title_placeholder:"Search" ~section_navigation:true
      [ item "s1" "Sessions"; item "s2" "Sessions"; item "p1" "Projects";
        item "p2" "Projects" ]
  in
  let step dialog key =
    fst (Tui_dialog.step_bound [] (Some key) dialog Tui_dialog.Other)
  in
  check "alt+down to Projects" ((step dialog "alt+down").selected = 2);
  check "alt+down wraps to Sessions"
    ((step { dialog with selected = 3 } "alt+down").selected = 0);
  check "alt+up wraps to Projects"
    ((step dialog "alt+up").selected = 2);
  check "alt+up from Projects to Sessions"
    ((step { dialog with selected = 3 } "alt+up").selected = 0);
  let plain =
    Tui_dialog.create ~kind:Tui_dialog.Commands ~title:"X"
      ~title_placeholder:"Search"
      [ item "s1" "Sessions"; item "p1" "Projects" ]
  in
  check "no section nav without flag" ((step plain "alt+down").selected = 0);
  (* Open dialog constructors enable it *)
  let open_dialog =
    Tui_screens.open_dialog ~now_ms:0. ~home:"/home/u"
      ~current_directory:"/home/u" ~current_session_id:None ~filter:""
      ~matched_id:None [] []
  in
  check "open dialog section nav" open_dialog.section_navigation;
  let worktrees_dialog =
    Tui_screens.open_worktrees_dialog ~home:"/home/u"
      ~project_name:(Some "proj") ~canonical:"/home/u/proj"
      ~current_directory:"/home/u/proj" []
  in
  check "worktrees view section nav" worktrees_dialog.section_navigation;
  (* flattened (flat && filtering) is a single unnamed section:
     alt+up/down land on the first row *)
  let flat_dialog =
    {
      (Tui_dialog.create ~kind:Tui_dialog.Commands ~title:"X"
         ~title_placeholder:"Search" ~flat:true ~section_navigation:true
         [ item "s1" "Sessions"; item "p1" "Projects" ])
      with
      filter = "p";
      selected = 1
    }
  in
  check "flat filter alt+down first row"
    ((step flat_dialog "alt+down").selected = 0);
  (* missing selection counts as section -1 (findIndex arithmetic):
     alt+down -> first section, alt+up -> second of three *)
  let three =
    Tui_dialog.create ~kind:Tui_dialog.Commands ~title:"X"
      ~title_placeholder:"Search" ~section_navigation:true
      [ item "a" "A"; item "b" "B"; item "c" "C" ]
  in
  check "no selection alt+down first"
    ((step { three with selected = 99 } "alt+down").selected = 0);
  check "no selection alt+up second of three"
    ((step { three with selected = 99 } "alt+up").selected = 1);

  (* --- palette rows --- *)
  let session = palette () in
  check "timeline row"
    (title_of session "session.timeline" = Some "Jump to message");
  check "messages.copy row"
    (title_of session "messages.copy" = Some "Copy last assistant message");
  check "session.copy is transcript"
    (title_of session "session.copy" = Some "Copy session transcript");
  check "child.first row"
    (title_of session "session.child.first" = Some "Toggle subagent picker");
  check "queued prompts group Prompt"
    (category_of session "session.queued_prompts" = Some "Prompt");
  check "docs group System" (category_of session "docs.open" = Some "System");
  check "exit group System" (category_of session "app.exit" = Some "System");
  check "console group System"
    (category_of session "app.console" = Some "System");
  check "sidebar show title"
    (title_of session "session.sidebar.toggle" = Some "Show sidebar");
  check "terminal show title"
    (title_of session "terminal.toggle" = Some "Show terminal pane");
  check "terminal select row"
    (title_of session "terminal.select" = Some "Select terminal");
  check "new terminal row"
    (title_of session "session.terminal" = Some "New terminal");
  check "terminal close hidden while pane closed"
    (find session "terminal.close" = None);
  check "images view hidden without attachments"
    (find session "prompt.images.view" = None);

  let open_panes =
    palette ~sidebar_open:true ~terminal_open:true
      ~has_image_attachments:true ()
  in
  check "sidebar hide title"
    (title_of open_panes "session.sidebar.toggle" = Some "Hide sidebar");
  check "terminal hide title"
    (title_of open_panes "terminal.toggle" = Some "Hide terminal pane");
  check "terminal close shown while pane open"
    (title_of open_panes "terminal.close" = Some "Close terminal pane");
  check "images view title"
    (title_of open_panes "prompt.images.view"
     = Some "View image attachments");
  let rich = palette ~has_image_attachments:true ~rich_media:true () in
  check "rich media title"
    (title_of rich "prompt.images.view" = Some "View media attachments");
  let no_terminal = palette ~terminal_available:false ~terminal_open:true () in
  check "terminal rows gone when unavailable"
    (find no_terminal "terminal.toggle" = None
     && find no_terminal "terminal.select" = None
     && find no_terminal "terminal.close" = None
     && find no_terminal "session.terminal" = None);
  let home = palette ~home:true () in
  check "session rows hidden on home"
    (find home "session.timeline" = None
     && find home "messages.copy" = None
     && find home "session.sidebar.toggle" = None
     && find home "session.terminal" = None);
  (* prompt.images.view is a prompt-layer command, not session-only *)
  let home_images = palette ~home:true ~has_image_attachments:true () in
  check "images view on home with attachments"
    (title_of home_images "prompt.images.view"
     = Some "View image attachments");

  (* --- keybind defaults --- *)
  let default_of name =
    (List.find
       (fun (d : Tui_keybind.definition) -> d.name = name)
       Tui_keybind.definitions)
      .default
  in
  check "palette default 2.6.6"
    (default_of "command.palette.show" = "ctrl+p,ctrl+shift+p,super+k");
  check "user next 2.6.6"
    (default_of "session.message.user.next" = "super+alt+]");
  check "user previous 2.6.6"
    (default_of "session.message.user.previous" = "super+alt+[");
  print_endline "par231 ok"
