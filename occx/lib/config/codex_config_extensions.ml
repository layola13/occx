(* Extension config surfaces: hooks, skills, guardian, feature policy,
   auth policy, browser/computer use, application requirements
   (OCCX-023).

   Upstream correspondence (baseline 52baeae):
   - HooksFile / HooksToml / HookStateToml /
     ManagedHooksRequirementsToml: config/src/hook_config.rs;
     HookEventsToml event names: protocol/src/hooks.rs
   - SkillsConfig / SkillConfig / BundledSkillsConfig /
     ScopedSkillsConfig / SkillConfigRules: config/src/skills_config.rs
   - GuardianPolicyLoader / GuardianPolicySnapshot:
     config/src/guardian.rs + guardian_policy.rs
   - filter_feature_settings / ignored_feature_warning /
     blocked_request: config/src/feature_policy.rs (wording verbatim)
   - ManagedAuthPolicy allows/effective workspaces:
     config/src/auth_policy.rs
   - BrowserUseConfigToml / ComputerUseConfigToml: browser_use.rs /
     computer_use.rs; requirements variants + AllowDenyRequirementToml:
     browser_computer_use_requirements.rs;
     InAppBrowserRequirementsToml: in_app_browser_requirements.rs
   - ApplicationRequirementsToml / application network domain
     validation (wording verbatim): application_requirements.rs;
     ApplicationStorageRequirementsToml:
     application_storage_requirements.rs

   Reuse note: ococ plugin/skill surfaces carry opencode semantics
   (lion criterion: rewritten); hook execution is the tools track's. *)

module T = Codex_toml

(* ---------- hooks ---------- *)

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

type hook_state = {
  enabled : bool option;
  trusted_hash : string option;
  trusted_content_hash : string option;
}

type hooks_toml = {
  events : (string * T.value) list; (* event name -> MatcherGroup list raw *)
  state : (string * hook_state) list;
}

let decode_hooks_toml raw =
  match raw with
  | T.Table entries ->
      let events =
        List.filter (fun (k, _) -> List.mem k hook_event_names) entries
      in
      let state =
        match List.assoc_opt "state" entries with
        | Some (T.Table states) ->
            List.map
              (fun (name, entry) ->
                let string_opt k =
                  match T.get k entry with
                  | Some (T.String s) -> Some s
                  | _ -> None
                in
                ( name,
                  {
                    enabled =
                      (match T.get "enabled" entry with
                      | Some (T.Boolean b) -> Some b
                      | _ -> None);
                    trusted_hash = string_opt "trusted_hash";
                    trusted_content_hash = string_opt "trusted_content_hash";
                  } ))
              states
        | _ -> []
      in
      Ok { events; state }
  | v ->
      Error
        (Printf.sprintf "invalid type: %s, expected struct HooksToml"
           (T.unexpected v))

let hook_handler_count hooks =
  List.fold_left
    (fun acc (_event, groups) ->
      acc
      +
      match groups with
      | T.Array groups ->
          List.fold_left
            (fun acc group ->
              acc
              +
              match T.get "hooks" group with
              | Some (T.Array handlers) -> List.length handlers
              | _ -> 0)
            0 groups
      | _ -> 0)
    0 hooks.events

type managed_hooks_requirements = {
  managed_dir : string option;
  windows_managed_dir : string option;
  hooks : hooks_toml;
}

let managed_hooks_is_empty m =
  m.managed_dir = None && m.windows_managed_dir = None
  && m.hooks.events = []

let managed_dir_for_platform m ~windows =
  if windows then m.windows_managed_dir else m.managed_dir

(* ---------- skills ---------- *)

type skill_config = {
  path : string option;
  name : string option;
  enabled : bool;
}

type skills_config = {
  catalog_layout : string option;
  bundled_enabled : bool option;
  include_instructions : bool option;
  max_context_tokens : int option;
  config : skill_config list;
  raw : T.value;
}

(* Strict SkillsConfig decode validity (skills_config.rs
   serde): SkillsConfig / SkillConfig / BundledSkillsConfig
   carry only #[schemars(deny_unknown_fields)], so unknown
   fields are accepted by serde; known fields must type-check,
   SkillConfig.enabled is required, max_context_tokens is
   NonZeroUsize, catalog_layout is the SkillCatalogLayout
   snake_case enum.  A duplicate known field is a serde
   duplicate-field error. *)
let skills_config_strictly_valid raw =
  let field_ok entries key check =
    match List.filter (fun (k, _) -> k = key) entries with
    | [] -> true
    | [ (_, v) ] -> check v
    | _ -> false
  in
  let bool_field entries key =
    field_ok entries key (function T.Boolean _ -> true | _ -> false)
  in
  let skill_entry_valid = function
    | T.Table entries ->
        (* path is AbsolutePathBuf and the TryFrom<toml::Value>
           decode bundled/rules use installs no base guard, so
           a relative spelling (incl. "~/...") fails the whole
           decode (round 66); name is a String, and a datetime
           deserializes as its string spelling *)
        field_ok entries "path" (function
          | T.String s -> String.length s > 0 && s.[0] = '/'
          | _ -> false)
        && field_ok entries "name" (function
             | T.String _ | T.Datetime _ -> true
             | _ -> false)
        && (match List.filter (fun (k, _) -> k = "enabled") entries with
           | [ (_, T.Boolean _) ] -> true
           | _ -> false)
    | _ -> false
  in
  match raw with
  | T.Table entries ->
      field_ok entries "catalog_layout" (function
        | T.String ("legacy" | "descriptions" | "descriptions_and_names") ->
            true
        | _ -> false)
      && field_ok entries "bundled" (function
           | T.Table bundled -> bool_field bundled "enabled"
           | _ -> false)
      && bool_field entries "include_instructions"
      && field_ok entries "max_context_tokens" (function
           | T.Integer i -> i > 0L
           | _ -> false)
      && field_ok entries "config" (function
           | T.Array xs -> List.for_all skill_entry_valid xs
           | _ -> false)
  | _ -> false

(* Extraction over the strict decode (round 66): a table that
   fails skills_config_strictly_valid decodes to the default
   whole, as upstream TryFrom errors and the bundled/rules
   consumers warn-and-skip; the previous body silently dropped
   ill-typed fields and defaulted a missing/ill-typed
   SkillConfig.enabled to true.  Datetime name/path spellings
   extract as their string form. *)
let decode_skills_config raw =
  if not (skills_config_strictly_valid raw) then
    {
      catalog_layout = None;
      bundled_enabled = None;
      include_instructions = None;
      max_context_tokens = None;
      config = [];
      raw;
    }
  else
  let config =
    match T.get "config" raw with
    | Some (T.Array xs) ->
        List.map
          (fun entry ->
            {
              path =
                (match T.get "path" entry with
                | Some (T.String s) -> Some s
                | Some (T.Datetime (s, _)) -> Some s
                | _ -> None);
              name =
                (match T.get "name" entry with
                | Some (T.String s) -> Some s
                | Some (T.Datetime (s, _)) -> Some s
                | _ -> None);
              enabled =
                (match T.get "enabled" entry with
                | Some (T.Boolean b) -> b
                | _ -> true);
            })
          xs
    | _ -> []
  in
  {
    catalog_layout =
      (match T.get "catalog_layout" raw with
      | Some (T.String s) -> Some s
      | _ -> None);
    bundled_enabled =
      (match T.get_path [ "bundled"; "enabled" ] raw with
      | Some (T.Boolean b) -> Some b
      | _ -> None);
    include_instructions =
      (match T.get "include_instructions" raw with
      | Some (T.Boolean b) -> Some b
      | _ -> None);
    max_context_tokens =
      (match T.get "max_context_tokens" raw with
      | Some (T.Integer i) -> Some (Int64.to_int i)
      | _ -> None);
    config;
    raw;
  }

type skill_config_rule_selector = By_path of string | By_name of string

type skill_config_rule = {
  selector : skill_config_rule_selector;
  enabled : bool;
}

(* Rust str::trim strips the Unicode White_Space property, not
   just ASCII whitespace (copy-style, as in requirements: this
   module precedes the later trim carriers in dune order).
   Strict UTF-8 decoding via Codex_toml.utf8_decode_at: invalid
   sequences are not code points and never trim. *)
let rust_trim s =
  let n = String.length s in
  let is_ws cp = Codex_config_unicode.property_matches "White_Space" cp in
  let start = ref 0 in
  let rec advance () =
    if !start < n then
      match T.utf8_decode_at s !start with
      | Some (width, cp) when is_ws cp ->
          start := !start + width;
          advance ()
      | _ -> ()
  in
  advance ();
  let stop = ref n in
  let rec retreat () =
    let i = ref (!stop - 1) in
    while !i > !start && Char.code s.[!i] land 0xc0 = 0x80 do
      decr i
    done;
    if !i >= !start then
      match T.utf8_decode_at s !i with
      | Some (width, cp) when is_ws cp && !i + width = !stop ->
          stop := !i;
          retreat ()
      | _ -> ()
  in
  retreat ();
  String.sub s !start (!stop - !start)

(* skill_config_rule_selector (skills_config.rs): exactly one
   selector must be present; a name is trimmed and an empty
   trimmed name is ignored; a path is canonicalized when it
   exists on disk and kept verbatim otherwise
   (canonicalize().unwrap_or_else(|_| path.clone()), then
   PathUri::from_abs_path; the selector string here is the
   absolute path spelling).  Both/neither selector entries are
   ignored (upstream warns). *)
let canonicalize_skill_path path =
  if String.length path > 0 && path.[0] = '/' then
    try Unix.realpath path with _ -> path
  else path

let skill_config_rule_selector (entry : skill_config) =
  match (entry.path, entry.name) with
  | Some path, None -> Some (By_path (canonicalize_skill_path path))
  | None, Some name ->
      let name = rust_trim name in
      if name = "" then None else Some (By_name name)
  | Some _, Some _ -> None
  | None, None -> None

(* One layer's entries in order; a later entry with the same
   selector replaces the earlier one and takes the later
   position (entries.retain + push in
   skill_config_rules_from_stack). *)
let skill_rules_of_config (skills : skills_config) =
  List.fold_left
    (fun acc (entry : skill_config) ->
      match skill_config_rule_selector entry with
      | None -> acc
      | Some selector ->
          List.filter (fun rule -> rule.selector <> selector) acc
          @ [ { selector; enabled = entry.enabled } ])
    [] skills.config

(* SkillConfigRules::resolve_disabled_paths: rules apply in
   order, later rules override earlier ones.  A path rule
   inserts/removes its path unconditionally (even when no
   loaded skill matches); a name rule touches every loaded
   skill whose name matches exactly.  Upstream returns a
   HashSet<PathUri>; the sorted list is its deterministic
   spelling here. *)
let resolve_disabled_paths rules skills =
  let disabled =
    List.fold_left
      (fun acc rule ->
        match rule.selector with
        | By_path path ->
            if rule.enabled then List.filter (fun p -> p <> path) acc
            else if List.mem path acc then acc
            else path :: acc
        | By_name name ->
            List.fold_left
              (fun acc (skill_name, path) ->
                if skill_name <> name then acc
                else if rule.enabled then
                  List.filter (fun p -> p <> path) acc
                else if List.mem path acc then acc
                else path :: acc)
              acc skills)
      [] rules
  in
  List.sort String.compare disabled

(* bundled_skills_enabled_from_stack over the effective
   (merged) config: no [skills] table, or a [skills] table
   that fails the strict decode, defaults to enabled (upstream
   warns); otherwise bundled.enabled with BundledSkillsConfig
   defaulting to enabled when absent. *)
let bundled_skills_enabled_of_effective effective =
  match T.get "skills" effective with
  | None -> true
  | Some skills ->
      if not (skills_config_strictly_valid skills) then true
      else
        match T.get_path [ "bundled"; "enabled" ] skills with
        | Some (T.Boolean b) -> b
        | _ -> true

(* ScopedSkillsConfig (skills_config.rs): the one skills type
   with serde deny_unknown_fields; required defaults to [].
   Entries decode in document order (round 66): an unknown key
   errors where it sits, interleaved with present-field type
   errors, a duplicate required errors before its second value
   decodes, and datetime elements deserialize as their string
   spelling.  The previous body pre-scanned unknown keys over
   the whole table, kept the first duplicate, and rejected
   datetime elements. *)
let decode_scoped_skills_config raw =
  match raw with
  | T.Table entries ->
      let rec go seen required = function
        | [] -> Ok (Option.value required ~default:[])
        | (k, v) :: rest -> (
            match k with
            | "required" ->
                if seen then
                  Error "duplicate field `required`"
                else (
                  match v with
                  | T.Array xs ->
                      let rec elements acc = function
                        | [] -> Ok (List.rev acc)
                        | T.String s :: rest -> elements (s :: acc) rest
                        | T.Datetime (s, _) :: rest ->
                            elements (s :: acc) rest
                        | x :: _ ->
                            Error
                              (Printf.sprintf
                                 "invalid type: %s, expected a string"
                                 (T.unexpected x))
                      in
                      (match elements [] xs with
                      | Ok ys -> go true (Some ys) rest
                      | Error _ as e -> e)
                  | _ ->
                      Error
                        (Printf.sprintf
                           "invalid type: %s, expected a sequence"
                           (T.unexpected v)))
            | _ ->
                Error
                  (Printf.sprintf
                     "unknown field `%s`, expected `required`" k))
      in
      go false None entries
  | v ->
      Error
        (Printf.sprintf "invalid type: %s, expected struct ScopedSkillsConfig"
           (T.unexpected v))

(* ---------- memories / plugins activation (types.rs) ---------- *)

(* MemoriesConfig::from(MemoriesToml): defaults applied, count and
   percent limits clamped (types.rs).  Input is the raw [memories]
   table (already decode-validated); version is "v1"/"v2". *)
type memories_config = {
  version : string;
  dual_write : bool;
  disable_on_external_context : bool;
  generate_memories : bool;
  use_memories : bool;
  dedicated_tools : bool;
  max_raw_memories_for_consolidation : int;
  max_unused_days : int64;
  max_rollout_age_days : int64;
  max_rollouts_per_startup : int;
  min_rollout_idle_hours : int64;
  min_rate_limit_remaining_percent : int64;
  extract_model : string option;
  consolidation_model : string option;
  consolidation_service_tier : string;
}

let memories_config_of_toml raw =
  let bool_or key default =
    match T.get key raw with Some (T.Boolean b) -> b | _ -> default
  in
  let int_or key default =
    match T.get key raw with
    | Some (T.Integer i) -> Int64.to_int i
    | _ -> default
  in
  let i64_or key default =
    match T.get key raw with Some (T.Integer i) -> i | _ -> default
  in
  let clamp lo hi v = max lo (min hi v) in
  let clamp64 lo hi v = max lo (min hi v) in
  {
    version =
      (match T.get "version" raw with
       | Some (T.String ("v1" | "v2" as v)) -> v
       | _ -> "v1");
    dual_write = bool_or "dual_write" false;
    disable_on_external_context =
      (match T.get "disable_on_external_context" raw with
       | Some (T.Boolean b) -> b
       | _ -> bool_or "no_memories_if_mcp_or_web_search" false);
    generate_memories = bool_or "generate_memories" true;
    use_memories = bool_or "use_memories" true;
    dedicated_tools = bool_or "dedicated_tools" false;
    max_raw_memories_for_consolidation =
      clamp 1 4096 (int_or "max_raw_memories_for_consolidation" 256);
    max_unused_days = clamp64 0L 365L (i64_or "max_unused_days" 30L);
    max_rollout_age_days =
      clamp64 0L 90L (i64_or "max_rollout_age_days" 10L);
    max_rollouts_per_startup =
      clamp 1 128 (int_or "max_rollouts_per_startup" 2);
    min_rollout_idle_hours =
      clamp64 1L 48L (i64_or "min_rollout_idle_hours" 6L);
    min_rate_limit_remaining_percent =
      clamp64 0L 100L (i64_or "min_rate_limit_remaining_percent" 25L);
    extract_model =
      (match T.get "extract_model" raw with
       | Some (T.String s) -> Some s
       | _ -> None);
    consolidation_model =
      (match T.get "consolidation_model" raw with
       | Some (T.String s) -> Some s
       | _ -> None);
    consolidation_service_tier =
      (match T.get "consolidation_service_tier" raw with
       | Some (T.String s) -> s
       | _ -> "default");
  }

(* PluginsConfigToml::allows_plugin (types.rs): an explicit per-plugin
   [enabled] wins; otherwise [_default].enabled; otherwise allowed.
   Input is the raw [plugins] table. *)
let plugins_allows_plugin raw plugin_id =
  let enabled_of table =
    match T.get "enabled" table with
    | Some (T.Boolean b) -> Some b
    | _ -> None
  in
  match Option.bind (T.get plugin_id raw) enabled_of with
  | Some b -> b
  | None -> (
      match Option.bind (T.get "_default" raw) enabled_of with
      | Some b -> b
      | None -> true)

let plugins_explicit_enabled raw plugin_id =
  match T.get plugin_id raw with
  | Some table -> (
      match T.get "enabled" table with
      | Some (T.Boolean b) -> Some b
      | _ -> None)
  | None -> None

(* ---------- guardian ---------- *)

type guardian_policy_snapshot = {
  revision : int64;
  has_binding : bool;
  policy_config : string option;
  extra_policy : string option;
}

(* ---------- feature policy ---------- *)

let ignored_feature_warning key =
  Printf.sprintf "Ignoring `features.%s` because the host does not allow it."
    key

(* feature_for_key (features/src/lib.rs + legacy.rs): a canonical
   [features] key resolves to itself, a legacy alias resolves to its
   feature's canonical key, and anything else -- including the
   structured "tool_registry" table, which is a known [features] key
   but not a Feature -- resolves to None and can never be blocked.
   Copy-style: this module precedes the features registry in dune
   order, so the ten alias pairs are carried here over the field
   tables' canonical key census. *)
let legacy_feature_aliases =
  [
    ("connectors", "apps");
    ("enable_experimental_windows_sandbox", "experimental_windows_sandbox");
    ("experimental_use_unified_exec_tool", "unified_exec");
    ("request_permissions", "exec_permission_approvals");
    ("web_search", "web_search_request");
    ("imagegenext", "image_generation");
    ("collab", "multi_agent");
    ("memory_tool", "memories");
    ("telepathy", "chronicle");
    ("codex_hooks", "hooks");
  ]

let canonical_feature_key key =
  if List.mem key Codex_config_toml_field_tables.feature_keys then Some key
  else List.assoc_opt key legacy_feature_aliases

(* blocked_request: false opt-outs are never blocked; tables count as
   requests even with an opt-out field; an unresolvable key is never
   blocked; the policy predicate sees the canonical key, because
   upstream FeaturePolicy::allows takes the resolved Feature.  The
   returned keys stay raw, matching filter_feature_settings' removed
   list (key.to_owned() in retain order). *)
let blocked_feature_keys ~allows features =
  match features with
  | T.Table entries ->
      List.filter_map
        (fun (key, value) ->
          if value = T.Boolean false then None
          else
            match canonical_feature_key key with
            | None -> None
            | Some canonical -> if allows canonical then None else Some key)
        entries
  | _ -> []

(* filter_feature_settings: retain in place, so the [features] table
   keeps its position among the top-level keys (toml preserve_order)
   and every other entry is untouched, order included. *)
let filter_feature_settings ~allows config =
  match config with
  | T.Table entries -> (
      match List.assoc_opt "features" entries with
      | Some (T.Table fields) ->
          let blocked = blocked_feature_keys ~allows (T.Table fields) in
          let features =
            T.Table
              (List.filter (fun (k, _) -> not (List.mem k blocked)) fields)
          in
          let replaced = ref false in
          let entries =
            List.map
              (fun (k, v) ->
                if k = "features" && not !replaced then (
                  replaced := true;
                  (k, features))
                else (k, v))
              entries
          in
          (T.Table entries, blocked)
      | _ -> (config, []))
  | other -> (other, [])

(* blocked_requests (feature_policy.rs): canonical keys in a
   BTreeSet -- sorted, deduplicated across layers -- over the
   enabled layers low-to-high, skipping the editing user layer by
   name equality.  Layer facts arrive injected as
   (name, disabled, config) triples. *)
let feature_policy_blocked_keys ~allows ~layers ~editing_user_layer =
  let blocked = ref [] in
  List.iter
    (fun (name, disabled, config) ->
      if disabled then ()
      else if editing_user_layer = Some name then ()
      else
        match T.get "features" config with
        | Some (T.Table _ as features) ->
            List.iter
              (fun key ->
                match canonical_feature_key key with
                | Some canonical ->
                    if not (List.mem canonical !blocked) then
                      blocked := canonical :: !blocked
                | None -> ())
              (blocked_feature_keys ~allows features)
        | _ -> ())
    layers;
  List.sort String.compare !blocked

(* validate_requests: blocked_requests plus enabled
   feature_requirements pins (unknown keys and disabled pins never
   block; aliases canonicalize), reporting the first key in
   BTreeSet order as ConstraintError::FeatureNotAllowed wrapped in
   io::ErrorKind::InvalidData -- not the InvalidInput the plain
   From<ConstraintError> conversion uses. *)
let feature_policy_validate_requests ~allows ~layers ~editing_user_layer
    ~requirements_entries =
  let blocked =
    feature_policy_blocked_keys ~allows ~layers ~editing_user_layer
  in
  let blocked =
    List.fold_left
      (fun acc (key, enabled) ->
        if not enabled then acc
        else
          match canonical_feature_key key with
          | Some canonical when not (allows canonical) ->
              if List.mem canonical acc then acc else canonical :: acc
          | _ -> acc)
      blocked requirements_entries
    |> List.sort String.compare
  in
  match blocked with
  | [] -> Ok ()
  | key :: _ ->
      Error
        ( "InvalidData",
          Printf.sprintf "feature `features.%s` is not allowed by the host"
            key )

(* feature_warnings: blocked_requests with no editing layer and no
   requirements pins, one warning per canonical key in sorted
   order. *)
let feature_policy_warnings ~allows ~layers =
  feature_policy_blocked_keys ~allows ~layers ~editing_user_layer:None
  |> List.map ignored_feature_warning

(* ---------- auth policy ---------- *)

type managed_auth_policy = {
  allowed_login_methods : string list option;
  allowed_chatgpt_workspaces : string list option;
}

let effective_chatgpt_workspaces policy forced =
  match (forced, policy.allowed_chatgpt_workspaces) with
  | Some forced, Some allowed ->
      Some (List.filter (fun w -> List.mem w allowed) forced)
  | Some forced, None -> Some forced
  | None, Some allowed -> Some allowed
  | None, None -> None

let allows_login_method policy ~method_ ~forced_login_method
    ~forced_workspaces =
  (match forced_login_method with
  | None -> true
  | Some forced -> forced = method_)
  && (match policy.allowed_login_methods with
    | None -> true
    | Some allowed -> List.mem method_ allowed)
  && (method_ <> "chatgpt"
     ||
     match effective_chatgpt_workspaces policy forced_workspaces with
     | None -> true
     | Some workspaces -> workspaces <> [])

let allowed_login_methods policy ~forced_login_method ~forced_workspaces =
  List.filter
    (fun method_ ->
      allows_login_method policy ~method_ ~forced_login_method
        ~forced_workspaces)
    [ "api"; "chatgpt" ]

(* AuthMode::uses_codex_backend (protocol/src/auth.rs); mode names
   are the serde spellings stored in auth.json. *)
let auth_mode_uses_codex_backend mode =
  match mode with
  | "chatgpt" | "chatgptAuthTokens" | "headers" | "agentIdentity"
  | "personalAccessToken" ->
      true
  | _ -> false (* apikey, bedrockApiKey, bedrockAccessKeys *)

(* login/src/auth/manager.rs auth_mode_is_allowed: a mode maps to
   the chatgpt method when it uses the Codex backend, else api. *)
let auth_mode_is_allowed ~allowed_login_methods ~mode =
  let method_ =
    if auth_mode_uses_codex_backend mode then "chatgpt" else "api"
  in
  match allowed_login_methods with
  | None -> true
  | Some allowed -> List.mem method_ allowed

(* validate_auth_restrictions, method arm: the error wording when
   the stored mode is not among the allowed login methods. *)
let auth_restriction_error ~allowed_login_methods ~mode =
  if auth_mode_is_allowed ~allowed_login_methods ~mode then None
  else
    match allowed_login_methods with
    | Some allowed when List.mem "api" allowed ->
        Some "API key login is required"
    | Some _ -> Some "ChatGPT login is required"
    | None -> None

(* AuthConfig::load_auth filtering (cfg-26): the stored auth is
   visible to `login status` only when its mode passes the allowed
   login methods derived from forced_login_method + managed
   policy; otherwise load_auth returns None and the CLI prints
   "Not logged in" with exit 1.  Workspace restrictions are the
   caller's arm (they need the account id). *)
let stored_auth_visible policy ~forced_login_method ~forced_workspaces
    ~mode =
  let allowed =
    allowed_login_methods policy ~forced_login_method
      ~forced_workspaces
  in
  auth_mode_is_allowed ~allowed_login_methods:(Some allowed) ~mode

(* enforce_login_restrictions method violation wording
   (manager.rs): Some message means log out with that message. *)
let forced_login_method_violation ~forced_login_method ~mode =
  match forced_login_method with
  | None -> None
  | Some "api" ->
      if auth_mode_uses_codex_backend mode then
        Some
          "API key login is required, but ChatGPT is currently \
           being used. Logging out."
      else None
  | Some "chatgpt" ->
      if auth_mode_uses_codex_backend mode then None
      else
        Some
          "ChatGPT login is required, but an API key is currently \
           being used. Logging out."
  | Some _ -> None

(* ---------- browser / computer use ---------- *)

type allow_deny = Allow | Deny
(* AllowDenyRequirementToml serde lowercase *)

let allow_deny_of_string = function
  | "allow" -> Some Allow
  | "deny" -> Some Deny
  | _ -> None

let browser_use_config_fields =
  [ "allow_history_access"; "default_origin_policy"; "origins" ]

let browser_origin_policy_fields =
  [ "access"; "downloads"; "uploads"; "full_cdp_access" ]

let browser_use_requirements_fields =
  [
    "extension";
    "allow_webmcp";
    "bypass_network_sandbox_policy";
    "allow_history_access";
    "disable_auto_review";
    "allow_global_persistent_approval";
    "default_origin_policy";
    "origins";
  ]

let computer_use_config_fields = [ "default_app_access"; "macos"; "windows" ]

let computer_use_requirements_fields =
  [
    "allow_locked_computer_use";
    "allow_persistent_approval";
    "default_app_access";
    "macos";
    "windows";
  ]

(* Typed BrowserUseConfigToml / ComputerUseConfigToml
   (browser_use.rs / computer_use.rs, round 56).  Both carry
   only #[schemars(deny_unknown_fields)]: serde deserialize
   ignores unknown fields (requirements-only spellings such as
   allow_webmcp / auto_review included), reports the first
   present-field error in document order, rejects a duplicated
   known field, and only then reports a missing required field
   (the windows exe entry).  Origins / bundle_ids / aumids are
   BTreeMaps, so decoded entries are key-sorted.  Serialize
   omits None fields in declaration order (the toml serializer
   skips None); Debug is the derived spelling. *)

let allow_deny_to_string = function Allow -> "allow" | Deny -> "deny"

let allow_deny_debug = function Allow -> "Allow" | Deny -> "Deny"

type browser_origin_policy_config = {
  access : allow_deny option;
  downloads : allow_deny option;
  uploads : allow_deny option;
  full_cdp_access : allow_deny option;
}

let default_browser_origin_policy_config =
  { access = None; downloads = None; uploads = None; full_cdp_access = None }

type browser_use_config = {
  allow_history_access : bool option;
  default_origin_policy : browser_origin_policy_config option;
  origins : (string * browser_origin_policy_config) list option;
}

let default_browser_use_config =
  { allow_history_access = None; default_origin_policy = None; origins = None }

type computer_use_macos_config = {
  bundle_ids : (string * allow_deny) list option;
}

type computer_use_windows_exe_config = {
  publisher_name : string;
  product_name : string;
  binary_name : string option;
  exe_access : allow_deny;
}

type computer_use_windows_config = {
  aumids : (string * allow_deny) list option;
  exes : computer_use_windows_exe_config list option;
}

type computer_use_config = {
  default_app_access : allow_deny option;
  macos : computer_use_macos_config option;
  windows : computer_use_windows_config option;
}

let default_computer_use_config =
  { default_app_access = None; macos = None; windows = None }

let ( let* ) = Result.bind

let bc_invalid value expected =
  Error
    (Printf.sprintf "invalid type: %s, expected %s" (T.unexpected value)
       expected)

let bc_allow_deny = function
  (* derive enum (round 76): a TOML datetime deserializes as
     its string spelling, so it is an unknown variant, not an
     invalid type *)
  | T.String s | T.Datetime (s, _) -> (
      match allow_deny_of_string s with
      | Some v -> Ok v
      | None ->
          Error
            (Printf.sprintf
               "unknown variant `%s`, expected `allow` or `deny`" s))
  | v -> bc_invalid v "enum AllowDenyRequirementToml"

let bc_bool = function
  | T.Boolean b -> Ok b
  | v -> bc_invalid v "a boolean"

let bc_string = function
  (* a TOML datetime deserializes as its string spelling
     into a String field upstream (round 84: the exe /
     request-header string fields rejected it) *)
  | T.String s | T.Datetime (s, _) -> Ok s
  | v -> bc_invalid v "a string"

(* BTreeMap canonical order for encode / Debug of a
   hand-built map value (round 84) *)
let bc_sorted entries =
  List.sort (fun (a, _) (b, _) -> String.compare a b) entries

(* Document-order struct decode: [fields] maps a known field
   name to its value decoder (returning the updated record);
   unknown keys are ignored, a repeated known key is the
   duplicate-field error before its value is decoded. *)
let bc_struct name fields init = function
  | T.Table entries ->
      let rec go seen acc = function
        | [] -> Ok acc
        | (key, value) :: rest -> (
            match List.assoc_opt key fields with
            | None -> go seen acc rest
            | Some decode ->
                if List.mem key seen then
                  Error (Printf.sprintf "duplicate field `%s`" key)
                else
                  let* acc = decode acc value in
                  go (key :: seen) acc rest)
      in
      go [] init entries
  | v -> bc_invalid v ("struct " ^ name)

let bc_opt decode value =
  let* v = decode value in
  Ok (Some v)

let bc_allow_deny_map = function
  | T.Table entries ->
      let rec go acc = function
        | [] -> Ok (List.sort (fun (a, _) (b, _) -> String.compare a b) acc)
        | (key, value) :: rest ->
            let* v = bc_allow_deny value in
            go
              ((key, v) :: List.filter (fun (k, _) -> k <> key) acc)
              rest
      in
      go [] entries
  | v -> bc_invalid v "a map"

let decode_browser_origin_policy_config value =
  let field set =
    fun acc v ->
      let* decoded = bc_opt bc_allow_deny v in
      Ok (set acc decoded)
  in
  bc_struct "BrowserUseOriginPolicyConfigToml"
    [
      ("access", field (fun a v -> { a with access = v }));
      ("downloads", field (fun a v -> { a with downloads = v }));
      ("uploads", field (fun a v -> { a with uploads = v }));
      ("full_cdp_access", field (fun a v -> { a with full_cdp_access = v }));
    ]
    default_browser_origin_policy_config value

let decode_browser_use_config value =
  bc_struct "BrowserUseConfigToml"
    [
      ( "allow_history_access",
        fun acc v ->
          let* decoded = bc_opt bc_bool v in
          Ok { acc with allow_history_access = decoded } );
      ( "default_origin_policy",
        fun acc v ->
          let* decoded = bc_opt decode_browser_origin_policy_config v in
          Ok { acc with default_origin_policy = decoded } );
      ( "origins",
        fun acc v ->
          let* decoded =
            bc_opt
              (function
                | T.Table entries ->
                    let rec go acc = function
                      | [] ->
                          Ok
                            (List.sort
                               (fun (a, _) (b, _) -> String.compare a b)
                               acc)
                      | (origin, policy) :: rest ->
                          let* policy =
                            decode_browser_origin_policy_config policy
                          in
                          (* BTreeMap: every sighting decodes,
                             the last wins (round 84: both
                             sightings were kept) *)
                          go
                            ((origin, policy)
                            :: List.filter (fun (k, _) -> k <> origin) acc)
                            rest
                    in
                    go [] entries
                | v -> bc_invalid v "a map")
              v
          in
          Ok { acc with origins = decoded } );
    ]
    default_browser_use_config value

let decode_computer_use_windows_exe_config value =
  let* publisher_name, product_name, binary_name, exe_access =
    bc_struct "ComputerUseWindowsExeConfigToml"
      [
        ( "publisher_name",
          fun (_p, q, b, a) v ->
            let* decoded = bc_opt bc_string v in
            Ok (decoded, q, b, a) );
        ( "product_name",
          fun (p, _q, b, a) v ->
            let* decoded = bc_opt bc_string v in
            Ok (p, decoded, b, a) );
        ( "binary_name",
          fun (p, q, _b, a) v ->
            let* decoded = bc_opt bc_string v in
            Ok (p, q, decoded, a) );
        ( "access",
          fun (p, q, b, _a) v ->
            let* decoded = bc_opt bc_allow_deny v in
            Ok (p, q, b, decoded) );
      ]
      (None, None, None, None) value
  in
  match (publisher_name, product_name, exe_access) with
  | None, _, _ -> Error "missing field `publisher_name`"
  | _, None, _ -> Error "missing field `product_name`"
  | _, _, None -> Error "missing field `access`"
  | Some publisher_name, Some product_name, Some exe_access ->
      Ok { publisher_name; product_name; binary_name; exe_access }

let decode_computer_use_config value =
  bc_struct "ComputerUseConfigToml"
    [
      ( "default_app_access",
        fun acc v ->
          let* decoded = bc_opt bc_allow_deny v in
          Ok { acc with default_app_access = decoded } );
      ( "macos",
        fun acc v ->
          let* decoded =
            bc_opt
              (bc_struct "ComputerUseMacosConfigToml"
                 [
                   ( "bundle_ids",
                     fun _acc v ->
                       let* decoded = bc_opt bc_allow_deny_map v in
                       Ok { bundle_ids = decoded } );
                 ]
                 { bundle_ids = None })
              v
          in
          Ok { acc with macos = decoded } );
      ( "windows",
        fun acc v ->
          let* decoded =
            bc_opt
              (bc_struct "ComputerUseWindowsConfigToml"
                 [
                   ( "aumids",
                     fun acc v ->
                       let* decoded = bc_opt bc_allow_deny_map v in
                       Ok { acc with aumids = decoded } );
                   ( "exes",
                     fun acc v ->
                       let* decoded =
                         bc_opt
                           (function
                             | T.Array items ->
                                 let rec go acc = function
                                   | [] -> Ok (List.rev acc)
                                   | item :: rest ->
                                       let* exe =
                                         decode_computer_use_windows_exe_config
                                           item
                                       in
                                       go (exe :: acc) rest
                                 in
                                 go [] items
                             | v -> bc_invalid v "a sequence")
                           v
                       in
                       Ok { acc with exes = decoded } );
                 ]
                 { aumids = None; exes = None })
              v
          in
          Ok { acc with windows = decoded } );
    ]
    default_computer_use_config value

let bc_encode_opt key encode = function
  | None -> []
  | Some v -> [ (key, encode v) ]

let browser_origin_policy_config_to_value (p : browser_origin_policy_config) =
  T.Table
    (bc_encode_opt "access"
       (fun v -> T.String (allow_deny_to_string v))
       p.access
    @ bc_encode_opt "downloads"
        (fun v -> T.String (allow_deny_to_string v))
        p.downloads
    @ bc_encode_opt "uploads"
        (fun v -> T.String (allow_deny_to_string v))
        p.uploads
    @ bc_encode_opt "full_cdp_access"
        (fun v -> T.String (allow_deny_to_string v))
        p.full_cdp_access)

let browser_use_config_to_value (c : browser_use_config) =
  T.Table
    (bc_encode_opt "allow_history_access"
       (fun v -> T.Boolean v)
       c.allow_history_access
    @ bc_encode_opt "default_origin_policy"
        browser_origin_policy_config_to_value c.default_origin_policy
    @ bc_encode_opt "origins"
        (fun origins ->
          T.Table
            (List.map
               (fun (origin, policy) ->
                 (origin, browser_origin_policy_config_to_value policy))
               (bc_sorted origins)))
        c.origins)

let computer_use_config_to_value (c : computer_use_config) =
  let allow_deny_map entries =
    T.Table
      (List.map
         (fun (k, v) -> (k, T.String (allow_deny_to_string v)))
         (bc_sorted entries))
  in
  T.Table
    (bc_encode_opt "default_app_access"
       (fun v -> T.String (allow_deny_to_string v))
       c.default_app_access
    @ bc_encode_opt "macos"
        (fun (m : computer_use_macos_config) ->
          T.Table (bc_encode_opt "bundle_ids" allow_deny_map m.bundle_ids))
        c.macos
    @ bc_encode_opt "windows"
        (fun (w : computer_use_windows_config) ->
          T.Table
            (bc_encode_opt "aumids" allow_deny_map w.aumids
            @ bc_encode_opt "exes"
                (fun exes ->
                  T.Array
                    (List.map
                       (fun (e : computer_use_windows_exe_config) ->
                         T.Table
                           ([
                              ("publisher_name", T.String e.publisher_name);
                              ("product_name", T.String e.product_name);
                            ]
                           @ bc_encode_opt "binary_name"
                               (fun v -> T.String v)
                               e.binary_name
                           @ [
                               ( "access",
                                 T.String (allow_deny_to_string e.exe_access)
                               );
                             ]))
                       exes))
                w.exes))
        c.windows)

let bc_debug_opt debug = function
  | None -> "None"
  | Some v -> "Some(" ^ debug v ^ ")"

let browser_origin_policy_config_debug (p : browser_origin_policy_config) =
  Printf.sprintf
    "BrowserUseOriginPolicyConfigToml { access: %s, downloads: %s, \
     uploads: %s, full_cdp_access: %s }"
    (bc_debug_opt allow_deny_debug p.access)
    (bc_debug_opt allow_deny_debug p.downloads)
    (bc_debug_opt allow_deny_debug p.uploads)
    (bc_debug_opt allow_deny_debug p.full_cdp_access)

let browser_use_config_debug (c : browser_use_config) =
  Printf.sprintf
    "BrowserUseConfigToml { allow_history_access: %s, \
     default_origin_policy: %s, origins: %s }"
    (bc_debug_opt string_of_bool c.allow_history_access)
    (bc_debug_opt browser_origin_policy_config_debug c.default_origin_policy)
    (bc_debug_opt
       (fun origins ->
         "{"
         ^ String.concat ", "
             (List.map
                (fun (origin, policy) ->
                  T.rust_debug_string origin ^ ": "
                  ^ browser_origin_policy_config_debug policy)
                (bc_sorted origins))
         ^ "}")
       c.origins)

let computer_use_windows_exe_config_debug
    (e : computer_use_windows_exe_config) =
  Printf.sprintf
    "ComputerUseWindowsExeConfigToml { publisher_name: %s, product_name: \
     %s, binary_name: %s, access: %s }"
    (T.rust_debug_string e.publisher_name)
    (T.rust_debug_string e.product_name)
    (bc_debug_opt T.rust_debug_string e.binary_name)
    (allow_deny_debug e.exe_access)

let computer_use_config_debug (c : computer_use_config) =
  let map_debug entries =
    "{"
    ^ String.concat ", "
        (List.map
           (fun (k, v) ->
             T.rust_debug_string k ^ ": " ^ allow_deny_debug v)
           (bc_sorted entries))
    ^ "}"
  in
  Printf.sprintf
    "ComputerUseConfigToml { default_app_access: %s, macos: %s, windows: \
     %s }"
    (bc_debug_opt allow_deny_debug c.default_app_access)
    (bc_debug_opt
       (fun (m : computer_use_macos_config) ->
         Printf.sprintf "ComputerUseMacosConfigToml { bundle_ids: %s }"
           (bc_debug_opt map_debug m.bundle_ids))
       c.macos)
    (bc_debug_opt
       (fun (w : computer_use_windows_config) ->
         Printf.sprintf
           "ComputerUseWindowsConfigToml { aumids: %s, exes: %s }"
           (bc_debug_opt map_debug w.aumids)
           (bc_debug_opt
              (fun exes ->
                "["
                ^ String.concat ", "
                    (List.map computer_use_windows_exe_config_debug exes)
                ^ "]")
              w.exes))
       c.windows)

(* InAppBrowserRequirementsToml: only Some(false) denies import *)
let external_browser_settings_import_allowed = function
  | Some false -> false
  | _ -> true

(* ---------- application requirements ---------- *)

type application_network_requirements = {
  enabled : bool;
  domains : (string * string) list; (* normalized domain -> allow/deny *)
}

(* Strict typed serde surface (round 60): the three
   application/in-app-browser requirement tables previously had
   only the lenient extractors below/above (ill-typed [enabled]
   silently defaulted, unknown keys ignored, any permission
   string accepted, domains left in document order).  The
   bodies here transcribe application_requirements.rs,
   application_storage_requirements.rs and
   in_app_browser_requirements.rs: the application and storage
   tables and the inner network [Network] struct all carry
   deny_unknown_fields, while InAppBrowserRequirementsToml
   does not.  None of the three derives Serialize upstream, so
   there is no encode arm. *)

let app_unknown_field key fields =
  Error
    (Printf.sprintf "unknown field `%s`, expected %s" key
       (match fields with
        | [ a ] -> Printf.sprintf "`%s`" a
        | [ a; b ] -> Printf.sprintf "`%s` or `%s`" a b
        | _ ->
            "one of "
            ^ String.concat ", "
                (List.map (Printf.sprintf "`%s`") fields)))

(* Document-order struct decode with deny_unknown_fields: an
   unknown key errors at its sighting, a repeated known key is
   the duplicate-field error before its value is decoded, and
   a known field's value error beats every later entry. *)
let app_struct name fields init = function
  | T.Table entries ->
      let rec go seen acc = function
        | [] -> Ok acc
        | (key, value) :: rest -> (
            match List.assoc_opt key fields with
            | None ->
                app_unknown_field key (List.map fst fields)
            | Some decode ->
                if List.mem key seen then
                  Error (Printf.sprintf "duplicate field `%s`" key)
                else
                  let* acc = decode acc value in
                  go (key :: seen) acc rest)
      in
      go [] init entries
  | v -> bc_invalid v ("struct " ^ name)

let decode_network_domain_permission = function
  | T.String ("allow" as permission)
  | T.String ("deny" as permission) ->
      Ok permission
  (* round 77: a datetime deserializes as its string spelling *)
  | T.String variant | T.Datetime (variant, _) ->
      Error
        (Printf.sprintf
           "unknown variant `%s`, expected `allow` or `deny`" variant)
  | v -> bc_invalid v "enum NetworkDomainPermissionToml"

(* The raw [domains] BTreeMap: permission values decode in
   document order (an ill-typed first sighting errors even
   when a later exact duplicate would win), exact duplicate
   keys keep the last value, and the map then iterates in
   sorted original-key order for the normalization pass. *)
let decode_application_domains_raw = function
  | T.Table entries ->
      let rec go acc = function
        | [] ->
            Ok
              (List.sort
                 (fun (a, _) (b, _) -> String.compare a b)
                 acc)
        | (domain, value) :: rest ->
            let* permission = decode_network_domain_permission value in
            go ((domain, permission) :: List.remove_assoc domain acc) rest
      in
      go [] entries
  | v -> bc_invalid v "a map"

(* Normalization/validation runs only after the whole inner
   [Network] struct has decoded, in sorted original-key order:
   strip one trailing dot, ASCII-lowercase, then the exact
   domain rules; a normalized duplicate names the original
   spelling that collided.  The result is the BTreeMap order
   of the normalized domains. *)
let normalize_application_domains raw_domains =
  let label_ok label =
    label <> ""
    && String.length label <= 63
    && (let c = label.[0] in
        (c >= 'a' && c <= 'z') || (c >= '0' && c <= '9'))
    && (let c = label.[String.length label - 1] in
        (c >= 'a' && c <= 'z') || (c >= '0' && c <= '9'))
    && String.for_all
         (fun c ->
           (c >= 'a' && c <= 'z') || (c >= '0' && c <= '9') || c = '-')
         label
  in
  let rec go acc = function
    | [] ->
        Ok
          (List.sort (fun (a, _) (b, _) -> String.compare a b) acc)
    | (domain, permission) :: rest ->
        let normalized =
          let stripped =
            if
              String.length domain > 0
              && domain.[String.length domain - 1] = '.'
            then String.sub domain 0 (String.length domain - 1)
            else domain
          in
          String.lowercase_ascii stripped
        in
        if
          String.length normalized > 253
          || not
               (List.for_all label_ok
                  (String.split_on_char '.' normalized))
        then
          Error
            "application.network.domains requires exact ASCII domain \
             names without URLs, ports, or wildcards"
        else if List.mem_assoc normalized acc then
          Error
            (Printf.sprintf
               "duplicate application.network domain after \
                normalization: %s"
               (T.rust_debug_string domain))
        else go ((normalized, permission) :: acc) rest
  in
  go [] raw_domains

let decode_application_network raw =
  let* enabled, raw_domains =
    app_struct "Network"
      [
        ( "enabled",
          fun (_, domains) value ->
            let* enabled = bc_opt bc_bool value in
            Ok (enabled, domains) );
        ( "domains",
          fun (enabled, _) value ->
            let* domains = decode_application_domains_raw value in
            Ok (enabled, domains) );
      ]
      (None, []) raw
  in
  let* domains = normalize_application_domains raw_domains in
  Ok { enabled = Option.value enabled ~default:true; domains }

type application_storage_requirements = {
  default_project_parent : string option;
  projectless_workspace_root : string option;
}

let application_storage_is_empty s =
  s.default_project_parent = None && s.projectless_workspace_root = None

(* desktop keys written by apply_to_config *)
let application_storage_desktop_entries s =
  (match s.default_project_parent with
  | Some path -> [ ("defaultProjectParent", path) ]
  | None -> [])
  @
  match s.projectless_workspace_root with
  | Some path -> [ ("projectlessWorkspaceRoot", path) ]
  | None -> []

(* deserialize_absolute_path: PathBuf decode, then
   AbsolutePathBuf::from_absolute_path_checked -- [~] / [~/]
   expand against the effective home when one is supplied
   (the guard's home upstream), a still-relative path errors
   with the original spelling, and an absolute path is
   absolutize-normalized (dot segments resolved, duplicate
   separators collapsed, [..] at the root dropped). *)
let normalize_absolute_path path =
  let components =
    List.fold_left
      (fun acc component ->
        match component with
        | "" | "." -> acc
        | ".." -> ( match acc with [] -> [] | _ :: rest -> rest)
        | _ -> component :: acc)
      [] (String.split_on_char '/' path)
  in
  "/" ^ String.concat "/" (List.rev components)

let decode_absolute_path ?home value =
  match value with
  | T.String path | T.Datetime (path, _) ->
      let expanded =
        match home with
        | Some home
          when String.length path > 0 && path.[0] = '~' ->
            let rest = String.sub path 1 (String.length path - 1) in
            if rest = "" then home
            else if rest.[0] = '/' then
              let trimmed =
                let rec strip i =
                  if i < String.length rest && rest.[i] = '/' then
                    strip (i + 1)
                  else String.sub rest i (String.length rest - i)
                in
                strip 0
              in
              if trimmed = "" then home else home ^ "/" ^ trimmed
            else path
        | _ -> path
      in
      if String.length expanded > 0 && expanded.[0] = '/' then
        Ok (normalize_absolute_path expanded)
      else Error ("path is not absolute: " ^ path)
  | v -> bc_invalid v "path string"

let default_application_storage_requirements =
  { default_project_parent = None; projectless_workspace_root = None }

let decode_application_storage_toml ?home raw =
  app_struct "ApplicationStorageRequirementsToml"
    [
      ( "default_project_parent",
        fun acc value ->
          let* path = bc_opt (decode_absolute_path ?home) value in
          Ok { acc with default_project_parent = path } );
      ( "projectless_workspace_root",
        fun acc value ->
          let* path = bc_opt (decode_absolute_path ?home) value in
          Ok { acc with projectless_workspace_root = path } );
    ]
    default_application_storage_requirements raw

(* apply_to_config over the opaque desktop map: only managed
   settings are inserted (creating the map on first insert),
   unrelated entries survive, a managed key replaces in
   place.  Upstream the map is a HashMap, so entry order
   beyond replacement is not observable there. *)
let application_storage_apply_to_desktop storage desktop =
  List.fold_left
    (fun desktop (key, path) ->
      let entries = Option.value desktop ~default:[] in
      let entries =
        if List.mem_assoc key entries then
          List.map
            (fun (k, v) -> if k = key then (k, T.String path) else (k, v))
            entries
        else entries @ [ (key, T.String path) ]
      in
      Some entries)
    desktop
    (application_storage_desktop_entries storage)

(* exact_requirement_for_config_path on the storage table:
   the zip comparison means any prefix of [desktop.<key>] --
   and any extension of it -- overlaps, default-project
   first; an unmanaged setting never matches. *)
let application_storage_exact_requirement storage segments =
  let candidates =
    [
      ( storage.default_project_parent,
        "defaultProjectParent",
        "desktop.defaultProjectParent" );
      ( storage.projectless_workspace_root,
        "projectlessWorkspaceRoot",
        "desktop.projectlessWorkspaceRoot" );
    ]
  in
  List.find_map
    (fun (managed, key, name) ->
      let path = [ "desktop"; key ] in
      let rec zip_all segments path =
        match (segments, path) with
        | [], _ | _, [] -> true
        | s :: segments, p :: path -> s = p && zip_all segments path
      in
      if managed <> None && zip_all segments path then Some name
      else None)
    candidates

type application_requirements = {
  network : application_network_requirements option;
  storage : application_storage_requirements option;
}

let default_application_requirements = { network = None; storage = None }

let decode_application_requirements_toml ?home raw =
  app_struct "ApplicationRequirementsToml"
    [
      ( "network",
        fun acc value ->
          let* network = bc_opt decode_application_network value in
          Ok { acc with network } );
      ( "storage",
        fun acc value ->
          let* storage =
            bc_opt (decode_application_storage_toml ?home) value
          in
          Ok { acc with storage } );
    ]
    default_application_requirements raw

(* The application arm of ConfigRequirementsToml::is_empty:
   a present network table counts even when empty, a present
   but empty storage table does not. *)
let application_requirements_is_empty requirements =
  requirements.network = None
  &&
  match requirements.storage with
  | None -> true
  | Some storage -> application_storage_is_empty storage

type in_app_browser_requirements = {
  allow_external_browser_settings_import : bool option;
}

let default_in_app_browser_requirements =
  { allow_external_browser_settings_import = None }

(* No deny_unknown_fields here: unknown keys, even repeated
   or ill-typed, are ignored; only Some(false) denies. *)
let decode_in_app_browser_requirements_toml raw =
  bc_struct "InAppBrowserRequirementsToml"
    [
      ( "allow_external_browser_settings_import",
        fun _acc value ->
          let* allowed = bc_opt bc_bool value in
          Ok { allow_external_browser_settings_import = allowed } );
    ]
    default_in_app_browser_requirements raw

let in_app_browser_import_allowed requirements =
  external_browser_settings_import_allowed
    requirements.allow_external_browser_settings_import

let debug_application_network (network : application_network_requirements) =
  Printf.sprintf
    "ApplicationNetworkRequirementsToml { enabled: %b, domains: {%s} }"
    network.enabled
    (String.concat ", "
       (List.map
          (fun (domain, permission) ->
            Printf.sprintf "%s: %s" (T.rust_debug_string domain)
              (if permission = "allow" then "Allow" else "Deny"))
          network.domains))

let debug_application_storage (storage : application_storage_requirements) =
  Printf.sprintf
    "ApplicationStorageRequirementsToml { default_project_parent: %s, \
     projectless_workspace_root: %s }"
    (bc_debug_opt T.rust_debug_path storage.default_project_parent)
    (bc_debug_opt T.rust_debug_path storage.projectless_workspace_root)

let debug_application_requirements requirements =
  Printf.sprintf
    "ApplicationRequirementsToml { network: %s, storage: %s }"
    (bc_debug_opt debug_application_network requirements.network)
    (bc_debug_opt debug_application_storage requirements.storage)

let debug_in_app_browser_requirements requirements =
  Printf.sprintf
    "InAppBrowserRequirementsToml { \
     allow_external_browser_settings_import: %s }"
    (bc_debug_opt (Printf.sprintf "%b")
       requirements.allow_external_browser_settings_import)

(* ---------- login status / logout rendering (cli/src/login.rs) ----------
   run_login_status and run_logout print to stderr and exit
   with the codes below; load_config_or_exit wraps config
   failures (including CODEX_HOME resolution) in the
   "Error loading configuration:" prefix, unlike the anyhow
   chain other commands print.  Stored-auth visibility under
   forced_login_method / forced workspaces is
   stored_auth_visible above: invisible reads as Ok(None),
   i.e. "Not logged in" rc1 (cfg-26). *)

let api_key_authentication_notice =
  "Authentication is checked when you send a request."

(* safe_format_key: short or non-ASCII keys mask fully. *)
let safe_format_key key =
  let ascii =
    String.for_all (fun c -> Char.code c < 0x80) key
  in
  if String.length key <= 13 || not ascii then "***"
  else
    String.sub key 0 8
    ^ "***"
    ^ String.sub key (String.length key - 5) 5

type login_status_outcome = { status_lines : string list; status_exit : int }

(* auth_mode is the auth.json serde spelling; api_key is the
   retrieved key for the apikey arm (None = retrieval error
   arm, whose message the caller supplies). *)
let login_status_outcome ~mode ~api_key =
  match mode with
  | None -> { status_lines = [ "Not logged in" ]; status_exit = 1 }
  | Some "apikey" -> (
      match api_key with
      | Some key ->
          {
            status_lines =
              [
                "API key configured - " ^ safe_format_key key;
                api_key_authentication_notice;
              ];
            status_exit = 0;
          }
      | None -> { status_lines = []; status_exit = 1 })
  | Some ("chatgpt" | "chatgptAuthTokens") ->
      { status_lines = [ "Logged in using ChatGPT" ]; status_exit = 0 }
  | Some "agentIdentity" ->
      {
        status_lines = [ "Logged in using access token" ];
        status_exit = 0;
      }
  | Some "personalAccessToken" ->
      {
        status_lines = [ "Logged in using personal access token" ];
        status_exit = 0;
      }
  | Some "bedrockApiKey" ->
      {
        status_lines = [ "Logged in using Amazon Bedrock API key" ];
        status_exit = 0;
      }
  | Some "bedrockAccessKeys" ->
      {
        status_lines =
          [ "Logged in using Amazon Bedrock AWS access keys" ];
        status_exit = 0;
      }
  | Some _ -> { status_lines = [ "Not logged in" ]; status_exit = 1 }

let render_login_status_error message =
  "Error checking login status: " ^ message

let render_login_config_error message =
  "Error loading configuration: " ^ message

let render_login_override_error message =
  "Error parsing -c overrides: " ^ message

let render_logout_error message = "Error logging out: " ^ message

(* run_logout final line: any of account logout, config-server
   logout, or Bedrock config clearing counts; exit is always
   0 on this arm. *)
let logout_outcome_line ~logged_out ~config_server_logged_out
    ~cleared_bedrock_config =
  if logged_out || config_server_logged_out || cleared_bedrock_config
  then "Successfully logged out"
  else "Not logged in"

(* Workspace gate for stored ChatGPT auth
   (ensure_auth_workspace_allowed): with a forced workspace
   list, a stored account outside it is not visible; no
   account id also fails a non-empty forced list. *)
let stored_workspace_allowed ~forced_workspaces ~account_id =
  match forced_workspaces with
  | None -> true
  | Some [] -> true
  | Some workspaces -> (
      match account_id with
      | Some account -> List.mem account workspaces
      | None -> false)

(* ---------- login status decision over decoded config ----------
   One-call supply for cfg-26: root currently renders the stored
   mode without applying forced_login_method /
   forced_chatgpt_workspace_id, so a stored API key shows rc0
   under forced_login_method="chatgpt" where the oracle prints
   "Not logged in" rc1.  [mode] is the stored auth.json serde
   spelling (apikey/chatgpt/...), [api_key] the retrieved key
   for the apikey arm, [account_id] the stored ChatGPT account
   for the workspace gate. *)
module Cfg_types = Codex_config_toml_types

let forced_workspaces_of_config (config : Cfg_types.config_toml) =
  match Codex_toml.get "forced_chatgpt_workspace_id" config.raw with
  | Some (Codex_toml.String workspace) -> Some [ workspace ]
  | Some (Codex_toml.Array items) ->
      Some
        (List.filter_map
           (function Codex_toml.String w -> Some w | _ -> None)
           items)
  | _ -> None

let forced_login_method_string (config : Cfg_types.config_toml) =
  match config.forced_login_method with
  | Some Cfg_types.Chatgpt -> Some "chatgpt"
  | Some Cfg_types.Api -> Some "api"
  | None -> None

let login_status_decision_of_config (config : Cfg_types.config_toml)
    ~mode ~api_key ~account_id =
  let forced_login_method = forced_login_method_string config in
  let forced_workspaces = forced_workspaces_of_config config in
  let visible =
    match mode with
    | None -> false
    | Some mode ->
        stored_auth_visible
          { allowed_login_methods = None;
            allowed_chatgpt_workspaces = None }
          ~forced_login_method ~forced_workspaces ~mode
        && stored_workspace_allowed ~forced_workspaces ~account_id
  in
  if visible then login_status_outcome ~mode ~api_key
  else login_status_outcome ~mode:None ~api_key:None
