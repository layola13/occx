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

   STUB: flag tables for mcp / plugin / remote-control / exec-server /
   tcp-tunnel / git-credential / execpolicy check / app-server flatten
   groups / sandbox uninstall are placeholders (subcommand names only
   where transcribed); upstream files noted at each stub. *)

open Codex_clap

(* ---- shared building blocks ---- *)

(* codex-rs/utils/cli/src/config_override.rs CliConfigOverrides *)
let config_arg =
  arg ~id:"raw_overrides" ~kind:Append ~short:'c' ~long:"config"
    ~value_name:"key=value" ~global_:true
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
    ~global_:true ~help:"Enable a feature (repeatable)." ()

let disable_arg =
  arg ~id:"disable" ~kind:Append ~long:"disable" ~value_name:"FEATURE"
    ~global_:true ~help:"Disable a feature (repeatable)." ()

let global_args = [ config_arg; enable_arg; disable_arg ]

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
      ~value_name:"CONFIG_PROFILE_V2"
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
      ~help:"Tell the agent to use the specified directory as its working root."
      ();
    flag ~id:"worktree" ~long:"worktree" ~hidden:hide_worktree
      ~help:"Run the session in a new managed Git worktree." ();
    arg ~id:"add_dir" ~kind:Append ~long:"add-dir" ~value_name:"DIR"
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
  positional ~id:"prompt" ~value_name:"PROMPT" ~help ()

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
      flag ~id:"uncommitted" ~long:"uncommitted"
        ~conflicts_with:[ "base"; "commit"; "prompt" ]
        ~help:"Review staged, unstaged, and untracked changes." ();
      value ~id:"base" ~long:"base" ~value_name:"BRANCH"
        ~conflicts_with:[ "uncommitted"; "commit"; "prompt" ]
        ~help:"Review changes against the given base branch." ();
      value ~id:"commit" ~long:"commit" ~value_name:"SHA"
        ~conflicts_with:[ "uncommitted"; "base"; "prompt" ]
        ~help:"Review the changes introduced by a commit." ();
      value ~id:"commit_title" ~long:"title" ~value_name:"TITLE"
        ~requires:[ "commit" ]
        ~help:"Optional commit title to display in the review summary." ();
    ]

let exec_resume_command =
  command ~name:"resume" ~bin_path:"codex exec resume"
    ~about:"Resume a previous session by id or pick the most recent with --last."
    ~args:
      (prompt_options_args
      @ [
          flag ~id:"last" ~long:"last"
            ~help:
              "Resume the most recent recorded session (newest) without \
               specifying an id."
            ();
          flag ~id:"all" ~long:"all"
            ~help:"Show all sessions (disables cwd filtering)." ();
          arg ~id:"images" ~kind:Append ~delimiter:true ~long:"image" ~short:'i'
            ~value_name:"FILE"
            ~help:"Optional image(s) to attach to the prompt sent after resuming."
            ();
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
    ~about:"Run a code review against the current repository."
    ~args:review_args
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
      @ shared_args ()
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

let stub_command ~name ~about ?(hidden = false) ?(subcommands = []) () =
  (* STUB: flag table not yet transcribed; see module header. *)
  command ~name ~bin_path:("codex " ^ name) ~about ~hidden ~subcommands
    ~subcommand_required:(subcommands <> []) ()

let stub_sub ~parent ~name ~about =
  command ~name ~bin_path:("codex " ^ parent ^ " " ^ name) ~about ()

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
          ~value_name:"CONFIG_PROFILE"
          ~help:
            "Layer $CODEX_HOME/<name>.config.toml on top of the base user \
             config."
          ();
        value ~id:"cwd" ~long:"cd" ~short:'C' ~value_name:"DIR"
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
        (* STUB: codex-rs/cli/src/sandbox_uninstall.rs *)
        stub_sub ~parent:"sandbox" ~name:"uninstall" ~about:"";
      ]
    ()

let debug_command =
  command ~name:"debug" ~bin_path:"codex debug" ~about:"Debugging tools."
    ~subcommand_required:true
    ~subcommands:
      [
        command ~name:"models" ~bin_path:"codex debug models"
          ~about:"Render the raw model catalog as JSON."
          ~args:
            [
              flag ~id:"bundled" ~long:"bundled"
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
  command ~name:"resume" ~bin_path:"codex resume"
    ~about:
      "Resume a previous interactive session (picker by default; use --last \
       to continue the most recent)."
    ~args:
      ([
         flag ~id:"last" ~long:"last"
           ~help:"Continue the most recent session without showing the picker."
           ();
         flag ~id:"all" ~long:"all"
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
        prompt_positional ~help:"Optional user prompt to start the session.";
      ]
    ()

let fork_command =
  command ~name:"fork" ~bin_path:"codex fork"
    ~about:
      "Fork a previous interactive session (picker by default; use --last to \
       fork the most recent)."
    ~args:
      ([
         flag ~id:"last" ~long:"last"
           ~help:"Fork the most recent session without showing the picker." ();
         flag ~id:"all" ~long:"all"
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
        prompt_positional ~help:"Optional user prompt to start the session.";
      ]
    ()

let session_archive_command ~name ~about ~extra_args =
  command ~name ~bin_path:("codex " ^ name) ~about
    ~args:
      (remote_args @ shared_args ~hide_worktree:true ()
      @ [ strict_config_arg ] @ extra_args)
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
           ~required:true ~help:"Message text to queue." ();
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
      @ remote_args @ shared_args ~hide_worktree:true ()
      @ [ strict_config_arg ])
    ()

let migrate_rollouts_command =
  command ~name:"migrate-rollouts" ~bin_path:"codex migrate-rollouts"
    ~about:"Inspect or migrate legacy local sessions to paginated thread history."
    ~args:
      [
        flag ~id:"apply" ~long:"apply"
          ~help:
            "Publish the migration. Without this flag the command only \
             reports eligible sessions."
          ();
        arg ~id:"thread" ~kind:Append ~long:"thread" ~value_name:"THREAD_ID"
          ~help:"Restrict inspection or migration to one or more thread IDs."
          ();
        value ~id:"max_mib_per_second" ~long:"max-mib-per-second"
          ~value_name:"MIB"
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

let app_server_command =
  (* Own flags from cli/src/main.rs AppServerCommand.  STUB: flatten
     groups ServerStartupOptions (utils/cli/src/server_startup.rs),
     StartupConfigArgs + AppServerCodeModeHostArgs +
     PluginMcpLaunchArgs (app-server crate) and WebsocketAuthArgs
     (websocket-auth crate) not yet transcribed. *)
  command ~name:"app-server" ~bin_path:"codex app-server"
    ~about:"[experimental] Run the app server or related tooling."
    ~args:
      [
        value ~id:"cloud_skills_snapshot" ~long:"cloud-skills-snapshot"
          ~value_name:"PATH"
          ~help:
            "Load frozen cloud skills from a JSON snapshot instead of a live \
             skill service."
          ();
        strict_config_arg;
        value ~id:"listen" ~long:"listen" ~value_name:"URL"
          ~default_value:"stdio://"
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
              stub_sub ~parent:"app-server daemon" ~name:"start"
                ~about:"Start the local app server daemon if it is not already running.";
              stub_sub ~parent:"app-server daemon" ~name:"restart"
                ~about:"Restart the local app server daemon.";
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
              stub_sub ~parent:"app-server daemon"
                ~name:"enable-remote-control"
                ~about:
                  "Enable remote control for future starts and a currently \
                   running managed daemon.";
              stub_sub ~parent:"app-server daemon"
                ~name:"disable-remote-control"
                ~about:
                  "Disable remote control for future starts and a currently \
                   running managed daemon.";
              stub_sub ~parent:"app-server daemon" ~name:"stop"
                ~about:"Stop the local app server daemon.";
              stub_sub ~parent:"app-server daemon" ~name:"version"
                ~about:"Print local CLI and running app-server versions as JSON.";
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
      ]
    ()

(* STUB flag tables (subcommand names transcribed):
   - mcp: codex-rs/cli/src/mcp_cmd.rs McpSubcommand
   - plugin: codex-rs/cli/src/plugin_cmd.rs PluginSubcommand
     (+ marketplace_cmd.rs MarketplaceSubcommand)
   - remote-control: codex-rs/cli/src/remote_control_cmd.rs
   - exec-server: codex-rs/exec-server-cli/src/command.rs
   - tcp-tunnel: codex-rs/tcp-tunnel (Args)
   - git-credential: codex-rs/cli/src/git_credential.rs
   - execpolicy check: codex-rs/execpolicy (ExecPolicyCheckCommand) *)
let mcp_command =
  stub_command ~name:"mcp" ~about:"Manage external MCP servers for Codex."
    ~subcommands:
      (List.map
         (fun n -> stub_sub ~parent:"mcp" ~name:n ~about:"")
         [ "list"; "get"; "add"; "remove"; "login"; "logout" ])
    ()

let plugin_command =
  stub_command ~name:"plugin" ~about:"Manage Codex plugins."
    ~subcommands:
      [
        stub_sub ~parent:"plugin" ~name:"add" ~about:"";
        stub_sub ~parent:"plugin" ~name:"list" ~about:"";
        command ~name:"marketplace" ~bin_path:"codex plugin marketplace"
          ~about:"" ~subcommand_required:true
          ~subcommands:
            (List.map
               (fun n -> stub_sub ~parent:"plugin marketplace" ~name:n ~about:"")
               [ "add"; "list"; "upgrade"; "remove" ])
          ();
        stub_sub ~parent:"plugin" ~name:"remove" ~about:"";
      ]
    ()

let remote_control_command =
  stub_command ~name:"remote-control"
    ~about:
      "[experimental] Manage the app-server daemon with remote control \
       enabled."
    ~subcommands:
      (List.map
         (fun n -> stub_sub ~parent:"remote-control" ~name:n ~about:"")
         [ "start"; "stop"; "pair" ])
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
        stub_command ~name:"tcp-tunnel" ~hidden:true
          ~about:
            "Internal: forward SSH stdio or a local TCP socket through an \
             HTTP/3 CONNECT proxy."
          ();
        exec_command;
        review_command;
        login_command;
        stub_command ~name:"git-credential" ~hidden:true
          ~about:
            "Supply the existing Codex login to Git's credential-helper \
             protocol."
          ();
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
        stub_command ~name:"execpolicy" ~hidden:true
          ~about:"Execpolicy tooling."
          ~subcommands:
            [ stub_sub ~parent:"execpolicy" ~name:"check" ~about:"Check execpolicy files against a command." ]
          ();
        resume_command;
        queue_command;
        archive_command;
        delete_command;
        migrate_rollouts_command;
        migrate_nfs_db_command;
        unarchive_command;
        fork_command;
        responses_api_proxy_command;
        stub_command ~name:"exec-server"
          ~about:"[EXPERIMENTAL] Run the standalone exec-server service." ();
        features_command;
      ]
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
