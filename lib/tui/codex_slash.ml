(* Transcribed from upstream codex-rs/tui/src/slash_command.rs
   (HEAD 52baeae): SlashCommand enum in presentation order
   ("DO NOT ALPHA-SORT! Enum order is presentation order in the
   popup"), description(), supports_inline_args(),
   available_in_side_conversation(), switches_session(),
   available_when_disconnected(),
   available_when_thread_unavailable(), during_task()
   (Run/Queue/Disable), is_visible().
   Table below was machine-extracted from that file; do not
   hand-sort. 68 variants at this baseline (plan said 66;
   App/Rollout/TestApproval are visibility-gated, see
   [visibility]). Usage description: upstream returns
   "use a usage limit reset" when member_usage_hidden();
   the default string is stored here.
   ococ reuse: none needed (pure table); popup rendering will
   reuse lib/tui_dialog.ml select mechanism at wiring time. *)

type during_task = Run | Queue | Disable

type visibility =
  | Always
  | Not_android (* Copy: !cfg!(target_os = "android") *)
  | Macos_or_windows (* App *)
  | Debug_only (* Rollout, TestApproval: cfg!(debug_assertions) *)

type command = {
  variant : string; (* upstream Rust variant name *)
  command : string; (* canonical name, no leading '/' *)
  aliases : string list; (* extra strum serialize names *)
  description : string;
  supports_inline_args : bool;
  available_in_side_conversation : bool;
  switches_session : bool;
  available_when_disconnected : bool;
  available_when_thread_unavailable : bool;
  during_task : during_task;
  visibility : visibility;
}

let all : command list =
  [
  { variant = "Model"; command = "model"; aliases = []; description = "choose what model and reasoning effort to use"; supports_inline_args = true; available_in_side_conversation = false; switches_session = false; available_when_disconnected = false; available_when_thread_unavailable = false; during_task = Run; visibility = Always };
  { variant = "Presets"; command = "presets"; aliases = []; description = "run or save reusable prompts and slash commands"; supports_inline_args = false; available_in_side_conversation = false; switches_session = false; available_when_disconnected = false; available_when_thread_unavailable = false; during_task = Run; visibility = Always };
  { variant = "Daybreak"; command = "daybreak"; aliases = []; description = "turn Daybreak on or off"; supports_inline_args = false; available_in_side_conversation = false; switches_session = false; available_when_disconnected = false; available_when_thread_unavailable = false; during_task = Run; visibility = Always };
  { variant = "Ide"; command = "ide"; aliases = []; description = "include current selection, open files, and other context from your IDE"; supports_inline_args = true; available_in_side_conversation = true; switches_session = false; available_when_disconnected = false; available_when_thread_unavailable = false; during_task = Run; visibility = Always };
  { variant = "Permissions"; command = "permissions"; aliases = []; description = "choose what Codex is allowed to do"; supports_inline_args = true; available_in_side_conversation = false; switches_session = false; available_when_disconnected = false; available_when_thread_unavailable = false; during_task = Run; visibility = Always };
  { variant = "Keymap"; command = "keymap"; aliases = []; description = "remap TUI shortcuts"; supports_inline_args = true; available_in_side_conversation = false; switches_session = false; available_when_disconnected = false; available_when_thread_unavailable = false; during_task = Run; visibility = Always };
  { variant = "Vim"; command = "vim"; aliases = []; description = "toggle Vim mode for the composer"; supports_inline_args = false; available_in_side_conversation = false; switches_session = false; available_when_disconnected = false; available_when_thread_unavailable = false; during_task = Run; visibility = Always };
  { variant = "ElevateSandbox"; command = "setup-default-sandbox"; aliases = []; description = "set up elevated agent sandbox"; supports_inline_args = false; available_in_side_conversation = false; switches_session = false; available_when_disconnected = false; available_when_thread_unavailable = false; during_task = Disable; visibility = Always };
  { variant = "Experimental"; command = "experimental"; aliases = []; description = "toggle experimental features"; supports_inline_args = false; available_in_side_conversation = false; switches_session = false; available_when_disconnected = false; available_when_thread_unavailable = false; during_task = Run; visibility = Always };
  { variant = "AutoReview"; command = "approve"; aliases = []; description = "approve one retry of a recent auto-review denial"; supports_inline_args = false; available_in_side_conversation = false; switches_session = false; available_when_disconnected = false; available_when_thread_unavailable = false; during_task = Run; visibility = Always };
  { variant = "Memories"; command = "memories"; aliases = []; description = "configure memory use and generation"; supports_inline_args = false; available_in_side_conversation = false; switches_session = false; available_when_disconnected = false; available_when_thread_unavailable = false; during_task = Run; visibility = Always };
  { variant = "Skills"; command = "skills"; aliases = []; description = "use skills to improve how Codex performs specific tasks"; supports_inline_args = false; available_in_side_conversation = false; switches_session = false; available_when_disconnected = false; available_when_thread_unavailable = false; during_task = Run; visibility = Always };
  { variant = "Import"; command = "import"; aliases = []; description = "import setup, this project, and recent chats from Claude Code"; supports_inline_args = false; available_in_side_conversation = false; switches_session = false; available_when_disconnected = false; available_when_thread_unavailable = false; during_task = Disable; visibility = Always };
  { variant = "Hooks"; command = "hooks"; aliases = []; description = "view and manage lifecycle hooks"; supports_inline_args = false; available_in_side_conversation = false; switches_session = false; available_when_disconnected = false; available_when_thread_unavailable = false; during_task = Run; visibility = Always };
  { variant = "Review"; command = "review"; aliases = []; description = "review my current changes and find issues"; supports_inline_args = true; available_in_side_conversation = false; switches_session = false; available_when_disconnected = false; available_when_thread_unavailable = false; during_task = Queue; visibility = Always };
  { variant = "Rename"; command = "rename"; aliases = []; description = "rename the current thread"; supports_inline_args = true; available_in_side_conversation = true; switches_session = false; available_when_disconnected = false; available_when_thread_unavailable = false; during_task = Run; visibility = Always };
  { variant = "New"; command = "new"; aliases = []; description = "start a new chat during a conversation"; supports_inline_args = true; available_in_side_conversation = false; switches_session = true; available_when_disconnected = false; available_when_thread_unavailable = true; during_task = Run; visibility = Always };
  { variant = "Archive"; command = "archive"; aliases = []; description = "archive this session"; supports_inline_args = false; available_in_side_conversation = true; switches_session = false; available_when_disconnected = false; available_when_thread_unavailable = false; during_task = Run; visibility = Always };
  { variant = "Delete"; command = "delete"; aliases = []; description = "permanently delete this session"; supports_inline_args = false; available_in_side_conversation = false; switches_session = false; available_when_disconnected = false; available_when_thread_unavailable = false; during_task = Run; visibility = Always };
  { variant = "Resume"; command = "resume"; aliases = []; description = "resume a saved chat"; supports_inline_args = true; available_in_side_conversation = false; switches_session = true; available_when_disconnected = false; available_when_thread_unavailable = true; during_task = Run; visibility = Always };
  { variant = "Fork"; command = "fork"; aliases = []; description = "fork the current chat"; supports_inline_args = true; available_in_side_conversation = false; switches_session = true; available_when_disconnected = false; available_when_thread_unavailable = false; during_task = Run; visibility = Always };
  { variant = "Worktree"; command = "worktree"; aliases = []; description = "start or continue a conversation in a new worktree"; supports_inline_args = false; available_in_side_conversation = false; switches_session = false; available_when_disconnected = false; available_when_thread_unavailable = false; during_task = Disable; visibility = Always };
  { variant = "App"; command = "app"; aliases = []; description = "continue this session in the Desktop app"; supports_inline_args = false; available_in_side_conversation = false; switches_session = false; available_when_disconnected = false; available_when_thread_unavailable = false; during_task = Run; visibility = Macos_or_windows };
  { variant = "Init"; command = "init"; aliases = []; description = "create an AGENTS.md file with instructions for Codex"; supports_inline_args = false; available_in_side_conversation = false; switches_session = false; available_when_disconnected = false; available_when_thread_unavailable = false; during_task = Queue; visibility = Always };
  { variant = "Compact"; command = "compact"; aliases = []; description = "summarize conversation to prevent hitting the context limit"; supports_inline_args = false; available_in_side_conversation = false; switches_session = false; available_when_disconnected = false; available_when_thread_unavailable = false; during_task = Queue; visibility = Always };
  { variant = "Config"; command = "config"; aliases = []; description = "configure Codex preferences"; supports_inline_args = false; available_in_side_conversation = false; switches_session = false; available_when_disconnected = true; available_when_thread_unavailable = false; during_task = Run; visibility = Always };
  { variant = "Recap"; command = "recap"; aliases = []; description = "summarize the current conversation now"; supports_inline_args = false; available_in_side_conversation = false; switches_session = false; available_when_disconnected = false; available_when_thread_unavailable = false; during_task = Run; visibility = Always };
  { variant = "Plan"; command = "plan"; aliases = []; description = "switch to Plan mode"; supports_inline_args = true; available_in_side_conversation = false; switches_session = false; available_when_disconnected = false; available_when_thread_unavailable = false; during_task = Queue; visibility = Always };
  { variant = "Voice"; command = "voice"; aliases = []; description = "start or stop voice; use /voice settings to choose a voice"; supports_inline_args = true; available_in_side_conversation = false; switches_session = false; available_when_disconnected = false; available_when_thread_unavailable = false; during_task = Run; visibility = Always };
  { variant = "Goal"; command = "goal"; aliases = []; description = "set or view the goal for a long-running task"; supports_inline_args = true; available_in_side_conversation = false; switches_session = false; available_when_disconnected = false; available_when_thread_unavailable = false; during_task = Run; visibility = Always };
  { variant = "Persistent"; command = "persistent"; aliases = []; description = "enable persistent mode"; supports_inline_args = false; available_in_side_conversation = false; switches_session = false; available_when_disconnected = false; available_when_thread_unavailable = false; during_task = Run; visibility = Always };
  { variant = "Agents"; command = "agents"; aliases = []; description = "open the agent command center"; supports_inline_args = false; available_in_side_conversation = true; switches_session = false; available_when_disconnected = false; available_when_thread_unavailable = true; during_task = Run; visibility = Always };
  { variant = "Dot"; command = "dot"; aliases = []; description = "open your Dot conversation"; supports_inline_args = false; available_in_side_conversation = true; switches_session = false; available_when_disconnected = false; available_when_thread_unavailable = true; during_task = Run; visibility = Always };
  { variant = "Side"; command = "side"; aliases = []; description = "start a side conversation"; supports_inline_args = true; available_in_side_conversation = false; switches_session = false; available_when_disconnected = false; available_when_thread_unavailable = false; during_task = Run; visibility = Always };
  { variant = "Btw"; command = "btw"; aliases = []; description = "start a side conversation"; supports_inline_args = true; available_in_side_conversation = false; switches_session = false; available_when_disconnected = false; available_when_thread_unavailable = false; during_task = Run; visibility = Always };
  { variant = "Copy"; command = "copy"; aliases = []; description = "copy the last response or part of it"; supports_inline_args = false; available_in_side_conversation = true; switches_session = false; available_when_disconnected = false; available_when_thread_unavailable = true; during_task = Run; visibility = Not_android };
  { variant = "Export"; command = "export"; aliases = []; description = "export the conversation as markdown"; supports_inline_args = true; available_in_side_conversation = true; switches_session = false; available_when_disconnected = false; available_when_thread_unavailable = false; during_task = Run; visibility = Always };
  { variant = "Raw"; command = "raw"; aliases = []; description = "toggle raw scrollback mode for copy-friendly terminal selection"; supports_inline_args = true; available_in_side_conversation = true; switches_session = false; available_when_disconnected = false; available_when_thread_unavailable = true; during_task = Run; visibility = Always };
  { variant = "Tui"; command = "tui"; aliases = []; description = "choose the TUI mode for the next launch"; supports_inline_args = false; available_in_side_conversation = false; switches_session = false; available_when_disconnected = false; available_when_thread_unavailable = false; during_task = Run; visibility = Always };
  { variant = "Diff"; command = "diff"; aliases = []; description = "show git diff (including untracked files)"; supports_inline_args = false; available_in_side_conversation = true; switches_session = false; available_when_disconnected = false; available_when_thread_unavailable = false; during_task = Run; visibility = Always };
  { variant = "Mention"; command = "mention"; aliases = []; description = "mention a file"; supports_inline_args = false; available_in_side_conversation = true; switches_session = false; available_when_disconnected = false; available_when_thread_unavailable = false; during_task = Run; visibility = Always };
  { variant = "Status"; command = "status"; aliases = []; description = "show current session configuration and token usage"; supports_inline_args = false; available_in_side_conversation = true; switches_session = false; available_when_disconnected = false; available_when_thread_unavailable = true; during_task = Run; visibility = Always };
  { variant = "Daemon"; command = "daemon"; aliases = []; description = "Manage the local background server"; supports_inline_args = false; available_in_side_conversation = true; switches_session = false; available_when_disconnected = false; available_when_thread_unavailable = false; during_task = Run; visibility = Always };
  { variant = "Rc"; command = "rc"; aliases = ["remote"]; description = "manage remote control for the local background server"; supports_inline_args = true; available_in_side_conversation = true; switches_session = false; available_when_disconnected = true; available_when_thread_unavailable = true; during_task = Run; visibility = Always };
  { variant = "Warnings"; command = "warnings"; aliases = []; description = "view retained warnings and diagnostic details"; supports_inline_args = false; available_in_side_conversation = true; switches_session = false; available_when_disconnected = true; available_when_thread_unavailable = true; during_task = Run; visibility = Always };
  { variant = "Cd"; command = "cd"; aliases = []; description = "change the current working directory"; supports_inline_args = true; available_in_side_conversation = false; switches_session = false; available_when_disconnected = false; available_when_thread_unavailable = false; during_task = Disable; visibility = Always };
  { variant = "Pwd"; command = "pwd"; aliases = ["cwd"]; description = "show the current working directory"; supports_inline_args = true; available_in_side_conversation = true; switches_session = false; available_when_disconnected = false; available_when_thread_unavailable = true; during_task = Run; visibility = Always };
  { variant = "Usage"; command = "usage"; aliases = []; description = "use a usage limit reset"; supports_inline_args = true; available_in_side_conversation = true; switches_session = false; available_when_disconnected = false; available_when_thread_unavailable = false; during_task = Run; visibility = Always };
  { variant = "DebugConfig"; command = "debug-config"; aliases = []; description = "show config layers and requirement sources for debugging"; supports_inline_args = false; available_in_side_conversation = false; switches_session = false; available_when_disconnected = false; available_when_thread_unavailable = true; during_task = Run; visibility = Always };
  { variant = "Title"; command = "title"; aliases = []; description = "configure which items appear in the terminal title"; supports_inline_args = true; available_in_side_conversation = false; switches_session = false; available_when_disconnected = false; available_when_thread_unavailable = false; during_task = Run; visibility = Always };
  { variant = "Statusline"; command = "statusline"; aliases = []; description = "configure which items appear in the status line"; supports_inline_args = true; available_in_side_conversation = false; switches_session = false; available_when_disconnected = false; available_when_thread_unavailable = false; during_task = Run; visibility = Always };
  { variant = "Theme"; command = "theme"; aliases = []; description = "choose a syntax highlighting theme"; supports_inline_args = false; available_in_side_conversation = false; switches_session = false; available_when_disconnected = false; available_when_thread_unavailable = false; during_task = Run; visibility = Always };
  { variant = "Pets"; command = "pets"; aliases = ["pet"]; description = "choose or hide the terminal pet"; supports_inline_args = true; available_in_side_conversation = false; switches_session = false; available_when_disconnected = false; available_when_thread_unavailable = false; during_task = Run; visibility = Always };
  { variant = "Mcp"; command = "mcp"; aliases = []; description = "list MCP tools; /mcp verbose or /mcp login <name> [--environment <id>]"; supports_inline_args = true; available_in_side_conversation = false; switches_session = false; available_when_disconnected = false; available_when_thread_unavailable = false; during_task = Run; visibility = Always };
  { variant = "Apps"; command = "apps"; aliases = []; description = "manage apps"; supports_inline_args = false; available_in_side_conversation = false; switches_session = false; available_when_disconnected = false; available_when_thread_unavailable = false; during_task = Run; visibility = Always };
  { variant = "Plugins"; command = "plugins"; aliases = []; description = "browse plugins"; supports_inline_args = false; available_in_side_conversation = false; switches_session = false; available_when_disconnected = false; available_when_thread_unavailable = false; during_task = Run; visibility = Always };
  { variant = "Logout"; command = "logout"; aliases = []; description = "log out of Codex"; supports_inline_args = false; available_in_side_conversation = false; switches_session = false; available_when_disconnected = false; available_when_thread_unavailable = false; during_task = Run; visibility = Always };
  { variant = "Quit"; command = "quit"; aliases = []; description = "exit Codex"; supports_inline_args = false; available_in_side_conversation = false; switches_session = false; available_when_disconnected = true; available_when_thread_unavailable = true; during_task = Run; visibility = Always };
  { variant = "Exit"; command = "exit"; aliases = []; description = "exit Codex"; supports_inline_args = false; available_in_side_conversation = false; switches_session = false; available_when_disconnected = true; available_when_thread_unavailable = true; during_task = Run; visibility = Always };
  { variant = "Feedback"; command = "feedback"; aliases = []; description = "send logs to maintainers or save a ZIP"; supports_inline_args = false; available_in_side_conversation = false; switches_session = false; available_when_disconnected = true; available_when_thread_unavailable = false; during_task = Run; visibility = Always };
  { variant = "Rollout"; command = "rollout"; aliases = []; description = "print the rollout file path"; supports_inline_args = false; available_in_side_conversation = false; switches_session = false; available_when_disconnected = false; available_when_thread_unavailable = true; during_task = Run; visibility = Debug_only };
  { variant = "Ps"; command = "ps"; aliases = []; description = "list background terminals"; supports_inline_args = false; available_in_side_conversation = false; switches_session = false; available_when_disconnected = false; available_when_thread_unavailable = false; during_task = Run; visibility = Always };
  { variant = "Stop"; command = "stop"; aliases = ["clean"]; description = "stop all background terminals"; supports_inline_args = false; available_in_side_conversation = false; switches_session = false; available_when_disconnected = false; available_when_thread_unavailable = false; during_task = Run; visibility = Always };
  { variant = "Clear"; command = "clear"; aliases = []; description = "clear the terminal and start a new chat"; supports_inline_args = true; available_in_side_conversation = false; switches_session = true; available_when_disconnected = false; available_when_thread_unavailable = true; during_task = Run; visibility = Always };
  { variant = "TestApproval"; command = "test-approval"; aliases = []; description = "test approval request"; supports_inline_args = false; available_in_side_conversation = false; switches_session = false; available_when_disconnected = false; available_when_thread_unavailable = false; during_task = Run; visibility = Debug_only };
  { variant = "MultiAgents"; command = "subagents"; aliases = []; description = "switch between this session's subagents"; supports_inline_args = false; available_in_side_conversation = false; switches_session = false; available_when_disconnected = false; available_when_thread_unavailable = true; during_task = Run; visibility = Always };
  { variant = "MemoryDrop"; command = "debug-m-drop"; aliases = []; description = "DO NOT USE"; supports_inline_args = false; available_in_side_conversation = false; switches_session = false; available_when_disconnected = false; available_when_thread_unavailable = false; during_task = Disable; visibility = Always };
  { variant = "MemoryUpdate"; command = "debug-m-update"; aliases = []; description = "DO NOT USE"; supports_inline_args = false; available_in_side_conversation = false; switches_session = false; available_when_disconnected = false; available_when_thread_unavailable = false; during_task = Disable; visibility = Always };
  ]

(* built_in_slash_commands(): visible commands in enum order.
   [debug] mirrors cfg!(debug_assertions); Linux assumed
   (Copy visible, App hidden). *)
let built_in ?(debug = false) () =
  List.filter
    (fun c ->
      match c.visibility with
      | Always | Not_android -> true
      | Macos_or_windows -> false
      | Debug_only -> debug)
    all

let available_during_task c = c.during_task <> Disable
let queues_during_task c = c.during_task = Queue

(* requires_dispatch_validation() *)
let requires_dispatch_validation c =
  c.switches_session || queues_during_task c

(* FromStr: canonical name or alias. *)
let of_string name =
  List.find_opt
    (fun c -> c.command = name || List.mem name c.aliases)
    all

type parsed =
  | Bare of command
  | With_args of command * string
  | Unknown of string
  | Not_a_command

(* Composer slash parsing (bottom_pane/chat_composer.rs
   InputResult::Command / CommandWithArgs): input must start
   with '/' at position 0; first whitespace-delimited token is
   the name; remainder trimmed (Rust str::trim, Unicode
   White_Space) is args. Commands without
   inline-args support still parse, caller decides (upstream
   dispatch rejects/ignores args per command). *)
let parse_input text =
  let n = String.length text in
  if n = 0 || text.[0] <> '/' then Not_a_command
  else
    let rest = String.sub text 1 (n - 1) in
    let name, args =
      match String.index_opt rest ' ' with
      | None -> (rest, "")
      | Some i ->
          ( String.sub rest 0 i,
            Codex_markdown_table_render.trim_whitespace
              (String.sub rest (i + 1) (String.length rest - i - 1))
          )
    in
    if name = "" then Not_a_command
    else
      match of_string name with
      | None -> Unknown name
      | Some c -> if args = "" then Bare c else With_args (c, args)

(* Popup filtering (bottom_pane/command_popup.rs filtered() +
   slash_commands.rs commands_for_popup()): debug* commands and
   Apps never appear in the popup; with an empty filter the
   alias commands Quit (of Exit) and Btw (of Side) are hidden
   so each action appears once, otherwise exact matches come
   first, then prefix matches, presentation order preserved
   within each tier.  Fuzzy/ranked matching:
   Codex_mentions.slash_entries.  Skill/preset entries:
   popup_entries below. *)
let filter_prefix ?debug prefix =
  let popup_commands =
    List.filter
      (fun c ->
        c.variant <> "Apps"
        && not
             (String.length c.command >= 5
             && String.sub c.command 0 5 = "debug"))
      (built_in ?debug ())
  in
  if prefix = "" then
    List.filter
      (fun c -> c.variant <> "Quit" && c.variant <> "Btw")
      popup_commands
  else
    let exact, rest =
      List.partition (fun c -> c.command = prefix) popup_commands
    in
    exact
    @ List.filter
        (fun c ->
          let n = String.length prefix in
          String.length c.command > n
          && String.sub c.command 0 n = prefix)
        rest

(* Skill/preset popup entries (slash_commands.rs
   CommandItem::Skill / preset rows): merged after
   built-ins in the command popup, filtered by prefix. *)
type popup_entry =
  | Builtin of command
  | Skill_entry of { name : string; description : string }
  | Preset_entry of { name : string; description : string }

let popup_entry_name = function
  | Builtin c -> c.command
  | Skill_entry { name; _ } | Preset_entry { name; _ } -> name

let popup_entry_description = function
  | Builtin c -> c.description
  | Skill_entry { description; _ } | Preset_entry { description; _ } ->
      description

let popup_entries ?debug ~skills ~presets prefix =
  let has_prefix name =
    String.length name >= String.length prefix
    && String.sub name 0 (String.length prefix) = prefix
  in
  List.map (fun c -> Builtin c) (filter_prefix ?debug prefix)
  @ List.filter_map
      (fun (name, description) ->
        if has_prefix name then Some (Skill_entry { name; description })
        else None)
      skills
  @ List.filter_map
      (fun (name, description) ->
        if has_prefix name then Some (Preset_entry { name; description })
        else None)
      presets
