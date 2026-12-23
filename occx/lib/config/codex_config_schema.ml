(* Config JSON-schema skeleton for occx (OCCX-023).

   Upstream correspondence (baseline 52baeae):
   - codex-rs/config/src/schema.rs: config_schema() builds a draft-07
     RootSchema for ConfigToml via schemars (option_add_null_type =
     false), with hand-written features_schema (known + legacy feature
     keys, additionalProperties = false), mcp_servers_schema (map of
     RawMcpServerConfig) and shell-environment-policy mutual-exclusion
     constraints; canonicalize() sorts object keys recursively;
     config_schema_json() renders pretty JSON.
   - codex-rs/config-schema/src/main.rs: CLI that writes the schema.

   Here the schema is generated from the extracted field table
   (Codex_config_fields, 109 ConfigToml fields), the enum definitions
   transcribed in Codex_config_types, and -- second pass -- every
   nested struct/enum definition extracted into Codex_config_surface
   (field names + Rust types verbatim), so definitions carry real
   properties instead of open objects.  Depth pass: schemars
   annotation rules transcribed (integer format/minimum incl.
   NonZero, float/double, allOf-$ref wrapping when a description
   rides on a reference, unit enums as oneOf with variant
   descriptions, deny_unknown_fields additionalProperties=false,
   required non-Option fields), doc descriptions for root
   properties/definitions/enum variants from the upstream generated
   core/config.schema.json, untagged/tagged union shapes
   (AskForApproval per schema.rs ConfigAskForApproval,
   GatewayOAuthConfig/Delivery, OpenAiDelivery, McpServerEnvVar,
   FeatureToml bool-or-table, apps_mcp_path_override), and the
   shell-environment-policy allOf-not constraints.  Remaining gap
   vs schemars: nested property descriptions, default values and
   range validations from #[schemars(range(..))] attributes.
   The generator interface (config_schema_json : unit -> string)
   matches upstream's shape; write_config_schema mirrors
   config-schema/src/main.rs (codex-write-config-schema --out). *)

module F = Codex_config_fields

(* minimal JSON value + pretty printer (2-space indent, serde_json style) *)
type json =
  | Null
  | Bool of bool
  | Num of string
  | Str of string
  | Arr of json list
  | Obj of (string * json) list

let escape buf s =
  Buffer.add_char buf '"';
  String.iter
    (fun c ->
      match c with
      | '"' -> Buffer.add_string buf "\\\""
      | '\\' -> Buffer.add_string buf "\\\\"
      | '\n' -> Buffer.add_string buf "\\n"
      | '\r' -> Buffer.add_string buf "\\r"
      | '\t' -> Buffer.add_string buf "\\t"
      | '\b' -> Buffer.add_string buf "\\b"
      | '\x0c' -> Buffer.add_string buf "\\f"
      | c when c < '\x20' ->
          Buffer.add_string buf (Printf.sprintf "\\u%04x" (Char.code c))
      | c -> Buffer.add_char buf c)
    s;
  Buffer.add_char buf '"'

let json_to_string value =
  let buf = Buffer.create 4096 in
  let rec emit indent = function
    | Null -> Buffer.add_string buf "null"
    | Bool b -> Buffer.add_string buf (if b then "true" else "false")
    | Num n -> Buffer.add_string buf n
    | Str s -> escape buf s
    | Arr [] -> Buffer.add_string buf "[]"
    | Arr xs ->
        Buffer.add_string buf "[\n";
        List.iteri
          (fun i x ->
            Buffer.add_string buf (String.make (indent + 2) ' ');
            emit (indent + 2) x;
            if i < List.length xs - 1 then Buffer.add_char buf ',';
            Buffer.add_char buf '\n')
          xs;
        Buffer.add_string buf (String.make indent ' ' ^ "]")
    | Obj [] -> Buffer.add_string buf "{}"
    | Obj entries ->
        Buffer.add_string buf "{\n";
        List.iteri
          (fun i (k, v) ->
            Buffer.add_string buf (String.make (indent + 2) ' ');
            escape buf k;
            Buffer.add_string buf ": ";
            emit (indent + 2) v;
            if i < List.length entries - 1 then Buffer.add_char buf ',';
            Buffer.add_char buf '\n')
          entries;
        Buffer.add_string buf (String.make indent ' ' ^ "}")
  in
  emit 0 value;
  Buffer.contents buf

(* canonicalize: sort object keys recursively (schema.rs) *)
let rec canonicalize = function
  | Arr xs -> Arr (List.map canonicalize xs)
  | Obj entries ->
      Obj
        (entries
        |> List.map (fun (k, v) -> (k, canonicalize v))
        |> List.sort (fun (a, _) (b, _) -> String.compare a b))
  | v -> v

let type_schema t = Obj [ ("type", Str t) ]

let enum_schema values =
  Obj
    [
      ("type", Str "string");
      ("enum", Arr (List.map (fun v -> Str v) values));
    ]

(* enum spellings transcribed from the same sources as Codex_config_types *)
let enum_definitions =
  [
    ("SandboxMode", [ "read-only"; "workspace-write"; "danger-full-access" ]);
    ( "AskForApproval",
      [ "untrusted"; "on-request"; "granular"; "never" ] );
    ("ApprovalsReviewer", [ "user"; "auto_review"; "guardian_subagent" ]);
    ("TrustLevel", [ "trusted"; "untrusted" ]);
    ("WebSearchMode", [ "disabled"; "cached"; "indexed"; "live" ]);
    ("ReasoningSummary", [ "auto"; "concise"; "detailed"; "none" ]);
    ("Verbosity", [ "low"; "medium"; "high" ]);
    ("Personality", [ "none"; "friendly"; "pragmatic" ]);
    ("ForcedLoginMethod", [ "chatgpt"; "api" ]);
    ( "AuthCredentialsStoreMode",
      [ "file"; "keyring"; "auto"; "ephemeral" ] );
    ( "OAuthCredentialsStoreMode",
      [ "auto"; "file"; "keyring"; "disabled" ] );
    ( "UriBasedFileOpener",
      [ "vscode"; "vscode-insiders"; "windsurf"; "cursor"; "none" ] );
    ("HistoryPersistence", [ "save-all"; "none" ]);
    ("AutoCompactTokenLimitScope", [ "total"; "body_after_prefix" ]);
  ]

(* Doc-comment descriptions transcribed from the upstream generated
   core/config.schema.json at baseline 52baeae (schemars emits the
   Rust doc comments verbatim): root ConfigToml properties,
   definition descriptions, and unit-enum variant descriptions.
   Nested property descriptions remain a registered long tail. *)
let root_property_descriptions = [
  ("agents", "Agent-related settings (thread limits, etc.).");
  ("allow_login_shell", "Whether the model may request a login shell for shell-based tools. Default to `true`\n\nIf `true`, the model may request a login shell (`login = true`), and omitting `login` defaults to using a login shell. If `false`, the model can never use a login shell: `login = true` requests are rejected, and omitting `login` defaults to a non-login shell.");
  ("allow_symlinked_codex_home", "Allow macOS sandbox writable roots at or beneath CODEX_HOME to traverse symlinks. Read only from the host's user config at startup; defaults to false. This grants no write access by itself, but trusts symlink targets even if they change between commands or lie outside CODEX_HOME. This setting has no effect on Linux or Windows.");
  ("analytics", "When `enabled` is `false`, disables OpenAI analytics across Codex product surfaces on this machine. Custom OTLP metrics exporters are controlled by `otel.metrics_exporter`. When unset, the default depends on the client.");
  ("approval_policy", "Default approval policy for executing commands.");
  ("approvals_reviewer", "Configures who approval requests are routed to for review once they have been escalated. This does not disable separate safety checks such as ARC.");
  ("apps", "Settings for app-specific controls.");
  ("apps_mcp_product_sku", "Optional product SKU forwarded on host-owned Codex Apps MCP requests.");
  ("audio", "Machine-local realtime audio device preferences used by realtime voice.");
  ("auto_review", "Optional policy instructions for the guardian auto-reviewer.");
  ("background_terminal_max_timeout", "Maximum poll window for background terminal output (`write_stdin`), in milliseconds. Default: `300000` (5 minutes).");
  ("chatgpt_base_url", "Base URL for requests to ChatGPT (as opposed to the OpenAI API).");
  ("check_for_update_on_startup", "When `true`, checks for Codex updates on startup and surfaces update prompts. Set to `false` only if your Codex updates are centrally managed. Defaults to `true`.");
  ("cli_auth_credentials_store", "Preferred backend for storing CLI auth credentials. file (default): Use a file in the Codex home directory. keyring: Use an OS-specific keyring service. auto: Use the keyring if available, otherwise use a file.");
  ("cloud", "Cloud-owned feature settings.");
  ("code_mode", "Code Mode session settings.");
  ("compact_prompt", "Compact prompt used for history compaction.");
  ("daybreak", "Default Daybreak preference for new threads and non-interactive turns.");
  ("default_permissions", "Default permissions profile to apply. Names starting with `:` refer to built-in profiles; other names are resolved from the `[permissions]` table.");
  ("desktop", "Opaque desktop settings stored alongside the rest of config.toml.");
  ("developer_instructions", "Developer instructions inserted as a `developer` role message.");
  ("disable_paste_burst", "Legacy fallback for `tui.disable_paste_burst`. Prefer the setting under `[tui]`.");
  ("experimental_realtime_start_instructions", "Experimental / do not use. Replaces the built-in realtime start instructions inserted into developer messages when realtime becomes active.");
  ("experimental_realtime_webrtc_call_base_url", "Experimental / do not use. Overrides only the WebRTC realtime call creation base URL. This is separate from `experimental_realtime_ws_base_url` because WebRTC call creation is HTTP, while sideband control is websocket.");
  ("experimental_realtime_ws_backend_prompt", "Experimental / do not use. Overrides only the realtime conversation websocket transport instructions (the `Op::RealtimeConversation` `/ws` session.update instructions) without changing normal prompts.");
  ("experimental_realtime_ws_base_url", "Experimental / do not use. Overrides only the realtime conversation websocket transport base URL (the `Op::RealtimeConversation` `/v1/realtime` connection) without changing normal provider HTTP requests.");
  ("experimental_realtime_ws_model", "Experimental / do not use. Selects the realtime websocket model/snapshot used for the `Op::RealtimeConversation` connection.");
  ("experimental_realtime_ws_startup_context", "Experimental / do not use. Replaces the synthesized realtime startup context appended to websocket session instructions. An empty string disables startup context injection entirely.");
  ("experimental_thread_store", "Experimental / do not use. Selects the thread store implementation.");
  ("features", "Centralized feature flags (new). Prefer this over individual toggles.");
  ("feedback", "When `false`, disables feedback collection across Codex product surfaces. Defaults to `true`.");
  ("file_opener", "Optional URI-based file opener. If set, citations to files in the model output will be hyperlinked using the specified URI scheme.");
  ("forced_chatgpt_workspace_id", "When set, restricts ChatGPT login to one or more workspace identifiers.");
  ("forced_login_method", "When set, restricts the login mechanism users may use.");
  ("ghost_snapshot", "Compatibility-only settings retained so legacy `ghost_snapshot` config still loads.");
  ("goals", "Goal-related settings.");
  ("hide_agent_reasoning", "When set to `true`, `AgentReasoning` events will be hidden from the UI/output. Defaults to `false`.");
  ("history", "Settings that govern if and what will be written to `~/.codex/history.jsonl`.");
  ("hooks", "Lifecycle hooks configured inline in TOML plus user-level overrides.");
  ("include_apps_instructions", "Whether to inject the `<apps_instructions>` developer block.");
  ("include_collaboration_mode_instructions", "Whether to inject the `<collaboration_mode>` developer block.");
  ("include_environment_context", "Whether to inject the `<environment_context>` user block.");
  ("include_environment_context_time", "Whether environment context includes the current date and timezone.");
  ("include_permissions_instructions", "Whether to inject the `<permissions instructions>` developer block.");
  ("instructions", "System instructions.");
  ("log_dir", "Directory for log files. Setting this value explicitly also routes the SQLite logs database here and enables the TUI text log in this directory. When unset, log files use `$CODEX_HOME/log` and SQLite logs use `sqlite_home`. Existing SQLite logs in `sqlite_home` are not migrated automatically. A managed `sqlite_home` requirement keeps SQLite logs in that required directory.");
  ("marketplaces", "User-level marketplace entries keyed by marketplace name.");
  ("mcp_enterprise_managed_auth", "Trusted enterprise IdP shared by EMA-enabled MCP servers and plugins.");
  ("mcp_oauth_callback_port", "Optional fixed port for the local HTTP callback server used during MCP OAuth login. When unset, Codex will bind to an ephemeral port chosen by the OS.");
  ("mcp_oauth_callback_url", "Optional redirect URI to use during MCP OAuth login. When set, this URI is used in the OAuth authorization request instead of the local listener address. The local callback listener still binds to 127.0.0.1 (using `mcp_oauth_callback_port` when provided).");
  ("mcp_oauth_credentials_store", "Local MCP OAuth credential storage policy. keyring: Use an OS-specific keyring service. https://github.com/openai/codex/blob/main/codex-rs/rmcp-client/src/oauth.rs#L2 file: Use a file in the Codex home directory. auto (default): Use the OS-specific keyring service if available, otherwise use a file. disabled: Skip local credential reads, writes, deletes, and OAuth login.");
  ("mcp_optional_startup_grace_ms", "Milliseconds to wait for optional MCP servers while building the initial tool catalog.\n\nDefaults to 1000. Set to 0 to disable the shared grace and wait for each server's configured `startup_timeout_sec` instead.");
  ("mcp_servers", "Definition for MCP servers that Codex can reach out to for tool calls.");
  ("memories", "Memories subsystem settings.");
  ("model", "Optional override of model selection.");
  ("model_auto_compact_token_limit", "Token usage threshold triggering auto-compaction of conversation history.");
  ("model_auto_compact_token_limit_scope", "Controls whether the auto-compaction limit applies to the full context or only to tokens after the carried prefix in the current compaction window.");
  ("model_catalog_json", "Optional path to a JSON model catalog (applied on startup only). Per-thread `config` overrides are accepted but do not reapply this (no-ops).");
  ("model_context_window", "Size of the context window for the model, in tokens.");
  ("model_instructions_file", "Optional path to a file containing model instructions that will override the built-in instructions for the selected model. Users are STRONGLY DISCOURAGED from using this field, as deviating from the instructions sanctioned by Codex will likely degrade model performance.");
  ("model_post_turn_compact_threshold_percent", "Percentage of the usable context window that triggers compaction after a final response. Existing auto-compaction limits still apply. Omitted or zero disables turn-end compaction; valid values are 0–100.");
  ("model_provider", "Provider to use from the model_providers map.");
  ("model_providers", "User-defined provider entries that extend the built-in list. Built-in IDs cannot be overridden.");
  ("model_verbosity", "Optional verbosity control for GPT-5 models (Responses API `text.verbosity`).");
  ("notice", "Collection of in-product notices (different from notifications) See [`crate::types::Notice`] for more details");
  ("notify", "Optional external command to spawn for end-user notifications.");
  ("openai_base_url", "Base URL override for the built-in `openai` model provider.");
  ("orchestrator", "Orchestrator-owned feature settings.");
  ("oss_provider", "Preferred OSS provider for local models, e.g. \"lmstudio\" or \"ollama\".");
  ("otel", "OTEL configuration.");
  ("permissions", "Named permissions profiles.");
  ("personality", "Deprecated: `friendly` and `pragmatic` no longer select a style.");
  ("plugins", "Default and per-plugin settings keyed by exact `<plugin>@<marketplace>` IDs.");
  ("profile", "Profile to use from the `profiles` map.");
  ("profiles", "Named profiles to facilitate switching between different configurations.");
  ("project_doc_fallback_filenames", "Ordered list of fallback filenames to look for when AGENTS.md is missing.");
  ("project_doc_max_bytes", "Maximum total bytes of project instruction content across all selected environments.");
  ("project_root_markers", "Markers used to detect the project root when searching parent directories for `.codex` folders. Defaults to [\".git\"] when unset.");
  ("realtime", "Experimental / do not use. Realtime websocket session selection. `version` controls v1/v2 and `type` controls conversational/transcription.");
  ("responses", "Controls how Codex processes model responses.");
  ("responses_api_metadata", "Bounded, product-owned metadata attached to every Responses API request.");
  ("review_model", "Review model override used by the `/review` feature.");
  ("rollout_trace", "Capture limits for local rollout traces when recording is enabled.");
  ("sandbox_mode", "Sandbox mode to use.");
  ("sandbox_workspace_write", "Sandbox configuration to apply if `sandbox` is `WorkspaceWrite`.");
  ("service_tier", "Optional explicit service tier request id for new turns (for example `default`, `priority`, or `flex`; legacy `fast` also works).");
  ("show_raw_agent_reasoning", "When set to `true`, `AgentReasoningRawContentEvent` events will be shown in the UI/output. Defaults to `false`.");
  ("skills", "User-level skill config entries keyed by SKILL.md path.");
  ("sqlite_home", "Directory where Codex stores the SQLite state DB. Defaults to `$CODEX_SQLITE_HOME` when set. Otherwise uses `$CODEX_HOME`.");
  ("suppress_unstable_features_warning", "Suppress warnings about unstable (under development) features.");
  ("thread_unload_delay_secs", "Seconds app-server waits to unload an idle thread after its last subscriber leaves. Automatic progress subscriptions alone do not keep a reloadable child loaded once its owner leaves. The delay restarts when the last observer leaves. Unloading releases the thread's MCP connections. State held only by an MCP server can be lost when its last connection closes. Defaults to 60 seconds. Zero unloads immediately. Resolved per thread at load time.");
  ("tool_output_token_limit", "Token budget applied when storing tool/function outputs in the context manager.");
  ("tool_suggest", "Additional discoverable tools that can be suggested for installation.");
  ("tools", "Nested tools section for feature toggles");
  ("tui", "Collection of settings that are specific to the TUI.");
  ("web_search", "Controls the web search tool mode: disabled, cached, indexed, or live.");
  ("windows", "Windows-specific configuration.");
]

let definition_descriptions = [
  ("AbsolutePathBuf", "A path that is guaranteed to be absolute and normalized (though it is not guaranteed to be canonicalized or exist on the filesystem).\n\nIMPORTANT: When deserializing an `AbsolutePathBuf`, a base path must be set using [AbsolutePathBufGuard::new]. If no base path is set, the deserialization will fail unless the path being deserialized is already absolute.");
  ("AgentsOverviewGrouping", "Last selected grouping in Agent Command Center.");
  ("AltScreenMode", "Controls whether the TUI uses the terminal's alternate screen buffer.\n\n- `auto` (default): Use the alternate screen unless the SSH terminal needs native scrollback for text selection and copying. - `always`: Always use alternate screen mode. - `never`: Never use alternate screen mode. Runs in inline mode, preserving scrollback.\n\nThe CLI flag `--no-alt-screen` can override this setting at runtime.");
  ("AnalyticsConfigToml", "Analytics settings loaded from config.toml. Fields are optional so we can apply defaults.");
  ("AppConfig", "Config values for a single app/connector.");
  ("AppLinkConfig", "Approval settings for a connected account within an app.");
  ("AppLinksConfig", "Account settings for a single app.");
  ("AppToolConfig", "Per-tool settings for a single app tool.");
  ("AppToolsConfig", "Tool settings for a single app.");
  ("ApprovalsReviewer", "Configures who approval requests are routed to for review. Examples include sandbox escapes, blocked network access, MCP approval prompts, and ARC escalations. Eligible OpenAI sessions default to `auto_review`. `user` requests manual review. `auto_review` uses a carefully prompted subagent to gather relevant context and apply a risk-based decision framework before approving or denying the request. The legacy value `guardian_subagent` is accepted for compatibility.");
  ("AppsConfigToml", "App/connector settings loaded from `config.toml`.");
  ("AppsDefaultConfig", "Default settings that apply to all apps.");
  ("AskForApproval", "Determines the conditions under which the user is consulted to approve running the command proposed by Codex.");
  ("AsyncClassifierMode", "Legacy classifier modes retained for configuration and model-catalog compatibility.");
  ("AsyncCompactionConfigToml", "Background compaction settings. A threshold alone does not enable the feature.");
  ("AuthCredentialsStoreMode", "Determine where Codex should store CLI auth credentials.");
  ("AutoCompactTokenLimitScope", "Selects which part of the active context is charged against `model_auto_compact_token_limit`.");
  ("AwsAuthRefreshConfig", "Command used to refresh AWS credentials for a model provider.");
  ("AwsSigV4Config", "AWS SigV4 action selected by an exact-host, method, and path MITM hook.");
  ("BodySecretSubstitutionConfig", "Exact opaque placeholders scoped by their enclosing host/method/path MITM hook.");
  ("CloudToml", "Cloud-owned feature settings.");
  ("ConfigProfile", "Collection of common configuration options that a user can define as a unit in `config.toml`.");
  ("CopyOnSelect", "When mouse selections are copied on release.");
  ("CredentialAuthMethod", "Authentication formats supported by declarative credential providers.");
  ("CredentialExportConfig", "Command used to export credentials for a model provider.");
  ("CredentialPermissionsToml", "In `requirements.toml`, `[permissions.credentials]` sets shared credential policy and `[permissions.<profile>.credentials]` sets policy for a named profile. Omit the shared table until it contains a supported policy setting. In `config.toml`, credentials use the named-profile form alongside filesystem and network.");
  ("CredentialProviderConfig", "Declarative description of an environment-backed credential family.");
  ("CurrentTimeReminderDeliveryMode", "Which inference boundaries may receive current-time reminders.");
  ("ExternalConfigMigrationPrompts", "Settings for notices we display to users via the tui and app-server clients (primarily the Codex IDE extension). NOTE: these are different from notifications - notices are warnings, NUX screens, acknowledgements, etc.");
  ("FeatureToggleToml", "Optional enablement of a configured feature.");
  ("FileSystemAccessMode", "Access mode for a filesystem entry.\n\nWhen two equally specific entries target the same path, we compare these by conflict precedence rather than by capability breadth: `deny` beats `write`, and `write` beats `read`.");
  ("ForcedChatgptWorkspaceIds", "Backward-compatible shape for ChatGPT workspace login restrictions in config.toml.");
  ("GuardianV2ConfigToml", "User-configurable prompt, approval, and context settings for Guardian v2.");
  ("GuardianV2ReviewScopeConfigToml", "Optional tool-call categories available to the Guardian v2 classifier.");
  ("GuardianV2TranscriptConfigToml", "Bounds and optional sources for the Guardian v2 conversation transcript.");
  ("GuardianV2TranscriptSource", "Optional conversation sources available to the Guardian v2 classifier.");
  ("GuardianV3ConfigToml", "User-configurable settings for Guardian V3.");
  ("History", "Settings that govern if and what will be written to `~/.codex/history.jsonl`.");
  ("ImageGenerationStorage", "Where the app server saves generated images when a write succeeds.");
  ("ImageGenerationToolConfig", "Storage settings for the native image generation tool.");
  ("KeybindingsSpec", "One action binding value in config.\n\nThis accepts either:\n\n1. A single key or chord string (`\"ctrl-a\"` or `\"ctrl-x ctrl-s\"`). 2. A list of alternative bindings (`[\"ctrl-a\", \"ctrl-x ctrl-s\"]`).\n\nAn empty list explicitly unbinds the action in that scope. Because an explicit empty list is still a configured value, runtime resolution must not fall through to global or built-in defaults for that action.");
  ("McpEmaTokenEndpointAuthMethod", "Token endpoint authentication selected by a confidential EMA client registration.");
  ("McpServerAuth", "Authentication flow for an HTTP MCP server. Explicit credentials take precedence for OAuth and ChatGPT; EMA rejects alternate credentials and fallback.");
  ("McpServerOAuthConfig", "Client settings for MCP OAuth login or enterprise token exchange.");
  ("McpServerToolConfig", "Per-tool settings for a single MCP server tool.");
  ("McpStartupReadiness", "Readiness needed before startup can expose this server's tools to the model.");
  ("MemoriesToml", "Memories settings loaded from config.toml.");
  ("MicrophoneChannels", "Selected microphone inputs. Scalars preserve existing single-channel configuration.");
  ("ModelProviderAuthInfo", "Configuration for obtaining a provider bearer token from a command.");
  ("ModelProviderAwsAuthInfo", "AWS SigV4 auth configuration for a model provider.");
  ("ModelProviderCapabilities", "Overrides for the optional API features supported by a custom provider.");
  ("ModelProviderInfo", "Serializable representation of a provider definition.");
  ("OAuthCredentialsStoreMode", "Local MCP OAuth credential storage policy.");
  ("OpenAiDelivery", "How to forward the model provider's selected credential to the gateway.");
  ("OrchestratorToml", "Orchestrator-owned feature settings.");
  ("OtelConfigToml", "OTEL settings loaded from config.toml. Fields are optional so we can apply defaults.");
  ("OtelExporterKind", "Which OTEL exporter to use.");
  ("Personality", "Deprecated: `friendly` and `pragmatic` no longer select a style.");
  ("PluginMcpServerConfig", "Policy settings for a plugin-provided MCP server.\n\nThis intentionally excludes transport settings: plugin manifests own how the MCP server is launched, while host config owns enablement, auth, and tool policy.");
  ("PluginsConfigToml", "Plugin activation and capability settings loaded from configuration layers.");
  ("PluginsDefaultConfig", "Default activation settings for installed plugins.");
  ("Preset", "One reusable prompt or slash command submitted through the TUI composer.");
  ("ProfileTui", "TUI settings supported inside a named profile.");
  ("ProxySecretSource", "A credential source in the trusted proxy process, never in the executor environment.");
  ("RawMcpServerConfig", "Raw MCP config shape used for deserialization and supported-field JSON Schema generation.\n\nFields that are accepted only to produce targeted validation errors should be skipped in the generated schema.\n\nKeep `TryFrom<RawMcpServerConfig> for McpServerConfig` exhaustively destructuring this struct so new TOML fields cannot be added here without updating the validation/mapping logic that produces [`McpServerConfig`].");
  ("ReasoningEffort", "A non-empty reasoning effort value advertised by the model.");
  ("ReasoningSummary", "A summary of the reasoning performed by the model. This can be useful for debugging and understanding the model's reasoning process. See https://platform.openai.com/docs/guides/reasoning?api-mode=responses#reasoning-summaries");
  ("RemoteCompactionSupport", "Remote context-compaction protocols supported by a model provider.");
  ("RemoteMessageBoardConfigToml", "Connection settings for a remote message board.");
  ("ResumeCwdMode", "Working directory to use when resuming or forking a session.");
  ("RightClickPaste", "Right-click text paste when the fullscreen TUI has no selection.");
  ("RolloutTraceToml", "Storage budgets for one native rollout trace, shared by the root and its children.");
  ("SendMessageToUserAsyncConfigToml", "Controls which agents can send async user messages and how they call the tool.");
  ("SessionPickerViewMode", "Preferred layout for the resume/fork session picker.");
  ("ShellEnvironmentPolicyFilter", "Assigns a shell environment variable pattern to the include-only or exclude set. Includes do not re-add variables removed by another exclude pattern.");
  ("ShellEnvironmentPolicyToml", "Policy for building the `env` when spawning a process via shell-like tools.");
  ("SkillCatalogLayout", "How skills are presented in the model-visible catalog.");
  ("SleepToolMode", "How the sleep tool is selected when its feature gate is enabled.");
  ("StatusLineProviderId", "The configured MCP server and advertised tool name identify a status line provider.");
  ("StatusLineSelection", "An explicit default overrides an MCP provider from a lower configuration layer.");
  ("ToolExposureSurface", "A model-facing surface on which a tool can be exposed.");
  ("ToolResultLogConfig", "Limit for the text included in `codex.tool_result` log records. This does not affect model-visible output. Raising it can expose more tool data to logs.");
  ("TranscriptFormat", "Transcript encoding shared by rendering, provenance instructions and budget recovery.");
  ("TrustLevel", "Represents the trust level for a project directory. This determines the approval policy and sandbox mode applied.");
  ("Tui", "Collection of settings that are specific to the TUI.");
  ("TuiAgentsKeymap", "Shortcuts specific to the shared agents overview.");
  ("TuiApprovalKeymap", "Approval overlay keybindings.");
  ("TuiChatKeymap", "Chat context keybindings.");
  ("TuiComposerKeymap", "Composer context keybindings. These override corresponding `global` actions.");
  ("TuiEditorKeymap", "Editor context keybindings for text editing inside text areas.");
  ("TuiEffects", "Optional visual effects. Disabling an effect preserves its underlying activity.");
  ("TuiGlobalKeymap", "Global keybindings. These are used when a context does not define an override.");
  ("TuiKeymap", "Raw keymap configuration from `[tui.keymap]`.\n\nEach context contains action-level overrides. Missing actions inherit from built-in defaults, and selected chat/composer actions can fall back through `global` during runtime resolution.\n\nThis type is intentionally a persistence shape, not the structure used by input handlers. Runtime consumers should resolve it into `RuntimeKeymap` first so precedence, empty-list unbinding, and duplicate-key validation are applied consistently.");
  ("TuiListKeymap", "List selection context keybindings for popup-style selectable lists.");
  ("TuiPagerKeymap", "Pager context keybindings for transcript and static overlays.");
  ("TuiRendering", "Optional rich renderers. Disabled renderers preserve the original source.");
  ("TuiVimNormalKeymap", "Vim normal-mode keybindings for modal editing inside text areas.\n\nActions that use uppercase letters (like `A` for append-line-end) should be specified as `shift-a` in config; the runtime matcher handles cross-terminal shift-reporting differences automatically.");
  ("TuiVimOperatorKeymap", "Vim operator-pending keybindings for modal editing inside text areas.\n\nThis context is active only while waiting for a motion after `d` or `y`. Repeating the operator key (`dd`, `yy`) targets the entire line. Pressing `Esc` cancels the pending operator and returns to normal mode without modifying text.");
  ("TuiVimSearchKeymap", "Search motions shared by Vim normal and operator-pending input.");
  ("TuiVimTextObjectKeymap", "Vim text-object keybindings for modal editing inside text areas.");
  ("Verbosity", "Controls output length/detail on GPT-5 models via the Responses API. Serialized with lowercase values to match the OpenAI API.");
  ("WireApi", "Wire protocol that the provider speaks.");
]

let enum_variant_descriptions = [
  ("AltScreenMode", [("auto", "Use the alternate screen unless the SSH terminal needs native scrollback for text selection and copying."); ("always", "Always use alternate screen mode."); ("never", "Never use alternate screen (inline mode only).")]);
  ("AuthCredentialsStoreMode", [("file", "Persist credentials in CODEX_HOME/auth.json."); ("keyring", "Persist credentials in the keyring. Fail if unavailable."); ("auto", "Use keyring when available; otherwise, fall back to a file in CODEX_HOME."); ("ephemeral", "Store credentials in memory only for the current process.")]);
  ("AutoCompactTokenLimitScope", [("total", "Count the full active context against the limit."); ("body_after_prefix", "Count sampled output and later growth after the carried window prefix.")]);
  ("CircuitBreakAction", [("default", "Emit the warning and interrupt without structured error details."); ("strict", "Emit the same warning and interruption, with structured error details.")]);
  ("CopyOnSelect", [("auto", "Use the terminal-specific default."); ("always", "Copy every nonempty transcript, footer, or composer mouse selection on release."); ("never", "Require an explicit copy action.")]);
  ("CurrentTimeReminderDeliveryMode", [("any_inference", "Allow a reminder before any inference request once the interval is due."); ("after_user_or_tool_output", "Allow reminders after user input or tool output; new context windows still force one.")]);
  ("HistoryPersistence", [("save-all", "Save all history entries to disk."); ("none", "Do not write history to disk.")]);
  ("ImageGenerationStorage", [("codex_home", "Save on the app server under CODEX_HOME."); ("workspace", "Save in the default executor's working directory using its filesystem permissions.")]);
  ("McpServerAuth", [("oauth", "Use stored MCP OAuth credentials when available. Starting an OAuth login is a separate operation."); ("chatgpt", "Use the current ChatGPT session for servers on the trusted first-party ChatGPT origin. If no ChatGPT session provider is available, startup can still fall back to stored OAuth credentials."); ("ema_auth", "Exchange an enterprise IdP refresh token or, if none was issued, a current ID token for resource-specific authorization. Alternate credentials and ordinary OAuth fallback are not permitted.")]);
  ("McpStartupReadiness", [("connection", "Use the live connection to determine startup readiness."); ("catalog", "Allow a valid cached tool catalog while the live connection starts. Tool execution still requires the current connection.")]);
  ("NotificationCondition", [("unfocused", "Emit TUI notifications only while the terminal is unfocused."); ("always", "Emit TUI notifications regardless of terminal focus.")]);
  ("OAuthCredentialsStore", [("keyring", "Encrypt credentials using a passphrase kept in the OS keyring."); ("file", "Store credentials in plaintext in `$CODEX_HOME/secrets/gateway_oauth.json`.")]);
  ("OAuthCredentialsStoreMode", [("auto", "Prefer `Keyring` and use `File` when keyring storage is unavailable. Once an MCP client loads credentials from one store, that client keeps the resolved store for its lifetime so refreshes cannot switch to a possibly stale credential source. Credentials stored in the keyring will only be readable by Codex unless the user explicitly grants access via OS-level keyring access."); ("file", "CODEX_HOME/.credentials.json This file will be readable to Codex and other applications running as the same user."); ("keyring", "Keyring when available, otherwise fail."); ("disabled", "Skip local MCP OAuth credential storage and login. Use credentials supplied by the host.")]);
  ("OtelHttpProtocol", [("binary", "Binary payload"); ("json", "JSON payload")]);
  ("RecentNotes", [("none", "Skip the recent notes lookup."); ("names", "List paths and metadata."); ("content", "Include bounded note text where supported, otherwise list paths and metadata.")]);
  ("RemoteCompactionSupport", [("unsupported", "Use local compaction instead of a provider compaction protocol."); ("v2", "Send `compaction_trigger` items over the Responses endpoint.")]);
  ("ResponseProcessMode", [("streaming", "Process items as they arrive. A tool can start before its response is complete."); ("after_complete_response", "Process buffered items in order after the response completes, synchronous post-hooks finish, and any budget charges are posted.")]);
  ("ResumeCwdMode", [("current", "Use the directory where Codex was launched."); ("session", "Use the latest working directory recorded in the selected session.")]);
  ("RightClickPaste", [("auto", "Enable on Windows/WSL/Linux, except recognized terminal-owned paste paths."); ("on", "Enable on supported local platforms; selection and terminal-owned paste still win."); ("off", "Leave right-click paste to the terminal.")]);
  ("RuntimeAuthMode", [("dual_header", "Send the actor credential and a runtime assertion together during migration."); ("assertion_only", "Send only the runtime assertion as the request credential.")]);
  ("ShellEnvironmentPolicyInherit", [("core", "\"Core\" environment variables for the platform. On UNIX, this would include HOME, LOGNAME, PATH, SHELL, and USER, among others."); ("all", "Inherits the full environment from the parent process."); ("none", "Do not inherit any environment variables from the parent process.")]);
  ("SleepToolMode", [("model_driven", "Preserve the existing model and legacy clock configuration defaults."); ("always_on", "Register sleep regardless of the model or legacy clock configuration.")]);
  ("ToolExposureSurface", [("code_mode", "Nested tools available to Code Mode scripts."); ("deferred", "Tools discovered later through tool search."); ("direct", "Tools present in the model's initial tool list.")]);
  ("TranscriptFormat", [("line", "Numbered entries with a role prefix and unescaped text."); ("json", "Host-owned metadata with message text escaped as a JSON string.")]);
  ("TuiPetAnchor", [("composer", "Anchor the pet to the bottom of the current TUI composer viewport."); ("screen-bottom", "Anchor the pet to the physical bottom of the terminal screen.")]);
  ("WireApi", [("responses", "The Responses API exposed by OpenAI at `/v1/responses`.")]);
]

let with_description description schema =
  if description = "" then schema
  else
    match schema with
    | Obj [ ("$ref", _ as ref_entry) ] ->
        Obj [ ("allOf", Arr [ Obj [ ref_entry ] ]); ("description", Str description) ]
    | Obj entries ->
        Obj (("description", Str description) :: entries)
    | other -> other

let definition_description name =
  Option.value (List.assoc_opt name definition_descriptions) ~default:""

(* schemars unit-enum shape: oneOf of single-value string enums *)
let enum_definition_schema name values =
  let variant_descriptions =
    Option.value (List.assoc_opt name enum_variant_descriptions)
      ~default:[]
  in
  let schema =
    if variant_descriptions = [] then enum_schema values
    else
      Obj
        [
          ( "oneOf",
            Arr
              (List.map
                 (fun value ->
                   let description =
                     Option.value
                       (List.assoc_opt value variant_descriptions)
                       ~default:""
                   in
                   with_description description
                     (Obj
                        [
                          ("type", Str "string");
                          ("enum", Arr [ Str value ]);
                        ]))
                 values) );
        ]
  in
  with_description (definition_description name) schema

(* schemars numeric annotations *)
let numeric_schema rust_type =
  let integer format minimum =
    Obj
      ([
         ("type", Str "integer");
         ("format", Str format);
       ]
      @
      match minimum with
      | None -> []
      | Some minimum -> [ ("minimum", Num minimum) ])
  in
  match rust_type with
  | "u8" -> Some (integer "uint8" (Some "0.0"))
  | "u16" -> Some (integer "uint16" (Some "0.0"))
  | "u32" -> Some (integer "uint32" (Some "0.0"))
  | "u64" -> Some (integer "uint64" (Some "0.0"))
  | "usize" -> Some (integer "uint" (Some "0.0"))
  | "i32" -> Some (integer "int32" None)
  | "i64" -> Some (integer "int64" None)
  | "NonZeroU64" -> Some (integer "uint64" (Some "1.0"))
  | "NonZeroUsize" -> Some (integer "uint" (Some "1.0"))
  | "f32" -> Some (Obj [ ("type", Str "number"); ("format", Str "float") ])
  | "f64" -> Some (Obj [ ("type", Str "number"); ("format", Str "double") ])
  | _ -> None

let ref_schema name = Obj [ ("$ref", Str ("#/definitions/" ^ name)) ]

(* Rust type -> schema, for the field kinds we can resolve today *)
let schema_of_field (field : F.field) =
  let inner =
    let t = field.rust_type in
    if String.length t > 8 && String.sub t 0 7 = "Option<" then
      String.sub t 7 (String.length t - 8)
    else t
  in
  match inner with
  | "String" | "AbsolutePathBuf" -> type_schema "string"
  | "bool" -> type_schema "boolean"
  | _ when numeric_schema inner <> None -> Option.get (numeric_schema inner)
  | "SandboxMode" -> ref_schema "SandboxMode"
  | "AskForApproval" -> ref_schema "AskForApproval"
  | "ApprovalsReviewer" -> ref_schema "ApprovalsReviewer"
  | "WebSearchMode" -> ref_schema "WebSearchMode"
  | "ReasoningSummary" -> ref_schema "ReasoningSummary"
  | "Verbosity" -> ref_schema "Verbosity"
  | "Personality" -> ref_schema "Personality"
  | "ForcedLoginMethod" -> ref_schema "ForcedLoginMethod"
  | "AuthCredentialsStoreMode" -> ref_schema "AuthCredentialsStoreMode"
  | "OAuthCredentialsStoreMode" -> ref_schema "OAuthCredentialsStoreMode"
  | "UriBasedFileOpener" -> ref_schema "UriBasedFileOpener"
  | "AutoCompactTokenLimitScope" -> ref_schema "AutoCompactTokenLimitScope"
  | "ReasoningEffort" ->
      Obj [ ("type", Str "string"); ("minLength", Num "1") ]
  | _ when field.name = "features" -> ref_schema "FeaturesToml"
  | _ when field.name = "mcp_servers" -> ref_schema "McpServers"
  | _ -> (
      match field.kind with
      | F.Array -> Obj [ ("type", Str "array") ]
      | F.Map ->
          Obj
            [
              ("type", Str "object");
              ("additionalProperties", Bool true);
            ]
      | F.Table -> Obj [ ("type", Str "object") ]
      | F.Any -> Obj []
      | F.String -> type_schema "string"
      | F.Boolean -> type_schema "boolean"
      | F.Integer -> type_schema "integer"
      | F.Enum -> type_schema "string")

(* features_schema (schema.rs): known + legacy keys, no additional
   properties.  Structured features accept bool or table upstream; the
   skeleton emits boolean-or-object for those keys. *)
(* schema.rs features_schema: structured features are
   FeatureToml<Config> = anyOf [bool, Config]; guardian thread
   context/v3 housekeeper keys are skipped; artifact skipped. *)
let structured_feature_configs =
  [
    ("code_mode", "CodeModeConfigToml");
    ("code_mode_host", "CodeModeHostConfigToml");
    ("non_prefixed_mcp_tool_names", "NonPrefixedMcpToolNamesConfigToml");
    ("guardianv2", "GuardianV2ConfigToml");
    ("guardianv3", "GuardianV3ConfigToml");
    ("multi_agent_v2", "MultiAgentV2ConfigToml");
    ("async_compaction", "AsyncCompactionConfigToml");
    ("token_budget", "TokenBudgetConfigToml");
    ("context_management", "ContextManagementConfigToml");
    ("rollout_budget", "RolloutBudgetConfigToml");
    ("current_time_reminder", "CurrentTimeReminderConfigToml");
    ("sleep_tool", "SleepToolConfigToml");
    ("send_message_to_user_async", "SendMessageToUserAsyncConfigToml");
    ("runtime_agent_instances", "RuntimeAgentInstancesConfigToml");
    ("network_proxy", "NetworkProxyConfigToml");
  ]

let structured_feature_keys = List.map fst structured_feature_configs

let feature_toml_definition_name config = "FeatureToml_for_" ^ config

let features_schema =
  let properties =
    List.map
      (fun key ->
        let schema =
          match List.assoc_opt key structured_feature_configs with
          | Some config ->
              ref_schema (feature_toml_definition_name config)
          | None ->
              if key = "apps_mcp_path_override" then
                (* removed_apps_mcp_path_override_schema (schema.rs) *)
                Obj
                  [
                    ( "anyOf",
                      Arr
                        [
                          type_schema "boolean";
                          Obj
                            [
                              ("type", Str "object");
                              ( "properties",
                                Obj
                                  [
                                    ("enabled", type_schema "boolean");
                                    ("path", type_schema "string");
                                  ] );
                              ("additionalProperties", Bool false);
                            ];
                        ] );
                  ]
              else if key = "tool_registry" then
                ref_schema "ToolRegistryConfigToml"
              else type_schema "boolean"
        in
        (key, schema))
      (F.feature_keys @ F.legacy_feature_keys @ [ "tool_registry" ])
  in
  Obj
    [
      ("type", Str "object");
      ("properties", Obj properties);
      ("additionalProperties", Bool false);
    ]

(* Rust type -> schema, resolving surface struct/enum definitions *)
let rec schema_of_rust_type rust_type =
  let t = String.trim rust_type in
  let strip_prefix prefix =
    if
      String.length t > String.length prefix
      && String.sub t 0 (String.length prefix) = prefix
      && t.[String.length t - 1] = '>'
    then
      Some
        (String.sub t (String.length prefix)
           (String.length t - String.length prefix - 1))
    else None
  in
  match strip_prefix "Option<" with
  | Some inner -> schema_of_rust_type inner
  | None -> (
      match strip_prefix "Box<" with
      | Some inner -> schema_of_rust_type inner
      | None -> (
          match strip_prefix "Vec<" with
          | Some inner ->
              Obj
                [
                  ("type", Str "array");
                  ("items", schema_of_rust_type inner);
                ]
          | None -> (
              match
                List.find_map strip_prefix
                  [ "HashMap<String, "; "BTreeMap<String, "; "IndexMap<String, " ]
              with
              | Some inner ->
                  Obj
                    [
                      ("type", Str "object");
                      ("additionalProperties", schema_of_rust_type inner);
                    ]
              | None -> (
                  match t with
                  | "String" | "AbsolutePathBuf" | "PathBuf"
                  | "LegacyAppPathString" | "RedactedString" ->
                      type_schema "string"
                  | "bool" -> type_schema "boolean"
                  | _ when numeric_schema t <> None ->
                      Option.get (numeric_schema t)
                  | "Duration" -> type_schema "number"
                  | name -> (
                      match Codex_config_surface.find_type name with
                      | Some _ -> ref_schema name
                      | None -> Obj [])))))

(* mcp_servers_schema (schema.rs): map of RawMcpServerConfig, full
   property set from the surface inventory. *)
let mcp_servers_schema =
  Obj
    [
      ("type", Str "object");
      ("additionalProperties", ref_schema "RawMcpServerConfig");
    ]

(* Nested definitions: every struct/enum in the surface inventory with
   fields/variants, generated from extracted declarations.  Enum
   spellings apply serde rename / rename_all where extracted. *)
let rename_all_apply rule variant =
  let lower = String.lowercase_ascii variant in
  match rule with
  | "lowercase" -> lower
  | "snake_case" ->
      let buf = Buffer.create (String.length variant + 4) in
      String.iteri
        (fun i c ->
          if c >= 'A' && c <= 'Z' then (
            if i > 0 then Buffer.add_char buf '_';
            Buffer.add_char buf (Char.lowercase_ascii c))
          else Buffer.add_char buf c)
        variant;
      Buffer.contents buf
  | "kebab-case" ->
      let buf = Buffer.create (String.length variant + 4) in
      String.iteri
        (fun i c ->
          if c >= 'A' && c <= 'Z' then (
            if i > 0 then Buffer.add_char buf '-';
            Buffer.add_char buf (Char.lowercase_ascii c))
          else Buffer.add_char buf c)
        variant;
      Buffer.contents buf
  | _ -> variant

let definition_of_item (item : Codex_config_surface.item) =
  match item.kind with
  | "struct" ->
      let properties =
        List.map
          (fun (f : Codex_config_surface.field) ->
            ( (if f.serde_rename <> "" then f.serde_rename else f.fname),
              schema_of_rust_type f.rust_type ))
          item.fields
      in
      let required =
        List.filter_map
          (fun (f : Codex_config_surface.field) ->
            let t = String.trim f.rust_type in
            if
              String.length t > 7
              && String.sub t 0 7 = "Option<"
            then None
            else
              Some
                (if f.serde_rename <> "" then f.serde_rename else f.fname))
          item.fields
      in
      let entries =
        [ ("type", Str "object"); ("properties", Obj properties) ]
        @ (if required = [] then []
           else
             [
               ( "required",
                 Arr (List.map (fun name -> Str name) required) );
             ])
        @ (if
             let detail = item.detail in
             let marker = "deny_unknown_fields" in
             let rec find i =
               i + String.length marker <= String.length detail
               && (String.sub detail i (String.length marker) = marker
                  || find (i + 1))
             in
             find 0
           then [ ("additionalProperties", Bool false) ]
           else [])
        @
        (* add_shell_environment_policy_constraints (schema.rs) *)
        if item.name = "ShellEnvironmentPolicyToml" then
          [
            ( "allOf",
              Arr
                (List.map
                   (fun fields ->
                     Obj
                       [
                         ( "not",
                           Obj
                             [
                               ( "required",
                                 Arr
                                   (List.map
                                      (fun name -> Str name)
                                      fields) );
                             ] );
                       ])
                   [ [ "exclude"; "filters" ]; [ "filters"; "include_only" ] ])
            );
          ]
        else []
      in
      with_description (definition_description item.name) (Obj entries)
  | "enum" ->
      let rule =
        let detail = item.detail in
        let marker = "rename_all = \"" in
        match
          let rec find i =
            if i + String.length marker > String.length detail then None
            else if String.sub detail i (String.length marker) = marker then
              Some (i + String.length marker)
            else find (i + 1)
          in
          find 0
        with
        | Some start -> (
            match String.index_from_opt detail start '"' with
            | Some stop -> String.sub detail start (stop - start)
            | None -> "")
        | None -> ""
      in
      let values =
        List.map
          (fun (v : Codex_config_surface.variant) ->
            if v.serde_rename <> "" then v.serde_rename
            else rename_all_apply rule v.vname)
          item.variants
      in
      enum_definition_schema item.name values
  | _ -> Obj []

(* Union definitions transcribed from schema.rs/gateway_oauth.rs/
   mcp_types.rs schemars shapes. *)
let tagged_variant_schema kind properties required =
  Obj
    [
      ("type", Str "object");
      ( "properties",
        Obj
          (("kind", enum_schema [ kind ]) :: properties) );
      ( "required",
        Arr (List.map (fun name -> Str name) ("kind" :: required)) );
      ("additionalProperties", Bool false);
    ]

let union_definitions =
  [
    (* ConfigAskForApproval (schema.rs): untrusted is not a config
       spelling; granular carries GranularApprovalConfig. *)
    ( "AskForApproval",
      with_description
        "Determines the conditions under which the user is consulted \
         to approve running the command proposed by Codex."
        (Obj
           [
             ( "oneOf",
               Arr
                 [
                   with_description
                     "The model decides when to ask the user for \
                      approval."
                     (enum_schema [ "on-request" ]);
                   with_description
                     "Fine-grained controls for individual approval \
                      flows.\n\nWhen a field is `true`, commands in \
                      that category are allowed. When it is `false`, \
                      those requests are automatically rejected \
                      instead of shown to the user."
                     (Obj
                        [
                          ("type", Str "object");
                          ( "properties",
                            Obj
                              [
                                ( "granular",
                                  ref_schema "GranularApprovalConfig" );
                              ] );
                          ("required", Arr [ Str "granular" ]);
                          ("additionalProperties", Bool false);
                        ]);
                   with_description
                     "Never ask the user to approve commands. Failures \
                      are immediately returned to the model, and \
                      never escalated to the user for approval."
                     (enum_schema [ "never" ]);
                 ] );
           ]) );
    ( "GatewayOAuthConfig",
      Obj
        [
          ( "anyOf",
            Arr
              [
                ref_schema "GatewayOAuthSettings";
                Obj
                  [
                    ("type", Str "object");
                    ( "properties",
                      Obj
                        [
                          ( "credential_export",
                            with_description
                              "Command that prints a gateway access \
                               token."
                              (ref_schema "CredentialExportConfig") );
                          ( "delivery",
                            Obj
                              [
                                ( "allOf",
                                  Arr
                                    [
                                      ref_schema
                                        "GatewayOAuthDelivery";
                                    ] );
                                ( "default",
                                  Obj
                                    [
                                      ("kind", Str "header");
                                      ("name", Str "Authorization");
                                      ("scheme", Str "Bearer");
                                    ] );
                              ] );
                          ( "openai_delivery",
                            with_description
                              "Custom header for the model provider's \
                               selected credential when the gateway \
                               uses Authorization."
                              (ref_schema "OpenAiDelivery") );
                        ] );
                    ("required", Arr [ Str "credential_export" ]);
                    ("additionalProperties", Bool false);
                  ];
              ] );
        ] );
    ( "GatewayOAuthDelivery",
      Obj
        [
          ( "oneOf",
            Arr
              [
                tagged_variant_schema "header"
                  [
                    ("name", type_schema "string");
                    ( "scheme",
                      Obj
                        [
                          ("type", Str "string");
                          ("default", Str "Bearer");
                        ] );
                  ]
                  [ "name" ];
                tagged_variant_schema "cookie"
                  [ ("name", type_schema "string") ]
                  [ "name" ];
              ] );
        ] );
    ( "OpenAiDelivery",
      with_description
        "How to forward the model provider's selected credential to \
         the gateway."
        (Obj
           [
             ( "oneOf",
               Arr
                 [
                   tagged_variant_schema "header"
                     [ ("name", type_schema "string") ]
                     [ "name" ];
                 ] );
           ]) );
    ( "McpServerEnvVar",
      Obj
        [
          ( "anyOf",
            Arr
              [
                type_schema "string";
                Obj
                  [
                    ("type", Str "object");
                    ( "properties",
                      Obj
                        [
                          ("name", type_schema "string");
                          ("source", type_schema "string");
                        ] );
                    ("required", Arr [ Str "name" ]);
                    ("additionalProperties", Bool false);
                  ];
              ] );
        ] );
  ]
  @ List.map
      (fun (_key, config) ->
        ( feature_toml_definition_name config,
          Obj
            [
              ( "anyOf",
                Arr [ type_schema "boolean"; ref_schema config ] );
            ] ))
      structured_feature_configs

let nested_definitions =
  let seen = Hashtbl.create 128 in
  Codex_config_surface.modules
  |> List.filter (fun m -> not m.Codex_config_surface.is_test)
  |> List.concat_map (fun m -> m.Codex_config_surface.items)
  |> List.filter_map (fun item ->
         if
           (item.Codex_config_surface.kind = "struct"
           || item.kind = "enum")
           && (item.fields <> [] || item.variants <> [])
           && not (Hashtbl.mem seen item.name)
         then (
           Hashtbl.add seen item.name ();
           Some (item.name, definition_of_item item))
         else None)

let config_schema () =
  let properties =
    List.map
      (fun (field : F.field) ->
        let description =
          Option.value
            (List.assoc_opt field.name root_property_descriptions)
            ~default:""
        in
        (field.name, with_description description (schema_of_field field)))
      F.config_toml_fields
  in
  let overridden =
    List.map fst union_definitions
    @ [ "FeaturesToml"; "McpServers" ]
    @ List.map fst enum_definitions
  in
  let definitions =
    List.filter_map
      (fun (name, values) ->
        if List.mem name (List.map fst union_definitions) then None
        else Some (name, enum_definition_schema name values))
      enum_definitions
    @ [
        ("FeaturesToml", features_schema);
        ("McpServers", mcp_servers_schema);
      ]
    @ union_definitions
    @ List.filter
        (fun (name, _) -> not (List.mem name overridden))
        nested_definitions
  in
  Obj
    [
      ("$schema", Str "http://json-schema.org/draft-07/schema#");
      ("title", Str "ConfigToml");
      ( "description",
        Str "Base config deserialized from ~/.codex/config.toml." );
      ("type", Str "object");
      ("properties", Obj properties);
      ("additionalProperties", Bool false);
      ("definitions", Obj definitions);
    ]

let config_schema_json () =
  json_to_string (canonicalize (config_schema ())) ^ "\n"

(* write_config_schema (schema.rs) + config-schema main default path *)
let write_config_schema path =
  let oc = open_out_bin path in
  output_string oc (config_schema_json ());
  close_out oc

let default_schema_out_path = "core/config.schema.json"
