(* Completeness deepening round 23 (2026-12-25, tools
   line): named/fn/non-fn/impl/module-declaration/
   re-export/derive layers are closed, so this round
   opens the next sibling-attribute layer -- every
   #[serde(...)] attribute, the wire-format surface
   (rename/tag/skip/default/flatten) each owning-crate
   type, variant and field declares.  Masked census
   over the 18 owning crates (upstream 52baeae;
   string/comment/char-literal masked) finds 467
   serde attributes (68 source files; 567 key slots
   over 16 distinct keys -- default 172, rename_all
   147, skip_serializing_if 133, rename 41,
   deny_unknown_fields 20, tag 12, untagged 9;
   owners 180 container / 274 field / 13 variant;
   one multiline attribute, one inline tuple-field
   attribute in ByteChunk, the rest single-line at
   line start after indent; 371 headers absent
   verbatim from prior body text, 96 already present
   in production bodies and re-bodied here so the
   layer denominator closes).  This module bodies
   the remaining crates (tools, file-system, file-search, shell-command, execpolicy, git-utils, ext/goal; apply-patch and file-watcher have none) share (103 occurrences) semantic 1:1:
   each attribute is a real binding returning its
   source, header verbatim (whitespace outside string
   literals collapsed), ordered serde keys, owner
   kind and owner declaration line verbatim
   (whitespace collapsed).  Host effects stay with
   the caller via [run]'s check callback.  ococ
   overlap: ococ has no serde-attribute surface;
   registered only, no replacement.  cfg/allow/
   expect/error/instrument attributes and private
   [use] imports are later layers, not claimed. *)

type serde_attr = {
  source : string; header : string;
  keys : string list; owner_kind : string;
  owner : string; }
let bodied_occurrences = 103
let run ~check attr = check attr
let count_kind kind attrs =
  List.length (List.filter (fun a -> a.owner_kind = kind) attrs)
let has_key key attr = List.mem key attr.keys
let count_key key attrs =
  List.length (List.filter (has_key key) attrs)
let total_keys_of attrs =
  List.fold_left (fun acc a -> acc + List.length a.keys) 0 attrs
let owner_name attr =
  let o = attr.owner in
  let rec find kw i =
    let k = String.length kw in
    if i + k > String.length o then None
    else if String.sub o i k = kw then Some (i + k)
    else find kw (i + 1)
  in
  let ident_from start =
    let rec stop i =
      if i >= String.length o then i
      else
        match o.[i] with
        | ' ' | '<' | '(' | '{' | ';' | ':' | ',' -> i
        | _ -> stop (i + 1)
    in
    String.sub o start (stop start - start)
  in
  if attr.owner_kind = "container" then
    match find "struct " 0 with
    | Some i -> ident_from i
    | None ->
      (match find "enum " 0 with
       | Some i -> ident_from i | None -> ident_from 0)
  else if String.length o > 4 && String.sub o 0 4 = "pub " then
    let rest = String.sub o 4 (String.length o - 4) in
    if String.length rest > 2 && String.sub rest 0 2 = "r#" then
      ident_from 6
    else ident_from 4
  else ident_from 0
let find_owner name attrs =
  List.filter (fun a -> owner_name a = name) attrs

module ExecpolicySrcExecpolicycheck = struct
  let serde_exec_policy_check_output () : serde_attr =
    { source = "execpolicy/src/execpolicycheck.rs";
      header = "#[serde(rename_all = \"camelCase\")]";
      keys = ["rename_all"]; owner_kind = "container";
      owner = "struct ExecPolicyCheckOutput<'a> {" }
  let serde_matched_rules () : serde_attr =
    { source = "execpolicy/src/execpolicycheck.rs";
      header = "#[serde(rename = \"matchedRules\")]";
      keys = ["rename"]; owner_kind = "field";
      owner = "matched_rules: &'a [RuleMatch]," }
  let serde_decision () : serde_attr =
    { source = "execpolicy/src/execpolicycheck.rs";
      header = "#[serde(skip_serializing_if = \"Option::is_none\")]";
      keys = ["skip_serializing_if"]; owner_kind = "field";
      owner = "decision: Option<Decision>," }
  let all = [
    serde_exec_policy_check_output (); serde_matched_rules ();
    serde_decision ();
  ]
end

module ExtGoalSrcTool = struct
  let serde_create_goal_request () : serde_attr =
    { source = "ext/goal/src/tool.rs";
      header = "#[serde(rename_all = \"snake_case\")]";
      keys = ["rename_all"]; owner_kind = "container";
      owner = "pub struct CreateGoalRequest {" }
  let serde_update_goal_args () : serde_attr =
    { source = "ext/goal/src/tool.rs";
      header = "#[serde(rename_all = \"snake_case\")]";
      keys = ["rename_all"]; owner_kind = "container";
      owner = "struct UpdateGoalArgs {" }
  let serde_goal_tool_response () : serde_attr =
    { source = "ext/goal/src/tool.rs";
      header = "#[serde(rename_all = \"camelCase\")]";
      keys = ["rename_all"]; owner_kind = "container";
      owner = "struct GoalToolResponse {" }
  let all = [
    serde_create_goal_request (); serde_update_goal_args ();
    serde_goal_tool_response ();
  ]
end

module FileSearchSrcLib = struct
  let serde_indices () : serde_attr =
    { source = "file-search/src/lib.rs";
      header = "#[serde(skip_serializing_if = \"Option::is_none\")]";
      keys = ["skip_serializing_if"]; owner_kind = "field";
      owner = "pub indices: Option<Vec<u32>>, // Sorted & deduplicated when present" }
  let serde_match_type () : serde_attr =
    { source = "file-search/src/lib.rs";
      header = "#[serde(rename_all = \"lowercase\")]";
      keys = ["rename_all"]; owner_kind = "container";
      owner = "pub enum MatchType {" }
  let all = [
    serde_indices (); serde_match_type ();
  ]
end

module FileSystemSrcLib = struct
  let serde_file_metadata () : serde_attr =
    { source = "file-system/src/lib.rs";
      header = "#[serde(rename_all = \"camelCase\")]";
      keys = ["rename_all"]; owner_kind = "container";
      owner = "pub struct FileMetadata {" }
  let serde_walk_options () : serde_attr =
    { source = "file-system/src/lib.rs";
      header = "#[serde(rename_all = \"camelCase\")]";
      keys = ["rename_all"]; owner_kind = "container";
      owner = "pub struct WalkOptions {" }
  let serde_prune_hidden_directories () : serde_attr =
    { source = "file-system/src/lib.rs";
      header = "#[serde(default, skip_serializing_if = \"std::ops::Not::not\")]";
      keys = ["default"; "skip_serializing_if"]; owner_kind = "field";
      owner = "pub prune_hidden_directories: bool," }
  let serde_walk_entry_kind () : serde_attr =
    { source = "file-system/src/lib.rs";
      header = "#[serde(rename_all = \"camelCase\")]";
      keys = ["rename_all"]; owner_kind = "container";
      owner = "pub enum WalkEntryKind {" }
  let serde_walk_entry () : serde_attr =
    { source = "file-system/src/lib.rs";
      header = "#[serde(rename_all = \"camelCase\")]";
      keys = ["rename_all"]; owner_kind = "container";
      owner = "pub struct WalkEntry {" }
  let serde_walk_error () : serde_attr =
    { source = "file-system/src/lib.rs";
      header = "#[serde(rename_all = \"camelCase\")]";
      keys = ["rename_all"]; owner_kind = "container";
      owner = "pub struct WalkError {" }
  let serde_walk_outcome () : serde_attr =
    { source = "file-system/src/lib.rs";
      header = "#[serde(rename_all = \"camelCase\")]";
      keys = ["rename_all"]; owner_kind = "container";
      owner = "pub struct WalkOutcome {" }
  let serde_exec_file_system_path () : serde_attr =
    { source = "file-system/src/lib.rs";
      header = "#[serde(tag = \"type\", rename_all = \"snake_case\")]";
      keys = ["tag"; "rename_all"]; owner_kind = "container";
      owner = "pub enum ExecFileSystemPath {" }
  let serde_missing_path_behavior () : serde_attr =
    { source = "file-system/src/lib.rs";
      header = "#[serde(default, skip_serializing_if = \"Option::is_none\")]";
      keys = ["default"; "skip_serializing_if"]; owner_kind = "field";
      owner = "pub missing_path_behavior: Option<FileSystemSandboxEntryMissingPathBehavior>," }
  let serde_exec_managed_file_system_permissions () : serde_attr =
    { source = "file-system/src/lib.rs";
      header = "#[serde(tag = \"type\", rename_all = \"snake_case\")]";
      keys = ["tag"; "rename_all"]; owner_kind = "container";
      owner = "pub enum ExecManagedFileSystemPermissions {" }
  let serde_glob_scan_max_depth () : serde_attr =
    { source = "file-system/src/lib.rs";
      header = "#[serde(default, skip_serializing_if = \"Option::is_none\")]";
      keys = ["default"; "skip_serializing_if"]; owner_kind = "field";
      owner = "glob_scan_max_depth: Option<NonZeroUsize>," }
  let serde_exec_permission_profile () : serde_attr =
    { source = "file-system/src/lib.rs";
      header = "#[serde(tag = \"type\", rename_all = \"snake_case\")]";
      keys = ["tag"; "rename_all"]; owner_kind = "container";
      owner = "pub enum ExecPermissionProfile {" }
  let serde_windows_sandbox_selection () : serde_attr =
    { source = "file-system/src/lib.rs";
      header = "#[serde(rename_all = \"kebab-case\")]";
      keys = ["rename_all"]; owner_kind = "container";
      owner = "pub enum WindowsSandboxSelection {" }
  let serde_file_system_sandbox_context () : serde_attr =
    { source = "file-system/src/lib.rs";
      header = "#[serde(rename_all = \"camelCase\")]";
      keys = ["rename_all"]; owner_kind = "container";
      owner = "pub struct FileSystemSandboxContext {" }
  let serde_permissions () : serde_attr =
    { source = "file-system/src/lib.rs";
      header = "#[serde(with = \"exec_permission_profile_serde\")]";
      keys = ["with"]; owner_kind = "field";
      owner = "pub permissions: PermissionProfile," }
  let serde_sandbox_override () : serde_attr =
    { source = "file-system/src/lib.rs";
      header = "#[serde(default, skip_serializing_if = \"SandboxOverride::is_no_override\")]";
      keys = ["default"; "skip_serializing_if"]; owner_kind = "field";
      owner = "pub sandbox_override: SandboxOverride," }
  let serde_workspace_roots () : serde_attr =
    { source = "file-system/src/lib.rs";
      header = "#[serde(default, skip_serializing_if = \"Vec::is_empty\")]";
      keys = ["default"; "skip_serializing_if"]; owner_kind = "field";
      owner = "pub workspace_roots: Vec<PathUri>," }
  let serde_user_home_dir () : serde_attr =
    { source = "file-system/src/lib.rs";
      header = "#[serde(default, skip_serializing_if = \"Option::is_none\")]";
      keys = ["default"; "skip_serializing_if"]; owner_kind = "field";
      owner = "pub user_home_dir: Option<PathUri>," }
  let serde_temporary_directories () : serde_attr =
    { source = "file-system/src/lib.rs";
      header = "#[serde(default, skip_serializing_if = \"Option::is_none\")]";
      keys = ["default"; "skip_serializing_if"]; owner_kind = "field";
      owner = "pub temporary_directories: Option<Vec<PathUri>>," }
  let serde_windows_sandbox_selection_2 () : serde_attr =
    { source = "file-system/src/lib.rs";
      header = "#[serde(rename = \"windowsSandboxLevel\")]";
      keys = ["rename"]; owner_kind = "field";
      owner = "pub windows_sandbox_selection: WindowsSandboxSelection," }
  let serde_windows_sandbox_proxy_settings_mode () : serde_attr =
    { source = "file-system/src/lib.rs";
      header = "#[serde(default, skip_serializing_if = \"Option::is_none\")]";
      keys = ["default"; "skip_serializing_if"]; owner_kind = "field";
      owner = "pub windows_sandbox_proxy_settings_mode: Option<WindowsSandboxProxySettingsMode>," }
  let serde_use_legacy_landlock () : serde_attr =
    { source = "file-system/src/lib.rs";
      header = "#[serde(default)]";
      keys = ["default"]; owner_kind = "field";
      owner = "pub use_legacy_landlock: bool," }
  let serde_wire_file_system_sandbox_context () : serde_attr =
    { source = "file-system/src/lib.rs";
      header = "#[serde(rename_all = \"camelCase\")]";
      keys = ["rename_all"]; owner_kind = "container";
      owner = "pub struct WireFileSystemSandboxContext {" }
  let serde_sandbox_override_2 () : serde_attr =
    { source = "file-system/src/lib.rs";
      header = "#[serde(default, skip_serializing_if = \"SandboxOverride::is_no_override\")]";
      keys = ["default"; "skip_serializing_if"]; owner_kind = "field";
      owner = "sandbox_override: SandboxOverride," }
  let serde_cwd () : serde_attr =
    { source = "file-system/src/lib.rs";
      header = "#[serde(default, skip_serializing_if = \"Option::is_none\")]";
      keys = ["default"; "skip_serializing_if"]; owner_kind = "field";
      owner = "cwd: Option<PathUri>," }
  let serde_policy_context () : serde_attr =
    { source = "file-system/src/lib.rs";
      header = "#[serde(default, skip_serializing_if = \"Option::is_none\")]";
      keys = ["default"; "skip_serializing_if"]; owner_kind = "field";
      owner = "policy_context: Option<WireFileSystemPolicyContext>," }
  let serde_workspace_roots_2 () : serde_attr =
    { source = "file-system/src/lib.rs";
      header = "#[serde(default, skip_serializing_if = \"Vec::is_empty\")]";
      keys = ["default"; "skip_serializing_if"]; owner_kind = "field";
      owner = "workspace_roots: Vec<PathUri>," }
  let serde_user_home_dir_2 () : serde_attr =
    { source = "file-system/src/lib.rs";
      header = "#[serde(default, skip_serializing_if = \"Option::is_none\")]";
      keys = ["default"; "skip_serializing_if"]; owner_kind = "field";
      owner = "user_home_dir: Option<PathUri>," }
  let serde_temporary_directories_2 () : serde_attr =
    { source = "file-system/src/lib.rs";
      header = "#[serde(default, skip_serializing_if = \"Option::is_none\")]";
      keys = ["default"; "skip_serializing_if"]; owner_kind = "field";
      owner = "temporary_directories: Option<Vec<PathUri>>," }
  let serde_windows_sandbox_selection_3 () : serde_attr =
    { source = "file-system/src/lib.rs";
      header = "#[serde(rename = \"windowsSandboxLevel\")]";
      keys = ["rename"]; owner_kind = "field";
      owner = "windows_sandbox_selection: WindowsSandboxSelection," }
  let serde_windows_sandbox_proxy_settings_mode_2 () : serde_attr =
    { source = "file-system/src/lib.rs";
      header = "#[serde(default, skip_serializing_if = \"Option::is_none\")]";
      keys = ["default"; "skip_serializing_if"]; owner_kind = "field";
      owner = "windows_sandbox_proxy_settings_mode: Option<WindowsSandboxProxySettingsMode>," }
  let serde_use_legacy_landlock_2 () : serde_attr =
    { source = "file-system/src/lib.rs";
      header = "#[serde(default)]";
      keys = ["default"]; owner_kind = "field";
      owner = "use_legacy_landlock: bool," }
  let serde_wire_file_system_policy_context () : serde_attr =
    { source = "file-system/src/lib.rs";
      header = "#[serde(rename_all = \"camelCase\")]";
      keys = ["rename_all"]; owner_kind = "container";
      owner = "struct WireFileSystemPolicyContext {" }
  let serde_cwd_2 () : serde_attr =
    { source = "file-system/src/lib.rs";
      header = "#[serde(default, skip_serializing_if = \"Option::is_none\")]";
      keys = ["default"; "skip_serializing_if"]; owner_kind = "field";
      owner = "cwd: Option<PathUri>," }
  let serde_workspace_roots_3 () : serde_attr =
    { source = "file-system/src/lib.rs";
      header = "#[serde(default)]";
      keys = ["default"]; owner_kind = "field";
      owner = "workspace_roots: Vec<PathUri>," }
  let all = [
    serde_file_metadata (); serde_walk_options ();
    serde_prune_hidden_directories (); serde_walk_entry_kind ();
    serde_walk_entry (); serde_walk_error (); serde_walk_outcome ();
    serde_exec_file_system_path (); serde_missing_path_behavior ();
    serde_exec_managed_file_system_permissions ();
    serde_glob_scan_max_depth (); serde_exec_permission_profile ();
    serde_windows_sandbox_selection ();
    serde_file_system_sandbox_context (); serde_permissions ();
    serde_sandbox_override (); serde_workspace_roots ();
    serde_user_home_dir (); serde_temporary_directories ();
    serde_windows_sandbox_selection_2 ();
    serde_windows_sandbox_proxy_settings_mode ();
    serde_use_legacy_landlock (); serde_wire_file_system_sandbox_context ();
    serde_sandbox_override_2 (); serde_cwd (); serde_policy_context ();
    serde_workspace_roots_2 (); serde_user_home_dir_2 ();
    serde_temporary_directories_2 (); serde_windows_sandbox_selection_3 ();
    serde_windows_sandbox_proxy_settings_mode_2 ();
    serde_use_legacy_landlock_2 ();
    serde_wire_file_system_policy_context (); serde_cwd_2 ();
    serde_workspace_roots_3 ();
  ]
end

module GitUtilsSrcInfo = struct
  let serde_commit_hash () : serde_attr =
    { source = "git-utils/src/info.rs";
      header = "#[serde(skip_serializing_if = \"Option::is_none\")]";
      keys = ["skip_serializing_if"]; owner_kind = "field";
      owner = "pub commit_hash: Option<GitSha>," }
  let serde_branch () : serde_attr =
    { source = "git-utils/src/info.rs";
      header = "#[serde(skip_serializing_if = \"Option::is_none\")]";
      keys = ["skip_serializing_if"]; owner_kind = "field";
      owner = "pub branch: Option<String>," }
  let serde_repository_url () : serde_attr =
    { source = "git-utils/src/info.rs";
      header = "#[serde(skip_serializing_if = \"Option::is_none\")]";
      keys = ["skip_serializing_if"]; owner_kind = "field";
      owner = "pub repository_url: Option<SanitizedGitUrl>," }
  let all = [
    serde_commit_hash (); serde_branch (); serde_repository_url ();
  ]
end

module ShellCommandSrcCommandSafetyPowershellParser = struct
  let serde_powershell_parser_response () : serde_attr =
    { source = "shell-command/src/command_safety/powershell_parser.rs";
      header = "#[serde(deny_unknown_fields)]";
      keys = ["deny_unknown_fields"]; owner_kind = "container";
      owner = "struct PowershellParserResponse {" }
  let all = [
    serde_powershell_parser_response ();
  ]
end

module ToolsSrcJsonSchemaTypes = struct
  let serde_json_schema_primitive_type () : serde_attr =
    { source = "tools/src/json_schema/types.rs";
      header = "#[serde(rename_all = \"lowercase\")]";
      keys = ["rename_all"]; owner_kind = "container";
      owner = "pub enum JsonSchemaPrimitiveType {" }
  let serde_json_schema_type () : serde_attr =
    { source = "tools/src/json_schema/types.rs";
      header = "#[serde(untagged)]";
      keys = ["untagged"]; owner_kind = "container";
      owner = "pub enum JsonSchemaType {" }
  let serde_mcp_input_schema_max_bytes () : serde_attr =
    { source = "tools/src/json_schema/types.rs";
      header = "#[serde(skip)]";
      keys = ["skip"]; owner_kind = "field";
      owner = "pub mcp_input_schema_max_bytes: Option<usize>," }
  let serde_code_mode_hints () : serde_attr =
    { source = "tools/src/json_schema/types.rs";
      header = "#[serde(skip)]";
      keys = ["skip"]; owner_kind = "field";
      owner = "pub code_mode_hints: Box<[CodeModeSchemaHint]>," }
  let serde_schema_ref () : serde_attr =
    { source = "tools/src/json_schema/types.rs";
      header = "#[serde(rename = \"$ref\", skip_serializing_if = \"Option::is_none\")]";
      keys = ["rename"; "skip_serializing_if"]; owner_kind = "field";
      owner = "pub schema_ref: Option<Box<str>>," }
  let serde_schema_type () : serde_attr =
    { source = "tools/src/json_schema/types.rs";
      header = "#[serde(rename = \"type\", skip_serializing_if = \"Option::is_none\")]";
      keys = ["rename"; "skip_serializing_if"]; owner_kind = "field";
      owner = "pub schema_type: Option<JsonSchemaType>," }
  let serde_description () : serde_attr =
    { source = "tools/src/json_schema/types.rs";
      header = "#[serde(skip_serializing_if = \"Option::is_none\")]";
      keys = ["skip_serializing_if"]; owner_kind = "field";
      owner = "pub description: Option<Box<str>>," }
  let serde_encrypted () : serde_attr =
    { source = "tools/src/json_schema/types.rs";
      header = "#[serde(skip_serializing_if = \"Option::is_none\")]";
      keys = ["skip_serializing_if"]; owner_kind = "field";
      owner = "pub encrypted: Option<bool>," }
  let serde_enum_values () : serde_attr =
    { source = "tools/src/json_schema/types.rs";
      header = "#[serde(rename = \"enum\", skip_serializing_if = \"Option::is_none\")]";
      keys = ["rename"; "skip_serializing_if"]; owner_kind = "field";
      owner = "pub enum_values: Option<Box<[JsonValue]>>," }
  let serde_items () : serde_attr =
    { source = "tools/src/json_schema/types.rs";
      header = "#[serde(skip_serializing_if = \"Option::is_none\")]";
      keys = ["skip_serializing_if"]; owner_kind = "field";
      owner = "pub items: Option<Box<JsonSchema>>," }
  let serde_min_items () : serde_attr =
    { source = "tools/src/json_schema/types.rs";
      header = "#[serde(rename = \"minItems\", skip_serializing_if = \"Option::is_none\")]";
      keys = ["rename"; "skip_serializing_if"]; owner_kind = "field";
      owner = "pub min_items: Option<usize>," }
  let serde_properties () : serde_attr =
    { source = "tools/src/json_schema/types.rs";
      header = "#[serde(skip_serializing_if = \"Option::is_none\")]";
      keys = ["skip_serializing_if"]; owner_kind = "field";
      owner = "pub properties: Option<Box<BTreeMap<String, JsonSchema>>>," }
  let serde_required () : serde_attr =
    { source = "tools/src/json_schema/types.rs";
      header = "#[serde(skip_serializing_if = \"Option::is_none\")]";
      keys = ["skip_serializing_if"]; owner_kind = "field";
      owner = "pub required: Option<Box<[String]>>," }
  let serde_additional_properties () : serde_attr =
    { source = "tools/src/json_schema/types.rs";
      header = "#[serde( rename = \"additionalProperties\", skip_serializing_if = \"Option::is_none\" )]";
      keys = ["rename"; "skip_serializing_if"]; owner_kind = "field";
      owner = "pub additional_properties: Option<AdditionalProperties>," }
  let serde_any_of () : serde_attr =
    { source = "tools/src/json_schema/types.rs";
      header = "#[serde(rename = \"anyOf\", skip_serializing_if = \"Option::is_none\")]";
      keys = ["rename"; "skip_serializing_if"]; owner_kind = "field";
      owner = "pub any_of: Option<Box<[JsonSchema]>>," }
  let serde_one_of () : serde_attr =
    { source = "tools/src/json_schema/types.rs";
      header = "#[serde(rename = \"oneOf\", skip_serializing_if = \"Option::is_none\")]";
      keys = ["rename"; "skip_serializing_if"]; owner_kind = "field";
      owner = "pub one_of: Option<Box<[JsonSchema]>>," }
  let serde_all_of () : serde_attr =
    { source = "tools/src/json_schema/types.rs";
      header = "#[serde(rename = \"allOf\", skip_serializing_if = \"Option::is_none\")]";
      keys = ["rename"; "skip_serializing_if"]; owner_kind = "field";
      owner = "pub all_of: Option<Box<[JsonSchema]>>," }
  let serde_defs () : serde_attr =
    { source = "tools/src/json_schema/types.rs";
      header = "#[serde(rename = \"$defs\", skip_serializing_if = \"Option::is_none\")]";
      keys = ["rename"; "skip_serializing_if"]; owner_kind = "field";
      owner = "pub defs: Option<Box<BTreeMap<String, JsonSchema>>>," }
  let serde_definitions () : serde_attr =
    { source = "tools/src/json_schema/types.rs";
      header = "#[serde(skip_serializing_if = \"Option::is_none\")]";
      keys = ["skip_serializing_if"]; owner_kind = "field";
      owner = "pub definitions: Option<Box<BTreeMap<String, JsonSchema>>>," }
  let serde_additional_properties_2 () : serde_attr =
    { source = "tools/src/json_schema/types.rs";
      header = "#[serde(untagged)]";
      keys = ["untagged"]; owner_kind = "container";
      owner = "pub enum AdditionalProperties {" }
  let all = [
    serde_json_schema_primitive_type (); serde_json_schema_type ();
    serde_mcp_input_schema_max_bytes (); serde_code_mode_hints ();
    serde_schema_ref (); serde_schema_type (); serde_description ();
    serde_encrypted (); serde_enum_values (); serde_items ();
    serde_min_items (); serde_properties (); serde_required ();
    serde_additional_properties (); serde_any_of (); serde_one_of ();
    serde_all_of (); serde_defs (); serde_definitions ();
    serde_additional_properties_2 ();
  ]
end

module ToolsSrcRequestPluginInstall = struct
  let serde_suggestion_id () : serde_attr =
    { source = "tools/src/request_plugin_install.rs";
      header = "#[serde(skip_serializing_if = \"Option::is_none\")]";
      keys = ["skip_serializing_if"]; owner_kind = "field";
      owner = "pub suggestion_id: Option<&'a str>," }
  let serde_install_url () : serde_attr =
    { source = "tools/src/request_plugin_install.rs";
      header = "#[serde(skip_serializing_if = \"Option::is_none\")]";
      keys = ["skip_serializing_if"]; owner_kind = "field";
      owner = "pub install_url: Option<&'a str>," }
  let serde_remote_plugin_id () : serde_attr =
    { source = "tools/src/request_plugin_install.rs";
      header = "#[serde(skip_serializing_if = \"Option::is_none\")]";
      keys = ["skip_serializing_if"]; owner_kind = "field";
      owner = "pub remote_plugin_id: Option<&'a str>," }
  let serde_app_connector_ids () : serde_attr =
    { source = "tools/src/request_plugin_install.rs";
      header = "#[serde(skip_serializing_if = \"Option::is_none\")]";
      keys = ["skip_serializing_if"]; owner_kind = "field";
      owner = "pub app_connector_ids: Option<&'a [String]>," }
  let all = [
    serde_suggestion_id (); serde_install_url (); serde_remote_plugin_id ();
    serde_app_connector_ids ();
  ]
end

module ToolsSrcResponsesApi = struct
  let serde_defer_loading () : serde_attr =
    { source = "tools/src/responses_api.rs";
      header = "#[serde(skip_serializing_if = \"Option::is_none\")]";
      keys = ["skip_serializing_if"]; owner_kind = "field";
      owner = "pub defer_loading: Option<bool>," }
  let serde_defer_loading_2 () : serde_attr =
    { source = "tools/src/responses_api.rs";
      header = "#[serde(skip_serializing_if = \"Option::is_none\")]";
      keys = ["skip_serializing_if"]; owner_kind = "field";
      owner = "pub defer_loading: Option<bool>," }
  let serde_output_schema () : serde_attr =
    { source = "tools/src/responses_api.rs";
      header = "#[serde(skip)]";
      keys = ["skip"]; owner_kind = "field";
      owner = "pub output_schema: Option<ToolOutputSchema>," }
  let serde_loadable_tool_spec () : serde_attr =
    { source = "tools/src/responses_api.rs";
      header = "#[serde(tag = \"type\")]";
      keys = ["tag"]; owner_kind = "container";
      owner = "pub enum LoadableToolSpec {" }
  let serde_function () : serde_attr =
    { source = "tools/src/responses_api.rs";
      header = "#[serde(rename = \"function\")]";
      keys = ["rename"]; owner_kind = "variant";
      owner = "Function(ResponsesApiTool)," }
  let serde_namespace () : serde_attr =
    { source = "tools/src/responses_api.rs";
      header = "#[serde(rename = \"namespace\")]";
      keys = ["rename"]; owner_kind = "variant";
      owner = "Namespace(ResponsesApiNamespace)," }
  let serde_responses_api_namespace_tool () : serde_attr =
    { source = "tools/src/responses_api.rs";
      header = "#[serde(tag = \"type\")]";
      keys = ["tag"]; owner_kind = "container";
      owner = "pub enum ResponsesApiNamespaceTool {" }
  let serde_function_2 () : serde_attr =
    { source = "tools/src/responses_api.rs";
      header = "#[serde(rename = \"function\")]";
      keys = ["rename"]; owner_kind = "variant";
      owner = "Function(ResponsesApiTool)," }
  let serde_custom () : serde_attr =
    { source = "tools/src/responses_api.rs";
      header = "#[serde(rename = \"custom\")]";
      keys = ["rename"]; owner_kind = "variant";
      owner = "Custom(FreeformTool)," }
  let all = [
    serde_defer_loading (); serde_defer_loading_2 ();
    serde_output_schema (); serde_loadable_tool_spec (); serde_function ();
    serde_namespace (); serde_responses_api_namespace_tool ();
    serde_function_2 (); serde_custom ();
  ]
end

module ToolsSrcToolDiscovery = struct
  let serde_discoverable_tool_type () : serde_attr =
    { source = "tools/src/tool_discovery.rs";
      header = "#[serde(rename_all = \"snake_case\")]";
      keys = ["rename_all"]; owner_kind = "container";
      owner = "pub enum DiscoverableToolType {" }
  let serde_discoverable_tool_action () : serde_attr =
    { source = "tools/src/tool_discovery.rs";
      header = "#[serde(rename_all = \"snake_case\")]";
      keys = ["rename_all"]; owner_kind = "container";
      owner = "pub enum DiscoverableToolAction {" }
  let all = [
    serde_discoverable_tool_type (); serde_discoverable_tool_action ();
  ]
end

module ToolsSrcToolSpec = struct
  let serde_tool_spec () : serde_attr =
    { source = "tools/src/tool_spec.rs";
      header = "#[serde(tag = \"type\")]";
      keys = ["tag"]; owner_kind = "container";
      owner = "pub enum ToolSpec {" }
  let serde_function () : serde_attr =
    { source = "tools/src/tool_spec.rs";
      header = "#[serde(rename = \"function\")]";
      keys = ["rename"]; owner_kind = "variant";
      owner = "Function(ResponsesApiTool)," }
  let serde_namespace () : serde_attr =
    { source = "tools/src/tool_spec.rs";
      header = "#[serde(rename = \"namespace\")]";
      keys = ["rename"]; owner_kind = "variant";
      owner = "Namespace(ResponsesApiNamespace)," }
  let serde_tool_search () : serde_attr =
    { source = "tools/src/tool_spec.rs";
      header = "#[serde(rename = \"tool_search\")]";
      keys = ["rename"]; owner_kind = "variant";
      owner = "ToolSearch {" }
  let serde_web_search () : serde_attr =
    { source = "tools/src/tool_spec.rs";
      header = "#[serde(rename = \"web_search\")]";
      keys = ["rename"]; owner_kind = "variant";
      owner = "WebSearch {" }
  let serde_external_web_access () : serde_attr =
    { source = "tools/src/tool_spec.rs";
      header = "#[serde(skip_serializing_if = \"Option::is_none\")]";
      keys = ["skip_serializing_if"]; owner_kind = "field";
      owner = "external_web_access: Option<bool>," }
  let serde_indexed_web_access () : serde_attr =
    { source = "tools/src/tool_spec.rs";
      header = "#[serde(skip_serializing_if = \"Option::is_none\")]";
      keys = ["skip_serializing_if"]; owner_kind = "field";
      owner = "indexed_web_access: Option<bool>," }
  let serde_filters () : serde_attr =
    { source = "tools/src/tool_spec.rs";
      header = "#[serde(skip_serializing_if = \"Option::is_none\")]";
      keys = ["skip_serializing_if"]; owner_kind = "field";
      owner = "filters: Option<ResponsesApiWebSearchFilters>," }
  let serde_user_location () : serde_attr =
    { source = "tools/src/tool_spec.rs";
      header = "#[serde(skip_serializing_if = \"Option::is_none\")]";
      keys = ["skip_serializing_if"]; owner_kind = "field";
      owner = "user_location: Option<ResponsesApiWebSearchUserLocation>," }
  let serde_search_context_size () : serde_attr =
    { source = "tools/src/tool_spec.rs";
      header = "#[serde(skip_serializing_if = \"Option::is_none\")]";
      keys = ["skip_serializing_if"]; owner_kind = "field";
      owner = "search_context_size: Option<WebSearchContextSize>," }
  let serde_search_content_types () : serde_attr =
    { source = "tools/src/tool_spec.rs";
      header = "#[serde(skip_serializing_if = \"Option::is_none\")]";
      keys = ["skip_serializing_if"]; owner_kind = "field";
      owner = "search_content_types: Option<Vec<String>>," }
  let serde_freeform () : serde_attr =
    { source = "tools/src/tool_spec.rs";
      header = "#[serde(rename = \"custom\")]";
      keys = ["rename"]; owner_kind = "variant";
      owner = "Freeform(FreeformTool)," }
  let serde_allowed_domains () : serde_attr =
    { source = "tools/src/tool_spec.rs";
      header = "#[serde(skip_serializing_if = \"Option::is_none\")]";
      keys = ["skip_serializing_if"]; owner_kind = "field";
      owner = "pub allowed_domains: Option<Vec<String>>," }
  let serde_type () : serde_attr =
    { source = "tools/src/tool_spec.rs";
      header = "#[serde(rename = \"type\")]";
      keys = ["rename"]; owner_kind = "field";
      owner = "pub r#type: WebSearchUserLocationType," }
  let serde_country () : serde_attr =
    { source = "tools/src/tool_spec.rs";
      header = "#[serde(skip_serializing_if = \"Option::is_none\")]";
      keys = ["skip_serializing_if"]; owner_kind = "field";
      owner = "pub country: Option<String>," }
  let serde_region () : serde_attr =
    { source = "tools/src/tool_spec.rs";
      header = "#[serde(skip_serializing_if = \"Option::is_none\")]";
      keys = ["skip_serializing_if"]; owner_kind = "field";
      owner = "pub region: Option<String>," }
  let serde_city () : serde_attr =
    { source = "tools/src/tool_spec.rs";
      header = "#[serde(skip_serializing_if = \"Option::is_none\")]";
      keys = ["skip_serializing_if"]; owner_kind = "field";
      owner = "pub city: Option<String>," }
  let serde_timezone () : serde_attr =
    { source = "tools/src/tool_spec.rs";
      header = "#[serde(skip_serializing_if = \"Option::is_none\")]";
      keys = ["skip_serializing_if"]; owner_kind = "field";
      owner = "pub timezone: Option<String>," }
  let all = [
    serde_tool_spec (); serde_function (); serde_namespace ();
    serde_tool_search (); serde_web_search (); serde_external_web_access ();
    serde_indexed_web_access (); serde_filters (); serde_user_location ();
    serde_search_context_size (); serde_search_content_types ();
    serde_freeform (); serde_allowed_domains (); serde_type ();
    serde_country (); serde_region (); serde_city (); serde_timezone ();
  ]
end

module ToolsTestsJsonSchemaPolicyFixtures = struct
  let serde_expected_preserved () : serde_attr =
    { source = "tools/tests/json_schema_policy_fixtures.rs";
      header = "#[serde(default)]";
      keys = ["default"]; owner_kind = "field";
      owner = "expected_preserved: Vec<ExpectedValue>," }
  let serde_expected_pruned () : serde_attr =
    { source = "tools/tests/json_schema_policy_fixtures.rs";
      header = "#[serde(default)]";
      keys = ["default"]; owner_kind = "field";
      owner = "expected_pruned: Vec<String>," }
  let serde_expected_dropped_fields () : serde_attr =
    { source = "tools/tests/json_schema_policy_fixtures.rs";
      header = "#[serde(default)]";
      keys = ["default"]; owner_kind = "field";
      owner = "expected_dropped_fields: Vec<String>," }
  let all = [
    serde_expected_preserved (); serde_expected_pruned ();
    serde_expected_dropped_fields ();
  ]
end

let all_attrs =
  ExecpolicySrcExecpolicycheck.all @ ExtGoalSrcTool.all @ FileSearchSrcLib.all @ FileSystemSrcLib.all @ GitUtilsSrcInfo.all @ ShellCommandSrcCommandSafetyPowershellParser.all @ ToolsSrcJsonSchemaTypes.all @ ToolsSrcRequestPluginInstall.all @ ToolsSrcResponsesApi.all @ ToolsSrcToolDiscovery.all @ ToolsSrcToolSpec.all @ ToolsTestsJsonSchemaPolicyFixtures.all
let total_keys = total_keys_of all_attrs
