(* par237: home/session screens + toast/status + keybinds full
   table audit vs upstream v2.6.6 (packages/tui).

   Verified already faithful: keybind.ts Definitions (253 names,
   defaults + descriptions; ococ adds messages.reply for the
   shipped quote-reply), ui/toast.tsx queue/pause/overlay,
   dialog-status.tsx, routes/home.tsx + home footer thresholds,
   session command titles/groups/palette flags.

   Gaps fixed:
   - app.tsx toggle commands had no dispatch at all:
     app.toggle.animations / app.toggle.file_context /
     app.toggle.paste_summary / terminal.title.toggle /
     theme.mode.lock, and theme.switch_mode only existed under
     the internal name theme.mode. Binding any of them in tui
     config keybinds did nothing.
   - Global-layer commands only fired on their leader defaults
     (or a short explicit guard list): a user-bound plain key for
     e.g. session.rename, opencode.status, app.toggle.* never
     dispatched. step_term_event now falls back to
     global_bound_commands.
   - routes/session copy commands toasted success before the
     clipboard write and never toasted failure; they now emit
     Copy_with_toast (success/failure wording per command). *)

open Ocaml_opencode_lib

let check name cond = if not cond then failwith ("par237: " ^ name)

let make_state () =
  let session = Session.create_new () in
  let tui = Tui.create ~agent:"build" ~model:"m0" ~provider:"p0" session in
  (session, Tui_app.create tui)

let stored_of pairs (setting : Tui_dialogs.setting) =
  List.assoc_opt (Tui_dialogs.setting_id setting) pairs

let () =
  (* keybind table: spot-check the 2.6.6 defaults par205 absorbed *)
  let default_of name =
    (List.find (fun (d : Tui_keybind.definition) -> d.name = name)
       Tui_keybind.definitions)
      .default
  in
  check "palette default"
    (default_of "command.palette.show" = "ctrl+p,ctrl+shift+p,super+k");
  check "animations default none"
    (default_of "app.toggle.animations" = "none");
  check "theme lock default none" (default_of "theme.mode.lock" = "none");
  check "table size" (List.length Tui_keybind.definitions = 254);

  (* toggle dispatch: defaults follow app.tsx accessors *)
  let _session, state = make_state () in
  let _state, action =
    Tui_app.dispatch_command state "app.toggle.animations"
  in
  check "animations ?? true flips off"
    (action
    = Tui_app.Setting_changed ("animations", Tui_dialogs.SBool false));
  let _state, action =
    Tui_app.dispatch_command state "app.toggle.file_context"
  in
  check "file context ?? true flips off"
    (action
    = Tui_app.Setting_changed ("prompt.editor", Tui_dialogs.SBool false));
  let _state, action =
    Tui_app.dispatch_command state "app.toggle.paste_summary"
  in
  check "paste summary compact -> full"
    (action
    = Tui_app.Setting_changed
        ("prompt.paste", Tui_dialogs.SString "full"));
  let _state, action =
    Tui_app.dispatch_command state "terminal.title.toggle"
  in
  check "terminal title ?? true flips off"
    (action
    = Tui_app.Setting_changed ("terminal.title", Tui_dialogs.SBool false));

  (* stored values flip the other way *)
  let state =
    Tui_app.set_settings_stored state
      (stored_of
         [
           ("animations", Tui_dialogs.SBool false);
           ("prompt.paste", Tui_dialogs.SString "full");
           ("terminal.title", Tui_dialogs.SBool false);
         ])
  in
  let _state, action =
    Tui_app.dispatch_command state "app.toggle.animations"
  in
  check "animations stored false flips on"
    (action
    = Tui_app.Setting_changed ("animations", Tui_dialogs.SBool true));
  let _state, action =
    Tui_app.dispatch_command state "app.toggle.paste_summary"
  in
  check "paste full -> compact"
    (action
    = Tui_app.Setting_changed
        ("prompt.paste", Tui_dialogs.SString "compact"));

  (* theme.mode.lock: system -> pin current, dark -> system *)
  let _session, state = make_state () in
  let _state, action = Tui_app.dispatch_command state "theme.mode.lock" in
  check "lock pins dark"
    (action
    = Tui_app.Setting_changed ("theme.mode", Tui_dialogs.SString "dark"));
  let state =
    Tui_app.set_settings_stored state
      (stored_of [ ("theme.mode", Tui_dialogs.SString "dark") ])
  in
  let _state, action = Tui_app.dispatch_command state "theme.mode.lock" in
  check "unlock returns system"
    (action
    = Tui_app.Setting_changed ("theme.mode", Tui_dialogs.SString "system"));

  (* theme.switch_mode flips the mode *)
  let _session, state = make_state () in
  let state, _action =
    Tui_app.dispatch_command state "theme.switch_mode"
  in
  check "switch_mode to light" (state.Tui_app.theme_mode = Tui_theme.Light);

  (* user-bound plain key fires a global command *)
  let _session, state = make_state () in
  let keybinds =
    match
      Json.parse
        {|{"keybinds":{"app.toggle.animations":"ctrl+alt+a","opencode.status":"ctrl+alt+s"}}|}
    with
    | Ok config -> Tui_keybind.resolve config
    | Error _ -> failwith "par237: bad json"
  in
  let state =
    {
      state with
      Tui_app.screens = { state.Tui_app.screens with keybinds };
    }
  in
  let _state, action =
    Tui_app.step_term_event state (`Key (`ASCII 'a', [ `Ctrl; `Meta ]))
  in
  check "bound ctrl+alt+a toggles animations"
    (action
    = Tui_app.Setting_changed ("animations", Tui_dialogs.SBool false));
  (* typing still types *)
  let typed, _action =
    Tui_app.step_term_event state (`Key (`ASCII 'x', []))
  in
  check "plain typing unaffected" (typed.Tui_app.input.text = "x");
  let state, _action =
    Tui_app.step_term_event state (`Key (`ASCII 's', [ `Ctrl; `Meta ]))
  in
  check "bound ctrl+alt+s opens status panel" (state.Tui_app.panel <> None);

  (* copy commands: Copy_with_toast wording, no optimistic toast *)
  let session, state = make_state () in
  Session.add_user session "hi";
  ignore
    (Session.add_message session
       (Message.assistant_text ~agent:"build"
          ~model:{ Message.providerID = "p0"; id = "m0"; variant = None }
          "hello copy"));
  let state, action = Tui_app.dispatch_command state "messages.copy" in
  check "messages.copy action"
    (action
    = Tui_app.Copy_with_toast
        ( "hello copy",
          "Message copied to clipboard!",
          "Failed to copy to clipboard" ));
  check "no optimistic toast"
    (state.Tui_app.toast_queue.Tui_screens.current = None);
  let _state, action = Tui_app.dispatch_command state "session.copy.id" in
  check "session.copy.id action"
    (action
    = Tui_app.Copy_with_toast
        ( Session.id session,
          "Session ID copied to clipboard!",
          "Failed to copy session ID" ));
  let _state, action = Tui_app.dispatch_command state "session.copy" in
  (match action with
   | Tui_app.Copy_with_toast (_, success, failure) ->
       check "session.copy wording"
         (success = "Session transcript copied to clipboard!"
         && failure = "Failed to copy session transcript")
   | _ -> check "session.copy action" false);
  print_endline "test_par237 ok"
