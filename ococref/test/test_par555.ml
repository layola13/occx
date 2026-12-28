(* par555: TUI dialogs/palette/connect/model rescan vs opencode
   v2.6.6 (source read as text only, never compiled or run:
   cli-rs dialogs/worktrees.rs options, ui/select.rs
   shown_title/option_rows/option_row).

   Gap fixed: the worktrees dialog's removing/deleting rows and
   subdirectory rows carry title_spans in the original.
   option_row draws spans wholesale -- no title_width cut (the
   row clips overflow instead), their own breaks count for the
   row height, and a span's own color stays on the highlighted
   row: "Deleting {location}" in feedback error, the confirm
   text in destructive text on the destructive background, and
   a subdirectory's separator+relative suffix in muted. The
   replica had no title spans at all, so a long removing row
   was left-truncated to its tail with an ellipsis and drew in
   the plain row colors. Also: option_rows never counts a
   choice footer's line breaks (settings/export rows), where
   the replica counted the plain footer text's. *)

open Ocaml_opencode_lib

let check name cond = if not cond then failwith ("par555: " ^ name)

let long =
  "/home/u/" ^ String.make 80 'a' ^ "/worktree-name"

let roots : Worktree.directory_entry list =
  [ { directory = long; strategy = Some "git" } ]

let dialog ?(to_delete = None) ?(removing = None) () =
  Tui_screens.workspaces_dialog ~color_enabled:false ~terminal_width:80
    ~roots ~current_directory:None ~sessions:[] ~project_id:"p"
    ~home:"/home/u" ~to_delete ~removing ()

let only_item dialog =
  match dialog.Tui_dialog.options with
  | item :: _ -> item
  | [] -> failwith "par555: no worktree rows"

let () =
  (* normal long root still cuts from the left to content width *)
  let item = only_item (dialog ()) in
  check "normal row has no spans" (item.title_spans = None);
  let shown = Tui_dialog.shown_title item in
  check "normal row left-truncated"
    (String.length shown >= 3 && String.sub shown 0 3 = "\u{2026}");
  (* removing: the full span text, uncut, in feedback error *)
  let item = only_item (dialog ~removing:(Some long) ()) in
  check "removing title uncut"
    (Tui_dialog.shown_title item = "Deleting " ^ long);
  check "removing span color"
    (item.title_spans
     = Some
         [
           ( "Deleting " ^ long,
             Some Tui_theme.default.text_feedback_error.base );
         ]);
  check "removing no row bg" (item.row_bg = None);
  (* deleting: confirm span in destructive text on destructive bg *)
  let item = only_item (dialog ~to_delete:(Some long) ()) in
  check "deleting title uncut"
    (Tui_dialog.shown_title item = "Press ctrl+d again to confirm");
  check "deleting span color"
    (item.title_spans
     = Some
         [
           ( "Press ctrl+d again to confirm",
             Some Tui_theme.default.text_action_destructive.base );
         ]);
  check "deleting row bg"
    (item.row_bg
     = Some Tui_theme.default.background_action_destructive.base);
  (* subdirectory: visible title split at the muted suffix *)
  let roots : Worktree.directory_entry list =
    [ { directory = "/repo"; strategy = None } ]
  in
  let sessions : Worktree.session_binding list =
    [
      {
        session_id = "s1";
        parent_id = None;
        project_id = "p";
        directory = "/repo/sub/dir";
        workspace_id = None;
        subpath = Some "sub/dir";
      };
    ]
  in
  let dialog =
    Tui_screens.workspaces_dialog ~color_enabled:false ~terminal_width:80
      ~roots ~current_directory:None ~sessions ~project_id:"p"
      ~home:"/home/u" ~to_delete:None ~removing:None ()
  in
  let sub =
    match dialog.Tui_dialog.options with
    | _ :: item :: _ -> item
    | _ -> failwith "par555: no subdirectory row"
  in
  check "subdirectory shown title" (Tui_dialog.shown_title sub = "/repo/sub/dir");
  check "subdirectory spans"
    (sub.title_spans
     = Some
         [
           ("/repo", None);
           ("/sub/dir", Some Tui_theme.default.text_muted);
         ]);
  (* span breaks count for the row height even past title_width *)
  let state =
    Tui_dialog.create ~kind:Tui_dialog.Commands ~title:"T"
      ~title_placeholder:"Search" []
  in
  let item =
    Tui_dialog.make_item ~value:"v" ~title:"ignored" ~title_width:2
      ~truncate_left:true
      ~title_spans:[ ("a\nbcdef", None) ]
      ()
  in
  check "span shown uncut" (Tui_dialog.shown_title item = "a\nbcdef");
  check "span breaks height" (Tui_dialog.option_row_height state item = 2);
  check "span line segments"
    (Tui_dialog.title_span_line_segments item 1
     = Some [ ("bcdef", None) ]);
  (* a choice footer's breaks never count; a plain footer's do *)
  let choice =
    Tui_dialog.make_item ~value:"v" ~title:"T" ~footer:"a\nb\nc"
      ~choice_footer:true ()
  in
  let plain =
    Tui_dialog.make_item ~value:"v" ~title:"T" ~footer:"a\nb\nc" ()
  in
  check "choice footer height" (Tui_dialog.option_row_height state choice = 1);
  check "plain footer height" (Tui_dialog.option_row_height state plain = 3);
  (* settings (new designs) and export rows are choice rows *)
  let settings = Tui_dialogs.config_dialog ~stored:(fun _ -> None) () in
  check "settings choice rows"
    (List.for_all
       (fun (item : Tui_dialog.item) -> item.choice_footer)
       settings.options);
  let legacy =
    Tui_dialogs.config_dialog ~new_designs:false ~stored:(fun _ -> None) ()
  in
  check "legacy settings plain rows"
    (List.for_all
       (fun (item : Tui_dialog.item) -> not item.choice_footer)
       legacy.options);
  let export =
    Tui_screens.export_dialog ~selected_row:"format"
      {
        Tui_screens.export_format = Tui_screens.Export_markdown;
        export_location = Tui_screens.Export_project;
        export_thinking = true;
        export_tools = true;
        export_sanitize = false;
        export_active = "markdown";
      }
  in
  check "export choice rows"
    (List.for_all
       (fun (item : Tui_dialog.item) -> item.choice_footer)
       export.options);
  print_endline "par555 ok"
