(* Command/flag definition tables transcribed verbatim from upstream
   (baseline 52baeae) derive definitions:

   - MultitoolCli / Subcommand enum ... codex-rs/cli/src/main.rs
   - SharedCliOptions .................. codex-rs/utils/cli/src/shared_options.rs
   - CliConfigOverrides (-c/--config) .. codex-rs/utils/cli/src/config_override.rs
   - CloudOptions ...................... codex-rs/utils/cli/src/cloud_options.rs
   - SandboxModeCliArg ................. codex-rs/utils/cli/src/sandbox_mode_cli_arg.rs
   - ApprovalModeCliArg ................ codex-rs/utils/cli/src/approval_mode_cli_arg.rs
   - TuiCli ............................ codex-rs/tui/src/cli.rs
   - exec Cli / Command / ResumeArgs /
     ForkArgs / ReviewArgs / Color ..... codex-rs/exec/src/cli.rs
   - PromptOptions / ExecLaunchFlags ... codex-rs/exec/src/launch_flags.rs
   - ConversationOptions etc. .......... codex-rs/exec/src/conversation_options.rs
   - DoctorCommand ..................... codex-rs/cli/src/doctor.rs
   - QueueCommand ...................... codex-rs/cli/src/queue_cmd.rs
   - LinuxSandboxCommand ............... codex-rs/cli/src/lib.rs
   - MigrateRolloutsCommand ............ codex-rs/cli/src/migrate_rollouts.rs
   - MigrateNfsDbCommand ............... codex-rs/cli/src/migrate_nfs_db.rs
   - responses-api-proxy Args .......... codex-rs/responses-api-proxy/src/lib.rs

   Command order, names, visible alias and hidden flags match the
   existing skeleton table in occx/lib/codex_cli.ml (read-only
   reference; integration wiring is the coordinator's).

   Second pass (2026-12-23): flag tables for mcp / plugin (+marketplace)
   / remote-control / exec-server / tcp-tunnel / git-credential /
   execpolicy check / app-server flatten groups / sandbox uninstall
   transcribed from the upstream files noted at each definition.
   ArgGroup transport (mcp add) and required_unless_present
   (tcp-tunnel) are engine-supported (codex_clap arg_groups /
   required_unless).  Remaining approximations are recorded in
   occx/lib/cli/COVERAGE.md. *)

open Codex_clap

(* ---- shared building blocks ---- *)

(* codex-rs/utils/cli/src/config_override.rs CliConfigOverrides *)
let config_arg =
  arg ~id:"raw_overrides" ~kind:Append ~short:'c' ~long:"config"
    ~value_name:"key=value" ~global_:true ~display_order:0
    ~help:"Deprecated. Override a legacy configuration key."
    ~long_help:
      "Deprecated. Override a legacy configuration key.\n\n\
       Prefer a dedicated flag or set the key in `config.toml`. Use dotted \
       paths for nested keys. Values are parsed as TOML or, if parsing \
       fails, as literal strings."
    ()

(* codex-rs/cli/src/main.rs FeatureToggles *)
let enable_arg =
  arg ~id:"enable" ~kind:Append ~long:"enable" ~value_name:"FEATURE"
    ~global_:true ~display_order:10 ~help:"Enable a feature (repeatable)." ()

let disable_arg =
  arg ~id:"disable" ~kind:Append ~long:"disable" ~value_name:"FEATURE"
    ~global_:true ~display_order:20 ~help:"Disable a feature (repeatable)." ()

let global_args = [ config_arg; enable_arg; disable_arg ]

(* SessionArchiveConfigOverrides / queue_cmd flatten
   CliConfigOverrides at the end of their own struct, so -c
   renders near the end of those help pages instead of first;
   the local arg shadows the inherited global by id. *)
let trailing_config_arg ~display_order =
  { config_arg with global_ = false; display_order = Some display_order }

(* codex-rs/cli/src/main.rs InteractiveRemoteOptions *)
let remote_args =
  [
    value ~id:"remote" ~long:"remote" ~value_name:"ADDR"
      ~help:"Connect the TUI to a remote app server endpoint."
      ~long_help:
        "Connect the TUI to a remote app server endpoint.\n\n\
         Accepted forms: `ws://host:port`, `wss://host:port`, `unix://`, or \
         `unix://PATH`."
      ();
    value ~id:"remote_auth_token_env" ~long:"remote-auth-token-env"
      ~value_name:"ENV_VAR"
      ~help:
        "Name of the environment variable containing the bearer token to \
         send to a remote app server websocket."
      ();
  ]

(* codex-rs/utils/cli/src/cloud_options.rs CloudOptions *)
let cloud_args =
  [
    flag ~id:"cloud" ~long:"cloud" ~help:"Open the session on Codex Cloud." ();
    value ~id:"cloud_env" ~long:"env" ~value_name:"ENV_ID"
      ~help:"Use this saved Cloud environment when starting a thread with --cloud."
      ();
  ]

let strict_config_arg =
  flag ~id:"strict_config" ~long:"strict-config"
    ~help:
      "Error out when config.toml contains fields that are not recognized by \
       this version of Codex."
    ()

(* codex-rs/utils/cli/src/shared_options.rs SharedCliOptions.
   [tui] applies tui/src/cli.rs mark_tui_args (approve-for-me help text
   and approval_policy conflicts); [hide_worktree] applies the
   resume/fork mut_arg("worktree", hide) in cli/src/main.rs. *)
let shared_args ?(tui = false) ?(hide_worktree = false) () =
  [
    arg ~id:"images" ~kind:Multi ~long:"image" ~short:'i' ~value_name:"FILE"
      ~value_parser:Path_buf
      ~help:"Optional image(s) to attach to the initial prompt." ();
    value ~id:"model" ~long:"model" ~short:'m' ~value_name:"MODEL"
      ~help:"Model the agent should use." ();
    flag ~id:"oss" ~long:"oss" ~help:"Use open-source provider." ();
    value ~id:"oss_provider" ~long:"local-provider"
      ~value_name:"OSS_PROVIDER"
      ~help:"Specify which local provider to use (lmstudio or ollama)."
      ~long_help:
        "Specify which local provider to use (lmstudio or ollama). If not \
         specified with --oss, will use config default or show selection."
      ();
    value ~id:"config_profile_v2" ~long:"profile" ~short:'p'
      ~value_name:"CONFIG_PROFILE_V2" ~value_parser:Profile_v2_name
      ~help:"Layer $CODEX_HOME/<name>.config.toml on top of the base user config."
      ();
    value ~id:"sandbox_mode" ~long:"sandbox" ~short:'s'
      ~value_name:"SANDBOX_MODE"
      ~possible_values:[ "read-only"; "workspace-write"; "danger-full-access" ]
      ~help:
        "Select the sandbox policy to use when executing model-generated \
         shell commands."
      ();
    flag ~id:"auto_review" ~long:"approve-for-me" ~aliases:[ "not-so-yolo" ]
      ~conflicts_with:
        ([ "sandbox_mode"; "dangerously_bypass_approvals_and_sandbox" ]
        @ if tui then [ "approval_policy" ] else [])
      ~help:
        (if tui then
           "Route approval requests through automatic review using the \
            workspace-write sandbox. Applies to the initial conversation \
            only. With `codex agents`, applies throughout the session."
         else
           "Route approval requests through automatic review using the \
            workspace-write sandbox.")
      ();
    flag ~id:"dangerously_bypass_approvals_and_sandbox"
      ~long:"dangerously-bypass-approvals-and-sandbox" ~aliases:[ "yolo" ]
      ~conflicts_with:(if tui then [ "approval_policy" ] else [])
      ~help:"Skip all confirmation prompts and execute commands without sandboxing."
      ~long_help:
        "Skip all confirmation prompts and execute commands without \
         sandboxing. EXTREMELY DANGEROUS. Intended solely for running in \
         environments that are externally sandboxed."
      ();
    flag ~id:"bypass_hook_trust" ~long:"dangerously-bypass-hook-trust"
      ~help:"Run enabled hooks without requiring persisted hook trust for this invocation."
      ~long_help:
        "Run enabled hooks without requiring persisted hook trust for this \
         invocation. DANGEROUS. Intended only for automation that already \
         vets hook sources."
      ();
    value ~id:"cwd" ~long:"cd" ~short:'C' ~value_name:"DIR"
      ~value_parser:Path_buf
      ~help:"Tell the agent to use the specified directory as its working root."
      ();
    flag ~id:"worktree" ~long:"worktree" ~hidden:hide_worktree
      ~help:"Run the session in a new managed Git worktree." ();
    arg ~id:"add_dir" ~kind:Append ~long:"add-dir" ~value_name:"DIR"
      ~value_parser:Path_buf
      ~value_hint:Hint_dir_path (* shared_options.rs value_hint = DirPath *)
      ~help:
        "Additional directories that should be writable alongside the \
         primary workspace."
      ();
  ]

(* codex-rs/tui/src/cli.rs Cli (flattened into MultitoolCli and into
   resume/fork via SessionTuiCli). *)
let tui_args ?(hide_worktree = false) () =
  [ strict_config_arg ] @ cloud_args
  @ shared_args ~tui:true ~hide_worktree ()
  @ [
      value ~id:"approval_policy" ~long:"ask-for-approval" ~short:'a'
        ~value_name:"APPROVAL_POLICY"
        ~possible_values:[ "on-request"; "never" ]
        ~possible_value_help:
          [
            ("on-request", "The model decides when to ask the user for approval");
            ( "never",
              "Never ask for user approval Execution failures are \
               immediately returned to the model" );
          ]
        ~help:
          "Configure when the model requires human approval before executing \
           a command."
        ();
      flag ~id:"web_search" ~long:"search"
        ~help:
          "Enable live web search. When enabled, the native Responses \
           `web_search` tool is available to the model (no per\226\128\145call \
           approval)."
        ();
      flag ~id:"no_alt_screen" ~long:"no-alt-screen"
        ~help:"Disable alternate screen mode"
        ~long_help:
          "Disable alternate screen mode\n\n\
           Runs the TUI in inline mode, preserving terminal scrollback \
           history."
        ();
      flag ~id:"no_daemon" ~long:"no-daemon"
        ~help:
          "Run without the shared background server, even if it is already \
           running."
        ();
    ]

let prompt_positional ~help =
  (* tui/src/cli.rs + exec/src/cli.rs: value_hint = ValueHint::Other *)
  positional ~id:"prompt" ~value_name:"PROMPT" ~value_hint:Hint_other ~help ()

(* SessionTuiCli (cli/src/main.rs): prompt conflicts_with "last" on
   resume/fork so `--last SESSION_ID PROMPT` is rejected while
   `--last PROMPT` stays valid via finalize reinterpretation. *)
let session_prompt_positional ~help =
  positional ~id:"prompt" ~value_name:"PROMPT" ~value_hint:Hint_other
    ~conflicts_with:[ "last" ] ~help ()

(* ---- exec (codex-rs/exec/src/cli.rs + launch_flags.rs +
        conversation_options.rs) ---- *)

let prompt_options_args =
  [
    value ~id:"web_search" ~long:"web-search" ~value_name:"MODE"
      ~possible_values:[ "disabled"; "cached"; "indexed"; "live" ]
      ~help:
        "Select the built-in web search mode for local exec. Full access can \
         promote cached to live."
      ();
    value ~id:"approvals_reviewer" ~long:"approvals-reviewer"
      ~value_name:"APPROVALS_REVIEWER"
      ~possible_values:[ "user"; "auto-review"; "auto_review" ]
      ~help:
        "Choose the reviewer for on-request or granular approvals in local \
         exec. Resume saves it."
      ();
  ]

let memory_args =
  [
    flag ~id:"read_memories" ~long:"read-memories"
      ~overrides_with:[ "read_memories"; "no_read_memories" ]
      ~help:
        "Read saved memories for a new local prompt or review when memories \
         are enabled."
      ();
    flag ~id:"no_read_memories" ~long:"no-read-memories"
      ~overrides_with:[ "read_memories"; "no_read_memories" ]
      ~help:"Skip reading saved memories for a new local prompt or review." ();
  ]

let service_tier_arg =
  value ~id:"service_tier" ~long:"service-tier" ~value_name:"TIER"
    ~value_parser:Non_empty_string
    ~help:
      "Request a service tier for a new local prompt, fork, or review (e.g. \
       fast or flex)."
    ()

let conversation_args =
  [
    value ~id:"reasoning_summary" ~long:"reasoning-summary"
      ~value_name:"REASONING_SUMMARY" ~global_:true
      ~possible_values:[ "auto"; "concise"; "detailed"; "none" ]
      ~help:
        "Set the reasoning summary in local exec and review. On resume, \
         replaces the saved summary."
      ();
    value ~id:"verbosity" ~long:"verbosity" ~value_name:"VERBOSITY"
      ~global_:true ~possible_values:[ "low"; "medium"; "high" ]
      ~help:"Set response detail for supported models in local exec and review."
      ();
    value ~id:"effort" ~long:"effort" ~value_name:"LEVEL" ~global_:true
      ~help:
        "Reasoning effort for the conversation (for example, high). Cloud \
         saves it on the thread."
      ();
  ]

let review_args =
  memory_args @ [ service_tier_arg ]
  @ [
      flag ~id:"uncommitted" ~long:"uncommitted" ~display_order:2
        ~conflicts_with:[ "base"; "commit"; "prompt" ]
        ~help:"Review staged, unstaged, and untracked changes." ();
      value ~id:"base" ~long:"base" ~value_name:"BRANCH" ~display_order:4
        ~conflicts_with:[ "uncommitted"; "commit"; "prompt" ]
        ~help:"Review changes against the given base branch." ();
      value ~id:"commit" ~long:"commit" ~value_name:"SHA" ~display_order:15
        ~conflicts_with:[ "uncommitted"; "base"; "prompt" ]
        ~help:"Review the changes introduced by a commit." ();
      value ~id:"commit_title" ~long:"title" ~value_name:"TITLE" ~display_order:200
        ~requires:[ "commit" ]
        ~help:"Optional commit title to display in the review summary." ();
    ]

let exec_resume_command =
  command ~name:"resume" ~bin_path:"codex exec resume"
    ~usage_group:[ "session_id"; "last"; "all"; "images"; "prompt" ]
    ~about:"Resume a previous session by id or pick the most recent with --last."
    ~args:
      (prompt_options_args
      @ [
          flag ~id:"last" ~long:"last" ~display_order:2
            ~help:
              "Resume the most recent recorded session (newest) without \
               specifying an id."
            ();
          flag ~id:"all" ~long:"all" ~display_order:4
            ~help:"Show all sessions (disables cwd filtering)." ();
          arg ~id:"images" ~kind:Append ~delimiter:true ~long:"image" ~short:'i'
            ~value_name:"FILE"
            ~display_order:25
            ~help:"Optional image(s) to attach to the prompt sent after resuming."
            ();
          (* defer(hide_worktree): parses for the targeted guard
             error, hidden in help; shadows the inherited global *)
          flag ~id:"worktree" ~long:"worktree" ~hidden:true
            ~help:"Run the session in a new managed Git worktree." ();
        ])
    ~positionals:
      [
        positional ~id:"session_id" ~value_name:"SESSION_ID"
          ~help:"Conversation/session id (UUID) or thread name."
          ~long_help:
            "Conversation/session id (UUID) or thread name. UUIDs take \
             precedence if it parses. If omitted, use --last to pick the \
             most recent recorded session."
          ();
        prompt_positional
          ~help:"Prompt to send after resuming."
        |> fun p ->
        {
          p with
          plong_help =
            Some
              "Prompt to send after resuming. If omitted or `-`, read the \
               prompt from stdin. With an explicit prompt, piped stdin is \
               appended as a `<stdin>` block. If you open a pipe, close it \
               before waiting for output.";
        };
      ]
    ()

let exec_fork_command =
  command ~name:"fork" ~bin_path:"codex exec fork"
    ~about:"Fork a previous session by id into a new session."
    ~args:
      (prompt_options_args @ [ service_tier_arg ]
      @ [
          arg ~id:"images" ~kind:Append ~delimiter:true ~long:"image" ~short:'i'
            ~value_name:"FILE"
            ~display_order:5
            ~help:"Optional image(s) to attach to the prompt sent after forking."
            ();
        ])
    ~positionals:
      [
        positional ~id:"session_id" ~value_name:"SESSION_ID" ~required:true
          ~help:"Conversation/session id (UUID) or thread name to fork." ();
        prompt_positional ~help:"Optional prompt to send after forking."
        |> fun p ->
        {
          p with
          plong_help =
            Some
              "Optional prompt to send after forking. Use `-` to read the \
               prompt from stdin. With an explicit prompt, piped stdin is \
               appended as a `<stdin>` block. If you open a pipe, close it \
               before waiting for output.";
        };
      ]
    ()

let exec_review_command =
  command ~name:"review" ~bin_path:"codex exec review"
    ~usage_group:[ "uncommitted"; "base"; "commit"; "commit_title"; "prompt" ]
    ~about:"Run a code review against the current repository."
    ~args:
      (review_args
      @ [
          (* defer(hide_worktree): parses for the targeted guard
             error, hidden in help; shadows the inherited global *)
          flag ~id:"worktree" ~long:"worktree" ~hidden:true
            ~help:"Run the session in a new managed Git worktree." ();
        ])
    ~positionals:
      [
        prompt_positional
          ~help:"Custom review instructions. If `-` is used, read from stdin.";
      ]
    ()

let exec_command =
  command ~name:"exec" ~bin_path:"codex exec" ~alias:"e"
    ~about:"Run Codex non-interactively." ~version_flag:true
    ~override_usage:
      "codex exec [OPTIONS] [PROMPT]\n       codex exec [OPTIONS] <COMMAND> [ARGS]"
    ~positional_fallback:true
    ~args:
      (prompt_options_args @ memory_args @ [ service_tier_arg ]
      @ [
          flag ~id:"subagents" ~long:"subagents"
            ~overrides_with:[ "subagents"; "no_subagents" ]
            ~help:"Enable subagent tools by default for a new local thread."
            ~long_help:
              "Enable subagent tools by default for a new local thread.\n\n\
               With models that use the legacy tool selection, \
               features.multi_agent=false can keep the tools disabled."
            ();
          flag ~id:"no_subagents" ~long:"no-subagents"
            ~overrides_with:[ "subagents"; "no_subagents" ]
            ~help:"Disable subagent tools by default for a new local thread."
            ~long_help:
              "Disable subagent tools by default for a new local thread.\n\n\
               The thread can retain this choice on resume and fork. Enabling \
               features.multi_agent_v2 takes precedence over this preference."
            ();
        ]
      @ List.map (fun a -> { a with global_ = true }) cloud_args
      @ conversation_args
      @ [
          value ~id:"exec_remote" ~long:"remote" ~value_name:"ADDR"
            ~global_:true ~help:"Connect to an existing app server."
            ~long_help:
              "Connect to an existing app server. New turns inherit the \
               thread's model and effort. Use --model and --effort to update \
               those defaults. A prompt joining an active goal turn uses \
               that turn's settings."
            ();
          value ~id:"exec_remote_auth_token_env"
            ~long:"remote-auth-token-env" ~value_name:"ENV_VAR" ~global_:true
            ~help:
              "Environment variable containing the remote WebSocket bearer \
               token."
            ();
          { strict_config_arg with global_ = true };
        ]
      (* mark_exec_global_args: model / bypass / hook-trust /
         worktree propagate to resume/fork/review *)
      @ List.map
          (fun a ->
            if
              List.mem a.id
                [
                  "model";
                  "dangerously_bypass_approvals_and_sandbox";
                  "bypass_hook_trust";
                  "worktree";
                ]
            then { a with global_ = true }
            else a)
          (shared_args ())
      @ [
          value ~id:"thread_source" ~long:"thread-source"
            ~value_name:"SOURCE" ~global_:true
            ~help:"Source classification for newly created or forked threads."
            ();
          value ~id:"cyber_access_program" ~long:"cyber-access-program"
            ~value_name:"PROGRAM" ~global_:true
            ~possible_values:[ "standard"; "daybreak_blue"; "daybreak_red" ]
            ~help:
              "Request an experimental Cyber access program for this turn \
               (OpenAI provider only)."
            ~long_help:
              "Request an experimental Cyber access program for this turn \
               (OpenAI provider only). Omit to use server defaults. Not \
               supported with review; fork requires a prompt."
            ();
          flag ~id:"skip_git_repo_check" ~long:"skip-git-repo-check"
            ~global_:true ~help:"Allow running Codex outside a Git repository."
            ();
          flag ~id:"trust" ~long:"trust" ~global_:true
            ~help:
              "Save trust for this project and future chats, including MCP \
               commands outside the sandbox."
            ~long_help:
              "Save trust for this project and future chats, including MCP \
               commands outside the sandbox. Persists even with --ephemeral. \
               Does not override an explicitly untrusted project."
            ();
          flag ~id:"ephemeral" ~long:"ephemeral" ~global_:true
            ~help:"Run without persisting session files to disk." ();
          flag ~id:"ignore_user_config" ~long:"ignore-user-config"
            ~global_:true
            ~help:"Do not load `$CODEX_HOME/config.toml`; auth still uses `CODEX_HOME`."
            ();
          flag ~id:"ignore_rules" ~long:"ignore-rules" ~global_:true
            ~help:"Do not load user or project execpolicy `.rules` files." ();
          value ~id:"output_schema" ~long:"output-schema" ~value_name:"FILE"
            ~value_parser:Path_buf
            ~global_:true
            ~help:
              "Path to a JSON Schema file describing the model's final \
               response shape."
            ~long_help:
              "Path to a JSON Schema file describing the model's final \
               response shape. Not supported with review."
            ();
          value ~id:"color" ~long:"color" ~value_name:"COLOR"
            ~possible_values:[ "always"; "never"; "auto" ]
            ~default_value:"auto"
            ~help:"Specifies color settings for use in the output." ();
          flag ~id:"json" ~long:"json" ~aliases:[ "experimental-json" ]
            ~global_:true ~help:"Print events to stdout as JSONL." ();
          value ~id:"last_message_file" ~long:"output-last-message"
            ~short:'o' ~value_name:"FILE" ~global_:true
            ~value_parser:Path_buf
            ~help:
              "Specifies file where the last message from the agent should be \
               written."
            ();
        ])
    ~positionals:
      [
        prompt_positional ~help:"Initial instructions for the agent."
        |> fun p ->
        {
          p with
          plong_help =
            Some
              "Initial instructions for the agent. If not provided as an \
               argument (or if `-` is used), instructions are read from \
               stdin. If stdin is piped and a prompt is also provided, stdin \
               is appended as a `<stdin>` block.";
        };
      ]
    ~subcommands:[ exec_resume_command; exec_fork_command; exec_review_command ]
    ()

(* ---- other top-level commands (cli/src/main.rs unless noted) ---- *)

let agents_command =
  command ~name:"agents" ~bin_path:"codex agents"
    ~about:"Open the agent command center to browse and switch sessions."
    ~args:
      (cloud_args
      @ [
          flag ~id:"no_daemon" ~long:"no-daemon"
            ~help:"Run the agents overview with an embedded app server." ();
        ]
      @ remote_args
      @ [
          value ~id:"cwd" ~long:"cd" ~short:'C' ~value_name:"DIR"
      ~value_parser:Path_buf
            ~help:"Use this directory for new tasks on a remote server." ();
          flag ~id:"no_alt_screen" ~long:"no-alt-screen"
            ~help:"Disable alternate screen mode." ();
        ])
    ()

let review_command =
  command ~name:"review" ~bin_path:"codex review"
    ~about:"Run a code review non-interactively."
    ~args:
      (conversation_args @ [ strict_config_arg ]
      @ [
          flag ~id:"trust" ~long:"trust"
            ~help:
              "Save trust for this project and future chats, including MCP \
               commands outside the sandbox."
            ~long_help:
              "Save trust for this project and future chats, including MCP \
               commands outside the sandbox. Persists even with --ephemeral. \
               Does not override an explicitly untrusted project."
            ();
        ]
      @ review_args)
    ~positionals:
      [
        prompt_positional
          ~help:"Custom review instructions. If `-` is used, read from stdin.";
      ]
    ()

let login_command =
  command ~name:"login" ~bin_path:"codex login" ~about:"Manage login."
    ~usage_group:
      [
        "with_api_key";
        "with_access_token";
        "api_key";
        "use_device_code";
        "issuer_base_url";
        "client_id";
      ]
    ~args:
      [
        flag ~id:"with_api_key" ~long:"with-api-key"
          ~help:
            "Read the API key from stdin (e.g. `printenv OPENAI_API_KEY | \
             codex login --with-api-key`)"
          ();
        flag ~id:"with_access_token" ~long:"with-access-token"
          ~help:
            "Read the access token from stdin (e.g. `printenv \
             CODEX_ACCESS_TOKEN | codex login --with-access-token`)"
          ();
        value ~id:"api_key" ~long:"api-key" ~value_name:"API_KEY" ~hidden:true
          ~default_missing_value:""
          ~help:
            "(deprecated) Previously accepted the API key directly; now exits \
             with guidance to use --with-api-key"
          ();
        flag ~id:"use_device_code" ~long:"device-auth" ~help:"" ();
        value ~id:"issuer_base_url" ~long:"experimental_issuer"
          ~value_name:"URL" ~hidden:true
          ~help:"EXPERIMENTAL: Use custom OAuth issuer base URL (advanced)"
          ~long_help:
            "EXPERIMENTAL: Use custom OAuth issuer base URL (advanced)\n\
             Override the OAuth issuer base URL (advanced)"
          ();
        value ~id:"client_id" ~long:"experimental_client-id"
          ~value_name:"CLIENT_ID" ~hidden:true
          ~help:"EXPERIMENTAL: Use custom OAuth client ID (advanced)" ();
      ]
    ~subcommands:
      [
        command ~name:"status" ~bin_path:"codex login status"
          ~about:"Show login status." ();
      ]
    ()

let logout_command =
  command ~name:"logout" ~bin_path:"codex logout"
    ~about:"Remove stored authentication credentials." ()

let completion_command =
  command ~name:"completion" ~bin_path:"codex completion"
    ~about:"Generate shell completion scripts."
    ~positionals:
      [
        positional ~id:"shell" ~value_name:"SHELL"
          ~possible_values:[ "bash"; "elvish"; "fish"; "powershell"; "zsh" ]
          ~default_value:"bash" ~help:"Shell to generate completions for" ();
      ]
    ()

let update_command =
  command ~name:"update" ~bin_path:"codex update"
    ~about:"Update Codex to the latest version."
    ~long_about:
      "Update Codex to the latest version.\n\n\
       If automatic updates are enabled, this also updates the managed \
       background server. Restarting the server may interrupt active or \
       queued work."
    ()

let doctor_command =
  command ~name:"doctor" ~bin_path:"codex doctor"
    ~usage_group:
      [
        "probe_filesystem_path";
        "json";
        "network_only";
        "feedback";
        "summary";
        "all";
        "no_color";
        "ascii";
      ]
    ~about:
      "Diagnose local Codex installation, config, auth, and runtime health."
    ~args:
      [
        value ~id:"probe_filesystem_path" ~long:"probe-filesystem-path"
          ~value_name:"PROBE_FILESYSTEM_PATH" ~hidden:true
          ~help:
            "Internal isolated filesystem probe; exits before loading \
             configuration."
          ();
        flag ~id:"json" ~long:"json"
          ~help:"Emit a redacted machine-readable report." ();
        flag ~id:"network_only" ~long:"network-only"
          ~help:
            "Run config, network environment, provider HTTP, and Responses \
             WebSocket checks."
          ();
        flag ~id:"feedback" ~long:"feedback" ~hidden:true
          ~help:
            "Limit database integrity scans when collecting a feedback \
             attachment."
          ();
        flag ~id:"summary" ~long:"summary"
          ~help:"Only show grouped check rows and the final count summary." ();
        flag ~id:"all" ~long:"all"
          ~help:"Expand long lists in detailed human output." ();
        flag ~id:"no_color" ~long:"no-color"
          ~help:"Disable ANSI color in human output." ();
        flag ~id:"ascii" ~long:"ascii"
          ~help:"Use ASCII status labels and separators in human output." ();
      ]
    ()

let sandbox_command =
  (* LinuxSandboxCommand, codex-rs/cli/src/lib.rs *)
  command ~name:"sandbox" ~bin_path:"codex sandbox"
    ~about:"Run commands within a Codex-provided sandbox."
    ~args:
      [
        flag ~id:"transparent_tcp" ~long:"transparent-tcp"
          ~help:"Route outbound TCP through the managed SOCKS proxy." ();
        value ~id:"sandbox_state_json" ~long:"sandbox-state-json"
          ~value_name:"JSON"
          ~conflicts_with:
            [ "permissions_profile"; "cwd"; "include_managed_config" ]
          ~help:"Opaque JSON value from `codex/sandbox-state` to apply directly."
          ();
        arg ~id:"sandbox_state_readable_root" ~kind:Append
          ~long:"sandbox-state-readable-root"
          ~value_name:"SANDBOX_STATE_READABLE_ROOT"
          ~value_parser:Absolute_path_resolve
          ~requires:[ "sandbox_state_json" ]
          ~help:
            "Add a readable root to the supplied sandbox state. Repeat for \
             multiple roots."
          ();
        flag ~id:"sandbox_state_disable_network"
          ~long:"sandbox-state-disable-network"
          ~requires:[ "sandbox_state_json" ]
          ~help:"Disable direct network access in the supplied sandbox state."
          ();
        value ~id:"permissions_profile" ~long:"permission-profile"
          ~aliases:[ "permissions-profile" ] ~short:'P' ~value_name:"NAME"
          ~help:"Named permissions profile to apply from the active configuration stack."
          ();
        value ~id:"config_profile" ~long:"profile" ~short:'p'
          ~value_name:"CONFIG_PROFILE" ~value_parser:Profile_v2_name
          ~help:
            "Layer $CODEX_HOME/<name>.config.toml on top of the base user \
             config."
          ();
        value ~id:"cwd" ~long:"cd" ~short:'C' ~value_name:"DIR"
      ~value_parser:Path_buf
          ~requires:[ "permissions_profile" ]
          ~help:
            "Working directory used for profile resolution and command \
             execution."
          ();
        flag ~id:"include_managed_config" ~long:"include-managed-config"
          ~requires:[ "permissions_profile" ]
          ~help:
            "Include managed requirements while resolving an explicit \
             permissions profile."
          ();
      ]
    ~positionals:
      [
        positional ~id:"command" ~value_name:"COMMAND" ~trailing_var_arg:true
          ~help:"Full command args to run under the Linux sandbox." ();
      ]
    ~subcommands:
      [
        (* codex-rs/cli/src/sandbox_uninstall.rs
           SandboxUninstallCommand (no args; Windows-only run) *)
        command ~name:"uninstall" ~bin_path:"codex sandbox uninstall"
          ~about:
            "Remove the legacy Windows sandbox's machine-wide accounts and \
             network rules"
          ~after_help:
            "Run as administrator after stopping apps using the legacy \
             sandbox and its provisioning service, if installed.\n\
             Preserves Codex home, including sandbox directories and \
             filesystem permissions."
          ();
      ]
    ()

let debug_command =
  command ~name:"debug" ~bin_path:"codex debug" ~about:"Debugging tools."
    ~subcommand_required:true
    ~subcommands:
      [
        command ~name:"models" ~bin_path:"codex debug models"
          ~usage_group:[ "bundled" ]
          ~about:"Render the raw model catalog as JSON."
          ~args:
            [
              flag ~id:"bundled" ~long:"bundled" ~display_order:(-5)
                ~help:
                  "Skip refresh and dump only the bundled catalog shipped \
                   with this binary."
                ();
            ]
          ();
        command ~name:"app-server" ~bin_path:"codex debug app-server"
          ~about:"Tooling: helps debug the app server."
          ~subcommand_required:true
          ~subcommands:
            [
              command ~name:"send-message-v2"
                ~bin_path:"codex debug app-server send-message-v2" ~about:""
                ~positionals:
                  [
                    positional ~id:"user_message" ~value_name:"USER_MESSAGE"
                      ~required:true ~help:"" ();
                  ]
                ();
            ]
          ();
        command ~name:"prompt-input" ~bin_path:"codex debug prompt-input"
          ~about:"Render the model-visible prompt input list as JSON."
          ~args:
            [
              arg ~id:"images" ~kind:Multi ~long:"image" ~short:'i'
                ~value_name:"FILE"
                ~help:"Optional image(s) to attach to the user prompt." ();
            ]
          ~positionals:
            [
              prompt_positional
                ~help:"Optional user prompt to append after session context.";
            ]
          ();
        command ~name:"trace-reduce" ~bin_path:"codex debug trace-reduce"
          ~hidden:true
          ~about:"Replay a rollout trace bundle and write reduced state JSON."
          ~args:
            [
              value ~id:"output" ~long:"output" ~short:'o' ~value_name:"FILE"
                ~help:
                  "Output path for reduced RolloutTrace JSON. Defaults to \
                   TRACE_BUNDLE/state.json."
                ();
            ]
          ~positionals:
            [
              positional ~id:"trace_bundle" ~value_name:"TRACE_BUNDLE"
                ~required:true
                ~help:
                  "Trace bundle directory containing manifest.json and \
                   trace.jsonl."
                ();
            ]
          ();
        command ~name:"clear-memories" ~bin_path:"codex debug clear-memories"
          ~hidden:true
          ~about:"Internal: reset local memory state for a fresh start." ();
      ]
    ()

let session_id_positional ~help ~long_help =
  positional ~id:"session_id" ~value_name:"SESSION_ID" ~help ~long_help ()

let resume_command =
  command ~name:"resume" ~bin_path:"codex resume" ~version_flag:true
    ~about:
      "Resume a previous interactive session (picker by default; use --last \
       to continue the most recent)."
    ~args:
      ([
         flag ~id:"last" ~long:"last" ~display_order:2
           ~help:"Continue the most recent session without showing the picker."
           ();
         flag ~id:"all" ~long:"all" ~display_order:4
           ~help:
             "Show all sessions (disables cwd filtering and shows CWD column)."
           ();
         flag ~id:"include_non_interactive" ~long:"include-non-interactive"
           ~help:
             "Include non-interactive sessions in the resume picker and \
              --last selection."
           ();
       ]
      @ remote_args @ tui_args ~hide_worktree:true ())
    ~positionals:
      [
        session_id_positional ~help:"Session id (UUID) or session name."
          ~long_help:
            "Session id (UUID) or session name. UUIDs take precedence if it \
             parses. If omitted, use --last to pick the most recent recorded \
             session.";
        session_prompt_positional
          ~help:"Optional user prompt to start the session.";
      ]
    ()

let fork_command =
  command ~name:"fork" ~bin_path:"codex fork" ~version_flag:true
    ~about:
      "Fork a previous interactive session (picker by default; use --last to \
       fork the most recent)."
    ~args:
      ([
         flag ~id:"last" ~long:"last" ~display_order:2
           ~help:"Fork the most recent session without showing the picker." ();
         flag ~id:"all" ~long:"all" ~display_order:4
           ~help:
             "Show all sessions (disables cwd filtering and shows CWD column)."
           ();
       ]
      @ remote_args @ tui_args ())
    ~positionals:
      [
        session_id_positional
          ~help:"Conversation/session id (UUID). When provided, forks this session."
          ~long_help:
            "Conversation/session id (UUID). When provided, forks this \
             session. If omitted, use --last to pick the most recent recorded \
             session.";
        session_prompt_positional
          ~help:"Optional user prompt to start the session.";
      ]
    ()

let session_archive_command ~name ~about ~extra_args =
  command ~name ~bin_path:("codex " ^ name) ~about
    ~args:
      (remote_args @ shared_args ~hide_worktree:true ()
      @ [ strict_config_arg; trailing_config_arg ~display_order:145 ]
      @ extra_args)
    ~positionals:
      [
        positional ~id:"target" ~value_name:"SESSION" ~required:true
          ~help:"Session id (UUID) or session name."
          ~long_help:
            "Session id (UUID) or session name. UUIDs take precedence if it \
             parses."
          ();
      ]
    ()

let archive_command =
  session_archive_command ~name:"archive"
    ~about:"Archive a saved session by id or session name." ~extra_args:[]

let unarchive_command =
  session_archive_command ~name:"unarchive"
    ~about:"Unarchive a saved session by id or session name." ~extra_args:[]

let delete_command =
  session_archive_command ~name:"delete"
    ~about:"Permanently delete a saved session by id or session name."
    ~extra_args:
      [
        flag ~id:"force" ~long:"force"
          ~help:"Delete without prompting. SESSION must be a UUID." ();
      ]

let queue_command =
  (* codex-rs/cli/src/queue_cmd.rs *)
  command ~name:"queue" ~bin_path:"codex queue"
    ~about:"Queue a message for an existing session."
    ~args:
      ([
         value ~id:"thread" ~long:"thread" ~value_name:"THREAD"
           ~required:true ~help:"Session UUID or exact session name." ();
         value ~id:"message" ~long:"message" ~value_name:"TEXT"
           ~required:true ~value_parser:Non_empty_string
           ~help:"Message text to queue." ();
         flag ~id:"resume" ~long:"resume"
           ~help:
             "After queueing, try to resume the thread on the local daemon \
              or selected --remote server."
           ~long_help:
             "After queueing, try to resume the thread on the local daemon \
              or selected --remote server. A failed resume produces a \
              warning and the command still succeeds."
           ();
       ]
      @ remote_args
      (* queue_cmd.rs configure_help: restricted inherited options
         are hidden in queue help, --cd moves under its own
         heading; --profile stays visible.  Hidden args still
         parse and are rejected by validate_options. *)
      @ List.map
          (fun a ->
            match a.id with
            | "cwd" ->
                {
                  a with
                  help_heading =
                    Some "Local server options (without --remote)";
                }
            | "config_profile_v2" -> a
            | _ -> { a with hidden = true })
          (shared_args ~hide_worktree:true ())
      @ [
          strict_config_arg;
          (* queue_cmd.rs configure_help replaces -c help text *)
          {
            (trailing_config_arg ~display_order:180) with
            help =
              "Deprecated. Override a legacy startup configuration key. \
               Queued messages use the thread's model.";
            long_help = None;
          };
        ])
    ()

let migrate_rollouts_command =
  command ~name:"migrate-rollouts" ~bin_path:"codex migrate-rollouts"
    ~about:"Inspect or migrate legacy local sessions to paginated thread history."
    ~args:
      [
        flag ~id:"apply" ~long:"apply" ~display_order:(-5)
          ~help:
            "Publish the migration. Without this flag the command only \
             reports eligible sessions."
          ();
        arg ~id:"thread" ~kind:Append ~long:"thread" ~value_name:"THREAD_ID"
          ~value_parser:Thread_id_uuid
          ~help:"Restrict inspection or migration to one or more thread IDs."
          ();
        value ~id:"max_mib_per_second" ~long:"max-mib-per-second"
          ~value_name:"MIB" ~value_parser:(Ranged_u64 (1L, None))
          ~help:
            "Limit aggregate rollout read and write throughput, in MiB per \
             second."
          ();
        flag ~id:"json" ~long:"json"
          ~help:"Emit the complete per-thread report as JSON." ();
        flag ~id:"verbose" ~long:"verbose"
          ~help:"Print one line for every inspected rollout." ();
      ]
    ()

let migrate_nfs_db_command =
  command ~name:"migrate-nfs-db" ~bin_path:"codex migrate-nfs-db"
    ~about:
      "[experimental] Migrate configured SQLite databases to DELETE mode in \
       place."
    ~args:
      [
        value ~id:"staging_dir" ~long:"staging-dir"
          ~value_name:"STAGING_DIR"
          ~help:
            "Use a local directory with space for the database and WAL files."
          ~long_help:
            "Use a local directory with space for the database and WAL \
             files. The default is the system temporary directory."
          ();
      ]
    ()

(* codex-rs/utils/cli/src/server_startup.rs ServerStartupOptions *)
let server_startup_args =
  [
    value ~id:"auth_credentials_store" ~long:"auth-credentials-store"
      ~value_name:"STORE"
      ~possible_values:[ "file"; "keyring"; "auto"; "ephemeral" ]
      ~help:"Select where this server stores primary Codex account credentials."
      ~long_help:
        "Select where this server stores primary Codex account credentials.\n\n\
         Managed storage requirements take precedence, including for \
         ephemeral storage. In local development builds, auto uses file \
         storage."
      ();
    value ~id:"model_provider" ~long:"model-provider" ~value_name:"ID"
      ~value_parser:Non_empty_string
      ~help:"Select a built-in or locally configured model provider at server startup."
      ~long_help:
        "Select a built-in or locally configured model provider at server \
         startup.\n\n\
         A provider required by managed policy takes precedence."
      ();
    value ~id:"model_catalog_file" ~long:"model-catalog-file"
      ~value_name:"PATH" ~value_hint:Hint_file_path
      ~value_parser:Startup_path
      ~help:"Load the model catalog from a JSON file."
      ~long_help:
        "Load the model catalog from a JSON file.\n\n\
         Relative paths resolve from the server's launch directory. Keep \
         the file available while the server is running."
      ();
    value ~id:"forced_login_method" ~long:"forced-login-method"
      ~value_name:"METHOD" ~possible_values:[ "chatgpt"; "api" ]
      ~help:"Select a login method, subject to managed login restrictions."
      ~long_help:
        "Select a login method, subject to managed login restrictions.\n\n\
         This server ignores saved credentials that use a different method."
      ();
    value ~id:"log_dir" ~long:"log-dir" ~value_name:"DIR"
      ~value_hint:Hint_dir_path ~value_parser:Startup_path
      ~help:"Directory for this server's SQLite logs." ();
  ]

(* codex-rs/app-server/src/startup_config.rs StartupConfigArgs.
   group = "startup_mode" (startup_oauth | print_startup_config,
   non-multiple ArgGroup on app_server_command below) +
   conflicts_with_all listen/stdio/remote_control/managed_daemon;
   startup_client_info requires the group, startup_sign_out requires
   print_startup_config and conflicts startup_oauth. *)
let startup_config_args =
  [
    flag ~id:"startup_sign_out" ~long:"startup-sign-out" ~display_order:5
      ~requires:[ "print_startup_config" ]
      ~conflicts_with:[ "startup_oauth" ]
      ~help:
        "Sign out using the managed auth path before loading fresh startup \
         requirements."
      ();
    flag ~id:"startup_oauth" ~long:"startup-oauth"
      ~conflicts_with:
        [ "listen"; "stdio"; "remote_control"; "managed_daemon" ]
      ~help:
        "Serve startup requirements and configuration-server OAuth requests \
         over standard input and output."
      ();
    flag ~id:"print_startup_config" ~long:"print-startup-config" ~display_order:15
      ~conflicts_with:
        [ "listen"; "stdio"; "remote_control"; "managed_daemon" ]
      ~help:
        "Validate configuration and print requirements as JSON without \
         starting the app server."
      ();
    value ~id:"startup_client_info" ~long:"startup-client-info" ~display_order:25
      ~requires:[ "startup_mode" ] ~value_parser:Client_info_json
      ~value_name:"STARTUP_CLIENT_INFO"
      ~help:"ClientInfo JSON used for configuration/auth request identity." ();
  ]

(* codex-rs/websocket-auth/src/lib.rs WebsocketAuthArgs *)
let websocket_auth_args =
  [
    value ~id:"ws_auth" ~long:"ws-auth" ~value_name:"MODE"
      ~possible_values:[ "capability-token"; "signed-bearer-token" ]
      ~help:"Authentication mode for incoming WebSocket connections." ();
    value ~id:"ws_token_file" ~long:"ws-token-file" ~value_name:"PATH"
      ~help:"Absolute path to the capability-token file." ();
    value ~id:"ws_token_sha256" ~long:"ws-token-sha256" ~value_name:"HEX"
      ~help:"Hex-encoded SHA-256 digest of the capability token." ();
    value ~id:"ws_shared_secret_file" ~long:"ws-shared-secret-file"
      ~value_name:"PATH"
      ~help:"Absolute path to the shared secret file for signed JWT bearer tokens."
      ();
    value ~id:"ws_issuer" ~long:"ws-issuer" ~value_name:"ISSUER"
      ~help:"Expected issuer for signed JWT bearer tokens." ();
    value ~id:"ws_audience" ~long:"ws-audience" ~value_name:"AUDIENCE"
      ~help:"Expected audience for signed JWT bearer tokens." ();
    value ~id:"ws_max_clock_skew_seconds" ~long:"ws-max-clock-skew-seconds"
      ~value_name:"SECONDS"
      ~value_parser:(Typed_int { bits = 64; signed = false; nonzero = false })
      ~help:"Maximum clock skew when validating signed JWT bearer tokens." ();
  ]

(* codex-rs/app-server/src/plugin_mcp_launch.rs PluginMcpLaunchArgs:
   hidden, num_args = 3 each (Fixed_values 3, repeatable), value_names
   verbatim.  into_settings validation is in codex_cli_subcommand_logic
   (plugin_mcp_launch_settings). *)
let plugin_mcp_launch_args =
  List.map
    (fun (id, long, vns) ->
      arg ~id ~kind:(Fixed_values 3) ~long
        ~value_name:(List.hd vns) ~value_names:vns ~hidden:true ~help:"" ())
    [
      ( "plugin_cwds",
        "plugin-mcp-launch-cwd",
        [ "PLUGIN_ID"; "SERVER"; "DIRECTORY" ] );
      ( "plugin_commands",
        "plugin-mcp-launch-command",
        [ "PLUGIN_ID"; "SERVER"; "EXECUTABLE" ] );
      ( "plugin_envs",
        "plugin-mcp-launch-env",
        [ "PLUGIN_ID"; "SERVER"; "NON_SECRET_ENV_JSON" ] );
      ( "configured_entries",
        "mcp-launch-cwd",
        [ "SERVER"; "EXECUTABLE"; "DIRECTORY" ] );
    ]

let app_server_command =
  (* cli/src/main.rs AppServerCommand + flatten groups above +
     AppServerCodeModeHostArgs (app-server/src/code_mode_host.rs). *)
  command ~name:"app-server" ~bin_path:"codex app-server"
    ~about:"[experimental] Run the app server or related tooling."
    ~args:
      (server_startup_args @ startup_config_args
      @ [
          (* AppServerCommand declaration order: cloud_skills_snapshot
             before the code_mode_host flatten. *)
          value ~id:"cloud_skills_snapshot" ~long:"cloud-skills-snapshot"
            ~value_name:"PATH"
            ~help:
              "Load frozen cloud skills from a JSON snapshot instead of a \
               live skill service."
            ();
          value ~id:"code_mode_host" ~long:"code-mode-host" ~value_name:"URL"
            ~value_parser:Code_mode_host_url
            ~help:"Connect to a remote code-mode host instead of starting a local host."
            ();
        ]
      @ [
        strict_config_arg;
        value ~id:"listen" ~long:"listen" ~value_name:"URL"
          ~default_value:"stdio://" ~value_parser:App_server_transport
          ~help:"Transport endpoint URL."
          ~long_help:
            "Transport endpoint URL. Supported values: `stdio://` (default), \
             `unix://`, `unix://PATH`, `ws://IP:PORT`, `off`."
          ();
        flag ~id:"stdio" ~long:"stdio" ~conflicts_with:[ "listen" ]
          ~help:"Use stdio as the transport (equivalent to `--listen stdio://`)."
          ();
        flag ~id:"remote_control" ~long:"remote-control" ~hidden:true
          ~help:
            "Enable remote control for this app-server process without \
             changing persistence."
          ();
        flag ~id:"managed_daemon" ~long:"managed-daemon" ~hidden:true
          ~help:"Save loaded threads during managed daemon shutdown." ();
        flag ~id:"analytics_default_enabled"
          ~long:"analytics-default-enabled"
          ~help:"Controls whether analytics are enabled by default."
          ~long_help:
            "Controls whether analytics are enabled by default.\n\n\
             Analytics are disabled by default for app-server. Users have to \
             explicitly opt in via the `analytics` section in the config.toml \
             file.\n\n\
             However, for first-party use cases like the VSCode IDE extension, \
             we default analytics to be enabled by default by setting this \
             flag. Users can still opt out by setting this in their \
             config.toml:\n\n\
             ```toml\n\
             [analytics]\n\
             enabled = false\n\
             ```\n\n\
             See https://developers.openai.com/codex/config-advanced/#metrics \
             for more details."
          ();
        ]
      @ plugin_mcp_launch_args @ websocket_auth_args)
    ~arg_groups:
      [ ("startup_mode", [ "startup_oauth"; "print_startup_config" ], false, false) ]
    ~subcommands:
      [
        command ~name:"daemon" ~bin_path:"codex app-server daemon"
          ~about:"Manage the local app-server daemon."
          ~subcommand_required:true
          ~subcommands:
            [
              command ~name:"bootstrap"
                ~bin_path:"codex app-server daemon bootstrap"
                ~about:
                  "Install durable local app-server management for SSH-driven \
                   use."
                ~args:
                  [
                    flag ~id:"remote_control" ~long:"remote-control"
                      ~help:
                        "Launch the managed app-server with remote control \
                         enabled."
                      ();
                  ]
                ();
              command ~name:"start"
                ~bin_path:"codex app-server daemon start" ~about:"Start the local app server daemon if it is not already running." ();
              command ~name:"restart"
                ~bin_path:"codex app-server daemon restart" ~about:"Restart the local app server daemon." ();
              command ~name:"update" ~bin_path:"codex app-server daemon update"
                ~about:"Update the daemon package (may interrupt running work)."
                ~args:
                  [
                    flag ~id:"from_cli" ~long:"from-cli"
                      ~help:"Copy and pin this CLI package." ();
                    flag ~id:"yes" ~long:"yes" ~short:'y'
                      ~requires:[ "from_cli" ]
                      ~help:
                        "Confirm replacing the daemon package without an \
                         interactive prompt."
                      ();
                  ]
                ();
              command ~name:"enable-remote-control"
                ~bin_path:"codex app-server daemon enable-remote-control"
                ~about:
                  "Enable remote control for future starts and a currently \
                   running managed daemon."
                ();
              command ~name:"disable-remote-control"
                ~bin_path:"codex app-server daemon disable-remote-control"
                ~about:
                  "Disable remote control for future starts and a currently \
                   running managed daemon."
                ();
              command ~name:"stop"
                ~bin_path:"codex app-server daemon stop" ~about:"Stop the local app server daemon." ();
              command ~name:"version"
                ~bin_path:"codex app-server daemon version" ~about:"Print local CLI and running app-server versions as JSON." ();
              command ~name:"pid-update-loop"
                ~bin_path:"codex app-server daemon pid-update-loop"
                ~hidden:true
                ~about:
                  "[internal] Run the detached pid-backed standalone updater \
                   loop."
                ~args:
                  [
                    flag ~id:"check_package_ownership"
                      ~long:"check-package-ownership" ~hidden:true
                      ~help:
                        "Check support for daemon-owned packages without \
                         starting the updater."
                      ();
                    value ~id:"restore_release" ~long:"restore-release"
                      ~value_name:"RESTORE_RELEASE" ~hidden:true
                      ~help:
                        "Authorize one production restoration of this \
                         selected release."
                      ();
                  ]
                ();
            ]
          ();
        command ~name:"proxy" ~bin_path:"codex app-server proxy"
          ~about:"Proxy stdio bytes to the running app-server control socket."
          ~args:
            [
              value ~id:"socket_path" ~long:"sock" ~value_name:"SOCKET_PATH"
                ~value_parser:Socket_path_resolve
                ~help:"Path to the app-server Unix domain socket to connect to."
                ();
            ]
          ();
        command ~name:"generate-ts" ~bin_path:"codex app-server generate-ts"
          ~about:
            "[experimental] Generate TypeScript bindings for the app server \
             protocol."
          ~args:
            [
              value ~id:"out_dir" ~long:"out" ~short:'o' ~value_name:"DIR"
                ~required:true
                ~help:"Output directory where .ts files will be written" ();
              value ~id:"prettier" ~long:"prettier" ~short:'p'
                ~value_name:"PRETTIER_BIN"
                ~help:
                  "Optional path to the Prettier executable to format \
                   generated files"
                ();
              flag ~id:"experimental" ~long:"experimental"
                ~help:
                  "Include experimental methods and fields in the generated \
                   output"
                ();
            ]
          ();
        command ~name:"generate-json-schema"
          ~bin_path:"codex app-server generate-json-schema"
          ~about:
            "[experimental] Generate JSON Schema for the app server protocol."
          ~args:
            [
              value ~id:"out_dir" ~long:"out" ~short:'o' ~value_name:"DIR"
                ~required:true
                ~help:"Output directory where the schema bundle will be written"
                ();
              flag ~id:"experimental" ~long:"experimental"
                ~help:
                  "Include experimental methods and fields in the generated \
                   output"
                ();
            ]
          ();
        command ~name:"generate-internal-json-schema"
          ~bin_path:"codex app-server generate-internal-json-schema"
          ~hidden:true
          ~about:"[internal] Generate internal JSON Schema artifacts for Codex tooling."
          ~args:
            [
              value ~id:"out_dir" ~long:"out" ~short:'o' ~value_name:"DIR"
                ~required:true
                ~help:
                  "Output directory where internal JSON Schema artifacts will \
                   be written"
                ();
            ]
          ();
      ]
    ()

let features_command =
  command ~name:"features" ~bin_path:"codex features"
    ~about:"Inspect feature flags." ~subcommand_required:true
    ~subcommands:
      [
        command ~name:"list" ~bin_path:"codex features list"
          ~about:"List known features with their stage and effective state."
          ();
        command ~name:"enable" ~bin_path:"codex features enable"
          ~about:"Enable a feature in config.toml."
          ~positionals:
            [
              positional ~id:"feature" ~value_name:"FEATURE" ~required:true
                ~help:"Feature key to update (for example: unified_exec)." ();
            ]
          ();
        command ~name:"disable" ~bin_path:"codex features disable"
          ~about:"Disable a feature in config.toml."
          ~positionals:
            [
              positional ~id:"feature" ~value_name:"FEATURE" ~required:true
                ~help:"Feature key to update (for example: unified_exec)." ();
            ]
          ();
      ]
    ()

let responses_api_proxy_command =
  command ~name:"responses-api-proxy" ~bin_path:"codex responses-api-proxy"
    ~hidden:true ~about:"Internal: run the responses API proxy."
    ~args:
      [
        value ~id:"port" ~long:"port" ~value_name:"PORT"
          ~value_parser:
            (Typed_int { bits = 16; signed = false; nonzero = false })
          ~help:"Port to listen on. If not set, an ephemeral port is used." ();
        value ~id:"server_info" ~long:"server-info" ~value_name:"FILE"
          ~help:
            "Path to a JSON file to write startup info (single line). Includes \
             {\"port\": <u16>}."
          ();
        flag ~id:"http_shutdown" ~long:"http-shutdown"
          ~help:"Enable HTTP shutdown endpoint at GET /shutdown" ();
        value ~id:"upstream_url" ~long:"upstream-url"
          ~value_name:"UPSTREAM_URL"
          ~default_value:"https://api.openai.com/v1/responses"
          ~help:
            "Absolute URL the proxy should forward requests to (defaults to \
             OpenAI)."
          ();
        value ~id:"dump_dir" ~long:"dump-dir" ~value_name:"DIR"
          ~help:"Directory where request/response dumps should be written as JSON."
          ();
        flag ~id:"github_oidc" ~long:"github-oidc"
          ~requires:
            [
              "oidc_audience";
              "identity_provider_id";
              "service_account_id";
              "github_oidc_request_url";
            ]
          ~help:
            "Authenticate to the OpenAI API using GitHub Actions workload \
             identity. In this mode stdin supplies the GitHub OIDC request \
             token, not an API key."
          ();
        value ~id:"oidc_audience" ~long:"oidc-audience"
          ~value_name:"AUDIENCE" ~requires:[ "github_oidc" ]
          ~help:"Audience configured on the OpenAI workload identity provider."
          ();
        value ~id:"identity_provider_id" ~long:"identity-provider-id"
          ~value_name:"ID" ~requires:[ "github_oidc" ]
          ~help:"OpenAI workload identity provider ID." ();
        value ~id:"service_account_id" ~long:"service-account-id"
          ~value_name:"ID" ~requires:[ "github_oidc" ]
          ~help:"OpenAI service account ID selected by the provider mapping."
          ();
        value ~id:"github_oidc_request_url"
          ~long:"github-oidc-request-url" ~value_name:"URL"
          ~requires:[ "github_oidc" ]
          ~help:
            "HTTPS token-request URL from GitHub's runner-provided \
             ACTIONS_ID_TOKEN_REQUEST_URL."
          ~long_help:
            "HTTPS token-request URL from GitHub's runner-provided \
             ACTIONS_ID_TOKEN_REQUEST_URL.\n\nUse the value directly from \
             the trusted runner environment, never from a workflow input or \
             repository content. The proxy sends the GitHub request \
             credential to this URL."
          ();
      ]
    ()

(* ---- mcp (codex-rs/cli/src/mcp_cmd.rs McpCli/McpSubcommand) ---- *)

let mcp_oauth_registration_arg ~requires_url =
  value ~id:"oauth_client_registration" ~long:"oauth-client-registration"
    ~value_name:"AUTO|CIMD|DCR"
    ~possible_values:[ "auto"; "cimd"; "dcr" ]
    ?requires:(if requires_url then Some [ "url" ] else None)
    ~help:
      (if requires_url then
         "OAuth client-registration strategy for the immediate login only."
       else "OAuth client-registration strategy for this login only.")
    ()

let mcp_command =
  command ~name:"mcp" ~bin_path:"codex mcp"
    ~about:"Manage external MCP servers for Codex."
    ~subcommand_required:true
    ~subcommands:
      [
        command ~name:"list" ~bin_path:"codex mcp list" ~about:""
          ~usage_group:[ "json" ]
          ~args:
            [
              flag ~id:"json" ~long:"json"
                ~help:"Output the configured servers as JSON." ();
            ]
          ();
        command ~name:"get" ~bin_path:"codex mcp get" ~about:""
          ~usage_group:[ "name"; "json" ]
          ~args:
            [
              flag ~id:"json" ~long:"json"
                ~help:"Output the server configuration as JSON." ();
            ]
          ~positionals:
            [
              positional ~id:"name" ~value_name:"NAME" ~required:true
                ~help:"Name of the MCP server to display." ();
            ]
          ();
        command ~name:"add" ~bin_path:"codex mcp add" ~about:""
          ~arg_groups:[ ("transport", [ "command"; "url" ], true, false) ]
          ~override_usage:
            "codex mcp add [OPTIONS] <NAME> (--url <URL> | -- <COMMAND>...)"
          ~args:
            [
              arg ~id:"env" ~kind:Append ~long:"env"
                ~value_name:"KEY=VALUE" ~value_parser:Env_pair
                ~help:
                  "Environment variables to set when launching the server. \
                   Only valid with stdio servers."
                ();
              value ~id:"url" ~long:"url" ~value_name:"URL"
                ~help:"URL for a streamable HTTP MCP server." ();
              value ~id:"bearer_token_env_var" ~long:"bearer-token-env-var"
                ~value_name:"ENV_VAR" ~requires:[ "url" ] ~display_order:15
                ~help:
                  "Optional environment variable to read for a bearer token. \
                   Only valid with streamable HTTP servers."
                ();
              value ~id:"oauth_client_id" ~long:"oauth-client-id"
                ~value_name:"CLIENT_ID" ~requires:[ "url" ]
                ~help:"Optional OAuth client identifier to use for this MCP server."
                ();
              value ~id:"oauth_client_secret" ~long:"oauth-client-secret"
                ~value_name:"CLIENT_SECRET"
                ~requires:[ "url"; "oauth_client_id" ]
                ~help:"Optional OAuth client secret for the pre-registered client."
                ();
              mcp_oauth_registration_arg ~requires_url:true;
              value ~id:"oauth_resource" ~long:"oauth-resource"
                ~value_name:"RESOURCE" ~requires:[ "url" ]
                ~help:"Optional OAuth resource parameter to include during MCP login."
                ();
            ]
          ~positionals:
            [
              positional ~id:"name" ~value_name:"NAME" ~required:true
                ~help:"Name for the MCP server configuration." ();
              positional ~id:"command" ~value_name:"COMMAND"
                ~trailing_var_arg:true
                ~help:
                  "Command to launch the MCP server. Use --url for a \
                   streamable HTTP server."
                ();
            ]
          ();
        command ~name:"remove" ~bin_path:"codex mcp remove" ~about:""
          ~positionals:
            [
              positional ~id:"name" ~value_name:"NAME" ~required:true
                ~help:"Name of the MCP server configuration to remove." ();
            ]
          ();
        command ~name:"login" ~bin_path:"codex mcp login" ~about:""
          ~args:
            [
              flag ~id:"no_browser" ~long:"no-browser"
                ~help:
                  "Print the authorization URL and accept the callback URL \
                   without opening a browser."
                ();
              arg ~id:"scopes" ~kind:Append ~delimiter:true ~long:"scopes"
                ~value_name:"SCOPE,SCOPE"
                ~help:"Comma-separated list of OAuth scopes to request." ();
              mcp_oauth_registration_arg ~requires_url:false;
            ]
          ~positionals:
            [
              positional ~id:"name" ~value_name:"NAME" ~required:true
                ~help:"Name of the MCP server to authenticate with oauth." ();
            ]
          ();
        command ~name:"logout" ~bin_path:"codex mcp logout" ~about:""
          ~positionals:
            [
              positional ~id:"name" ~value_name:"NAME" ~required:true
                ~help:"Name of the MCP server to deauthenticate." ();
            ]
          ();
      ]
    ()

(* ---- plugin (cli/src/plugin_cmd.rs) + marketplace
   (cli/src/marketplace_cmd.rs) ---- *)

let plugin_selector_positional ~help =
  positional ~id:"plugin" ~value_name:"PLUGIN[@MARKETPLACE]" ~required:true
    ~help ()

let marketplace_name_arg ~help =
  value ~id:"marketplace_name" ~long:"marketplace" ~short:'m'
    ~value_name:"MARKETPLACE" ~help ()

let json_arg ~help = flag ~id:"json" ~long:"json" ~help ()

let plugin_command =
  command ~name:"plugin" ~bin_path:"codex plugin"
    ~about:"Manage Codex plugins." ~subcommand_required:true
    ~subcommands:
      [
        command ~name:"add" ~bin_path:"codex plugin add"
          ~about:"Install a plugin from a configured or remote marketplace."
          ~long_about:
            "Install a plugin from a configured or remote marketplace.\n\n\
             Pass either `PLUGIN@MARKETPLACE` or pass `PLUGIN` with \
             `--marketplace MARKETPLACE`."
          ~after_help:
            "Examples:\n  codex plugin add sample@debug\n  codex plugin add \
             sample --marketplace debug"
          ~args:
            [
              marketplace_name_arg
                ~help:
                  "Marketplace name to use when PLUGIN does not include \
                   @MARKETPLACE.";
              json_arg ~help:"Output install result as JSON.";
            ]
          ~positionals:
            [
              plugin_selector_positional
                ~help:
                  "Plugin selector to install: either PLUGIN@MARKETPLACE or \
                   PLUGIN with --marketplace.";
            ]
          ();
        command ~name:"list" ~bin_path:"codex plugin list"
          ~usage_group:[ "marketplace_name"; "json"; "available" ]
          ~about:"List plugins available from configured and remote marketplaces."
          ~after_help:
            "Examples:\n  codex plugin list\n  codex plugin list \
             --marketplace debug\n  codex plugin list --json\n  codex plugin \
             list --available --json"
          ~args:
            [
              marketplace_name_arg
                ~help:"Only list plugins from this marketplace name.";
              json_arg ~help:"Output plugin list as JSON.";
              flag ~id:"available" ~long:"available" ~requires:[ "json" ] ~display_order:15
                ~help:"Include uninstalled marketplace plugins in the JSON output."
                ();
            ]
          ();
        command ~name:"marketplace" ~bin_path:"codex plugin marketplace"
          ~about:"Add, list, upgrade, or remove configured plugin marketplaces."
          ~subcommand_required:true
          ~subcommands:
            [
              command ~name:"add" ~bin_path:"codex plugin marketplace add"
                ~about:
                  "Add a local or Git marketplace to the configured \
                   marketplace sources."
                ~after_help:
                  "Examples:\n  codex plugin marketplace add \
                   ./path/to/marketplace\n  codex plugin marketplace add \
                   owner/repo --ref main\n  codex plugin marketplace add \
                   https://github.com/owner/repo --sparse plugins/foo"
                ~args:
                  [
                    value ~id:"ref_name" ~long:"ref" ~value_name:"REF"
                      ~help:"Git ref to fetch for Git marketplace sources." ();
                    arg ~id:"sparse_paths" ~kind:Append ~long:"sparse"
                      ~value_name:"PATH"
                      ~help:
                        "Sparse checkout path for Git marketplace sources. Can \
                         be repeated."
                      ();
                    json_arg ~help:"Output add result as JSON.";
                  ]
                ~positionals:
                  [
                    positional ~id:"source" ~value_name:"SOURCE"
                      ~required:true
                      ~help:
                        "Marketplace source: a local path, owner/repo[@ref], \
                         HTTPS Git URL, or SSH Git URL."
                      ();
                  ]
                ();
              command ~name:"list" ~bin_path:"codex plugin marketplace list"
                ~usage_group:[ "json" ]
                ~about:
                  "List plugin marketplaces Codex is currently considering and \
                   their roots."
                ~args:[ json_arg ~help:"Output marketplace list as JSON." ]
                ();
              command ~name:"upgrade"
                ~bin_path:"codex plugin marketplace upgrade"
                ~about:"Refresh configured Git marketplace snapshots."
                ~long_about:
                  "Refresh configured Git marketplace snapshots.\n\n\
                   Omit MARKETPLACE_NAME to upgrade all configured Git \
                   marketplaces."
                ~after_help:
                  "Examples:\n  codex plugin marketplace upgrade\n  codex \
                   plugin marketplace upgrade debug"
                ~args:[ json_arg ~help:"Output upgrade result as JSON." ]
                ~positionals:
                  [
                    positional ~id:"marketplace_name"
                      ~value_name:"MARKETPLACE_NAME"
                      ~help:
                        "Optional configured marketplace name to upgrade. Omit \
                         to upgrade all Git marketplaces."
                      ();
                  ]
                ();
              command ~name:"remove"
                ~bin_path:"codex plugin marketplace remove"
                ~about:"Remove a configured marketplace source by name."
                ~after_help:"Example:\n  codex plugin marketplace remove debug"
                ~args:[ json_arg ~help:"Output remove result as JSON." ]
                ~positionals:
                  [
                    positional ~id:"marketplace_name"
                      ~value_name:"MARKETPLACE_NAME" ~required:true
                      ~help:"Configured marketplace name to remove." ();
                  ]
                ();
            ]
          ();
        command ~name:"remove" ~bin_path:"codex plugin remove"
          ~about:"Uninstall a plugin and remove its local cache."
          ~long_about:
            "Uninstall a plugin and remove its local cache.\n\n\
             Pass either `PLUGIN@MARKETPLACE` or pass `PLUGIN` with \
             `--marketplace MARKETPLACE`."
          ~after_help:
            "Examples:\n  codex plugin remove sample@debug\n  codex plugin \
             remove sample --marketplace debug"
          ~args:
            [
              marketplace_name_arg
                ~help:
                  "Marketplace name to use when PLUGIN does not include \
                   @MARKETPLACE.";
              json_arg ~help:"Output remove result as JSON.";
            ]
          ~positionals:
            [
              plugin_selector_positional
                ~help:
                  "Plugin selector to remove: either PLUGIN@MARKETPLACE or \
                   PLUGIN with --marketplace.";
            ]
          ();
      ]
    ()

(* ---- remote-control (cli/src/remote_control_cmd.rs) ---- *)

let remote_control_command =
  command ~name:"remote-control" ~bin_path:"codex remote-control"
    ~about:
      "[experimental] Manage the app-server daemon with remote control \
       enabled."
    ~args:
      [
        flag ~id:"json" ~long:"json" ~global_:true ~display_order:5
          ~help:"Emit machine-readable JSON." ();
        flag ~id:"no_daemon" ~long:"no-daemon"
          ~help:"Run an embedded app-server in the foreground until Ctrl-C." ();
      ]
    ~subcommands:
      [
        command ~name:"start" ~bin_path:"codex remote-control start"
          ~about:"Start the app-server daemon with remote control enabled." ();
        command ~name:"stop" ~bin_path:"codex remote-control stop"
          ~about:"Stop the app-server daemon." ();
        command ~name:"pair" ~bin_path:"codex remote-control pair"
          ~about:"Create and print a short-lived manual pairing code." ();
      ]
    ()

(* ---- exec-server (exec-server-cli/src/command.rs) ---- *)

let exec_server_command =
  command ~name:"exec-server" ~bin_path:"codex exec-server"
    ~about:"[EXPERIMENTAL] Run the standalone exec-server service."
    ~args:
      ([
         flag ~id:"exec_server_strict_config" ~long:"strict-config"
           ~global_:true ~display_order:15
           ~help:
             "Error out when config.toml contains fields that are not \
              recognized by this version of Codex."
           ();
         value ~id:"linux_sandbox_pid_namespace"
           ~long:"linux-sandbox-pid-namespace" ~value_name:"MODE"
           ~value_parser:Linux_pid_namespace
           ~default_value:"isolate" ~global_:true
           ~help:
             "Linux PID namespace: isolate (default) or inherit. Inherit \
              allows signals to other same-UID processes; enable only when \
              provisioning a dedicated environment."
           ();
         flag ~id:"linux_sandbox_transparent_tcp"
           ~long:"linux-sandbox-transparent-tcp" ~global_:true
           ~help:"Route managed Linux sandbox TCP through the SOCKS proxy." ();
         value ~id:"tcp_upstream_proxy" ~long:"tcp-upstream-proxy"
           ~value_name:"HOST:PORT" ~global_:true
           ~value_parser:Tcp_upstream_proxy
           ~help:
             "Require this HTTP CONNECT proxy for raw TCP from the managed \
              SOCKS listener."
           ();
         flag ~id:"proxy_private_ips_via_upstream"
           ~long:"proxy-private-ips-via-upstream" ~global_:true
           ~env_var:"CODEX_EXEC_SERVER_PROXY_PRIVATE_IPS_VIA_UPSTREAM"
           ~help:
             "Allow permitted private IP destinations to use the configured \
              upstream proxy. If no valid upstream proxy applies to the \
              request protocol, connect directly. Loopback stays local. This \
              flag does not require upstream routing."
           ();
         value ~id:"request_dispatch_mode" ~long:"concurrent-requests"
           ~value_name:"COUNT" ~value_parser:Request_dispatch_mode
           ~default_value:"32"
           ~help:
             "Concurrent requests per connection. Use 1 for sequential \
              processing."
           ();
         value ~id:"listen" ~long:"listen" ~value_name:"URL"
           ~help:
             "Transport endpoint URL. Supported values: `ws://IP:PORT` \
              (default), `stdio`, `stdio://`, `stdio-mux`."
           ();
       ]
      @ websocket_auth_args
      @ [
          value ~id:"exec_server_remote" ~long:"remote" ~value_name:"URL"
            ~requires:[ "environment_id" ] ~global_:true
            ~help:
              "Register this exec-server as a remote environment using the \
               given base URL."
            ();
          value ~id:"remote_transport" ~long:"remote-transport"
            ~value_name:"REMOTE_TRANSPORT"
            ~possible_values:[ "noise"; "direct" ] ~default_value:"noise"
            ~requires:[ "exec_server_remote" ]
            ~requires_if:[ ("direct", "aws_sigv4") ] ~global_:true
            ~help:"Transport used for the remote executor connection." ();
          value ~id:"environment_id" ~long:"environment-id" ~value_name:"ID"
            ~global_:true
            ~help:"Environment id to attach to when registering remotely." ();
          value ~id:"name" ~long:"name" ~value_name:"NAME" ~global_:true
            ~help:"Human-readable environment name." ();
          flag ~id:"use_agent_identity_auth" ~long:"use-agent-identity-auth"
            ~requires:[ "exec_server_remote" ]
            ~conflicts_with:[ "aws_sigv4" ] ~global_:true
            ~help:
              "Use Agent Identity auth from CODEX_ACCESS_TOKEN for remote \
               registration."
            ();
          flag ~id:"registration_bearer_stdin"
            ~long:"registration-bearer-stdin"
            ~requires:[ "exec_server_remote" ]
            ~conflicts_with:
              [ "use_agent_identity_auth"; "executor_credential_stdin"; "aws_sigv4" ]
            ~global_:true
            ~help:"Read one registration bearer from stdin." ();
          flag ~id:"executor_credential_stdin"
            ~long:"executor-credential-stdin"
            ~requires:[ "exec_server_remote" ]
            ~conflicts_with:[ "use_agent_identity_auth"; "aws_sigv4" ]
            ~global_:true
            ~help:
              "Read rotating executor credentials from stdin; exit when the \
               pipe closes."
            ();
          flag ~id:"chatgpt_token_stdin" ~long:"chatgpt-token-stdin"
            ~requires:[ "exec_server_remote" ]
            ~conflicts_with:
              [
                "use_agent_identity_auth";
                "aws_sigv4";
                "executor_credential_stdin";
                "registration_bearer_stdin";
              ]
            ~help:"Read a ChatGPT access token from stdin for HTTPS registration."
            ();
          value ~id:"chatgpt_account_id" ~long:"chatgpt-account-id"
            ~value_name:"ID" ~requires:[ "chatgpt_token_stdin" ]
            ~help:"ChatGPT account ID. Must match the token's account claim when present."
            ();
          flag ~id:"aws_sigv4" ~long:"aws-sigv4"
            ~requires:[ "exec_server_remote" ] ~global_:true
            ~help:
              "Sign Direct registration and WebSocket handshake requests with \
               AWS SigV4."
            ();
          value ~id:"aws_profile" ~long:"aws-profile" ~value_name:"PROFILE"
            ~requires:[ "aws_sigv4" ] ~global_:true
            ~help:"AWS profile used for SigV4 authentication." ();
          value ~id:"aws_region" ~long:"aws-region" ~value_name:"REGION"
            ~requires:[ "aws_sigv4" ] ~global_:true
            ~help:"AWS signing region. Uses the SDK region chain when omitted." ();
          value ~id:"aws_service" ~long:"aws-service" ~value_name:"SERVICE"
            ~default_value:"execute-api" ~requires:[ "aws_sigv4" ]
            ~global_:true ~help:"AWS signing service." ();
          flag ~id:"exit_on_stdin_close" ~long:"exit-on-stdin-close"
            ~global_:true
            ~env_var:"CODEX_EXEC_SERVER_EXIT_ON_STDIN_CLOSE"
            ~requires_if:[ ("true", "exec_server_remote") ]
            ~help:"Exit when the parent-owned standard-input pipe closes." ();
        ])
    ~subcommands:
      [
        command ~name:"forward" ~bin_path:"codex exec-server forward"
          ~about:"Register an existing WebSocket exec-server as a remote environment."
          ~args:
            [
              value ~id:"connect" ~long:"connect" ~value_name:"URL"
                ~required:true ~requires:[ "exec_server_remote" ]
                ~help:"Destination exec-server WebSocket URL." ();
            ]
          ();
      ]
    ()

(* ---- tcp-tunnel (tcp-tunnel/src/lib.rs Args; transport Mode in
   tcp-tunnel/src/transport.rs, PUBLIC_GATEWAY in tcp-tunnel/src/ssh.rs).
   required_unless_present environment_id/target via
   ~required_unless. ---- *)

let tcp_tunnel_command =
  command ~name:"tcp-tunnel" ~bin_path:"codex tcp-tunnel" ~hidden:true
    ~about:
      "Internal: forward SSH stdio or a local TCP socket through an HTTP/3 \
       CONNECT proxy."
    ~args:
      [
        value ~id:"proxy_url" ~long:"proxy-url" ~value_name:"PROXY_URL"
          ~default_value:"https://codex-portals.api.openai.com"
          ~value_parser:Url_parse
          ~help:"Verified HTTPS gateway origin." ();
        value ~id:"environment_id" ~long:"environment-id"
          ~value_name:"ENVIRONMENT_ID" ~conflicts_with:[ "target" ]
          ~required_unless:[ "target" ]
          ~help:"Canonical Cloud environment ID." ();
        value ~id:"port" ~long:"port" ~value_name:"PORT"
          ~requires:[ "environment_id" ]
          ~value_parser:
            (Typed_int { bits = 16; signed = false; nonzero = true })
          ~help:"Published SSH port." ();
        value ~id:"target" ~long:"target" ~value_name:"TARGET"
          ~requires:[ "token_file" ] ~conflicts_with:[ "environment_id" ]
          ~value_parser:Socket_addr
          ~help:"ERS-issued legacy CONNECT authority; requires a private token file."
          ();
        value ~id:"token_file" ~long:"token-file" ~value_name:"TOKEN_FILE"
          ~help:
            "One-use bearer token in a private file, supplied by Desktop. \
             Never read from SSH stdin."
          ();
        value ~id:"transport" ~long:"transport" ~value_name:"TRANSPORT"
          ~possible_values:[ "auto"; "connect"; "websocket" ]
          ~default_value:"auto"
          ~help:"Select the tunnel transport. WebSocket requires native OAuth."
          ();
      ]
    ()

(* ---- git-credential (cli/src/git_credential.rs GitCredentialArgs) ---- *)

let git_credential_command =
  command ~name:"git-credential" ~bin_path:"codex git-credential"
    ~hidden:true
    ~about:"Supply the existing Codex login to Git's credential-helper protocol."
    ~positionals:
      [
        positional ~id:"operation" ~value_name:"OPERATION" ~required:true
          ~possible_values:[ "get"; "store"; "erase"; "capability" ] ~help:""
          ();
      ]
    ()

(* ---- execpolicy (execpolicy/src/execpolicycheck.rs) ---- *)

let execpolicy_command =
  command ~name:"execpolicy" ~bin_path:"codex execpolicy" ~hidden:true
    ~about:"Execpolicy tooling." ~subcommand_required:true
    ~subcommands:
      [
        command ~name:"check" ~bin_path:"codex execpolicy check"
          ~about:"Check execpolicy files against a command."
          ~args:
            [
              arg ~id:"rules" ~kind:Append ~short:'r' ~long:"rules"
                ~value_name:"PATH" ~required:true
                ~help:"Paths to execpolicy rule files to evaluate (repeatable)."
                ();
              flag ~id:"pretty" ~long:"pretty"
                ~help:"Pretty-print the JSON output." ();
              flag ~id:"resolve_host_executables"
                ~long:"resolve-host-executables"
                ~help:
                  "Resolve absolute program paths against basename rules, \
                   gated by any `host_executable()` definitions in the loaded \
                   policy files."
                ();
            ]
          ~positionals:
            [
              positional ~id:"command" ~value_name:"COMMAND" ~required:true
                ~trailing_var_arg:true ~allow_hyphen_values:true
                ~help:"Command tokens to check against the policy." ();
            ]
          ();
      ]
    ()

let root =
  command ~name:"codex" ~bin_path:"codex" ~about:"Codex CLI"
    ~long_about:
      "Codex CLI\n\n\
       If no subcommand is specified, options will be forwarded to the \
       interactive CLI."
    ~version_flag:true
    ~override_usage:
      "codex [OPTIONS] [PROMPT]\n       codex [OPTIONS] <COMMAND> [ARGS]"
    ~positional_fallback:true
    ~args:(global_args @ remote_args @ tui_args ())
    ~positionals:
      [ prompt_positional ~help:"Optional user prompt to start the session." ]
    ~subcommands:
      [
        agents_command;
        tcp_tunnel_command;
        exec_command;
        review_command;
        login_command;
        git_credential_command;
        logout_command;
        mcp_command;
        plugin_command;
        app_server_command;
        remote_control_command;
        completion_command;
        update_command;
        doctor_command;
        sandbox_command;
        debug_command;
        execpolicy_command;
        resume_command;
        queue_command;
        archive_command;
        delete_command;
        migrate_rollouts_command;
        migrate_nfs_db_command;
        unarchive_command;
        fork_command;
        responses_api_proxy_command;
        exec_server_command;
        features_command;
      ]
    ()


(* ---- standalone Parser structs (not in the root tree) ----

   Round-5 long tail: upstream parses these with their own clap
   Parser derive, outside `codex` root dispatch.  They are spec'd
   here so the integrator parses them with the same engine instead
   of re-deriving flags. *)

(* cli/src/bin/logs_client.rs Args (binary codex-state-logs):
   env = "CODEX_HOME", value_enum ignore_case level, usize/u64
   typed fields with defaults. *)
let logs_client_command =
  command ~name:"codex-state-logs" ~bin_path:"codex-state-logs"
    ~about:"Tail Codex logs from the dedicated logs SQLite DB with simple filters"
    ~args:
      [
        value ~id:"codex_home" ~long:"codex-home" ~value_name:"CODEX_HOME"
          ~env_var:"CODEX_HOME"
          ~help:"Path to CODEX_HOME. Defaults to $CODEX_HOME or ~/.codex." ();
        value ~id:"db" ~long:"db" ~value_name:"DB"
          ~help:"Direct path to the logs SQLite database. Overrides --codex-home."
          ();
        value ~id:"level" ~long:"level" ~value_name:"LEVEL" ~ignore_case:true
          ~possible_values:[ "trace"; "debug"; "info"; "warn"; "error" ]
          ~help:"Minimum log level to include." ();
        value ~id:"from" ~long:"from" ~value_name:"RFC3339|UNIX"
          ~help:"Start timestamp (RFC3339 or unix seconds)." ();
        value ~id:"to" ~long:"to" ~value_name:"RFC3339|UNIX"
          ~help:"End timestamp (RFC3339 or unix seconds)." ();
        arg ~id:"module" ~kind:Append ~long:"module" ~value_name:"MODULE"
          ~help:"Substring match on module_path. Repeat to include multiple substrings."
          ();
        arg ~id:"file" ~kind:Append ~long:"file" ~value_name:"FILE"
          ~help:"Substring match on file path. Repeat to include multiple substrings."
          ();
        arg ~id:"thread_id" ~kind:Append ~long:"thread-id"
          ~value_name:"THREAD_ID"
          ~help:"Match one or more thread ids. Repeat to include multiple threads."
          ();
        value ~id:"search" ~long:"search" ~value_name:"SEARCH"
          ~help:"Substring match against the rendered log body." ();
        flag ~id:"threadless" ~long:"threadless"
          ~help:"Include logs that do not have a thread id." ();
        value ~id:"backfill" ~long:"backfill" ~value_name:"BACKFILL"
          ~default_value:"200"
          ~value_parser:
            (Typed_int { bits = 64; signed = false; nonzero = false })
          ~help:"Number of matching rows to show before tailing." ();
        value ~id:"poll_ms" ~long:"poll-ms" ~value_name:"POLL_MS"
          ~default_value:"500"
          ~value_parser:
            (Typed_int { bits = 64; signed = false; nonzero = false })
          ~help:"Poll interval in milliseconds." ();
        flag ~id:"compact" ~long:"compact"
          ~help:"Show compact output with only time, level, and rendered log body."
          ();
      ]
    ()

(* cli/src/sandbox_setup.rs SandboxSetupCommand: parsed from the
   sandbox trailing tokens when the first is "setup"
   (parse_setup_command); ArgGroup sandbox_user required,
   user/current_user mutually exclusive, user requires codex_home. *)
let sandbox_setup_command =
  command ~name:"setup" ~bin_path:"setup" ~about:""
    ~arg_groups:[ ("sandbox_user", [ "user"; "current_user" ], true, false) ]
    ~args:
      [
        flag ~id:"elevated_sandbox_level" ~long:"elevated"
          ~help:"Set up the elevated Windows sandbox." ();
        value ~id:"user" ~long:"user" ~value_name:"USER"
          ~conflicts_with:[ "current_user" ] ~requires:[ "codex_home" ]
          ~help:"Windows user that will run Codex after managed deployment."
          ();
        flag ~id:"current_user" ~long:"current-user"
          ~conflicts_with:[ "user" ]
          ~help:"Use the current Windows user as the Codex user." ();
        value ~id:"codex_home" ~long:"codex-home" ~value_name:"DIR"
          ~help:"CODEX_HOME for the Codex user. Required with --user." ();
      ]
    ()

(* app-server/src/main.rs AppServerArgs (standalone app-server
   binary): differs from `codex app-server` by --session-source
   (SessionSource::from_startup_arg, default vscode), no startup
   config group, no subcommands, websocket auth before
   strict-config.  Debug-only --disable-plugin-startup-tasks-for-
   tests is cfg(debug_assertions) upstream and omitted, matching
   release surface. *)
let standalone_app_server_command =
  command ~name:"codex-app-server" ~bin_path:"codex-app-server" ~about:""
    ~version_flag:true
    ~args:
      (server_startup_args
      @ [
          value ~id:"cloud_skills_snapshot" ~long:"cloud-skills-snapshot"
            ~value_name:"PATH"
            ~help:"Load frozen cloud skills from a JSON snapshot instead of a live skill service."
            ();
          value ~id:"code_mode_host" ~long:"code-mode-host" ~value_name:"URL"
            ~value_parser:Code_mode_host_url
            ~help:"Connect to a remote code-mode host instead of starting a local host."
            ();
          value ~id:"listen" ~long:"listen" ~value_name:"URL"
            ~default_value:"stdio://" ~value_parser:App_server_transport
            ~help:
              "Transport endpoint URL. Supported values: `stdio://` (default), `unix://`, `unix://PATH`, `ws://IP:PORT`, `off`."
            ();
          value ~id:"session_source" ~long:"session-source"
            ~value_name:"SOURCE" ~default_value:"vscode"
            ~value_parser:Session_source
            ~help:"Session source used to derive product restrictions and metadata."
            ();
        ]
      @ websocket_auth_args
      @ [
          flag ~id:"strict_config" ~long:"strict-config"
            ~help:"Fail if config.toml contains unknown configuration fields."
            ();
          flag ~id:"remote_control" ~long:"remote-control" ~hidden:true
            ~help:"Enable remote control for this app-server process without changing persistence."
            ();
          flag ~id:"managed_daemon" ~long:"managed-daemon" ~hidden:true
            ~help:"Save loaded threads during managed daemon shutdown." ();
        ]
      @ plugin_mcp_launch_args)
    ()

(* exec-server-cli/src/lib.rs ExecServerCli (standalone
   codex-exec-server binary): flattened CliConfigOverrides
   (-c/--config, global) + ExecServerCommand, version flag;
   same command body as `codex exec-server`. *)
let standalone_exec_server_command =
  command ~name:"codex-exec-server" ~bin_path:"codex-exec-server"
    ~about:"[EXPERIMENTAL] Run the standalone exec-server service"
    ~version_flag:true
    ~args:(config_arg :: exec_server_command.args)
    ~subcommands:
      (List.map
         (fun sub ->
           {
             sub with
             bin_path = "codex-exec-server " ^ sub.name;
             about =
               (let a = sub.about in
                let n = String.length a in
                if n > 0 && a.[n - 1] = '.' then
                  String.sub a 0 (n - 1)
                else a);
           })
         exec_server_command.subcommands)
    ()

let find_command_path path =
  let rec go cmd = function
    | [] -> Some cmd
    | name :: rest -> (
        match
          List.find_opt
            (fun c -> c.name = name || c.alias = Some name)
            cmd.subcommands
        with
        | Some sub -> go sub rest
        | None -> None)
  in
  go root path

let count_args cmd =
  let rec go c =
    List.length c.args + List.length c.positionals
    + List.fold_left (fun acc s -> acc + go s) 0 c.subcommands
  in
  go cmd
