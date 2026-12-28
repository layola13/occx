(* Typed agents / notice / sandbox-workspace-write config-TOML
   structs (config/src/config_toml.rs AgentsToml /
   AgentRoleToml, config/src/types.rs Notice /
   ExternalConfigMigrationPrompts / SandboxWorkspaceWrite,
   round 81).

   These structs were only reached through the generic
   field-check table in Codex_config_toml_types and the
   hand-rolled sandbox_workspace_write extractor, which
   dropped arms: duplicated agents / notice /
   sandbox_workspace_write fields at the ConfigToml root were
   checked twice and extracted first-wins instead of
   duplicate-field, duplicated known fields inside
   sandbox_workspace_write kept the first sighting silently,
   and a datetime writable_roots element was rejected even
   though AbsolutePathBuf deserializes from the datetime
   string spelling.  Those sites are fixed in
   Codex_config_toml_types; this module carries the typed
   serde surface that had no exact struct-level bodies,
   reusing the Codex_config_toml_types reasoning_effort and
   sandbox_workspace_write types.

   Serde shape:
   - Every struct carries only #[schemars(deny_unknown_fields)]:
     unknown keys are ignored by serde even repeated or
     ill-typed, and their values never decode -- except in
     AgentsToml, where an unknown key is a flattened role
     name (below).  Known fields decode in document order; a
     duplicate known field errors before its second value
     decodes, and an ill-typed first sighting errors first.
   - AgentsToml.roles is #[serde(default, flatten)]
     BTreeMap<String, AgentRoleToml>: every key that is not a
     known direct field (max_threads is the alias of
     max_concurrent_threads_per_session, so it is direct,
     never a role) is a role.  Flatten buffering decodes the
     direct fields in document order first however roles
     interleave, then the roles in document order among
     themselves; a duplicated role name decodes every
     sighting and the last wins, roles canonical sorted.
     Alias + canonical (either order) is a duplicate field
     naming the canonical field.  max_concurrent_threads_
     per_session is Option<usize> (zero decodes; the
     schemars range(min = 1) is schema-only), max_depth
     Option<i32>, job_max_runtime_seconds Option<u64> (a
     schemars(skip) no-op retained for compatibility, still
     decoded and encoded).  default_subagent_reasoning_
     effort is the custom ReasoningEffort deserialize: any
     non-empty string (a datetime as its spelling), unknown
     values kept as Custom, the empty string is
     "reasoning_effort must not be empty", a non-string is
     the String wording.
   - AgentRoleToml fields are all Option; config_file is
     AbsolutePathBuf ("path string" wording, a datetime as
     its spelling; resolution against the defining config's
     base stays with the consumer guard) and
     nickname_candidates is Vec<String> (datetime elements
     as their spellings).
   - Notice: hide_gpt_5_1_codex_max_migration_prompt is
     renamed "hide_gpt-5.1-codex-max_migration_prompt" (the
     snake_case Rust spelling is an unknown key, ignored);
     model_migrations is #[serde(default)] BTreeMap<String,
     String> and external_config_migration_prompts is
     #[serde(default)] ExternalConfigMigrationPrompts, both
     materializing empty / default when absent and always
     encoding.  Map entries decode every sighting, last
     wins, canonical sorted; a non-table map is "a map".
   - ExternalConfigMigrationPrompts: home /
     home_last_prompted_at (i64) are Option, projects
     (BTreeMap<String, bool>) and project_last_prompted_at
     (BTreeMap<String, i64>) are #[serde(default)].
   - SandboxWorkspaceWrite fields all carry #[serde(default)]:
     writable_roots Vec<AbsolutePathBuf>, network_access /
     exclude_tmpdir_env_var / exclude_slash_tmp bool, all
     always encoding.
   - Serialize (structs): Option fields skip when None (the
     toml serializer drops None table values), present
     fields encode in declaration order with the canonical
     max_concurrent_threads_per_session spelling and the
     renamed notice key, flattened roles encode after the
     direct fields in sorted order, unknown keys drop,
     encode does not re-validate.  Debug is derived
     (BTreeMaps print sorted, AbsolutePathBuf prints as the
     tuple struct AbsolutePathBuf("..."), ReasoningEffort
     prints its variant / Custom("...")).

   Reuse note: ococ has no agents / notice /
   sandbox-workspace-write config-TOML struct surface
   (registration only, no linking). *)

module Apps = Codex_config_apps_config_toml
module T = Codex_toml
module Ty = Codex_config_toml_types

let ( let* ) = Result.bind

(* ---------- scalar decoders ---------- *)

let decode_string value =
  match Apps.string_of_value value with
  | Some s -> Ok s
  | None -> Apps.invalid_type value "a string"

let decode_path value =
  match Apps.string_of_value value with
  | Some s -> Ok s
  | None -> Apps.invalid_type value "path string"

let decode_int expected in_range value =
  match value with
  | T.Integer i ->
      if in_range i then Ok i
      else
        Error
          (Printf.sprintf "invalid value: integer `%Ld`, expected %s" i
             expected)
  | _ -> Apps.invalid_type value expected

let decode_usize = decode_int "usize" (fun i -> i >= 0L)

let decode_i32 =
  decode_int "i32" (fun i -> i >= -2147483648L && i <= 2147483647L)

let decode_u64 = decode_int "u64" (fun i -> i >= 0L)
let decode_i64 = decode_int "i64" (fun _ -> true)

(* ReasoningEffort custom Deserialize: String::deserialize,
   then FromStr (empty is the custom error, unknown is
   Custom). *)
let decode_reasoning_effort value =
  match Apps.string_of_value value with
  | Some "" -> Error "reasoning_effort must not be empty"
  | Some s -> Ok (Ty.reasoning_effort_of_string s)
  | None -> Apps.invalid_type value "a string"

let decode_string_list value =
  match value with
  | T.Array items ->
      let rec go acc = function
        | [] -> Ok (List.rev acc)
        | item :: rest -> (
            match decode_string item with
            | Ok s -> go (s :: acc) rest
            | Error _ as e -> e)
      in
      go [] items
  | _ -> Apps.invalid_type value "a sequence"

let decode_path_list value =
  match value with
  | T.Array items ->
      let rec go acc = function
        | [] -> Ok (List.rev acc)
        | item :: rest -> (
            match decode_path item with
            | Ok s -> go (s :: acc) rest
            | Error _ as e -> e)
      in
      go [] items
  | _ -> Apps.invalid_type value "a sequence"

(* BTreeMap<String, V>: every sighting decodes, last wins,
   canonical sorted. *)
let decode_map decode_value value =
  match value with
  | T.Table entries -> Apps.decode_map entries decode_value
  | _ -> Apps.invalid_type value "a map"

(* ---------- AgentRoleToml / AgentsToml ---------- *)

type agent_role = {
  ar_description : string option;
  ar_config_file : string option;
  ar_nickname_candidates : string list option;
}

let default_agent_role =
  {
    ar_description = None;
    ar_config_file = None;
    ar_nickname_candidates = None;
  }

type agents = {
  ag_enabled : bool option;
  ag_max_concurrent_threads_per_session : int64 option;
  ag_max_depth : int64 option;
  ag_default_subagent_model : string option;
  ag_default_subagent_reasoning_effort : Ty.reasoning_effort option;
  ag_job_max_runtime_seconds : int64 option;
  ag_interrupt_message : bool option;
  ag_roles : (string * agent_role) list;
}

let default_agents =
  {
    ag_enabled = None;
    ag_max_concurrent_threads_per_session = None;
    ag_max_depth = None;
    ag_default_subagent_model = None;
    ag_default_subagent_reasoning_effort = None;
    ag_job_max_runtime_seconds = None;
    ag_interrupt_message = None;
    ag_roles = [];
  }

let decode_agent_role value =
  match value with
  | T.Table entries ->
      Apps.decode_struct entries default_agent_role
        [
          ( "description",
            Apps.opt_field decode_string (fun acc s ->
                { acc with ar_description = s }) );
          ( "config_file",
            Apps.opt_field decode_path (fun acc s ->
                { acc with ar_config_file = s }) );
          ( "nickname_candidates",
            Apps.opt_field decode_string_list (fun acc xs ->
                { acc with ar_nickname_candidates = xs }) );
        ]
  | _ -> Apps.invalid_type value "struct AgentRoleToml"

(* Direct-field handlers keyed by canonical name; the
   max_threads alias resolves to the canonical field. *)
let agents_direct_handlers =
  [
    ( "enabled",
      Apps.opt_field Apps.decode_bool (fun acc b ->
          { acc with ag_enabled = b }) );
    ( "max_concurrent_threads_per_session",
      Apps.opt_field decode_usize (fun acc n ->
          { acc with ag_max_concurrent_threads_per_session = n }) );
    ( "max_depth",
      Apps.opt_field decode_i32 (fun acc n ->
          { acc with ag_max_depth = n }) );
    ( "default_subagent_model",
      Apps.opt_field decode_string (fun acc s ->
          { acc with ag_default_subagent_model = s }) );
    ( "default_subagent_reasoning_effort",
      Apps.opt_field decode_reasoning_effort (fun acc effort ->
          { acc with ag_default_subagent_reasoning_effort = effort }) );
    ( "job_max_runtime_seconds",
      Apps.opt_field decode_u64 (fun acc n ->
          { acc with ag_job_max_runtime_seconds = n }) );
    ( "interrupt_message",
      Apps.opt_field Apps.decode_bool (fun acc b ->
          { acc with ag_interrupt_message = b }) );
  ]

let agents_canonical key =
  if key = "max_threads" then "max_concurrent_threads_per_session"
  else key

let decode_agents value =
  match value with
  | T.Table entries ->
      let is_direct (key, _) =
        List.mem_assoc (agents_canonical key) agents_direct_handlers
      in
      (* flatten buffering: direct fields first in document
         order, duplicate canonical before its second value *)
      let rec go_direct seen acc = function
        | [] -> Ok acc
        | (key, v) :: rest -> (
            let canonical = agents_canonical key in
            match List.assoc_opt canonical agents_direct_handlers with
            | None -> go_direct seen acc rest
            | Some handler ->
                if List.mem canonical seen then
                  Apps.duplicate_field canonical
                else (
                  match handler acc v with
                  | Ok acc -> go_direct (canonical :: seen) acc rest
                  | Error _ as e -> e))
      in
      let* agents =
        go_direct [] default_agents (List.filter is_direct entries)
      in
      let* roles =
        Apps.decode_map
          (List.filter (fun entry -> not (is_direct entry)) entries)
          decode_agent_role
      in
      Ok { agents with ag_roles = roles }
  | _ -> Apps.invalid_type value "struct AgentsToml"

(* ---------- ExternalConfigMigrationPrompts / Notice ---------- *)

type external_config_migration_prompts = {
  ecmp_home : bool option;
  ecmp_home_last_prompted_at : int64 option;
  ecmp_projects : (string * bool) list;
  ecmp_project_last_prompted_at : (string * int64) list;
}

let default_external_config_migration_prompts =
  {
    ecmp_home = None;
    ecmp_home_last_prompted_at = None;
    ecmp_projects = [];
    ecmp_project_last_prompted_at = [];
  }

let decode_external_config_migration_prompts value =
  match value with
  | T.Table entries ->
      Apps.decode_struct entries
        default_external_config_migration_prompts
        [
          ( "home",
            Apps.opt_field Apps.decode_bool (fun acc b ->
                { acc with ecmp_home = b }) );
          ( "home_last_prompted_at",
            Apps.opt_field decode_i64 (fun acc n ->
                { acc with ecmp_home_last_prompted_at = n }) );
          ( "projects",
            Apps.field (decode_map Apps.decode_bool) (fun acc map ->
                { acc with ecmp_projects = map }) );
          ( "project_last_prompted_at",
            Apps.field (decode_map decode_i64) (fun acc map ->
                { acc with ecmp_project_last_prompted_at = map }) );
        ]
  | _ -> Apps.invalid_type value "struct ExternalConfigMigrationPrompts"

type notice = {
  n_hide_gov_cloud_guidance : bool option;
  n_hide_full_access_warning : bool option;
  n_hide_world_writable_warning : bool option;
  n_fast_default_opt_out : bool option;
  n_hide_rate_limit_model_nudge : bool option;
  n_hide_gpt5_1_migration_prompt : bool option;
  n_hide_gpt_5_1_codex_max_migration_prompt : bool option;
  n_model_migrations : (string * string) list;
  n_external_config_migration_prompts :
    external_config_migration_prompts;
}

let default_notice =
  {
    n_hide_gov_cloud_guidance = None;
    n_hide_full_access_warning = None;
    n_hide_world_writable_warning = None;
    n_fast_default_opt_out = None;
    n_hide_rate_limit_model_nudge = None;
    n_hide_gpt5_1_migration_prompt = None;
    n_hide_gpt_5_1_codex_max_migration_prompt = None;
    n_model_migrations = [];
    n_external_config_migration_prompts =
      default_external_config_migration_prompts;
  }

let decode_notice value =
  match value with
  | T.Table entries ->
      Apps.decode_struct entries default_notice
        [
          ( "hide_gov_cloud_guidance",
            Apps.opt_field Apps.decode_bool (fun acc b ->
                { acc with n_hide_gov_cloud_guidance = b }) );
          ( "hide_full_access_warning",
            Apps.opt_field Apps.decode_bool (fun acc b ->
                { acc with n_hide_full_access_warning = b }) );
          ( "hide_world_writable_warning",
            Apps.opt_field Apps.decode_bool (fun acc b ->
                { acc with n_hide_world_writable_warning = b }) );
          ( "fast_default_opt_out",
            Apps.opt_field Apps.decode_bool (fun acc b ->
                { acc with n_fast_default_opt_out = b }) );
          ( "hide_rate_limit_model_nudge",
            Apps.opt_field Apps.decode_bool (fun acc b ->
                { acc with n_hide_rate_limit_model_nudge = b }) );
          ( "hide_gpt5_1_migration_prompt",
            Apps.opt_field Apps.decode_bool (fun acc b ->
                { acc with n_hide_gpt5_1_migration_prompt = b }) );
          ( "hide_gpt-5.1-codex-max_migration_prompt",
            Apps.opt_field Apps.decode_bool (fun acc b ->
                {
                  acc with
                  n_hide_gpt_5_1_codex_max_migration_prompt = b;
                }) );
          ( "model_migrations",
            Apps.field (decode_map decode_string) (fun acc map ->
                { acc with n_model_migrations = map }) );
          ( "external_config_migration_prompts",
            Apps.field decode_external_config_migration_prompts
              (fun acc prompts ->
                { acc with n_external_config_migration_prompts = prompts })
          );
        ]
  | _ -> Apps.invalid_type value "struct Notice"

(* ---------- SandboxWorkspaceWrite ---------- *)

type sandbox_workspace_write = Ty.sandbox_workspace_write = {
  writable_roots : string list;
  network_access : bool;
  exclude_tmpdir_env_var : bool;
  exclude_slash_tmp : bool;
}

let default_sandbox_workspace_write = Ty.default_sandbox_workspace_write

let decode_sandbox_workspace_write value =
  match value with
  | T.Table entries ->
      Apps.decode_struct entries default_sandbox_workspace_write
        [
          ( "writable_roots",
            Apps.field decode_path_list (fun acc roots ->
                { acc with writable_roots = roots }) );
          ( "network_access",
            Apps.field Apps.decode_bool (fun acc b ->
                { acc with network_access = b }) );
          ( "exclude_tmpdir_env_var",
            Apps.field Apps.decode_bool (fun acc b ->
                { acc with exclude_tmpdir_env_var = b }) );
          ( "exclude_slash_tmp",
            Apps.field Apps.decode_bool (fun acc b ->
                { acc with exclude_slash_tmp = b }) );
        ]
  | _ -> Apps.invalid_type value "struct SandboxWorkspaceWrite"

(* ---------- encode (derived Serialize) ---------- *)

let encode_string s = T.String s
let encode_bool b = T.Boolean b
let encode_int n = T.Integer n

let encode_map encode_value entries =
  T.Table
    (List.map
       (fun (key, value) -> (key, encode_value value))
       (Apps.sorted entries))

let encode_agent_role role =
  T.Table
    (Apps.opt_entry "description" encode_string role.ar_description
    @ Apps.opt_entry "config_file" encode_string role.ar_config_file
    @ Apps.opt_entry "nickname_candidates"
        (fun xs -> T.Array (List.map encode_string xs))
        role.ar_nickname_candidates)

let encode_agents agents =
  T.Table
    (Apps.opt_entry "enabled" encode_bool agents.ag_enabled
    @ Apps.opt_entry "max_concurrent_threads_per_session" encode_int
        agents.ag_max_concurrent_threads_per_session
    @ Apps.opt_entry "max_depth" encode_int agents.ag_max_depth
    @ Apps.opt_entry "default_subagent_model" encode_string
        agents.ag_default_subagent_model
    @ Apps.opt_entry "default_subagent_reasoning_effort"
        (fun effort -> T.String (Ty.reasoning_effort_to_string effort))
        agents.ag_default_subagent_reasoning_effort
    @ Apps.opt_entry "job_max_runtime_seconds" encode_int
        agents.ag_job_max_runtime_seconds
    @ Apps.opt_entry "interrupt_message" encode_bool
        agents.ag_interrupt_message
    @ List.map
        (fun (name, role) -> (name, encode_agent_role role))
        (Apps.sorted agents.ag_roles))

let encode_external_config_migration_prompts prompts =
  T.Table
    (Apps.opt_entry "home" encode_bool prompts.ecmp_home
    @ Apps.opt_entry "home_last_prompted_at" encode_int
        prompts.ecmp_home_last_prompted_at
    @ [ ("projects", encode_map encode_bool prompts.ecmp_projects) ]
    @ [
        ( "project_last_prompted_at",
          encode_map encode_int prompts.ecmp_project_last_prompted_at );
      ])

let encode_notice notice =
  T.Table
    (Apps.opt_entry "hide_gov_cloud_guidance" encode_bool
       notice.n_hide_gov_cloud_guidance
    @ Apps.opt_entry "hide_full_access_warning" encode_bool
        notice.n_hide_full_access_warning
    @ Apps.opt_entry "hide_world_writable_warning" encode_bool
        notice.n_hide_world_writable_warning
    @ Apps.opt_entry "fast_default_opt_out" encode_bool
        notice.n_fast_default_opt_out
    @ Apps.opt_entry "hide_rate_limit_model_nudge" encode_bool
        notice.n_hide_rate_limit_model_nudge
    @ Apps.opt_entry "hide_gpt5_1_migration_prompt" encode_bool
        notice.n_hide_gpt5_1_migration_prompt
    @ Apps.opt_entry "hide_gpt-5.1-codex-max_migration_prompt"
        encode_bool
        notice.n_hide_gpt_5_1_codex_max_migration_prompt
    @ [
        ("model_migrations", encode_map encode_string
           notice.n_model_migrations);
      ]
    @ [
        ( "external_config_migration_prompts",
          encode_external_config_migration_prompts
            notice.n_external_config_migration_prompts );
      ])

let encode_sandbox_workspace_write config =
  T.Table
    [
      ( "writable_roots",
        T.Array (List.map encode_string config.writable_roots) );
      ("network_access", T.Boolean config.network_access);
      ("exclude_tmpdir_env_var", T.Boolean config.exclude_tmpdir_env_var);
      ("exclude_slash_tmp", T.Boolean config.exclude_slash_tmp);
    ]

(* ---------- Debug (derived) ---------- *)

let debug_opt = Apps.debug_opt
let debug_bool b = string_of_bool b
let debug_int n = Int64.to_string n

let reasoning_effort_debug = function
  | Ty.Effort_none -> "None"
  | Ty.Minimal -> "Minimal"
  | Ty.Low -> "Low"
  | Ty.Medium -> "Medium"
  | Ty.High -> "High"
  | Ty.X_high -> "XHigh"
  | Ty.Max -> "Max"
  | Ty.Ultra -> "Ultra"
  | Ty.Persistent -> "Persistent"
  | Ty.Custom effort ->
      Printf.sprintf "Custom(%s)" (T.rust_debug_string effort)

let default_reasoning_effort = Ty.Medium

let agent_role_debug role =
  Printf.sprintf
    "AgentRoleToml { description: %s, config_file: %s, \
     nickname_candidates: %s }"
    (debug_opt T.rust_debug_string role.ar_description)
    (debug_opt
       (fun path ->
         Printf.sprintf "AbsolutePathBuf(%s)" (T.rust_debug_string path))
       role.ar_config_file)
    (debug_opt
       (fun xs ->
         "["
         ^ String.concat ", " (List.map T.rust_debug_string xs)
         ^ "]")
       role.ar_nickname_candidates)

let agents_debug agents =
  Printf.sprintf
    "AgentsToml { enabled: %s, max_concurrent_threads_per_session: \
     %s, max_depth: %s, default_subagent_model: %s, \
     default_subagent_reasoning_effort: %s, \
     job_max_runtime_seconds: %s, interrupt_message: %s, roles: %s }"
    (debug_opt debug_bool agents.ag_enabled)
    (debug_opt debug_int agents.ag_max_concurrent_threads_per_session)
    (debug_opt debug_int agents.ag_max_depth)
    (debug_opt T.rust_debug_string agents.ag_default_subagent_model)
    (debug_opt reasoning_effort_debug
       agents.ag_default_subagent_reasoning_effort)
    (debug_opt debug_int agents.ag_job_max_runtime_seconds)
    (debug_opt debug_bool agents.ag_interrupt_message)
    (Apps.debug_map agent_role_debug agents.ag_roles)

let external_config_migration_prompts_debug prompts =
  Printf.sprintf
    "ExternalConfigMigrationPrompts { home: %s, \
     home_last_prompted_at: %s, projects: %s, \
     project_last_prompted_at: %s }"
    (debug_opt debug_bool prompts.ecmp_home)
    (debug_opt debug_int prompts.ecmp_home_last_prompted_at)
    (Apps.debug_map debug_bool prompts.ecmp_projects)
    (Apps.debug_map debug_int prompts.ecmp_project_last_prompted_at)

let notice_debug notice =
  Printf.sprintf
    "Notice { hide_gov_cloud_guidance: %s, \
     hide_full_access_warning: %s, hide_world_writable_warning: %s, \
     fast_default_opt_out: %s, hide_rate_limit_model_nudge: %s, \
     hide_gpt5_1_migration_prompt: %s, \
     hide_gpt_5_1_codex_max_migration_prompt: %s, \
     model_migrations: %s, external_config_migration_prompts: %s }"
    (debug_opt debug_bool notice.n_hide_gov_cloud_guidance)
    (debug_opt debug_bool notice.n_hide_full_access_warning)
    (debug_opt debug_bool notice.n_hide_world_writable_warning)
    (debug_opt debug_bool notice.n_fast_default_opt_out)
    (debug_opt debug_bool notice.n_hide_rate_limit_model_nudge)
    (debug_opt debug_bool notice.n_hide_gpt5_1_migration_prompt)
    (debug_opt debug_bool
       notice.n_hide_gpt_5_1_codex_max_migration_prompt)
    (Apps.debug_map T.rust_debug_string notice.n_model_migrations)
    (external_config_migration_prompts_debug
       notice.n_external_config_migration_prompts)

let sandbox_workspace_write_debug config =
  Printf.sprintf
    "SandboxWorkspaceWrite { writable_roots: [%s], network_access: \
     %s, exclude_tmpdir_env_var: %s, exclude_slash_tmp: %s }"
    (String.concat ", "
       (List.map
          (fun path ->
            Printf.sprintf "AbsolutePathBuf(%s)"
              (T.rust_debug_string path))
          config.writable_roots))
    (debug_bool config.network_access)
    (debug_bool config.exclude_tmpdir_env_var)
    (debug_bool config.exclude_slash_tmp)
