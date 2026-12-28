(* par273: keybinds/help/toast/dialog system scan vs opencode
   v2.6.6 (ui/keymap/{mod,config,generated}.rs, ui/help.rs,
   ui/toast.rs, ui/dialog.rs; TS context/keymap.tsx,
   config/keybind.ts).

   Definitions table verified identical to generated.rs (253
   entries; prompt.paste object form, plus the shipped
   messages.reply plugin name). Dialog geometry/host already
   matched (widths 60/88/116, max width-2, top gap ceil(h/4),
   inset 3, esc/ctrl+c pop with editor-clear first, backdrop
   clear, footer narrow <60).

   Gaps fixed:
   - keybind resolve silently ignored unknown names and fell
     back per-name on undecodable values; the original fails
     the whole resolve ("Unrecognized keybind(s): ..." /
     "Invalid keybind ...") and the caller falls back to the
     pure defaults (Keybinds::defaults, suspend assumed).
     Stroke objects now win over a sibling key field, and
     non-boolean flags / bad event / [false] / numbers fail.
   - shortcut labels missed formatOptions aliases (arrows,
     pgup/pgdn/del, meta->alt), an unbound leader dropped the
     label instead of displaying ctrl+x, and shortcuts.all
     joined with "," instead of ", ".
   - DialogHelp with the palette unbound rendered "Press  to
     see"; the original interpolates "undefined".
   - toast show() coalesced identical toasts; the original
     queues them. Plugin toasts had no keep/waiting queue:
     show_behind_kept (wait behind a kept host notice and
     behind every host toast, cap 4 dropping the oldest,
     dismiss host queue before plugin waiting, pending counts
     both) is implemented and wired for plugin toasts. *)

open Ocaml_opencode_lib

let check name cond = if not cond then failwith ("par273: " ^ name)

let config text = Json.parse_exn text

let keys bindings name = Tui_keybind.keys_for bindings name

let () =
  (* --- keybind resolve: invalid config falls back whole --- *)
  let defaults = Tui_keybind.resolve (config {|{}|}) in
  check "defaults leader" (keys defaults "leader" = [ "ctrl+x" ]);
  let bad = Tui_keybind.resolve (config {|{"keybinds":{"nope":"x","session.new":"ctrl+n"}}|}) in
  check "unknown name whole fallback"
    (keys bad "session.new" = [ "<leader>n" ]);
  (match
     Tui_keybind.resolve_result
       (config {|{"keybinds":{"a.b":"x","session.new":"ctrl+n","c":"y"}}|})
   with
   | Error message ->
       check "unknown names message"
         (message = "Unrecognized keybinds: a.b, c")
   | Ok _ -> check "unknown names message" false);
  (match
     Tui_keybind.resolve_result (config {|{"keybinds":{"nope":"x"}}|})
   with
   | Error message ->
       check "unknown singular" (message = "Unrecognized keybind: nope")
   | Ok _ -> check "unknown singular" false);
  List.iter
    (fun text ->
      match Tui_keybind.resolve_result (config text) with
      | Error _ -> ()
      | Ok _ -> check ("invalid value fails: " ^ text) false)
    [
      {|{"keybinds":{"session.new":3}}|};
      {|{"keybinds":{"session.new":true}}|};
      {|{"keybinds":{"session.new":null}}|};
      {|{"keybinds":{"session.new":[false]}}|};
      {|{"keybinds":{"session.new":{"ctrl":true}}}|};
      {|{"keybinds":{"session.new":{"name":"n","ctrl":"yes"}}}|};
      {|{"keybinds":{"session.new":{"key":"ctrl+n","event":"hold"}}}|};
      {|{"keybinds":{"session.new":{"key":"ctrl+n","preventDefault":1}}}|};
      {|{"keybinds":{"session.new":{"key":3}}}|};
    ];
  (* valid value forms still resolve *)
  let forms =
    Tui_keybind.resolve
      (config
         {|{"keybinds":{"session.new":"ctrl+n","session.list":["none","ctrl+k"],"model.list":{"name":"m","ctrl":true,"meta":true},"agent.list":{"key":"alt+a","preventDefault":false},"agent.cycle":{"key":{"name":"tab","ctrl":true}},"session.compact":false,"session.export":"none","session.timeline":[],"session.fork":{"key":"ctrl+y","event":"release"}}}|})
  in
  check "string form" (keys forms "session.new" = [ "ctrl+n" ]);
  check "none in array dropped" (keys forms "session.list" = [ "ctrl+k" ]);
  check "stroke form" (keys forms "model.list" = [ "ctrl+alt+m" ]);
  check "binding object" (keys forms "agent.list" = [ "alt+a" ]);
  check "binding stroke" (keys forms "agent.cycle" = [ "ctrl+tab" ]);
  check "false disables" (keys forms "session.compact" = []);
  check "none disables" (keys forms "session.export" = []);
  check "empty array disables" (keys forms "session.timeline" = []);
  check "release event ok" (keys forms "session.fork" = [ "ctrl+y" ]);
  (* stroke wins over a sibling key field *)
  let stroke_first =
    Tui_keybind.resolve
      (config
         {|{"keybinds":{"session.new":{"name":"n","ctrl":true,"key":"ctrl+q"}}}|})
  in
  check "stroke before key" (keys stroke_first "session.new" = [ "ctrl+n" ]);
  (* fallback is the pure defaults even without terminal suspend *)
  let win_bad =
    Tui_keybind.resolve ~terminal_suspend:false
      (config {|{"keybinds":{"nope":"x"}}|})
  in
  check "windows fallback suspend default"
    (keys win_bad "terminal.suspend" = [ "ctrl+z" ]);
  check "windows fallback undo default"
    (keys win_bad "input.undo" = [ "ctrl+-"; "super+z" ]);
  let win =
    Tui_keybind.resolve ~terminal_suspend:false (config {|{}|})
  in
  check "windows suspend off" (keys win "terminal.suspend" = []);
  check "windows undo gains ctrl+z"
    (keys win "input.undo" = [ "ctrl+z"; "ctrl+-"; "super+z" ]);

  (* --- shortcut labels --- *)
  check "label pageup" (Tui_dialog.format_key_label "pageup" = "pgup");
  check "label pagedown" (Tui_dialog.format_key_label "pagedown" = "pgdn");
  check "label ctrl+pageup"
    (Tui_dialog.format_key_label "ctrl+pageup" = "ctrl+pgup");
  check "label delete" (Tui_dialog.format_key_label "delete" = "del");
  check "label up arrow"
    (Tui_dialog.format_key_label "up" = "\u{2191}");
  check "label alt+down"
    (Tui_dialog.format_key_label "alt+down" = "alt+\u{2193}");
  check "label meta modifier"
    (Tui_dialog.format_key_label "meta+x" = "alt+x");
  check "label return" (Tui_dialog.format_key_label "return" = "enter");
  check "label plain" (Tui_dialog.format_key_label "ctrl+p" = "ctrl+p");
  check "label shift+g" (Tui_dialog.format_key_label "shift+g" = "shift+g");
  let no_leader =
    Tui_keybind.resolve (config {|{"keybinds":{"leader":"none"}}|})
  in
  check "unbound leader label falls back"
    (Tui_dialog.shortcut_label no_leader "session.new" = Some "ctrl+x n");
  check "shortcuts all join"
    (Tui_dialog.shortcut_labels_all defaults "app.exit"
     = Some "ctrl+c, ctrl+d, ctrl+x q");
  check "unbound no label"
    (Tui_dialog.shortcut_label defaults "help.show" = None);

  (* --- help undefined shortcut --- *)
  check "help text undefined"
    (Tui_dialogs.help_text "undefined"
     = "Press undefined to see all available actions and commands in \
        any context.");

  (* --- toast queue --- *)
  let toast ?keep message =
    Tui_screens.toast_make ?keep ~variant:Tui_screens.Toast_info message
  in
  let current_message queue =
    Option.map
      (fun (t : Tui_screens.toast) -> t.message)
      queue.Tui_screens.current
  in
  (* identical toasts queue while paused, no coalescing *)
  let queue =
    Tui_screens.toast_show ~now_ms:0.0 Tui_screens.toast_empty
      (toast "copied")
  in
  let queue = Tui_screens.toast_pause ~now_ms:100.0 queue in
  let queue =
    Tui_screens.toast_show ~now_ms:200.0 queue (toast "copied")
  in
  check "identical toast queues" (Tui_screens.toast_pending queue = 1);
  (* replace when not paused and nothing queued *)
  let queue =
    Tui_screens.toast_show ~now_ms:0.0 Tui_screens.toast_empty
      (toast "first")
  in
  let queue =
    Tui_screens.toast_show ~now_ms:100.0 queue (toast "second")
  in
  check "show replaces" (current_message queue = Some "second");
  check "replace pending 0" (Tui_screens.toast_pending queue = 0);
  (* plugin toast waits behind a kept host notice *)
  let queue =
    Tui_screens.toast_show ~now_ms:0.0 Tui_screens.toast_empty
      (toast ~keep:true "host failure")
  in
  let queue =
    Tui_screens.toast_show_plugin ~now_ms:100.0 queue (toast "plugin")
  in
  check "plugin waits behind kept"
    (current_message queue = Some "host failure"
    && Tui_screens.toast_pending queue = 1);
  (* a later host toast queues ahead of the waiting plugin one *)
  let queue = Tui_screens.toast_pause ~now_ms:200.0 queue in
  let queue =
    Tui_screens.toast_show ~now_ms:300.0 queue (toast "host next")
  in
  check "pending counts both" (Tui_screens.toast_pending queue = 2);
  let queue = Tui_screens.toast_dismiss ~now_ms:400.0 queue in
  check "dismiss host first" (current_message queue = Some "host next");
  let queue = Tui_screens.toast_dismiss ~now_ms:500.0 queue in
  check "dismiss plugin after" (current_message queue = Some "plugin");
  let queue = Tui_screens.toast_dismiss ~now_ms:600.0 queue in
  check "dismiss empty" (current_message queue = None && not queue.paused);
  (* plugin toast shows at once when nothing is kept or waiting *)
  let queue =
    Tui_screens.toast_show_plugin ~now_ms:0.0 Tui_screens.toast_empty
      (toast "plugin")
  in
  check "plugin shows" (current_message queue = Some "plugin");
  let queue =
    Tui_screens.toast_show_plugin ~now_ms:100.0 queue (toast "plugin 2")
  in
  check "plugin replaces unkept" (current_message queue = Some "plugin 2");
  (* waiting cap: the oldest of 4 drops when a fifth waits *)
  let queue =
    Tui_screens.toast_show ~now_ms:0.0 Tui_screens.toast_empty
      (toast ~keep:true "host")
  in
  let queue =
    List.fold_left
      (fun queue i ->
        Tui_screens.toast_show_plugin
          ~now_ms:(float_of_int i)
          queue
          (toast (Printf.sprintf "p%d" i)))
      queue [ 1; 2; 3; 4; 5 ]
  in
  check "waiting capped" (Tui_screens.toast_pending queue = 4);
  let queue = Tui_screens.toast_dismiss ~now_ms:100.0 queue in
  check "oldest waiting dropped" (current_message queue = Some "p2");
  print_endline "test_par273 ok"
