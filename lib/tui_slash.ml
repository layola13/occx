(* TUI slash command registry, 1:1 with opencode.
   Evidence (original source read as plain text only):
   - packages/tui/src/app.tsx appCommands: sessions/new/clear/open/
     models/agents/usage/mcps/variants/connect/highlights/settings/
     status/update/pair/restart/reload/debug/themes/help/exit.
   - cli-rs tui/src/app.rs install_keys: automations
     (automations.list, System; opens the automations dialog).
   - packages/tui/src/component/prompt/index.tsx: cd/editor/skills/
     worktrees (note plural; no /worktree).
   - packages/tui/src/routes/session/index.tsx baseCommands (session
     route only): rename/timeline/find/fork/compact/undo/redo/copy/
     export.
   - packages/tui/src/component/session-frame.tsx: terminal.
   - feature-plugins: btw (prompt/btw.tsx), diff, plugins, stats.
   - component/prompt/autocomplete.tsx commands(): display "/name",
     description = description ?? title, aliases shown when matched,
     argument commands insert "/name " instead of running, server
     (custom/MCP/skill) commands are queueable and insert, all sorted
     by display, display padded to max+2 including aliases.
   - mini/footer.prompt.tsx slashOptions + mini/prompt.shared.ts
     EXIT_COMMANDS: mini builtins editor/settings/new/compact/
     exit/quit/q with their own descriptions; server commands first
     (":mcp" suffix for MCP), builtins hidden from server list,
     sorted by display. /fmt /form /permission exist only in
     mini/demo.ts (demo mode), not in the real mini or TUI.
   - /q /quit are aliases of /exit; /connect aliases login/auth.
     The singular /model /agent /session /theme aliases are
     retained on purpose and must not be deleted.
   - Gating (keymap reachable commands only): highlights only
     with release highlights, update only with an updater,
     restart only with a restartable service, find only with
     the session-find experiment, redo only with a staged
     revert, terminal only while session terminals are
     available. *)

type context = App | Prompt | Session | Feature

type command = {
  id : string;
  title : string;
  description : string option;
  group : string;
  name : string;
  aliases : string list;
  arguments : bool;
  context : context;
  conditional : bool; (* only registered when its condition holds *)
}

let cmd ?description ?(aliases = []) ?(arguments = false)
    ?(conditional = false) ~context id title group name =
  { id; title; description; group; name; aliases; arguments; context;
    conditional }

let registry =
  [
    (* app.tsx *)
    cmd ~context:App ~aliases:[ "resume"; "continue"; "session" ] "session.list"
      (I18n.tr "Switch session") (I18n.tr "Session") "sessions";
    cmd ~context:App "session.new" (I18n.tr "New session") (I18n.tr "Session") "new";
    cmd ~context:App "session.clear" (I18n.tr "Clear session") (I18n.tr "Session") "clear";
    cmd ~context:App ~aliases:[ "projects"; "project" ] "open.menu"
      (I18n.tr "Open session or project") (I18n.tr "Session") "open";
    cmd ~context:App "automations.list" (I18n.tr "Automations")
      (I18n.tr "System") "automations";
    cmd ~context:App ~aliases:[ "model" ] "model.list" (I18n.tr "Switch model") (I18n.tr "Agent") "models";
    cmd ~context:App ~aliases:[ "agent" ] "agent.list" (I18n.tr "Switch agent") (I18n.tr "Agent") "agents";
    cmd ~context:App "usage.show" (I18n.tr "View usage") (I18n.tr "Agent") "usage";
    cmd ~context:App "mcp.list" (I18n.tr "MCP servers") (I18n.tr "Agent") "mcps";
    cmd ~context:App ~aliases:[ "thinking"; "effort" ] "variant.list"
      (I18n.tr "Switch model variant") (I18n.tr "Agent") "variants";
    cmd ~context:App ~aliases:[ "login"; "auth" ] "provider.connect"
      (I18n.tr "Connect an integration") (I18n.tr "Integration") "connect";
    cmd ~context:App ~conditional:true "opencode.highlights"
      (I18n.tr "Show release highlights") (I18n.tr "System") "highlights";
    cmd ~context:App "opencode.settings" (I18n.tr "Open settings") (I18n.tr "System")
      "settings";
    cmd ~context:App "opencode.status" (I18n.tr "View status") (I18n.tr "System") "status";
    cmd ~context:App ~conditional:true "opencode.update"
      (I18n.tr "Update OpenCode") (I18n.tr "System") "update";
    cmd ~context:App ~aliases:[ "web" ] "server.pair" (I18n.tr "Pair device")
      (I18n.tr "System") "pair";
    cmd ~context:App ~conditional:true "service.restart"
      (I18n.tr "Restart service") (I18n.tr "System") "restart";
    cmd ~context:App "location.reload" (I18n.tr "Reload configuration") (I18n.tr "System")
      "reload";
    cmd ~context:App "opencode.debug" (I18n.tr "View debug info") (I18n.tr "System") "debug";
    cmd ~context:App ~aliases:[ "theme" ] "theme.switch" (I18n.tr "Switch theme") (I18n.tr "System") "themes";
    cmd ~context:App "help.show" (I18n.tr "Help") (I18n.tr "System") "help";
    cmd ~context:App ~aliases:[ "quit"; "q" ] "app.exit" (I18n.tr "Exit the app")
      (I18n.tr "System") "exit";
    (* component/prompt/index.tsx *)
    cmd ~context:Prompt ~arguments:true "session.cd"
      (I18n.tr "Change working directory") (I18n.tr "Session") "cd";
    cmd ~context:Prompt "prompt.editor" (I18n.tr "Open editor") (I18n.tr "Session") "editor";
    cmd ~context:Prompt "prompt.skills" (I18n.tr "Skills") (I18n.tr "Prompt") "skills";
    cmd ~context:Prompt ~description:(I18n.tr "Manage workspaces") "session.move"
      (I18n.tr "Manage workspaces") (I18n.tr "Session") "worktrees";
    (* routes/session/index.tsx, session route only *)
    cmd ~context:Session ~arguments:true "session.rename"
      (I18n.tr "Rename session") (I18n.tr "Session") "rename";
    cmd ~context:Session "session.timeline" (I18n.tr "Jump to message") (I18n.tr "Session")
      "timeline";
    cmd ~context:Session ~conditional:true "session.find" (I18n.tr "Find in session") (I18n.tr "Session")
      "find";
    cmd ~context:Session "session.fork" (I18n.tr "Fork session") (I18n.tr "Session") "fork";
    cmd ~context:Session "session.compact" (I18n.tr "Compact session") (I18n.tr "Session")
      "compact";
    cmd ~context:Session "session.undo" (I18n.tr "Undo previous message")
      (I18n.tr "Session") "undo";
    cmd ~context:Session ~conditional:true "session.redo" (I18n.tr "Redo") (I18n.tr "Session") "redo";
    cmd ~context:Session "messages.copy" (I18n.tr "Copy last assistant message")
      (I18n.tr "Session") "copy";
    cmd ~context:Session "session.export" (I18n.tr "Export session transcript")
      (I18n.tr "Session") "export";
    (* component/session-frame.tsx *)
    cmd ~context:Session ~conditional:true "session.terminal" (I18n.tr "New terminal") (I18n.tr "Session")
      "terminal";
    (* feature-plugins *)
    cmd ~context:Feature ~arguments:true
      ~description:
        "One-shot answer from the session's context without adding to \
         the conversation"
      "session.aside" (I18n.tr "Ask a side question") (I18n.tr "Session") "btw";
    cmd ~context:Feature "diff.open" (I18n.tr "Open diff viewer") "VCS" "diff";
    cmd ~context:Feature "plugins.list" (I18n.tr "Plugins") (I18n.tr "System") "plugins";
    cmd ~context:Feature "stats.open" (I18n.tr "Usage statistics") (I18n.tr "System")
      "stats";
    (* user addition 2026-12-23: no upstream /memory slash *)
    cmd ~context:App ~arguments:true
      ~description:"Global memory on|off|status" "memory.toggle"
      (I18n.tr "Global memory") (I18n.tr "System") "memory";
    (* user addition 2026-12-23: no upstream /fps slash *)
    cmd ~context:App ~arguments:true
      ~description:"Show FPS on|off|status" "fps.toggle"
      (I18n.tr "Show FPS") (I18n.tr "System") "fps";
  ]

let resolve name =
  List.find_opt
    (fun c -> c.name = name || List.mem name c.aliases)
    registry

let is_slash_name name = resolve name <> None

(* routes/session baseCommands register only on the session
   route; the home prompt's autocomplete must not offer them
   (they otherwise crowd /mo ranking: timeline/rename/compact
   ahead of automation/btw/review). *)
let is_session_command_name name =
  match resolve name with
  | Some c -> c.context = Session
  | None -> false

(* autocomplete.tsx commands(): keymap slash commands + server
   commands, sorted by display, padded to longest display/alias + 2. *)
type server_command = {
  server_name : string;
  server_description : string option;
}

(* plugin/goal.ts ctx.command.transform: /goal is a server command,
   always registered, queueable like other server commands. *)
let goal_server_command =
  {
    server_name = "goal";
    server_description =
      Some "keep working until an objective is met [pause|resume|clear]";
  }

(* External TUI plugin keymap commands with a slash entry
   (plugin api keymap.layer): named commands only, description
   falls back to title, arguments commands insert "/name ". *)
type plugin_command = {
  plugin_id : string;
  plugin_name : string;
  plugin_aliases : string list;
  plugin_description : string option;
  plugin_arguments : bool;
}

(* builtin server commands (core plugin/command.ts init/review,
   tool/plugin/automation.ts automation, plugin/goal.ts goal):
   always registered, queueable like other server commands *)
let builtin_server_commands =
  [
    ("goal", "keep working until an objective is met [pause|resume|clear]");
    ( "automation",
      "create an automation, or list, update, pause, resume and \
       delete this project's automations" );
    ("review", "review changes [commit|branch|pr], defaults to uncommitted");
    ("init", "guided AGENTS.md setup");
  ]

let is_builtin_server_command name =
  List.mem_assoc name builtin_server_commands

let completion_options ?(server = []) ?(plugin = []) ?(in_session = true)
    ?(goal_enabled = true) ?(automation_enabled = true)
    ?(highlights = false) ?(update = false) ?(restart = false)
    ?(find = false) ?(redo = false) ?(terminal = true) () :
    Tui_input.completion_option list =
  let enabled c =
    (c.context <> Session || in_session)
    &&
    match c.name with
    | "highlights" -> highlights
    | "update" -> update
    | "restart" -> restart
    | "find" -> find
    | "redo" -> redo
    | "terminal" -> terminal
    | _ -> true
  in
  let builtin =
    registry |> List.filter enabled
    |> List.map (fun c ->
           Tui_input.completion_option ~kind:Tui_input.OCommand
             ~display:("/" ^ c.name) ~aliases:c.aliases
             ~takes_arguments:c.arguments
             ?description:
               (Some (Option.value c.description ~default:c.title))
             c.name)
  in
  let server =
    List.fold_left
      (fun acc (name, description) ->
        if List.exists (fun s -> s.server_name = name) acc then acc
        else
          {
            server_name = name;
            server_description = Some description;
          }
          :: acc)
      server
      (builtin_server_commands
       |> List.filter (fun (name, _) ->
              (goal_enabled || name <> "goal")
              && (automation_enabled || name <> "automation")))
  in
  let server_options =
    List.map
      (fun s ->
        Tui_input.completion_option ~kind:Tui_input.OCommand
          ~display:("/" ^ s.server_name) ~queueable:true
          ?description:s.server_description s.server_name)
      server
  in
  let plugin_options =
    List.map
      (fun c ->
        Tui_input.completion_option ~kind:Tui_input.OCommand
          ~display:("/" ^ c.plugin_name) ~aliases:c.plugin_aliases
          ~takes_arguments:c.plugin_arguments
          ~command_id:c.plugin_id ?description:c.plugin_description
          c.plugin_name)
      plugin
  in
  let all =
    (* command_items: localeCompare order, displays padded to the
       widest name or alias in UTF-16 units, plus two *)
    List.sort
      (fun (a : Tui_input.completion_option) b ->
        Fuzzy.locale_compare a.display b.display)
      (builtin @ plugin_options @ server_options)
  in
  let max_len =
    List.fold_left
      (fun acc (o : Tui_input.completion_option) ->
        List.fold_left
          (fun acc alias -> max acc (Tui_input.utf16_length alias + 1))
          (max acc (Tui_input.utf16_length o.display))
          o.aliases)
      0 all
  in
  List.map
    (fun (o : Tui_input.completion_option) ->
      { o with
        Tui_input.display =
          o.display
          ^ String.make
              (max_len + 2 - Tui_input.utf16_length o.display)
              ' '
      })
    all

(* mini/footer.prompt.tsx slashOptions *)
type mini_option = {
  mini_name : string;
  mini_display : string;
  mini_description : string;
}

let mini_builtins =
  [
    ("editor", "compose in your external editor");
    ("settings", "configure Mini transcript output");
    ("new", "start a new session");
    ("compact", "compact older session context to free space");
    ("memory", "global memory on|off|status");
    ("fps", "show FPS on|off|status");
    ("exit", "close OpenCode");
    ("quit", "close OpenCode");
    ("q", "close OpenCode");
  ]

let mini_options ?(server = []) () =
  let hidden = List.map fst mini_builtins in
  let server_options =
    server
    |> List.filter (fun (name, _, _) -> not (List.mem name hidden))
    |> List.map (fun (name, description, source) ->
           {
             mini_name = name;
             mini_display =
               "/" ^ name ^ if source = "mcp" then ":mcp" else "";
             mini_description = description;
           })
  in
  let builtins =
    List.map
      (fun (name, description) ->
        {
          mini_name = name;
          mini_display = "/" ^ name;
          mini_description = description;
        })
      mini_builtins
  in
  List.sort
    (fun a b -> String.compare a.mini_display b.mini_display)
    (server_options @ builtins)
