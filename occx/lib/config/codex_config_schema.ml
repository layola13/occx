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
   properties instead of open objects.  Remaining gap vs schemars:
   doc-comment descriptions, format/minimum annotations and
   untagged-enum anyOf shapes are not reproduced (registered STUB).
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
                  | "i64" | "i32" | "u64" | "u32" | "usize" | "u16" | "u8"
                  | "NonZeroU64" | "NonZeroUsize" ->
                      type_schema "integer"
                  | "f64" | "f32" -> type_schema "number"
                  | "Duration" -> type_schema "number"
                  | name -> (
                      match Codex_config_surface.find_type name with
                      | Some _ -> ref_schema name
                      | None -> Obj [])))))

(* mcp_servers_schema (schema.rs): map of RawMcpServerConfig, full
   property set from the surface inventory. *)
let mcp_servers_schema =
  let properties =
    match Codex_config_surface.find_type "RawMcpServerConfig" with
    | Some item ->
        List.map
          (fun (f : Codex_config_surface.field) ->
            ( (if f.serde_rename <> "" then f.serde_rename else f.fname),
              schema_of_rust_type f.rust_type ))
          item.fields
    | None -> []
  in
  Obj
    [
      ("type", Str "object");
      ( "additionalProperties",
        Obj [ ("type", Str "object"); ("properties", Obj properties) ] );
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
      Obj [ ("type", Str "object"); ("properties", Obj properties) ]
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
      enum_schema values
  | _ -> Obj []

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
      (fun (field : F.field) -> (field.name, schema_of_field field))
      F.config_toml_fields
  in
  let definitions =
    List.map (fun (name, values) -> (name, enum_schema values)) enum_definitions
    @ [
        ("FeaturesToml", features_schema);
        ("McpServers", mcp_servers_schema);
      ]
    @ nested_definitions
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

(* write_config_schema (schema.rs) + config-schema main default path *)
let write_config_schema path =
  let oc = open_out_bin path in
  output_string oc (config_schema_json ());
  close_out oc

let default_schema_out_path = "core/config.schema.json"
