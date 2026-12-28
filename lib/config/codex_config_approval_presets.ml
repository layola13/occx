(* Built-in approval presets: approval policy paired with a
   permission profile, the UI-agnostic list TUI and the MCP
   server share.

   Upstream correspondence (baseline 52baeae):
   utils/approval-presets/src/lib.rs (77 lines) --
   ApprovalPreset, builtin_approval_presets (read-only / auto /
   full-access, in that order, labels and descriptions
   verbatim), and
   builtin_permission_profile_for_active_permission_profile
   (extends present declines; the three built-in profile ids
   from protocol/src/models.rs map to read_only /
   workspace_write / Disabled; anything else declines).

   PermissionProfile itself is the protocol track's type; here
   it is carried as the semantic profile kind the preset
   selects, exactly the distinction upstream's constructors
   make.  AskForApproval spellings follow
   Codex_config_toml_types.  Hard instruction to
   2026-12-24 07:36 CST: transcription only, minimal build
   sanity, no network/login/dialogue testing.

   Reuse (iron rule, copy-style; config links only unix/str,
   never ocaml_opencode_lib): built-in profile ids and
   approval spellings follow Codex_config_permissions /
   Codex_config_toml_types.  ococ has no approval-preset list;
   this body is new, transcribed from upstream.  照抄登记:
   preset ids, labels, descriptions and profile ids live in
   code only. *)

let approval_presets_coverage =
  [ ("builtin approval presets",
     "read-only / auto / full-access order and wording");
    ("active profile lookup",
     "extends declines, built-in ids map, unknown declines") ]

(* protocol AskForApproval: UnlessTrusted ("untrusted"),
   OnRequest ("on-request", serde alias "on-failure" -- an
   alias, not a variant; the default), Granular carrying its
   config, Never. *)
type granular_approval_config = {
  sandbox_approval : bool;
  rules : bool;
  skill_approval : bool;
  request_permissions : bool;
  mcp_elicitations : bool;
}

(* skill_approval / request_permissions / mcp_elicitations
   carry serde defaults (false) upstream. *)
let granular_approval_config_new ~sandbox_approval ~rules =
  { sandbox_approval; rules; skill_approval = false;
    request_permissions = false; mcp_elicitations = false }

let granular_allows_sandbox_approval config =
  config.sandbox_approval

let granular_allows_rules config = config.rules
let granular_allows_skill_approval config = config.skill_approval

let granular_allows_request_permissions config =
  config.request_permissions

let granular_allows_mcp_elicitations config =
  config.mcp_elicitations

type ask_for_approval =
  | Approval_untrusted
  | Approval_on_request
  | Approval_granular of granular_approval_config
  | Approval_never

let default_ask_for_approval = Approval_on_request

let ask_for_approval_to_string = function
  | Approval_untrusted -> "untrusted"
  | Approval_on_request -> "on-request"
  | Approval_granular _ -> "granular"
  | Approval_never -> "never"

type permission_profile_kind =
  | Profile_read_only
  | Profile_workspace_write
  | Profile_disabled

let permission_profile_kind_to_string = function
  | Profile_read_only -> "read-only"
  | Profile_workspace_write -> "workspace-write"
  | Profile_disabled -> "disabled"

(* protocol/src/models.rs built-in profile ids *)
let built_in_profile_read_only_id = ":read-only"
let built_in_profile_workspace_id = ":workspace"
let built_in_profile_danger_full_access_id =
  ":danger-full-access"

type active_permission_profile = {
  profile_id : string;
  extends : string option;
}

let active_permission_profile_new profile_id =
  { profile_id; extends = None }

let active_permission_profile_read_only =
  active_permission_profile_new built_in_profile_read_only_id

type approval_preset = {
  preset_id : string;
  preset_label : string;
  preset_description : string;
  preset_approval : ask_for_approval;
  preset_active_profile : active_permission_profile;
  preset_permission_profile : permission_profile_kind;
}

let builtin_approval_presets =
  [ { preset_id = "read-only";
      preset_label = "Read Only";
      preset_description =
        "Codex can read files in the current workspace. \
         Approval is required to edit files or access the \
         internet.";
      preset_approval = Approval_on_request;
      preset_active_profile =
        active_permission_profile_new
          built_in_profile_read_only_id;
      preset_permission_profile = Profile_read_only };
    { preset_id = "auto";
      preset_label = "Default";
      preset_description =
        "Codex can read and edit files in the current \
         workspace, and run commands. Approval is required \
         to access the internet or edit other files. \
         (Identical to Agent mode)";
      preset_approval = Approval_on_request;
      preset_active_profile =
        active_permission_profile_new
          built_in_profile_workspace_id;
      preset_permission_profile = Profile_workspace_write };
    { preset_id = "full-access";
      preset_label = "Full Access";
      preset_description =
        "Codex can edit files outside this workspace and \
         access the internet without asking for approval. \
         Exercise caution when using.";
      preset_approval = Approval_never;
      preset_active_profile =
        active_permission_profile_new
          built_in_profile_danger_full_access_id;
      preset_permission_profile = Profile_disabled } ]

let builtin_permission_profile_for_active active =
  if active.extends <> None then None
  else if active.profile_id = built_in_profile_read_only_id
  then Some Profile_read_only
  else if active.profile_id = built_in_profile_workspace_id
  then Some Profile_workspace_write
  else if
    active.profile_id
    = built_in_profile_danger_full_access_id
  then Some Profile_disabled
  else None

let approval_preset_by_id preset_id =
  List.find_opt
    (fun preset -> preset.preset_id = preset_id)
    builtin_approval_presets

let approval_presets_remaining_long_tail =
  [ "PermissionProfile read_only/workspace_write field-level \
     shape is the protocol/sandbox tracks' body";
    "preset rendering in TUI/MCP surfaces is PTY capture" ]
