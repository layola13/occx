(* Typed config values for occx (OCCX-006 core schema).

   Upstream correspondence (baseline 52baeae):
   - ConfigToml field set: codex-rs/config/src/config_toml.rs
     (full 109-field table in Codex_config_toml_field_tables; the record below types
     the P0 core fields and retains the raw merged TOML table for the rest)
   - SandboxMode / TrustLevel / WebSearchMode / ReasoningSummary /
     Verbosity / Personality / ForcedLoginMethod / ApprovalsReviewer /
     AutoCompactTokenLimitScope / ProfileV2Name:
     codex-rs/protocol/src/config_types.rs
   - AskForApproval / GranularApprovalConfig:
     codex-rs/protocol/src/protocol.rs
   - ReasoningEffort: codex-rs/protocol/src/openai_models.rs
   - AuthCredentialsStoreMode / OAuthCredentialsStoreMode /
     UriBasedFileOpener / History / HistoryPersistence /
     SandboxWorkspaceWrite: codex-rs/config/src/types.rs
   - ShellEnvironmentPolicyToml: codex-rs/config/src/shell_environment_policy.rs
   - ProjectConfig / trust: codex-rs/config/src/config_toml.rs +
     codex-rs/config/src/project_trust.rs
   - McpServerConfig core fields: codex-rs/config/src/mcp_types.rs
   - ModelProviderInfo core fields:
     codex-rs/model-provider-info/src/lib.rs
   - ConfigProfile field names: codex-rs/config/src/profile_toml.rs

   Serde enum spellings are transcribed verbatim.  Decode errors use
   serde's wording shape ("unknown variant `x`, expected one of ...",
   "invalid type: ..., expected ...") as surfaced upstream through
   codex-rs/config/src/diagnostics.rs. *)

module T = Codex_toml

(* ---------- enums (serde spellings verbatim) ---------- *)

type sandbox_mode = Read_only | Workspace_write | Danger_full_access

let sandbox_mode_to_string = function
  | Read_only -> "read-only"
  | Workspace_write -> "workspace-write"
  | Danger_full_access -> "danger-full-access"

let sandbox_mode_of_string = function
  | "read-only" -> Some Read_only
  | "workspace-write" -> Some Workspace_write
  | "danger-full-access" -> Some Danger_full_access
  | _ -> None

(* upstream default: SandboxMode::ReadOnly *)
let default_sandbox_mode = Read_only

type granular_approval_config = {
  sandbox_approval : bool;
  rules : bool;
  skill_approval : bool;
  request_permissions : bool;
  mcp_elicitations : bool;
}

type ask_for_approval =
  | Unless_trusted (* "untrusted" *)
  | On_request (* "on-request", alias "on-failure"; upstream default *)
  | Granular of granular_approval_config
  | Never

let ask_for_approval_to_string = function
  | Unless_trusted -> "untrusted"
  | On_request -> "on-request"
  | Granular _ -> "granular"
  | Never -> "never"

let default_ask_for_approval = On_request

type approvals_reviewer = User | Auto_review
(* "user" (default) / "auto_review" (alias "guardian_subagent") *)

let approvals_reviewer_of_string = function
  | "user" -> Some User
  | "auto_review" | "guardian_subagent" -> Some Auto_review
  | _ -> None

type trust_level = Trusted | Untrusted

let trust_level_of_string = function
  | "trusted" -> Some Trusted
  | "untrusted" -> Some Untrusted
  | _ -> None

type web_search_mode = Disabled | Cached | Indexed | Live
(* default Cached *)

let web_search_mode_of_string = function
  | "disabled" -> Some Disabled
  | "cached" -> Some Cached
  | "indexed" -> Some Indexed
  | "live" -> Some Live
  | _ -> None

let web_search_mode_to_string = function
  | Disabled -> "disabled"
  | Cached -> "cached"
  | Indexed -> "indexed"
  | Live -> "live"

(* upstream WebSearchMode::restrict_to *)
let web_search_restrict_to a b =
  match (a, b) with
  | Disabled, _ | _, Disabled -> Disabled
  | Cached, _ | _, Cached -> Cached
  | Indexed, _ | _, Indexed -> Indexed
  | Live, Live -> Live

type reasoning_effort =
  | Effort_none
  | Minimal
  | Low
  | Medium (* upstream default *)
  | High
  | X_high
  | Max
  | Ultra
  | Persistent
  | Custom of string

let reasoning_effort_to_string = function
  | Effort_none -> "none"
  | Minimal -> "minimal"
  | Low -> "low"
  | Medium -> "medium"
  | High -> "high"
  | X_high -> "xhigh"
  | Max -> "max"
  | Ultra -> "ultra"
  | Persistent -> "persistent"
  | Custom s -> s

(* upstream accepts any non-empty string; unknown values become Custom *)
let reasoning_effort_of_string = function
  | "none" -> Effort_none
  | "minimal" -> Minimal
  | "low" -> Low
  | "medium" -> Medium
  | "high" -> High
  | "xhigh" -> X_high
  | "max" -> Max
  | "ultra" -> Ultra
  | "persistent" -> Persistent
  | s -> Custom s

type reasoning_summary = Summary_auto | Concise | Detailed | Summary_none

let reasoning_summary_of_string = function
  | "auto" -> Some Summary_auto
  | "concise" -> Some Concise
  | "detailed" -> Some Detailed
  | "none" -> Some Summary_none
  | _ -> None

type verbosity = Verbosity_low | Verbosity_medium | Verbosity_high

let verbosity_of_string = function
  | "low" -> Some Verbosity_low
  | "medium" -> Some Verbosity_medium
  | "high" -> Some Verbosity_high
  | _ -> None

type personality = Personality_none | Friendly | Pragmatic

let personality_of_string = function
  | "none" -> Some Personality_none
  | "friendly" -> Some Friendly
  | "pragmatic" -> Some Pragmatic
  | _ -> None

type forced_login_method = Chatgpt | Api

let forced_login_method_of_string = function
  | "chatgpt" -> Some Chatgpt
  | "api" -> Some Api
  | _ -> None

type auto_compact_token_limit_scope = Total | Body_after_prefix

let auto_compact_scope_of_string = function
  | "total" -> Some Total
  | "body_after_prefix" -> Some Body_after_prefix
  | _ -> None

type auth_credentials_store_mode = File | Keyring | Auto | Ephemeral
(* default File *)

let auth_store_of_string = function
  | "file" -> Some File
  | "keyring" -> Some Keyring
  | "auto" -> Some Auto
  | "ephemeral" -> Some Ephemeral
  | _ -> None

type oauth_credentials_store_mode =
  | Oauth_auto (* default *)
  | Oauth_file
  | Oauth_keyring
  | Oauth_disabled

let oauth_store_of_string = function
  | "auto" -> Some Oauth_auto
  | "file" -> Some Oauth_file
  | "keyring" -> Some Oauth_keyring
  | "disabled" -> Some Oauth_disabled
  | _ -> None

type uri_based_file_opener =
  | Vs_code
  | Vs_code_insiders
  | Windsurf
  | Cursor
  | Opener_none

let file_opener_of_string = function
  | "vscode" -> Some Vs_code
  | "vscode-insiders" -> Some Vs_code_insiders
  | "windsurf" -> Some Windsurf
  | "cursor" -> Some Cursor
  | "none" -> Some Opener_none
  | _ -> None

let file_opener_to_string = function
  | Vs_code -> "vscode"
  | Vs_code_insiders -> "vscode-insiders"
  | Windsurf -> "windsurf"
  | Cursor -> "cursor"
  | Opener_none -> "none"

type history_persistence = Save_all | History_none

type history = { persistence : history_persistence; max_bytes : int64 option }

let default_history = { persistence = Save_all; max_bytes = None }

(* upstream: config_toml.rs DEFAULT_PROJECT_DOC_MAX_BYTES = 32 * 1024 *)
let default_project_doc_max_bytes = 32 * 1024

type sandbox_workspace_write = {
  writable_roots : string list;
  network_access : bool;
  exclude_tmpdir_env_var : bool;
  exclude_slash_tmp : bool;
}

let default_sandbox_workspace_write =
  {
    writable_roots = [];
    network_access = false;
    exclude_tmpdir_env_var = false;
    exclude_slash_tmp = false;
  }

type shell_environment_policy_inherit = Inherit_core | Inherit_all | Inherit_none
(* "core" / "all" (default) / "none" *)

type shell_environment_policy = {
  inherit_ : shell_environment_policy_inherit option;
  ignore_default_excludes : bool option;
  exclude : string list option;
  set : (string * string) list option;
  include_only : string list option;
  filters : (string * string) list option;
  experimental_use_profile : bool option;
}

let empty_shell_environment_policy =
  {
    inherit_ = None;
    ignore_default_excludes = None;
    exclude = None;
    set = None;
    include_only = None;
    filters = None;
    experimental_use_profile = None;
  }

type project_config = { trust_level : trust_level option }

let project_is_trusted p = p.trust_level = Some Trusted
let project_is_untrusted p = p.trust_level = Some Untrusted

(* upstream mcp_types.rs DEFAULT_MCP_SERVER_ENVIRONMENT_ID *)
let default_mcp_server_environment_id = "local"

type app_tool_approval = Approval_auto | Approval_prompt | Approval_writes | Approval_approve
(* "auto" (default) / "prompt" / "writes" / "approve" *)

let app_tool_approval_of_string = function
  | "auto" -> Some Approval_auto
  | "prompt" -> Some Approval_prompt
  | "writes" -> Some Approval_writes
  | "approve" -> Some Approval_approve
  | _ -> None

(* upstream AppToolApproval::restrict_to *)
let app_tool_approval_restrict_to a b =
  match (a, b) with
  | Approval_prompt, _ | _, Approval_prompt -> Approval_prompt
  | Approval_approve, m | m, Approval_approve -> m
  | Approval_auto, Approval_auto -> Approval_auto
  | Approval_writes, Approval_writes -> Approval_writes
  | Approval_auto, Approval_writes | Approval_writes, Approval_auto ->
      Approval_prompt

(* McpServerConfig core (stdio + streamable-HTTP transports flattened,
   as upstream's RawMcpServerConfig input shape).  OAuth/EMA/header-helper
   sub-tables are retained in [raw]. *)
type mcp_server_config = {
  name : string;
  command : string option;
  args : string list;
  env : (string * string) list;
  env_vars : string list;
  cwd : string option;
  url : string option;
  http_headers : (string * string) list;
  env_http_headers : (string * string) list;
  bearer_token_env_var : string option;
  enabled : bool;
  required : bool;
  startup_timeout_sec : float option;
  tool_timeout_sec : float option;
  enabled_tools : string list option;
  disabled_tools : string list option;
  default_tools_approval_mode : app_tool_approval option;
  environment_id : string;
  raw : T.value;
}

(* ModelProviderInfo core fields; auth/aws/gateway/capabilities sub-tables
   retained in [raw].  Reserved built-in ids transcribed from
   config_toml.rs RESERVED_MODEL_PROVIDER_IDS (values from
   codex-rs/model-provider-info). *)
type model_provider_info = {
  id : string;
  name : string;
  base_url : string option;
  env_key : string option;
  env_key_instructions : string option;
  wire_api : string; (* upstream default "responses" *)
  query_params : (string * string) list;
  http_headers : (string * string) list;
  env_http_headers : (string * string) list;
  request_max_retries : int64 option;
  stream_max_retries : int64 option;
  stream_idle_timeout_ms : int64 option;
  raw : T.value;
}

let reserved_model_provider_ids =
  [
    "amazon-bedrock";
    "amazon-bedrock-runtime";
    "gcp";
    "openai";
    "ollama";
    "lmstudio";
  ]

(* ConfigProfile field names (profile_toml.rs), for strict validation of
   legacy [profiles.<name>] tables. *)
let config_profile_field_names =
  [
    "model";
    "service_tier";
    "model_provider";
    "approval_policy";
    "approvals_reviewer";
    "sandbox_mode";
    "model_reasoning_effort";
    "plan_mode_reasoning_effort";
    "model_reasoning_summary";
    "model_verbosity";
    "model_catalog_json";
    "personality";
    "chatgpt_base_url";
    "model_instructions_file";
    "js_repl_node_path";
    "js_repl_node_module_dirs";
    "experimental_compact_prompt_file";
    "include_permissions_instructions";
    "include_apps_instructions";
    "include_collaboration_mode_instructions";
    "include_environment_context";
    "include_environment_context_time";
    "experimental_use_unified_exec_tool";
    "tools";
    "web_search";
    "analytics";
    "tui";
    "windows";
    "features";
    "oss_provider";
  ]

(* ProfileV2Name validation (protocol config_types.rs): plain
   [A-Za-z0-9_-]+; error wording verbatim. *)
let validate_profile_v2_name value =
  let ok =
    value <> ""
    && String.for_all
         (fun c ->
           (c >= 'a' && c <= 'z')
           || (c >= 'A' && c <= 'Z')
           || (c >= '0' && c <= '9')
           || c = '_' || c = '-')
         value
  in
  if ok then Ok value
  else
    Error
      (Printf.sprintf
         "invalid --profile value `%s`; pass a plain name such as `work`"
         value)

(* ---------- decoding a merged TOML table into the typed core ---------- *)

type decode_error = { path : string list; message : string }

let err path message = Error { path; message }

let unknown_variant path value expected =
  err path
    (Printf.sprintf "unknown variant `%s`, expected %s" value
       (match expected with
        | [ one ] -> Printf.sprintf "`%s`" one
        | [ first; second ] ->
            Printf.sprintf "`%s` or `%s`" first second
        | many ->
            "one of "
            ^ String.concat ", " (List.map (Printf.sprintf "`%s`") many)))

(* serde::de::Unexpected Display, as toml's deserializer reports it:
   integer `123`, string "yes", boolean `true`, floating point
   `1.5`, sequence, map. *)
let unexpected = function
  | T.String s -> Printf.sprintf "string %S" s
  | T.Integer i -> Printf.sprintf "integer `%Ld`" i
  | T.Float f ->
      let text =
        if Float.is_nan f then "NaN"
        else if f = Float.infinity then "inf"
        else if f = Float.neg_infinity then "-inf"
        else
          let raw = Printf.sprintf "%.15g" f in
          raw
      in
      Printf.sprintf "floating point `%s`" text
  | T.Boolean b -> Printf.sprintf "boolean `%b`" b
  | T.Datetime (s, _) -> Printf.sprintf "string %S" s
  | T.Array _ -> "sequence"
  | T.Table _ -> "map"

let invalid_type path value expected =
  err path
    (Printf.sprintf "invalid type: %s, expected %s" (unexpected value)
       expected)

(* Path-prefixed field readers: serde_path_to_error reports the full
   dotted path (mcp_servers.x.command), so nested decoders pass
   their prefix through instead of reporting the bare key. *)
let invalid_unit_variant path =
  err path "invalid type: unit variant, expected string only"

let opt_string_at prefix root key =
  match T.get key root with
  | None -> Ok None
  | Some (T.String s) -> Ok (Some s)
  (* toml Datetime deserializes into a String field upstream *)
  | Some (T.Datetime (s, _)) -> Ok (Some s)
  | Some v -> invalid_type (prefix @ [ key ]) v "a string"

let opt_string root key = opt_string_at [] root key

let opt_bool_at prefix root key =
  match T.get key root with
  | None -> Ok None
  | Some (T.Boolean b) -> Ok (Some b)
  | Some v -> invalid_type (prefix @ [ key ]) v "a boolean"

let opt_bool root key = opt_bool_at [] root key

let opt_int_at ?(expected = "i64") prefix root key =
  match T.get key root with
  | None -> Ok None
  | Some (T.Integer i) ->
      let unsigned =
        List.mem expected [ "u8"; "u16"; "u32"; "u64"; "usize" ]
      in
      let too_big =
        expected = "u16" && i > 65535L
        || expected = "u8" && i > 255L
        || expected = "u32" && i > 4294967295L
      in
      if (unsigned && i < 0L) || too_big then
        err (prefix @ [ key ])
          (Printf.sprintf "invalid value: integer `%Ld`, expected %s" i
             expected)
      else Ok (Some i)
  | Some v -> invalid_type (prefix @ [ key ]) v expected

let opt_int root key = opt_int_at [] root key

let opt_string_list_at prefix root key =
  match T.get key root with
  | None -> Ok None
  | Some (T.Array xs) ->
      let rec go acc = function
        | [] -> Ok (Some (List.rev acc))
        | T.String s :: rest -> go (s :: acc) rest
        | T.Datetime (s, _) :: rest -> go (s :: acc) rest
        | v :: _ -> invalid_type (prefix @ [ key ]) v "a string"
      in
      go [] xs
  | Some v -> invalid_type (prefix @ [ key ]) v "a sequence"

let opt_string_list root key = opt_string_list_at [] root key

let opt_enum root key of_string expected =
  match T.get key root with
  | None -> Ok None
  | Some (T.String s) -> (
      match of_string s with
      | Some v -> Ok (Some v)
      | None -> unknown_variant [ key ] s expected)
  | Some _ ->
      err [ key ] "invalid type: unit variant, expected string only"

let ( let* ) = Result.bind

type config_toml = {
  model : string option;
  review_model : string option;
  model_provider : string option;
  model_context_window : int64 option;
  model_auto_compact_token_limit : int64 option;
  approval_policy : ask_for_approval option;
  approvals_reviewer : approvals_reviewer option;
  sandbox_mode : sandbox_mode option;
  sandbox_workspace_write : sandbox_workspace_write option;
  allow_login_shell : bool option;
  notify : string list option;
  instructions : string option;
  developer_instructions : string option;
  include_permissions_instructions : bool option;
  include_apps_instructions : bool option;
  include_collaboration_mode_instructions : bool option;
  include_environment_context : bool option;
  include_environment_context_time : bool option;
  forced_login_method : forced_login_method option;
  cli_auth_credentials_store : auth_credentials_store_mode option;
  mcp_servers : mcp_server_config list;
  mcp_oauth_credentials_store : oauth_credentials_store_mode option;
  mcp_oauth_callback_port : int64 option;
  mcp_oauth_callback_url : string option;
  model_providers : model_provider_info list;
  project_doc_max_bytes : int64 option;
  project_doc_fallback_filenames : string list option;
  tool_output_token_limit : int64 option;
  background_terminal_max_timeout : int64 option;
  profile : string option;
  history : history option;
  sqlite_home : string option;
  log_dir : string option;
  file_opener : uri_based_file_opener option;
  hide_agent_reasoning : bool option;
  show_raw_agent_reasoning : bool option;
  model_reasoning_effort : reasoning_effort option;
  plan_mode_reasoning_effort : reasoning_effort option;
  model_reasoning_summary : reasoning_summary option;
  model_verbosity : verbosity option;
  personality : personality option;
  service_tier : string option;
  chatgpt_base_url : string option;
  openai_base_url : string option;
  projects : (string * project_config) list;
  web_search : web_search_mode option;
  features : (string * T.value) list;
  shell_environment_policy : shell_environment_policy;
  project_root_markers : string list option;
  check_for_update_on_startup : bool option;
  oss_provider : string option;
  (* full merged table: every other ConfigToml field (tui, tools, agents,
     hooks, plugins, otel, windows, notice, ...) is carried here until its
     own transcription lands; see Codex_config_toml_field_tables for the field table *)
  raw : T.value;
}

let decode_approval_policy root =
  match T.get "approval_policy" root with
  | None -> Ok None
  | Some (T.String "untrusted") -> Ok (Some Unless_trusted)
  | Some (T.String ("on-request" | "on-failure")) -> Ok (Some On_request)
  | Some (T.String "never") -> Ok (Some Never)
  | Some (T.String s) ->
      unknown_variant [ "approval_policy" ] s
        [ "untrusted"; "on-request"; "granular"; "never" ]
  | Some (T.Table entries) ->
      (* granular table form: { granular = { sandbox_approval = ..., ... } }
         is how serde represents the externally-tagged variant in TOML *)
      (match List.assoc_opt "granular" entries with
       | Some (T.Table g) ->
           let get_bool k default =
             match List.assoc_opt k g with
             | Some (T.Boolean b) -> Ok b
             | None -> Ok default
             | Some v ->
                 invalid_type [ "approval_policy"; "granular"; k ] v "a boolean"
           in
           let* sandbox_approval = get_bool "sandbox_approval" false in
           let* rules = get_bool "rules" false in
           let* skill_approval = get_bool "skill_approval" false in
           let* request_permissions = get_bool "request_permissions" false in
           let* mcp_elicitations = get_bool "mcp_elicitations" false in
           Ok
             (Some
                (Granular
                   {
                     sandbox_approval;
                     rules;
                     skill_approval;
                     request_permissions;
                     mcp_elicitations;
                   }))
       | _ ->
           err [ "approval_policy" ]
             "unknown variant, expected `untrusted`, `on-request`, \
              `granular` or `never`")
  | Some _ -> invalid_unit_variant [ "approval_policy" ]

let string_map_of_value path = function
  | T.Table entries ->
      let rec go acc = function
        | [] -> Ok (List.rev acc)
        | (k, T.String s) :: rest -> go ((k, s) :: acc) rest
        | (k, v) :: _ -> invalid_type (path @ [ k ]) v "a string"
      in
      go [] entries
  | v -> invalid_type path v "a map"

let decode_mcp_server name raw =
  let path = [ "mcp_servers"; name ] in
  match raw with
  | T.Table _ ->
      let* command = opt_string_at path raw "command" in
      let* args = opt_string_list_at path raw "args" in
      let* url = opt_string_at path raw "url" in
      let* cwd = opt_string_at path raw "cwd" in
      let* bearer = opt_string_at path raw "bearer_token_env_var" in
      let* enabled = opt_bool_at path raw "enabled" in
      let* required = opt_bool_at path raw "required" in
      let* enabled_tools = opt_string_list_at path raw "enabled_tools" in
      let* disabled_tools = opt_string_list_at path raw "disabled_tools" in
      let* env_vars_raw =
        match T.get "env_vars" raw with
        | None -> Ok []
        | Some (T.Array xs) ->
            (* entries are strings or { name = ..., source = ... } *)
            let rec go acc = function
              | [] -> Ok (List.rev acc)
              | T.String s :: rest -> go (s :: acc) rest
              | T.Table e :: rest -> (
                  match List.assoc_opt "name" e with
                  | Some (T.String s) -> go (s :: acc) rest
                  | _ -> err (path @ [ "env_vars" ]) "missing field `name`")
              | v :: _ -> invalid_type (path @ [ "env_vars" ]) v "a string"
            in
            go [] xs
        | Some v -> invalid_type (path @ [ "env_vars" ]) v "a sequence"
      in
      let* env =
        match T.get "env" raw with
        | None -> Ok []
        | Some v -> string_map_of_value (path @ [ "env" ]) v
      in
      let* http_headers =
        match T.get "http_headers" raw with
        | None -> Ok []
        | Some v -> string_map_of_value (path @ [ "http_headers" ]) v
      in
      let* env_http_headers =
        match T.get "env_http_headers" raw with
        | None -> Ok []
        | Some v -> string_map_of_value (path @ [ "env_http_headers" ]) v
      in
      let timeout key =
        match T.get key raw with
        | None -> Ok None
        | Some (T.Integer i) -> Ok (Some (Int64.to_float i))
        | Some (T.Float f) -> Ok (Some f)
        | Some v -> invalid_type (path @ [ key ]) v "f64"
      in
      let* startup_timeout_sec = timeout "startup_timeout_sec" in
      let* tool_timeout_sec = timeout "tool_timeout_sec" in
      let* approval_mode =
        match T.get "default_tools_approval_mode" raw with
        | None -> Ok None
        | Some (T.String s) -> (
            match app_tool_approval_of_string s with
            | Some a -> Ok (Some a)
            | None ->
                unknown_variant
                  (path @ [ "default_tools_approval_mode" ])
                  s [ "auto"; "prompt"; "writes"; "approve" ])
        | Some _ ->
            invalid_unit_variant (path @ [ "default_tools_approval_mode" ])
      in
      let* environment_id = opt_string_at path raw "environment_id" in
      Ok
        {
          name;
          command;
          args = Option.value args ~default:[];
          env;
          env_vars = env_vars_raw;
          cwd;
          url;
          http_headers;
          env_http_headers;
          bearer_token_env_var = bearer;
          enabled = Option.value enabled ~default:true;
          required = Option.value required ~default:false;
          startup_timeout_sec;
          tool_timeout_sec;
          enabled_tools;
          disabled_tools;
          default_tools_approval_mode = approval_mode;
          environment_id =
            Option.value environment_id
              ~default:default_mcp_server_environment_id;
          raw;
        }
  | v -> invalid_type path v "struct McpServerConfig"

let decode_model_provider id raw =
  let path = [ "model_providers"; id ] in
  match raw with
  | T.Table _ ->
      let* name = opt_string_at path raw "name" in
      let* base_url = opt_string_at path raw "base_url" in
      let* env_key = opt_string_at path raw "env_key" in
      let* env_key_instructions = opt_string_at path raw "env_key_instructions" in
      let* wire_api = opt_string_at path raw "wire_api" in
      let* () =
        (* WireApi Deserialize (model-provider-info/src/lib.rs):
           only "responses"; "chat" gets the removal guidance. *)
        match wire_api with
        | None | Some "responses" -> Ok ()
        | Some "chat" ->
            err (path @ [ "wire_api" ])
              "`wire_api = \"chat\"` is no longer supported.\nHow to fix: \
               set `wire_api = \"responses\"` in your provider config.\n\
               More info: https://github.com/openai/codex/discussions/7782"
        | Some other ->
            unknown_variant (path @ [ "wire_api" ]) other [ "responses" ]
      in
      let* request_max_retries = opt_int_at ~expected:"u64" path raw "request_max_retries" in
      let* stream_max_retries = opt_int_at ~expected:"u64" path raw "stream_max_retries" in
      let* stream_idle_timeout_ms = opt_int_at ~expected:"u64" path raw "stream_idle_timeout_ms" in
      let map_field key =
        match T.get key raw with
        | None -> Ok []
        | Some v -> string_map_of_value (path @ [ key ]) v
      in
      let* query_params = map_field "query_params" in
      let* http_headers = map_field "http_headers" in
      let* env_http_headers = map_field "env_http_headers" in
      Ok
        {
          id;
          name = Option.value name ~default:"";
          base_url;
          env_key;
          env_key_instructions;
          wire_api = Option.value wire_api ~default:"responses";
          query_params;
          http_headers;
          env_http_headers;
          request_max_retries;
          stream_max_retries;
          stream_idle_timeout_ms;
          raw;
        }
  | v -> invalid_type path v "struct ModelProviderInfo"

let decode_map root key decode_one =
  match T.get key root with
  | None -> Ok []
  | Some (T.Table entries) ->
      let rec go acc = function
        | [] -> Ok (List.rev acc)
        | (name, v) :: rest ->
            let* decoded = decode_one name v in
            go (decoded :: acc) rest
      in
      go [] entries
  | Some v -> invalid_type [ key ] v "a map"

let decode root =
  match root with
  | T.Table entries ->
      let* model = opt_string root "model" in
      let* review_model = opt_string root "review_model" in
      let* model_provider = opt_string root "model_provider" in
      let* model_context_window = opt_int root "model_context_window" in
      let* model_auto_compact_token_limit =
        opt_int root "model_auto_compact_token_limit"
      in
      let* approval_policy = decode_approval_policy root in
      let* approvals_reviewer =
        opt_enum root "approvals_reviewer" approvals_reviewer_of_string
          [ "user"; "auto_review" ]
      in
      let* sandbox_mode =
        opt_enum root "sandbox_mode" sandbox_mode_of_string
          [ "read-only"; "workspace-write"; "danger-full-access" ]
      in
      let* sandbox_workspace_write =
        match T.get "sandbox_workspace_write" root with
        | None -> Ok None
        | Some (T.Table _ as t) ->
            let* writable_roots = opt_string_list_at [ "sandbox_workspace_write" ] t "writable_roots" in
            let* network_access = opt_bool_at [ "sandbox_workspace_write" ] t "network_access" in
            let* exclude_tmpdir_env_var =
              opt_bool_at [ "sandbox_workspace_write" ] t "exclude_tmpdir_env_var"
            in
            let* exclude_slash_tmp = opt_bool_at [ "sandbox_workspace_write" ] t "exclude_slash_tmp" in
            Ok
              (Some
                 {
                   writable_roots = Option.value writable_roots ~default:[];
                   network_access =
                     Option.value network_access ~default:false;
                   exclude_tmpdir_env_var =
                     Option.value exclude_tmpdir_env_var ~default:false;
                   exclude_slash_tmp =
                     Option.value exclude_slash_tmp ~default:false;
                 })
        | Some v ->
            invalid_type [ "sandbox_workspace_write" ] v
              "struct SandboxWorkspaceWrite"
      in
      let* allow_login_shell = opt_bool root "allow_login_shell" in
      let* notify = opt_string_list root "notify" in
      let* instructions = opt_string root "instructions" in
      let* developer_instructions =
        opt_string root "developer_instructions"
      in
      let* include_permissions_instructions =
        opt_bool root "include_permissions_instructions"
      in
      let* include_apps_instructions =
        opt_bool root "include_apps_instructions"
      in
      let* include_collaboration_mode_instructions =
        opt_bool root "include_collaboration_mode_instructions"
      in
      let* include_environment_context =
        opt_bool root "include_environment_context"
      in
      let* include_environment_context_time =
        opt_bool root "include_environment_context_time"
      in
      let* forced_login_method =
        opt_enum root "forced_login_method" forced_login_method_of_string
          [ "chatgpt"; "api" ]
      in
      let* cli_auth_credentials_store =
        opt_enum root "cli_auth_credentials_store" auth_store_of_string
          [ "file"; "keyring"; "auto"; "ephemeral" ]
      in
      let* mcp_servers = decode_map root "mcp_servers" decode_mcp_server in
      let* mcp_oauth_credentials_store =
        opt_enum root "mcp_oauth_credentials_store" oauth_store_of_string
          [ "auto"; "file"; "keyring"; "disabled" ]
      in
      let* mcp_oauth_callback_port = opt_int_at ~expected:"u16" [] root "mcp_oauth_callback_port" in
      let* mcp_oauth_callback_url =
        opt_string root "mcp_oauth_callback_url"
      in
      let* model_providers =
        decode_map root "model_providers" decode_model_provider
      in
      let* project_doc_max_bytes = opt_int root "project_doc_max_bytes" in
      let* project_doc_fallback_filenames =
        opt_string_list root "project_doc_fallback_filenames"
      in
      let* tool_output_token_limit = opt_int root "tool_output_token_limit" in
      let* background_terminal_max_timeout =
        opt_int root "background_terminal_max_timeout"
      in
      let* profile = opt_string root "profile" in
      let* history =
        match T.get "history" root with
        | None -> Ok None
        | Some (T.Table _ as t) ->
            let* persistence =
              match T.get "persistence" t with
              | None -> Ok Save_all
              | Some (T.String "save-all") -> Ok Save_all
              | Some (T.String "none") -> Ok History_none
              | Some (T.String s) ->
                  unknown_variant [ "history"; "persistence" ] s
                    [ "save-all"; "none" ]
              | Some _ -> invalid_unit_variant [ "history"; "persistence" ]
            in
            let* max_bytes = opt_int_at ~expected:"usize" [ "history" ] t "max_bytes" in
            Ok (Some { persistence; max_bytes })
        | Some v -> invalid_type [ "history" ] v "struct History"
      in
      let* sqlite_home = opt_string root "sqlite_home" in
      let* log_dir = opt_string root "log_dir" in
      let* file_opener =
        opt_enum root "file_opener" file_opener_of_string
          [ "vscode"; "vscode-insiders"; "windsurf"; "cursor"; "none" ]
      in
      let* hide_agent_reasoning = opt_bool root "hide_agent_reasoning" in
      let* show_raw_agent_reasoning =
        opt_bool root "show_raw_agent_reasoning"
      in
      let effort key =
        match T.get key root with
        | None -> Ok None
        | Some (T.String "") ->
            err [ key ] "reasoning effort must not be empty"
        | Some (T.String s) -> Ok (Some (reasoning_effort_of_string s))
        | Some v -> invalid_type [ key ] v "a string"
      in
      let* model_reasoning_effort = effort "model_reasoning_effort" in
      let* plan_mode_reasoning_effort = effort "plan_mode_reasoning_effort" in
      let* model_reasoning_summary =
        opt_enum root "model_reasoning_summary" reasoning_summary_of_string
          [ "auto"; "concise"; "detailed"; "none" ]
      in
      let* model_verbosity =
        opt_enum root "model_verbosity" verbosity_of_string
          [ "low"; "medium"; "high" ]
      in
      let* personality =
        opt_enum root "personality" personality_of_string
          [ "none"; "friendly"; "pragmatic" ]
      in
      let* service_tier = opt_string root "service_tier" in
      let* chatgpt_base_url = opt_string root "chatgpt_base_url" in
      let* openai_base_url = opt_string root "openai_base_url" in
      let* projects =
        match T.get "projects" root with
        | None -> Ok []
        | Some (T.Table ps) ->
            let rec go acc = function
              | [] -> Ok (List.rev acc)
              | (path, T.Table pc) :: rest -> (
                  match List.assoc_opt "trust_level" pc with
                  | None -> go ((path, { trust_level = None }) :: acc) rest
                  | Some (T.String s) -> (
                      match trust_level_of_string s with
                      | Some t ->
                          go ((path, { trust_level = Some t }) :: acc) rest
                      | None ->
                          unknown_variant
                            [ "projects"; path; "trust_level" ]
                            s [ "trusted"; "untrusted" ])
                  | Some _ ->
                      err [ "projects"; path; "trust_level" ]
                        "wanted string or table")
              | (path, v) :: _ ->
                  invalid_type [ "projects"; path ] v "struct ProjectConfig"
            in
            go [] ps
        | Some v -> invalid_type [ "projects" ] v "a map"
      in
      let* web_search =
        opt_enum root "web_search" web_search_mode_of_string
          [ "disabled"; "cached"; "indexed"; "live" ]
      in
      let* features =
        (* FeaturesToml (features/src/lib.rs): structured keys take
           a bool or a config table (untagged FeatureToml); every
           other key, known or unknown, flattens into
           BTreeMap<String, bool>, so a non-bool value fails with
           the path stopping at `features`.  tool_registry is a
           plain struct table. *)
        let structured =
          [
            "code_mode";
            "code_mode_host";
            "non_prefixed_mcp_tool_names";
            "guardianv2";
            "guardianv3";
            "multi_agent_v2";
            "token_budget";
            "async_compaction";
            "context_management";
            "rollout_budget";
            "current_time_reminder";
            "send_message_to_user_async";
            "sleep_tool";
            "runtime_agent_instances";
            "apps_mcp_path_override";
            "network_proxy";
          ]
        in
        match T.get "features" root with
        | None -> Ok []
        | Some (T.Table fs) ->
            let rec go = function
              | [] -> Ok fs
              | (k, v) :: rest ->
                  let* () =
                    if k = "tool_registry" then
                      match v with
                      | T.Table _ -> Ok ()
                      | _ ->
                          invalid_type
                            [ "features"; "tool_registry" ]
                            v "struct ToolRegistryConfigToml"
                    else if List.mem k structured then
                      match v with
                      | T.Boolean _ -> Ok ()
                      | T.Table entries ->
                          let toggle =
                            if k = "send_message_to_user_async" then
                              "root_agent"
                            else "enabled"
                          in
                          (match List.assoc_opt toggle entries with
                           | None | Some (T.Boolean _) -> Ok ()
                           | Some _ ->
                               err [ "features"; k ]
                                 "data did not match any variant of \
                                  untagged enum FeatureToml")
                      | _ ->
                          err [ "features"; k ]
                            "data did not match any variant of untagged \
                             enum FeatureToml"
                    else
                      match v with
                      | T.Boolean _ -> Ok ()
                      | _ -> invalid_type [ "features" ] v "a boolean"
                  in
                  go rest
            in
            go fs
        | Some v -> invalid_type [ "features" ] v "struct FeaturesToml"
      in
      let* shell_environment_policy =
        match T.get "shell_environment_policy" root with
        | None -> Ok empty_shell_environment_policy
        | Some (T.Table _ as t) ->
            let* inherit_ =
              match T.get "inherit" t with
              | None -> Ok None
              | Some (T.String "core") -> Ok (Some Inherit_core)
              | Some (T.String "all") -> Ok (Some Inherit_all)
              | Some (T.String "none") -> Ok (Some Inherit_none)
              | Some (T.String s) ->
                  unknown_variant [ "shell_environment_policy"; "inherit" ] s
                    [ "core"; "all"; "none" ]
              | Some _ ->
                  invalid_unit_variant [ "shell_environment_policy"; "inherit" ]
            in
            let* ignore_default_excludes =
              opt_bool_at [ "shell_environment_policy" ] t "ignore_default_excludes"
            in
            let* exclude = opt_string_list_at [ "shell_environment_policy" ] t "exclude" in
            let* include_only = opt_string_list_at [ "shell_environment_policy" ] t "include_only" in
            let* set =
              match T.get "set" t with
              | None -> Ok None
              | Some v ->
                  let* m =
                    string_map_of_value [ "shell_environment_policy"; "set" ] v
                  in
                  Ok (Some m)
            in
            let* filters =
              match T.get "filters" t with
              | None -> Ok None
              | Some v ->
                  let* m =
                    string_map_of_value
                      [ "shell_environment_policy"; "filters" ]
                      v
                  in
                  Ok (Some m)
            in
            let* experimental_use_profile =
              opt_bool_at [ "shell_environment_policy" ] t "experimental_use_profile"
            in
            (* ShellEnvironmentPolicyToml Deserialize validation
               (shell_environment_policy.rs), wording verbatim:
               filters may not mix with the legacy arrays, filter
               values are include/exclude, and filter patterns may
               not repeat ignoring case (BTreeMap key order). *)
            let* () =
              match filters with
              | None -> Ok ()
              | Some filters ->
                  if exclude <> None || include_only <> None then
                    err [ "shell_environment_policy" ]
                      "cannot mix `filters` with legacy `exclude` or \
                       `include_only`"
                  else
                    let sorted =
                      List.sort
                        (fun (a, _) (b, _) -> String.compare a b)
                        filters
                    in
                    let rec go seen = function
                      | [] -> Ok ()
                      | (pattern, value) :: rest ->
                          if value <> "include" && value <> "exclude" then
                            unknown_variant
                              [
                                "shell_environment_policy"; "filters"; pattern;
                              ]
                              value [ "include"; "exclude" ]
                          else
                            let folded = String.lowercase_ascii pattern in
                            if List.mem folded seen then
                              err [ "shell_environment_policy"; "filters" ]
                                (Printf.sprintf
                                   "duplicate shell environment filter `%s` \
                                    ignoring case"
                                   pattern)
                            else go (folded :: seen) rest
                    in
                    go [] sorted
            in
            Ok
              {
                inherit_;
                ignore_default_excludes;
                exclude;
                set;
                include_only;
                filters;
                experimental_use_profile;
              }
        | Some v ->
            invalid_type [ "shell_environment_policy" ] v
              "struct ShellEnvironmentPolicyToml"
      in
      let* project_root_markers =
        opt_string_list root "project_root_markers"
      in
      let* check_for_update_on_startup =
        opt_bool root "check_for_update_on_startup"
      in
      let* oss_provider = opt_string root "oss_provider" in
      let _ = entries in
      Ok
        {
          model;
          review_model;
          model_provider;
          model_context_window;
          model_auto_compact_token_limit;
          approval_policy;
          approvals_reviewer;
          sandbox_mode;
          sandbox_workspace_write;
          allow_login_shell;
          notify;
          instructions;
          developer_instructions;
          include_permissions_instructions;
          include_apps_instructions;
          include_collaboration_mode_instructions;
          include_environment_context;
          include_environment_context_time;
          forced_login_method;
          cli_auth_credentials_store;
          mcp_servers;
          mcp_oauth_credentials_store;
          mcp_oauth_callback_port;
          mcp_oauth_callback_url;
          model_providers;
          project_doc_max_bytes;
          project_doc_fallback_filenames;
          tool_output_token_limit;
          background_terminal_max_timeout;
          profile;
          history;
          sqlite_home;
          log_dir;
          file_opener;
          hide_agent_reasoning;
          show_raw_agent_reasoning;
          model_reasoning_effort;
          plan_mode_reasoning_effort;
          model_reasoning_summary;
          model_verbosity;
          personality;
          service_tier;
          chatgpt_base_url;
          openai_base_url;
          projects;
          web_search;
          features;
          shell_environment_policy;
          project_root_markers;
          check_for_update_on_startup;
          oss_provider;
          raw = root;
        }
  | v -> invalid_type [] v "struct ConfigToml"

(* upstream config_toml.rs effective_sandbox_mode(mode, platform,
   windows_sandbox_level): on Windows with the windows sandbox disabled,
   workspace-write falls back to read-only; otherwise the mode is kept.
   (Named permission profiles are resolved separately upstream and must
   not be downgraded through this helper.) *)
type platform = Windows | Posix

let effective_sandbox_mode ~platform ~windows_sandbox_disabled mode =
  if platform = Windows && windows_sandbox_disabled && mode = Workspace_write
  then Read_only
  else mode

(* upstream ConfigToml::derive_permission_profile mode resolution (the
   permission-profile translation itself lives in permission_config.rs
   and is not transcribed here): explicit sandbox_mode, else
   workspace-write when the active project has any trust decision, else
   the SandboxMode default (read-only). *)
let resolved_sandbox_mode cfg ~active_project =
  match cfg.sandbox_mode with
  | Some m -> m
  | None -> (
      match active_project with
      | Some p when project_is_trusted p || project_is_untrusted p ->
          Workspace_write
      | _ -> default_sandbox_mode)

(* Project trust lookup (project_trust.rs ProjectTrustLookup +
   get_active_project_for_lookup): cwd keys before repo-root keys,
   canonical spelling before original within each (a missing or
   equal canonical spelling adds no key).  Windows keys are matched
   without ASCII case distinctions: the exact key wins first, then
   the deterministically smallest candidate differing only in case.
   POSIX keys are case-sensitive.  Canonicalization itself is the
   caller's job (upstream: normalize_for_path_comparison).  A cwd
   entry without a trust level still wins over repo-root entries. *)
type trust_path_convention = Trust_posix | Trust_windows

let get_active_project_for_convention convention cfg ~cwd ~cwd_canonical
    ~repo_root ~repo_root_canonical =
  let normalize key =
    match convention with
    | Trust_windows -> String.lowercase_ascii key
    | Trust_posix -> key
  in
  let keys =
    let add original canonical acc =
      let original = normalize original in
      let canonical =
        match canonical with
        | Some c -> normalize c
        | None -> original
      in
      let acc = if canonical <> original then canonical :: acc else acc in
      original :: acc
    in
    let acc = add cwd cwd_canonical [] in
    let acc =
      match repo_root with
      | Some r -> add r repo_root_canonical acc
      | None -> acc
    in
    List.rev acc
  in
  let rec go = function
    | [] -> None
    | k :: rest -> (
        match List.assoc_opt k cfg.projects with
        | Some p -> Some p
        | None -> (
            let candidates =
              List.filter
                (fun (candidate, _) -> normalize candidate = k)
                cfg.projects
            in
            match
              List.sort (fun (a, _) (b, _) -> String.compare a b) candidates
            with
            | (_, p) :: _ -> Some p
            | [] -> go rest))
  in
  go keys

let get_active_project cfg ~cwd ~cwd_canonical ~repo_root ~repo_root_canonical =
  get_active_project_for_convention Trust_posix cfg ~cwd ~cwd_canonical
    ~repo_root ~repo_root_canonical
