(* par455: dialogs/palette/connect rescan vs opencode v2.6.6
   (read as text only: tui component/dialog-debug.tsx +
   util/system.ts, cli-rs dialogs/{debug,palette,integration/
   mod,integration/form}.rs, ui/src/palette.rs, dialogs/
   settings.rs palette_options).

   Gaps fixed (the Debug dialog was empty in the real TUI):
   - debug_entries was never fed: data_of's optional argument
     had no caller, so /debug (palette "View debug info")
     rendered no rows and copy copied "". cli build_data now
     feeds version (channel), date, describeOS, describeTerminal,
     session id and the default model, like entries().
   - entries() reads at open, not at the last data refresh:
     opening Debug now refreshes Date (toISOString now),
     Session ID (route session, n/a on home) and Model
     (provider/model, n/a unselected) over the snapshot rows.
     Reopening for the copy mark keeps the shown rows, so the
     copied text and the panel agree.
   - the copied mark survived close/reopen (only a session
     switch cleared it); a fresh DialogDebug mount starts
     uncopied, like the shell/error/execute copy marks already
     reset at their open sites.

   Rescanned, already matching: palette command rows
   (search text id+description, search footer group+shortcut,
   suggested duplicates, settings only while filtering,
   session-id lookup row/footer/searching label); connect
   list (priority/listed-under/opencode-go filter, sort,
   members, choices keys-last, status/sign-in footer,
   environment-only, summary, gutter check, disabled);
   connect form when/active and when_string. *)

open Ocaml_opencode_lib

let check name cond = if not cond then failwith ("par455: " ^ name)

let value entries label =
  List.find_map
    (fun (entry : Tui_dialogs.debug_entry) ->
      if entry.label = label then Some entry.value else None)
    entries

let () =
  (* --- entries(): the six rows, in order --- *)
  let entries =
    Tui_dialogs.debug_entries ~version:"2.6.6" ~channel:"latest"
      ~date:"2026-12-23T00:00:00.000Z" ~os:"Linux 6.1.0 (x64)"
      ~terminal:"xterm-256color in tmux" ~session_id:(Some "ses_1")
      ~model:(Some "opencode/iceman")
  in
  check "row labels in order"
    (List.map (fun (e : Tui_dialogs.debug_entry) -> e.label) entries
    = [ "Version"; "Date"; "OS"; "Terminal"; "Session ID"; "Model" ]);
  check "version carries channel" (value entries "Version" = Some "2.6.6 (latest)");
  check "copy text joins label: value"
    (Tui_dialogs.debug_copy_text entries
    = "Version: 2.6.6 (latest)\n\
       Date: 2026-12-23T00:00:00.000Z\n\
       OS: Linux 6.1.0 (x64)\n\
       Terminal: xterm-256color in tmux\n\
       Session ID: ses_1\n\
       Model: opencode/iceman");
  let unselected =
    Tui_dialogs.debug_entries ~version:"2.6.6" ~channel:"local"
      ~date:"d" ~os:"o" ~terminal:"t" ~session_id:None ~model:None
  in
  check "home session reads n/a" (value unselected "Session ID" = Some "n/a");
  check "unselected model reads n/a" (value unselected "Model" = Some "n/a");

  (* --- live refresh at open: date/session/model move, the
     snapshot rows stand --- *)
  let live =
    Tui_dialogs.debug_entries_live entries
      ~date:"2026-12-23T01:02:03.004Z" ~session_id:None ~model:None
  in
  check "live date" (value live "Date" = Some "2026-12-23T01:02:03.004Z");
  check "live home session n/a" (value live "Session ID" = Some "n/a");
  check "live unselected model n/a" (value live "Model" = Some "n/a");
  check "live keeps version" (value live "Version" = Some "2.6.6 (latest)");
  check "live keeps os" (value live "OS" = Some "Linux 6.1.0 (x64)");
  check "live keeps terminal"
    (value live "Terminal" = Some "xterm-256color in tmux");
  check "iso of epoch" (Tui_dialogs.debug_iso_of_ms 0. = "1970-01-01T00:00:00.000Z");
  check "iso keeps milliseconds"
    (Tui_dialogs.debug_iso_of_ms 1797987723004. = "2026-12-23T01:02:03.004Z");

  (* --- open_panel: fresh Debug refreshes rows and clears the
     copied mark; the copy reopen keeps both --- *)
  let session = Session.create_new ~title:"Fix the parser" () in
  Session.add_user session "hello";
  let tui =
    Tui.create ~model:"iceman" ~provider:"opencode"
      ~directory:"/tmp/proj" ~color_enabled:false session
  in
  let tabs =
    Tui_sidebar.create_tabs ~color_enabled:false
      [ Tui_sidebar.make_tab ~title:"Fix the parser" (Session.id session) ]
      (Session.id session)
  in
  let state =
    Tui_app.create ~width:120 ~height:40 ~tabs ~debug_entries:entries tui
  in
  let state = { state with Tui_app.debug_copied = true } in
  let opened = Tui_app.open_panel state Tui_app.Debug in
  check "fresh open clears copied" (not opened.Tui_app.debug_copied);
  check "fresh open session id"
    (value opened.Tui_app.debug_entries "Session ID"
    = Some (Session.id session));
  check "fresh open model"
    (value opened.Tui_app.debug_entries "Model" = Some "opencode/iceman");
  check "fresh open date is iso now"
    (match value opened.Tui_app.debug_entries "Date" with
     | Some date ->
         String.length date = 24 && date.[23] = 'Z' && date.[10] = 'T'
     | None -> false);
  let copied = { opened with Tui_app.debug_copied = true } in
  let reopened = Tui_app.open_panel copied Tui_app.Debug in
  check "copy reopen keeps copied" reopened.Tui_app.debug_copied;
  check "copy reopen keeps rows"
    (reopened.Tui_app.debug_entries = opened.Tui_app.debug_entries);
  print_endline "par455 ok"
