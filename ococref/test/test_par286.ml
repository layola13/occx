(* par286: keybinds/slash/help/palette command tables vs
   upstream v2.6.6 (text only: packages/tui TS + packages/cli-rs
   tui/ui).

   Checked with no gap: keybind Definitions (ui/keymap/
   generated.rs, 253 entries) match lib/tui_keybind.ml name,
   default, description and order (plus the shipped
   messages.reply extra); DialogHelp (ui/help.rs: title Help,
   close label esc/enter, return/escape close, palette shortcut
   interpolated or "undefined") already matches.

   Gaps fixed:
   - cli-rs app.rs install_keys registers automations.list
     (title Automations, group System, palette + slash
     "automations"); the slash registry and palette had no row,
     so /automations fell through as a server command prompt.
   - cli-rs dialogs/working_directory.rs registers
     workspace.directory (title Working directory, group
     Session, palette-only); no palette row existed.
   - prompt/index.tsx registers prompt.editor_context.clear
     (title Remove editor context, category Prompt, enabled
     only while editor context is attached); no palette row or
     gating existed. *)

open Ocaml_opencode_lib

let check name cond = if not cond then failwith ("par286: " ^ name)

let has options value =
  List.exists (fun (item : Tui_dialog.item) -> item.value = value) options

let item_of options value =
  List.find_opt (fun (item : Tui_dialog.item) -> item.value = value) options

let () =
  (* --- slash: /automations resolves, completion offers it --- *)
  (match Tui_slash.resolve "automations" with
   | Some c ->
       check "automations id" (c.Tui_slash.id = "automations.list");
       check "automations title" (c.title = "Automations");
       check "automations group" (c.group = "System");
       check "automations no aliases" (c.aliases = []);
       check "automations no arguments" (not c.arguments)
   | None -> check "automations resolves" false);
  check "registry count" (List.length Tui_slash.registry = 40);
  let completions = Tui_slash.completion_options () in
  check "completion offers /automations"
    (List.exists
       (fun (o : Tui_input.completion_option) -> o.value = "automations")
       completions);
  (* the singular server command stays distinct *)
  check "completion offers /automation server command"
    (List.exists
       (fun (o : Tui_input.completion_option) -> o.value = "automation")
       completions);

  (* --- palette: automations + working directory rows --- *)
  let palette = Tui_dialog.command_palette () |> Tui_dialog.visible_options in
  (match item_of palette "automations.list" with
   | Some item ->
       check "automations palette title" (item.title = "Automations");
       check "automations palette category"
         (item.category = Some "System")
   | None -> check "automations palette row present" false);
  (match item_of palette "workspace.directory" with
   | Some item ->
       check "workspace palette title" (item.title = "Working directory");
       check "workspace palette category" (item.category = Some "Session")
   | None -> check "workspace palette row present" false);
  (* workspace.directory is palette-only: no slash entry *)
  check "no /workspace slash" (Tui_slash.resolve "workspace" = None);

  (* --- palette: editor-context row gated on attached context --- *)
  check "editor context hidden without context"
    (not (has palette "prompt.editor_context.clear"));
  let with_context =
    Tui_dialog.command_palette ~has_editor_context:true ()
    |> Tui_dialog.visible_options
  in
  (match item_of with_context "prompt.editor_context.clear" with
   | Some item ->
       check "editor context title" (item.title = "Remove editor context");
       check "editor context category" (item.category = Some "Prompt")
   | None -> check "editor context row present" false);

  (* --- keybind table spot checks vs generated.rs --- *)
  let find name =
    List.find_opt
      (fun (d : Tui_keybind.definition) -> d.name = name)
      Tui_keybind.definitions
  in
  List.iter
    (fun (name, default) ->
      match find name with
      | Some d -> check ("keybind " ^ name) (d.default = default)
      | None -> check ("keybind present " ^ name) false)
    [
      ("leader", "ctrl+x");
      ("command.palette.show", "ctrl+p,ctrl+shift+p,super+k");
      ("help.show", "none");
      ("prompt.editor_context.clear", "none");
    ];

  (* --- help dialog text vs ui/help.rs --- *)
  check "help title" (Tui_dialogs.help_title = "Help");
  check "help close label" (Tui_dialogs.help_close_label = "esc/enter");
  check "help text"
    (Tui_dialogs.help_text "ctrl+p"
     = "Press ctrl+p to see all available actions and commands in any \
        context.");
  check "help text undefined shortcut"
    (Tui_dialogs.help_text "undefined"
     = "Press undefined to see all available actions and commands in \
        any context.");
  print_endline "test_par286 ok"
