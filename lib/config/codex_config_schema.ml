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
   (Codex_config_toml_field_tables, 109 ConfigToml fields), the enum definitions
   transcribed in Codex_config_toml_types, and -- second pass -- every
   nested struct/enum definition extracted into Codex_config_upstream_surface_inventory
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
   shell-environment-policy allOf-not constraints, and nested
   property descriptions / default values / #[schemars(range(..))]
   validations transcribed per definition property.
   The generator interface (config_schema_json : unit -> string)
   matches upstream's shape; write_config_schema mirrors
   config-schema/src/main.rs (codex-write-config-schema --out). *)

module F = Codex_config_toml_field_tables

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

(* enum spellings transcribed from the same sources as Codex_config_toml_types *)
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
   Nested property annotations are in property_annotations. *)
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
      (* schema.rs skips Artifact (not a config feature) and
         GuardianThreadContext / GuardianV3Shadow (their settings
         already belong to the Guardian feature tables) *)
      (List.filter
         (fun key ->
           key <> "artifact"
           && key <> "guardianv2.thread_context"
           && key <> "guardianv3.shadow_enabled")
         F.feature_keys
      @ F.legacy_feature_keys @ [ "tool_registry" ])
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
                      match Codex_config_upstream_surface_inventory.find_type name with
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

(* Nested property annotations transcribed from the upstream
   generated core/config.schema.json at baseline 52baeae:
   doc-comment descriptions, #[serde(default)] values and
   #[schemars(range(..))] minimum/maximum per definition
   property (661 annotated properties; "" is the root
   ConfigToml, defaults/range only there). *)
type property_annotation = {
  annotation_description : string;
  annotation_default : json option;
  annotation_minimum : string option;
  annotation_maximum : string option;
}

let property_annotations =
  [
    ( ("", "apps"),
      { annotation_description = "";
        annotation_default = Some (Null);
        annotation_minimum = None;
        annotation_maximum = None } );
    ( ("", "audio"),
      { annotation_description = "";
        annotation_default = Some (Null);
        annotation_minimum = None;
        annotation_maximum = None } );
    ( ("", "auto_review"),
      { annotation_description = "";
        annotation_default = Some (Null);
        annotation_minimum = None;
        annotation_maximum = None } );
    ( ("", "background_terminal_max_timeout"),
      { annotation_description = "";
        annotation_default = None;
        annotation_minimum = Some "0.0";
        annotation_maximum = None } );
    ( ("", "cli_auth_credentials_store"),
      { annotation_description = "";
        annotation_default = Some (Null);
        annotation_minimum = None;
        annotation_maximum = None } );
    ( ("", "desktop"),
      { annotation_description = "";
        annotation_default = Some (Null);
        annotation_minimum = None;
        annotation_maximum = None } );
    ( ("", "developer_instructions"),
      { annotation_description = "";
        annotation_default = Some (Null);
        annotation_minimum = None;
        annotation_maximum = None } );
    ( ("", "features"),
      { annotation_description = "";
        annotation_default = Some (Null);
        annotation_minimum = None;
        annotation_maximum = None } );
    ( ("", "forced_chatgpt_workspace_id"),
      { annotation_description = "";
        annotation_default = Some (Null);
        annotation_minimum = None;
        annotation_maximum = None } );
    ( ("", "forced_login_method"),
      { annotation_description = "";
        annotation_default = Some (Null);
        annotation_minimum = None;
        annotation_maximum = None } );
    ( ("", "ghost_snapshot"),
      { annotation_description = "";
        annotation_default = Some (Null);
        annotation_minimum = None;
        annotation_maximum = None } );
    ( ("", "hide_agent_reasoning"),
      { annotation_description = "";
        annotation_default = Some (Bool false);
        annotation_minimum = None;
        annotation_maximum = None } );
    ( ("", "history"),
      { annotation_description = "";
        annotation_default = Some (Obj [("max_bytes", Null); ("persistence", Str "save-all")]);
        annotation_minimum = None;
        annotation_maximum = None } );
    ( ("", "marketplaces"),
      { annotation_description = "";
        annotation_default = Some (Obj []);
        annotation_minimum = None;
        annotation_maximum = None } );
    ( ("", "mcp_enterprise_managed_auth"),
      { annotation_description = "";
        annotation_default = Some (Null);
        annotation_minimum = None;
        annotation_maximum = None } );
    ( ("", "mcp_oauth_callback_port"),
      { annotation_description = "";
        annotation_default = None;
        annotation_minimum = Some "0.0";
        annotation_maximum = None } );
    ( ("", "mcp_oauth_credentials_store"),
      { annotation_description = "";
        annotation_default = Some (Null);
        annotation_minimum = None;
        annotation_maximum = None } );
    ( ("", "mcp_optional_startup_grace_ms"),
      { annotation_description = "";
        annotation_default = None;
        annotation_minimum = Some "0.0";
        annotation_maximum = None } );
    ( ("", "mcp_servers"),
      { annotation_description = "";
        annotation_default = Some (Obj []);
        annotation_minimum = None;
        annotation_maximum = None } );
    ( ("", "model_post_turn_compact_threshold_percent"),
      { annotation_description = "";
        annotation_default = None;
        annotation_minimum = Some "0.0";
        annotation_maximum = Some "100.0" } );
    ( ("", "model_providers"),
      { annotation_description = "";
        annotation_default = Some (Obj []);
        annotation_minimum = None;
        annotation_maximum = None } );
    ( ("", "notify"),
      { annotation_description = "";
        annotation_default = Some (Null);
        annotation_minimum = None;
        annotation_maximum = None } );
    ( ("", "permissions"),
      { annotation_description = "";
        annotation_default = Some (Null);
        annotation_minimum = None;
        annotation_maximum = None } );
    ( ("", "plugins"),
      { annotation_description = "";
        annotation_default = Some (Obj []);
        annotation_minimum = None;
        annotation_maximum = None } );
    ( ("", "profiles"),
      { annotation_description = "";
        annotation_default = Some (Obj []);
        annotation_minimum = None;
        annotation_maximum = None } );
    ( ("", "project_doc_fallback_filenames"),
      { annotation_description = "";
        annotation_default = Some (Arr []);
        annotation_minimum = None;
        annotation_maximum = None } );
    ( ("", "project_doc_max_bytes"),
      { annotation_description = "";
        annotation_default = Some (Num "32768");
        annotation_minimum = Some "0.0";
        annotation_maximum = None } );
    ( ("", "project_root_markers"),
      { annotation_description = "";
        annotation_default = Some (Null);
        annotation_minimum = None;
        annotation_maximum = None } );
    ( ("", "realtime"),
      { annotation_description = "";
        annotation_default = Some (Null);
        annotation_minimum = None;
        annotation_maximum = None } );
    ( ("", "shell_environment_policy"),
      { annotation_description = "";
        annotation_default = Some (Obj [("exclude", Null); ("experimental_use_profile", Null); ("filters", Null); ("ignore_default_excludes", Null); ("include_only", Null); ("inherit", Null); ("set", Null)]);
        annotation_minimum = None;
        annotation_maximum = None } );
    ( ("", "thread_unload_delay_secs"),
      { annotation_description = "";
        annotation_default = None;
        annotation_minimum = Some "0.0";
        annotation_maximum = None } );
    ( ("", "tool_output_token_limit"),
      { annotation_description = "";
        annotation_default = None;
        annotation_minimum = Some "0.0";
        annotation_maximum = None } );
    ( ("", "windows"),
      { annotation_description = "";
        annotation_default = Some (Null);
        annotation_minimum = None;
        annotation_maximum = None } );
    ( ("AgentRoleToml", "config_file"),
      { annotation_description = "Path to a role-specific config layer. Relative paths are resolved relative to the `config.toml` that defines them.";
        annotation_default = None;
        annotation_minimum = None;
        annotation_maximum = None } );
    ( ("AgentRoleToml", "description"),
      { annotation_description = "Human-facing role documentation used in spawn tool guidance. Required unless supplied by the referenced agent role file.";
        annotation_default = None;
        annotation_minimum = None;
        annotation_maximum = None } );
    ( ("AgentRoleToml", "nickname_candidates"),
      { annotation_description = "Candidate nicknames for agents spawned with this role.";
        annotation_default = None;
        annotation_minimum = None;
        annotation_maximum = None } );
    ( ("AgentsToml", "default_subagent_model"),
      { annotation_description = "Default model for spawned subagents when the spawn call does not select one.";
        annotation_default = None;
        annotation_minimum = None;
        annotation_maximum = None } );
    ( ("AgentsToml", "default_subagent_reasoning_effort"),
      { annotation_description = "Default reasoning effort for spawned subagents when the spawn call does not select one.";
        annotation_default = None;
        annotation_minimum = None;
        annotation_maximum = None } );
    ( ("AgentsToml", "enabled"),
      { annotation_description = "Whether multi-agent tools are enabled. Defaults to true. An enabled `features.multi_agent_v2` setting takes precedence.";
        annotation_default = None;
        annotation_minimum = None;
        annotation_maximum = None } );
    ( ("AgentsToml", "interrupt_message"),
      { annotation_description = "Whether to record a model-visible message when an agent turn is interrupted. Defaults to true.";
        annotation_default = None;
        annotation_minimum = None;
        annotation_maximum = None } );
    ( ("AgentsToml", "max_concurrent_threads_per_session"),
      { annotation_description = "Maximum number of spawned agent threads that can be open concurrently per session. When unset, the selected multi-agent backend uses its default.";
        annotation_default = None;
        annotation_minimum = Some "1.0";
        annotation_maximum = None } );
    ( ("AgentsToml", "max_depth"),
      { annotation_description = "Maximum nesting depth for V1 agent threads. Ignored by V2.";
        annotation_default = None;
        annotation_minimum = None;
        annotation_maximum = None } );
    ( ("AnalyticsConfigToml", "enabled"),
      { annotation_description = "When `false`, disables OpenAI analytics across Codex product surfaces in this profile. Custom OTLP metrics exporters remain enabled; set `otel.metrics_exporter = \"none\"` to disable them.";
        annotation_default = None;
        annotation_minimum = None;
        annotation_maximum = None } );
    ( ("AppConfig", "approvals_reviewer"),
      { annotation_description = "Reviewer for approval prompts from this app, overriding the thread default.";
        annotation_default = None;
        annotation_minimum = None;
        annotation_maximum = None } );
    ( ("AppConfig", "default_tools_approval_mode"),
      { annotation_description = "Approval mode for tools in this app unless a tool override exists.";
        annotation_default = None;
        annotation_minimum = None;
        annotation_maximum = None } );
    ( ("AppConfig", "default_tools_enabled"),
      { annotation_description = "Whether tools are enabled by default for this app.";
        annotation_default = None;
        annotation_minimum = None;
        annotation_maximum = None } );
    ( ("AppConfig", "destructive_enabled"),
      { annotation_description = "Whether tools with `destructive_hint = true` are allowed for this app.";
        annotation_default = None;
        annotation_minimum = None;
        annotation_maximum = None } );
    ( ("AppConfig", "enabled"),
      { annotation_description = "When `false`, Codex does not surface this app.";
        annotation_default = Some (Bool true);
        annotation_minimum = None;
        annotation_maximum = None } );
    ( ("AppConfig", "links"),
      { annotation_description = "Per-account approval settings keyed by link ID.";
        annotation_default = None;
        annotation_minimum = None;
        annotation_maximum = None } );
    ( ("AppConfig", "omit_tools_from"),
      { annotation_description = "Model-facing surfaces from which this connector's tools must be omitted, in addition to any server-level omissions. `None` leaves lower-priority configuration unchanged; an empty list clears connector-level omissions.";
        annotation_default = None;
        annotation_minimum = None;
        annotation_maximum = None } );
    ( ("AppConfig", "open_world_enabled"),
      { annotation_description = "Whether tools with `open_world_hint = true` are allowed for this app.";
        annotation_default = None;
        annotation_minimum = None;
        annotation_maximum = None } );
    ( ("AppConfig", "tools"),
      { annotation_description = "Per-tool settings for this app.";
        annotation_default = None;
        annotation_minimum = None;
        annotation_maximum = None } );
    ( ("AppLinkConfig", "approvals_reviewer"),
      { annotation_description = "Reviewer for approval prompts from this account, overriding the app default.";
        annotation_default = None;
        annotation_minimum = None;
        annotation_maximum = None } );
    ( ("AppLinkConfig", "default_tools_approval_mode"),
      { annotation_description = "Approval mode for this account unless a tool override exists.";
        annotation_default = None;
        annotation_minimum = None;
        annotation_maximum = None } );
    ( ("AppToolConfig", "approval_mode"),
      { annotation_description = "Approval mode for this tool.";
        annotation_default = None;
        annotation_minimum = None;
        annotation_maximum = None } );
    ( ("AppToolConfig", "approvals_reviewer"),
      { annotation_description = "Reviewer for this tool's approval prompts, overriding link-level and app-level settings.";
        annotation_default = None;
        annotation_minimum = None;
        annotation_maximum = None } );
    ( ("AppToolConfig", "enabled"),
      { annotation_description = "Whether this tool is enabled. `Some(true)` explicitly allows this tool.";
        annotation_default = None;
        annotation_minimum = None;
        annotation_maximum = None } );
    ( ("AppsConfigToml", "_default"),
      { annotation_description = "Default settings for all apps.";
        annotation_default = None;
        annotation_minimum = None;
        annotation_maximum = None } );
    ( ("AppsDefaultConfig", "approvals_reviewer"),
      { annotation_description = "Reviewer for approval prompts unless overridden by per-app settings.";
        annotation_default = None;
        annotation_minimum = None;
        annotation_maximum = None } );
    ( ("AppsDefaultConfig", "default_tools_approval_mode"),
      { annotation_description = "Approval mode for tools unless overridden by per-app or per-tool settings.";
        annotation_default = None;
        annotation_minimum = None;
        annotation_maximum = None } );
    ( ("AppsDefaultConfig", "destructive_enabled"),
      { annotation_description = "Whether tools with `destructive_hint = true` are allowed by default.";
        annotation_default = None;
        annotation_minimum = None;
        annotation_maximum = None } );
    ( ("AppsDefaultConfig", "enabled"),
      { annotation_description = "When `false`, apps are disabled unless overridden by per-app settings.";
        annotation_default = Some (Bool true);
        annotation_minimum = None;
        annotation_maximum = None } );
    ( ("AppsDefaultConfig", "open_world_enabled"),
      { annotation_description = "Whether tools with `open_world_hint = true` are allowed by default.";
        annotation_default = None;
        annotation_minimum = None;
        annotation_maximum = None } );
    ( ("AsyncCompactionConfigToml", "model_async_compact_threshold_percent"),
      { annotation_description = "Percentage of the model's full context window that starts background compaction. Defaults to 65; valid values are 1–100, including when disabled.";
        annotation_default = None;
        annotation_minimum = Some "1.0";
        annotation_maximum = Some "100.0" } );
    ( ("AutoReviewToml", "circuit_break_action"),
      { annotation_description = "Controls whether circuit-breaker interruptions include a structured error. Strict mode writes structured errors that older clients may not recognize when reading shared history. Defaults to `default`.";
        annotation_default = None;
        annotation_minimum = None;
        annotation_maximum = None } );
    ( ("AutoReviewToml", "conversation_history_max_output_tokens"),
      { annotation_description = "Maximum estimated tokens per Guardian history-tool response, before the standard serialization allowance. Defaults to 4,000; stricter parent tool limits still apply.";
        annotation_default = None;
        annotation_minimum = Some "1.0";
        annotation_maximum = None } );
    ( ("AutoReviewToml", "experimental_conversation_history_prompt"),
      { annotation_description = "Experimental replacement for the history-retrieval instructions when history tools and Apps are enabled. Omitted or blank values use the built-in prompt.";
        annotation_default = None;
        annotation_minimum = None;
        annotation_maximum = None } );
    ( ("AutoReviewToml", "policy"),
      { annotation_description = "Additional policy instructions inserted into the guardian prompt.";
        annotation_default = None;
        annotation_minimum = None;
        annotation_maximum = None } );
    ( ("AutoReviewToml", "timeout_ms"),
      { annotation_description = "Overall Guardian review budget in milliseconds, including setup and retries. Defaults to 90,000. Set to 0 to wait without a review deadline; cancellation and independent transport timeouts still apply.";
        annotation_default = None;
        annotation_minimum = Some "0.0";
        annotation_maximum = None } );
    ( ("AwsAuthRefreshConfig", "args"),
      { annotation_description = "Arguments passed to the refresh command.";
        annotation_default = Some (Arr []);
        annotation_minimum = None;
        annotation_maximum = None } );
    ( ("AwsAuthRefreshConfig", "command"),
      { annotation_description = "Executable to invoke directly, without a shell.";
        annotation_default = None;
        annotation_minimum = None;
        annotation_maximum = None } );
    ( ("AwsAuthRefreshConfig", "timeout_ms"),
      { annotation_description = "Maximum time to wait for the refresh command to complete.";
        annotation_default = Some (Num "300000");
        annotation_minimum = Some "1.0";
        annotation_maximum = None } );
    ( ("AwsSigV4Config", "max_body_bytes"),
      { annotation_description = "";
        annotation_default = Some (Num "8388608");
        annotation_minimum = Some "0.0";
        annotation_maximum = None } );
    ( ("AwsSigV4Config", "placeholder_access_key_id"),
      { annotation_description = "Nonsecret access key ID installed in the guest AWS profile.";
        annotation_default = None;
        annotation_minimum = None;
        annotation_maximum = None } );
    ( ("AwsSigV4Config", "port"),
      { annotation_description = "";
        annotation_default = Some (Num "443");
        annotation_minimum = Some "0.0";
        annotation_maximum = None } );
    ( ("BodySecretSubstitutionConfig", "max_body_bytes"),
      { annotation_description = "";
        annotation_default = Some (Num "8388608");
        annotation_minimum = Some "0.0";
        annotation_maximum = None } );
    ( ("BodySecretSubstitutionConfig", "port"),
      { annotation_description = "";
        annotation_default = Some (Num "443");
        annotation_minimum = Some "0.0";
        annotation_maximum = None } );
    ( ("BundledSkillsConfig", "enabled"),
      { annotation_description = "";
        annotation_default = Some (Bool true);
        annotation_minimum = None;
        annotation_maximum = None } );
    ( ("CloudToml", "skills"),
      { annotation_description = "Cloud skills are permitted by default; the host must supply a cloud provider.";
        annotation_default = None;
        annotation_minimum = None;
        annotation_maximum = None } );
    ( ("CodeModeConfigToml", "default_exec_yield_time_ms"),
      { annotation_description = "Default yield timeout for code-mode exec calls, in milliseconds.";
        annotation_default = None;
        annotation_minimum = Some "0.0";
        annotation_maximum = None } );
    ( ("CodeModeConfigToml", "direct_only_tool_namespaces"),
      { annotation_description = "Exact tool namespaces to expose only as direct model tools. These tools bypass deferral, remain top-level in code-mode-only sessions, and are omitted from the nested code-mode tool surface.";
        annotation_default = None;
        annotation_minimum = None;
        annotation_maximum = None } );
    ( ("CodeModeConfigToml", "excluded_tool_namespaces"),
      { annotation_description = "Exact tool namespaces to omit from the code-mode nested tool surface.";
        annotation_default = None;
        annotation_minimum = None;
        annotation_maximum = None } );
    ( ("CodeModeConfigToml", "experimental_show_cell_overhead"),
      { annotation_description = "Show handler duration, code-mode host duration, and harness overhead in each code-mode cell response. Experimental: this option and the response format may change or be removed.";
        annotation_default = None;
        annotation_minimum = None;
        annotation_maximum = None } );
    ( ("CodeModeConfigToml", "tool_input_schema_max_bytes"),
      { annotation_description = "Maximum UTF-8 bytes per rendered tool input type, with a 16,000-byte minimum and default. For ordinary MCP tools, this is also at least their server's explicitly configured input limit.";
        annotation_default = None;
        annotation_minimum = Some "1.0";
        annotation_maximum = None } );
    ( ("CodeModeHostConfigToml", "disable_in_process_fallback"),
      { annotation_description = "Keep code mode fail-closed when the standalone host is unavailable.";
        annotation_default = None;
        annotation_minimum = None;
        annotation_maximum = None } );
    ( ("CodeModeToml", "heartbeat_interval_s"),
      { annotation_description = "Idle seconds between gRPC stream heartbeats. Zero (the default) disables them.";
        annotation_default = None;
        annotation_minimum = Some "0.0";
        annotation_maximum = None } );
    ( ("ConfigProfile", "features"),
      { annotation_description = "Optional feature toggles scoped to this profile.";
        annotation_default = Some (Null);
        annotation_minimum = None;
        annotation_maximum = None } );
    ( ("ConfigProfile", "model_catalog_json"),
      { annotation_description = "Optional path to a JSON model catalog (applied on startup only).";
        annotation_default = None;
        annotation_minimum = None;
        annotation_maximum = None } );
    ( ("ConfigProfile", "model_instructions_file"),
      { annotation_description = "Optional path to a file containing model instructions.";
        annotation_default = None;
        annotation_minimum = None;
        annotation_maximum = None } );
    ( ("ConfigProfile", "model_provider"),
      { annotation_description = "The key in the `model_providers` map identifying the [`ModelProviderInfo`] to use.";
        annotation_default = None;
        annotation_minimum = None;
        annotation_maximum = None } );
    ( ("ConfigProfile", "personality"),
      { annotation_description = "Deprecated: `friendly` and `pragmatic` no longer select a style.";
        annotation_default = None;
        annotation_minimum = None;
        annotation_maximum = None } );
    ( ("ConfigProfile", "service_tier"),
      { annotation_description = "Optional explicit service tier request id for new turns (for example `default`, `priority`, or `flex`; legacy `fast` also works).";
        annotation_default = None;
        annotation_minimum = None;
        annotation_maximum = None } );
    ( ("ConfigProfile", "tui"),
      { annotation_description = "TUI settings scoped to this profile.";
        annotation_default = Some (Null);
        annotation_minimum = None;
        annotation_maximum = None } );
    ( ("ConfigProfile", "windows"),
      { annotation_description = "";
        annotation_default = Some (Null);
        annotation_minimum = None;
        annotation_maximum = None } );
    ( ("ContextManagementConfigToml", "experimental_mode"),
      { annotation_description = "Enables experimental context management.";
        annotation_default = None;
        annotation_minimum = None;
        annotation_maximum = None } );
    ( ("CredentialExportConfig", "args"),
      { annotation_description = "Arguments passed to the credential export command.";
        annotation_default = Some (Arr []);
        annotation_minimum = None;
        annotation_maximum = None } );
    ( ("CredentialExportConfig", "command"),
      { annotation_description = "Executable to invoke directly, without a shell.";
        annotation_default = None;
        annotation_minimum = None;
        annotation_maximum = None } );
    ( ("CredentialExportConfig", "timeout_ms"),
      { annotation_description = "Maximum time to wait for the credential export command to complete.";
        annotation_default = Some (Num "30000");
        annotation_minimum = Some "1.0";
        annotation_maximum = None } );
    ( ("CredentialFileRule", "extract"),
      { annotation_description = "Mask capture group 1 of this regular expression, or the whole file if omitted.";
        annotation_default = None;
        annotation_minimum = None;
        annotation_maximum = None } );
    ( ("CredentialFileRule", "path"),
      { annotation_description = "Absolute literal path to the credential file.";
        annotation_default = None;
        annotation_minimum = None;
        annotation_maximum = None } );
    ( ("CredentialFileRule", "url_prefixes"),
      { annotation_description = "HTTPS destinations where the broker can restore the credential.";
        annotation_default = None;
        annotation_minimum = None;
        annotation_maximum = None } );
    ( ("CredentialPermissionsToml", "files"),
      { annotation_description = "File rules applied when file masking is enabled.";
        annotation_default = None;
        annotation_minimum = None;
        annotation_maximum = None } );
    ( ("CredentialPermissionsToml", "mask_files"),
      { annotation_description = "Mask credential files for standalone Linux sandbox commands. Managed settings take precedence. Defaults to false.";
        annotation_default = None;
        annotation_minimum = None;
        annotation_maximum = None } );
    ( ("CredentialProviderConfig", "auth"),
      { annotation_description = "";
        annotation_default = Some (Arr []);
        annotation_minimum = None;
        annotation_maximum = None } );
    ( ("CredentialProviderConfig", "env"),
      { annotation_description = "";
        annotation_default = Some (Arr []);
        annotation_minimum = None;
        annotation_maximum = None } );
    ( ("CredentialProviderConfig", "patterns"),
      { annotation_description = "";
        annotation_default = Some (Arr []);
        annotation_minimum = None;
        annotation_maximum = None } );
    ( ("CredentialProviderConfig", "url_prefix_from_env"),
      { annotation_description = "Environment variable containing an additional URL prefix or hostname.";
        annotation_default = None;
        annotation_minimum = None;
        annotation_maximum = None } );
    ( ("CredentialProviderConfig", "url_prefixes"),
      { annotation_description = "URL prefixes authorized for injection. Bare loopback hosts imply HTTP; other bare hosts imply HTTPS.";
        annotation_default = Some (Arr []);
        annotation_minimum = None;
        annotation_maximum = None } );
    ( ("CurrentTimeReminderConfigToml", "reminder_interval_seconds"),
      { annotation_description = "";
        annotation_default = None;
        annotation_minimum = Some "0.0";
        annotation_maximum = None } );
    ( ("CurrentTimeReminderConfigToml", "sleep_tool"),
      { annotation_description = "Expose the input-interruptible `clock.sleep` tool.";
        annotation_default = None;
        annotation_minimum = None;
        annotation_maximum = None } );
    ( ("ExperimentalRequestUserInput", "enabled"),
      { annotation_description = "";
        annotation_default = Some (Bool true);
        annotation_minimum = None;
        annotation_maximum = None } );
    ( ("ExternalConfigMigrationPrompts", "home"),
      { annotation_description = "Tracks whether home-level external config migration prompts are hidden.";
        annotation_default = None;
        annotation_minimum = None;
        annotation_maximum = None } );
    ( ("ExternalConfigMigrationPrompts", "home_last_prompted_at"),
      { annotation_description = "Tracks the last time the home-level external config migration prompt was shown.";
        annotation_default = None;
        annotation_minimum = None;
        annotation_maximum = None } );
    ( ("ExternalConfigMigrationPrompts", "project_last_prompted_at"),
      { annotation_description = "Tracks the last time a project-level external config migration prompt was shown.";
        annotation_default = Some (Obj []);
        annotation_minimum = None;
        annotation_maximum = None } );
    ( ("ExternalConfigMigrationPrompts", "projects"),
      { annotation_description = "Tracks which project paths have opted out of external config migration prompts.";
        annotation_default = Some (Obj []);
        annotation_minimum = None;
        annotation_maximum = None } );
    ( ("FeedbackConfigToml", "enabled"),
      { annotation_description = "When `false`, disables feedback uploads and background Guardian review retention. Explicit local exports remain available.";
        annotation_default = None;
        annotation_minimum = None;
        annotation_maximum = None } );
    ( ("FilesystemPermissionsToml", "glob_scan_max_depth"),
      { annotation_description = "Optional maximum depth for expanding unreadable glob patterns on platforms that snapshot glob matches before sandbox startup.";
        annotation_default = None;
        annotation_minimum = Some "1.0";
        annotation_maximum = None } );
    ( ("GatewayOAuthSettings", "credentials_store"),
      { annotation_description = "Where Codex stores this gateway's OAuth credentials. Defaults to the keyring-backed store.";
        annotation_default = None;
        annotation_minimum = None;
        annotation_maximum = None } );
    ( ("GatewayOAuthSettings", "delivery"),
      { annotation_description = "Omit to send the gateway token via the Authorization header";
        annotation_default = Some (Obj [("kind", Str "header"); ("name", Str "Authorization"); ("scheme", Str "Bearer")]);
        annotation_minimum = None;
        annotation_maximum = None } );
    ( ("GatewayOAuthSettings", "device_authorization_url"),
      { annotation_description = "Optional device endpoint used when the terminal cannot open a browser for gateway sign-in.";
        annotation_default = None;
        annotation_minimum = None;
        annotation_maximum = None } );
    ( ("GatewayOAuthSettings", "openai_delivery"),
      { annotation_description = "Custom header for the model provider's selected credential when the gateway uses Authorization.";
        annotation_default = None;
        annotation_minimum = None;
        annotation_maximum = None } );
    ( ("GatewayOAuthSettings", "redirect_port"),
      { annotation_description = "";
        annotation_default = None;
        annotation_minimum = Some "0.0";
        annotation_maximum = None } );
    ( ("GatewayOAuthSettings", "scopes"),
      { annotation_description = "";
        annotation_default = Some (Arr []);
        annotation_minimum = None;
        annotation_maximum = None } );
    ( ("GhostSnapshotToml", "disable_warnings"),
      { annotation_description = "Legacy no-op setting retained for compatibility.";
        annotation_default = None;
        annotation_minimum = None;
        annotation_maximum = None } );
    ( ("GhostSnapshotToml", "ignore_large_untracked_dirs"),
      { annotation_description = "Legacy no-op setting retained for compatibility.";
        annotation_default = None;
        annotation_minimum = None;
        annotation_maximum = None } );
    ( ("GhostSnapshotToml", "ignore_large_untracked_files"),
      { annotation_description = "Legacy no-op setting retained for compatibility.";
        annotation_default = None;
        annotation_minimum = None;
        annotation_maximum = None } );
    ( ("GoalsToml", "max_goal_token_budget"),
      { annotation_description = "Maximum token budget allowed for a goal and default budget for new goals.";
        annotation_default = None;
        annotation_minimum = Some "1.0";
        annotation_maximum = None } );
    ( ("GranularApprovalConfig", "mcp_elicitations"),
      { annotation_description = "Whether to allow MCP elicitation prompts.";
        annotation_default = None;
        annotation_minimum = None;
        annotation_maximum = None } );
    ( ("GranularApprovalConfig", "request_permissions"),
      { annotation_description = "Whether to allow prompts triggered by the `request_permissions` tool.";
        annotation_default = Some (Bool false);
        annotation_minimum = None;
        annotation_maximum = None } );
    ( ("GranularApprovalConfig", "rules"),
      { annotation_description = "Whether to allow prompts triggered by execpolicy `prompt` rules.";
        annotation_default = None;
        annotation_minimum = None;
        annotation_maximum = None } );
    ( ("GranularApprovalConfig", "sandbox_approval"),
      { annotation_description = "Whether to allow sandbox escalation approval requests, including inline `with_additional_permissions` and `require_escalated` requests. Dangerous commands can still request approval within existing permissions.";
        annotation_default = None;
        annotation_minimum = None;
        annotation_maximum = None } );
    ( ("GranularApprovalConfig", "skill_approval"),
      { annotation_description = "Whether to allow approval prompts triggered by skill script execution.";
        annotation_default = Some (Bool false);
        annotation_minimum = None;
        annotation_maximum = None } );
    ( ("GuardianElasticSectionConfigToml", "max_section_entry_tokens"),
      { annotation_description = "";
        annotation_default = None;
        annotation_minimum = Some "0.0";
        annotation_maximum = None } );
    ( ("GuardianElasticSectionConfigToml", "max_total_section_tokens"),
      { annotation_description = "Upper bound for the section's allocation. Omit to use the global request budget as the upper bound.";
        annotation_default = None;
        annotation_minimum = Some "0.0";
        annotation_maximum = None } );
    ( ("GuardianElasticSectionConfigToml", "min_total_section_tokens"),
      { annotation_description = "";
        annotation_default = None;
        annotation_minimum = Some "0.0";
        annotation_maximum = None } );
    ( ("GuardianElasticSectionConfigToml", "nested_tool_names"),
      { annotation_description = "Exact Code Mode tool names for the transcript_selected_exec_results section.";
        annotation_default = None;
        annotation_minimum = None;
        annotation_maximum = None } );
    ( ("GuardianV2ConfigToml", "async_classifier_conversation_token_limit"),
      { annotation_description = "Soft reset limit for retained async history. Defaults to 100,000 tokens. If a fresh review reaches this limit, projected input may grow up to 20,000 tokens beyond that review's reported usage. Even a limit of 1 can allow reuse. The model's input limit still applies.";
        annotation_default = None;
        annotation_minimum = Some "1.0";
        annotation_maximum = None } );
    ( ("GuardianV2ConfigToml", "async_classifier_mode"),
      { annotation_description = "Deprecated and ignored; asynchronous classification always uses conversations.";
        annotation_default = None;
        annotation_minimum = None;
        annotation_maximum = None } );
    ( ("GuardianV2ConfigToml", "async_elastic_budgeting"),
      { annotation_description = "Asynchronous scoring follows synchronous budgeting by default. Set false to use fixed limits.";
        annotation_default = None;
        annotation_minimum = None;
        annotation_maximum = None } );
    ( ("GuardianV2ConfigToml", "async_elastic_sections"),
      { annotation_description = "Deprecated and ignored. Use `sync_elastic_sections` with an explicit `sync_elastic_budgeting` setting.";
        annotation_default = None;
        annotation_minimum = None;
        annotation_maximum = None } );
    ( ("GuardianV2ConfigToml", "free_guardian"),
      { annotation_description = "Legacy setting retained for config compatibility; the backend now controls Guardian billing.";
        annotation_default = None;
        annotation_minimum = None;
        annotation_maximum = None } );
    ( ("GuardianV2ConfigToml", "max_action_tokens"),
      { annotation_description = "";
        annotation_default = None;
        annotation_minimum = Some "100.0";
        annotation_maximum = Some "100000.0" } );
    ( ("GuardianV2ConfigToml", "max_classifier_instruction_tokens"),
      { annotation_description = "";
        annotation_default = None;
        annotation_minimum = Some "100.0";
        annotation_maximum = Some "100000.0" } );
    ( ("GuardianV2ConfigToml", "max_parent_compaction_tokens"),
      { annotation_description = "";
        annotation_default = None;
        annotation_minimum = Some "100.0";
        annotation_maximum = Some "100000.0" } );
    ( ("GuardianV2ConfigToml", "max_tool_call_lag"),
      { annotation_description = "";
        annotation_default = None;
        annotation_minimum = Some "0.0";
        annotation_maximum = None } );
    ( ("GuardianV2ConfigToml", "persist_scores"),
      { annotation_description = "Persist reviewed actions and risk scores to rollout files for debugging.";
        annotation_default = None;
        annotation_minimum = None;
        annotation_maximum = None } );
    ( ("GuardianV2ConfigToml", "review_threshold"),
      { annotation_description = "";
        annotation_default = None;
        annotation_minimum = Some "0.0";
        annotation_maximum = Some "1.0" } );
    ( ("GuardianV2ConfigToml", "sync_elastic_budgeting"),
      { annotation_description = "Synchronous Guardian requests use the built-in elastic budget by default. Set false for fixed budgeting or true to use `sync_elastic_sections`.";
        annotation_default = None;
        annotation_minimum = None;
        annotation_maximum = None } );
    ( ("GuardianV2ConfigToml", "sync_elastic_sections"),
      { annotation_description = "Section limits shared by synchronous review and asynchronous scoring.";
        annotation_default = None;
        annotation_minimum = None;
        annotation_maximum = None } );
    ( ("GuardianV2ConfigToml", "thread_context"),
      { annotation_description = "Deprecated and ignored; thread-owned Guardian context is always enabled.";
        annotation_default = None;
        annotation_minimum = None;
        annotation_maximum = None } );
    ( ("GuardianV2ConfigToml", "transcript_mode"),
      { annotation_description = "Transcript encoding for synchronous Guardian review and asynchronous scoring. Defaults to line.";
        annotation_default = None;
        annotation_minimum = None;
        annotation_maximum = None } );
    ( ("GuardianV2ReviewScopeConfigToml", "computer_use_only"),
      { annotation_description = "Restrict asynchronous classification and fast approvals to browser and computer-use tools.";
        annotation_default = None;
        annotation_minimum = None;
        annotation_maximum = None } );
    ( ("GuardianV2ReviewScopeConfigToml", "sandboxed_exec_commands"),
      { annotation_description = "Include sandboxed shell command calls in Guardian v2 classification.";
        annotation_default = None;
        annotation_minimum = None;
        annotation_maximum = None } );
    ( ("GuardianV2TranscriptConfigToml", "include_images"),
      { annotation_description = "Include recent screenshots from messages and configured tool outputs.";
        annotation_default = None;
        annotation_minimum = None;
        annotation_maximum = None } );
    ( ("GuardianV2TranscriptConfigToml", "max_message_entry_tokens"),
      { annotation_description = "";
        annotation_default = None;
        annotation_minimum = Some "100.0";
        annotation_maximum = Some "100000.0" } );
    ( ("GuardianV2TranscriptConfigToml", "max_message_transcript_tokens"),
      { annotation_description = "";
        annotation_default = None;
        annotation_minimum = Some "100.0";
        annotation_maximum = Some "100000.0" } );
    ( ("GuardianV2TranscriptConfigToml", "max_recent_non_user_entries"),
      { annotation_description = "";
        annotation_default = None;
        annotation_minimum = Some "1.0";
        annotation_maximum = None } );
    ( ("GuardianV2TranscriptConfigToml", "max_tool_entry_tokens"),
      { annotation_description = "";
        annotation_default = None;
        annotation_minimum = Some "100.0";
        annotation_maximum = Some "100000.0" } );
    ( ("GuardianV2TranscriptConfigToml", "max_tool_transcript_tokens"),
      { annotation_description = "";
        annotation_default = None;
        annotation_minimum = Some "100.0";
        annotation_maximum = Some "100000.0" } );
    ( ("GuardianV3ConfigToml", "max_instruction_tokens"),
      { annotation_description = "Maximum estimated tokens per custom routing or retrieval prompt. Unset means uncapped. Ignored in project config.";
        annotation_default = None;
        annotation_minimum = Some "0.0";
        annotation_maximum = None } );
    ( ("GuardianV3ConfigToml", "message_board_in_memory"),
      { annotation_description = "Defaults to true for shadow boards and false for live boards. False disables shadow reviews.";
        annotation_default = None;
        annotation_minimum = None;
        annotation_maximum = None } );
    ( ("GuardianV3ConfigToml", "shadow_board_limit_mib"),
      { annotation_description = "Maximum evidence per root shadow board in MiB. Defaults to 32. Ignored in project config.";
        annotation_default = None;
        annotation_minimum = Some "1.0";
        annotation_maximum = None } );
    ( ("GuardianV3ConfigToml", "shadow_enabled"),
      { annotation_description = "Run shadow reviews alongside Guardian V2 without changing approval decisions. Ignored in project config.";
        annotation_default = None;
        annotation_minimum = None;
        annotation_maximum = None } );
    ( ("GuardianV3ConfigToml", "shadow_variant_split"),
      { annotation_description = "Percentages of eligible shadow roots. Must total 100. Defaults to all dedicated turns. Ignored in project config. Does not enable shadow reviews.";
        annotation_default = None;
        annotation_minimum = None;
        annotation_maximum = None } );
    ( ("GuardianV3HousekeeperConfigToml", "batch_limit"),
      { annotation_description = "Size limit for one routing batch. Defaults to 100,000 estimated tokens.";
        annotation_default = None;
        annotation_minimum = None;
        annotation_maximum = None } );
    ( ("GuardianV3HousekeeperConfigToml", "batch_timeout_ms"),
      { annotation_description = "Time budget for routing one batch, in milliseconds. Defaults to 90,000.";
        annotation_default = None;
        annotation_minimum = Some "1.0";
        annotation_maximum = None } );
    ( ("GuardianV3HousekeeperConfigToml", "routing_instructions"),
      { annotation_description = "Guidance for grouping originals into channels and describing their topics. Ignored in project config.";
        annotation_default = None;
        annotation_minimum = None;
        annotation_maximum = None } );
    ( ("GuardianV3ReviewerConfigToml", "retrieval_instructions"),
      { annotation_description = "Guidance for searching the Guardian board and managing channel subscriptions. Ignored in project config.";
        annotation_default = None;
        annotation_minimum = None;
        annotation_maximum = None } );
    ( ("GuardianV3ShadowVariantSplit", "dedicated_turn"),
      { annotation_description = "";
        annotation_default = None;
        annotation_minimum = Some "0.0";
        annotation_maximum = Some "100.0" } );
    ( ("GuardianV3ShadowVariantSplit", "persistent"),
      { annotation_description = "";
        annotation_default = None;
        annotation_minimum = Some "0.0";
        annotation_maximum = Some "100.0" } );
    ( ("History", "max_bytes"),
      { annotation_description = "If set, the maximum size of the history file in bytes. The oldest entries are dropped once the file exceeds this limit.";
        annotation_default = Some (Null);
        annotation_minimum = Some "0.0";
        annotation_maximum = None } );
    ( ("History", "persistence"),
      { annotation_description = "If true, history entries will not be written to disk.";
        annotation_default = Some (Str "save-all");
        annotation_minimum = None;
        annotation_maximum = None } );
    ( ("HookStateToml", "trusted_content_hash"),
      { annotation_description = "Approved plugin contents; kept separate for declaration-only clients.";
        annotation_default = None;
        annotation_minimum = None;
        annotation_maximum = None } );
    ( ("HooksToml", "Interrupt"),
      { annotation_description = "";
        annotation_default = Some (Arr []);
        annotation_minimum = None;
        annotation_maximum = None } );
    ( ("HooksToml", "PermissionRequest"),
      { annotation_description = "";
        annotation_default = Some (Arr []);
        annotation_minimum = None;
        annotation_maximum = None } );
    ( ("HooksToml", "PostCompact"),
      { annotation_description = "";
        annotation_default = Some (Arr []);
        annotation_minimum = None;
        annotation_maximum = None } );
    ( ("HooksToml", "PostModelRequest"),
      { annotation_description = "";
        annotation_default = Some (Arr []);
        annotation_minimum = None;
        annotation_maximum = None } );
    ( ("HooksToml", "PostToolUse"),
      { annotation_description = "";
        annotation_default = Some (Arr []);
        annotation_minimum = None;
        annotation_maximum = None } );
    ( ("HooksToml", "PreCompact"),
      { annotation_description = "";
        annotation_default = Some (Arr []);
        annotation_minimum = None;
        annotation_maximum = None } );
    ( ("HooksToml", "PreModelRequest"),
      { annotation_description = "";
        annotation_default = Some (Arr []);
        annotation_minimum = None;
        annotation_maximum = None } );
    ( ("HooksToml", "PreToolUse"),
      { annotation_description = "";
        annotation_default = Some (Arr []);
        annotation_minimum = None;
        annotation_maximum = None } );
    ( ("HooksToml", "SessionEnd"),
      { annotation_description = "";
        annotation_default = Some (Arr []);
        annotation_minimum = None;
        annotation_maximum = None } );
    ( ("HooksToml", "SessionStart"),
      { annotation_description = "";
        annotation_default = Some (Arr []);
        annotation_minimum = None;
        annotation_maximum = None } );
    ( ("HooksToml", "Stop"),
      { annotation_description = "";
        annotation_default = Some (Arr []);
        annotation_minimum = None;
        annotation_maximum = None } );
    ( ("HooksToml", "SubagentStart"),
      { annotation_description = "";
        annotation_default = Some (Arr []);
        annotation_minimum = None;
        annotation_maximum = None } );
    ( ("HooksToml", "SubagentStop"),
      { annotation_description = "";
        annotation_default = Some (Arr []);
        annotation_minimum = None;
        annotation_maximum = None } );
    ( ("HooksToml", "UserPromptSubmit"),
      { annotation_description = "";
        annotation_default = Some (Arr []);
        annotation_minimum = None;
        annotation_maximum = None } );
    ( ("ImageGenerationToolConfig", "storage"),
      { annotation_description = "";
        annotation_default = Some (Str "codex_home");
        annotation_minimum = None;
        annotation_maximum = None } );
    ( ("MarketplaceConfig", "auto_update"),
      { annotation_description = "Check for updates to installed Git plugins from this marketplace when plugins are listed.";
        annotation_default = Some (Bool false);
        annotation_minimum = None;
        annotation_maximum = None } );
    ( ("MarketplaceConfig", "last_revision"),
      { annotation_description = "Git revision Codex last successfully activated for this marketplace.";
        annotation_default = Some (Null);
        annotation_minimum = None;
        annotation_maximum = None } );
    ( ("MarketplaceConfig", "last_updated"),
      { annotation_description = "Last time Codex successfully added or refreshed this marketplace.";
        annotation_default = Some (Null);
        annotation_minimum = None;
        annotation_maximum = None } );
    ( ("MarketplaceConfig", "ref"),
      { annotation_description = "Git ref to check out when `source_type` is `git`.";
        annotation_default = Some (Null);
        annotation_minimum = None;
        annotation_maximum = None } );
    ( ("MarketplaceConfig", "source"),
      { annotation_description = "Source location used when the marketplace was added.";
        annotation_default = Some (Null);
        annotation_minimum = None;
        annotation_maximum = None } );
    ( ("MarketplaceConfig", "source_type"),
      { annotation_description = "Source kind used to install this marketplace.";
        annotation_default = Some (Null);
        annotation_minimum = None;
        annotation_maximum = None } );
    ( ("MarketplaceConfig", "sparse_paths"),
      { annotation_description = "Sparse checkout paths used when `source_type` is `git`.";
        annotation_default = Some (Null);
        annotation_minimum = None;
        annotation_maximum = None } );
    ( ("MatcherGroup", "hooks"),
      { annotation_description = "";
        annotation_default = Some (Arr []);
        annotation_minimum = None;
        annotation_maximum = None } );
    ( ("MatcherGroup", "matcher"),
      { annotation_description = "";
        annotation_default = Some (Null);
        annotation_minimum = None;
        annotation_maximum = None } );
    ( ("McpEnterpriseManagedAuthConfig", "idp"),
      { annotation_description = "Shared enterprise authorization, independent of Codex account credentials.";
        annotation_default = None;
        annotation_minimum = None;
        annotation_maximum = None } );
    ( ("McpServerIdpOAuthConfig", "client_id"),
      { annotation_description = "OAuth client registered with that enterprise IdP.";
        annotation_default = None;
        annotation_minimum = None;
        annotation_maximum = None } );
    ( ("McpServerIdpOAuthConfig", "client_secret"),
      { annotation_description = "Provisioned client secret for confidential IdP login and token exchange. Omitted for a public client.";
        annotation_default = None;
        annotation_minimum = None;
        annotation_maximum = None } );
    ( ("McpServerIdpOAuthConfig", "issuer"),
      { annotation_description = "Issuer used for enterprise OAuth discovery and identity validation.";
        annotation_default = None;
        annotation_minimum = None;
        annotation_maximum = None } );
    ( ("McpServerIdpOAuthConfig", "token_endpoint_auth_method"),
      { annotation_description = "Registered EMA client authentication method. Defaults to client_secret_basic when a secret is configured; requires a client secret.";
        annotation_default = None;
        annotation_minimum = None;
        annotation_maximum = None } );
    ( ("McpServerOAuthConfig", "authorization_server_issuer"),
      { annotation_description = "Expected resource authorization server issuer for EMA token exchange.";
        annotation_default = None;
        annotation_minimum = None;
        annotation_maximum = None } );
    ( ("McpServerOAuthConfig", "callback_port"),
      { annotation_description = "Fixed callback port that takes precedence over Codex's global OAuth callback port.";
        annotation_default = None;
        annotation_minimum = Some "0.0";
        annotation_maximum = None } );
    ( ("McpServerOAuthConfig", "callback_url"),
      { annotation_description = "Registered callback URL associated with this OAuth client.";
        annotation_default = None;
        annotation_minimum = None;
        annotation_maximum = None } );
    ( ("McpServerOAuthConfig", "client_id"),
      { annotation_description = "Explicit OAuth client identifier to present during authorization and token exchange.";
        annotation_default = None;
        annotation_minimum = None;
        annotation_maximum = None } );
    ( ("McpServerOAuthConfig", "client_secret"),
      { annotation_description = "OAuth client secret used for token exchange with a pre-registered client.";
        annotation_default = None;
        annotation_minimum = None;
        annotation_maximum = None } );
    ( ("McpServerOAuthConfig", "token_endpoint_auth_method"),
      { annotation_description = "Registered EMA client authentication method. Defaults to client_secret_basic when a secret is configured; requires a client secret.";
        annotation_default = None;
        annotation_minimum = None;
        annotation_maximum = None } );
    ( ("McpServerToolConfig", "approval_mode"),
      { annotation_description = "Approval mode for this tool.";
        annotation_default = None;
        annotation_minimum = None;
        annotation_maximum = None } );
    ( ("McpServerToolConfig", "output_token_limit"),
      { annotation_description = "Token budget for this tool's output, before the standard 20% serialization allowance.";
        annotation_default = None;
        annotation_minimum = Some "1.0";
        annotation_maximum = None } );
    ( ("MemoriesToml", "consolidation_model"),
      { annotation_description = "Model used for memory consolidation.";
        annotation_default = None;
        annotation_minimum = None;
        annotation_maximum = None } );
    ( ("MemoriesToml", "consolidation_service_tier"),
      { annotation_description = "Service tier for memory consolidation. Defaults to Standard (`\"default\"`).";
        annotation_default = None;
        annotation_minimum = None;
        annotation_maximum = None } );
    ( ("MemoriesToml", "dedicated_tools"),
      { annotation_description = "When `true`, expose dedicated memory tools through the extension tool surface.";
        annotation_default = None;
        annotation_minimum = None;
        annotation_maximum = None } );
    ( ("MemoriesToml", "disable_on_external_context"),
      { annotation_description = "When `true`, external context sources mark the thread `memory_mode` as `\"polluted\"`.";
        annotation_default = None;
        annotation_minimum = None;
        annotation_maximum = None } );
    ( ("MemoriesToml", "dual_write"),
      { annotation_description = "Generate both versions while v1 is selected; v2 runs alone after cutover.";
        annotation_default = None;
        annotation_minimum = None;
        annotation_maximum = None } );
    ( ("MemoriesToml", "extract_model"),
      { annotation_description = "Model used for thread summarisation.";
        annotation_default = None;
        annotation_minimum = None;
        annotation_maximum = None } );
    ( ("MemoriesToml", "generate_memories"),
      { annotation_description = "When `false`, newly created threads are stored with `memory_mode = \"disabled\"` in the state DB.";
        annotation_default = None;
        annotation_minimum = None;
        annotation_maximum = None } );
    ( ("MemoriesToml", "max_raw_memories_for_consolidation"),
      { annotation_description = "Maximum number of recent raw memories retained for global consolidation.";
        annotation_default = None;
        annotation_minimum = Some "1.0";
        annotation_maximum = Some "4096.0" } );
    ( ("MemoriesToml", "max_rollout_age_days"),
      { annotation_description = "Maximum age of the threads used for memories.";
        annotation_default = None;
        annotation_minimum = None;
        annotation_maximum = None } );
    ( ("MemoriesToml", "max_rollouts_per_startup"),
      { annotation_description = "Maximum number of rollout candidates processed per pass.";
        annotation_default = None;
        annotation_minimum = Some "1.0";
        annotation_maximum = Some "128.0" } );
    ( ("MemoriesToml", "max_unused_days"),
      { annotation_description = "Maximum number of days since a memory was last used before it becomes ineligible for phase 2 selection.";
        annotation_default = None;
        annotation_minimum = None;
        annotation_maximum = None } );
    ( ("MemoriesToml", "min_rate_limit_remaining_percent"),
      { annotation_description = "Minimum remaining percentage required in Codex rate-limit windows before memory startup runs.";
        annotation_default = None;
        annotation_minimum = Some "0.0";
        annotation_maximum = Some "100.0" } );
    ( ("MemoriesToml", "min_rollout_idle_hours"),
      { annotation_description = "Minimum idle time between last thread activity and memory creation (hours). > 12h recommended.";
        annotation_default = None;
        annotation_minimum = None;
        annotation_maximum = None } );
    ( ("MemoriesToml", "use_memories"),
      { annotation_description = "When `false`, skip injecting memory usage instructions into developer prompts.";
        annotation_default = None;
        annotation_minimum = None;
        annotation_maximum = None } );
    ( ("MemoriesToml", "version"),
      { annotation_description = "Selects the memory pipeline. Fresh profiles default to v2 when memories are enabled, unless dual-write is explicitly disabled; existing v1 profiles default to v1.";
        annotation_default = None;
        annotation_minimum = None;
        annotation_maximum = None } );
    ( ("ModelProviderAuthInfo", "args"),
      { annotation_description = "Command arguments.";
        annotation_default = Some (Arr []);
        annotation_minimum = None;
        annotation_maximum = None } );
    ( ("ModelProviderAuthInfo", "command"),
      { annotation_description = "Command to execute. Bare names are resolved via `PATH`; paths are resolved against `cwd`.";
        annotation_default = None;
        annotation_minimum = None;
        annotation_maximum = None } );
    ( ("ModelProviderAuthInfo", "cwd"),
      { annotation_description = "Working directory used when running the token command.";
        annotation_default = None;
        annotation_minimum = None;
        annotation_maximum = None } );
    ( ("ModelProviderAuthInfo", "refresh_interval_ms"),
      { annotation_description = "Maximum age for the cached token before rerunning the command. Set to `0` to disable proactive refresh and only rerun after a 401 retry path.";
        annotation_default = Some (Num "300000");
        annotation_minimum = Some "0.0";
        annotation_maximum = None } );
    ( ("ModelProviderAuthInfo", "timeout_ms"),
      { annotation_description = "Maximum time to wait for the token command to exit successfully.";
        annotation_default = Some (Num "5000");
        annotation_minimum = Some "1.0";
        annotation_maximum = None } );
    ( ("ModelProviderAwsAuthInfo", "auth_refresh"),
      { annotation_description = "Optional command used to reauthenticate after a refreshable AWS auth failure.";
        annotation_default = None;
        annotation_minimum = None;
        annotation_maximum = None } );
    ( ("ModelProviderAwsAuthInfo", "credential_export"),
      { annotation_description = "Optional command whose exported credentials replace the AWS SDK credential chain.";
        annotation_default = None;
        annotation_minimum = None;
        annotation_maximum = None } );
    ( ("ModelProviderAwsAuthInfo", "profile"),
      { annotation_description = "AWS profile name to use. When unset, the AWS SDK default chain decides.";
        annotation_default = None;
        annotation_minimum = None;
        annotation_maximum = None } );
    ( ("ModelProviderAwsAuthInfo", "region"),
      { annotation_description = "AWS region to use for provider-specific endpoints.";
        annotation_default = None;
        annotation_minimum = None;
        annotation_maximum = None } );
    ( ("ModelProviderCapabilities", "cyber_access_programs"),
      { annotation_description = "Whether the provider accepts explicit `access_programs.cyber` selections. Defaults to enabled for the built-in OpenAI provider and disabled otherwise. This does not grant program access or change authentication.";
        annotation_default = None;
        annotation_minimum = None;
        annotation_maximum = None } );
    ( ("ModelProviderCapabilities", "external_web_access"),
      { annotation_description = "Whether hosted web search may access the live web.";
        annotation_default = None;
        annotation_minimum = None;
        annotation_maximum = None } );
    ( ("ModelProviderCapabilities", "remote_compaction"),
      { annotation_description = "Remote context-compaction protocol; omission preserves provider defaults.";
        annotation_default = None;
        annotation_minimum = None;
        annotation_maximum = None } );
    ( ("ModelProviderInfo", "auth"),
      { annotation_description = "Command-backed bearer-token configuration for this provider.";
        annotation_default = None;
        annotation_minimum = None;
        annotation_maximum = None } );
    ( ("ModelProviderInfo", "aws"),
      { annotation_description = "AWS SigV4 auth configuration for this provider.";
        annotation_default = None;
        annotation_minimum = None;
        annotation_maximum = None } );
    ( ("ModelProviderInfo", "base_url"),
      { annotation_description = "Base URL for the provider's OpenAI-compatible API.";
        annotation_default = None;
        annotation_minimum = None;
        annotation_maximum = None } );
    ( ("ModelProviderInfo", "capabilities"),
      { annotation_description = "Optional API capability overrides for a custom Responses-compatible provider. Unspecified capabilities retain their existing provider defaults.";
        annotation_default = None;
        annotation_minimum = None;
        annotation_maximum = None } );
    ( ("ModelProviderInfo", "credential_file"),
      { annotation_description = "Absolute path to a Google ADC credential file. For GCP, overrides GOOGLE_APPLICATION_CREDENTIALS in the auth command's environment only.";
        annotation_default = None;
        annotation_minimum = None;
        annotation_maximum = None } );
    ( ("ModelProviderInfo", "env_http_headers"),
      { annotation_description = "Optional HTTP headers to include in requests to this provider where the (key, value) pairs are the header name and _environment variable_ whose value should be used. If the environment variable is not set, or the value is empty, the header will not be included in the request.";
        annotation_default = None;
        annotation_minimum = None;
        annotation_maximum = None } );
    ( ("ModelProviderInfo", "env_key"),
      { annotation_description = "Environment variable that stores the user's API key for this provider.";
        annotation_default = None;
        annotation_minimum = None;
        annotation_maximum = None } );
    ( ("ModelProviderInfo", "env_key_instructions"),
      { annotation_description = "Optional instructions to help the user get a valid value for the variable and set it.";
        annotation_default = None;
        annotation_minimum = None;
        annotation_maximum = None } );
    ( ("ModelProviderInfo", "experimental_bearer_token"),
      { annotation_description = "Value to use with `Authorization: Bearer <token>` header. Use of this config is discouraged in favor of `env_key` for security reasons, but this may be necessary when using this programmatically.";
        annotation_default = None;
        annotation_minimum = None;
        annotation_maximum = None } );
    ( ("ModelProviderInfo", "gateway_oauth"),
      { annotation_description = "Gateway access token from OAuth or a credential export command.";
        annotation_default = None;
        annotation_minimum = None;
        annotation_maximum = None } );
    ( ("ModelProviderInfo", "http_headers"),
      { annotation_description = "Additional HTTP headers to include in requests to this provider where the (key, value) pairs are the header name and value.";
        annotation_default = None;
        annotation_minimum = None;
        annotation_maximum = None } );
    ( ("ModelProviderInfo", "location"),
      { annotation_description = "Google Cloud location for the built-in GCP provider. Takes precedence over `GOOGLE_CLOUD_LOCATION`; defaults to `global` when neither is set.";
        annotation_default = None;
        annotation_minimum = None;
        annotation_maximum = None } );
    ( ("ModelProviderInfo", "model_catalog_url"),
      { annotation_description = "Optional full URL for a Codex-native model catalog. When unset, OpenAI discovery uses the Codex backend unless `base_url` overrides the inference endpoint. The endpoint must serve the Codex catalog format, not the public `/v1/models` API.\n\nFor built-in OpenAI, set this under `[model_providers.openai]`; other non-default provider overrides are rejected. The URL must use HTTPS and an allowed ChatGPT host. Other hosts require a custom provider. Inference still uses `openai_base_url`.\n\nCatalog requests use the provider's credentials, including an API key or ChatGPT access token. Only configure an endpoint you trust with those credentials. Setting this URL does not grant catalog access or guarantee that the endpoint accepts a regional API key. Existing discovery gates and entitlement checks apply.";
        annotation_default = None;
        annotation_minimum = None;
        annotation_maximum = None } );
    ( ("ModelProviderInfo", "name"),
      { annotation_description = "Friendly display name.";
        annotation_default = Some (Str "");
        annotation_minimum = None;
        annotation_maximum = None } );
    ( ("ModelProviderInfo", "project_id"),
      { annotation_description = "Google Cloud project ID for the built-in GCP provider. Takes precedence over `GOOGLE_CLOUD_PROJECT` when deriving the Vertex AI endpoint.";
        annotation_default = None;
        annotation_minimum = None;
        annotation_maximum = None } );
    ( ("ModelProviderInfo", "query_params"),
      { annotation_description = "Optional query parameters to append to the base URL.";
        annotation_default = None;
        annotation_minimum = None;
        annotation_maximum = None } );
    ( ("ModelProviderInfo", "request_max_retries"),
      { annotation_description = "Maximum number of times to retry a failed HTTP request to this provider.";
        annotation_default = None;
        annotation_minimum = Some "0.0";
        annotation_maximum = None } );
    ( ("ModelProviderInfo", "requires_openai_auth"),
      { annotation_description = "Does this provider require an OpenAI API key or ChatGPT login token? If true, the user is presented with a login screen on first run, and credentials are stored using the backend selected by `cli_auth_credentials_store`. If false (the default), the login screen is skipped, and the API key (if needed) comes from the environment variable specified by `env_key`.";
        annotation_default = Some (Bool false);
        annotation_minimum = None;
        annotation_maximum = None } );
    ( ("ModelProviderInfo", "stream_idle_timeout_ms"),
      { annotation_description = "Maximum time (in milliseconds) to wait for activity on a streaming response. For Responses over HTTP, this also limits the total time per attempt to upload the request, wait for headers, and read any error body.";
        annotation_default = None;
        annotation_minimum = Some "0.0";
        annotation_maximum = None } );
    ( ("ModelProviderInfo", "stream_max_retries"),
      { annotation_description = "Number of times to retry reconnecting a dropped streaming response before failing.";
        annotation_default = None;
        annotation_minimum = Some "0.0";
        annotation_maximum = None } );
    ( ("ModelProviderInfo", "supports_standalone_web_search"),
      { annotation_description = "Whether this provider supports the standalone web-search endpoint.";
        annotation_default = Some (Bool false);
        annotation_minimum = None;
        annotation_maximum = None } );
    ( ("ModelProviderInfo", "supports_websockets"),
      { annotation_description = "Whether this provider supports the Responses API WebSocket transport.";
        annotation_default = Some (Bool false);
        annotation_minimum = None;
        annotation_maximum = None } );
    ( ("ModelProviderInfo", "usage_url"),
      { annotation_description = "Full URL of the provider's current-user spend endpoint (typically /v1/usage/me). Only configure a trusted endpoint. Reads use the provider's credentials. When omitted, account/rateLimits/read keeps its existing account backend.";
        annotation_default = None;
        annotation_minimum = None;
        annotation_maximum = None } );
    ( ("ModelProviderInfo", "websocket_connect_timeout_ms"),
      { annotation_description = "Maximum time (in milliseconds) to wait for a websocket connection attempt before treating it as failed.";
        annotation_default = None;
        annotation_minimum = Some "0.0";
        annotation_maximum = None } );
    ( ("ModelProviderInfo", "wire_api"),
      { annotation_description = "Which wire protocol this provider expects.";
        annotation_default = Some (Str "responses");
        annotation_minimum = None;
        annotation_maximum = None } );
    ( ("MultiAgentV2ConfigToml", "default_wait_timeout_ms"),
      { annotation_description = "";
        annotation_default = None;
        annotation_minimum = Some "0.0";
        annotation_maximum = Some "3600000.0" } );
    ( ("MultiAgentV2ConfigToml", "disable_direct_message"),
      { annotation_description = "Disable direct messages. V2 still delivers child results automatically. V3 workers need `post` to report results.";
        annotation_default = None;
        annotation_minimum = None;
        annotation_maximum = None } );
    ( ("MultiAgentV2ConfigToml", "disable_native_tools"),
      { annotation_description = "Hide native multi-agent tools while retaining the V2 runtime for host-provided tools.";
        annotation_default = None;
        annotation_minimum = None;
        annotation_maximum = None } );
    ( ("MultiAgentV2ConfigToml", "expose_spawn_agent_environment_ids"),
      { annotation_description = "Adds an optional `environment_ids` argument to `spawn_agent` so the parent can choose which of its execution environments the child inherits. Defaults to false.";
        annotation_default = None;
        annotation_minimum = None;
        annotation_maximum = None } );
    ( ("MultiAgentV2ConfigToml", "expose_spawn_agent_model_overrides"),
      { annotation_description = "Exposes `model` and `reasoning_effort` on the multi-agent v2 spawn tool and adds corresponding guidance to root and subagent usage hints.";
        annotation_default = None;
        annotation_minimum = None;
        annotation_maximum = None } );
    ( ("MultiAgentV2ConfigToml", "expose_spawn_agent_service_tier"),
      { annotation_description = "Allow V1 and V2 `spawn_agent` to select a `service_tier` for one child. Defaults to false.";
        annotation_default = None;
        annotation_minimum = None;
        annotation_maximum = None } );
    ( ("MultiAgentV2ConfigToml", "interrupt_at_item_boundary"),
      { annotation_description = "Let a subagent finish its current output item while cancelling tools immediately.";
        annotation_default = None;
        annotation_minimum = None;
        annotation_maximum = None } );
    ( ("MultiAgentV2ConfigToml", "max_concurrent_threads_per_session"),
      { annotation_description = "";
        annotation_default = None;
        annotation_minimum = Some "1.0";
        annotation_maximum = None } );
    ( ("MultiAgentV2ConfigToml", "max_wait_timeout_ms"),
      { annotation_description = "";
        annotation_default = None;
        annotation_minimum = Some "0.0";
        annotation_maximum = Some "3600000.0" } );
    ( ("MultiAgentV2ConfigToml", "message_board_in_memory"),
      { annotation_description = "Keep the message board in memory for a training session, including ephemeral sessions.";
        annotation_default = None;
        annotation_minimum = None;
        annotation_maximum = None } );
    ( ("MultiAgentV2ConfigToml", "message_board_remote"),
      { annotation_description = "Use a session-scoped remote board instead of local storage.";
        annotation_default = None;
        annotation_minimum = None;
        annotation_maximum = None } );
    ( ("MultiAgentV2ConfigToml", "min_wait_timeout_ms"),
      { annotation_description = "";
        annotation_default = None;
        annotation_minimum = Some "0.0";
        annotation_maximum = Some "3600000.0" } );
    ( ("MultiAgentV2ConfigToml", "preserve_fork_prefix"),
      { annotation_description = "Preserve the parent's model-visible history on full forks and append child instructions. Defaults to true. Legacy compaction without a reusable context baseline still rebuilds.";
        annotation_default = None;
        annotation_minimum = None;
        annotation_maximum = None } );
    ( ("MultiAgentV2ConfigToml", "subagent_developer_instructions"),
      { annotation_description = "Overrides inherited developer instructions for subagents without role-specific instructions.";
        annotation_default = None;
        annotation_minimum = None;
        annotation_maximum = None } );
    ( ("MultiAgentV2ConfigToml", "usage_hint_enabled"),
      { annotation_description = "Deprecated compatibility field. Its value is ignored.";
        annotation_default = None;
        annotation_minimum = None;
        annotation_maximum = None } );
    ( ("MultiAgentV2ConfigToml", "wait_agent_enabled"),
      { annotation_description = "Expose the multi-agent v2 `wait_agent` tool.";
        annotation_default = None;
        annotation_minimum = None;
        annotation_maximum = None } );
    ( ("NetworkMitmActionToml", "aws_sigv4"),
      { annotation_description = "";
        annotation_default = Some (Null);
        annotation_minimum = None;
        annotation_maximum = None } );
    ( ("NetworkMitmActionToml", "body_secret_substitution"),
      { annotation_description = "";
        annotation_default = Some (Null);
        annotation_minimum = None;
        annotation_maximum = None } );
    ( ("NetworkMitmActionToml", "inject_request_headers"),
      { annotation_description = "";
        annotation_default = Some (Arr []);
        annotation_minimum = None;
        annotation_maximum = None } );
    ( ("NetworkMitmActionToml", "strip_request_headers"),
      { annotation_description = "";
        annotation_default = Some (Arr []);
        annotation_minimum = None;
        annotation_maximum = None } );
    ( ("NetworkMitmHookToml", "headers"),
      { annotation_description = "";
        annotation_default = Some (Obj []);
        annotation_minimum = None;
        annotation_maximum = None } );
    ( ("NetworkMitmHookToml", "ports"),
      { annotation_description = "";
        annotation_default = Some (Arr []);
        annotation_minimum = None;
        annotation_maximum = None } );
    ( ("NetworkMitmHookToml", "query"),
      { annotation_description = "";
        annotation_default = Some (Obj []);
        annotation_minimum = None;
        annotation_maximum = None } );
    ( ("NetworkMitmHookToml", "schemes"),
      { annotation_description = "";
        annotation_default = Some (Arr []);
        annotation_minimum = None;
        annotation_maximum = None } );
    ( ("NetworkMitmInjectedHeaderToml", "name"),
      { annotation_description = "";
        annotation_default = Some (Str "");
        annotation_minimum = None;
        annotation_maximum = None } );
    ( ("NetworkMitmInjectedHeaderToml", "placeholder"),
      { annotation_description = "";
        annotation_default = Some (Null);
        annotation_minimum = None;
        annotation_maximum = None } );
    ( ("NetworkMitmInjectedHeaderToml", "prefix"),
      { annotation_description = "";
        annotation_default = Some (Null);
        annotation_minimum = None;
        annotation_maximum = None } );
    ( ("NetworkMitmInjectedHeaderToml", "secret_env_var"),
      { annotation_description = "";
        annotation_default = Some (Null);
        annotation_minimum = None;
        annotation_maximum = None } );
    ( ("NetworkMitmInjectedHeaderToml", "secret_file"),
      { annotation_description = "";
        annotation_default = Some (Null);
        annotation_minimum = None;
        annotation_maximum = None } );
    ( ("NetworkMitmToml", "version"),
      { annotation_description = "Set to 2 when using origin-scoped hooks or credential substitution.";
        annotation_default = None;
        annotation_minimum = Some "2.0";
        annotation_maximum = Some "2.0" } );
    ( ("NetworkProxyConfigToml", "allow_local_binding"),
      { annotation_description = "Permits local servers and direct host-loopback connections and skips the proxy's additional private-network destination checks. Proxy domain rules still apply. Defaults to true for MXC, which cannot enforce false; otherwise defaults to false.";
        annotation_default = None;
        annotation_minimum = None;
        annotation_maximum = None } );
    ( ("NetworkProxyConfigToml", "transparent_tcp"),
      { annotation_description = "Route outbound TCP from managed Linux sandbox commands through the managed SOCKS5 proxy.";
        annotation_default = None;
        annotation_minimum = None;
        annotation_maximum = None } );
    ( ("NetworkToml", "allow_local_binding"),
      { annotation_description = "Permits local servers and direct host-loopback connections and skips the proxy's additional private-network destination checks. Proxy domain rules still apply. Defaults to true for MXC, which cannot enforce false; otherwise defaults to false.";
        annotation_default = None;
        annotation_minimum = None;
        annotation_maximum = None } );
    ( ("NetworkToml", "transparent_tcp"),
      { annotation_description = "Route outbound TCP from managed Linux sandbox commands through the managed SOCKS5 proxy.";
        annotation_default = None;
        annotation_minimum = None;
        annotation_maximum = None } );
    ( ("NonPrefixedMcpToolNamesConfigToml", "server_names"),
      { annotation_description = "MCP servers whose tools should omit the legacy `mcp__` namespace prefix.";
        annotation_default = None;
        annotation_minimum = None;
        annotation_maximum = None } );
    ( ("NotesToolConfig", "enabled"),
      { annotation_description = "Expose Notes tools for reading and writing notes on demand.";
        annotation_default = None;
        annotation_minimum = None;
        annotation_maximum = None } );
    ( ("NotesToolConfig", "recent"),
      { annotation_description = "What to preload when opening a window, independent of tool access. If omitted, preload only when Notes tools are enabled.";
        annotation_default = None;
        annotation_minimum = None;
        annotation_maximum = None } );
    ( ("Notice", "external_config_migration_prompts"),
      { annotation_description = "Tracks scopes where external config migration prompts should be suppressed.";
        annotation_default = Some (Obj [("home", Null); ("home_last_prompted_at", Null); ("project_last_prompted_at", Obj []); ("projects", Obj [])]);
        annotation_minimum = None;
        annotation_maximum = None } );
    ( ("Notice", "fast_default_opt_out"),
      { annotation_description = "Tracks whether the user opted out of Codex-managed fast defaults.";
        annotation_default = None;
        annotation_minimum = None;
        annotation_maximum = None } );
    ( ("Notice", "hide_full_access_warning"),
      { annotation_description = "Tracks whether the user has acknowledged the full access warning prompt.";
        annotation_default = None;
        annotation_minimum = None;
        annotation_maximum = None } );
    ( ("Notice", "hide_gov_cloud_guidance"),
      { annotation_description = "Tracks whether the user has acknowledged the AWS GovCloud guidance.";
        annotation_default = None;
        annotation_minimum = None;
        annotation_maximum = None } );
    ( ("Notice", "hide_gpt-5.1-codex-max_migration_prompt"),
      { annotation_description = "Tracks whether the user has seen the gpt-5.1-codex-max migration prompt";
        annotation_default = None;
        annotation_minimum = None;
        annotation_maximum = None } );
    ( ("Notice", "hide_gpt5_1_migration_prompt"),
      { annotation_description = "Tracks whether the user has seen the model migration prompt";
        annotation_default = None;
        annotation_minimum = None;
        annotation_maximum = None } );
    ( ("Notice", "hide_rate_limit_model_nudge"),
      { annotation_description = "Tracks whether the user opted out of the rate limit model switch reminder.";
        annotation_default = None;
        annotation_minimum = None;
        annotation_maximum = None } );
    ( ("Notice", "hide_world_writable_warning"),
      { annotation_description = "Tracks whether the user has acknowledged the Windows world-writable directories warning.";
        annotation_default = None;
        annotation_minimum = None;
        annotation_maximum = None } );
    ( ("Notice", "model_migrations"),
      { annotation_description = "Tracks acknowledged model migrations as old->new model slug mappings.";
        annotation_default = Some (Obj []);
        annotation_minimum = None;
        annotation_maximum = None } );
    ( ("OrchestratorToml", "skills"),
      { annotation_description = "Legacy no-op setting retained for compatibility. Use `cloud.skills` to configure cloud skills.";
        annotation_default = None;
        annotation_minimum = None;
        annotation_maximum = None } );
    ( ("OtelConfigToml", "environment"),
      { annotation_description = "Mark traces with environment (dev, staging, prod, test). Defaults to dev.";
        annotation_default = None;
        annotation_minimum = None;
        annotation_maximum = None } );
    ( ("OtelConfigToml", "exporter"),
      { annotation_description = "Optional log exporter";
        annotation_default = None;
        annotation_minimum = None;
        annotation_maximum = None } );
    ( ("OtelConfigToml", "headers_helper"),
      { annotation_description = "Command that prints a JSON object of HTTP headers for explicit OTLP HTTP exporters. Runs from CODEX_HOME. Repository-local configuration cannot set OTel options.";
        annotation_default = None;
        annotation_minimum = None;
        annotation_maximum = None } );
    ( ("OtelConfigToml", "headers_helper_refresh_interval_ms"),
      { annotation_description = "Interval between helper executions in milliseconds. Defaults to 29 minutes.";
        annotation_default = None;
        annotation_minimum = Some "1.0";
        annotation_maximum = None } );
    ( ("OtelConfigToml", "log_agent_responses"),
      { annotation_description = "Opt in to logging final main-agent and spawned-subagent responses to an OTLP log exporter. Defaults to false. Response text can be sensitive and is capped at 64 KiB.";
        annotation_default = None;
        annotation_minimum = None;
        annotation_maximum = None } );
    ( ("OtelConfigToml", "log_guardian_assessments"),
      { annotation_description = "Opt in to logging completed Guardian assessments to an OTLP log exporter. Defaults to false. Rationales can be sensitive and are capped at 64 KiB.";
        annotation_default = None;
        annotation_minimum = None;
        annotation_maximum = None } );
    ( ("OtelConfigToml", "log_sse_deltas"),
      { annotation_description = "Log successful SSE events whose kind ends in `.delta`. Defaults to true. Disabling this preserves errors, completion events, and metrics.";
        annotation_default = None;
        annotation_minimum = None;
        annotation_maximum = None } );
    ( ("OtelConfigToml", "log_user_prompt"),
      { annotation_description = "Log user prompt in traces";
        annotation_default = None;
        annotation_minimum = None;
        annotation_maximum = None } );
    ( ("OtelConfigToml", "metrics_exporter"),
      { annotation_description = "Metrics exporter. Defaults to `statsig`, which follows `analytics.enabled`. Custom OTLP exporters are independent of `analytics.enabled`; `none` disables metrics export.";
        annotation_default = None;
        annotation_minimum = None;
        annotation_maximum = None } );
    ( ("OtelConfigToml", "resource_attributes"),
      { annotation_description = "Resource attributes for explicitly configured OTLP logs, traces, and metrics. Codex-owned attributes take precedence. Not sent to built-in analytics.";
        annotation_default = None;
        annotation_minimum = None;
        annotation_maximum = None } );
    ( ("OtelConfigToml", "span_attributes"),
      { annotation_description = "Attributes to add to every exported trace span.";
        annotation_default = None;
        annotation_minimum = None;
        annotation_maximum = None } );
    ( ("OtelConfigToml", "tool_result"),
      { annotation_description = "Byte limit for tool-result log output; independent of model-visible output.";
        annotation_default = None;
        annotation_minimum = None;
        annotation_maximum = None } );
    ( ("OtelConfigToml", "trace_exporter"),
      { annotation_description = "Optional trace exporter";
        annotation_default = None;
        annotation_minimum = None;
        annotation_maximum = None } );
    ( ("OtelConfigToml", "tracestate"),
      { annotation_description = "Semicolon-separated `key:value` fields to upsert into W3C tracestate members.";
        annotation_default = None;
        annotation_minimum = None;
        annotation_maximum = None } );
    ( ("PluginConfig", "apps"),
      { annotation_description = "Connector-wide app settings keyed by connector ID. Ignored when this plugin is disabled by configuration. Explicit top-level app fields win.";
        annotation_default = None;
        annotation_minimum = None;
        annotation_maximum = None } );
    ( ("PluginConfig", "auto_provision"),
      { annotation_description = "Provisioning metadata. Omission does not request provisioning. Only applies with `remote_plugin_id` and Plugin Service availability to the requesting user at provisioning time. Effective enablement, trusted provisioning policy, and authentication and authorization restrictions still apply. This value is not trusted authorization and does not trigger provisioning.";
        annotation_default = None;
        annotation_minimum = None;
        annotation_maximum = None } );
    ( ("PluginConfig", "enabled"),
      { annotation_description = "Explicit activation override. Omission inherits the installed-plugin default.";
        annotation_default = None;
        annotation_minimum = None;
        annotation_maximum = None } );
    ( ("PluginConfig", "mcp_servers"),
      { annotation_description = "Per-MCP-server policy overlays for MCP servers contributed by this plugin.";
        annotation_default = None;
        annotation_minimum = None;
        annotation_maximum = None } );
    ( ("PluginConfig", "release_id"),
      { annotation_description = "Release identifier used to pin the remote plugin to a specific release. Omission leaves release selection unchanged. Core stores this metadata without selecting or fetching a release.";
        annotation_default = None;
        annotation_minimum = None;
        annotation_maximum = None } );
    ( ("PluginConfig", "remote_plugin_id"),
      { annotation_description = "Stable, unique identifier of a ChatGPT-hosted remote plugin. Availability to the requesting user is determined by Plugin Service at provisioning time.";
        annotation_default = None;
        annotation_minimum = None;
        annotation_maximum = None } );
    ( ("PluginMcpServerConfig", "default_tools_approval_mode"),
      { annotation_description = "Approval mode for tools in this server unless a tool override exists.";
        annotation_default = None;
        annotation_minimum = None;
        annotation_maximum = None } );
    ( ("PluginMcpServerConfig", "disabled_tools"),
      { annotation_description = "Explicit deny-list of tools. These tools are removed after applying `enabled_tools`.";
        annotation_default = None;
        annotation_minimum = None;
        annotation_maximum = None } );
    ( ("PluginMcpServerConfig", "enabled"),
      { annotation_description = "For an enabled plugin, `true` turns on the server even if the plugin's `.mcp.json` disables it. `false` turns it off. Omission preserves the bundled value. Auth and tool restrictions still apply.";
        annotation_default = None;
        annotation_minimum = None;
        annotation_maximum = None } );
    ( ("PluginMcpServerConfig", "enabled_tools"),
      { annotation_description = "Explicit allow-list of tools exposed from this server.";
        annotation_default = None;
        annotation_minimum = None;
        annotation_maximum = None } );
    ( ("PluginMcpServerConfig", "tools"),
      { annotation_description = "Per-tool policy settings keyed by tool name.";
        annotation_default = None;
        annotation_minimum = None;
        annotation_maximum = None } );
    ( ("PluginsConfigToml", "_default"),
      { annotation_description = "Defaults for installed plugin activation. Omission preserves source enablement. Explicit plugin enablement settings override this default, but cannot enable an installation disabled by its source.";
        annotation_default = None;
        annotation_minimum = None;
        annotation_maximum = None } );
    ( ("PluginsDefaultConfig", "enabled"),
      { annotation_description = "";
        annotation_default = Some (Bool true);
        annotation_minimum = None;
        annotation_maximum = None } );
    ( ("Preset", "input"),
      { annotation_description = "Plain-text input, limited to 8,000 UTF-8 bytes.";
        annotation_default = None;
        annotation_minimum = None;
        annotation_maximum = None } );
    ( ("Preset", "label"),
      { annotation_description = "Optional short name for the picker and shortcut hints.";
        annotation_default = None;
        annotation_minimum = None;
        annotation_maximum = None } );
    ( ("ProfileTui", "session_picker_view"),
      { annotation_description = "Preferred layout for resume/fork session picker results.";
        annotation_default = Some (Null);
        annotation_minimum = None;
        annotation_maximum = None } );
    ( ("RawMcpServerConfig", "args"),
      { annotation_description = "";
        annotation_default = Some (Null);
        annotation_minimum = None;
        annotation_maximum = None } );
    ( ("RawMcpServerConfig", "auth"),
      { annotation_description = "";
        annotation_default = Some (Null);
        annotation_minimum = None;
        annotation_maximum = None } );
    ( ("RawMcpServerConfig", "cwd"),
      { annotation_description = "";
        annotation_default = Some (Null);
        annotation_minimum = None;
        annotation_maximum = None } );
    ( ("RawMcpServerConfig", "default_tools_approval_mode"),
      { annotation_description = "";
        annotation_default = Some (Null);
        annotation_minimum = None;
        annotation_maximum = None } );
    ( ("RawMcpServerConfig", "disabled_tools"),
      { annotation_description = "";
        annotation_default = Some (Null);
        annotation_minimum = None;
        annotation_maximum = None } );
    ( ("RawMcpServerConfig", "enabled"),
      { annotation_description = "";
        annotation_default = Some (Null);
        annotation_minimum = None;
        annotation_maximum = None } );
    ( ("RawMcpServerConfig", "enabled_tools"),
      { annotation_description = "";
        annotation_default = Some (Null);
        annotation_minimum = None;
        annotation_maximum = None } );
    ( ("RawMcpServerConfig", "env"),
      { annotation_description = "";
        annotation_default = Some (Null);
        annotation_minimum = None;
        annotation_maximum = None } );
    ( ("RawMcpServerConfig", "env_http_headers"),
      { annotation_description = "";
        annotation_default = Some (Null);
        annotation_minimum = None;
        annotation_maximum = None } );
    ( ("RawMcpServerConfig", "env_vars"),
      { annotation_description = "";
        annotation_default = Some (Null);
        annotation_minimum = None;
        annotation_maximum = None } );
    ( ("RawMcpServerConfig", "environment_id"),
      { annotation_description = "";
        annotation_default = Some (Null);
        annotation_minimum = None;
        annotation_maximum = None } );
    ( ("RawMcpServerConfig", "http_headers_helper"),
      { annotation_description = "Local shell command that prints a JSON object of HTTP headers. If the same entry sets http_headers_helper_env_vars (even to []), use an unquoted absolute executable path instead (ending in .exe on Windows).";
        annotation_default = None;
        annotation_minimum = None;
        annotation_maximum = None } );
    ( ("RawMcpServerConfig", "http_headers_helper_env_vars"),
      { annotation_description = "Extra host environment variables to pass to the helper. A nonempty list requires the URL and absolute helper path in the same user or administrator entry. Set an empty list to clear an inherited grant. Revocation applies to new sessions and to open threads after a successful MCP configuration reload.";
        annotation_default = None;
        annotation_minimum = None;
        annotation_maximum = None } );
    ( ("RawMcpServerConfig", "name"),
      { annotation_description = "Legacy display-name field accepted for backward compatibility.";
        annotation_default = Some (Null);
        annotation_minimum = None;
        annotation_maximum = None } );
    ( ("RawMcpServerConfig", "oauth"),
      { annotation_description = "";
        annotation_default = Some (Null);
        annotation_minimum = None;
        annotation_maximum = None } );
    ( ("RawMcpServerConfig", "oauth_resource"),
      { annotation_description = "";
        annotation_default = Some (Null);
        annotation_minimum = None;
        annotation_maximum = None } );
    ( ("RawMcpServerConfig", "omit_tools_from"),
      { annotation_description = "";
        annotation_default = Some (Null);
        annotation_minimum = None;
        annotation_maximum = None } );
    ( ("RawMcpServerConfig", "required"),
      { annotation_description = "";
        annotation_default = Some (Null);
        annotation_minimum = None;
        annotation_maximum = None } );
    ( ("RawMcpServerConfig", "scopes"),
      { annotation_description = "";
        annotation_default = Some (Null);
        annotation_minimum = None;
        annotation_maximum = None } );
    ( ("RawMcpServerConfig", "startup_readiness"),
      { annotation_description = "Whether startup requires a live connection or can use a valid cached tool catalog.";
        annotation_default = Some (Null);
        annotation_minimum = None;
        annotation_maximum = None } );
    ( ("RawMcpServerConfig", "startup_timeout_ms"),
      { annotation_description = "";
        annotation_default = Some (Null);
        annotation_minimum = Some "0.0";
        annotation_maximum = None } );
    ( ("RawMcpServerConfig", "startup_timeout_sec"),
      { annotation_description = "";
        annotation_default = Some (Null);
        annotation_minimum = None;
        annotation_maximum = None } );
    ( ("RawMcpServerConfig", "supports_parallel_tool_calls"),
      { annotation_description = "";
        annotation_default = Some (Null);
        annotation_minimum = None;
        annotation_maximum = None } );
    ( ("RawMcpServerConfig", "tool_input_schema_max_bytes"),
      { annotation_description = "UTF-8 byte threshold for compacting each ordinary MCP tool input schema. Defaults to 5,000 bytes. Code Mode also uses an explicitly configured limit when rendering each tool's input type. Larger limits preserve more parameter descriptions.";
        annotation_default = Some (Null);
        annotation_minimum = Some "1.0";
        annotation_maximum = None } );
    ( ("RawMcpServerConfig", "tool_timeout_sec"),
      { annotation_description = "";
        annotation_default = Some (Null);
        annotation_minimum = None;
        annotation_maximum = None } );
    ( ("RawMcpServerConfig", "tools"),
      { annotation_description = "";
        annotation_default = Some (Null);
        annotation_minimum = None;
        annotation_maximum = None } );
    ( ("RealtimeAudioToml", "microphone_channel"),
      { annotation_description = "One-based microphone channels to mix; unset mixes all input channels.";
        annotation_default = None;
        annotation_minimum = None;
        annotation_maximum = None } );
    ( ("RemoteMessageBoardConfigToml", "bearer_token"),
      { annotation_description = "Board credential supplied directly by a runtime config override.";
        annotation_default = None;
        annotation_minimum = None;
        annotation_maximum = None } );
    ( ("RemoteMessageBoardConfigToml", "bearer_token_env_var"),
      { annotation_description = "Read the credential from this environment variable instead of bearer_token.";
        annotation_default = None;
        annotation_minimum = None;
        annotation_maximum = None } );
    ( ("ResponsesToml", "process_mode"),
      { annotation_description = "When to process response items, including text and tool calls. Defaults to `streaming`.";
        annotation_default = None;
        annotation_minimum = None;
        annotation_maximum = None } );
    ( ("RolloutBudgetConfigToml", "enforce_limit"),
      { annotation_description = "Stop when the shared budget is exhausted. Defaults to true.";
        annotation_default = None;
        annotation_minimum = None;
        annotation_maximum = None } );
    ( ("RolloutBudgetConfigToml", "limit_budget"),
      { annotation_description = "Positive, finite allowance in budget units. Set either limit_tokens or limit_budget. Spending exactly this amount is allowed.";
        annotation_default = None;
        annotation_minimum = None;
        annotation_maximum = None } );
    ( ("RolloutBudgetConfigToml", "limit_tokens"),
      { annotation_description = "Positive whole-token allowance. Set either limit_tokens or limit_budget.";
        annotation_default = None;
        annotation_minimum = Some "1.0";
        annotation_maximum = None } );
    ( ("RolloutBudgetConfigToml", "prefill_token_weight"),
      { annotation_description = "";
        annotation_default = None;
        annotation_minimum = Some "0.0";
        annotation_maximum = None } );
    ( ("RolloutBudgetConfigToml", "reminder_at_context_start"),
      { annotation_description = "Restate the balance when a thread starts or its context is compacted. Defaults to true. Set false with an empty threshold list for no budget reminders.";
        annotation_default = None;
        annotation_minimum = None;
        annotation_maximum = None } );
    ( ("RolloutBudgetConfigToml", "reminder_at_remaining_tokens"),
      { annotation_description = "Remaining weighted-token values that trigger reminders when crossed.";
        annotation_default = None;
        annotation_minimum = None;
        annotation_maximum = None } );
    ( ("RolloutBudgetConfigToml", "sampling_token_weight"),
      { annotation_description = "";
        annotation_default = None;
        annotation_minimum = Some "0.0";
        annotation_maximum = None } );
    ( ("RolloutTraceToml", "max_bytes"),
      { annotation_description = "Maximum bytes for the manifest, event log, and compressed payload shards. Defaults to 256 MiB.";
        annotation_default = None;
        annotation_minimum = Some "0.0";
        annotation_maximum = None } );
    ( ("RolloutTraceToml", "max_payload_bytes"),
      { annotation_description = "Maximum uncompressed bytes retained per new body or separated value. Defaults to 64 MiB.";
        annotation_default = None;
        annotation_minimum = Some "0.0";
        annotation_maximum = None } );
    ( ("SandboxWorkspaceWrite", "exclude_slash_tmp"),
      { annotation_description = "";
        annotation_default = Some (Bool false);
        annotation_minimum = None;
        annotation_maximum = None } );
    ( ("SandboxWorkspaceWrite", "exclude_tmpdir_env_var"),
      { annotation_description = "";
        annotation_default = Some (Bool false);
        annotation_minimum = None;
        annotation_maximum = None } );
    ( ("SandboxWorkspaceWrite", "network_access"),
      { annotation_description = "";
        annotation_default = Some (Bool false);
        annotation_minimum = None;
        annotation_maximum = None } );
    ( ("SandboxWorkspaceWrite", "writable_roots"),
      { annotation_description = "";
        annotation_default = Some (Arr []);
        annotation_minimum = None;
        annotation_maximum = None } );
    ( ("SendMessageToUserAsyncConfigToml", "direct_only"),
      { annotation_description = "Keep async user messages top-level only (default). Set to false to follow the session's tool mode.";
        annotation_default = None;
        annotation_minimum = None;
        annotation_maximum = None } );
    ( ("SendMessageToUserAsyncConfigToml", "root_agent"),
      { annotation_description = "Sets the root agent's feature flag, just like the plain boolean shorthand. The model catalog can still enable the tool for the root when this is false.";
        annotation_default = None;
        annotation_minimum = None;
        annotation_maximum = None } );
    ( ("SendMessageToUserAsyncConfigToml", "subagents"),
      { annotation_description = "Allow spawned subagents to use the tool independently of `root_agent` and the model catalog. Defaults to false.";
        annotation_default = None;
        annotation_minimum = None;
        annotation_maximum = None } );
    ( ("ShellEnvironmentPolicyToml", "exclude"),
      { annotation_description = "Legacy list of regular expressions to exclude.";
        annotation_default = None;
        annotation_minimum = None;
        annotation_maximum = None } );
    ( ("ShellEnvironmentPolicyToml", "filters"),
      { annotation_description = "Pattern actions used by the canonical table representation.\n\nOrdinary config keeps accepting the legacy arrays above during the migration. Requirements will accept only this keyed form, keeping array compatibility isolated so the legacy fields can be deprecated later. Pattern keys merge case-insensitively across config layers, matching how the resulting patterns match environment variable names.";
        annotation_default = None;
        annotation_minimum = None;
        annotation_maximum = None } );
    ( ("ShellEnvironmentPolicyToml", "include_only"),
      { annotation_description = "Legacy list of regular expressions to include.";
        annotation_default = None;
        annotation_minimum = None;
        annotation_maximum = None } );
    ( ("SkillConfig", "name"),
      { annotation_description = "Name-based selector.";
        annotation_default = None;
        annotation_minimum = None;
        annotation_maximum = None } );
    ( ("SkillConfig", "path"),
      { annotation_description = "Path-based selector.";
        annotation_default = None;
        annotation_minimum = None;
        annotation_maximum = None } );
    ( ("SkillsConfig", "catalog_layout"),
      { annotation_description = "Override the model's skills catalog layout. Defaults to legacy if neither specifies a layout.";
        annotation_default = None;
        annotation_minimum = None;
        annotation_maximum = None } );
    ( ("SkillsConfig", "include_instructions"),
      { annotation_description = "Whether turns receive the automatic skills instructions block.";
        annotation_default = None;
        annotation_minimum = None;
        annotation_maximum = None } );
    ( ("SkillsConfig", "max_context_tokens"),
      { annotation_description = "Maximum tokens used by the available-skills catalog. Defaults to 2% of the model context window and is capped at 10,000 tokens when set.";
        annotation_default = None;
        annotation_minimum = Some "1.0";
        annotation_maximum = None } );
    ( ("TokenBudgetConfigToml", "auto_compact_fallback_buffer_tokens"),
      { annotation_description = "Additional tokens available after the compaction threshold for fallback note-taking.";
        annotation_default = None;
        annotation_minimum = Some "1.0";
        annotation_maximum = None } );
    ( ("TokenBudgetConfigToml", "auto_compact_fallback_prompt"),
      { annotation_description = "Developer message sampled before an automatic context-window rollover.";
        annotation_default = None;
        annotation_minimum = None;
        annotation_maximum = None } );
    ( ("TokenBudgetConfigToml", "context_window_as_tool_output"),
      { annotation_description = "Render the context window and its hints as an agent.thread_hint tool output.";
        annotation_default = None;
        annotation_minimum = None;
        annotation_maximum = None } );
    ( ("TokenBudgetConfigToml", "guidance_message"),
      { annotation_description = "Guidance appended to the context-window metadata in a developer message.";
        annotation_default = None;
        annotation_minimum = None;
        annotation_maximum = None } );
    ( ("TokenBudgetConfigToml", "reminder_message_template"),
      { annotation_description = "Reminder template. `{n_remaining}` is replaced with the tokens remaining before auto-compaction.";
        annotation_default = None;
        annotation_minimum = None;
        annotation_maximum = None } );
    ( ("TokenBudgetConfigToml", "reminder_threshold_tokens"),
      { annotation_description = "Number of tokens remaining before auto-compaction when the wrap-up reminder is emitted.";
        annotation_default = None;
        annotation_minimum = Some "1.0";
        annotation_maximum = None } );
    ( ("TokenBudgetConfigToml", "use_history_notes_extension"),
      { annotation_description = "Whether to expose the built-in history and notes extension.";
        annotation_default = None;
        annotation_minimum = None;
        annotation_maximum = None } );
    ( ("ToolRegistryConfigToml", "error_on_tool_collisions"),
      { annotation_description = "Fail the turn when multiple tools share the same effective name.";
        annotation_default = None;
        annotation_minimum = None;
        annotation_maximum = None } );
    ( ("ToolRegistryConfigToml", "turn_metadata_includes_tool_info"),
      { annotation_description = "Include authoritative tool information in per-turn request metadata.";
        annotation_default = None;
        annotation_minimum = None;
        annotation_maximum = None } );
    ( ("ToolResultLogConfig", "max_bytes"),
      { annotation_description = "Maximum UTF-8 bytes before the truncation notice. Defaults to 2048.";
        annotation_default = Some (Num "2048");
        annotation_minimum = Some "0.0";
        annotation_maximum = None } );
    ( ("ToolSuggestConfig", "disabled_tools"),
      { annotation_description = "";
        annotation_default = Some (Arr []);
        annotation_minimum = None;
        annotation_maximum = None } );
    ( ("ToolSuggestConfig", "discoverables"),
      { annotation_description = "";
        annotation_default = Some (Arr []);
        annotation_minimum = None;
        annotation_maximum = None } );
    ( ("ToolsToml", "history"),
      { annotation_description = "Expose History tools and request history ingestion.";
        annotation_default = None;
        annotation_minimum = None;
        annotation_maximum = None } );
    ( ("ToolsToml", "web_search"),
      { annotation_description = "";
        annotation_default = Some (Null);
        annotation_minimum = None;
        annotation_maximum = None } );
    ( ("Tui", "agents_overview_grouping"),
      { annotation_description = "Last selected grouping in Agent Command Center.";
        annotation_default = Some (Str "project");
        annotation_minimum = None;
        annotation_maximum = None } );
    ( ("Tui", "alternate_screen"),
      { annotation_description = "Controls whether the TUI uses the terminal's alternate screen buffer.\n\n- `auto` (default): Use the alternate screen unless the SSH terminal needs native scrollback for text selection and copying. - `always`: Always use alternate screen. - `never`: Never use alternate screen (inline mode only, preserves scrollback).";
        annotation_default = Some (Str "auto");
        annotation_minimum = None;
        annotation_maximum = None } );
    ( ("Tui", "animations"),
      { annotation_description = "Enable animations (welcome screen, shimmer effects, spinners). Defaults to `true`.";
        annotation_default = Some (Bool true);
        annotation_minimum = None;
        annotation_maximum = None } );
    ( ("Tui", "auto_recap"),
      { annotation_description = "Generate automatic conversation recaps when the terminal is unfocused. Defaults to `true`. Disabling this leaves `/recap` available on demand.";
        annotation_default = Some (Bool true);
        annotation_minimum = None;
        annotation_maximum = None } );
    ( ("Tui", "close_command_center_on_chat_switch"),
      { annotation_description = "Close the Command Center sidebar after you switch chats in `/agents`. Defaults to `false`.";
        annotation_default = Some (Bool false);
        annotation_minimum = None;
        annotation_maximum = None } );
    ( ("Tui", "collapse_turn_details"),
      { annotation_description = "Summarize tool calls and collapse completed turns in the full-screen transcript. Defaults to `true`.";
        annotation_default = Some (Bool true);
        annotation_minimum = None;
        annotation_maximum = None } );
    ( ("Tui", "copy_on_select"),
      { annotation_description = "Copy selected transcript, footer, or composer text when the mouse button is released. Defaults to `auto`: enabled except in direct terminals known to forward their native copy shortcut (Ghostty 1.2+, Kitty on macOS, Windows Terminal, and VS Code on Windows). Unknown terminals, Ghostty without a recognized version, and tmux/Zellij default to copying.";
        annotation_default = Some (Str "auto");
        annotation_minimum = None;
        annotation_maximum = None } );
    ( ("Tui", "copy_on_select_clear_selection"),
      { annotation_description = "Deselect read-only transcript or footer text after Copy on select confirms delivery. Editable composer selections remain visible. Defaults to `false` and has no effect when Copy on select is off.";
        annotation_default = Some (Bool false);
        annotation_minimum = None;
        annotation_maximum = None } );
    ( ("Tui", "default_cloud_environments"),
      { annotation_description = "Preferred saved Cloud environment IDs, indexed by project and local user identity. Read from the user configuration only.";
        annotation_default = Some (Obj []);
        annotation_minimum = None;
        annotation_maximum = None } );
    ( ("Tui", "default_hosts"),
      { annotation_description = "Preferred hosts for new conversations, indexed by project and local user identity. Read from the user configuration only; values are never endpoints or credentials.";
        annotation_default = Some (Obj []);
        annotation_minimum = None;
        annotation_maximum = None } );
    ( ("Tui", "disable_paste_burst"),
      { annotation_description = "When true, disables burst-paste detection for typed input entirely. All characters are inserted as they are received, and no buffering or placeholder replacement will occur for fast keypress bursts. Overrides the legacy top-level `disable_paste_burst` setting. Defaults to `false`.";
        annotation_default = None;
        annotation_minimum = None;
        annotation_maximum = None } );
    ( ("Tui", "effects"),
      { annotation_description = "Individual visual effects. Each also requires animations to be enabled.";
        annotation_default = Some (Obj [("effort", Bool true); ("progress", Bool true); ("shimmer", Bool true); ("starfield", Bool true); ("title", Bool true); ("welcome", Bool true)]);
        annotation_minimum = None;
        annotation_maximum = None } );
    ( ("Tui", "fullscreen_transcript"),
      { annotation_description = "Own the fullscreen transcript, including scrolling, selection, and search. Defaults to `true`; alternate-screen restrictions take precedence.";
        annotation_default = Some (Bool true);
        annotation_minimum = None;
        annotation_maximum = None } );
    ( ("Tui", "keymap"),
      { annotation_description = "Keybinding overrides for the TUI.\n\nThis supports rebinding selected actions globally and by context. Context bindings take precedence over `global` bindings.";
        annotation_default = Some (Obj [("agents", Obj [("archive", Null); ("delete", Null); ("fork", Null); ("hide", Null); ("new_task", Null); ("new_worktree", Null); ("next_group", Null); ("previous_group", Null); ("rename", Null); ("resume", Null); ("search", Null); ("stop", Null); ("toggle_grouping", Null); ("toggle_pin", Null)]); ("approval", Obj [("approve", Null); ("approve_for_prefix", Null); ("approve_for_session", Null); ("cancel", Null); ("decline", Null); ("deny", Null); ("open_fullscreen", Null); ("open_thread", Null)]); ("chat", Obj [("decrease_reasoning_effort", Null); ("edit_queued_message", Null); ("increase_reasoning_effort", Null); ("interrupt_turn", Null); ("next_permission_mode", Null); ("open_presets", Null); ("previous_permission_mode", Null); ("prompt_stack_back", Null); ("scroll_down", Null); ("scroll_up", Null); ("skip_question", Null); ("toggle_voice", Null); ("toggle_voice_mute", Null)]); ("composer", Obj [("history_search_next", Null); ("history_search_previous", Null); ("queue", Null); ("redo", Null); ("submit", Null); ("toggle_shortcuts", Null); ("undo", Null)]); ("editor", Obj [("delete_backward", Null); ("delete_backward_word", Null); ("delete_forward", Null); ("delete_forward_word", Null); ("insert_newline", Null); ("kill_line_end", Null); ("kill_line_start", Null); ("kill_whole_line", Null); ("move_down", Null); ("move_left", Null); ("move_line_end", Null); ("move_line_start", Null); ("move_right", Null); ("move_up", Null); ("move_word_left", Null); ("move_word_right", Null); ("yank", Null)]); ("global", Obj [("change_host", Null); ("choose_cloud_environment", Null); ("clear_terminal", Null); ("close_sidebar_tab", Null); ("copy", Null); ("equalize_pane_widths", Null); ("find_transcript", Null); ("focus_activity", Null); ("focus_main_composer", Null); ("focus_pane_left", Null); ("focus_pane_right", Null); ("focus_sidebar_content", Null); ("focus_sidebar_tabs", Null); ("hide_all_sidebars", Null); ("hide_pane", Null); ("leader", Null); ("maximize_pane_width", Null); ("minimize_pane_width", Null); ("move_divider_left", Null); ("move_divider_right", Null); ("open_agents", Null); ("open_external_editor", Null); ("open_transcript", Null); ("queue", Null); ("resize_panes", Null); ("select_transcript", Null); ("sidebar_down", Null); ("sidebar_up", Null); ("submit", Null); ("toggle_fast_mode", Null); ("toggle_pane_zoom", Null); ("toggle_raw_output", Null); ("toggle_shortcuts", Null); ("toggle_side_conversation", Null); ("toggle_vim_mode", Null)]); ("list", Obj [("accept", Null); ("cancel", Null); ("jump_bottom", Null); ("jump_top", Null); ("move_down", Null); ("move_left", Null); ("move_right", Null); ("move_up", Null); ("page_down", Null); ("page_up", Null)]); ("pager", Obj [("close", Null); ("close_transcript", Null); ("find", Null); ("half_page_down", Null); ("half_page_up", Null); ("jump_bottom", Null); ("jump_top", Null); ("mark_markdown", Null); ("page_down", Null); ("page_up", Null); ("scroll_down", Null); ("scroll_up", Null)]); ("vim_normal", Obj [("append_after_cursor", Null); ("append_line_end", Null); ("cancel_operator", Null); ("change_to_line_end", Null); ("delete_char", Null); ("delete_char_backward", Null); ("delete_to_line_end", Null); ("enter_insert", Null); ("enter_replace_mode", Null); ("find_backward", Null); ("find_forward", Null); ("insert_line_start", Null); ("jump_bottom", Null); ("jump_top", Null); ("move_down", Null); ("move_left", Null); ("move_line_end", Null); ("move_line_start", Null); ("move_right", Null); ("move_up", Null); ("move_word_backward", Null); ("move_word_end", Null); ("move_word_forward", Null); ("open_line_above", Null); ("open_line_below", Null); ("paste_after", Null); ("paste_before", Null); ("redo", Null); ("repeat_last_change", Null); ("replace_char", Null); ("start_change_operator", Null); ("start_delete_operator", Null); ("start_yank_operator", Null); ("substitute_char", Null); ("substitute_line", Null); ("till_backward", Null); ("till_forward", Null); ("toggle_case", Null); ("undo", Null); ("yank_line", Null)]); ("vim_operator", Obj [("cancel", Null); ("delete_line", Null); ("motion_down", Null); ("motion_find_backward", Null); ("motion_find_forward", Null); ("motion_jump_bottom", Null); ("motion_jump_top", Null); ("motion_left", Null); ("motion_line_end", Null); ("motion_line_start", Null); ("motion_right", Null); ("motion_till_backward", Null); ("motion_till_forward", Null); ("motion_up", Null); ("motion_word_backward", Null); ("motion_word_end", Null); ("motion_word_forward", Null); ("select_around_text_object", Null); ("select_inner_text_object", Null); ("yank_line", Null)]); ("vim_search", Obj [("backward", Null); ("forward", Null); ("next", Null); ("previous", Null)]); ("vim_text_object", Obj [("backtick", Null); ("big_word", Null); ("braces", Null); ("brackets", Null); ("cancel", Null); ("double_quote", Null); ("parentheses", Null); ("single_quote", Null); ("word", Null)])]);
        annotation_minimum = None;
        annotation_maximum = None } );
    ( ("Tui", "max_conversation_width"),
      { annotation_description = "Maximum width of the conversation and prompt box, in terminal columns. Unset uses the available width. Raw inline scrollback keeps native terminal wrapping.";
        annotation_default = Some (Null);
        annotation_minimum = Some "20.0";
        annotation_maximum = Some "65535.0" } );
    ( ("Tui", "model_availability_nux"),
      { annotation_description = "Startup tooltip availability NUX state persisted by the TUI.";
        annotation_default = Some (Obj []);
        annotation_minimum = None;
        annotation_maximum = None } );
    ( ("Tui", "mouse_scroll_speed"),
      { annotation_description = "Mouse wheel speed multiplier for transcript scrolling, based on one row per event. Defaults to `1.0`. Positive fractional values slow scrolling; values above `1.0` speed it up.";
        annotation_default = Some (Null);
        annotation_minimum = None;
        annotation_maximum = None } );
    ( ("Tui", "notification_condition"),
      { annotation_description = "Controls whether TUI notifications are delivered only when the terminal is unfocused or regardless of focus. Defaults to `unfocused`.";
        annotation_default = Some (Str "unfocused");
        annotation_minimum = None;
        annotation_maximum = None } );
    ( ("Tui", "notification_method"),
      { annotation_description = "Notification method to use for terminal notifications. Defaults to `auto`.";
        annotation_default = Some (Str "auto");
        annotation_minimum = None;
        annotation_maximum = None } );
    ( ("Tui", "notifications"),
      { annotation_description = "Enable desktop notifications from the TUI. Defaults to `true`.";
        annotation_default = Some (Bool true);
        annotation_minimum = None;
        annotation_maximum = None } );
    ( ("Tui", "pet"),
      { annotation_description = "Pet id to preselect in the terminal pet picker.\n\nCustom pet ids resolve against CODEX_HOME/pets/<pet-id>/pet.json.";
        annotation_default = Some (Null);
        annotation_minimum = None;
        annotation_maximum = None } );
    ( ("Tui", "pet_anchor"),
      { annotation_description = "Where the terminal pet should anchor vertically.\n\nDefaults to `composer`, which follows the current TUI composer viewport.";
        annotation_default = Some (Str "composer");
        annotation_minimum = None;
        annotation_maximum = None } );
    ( ("Tui", "presets"),
      { annotation_description = "Saved inputs keyed by a single digit (`0` through `9`).";
        annotation_default = Some (Obj []);
        annotation_minimum = None;
        annotation_maximum = None } );
    ( ("Tui", "question_esc_back"),
      { annotation_description = "Escape returns from async questions to the composer, preserving the answer draft.";
        annotation_default = Some (Bool true);
        annotation_minimum = None;
        annotation_maximum = None } );
    ( ("Tui", "raw_output_mode"),
      { annotation_description = "Start the TUI in raw scrollback mode for copy-friendly transcript output. Defaults to `false`.";
        annotation_default = Some (Bool false);
        annotation_minimum = None;
        annotation_maximum = None } );
    ( ("Tui", "recap_2026_seen"),
      { annotation_description = "The 2026 recap has been watched or explicitly dismissed on this device.";
        annotation_default = Some (Bool false);
        annotation_minimum = None;
        annotation_maximum = None } );
    ( ("Tui", "rendering"),
      { annotation_description = "Rich content rendering. Independent of animations and visual effects.";
        annotation_default = Some (Obj [("lists", Bool true); ("math", Bool true); ("mermaid", Bool true); ("tables", Bool true)]);
        annotation_minimum = None;
        annotation_maximum = None } );
    ( ("Tui", "resume_cwd"),
      { annotation_description = "Working directory to use when resuming or forking a session. When unset, prompt if the current and session directories differ.";
        annotation_default = Some (Null);
        annotation_minimum = None;
        annotation_maximum = None } );
    ( ("Tui", "right_click_paste"),
      { annotation_description = "Right-click text paste fallback. Defaults to `auto` (Windows/WSL/Linux). `on` also enables macOS; neither mode reads over SSH or in recognized VS Code terminals. This controls the fullscreen fallback, not the terminal's own paste binding.";
        annotation_default = Some (Str "auto");
        annotation_minimum = None;
        annotation_maximum = None } );
    ( ("Tui", "screen_reader_detection_done"),
      { annotation_description = "Records the one-time screen-reader detection attempt. Either value skips detection.";
        annotation_default = None;
        annotation_minimum = None;
        annotation_maximum = None } );
    ( ("Tui", "session_picker_view"),
      { annotation_description = "Preferred layout for resume/fork session picker results.";
        annotation_default = Some (Null);
        annotation_minimum = None;
        annotation_maximum = None } );
    ( ("Tui", "show_server_version_notice"),
      { annotation_description = "Show informational notices about connected app server version differences. Defaults to `true`; this does not control compatibility errors or version status.";
        annotation_default = Some (Bool true);
        annotation_minimum = None;
        annotation_maximum = None } );
    ( ("Tui", "show_tooltips"),
      { annotation_description = "Show startup tooltips in the TUI welcome screen. Defaults to `true`.";
        annotation_default = Some (Bool true);
        annotation_minimum = None;
        annotation_maximum = None } );
    ( ("Tui", "sidebar_width_percent"),
      { annotation_description = "Preferred docked sidebar width as a percentage of the terminal. Defaults to one third.";
        annotation_default = Some (Null);
        annotation_minimum = Some "1.0";
        annotation_maximum = Some "99.0" } );
    ( ("Tui", "status_line"),
      { annotation_description = "Ordered list of status line item identifiers.\n\nWhen set, the TUI renders the selected items as the status line. When unset, the TUI defaults to: `model-with-reasoning`, `current-dir`, and `thread-name`.";
        annotation_default = Some (Null);
        annotation_minimum = None;
        annotation_maximum = None } );
    ( ("Tui", "status_line_provider"),
      { annotation_description = "Local status line selection. Set to \"default\" for built-in items or specify an MCP server and tool.";
        annotation_default = None;
        annotation_minimum = None;
        annotation_maximum = None } );
    ( ("Tui", "status_line_use_colors"),
      { annotation_description = "Color status line items with colors derived from the active syntax theme. Defaults to `true`.";
        annotation_default = Some (Bool true);
        annotation_minimum = None;
        annotation_maximum = None } );
    ( ("Tui", "terminal_resize_reflow_max_rows"),
      { annotation_description = "Trim terminal resize-reflow replay to the most recent rendered terminal rows when the transcript exceeds this cap. Omit to use Codex's terminal-specific default. Set to `0` to keep all rendered rows.";
        annotation_default = Some (Null);
        annotation_minimum = Some "0.0";
        annotation_maximum = None } );
    ( ("Tui", "terminal_title"),
      { annotation_description = "Ordered list of terminal title item identifiers.\n\nWhen set, the TUI renders the selected items into the terminal window/tab title. When unset, the TUI defaults to: `activity`, `thread-name`, and `project-name`. The `activity` item spins while working and shows an action-required message when blocked on the user.";
        annotation_default = Some (Null);
        annotation_minimum = None;
        annotation_maximum = None } );
    ( ("Tui", "theme"),
      { annotation_description = "Syntax highlighting theme name (kebab-case).\n\nWhen set, overrides automatic light/dark theme detection. Use `/theme` in the TUI or see `$CODEX_HOME/themes` for custom themes.";
        annotation_default = Some (Null);
        annotation_minimum = None;
        annotation_maximum = None } );
    ( ("Tui", "vim_mode_default"),
      { annotation_description = "Start the composer in Vim mode (`Normal`) by default. Defaults to `false`.";
        annotation_default = Some (Bool false);
        annotation_minimum = None;
        annotation_maximum = None } );
    ( ("TuiAgentsKeymap", "archive"),
      { annotation_description = "Archive the selected task and its child agents after confirmation.";
        annotation_default = None;
        annotation_minimum = None;
        annotation_maximum = None } );
    ( ("TuiAgentsKeymap", "delete"),
      { annotation_description = "Permanently delete the selected task and its child agents after confirmation.";
        annotation_default = None;
        annotation_minimum = None;
        annotation_maximum = None } );
    ( ("TuiAgentsKeymap", "fork"),
      { annotation_description = "Fork the selected conversation and open the new session.";
        annotation_default = None;
        annotation_minimum = None;
        annotation_maximum = None } );
    ( ("TuiAgentsKeymap", "hide"),
      { annotation_description = "Hide the selected task until explicitly resumed or the TUI restarts.";
        annotation_default = None;
        annotation_minimum = None;
        annotation_maximum = None } );
    ( ("TuiAgentsKeymap", "new_task"),
      { annotation_description = "Open a new session in the selected checkout.";
        annotation_default = None;
        annotation_minimum = None;
        annotation_maximum = None } );
    ( ("TuiAgentsKeymap", "new_worktree"),
      { annotation_description = "Open a new session in a worktree from the project default branch.";
        annotation_default = None;
        annotation_minimum = None;
        annotation_maximum = None } );
    ( ("TuiAgentsKeymap", "next_group"),
      { annotation_description = "Select the first task in the next group.";
        annotation_default = None;
        annotation_minimum = None;
        annotation_maximum = None } );
    ( ("TuiAgentsKeymap", "previous_group"),
      { annotation_description = "Select the first task in the previous group.";
        annotation_default = None;
        annotation_minimum = None;
        annotation_maximum = None } );
    ( ("TuiAgentsKeymap", "rename"),
      { annotation_description = "Rename the selected task.";
        annotation_default = None;
        annotation_minimum = None;
        annotation_maximum = None } );
    ( ("TuiAgentsKeymap", "resume"),
      { annotation_description = "Open the session resume picker.";
        annotation_default = None;
        annotation_minimum = None;
        annotation_maximum = None } );
    ( ("TuiAgentsKeymap", "search"),
      { annotation_description = "Search the available agent tasks.";
        annotation_default = None;
        annotation_minimum = None;
        annotation_maximum = None } );
    ( ("TuiAgentsKeymap", "stop"),
      { annotation_description = "Stop the selected running task.";
        annotation_default = None;
        annotation_minimum = None;
        annotation_maximum = None } );
    ( ("TuiAgentsKeymap", "toggle_grouping"),
      { annotation_description = "Toggle grouping tasks by status or project.";
        annotation_default = None;
        annotation_minimum = None;
        annotation_maximum = None } );
    ( ("TuiAgentsKeymap", "toggle_pin"),
      { annotation_description = "Pin or unpin the selected task in the shared sidebar section.";
        annotation_default = None;
        annotation_minimum = None;
        annotation_maximum = None } );
    ( ("TuiApprovalKeymap", "approve"),
      { annotation_description = "Approve the primary option.";
        annotation_default = None;
        annotation_minimum = None;
        annotation_maximum = None } );
    ( ("TuiApprovalKeymap", "approve_for_prefix"),
      { annotation_description = "Approve with exec-policy prefix when that option exists.";
        annotation_default = None;
        annotation_minimum = None;
        annotation_maximum = None } );
    ( ("TuiApprovalKeymap", "approve_for_session"),
      { annotation_description = "Approve for session when that option exists.";
        annotation_default = None;
        annotation_minimum = None;
        annotation_maximum = None } );
    ( ("TuiApprovalKeymap", "cancel"),
      { annotation_description = "Cancel an elicitation request.";
        annotation_default = None;
        annotation_minimum = None;
        annotation_maximum = None } );
    ( ("TuiApprovalKeymap", "decline"),
      { annotation_description = "Decline and provide corrective guidance.";
        annotation_default = None;
        annotation_minimum = None;
        annotation_maximum = None } );
    ( ("TuiApprovalKeymap", "deny"),
      { annotation_description = "Deny without providing follow-up guidance.";
        annotation_default = None;
        annotation_minimum = None;
        annotation_maximum = None } );
    ( ("TuiApprovalKeymap", "open_fullscreen"),
      { annotation_description = "Open the full-screen approval details view.";
        annotation_default = None;
        annotation_minimum = None;
        annotation_maximum = None } );
    ( ("TuiApprovalKeymap", "open_thread"),
      { annotation_description = "Open the thread that requested approval when shown from another thread.";
        annotation_default = None;
        annotation_minimum = None;
        annotation_maximum = None } );
    ( ("TuiChatKeymap", "decrease_reasoning_effort"),
      { annotation_description = "Decrease the active reasoning effort.";
        annotation_default = None;
        annotation_minimum = None;
        annotation_maximum = None } );
    ( ("TuiChatKeymap", "edit_queued_message"),
      { annotation_description = "Move up through pending async questions, then edit the most recently queued message.";
        annotation_default = None;
        annotation_minimum = None;
        annotation_maximum = None } );
    ( ("TuiChatKeymap", "increase_reasoning_effort"),
      { annotation_description = "Increase the active reasoning effort.";
        annotation_default = None;
        annotation_minimum = None;
        annotation_maximum = None } );
    ( ("TuiChatKeymap", "interrupt_turn"),
      { annotation_description = "Interrupt the active turn.";
        annotation_default = None;
        annotation_minimum = None;
        annotation_maximum = None } );
    ( ("TuiChatKeymap", "next_permission_mode"),
      { annotation_description = "Switch to the next available permission mode.";
        annotation_default = None;
        annotation_minimum = None;
        annotation_maximum = None } );
    ( ("TuiChatKeymap", "open_presets"),
      { annotation_description = "Open saved prompts and slash commands.";
        annotation_default = None;
        annotation_minimum = None;
        annotation_maximum = None } );
    ( ("TuiChatKeymap", "previous_permission_mode"),
      { annotation_description = "Switch to the previous available permission mode.";
        annotation_default = None;
        annotation_minimum = None;
        annotation_maximum = None } );
    ( ("TuiChatKeymap", "prompt_stack_back"),
      { annotation_description = "Move back through pending async questions toward the composer.";
        annotation_default = None;
        annotation_minimum = None;
        annotation_maximum = None } );
    ( ("TuiChatKeymap", "scroll_down"),
      { annotation_description = "Scroll the fullscreen chat down by one row.";
        annotation_default = None;
        annotation_minimum = None;
        annotation_maximum = None } );
    ( ("TuiChatKeymap", "scroll_up"),
      { annotation_description = "Scroll the fullscreen chat up by one row.";
        annotation_default = None;
        annotation_minimum = None;
        annotation_maximum = None } );
    ( ("TuiChatKeymap", "skip_question"),
      { annotation_description = "Skip the focused question.";
        annotation_default = None;
        annotation_minimum = None;
        annotation_maximum = None } );
    ( ("TuiChatKeymap", "toggle_voice"),
      { annotation_description = "Start or stop a voice conversation.";
        annotation_default = None;
        annotation_minimum = None;
        annotation_maximum = None } );
    ( ("TuiChatKeymap", "toggle_voice_mute"),
      { annotation_description = "Toggle the microphone in an active voice conversation.";
        annotation_default = None;
        annotation_minimum = None;
        annotation_maximum = None } );
    ( ("TuiComposerKeymap", "history_search_next"),
      { annotation_description = "Move to the next match in reverse history search.";
        annotation_default = None;
        annotation_minimum = None;
        annotation_maximum = None } );
    ( ("TuiComposerKeymap", "history_search_previous"),
      { annotation_description = "Open reverse history search or move to the previous match.";
        annotation_default = None;
        annotation_minimum = None;
        annotation_maximum = None } );
    ( ("TuiComposerKeymap", "queue"),
      { annotation_description = "Queue the current composer draft while a task is running.";
        annotation_default = None;
        annotation_minimum = None;
        annotation_maximum = None } );
    ( ("TuiComposerKeymap", "redo"),
      { annotation_description = "Redo an undone composer edit.";
        annotation_default = None;
        annotation_minimum = None;
        annotation_maximum = None } );
    ( ("TuiComposerKeymap", "submit"),
      { annotation_description = "Submit the current composer draft.";
        annotation_default = None;
        annotation_minimum = None;
        annotation_maximum = None } );
    ( ("TuiComposerKeymap", "toggle_shortcuts"),
      { annotation_description = "Toggle the composer shortcut overlay.";
        annotation_default = None;
        annotation_minimum = None;
        annotation_maximum = None } );
    ( ("TuiComposerKeymap", "undo"),
      { annotation_description = "Undo the last edit to the composer draft.";
        annotation_default = None;
        annotation_minimum = None;
        annotation_maximum = None } );
    ( ("TuiEditorKeymap", "delete_backward"),
      { annotation_description = "Delete one grapheme to the left.";
        annotation_default = None;
        annotation_minimum = None;
        annotation_maximum = None } );
    ( ("TuiEditorKeymap", "delete_backward_word"),
      { annotation_description = "Delete the previous word.";
        annotation_default = None;
        annotation_minimum = None;
        annotation_maximum = None } );
    ( ("TuiEditorKeymap", "delete_forward"),
      { annotation_description = "Delete one grapheme to the right.";
        annotation_default = None;
        annotation_minimum = None;
        annotation_maximum = None } );
    ( ("TuiEditorKeymap", "delete_forward_word"),
      { annotation_description = "Delete the next word.";
        annotation_default = None;
        annotation_minimum = None;
        annotation_maximum = None } );
    ( ("TuiEditorKeymap", "insert_newline"),
      { annotation_description = "Insert a newline in the editor.";
        annotation_default = None;
        annotation_minimum = None;
        annotation_maximum = None } );
    ( ("TuiEditorKeymap", "kill_line_end"),
      { annotation_description = "Kill text from cursor to line end.";
        annotation_default = None;
        annotation_minimum = None;
        annotation_maximum = None } );
    ( ("TuiEditorKeymap", "kill_line_start"),
      { annotation_description = "Kill text from cursor to line start.";
        annotation_default = None;
        annotation_minimum = None;
        annotation_maximum = None } );
    ( ("TuiEditorKeymap", "kill_whole_line"),
      { annotation_description = "Kill the current line.";
        annotation_default = None;
        annotation_minimum = None;
        annotation_maximum = None } );
    ( ("TuiEditorKeymap", "move_down"),
      { annotation_description = "Move cursor down one visual line.";
        annotation_default = None;
        annotation_minimum = None;
        annotation_maximum = None } );
    ( ("TuiEditorKeymap", "move_left"),
      { annotation_description = "Move cursor left by one grapheme.";
        annotation_default = None;
        annotation_minimum = None;
        annotation_maximum = None } );
    ( ("TuiEditorKeymap", "move_line_end"),
      { annotation_description = "Move cursor to end of line.";
        annotation_default = None;
        annotation_minimum = None;
        annotation_maximum = None } );
    ( ("TuiEditorKeymap", "move_line_start"),
      { annotation_description = "Move cursor to beginning of line.";
        annotation_default = None;
        annotation_minimum = None;
        annotation_maximum = None } );
    ( ("TuiEditorKeymap", "move_right"),
      { annotation_description = "Move cursor right by one grapheme.";
        annotation_default = None;
        annotation_minimum = None;
        annotation_maximum = None } );
    ( ("TuiEditorKeymap", "move_up"),
      { annotation_description = "Move cursor up one visual line.";
        annotation_default = None;
        annotation_minimum = None;
        annotation_maximum = None } );
    ( ("TuiEditorKeymap", "move_word_left"),
      { annotation_description = "Move cursor to beginning of previous word.";
        annotation_default = None;
        annotation_minimum = None;
        annotation_maximum = None } );
    ( ("TuiEditorKeymap", "move_word_right"),
      { annotation_description = "Move cursor to end of next word.";
        annotation_default = None;
        annotation_minimum = None;
        annotation_maximum = None } );
    ( ("TuiEditorKeymap", "yank"),
      { annotation_description = "Yank the kill buffer.";
        annotation_default = None;
        annotation_minimum = None;
        annotation_maximum = None } );
    ( ("TuiEffects", "effort"),
      { annotation_description = "Animate reasoning-effort changes in the composer and footer.";
        annotation_default = Some (Bool true);
        annotation_minimum = None;
        annotation_maximum = None } );
    ( ("TuiEffects", "progress"),
      { annotation_description = "Animate activity bullets and loading spinners.";
        annotation_default = Some (Bool true);
        annotation_minimum = None;
        annotation_maximum = None } );
    ( ("TuiEffects", "shimmer"),
      { annotation_description = "Shimmer status and loading text.";
        annotation_default = Some (Bool true);
        annotation_minimum = None;
        annotation_maximum = None } );
    ( ("TuiEffects", "starfield"),
      { annotation_description = "Animate the composer starfield.";
        annotation_default = Some (Bool true);
        annotation_minimum = None;
        annotation_maximum = None } );
    ( ("TuiEffects", "title"),
      { annotation_description = "Blink the terminal-title indicator when user action is required.";
        annotation_default = Some (Bool true);
        annotation_minimum = None;
        annotation_maximum = None } );
    ( ("TuiEffects", "welcome"),
      { annotation_description = "Animate the welcome artwork.";
        annotation_default = Some (Bool true);
        annotation_minimum = None;
        annotation_maximum = None } );
    ( ("TuiGlobalKeymap", "change_host"),
      { annotation_description = "Change where a new conversation runs.";
        annotation_default = None;
        annotation_minimum = None;
        annotation_maximum = None } );
    ( ("TuiGlobalKeymap", "choose_cloud_environment"),
      { annotation_description = "Choose a saved environment for a new Cloud conversation.";
        annotation_default = None;
        annotation_minimum = None;
        annotation_maximum = None } );
    ( ("TuiGlobalKeymap", "clear_terminal"),
      { annotation_description = "Clear the terminal UI.";
        annotation_default = None;
        annotation_minimum = None;
        annotation_maximum = None } );
    ( ("TuiGlobalKeymap", "close_sidebar_tab"),
      { annotation_description = "Close the active sidebar tab.";
        annotation_default = None;
        annotation_minimum = None;
        annotation_maximum = None } );
    ( ("TuiGlobalKeymap", "copy"),
      { annotation_description = "Copy the last agent response to the clipboard.";
        annotation_default = None;
        annotation_minimum = None;
        annotation_maximum = None } );
    ( ("TuiGlobalKeymap", "equalize_pane_widths"),
      { annotation_description = "Equalize visible pane widths.";
        annotation_default = None;
        annotation_minimum = None;
        annotation_maximum = None } );
    ( ("TuiGlobalKeymap", "find_transcript"),
      { annotation_description = "Find text in the full transcript.";
        annotation_default = None;
        annotation_minimum = None;
        annotation_maximum = None } );
    ( ("TuiGlobalKeymap", "focus_activity"),
      { annotation_description = "Focus activity groups in the owned transcript to inspect their details.";
        annotation_default = None;
        annotation_minimum = None;
        annotation_maximum = None } );
    ( ("TuiGlobalKeymap", "focus_main_composer"),
      { annotation_description = "Focus the main conversation composer.";
        annotation_default = None;
        annotation_minimum = None;
        annotation_maximum = None } );
    ( ("TuiGlobalKeymap", "focus_pane_left"),
      { annotation_description = "Focus the parent conversation.";
        annotation_default = None;
        annotation_minimum = None;
        annotation_maximum = None } );
    ( ("TuiGlobalKeymap", "focus_pane_right"),
      { annotation_description = "Focus the open side conversation.";
        annotation_default = None;
        annotation_minimum = None;
        annotation_maximum = None } );
    ( ("TuiGlobalKeymap", "focus_sidebar_content"),
      { annotation_description = "Focus the side conversation, or hide it when already focused.";
        annotation_default = None;
        annotation_minimum = None;
        annotation_maximum = None } );
    ( ("TuiGlobalKeymap", "focus_sidebar_tabs"),
      { annotation_description = "Open the sidebar tab chooser.";
        annotation_default = None;
        annotation_minimum = None;
        annotation_maximum = None } );
    ( ("TuiGlobalKeymap", "hide_all_sidebars"),
      { annotation_description = "Hide Command Center and the sidebar with a key chord (default `leader o`).";
        annotation_default = None;
        annotation_minimum = None;
        annotation_maximum = None } );
    ( ("TuiGlobalKeymap", "hide_pane"),
      { annotation_description = "Hide the focused sidebar pane.";
        annotation_default = None;
        annotation_minimum = None;
        annotation_maximum = None } );
    ( ("TuiGlobalKeymap", "leader"),
      { annotation_description = "Prefix for persistent, context-aware shortcut menus.";
        annotation_default = None;
        annotation_minimum = None;
        annotation_maximum = None } );
    ( ("TuiGlobalKeymap", "maximize_pane_width"),
      { annotation_description = "Maximize the focused pane width.";
        annotation_default = None;
        annotation_minimum = None;
        annotation_maximum = None } );
    ( ("TuiGlobalKeymap", "minimize_pane_width"),
      { annotation_description = "Minimize the focused pane width.";
        annotation_default = None;
        annotation_minimum = None;
        annotation_maximum = None } );
    ( ("TuiGlobalKeymap", "move_divider_left"),
      { annotation_description = "Move the divider left when the side pane has focus.";
        annotation_default = None;
        annotation_minimum = None;
        annotation_maximum = None } );
    ( ("TuiGlobalKeymap", "move_divider_right"),
      { annotation_description = "Move the divider right when the side pane has focus.";
        annotation_default = None;
        annotation_minimum = None;
        annotation_maximum = None } );
    ( ("TuiGlobalKeymap", "open_agents"),
      { annotation_description = "Open the shared agent-session overview.";
        annotation_default = None;
        annotation_minimum = None;
        annotation_maximum = None } );
    ( ("TuiGlobalKeymap", "open_external_editor"),
      { annotation_description = "Open the external editor for the current draft.";
        annotation_default = None;
        annotation_minimum = None;
        annotation_maximum = None } );
    ( ("TuiGlobalKeymap", "open_transcript"),
      { annotation_description = "Open the transcript overlay.";
        annotation_default = None;
        annotation_minimum = None;
        annotation_maximum = None } );
    ( ("TuiGlobalKeymap", "queue"),
      { annotation_description = "Queue the current composer draft while a task is running.";
        annotation_default = None;
        annotation_minimum = None;
        annotation_maximum = None } );
    ( ("TuiGlobalKeymap", "resize_panes"),
      { annotation_description = "Enter keyboard resize mode for visible dividers.";
        annotation_default = None;
        annotation_minimum = None;
        annotation_maximum = None } );
    ( ("TuiGlobalKeymap", "select_transcript"),
      { annotation_description = "Enter keyboard selection mode for the transcript.";
        annotation_default = None;
        annotation_minimum = None;
        annotation_maximum = None } );
    ( ("TuiGlobalKeymap", "sidebar_down"),
      { annotation_description = "Switch to the next sidebar tab.";
        annotation_default = None;
        annotation_minimum = None;
        annotation_maximum = None } );
    ( ("TuiGlobalKeymap", "sidebar_up"),
      { annotation_description = "Switch to the previous sidebar tab.";
        annotation_default = None;
        annotation_minimum = None;
        annotation_maximum = None } );
    ( ("TuiGlobalKeymap", "submit"),
      { annotation_description = "Submit the current composer draft.";
        annotation_default = None;
        annotation_minimum = None;
        annotation_maximum = None } );
    ( ("TuiGlobalKeymap", "toggle_fast_mode"),
      { annotation_description = "Toggle Fast mode.";
        annotation_default = None;
        annotation_minimum = None;
        annotation_maximum = None } );
    ( ("TuiGlobalKeymap", "toggle_pane_zoom"),
      { annotation_description = "Zoom or restore the focused pane.";
        annotation_default = None;
        annotation_minimum = None;
        annotation_maximum = None } );
    ( ("TuiGlobalKeymap", "toggle_raw_output"),
      { annotation_description = "Toggle raw scrollback mode for copy-friendly transcript selection.";
        annotation_default = None;
        annotation_minimum = None;
        annotation_maximum = None } );
    ( ("TuiGlobalKeymap", "toggle_shortcuts"),
      { annotation_description = "Toggle the composer shortcut overlay.";
        annotation_default = None;
        annotation_minimum = None;
        annotation_maximum = None } );
    ( ("TuiGlobalKeymap", "toggle_side_conversation"),
      { annotation_description = "Switch between a side conversation and its parent without closing either.";
        annotation_default = None;
        annotation_minimum = None;
        annotation_maximum = None } );
    ( ("TuiGlobalKeymap", "toggle_vim_mode"),
      { annotation_description = "Toggle Vim mode for the composer input.";
        annotation_default = None;
        annotation_minimum = None;
        annotation_maximum = None } );
    ( ("TuiKeymap", "agents"),
      { annotation_description = "";
        annotation_default = Some (Obj [("archive", Null); ("delete", Null); ("fork", Null); ("hide", Null); ("new_task", Null); ("new_worktree", Null); ("next_group", Null); ("previous_group", Null); ("rename", Null); ("resume", Null); ("search", Null); ("stop", Null); ("toggle_grouping", Null); ("toggle_pin", Null)]);
        annotation_minimum = None;
        annotation_maximum = None } );
    ( ("TuiKeymap", "approval"),
      { annotation_description = "";
        annotation_default = Some (Obj [("approve", Null); ("approve_for_prefix", Null); ("approve_for_session", Null); ("cancel", Null); ("decline", Null); ("deny", Null); ("open_fullscreen", Null); ("open_thread", Null)]);
        annotation_minimum = None;
        annotation_maximum = None } );
    ( ("TuiKeymap", "chat"),
      { annotation_description = "";
        annotation_default = Some (Obj [("decrease_reasoning_effort", Null); ("edit_queued_message", Null); ("increase_reasoning_effort", Null); ("interrupt_turn", Null); ("next_permission_mode", Null); ("open_presets", Null); ("previous_permission_mode", Null); ("prompt_stack_back", Null); ("scroll_down", Null); ("scroll_up", Null); ("skip_question", Null); ("toggle_voice", Null); ("toggle_voice_mute", Null)]);
        annotation_minimum = None;
        annotation_maximum = None } );
    ( ("TuiKeymap", "composer"),
      { annotation_description = "";
        annotation_default = Some (Obj [("history_search_next", Null); ("history_search_previous", Null); ("queue", Null); ("redo", Null); ("submit", Null); ("toggle_shortcuts", Null); ("undo", Null)]);
        annotation_minimum = None;
        annotation_maximum = None } );
    ( ("TuiKeymap", "editor"),
      { annotation_description = "";
        annotation_default = Some (Obj [("delete_backward", Null); ("delete_backward_word", Null); ("delete_forward", Null); ("delete_forward_word", Null); ("insert_newline", Null); ("kill_line_end", Null); ("kill_line_start", Null); ("kill_whole_line", Null); ("move_down", Null); ("move_left", Null); ("move_line_end", Null); ("move_line_start", Null); ("move_right", Null); ("move_up", Null); ("move_word_left", Null); ("move_word_right", Null); ("yank", Null)]);
        annotation_minimum = None;
        annotation_maximum = None } );
    ( ("TuiKeymap", "global"),
      { annotation_description = "";
        annotation_default = Some (Obj [("change_host", Null); ("choose_cloud_environment", Null); ("clear_terminal", Null); ("close_sidebar_tab", Null); ("copy", Null); ("equalize_pane_widths", Null); ("find_transcript", Null); ("focus_activity", Null); ("focus_main_composer", Null); ("focus_pane_left", Null); ("focus_pane_right", Null); ("focus_sidebar_content", Null); ("focus_sidebar_tabs", Null); ("hide_all_sidebars", Null); ("hide_pane", Null); ("leader", Null); ("maximize_pane_width", Null); ("minimize_pane_width", Null); ("move_divider_left", Null); ("move_divider_right", Null); ("open_agents", Null); ("open_external_editor", Null); ("open_transcript", Null); ("queue", Null); ("resize_panes", Null); ("select_transcript", Null); ("sidebar_down", Null); ("sidebar_up", Null); ("submit", Null); ("toggle_fast_mode", Null); ("toggle_pane_zoom", Null); ("toggle_raw_output", Null); ("toggle_shortcuts", Null); ("toggle_side_conversation", Null); ("toggle_vim_mode", Null)]);
        annotation_minimum = None;
        annotation_maximum = None } );
    ( ("TuiKeymap", "list"),
      { annotation_description = "";
        annotation_default = Some (Obj [("accept", Null); ("cancel", Null); ("jump_bottom", Null); ("jump_top", Null); ("move_down", Null); ("move_left", Null); ("move_right", Null); ("move_up", Null); ("page_down", Null); ("page_up", Null)]);
        annotation_minimum = None;
        annotation_maximum = None } );
    ( ("TuiKeymap", "pager"),
      { annotation_description = "";
        annotation_default = Some (Obj [("close", Null); ("close_transcript", Null); ("find", Null); ("half_page_down", Null); ("half_page_up", Null); ("jump_bottom", Null); ("jump_top", Null); ("mark_markdown", Null); ("page_down", Null); ("page_up", Null); ("scroll_down", Null); ("scroll_up", Null)]);
        annotation_minimum = None;
        annotation_maximum = None } );
    ( ("TuiKeymap", "vim_normal"),
      { annotation_description = "";
        annotation_default = Some (Obj [("append_after_cursor", Null); ("append_line_end", Null); ("cancel_operator", Null); ("change_to_line_end", Null); ("delete_char", Null); ("delete_char_backward", Null); ("delete_to_line_end", Null); ("enter_insert", Null); ("enter_replace_mode", Null); ("find_backward", Null); ("find_forward", Null); ("insert_line_start", Null); ("jump_bottom", Null); ("jump_top", Null); ("move_down", Null); ("move_left", Null); ("move_line_end", Null); ("move_line_start", Null); ("move_right", Null); ("move_up", Null); ("move_word_backward", Null); ("move_word_end", Null); ("move_word_forward", Null); ("open_line_above", Null); ("open_line_below", Null); ("paste_after", Null); ("paste_before", Null); ("redo", Null); ("repeat_last_change", Null); ("replace_char", Null); ("start_change_operator", Null); ("start_delete_operator", Null); ("start_yank_operator", Null); ("substitute_char", Null); ("substitute_line", Null); ("till_backward", Null); ("till_forward", Null); ("toggle_case", Null); ("undo", Null); ("yank_line", Null)]);
        annotation_minimum = None;
        annotation_maximum = None } );
    ( ("TuiKeymap", "vim_operator"),
      { annotation_description = "";
        annotation_default = Some (Obj [("cancel", Null); ("delete_line", Null); ("motion_down", Null); ("motion_find_backward", Null); ("motion_find_forward", Null); ("motion_jump_bottom", Null); ("motion_jump_top", Null); ("motion_left", Null); ("motion_line_end", Null); ("motion_line_start", Null); ("motion_right", Null); ("motion_till_backward", Null); ("motion_till_forward", Null); ("motion_up", Null); ("motion_word_backward", Null); ("motion_word_end", Null); ("motion_word_forward", Null); ("select_around_text_object", Null); ("select_inner_text_object", Null); ("yank_line", Null)]);
        annotation_minimum = None;
        annotation_maximum = None } );
    ( ("TuiKeymap", "vim_search"),
      { annotation_description = "";
        annotation_default = Some (Obj [("backward", Null); ("forward", Null); ("next", Null); ("previous", Null)]);
        annotation_minimum = None;
        annotation_maximum = None } );
    ( ("TuiKeymap", "vim_text_object"),
      { annotation_description = "";
        annotation_default = Some (Obj [("backtick", Null); ("big_word", Null); ("braces", Null); ("brackets", Null); ("cancel", Null); ("double_quote", Null); ("parentheses", Null); ("single_quote", Null); ("word", Null)]);
        annotation_minimum = None;
        annotation_maximum = None } );
    ( ("TuiListKeymap", "accept"),
      { annotation_description = "Accept current selection.";
        annotation_default = None;
        annotation_minimum = None;
        annotation_maximum = None } );
    ( ("TuiListKeymap", "cancel"),
      { annotation_description = "Cancel and close selection view.";
        annotation_default = None;
        annotation_minimum = None;
        annotation_maximum = None } );
    ( ("TuiListKeymap", "jump_bottom"),
      { annotation_description = "Jump to the last list item.";
        annotation_default = None;
        annotation_minimum = None;
        annotation_maximum = None } );
    ( ("TuiListKeymap", "jump_top"),
      { annotation_description = "Jump to the first list item.";
        annotation_default = None;
        annotation_minimum = None;
        annotation_maximum = None } );
    ( ("TuiListKeymap", "move_down"),
      { annotation_description = "Move list selection down.";
        annotation_default = None;
        annotation_minimum = None;
        annotation_maximum = None } );
    ( ("TuiListKeymap", "move_left"),
      { annotation_description = "Move horizontally left in list pickers that support horizontal actions.";
        annotation_default = None;
        annotation_minimum = None;
        annotation_maximum = None } );
    ( ("TuiListKeymap", "move_right"),
      { annotation_description = "Move horizontally right in list pickers that support horizontal actions.";
        annotation_default = None;
        annotation_minimum = None;
        annotation_maximum = None } );
    ( ("TuiListKeymap", "move_up"),
      { annotation_description = "Move list selection up.";
        annotation_default = None;
        annotation_minimum = None;
        annotation_maximum = None } );
    ( ("TuiListKeymap", "page_down"),
      { annotation_description = "Move list selection down by one page.";
        annotation_default = None;
        annotation_minimum = None;
        annotation_maximum = None } );
    ( ("TuiListKeymap", "page_up"),
      { annotation_description = "Move list selection up by one page.";
        annotation_default = None;
        annotation_minimum = None;
        annotation_maximum = None } );
    ( ("TuiPagerKeymap", "close"),
      { annotation_description = "Close the pager overlay.";
        annotation_default = None;
        annotation_minimum = None;
        annotation_maximum = None } );
    ( ("TuiPagerKeymap", "close_transcript"),
      { annotation_description = "Close the transcript overlay via its dedicated toggle key.";
        annotation_default = None;
        annotation_minimum = None;
        annotation_maximum = None } );
    ( ("TuiPagerKeymap", "find"),
      { annotation_description = "Find text in a transcript pager.";
        annotation_default = None;
        annotation_minimum = None;
        annotation_maximum = None } );
    ( ("TuiPagerKeymap", "half_page_down"),
      { annotation_description = "Scroll down by half a page.";
        annotation_default = None;
        annotation_minimum = None;
        annotation_maximum = None } );
    ( ("TuiPagerKeymap", "half_page_up"),
      { annotation_description = "Scroll up by half a page.";
        annotation_default = None;
        annotation_minimum = None;
        annotation_maximum = None } );
    ( ("TuiPagerKeymap", "jump_bottom"),
      { annotation_description = "Jump to the end.";
        annotation_default = None;
        annotation_minimum = None;
        annotation_maximum = None } );
    ( ("TuiPagerKeymap", "jump_top"),
      { annotation_description = "Jump to the beginning.";
        annotation_default = None;
        annotation_minimum = None;
        annotation_maximum = None } );
    ( ("TuiPagerKeymap", "mark_markdown"),
      { annotation_description = "Mark Markdown structure under the caret in transcript selection mode.";
        annotation_default = None;
        annotation_minimum = None;
        annotation_maximum = None } );
    ( ("TuiPagerKeymap", "page_down"),
      { annotation_description = "Scroll down by one page.";
        annotation_default = None;
        annotation_minimum = None;
        annotation_maximum = None } );
    ( ("TuiPagerKeymap", "page_up"),
      { annotation_description = "Scroll up by one page.";
        annotation_default = None;
        annotation_minimum = None;
        annotation_maximum = None } );
    ( ("TuiPagerKeymap", "scroll_down"),
      { annotation_description = "Scroll down by one row.";
        annotation_default = None;
        annotation_minimum = None;
        annotation_maximum = None } );
    ( ("TuiPagerKeymap", "scroll_up"),
      { annotation_description = "Scroll up by one row.";
        annotation_default = None;
        annotation_minimum = None;
        annotation_maximum = None } );
    ( ("TuiRendering", "lists"),
      { annotation_description = "Render Markdown bullets and task-list markers as Unicode symbols.";
        annotation_default = Some (Bool true);
        annotation_minimum = None;
        annotation_maximum = None } );
    ( ("TuiRendering", "math"),
      { annotation_description = "Render math expressions using Unicode notation.";
        annotation_default = Some (Bool true);
        annotation_minimum = None;
        annotation_maximum = None } );
    ( ("TuiRendering", "mermaid"),
      { annotation_description = "Render Mermaid code blocks as diagrams.";
        annotation_default = Some (Bool true);
        annotation_minimum = None;
        annotation_maximum = None } );
    ( ("TuiRendering", "tables"),
      { annotation_description = "Render pipe tables, including tables inside Markdown fences.";
        annotation_default = Some (Bool true);
        annotation_minimum = None;
        annotation_maximum = None } );
    ( ("TuiVimNormalKeymap", "append_after_cursor"),
      { annotation_description = "Enter insert mode after cursor (`a`).";
        annotation_default = None;
        annotation_minimum = None;
        annotation_maximum = None } );
    ( ("TuiVimNormalKeymap", "append_line_end"),
      { annotation_description = "Enter insert mode at end of line (`A`).";
        annotation_default = None;
        annotation_minimum = None;
        annotation_maximum = None } );
    ( ("TuiVimNormalKeymap", "cancel_operator"),
      { annotation_description = "Cancel a pending operator and return to normal mode.";
        annotation_default = None;
        annotation_minimum = None;
        annotation_maximum = None } );
    ( ("TuiVimNormalKeymap", "change_to_line_end"),
      { annotation_description = "Change from cursor to end of line and enter insert mode (`C`).";
        annotation_default = None;
        annotation_minimum = None;
        annotation_maximum = None } );
    ( ("TuiVimNormalKeymap", "delete_char"),
      { annotation_description = "Delete character under cursor (`x`).";
        annotation_default = None;
        annotation_minimum = None;
        annotation_maximum = None } );
    ( ("TuiVimNormalKeymap", "delete_char_backward"),
      { annotation_description = "Delete the character before the cursor (`X`).";
        annotation_default = None;
        annotation_minimum = None;
        annotation_maximum = None } );
    ( ("TuiVimNormalKeymap", "delete_to_line_end"),
      { annotation_description = "Delete from cursor to end of line (`D`).";
        annotation_default = None;
        annotation_minimum = None;
        annotation_maximum = None } );
    ( ("TuiVimNormalKeymap", "enter_insert"),
      { annotation_description = "Enter insert mode at cursor (`i`).";
        annotation_default = None;
        annotation_minimum = None;
        annotation_maximum = None } );
    ( ("TuiVimNormalKeymap", "enter_replace_mode"),
      { annotation_description = "Enter replace mode and overwrite characters under the cursor (`R`).";
        annotation_default = None;
        annotation_minimum = None;
        annotation_maximum = None } );
    ( ("TuiVimNormalKeymap", "find_backward"),
      { annotation_description = "Find the previous character on the current line (`F`).";
        annotation_default = None;
        annotation_minimum = None;
        annotation_maximum = None } );
    ( ("TuiVimNormalKeymap", "find_forward"),
      { annotation_description = "Find the next character on the current line (`f`).";
        annotation_default = None;
        annotation_minimum = None;
        annotation_maximum = None } );
    ( ("TuiVimNormalKeymap", "insert_line_start"),
      { annotation_description = "Enter insert mode at first non-blank of line (`I`).";
        annotation_default = None;
        annotation_minimum = None;
        annotation_maximum = None } );
    ( ("TuiVimNormalKeymap", "jump_bottom"),
      { annotation_description = "Jump to the last buffer line (`G`).";
        annotation_default = None;
        annotation_minimum = None;
        annotation_maximum = None } );
    ( ("TuiVimNormalKeymap", "jump_top"),
      { annotation_description = "Begin a jump to the first buffer line (`gg`).";
        annotation_default = None;
        annotation_minimum = None;
        annotation_maximum = None } );
    ( ("TuiVimNormalKeymap", "move_down"),
      { annotation_description = "Move cursor down (`j`), or recall newer composer history at history boundaries.";
        annotation_default = None;
        annotation_minimum = None;
        annotation_maximum = None } );
    ( ("TuiVimNormalKeymap", "move_left"),
      { annotation_description = "Move cursor left (`h`).";
        annotation_default = None;
        annotation_minimum = None;
        annotation_maximum = None } );
    ( ("TuiVimNormalKeymap", "move_line_end"),
      { annotation_description = "Move cursor to end of line (`$`).";
        annotation_default = None;
        annotation_minimum = None;
        annotation_maximum = None } );
    ( ("TuiVimNormalKeymap", "move_line_start"),
      { annotation_description = "Move cursor to start of line (`0`).";
        annotation_default = None;
        annotation_minimum = None;
        annotation_maximum = None } );
    ( ("TuiVimNormalKeymap", "move_right"),
      { annotation_description = "Move cursor right (`l`).";
        annotation_default = None;
        annotation_minimum = None;
        annotation_maximum = None } );
    ( ("TuiVimNormalKeymap", "move_up"),
      { annotation_description = "Move cursor up (`k`), or recall older composer history at history boundaries.";
        annotation_default = None;
        annotation_minimum = None;
        annotation_maximum = None } );
    ( ("TuiVimNormalKeymap", "move_word_backward"),
      { annotation_description = "Move cursor to start of previous word (`b`).";
        annotation_default = None;
        annotation_minimum = None;
        annotation_maximum = None } );
    ( ("TuiVimNormalKeymap", "move_word_end"),
      { annotation_description = "Move cursor to end of current/next word (`e`).";
        annotation_default = None;
        annotation_minimum = None;
        annotation_maximum = None } );
    ( ("TuiVimNormalKeymap", "move_word_forward"),
      { annotation_description = "Move cursor to start of next word (`w`).";
        annotation_default = None;
        annotation_minimum = None;
        annotation_maximum = None } );
    ( ("TuiVimNormalKeymap", "open_line_above"),
      { annotation_description = "Open a new line above and enter insert mode (`O`).";
        annotation_default = None;
        annotation_minimum = None;
        annotation_maximum = None } );
    ( ("TuiVimNormalKeymap", "open_line_below"),
      { annotation_description = "Open a new line below and enter insert mode (`o`).";
        annotation_default = None;
        annotation_minimum = None;
        annotation_maximum = None } );
    ( ("TuiVimNormalKeymap", "paste_after"),
      { annotation_description = "Paste after cursor (`p`).";
        annotation_default = None;
        annotation_minimum = None;
        annotation_maximum = None } );
    ( ("TuiVimNormalKeymap", "paste_before"),
      { annotation_description = "Paste before cursor or above the current line (`P`).";
        annotation_default = None;
        annotation_minimum = None;
        annotation_maximum = None } );
    ( ("TuiVimNormalKeymap", "redo"),
      { annotation_description = "Redo the last undone edit (`ctrl-r`).";
        annotation_default = None;
        annotation_minimum = None;
        annotation_maximum = None } );
    ( ("TuiVimNormalKeymap", "repeat_last_change"),
      { annotation_description = "Repeat the last complete edit (`.`).";
        annotation_default = None;
        annotation_minimum = None;
        annotation_maximum = None } );
    ( ("TuiVimNormalKeymap", "replace_char"),
      { annotation_description = "Replace the character under the cursor (`r`).";
        annotation_default = None;
        annotation_minimum = None;
        annotation_maximum = None } );
    ( ("TuiVimNormalKeymap", "start_change_operator"),
      { annotation_description = "Begin change operator; next keys select a text object.";
        annotation_default = None;
        annotation_minimum = None;
        annotation_maximum = None } );
    ( ("TuiVimNormalKeymap", "start_delete_operator"),
      { annotation_description = "Begin delete operator; next key selects motion (`d`).";
        annotation_default = None;
        annotation_minimum = None;
        annotation_maximum = None } );
    ( ("TuiVimNormalKeymap", "start_yank_operator"),
      { annotation_description = "Begin yank operator; next key selects motion (`y`).";
        annotation_default = None;
        annotation_minimum = None;
        annotation_maximum = None } );
    ( ("TuiVimNormalKeymap", "substitute_char"),
      { annotation_description = "Delete character under cursor and enter insert mode (`s`).";
        annotation_default = None;
        annotation_minimum = None;
        annotation_maximum = None } );
    ( ("TuiVimNormalKeymap", "substitute_line"),
      { annotation_description = "Change the current line and enter insert mode (`S`).";
        annotation_default = None;
        annotation_minimum = None;
        annotation_maximum = None } );
    ( ("TuiVimNormalKeymap", "till_backward"),
      { annotation_description = "Stop after the previous character on the current line (`T`).";
        annotation_default = None;
        annotation_minimum = None;
        annotation_maximum = None } );
    ( ("TuiVimNormalKeymap", "till_forward"),
      { annotation_description = "Stop before the next character on the current line (`t`).";
        annotation_default = None;
        annotation_minimum = None;
        annotation_maximum = None } );
    ( ("TuiVimNormalKeymap", "toggle_case"),
      { annotation_description = "Toggle the case of the character under the cursor and move right (`~`).";
        annotation_default = None;
        annotation_minimum = None;
        annotation_maximum = None } );
    ( ("TuiVimNormalKeymap", "undo"),
      { annotation_description = "Undo the last complete edit (`u`).";
        annotation_default = None;
        annotation_minimum = None;
        annotation_maximum = None } );
    ( ("TuiVimNormalKeymap", "yank_line"),
      { annotation_description = "Yank the entire line (`Y`).";
        annotation_default = None;
        annotation_minimum = None;
        annotation_maximum = None } );
    ( ("TuiVimOperatorKeymap", "cancel"),
      { annotation_description = "Cancel the pending operator and return to normal mode.";
        annotation_default = None;
        annotation_minimum = None;
        annotation_maximum = None } );
    ( ("TuiVimOperatorKeymap", "delete_line"),
      { annotation_description = "Repeat delete operator to delete the whole line (`dd`).";
        annotation_default = None;
        annotation_minimum = None;
        annotation_maximum = None } );
    ( ("TuiVimOperatorKeymap", "motion_down"),
      { annotation_description = "Motion: down one line (`j`).";
        annotation_default = None;
        annotation_minimum = None;
        annotation_maximum = None } );
    ( ("TuiVimOperatorKeymap", "motion_find_backward"),
      { annotation_description = "Motion: find the previous character on the current line (`F`).";
        annotation_default = None;
        annotation_minimum = None;
        annotation_maximum = None } );
    ( ("TuiVimOperatorKeymap", "motion_find_forward"),
      { annotation_description = "Motion: find the next character on the current line (`f`).";
        annotation_default = None;
        annotation_minimum = None;
        annotation_maximum = None } );
    ( ("TuiVimOperatorKeymap", "motion_jump_bottom"),
      { annotation_description = "Motion: jump to the last buffer line (`G`).";
        annotation_default = None;
        annotation_minimum = None;
        annotation_maximum = None } );
    ( ("TuiVimOperatorKeymap", "motion_jump_top"),
      { annotation_description = "Motion: begin a jump to the first buffer line (`gg`).";
        annotation_default = None;
        annotation_minimum = None;
        annotation_maximum = None } );
    ( ("TuiVimOperatorKeymap", "motion_left"),
      { annotation_description = "Motion: left (`h`).";
        annotation_default = None;
        annotation_minimum = None;
        annotation_maximum = None } );
    ( ("TuiVimOperatorKeymap", "motion_line_end"),
      { annotation_description = "Motion: to end of line (`$`).";
        annotation_default = None;
        annotation_minimum = None;
        annotation_maximum = None } );
    ( ("TuiVimOperatorKeymap", "motion_line_start"),
      { annotation_description = "Motion: to start of line (`0`).";
        annotation_default = None;
        annotation_minimum = None;
        annotation_maximum = None } );
    ( ("TuiVimOperatorKeymap", "motion_right"),
      { annotation_description = "Motion: right (`l`).";
        annotation_default = None;
        annotation_minimum = None;
        annotation_maximum = None } );
    ( ("TuiVimOperatorKeymap", "motion_till_backward"),
      { annotation_description = "Motion: stop after the previous character on the current line (`T`).";
        annotation_default = None;
        annotation_minimum = None;
        annotation_maximum = None } );
    ( ("TuiVimOperatorKeymap", "motion_till_forward"),
      { annotation_description = "Motion: stop before the next character on the current line (`t`).";
        annotation_default = None;
        annotation_minimum = None;
        annotation_maximum = None } );
    ( ("TuiVimOperatorKeymap", "motion_up"),
      { annotation_description = "Motion: up one line (`k`).";
        annotation_default = None;
        annotation_minimum = None;
        annotation_maximum = None } );
    ( ("TuiVimOperatorKeymap", "motion_word_backward"),
      { annotation_description = "Motion: to start of previous word (`b`).";
        annotation_default = None;
        annotation_minimum = None;
        annotation_maximum = None } );
    ( ("TuiVimOperatorKeymap", "motion_word_end"),
      { annotation_description = "Motion: to end of current/next word (`e`).";
        annotation_default = None;
        annotation_minimum = None;
        annotation_maximum = None } );
    ( ("TuiVimOperatorKeymap", "motion_word_forward"),
      { annotation_description = "Motion: to start of next word (`w`).";
        annotation_default = None;
        annotation_minimum = None;
        annotation_maximum = None } );
    ( ("TuiVimOperatorKeymap", "select_around_text_object"),
      { annotation_description = "Select an around text object after an operator.";
        annotation_default = None;
        annotation_minimum = None;
        annotation_maximum = None } );
    ( ("TuiVimOperatorKeymap", "select_inner_text_object"),
      { annotation_description = "Select an inner text object after an operator.";
        annotation_default = None;
        annotation_minimum = None;
        annotation_maximum = None } );
    ( ("TuiVimOperatorKeymap", "yank_line"),
      { annotation_description = "Repeat yank operator to yank the whole line (`yy`).";
        annotation_default = None;
        annotation_minimum = None;
        annotation_maximum = None } );
    ( ("TuiVimSearchKeymap", "backward"),
      { annotation_description = "Search backward in the active buffer (`?`).";
        annotation_default = None;
        annotation_minimum = None;
        annotation_maximum = None } );
    ( ("TuiVimSearchKeymap", "forward"),
      { annotation_description = "Search forward in the active buffer (`/`).";
        annotation_default = None;
        annotation_minimum = None;
        annotation_maximum = None } );
    ( ("TuiVimSearchKeymap", "next"),
      { annotation_description = "Repeat the accepted search (`n`).";
        annotation_default = None;
        annotation_minimum = None;
        annotation_maximum = None } );
    ( ("TuiVimSearchKeymap", "previous"),
      { annotation_description = "Repeat in the opposite direction (`N`).";
        annotation_default = None;
        annotation_minimum = None;
        annotation_maximum = None } );
    ( ("TuiVimTextObjectKeymap", "backtick"),
      { annotation_description = "Text object: backticks.";
        annotation_default = None;
        annotation_minimum = None;
        annotation_maximum = None } );
    ( ("TuiVimTextObjectKeymap", "big_word"),
      { annotation_description = "Text object: whitespace-delimited WORD.";
        annotation_default = None;
        annotation_minimum = None;
        annotation_maximum = None } );
    ( ("TuiVimTextObjectKeymap", "braces"),
      { annotation_description = "Text object: braces.";
        annotation_default = None;
        annotation_minimum = None;
        annotation_maximum = None } );
    ( ("TuiVimTextObjectKeymap", "brackets"),
      { annotation_description = "Text object: brackets.";
        annotation_default = None;
        annotation_minimum = None;
        annotation_maximum = None } );
    ( ("TuiVimTextObjectKeymap", "cancel"),
      { annotation_description = "Cancel the pending text-object command.";
        annotation_default = None;
        annotation_minimum = None;
        annotation_maximum = None } );
    ( ("TuiVimTextObjectKeymap", "double_quote"),
      { annotation_description = "Text object: double quotes.";
        annotation_default = None;
        annotation_minimum = None;
        annotation_maximum = None } );
    ( ("TuiVimTextObjectKeymap", "parentheses"),
      { annotation_description = "Text object: parentheses.";
        annotation_default = None;
        annotation_minimum = None;
        annotation_maximum = None } );
    ( ("TuiVimTextObjectKeymap", "single_quote"),
      { annotation_description = "Text object: single quotes.";
        annotation_default = None;
        annotation_minimum = None;
        annotation_maximum = None } );
    ( ("TuiVimTextObjectKeymap", "word"),
      { annotation_description = "Text object: word.";
        annotation_default = None;
        annotation_minimum = None;
        annotation_maximum = None } );
    ( ("UpdatePlanToolConfig", "enabled"),
      { annotation_description = "";
        annotation_default = Some (Bool false);
        annotation_minimum = None;
        annotation_maximum = None } );
    ( ("WindowsToml", "allow_mxc"),
      { annotation_description = "False blocks both explicit MXC configuration and automatic selection.";
        annotation_default = None;
        annotation_minimum = None;
        annotation_maximum = None } );
  ]

(* Remaining schemars validation annotations from upstream
   core/config.schema.json that the description/default/range
   table above does not carry: #[schemars(length(..))] /
   #[schemars(regex(..))] string constraints and
   #[schemars(range(min = 0.0, exclusive_min = true))] -- the
   only exclusiveMinimum / minLength / maxLength / pattern
   occurrences in the generated schema at baseline 52baeae
   (MultiAgentV2ConfigToml.tool_namespace,
   TokenBudgetConfigToml messages,
   RolloutBudgetConfigToml.limit_budget, Tui.mouse_scroll_speed;
   ReasoningEffort's minLength rides its definition below).
   New code: ococ has no schemars emitter to reuse. *)
type extra_annotation = {
  extra_exclusive_minimum : string option;
  extra_min_length : int option;
  extra_max_length : int option;
  extra_pattern : string option;
}

let no_extra =
  {
    extra_exclusive_minimum = None;
    extra_min_length = None;
    extra_max_length = None;
    extra_pattern = None;
  }

let property_extra_annotations =
  [
    ( ("MultiAgentV2ConfigToml", "tool_namespace"),
      {
        no_extra with
        extra_min_length = Some 1;
        extra_max_length = Some 64;
        extra_pattern = Some "^[a-zA-Z0-9_-]+$";
      } );
    ( ("TokenBudgetConfigToml", "auto_compact_fallback_prompt"),
      { no_extra with extra_max_length = Some 2000 } );
    ( ("TokenBudgetConfigToml", "guidance_message"),
      { no_extra with extra_max_length = Some 2000 } );
    ( ("TokenBudgetConfigToml", "reminder_message_template"),
      {
        no_extra with
        extra_min_length = Some 1;
        extra_max_length = Some 2000;
      } );
    ( ("RolloutBudgetConfigToml", "limit_budget"),
      { no_extra with extra_exclusive_minimum = Some "0.0" } );
    ( ("Tui", "mouse_scroll_speed"),
      { no_extra with extra_exclusive_minimum = Some "0.0" } );
  ]

let apply_extra_annotation definition property schema =
  match
    List.assoc_opt (definition, property) property_extra_annotations
  with
  | None -> schema
  | Some extra -> (
      match schema with
      | Obj entries ->
          let add key value entries =
            match value with
            | None -> entries
            | Some value ->
                (key, value)
                :: List.filter (fun (k, _) -> k <> key) entries
          in
          Obj
            (entries
            |> add "exclusiveMinimum"
                 (Option.map (fun n -> Num n)
                    extra.extra_exclusive_minimum)
            |> add "minLength"
                 (Option.map
                    (fun n -> Num (string_of_int n))
                    extra.extra_min_length)
            |> add "maxLength"
                 (Option.map
                    (fun n -> Num (string_of_int n))
                    extra.extra_max_length)
            |> add "pattern"
                 (Option.map (fun p -> Str p) extra.extra_pattern))
      | other -> other)

let apply_property_annotation definition property schema =
  match
    List.assoc_opt (definition, property) property_annotations
  with
  | None -> apply_extra_annotation definition property schema
  | Some annotation ->
      let schema =
        match schema with
        | Obj entries ->
            let replace key value entries =
              match value with
              | None -> entries
              | Some value ->
                  (key, value)
                  :: List.filter (fun (k, _) -> k <> key) entries
            in
            Obj
              (entries
              |> replace "default" annotation.annotation_default
              |> replace "minimum"
                   (Option.map
                      (fun n -> Num n)
                      annotation.annotation_minimum)
              |> replace "maximum"
                   (Option.map
                      (fun n -> Num n)
                      annotation.annotation_maximum))
        | other -> other
      in
      apply_extra_annotation definition property
        (with_description annotation.annotation_description schema)


let definition_of_item (item : Codex_config_upstream_surface_inventory.item) =
  match item.kind with
  | "struct" ->
      let properties =
        List.map
          (fun (f : Codex_config_upstream_surface_inventory.field) ->
            let property =
              if f.serde_rename <> "" then f.serde_rename else f.fname
            in
            ( property,
              apply_property_annotation item.name property
                (schema_of_rust_type f.rust_type) ))
          item.fields
      in
      let required =
        List.filter_map
          (fun (f : Codex_config_upstream_surface_inventory.field) ->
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
          (fun (v : Codex_config_upstream_surface_inventory.variant) ->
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
    (* ReasoningEffort (protocol): transparent non-empty string,
       schemars length(min = 1) *)
    ( "ReasoningEffort",
      with_description
        "A non-empty reasoning effort value advertised by the model."
        (Obj
           [ ("type", Str "string"); ("minLength", Num "1") ]) );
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
  Codex_config_upstream_surface_inventory.modules
  |> List.filter (fun m -> not m.Codex_config_upstream_surface_inventory.is_test)
  |> List.concat_map (fun m -> m.Codex_config_upstream_surface_inventory.items)
  |> List.filter_map (fun item ->
         if
           (item.Codex_config_upstream_surface_inventory.kind = "struct"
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
        ( field.name,
          with_description description
            (apply_property_annotation "" field.name
               (schema_of_field field)) ))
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

(* serde_json::to_vec_pretty: no trailing newline (the checked-in
   core/config.schema.json fixture ends at the closing brace) *)
let config_schema_json () =
  json_to_string (canonicalize (config_schema ()))

(* write_config_schema (schema.rs) + config-schema main default path *)
let write_config_schema path =
  let oc = open_out_bin path in
  output_string oc (config_schema_json ());
  close_out oc

let default_schema_out_path = "core/config.schema.json"

(* ---------- schema generation semantics (schema.rs +
   config-schema/src/main.rs) ---------- *)

(* SchemaSettings::draft07 with option_add_null_type = false:
   Option<T> fields render as T (no "null" type added) and are
   simply not required *)
type schema_settings = {
  draft : string;
  option_add_null_type : bool;
}

let config_schema_settings =
  { draft = "draft07"; option_add_null_type = false }

let schema_draft07_uri = "http://json-schema.org/draft-07/schema#"

(* config-schema CLI (clap): codex-write-config-schema
   [--out PATH]; help text verbatim from the derive doc *)
let write_config_schema_program_name = "codex-write-config-schema"

let write_config_schema_about =
  "Generate the JSON Schema for `config.toml` and write it to `config.schema.json`."

type write_config_schema_args = { out : string option }

let parse_write_config_schema_args argv =
  let rec go out = function
    | [] -> Ok { out }
    | ("-o" | "--out") :: path :: rest -> go (Some path) rest
    | [ ("-o" | "--out") ] ->
        Error "error: a value is required for '--out <PATH>' but none was supplied"
    | arg :: rest
      when String.length arg > 6 && String.sub arg 0 6 = "--out=" ->
        go (Some (String.sub arg 6 (String.length arg - 6))) rest
    | arg :: _ ->
        Error
          (Printf.sprintf
             "error: unexpected argument '%s' found" arg)
  in
  go None argv

(* default_out_path (config-schema/src/main.rs): CARGO_MANIFEST_DIR
   wins (Cargo supplies it even outside the checkout); otherwise
   walk cwd ancestors looking for a directory (or its codex-rs
   child) holding both config-schema/Cargo.toml and
   core/Cargo.toml; bail wording verbatim *)
let default_out_path_with ~manifest_dir ~cwd ~is_file =
  match manifest_dir with
  | Some dir -> Ok (dir ^ "/../core/config.schema.json")
  | None ->
      let rec ancestors dir =
        dir
        ::
        (let parent = Filename.dirname dir in
         if parent = dir then [] else ancestors parent)
      in
      let is_checkout dir =
        is_file (dir ^ "/config-schema/Cargo.toml")
        && is_file (dir ^ "/core/Cargo.toml")
      in
      let rec search = function
        | [] ->
            Error
              "could not locate the Codex checkout; specify the schema output with --out"
        | dir :: rest ->
            if is_checkout dir then
              Ok (dir ^ "/core/config.schema.json")
            else if is_checkout (dir ^ "/codex-rs") then
              Ok (dir ^ "/codex-rs/core/config.schema.json")
            else search rest
      in
      search (ancestors cwd)

let default_out_path () =
  default_out_path_with
    ~manifest_dir:(Sys.getenv_opt "CARGO_MANIFEST_DIR")
    ~cwd:(Sys.getcwd ())
    ~is_file:(fun path ->
      try
        let stat = Unix.stat path in
        stat.Unix.st_kind = Unix.S_REG
      with _ -> false)

(* write_config_schema with the CLI's path resolution: explicit
   --out wins, otherwise default_out_path; the file content is
   config_schema_json (canonicalized, pretty, no trailing
   newline, as serde_json::to_vec_pretty) *)
let run_write_config_schema argv =
  match parse_write_config_schema_args argv with
  | Error message -> Error message
  | Ok { out } -> (
      let path =
        match out with
        | Some path -> Ok path
        | None -> default_out_path ()
      in
      match path with
      | Error message -> Error message
      | Ok path -> (
          try
            write_config_schema path;
            Ok path
          with Sys_error message -> Error message))
