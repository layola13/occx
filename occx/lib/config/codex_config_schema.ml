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
   (Codex_config_fields, 109 ConfigToml fields) plus the enum
   definitions transcribed in Codex_config_types.  This is a skeleton:
   nested struct definitions (Tui, ToolsToml, PermissionsToml, ...) are
   emitted as open objects until those types are transcribed -- marked
   STUB at [nested_definitions].  The generator interface
   (config_schema_json : unit -> string) matches upstream's shape so a
   `debug`/codegen command can consume it unchanged. *)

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
  | "i64" | "i32" | "u64" | "usize" | "u16" | "u8" -> type_schema "integer"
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
let structured_feature_keys =
  [
    "code_mode";
    "code_mode_host";
    "non_prefixed_mcp_tool_names";
    "guardianv2";
    "guardianv3";
    "multi_agent_v2";
    "network_proxy";
    "send_message_to_user_async";
    "sleep_tool";
    "runtime_agent_instances";
  ]

let features_schema =
  let properties =
    List.map
      (fun key ->
        let schema =
          if List.mem key structured_feature_keys then
            Obj
              [
                ( "anyOf",
                  Arr [ type_schema "boolean"; type_schema "object" ] );
              ]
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

(* mcp_servers_schema (schema.rs): map of RawMcpServerConfig.
   STUB: RawMcpServerConfig's full property set (mcp_types.rs) is
   represented by the core fields decoded in Codex_config_types. *)
let mcp_servers_schema =
  let server =
    Obj
      [
        ("type", Str "object");
        ( "properties",
          Obj
            (List.map
               (fun (name, t) -> (name, type_schema t))
               [
                 ("command", "string");
                 ("url", "string");
                 ("cwd", "string");
                 ("bearer_token_env_var", "string");
                 ("enabled", "boolean");
                 ("required", "boolean");
                 ("startup_timeout_sec", "number");
                 ("tool_timeout_sec", "number");
                 ("environment_id", "string");
               ]
            @ [
                ("args", Obj [ ("type", Str "array") ]);
                ("enabled_tools", Obj [ ("type", Str "array") ]);
                ("disabled_tools", Obj [ ("type", Str "array") ]);
                ("env", Obj [ ("type", Str "object") ]);
                ("env_vars", Obj [ ("type", Str "array") ]);
                ("http_headers", Obj [ ("type", Str "object") ]);
                ("env_http_headers", Obj [ ("type", Str "object") ]);
                ( "default_tools_approval_mode",
                  enum_schema [ "auto"; "prompt"; "writes"; "approve" ] );
              ]) );
      ]
  in
  Obj
    [
      ("type", Str "object");
      ("additionalProperties", server);
    ]

(* STUB: nested struct definitions (Tui, ToolsToml, AgentsToml,
   PermissionsToml, HooksToml, OtelConfigToml, WindowsToml, Notice,
   ModelProviderInfo full shape, ConfigProfile, ...) are open objects
   until those types are transcribed from types.rs / profile_toml.rs /
   permissions_toml.rs / hook_config.rs. *)
let nested_definitions =
  [
    "AutoReviewToml";
    "BrowserUseConfigToml";
    "ComputerUseConfigToml";
    "PermissionsToml";
    "ShellEnvironmentPolicyToml";
    "SandboxWorkspaceWrite";
    "History";
    "Tui";
    "ToolsToml";
    "AgentsToml";
    "GoalsToml";
    "MemoriesToml";
    "SkillsConfig";
    "HooksToml";
    "PluginsConfigToml";
    "AnalyticsConfigToml";
    "FeedbackConfigToml";
    "AppsConfigToml";
    "OtelConfigToml";
    "WindowsToml";
    "Notice";
    "ConfigProfile";
    "ProjectConfig";
    "ModelProviderInfo";
  ]

let config_schema () =
  let properties =
    List.map
      (fun (field : F.field) -> (field.name, schema_of_field field))
      F.config_toml_fields
  in
  let definitions =
    List.map (fun (name, values) -> (name, enum_schema values)) enum_definitions
    @ [
        ("FeaturesToml", features_schema);
        ("McpServers", mcp_servers_schema);
      ]
    @ List.map
        (fun name -> (name, Obj [ ("type", Str "object") ]))
        nested_definitions
  in
  Obj
    [
      ("$schema", Str "http://json-schema.org/draft-07/schema#");
      ("title", Str "ConfigToml");
      ("type", Str "object");
      ("properties", Obj properties);
      ("additionalProperties", Bool false);
      ("definitions", Obj definitions);
    ]

let config_schema_json () =
  json_to_string (canonicalize (config_schema ())) ^ "\n"
