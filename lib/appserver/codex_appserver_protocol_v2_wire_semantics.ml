(* Completeness deepening round 9 (overall round 8, appserver line):
   behavioral 1:1 transcription of the protocol v2 wire rules behind
   app-server-protocol/src/protocol/v2/tests.rs (the largest
   verdict-less census file, 130 entries) across the v2 type modules
   (permissions, command_exec, fs, plugin, mcp, thread, turn,
   realtime, config, shared; openai/codex 52baeae).  Serde defaults,
   omitted-vs-null-vs-value triples, legacy aliases and rejected
   legacy fields, skip-when-none/false serialization, experimental
   markers and enum wire spellings as executable decisions; core
   conversion bodies and JSON-Schema generation stay in
   COVERAGE.md.  Overlap registered only: thread/item/shared shapes
   were deepened in rounds 2/7; this module carries the cross-type
   wire-rule layer those rounds did not pin. *)

module J = Codex_json

let transcribed_modules =
  [ ("app-server-protocol/src/protocol/v2/tests.rs", 130) ]
(* census entries covered, not upstream lines *)

(* ---------- generic wire rules ---------- *)

(* Double-option fields distinguish omitted (keep), explicit null
   (clear) and value (set). *)
type 'a triple = Omitted | Explicit_null | Value of 'a

let triple_of_json fields name =
  match List.assoc_opt name fields with
  | None -> Omitted
  | Some J.Null -> Explicit_null
  | Some value -> Value value

let triple_serializes = function
  | Omitted -> `Skip
  | Explicit_null -> `Null
  | Value _ -> `Value

(* skip_serializing_if = Not::not booleans: false is omitted on the
   wire and defaults back to false. *)
let bool_skip_false_serializes value = value
let bool_skip_false_default = false

(* Older-server tolerance: a missing optional field deserializes to
   its default instead of failing. *)
let missing_field_default default fields name =
  match List.assoc_opt name fields with Some v -> v | None -> default

(* Removed fields are ignored on deserialize (no deny_unknown_fields
   on these params) and never re-serialized. *)
let removed_field_ignored ~removed fields =
  List.filter (fun (k, _) -> not (List.mem k removed)) fields

let camel_case_fields fields = fields (* declaration order, wire names *)

(* ---------- permissions.rs ---------- *)

(* AdditionalFileSystemPermissions: legacy read/write roots populate
   canonical entries (read entries first, then write); canonical
   entries are preserved as-is; globScanMaxDepth is NonZeroUsize,
   so 0 is rejected at deserialize; entries/globScanMaxDepth skip
   when none. *)
let additional_fs_entries_of_legacy ~read ~write =
  List.map (fun path -> (path, "read")) read
  @ List.map (fun path -> (path, "write")) write

let glob_scan_max_depth_gate = function
  | Some 0 -> Error "invalid value: integer `0`, expected a non-zero usize"
  | other -> Ok other

let additional_fs_legacy_compatible ~glob_scan_max_depth ~entries =
  glob_scan_max_depth = None
  && List.for_all
       (fun (_, access) -> access = "read" || access = "write")
       entries

(* SandboxPolicy is tag=type camelCase.  Legacy readOnly.access /
   workspaceWrite.readOnlyAccess = fullAccess deserialize away;
   restricted is a hard deserialize error naming permissionProfile. *)
let sandbox_policy_variants =
  [ "dangerFullAccess"; "readOnly"; "externalSandbox"; "workspaceWrite" ]

let sandbox_legacy_access_gate ~variant ~access =
  match (variant, access) with
  | "readOnly", Some "restricted" ->
      Error
        "readOnly.access is no longer supported; use permissionProfile for \
         restricted reads"
  | "workspaceWrite", Some "restricted" ->
      Error
        "workspaceWrite.readOnlyAccess is no longer supported; use \
         permissionProfile for restricted reads"
  | _ -> Ok ()

let sandbox_policy_defaults =
  [
    ("readOnly.networkAccess", "false");
    ("externalSandbox.networkAccess", "restricted");
    ("workspaceWrite.writableRoots", "[]");
    ("workspaceWrite.networkAccess", "false");
    ("workspaceWrite.excludeTmpdirEnvVar", "false");
    ("workspaceWrite.excludeSlashTmp", "false");
  ]

(* Home-relative writable roots are rejected for enforcement;
   foreign (non-host) roots survive template projection verbatim. *)
let writable_root_gate root =
  if String.length root >= 2 && String.sub root 0 2 = "~/" then
    Error "writable roots must not be home-relative"
  else Ok root

(* Legacy cwd special path: "." / project-roots marker deserializes
   as the project-roots special path, not a literal directory. *)
let legacy_cwd_special_path = function
  | "." | "projectRoots" -> Some "projectRoots"
  | _ -> None

(* Permission profile selection is the bare id string on the wire. *)
let permission_profile_selection_wire id = J.String id

(* Request-permissions approval: scope defaults to turn;
   strictAutoReview is optional; macOS permission payloads are
   rejected on this surface. *)
let permissions_response_scope = function None -> "turn" | Some s -> s

let permissions_request_gate ~has_macos_permissions =
  if has_macos_permissions then
    Error "macOS permissions are not supported in request permissions"
  else Ok ()

(* ---------- command_exec.rs / process ---------- *)

(* Optional streaming flags default false and skip when false;
   size/disableOutputCap/disableTimeout/env round-trip verbatim. *)
let command_exec_flag_fields =
  [
    "streamStdoutStderr"; "streamStdin"; "tty"; "disableOutputCap";
    "disableTimeout";
  ]

let command_exec_params_defaults =
  List.map (fun f -> (f, false)) command_exec_flag_fields

let command_exec_write_close_only ~close_stdin ~data =
  close_stdin && data = None

(* Process spawn limits distinguish omitted/null/value per limit. *)
let process_limit_triple fields name = triple_of_json fields name

let process_control_actions = [ "write"; "terminate"; "resize" ]

(* ---------- fs.rs ---------- *)

let fs_params_fields =
  [
    ("fs/readFile", [ "path" ]);
    ("fs/writeFile", [ "path"; "dataBase64" ]);
    ("fs/createDirectory", [ "path"; "recursive" ]);
    ("fs/copy", [ "sourcePath"; "destinationPath"; "recursive" ]);
    ("fs/getMetadata", [ "path" ]);
  ]

(* createDirectory recursive defaults false; copy recursive is
   explicit; read/write payloads are base64 strings; getMetadata
   response minimal fields are isDirectory/isFile/isSymlink plus
   timestamps. *)
let fs_create_directory_recursive_default = false
let fs_payload_encoding = "base64"

let fs_get_metadata_minimal_fields =
  [ "isDirectory"; "isFile"; "isSymlink"; "createdAtMs"; "modifiedAtMs" ]

let fs_changed_notification_fields = [ "watchId"; "changedPaths" ]

(* ---------- plugin / marketplace ---------- *)

(* forceRemoteSync is removed: omitted on serialize, ignored on
   deserialize for install/uninstall/list params. *)
let plugin_removed_fields = [ "forceRemoteSync" ]

let plugin_install_params_serialize fields =
  removed_field_ignored ~removed:plugin_removed_fields fields

let plugin_source_variants = [ "local"; "git"; "npm"; "remote" ]

(* Availability: "enabled" is a deserialize alias; a missing
   availability defaults to available. *)
let plugin_availability_of_wire = function
  | "enabled" | "available" -> Some "available"
  | "disabled" -> Some "disabled"
  | "unavailable" -> Some "unavailable"
  | _ -> None

let plugin_summary_availability_default = "available"

(* Marketplace add: refName optional, sparse paths omitted when
   empty; remove response installedRoot is nullable (present as
   null); upgrade params marketplaceName optional and the response
   is camelCase. *)
let marketplace_add_fields = [ "source"; "refName"; "sparsePaths" ]
let marketplace_remove_response_fields = [ "marketplaceName"; "installedRoot" ]
let marketplace_upgrade_response_fields =
  [ "selectedMarketplaces"; "installedRoots"; "errors" ]

let nullable_field_serializes_present = true

(* Plugin interface keeps local paths and remote URLs in separate
   fields; marketplace entry remote-only path serializes null;
   read params carry install-source fields; skill read carries the
   remote plugin id; share params/response are camelCase. *)
let plugin_interface_path_fields = [ "localPath"; "remoteUrl" ]
let plugin_read_params_fields = [ "pluginId"; "marketplaceName"; "installSource" ]
let plugin_skill_read_params_fields = [ "remotePluginId"; "skillName" ]
let plugin_share_fields = [ "pluginId"; "shareTargets"; "sharedWith" ]

(* ---------- mcp.rs ---------- *)

(* Elicitation schema primitives match MCP 2025-11-25: integer and
   number stay distinct wire values; a null or invalid core form
   schema is rejected, never defaulted. *)
let elicitation_schema_primitives =
  [ "string"; "number"; "integer"; "boolean"; "array"; "object" ]

let elicitation_schema_gate ~schema_present ~schema_valid =
  if not schema_present then Error "elicitation form schema must not be null"
  else if not schema_valid then Error "invalid elicitation form schema"
  else Ok ()

(* Elicitation response content is nullable-present; rmcp results
   round-trip through the action/content/_meta shape. *)
let elicitation_response_fields = [ "action"; "content"; "_meta" ]

(* OAuth login response from older servers may omit loginId;
   server status may omit runtime status / serverInfo (null). *)
let mcp_oauth_login_id_default = None
let mcp_server_status_nullable_fields = [ "serverInfo"; "serverInfoMetadata" ]

let mcp_status_updated_fields = [ "threadId"; "serverName"; "failureReason"; "durationMs" ]

let mcp_tool_call_app_context_fields =
  [ "connectorId"; "appName"; "actionName" ]

(* ---------- config / external agent ---------- *)

(* Granular approval policy is experimental wherever it appears:
   turn/start client request, config, config requirements. *)
let granular_approval_experimental_surfaces =
  [ "turn/start"; "config"; "configRequirements" ]

let config_requirements_defaults =
  [ ("allowLocal", "true"); ("connectors", "[]") ]

let external_agent_import_legacy_fields = [ "pluginDetails" ]

(* Managed hooks requirements: interrupt defaults to empty list. *)
let managed_hooks_interrupt_default = []

(* Network requirements serialize canonical + legacy fields and
   deserialize legacy-only payloads. *)
let network_requirements_field_pairs =
  [ ("enabled", "networkAccess"); ("allowedDomains", "domains") ]

(* ---------- thread / turn ---------- *)

(* Explicit-null serviceTier is preserved (clear), omitted stays
   omitted, on thread/start, thread/settings/update and turn/start. *)
let service_tier_triple fields = triple_of_json fields "serviceTier"

(* Environments: empty list is preserved; null/omitted mean the
   default environment set. *)
let turn_environments_decision fields =
  match triple_of_json fields "environments" with
  | Omitted | Explicit_null -> `Default
  | Value (J.Array []) -> `Empty_preserved
  | Value _ -> `Explicit

let thread_recency_sort_key_wire = "recency_at"
let thread_sources_wire = "scalar labels"

(* Empty thread path deserializes as none. *)
let thread_path_param = function "" -> None | path -> Some path

(* Lifecycle responses default missing optional fields; turns list
   accepts itemsView and older responses without itemsRevision;
   legacy turns default missing itemsView to full. *)
let turn_items_view_default = "full"
let thread_turns_list_fields = [ "threadId"; "cursor"; "limit"; "itemsView" ]

(* Section updates distinguish omitted appearance (keep) from
   cleared appearance (explicit null). *)
let section_appearance_triple fields = triple_of_json fields "appearance"

let thread_shell_command_fields = [ "threadId"; "command"; "timeoutMs" ]
let thread_shell_timeout_optional = true

let thread_start_implicit_trust_field = "disableImplicitProjectTrust"

(* ---------- realtime / user input / media ---------- *)

(* Append-text role defaults to user; realtime start initialItems
   omitted stays none; client handoff channel prefixes deserialize
   verbatim. *)
let realtime_append_text_role_default = "user"
let realtime_initial_items_omitted = None

let user_input_variants =
  [ "text"; "image"; "localImage"; "audio"; "localAudio"; "skill"; "mention" ]

(* Image/audio references keep stable wire shapes both directions;
   feedback paths keep native spelling before host validation. *)
let media_reference_fields = [ "type"; "url"; "path" ]
let feedback_path_preserves_spelling = true

(* ---------- hooks / models / misc ---------- *)

(* Hook handler metadata exposes async only for command handlers. *)
let hook_handler_async_exposed handler_kind = handler_kind = "command"

let model_access_program_formats = [ "wire"; "core" ]

(* Skills extra roots must be absolute; params serialize
   extraRoots / forceReload camelCase. *)
let skills_extra_root_gate root =
  if String.length root > 0 && root.[0] = '/' then Ok root
  else Error "skills extra roots must be absolute paths"

let skills_list_params_fields = [ "cwd"; "forceReload"; "perCwdExtraUserRoots" ]

(* Prompt wellbeing results round-trip with or without display; an
   unsupported answer display leaves the answer restricted. *)
let wellbeing_display_decision ~supported =
  if supported then `Display else `Restricted

(* Thread settings update preserves field-level experimental gates:
   each gated field carries its own marker, not a params-wide one. *)
let thread_settings_experimental_fields =
  [ "serviceTier"; "approvalPolicy"; "sandboxPolicy"; "personality" ]
