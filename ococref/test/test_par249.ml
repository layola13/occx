(* par249: slash command full-table audit vs upstream v2.6.6.
   Sources (text only): packages/tui/src/app.tsx appCommands,
   component/prompt/index.tsx (cd/editor/skills/worktrees),
   routes/session/index.tsx baseCommands, component/
   session-frame.tsx (terminal), feature-plugins btw/diff/
   plugins/stats, component/prompt/autocomplete.tsx,
   core/src/plugin/command.ts (init/review),
   core/src/plugin/goal.ts, core/src/tool/plugin/automation.ts,
   mini/footer.prompt.tsx.
   Fixes locked here:
   - /automation description gains "update," (automation.ts).
   - Completion gating follows keymap reachability: /find only
     with the session-find experiment, /redo only with a staged
     revert, /highlights only with release highlights (palette
     too), feature-plugin slash commands vanish while their
     plugin is deactivated; /update and /restart are offered by
     the local host wiring (updater + restartable service).
   - /automation disappears when config automations=false
     (completion and command.list seeding).
   - /undo targets the last user message with non-empty trimmed
     text (routes/session findLast).
   Singular aliases /model /agent /session /theme and /q /quit
   /connect are retained and must not be deleted. *)

open Ocaml_opencode_lib

let check name cond = if not cond then failwith ("par249: " ^ name)

let ctx = function
  | Tui_slash.App -> "app"
  | Tui_slash.Prompt -> "prompt"
  | Tui_slash.Session -> "session"
  | Tui_slash.Feature -> "feature"

let () =
  (* --- full registry table: name, id, title, group, aliases,
     arguments, context, conditional --- *)
  let table =
    List.map
      (fun (c : Tui_slash.command) ->
        ( c.name, c.id, c.title, c.group, c.aliases, c.arguments,
          ctx c.context, c.conditional ))
      Tui_slash.registry
  in
  check "registry table"
    (table
    = [
        ("sessions", "session.list", "Switch session", "Session",
         [ "resume"; "continue"; "session" ], false, "app", false);
        ("new", "session.new", "New session", "Session", [], false,
         "app", false);
        ("clear", "session.clear", "Clear session", "Session", [],
         false, "app", false);
        ("open", "open.menu", "Open session or project", "Session",
         [ "projects"; "project" ], false, "app", false);
        ("models", "model.list", "Switch model", "Agent", [ "model" ],
         false, "app", false);
        ("agents", "agent.list", "Switch agent", "Agent", [ "agent" ],
         false, "app", false);
        ("usage", "usage.show", "View usage", "Agent", [], false,
         "app", false);
        ("mcps", "mcp.list", "MCP servers", "Agent", [], false, "app",
         false);
        ("variants", "variant.list", "Switch model variant", "Agent",
         [ "thinking"; "effort" ], false, "app", false);
        ("connect", "provider.connect", "Connect an integration",
         "Integration", [ "login"; "auth" ], false, "app", false);
        ("highlights", "opencode.highlights",
         "Show release highlights", "System", [], false, "app", true);
        ("settings", "opencode.settings", "Open settings", "System",
         [], false, "app", false);
        ("status", "opencode.status", "View status", "System", [],
         false, "app", false);
        ("update", "opencode.update", "Update OpenCode", "System", [],
         false, "app", true);
        ("pair", "server.pair", "Pair device", "System", [ "web" ],
         false, "app", false);
        ("restart", "service.restart", "Restart service", "System",
         [], false, "app", true);
        ("reload", "location.reload", "Reload configuration",
         "System", [], false, "app", false);
        ("debug", "opencode.debug", "View debug info", "System", [],
         false, "app", false);
        ("themes", "theme.switch", "Switch theme", "System",
         [ "theme" ], false, "app", false);
        ("help", "help.show", "Help", "System", [], false, "app",
         false);
        ("exit", "app.exit", "Exit the app", "System",
         [ "quit"; "q" ], false, "app", false);
        ("cd", "session.cd", "Change working directory", "Session",
         [], true, "prompt", false);
        ("editor", "prompt.editor", "Open editor", "Session", [],
         false, "prompt", false);
        ("skills", "prompt.skills", "Skills", "Prompt", [], false,
         "prompt", false);
        ("worktrees", "session.move", "Manage workspaces", "Session",
         [], false, "prompt", false);
        ("rename", "session.rename", "Rename session", "Session", [],
         true, "session", false);
        ("timeline", "session.timeline", "Jump to message", "Session",
         [], false, "session", false);
        ("find", "session.find", "Find in session", "Session", [],
         false, "session", true);
        ("fork", "session.fork", "Fork session", "Session", [], false,
         "session", false);
        ("compact", "session.compact", "Compact session", "Session",
         [], false, "session", false);
        ("undo", "session.undo", "Undo previous message", "Session",
         [], false, "session", false);
        ("redo", "session.redo", "Redo", "Session", [], false,
         "session", true);
        ("copy", "messages.copy", "Copy last assistant message",
         "Session", [], false, "session", false);
        ("export", "session.export", "Export session transcript",
         "Session", [], false, "session", false);
        ("terminal", "session.terminal", "New terminal", "Session",
         [], false, "session", true);
        ("btw", "session.aside", "Ask a side question", "Session", [],
         true, "feature", false);
        ("diff", "diff.open", "Open diff viewer", "VCS", [], false,
         "feature", false);
        ("plugins", "plugins.list", "Plugins", "System", [], false,
         "feature", false);
        ("stats", "stats.open", "Usage statistics", "System", [],
         false, "feature", false);
      ]);
  (* retained singular + exit/connect aliases resolve *)
  List.iter
    (fun (alias, id) ->
      check ("alias " ^ alias)
        (match Tui_slash.resolve alias with
         | Some c -> c.Tui_slash.id = id
         | None -> false))
    [
      ("model", "model.list"); ("agent", "agent.list");
      ("session", "session.list"); ("theme", "theme.switch");
      ("q", "app.exit"); ("quit", "app.exit");
      ("connect", "provider.connect");
    ];
  (* descriptions: title fallback, btw/worktrees explicit *)
  let desc name =
    (Option.get (Tui_slash.resolve name)).Tui_slash.description
  in
  check "btw description"
    (desc "btw"
    = Some
        "One-shot answer from the session's context without adding \
         to the conversation");
  check "worktrees description" (desc "worktrees" = Some "Manage workspaces");
  check "models description falls back to title" (desc "models" = None);

  (* --- builtin server commands + descriptions --- *)
  check "builtin server commands"
    (Tui_slash.builtin_server_commands
    = [
        ("goal", "keep working until an objective is met [pause|resume|clear]");
        ( "automation",
          "create an automation, or list, update, pause, resume and \
           delete this project's automations" );
        ("review", "review changes [commit|branch|pr], defaults to uncommitted");
        ("init", "guided AGENTS.md setup");
      ]);
  check "server_seed automation description"
    (List.assoc "automation" Server_seed.builtin_commands
    = Some
        "create an automation, or list, update, pause, resume and \
         delete this project's automations");

  (* --- completion gating (unit) --- *)
  let names options =
    List.map (fun (o : Tui_input.completion_option) -> o.value) options
  in
  let gated = names (Tui_slash.completion_options ()) in
  List.iter
    (fun name -> check ("gated out by default: " ^ name) (not (List.mem name gated)))
    [ "highlights"; "update"; "restart"; "find"; "redo" ];
  List.iter
    (fun name -> check ("offered by default: " ^ name) (List.mem name gated))
    [ "models"; "compact"; "terminal"; "automation"; "goal"; "btw" ];
  let open_ =
    names
      (Tui_slash.completion_options ~highlights:true ~update:true
         ~restart:true ~find:true ~redo:true ())
  in
  List.iter
    (fun name -> check ("offered when gated on: " ^ name) (List.mem name open_))
    [ "highlights"; "update"; "restart"; "find"; "redo" ];
  check "terminal gated off"
    (not (List.mem "terminal" (names (Tui_slash.completion_options ~terminal:false ()))));
  check "automation gated off"
    (not
       (List.mem "automation"
          (names (Tui_slash.completion_options ~automation_enabled:false ()))));
  check "goal still offered without automation"
    (List.mem "goal"
       (names (Tui_slash.completion_options ~automation_enabled:false ())));

  (* command.list seeding omits /automation when disabled *)
  let config_off = { Config.empty with automations = Some false } in
  let listed =
    Server_seed.commands config_off
    |> List.filter_map (fun info ->
           match Json.find "name" info with
           | Some (Json.String name) -> Some name
           | _ -> None)
  in
  check "command.list omits automation when disabled"
    (not (List.mem "automation" listed));
  check "command.list keeps init/review/goal"
    (List.mem "init" listed && List.mem "review" listed
     && List.mem "goal" listed);

  (* --- live state gating via candidates_for --- *)
  let all_candidates =
    {
      Tui_input.no_candidates with
      commands =
        Tui_slash.completion_options ~highlights:true ~update:true
          ~restart:true ~find:true ~redo:true ();
    }
  in
  let mk ?screens ?(history = true) () =
    let session = Session.create_new () in
    if history then Session.add_user session "hello";
    let tui =
      Tui.create ~model:"m" ~provider:"p" ~directory:"/tmp"
        ~color_enabled:false session
    in
    Tui_app.create ~width:100 ~height:30 ~candidates:all_candidates
      ?screens tui
  in
  let offered state =
    names (Tui_app.candidates_for state).Tui_input.commands
  in
  let plain = offered (mk ()) in
  List.iter
    (fun name ->
      check ("state gated out: " ^ name) (not (List.mem name plain)))
    [ "find"; "redo"; "highlights" ];
  List.iter
    (fun name -> check ("state offered: " ^ name) (List.mem name plain))
    [ "update"; "restart"; "compact"; "diff"; "stats"; "btw"; "plugins" ];
  (* session-find experiment + highlights + staged revert open gates *)
  let screens =
    {
      Tui_screens.default_data with
      experiments_flag_enabled = (fun name -> name = "session-find");
      highlights_items =
        [ { Tui_screens.highlight_title = "x"; body = "y" } ];
    }
  in
  let state = mk ~screens () in
  let session = (Tui_app.tui state).Tui.session in
  let first = List.hd (Session.history session) in
  session.Session.revert <-
    Some
      {
        Session.messageID = Message.id first;
        partID = None;
        snapshot = None;
        files = None;
      };
  let opened = offered state in
  List.iter
    (fun name -> check ("state gated on: " ^ name) (List.mem name opened))
    [ "find"; "redo"; "highlights" ];
  (* deactivated feature plugins lose their slash commands *)
  let disabled =
    offered
      {
        (mk ()) with
        plugin_disabled =
          [ "opencode.diff"; "opencode.stats"; "opencode.btw";
            "opencode.plugins" ];
      }
  in
  List.iter
    (fun name ->
      check ("plugin disabled hides: " ^ name) (not (List.mem name disabled)))
    [ "diff"; "stats"; "btw"; "plugins" ];
  check "neighbours stay when plugins disabled"
    (List.mem "models" disabled && List.mem "compact" disabled);
  (* home route: session commands absent, app commands present *)
  let home = offered (mk ~history:false ()) in
  List.iter
    (fun name -> check ("home hides: " ^ name) (not (List.mem name home)))
    [ "compact"; "rename"; "terminal"; "undo" ];
  check "home offers models" (List.mem "models" home);

  (* palette: highlights row follows the same gate *)
  let palette ?has_highlights () =
    Tui_dialog.command_palette ?has_highlights ()
    |> Tui_dialog.visible_options
    |> List.map (fun (item : Tui_dialog.item) -> item.value)
  in
  check "palette hides highlights without items"
    (not (List.mem "opencode.highlights" (palette ~has_highlights:false ())));
  check "palette shows highlights with items"
    (List.mem "opencode.highlights" (palette ~has_highlights:true ()));

  (* --- /undo skips empty-text user messages --- *)
  let session = Session.create_new () in
  Session.add_user session "real prompt";
  let real = List.hd (Session.history session) in
  Session.add_user session "   ";
  let tui =
    Tui.create ~model:"m" ~provider:"p" ~directory:"/tmp"
      ~color_enabled:false session
  in
  let state = Tui_app.create ~width:100 ~height:30 tui in
  let _state, _action = Tui_app.dispatch_command state "session.undo" in
  check "undo stages at last non-empty user message"
    (match session.Session.revert with
     | Some revert -> revert.Session.messageID = Message.id real
     | None -> false);

  print_endline "test_par249 ok"
