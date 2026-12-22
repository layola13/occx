(* par451: dialogs/palette/connect rescan vs opencode v2.6.6
   (read as text only: cli-rs ui/src/{select,dialog,palette,form}.rs,
   tui dialogs/{agent,variant,theme_list,skill,status,export,mcp,
   settings,experiments,free_models,model,palette,session_list,open,
   worktrees,worktree_name,usage,usage_model,pair,shell_output,
   image_preview,integration/mod}.rs).

   Gaps fixed:
   - select move_section (ui/select.rs): the selected row's
     category unwraps to "" when uncategorized, so alt+up/down
     from an uncategorized row steps from the unnamed section
     (down to the next named section, up wrapping to the last).
     ococ kept the TS findIndex reading (uncategorized = section
     -1: down landed back on the unnamed section's first row, up
     on the second-to-last). A selection past the list (flat.get
     is None, as a no-match filter leaves the index) is the only
     -1; ococ's clamped selected_option named the last row's
     section there instead. test_par403's uncategorized
     expectations updated to the Rust reading.
   - worktrees dialog subdirectories (dialogs/worktrees.rs
     options): a session whose subpath is "" sits at its root
     and adds no subdirectory row, like None / "." / "/". ococ
     skipped only "." and "/", so an empty-subpath session in a
     subdirectory of a listed root added a spurious row.

   Rescanned, already matching: agent/variant/theme/skill
   titles, placeholders, current and preview/restore; status
   detail and plural; export rows, choice values and footer;
   mcp sort, status label/color, toggle title and view-error
   hint; settings change wrap from an unlisted value (at -1)
   and range NaN landing on the minimum; experiments toggle
   and env lock; free-models title-only search, favorites-first
   over fuzzy score then server order; model tier, facts,
   detail, dollars/tokens/modality; palette session-id lookup,
   search footer truncate and searching label; session-list
   local search, footer subpath climb and label; open sections
   and worktree rows; worktree slugify/slug; usage rows, go
   percent and empty description; usage-model binding marker;
   pair links, minutes and loopback; shell status, tail and
   copy actions; image preview index wrap and footer;
   integration sorted/members/choices, summary, link rows and
   oauth code; select look (description/footer), option rows,
   home/end, filter clear and footer actions; dialog header
   empty description, footer band and buttons wrap.

   Left: none in this pass beyond the standing gaps recorded
   in earlier par tests. *)

open Ocaml_opencode_lib

let check name cond = if not cond then failwith ("par451: " ^ name)

let () =
  (* --- move_section: uncategorized is the unnamed section --- *)
  let item value category =
    Tui_dialog.make_item ~value ~title:value ?category ()
  in
  let dialog =
    Tui_dialog.create ~kind:Tui_dialog.Agent ~title:"t"
      ~title_placeholder:"Search" ~section_navigation:true
      [
        item "u1" None;
        item "u2" (Some "");
        item "a1" (Some "A");
        item "b1" (Some "B");
      ]
  in
  let at selected = { dialog with Tui_dialog.selected } in
  check "uncategorized alt+down lands on A"
    ((Tui_dialog.move_section (at 0) 1).selected = 2);
  check "uncategorized alt+up wraps to B"
    ((Tui_dialog.move_section (at 0) (-1)).selected = 3);
  check "explicit empty category alt+down lands on A"
    ((Tui_dialog.move_section (at 1) 1).selected = 2);
  check "named category alt+down wraps to unnamed"
    ((Tui_dialog.move_section (at 3) 1).selected = 0);
  (* selection past the list counts as section -1 *)
  check "past-end alt+down lands on first section"
    ((Tui_dialog.move_section (at 99) 1).selected = 0);
  check "past-end alt+up lands on second-to-last section"
    ((Tui_dialog.move_section (at 99) (-1)).selected = 2);
  check "negative selection alt+down lands on first section"
    ((Tui_dialog.move_section (at (-1)) 1).selected = 0);
  (* single unnamed section (open worktrees view): both ways
     land on its first row *)
  let worktrees =
    Tui_dialog.create ~kind:Tui_dialog.Commands ~title:"t"
      ~title_placeholder:"Search" ~section_navigation:true
      [ item "w1" None; item "w2" None ]
  in
  let at_w selected = { worktrees with Tui_dialog.selected } in
  check "single section alt+down first row"
    ((Tui_dialog.move_section (at_w 1) 1).selected = 0);
  check "single section alt+up first row"
    ((Tui_dialog.move_section (at_w 1) (-1)).selected = 0);

  (* --- worktrees: empty subpath adds no subdirectory row --- *)
  let roots : Worktree.directory_entry list =
    [
      { directory = "/repo"; strategy = None };
      { directory = "/wt/feature"; strategy = Some "git" };
    ]
  in
  let session id directory subpath : Worktree.session_binding =
    {
      session_id = id;
      parent_id = None;
      project_id = "p";
      directory;
      workspace_id = None;
      subpath;
    }
  in
  let options =
    Worktree.dialog_options ~roots
      ~current_directory:(Some "/repo")
      ~sessions:
        [
          session "s-empty" "/repo/empty" (Some "");
          session "s-none" "/repo/none" None;
          session "s-dot" "/repo/dot" (Some ".");
          session "s-slash" "/repo/slash" (Some "/");
          session "s-sub" "/repo/sub" (Some "sub");
        ]
      ~project_id:"p" ~home:"/home/u" ~to_delete:None ~removing:None
      ~delete_shortcut:"ctrl+d"
  in
  let directories =
    List.map
      (fun (option : Worktree.dialog_option) ->
        match option.value with
        | Worktree.Directory { directory; _ } -> directory
        | Worktree.New name -> "new:" ^ name)
      options
  in
  check "only the real subdirectory joins the roots"
    (directories = [ "/repo"; "/repo/sub"; "/wt/feature" ]);
  print_endline "par451 ok"
