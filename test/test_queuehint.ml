open Ocaml_opencode_lib

(* Queue/steer discoverability vs original v2.5.1, pty-verified
   on both binaries (fresh HOME, 160x45):
   - No which-key/hint bar after leader ctrl+x: the prompt border
     and text only mute (component/prompt muted = leader active).
   - No queue/steer hint in the footer/composer: home footer is
     "shift+tab agents  ctrl+p commands" only.
   - The only discovery path is that footer hint: ctrl+p opens
     the command palette, searching "queue" shows
     "Queue prompt" with footer "Prompt · ctrl+x enter"
     (component/prompt promptCommands, palette-visible);
     the Help dialog likewise only says to press ctrl+p
     (ui/dialog-help.tsx).
   - Once queued, the dock above the composer reads
     "N queued · <next>" (routes/session QueuedPromptDock).
   Lock that surface; do not invent extra hints. *)

let assert_ cond msg = if not cond then failwith msg

let contains haystack needle =
  let h = String.length haystack and n = String.length needle in
  let rec go i =
    if i + n > h then false
    else if String.sub haystack i n = needle then true
    else go (i + 1)
  in
  n = 0 || go 0

let definition name =
  List.find
    (fun (d : Tui_keybind.definition) -> d.name = name)
    Tui_keybind.definitions

let () =
  (* keybind.ts defaults/descriptions *)
  let leader = definition "leader" in
  assert_ (leader.default = "ctrl+x") "leader ctrl+x";
  assert_
    (leader.description = "Leader key for keybind combinations")
    "leader description";
  let queue = definition "prompt.queue" in
  assert_ (queue.default = "<leader>return") "queue leader+return";
  assert_ (queue.description = "Queue prompt") "queue description";
  let palette = definition "command.palette.show" in
  assert_ (palette.default = "ctrl+p") "palette ctrl+p";
  let bindings = Tui_keybind.resolve (Json.Object []) in
  assert_
    (List.mem "prompt.queue"
       (Tui_keybind.leader_commands bindings "return"))
    "leader+return resolves prompt.queue";

  (* command palette row: Queue prompt / Prompt · ctrl+x enter *)
  let row =
    List.find
      (fun (c : Tui_dialog.command) -> c.id = "prompt.queue")
      Tui_dialog.default_commands
  in
  assert_ (row.title = "Queue prompt") "palette title";
  assert_ (row.group = "Prompt") "palette group";
  assert_ (row.shortcut = "ctrl+x enter") "palette shortcut";
  assert_ row.palette "palette visible";

  (* Help dialog points at the palette, nothing queue-specific *)
  assert_
    (Tui_dialogs.help_text "ctrl+p"
     = "Press ctrl+p to see all available actions and commands \
        in any context.")
    "help text";

  (* footer hint is the discovery path; no queue/steer hint *)
  assert_
    (Tui.footer_hints = "shift+tab agents  ctrl+p commands")
    "footer hints exact";
  let session = Session.create_new ~title:"Queuehint" () in
  let tui =
    Tui.create ~agent:"build" ~model:"m0" ~provider:"p0"
      ~directory:"/tmp/proj" ~color_enabled:false session
  in
  let home = Tui.render ~color:false ~width:160 ~height:45 tui in
  assert_ (contains home "ctrl+p commands") "home footer hint";
  assert_ (not (contains home "queued")) "no queued hint at home";
  assert_ (not (contains home "Queue prompt")) "no queue hint at home";

  (* queued dock copy once a prompt is parked *)
  Session.add_user session "first question";
  let state = Tui_app.create ~width:120 ~height:36 tui in
  let state, _ = Tui_app.submit_prompt state "do the thing" in
  let state =
    { state with
      input = { state.input with text = "later task"; cursor = 10 };
    }
  in
  let state, _ = Tui_app.dispatch_command state "prompt.queue" in
  let view =
    Tui_app.render_lines ~color:false ~width:(Tui_app.width state)
      ~height:(Tui_app.height state) state
    |> String.concat "\n"
  in
  assert_ (contains view "1 queued · later task") "dock copy";

  print_endline "test_queuehint ok"
