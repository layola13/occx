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

(* ToolsToml.web_search (config_toml.rs
   deserialize_optional_web_search_tool_config over the untagged
   WebSearchToolConfigInput, round 80): a bare boolean is the
   legacy toggle and deserializes to None either way; a table is
   a WebSearchToolConfig; anything else -- including a table
   whose known fields are ill-typed or duplicated -- is the
   untagged-enum wording, the inner error swallowed.  The
   extractor previously mis-worded the non-table arm and
   returned an ill-typed table unvalidated, and
   tools_toml_of_raw silently defaulted ill-typed enabled /
   storage values, dropped non-table sub-tables, an ill-typed
   history and datetime storage / recent spellings, and kept
   the first sighting of duplicated fields.  Both now decode
   strictly in document order (unknown keys ignored, a
   duplicate known field errors before its second value). *)
let tools_invalid_type value expected =
  Error
    (Printf.sprintf "invalid type: %s, expected %s" (T.unexpected value)
       expected)

let tools_unknown_variant value variants =
  Error
    (Printf.sprintf "unknown variant `%s`, expected %s" value
       (match variants with
       | [ one ] -> Printf.sprintf "`%s`" one
       | [ first; second ] ->
           Printf.sprintf "`%s` or `%s`" first second
       | many ->
           "one of "
           ^ String.concat ", " (List.map (Printf.sprintf "`%s`") many)))

let tools_string_of_value = function
  | T.String s -> Some s
  | T.Datetime (s, _) -> Some s
  | _ -> None

let tools_decode_bool = function
  | T.Boolean b -> Ok b
  | v -> tools_invalid_type v "a boolean"

let tools_decode_string value =
  match tools_string_of_value value with
  | Some s -> Ok s
  | None -> tools_invalid_type value "a string"

let tools_decode_enum name variants value =
  match tools_string_of_value value with
  | Some s ->
      if List.mem s variants then Ok s
      else tools_unknown_variant s variants
  | None -> tools_invalid_type value ("enum " ^ name)

(* Plain struct walk over [entries]: known fields decode in
   document order through [handlers], unknown keys are ignored
   without decoding, a duplicate known field errors before its
   second value decodes. *)
let tools_decode_struct struct_name initial handlers value =
  match value with
  | T.Table entries ->
      let rec go seen acc = function
        | [] -> Ok acc
        | (k, v) :: rest -> (
            match List.assoc_opt k handlers with
            | None -> go seen acc rest
            | Some handler ->
                if List.mem k seen then
                  Error (Printf.sprintf "duplicate field `%s`" k)
                else (
                  match handler acc v with
                  | Ok acc -> go (k :: seen) acc rest
                  | Error _ as e -> e))
      in
      go [] initial entries
  | v -> tools_invalid_type v ("struct " ^ struct_name)

let tools_opt_field decode apply acc value =
  match decode value with
  | Ok decoded -> Ok (apply acc (Some decoded))
  | Error _ as e -> e

let tools_decode_web_search_location value =
  tools_decode_struct "WebSearchLocation" ()
    [
      ("country", tools_opt_field tools_decode_string (fun () _ -> ()));
      ("region", tools_opt_field tools_decode_string (fun () _ -> ()));
      ("city", tools_opt_field tools_decode_string (fun () _ -> ()));
      ("timezone", tools_opt_field tools_decode_string (fun () _ -> ()));
    ]
    value

let tools_decode_string_list = function
  | T.Array items ->
      let rec go = function
        | [] -> Ok ()
        | item :: rest -> (
            match tools_decode_string item with
            | Ok _ -> go rest
            | Error _ as e -> e)
      in
      go items
  | v -> tools_invalid_type v "a sequence"

(* The validated raw web_search table, or None for the legacy
   boolean; every other shape is the untagged wording. *)
let tools_decode_web_search_input value =
  match value with
  | T.Boolean _ -> Ok None
  | T.Table _ -> (
      match
        tools_decode_struct "WebSearchToolConfig" ()
          [
            ( "context_size",
              tools_opt_field
                (tools_decode_enum "WebSearchContextSize"
                   [ "low"; "medium"; "high" ])
                (fun () _ -> ()) );
            ( "allowed_domains",
              tools_opt_field tools_decode_string_list (fun () _ -> ())
            );
            ( "location",
              tools_opt_field tools_decode_web_search_location
                (fun () _ -> ()) );
          ]
          value
      with
      | Ok () -> Ok (Some value)
      | Error _ ->
          Error
            "data did not match any variant of untagged enum \
             WebSearchToolConfigInput")
  | _ ->
      Error
        "data did not match any variant of untagged enum \
         WebSearchToolConfigInput"

(* The single [tools] sighting of a raw root table: a second
   sighting is duplicate-field before its value decodes. *)
let tools_root_table raw =
  match raw with
  | T.Table entries -> (
      match
        List.filter_map
          (fun (k, v) -> if k = "tools" then Some v else None)
          entries
      with
      | [] -> Ok None
      | [ table ] -> Ok (Some table)
      | _ :: _ :: _ -> Error "duplicate field `tools`")
  | v -> tools_invalid_type v "struct ConfigToml"

let tools_web_search_config raw =
  match tools_root_table raw with
  | Error _ as e -> e
  | Ok None -> Ok None
  | Ok (Some tools) -> (
      match
        tools_decode_struct "ToolsToml" None
          [
            ( "web_search",
              fun _acc v -> tools_decode_web_search_input v );
          ]
          tools
      with
      | Ok web_search -> Ok web_search
      | Error _ as e -> e)

(* ToolsToml typed view (config_toml.rs ToolsToml +
   ExperimentalRequestUserInput/UpdatePlanToolConfig/
   ImageGenerationToolConfig/NotesToolConfig): presence of a
   sub-table is significant; enabled defaults differ per tool
   (experimental_request_user_input default_true, update_plan
   default false), image_generation.storage defaults to
   codex_home, notes fields stay optional. *)
type tools_toml = {
  web_search : T.value option;
  experimental_request_user_input : bool option;
  update_plan : bool option;
  image_generation_storage : string option;
  history : bool option;
  notes : (bool option * string option) option;
}

let tools_decode_enabled_struct struct_name default_enabled value =
  tools_decode_struct struct_name default_enabled
    [ ("enabled", fun _acc v -> tools_decode_bool v) ]
    value

let tools_toml_of_raw raw =
  let empty =
    {
      web_search = None;
      experimental_request_user_input = None;
      update_plan = None;
      image_generation_storage = None;
      history = None;
      notes = None;
    }
  in
  match tools_root_table raw with
  | Error _ as e -> e
  | Ok None -> Ok empty
  | Ok (Some tools) ->
      tools_decode_struct "ToolsToml" empty
        [
          ( "web_search",
            fun acc v ->
              match tools_decode_web_search_input v with
              | Ok web_search -> Ok { acc with web_search }
              | Error _ as e -> e );
          ( "experimental_request_user_input",
            tools_opt_field
              (tools_decode_enabled_struct
                 "ExperimentalRequestUserInput" true)
              (fun acc v ->
                { acc with experimental_request_user_input = v }) );
          ( "update_plan",
            tools_opt_field
              (tools_decode_enabled_struct "UpdatePlanToolConfig" false)
              (fun acc v -> { acc with update_plan = v }) );
          ( "image_generation",
            tools_opt_field
              (fun value ->
                tools_decode_struct "ImageGenerationToolConfig"
                  "codex_home"
                  [
                    ( "storage",
                      fun _acc v ->
                        tools_decode_enum "ImageGenerationStorage"
                          [ "codex_home"; "workspace" ] v );
                  ]
                  value)
              (fun acc v -> { acc with image_generation_storage = v })
          );
          ( "history",
            tools_opt_field tools_decode_bool (fun acc v ->
                { acc with history = v }) );
          ( "notes",
            tools_opt_field
              (fun value ->
                tools_decode_struct "NotesToolConfig" (None, None)
                  [
                    ( "enabled",
                      tools_opt_field tools_decode_bool
                        (fun (_enabled, recent) enabled ->
                          (enabled, recent)) );
                    ( "recent",
                      tools_opt_field
                        (tools_decode_enum "RecentNotes"
                           [ "none"; "names"; "content" ])
                        (fun (enabled, _recent) recent ->
                          (enabled, recent)) );
                  ]
                  value)
              (fun acc v -> { acc with notes = v }) );
        ]
        tools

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
   as upstream's RawMcpServerConfig input shape).  Every field
   upstream retains after TryFrom is retained here (round 13
   strict-decode retention: validated-then-discarded fields are
   silently dropped for decoded-record consumers); oauth/tools
   sub-tables are retained as values alongside [raw].  The
   legacy [name] field is accepted and dropped, as upstream
   _name. *)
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
  http_headers_helper : string option;
  http_headers_helper_env_vars : string list option;
  enabled : bool;
  required : bool;
  auth : string option;
  startup_readiness : string option;
  supports_parallel_tool_calls : bool;
  tool_input_schema_max_bytes : int64 option;
  omit_tools_from : string list option;
  startup_timeout_sec : float option;
  tool_timeout_sec : float option;
  enabled_tools : string list option;
  disabled_tools : string list option;
  default_tools_approval_mode : app_tool_approval option;
  scopes : string list option;
  oauth : T.value option;
  oauth_resource : string option;
  tools : T.value option;
  environment_id : string;
  raw : T.value;
}

(* ModelProviderInfo fields; auth/aws/gateway_oauth/capabilities
   sub-tables retained as values alongside [raw] (round 13
   strict-decode retention).  Reserved built-in ids transcribed
   from config_toml.rs RESERVED_MODEL_PROVIDER_IDS (values from
   codex-rs/model-provider-info). *)
type model_provider_info = {
  id : string;
  name : string;
  base_url : string option;
  model_catalog_url : string option;
  usage_url : string option;
  env_key : string option;
  env_key_instructions : string option;
  experimental_bearer_token : string option;
  auth : T.value option;
  gateway_oauth : T.value option;
  aws : T.value option;
  project_id : string option;
  location : string option;
  credential_file : string option;
  wire_api : string; (* upstream default "responses" *)
  capabilities : T.value option;
  query_params : (string * string) list;
  http_headers : (string * string) list;
  env_http_headers : (string * string) list;
  request_max_retries : int64 option;
  stream_max_retries : int64 option;
  stream_idle_timeout_ms : int64 option;
  websocket_connect_timeout_ms : int64 option;
  requires_openai_auth : bool;
  supports_websockets : bool;
  supports_standalone_web_search : bool;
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

(* serde::de::Unexpected Display (Codex_toml.unexpected): integer
   `123`, string "yes", boolean `true`, floating point `1.5` in Rust
   f64 Display spelling, sequence, map. *)
let unexpected = T.unexpected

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

(* Vec<AbsolutePathBuf>: elements report "path string" *)
let opt_path_list_at prefix root key =
  match T.get key root with
  | None -> Ok None
  | Some (T.Array xs) ->
      let rec go acc = function
        | [] -> Ok (Some (List.rev acc))
        | T.String s :: rest -> go (s :: acc) rest
        (* toml Datetime deserializes into an AbsolutePathBuf
           element as its string spelling (round 81; was
           rejected, unlike the FPathList field check) *)
        | T.Datetime (s, _) :: rest -> go (s :: acc) rest
        | v :: _ -> invalid_type (prefix @ [ key ]) v "path string"
      in
      go [] xs
  | Some v -> invalid_type (prefix @ [ key ]) v "a sequence"

let opt_enum root key of_string expected =
  match T.get key root with
  | None -> Ok None
  | Some (T.String s) -> (
      match of_string s with
      | Some v -> Ok (Some v)
      | None -> unknown_variant [ key ] s expected)
  | Some _ ->
      err [ key ] "invalid type: unit variant, expected string only"

(* Derive-enum extraction (round 73): a non-string is the
   "expected enum <Name>" wording and a datetime deserializes
   as its string spelling, unlike the unit-variant opt_enum
   above (kept for the enums pending their own pins; round 74
   moved its last seven callers here). *)
let _ = opt_enum
let opt_derive_enum root key name of_string expected =
  match T.get key root with
  | None -> Ok None
  | Some (T.String s) | Some (T.Datetime (s, _)) -> (
      match of_string s with
      | Some v -> Ok (Some v)
      | None -> unknown_variant [ key ] s expected)
  | Some v -> invalid_type [ key ] v ("enum " ^ name)

let ( let* ) = Result.bind

(* Serde derive deserializes present fields in document order
   (round 28): the typed decoders below pre-check every known
   field in entry order with the same wording their extraction
   uses, so the first ill-typed field in the document reports
   first; missing-required and post-deserialize semantic checks
   (TryFrom, validate) stay in the extraction tail.  Unknown
   keys are ignored, matching serde without deny_unknown_fields
   (schemars-only deny upstream). *)
let check_entries_in_document_order entries check_one =
  List.fold_left
    (fun acc (k, v) ->
      let* () = acc in
      check_one k v)
    (Ok ()) entries

(* Same walk with duplicate-known-field tracking (round 86):
   a second sighting of a known field is duplicate-field at
   the struct path before its value decodes; unknown keys
   stay ignored repeated. *)
let check_entries_in_document_order_dup path known entries check_one =
  let rec go seen = function
    | [] -> Ok ()
    | (k, v) :: rest ->
        if List.mem k known && List.mem k seen then
          err path (Printf.sprintf "duplicate field `%s`" k)
        else
          let* () = check_one k v in
          go (if List.mem k known then k :: seen else seen) rest
  in
  go [] entries

let ignore_decoded r = match r with Ok _ -> Ok () | Error _ as e -> e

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

(* AskForApproval at an arbitrary path (top level and
   [profiles.<name>]); serde's unknown-variant list carries the
   on-failure alias ahead of on-request in both the string and
   the externally-tagged table form (oracle-probed, pass 17) *)
let approval_variant_names =
  [ "untrusted"; "on-failure"; "on-request"; "granular"; "never" ]

let decode_approval_value path value =
  match value with
  | T.String "untrusted" -> Ok Unless_trusted
  | T.String ("on-request" | "on-failure") -> Ok On_request
  | T.String "never" -> Ok Never
  | T.String s -> unknown_variant path s approval_variant_names
  | T.Table entries ->
      (* granular table form: { granular = { sandbox_approval = ..., ... } }
         is how serde represents the externally-tagged variant in TOML *)
      (match entries with
       | [] -> err path "wanted exactly 1 element, found 0 elements"
       | _ :: _ :: _ ->
           err path "wanted exactly 1 element, more than 1 element"
       | [ ("granular", T.Table g) ] ->
           (* GranularApprovalConfig (protocol.rs): sandbox_approval,
              rules and mcp_elicitations are required (serde missing
              field, reported in struct order at approval_policy);
              skill_approval/request_permissions default false.
              Field type errors report approval_policy.<field> -- the
              externally-tagged variant key is not a path segment. *)
           (* serde derive: present fields decode in document
              order, missing-required is reported only at end of
              map (round 26) *)
           let present_check =
             List.fold_left
               (fun acc (k, v) ->
                 let* () = acc in
                 if
                   List.mem k
                     [
                       "sandbox_approval";
                       "rules";
                       "skill_approval";
                       "request_permissions";
                       "mcp_elicitations";
                     ]
                 then
                   match v with
                   | T.Boolean _ -> Ok ()
                   | _ -> invalid_type (path @ [ k ]) v "a boolean"
                 else Ok ())
               (Ok ()) g
           in
           let* () = present_check in
           let get_bool k default =
             match List.assoc_opt k g with
             | Some (T.Boolean b) -> Ok b
             | None -> (
                 match default with
                 | Some d -> Ok d
                 | None ->
                     err path (Printf.sprintf "missing field `%s`" k))
             | Some v -> invalid_type (path @ [ k ]) v "a boolean"
           in
           let* sandbox_approval = get_bool "sandbox_approval" None in
           let* rules = get_bool "rules" None in
           let* skill_approval = get_bool "skill_approval" (Some false) in
           let* request_permissions =
             get_bool "request_permissions" (Some false)
           in
           let* mcp_elicitations = get_bool "mcp_elicitations" None in
           Ok
             (Granular
                {
                  sandbox_approval;
                  rules;
                  skill_approval;
                  request_permissions;
                  mcp_elicitations;
                })
       | [ ("granular", v) ] ->
           invalid_type path v "struct GranularApprovalConfig"
       | [ (("untrusted" | "on-failure" | "on-request" | "never") as k, v) ]
         -> (
           match v with
           | T.Table _ ->
               Ok
                 (match k with
                  | "untrusted" -> Unless_trusted
                  | "never" -> Never
                  | _ -> On_request)
           | _ ->
               err path
                 (Printf.sprintf "expected table, found %s"
                    (match v with
                     | T.Integer _ -> "integer"
                     | T.Float _ -> "float"
                     | T.Boolean _ -> "boolean"
                     | T.String _ -> "string"
                     | T.Array _ -> "array"
                     | T.Datetime _ -> "datetime"
                     | T.Table _ -> "table")))
       | [ (k, _) ] -> unknown_variant path k approval_variant_names)
  | _ -> invalid_unit_variant path

let decode_approval_policy root =
  match T.get "approval_policy" root with
  | None -> Ok None
  | Some value -> (
      match decode_approval_value [ "approval_policy" ] value with
      | Ok policy -> Ok (Some policy)
      | Error _ as e -> e)

let string_map_of_value path = function
  | T.Table entries ->
      (* HashMap<String, String/RedactedString>: every sighting
         decodes (datetime as its string spelling), last wins *)
      let rec go acc = function
        | [] -> Ok acc
        | (k, T.String s) :: rest | (k, T.Datetime (s, _)) :: rest ->
            let acc =
              if List.mem_assoc k acc then
                List.map
                  (fun (k', v') -> if k' = k then (k, s) else (k', v'))
                  acc
              else acc @ [ (k, s) ]
            in
            go acc rest
        | (k, v) :: _ -> invalid_type (path @ [ k ]) v "a string"
      in
      go [] entries
  | v -> invalid_type path v "a map"

let decode_mcp_server name raw =
  let path = [ "mcp_servers"; name ] in
  match raw with
  | T.Table entries ->
      (* RawMcpServerConfig present fields in document order;
         tool_timeout_sec's option_duration_secs conversion runs
         at its field position, while startup_timeout_sec is a
         plain f64 whose Duration conversion is TryFrom tail. *)
      let duration_error f =
        if f < 0.0 then
          Some
            "cannot convert float seconds to Duration: value is negative"
        else if
          Float.is_nan f || f = Float.infinity
          || f > 1.8446744073709552e19
        then
          Some
            "cannot convert float seconds to Duration: value is either \
             too big or NaN"
        else None
      in
      let enum_check key variants v =
        match v with
        | T.String s ->
            if List.mem s variants then Ok ()
            else unknown_variant (path @ [ key ]) s variants
        | _ -> invalid_unit_variant (path @ [ key ])
      in
      let oauth_check v =
        match v with
        | T.Table oauth_entries ->
            let opath = path @ [ "oauth" ] in
            check_entries_in_document_order oauth_entries (fun k v ->
                let one = T.Table [ (k, v) ] in
                match k with
                | "client_id" | "client_secret" | "callback_url"
                | "authorization_server_issuer" ->
                    ignore_decoded (opt_string_at opath one k)
                | "callback_port" ->
                    ignore_decoded
                      (opt_int_at ~expected:"u16" opath one k)
                | "token_endpoint_auth_method" -> (
                    (* McpEmaTokenEndpointAuthMethod is a derive
                       enum (round 76): non-string is the derive
                       wording, datetime is an unknown variant *)
                    match v with
                    | T.String s | T.Datetime (s, _) ->
                        if
                          List.mem s
                            [
                              "client_secret_basic"; "client_secret_post";
                            ]
                        then Ok ()
                        else
                          unknown_variant (opath @ [ k ]) s
                            [
                              "client_secret_basic"; "client_secret_post";
                            ]
                    | _ ->
                        invalid_type (opath @ [ k ]) v
                          "enum McpEmaTokenEndpointAuthMethod")
                | _ -> Ok ())
        | v ->
            invalid_type (path @ [ "oauth" ]) v
              "struct McpServerOAuthConfig"
      in
      let tools_check v =
        match v with
        | T.Table tools ->
            check_entries_in_document_order tools (fun tool cfg ->
                let tpath = path @ [ "tools"; tool ] in
                match cfg with
                | T.Table tool_entries ->
                    check_entries_in_document_order tool_entries
                      (fun k v ->
                        match k with
                        | "approval_mode" -> (
                            match v with
                            | T.String s -> (
                                match app_tool_approval_of_string s with
                                | Some _ -> Ok ()
                                | None ->
                                    unknown_variant (tpath @ [ k ]) s
                                      [
                                        "auto"; "prompt"; "writes";
                                        "approve";
                                      ])
                            | _ -> invalid_unit_variant (tpath @ [ k ]))
                        | "output_token_limit" -> (
                            match v with
                            | T.Integer i ->
                                if i <= 0L then
                                  err (tpath @ [ k ])
                                    (Printf.sprintf
                                       "invalid value: integer `%Ld`, \
                                        expected a nonzero usize"
                                       i)
                                else Ok ()
                            | _ ->
                                invalid_type (tpath @ [ k ]) v
                                  "a nonzero usize")
                        | _ -> Ok ())
                | v ->
                    invalid_type tpath v "struct McpServerToolConfig")
        | v -> invalid_type (path @ [ "tools" ]) v "a map"
      in
      let* () =
        (* RawMcpServerConfig is a serde struct: a duplicated known
           field is duplicate-field before its second value decodes
           (round 16 pin; provider/root already tracked this). *)
        check_entries_in_document_order_dup path
          [
            "command"; "url"; "cwd"; "bearer_token_env_var";
            "bearer_token"; "http_headers_helper"; "oauth_resource";
            "name"; "environment_id"; "args"; "enabled_tools";
            "disabled_tools"; "scopes"; "http_headers_helper_env_vars";
            "enabled"; "required"; "supports_parallel_tool_calls"; "env";
            "http_headers"; "env_http_headers"; "env_vars";
            "startup_timeout_sec"; "tool_timeout_sec";
            "startup_timeout_ms"; "default_tools_approval_mode"; "auth";
            "startup_readiness"; "omit_tools_from";
            "tool_input_schema_max_bytes"; "oauth"; "tools";
          ]
          entries (fun k v ->
            let one = T.Table [ (k, v) ] in
            match k with
            | "command" | "url" | "cwd" | "bearer_token_env_var"
            | "bearer_token" | "http_headers_helper" | "oauth_resource"
            | "name" | "environment_id" ->
                ignore_decoded (opt_string_at path one k)
            | "args" | "enabled_tools" | "disabled_tools" | "scopes"
            | "http_headers_helper_env_vars" ->
                ignore_decoded (opt_string_list_at path one k)
            | "enabled" | "required" | "supports_parallel_tool_calls" ->
                ignore_decoded (opt_bool_at path one k)
            | "env" | "http_headers" | "env_http_headers" ->
                ignore_decoded
                  (string_map_of_value (path @ [ k ]) v)
            | "env_vars" -> (
                match v with
                | T.Array xs ->
                    let rec go = function
                      | [] -> Ok ()
                      | T.String _ :: rest -> go rest
                      | T.Table e :: rest -> (
                          match
                            ( List.assoc_opt "name" e,
                              List.assoc_opt "source" e,
                              List.for_all
                                (fun (ek, _) ->
                                  ek = "name" || ek = "source")
                                e )
                          with
                          | ( Some (T.String _),
                              (None | Some (T.String _)),
                              true ) ->
                              go rest
                          | _ ->
                              err (path @ [ k ])
                                "data did not match any variant of \
                                 untagged enum McpServerEnvVar")
                      | _ :: _ ->
                          err (path @ [ k ])
                            "data did not match any variant of untagged \
                             enum McpServerEnvVar"
                    in
                    go xs
                | v -> invalid_type (path @ [ k ]) v "a sequence")
            | "startup_timeout_sec" -> (
                match v with
                | T.Integer _ | T.Float _ -> Ok ()
                | v -> invalid_type (path @ [ k ]) v "f64")
            | "tool_timeout_sec" -> (
                match v with
                | T.Integer i -> (
                    match duration_error (Int64.to_float i) with
                    | Some msg -> err (path @ [ k ]) msg
                    | None -> Ok ())
                | T.Float f -> (
                    match duration_error f with
                    | Some msg -> err (path @ [ k ]) msg
                    | None -> Ok ())
                | v -> invalid_type (path @ [ k ]) v "f64")
            | "startup_timeout_ms" ->
                ignore_decoded (opt_int_at ~expected:"u64" path one k)
            | "default_tools_approval_mode" ->
                enum_check k [ "auto"; "prompt"; "writes"; "approve" ] v
            | "auth" -> enum_check k [ "oauth"; "chatgpt"; "ema_auth" ] v
            | "startup_readiness" ->
                enum_check k [ "connection"; "catalog" ] v
            | "omit_tools_from" -> (
                match v with
                | T.Array xs ->
                    let rec go = function
                      | [] -> Ok ()
                      | T.String s :: rest ->
                          if
                            List.mem s
                              [ "code_mode"; "deferred"; "direct" ]
                          then go rest
                          else
                            unknown_variant (path @ [ k ]) s
                              [ "code_mode"; "deferred"; "direct" ]
                      | _ :: _ -> invalid_unit_variant (path @ [ k ])
                    in
                    go xs
                | v -> invalid_type (path @ [ k ]) v "a sequence")
            | "tool_input_schema_max_bytes" -> (
                match v with
                | T.Integer i ->
                    if i <= 0L then
                      err (path @ [ k ])
                        (Printf.sprintf
                           "invalid value: integer `%Ld`, expected a \
                            nonzero usize"
                           i)
                    else Ok ()
                | v -> invalid_type (path @ [ k ]) v "a nonzero usize")
            | "oauth" -> oauth_check v
            | "tools" -> tools_check v
            | _ -> Ok ())
      in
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
                  (* McpServerEnvVar is untagged + deny_unknown:
                     {name, source?} strings only, anything else
                     matches no variant (round 26) *)
                  match
                    ( List.assoc_opt "name" e,
                      List.assoc_opt "source" e,
                      List.for_all
                        (fun (k, _) -> k = "name" || k = "source")
                        e )
                  with
                  | Some (T.String s), (None | Some (T.String _)), true ->
                      go (s :: acc) rest
                  | _ ->
                      err (path @ [ "env_vars" ])
                        "data did not match any variant of untagged \
                         enum McpServerEnvVar")
              | _ :: _ ->
                  err (path @ [ "env_vars" ])
                    "data did not match any variant of untagged enum \
                     McpServerEnvVar"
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
      (* Remaining RawMcpServerConfig fields (mcp_types.rs) decode
         before TryFrom: auth/startup_readiness enums, oauth and
         per-tool sub-tables, and the scalar tail.  Unknown keys
         inside oauth/tools are ignored (schemars-only
         deny_unknown_fields upstream; oracle-probed). *)
      let enum_at key variants =
        match T.get key raw with
        | None -> Ok None
        | Some (T.String s) ->
            if List.mem s variants then Ok (Some s)
            else unknown_variant (path @ [ key ]) s variants
        | Some _ -> invalid_unit_variant (path @ [ key ])
      in
      let* auth = enum_at "auth" [ "oauth"; "chatgpt"; "ema_auth" ] in
      let* startup_readiness =
        enum_at "startup_readiness" [ "connection"; "catalog" ]
      in
      let* startup_timeout_ms =
        opt_int_at ~expected:"u64" path raw "startup_timeout_ms"
      in
      (* TryFrom<RawMcpServerConfig>: startup_timeout_sec wins;
         startup_timeout_ms alone folds to Duration::from_millis
         (oracle: 2500 -> startup_timeout_sec 2.5 in mcp list/get
         --json; fix round 14, cfg-286). *)
      let startup_timeout_sec =
        match (startup_timeout_sec, startup_timeout_ms) with
        | Some _, _ -> startup_timeout_sec
        | None, Some ms -> Some (Int64.to_float ms /. 1000.0)
        | None, None -> None
      in
      let* supports_parallel_tool_calls =
        opt_bool_at path raw "supports_parallel_tool_calls"
      in
      let* scopes = opt_string_list_at path raw "scopes" in
      let* oauth_resource = opt_string_at path raw "oauth_resource" in
      let* _ = opt_string_at path raw "name" in
      let* http_headers_helper_env_vars =
        opt_string_list_at path raw "http_headers_helper_env_vars"
      in
      let* omit_tools_from =
        match T.get "omit_tools_from" raw with
        | None -> Ok None
        | Some (T.Array xs) ->
            let rec go acc = function
              | [] -> Ok (Some (List.rev acc))
              | T.String s :: rest ->
                  if List.mem s [ "code_mode"; "deferred"; "direct" ]
                  then go (s :: acc) rest
                  else
                    unknown_variant (path @ [ "omit_tools_from" ]) s
                      [ "code_mode"; "deferred"; "direct" ]
              | _ :: _ ->
                  invalid_unit_variant (path @ [ "omit_tools_from" ])
            in
            go [] xs
        | Some v -> invalid_type (path @ [ "omit_tools_from" ]) v "a sequence"
      in
      let* () =
        match T.get "oauth" raw with
        | None -> Ok ()
        | Some (T.Table _ as oauth) ->
            let opath = path @ [ "oauth" ] in
            let* _ = opt_string_at opath oauth "client_id" in
            let* _ = opt_string_at opath oauth "client_secret" in
            let* _ = opt_string_at opath oauth "callback_url" in
            let* _ =
              opt_string_at opath oauth "authorization_server_issuer"
            in
            let* _ =
              opt_int_at ~expected:"u16" opath oauth "callback_port"
            in
            (match T.get "token_endpoint_auth_method" oauth with
             | None -> Ok ()
             | Some (T.String s) | Some (T.Datetime (s, _)) ->
                 if
                   List.mem s
                     [ "client_secret_basic"; "client_secret_post" ]
                 then Ok ()
                 else
                   unknown_variant
                     (opath @ [ "token_endpoint_auth_method" ])
                     s
                     [ "client_secret_basic"; "client_secret_post" ]
             | Some v ->
                 invalid_type
                   (opath @ [ "token_endpoint_auth_method" ])
                   v "enum McpEmaTokenEndpointAuthMethod")
        | Some v ->
            invalid_type (path @ [ "oauth" ]) v
              "struct McpServerOAuthConfig"
      in
      let* () =
        match T.get "tools" raw with
        | None -> Ok ()
        | Some (T.Table tools) ->
            let rec go = function
              | [] -> Ok ()
              | (tool, (T.Table _ as cfg)) :: rest ->
                  let tpath = path @ [ "tools"; tool ] in
                  let* () =
                    match T.get "approval_mode" cfg with
                    | None -> Ok ()
                    | Some (T.String s) -> (
                        match app_tool_approval_of_string s with
                        | Some _ -> Ok ()
                        | None ->
                            unknown_variant
                              (tpath @ [ "approval_mode" ])
                              s [ "auto"; "prompt"; "writes"; "approve" ])
                    | Some _ ->
                        invalid_unit_variant (tpath @ [ "approval_mode" ])
                  in
                  let* () =
                    match T.get "output_token_limit" cfg with
                    | None -> Ok ()
                    | Some (T.Integer i) ->
                        if i <= 0L then
                          err
                            (tpath @ [ "output_token_limit" ])
                            (Printf.sprintf
                               "invalid value: integer `%Ld`, expected \
                                a nonzero usize"
                               i)
                        else Ok ()
                    | Some v ->
                        invalid_type
                          (tpath @ [ "output_token_limit" ])
                          v "a nonzero usize"
                  in
                  go rest
              | (tool, v) :: _ ->
                  invalid_type (path @ [ "tools"; tool ]) v
                    "struct McpServerToolConfig"
            in
            go tools
        | Some v -> invalid_type (path @ [ "tools" ]) v "a map"
      in
      (* TryFrom<RawMcpServerConfig> (config/src/mcp_types.rs):
         transport exclusivity, duration conversion, env_vars
         source, headers-helper and oauth secret validation.
         tool_timeout_sec converts during deserialize
         (option_duration_secs, path keeps the field); the
         startup timeout and TryFrom errors report the server
         path. *)
      let duration_error f =
        if f < 0.0 then
          Some "cannot convert float seconds to Duration: value is negative"
        else if
          Float.is_nan f || f = Float.infinity || f > 1.8446744073709552e19
        then
          Some
            "cannot convert float seconds to Duration: value is either \
             too big or NaN"
        else None
      in
      let* () =
        match tool_timeout_sec with
        | Some f -> (
            match duration_error f with
            | Some msg -> err (path @ [ "tool_timeout_sec" ]) msg
            | None -> Ok ())
        | None -> Ok ()
      in
      let* () =
        match startup_timeout_sec with
        | Some f -> (
            match duration_error f with
            | Some msg -> err path msg
            | None -> Ok ())
        | None -> Ok ()
      in
      let* tool_input_schema_max_bytes =
        match T.get "tool_input_schema_max_bytes" raw with
        | None -> Ok None
        | Some (T.Integer i) ->
            if i <= 0L then
              err
                (path @ [ "tool_input_schema_max_bytes" ])
                (Printf.sprintf
                   "invalid value: integer `%Ld`, expected a nonzero \
                    usize"
                   i)
            else Ok (Some i)
        | Some v ->
            invalid_type
              (path @ [ "tool_input_schema_max_bytes" ])
              v "a nonzero usize"
      in
      let* _bearer_token = opt_string_at path raw "bearer_token" in
      let* http_headers_helper =
        opt_string_at path raw "http_headers_helper"
      in
      let present key = Option.is_some (T.get key raw) in
      let throw_if_set transport field =
        if present field then
          err path
            (Printf.sprintf "%s is not supported for %s" field transport)
        else Ok ()
      in
      let* () =
        match (command, url) with
        | Some _, _ ->
            let* () = throw_if_set "stdio" "url" in
            let* () = throw_if_set "stdio" "bearer_token_env_var" in
            let* () = throw_if_set "stdio" "bearer_token" in
            let* () = throw_if_set "stdio" "http_headers_helper" in
            let* () = throw_if_set "stdio" "http_headers" in
            let* () = throw_if_set "stdio" "env_http_headers" in
            let* () = throw_if_set "stdio" "oauth" in
            let* () = throw_if_set "stdio" "oauth_resource" in
            let* () = throw_if_set "stdio" "auth" in
            (* env_vars source validation (stdio arm only) *)
            (match T.get "env_vars" raw with
             | Some (T.Array xs) ->
                 let rec go = function
                   | [] -> Ok ()
                   | T.Table e :: rest -> (
                       match List.assoc_opt "source" e with
                       | None
                       | Some (T.String ("local" | "remote")) ->
                           go rest
                       | Some (T.String s) ->
                           err path
                             (Printf.sprintf
                                "unsupported env_vars source `%s`; \
                                 expected `local` or `remote`"
                                s)
                       | Some _ -> go rest)
                   | _ :: rest -> go rest
                 in
                 go xs
             | _ -> Ok ())
        | None, Some _ ->
            let* () = throw_if_set "streamable_http" "args" in
            let* () = throw_if_set "streamable_http" "env" in
            let* () = throw_if_set "streamable_http" "env_vars" in
            let* () = throw_if_set "streamable_http" "cwd" in
            let* () = throw_if_set "streamable_http" "bearer_token" in
            (match http_headers_helper with
             | Some helper when String.trim helper = "" ->
                 err path "http_headers_helper must not be empty"
             | Some _
               when Option.value environment_id
                      ~default:default_mcp_server_environment_id
                    <> default_mcp_server_environment_id ->
                 err path
                   "http_headers_helper is only supported for local \
                    MCP servers"
             | _ -> Ok ())
        | None, None -> err path "invalid transport"
      in
      let* () =
        (* oauth client_secret checks run after transport selection;
           token_endpoint_auth_method / authorization_server_issuer
           arms are source-newer (cfg-271 drift), not transcribed *)
        match T.get "oauth" raw with
        | Some (T.Table oauth) -> (
            let field k =
              match List.assoc_opt k oauth with
              | Some (T.String s) -> Some s
              | _ -> None
            in
            match field "client_secret" with
            | Some secret when String.trim secret = "" ->
                err path "oauth.client_secret must not be empty"
            | Some _ -> (
                match field "client_id" with
                | Some id when String.trim id <> "" -> Ok ()
                | _ ->
                    err path "oauth.client_secret requires oauth.client_id")
            | None -> Ok ())
        | _ -> Ok ()
      in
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
          http_headers_helper;
          http_headers_helper_env_vars;
          enabled = Option.value enabled ~default:true;
          required = Option.value required ~default:false;
          auth;
          startup_readiness;
          supports_parallel_tool_calls =
            Option.value supports_parallel_tool_calls ~default:false;
          tool_input_schema_max_bytes;
          omit_tools_from;
          startup_timeout_sec;
          tool_timeout_sec;
          enabled_tools;
          disabled_tools;
          default_tools_approval_mode = approval_mode;
          scopes;
          oauth = T.get "oauth" raw;
          oauth_resource;
          tools = T.get "tools" raw;
          environment_id =
            Option.value environment_id
              ~default:default_mcp_server_environment_id;
          raw;
        }
  | v -> invalid_type path v "struct McpServerConfig"

let decode_model_provider id raw =
  let path = [ "model_providers"; id ] in
  match raw with
  | T.Table entries ->
      (* ModelProviderInfo present fields in document order;
         wire_api's custom Deserialize (chat removal guidance)
         runs at its field position, provider validate() stays
         in decode_model_providers' tail.  Sub-tables check
         their own present fields in document order, with
         missing-required (command, gateway OAuth settings) at
         the end of their map. *)
      let nonzero_u64_check cpath k v =
        match v with
        | T.Integer i ->
            if i <= 0L then
              err (cpath @ [ k ])
                (Printf.sprintf
                   "invalid value: integer `%Ld`, expected a nonzero u64"
                   i)
            else Ok ()
        | v -> invalid_type (cpath @ [ k ]) v "a nonzero u64"
      in
      let credential_export_check ?(struct_name = "CredentialExportConfig") cpath v =
        match v with
        | T.Table cfg_entries ->
            let* () =
              check_entries_in_document_order_dup cpath
                [ "command"; "args"; "timeout_ms" ] cfg_entries (fun k v ->
                  let one = T.Table [ (k, v) ] in
                  match k with
                  | "command" ->
                      ignore_decoded (opt_string_at cpath one k)
                  | "args" ->
                      ignore_decoded (opt_string_list_at cpath one k)
                  | "timeout_ms" -> nonzero_u64_check cpath k v
                  | _ -> Ok ())
            in
            if List.mem_assoc "command" cfg_entries then Ok ()
            else err cpath "missing field `command`"
        | v -> invalid_type cpath v ("struct " ^ struct_name)
      in
      let auth_check v =
        match v with
        | T.Table auth_entries ->
            let apath = path @ [ "auth" ] in
            let* () =
              check_entries_in_document_order_dup apath
                [ "command"; "args"; "timeout_ms"; "refresh_interval_ms"; "cwd" ]
                auth_entries (fun k v ->
                  let one = T.Table [ (k, v) ] in
                  match k with
                  | "command" ->
                      ignore_decoded (opt_string_at apath one k)
                  | "args" ->
                      ignore_decoded (opt_string_list_at apath one k)
                  | "timeout_ms" -> nonzero_u64_check apath k v
                  | "refresh_interval_ms" ->
                      ignore_decoded
                        (opt_int_at ~expected:"u64" apath one k)
                  | "cwd" -> (
                      match v with
                      | T.String _ | T.Datetime _ -> Ok ()
                      | v -> invalid_type (apath @ [ k ]) v "path string")
                  | _ -> Ok ())
            in
            if List.mem_assoc "command" auth_entries then Ok ()
            else err apath "missing field `command`"
        | v ->
            invalid_type (path @ [ "auth" ]) v
              "struct ModelProviderAuthInfo"
      in
      let aws_check v =
        match v with
        | T.Table aws_entries ->
            let wpath = path @ [ "aws" ] in
            check_entries_in_document_order_dup wpath
              [ "profile"; "region"; "credential_export"; "auth_refresh" ]
              aws_entries (fun k v ->
                let one = T.Table [ (k, v) ] in
                match k with
                | "profile" | "region" ->
                    ignore_decoded (opt_string_at wpath one k)
                | "credential_export" ->
                    credential_export_check (wpath @ [ k ]) v
                | "auth_refresh" ->
                    credential_export_check
                      ~struct_name:"AwsAuthRefreshConfig" (wpath @ [ k ]) v
                | _ -> Ok ())
        | v ->
            invalid_type (path @ [ "aws" ]) v
              "struct ModelProviderAwsAuthInfo"
      in
      let gateway_oauth_check v =
        (* GatewayOAuthConfig (gateway_oauth.rs) is serde untagged
           with an expecting message: the OAuth settings variant
           (deny_unknown_fields, authorization_url/token_url/
           client_id required) is tried first, then the
           credential_export variant (deny_unknown_fields,
           delivery/openai_delivery optional).  A table matching
           neither -- ill-typed or unknown fields, a missing
           required field, both credential sources, an ill-typed
           delivery/openai_delivery/credentials_store -- reports
           the expecting message at the gateway_oauth path, never
           a field-level error.  Delivery/OpenAiDelivery are
           internally tagged on kind with deny_unknown_fields;
           CredentialExportConfig has no serde deny_unknown_fields,
           so unknown keys inside it are ignored. *)
        let gpath = path @ [ "gateway_oauth" ] in
        let expecting =
          "choose one gateway credential source: credential_export \
           or OAuth settings (authorization_url, token_url, and \
           client_id)"
        in
        let string_value = function
          | T.String s -> Some s
          | T.Datetime (s, _) -> Some s
          | _ -> None
        in
        let is_string v = string_value v <> None in
        let string_list_ok = function
          | T.Array xs -> List.for_all is_string xs
          | _ -> false
        in
        let keys_ok allowed entries =
          List.for_all (fun (k, _) -> List.mem k allowed) entries
          && List.length entries
             = List.length
                 (List.sort_uniq compare (List.map fst entries))
        in
        let delivery_ok = function
          | T.Table entries
            when List.length entries
                 = List.length
                     (List.sort_uniq compare (List.map fst entries)) -> (
              match List.assoc_opt "kind" entries with
              | Some kind -> (
                  match string_value kind with
                  | Some "header" ->
                      keys_ok [ "kind"; "name"; "scheme" ] entries
                      && (match List.assoc_opt "name" entries with
                          | Some name -> is_string name
                          | None -> false)
                      && (match List.assoc_opt "scheme" entries with
                          | Some scheme -> is_string scheme
                          | None -> true)
                  | Some "cookie" ->
                      keys_ok [ "kind"; "name" ] entries
                      && (match List.assoc_opt "name" entries with
                          | Some name -> is_string name
                          | None -> false)
                  | _ -> false)
              | None -> false)
          | _ -> false
        in
        let openai_delivery_ok = function
          | T.Table entries
            when List.length entries
                 = List.length
                     (List.sort_uniq compare (List.map fst entries)) ->
              keys_ok [ "kind"; "name" ] entries
              && (match List.assoc_opt "kind" entries with
                  | Some kind -> string_value kind = Some "header"
                  | None -> false)
              && (match List.assoc_opt "name" entries with
                  | Some name -> is_string name
                  | None -> false)
          | _ -> false
        in
        let credential_export_ok = function
          | T.Table entries
            when List.for_all
                   (fun key ->
                     List.length
                       (List.filter (fun (k, _) -> k = key) entries)
                     <= 1)
                   [ "command"; "args"; "timeout_ms" ] ->
              (match List.assoc_opt "command" entries with
               | Some command -> is_string command
               | None -> false)
              && (match List.assoc_opt "args" entries with
                  | Some args -> string_list_ok args
                  | None -> true)
              && (match List.assoc_opt "timeout_ms" entries with
                  | Some (T.Integer i) -> i > 0L
                  | Some _ -> false
                  | None -> true)
          | _ -> false
        in
        let deliveries_ok entries =
          (match List.assoc_opt "delivery" entries with
           | Some delivery -> delivery_ok delivery
           | None -> true)
          && (match List.assoc_opt "openai_delivery" entries with
              | Some delivery -> openai_delivery_ok delivery
              | None -> true)
        in
        let oauth_ok entries =
          keys_ok
            [
              "authorization_url";
              "device_authorization_url";
              "token_url";
              "client_id";
              "resource";
              "scopes";
              "redirect_port";
              "credentials_store";
              "delivery";
              "openai_delivery";
            ]
            entries
          && List.for_all
               (fun key ->
                 match List.assoc_opt key entries with
                 | Some value -> is_string value
                 | None -> false)
               [ "authorization_url"; "token_url"; "client_id" ]
          && List.for_all
               (fun key ->
                 match List.assoc_opt key entries with
                 | Some value -> is_string value
                 | None -> true)
               [ "device_authorization_url"; "resource" ]
          && (match List.assoc_opt "scopes" entries with
              | Some scopes -> string_list_ok scopes
              | None -> true)
          && (match List.assoc_opt "redirect_port" entries with
              | Some (T.Integer i) -> i >= 0L && i <= 65535L
              | Some _ -> false
              | None -> true)
          && (match List.assoc_opt "credentials_store" entries with
              | Some store ->
                  List.mem (string_value store)
                    [ Some "keyring"; Some "file" ]
              | None -> true)
          && deliveries_ok entries
        in
        let export_ok entries =
          keys_ok
            [ "credential_export"; "delivery"; "openai_delivery" ]
            entries
          && (match List.assoc_opt "credential_export" entries with
              | Some export -> credential_export_ok export
              | None -> false)
          && deliveries_ok entries
        in
        match v with
        | T.Table entries ->
            if oauth_ok entries || export_ok entries then Ok ()
            else err gpath expecting
        | v -> invalid_type gpath v expecting
      in
      let capabilities_check v =
        match v with
        | T.Table caps_entries ->
            let cpath = path @ [ "capabilities" ] in
            check_entries_in_document_order_dup cpath
              [ "cyber_access_programs"; "external_web_access";
                "remote_compaction" ]
              caps_entries (fun k v ->
                let one = T.Table [ (k, v) ] in
                match k with
                | "cyber_access_programs" | "external_web_access" ->
                    ignore_decoded (opt_bool_at cpath one k)
                | "remote_compaction" -> (
                    (* derive enum: datetime is its string spelling,
                       non-string is "expected enum <Name>" *)
                    match v with
                    | T.String s | T.Datetime (s, _) ->
                        if List.mem s [ "unsupported"; "v2" ] then Ok ()
                        else
                          unknown_variant (cpath @ [ k ]) s
                            [ "unsupported"; "v2" ]
                    | v ->
                        invalid_type (cpath @ [ k ]) v
                          "enum RemoteCompactionSupport")
                | _ -> Ok ())
        | v ->
            invalid_type (path @ [ "capabilities" ]) v
              "struct ModelProviderCapabilities"
      in
      let* () =
        check_entries_in_document_order_dup path
          [
            "name"; "base_url"; "model_catalog_url"; "usage_url";
            "env_key"; "env_key_instructions";
            "experimental_bearer_token"; "auth"; "gateway_oauth"; "aws";
            "project_id"; "location"; "credential_file"; "wire_api";
            "capabilities"; "query_params"; "http_headers";
            "env_http_headers"; "request_max_retries";
            "stream_max_retries"; "stream_idle_timeout_ms";
            "websocket_connect_timeout_ms"; "requires_openai_auth";
            "supports_websockets"; "supports_standalone_web_search";
          ]
          entries (fun k v ->
            let one = T.Table [ (k, v) ] in
            match k with
            | "name" | "base_url" | "env_key" | "env_key_instructions"
            | "model_catalog_url" | "usage_url"
            | "experimental_bearer_token" | "project_id" | "location" ->
                ignore_decoded (opt_string_at path one k)
            | "wire_api" -> (
                let spelling =
                  match v with
                  | T.String s -> Some s
                  | T.Datetime (s, _) -> Some s
                  | _ -> None
                in
                match spelling with
                | Some "responses" -> Ok ()
                | Some "chat" ->
                    err (path @ [ k ])
                      "`wire_api = \"chat\"` is no longer supported.\n\
                       How to fix: set `wire_api = \"responses\"` in \
                       your provider config.\n\
                       More info: \
                       https://github.com/openai/codex/discussions/7782"
                | Some other ->
                    unknown_variant (path @ [ k ]) other [ "responses" ]
                | None -> invalid_type (path @ [ k ]) v "a string")
            | "request_max_retries" | "stream_max_retries"
            | "stream_idle_timeout_ms" | "websocket_connect_timeout_ms"
              ->
                ignore_decoded (opt_int_at ~expected:"u64" path one k)
            | "query_params" | "http_headers" | "env_http_headers" ->
                ignore_decoded (string_map_of_value (path @ [ k ]) v)
            | "credential_file" -> (
                match v with
                | T.String _ | T.Datetime _ -> Ok ()
                | v -> invalid_type (path @ [ k ]) v "path string")
            | "requires_openai_auth" | "supports_websockets"
            | "supports_standalone_web_search" ->
                ignore_decoded (opt_bool_at path one k)
            | "auth" -> auth_check v
            | "aws" -> aws_check v
            | "gateway_oauth" -> gateway_oauth_check v
            | "capabilities" -> capabilities_check v
            | _ -> Ok ())
      in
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
      (* Remaining ModelProviderInfo fields decode before
         validate_model_providers runs (oracle-probed: an
         aws.region type error beats the aws-placement error):
         scalar tail plus auth/aws/gateway_oauth/capabilities
         sub-tables (model-provider-info/src/lib.rs,
         gateway_oauth.rs, capabilities.rs; protocol
         ModelProviderAuthInfo). *)
      let* model_catalog_url =
        opt_string_at path raw "model_catalog_url"
      in
      let* usage_url = opt_string_at path raw "usage_url" in
      let* experimental_bearer_token =
        opt_string_at path raw "experimental_bearer_token"
      in
      let* project_id = opt_string_at path raw "project_id" in
      let* location = opt_string_at path raw "location" in
      let* credential_file =
        match T.get "credential_file" raw with
        | None -> Ok None
        | Some (T.String s) | Some (T.Datetime (s, _)) -> Ok (Some s)
        | Some v ->
            invalid_type (path @ [ "credential_file" ]) v "path string"
      in
      let* websocket_connect_timeout_ms =
        opt_int_at ~expected:"u64" path raw
          "websocket_connect_timeout_ms"
      in
      let* requires_openai_auth =
        opt_bool_at path raw "requires_openai_auth"
      in
      let* supports_websockets =
        opt_bool_at path raw "supports_websockets"
      in
      let* supports_standalone_web_search =
        opt_bool_at path raw "supports_standalone_web_search"
      in
      let credential_export_at cpath cfg =
        (* CredentialExportConfig: command required; present-field
           errors beat missing-required (round 26) *)
        let* _ = opt_string_at cpath cfg "command" in
        let* _ = opt_string_list_at cpath cfg "args" in
        let* () =
          match T.get "timeout_ms" cfg with
          | None -> Ok ()
          | Some (T.Integer i) ->
              if i <= 0L then
                err (cpath @ [ "timeout_ms" ])
                  (Printf.sprintf
                     "invalid value: integer `%Ld`, expected a \
                      nonzero u64"
                     i)
              else Ok ()
          | Some v ->
              invalid_type (cpath @ [ "timeout_ms" ]) v "a nonzero u64"
        in
        if T.get "command" cfg = None then
          err cpath "missing field `command`"
        else Ok ()
      in
      let* () =
        match T.get "auth" raw with
        | None -> Ok ()
        | Some (T.Table _ as auth) ->
            let apath = path @ [ "auth" ] in
            let* _ = opt_string_at apath auth "command" in
            let* _ = opt_string_list_at apath auth "args" in
            let* () =
              match T.get "timeout_ms" auth with
              | None -> Ok ()
              | Some (T.Integer i) ->
                  if i <= 0L then
                    err (apath @ [ "timeout_ms" ])
                      (Printf.sprintf
                         "invalid value: integer `%Ld`, expected a \
                          nonzero u64"
                         i)
                  else Ok ()
              | Some v ->
                  invalid_type (apath @ [ "timeout_ms" ]) v
                    "a nonzero u64"
            in
            let* _ =
              opt_int_at ~expected:"u64" apath auth
                "refresh_interval_ms"
            in
            let* () =
              match T.get "cwd" auth with
              | None -> Ok ()
              | Some (T.String _) | Some (T.Datetime _) -> Ok ()
              | Some v -> invalid_type (apath @ [ "cwd" ]) v "path string"
            in
            if T.get "command" auth = None then
              err apath "missing field `command`"
            else Ok ()
        | Some v ->
            invalid_type (path @ [ "auth" ]) v
              "struct ModelProviderAuthInfo"
      in
      let* () =
        match T.get "aws" raw with
        | None -> Ok ()
        | Some (T.Table _ as aws) ->
            let wpath = path @ [ "aws" ] in
            let* _ = opt_string_at wpath aws "profile" in
            let* _ = opt_string_at wpath aws "region" in
            let sub_table key struct_name =
              match T.get key aws with
              | None -> Ok ()
              | Some (T.Table _ as cfg) ->
                  credential_export_at (wpath @ [ key ]) cfg
              | Some v ->
                  invalid_type (wpath @ [ key ]) v
                    ("struct " ^ struct_name)
            in
            let* () =
              sub_table "credential_export" "CredentialExportConfig"
            in
            sub_table "auth_refresh" "AwsAuthRefreshConfig"
        | Some v ->
            invalid_type (path @ [ "aws" ]) v
              "struct ModelProviderAwsAuthInfo"
      in
      let* () =
        (* Same untagged GatewayOAuthConfig check as the
           document-order pre-check above; kept so the tail decode
           also rejects a table matching neither variant. *)
        match T.get "gateway_oauth" raw with
        | None -> Ok ()
        | Some v -> gateway_oauth_check v
      in
      let* () =
        match T.get "capabilities" raw with
        | None -> Ok ()
        | Some (T.Table _ as caps) ->
            let cpath = path @ [ "capabilities" ] in
            let* _ = opt_bool_at cpath caps "cyber_access_programs" in
            let* _ = opt_bool_at cpath caps "external_web_access" in
            (match T.get "remote_compaction" caps with
             | None -> Ok ()
             | Some (T.String s) | Some (T.Datetime (s, _)) ->
                 if List.mem s [ "unsupported"; "v2" ] then Ok ()
                 else
                   unknown_variant (cpath @ [ "remote_compaction" ]) s
                     [ "unsupported"; "v2" ]
             | Some v ->
                 invalid_type (cpath @ [ "remote_compaction" ]) v
                   "enum RemoteCompactionSupport")
        | Some v ->
            invalid_type (path @ [ "capabilities" ]) v
              "struct ModelProviderCapabilities"
      in
      Ok
        {
          id;
          name = Option.value name ~default:"";
          base_url;
          model_catalog_url;
          usage_url;
          env_key;
          env_key_instructions;
          experimental_bearer_token;
          auth = T.get "auth" raw;
          gateway_oauth = T.get "gateway_oauth" raw;
          aws = T.get "aws" raw;
          project_id;
          location;
          credential_file;
          wire_api = Option.value wire_api ~default:"responses";
          capabilities = T.get "capabilities" raw;
          query_params;
          http_headers;
          env_http_headers;
          request_max_retries;
          stream_max_retries;
          stream_idle_timeout_ms;
          websocket_connect_timeout_ms;
          requires_openai_auth =
            Option.value requires_openai_auth ~default:false;
          supports_websockets =
            Option.value supports_websockets ~default:false;
          supports_standalone_web_search =
            Option.value supports_standalone_web_search ~default:false;
          raw;
        }
  | v -> invalid_type path v "struct ModelProviderInfo"

let decode_map root key decode_one =
  match T.get key root with
  | None -> Ok []
  | Some (T.Table entries) ->
      (* HashMap map: every sighting decodes, last wins *)
      let rec go acc = function
        | [] -> Ok (List.map snd acc)
        | (name, v) :: rest ->
            let* decoded = decode_one name v in
            let acc =
              if List.mem_assoc name acc then
                List.map
                  (fun (n, d) -> if n = name then (name, decoded) else (n, d))
                  acc
              else acc @ [ (name, decoded) ]
            in
            go acc rest
      in
      go [] entries
  | Some v -> invalid_type [ key ] v "a map"

(* deserialize_model_providers + validate_model_providers
   (config_toml.rs): after the map decodes, reserved built-in IDs
   are rejected (amazon-bedrock/-runtime and gcp may be
   overridden; openai only via model_catalog_url), then each
   provider's aws placement and non-empty name are checked.
   Errors report the model_providers path. *)
let decode_model_providers root =
  let* providers = decode_map root "model_providers" decode_model_provider in
  let entries =
    match T.get "model_providers" root with
    | Some (T.Table entries) -> entries
    | _ -> []
  in
  let raw_of id = List.assoc_opt id (List.rev entries) in
  let has_field id field =
    match raw_of id with
    | Some (T.Table fields) -> List.mem_assoc field fields
    | _ -> false
  in
  let conflicts =
    providers
    |> List.filter_map (fun (p : model_provider_info) ->
           match p.id with
           | "amazon-bedrock" | "amazon-bedrock-runtime" | "gcp" -> None
           | "openai" ->
               let overridden =
                 match raw_of "openai" with
                 | Some (T.Table fields) ->
                     List.exists
                       (fun (k, _) -> k <> "model_catalog_url")
                       fields
                 | _ -> false
               in
               if overridden then Some "`openai`" else None
           | "ollama" | "lmstudio" -> Some (Printf.sprintf "`%s`" p.id)
           | _ -> None)
    |> List.sort String.compare
  in
  if conflicts <> [] then
    err [ "model_providers" ]
      (Printf.sprintf
         "model_providers contains reserved built-in provider IDs: %s. \
          Built-in providers cannot be overridden. Rename your custom \
          provider (for example, `openai-custom`)."
         (String.concat ", " conflicts))
  else
    let string_field id field =
      match raw_of id with
      | Some (T.Table fields) -> (
          match List.assoc_opt field fields with
          | Some (T.String s) -> Some s
          | _ -> None)
      | _ -> None
    in
    let rec check = function
      | [] -> Ok providers
      | (p : model_provider_info) :: rest ->
          let bedrock =
            p.id = "amazon-bedrock" || p.id = "amazon-bedrock-runtime"
          in
          (* validate_bedrock_override: only base_url/auth/
             http_headers/aws.* may be customized *)
          let bedrock_unsupported =
            bedrock
            &&
            match raw_of p.id with
            | Some (T.Table fields) ->
                List.exists
                  (fun (k, _) ->
                    not
                      (List.mem k
                         [ "base_url"; "auth"; "http_headers"; "aws" ]))
                  fields
            | _ -> false
          in
          if bedrock_unsupported then
            err [ "model_providers" ]
              (Printf.sprintf
                 "model_providers.%s only supports changing \
                  `base_url`, `auth`, `http_headers`, `aws.profile`, \
                  `aws.region`, `aws.credential_export`, and \
                  `aws.auth_refresh`; other non-default provider \
                  fields are not supported"
                 p.id)
          else if (not bedrock) && has_field p.id "aws" then
            err [ "model_providers" ]
              (Printf.sprintf
                 "model_providers.%s: provider aws is only supported \
                  for `amazon-bedrock` or `amazon-bedrock-runtime`"
                 p.id)
          else if
            (not bedrock) && p.id <> "gcp" && p.id <> "openai"
            && String.trim p.name = ""
          then
            err [ "model_providers" ]
              (Printf.sprintf
                 "model_providers.%s: provider name must not be empty"
                 p.id)
          else if
            p.id = "gcp"
            &&
            match string_field p.id "credential_file" with
            | Some path -> Filename.is_relative path
            | None -> false
          then
            err [ "model_providers" ]
              (Printf.sprintf
                 "model_providers.%s: provider credential_file must \
                  be an absolute path"
                 p.id)
          else
            (* ModelProviderInfo::validate auth arm *)
            let auth_command =
              match raw_of p.id with
              | Some (T.Table fields) -> (
                  match List.assoc_opt "auth" fields with
                  | Some (T.Table auth) -> (
                      match List.assoc_opt "command" auth with
                      | Some (T.String s) -> Some s
                      | _ -> Some "")
                  | _ -> None)
              | _ -> None
            in
            (match auth_command with
             | Some command when String.trim command = "" ->
                 err [ "model_providers" ]
                   (Printf.sprintf
                      "model_providers.%s: provider auth.command must \
                       not be empty"
                      p.id)
             | Some _ ->
                 let conflicts =
                   List.filter_map
                     (fun (field, present) ->
                       if present then Some field else None)
                     [
                       ("env_key", has_field p.id "env_key");
                       ( "experimental_bearer_token",
                         has_field p.id "experimental_bearer_token" );
                       ( "requires_openai_auth",
                         match raw_of p.id with
                         | Some (T.Table fields) ->
                             List.assoc_opt "requires_openai_auth" fields
                             = Some (T.Boolean true)
                         | _ -> false );
                     ]
                 in
                 if conflicts = [] then check rest
                 else
                   err [ "model_providers" ]
                     (Printf.sprintf
                        "model_providers.%s: provider auth cannot be \
                         combined with %s"
                        p.id (String.concat ", " conflicts))
             | None -> check rest)
    in
    check providers

let decode_sandbox_workspace_write root =
  match T.get "sandbox_workspace_write" root with
  | None -> Ok None
  | Some (T.Table entries as t) ->
      (* A duplicate known field is a duplicate-field error
         before its second value decodes (round 81; the first
         sighting used to win silently).  Unknown keys are
         ignored even repeated. *)
      let rec check_seen seen = function
        | [] -> Ok ()
        | (k, v) :: rest -> (
            let one = T.Table [ (k, v) ] in
            match k with
            | "writable_roots" | "network_access"
            | "exclude_tmpdir_env_var" | "exclude_slash_tmp" ->
                if List.mem k seen then
                  err [ "sandbox_workspace_write" ]
                    (Printf.sprintf "duplicate field `%s`" k)
                else
                  let* () =
                    if k = "writable_roots" then
                      ignore_decoded
                        (opt_path_list_at [ "sandbox_workspace_write" ]
                           one k)
                    else
                      ignore_decoded
                        (opt_bool_at [ "sandbox_workspace_write" ] one k)
                  in
                  check_seen (k :: seen) rest
            | _ -> check_seen seen rest)
      in
      let* () = check_seen [] entries in
      let* writable_roots = opt_path_list_at [ "sandbox_workspace_write" ] t "writable_roots" in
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

let decode_history root =
  match T.get "history" root with
  | None -> Ok None
  | Some (T.Table entries as t) ->
      (* HistoryPersistence is a derive enum (round 72): a
         non-string is "expected enum HistoryPersistence", not
         the unit-variant wording, and a datetime deserializes
         as its string spelling.  A duplicate known field is a
         duplicate-field error at the history path, raised
         before its second value decodes (round 72; the first
         sighting used to win silently). *)
      let check_persistence v =
        match v with
        | T.String ("save-all" | "none") -> Ok ()
        | T.String s | T.Datetime (s, _) ->
            unknown_variant [ "history"; "persistence" ] s
              [ "save-all"; "none" ]
        | _ ->
            invalid_type [ "history"; "persistence" ] v
              "enum HistoryPersistence"
      in
      let rec go seen = function
        | [] -> Ok ()
        | (k, v) :: rest -> (
            match k with
            | "persistence" | "max_bytes" ->
                if List.mem k seen then
                  err [ "history" ]
                    (Printf.sprintf "duplicate field `%s`" k)
                else
                  let* () =
                    if k = "persistence" then check_persistence v
                    else
                      ignore_decoded
                        (opt_int_at ~expected:"usize" [ "history" ]
                           (T.Table [ (k, v) ]) k)
                  in
                  go (k :: seen) rest
            | _ -> go seen rest)
      in
      let* () = go [] entries in
      let* persistence =
        match T.get "persistence" t with
        | None -> Ok Save_all
        | Some (T.String "save-all") -> Ok Save_all
        | Some (T.String "none") -> Ok History_none
        | Some v -> (
            match check_persistence v with
            | Ok () -> Ok Save_all
            | Error _ as e -> e)
      in
      let* max_bytes = opt_int_at ~expected:"usize" [ "history" ] t "max_bytes" in
      Ok (Some { persistence; max_bytes })
  | Some v -> invalid_type [ "history" ] v "struct History"

(* projects is HashMap<String, ProjectConfig> (round 79):
   every sighting of a project path decodes in document order
   and the last wins; inside ProjectConfig a duplicated
   trust_level is a duplicate-field error before its second
   value decodes (previously first-wins silent), a non-string
   trust_level is the TrustLevel derive wording (previously
   "wanted string or table") and a datetime spelling is an
   unknown variant.  Unknown ProjectConfig keys are ignored
   (schemars-only deny upstream). *)
let decode_projects root =
  match T.get "projects" root with
  | None -> Ok []
  | Some (T.Table ps) ->
      let decode_project path entries =
        let rec go seen trust_level = function
          | [] -> Ok { trust_level }
          | ("trust_level", v) :: rest ->
              if seen then
                err [ "projects"; path ] "duplicate field `trust_level`"
              else (
                match v with
                | T.String s | T.Datetime (s, _) -> (
                    match trust_level_of_string s with
                    | Some t -> go true (Some t) rest
                    | None ->
                        unknown_variant
                          [ "projects"; path; "trust_level" ]
                          s [ "trusted"; "untrusted" ])
                | _ ->
                    invalid_type
                      [ "projects"; path; "trust_level" ]
                      v "enum TrustLevel")
          | _ :: rest -> go seen trust_level rest
        in
        go false None entries
      in
      let rec go acc = function
        | [] -> Ok acc
        | (path, T.Table pc) :: rest -> (
            match decode_project path pc with
            | Ok project ->
                go
                  (List.filter (fun (p, _) -> p <> path) acc
                  @ [ (path, project) ])
                  rest
            | Error _ as e -> e)
        | (path, v) :: _ ->
            invalid_type [ "projects"; path ] v "struct ProjectConfig"
      in
      go [] ps
  | Some v -> invalid_type [ "projects" ] v "a map"

let decode_features root =
  (* FeaturesToml (features/src/lib.rs): structured keys take
     a bool or a config table (untagged FeatureToml<T> over
     features/src/feature_configs.rs + runtime_auth.rs, every
     struct deny_unknown_fields); a table that fails the
     struct decode (unknown field, wrong type, missing
     required, bad enum spelling, out-of-range integer)
     matches neither untagged arm, so the error is the
     untagged-enum wording at features.<key>.  The guardian
     custom deserializers run after a successful struct
     decode and surface their own wording at the same path.
     Every other key, known or unknown, flattens into
     BTreeMap<String, bool>, so a non-bool value fails with
     the path stopping at `features`.  tool_registry is a
     plain struct table (serde wording, full path). *)
  let bool_f = `Bool in
  let str_f = `Str in
  let i64_f = `Int (None, None) in
  let u64_f = `Int (Some 0L, None) in
  let usize_f = u64_f in
  let u8_f = `Int (Some 0L, Some 255L) in
  let nonzero_usize_f = `Int (Some 1L, None) in
  let nonzero_u32_f = `Int (Some 1L, Some 4294967295L) in
  let f64_f = `Float in
  let str_list_f = `List `Str in
  let i64_list_f = `List (`Int (None, None)) in
  let enum_f variants = `Enum variants in
  (* (key, [(field, kind, required)]); nested tables are
     `Struct fields, string maps `Map kind.  Field tables
     copy-carried from Codex_config_feature_configs census
     (later in dune order, cannot be referenced here). *)
  let remote_board =
    [
      ("url", str_f, true);
      ("bearer_token", str_f, false);
      ("bearer_token_env_var", str_f, false);
    ]
  in
  let guardian_transcript =
    [
      ( "sources",
        `List (enum_f [ "tool_calls"; "tool_outputs"; "reasoning" ]),
        false );
      ("include_images", bool_f, false);
      ("max_message_entry_tokens", usize_f, false);
      ("max_tool_entry_tokens", usize_f, false);
      ("max_message_transcript_tokens", usize_f, false);
      ("max_tool_transcript_tokens", usize_f, false);
      ("max_recent_non_user_entries", usize_f, false);
    ]
  in
  let guardian_review_scope =
    [
      ("computer_use_only", bool_f, false);
      ("sandboxed_exec_commands", bool_f, false);
    ]
  in
  let guardian_elastic_section =
    [
      ("nested_tool_names", str_list_f, false);
      ("min_total_section_tokens", usize_f, true);
      ("max_section_entry_tokens", usize_f, true);
      ("max_total_section_tokens", usize_f, false);
    ]
  in
  let credential_provider =
    [
      ("env", str_list_f, false);
      ("patterns", str_list_f, false);
      ("url_prefixes", str_list_f, false);
      ("url_prefix_from_env", str_f, false);
      ( "auth",
        `List (enum_f [ "bearer"; "token"; "basic"; "header" ]),
        false );
      ("header", str_f, false);
      ("prefix", str_f, false);
    ]
  in
  let structured =
    [
      ( "code_mode",
        [
          ("enabled", bool_f, false);
          ("default_exec_yield_time_ms", u64_f, false);
          ("experimental_show_cell_overhead", bool_f, false);
          ("tool_input_schema_max_bytes", nonzero_usize_f, false);
          ("excluded_tool_namespaces", str_list_f, false);
          ("direct_only_tool_namespaces", str_list_f, false);
        ] );
      ( "code_mode_host",
        [
          ("enabled", bool_f, false);
          ("disable_in_process_fallback", bool_f, false);
        ] );
      ( "non_prefixed_mcp_tool_names",
        [ ("enabled", bool_f, false); ("server_names", str_list_f, false) ]
      );
      ( "guardianv2",
        [
          ("async_elastic_budgeting", bool_f, false);
          ( "async_elastic_sections",
            `Map (`Struct guardian_elastic_section),
            false );
          ("sync_elastic_budgeting", bool_f, false);
          ( "sync_elastic_sections",
            `Map (`Struct guardian_elastic_section),
            false );
          ("transcript_mode", enum_f [ "line"; "json" ], false);
          ( "async_classifier_mode",
            enum_f [ "snapshot"; "conversation" ],
            false );
          ("async_classifier_conversation_token_limit", usize_f, false);
          ("enabled", bool_f, false);
          ("free_guardian", bool_f, false);
          ("thread_context", bool_f, false);
          ("persist_scores", bool_f, false);
          ("classifier_instructions", str_f, false);
          ("review_threshold", f64_f, false);
          ("max_tool_call_lag", usize_f, false);
          (* ReasoningEffort: known spellings + Custom(String) *)
          ("reasoning_effort", str_f, false);
          ("max_action_tokens", usize_f, false);
          ("max_classifier_instruction_tokens", usize_f, false);
          ("reuse_parent_compaction", bool_f, false);
          ("max_parent_compaction_tokens", usize_f, false);
          ("review_scope", `Struct guardian_review_scope, false);
          ("transcript", `Struct guardian_transcript, false);
        ] );
      ( "guardianv3",
        [
          ("shadow_board_limit_mib", nonzero_u32_f, false);
          ("message_board_in_memory", bool_f, false);
          ("enabled", bool_f, false);
          ("shadow_enabled", bool_f, false);
          ( "housekeeper",
            `Struct
              [
                ("routing_instructions", str_f, false);
                (* adjacently tagged {mode, limit} *)
                ("batch_limit", `Batch_limit, false);
                ("batch_timeout_ms", nonzero_u32_f, false);
              ],
            false );
          ( "reviewer",
            `Struct [ ("retrieval_instructions", str_f, false) ],
            false );
          ("max_instruction_tokens", usize_f, false);
          ( "shadow_variant_split",
            `Struct
              [ ("dedicated_turn", u8_f, true); ("persistent", u8_f, true) ],
            false );
        ] );
      ( "multi_agent_v2",
        [
          ("enabled", bool_f, false);
          ("max_concurrent_threads_per_session", usize_f, false);
          ("min_wait_timeout_ms", i64_f, false);
          ("max_wait_timeout_ms", i64_f, false);
          ("default_wait_timeout_ms", i64_f, false);
          ("usage_hint_enabled", bool_f, false);
          ("usage_hint_text", str_f, false);
          ("root_agent_usage_hint_text", str_f, false);
          ("subagent_usage_hint_text", str_f, false);
          ("subagent_developer_instructions", str_f, false);
          ("preserve_fork_prefix", bool_f, false);
          ("multi_agent_mode_hint_text", str_f, false);
          ("tool_namespace", str_f, false);
          ("hide_spawn_agent_metadata", bool_f, false);
          ("expose_spawn_agent_environment_ids", bool_f, false);
          ("expose_spawn_agent_model_overrides", bool_f, false);
          ("expose_spawn_agent_service_tier", bool_f, false);
          ("wait_agent_enabled", bool_f, false);
          ("interrupt_at_item_boundary", bool_f, false);
          ("disable_native_tools", bool_f, false);
          ("disable_direct_message", bool_f, false);
          ("message_board_in_memory", bool_f, false);
          ("message_board_remote", `Struct remote_board, false);
          ("non_code_mode_only", bool_f, false);
        ] );
      ( "token_budget",
        [
          ("enabled", bool_f, false);
          ("use_history_notes_extension", bool_f, false);
          ("context_window_as_tool_output", bool_f, false);
          ("reminder_threshold_tokens", i64_f, false);
          ("reminder_message_template", str_f, false);
          ("guidance_message", str_f, false);
          ("auto_compact_fallback_prompt", str_f, false);
          ("auto_compact_fallback_buffer_tokens", i64_f, false);
        ] );
      ( "async_compaction",
        [
          ("enabled", bool_f, false);
          ("model_async_compact_threshold_percent", u8_f, false);
        ] );
      ("context_management", [ ("experimental_mode", bool_f, false) ]);
      ( "rollout_budget",
        [
          ("enforce_limit", bool_f, false);
          ("enabled", bool_f, false);
          ("limit_tokens", i64_f, false);
          ("limit_budget", f64_f, false);
          ("reminder_at_context_start", bool_f, false);
          ("reminder_at_remaining_tokens", i64_list_f, false);
          ("sampling_token_weight", f64_f, false);
          ("prefill_token_weight", f64_f, false);
        ] );
      ( "current_time_reminder",
        [
          ("enabled", bool_f, false);
          ("reminder_interval_seconds", u64_f, false);
          ("clock_source", enum_f [ "system"; "external" ], false);
          ( "delivery_mode",
            enum_f [ "any_inference"; "after_user_or_tool_output" ],
            false );
          ("sleep_tool", bool_f, false);
        ] );
      ( "send_message_to_user_async",
        [
          ("root_agent", bool_f, false);
          ("subagents", bool_f, false);
          ("direct_only", bool_f, false);
        ] );
      ( "sleep_tool",
        [
          ("enabled", bool_f, false);
          ("mode", enum_f [ "model_driven"; "always_on" ], false);
        ] );
      ( "runtime_agent_instances",
        [
          ("enabled", bool_f, false);
          ("mode", enum_f [ "dual_header"; "assertion_only" ], false);
        ] );
      ( "apps_mcp_path_override",
        [ ("enabled", bool_f, false); ("path", str_f, false) ] );
      ( "network_proxy",
        [
          ("enabled", bool_f, false);
          ("proxy_url", str_f, false);
          ("enable_socks5", bool_f, false);
          ("transparent_tcp", bool_f, false);
          ("socks_url", str_f, false);
          ("enable_socks5_udp", bool_f, false);
          ("allow_upstream_proxy", bool_f, false);
          ("dangerously_allow_non_loopback_proxy", bool_f, false);
          ("dangerously_allow_all_unix_sockets", bool_f, false);
          ("mode", enum_f [ "limited"; "full" ], false);
          ("domains", `Map (enum_f [ "allow"; "deny" ]), false);
          ("unix_sockets", `Map (enum_f [ "allow"; "deny" ]), false);
          ("allow_local_binding", bool_f, false);
          ("credential_broker", bool_f, false);
          ("credentials", `Map (`Struct credential_provider), false);
        ] );
    ]
  in
  let rec kind_ok kind value =
    match (kind, value) with
    | `Bool, T.Boolean _ -> true
    | `Str, (T.String _ | T.Datetime _) -> true
    | `Int (lo, hi), T.Integer i ->
        (match lo with None -> true | Some lo -> i >= lo)
        && (match hi with None -> true | Some hi -> i <= hi)
    | `Float, (T.Float _ | T.Integer _) -> true
    | `Enum variants, T.String s -> List.mem s variants
    | `List inner, T.Array xs -> List.for_all (kind_ok inner) xs
    | `Struct fields, T.Table entries -> struct_ok fields entries
    | `Struct fields, T.Array items -> struct_seq_ok fields items
    | `Map inner, T.Table entries ->
        List.for_all (fun (_, v) -> kind_ok inner v) entries
    | `Batch_limit, T.Table entries ->
        (* GuardianV3HousekeeperBatchLimit: adjacently tagged
           {mode = "tokens"|"messages", limit = NonZeroU32},
           deny_unknown_fields, both keys required *)
        List.length entries = 2
        && (match List.assoc_opt "mode" entries with
           | Some (T.String ("tokens" | "messages")) -> true
           | _ -> false)
        && (match List.assoc_opt "limit" entries with
           | Some v -> kind_ok nonzero_u32_f v
           | None -> false)
    | _ -> false
  and struct_ok fields entries =
    (* deny_unknown_fields struct visitor (round 87): a
       duplicated known field fails the struct decode just as
       an unknown key does, so the untagged FeatureToml arm
       does not match; previously every sighting was checked
       and extraction kept the first, so a second
       enabled / dangerously_allow_* sighting was silently
       dropped.  Map entries below keep last-wins with every
       sighting decoded. *)
    let rec go seen = function
      | [] -> true
      | (k, v) :: rest -> (
          match
            List.find_opt (fun (name, _, _) -> name = k) fields
          with
          | Some (_, kind, _) ->
              (not (List.mem k seen)) && kind_ok kind v
              && go (k :: seen) rest
          | None -> false)
    in
    go [] entries
    && List.for_all
         (fun (name, _, required) ->
           (not required) || List.mem_assoc name entries)
         fields
  (* serde struct seq form: fields in declaration
     order (the field tables above are declaration
     order), trailing Option fields may be omitted, a
     required field must be present positionally, and
     an over-long seq does not match.  Previously a
     positional form (guardianv3 = [512, true, true,
     false, {}, {}, 1]) was rejected outright. *)
  and struct_seq_ok fields items =
    List.length items <= List.length fields
    && List.for_all2
         (fun (_, kind, _) value -> kind_ok kind value)
         (List.filteri (fun i _ -> i < List.length items) fields)
         items
    && List.for_all
         (fun (i, (_, _, required)) ->
           (not required) || i < List.length items)
         (List.mapi (fun i field -> (i, field)) fields)
  in
  let seq_entries fields items =
    List.map2
      (fun (name, _, _) value -> (name, value))
      (List.filteri (fun i _ -> i < List.length items) fields)
      (List.filteri (fun i _ -> i < List.length fields) items)
  in
  let int_field entries name =
    match List.assoc_opt name entries with
    | Some (T.Integer i) -> Some i
    | _ -> None
  in
  let float_field entries name =
    match List.assoc_opt name entries with
    | Some (T.Float f) -> Some f
    | Some (T.Integer i) -> Some (Int64.to_float i)
    | _ -> None
  in
  (* deserialize_guardian_v2_feature bounds, upstream order *)
  let guardian_v2_custom entries =
    let transcript =
      match List.assoc_opt "transcript" entries with
      | Some (T.Table t) -> t
      | Some (T.Array items) -> seq_entries guardian_transcript items
      | _ -> []
    in
    let threshold = float_field entries "review_threshold" in
    if
      match threshold with
      | Some t -> not (Float.is_finite t) || t < 0.0 || t > 1.0
      | None -> false
    then
      Some "Guardian v2 review_threshold must be between 0.0 and 1.0"
    else if
      int_field entries "async_classifier_conversation_token_limit"
      = Some 0L
    then
      Some
        "Guardian v2 async_classifier_conversation_token_limit must \
         be positive"
    else
      let bounded =
        [
          ("max_action_tokens", int_field entries "max_action_tokens");
          ( "max_classifier_instruction_tokens",
            int_field entries "max_classifier_instruction_tokens" );
          ( "max_parent_compaction_tokens",
            int_field entries "max_parent_compaction_tokens" );
          ( "transcript max_message_entry_tokens",
            int_field transcript "max_message_entry_tokens" );
          ( "transcript max_tool_entry_tokens",
            int_field transcript "max_tool_entry_tokens" );
          ( "transcript max_message_transcript_tokens",
            int_field transcript "max_message_transcript_tokens" );
          ( "transcript max_tool_transcript_tokens",
            int_field transcript "max_tool_transcript_tokens" );
        ]
      in
      match
        List.find_opt
          (fun (_, tokens) ->
            match tokens with
            | Some t -> t < 100L || t > 100000L
            | None -> false)
          bounded
      with
      | Some (field, _) ->
          Some
            (Printf.sprintf
               "Guardian v2 %s must be between 100 and 100000 tokens"
               field)
      | None ->
          if
            int_field transcript "max_recent_non_user_entries" = Some 0L
          then
            Some
              "Guardian v2 transcript max_recent_non_user_entries \
               must be positive"
          else
            let exceeds entry total =
              match (int_field transcript entry, int_field transcript total)
              with
              | Some e, Some t -> e > t
              | _ -> false
            in
            if
              exceeds "max_message_entry_tokens"
                "max_message_transcript_tokens"
            then
              Some
                "Guardian v2 transcript max_message_entry_tokens must \
                 not exceed max_message_transcript_tokens"
            else if
              exceeds "max_tool_entry_tokens"
                "max_tool_transcript_tokens"
            then
              Some
                "Guardian v2 transcript max_tool_entry_tokens must not \
                 exceed max_tool_transcript_tokens"
            else None
  in
  (* deserialize_guardian_v3_feature split sum (u8 checked_add) *)
  let guardian_v3_custom entries =
    match List.assoc_opt "shadow_variant_split" entries with
    | Some (T.Array items) ->
        let split =
          seq_entries
            [ ("dedicated_turn", u8_f, true); ("persistent", u8_f, true) ]
            items
        in
        (match
           ( int_field split "dedicated_turn",
             int_field split "persistent" )
         with
        | Some d, Some p ->
            let sum = Int64.add d p in
            if sum > 255L || sum <> 100L then
              Some
                "features.guardianv3.shadow_variant_split percentages \
                 must sum to 100"
            else None
        | _ -> None)
    | Some (T.Table split) -> (
        match
          ( int_field split "dedicated_turn",
            int_field split "persistent" )
        with
        | Some d, Some p ->
            let sum = Int64.add d p in
            if sum > 255L || sum <> 100L then
              Some
                "features.guardianv3.shadow_variant_split percentages \
                 must sum to 100"
            else None
        | _ -> None)
    | _ -> None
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
                | T.Array items ->
                    (* positional seq form of the two
                       Option<bool> fields *)
                    if
                      List.length items <= 2
                      && List.for_all
                           (function T.Boolean _ -> true | _ -> false)
                           items
                    then Ok ()
                    else
                      invalid_type
                        [ "features"; "tool_registry" ]
                        v "struct ToolRegistryConfigToml"
                | T.Table entries ->
                    let fields =
                      [
                        "error_on_tool_collisions";
                        "turn_metadata_includes_tool_info";
                      ]
                    in
                    (* duplicate known field is duplicate-field
                       before its second value decodes (round
                       87; previously checked twice, first
                       sighting kept) *)
                    let rec check seen = function
                      | [] -> Ok ()
                      | (name, value) :: tail ->
                          if not (List.mem name fields) then
                            err
                              [ "features"; "tool_registry" ]
                              (Printf.sprintf
                                 "unknown field `%s`, expected \
                                  `error_on_tool_collisions` or \
                                  `turn_metadata_includes_tool_info`"
                                 name)
                          else if List.mem name seen then
                            err
                              [ "features"; "tool_registry" ]
                              (Printf.sprintf
                                 "duplicate field `%s`" name)
                          else
                            match value with
                            | T.Boolean _ -> check (name :: seen) tail
                            | _ ->
                                invalid_type
                                  [ "features"; "tool_registry"; name ]
                                  value "a boolean"
                    in
                    check [] entries
                | _ ->
                    invalid_type
                      [ "features"; "tool_registry" ]
                      v "struct ToolRegistryConfigToml"
              else
                match List.assoc_opt k structured with
                | Some fields -> (
                    match v with
                    | T.Boolean _ -> Ok ()
                    | (T.Table _ | T.Array _) as value ->
                        (* table form, or positional seq form
                           normalized to declaration-order
                           entries so the guardian custom
                           bounds run on both (no fail-open) *)
                        let entries, shape_ok =
                          match value with
                          | T.Table entries ->
                              (entries, struct_ok fields entries)
                          | T.Array items ->
                              ( seq_entries fields items,
                                struct_seq_ok fields items )
                          | _ -> ([], false)
                        in
                        if not shape_ok then
                          err [ "features"; k ]
                            "data did not match any variant of \
                             untagged enum FeatureToml"
                        else
                          let custom =
                            if k = "guardianv2" then
                              guardian_v2_custom entries
                            else if k = "guardianv3" then
                              guardian_v3_custom entries
                            else None
                          in
                          (match custom with
                          | Some message -> err [ "features"; k ] message
                          | None -> Ok ())
                    | _ ->
                        err [ "features"; k ]
                          "data did not match any variant of untagged \
                           enum FeatureToml")
                | None -> (
                    match v with
                    | T.Boolean _ -> Ok ()
                    | _ -> invalid_type [ "features"; k ] v "a boolean")
            in
            go rest
      in
      (* FeaturesToml.entries is #[serde(flatten)]: direct
         fields (tool_registry + structured keys) deserialize
         in document order first, the flattened bool toggles
         are buffered and checked after, in document order
         among themselves (round 28).  A duplicated direct
         field is duplicate-field at the features path before
         its second value decodes (round 87; previously both
         sightings were checked and extraction kept the
         first); an ill-typed or custom-rejected first
         sighting errors first.  Flattened toggles are a
         BTreeMap: every sighting decodes, last wins. *)
      let is_direct k =
        k = "tool_registry" || List.mem_assoc k structured
      in
      let rec go_direct seen = function
        | [] -> Ok ()
        | (k, v) :: rest ->
            if List.mem k seen then
              err [ "features" ]
                (Printf.sprintf "duplicate field `%s`" k)
            else
              let* _ = go [ (k, v) ] in
              go_direct (k :: seen) rest
      in
      let* () =
        go_direct [] (List.filter (fun (k, _) -> is_direct k) fs)
      in
      let* _ = go (List.filter (fun (k, _) -> not (is_direct k)) fs) in
      Ok fs
  | Some v -> invalid_type [ "features" ] v "struct FeaturesToml"

let decode_shell_environment_policy root =
  match T.get "shell_environment_policy" root with
  | None -> Ok empty_shell_environment_policy
  | Some (T.Table entries) ->
      (* ShellEnvironmentPolicyTomlRaw present fields decode in
         document order; unknown keys are ignored even repeated
         or ill-typed (schemars-only deny_unknown_fields), a
         duplicate known field errors before its second value
         decodes, and the custom mix/duplicate-case validation
         stays in the tail.  inherit and the filter values are
         derive enums (protocol config_types.rs), so a
         non-string is the "expected enum <Name>" wording
         (round 65; this decoder previously said unit-variant
         for inherit and "a string" for filter values, silently
         kept the first sighting of a duplicated known field,
         and reported an exact-duplicate filter key as a case
         duplicate).  filters is a BTreeMap (sorted, last
         sighting wins, every sighting decodes); set is a
         HashMap (last sighting wins, canonical sorted form). *)
      let prefix = [ "shell_environment_policy" ] in
      let string_of = function
        | T.String s -> Some s
        | T.Datetime (s, _) -> Some s
        | _ -> None
      in
      let string_list key = function
        | T.Array xs ->
            let rec go acc = function
              | [] -> Ok (List.rev acc)
              | x :: rest -> (
                  match string_of x with
                  | Some s -> go (s :: acc) rest
                  | None -> invalid_type (prefix @ [ key ]) x "a string")
            in
            go [] xs
        | v -> invalid_type (prefix @ [ key ]) v "a sequence"
      in
      let bool_value key = function
        | T.Boolean b -> Ok b
        | v -> invalid_type (prefix @ [ key ]) v "a boolean"
      in
      let dedupe_sorted entries =
        List.sort
          (fun (a, _) (b, _) -> String.compare a b)
          (List.fold_left
             (fun acc (k, v) ->
               (k, v) :: List.filter (fun (ek, _) -> ek <> k) acc)
             [] entries)
      in
      let set_map = function
        | T.Table set_entries ->
            let rec go acc = function
              | [] -> Ok (dedupe_sorted (List.rev acc))
              | (k, v) :: rest -> (
                  match string_of v with
                  | Some s -> go ((k, s) :: acc) rest
                  | None ->
                      invalid_type (prefix @ [ "set"; k ]) v "a string")
            in
            go [] set_entries
        | v -> invalid_type (prefix @ [ "set" ]) v "a map"
      in
      let filters_map = function
        | T.Table filter_entries ->
            let rec go acc = function
              | [] -> Ok (dedupe_sorted (List.rev acc))
              | (pattern, v) :: rest -> (
                  match string_of v with
                  | Some (("include" | "exclude") as s) ->
                      go ((pattern, s) :: acc) rest
                  | Some s ->
                      unknown_variant
                        (prefix @ [ "filters"; pattern ])
                        s [ "include"; "exclude" ]
                  | None ->
                      invalid_type
                        (prefix @ [ "filters"; pattern ])
                        v "enum ShellEnvironmentPolicyFilter")
            in
            go [] filter_entries
        | v -> invalid_type (prefix @ [ "filters" ]) v "a map"
      in
      let known =
        [
          "inherit";
          "ignore_default_excludes";
          "exclude";
          "set";
          "include_only";
          "filters";
          "experimental_use_profile";
        ]
      in
      let rec go seen policy = function
        | [] -> Ok policy
        | (key, v) :: rest ->
            if not (List.mem key known) then go seen policy rest
            else if List.mem key seen then
              err prefix (Printf.sprintf "duplicate field `%s`" key)
            else
              let seen = key :: seen in
              let* policy =
                match key with
                | "inherit" -> (
                    match string_of v with
                    | Some "core" ->
                        Ok { policy with inherit_ = Some Inherit_core }
                    | Some "all" ->
                        Ok { policy with inherit_ = Some Inherit_all }
                    | Some "none" ->
                        Ok { policy with inherit_ = Some Inherit_none }
                    | Some s ->
                        unknown_variant (prefix @ [ key ]) s
                          [ "core"; "all"; "none" ]
                    | None ->
                        invalid_type (prefix @ [ key ]) v
                          "enum ShellEnvironmentPolicyInherit")
                | "ignore_default_excludes" ->
                    let* b = bool_value key v in
                    Ok { policy with ignore_default_excludes = Some b }
                | "experimental_use_profile" ->
                    let* b = bool_value key v in
                    Ok { policy with experimental_use_profile = Some b }
                | "exclude" ->
                    let* xs = string_list key v in
                    Ok { policy with exclude = Some xs }
                | "include_only" ->
                    let* xs = string_list key v in
                    Ok { policy with include_only = Some xs }
                | "set" ->
                    let* m = set_map v in
                    Ok { policy with set = Some m }
                | "filters" ->
                    let* m = filters_map v in
                    Ok { policy with filters = Some m }
                | _ -> Ok policy
              in
              go seen policy rest
      in
      let* policy = go [] empty_shell_environment_policy entries in
      let* () =
        match policy.filters with
        | None -> Ok ()
        | Some filters ->
            if policy.exclude <> None || policy.include_only <> None then
              err prefix
                "cannot mix `filters` with legacy `exclude` or \
                 `include_only`"
            else
              let rec check seen = function
                | [] -> Ok ()
                | (pattern, _) :: rest ->
                    let folded =
                      Codex_config_unicode.lowercase_string pattern
                    in
                    if List.mem folded seen then
                      err (prefix @ [ "filters" ])
                        (Printf.sprintf
                           "duplicate shell environment filter `%s` \
                            ignoring case"
                           pattern)
                    else check (folded :: seen) rest
              in
              check [] filters
      in
      Ok policy
  | Some v ->
      invalid_type [ "shell_environment_policy" ] v
        "struct ShellEnvironmentPolicyToml"

(* ---------- document-order field validation ----------
   Serde's TOML deserializer reports the first type error in
   document order, so decode pre-validates every ConfigToml field
   in entry order before the typed extraction below (which then
   cannot fail on a field this pass accepted).  Field types are
   transcribed from config_toml.rs / types.rs and the nested
   struct definitions named in each FTable/FMapOf; complex
   sub-tables (keymap contexts aside) are checked for table
   shape plus their scalar fields.  Unknown keys are ignored,
   matching serde without deny_unknown_fields. *)

type field_check =
  | FBool
  | FString
  | FPath
  | FInt of string
  | FNonZero of string
  | FFloat
  | FEnum of string list
  | FDeriveEnum of string * string list
  | FEnumAlias of string * string list * string list
  | FEnumAtParent of string list
  | FDeriveEnumAtParent of string * string list
  | FStringList
  | FPathList
  | FStringMap
  | FBoolMap
  | FIntMap of string
  | FNestedStringMap
  | FTable of string * (string * field_check) list
  | FRequiredTable of string * string * (string * field_check) list
  | FMapOf of string * (string * field_check) list
  | FFlattenMapOf of string * (string * field_check) list
  | FArrayOfTable of string
  | FAny
  | FMapAny
  | FNotifications
  | FOtelExporter
  | FWorkspaceIds
  | FMicrophoneChannels
  | FThreadStore
  | FKeymap
  | FConversationWidth
  | FMouseScrollSpeed
  | FStatusLineProvider
  | FTableReq of string * string list * (string * field_check) list
  | FArrayTableReq of string * string list * (string * field_check) list
  | FArrayTableDeny of string * string list * (string * field_check) list
  | FIntList of string
  | FStringListMap
  | FEnumMap of string list
  | FDeriveEnumMap of string * string list
  | FEnumList of string * string list
  | FStructMapOf of string * string * (string * field_check) list
  | FFlattenIntMap of string
  | FWebSearchTool
  | FHookEvents
  | FHooks
  | FReasoningEffort
  | FApproval
  | FFeatures
  | FMitm
  | FSecretSource
  | FTableDeny of string * string list * (string * field_check) list
  | FPermissionProfiles
  | FMapOfReq of string * string list * (string * field_check) list
  | FAgentsRoles of
      (string * field_check) list * (string * field_check) list
  | FApps of (string * field_check) list * (string * field_check) list
  | FPlugins of (string * field_check) list * (string * field_check) list
  | FTableFlattenKeys of string * string list * (string * field_check) list

let parent_path path =
  match List.rev path with _ :: rest -> List.rev rest | [] -> []

(* Serde field aliases in the ConfigToml struct tree
   (config_toml.rs AgentsToml / GhostSnapshotToml, types.rs
   MemoriesToml): the alias spelling deserializes into the
   canonical field, so an ill-typed alias value reports the
   canonical path, and alias + canonical in one table is a
   duplicate-field error (direct/strict decode; the loader's
   merged path normalizes the three key_aliases.rs spellings
   away before decoding, ghost_snapshot aliases are not
   key aliases and stay duplicate there too). *)
let serde_field_aliases =
  [
    ("max_threads", "max_concurrent_threads_per_session");
    ( "no_memories_if_mcp_or_web_search",
      "disable_on_external_context" );
    ( "ignore_untracked_files_over_bytes",
      "ignore_large_untracked_files" );
    ( "large_untracked_dir_warning_threshold",
      "ignore_large_untracked_dirs" );
    ("command_windows", "commandWindows");
  ]

let canonical_field_name fields key =
  match List.assoc_opt key serde_field_aliases with
  | Some canonical when List.mem_assoc canonical fields -> canonical
  | _ -> key

(* HookEventsToml (protocol hooks.rs): PascalCase renames only;
   snake_case and any other unknown keys are dropped by the
   flatten struct, never shape-checked. *)
let hook_event_names =
  [
    "PreModelRequest";
    "PostModelRequest";
    "PreToolUse";
    "PermissionRequest";
    "PostToolUse";
    "PreCompact";
    "PostCompact";
    "SessionStart";
    "SessionEnd";
    "UserPromptSubmit";
    "SubagentStart";
    "SubagentStop";
    "Stop";
    "Interrupt";
  ]

(* _default sightings of an FApps/FPlugins table, in document
   order: the first decodes, a second is duplicate-field before
   its value decodes (round 67). *)
let rec check_default_field path struct_name fields = function
  | [] -> Ok ()
  | ("_default", v) :: rest -> (
      match
        check_value (path @ [ "_default" ]) (FTable (struct_name, fields)) v
      with
      | Error _ as e -> e
      | Ok () ->
          if List.mem_assoc "_default" rest then
            err path "duplicate field `_default`"
          else Ok ())
  | _ :: rest -> check_default_field path struct_name fields rest

and check_value path check value =
  match (check, value) with
  | FAny, _ -> Ok ()
  | FSecretSource, T.Table [ ((("env_var" | "file") as _key), payload) ] -> (
      match payload with
      | T.String _ -> Ok ()
      | v -> invalid_type path v "a string")
  | FSecretSource, T.Table [ (key, _) ] ->
      unknown_variant path key [ "env_var"; "file" ]
  | FSecretSource, T.Table _ ->
      err path "expected map with a single key"
  | FSecretSource, v -> invalid_type path v "enum ProxySecretSource"
  | FMapAny, T.Table _ -> Ok ()
  | FMapAny, v -> invalid_type path v "a map"
  | FBool, T.Boolean _ -> Ok ()
  | FBool, v -> invalid_type path v "a boolean"
  | FString, (T.String _ | T.Datetime _) -> Ok ()
  | FString, v -> invalid_type path v "a string"
  | FPath, (T.String _ | T.Datetime _) -> Ok ()
  | FPath, v -> invalid_type path v "path string"
  | FInt expected, T.Integer i ->
      let unsigned =
        List.mem expected [ "u8"; "u16"; "u32"; "u64"; "usize" ]
      in
      let out_of_range =
        (unsigned && i < 0L)
        || (expected = "u8" && i > 255L)
        || (expected = "u16" && i > 65535L)
        || (expected = "u32" && i > 4294967295L)
        || (expected = "i32" && (i > 2147483647L || i < -2147483648L))
      in
      if out_of_range then
        err path
          (Printf.sprintf "invalid value: integer `%Ld`, expected %s" i
             expected)
      else Ok ()
  | FInt expected, v -> invalid_type path v expected
  | FNonZero expected, T.Integer i ->
      if i <= 0L then
        err path
          (Printf.sprintf
             "invalid value: integer `%Ld`, expected a nonzero %s" i
             expected)
      else Ok ()
  | FNonZero expected, v ->
      invalid_type path v ("a nonzero " ^ expected)
  | FFloat, (T.Float _ | T.Integer _) -> Ok ()
  | FFloat, v -> invalid_type path v "f64"
  | FMouseScrollSpeed, (T.Float _ | T.Integer _) ->
      let speed =
        match value with
        | T.Float f -> f
        | T.Integer i -> Int64.to_float i
        | _ -> 0.0
      in
      if (not (Float.is_finite speed)) || speed <= 0.0 then
        err path "tui.mouse_scroll_speed must be a finite positive number"
      else Ok ()
  | FMouseScrollSpeed, v -> invalid_type path v "f64"
  (* StatusLineSelection is #[serde(untagged)]
     Builtin(BuiltinStatusLine) / Mcp(StatusLineProviderId)
     (round 82): only "default" (or its datetime spelling)
     decodes the builtin arm and only a strict {server,
     tool} table -- StatusLineProviderId carries a real
     deny_unknown_fields, datetime spellings decode as
     strings -- decodes the provider arm; every other
     shape or inner failure is swallowed into the untagged
     wording.  Previously any string was accepted, a bad
     table was "struct StatusLineProviderSelection", and
     datetime server / tool spellings were rejected. *)
  | FStatusLineProvider, (T.String "default" | T.Datetime ("default", _))
    ->
      Ok ()
  | FStatusLineProvider, T.Table fields ->
      let rec go seen = function
        | [] -> List.mem "server" seen && List.mem "tool" seen
        | (k, v) :: rest ->
            (k = "server" || k = "tool")
            && (not (List.mem k seen))
            && (match v with T.String _ | T.Datetime _ -> true | _ -> false)
            && go (k :: seen) rest
      in
      if go [] fields then Ok ()
      else
        err path
          "data did not match any variant of untagged enum \
           StatusLineSelection"
  | FStatusLineProvider, _ ->
      err path
        "data did not match any variant of untagged enum \
         StatusLineSelection"
  | FEnum variants, T.String s ->
      if List.mem s variants then Ok ()
      else unknown_variant path s variants
  | FEnum _, _ -> invalid_unit_variant path
  (* derive enum (round 66): a non-string is the
     "expected enum <Name>" wording, not unit-variant; a
     datetime deserializes as its string spelling *)
  | FDeriveEnum (_name, variants), (T.String s | T.Datetime (s, _)) ->
      if List.mem s variants then Ok ()
      else unknown_variant path s variants
  | FDeriveEnum (name, _), v -> invalid_type path v ("enum " ^ name)
  (* derive enum with #[serde(alias)] (round 67): the alias
     spelling decodes, but unknown-variant wording lists only
     the canonical variants (ApprovalsReviewer
     guardian_subagent, round 63); a non-string is the derive
     "expected enum <Name>" wording and a datetime deserializes
     as its string spelling, as FDeriveEnum *)
  | FEnumAlias (_name, variants, aliases), (T.String s | T.Datetime (s, _))
    ->
      if List.mem s variants || List.mem s aliases then Ok ()
      else unknown_variant path s variants
  | FEnumAlias (name, _, _), v -> invalid_type path v ("enum " ^ name)
  | FEnumAtParent variants, v ->
      check_value (parent_path path) (FEnum variants) v
  (* derive enum flattened into the parent struct (round 75:
     TuiNotificationSettings notification_method /
     notification_condition): derive wording, parent path *)
  | FDeriveEnumAtParent (name, variants), v ->
      check_value (parent_path path) (FDeriveEnum (name, variants)) v
  | FStringList, T.Array xs -> check_string_elements path xs
  | FStringList, v -> invalid_type path v "a sequence"
  | FIntList expected, T.Array xs ->
      let rec go = function
        | [] -> Ok ()
        | x :: rest -> (
            match check_value path (FInt expected) x with
            | Ok () -> go rest
            | Error _ as e -> e)
      in
      go xs
  | FIntList _, v -> invalid_type path v "a sequence"
  | FStringListMap, T.Table entries ->
      check_map_values path entries (fun _k v ->
          check_value path FStringList v)
  | FStringListMap, v -> invalid_type path v "a map"
  | FPathList, T.Array xs ->
      let rec go = function
        | [] -> Ok ()
        | (T.String _ | T.Datetime _) :: rest -> go rest
        | v :: _ -> invalid_type path v "path string"
      in
      go xs
  | FPathList, v -> invalid_type path v "a sequence"
  | FStringMap, T.Table entries ->
      check_map_values path entries (fun k v ->
          check_value (path @ [ k ]) FString v)
  | FStringMap, v -> invalid_type path v "a map"
  | FBoolMap, T.Table entries ->
      check_map_values path entries (fun k v ->
          check_value (path @ [ k ]) FBool v)
  | FBoolMap, v -> invalid_type path v "a map"
  | FIntMap expected, T.Table entries ->
      check_map_values path entries (fun k v ->
          check_value (path @ [ k ]) (FInt expected) v)
  | FIntMap _, v -> invalid_type path v "a map"
  | FNestedStringMap, T.Table entries ->
      check_map_values path entries (fun k v ->
          check_value (path @ [ k ]) FStringMap v)
  | FNestedStringMap, v -> invalid_type path v "a map"
  | FTable (_name, fields), T.Table entries ->
      check_table_fields path fields entries
  | FTable (name, _), v -> invalid_type path v ("struct " ^ name)
  | FTableFlattenKeys (_name, flatten_keys, fields), T.Table entries ->
      (* a #[serde(flatten)] sub-struct's fields are buffered:
         direct fields check in document order first, then the
         flattened keys in document order among themselves *)
      let is_flatten (k, _) = List.mem k flatten_keys in
      let* () =
        check_table_fields path fields
          (List.filter (fun e -> not (is_flatten e)) entries)
      in
      check_table_fields path fields (List.filter is_flatten entries)
  | FTableFlattenKeys (name, _, _), v ->
      invalid_type path v ("struct " ^ name)
  | FRequiredTable (_name, required, fields), T.Table entries -> (
      match check_table_fields path fields entries with
      | Error _ as e -> e
      | Ok () ->
          if not (List.mem_assoc required entries) then
            err path (Printf.sprintf "missing field `%s`" required)
          else Ok ())
  | FRequiredTable (name, _, _), v ->
      invalid_type path v ("struct " ^ name)
  | FMapOf (name, fields), T.Table entries ->
      check_map_values path entries (fun k v ->
          check_value (path @ [ k ]) (FTable (name, fields)) v)
  | FMapOf _, v -> invalid_type path v "a map"
  | FFlattenMapOf (name, fields), T.Table entries ->
      (* flatten: serde_path_to_error stops at the parent *)
      check_map_values path entries (fun _k v ->
          match v with
          | T.Table inner -> check_table_fields_flat path fields inner
          | _ -> invalid_type path v ("struct " ^ name))
  | FFlattenMapOf _, v -> invalid_type path v "a map"
  | FAgentsRoles (known, role_fields), T.Table entries ->
      (* AgentsToml.roles is #[serde(flatten)]: every key that is
         not a known scalar field is a role name mapping to
         AgentRoleToml, and flatten-buffered errors report the
         agents path itself.  Known fields still duplicate-check
         in document order (max_threads + canonical is a
         duplicate field, reported before the second value is
         type-checked, as serde's generated visitor does). *)
      (* flatten buffering (round 28): known direct fields
         check in document order first however roles interleave,
         then roles in document order among themselves *)
      let is_direct (k, _) =
        List.mem_assoc (canonical_field_name known k) known
      in
      let rec go_direct seen = function
        | [] -> Ok ()
        | (k, v) :: rest -> (
            let canonical = canonical_field_name known k in
            match List.assoc_opt canonical known with
            | Some check ->
                if List.mem canonical seen then
                  err path
                    (Printf.sprintf "duplicate field `%s`" canonical)
                else (
                  (* serde alias max_threads reports the canonical
                     field name in the error path (oracle-probed) *)
                  match check_value (path @ [ canonical ]) check v with
                  | Ok () -> go_direct (canonical :: seen) rest
                  | Error _ as e -> e)
            | None -> go_direct seen rest)
      in
      let* () =
        go_direct [] (List.filter is_direct entries)
      in
      check_map_values path
        (List.filter (fun e -> not (is_direct e)) entries)
        (fun _k v ->
          match v with
          | T.Table inner ->
              check_table_fields_flat path role_fields inner
          | _ -> invalid_type path v "struct AgentRoleToml")
  | FAgentsRoles _, v -> invalid_type path v "struct AgentsToml"
  | FApps (default_fields, app_fields), T.Table entries ->
      (* AppsConfigToml: _default is a named AppsDefaultConfig
         field (full error path); per-app entries are flatten
         (errors stop at [apps]) and buffered after _default
         however the document interleaves them (round 28).
         Unknown _default keys are ignored, matching serde
         without deny_unknown_fields.  A duplicate _default is a
         duplicate-field error before its second value decodes
         and beats buffered per-app errors; an ill-typed first
         _default beats the duplicate (round 67; previously the
         second sighting was silently dropped). *)
      let* () =
        check_default_field path "AppsDefaultConfig" default_fields
          entries
      in
      check_map_values path
        (List.filter (fun (k, _) -> k <> "_default") entries)
        (fun _k v ->
          match v with
          | T.Table inner -> check_table_fields_flat path app_fields inner
          | _ -> invalid_type path v "struct AppConfig")
  | FApps _, v -> invalid_type path v "struct AppsConfigToml"
  | FPlugins (default_fields, plugin_fields), T.Table entries ->
      (* PluginsConfigToml: _default is a named
         PluginsDefaultConfig field (full error path, only
         `enabled`); per-plugin entries are flatten (errors
         stop at [plugins]) and buffered after _default;
         duplicate _default as FApps (round 67) *)
      let* () =
        check_default_field path "PluginsDefaultConfig" default_fields
          entries
      in
      check_map_values path
        (List.filter (fun (k, _) -> k <> "_default") entries)
        (fun _k v ->
          match v with
          | T.Table inner ->
              check_table_fields_flat path plugin_fields inner
          | _ -> invalid_type path v "struct PluginConfig")
  | FPlugins _, v -> invalid_type path v "struct PluginsConfigToml"
  | FArrayOfTable name, T.Array xs ->
      let rec go = function
        | [] -> Ok ()
        | T.Table _ :: rest -> go rest
        | v :: _ -> invalid_type path v ("struct " ^ name)
      in
      go xs
  | FArrayOfTable _, v -> invalid_type path v "a sequence"
  | FNotifications, T.Boolean _ -> Ok ()
  | FNotifications, T.Array xs ->
      if
        List.for_all
          (function T.String _ | T.Datetime _ -> true | _ -> false)
          xs
      then Ok ()
      else
        err (parent_path path)
          "data did not match any variant of untagged enum Notifications"
  | FNotifications, _ ->
      err (parent_path path)
        "data did not match any variant of untagged enum Notifications"
  (* OtelExporterKind is an externally tagged derive enum
     (round 70): a bare string decodes only the unit variants
     (the struct-variant names are the unit-variant error, not
     accepted -- previously fail-open), the map form takes a
     single key whose unit-variant payload is ignored, an
     empty/multi-key table is the single-key error, and any
     other shape is the enum-expectation wording.  A datetime
     deserializes as its string spelling.  OtelTlsConfig is
     rename_all = "kebab-case", so the snake_case Rust field
     names are unknown keys (previously shape-checked, which
     could reject a config upstream accepts); `protocol` is
     unknown inside otlp-grpc; OtelHttpProtocol is a derive
     enum, not the unit-variant wording. *)
  | FOtelExporter, (T.String s | T.Datetime (s, _)) -> (
      match s with
      | "none" | "gateway" | "statsig" -> Ok ()
      | "otlp-http" | "otlp-grpc" ->
          err path
            "invalid type: unit variant, expected struct variant"
      | _ ->
          unknown_variant path s
            [ "none"; "gateway"; "statsig"; "otlp-http"; "otlp-grpc" ])
  | FOtelExporter, T.Table entries -> (
      let tls_check =
        ( "tls",
          FTable
            ( "OtelTlsConfig",
              [
                ("ca-certificate", FPath);
                ("client-certificate", FPath);
                ("client-private-key", FPath);
              ] ) )
      in
      match entries with
      | [ (("none" | "gateway" | "statsig"), _) ] -> Ok ()
      | [ (("otlp-http" | "otlp-grpc") as kind, T.Table inner) ] ->
          let required, fields =
            if kind = "otlp-http" then
              ( [ "endpoint"; "protocol" ],
                [
                  ("endpoint", FString);
                  ("headers", FStringMap);
                  ( "protocol",
                    FDeriveEnum
                      ("OtelHttpProtocol", [ "binary"; "json" ]) );
                  tls_check;
                ] )
            else
              ( [ "endpoint" ],
                [
                  ("endpoint", FString);
                  ("headers", FStringMap);
                  tls_check;
                ] )
          in
          check_value path
            (FTableReq ("OtelExporterKind", required, fields))
            (T.Table inner)
      | [ (("otlp-http" | "otlp-grpc") as kind, v) ] ->
          invalid_type path v
            ("struct variant OtelExporterKind::"
            ^ if kind = "otlp-http" then "OtlpHttp" else "OtlpGrpc")
      | [ (other, _) ] ->
          unknown_variant path other
            [ "none"; "gateway"; "statsig"; "otlp-http"; "otlp-grpc" ]
      | _ -> err path "expected map with a single key")
  | FOtelExporter, v -> invalid_type path v "enum OtelExporterKind"
  | FWorkspaceIds, (T.String value | T.Datetime (value, _))
    when String.contains value ',' ->
      (* ForcedChatgptWorkspaceIds custom Deserialize: a single
         comma-bearing string is rejected with guidance, a list
         element containing a comma is not (fix round 13); a
         datetime deserializes as its string spelling, so the
         comma check applies to it too (round 79). *)
      err path
        "forced_chatgpt_workspace_id must be a single workspace ID \
         string or a TOML list of strings; comma-separated strings \
         are not supported. Use `forced_chatgpt_workspace_id = \
         [\"123e4567-e89b-42d3-a456-426614174000\", \
         \"123e4567-e89b-42d3-a456-426614174001\"]` instead."
  | FWorkspaceIds, (T.String _ | T.Datetime _) -> Ok ()
  | FWorkspaceIds, T.Array xs ->
      if
        List.for_all
          (function T.String _ | T.Datetime _ -> true | _ -> false)
          xs
      then Ok ()
      else
        err path "data did not match any variant of untagged enum Repr"
  | FWorkspaceIds, _ ->
      err path "data did not match any variant of untagged enum Repr"
  | FMicrophoneChannels, T.Integer i when i > 0L && i <= 65535L ->
      Ok ()
  | FMicrophoneChannels, T.Array xs
    when List.for_all
           (function
             | T.Integer i -> i > 0L && i <= 65535L | _ -> false)
           xs ->
      Ok ()
  | FMicrophoneChannels, _ ->
      err path
        "data did not match any variant of untagged enum \
         MicrophoneChannels"
  | FThreadStore, T.Table entries -> (
      (* internally tagged ThreadStoreToml: Local {} ignores extra
         keys, InMemory { id: String } requires id; content errors
         report the parent path (round 26), tag errors the type
         path.  Round 77: the tag sightings are counted and
         validated before the buffered content (a missing,
         duplicated or unknown tag beats a content error, and a
         datetime tag is an unknown variant, not unit-variant);
         a datetime id deserializes as its string spelling and
         a duplicated id is a duplicate-field error after the
         first id decodes, instead of first-wins. *)
      let tags =
        List.filter_map
          (fun (k, v) -> if k = "type" then Some v else None)
          entries
      in
      match tags with
      | [] -> err path "missing field `type`"
      | _ :: _ :: _ -> err path "duplicate field `type`"
      | [ T.String "local" ] -> Ok ()
      | [ T.String "in_memory" ] ->
          let rec go seen_id = function
            | [] ->
                if seen_id then Ok () else err path "missing field `id`"
            | ("id", value) :: rest -> (
                if seen_id then err path "duplicate field `id`"
                else
                  match value with
                  | T.String _ | T.Datetime _ -> go true rest
                  | v -> invalid_type path v "a string")
            | _ :: rest -> go seen_id rest
          in
          go false entries
      | [ (T.String variant | T.Datetime (variant, _)) ] ->
          unknown_variant (path @ [ "type" ]) variant
            [ "local"; "in_memory" ]
      | [ v ] -> invalid_type (path @ [ "type" ]) v "a string")
  | FThreadStore, v ->
      invalid_type path v "internally tagged enum ThreadStoreToml"
  | FKeymap, T.Table contexts ->
      (* KeybindingSpec deserialization normalizes (and rejects)
         every known action's binding string at decode time, in
         document order; TuiKeymap is a plain struct, so unknown
         contexts and unknown actions are ignored upstream
         (oracle-probed: keymap.global.quit = 1 and a bogus
         context both load), while a known context with a
         non-table value reports its struct name.  Round 83: a
         duplicated known context or known action is a
         duplicate-field error before its second value decodes
         (previously both sightings were checked and passed
         silently); duplicated unknown contexts/actions stay
         ignored, and an ill-typed first sighting errors first. *)
      let rec check_contexts seen = function
        | [] -> Ok ()
        | (context, v) :: rest -> (
            match
              List.assoc_opt context Codex_config_tui.keymap_contexts
            with
            | None -> check_contexts seen rest
            | Some struct_name ->
                if List.mem context seen then
                  err path (Printf.sprintf "duplicate field `%s`" context)
                else
                  let* () =
                    match v with
                    | T.Table actions ->
                        let rec check_actions seen_actions = function
                          | [] -> Ok ()
                          | (action, binding) :: rest_actions ->
                              if
                                not
                                  (List.mem action
                                     (Codex_config_tui.keymap_actions
                                        context))
                              then check_actions seen_actions rest_actions
                              else if List.mem action seen_actions then
                                err (path @ [ context ])
                                  (Printf.sprintf "duplicate field `%s`"
                                     action)
                              else
                                let* () =
                                  let binding_path =
                                    path @ [ context; action ]
                                  in
                                  let check_binding s =
                                    match
                                      Codex_config_tui
                                      .normalize_keybinding_spec s
                                    with
                                    | Ok _ -> Ok ()
                                    | Error message ->
                                        err binding_path message
                                  in
                                  match binding with
                                  | T.String s -> check_binding s
                                  | T.Array xs ->
                                      let rec go = function
                                        | [] -> Ok ()
                                        | T.String s :: rest -> (
                                            match check_binding s with
                                            | Ok () -> go rest
                                            | Error _ as e -> e)
                                        | other :: _ ->
                                            invalid_type binding_path other
                                              "a keybinding string or a \
                                               list of keybinding strings"
                                      in
                                      go xs
                                  | other ->
                                      invalid_type binding_path other
                                        "a keybinding string or a list of \
                                         keybinding strings"
                                in
                                check_actions (action :: seen_actions)
                                  rest_actions
                        in
                        check_actions [] actions
                    | other ->
                        invalid_type (path @ [ context ]) other
                          ("struct " ^ struct_name)
                  in
                  check_contexts (context :: seen) rest)
      in
      check_contexts [] contexts
  | FKeymap, v -> invalid_type path v "struct TuiKeymap"
  | FReasoningEffort, T.String "" ->
      err path "reasoning_effort must not be empty"
  | FReasoningEffort, (T.String _ | T.Datetime _) -> Ok ()
  | FReasoningEffort, v -> invalid_type path v "a string"
  | FApproval, v -> (
      match decode_approval_value path v with
      | Ok _ -> Ok ()
      | Error _ as e -> e)
  | FFeatures, v -> (
      (* FeaturesToml under [profiles.<name>]: reuse the
         top-level decoder on a synthetic root, remapping the
         leading `features` path segment to this path *)
      match decode_features (T.Table [ ("features", v) ]) with
      | Ok _ -> Ok ()
      | Error { path = epath; message } ->
          let epath =
            match epath with
            | "features" :: rest -> path @ rest
            | _ -> path
          in
          err epath message)
  | FHooks, T.Table entries ->
      (* HooksToml.events is #[serde(flatten)] HookEventsToml:
         event groups sit directly under [hooks], unknown keys are
         ignored, and flatten-buffered errors report [hooks].
         The direct `state` field checks before the buffered
         events however the document interleaves them. *)
      let events = hook_event_names in
      let* () =
        match List.assoc_opt "state" entries with
        | None -> Ok ()
        | Some v ->
            check_value (path @ [ "state" ])
              (FMapOf
                 ( "HookStateToml",
                   [
                     ("enabled", FBool);
                     ("trusted_hash", FString);
                     ("trusted_content_hash", FString);
                   ] ))
              v
      in
      check_map_values path entries (fun k v ->
          if List.mem k events then check_hook_event_groups path v
          else Ok ())
  | FHooks, v -> invalid_type path v "struct HooksToml"
  | FTableDeny (_name, required, fields), T.Table entries -> (
      (* deny_unknown_fields: unknown keys error in document
         order, before the missing-required check *)
      let expected =
        match List.map fst fields with
        | [ one ] -> Printf.sprintf "`%s`" one
        | [ first; second ] ->
            Printf.sprintf "`%s` or `%s`" first second
        | many ->
            "one of "
            ^ String.concat ", " (List.map (Printf.sprintf "`%s`") many)
      in
      (* serde derive: entries decode in document order
         (unknown-field and present-field type errors first),
         missing-required is checked only at end of map.
         Pass 16 oracle probe: otel exporter protocol variant
         error beats missing endpoint. *)
      let rec go seen = function
        | [] -> (
            match
              List.find_opt (fun r -> not (List.mem r seen)) required
            with
            | Some r ->
                err path (Printf.sprintf "missing field `%s`" r)
            | None -> Ok ())
        | (k, v) :: rest -> (
            match List.assoc_opt k fields with
            | None ->
                err path
                  (Printf.sprintf
                     "unknown field `%s`, expected %s" k expected)
            | Some check ->
                if List.mem k seen then
                  err path (Printf.sprintf "duplicate field `%s`" k)
                else (
                  match check_value (path @ [ k ]) check v with
                  | Ok () -> go (k :: seen) rest
                  | Error _ as e -> e))
      in
      go [] entries)
  | FTableDeny (name, _, _), v -> invalid_type path v ("struct " ^ name)
  | FMitm, T.Table entries -> check_mitm path entries
  | FMitm, v -> invalid_type path v "struct NetworkMitmToml"
  | FTableReq (_name, required, fields), T.Table entries -> (
      match check_table_fields path fields entries with
      | Error _ as e -> e
      | Ok () -> (
          match
            List.find_opt
              (fun r -> not (List.mem_assoc r entries))
              required
          with
          | Some r -> err path (Printf.sprintf "missing field `%s`" r)
          | None -> Ok ()))
  | FTableReq (name, _, _), v -> invalid_type path v ("struct " ^ name)
  | FArrayTableReq (name, required, fields), T.Array xs ->
      let rec go = function
        | [] -> Ok ()
        | T.Table entries :: rest -> (
            match check_table_fields path fields entries with
            | Error _ as e -> e
            | Ok () -> (
                match
                  List.find_opt
                    (fun r -> not (List.mem_assoc r entries))
                    required
                with
                | Some r ->
                    err path (Printf.sprintf "missing field `%s`" r)
                | None -> go rest))
        | v :: _ -> invalid_type path v ("struct " ^ name)
      in
      go xs
  | FArrayTableReq (_name, _, _), v -> invalid_type path v "a sequence"
  | FArrayTableDeny (name, required, fields), T.Array xs ->
      let rec go = function
        | [] -> Ok ()
        | x :: rest -> (
            match check_value path (FTableDeny (name, required, fields)) x with
            | Ok () -> go rest
            | Error _ as e -> e)
      in
      go xs
  | FArrayTableDeny (_name, _, _), v -> invalid_type path v "a sequence"
  | FMapOfReq (name, required, fields), T.Table entries ->
      check_map_values path entries (fun k v ->
          check_value (path @ [ k ])
            (FTableReq (name, required, fields))
            v)
  | FMapOfReq _, v -> invalid_type path v "a map"
  | FEnumMap variants, T.Table entries ->
      check_map_values path entries (fun k v ->
          check_value (path @ [ k ]) (FEnum variants) v)
  | FEnumMap _, v -> invalid_type path v "a map"
  (* BTreeMap<String, derive enum> (round 76: computer_use
     bundle_ids / aumids): values carry the derive wording at
     the entry path, not unit-variant *)
  | FDeriveEnumMap (name, variants), T.Table entries ->
      check_map_values path entries (fun k v ->
          check_value (path @ [ k ]) (FDeriveEnum (name, variants)) v)
  | FDeriveEnumMap _, v -> invalid_type path v "a map"
  | FEnumList (name, variants), T.Array xs ->
      (* Vec<derive enum> (round 67): elements carry the derive
         "expected enum <Name>" wording, not unit-variant *)
      let rec go = function
        | [] -> Ok ()
        | x :: rest -> (
            match check_value path (FDeriveEnum (name, variants)) x with
            | Ok () -> go rest
            | Error _ as e -> e)
      in
      go xs
  | FEnumList _, v -> invalid_type path v "a sequence"
  | FStructMapOf (_struct_name, entry_name, fields), T.Table entries ->
      (* struct wrapping a #[serde(flatten)] HashMap (round 67:
         AppToolsConfig / AppLinksConfig): entries are the map
         values, checked flat at this path *)
      check_map_values path entries (fun _k v ->
          match v with
          | T.Table inner -> check_table_fields_flat path fields inner
          | _ -> invalid_type path v ("struct " ^ entry_name))
  | FStructMapOf (struct_name, _, _), v ->
      invalid_type path v ("struct " ^ struct_name)
  | FFlattenIntMap expected, T.Table entries ->
      (* ModelAvailabilityNuxConfig.shown_count is the sole
         FFlattenIntMap use: a flatten HashMap, so
         serde_path_to_error stops at the parent, and a
         non-table is the struct wording, not "a map"
         (round 82) *)
      check_map_values path entries (fun _k v ->
          check_value path (FInt expected) v)
  | FFlattenIntMap _, v ->
      invalid_type path v "struct ModelAvailabilityNuxConfig"
  | FWebSearchTool, T.Boolean _ -> Ok ()
  | FWebSearchTool, T.Table entries ->
      let fields =
        [
          ("context_size",
           FDeriveEnum ("WebSearchContextSize", [ "low"; "medium"; "high" ]));
          ("allowed_domains", FStringList);
          ( "location",
            FTable
              ( "WebSearchLocation",
                [
                  ("country", FString);
                  ("region", FString);
                  ("city", FString);
                  ("timezone", FString);
                ] ) );
        ]
      in
      (* WebSearchToolConfig has no serde deny_unknown_fields
         (only schemars): unknown keys are ignored, as in
         check_table_fields generally; only a known field with a
         wrong type fails the untagged Config variant. *)
      (match check_table_fields path fields entries with
      | Ok () -> Ok ()
      | Error _ ->
          err path
            "data did not match any variant of untagged enum \
             WebSearchToolConfigInput")
  | FWebSearchTool, _ ->
      err path
        "data did not match any variant of untagged enum \
         WebSearchToolConfigInput"
  | FHookEvents, T.Table events ->
      check_map_values path events (fun event v ->
          if List.mem event hook_event_names then
            check_hook_event_groups path v
          else Ok ())
  | FHookEvents, v -> invalid_type path v "struct HookEventsToml"
  | FPermissionProfiles, T.Table entries ->
      check_map_values path entries (fun _k v ->
          match v with
          | T.Table inner -> check_permission_profile path inner
          | _ -> invalid_type path v "struct PermissionProfileToml")
  | FPermissionProfiles, v -> invalid_type path v "a map"
  | FConversationWidth, T.Integer i ->
      if i < 0L || i > 65535L then
        err path
          (Printf.sprintf "invalid value: integer `%Ld`, expected u16" i)
      else if i < 20L then
        err path "tui.max_conversation_width must be at least 20 columns"
      else Ok ()
  | FConversationWidth, v -> invalid_type path v "u16"

and check_string_elements path = function
  | [] -> Ok ()
  | (T.String _ | T.Datetime _) :: rest -> check_string_elements path rest
  | v :: _ -> invalid_type path v "a string"

and check_map_values _path entries check_one =
  let rec go = function
    | [] -> Ok ()
    | (k, v) :: rest -> (
        match check_one k v with Ok () -> go rest | Error _ as e -> e)
  in
  go entries

and check_table_fields path fields entries =
  (* Document order, as serde's generated visitor: a repeated
     field (canonical or alias spelling) is a duplicate-field
     error at the struct path, raised before the second value
     is type-checked; an ill-typed first value errors first. *)
  let rec go seen = function
    | [] -> Ok ()
    | (k, v) :: rest -> (
        let canonical = canonical_field_name fields k in
        match List.assoc_opt canonical fields with
        | None -> go seen rest
        | Some check ->
            if List.mem canonical seen then
              err path (Printf.sprintf "duplicate field `%s`" canonical)
            else (
              match check_value (path @ [ canonical ]) check v with
              | Ok () -> go (canonical :: seen) rest
              | Error _ as e -> e))
  in
  go [] entries

(* Flatten-buffered structs: serde_path_to_error cannot see past
   the flatten boundary, so every nested error reports [path]. *)
and check_table_fields_flat path fields entries =
  let rec go seen = function
    | [] -> Ok ()
    | (k, v) :: rest -> (
        let canonical = canonical_field_name fields k in
        match List.assoc_opt canonical fields with
        | None -> go seen rest
        | Some check ->
            if List.mem canonical seen then
              err path (Printf.sprintf "duplicate field `%s`" canonical)
            else (
              match check_value_flat path check v with
              | Ok () -> go (canonical :: seen) rest
              | Error _ as e -> e))
  in
  go [] entries

and check_value_flat path check value =
  match (check, value) with
  | FTable (_name, fields), T.Table entries ->
      check_table_fields_flat path fields entries
  | FTableFlattenKeys (_name, flatten_keys, fields), T.Table entries ->
      let is_flatten (k, _) = List.mem k flatten_keys in
      let* () =
        check_table_fields_flat path fields
          (List.filter (fun e -> not (is_flatten e)) entries)
      in
      check_table_fields_flat path fields (List.filter is_flatten entries)
  | FMapOf (name, fields), T.Table entries ->
      check_map_values path entries (fun _k v ->
          match v with
          | T.Table inner -> check_table_fields_flat path fields inner
          | _ -> invalid_type path v ("struct " ^ name))
  | FArrayTableReq (name, required, fields), T.Array xs ->
      (* present-field errors beat missing-required, as in the
         non-flat arms (round 26) *)
      let rec go = function
        | [] -> Ok ()
        | T.Table entries :: rest -> (
            match check_table_fields_flat path fields entries with
            | Error _ as e -> e
            | Ok () -> (
                match
                  List.find_opt
                    (fun r -> not (List.mem_assoc r entries))
                    required
                with
                | Some r ->
                    err path (Printf.sprintf "missing field `%s`" r)
                | None -> go rest))
        | v :: _ -> invalid_type path v ("struct " ^ name)
      in
      go xs
  | FEnumMap variants, T.Table entries ->
      check_map_values path entries (fun _k v ->
          check_value path (FEnum variants) v)
  | FDeriveEnumMap (name, variants), T.Table entries ->
      check_map_values path entries (fun _k v ->
          check_value path (FDeriveEnum (name, variants)) v)
  | FTableReq (_name, required, fields), T.Table entries -> (
      match check_table_fields_flat path fields entries with
      | Error _ as e -> e
      | Ok () -> (
          match
            List.find_opt
              (fun r -> not (List.mem_assoc r entries))
              required
          with
          | Some r -> err path (Printf.sprintf "missing field `%s`" r)
          | None -> Ok ()))
  | FMapOfReq (_name, required, fields), T.Table entries ->
      check_map_values path entries (fun _k v ->
          match v with
          | T.Table inner -> (
              match check_table_fields_flat path fields inner with
              | Error _ as e -> e
              | Ok () -> (
                  match
                    List.find_opt
                      (fun r -> not (List.mem_assoc r inner))
                      required
                  with
                  | Some r ->
                      err path (Printf.sprintf "missing field `%s`" r)
                  | None -> Ok ()))
          | _ -> invalid_type path v "a map")
  | FTableDeny (_name, required, fields), T.Table entries ->
      (* deny_unknown_fields inside a flatten boundary: unknown,
         duplicate and present-field errors in document order,
         all reporting the flatten parent [path] *)
      let expected =
        match List.map fst fields with
        | [ one ] -> Printf.sprintf "`%s`" one
        | [ first; second ] ->
            Printf.sprintf "`%s` or `%s`" first second
        | many ->
            "one of "
            ^ String.concat ", " (List.map (Printf.sprintf "`%s`") many)
      in
      let rec go seen = function
        | [] -> (
            match
              List.find_opt (fun r -> not (List.mem r seen)) required
            with
            | Some r ->
                err path (Printf.sprintf "missing field `%s`" r)
            | None -> Ok ())
        | (k, v) :: rest -> (
            match List.assoc_opt k fields with
            | None ->
                err path
                  (Printf.sprintf "unknown field `%s`, expected %s" k
                     expected)
            | Some check ->
                if List.mem k seen then
                  err path (Printf.sprintf "duplicate field `%s`" k)
                else (
                  match check_value_flat path check v with
                  | Ok () -> go (k :: seen) rest
                  | Error _ as e -> e))
      in
      go [] entries
  | FTableDeny (name, _, _), v -> invalid_type path v ("struct " ^ name)
  | FArrayTableDeny (name, required, fields), T.Array xs ->
      let rec go = function
        | [] -> Ok ()
        | x :: rest -> (
            match
              check_value_flat path (FTableDeny (name, required, fields)) x
            with
            | Ok () -> go rest
            | Error _ as e -> e)
      in
      go xs
  | FArrayTableDeny (_name, _, _), v -> invalid_type path v "a sequence"
  | _ -> check_value path check value

and check_hook_handler path entries =
  (* internally tagged HookHandlerConfig (round 77): a
     duplicated tag is a duplicate-field error before the
     variant is validated, and a datetime tag is an unknown
     variant spelling, instead of first-wins / invalid type *)
  let tags =
    List.filter_map (fun (k, v) -> if k = "type" then Some v else None) entries
  in
  match tags with
  | [] -> err path "missing field `type`"
  | _ :: _ :: _ -> err path "duplicate field `type`"
  | [ (T.String kind | T.Datetime (kind, _)) ] -> (
      let required, fields =
        match kind with
        | "command" ->
            ( [ "command" ],
              [
                ("command", FString);
                ("commandWindows", FString);
                ("command_windows", FString);
                ("timeout", FInt "u64");
                ("async", FBool);
                ("statusMessage", FString);
                ("onFailure",
                 FDeriveEnum ("HookFailurePolicy", [ "continue"; "block" ]));
                ("includeWorkspaceRoots", FBool);
                ("additionalContextLimit", FInt "usize");
              ] )
        | "mcp_tool" ->
            ( [ "server"; "tool" ],
              [
                ("server", FString);
                ("tool", FString);
                (* deserialize_mcp_tool_input: a JSON object; TOML
                   values are always representable, so only the
                   map shape can fail here *)
                ("input", FMapAny);
                ("timeout", FInt "u64");
                ("statusMessage", FString);
                ("onFailure",
                 FDeriveEnum ("HookFailurePolicy", [ "continue"; "block" ]));
                ("includeWorkspaceRoots", FBool);
                ("additionalContextLimit", FInt "usize");
              ] )
        | "prompt" | "agent" -> ([], [])
        | _ -> ([], [])
      in
      if not (List.mem kind [ "command"; "mcp_tool"; "prompt"; "agent" ])
      then
        unknown_variant path kind
          [ "command"; "mcp_tool"; "prompt"; "agent" ]
      else
        (* present-field (and duplicate-alias) errors beat
           missing-required (round 26) *)
        match check_table_fields_flat path fields entries with
        | Error _ as e -> e
        | Ok () -> (
            match
              List.find_opt
                (fun r -> not (List.mem_assoc r entries))
                required
            with
            | Some r -> err path (Printf.sprintf "missing field `%s`" r)
            | None -> Ok ()))
  | [ v ] -> invalid_type path v "a string"

and check_hook_event_groups path value =
  match value with
  | T.Array groups ->
      let rec go = function
        | [] -> Ok ()
        | T.Table entries :: rest -> (
            let matcher_check =
              match List.assoc_opt "matcher" entries with
              | None -> Ok ()
              | Some v -> check_value path FString v
            in
            match matcher_check with
            | Error _ as e -> e
            | Ok () -> (
                match List.assoc_opt "hooks" entries with
                | None -> go rest
                | Some (T.Array handlers) ->
                    let rec goh = function
                      | [] -> go rest
                      | T.Table h :: r -> (
                          match check_hook_handler path h with
                          | Ok () -> goh r
                          | Error _ as e -> e)
                      | v :: _ -> invalid_type path v "a map"
                    in
                    goh handlers
                | Some v -> invalid_type (path @ [ "hooks" ]) v "a sequence"))
        | v :: _ -> invalid_type path v "struct MatcherGroup"
      in
      go groups
  | v -> invalid_type path v "a sequence"

(* NetworkMitmToml custom Deserialize (permissions_toml.rs):
   unchecked shape, then validate_action_definitions.  Errors
   report the flatten parent path ([permissions]). *)
and check_mitm path entries =
  (* NetworkMitmToml custom Deserialize (permissions_toml.rs):
     the unchecked deny_unknown_fields shape decodes in
     document order (unknown / duplicate / present-field
     errors interleaved as encountered, missing-required at
     end of each struct), then validate_action_definitions
     runs over the IndexMaps (last sighting wins, first
     position kept).  All errors report the flatten parent
     path ([permissions]).  Round 64: the previous check ran
     a whole-tree unknown-field pre-scan before any shape
     check and range-checked hook ports only after the
     missing-field check, so an unknown key beat an earlier
     ill-typed field and ports = [70000] without host
     reported missing host instead of the u16 error; query /
     headers were also checked as maps of maps instead of
     maps of string lists, rejecting valid hooks. *)
  let hook_check =
    FTableDeny
      ( "NetworkMitmHookToml",
        [ "host"; "methods"; "path_prefixes"; "action" ],
        [
          ("schemes", FStringList);
          ("ports", FIntList "u16");
          ("host", FString);
          ("methods", FStringList);
          ("path_prefixes", FStringList);
          ("query", FStringListMap);
          ("headers", FStringListMap);
          ("body", FAny);
          ("action", FStringList);
        ] )
  in
  let action_check =
    FTableDeny
      ( "NetworkMitmActionToml",
        [],
        [
          ( "body_secret_substitution",
            FTableDeny
              ( "BodySecretSubstitutionConfig",
                [ "replacements" ],
                [
                  ( "replacements",
                    FArrayTableDeny
                      ( "BodySecretReplacement",
                        [ "placeholder"; "secret" ],
                        [
                          ("placeholder", FString);
                          ("secret", FSecretSource);
                        ] ) );
                  ("port", FInt "u16");
                  ("max_body_bytes", FInt "usize");
                ] ) );
          ( "aws_sigv4",
            FTableDeny
              ( "AwsSigV4Config",
                [
                  "placeholder_access_key_id";
                  "region";
                  "service";
                  "access_key_id";
                  "secret_access_key";
                ],
                [
                  ("placeholder_access_key_id", FString);
                  ("region", FString);
                  ("service", FString);
                  ("access_key_id", FSecretSource);
                  ("secret_access_key", FSecretSource);
                  ("session_token", FSecretSource);
                  ("port", FInt "u16");
                  ("max_body_bytes", FInt "usize");
                ] ) );
          ("strip_request_headers", FStringList);
          ( "inject_request_headers",
            FArrayTableDeny
              ( "NetworkMitmInjectedHeaderToml",
                [],
                [
                  ("placeholder", FString);
                  ("name", FString);
                  ("secret_env_var", FString);
                  ("secret_file", FString);
                  ("prefix", FString);
                ] ) );
        ] )
  in
  let check_index_map check = function
    | T.Table members ->
        check_map_values path members (fun _name member ->
            check_value_flat path check member)
    | v -> invalid_type path v "a map"
  in
  let rec go seen = function
    | [] -> Ok ()
    | (k, v) :: rest -> (
        let check =
          match k with
          | "version" -> Some `Version
          | "hooks" -> Some (`Map hook_check)
          | "actions" -> Some (`Map action_check)
          | _ -> None
        in
        match check with
        | None ->
            err path
              (Printf.sprintf
                 "unknown field `%s`, expected one of `version`, `hooks`, `actions`"
                 k)
        | Some check ->
            if List.mem k seen then
              err path (Printf.sprintf "duplicate field `%s`" k)
            else
              let* () =
                match check with
                | `Map member_check -> check_index_map member_check v
                | `Version -> check_value path (FInt "u8") v
              in
              go (k :: seen) rest)
  in
  let* () = go [] entries in
  (* validate_action_definitions over the effective IndexMaps *)
  let version =
    match List.assoc_opt "version" entries with
    | Some (T.Integer i) -> Some i
    | _ -> None
  in
  let effective name =
    match List.assoc_opt name entries with
    | Some (T.Table members) ->
        List.fold_left
          (fun acc (member_name, member) ->
            if List.mem_assoc member_name acc then
              List.map
                (fun (k, v) -> if k = member_name then (k, member) else (k, v))
                acc
            else acc @ [ (member_name, member) ])
          [] members
    | _ -> []
  in
  let hooks = effective "hooks" in
  let actions = effective "actions" in
  let string_list entries name =
    match List.assoc_opt name entries with
    | Some (T.Array xs) ->
        List.filter_map (function T.String s -> Some s | _ -> None) xs
    | _ -> []
  in
  if version <> None && version <> Some 2L then
    err path
      (Printf.sprintf "unsupported network.mitm.version %Ld"
         (Option.get version))
  else
    let action_error =
      List.find_map
        (fun (name, action) ->
          match action with
          | T.Table inner ->
              let inject =
                match List.assoc_opt "inject_request_headers" inner with
                | Some (T.Array xs) -> xs
                | _ -> []
              in
              let uses_placeholder =
                List.exists
                  (function
                    | T.Table h -> List.mem_assoc "placeholder" h
                    | _ -> false)
                  inject
              in
              if
                version = None
                && (uses_placeholder || List.mem_assoc "aws_sigv4" inner
                   || List.mem_assoc "body_secret_substitution" inner)
              then
                Some "scoped MITM actions require network.mitm.version = 2"
              else if
                (not (List.mem_assoc "body_secret_substitution" inner))
                && (not (List.mem_assoc "aws_sigv4" inner))
                && string_list inner "strip_request_headers" = []
                && inject = []
              then
                Some
                  (Printf.sprintf
                     "network.mitm.actions.%s must define at least one operation"
                     name)
              else None
          | _ -> None)
        actions
    in
    match action_error with
    | Some message -> err path message
    | None ->
        let hook_error =
          List.find_map
            (fun (name, hook) ->
              match hook with
              | T.Table inner ->
                  let selected = string_list inner "action" in
                  let count_with field =
                    List.length
                      (List.filter
                         (fun action_name ->
                           match List.assoc_opt action_name actions with
                           | Some (T.Table a) -> List.mem_assoc field a
                           | _ -> false)
                         selected)
                  in
                  if count_with "aws_sigv4" > 1 then
                    Some
                      (Printf.sprintf
                         "network.mitm.hooks.%s must select at most one AWS signing action"
                         name)
                  else if count_with "body_secret_substitution" > 1 then
                    Some
                      (Printf.sprintf
                         "network.mitm.hooks.%s must select at most one body substitution action"
                         name)
                  else if
                    version = None
                    && (string_list inner "schemes" <> []
                       ||
                       match List.assoc_opt "ports" inner with
                       | Some (T.Array (_ :: _)) -> true
                       | _ -> false)
                  then
                    Some "scoped MITM hooks require network.mitm.version = 2"
                  else if selected = [] then
                    Some
                      (Printf.sprintf
                         "network.mitm.hooks.%s.action must not be empty" name)
                  else None
              | _ -> None)
            hooks
        in
        match hook_error with
        | Some message -> err path message
        | None -> Ok ()

and check_permission_profile path entries =
  let access_modes = [ "read"; "write"; "deny"; "none" ] in
  let fs_permission _k v =
    match v with
    | T.String s when List.mem s access_modes -> Ok ()
    | T.Table scoped ->
        if
          List.for_all
            (fun (_, x) ->
              match x with
              | T.String s -> List.mem s access_modes
              | _ -> false)
            scoped
        then Ok ()
        else
          err path
            "data did not match any variant of untagged enum \
             FilesystemPermissionToml"
    | _ ->
        err path
          "data did not match any variant of untagged enum \
           FilesystemPermissionToml"
  in
  let fields =
    [
      ("description", FString);
      ("extends", FString);
      ("workspace_roots", FBoolMap);
      ( "network",
        FTable
          ( "NetworkToml",
            [
              ("enabled", FBool);
              ("proxy_url", FString);
              ("enable_socks5", FBool);
              ("transparent_tcp", FBool);
              ("socks_url", FString);
              ("enable_socks5_udp", FBool);
              ("allow_upstream_proxy", FBool);
              ("dangerously_allow_non_loopback_proxy", FBool);
              ("dangerously_allow_all_unix_sockets", FBool);
              ("mode", FDeriveEnum ("NetworkMode", [ "limited"; "full" ]));
              ("domains",
                FDeriveEnumMap
                  ("NetworkDomainPermissionToml", [ "allow"; "deny" ]));
              ("unix_sockets",
                FDeriveEnumMap
                  ("NetworkUnixSocketPermissionToml", [ "allow"; "deny" ]));
              ("allow_local_binding", FBool);
              ("mitm", FMitm);
            ] ) );
      ( "credentials",
        FTable
          ( "CredentialPermissionsToml",
            [
              ("mask_files", FBool);
              ( "files",
                FArrayTableDeny
                  ( "CredentialFileRule",
                    [ "path"; "url_prefixes" ],
                    [
                      ("path", FString);
                      ("extract", FString);
                      ("url_prefixes", FStringList);
                    ] ) );
            ] ) );
    ]
  in
  let rec go seen = function
    | [] -> Ok ()
    | (k, v) :: rest ->
        let known =
          k = "filesystem" || List.mem_assoc k fields
        in
        if known && List.mem k seen then
          err path (Printf.sprintf "duplicate field `%s`" k)
        else
          let* () =
            if k = "filesystem" then
              match v with
              | T.Table inner ->
                  (* FilesystemPermissionsToml.entries is flatten:
                     the direct glob_scan_max_depth checks before
                     the buffered permission entries *)
                  let* () =
                    match
                      List.filter
                        (fun (fk, _) -> fk = "glob_scan_max_depth")
                        inner
                    with
                    | [] -> Ok ()
                    | [ (_, fv) ] -> check_value path (FInt "usize") fv
                    | _ -> err path "duplicate field `glob_scan_max_depth`"
                  in
                  check_map_values path
                    (List.filter
                       (fun (fk, _) -> fk <> "glob_scan_max_depth")
                       inner)
                    fs_permission
              | _ -> invalid_type path v "struct FilesystemPermissionsToml"
            else
              match List.assoc_opt k fields with
              | None -> Ok ()
              | Some check -> check_value_flat path check v
          in
          go (if known then k :: seen else seen) rest
  in
  go [] entries

let feature_toggle_fields = [ ("enabled", FBool) ]

let tui_fields =
  [
    ("default_hosts", FNestedStringMap);
    ("default_cloud_environments", FNestedStringMap);
    ("notifications", FNotifications);
    ( "notification_method",
      FDeriveEnumAtParent
        ("NotificationMethod", [ "auto"; "osc9"; "osc777"; "bel" ]) );
    ( "notification_condition",
      FDeriveEnumAtParent ("NotificationCondition", [ "unfocused"; "always" ]) );
    ("animations", FBool);
    ("screen_reader_detection_done", FBool);
    ( "effects",
      FTable
        ( "TuiEffects",
          [
            ("starfield", FBool);
            ("shimmer", FBool);
            ("welcome", FBool);
            ("effort", FBool);
            ("progress", FBool);
            ("title", FBool);
          ] ) );
    ( "rendering",
      FTable
        ( "TuiRendering",
          [
            ("mermaid", FBool);
            ("math", FBool);
            ("tables", FBool);
            ("lists", FBool);
          ] ) );
    ("show_tooltips", FBool);
    ("show_server_version_notice", FBool);
    ("auto_recap", FBool);
    ("recap_2026_seen", FBool);
    ("disable_paste_burst", FBool);
    ("vim_mode_default", FBool);
    ("question_esc_back", FBool);
    ("raw_output_mode", FBool);
    ("fullscreen_transcript", FBool);
    ("collapse_turn_details", FBool);
    ("max_conversation_width", FConversationWidth);
    ("sidebar_width_percent", FInt "u8");
    ("mouse_scroll_speed", FMouseScrollSpeed);
    ("copy_on_select",
     FDeriveEnum ("CopyOnSelect", [ "auto"; "always"; "never" ]));
    ("copy_on_select_clear_selection", FBool);
    ("right_click_paste",
     FDeriveEnum ("RightClickPaste", [ "auto"; "on"; "off" ]));
    ("alternate_screen",
     FDeriveEnum ("AltScreenMode", [ "auto"; "always"; "never" ]));
    ("status_line", FStringList);
    ("status_line_provider", FStatusLineProvider);
    ("status_line_use_colors", FBool);
    ("terminal_title", FStringList);
    ("theme", FString);
    ("pet", FString);
    ("pet_anchor",
     FDeriveEnum ("TuiPetAnchor", [ "composer"; "screen-bottom" ]));
    ( "session_picker_view",
      FDeriveEnum ("SessionPickerViewMode", [ "comfortable"; "dense" ]) );
    ( "agents_overview_grouping",
      FDeriveEnum
        ("AgentsOverviewGrouping", [ "project"; "status"; "model" ]) );
    ("close_command_center_on_chat_switch", FBool);
    ("resume_cwd", FDeriveEnum ("ResumeCwdMode", [ "current"; "session" ]));
    ("keymap", FKeymap);
    ( "presets",
      FMapOfReq
        ( "QuickDial",
          [ "input" ],
          [ ("input", FString); ("label", FString) ] ) );
    ("model_availability_nux", FFlattenIntMap "u32");
    ("terminal_resize_reflow_max_rows", FInt "usize");
  ]

(* ToolsToml (config_toml.rs), shared by the top-level [tools]
   table and ConfigProfile.tools (profile_toml.rs, round 63:
   the profile field was missing from profile_fields, so a
   profile's tools sub-table was never shape-checked). *)
let tools_toml_check =
  FTable
    ( "ToolsToml",
      [
        ("web_search", FWebSearchTool);
        ( "experimental_request_user_input",
          FTable
            ("ExperimentalRequestUserInput", [ ("enabled", FBool) ]) );
        ("update_plan", FTable ("UpdatePlanToolConfig", [ ("enabled", FBool) ]));
        ( "image_generation",
          FTable
            ( "ImageGenerationToolConfig",
              [ ( "storage",
                    FDeriveEnum
                      ("ImageGenerationStorage", [ "codex_home"; "workspace" ]) ) ] ) );
        ("history", FBool);
        ( "notes",
          FTable
            ( "NotesToolConfig",
              [
                ("enabled", FBool);
                ("recent",
                 FDeriveEnum ("RecentNotes", [ "none"; "names"; "content" ]));
              ] ) );
      ] )

(* AppsConfigToml cluster field checks (types.rs, round 67),
   shared by the top-level [apps] table and PluginConfig.apps
   (which was missing from the plugin field table, so a
   plugin's per-app settings were never shape-checked). *)
let approvals_reviewer_check =
  FEnumAlias
    ("ApprovalsReviewer", [ "user"; "auto_review" ], [ "guardian_subagent" ])

let app_tool_approval_check =
  FDeriveEnum
    ("AppToolApproval", [ "auto"; "prompt"; "writes"; "approve" ])

let apps_default_fields =
  [
    ("enabled", FBool);
    ("approvals_reviewer", approvals_reviewer_check);
    ("destructive_enabled", FBool);
    ("open_world_enabled", FBool);
    ("default_tools_approval_mode", app_tool_approval_check);
  ]

let app_config_fields =
  [
    ("enabled", FBool);
    ( "omit_tools_from",
      FEnumList ("ToolExposureSurface", [ "code_mode"; "deferred"; "direct" ])
    );
    ("approvals_reviewer", approvals_reviewer_check);
    ("destructive_enabled", FBool);
    ("open_world_enabled", FBool);
    ("default_tools_approval_mode", app_tool_approval_check);
    ("default_tools_enabled", FBool);
    ( "tools",
      FStructMapOf
        ( "AppToolsConfig",
          "AppToolConfig",
          [
            ("enabled", FBool);
            ("approval_mode", app_tool_approval_check);
            ("approvals_reviewer", approvals_reviewer_check);
          ] ) );
    ( "links",
      FStructMapOf
        ( "AppLinksConfig",
          "AppLinkConfig",
          [
            ("approvals_reviewer", approvals_reviewer_check);
            ("default_tools_approval_mode", app_tool_approval_check);
          ] ) );
  ]

(* ConfigProfile (profile_toml.rs) fields, declaration order *)
let profile_fields =
  [
    ("model", FString);
    ("service_tier", FString);
    ("model_provider", FString);
    ("approval_policy", FApproval);
    ("approvals_reviewer", approvals_reviewer_check);
    ("sandbox_mode",
     FDeriveEnum
       ("SandboxMode", [ "read-only"; "workspace-write"; "danger-full-access" ]));
    ("model_reasoning_effort", FReasoningEffort);
    ("plan_mode_reasoning_effort", FReasoningEffort);
    ("model_reasoning_summary",
     FDeriveEnum ("ReasoningSummary", [ "auto"; "concise"; "detailed"; "none" ]));
    ("model_verbosity", FDeriveEnum ("Verbosity", [ "low"; "medium"; "high" ]));
    ("model_catalog_json", FPath);
    ("personality",
     FDeriveEnum ("Personality", [ "none"; "friendly"; "pragmatic" ]));
    ("chatgpt_base_url", FString);
    ("model_instructions_file", FPath);
    ("js_repl_node_path", FPath);
    ("js_repl_node_module_dirs", FPathList);
    ("experimental_compact_prompt_file", FPath);
    ("include_permissions_instructions", FBool);
    ("include_apps_instructions", FBool);
    ("include_collaboration_mode_instructions", FBool);
    ("include_environment_context", FBool);
    ("include_environment_context_time", FBool);
    ("experimental_use_unified_exec_tool", FBool);
    ("tools", tools_toml_check);
    ("web_search",
     FDeriveEnum ("WebSearchMode", [ "disabled"; "cached"; "indexed"; "live" ]));
    ("analytics", FTable ("AnalyticsConfigToml", [ ("enabled", FBool) ]));
    ( "tui",
      FTable
        ( "ProfileTui",
          [
            ( "session_picker_view",
              FDeriveEnum
                ("SessionPickerViewMode", [ "comfortable"; "dense" ]) );
          ] ) );
    ( "windows",
      FTable
        ( "WindowsToml",
          [
            ( "sandbox",
              FDeriveEnum
                ( "WindowsSandboxModeToml",
                  [ "elevated"; "unelevated"; "mxc" ] ) );
            ("allow_mxc", FBool);
          ] ) );
    ("features", FFeatures);
    ("oss_provider", FString);
  ]

let remaining_field_checks : (string * field_check) list =
  [
    ("daybreak", FBool);
    ( "model_auto_compact_token_limit_scope",
      FDeriveEnum
        ("AutoCompactTokenLimitScope", [ "total"; "body_after_prefix" ]) );
    ("model_post_turn_compact_threshold_percent", FInt "u8");
    ( "auto_review",
      FTable
        ( "AutoReviewToml",
          [
            ("timeout_ms", FInt "u32");
            ("circuit_break_action",
             FDeriveEnum ("CircuitBreakAction", [ "default"; "strict" ]));
            ("policy", FString);
            ("experimental_conversation_history_prompt", FString);
            ("conversation_history_max_output_tokens", FNonZero "usize");
          ] ) );
    ( "browser_use",
      FTable
        ( "BrowserUseConfigToml",
          [
            ("allow_history_access", FBool);
            ( "default_origin_policy",
              FTable
                ( "BrowserUseOriginPolicyConfigToml",
                  [
                    ("access", FDeriveEnum ("AllowDenyRequirementToml", [ "allow"; "deny" ]));
                    ("downloads", FDeriveEnum ("AllowDenyRequirementToml", [ "allow"; "deny" ]));
                    ("uploads", FDeriveEnum ("AllowDenyRequirementToml", [ "allow"; "deny" ]));
                    ("full_cdp_access", FDeriveEnum ("AllowDenyRequirementToml", [ "allow"; "deny" ]));
                  ] ) );
            ( "origins",
              FMapOf
                ( "BrowserUseOriginPolicyConfigToml",
                  [
                    ("access", FDeriveEnum ("AllowDenyRequirementToml", [ "allow"; "deny" ]));
                    ("downloads", FDeriveEnum ("AllowDenyRequirementToml", [ "allow"; "deny" ]));
                    ("uploads", FDeriveEnum ("AllowDenyRequirementToml", [ "allow"; "deny" ]));
                    ("full_cdp_access", FDeriveEnum ("AllowDenyRequirementToml", [ "allow"; "deny" ]));
                  ] ) );
          ] ) );
    ( "computer_use",
      FTable
        ( "ComputerUseConfigToml",
          [
            ("default_app_access", FDeriveEnum ("AllowDenyRequirementToml", [ "allow"; "deny" ]));
            ( "macos",
              FTable
                ( "ComputerUseMacosConfigToml",
                  [ ("bundle_ids",
                    FDeriveEnumMap
                      ("AllowDenyRequirementToml", [ "allow"; "deny" ])) ] ) );
            ( "windows",
              FTable
                ( "ComputerUseWindowsConfigToml",
                  [
                    ("aumids",
                     FDeriveEnumMap
                       ("AllowDenyRequirementToml", [ "allow"; "deny" ]));
                    ( "exes",
                      FArrayTableReq
                        ( "ComputerUseWindowsExeConfigToml",
                          [ "publisher_name"; "product_name"; "access" ],
                          [
                            ("publisher_name", FString);
                            ("product_name", FString);
                            ("binary_name", FString);
                            ("access", FDeriveEnum ("AllowDenyRequirementToml", [ "allow"; "deny" ]));
                          ] ) );
                  ] ) );
          ] ) );
    ("allow_symlinked_codex_home", FBool);
    ("default_permissions", FString);
    ("permissions", FPermissionProfiles);
    ("model_instructions_file", FPath);
    ("compact_prompt", FString);
    ("forced_chatgpt_workspace_id", FWorkspaceIds);
    ( "mcp_enterprise_managed_auth",
      FTableDeny
        ( "McpEnterpriseManagedAuthConfig",
          [ "idp" ],
          [
            ( "idp",
              FTableDeny
                ( "McpServerIdpOAuthConfig",
                  [ "issuer"; "client_id" ],
                  [
                    ("issuer", FString);
                    ("client_id", FString);
                    ("client_secret", FString);
                    ( "token_endpoint_auth_method",
                      FDeriveEnum
                        ( "McpEmaTokenEndpointAuthMethod",
                          [ "client_secret_basic"; "client_secret_post" ] ) );
                  ] ) );
          ] ) );
    ("mcp_optional_startup_grace_ms", FInt "u64");
    ("thread_unload_delay_secs", FInt "u64");
    ("js_repl_node_path", FPath);
    ("js_repl_node_module_dirs", FPathList);
    ("profiles", FMapOf ("ConfigProfile", profile_fields));
    ( "rollout_trace",
      FTable
        ( "RolloutTraceToml",
          [ ("max_payload_bytes", FInt "usize"); ("max_bytes", FInt "u64") ]
        ) );
    ( "tui",
      FTableFlattenKeys
        ( "Tui",
          [ "notifications"; "notification_method"; "notification_condition" ],
          tui_fields ) );
    ("model_catalog_json", FPath);
    ("apps_mcp_product_sku", FString);
    ( "responses",
      FTable
        ( "ResponsesToml",
          [
            ( "process_mode",
              FDeriveEnum
                ( "ResponseProcessMode",
                  [ "streaming"; "after_complete_response" ] ) );
          ] ) );
    ("responses_api_metadata", FStringMap);
    ( "orchestrator",
      FTable
        ( "OrchestratorToml",
          [
            ("skills", FTable ("FeatureToggleToml", feature_toggle_fields));
            ("mcp", FTable ("FeatureToggleToml", feature_toggle_fields));
          ] ) );
    ( "cloud",
      FTable
        ( "CloudToml",
          [ ("skills", FTable ("FeatureToggleToml", feature_toggle_fields)) ]
        ) );
    ( "audio",
      FTable
        ( "RealtimeAudioToml",
          [
            ("microphone_channel", FMicrophoneChannels);
            ("microphone", FString);
            ("speaker", FString);
          ] ) );
    ("experimental_realtime_ws_base_url", FString);
    ("experimental_realtime_webrtc_call_base_url", FString);
    ("experimental_realtime_ws_model", FString);
    ( "realtime",
      FTable
        ( "RealtimeToml",
          [
            ( "version",
              FDeriveEnum
                ("RealtimeConversationVersion", [ "v1"; "v2"; "v3" ]) );
            ( "type",
              FDeriveEnum
                ("RealtimeWsMode", [ "conversational"; "transcription" ]) );
            ( "transport",
              FDeriveEnum ("RealtimeTransport", [ "webrtc"; "websocket" ]) );
            ("voice", FString);
          ] ) );
    ("experimental_realtime_ws_backend_prompt", FString);
    ("experimental_realtime_ws_startup_context", FString);
    ("experimental_realtime_start_instructions", FString);
    ("experimental_thread_store_endpoint", FString);
    ("experimental_thread_store", FThreadStore);
    ("tools", tools_toml_check);
    ( "tool_suggest",
      FTable
        ( "ToolSuggestConfig",
          [
            ( "discoverables",
              FArrayTableReq
                ( "ToolSuggestDiscoverable",
                  [ "type"; "id" ],
                  [
                    (* ToolSuggestDiscoverableType is a derive
                       enum (round 72): a non-string is
                       "expected enum
                       ToolSuggestDiscoverableType", not the
                       unit-variant wording, and a datetime
                       deserializes as its string spelling *)
                    ( "type",
                      FDeriveEnum
                        ( "ToolSuggestDiscoverableType",
                          [ "connector"; "plugin" ] ) );
                    ("id", FString);
                  ] ) );
            ( "disabled_tools",
              FArrayTableReq
                ( "ToolSuggestDisabledTool",
                  [ "type"; "id" ],
                  [
                    (* ToolSuggestDiscoverableType is a derive
                       enum (round 72): a non-string is
                       "expected enum
                       ToolSuggestDiscoverableType", not the
                       unit-variant wording, and a datetime
                       deserializes as its string spelling *)
                    ( "type",
                      FDeriveEnum
                        ( "ToolSuggestDiscoverableType",
                          [ "connector"; "plugin" ] ) );
                    ("id", FString);
                  ] ) );
          ] ) );
    ( "code_mode",
      FTable ("CodeModeToml", [ ("heartbeat_interval_s", FInt "u32") ]) );
    ( "agents",
      FAgentsRoles
        ( [
            ("enabled", FBool);
            ("max_concurrent_threads_per_session", FInt "usize");
            ("max_threads", FInt "usize");
            ("max_depth", FInt "i32");
            ("default_subagent_model", FString);
            ("default_subagent_reasoning_effort", FReasoningEffort);
            ("job_max_runtime_seconds", FInt "u64");
            ("interrupt_message", FBool);
          ],
          [
            ("description", FString);
            ("config_file", FPath);
            ("nickname_candidates", FStringList);
          ] ) );
    ( "goals",
      FTable
        ("GoalsToml", [ ("max_goal_token_budget", FNonZero "u64") ]) );
    ( "memories",
      FTable
        ( "MemoriesToml",
          [
            (* MemoryVersion is a derive enum (round 71): a
               non-string is "expected enum MemoryVersion", not
               the unit-variant wording, and a datetime
               deserializes as its string spelling *)
            ("version", FDeriveEnum ("MemoryVersion", [ "v1"; "v2" ]));
            ("dual_write", FBool);
            ("disable_on_external_context", FBool);
            ("generate_memories", FBool);
            ("use_memories", FBool);
            ("dedicated_tools", FBool);
            ("max_raw_memories_for_consolidation", FInt "usize");
            ("max_unused_days", FInt "i64");
            ("max_rollout_age_days", FInt "i64");
            ("max_rollouts_per_startup", FInt "usize");
            ("min_rollout_idle_hours", FInt "i64");
            ("min_rate_limit_remaining_percent", FInt "i64");
            ("extract_model", FString);
            ("consolidation_model", FString);
            ("consolidation_service_tier", FString);
          ] ) );
    ( "skills",
      FTable
        ( "SkillsConfig",
          [
            ( "catalog_layout",
              FDeriveEnum
                ( "SkillCatalogLayout",
                  [ "legacy"; "descriptions"; "descriptions_and_names" ] )
            );
            ( "bundled",
              FTable ("BundledSkillsConfig", [ ("enabled", FBool) ]) );
            ("include_instructions", FBool);
            ("max_context_tokens", FNonZero "usize");
            ( "config",
              FArrayTableReq
                ( "SkillConfig",
                  [ "enabled" ],
                  [
                    ("path", FPath);
                    ("name", FString);
                    ("enabled", FBool);
                  ] ) );
          ] ) );
    ("hooks", FHooks);
    ( "plugins",
      FPlugins
        ( [ ("enabled", FBool) ],
          [
            ("enabled", FBool);
            ("remote_plugin_id", FString);
            ("release_id", FString);
            ("auto_provision", FBool);
            ( "mcp_servers",
              FMapOf
                ( "PluginMcpServerConfig",
                  [
                    ("enabled", FBool);
                    (* ema_auth: custom IgnoredAny decode, any
                       value marks the retired overlay (round
                       68; was missing, so a duplicate ema_auth
                       was silently dropped) *)
                    ("ema_auth", FAny);
                    ( "default_tools_approval_mode",
                      app_tool_approval_check );
                    ("enabled_tools", FStringList);
                    ("disabled_tools", FStringList);
                    (* tools was missing too: per-tool approval
                       modes and output_token_limit were never
                       shape-checked (fail-open) *)
                    ( "tools",
                      FMapOf
                        ( "McpServerToolConfig",
                          [
                            ( "approval_mode",
                              app_tool_approval_check );
                            ( "output_token_limit",
                              FNonZero "usize" );
                          ] ) );
                  ] ) );
            ("apps", FMapOf ("AppConfig", app_config_fields));
          ] ) );
    ( "marketplaces",
      FMapOf
        ( "MarketplaceConfig",
          [
            ("auto_update", FBool);
            ("last_updated", FString);
            ("last_revision", FString);
            (* MarketplaceSourceType is a derive enum: non-string
               is the "expected enum" wording, datetime decodes
               as its spelling (round 69) *)
            ( "source_type",
              FDeriveEnum ("MarketplaceSourceType", [ "git"; "local" ]) );
            ("source", FString);
            (* serde rename = "ref": the table previously named
               the Rust field ref_name, so an ill-typed or
               duplicate `ref` loaded silently (fail-open,
               round 69) and ref_name was wrongly checked *)
            ("ref", FString);
            ("sparse_paths", FStringList);
          ] ) );
    ("suppress_unstable_features_warning", FBool);
    ( "ghost_snapshot",
      FTable
        ( "GhostSnapshotToml",
          [
            ("ignore_large_untracked_files", FInt "i64");
            ("ignore_large_untracked_dirs", FInt "i64");
            ("disable_warnings", FBool);
          ] ) );
    ("disable_paste_burst", FBool);
    ( "analytics",
      FTable ("AnalyticsConfigToml", [ ("enabled", FBool) ]) );
    ( "feedback",
      FTable ("FeedbackConfigToml", [ ("enabled", FBool) ]) );
    ("apps", FApps (apps_default_fields, app_config_fields));
    ("desktop", FMapAny);
    ( "otel",
      FTable
        ( "OtelConfigToml",
          [
            ("headers_helper", FString);
            ("headers_helper_refresh_interval_ms", FNonZero "u64");
            ( "tool_result",
              FTable
                ( "ToolResultLogConfig",
                  [ ("max_bytes", FInt "usize") ] ) );
            ("log_sse_deltas", FBool);
            ("log_user_prompt", FBool);
            ("log_agent_responses", FBool);
            ("log_guardian_assessments", FBool);
            ("environment", FString);
            ("exporter", FOtelExporter);
            ("trace_exporter", FOtelExporter);
            ("metrics_exporter", FOtelExporter);
            ("span_attributes", FStringMap);
            ("resource_attributes", FStringMap);
            ("tracestate", FNestedStringMap);
          ] ) );
    ( "windows",
      FTable
        ( "WindowsToml",
          [
            ( "sandbox",
              FDeriveEnum
                ( "WindowsSandboxModeToml",
                  [ "elevated"; "unelevated"; "mxc" ] ) );
            ("allow_mxc", FBool);
          ] ) );
    ( "notice",
      FTable
        ( "Notice",
          [
            ("hide_gov_cloud_guidance", FBool);
            ("hide_full_access_warning", FBool);
            ("hide_world_writable_warning", FBool);
            ("fast_default_opt_out", FBool);
            ("hide_rate_limit_model_nudge", FBool);
            ("hide_gpt5_1_migration_prompt", FBool);
            ("hide_gpt-5.1-codex-max_migration_prompt", FBool);
            ("model_migrations", FStringMap);
            ( "external_config_migration_prompts",
              FTable
                ( "ExternalConfigMigrationPrompts",
                  [
                    ("home", FBool);
                    ("home_last_prompted_at", FInt "i64");
                    ("projects", FBoolMap);
                    ("project_last_prompted_at", FIntMap "i64");
                  ] ) );
          ] ) );
    ("experimental_compact_prompt_file", FPath);
    ("experimental_use_unified_exec_tool", FBool);
  ]

(* Validate one top-level entry; fields with typed extraction
   reuse their decoders, the rest use the table above. *)
let validate_field root (key, value) =
  let ignore_result r =
    match r with Ok _ -> Ok () | Error _ as e -> e
  in
  match key with
  | "model" | "review_model" | "model_provider" | "instructions"
  | "developer_instructions" | "profile" | "service_tier"
  | "chatgpt_base_url" | "openai_base_url" | "oss_provider"
  | "mcp_oauth_callback_url" ->
      check_value [ key ] FString value
  | "sqlite_home" | "log_dir" -> check_value [ key ] FPath value
  | "model_context_window" | "model_auto_compact_token_limit" ->
      check_value [ key ] (FInt "i64") value
  | "project_doc_max_bytes" | "tool_output_token_limit" ->
      check_value [ key ] (FInt "usize") value
  | "background_terminal_max_timeout" ->
      check_value [ key ] (FInt "u64") value
  | "mcp_oauth_callback_port" -> check_value [ key ] (FInt "u16") value
  | "allow_login_shell" | "include_permissions_instructions"
  | "include_apps_instructions"
  | "include_collaboration_mode_instructions"
  | "include_environment_context" | "include_environment_context_time"
  | "hide_agent_reasoning" | "show_raw_agent_reasoning"
  | "check_for_update_on_startup" ->
      check_value [ key ] FBool value
  | "notify" | "project_doc_fallback_filenames" | "project_root_markers"
    ->
      check_value [ key ] FStringList value
  | "approval_policy" -> ignore_result (decode_approval_policy root)
  | "approvals_reviewer" ->
      check_value [ key ]
        approvals_reviewer_check value
  | "sandbox_mode" ->
      check_value [ key ]
        (FDeriveEnum
           ( "SandboxMode",
             [ "read-only"; "workspace-write"; "danger-full-access" ] ))
        value
  | "sandbox_workspace_write" ->
      ignore_result (decode_sandbox_workspace_write root)
  | "forced_login_method" ->
      check_value [ key ]
        (FDeriveEnum ("ForcedLoginMethod", [ "chatgpt"; "api" ])) value
  | "cli_auth_credentials_store" ->
      check_value [ key ]
        (FDeriveEnum
           ( "AuthCredentialsStoreMode",
             [ "file"; "keyring"; "auto"; "ephemeral" ] ))
        value
  | "mcp_servers" ->
      ignore_result (decode_map root "mcp_servers" decode_mcp_server)
  | "mcp_oauth_credentials_store" ->
      check_value [ key ]
        (FDeriveEnum
           ( "OAuthCredentialsStoreMode",
             [ "auto"; "file"; "keyring"; "disabled" ] ))
        value
  | "model_providers" -> ignore_result (decode_model_providers root)
  | "history" -> ignore_result (decode_history root)
  | "file_opener" ->
      check_value [ key ]
        (FDeriveEnum
           ( "UriBasedFileOpener",
             [ "vscode"; "vscode-insiders"; "windsurf"; "cursor"; "none" ] ))
        value
  | "model_reasoning_effort" | "plan_mode_reasoning_effort" -> (
      match value with
      | T.String "" -> err [ key ] "reasoning_effort must not be empty"
      | T.String _ -> Ok ()
      | v -> invalid_type [ key ] v "a string")
  | "model_reasoning_summary" ->
      check_value [ key ]
        (FDeriveEnum
           ("ReasoningSummary", [ "auto"; "concise"; "detailed"; "none" ]))
        value
  | "model_verbosity" ->
      check_value [ key ] (FDeriveEnum ("Verbosity", [ "low"; "medium"; "high" ]))
        value
  | "personality" ->
      check_value [ key ]
        (FDeriveEnum ("Personality", [ "none"; "friendly"; "pragmatic" ])) value
  | "projects" -> ignore_result (decode_projects root)
  | "web_search" ->
      check_value [ key ]
        (FDeriveEnum
           ("WebSearchMode", [ "disabled"; "cached"; "indexed"; "live" ]))
        value
  | "features" -> ignore_result (decode_features root)
  | "shell_environment_policy" ->
      ignore_result (decode_shell_environment_policy root)
  | _ -> (
      match List.assoc_opt key remaining_field_checks with
      | Some check -> check_value [ key ] check value
      | None -> Ok ())

(* Duplicated known fields at the ConfigToml root are
   duplicate-field errors before the second value decodes,
   as the serde generated visitor for ConfigToml does (no
   rename / alias / flatten at the root upstream, so the
   known set is exactly the 109 declared fields below, in
   declaration order; rounds 79-84 pinned the nested
   clusters first, round 85 completes the root: every
   other known field was previously checked twice and
   extraction kept the first sighting, fail-open).  An
   ill-typed first sighting errors first, in document
   order; unknown keys stay ignored repeated. *)
let config_toml_root_fields =
  [
    "model";
    "daybreak";
    "review_model";
    "model_provider";
    "model_context_window";
    "model_auto_compact_token_limit";
    "model_auto_compact_token_limit_scope";
    "model_post_turn_compact_threshold_percent";
    "approval_policy";
    "approvals_reviewer";
    "auto_review";
    "browser_use";
    "computer_use";
    "shell_environment_policy";
    "allow_login_shell";
    "sandbox_mode";
    "allow_symlinked_codex_home";
    "sandbox_workspace_write";
    "default_permissions";
    "permissions";
    "notify";
    "instructions";
    "developer_instructions";
    "include_permissions_instructions";
    "include_apps_instructions";
    "include_collaboration_mode_instructions";
    "include_environment_context";
    "include_environment_context_time";
    "model_instructions_file";
    "compact_prompt";
    "forced_chatgpt_workspace_id";
    "forced_login_method";
    "cli_auth_credentials_store";
    "mcp_servers";
    "mcp_enterprise_managed_auth";
    "mcp_oauth_credentials_store";
    "mcp_oauth_callback_port";
    "mcp_oauth_callback_url";
    "mcp_optional_startup_grace_ms";
    "model_providers";
    "project_doc_max_bytes";
    "project_doc_fallback_filenames";
    "tool_output_token_limit";
    "background_terminal_max_timeout";
    "thread_unload_delay_secs";
    "js_repl_node_path";
    "js_repl_node_module_dirs";
    "profile";
    "profiles";
    "history";
    "rollout_trace";
    "sqlite_home";
    "log_dir";
    "file_opener";
    "tui";
    "hide_agent_reasoning";
    "show_raw_agent_reasoning";
    "model_reasoning_effort";
    "plan_mode_reasoning_effort";
    "model_reasoning_summary";
    "model_verbosity";
    "model_catalog_json";
    "personality";
    "service_tier";
    "chatgpt_base_url";
    "apps_mcp_product_sku";
    "responses";
    "responses_api_metadata";
    "orchestrator";
    "cloud";
    "openai_base_url";
    "audio";
    "experimental_realtime_ws_base_url";
    "experimental_realtime_webrtc_call_base_url";
    "experimental_realtime_ws_model";
    "realtime";
    "experimental_realtime_ws_backend_prompt";
    "experimental_realtime_ws_startup_context";
    "experimental_realtime_start_instructions";
    "experimental_thread_store_endpoint";
    "experimental_thread_store";
    "projects";
    "web_search";
    "tools";
    "tool_suggest";
    "code_mode";
    "agents";
    "goals";
    "memories";
    "skills";
    "hooks";
    "plugins";
    "marketplaces";
    "features";
    "suppress_unstable_features_warning";
    "ghost_snapshot";
    "project_root_markers";
    "check_for_update_on_startup";
    "disable_paste_burst";
    "analytics";
    "feedback";
    "apps";
    "desktop";
    "otel";
    "windows";
    "notice";
    "experimental_compact_prompt_file";
    "experimental_use_unified_exec_tool";
    "oss_provider";
  ]

let validate_fields_in_document_order root entries =
  let rec go seen = function
    | [] -> Ok ()
    | (key, value) :: rest ->
        if
          List.mem key config_toml_root_fields
          && List.mem key seen
        then err [] (Printf.sprintf "duplicate field `%s`" key)
        else (
          match validate_field root (key, value) with
          | Ok () -> go (key :: seen) rest
          | Error _ as e -> e)
  in
  go [] entries


let decode root =
  match root with
  | T.Table entries ->
      let* () = validate_fields_in_document_order root entries in
      let* model = opt_string root "model" in
      let* review_model = opt_string root "review_model" in
      let* model_provider = opt_string root "model_provider" in
      let* model_context_window = opt_int root "model_context_window" in
      let* model_auto_compact_token_limit =
        opt_int root "model_auto_compact_token_limit"
      in
      let* approval_policy = decode_approval_policy root in
      let* approvals_reviewer =
        opt_derive_enum root "approvals_reviewer" "ApprovalsReviewer" approvals_reviewer_of_string
          [ "user"; "auto_review" ]
      in
      let* sandbox_mode =
        opt_derive_enum root "sandbox_mode" "SandboxMode" sandbox_mode_of_string
          [ "read-only"; "workspace-write"; "danger-full-access" ]
      in
      let* sandbox_workspace_write = decode_sandbox_workspace_write root in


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
        opt_derive_enum root "forced_login_method" "ForcedLoginMethod" forced_login_method_of_string
          [ "chatgpt"; "api" ]
      in
      let* cli_auth_credentials_store =
        opt_derive_enum root "cli_auth_credentials_store"
          "AuthCredentialsStoreMode" auth_store_of_string
          [ "file"; "keyring"; "auto"; "ephemeral" ]
      in
      let* mcp_servers = decode_map root "mcp_servers" decode_mcp_server in
      let* mcp_oauth_credentials_store =
        opt_derive_enum root "mcp_oauth_credentials_store"
          "OAuthCredentialsStoreMode" oauth_store_of_string
          [ "auto"; "file"; "keyring"; "disabled" ]
      in
      let* mcp_oauth_callback_port = opt_int_at ~expected:"u16" [] root "mcp_oauth_callback_port" in
      let* mcp_oauth_callback_url =
        opt_string root "mcp_oauth_callback_url"
      in
      let* model_providers = decode_model_providers root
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
      let* history = decode_history root in


      let* sqlite_home = opt_string root "sqlite_home" in
      let* log_dir = opt_string root "log_dir" in
      let* file_opener =
        opt_derive_enum root "file_opener" "UriBasedFileOpener"
          file_opener_of_string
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
            err [ key ] "reasoning_effort must not be empty"
        | Some (T.String s) -> Ok (Some (reasoning_effort_of_string s))
        | Some v -> invalid_type [ key ] v "a string"
      in
      let* model_reasoning_effort = effort "model_reasoning_effort" in
      let* plan_mode_reasoning_effort = effort "plan_mode_reasoning_effort" in
      let* model_reasoning_summary =
        opt_derive_enum root "model_reasoning_summary" "ReasoningSummary" reasoning_summary_of_string
          [ "auto"; "concise"; "detailed"; "none" ]
      in
      let* model_verbosity =
        opt_derive_enum root "model_verbosity" "Verbosity" verbosity_of_string
          [ "low"; "medium"; "high" ]
      in
      let* personality =
        opt_derive_enum root "personality" "Personality" personality_of_string
          [ "none"; "friendly"; "pragmatic" ]
      in
      let* service_tier = opt_string root "service_tier" in
      let* chatgpt_base_url = opt_string root "chatgpt_base_url" in
      let* openai_base_url = opt_string root "openai_base_url" in
      let* projects = decode_projects root in


      let* web_search =
        opt_derive_enum root "web_search" "WebSearchMode" web_search_mode_of_string
          [ "disabled"; "cached"; "indexed"; "live" ]
      in
      let* features = decode_features root in


      let* shell_environment_policy = decode_shell_environment_policy root in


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
