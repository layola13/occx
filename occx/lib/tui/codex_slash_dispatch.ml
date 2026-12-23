(* Slash-command dispatch logic for all 68 commands.
   Upstream: codex-rs/tui/src/chatwidget/slash_dispatch.rs
   (handle_slash_command_dispatch /
   handle_slash_command_with_args_dispatch, gating:
   during_task Run/Queue/Disable, side-conversation,
   disconnected, thread-unavailable, Goal persistent-mode
   availability, Pets enabled, Resume while running),
   slash_command.rs table in Codex_slash.
   Action classification below follows the dispatch arms:
   picker-opening commands, AppEvent-sending commands
   (Daemon/Rc/Warnings verbatim), turn-queueing commands,
   toggles, session-switching commands.
   ococ reuse: none (pure codex table; lib/tui_slash.ml is
   opencode command semantics, not carried per lion rule).
   Depth pass: execute/execute_decision map each action
   to the app-layer effect with args threaded. *)

type action =
  | Open_picker of string (* picker surface name *)
  | App_event of string (* AppEvent variant name *)
  | Queue_turn of string (* submits a user turn / op *)
  | Toggle of string
  | Switch_session of string
  | Show_info of string
  | Exit_app
  | Debug_only_action of string

(* variant -> action, in Codex_slash.all order. *)
let action_of_variant = function
  | "Model" -> Open_picker "model"
  | "Presets" -> Open_picker "presets"
  | "Daybreak" -> Toggle "daybreak"
  | "Ide" -> Toggle "ide-context"
  | "Permissions" -> Open_picker "permissions"
  | "Keymap" -> Open_picker "keymap"
  | "Vim" -> Toggle "vim-mode"
  | "ElevateSandbox" -> App_event "BeginWindowsSandboxElevatedSetup"
  | "Experimental" -> Open_picker "experimental-features"
  | "AutoReview" -> App_event "ApproveRecentAutoReviewDenial"
  | "Memories" -> Open_picker "memories"
  | "Skills" -> Open_picker "skills"
  | "Import" -> Open_picker "external-agent-config-migration"
  | "Hooks" -> Open_picker "hooks"
  | "Review" -> Queue_turn "review"
  | "Rename" -> Open_picker "rename-thread"
  | "New" -> Switch_session "new"
  | "Archive" -> App_event "ArchiveCurrentThread"
  | "Delete" -> App_event "DeleteCurrentThread"
  | "Resume" -> Open_picker "resume"
  | "Fork" -> Switch_session "fork"
  | "Worktree" -> Switch_session "worktree"
  | "App" -> App_event "OpenDesktopThread"
  | "Init" -> Queue_turn "init"
  | "Compact" -> Queue_turn "compact"
  | "Config" -> Open_picker "config"
  | "Recap" -> Queue_turn "recap"
  | "Plan" -> Toggle "plan-mode"
  | "Voice" -> Toggle "voice"
  | "Goal" -> Open_picker "goal"
  | "Persistent" -> Toggle "persistent-mode"
  | "Agents" -> App_event "OpenAgentsOverview"
  | "Dot" -> App_event "Dot"
  | "Side" | "Btw" -> Switch_session "side"
  | "Copy" -> Open_picker "copy"
  | "Export" -> App_event "ExportTranscript"
  | "Raw" -> Toggle "raw-output"
  | "Tui" -> Open_picker "tui-mode"
  | "Diff" -> App_event "OpenDiff"
  | "Mention" -> Open_picker "file-mention"
  | "Status" -> Show_info "status"
  | "Daemon" -> App_event "OpenDaemonMenu"
  | "Rc" -> App_event "RemoteControl"
  | "Warnings" -> App_event "OpenWarnings"
  | "Cd" -> App_event "ChangeWorkingDirectory"
  | "Pwd" -> Show_info "pwd"
  | "Usage" -> Open_picker "usage"
  | "DebugConfig" -> Show_info "debug-config"
  | "Title" -> Open_picker "terminal-title"
  | "Statusline" -> Open_picker "statusline"
  | "Theme" -> Open_picker "theme"
  | "Pets" -> Open_picker "pets"
  | "Mcp" -> Show_info "mcp"
  | "Apps" -> Open_picker "apps"
  | "Plugins" -> Open_picker "plugins"
  | "Logout" -> App_event "Logout"
  | "Quit" | "Exit" -> Exit_app
  | "Feedback" -> Open_picker "feedback"
  | "Rollout" -> Debug_only_action "rollout-path"
  | "Ps" -> Show_info "background-terminals"
  | "Stop" -> Queue_turn "stop-background-terminals"
  | "Clear" -> Switch_session "clear"
  | "TestApproval" -> Debug_only_action "test-approval"
  | "MultiAgents" -> Open_picker "subagents"
  | "MemoryDrop" -> Debug_only_action "debug-m-drop"
  | "MemoryUpdate" -> Debug_only_action "debug-m-update"
  | other -> Show_info other

type context = {
  task_running : bool;
  side_conversation : bool;
  disconnected : bool;
  thread_unavailable : bool;
  persistent_mode_available : bool;
  pets_enabled : bool;
}

let default_context =
  { task_running = false; side_conversation = false;
    disconnected = false; thread_unavailable = false;
    persistent_mode_available = true; pets_enabled = true }

type decision =
  | Dispatch of action
  | Queue_until_idle of action (* during_task = Queue *)
  | Rejected of string (* reason tag, wording at wiring *)

(* Gating transcribed from slash_dispatch.rs checks +
   slash_command.rs availability predicates. *)
let decide ctx (cmd : Codex_slash.command) =
  if ctx.side_conversation && not cmd.available_in_side_conversation then
    Rejected "not-available-in-side-conversation"
  else if ctx.disconnected && not cmd.available_when_disconnected then
    Rejected "not-available-when-disconnected"
  else if ctx.thread_unavailable
          && not cmd.available_when_thread_unavailable
  then Rejected "thread-unavailable"
  else if cmd.variant = "Goal" && not ctx.persistent_mode_available then
    Rejected "persistent-mode-unavailable"
  else if cmd.variant = "Pets" && not ctx.pets_enabled then
    Rejected "pets-disabled"
  else if cmd.variant = "Resume" && ctx.task_running then
    Rejected "resume-while-running"
  else
    let action = action_of_variant cmd.variant in
    if ctx.task_running then
      match cmd.during_task with
      | Codex_slash.Run -> Dispatch action
      | Codex_slash.Queue -> Queue_until_idle action
      | Codex_slash.Disable -> Rejected "disabled-during-task"
    else Dispatch action

(* Every command in the table must classify; selftest pins
   the count at 68 and no fallthrough Show_info of variant
   name except none. *)
let all_actions =
  List.map
    (fun (c : Codex_slash.command) -> (c, action_of_variant c.variant))
    Codex_slash.all

(* --- execution mapping (handler bodies reduced to the
   effect the app/chatwidget layer performs; args are
   threaded through for with-args dispatch) --- *)
type effect =
  | Open_surface of string * string (* surface, args *)
  | Send_app_event of string * string
  | Submit_turn of string (* prompt/op text *)
  | Toggle_state of string
  | Switch_to of string * string
  | Show_message of string
  | Quit
  | Noop_debug of string

let execute (cmd : Codex_slash.command) ~args =
  match action_of_variant cmd.variant with
  | Open_picker surface -> Open_surface (surface, args)
  | App_event name -> Send_app_event (name, args)
  | Queue_turn _op ->
      Submit_turn
        (if args = "" then "/" ^ cmd.command
         else "/" ^ cmd.command ^ " " ^ args)
  | Toggle name -> Toggle_state name
  | Switch_session kind -> Switch_to (kind, args)
  | Show_info what -> Show_message what
  | Exit_app -> Quit
  | Debug_only_action name -> Noop_debug name

let execute_decision ctx cmd ~args =
  match decide ctx cmd with
  | Dispatch _ -> `Run (execute cmd ~args)
  | Queue_until_idle _ -> `Queue (execute cmd ~args)
  | Rejected reason -> `Rejected reason
