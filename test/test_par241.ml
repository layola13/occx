open Ocaml_opencode_lib

(* par241 help/shortcuts, command palette, slash completion scan
   vs original 2.6.6:
   - command-palette.tsx options come from reachable keymap
     commands: disabled commands have no row. prompt/index.tsx
     stashCommands (stash needs prompt text, pop/list need a
     stash), routes/session session.redo (staged revert),
     session.queued_prompts (queued), session.media.view
     (rich-media gallery), app.tsx session.tab.close/reopen
     (session tabs enabled) were shown unconditionally.
   - autocomplete.tsx emptyMessage: a failed directory search
     reads "Could not search directories. Keep typing to try
     again.", not "No matching directories", and yields no
     options (not even the exact typed directory). *)

let check name cond = if not cond then failwith ("par241: " ^ name)

let palette ?has_prompt_text ?has_stash ?has_revert ?has_queued_prompts
    ?tabs_enabled ?rich_media () =
  Tui_dialog.command_palette ?has_prompt_text ?has_stash ?has_revert
    ?has_queued_prompts ?tabs_enabled ?rich_media ()
  |> Tui_dialog.visible_options

let has options value =
  List.exists (fun (item : Tui_dialog.item) -> item.value = value) options

let () =
  (* --- palette enabled gating (unit) --- *)
  let gated =
    palette ~has_prompt_text:false ~has_stash:false ~has_revert:false
      ~has_queued_prompts:false ~tabs_enabled:false ()
  in
  check "stash hidden without prompt text" (not (has gated "prompt.stash"));
  check "stash pop hidden without stash"
    (not (has gated "prompt.stash.pop"));
  check "stash list hidden without stash"
    (not (has gated "prompt.stash.list"));
  check "redo hidden without revert" (not (has gated "session.redo"));
  check "queued hidden without queue"
    (not (has gated "session.queued_prompts"));
  check "tab close hidden without tabs"
    (not (has gated "session.tab.close"));
  check "tab reopen hidden without tabs"
    (not (has gated "session.tab.reopen"));
  check "media hidden without rich media"
    (not (has gated "session.media.view"));
  (* ungated neighbours stay *)
  check "undo stays" (has gated "session.undo");
  check "editor stays" (has gated "prompt.editor");
  let open_ =
    palette ~has_prompt_text:true ~has_stash:true ~has_revert:true
      ~has_queued_prompts:true ~tabs_enabled:true ~rich_media:true ()
  in
  List.iter
    (fun id -> check ("shown when enabled: " ^ id) (has open_ id))
    [
      "prompt.stash";
      "prompt.stash.pop";
      "prompt.stash.list";
      "session.redo";
      "session.queued_prompts";
      "session.tab.close";
      "session.tab.reopen";
      "session.media.view";
    ];
  (* filtering does not resurrect gated rows *)
  let filtered =
    Tui_dialog.command_palette ~has_stash:false ~filter:"stash" ()
    |> Tui_dialog.visible_options
  in
  check "filter keeps stash pop gated"
    (not (has filtered "prompt.stash.pop"));

  (* --- palette gating wired from live state --- *)
  let session = Session.create_new ~title:"Par241" () in
  Session.add_user session "first question";
  let tui =
    Tui.create ~agent:"build" ~model:"m0" ~provider:"p0"
      ~directory:"/tmp/proj" ~color_enabled:false session
  in
  let state = Tui_app.create ~width:120 ~height:36 tui in
  let state, _ = Tui_app.dispatch_command state "command.palette.show" in
  let options =
    match state.dialog with
    | Some (_, dialog) -> Tui_dialog.visible_options dialog
    | None -> failwith "par241: palette did not open"
  in
  check "live: stash hidden (empty prompt)"
    (not (has options "prompt.stash"));
  check "live: stash pop hidden (no stash)"
    (not (has options "prompt.stash.pop"));
  check "live: redo hidden (no revert)" (not (has options "session.redo"));
  check "live: queued hidden (none queued)"
    (not (has options "session.queued_prompts"));
  check "live: media hidden (rich off)"
    (not (has options "session.media.view"));
  check "live: tab close shown (tabs on)" (has options "session.tab.close");

  (* --- directory completion failure --- *)
  let root =
    Filename.concat (Filename.get_temp_dir_name ())
      (Printf.sprintf "par241-%d" (Unix.getpid ()))
  in
  (try Unix.mkdir root 0o755 with Unix.Unix_error (Unix.EEXIST, _, _) -> ());
  let candidates = { Tui_input.no_candidates with directory_root = root } in
  let autocomplete_of text =
    let state =
      Tui_input.refresh_autocomplete (Tui_input.of_text text) candidates
    in
    match state.Tui_input.autocomplete with
    | Some ac -> ac
    | None -> failwith ("par241: no autocomplete for " ^ text)
  in
  let missing = autocomplete_of "/cd no-such-dir/" in
  check "missing parent fails" missing.failed;
  check "failed search has no options" (missing.options = []);
  check "failed empty message"
    (Tui_input.autocomplete_empty_message ~failed:missing.failed
       missing.mode
     = "Could not search directories. Keep typing to try again.");
  let nomatch = autocomplete_of "/cd zzz" in
  check "no match is not a failure" (not nomatch.failed);
  check "no-match empty message"
    (Tui_input.autocomplete_empty_message ~failed:nomatch.failed nomatch.mode
     = "No matching directories");
  let exact_missing = autocomplete_of "/cd no-such-dir/sub/" in
  check "exact value dropped on failure"
    (exact_missing.failed && exact_missing.options = []);
  (* --- slash menu on a short terminal: height is capped by
     the rows above the prompt and the selected row stays
     visible (autocomplete.tsx height/revealSelectionOffset) --- *)
  let candidates =
    {
      Tui_input.no_candidates with
      commands = Tui_slash.completion_options ();
    }
  in
  let session = Session.create_new ~title:"Par241 small" () in
  Session.add_user session "first question";
  let tui =
    Tui.create ~agent:"build" ~model:"m0" ~provider:"p0"
      ~directory:"/tmp/proj" ~color_enabled:false session
  in
  let state =
    Tui_app.create ~width:80 ~height:14 ~candidates tui
  in
  let state, _ = Tui_app.step_input state (Tui_input.Char "/") in
  check "slash menu open" (state.input.autocomplete <> None);
  let frame =
    Tui_app.render_lines ~color:false ~width:80 ~height:14 state
    |> String.concat "\n"
  in
  let contains needle =
    let h = String.length frame and n = String.length needle in
    let rec go i =
      i + n <= h && (String.sub frame i n = needle || go (i + 1))
    in
    go 0
  in
  check "selected slash row visible on short terminal"
    (contains "/agents");

  (* --- help panel shortcut label --- *)
  check "help text with shortcut"
    (Tui_dialogs.help_text "ctrl+p"
     = "Press ctrl+p to see all available actions and commands in any \
        context.");
  check "help text unbound renders empty shortcut"
    (Tui_dialogs.help_text ""
     = "Press  to see all available actions and commands in any context.");
  print_endline "par241 ok"
