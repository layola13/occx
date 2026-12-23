(* Managed requirements / constraint layer (OCCX-023).

   Upstream correspondence (baseline 52baeae):
   - ConstraintError / Constrained (validator + normalizer composition):
     config/src/constraint.rs (Display wording verbatim)
   - RequirementSource (+ composite flattening, Display),
     Sourced, ConstrainedWithSource, ConfigRequirementsToml field set,
     ConfigRequirements normalized shape + defaults, SandboxModeRequirement
     (incl. external-sandbox), WebSearchModeRequirement,
     WindowsRequirementsToml, FeatureRequirementsToml,
     Marketplace/Network/Filesystem/Permissions/Otel/Apps/AutoReview/
     Models requirement tables, local_allowed,
     auto_review_required_for_model, managed_auth_policy,
     apply_remote_sandbox_config (hostname glob matching), is_empty,
     apply_exact_to_config: config/src/config_requirements.rs
   - compose_requirements layer order + domain merge rules:
     config/src/requirements_layers/{mod,stack,layer,gateway,hooks,
     models,network,permissions,rules}.rs
   - RequirementsExecPolicyToml shape: config/src/requirements_exec_policy.rs
   - filesystem deny-read patterns: config_requirements.rs
     FilesystemDenyReadPattern + filesystem_constraints.rs
   - ManagedAuthPolicy: config/src/auth_policy.rs

   Reuse note: ococ lib/permission.ml is an opencode Allow/Deny/Ask
   ruleset with different semantics (lion criterion: not carried);
   Constrained here is a direct transcription of constraint.rs.
   Exec-policy rule evaluation itself belongs to the sandbox track;
   only the requirements TOML shape + composition order live here.

   Depth pass (vertical): try_into constrained construction
   (approval/reviewer/sandbox/web-search/windows/enforce-residency),
   apply_requirement_constrained_value fallback + startup warning,
   feature pins, otel exact merge, exact_requirement_for_config_path,
   into_toml normalization and legacy managed-config conversion are
   transcribed below and wired into Codex_config_loader.load.
   Remaining: network header injections / credential file rules inside
   [network] requirements stay as the raw table (network track). *)

module T = Codex_toml
module Ty = Codex_config_types

(* ---------- RequirementSource ---------- *)

type requirement_source =
  | Unknown
  | Mdm_managed_preferences of { domain : string; key : string }
  | Composite of requirement_source list
  | Enterprise_managed of { id : string; name : string }
  | System_requirements_toml of { file : string }
  | Legacy_managed_config_toml_from_file of { file : string }
  | Legacy_managed_config_toml_from_mdm

let rec requirement_source_to_string = function
  | Unknown -> "<unspecified>"
  | Mdm_managed_preferences { domain; key } ->
      Printf.sprintf "MDM %s:%s" domain key
  | Composite sources ->
      "requirements layers: "
      ^ String.concat ", " (List.map requirement_source_to_string sources)
  | Enterprise_managed { id; name } ->
      Printf.sprintf "enterprise-managed requirements %s (%s)" name id
  | System_requirements_toml { file } -> file
  | Legacy_managed_config_toml_from_file { file } -> file
  | Legacy_managed_config_toml_from_mdm -> "MDM managed_config.toml (legacy)"

let composite_source sources =
  let rec append acc = function
    | Composite inner -> List.fold_left append acc inner
    | source -> if List.mem source acc then acc else acc @ [ source ]
  in
  match List.fold_left append [] sources with
  | [] -> Unknown
  | [ single ] -> single
  | flattened -> Composite flattened

type 'a sourced = { value : 'a; source : requirement_source }

let sourced value source = { value; source }

(* ---------- ConstraintError / Constrained ---------- *)

type constraint_error =
  | Invalid_value of {
      field_name : string;
      candidate : string;
      allowed : string;
      requirement_source : requirement_source;
    }
  | Feature_not_allowed of { key : string }
  | Auto_review_required of { model : string }
  | Empty_field of { field_name : string }
  | Exec_policy_parse of {
      requirement_source : requirement_source;
      reason : string;
    }
  | Mcp_server_requirement_parse of {
      server_name : string;
      requirement_source : requirement_source;
      reason : string;
    }

let constraint_error_to_string = function
  | Invalid_value { field_name; candidate; allowed; requirement_source } ->
      Printf.sprintf
        "invalid value for `%s`: `%s` is not in the allowed set %s (set by \
         %s)"
        field_name candidate allowed
        (requirement_source_to_string requirement_source)
  | Feature_not_allowed { key } ->
      Printf.sprintf "feature `features.%s` is not allowed by the host" key
  | Auto_review_required { model } ->
      Printf.sprintf "To use model `%s`, you need to use auto review." model
  | Empty_field { field_name } ->
      Printf.sprintf "field `%s` cannot be empty" field_name
  | Exec_policy_parse { requirement_source; reason } ->
      Printf.sprintf "invalid rules in requirements (set by %s): %s"
        (requirement_source_to_string requirement_source)
        reason
  | Mcp_server_requirement_parse { server_name; requirement_source; reason }
    ->
      Printf.sprintf
        "invalid requirement for MCP server `%s` (set by %s): %s" server_name
        (requirement_source_to_string requirement_source)
        reason

type 'a constrained = {
  mutable current : 'a;
  mutable validator : 'a -> (unit, constraint_error) result;
  normalizer : ('a -> 'a) option;
}

let constrained_new initial validator =
  match validator initial with
  | Ok () -> Ok { current = initial; validator; normalizer = None }
  | Error e -> Error e

let constrained_normalized initial normalizer =
  let normalized = normalizer initial in
  Ok
    {
      current = normalized;
      validator = (fun _ -> Ok ());
      normalizer = Some normalizer;
    }

let constrained_allow_any initial =
  { current = initial; validator = (fun _ -> Ok ()); normalizer = None }

let constrained_allow_only ~show only_value =
  {
    current = only_value;
    validator =
      (fun candidate ->
        if candidate = only_value then Ok ()
        else
          Error
            (Invalid_value
               {
                 field_name = "<unknown>";
                 candidate = show candidate;
                 allowed = "[" ^ show only_value ^ "]";
                 requirement_source = Unknown;
               }));
    normalizer = None;
  }

let constrained_get c = c.current
let constrained_can_set c candidate = c.validator candidate

let constrained_add_validator c validator =
  let existing = c.validator in
  let combined candidate =
    match existing candidate with
    | Ok () -> validator candidate
    | Error e -> Error e
  in
  match combined c.current with
  | Ok () ->
      c.validator <- combined;
      Ok ()
  | Error e -> Error e

let constrained_set c value =
  let value =
    match c.normalizer with Some n -> n value | None -> value
  in
  match c.validator value with
  | Ok () ->
      c.current <- value;
      Ok ()
  | Error e -> Error e

type 'a constrained_with_source = {
  constrained : 'a constrained;
  source : requirement_source option;
}

(* ---------- requirement enums ---------- *)

type sandbox_mode_requirement =
  | Req_read_only
  | Req_workspace_write
  | Req_danger_full_access
  | Req_external_sandbox

let sandbox_mode_requirement_to_string = function
  | Req_read_only -> "read-only"
  | Req_workspace_write -> "workspace-write"
  | Req_danger_full_access -> "danger-full-access"
  | Req_external_sandbox -> "external-sandbox"

let sandbox_mode_requirement_of_string = function
  | "read-only" -> Some Req_read_only
  | "workspace-write" -> Some Req_workspace_write
  | "danger-full-access" -> Some Req_danger_full_access
  | "external-sandbox" -> Some Req_external_sandbox
  | _ -> None

let sandbox_mode_requirement_of_mode = function
  | Ty.Read_only -> Req_read_only
  | Ty.Workspace_write -> Req_workspace_write
  | Ty.Danger_full_access -> Req_danger_full_access

type web_search_mode_requirement = Ty.web_search_mode

let windows_sandbox_implementations = [ "elevated"; "unelevated" ]
(* WindowsSandboxImplementationToml, kebab-case *)

(* ---------- ConfigRequirementsToml field set ---------- *)

(* Declaration order from config_requirements.rs; deny_unknown_fields. *)
let config_requirements_toml_fields =
  [
    "gateway";
    "config_server";
    "allowed_login_methods";
    "allowed_chatgpt_workspaces";
    "cli_auth_credentials_store";
    "chatgpt_base_url";
    "sqlite_home";
    "unsafe_enforce_sqlite_journal_mode";
    "log_dir";
    "model_catalog_json";
    "model_provider";
    "allowed_model_providers";
    "model_providers";
    "check_for_update_on_startup";
    "allow_login_shell";
    "feedback";
    "allowed_approval_policies";
    "allowed_approvals_reviewers";
    "allowed_sandbox_modes";
    "allowed_permission_profiles";
    "default_permissions";
    "remote_sandbox_config";
    "allowed_web_search_modes";
    "allow_managed_hooks_only";
    "allow_browser_and_computer_use";
    "allow_appshots";
    "allow_local";
    "allow_remote_control";
    "computer_use";
    "browser_use";
    "in_app_browser";
    "windows";
    "feature_requirements";
    "hooks";
    "mcp_servers";
    "plugins";
    "workspace_announcements";
    "marketplaces";
    "otel";
    "apps";
    "rules";
    "enforce_residency";
    "network";
    "application";
    "workload_grants";
    "permissions";
    "auto_review";
    "models";
    "additional_developer_instructions";
    "guardian_policy_config";
    "guardian_extra_policy";
  ]

type requirements_toml = {
  raw : T.value; (* full table, lossless *)
  allowed_approval_policies : string list option;
  allowed_approvals_reviewers : string list option;
  allowed_sandbox_modes : sandbox_mode_requirement list option;
  allowed_web_search_modes : string list option;
  allowed_permission_profiles : (string * bool) list option;
  default_permissions : string option;
  feature_requirements : (string * bool) list;
  allow_local : bool option;
  allow_managed_hooks_only : bool option;
  enforce_residency : string option;
  auto_review_required_models : string list;
  source : requirement_source;
}

let empty_requirements ~source =
  {
    raw = T.Table [];
    allowed_approval_policies = None;
    allowed_approvals_reviewers = None;
    allowed_sandbox_modes = None;
    allowed_web_search_modes = None;
    allowed_permission_profiles = None;
    default_permissions = None;
    feature_requirements = [];
    allow_local = None;
    allow_managed_hooks_only = None;
    enforce_residency = None;
    auto_review_required_models = [];
    source;
  }

let string_list_of = function
  | Some (T.Array xs) ->
      Some
        (List.filter_map (function T.String s -> Some s | _ -> None) xs)
  | _ -> None

let decode_requirements ~source raw =
  match raw with
  | T.Table entries ->
      let unknown =
        List.find_opt
          (fun (k, _) -> not (List.mem k config_requirements_toml_fields))
          entries
      in
      (match unknown with
      | Some (k, _) ->
          Error
            (Printf.sprintf "unknown field `%s` in requirements.toml" k)
      | None ->
          let get k = T.get k raw in
          let bool_opt k =
            match get k with Some (T.Boolean b) -> Some b | _ -> None
          in
          let string_opt k =
            match get k with Some (T.String s) -> Some s | _ -> None
          in
          let feature_requirements =
            match get "feature_requirements" with
            | Some (T.Table fields) ->
                List.filter_map
                  (fun (k, v) ->
                    match v with
                    | T.Boolean b -> Some (k, b)
                    | T.Table _ ->
                        (* structured feature: enabled subfield *)
                        (match T.get "enabled" v with
                        | Some (T.Boolean b) -> Some (k, b)
                        | _ -> None)
                    | _ -> None)
                  fields
            | _ -> []
          in
          let auto_review_required_models =
            match get "auto_review" with
            | Some (T.Table _ as t) ->
                Option.value
                  (string_list_of (T.get "required_on_models" t))
                  ~default:[]
            | _ -> []
          in
          Ok
            {
              raw;
              allowed_approval_policies =
                string_list_of (get "allowed_approval_policies");
              allowed_approvals_reviewers =
                string_list_of (get "allowed_approvals_reviewers");
              allowed_sandbox_modes =
                Option.map
                  (List.filter_map sandbox_mode_requirement_of_string)
                  (string_list_of (get "allowed_sandbox_modes"));
              allowed_web_search_modes =
                string_list_of (get "allowed_web_search_modes");
              allowed_permission_profiles =
                (match get "allowed_permission_profiles" with
                | Some (T.Table fields) ->
                    Some
                      (List.filter_map
                         (fun (k, v) ->
                           match v with
                           | T.Boolean b -> Some (k, b)
                           | _ -> None)
                         fields)
                | _ -> None);
              default_permissions = string_opt "default_permissions";
              feature_requirements;
              allow_local = bool_opt "allow_local";
              allow_managed_hooks_only = bool_opt "allow_managed_hooks_only";
              enforce_residency = string_opt "enforce_residency";
              auto_review_required_models;
              source;
            })
  | v ->
      Error
        (Printf.sprintf "invalid type: %s, expected struct \
                         ConfigRequirementsToml" (T.type_name v))

let requirements_is_empty req =
  match req.raw with T.Table [] -> true | _ -> false

let local_allowed req = Option.value req.allow_local ~default:true

let requires_remote_config req =
  T.get "config_server" req.raw <> None || T.get "gateway" req.raw <> None

(* ---------- allowed-set checks ---------- *)

let check_allowed ~field_name ~source allowed candidate =
  match allowed with
  | None -> Ok ()
  | Some allowed ->
      if List.mem candidate allowed then Ok ()
      else
        Error
          (Invalid_value
             {
               field_name;
               candidate;
               allowed =
                 "[" ^ String.concat ", " allowed ^ "]";
               requirement_source = source;
             })

let check_approval_policy req policy =
  check_allowed ~field_name:"approval_policy" ~source:req.source
    req.allowed_approval_policies
    (Ty.ask_for_approval_to_string policy)

let check_sandbox_mode req mode =
  check_allowed ~field_name:"sandbox_mode" ~source:req.source
    (Option.map
       (List.map sandbox_mode_requirement_to_string)
       req.allowed_sandbox_modes)
    (Ty.sandbox_mode_to_string mode)

let check_web_search_mode req mode =
  check_allowed ~field_name:"web_search" ~source:req.source
    req.allowed_web_search_modes
    (Ty.web_search_mode_to_string mode)

(* FeatureRequirementsToml pins: a pinned feature cannot be flipped. *)
let check_feature req key enabled =
  match List.assoc_opt key req.feature_requirements with
  | None -> Ok ()
  | Some pinned ->
      if pinned = enabled then Ok ()
      else Error (Feature_not_allowed { key })

let auto_review_required_for_model req model =
  if req.auto_review_required_models = [] then false
  else
    let slug =
      match String.index_opt model '/' with
      | None -> Some model
      | Some i ->
          let namespace = String.sub model 0 i in
          let suffix =
            String.sub model (i + 1) (String.length model - i - 1)
          in
          if
            namespace <> ""
            && (not (String.contains suffix '/'))
            && String.for_all
                 (fun c ->
                   (c >= 'a' && c <= 'z')
                   || (c >= 'A' && c <= 'Z')
                   || (c >= '0' && c <= '9')
                   || c = '_' || c = '-')
                 namespace
          then Some suffix
          else None
    in
    match slug with
    | Some slug -> List.mem slug req.auto_review_required_models
    | None -> false

(* ManagedAuthPolicy (auth_policy.rs) *)
type managed_auth_policy = {
  allowed_login_methods : string list option;
  allowed_chatgpt_workspaces : string list option;
}

let managed_auth_policy req =
  {
    allowed_login_methods =
      string_list_of (T.get "allowed_login_methods" req.raw);
    allowed_chatgpt_workspaces =
      Option.map
        (fun xs ->
          xs
          |> List.map String.trim
          |> List.filter (fun s -> s <> ""))
        (string_list_of (T.get "allowed_chatgpt_workspaces" req.raw));
  }

(* ---------- remote sandbox hostname matching ---------- *)

let normalize_hostname hostname =
  let h = String.lowercase_ascii (String.trim hostname) in
  let h =
    if h <> "" && h.[String.length h - 1] = '.' then
      String.sub h 0 (String.length h - 1)
    else h
  in
  if h = "" then None else Some h

(* WildMatchPattern<'*','?'> case-insensitive *)
let hostname_matches_pattern ~pattern hostname =
  let p = String.lowercase_ascii pattern in
  let h = String.lowercase_ascii hostname in
  let np = String.length p and nh = String.length h in
  let memo = Array.make_matrix (np + 1) (nh + 1) (-1) in
  let rec go i j =
    if memo.(i).(j) >= 0 then memo.(i).(j) = 1
    else
      let result =
        if i = np then j = nh
        else if p.[i] = '*' then go (i + 1) j || (j < nh && go i (j + 1))
        else if j < nh && (p.[i] = '?' || p.[i] = h.[j]) then
          go (i + 1) (j + 1)
        else false
      in
      memo.(i).(j) <- (if result then 1 else 0);
      result
  in
  go 0 0

let apply_remote_sandbox_config req hostname =
  match (T.get "remote_sandbox_config" req.raw, hostname) with
  | Some (T.Array entries), Some hostname -> (
      match normalize_hostname hostname with
      | None -> req
      | Some hostname ->
          let matched =
            List.find_map
              (fun entry ->
                let patterns =
                  Option.value
                    (string_list_of (T.get "hostname_patterns" entry))
                    ~default:[]
                in
                if
                  List.exists
                    (fun pattern ->
                      match normalize_hostname pattern with
                      | Some pattern ->
                          hostname_matches_pattern ~pattern hostname
                      | None -> false)
                    patterns
                then
                  Some
                    (Option.value
                       (string_list_of (T.get "allowed_sandbox_modes" entry))
                       ~default:[])
                else None)
              entries
          in
          (match matched with
          | Some modes ->
              {
                req with
                allowed_sandbox_modes =
                  Some
                    (List.filter_map sandbox_mode_requirement_of_string
                       modes);
              }
          | None -> req))
  | _ -> req

(* ---------- apply_exact_to_config (on merged TOML table) ---------- *)

let exact_fields =
  [
    "cli_auth_credentials_store";
    "chatgpt_base_url";
    "sqlite_home";
    "log_dir";
    "model_catalog_json";
    "model_provider";
    "check_for_update_on_startup";
    "allow_login_shell";
  ]

let apply_exact_to_config req config =
  match config with
  | T.Table entries ->
      let entries =
        List.fold_left
          (fun entries field ->
            match T.get field req.raw with
            | Some value ->
                (field, value)
                :: List.filter (fun (k, _) -> k <> field) entries
            | None -> entries)
          entries exact_fields
      in
      (* feedback.enabled exact; guardianv2 off when user reviewer banned *)
      let entries =
        match T.get "feedback" req.raw with
        | Some (T.Table _ as fb) -> (
            match T.get "enabled" fb with
            | Some enabled ->
                let existing =
                  match List.assoc_opt "feedback" entries with
                  | Some (T.Table fields) -> fields
                  | _ -> []
                in
                ( "feedback",
                  T.Table
                    (("enabled", enabled)
                    :: List.filter (fun (k, _) -> k <> "enabled") existing)
                )
                :: List.filter (fun (k, _) -> k <> "feedback") entries
            | None -> entries)
        | _ -> entries
      in
      let entries =
        match req.allowed_approvals_reviewers with
        | Some reviewers when not (List.mem "user" reviewers) ->
            let features =
              match List.assoc_opt "features" entries with
              | Some (T.Table fields) -> fields
              | _ -> []
            in
            ( "features",
              T.Table
                (("guardianv2", T.Boolean false)
                :: List.filter (fun (k, _) -> k <> "guardianv2") features) )
            :: List.filter (fun (k, _) -> k <> "features") entries
        | _ -> entries
      in
      T.Table entries
  | other -> other

(* ---------- requirements layer composition ---------- *)

type requirements_layer_entry = {
  source : requirement_source;
  contents : string; (* TOML text *)
  base_dir : string option;
}

type requirements_composition_error =
  | Parse_error of { layer_source : requirement_source; message : string }
  | Composed_parse_error of { message : string }
  | Conflict_error of {
      field : string;
      existing_source : requirement_source;
      incoming_source : requirement_source;
      message : string;
    }

let composition_error_to_string = function
  | Parse_error { layer_source; message } ->
      Printf.sprintf "failed to parse requirements layer %s: %s"
        (requirement_source_to_string layer_source)
        message
  | Composed_parse_error { message } ->
      Printf.sprintf "failed to parse merged requirements: %s" message
  | Conflict_error { field; existing_source; incoming_source; message } ->
      Printf.sprintf
        "failed to compose requirements field `%s` between %s and %s: %s"
        field
        (requirement_source_to_string existing_source)
        (requirement_source_to_string incoming_source)
        message

(* Layers compose lowest precedence first, highest last; TOML merge
   policy matches config (scalar/list replace, tables recursive) via
   Codex_config_merge.  Domain exceptions transcribed: rules.prefix_rules
   and auto_review.required_on_models union high-priority-first,
   permissions.filesystem.deny_read union high-priority-first. *)
let compose_requirements ~hostname layers =
  let parsed =
    List.fold_left
      (fun acc layer ->
        match acc with
        | Error _ as e -> e
        | Ok acc -> (
            match T.parse layer.contents with
            | Error e ->
                Error
                  (Parse_error
                     { layer_source = layer.source; message = e.message })
            | Ok value -> Ok (acc @ [ (layer, value) ])))
      (Ok []) layers
  in
  match parsed with
  | Error e -> Error e
  | Ok [] -> Ok None
  | Ok layers ->
      let merged =
        List.fold_left
          (fun acc (_layer, value) ->
            Codex_config_merge.merge_toml_values acc value)
          (T.Table []) layers
      in
      (* high-priority-first unions *)
      let union_field path =
        let values =
          List.rev layers
          |> List.concat_map (fun (_layer, value) ->
                 match T.get_path path value with
                 | Some (T.Array xs) -> xs
                 | _ -> [])
        in
        let rec dedupe seen = function
          | [] -> []
          | x :: rest ->
              if List.exists (T.equal x) seen then dedupe seen rest
              else x :: dedupe (x :: seen) rest
        in
        dedupe [] values
      in
      let set_path table path value =
        let rec go entries = function
          | [ k ] ->
              (k, value) :: List.filter (fun (ek, _) -> ek <> k) entries
          | k :: rest ->
              let sub =
                match List.assoc_opt k entries with
                | Some (T.Table sub) -> sub
                | _ -> []
              in
              (k, T.Table (go sub rest))
              :: List.filter (fun (ek, _) -> ek <> k) entries
          | [] -> entries
        in
        match table with
        | T.Table entries -> T.Table (go entries path)
        | other -> other
      in
      let merged =
        let prefix_rules = union_field [ "rules"; "prefix_rules" ] in
        if prefix_rules = [] then merged
        else set_path merged [ "rules"; "prefix_rules" ] (T.Array prefix_rules)
      in
      let merged =
        let models = union_field [ "auto_review"; "required_on_models" ] in
        if models = [] then merged
        else
          set_path merged
            [ "auto_review"; "required_on_models" ]
            (T.Array models)
      in
      let merged =
        let deny = union_field [ "permissions"; "filesystem"; "deny_read" ] in
        if deny = [] then merged
        else
          set_path merged
            [ "permissions"; "filesystem"; "deny_read" ]
            (T.Array deny)
      in
      let source =
        composite_source (List.rev (List.map (fun (l, _) -> l.source) layers))
      in
      (match decode_requirements ~source merged with
      | Ok req -> Ok (Some (apply_remote_sandbox_config req hostname))
      | Error message -> Error (Composed_parse_error { message }))

(* ---------- exec policy requirements shape ---------- *)

(* requirements_exec_policy.rs *)
let exec_policy_decisions = [ "allow"; "prompt"; "forbidden" ]
let exec_policy_toml_fields = [ "prefix_rules" ]

let prefix_rule_fields = [ "pattern"; "decision"; "justification"; "match"; "not_match" ]

(* ---------- filesystem deny-read ---------- *)

let is_glob_metacharacter = function '*' | '?' | '[' -> true | _ -> false

let deny_read_contains_glob pattern =
  String.exists is_glob_metacharacter pattern

(* ---------- constrained construction (ConfigRequirements::try_from)
   + application to the effective config (core apply_requirement_
   constrained_value) ---------- *)

(* Rust Debug spellings used in ConstraintError candidate/allowed *)
let approval_debug = function
  | Ty.Unless_trusted -> "UnlessTrusted"
  | Ty.On_request -> "OnRequest"
  | Ty.Granular _ -> "Granular(GranularApprovalConfig { .. })"
  | Ty.Never -> "Never"

let approval_of_string = function
  | "untrusted" -> Some Ty.Unless_trusted
  | "on-request" | "on-failure" -> Some Ty.On_request
  | "never" -> Some Ty.Never
  | _ -> None

let reviewer_debug = function
  | Ty.User -> "User"
  | Ty.Auto_review -> "AutoReview"

let reviewer_to_string = function
  | Ty.User -> "user"
  | Ty.Auto_review -> "auto_review"

let sandbox_requirement_debug = function
  | Req_read_only -> "ReadOnly"
  | Req_workspace_write -> "WorkspaceWrite"
  | Req_danger_full_access -> "DangerFullAccess"
  | Req_external_sandbox -> "ExternalSandbox"

let web_search_debug = function
  | Ty.Disabled -> "Disabled"
  | Ty.Cached -> "Cached"
  | Ty.Indexed -> "Indexed"
  | Ty.Live -> "Live"

let debug_list show xs =
  "[" ^ String.concat ", " (List.map show xs) ^ "]"

type constrained_requirements = {
  approval_policy : Ty.ask_for_approval constrained_with_source;
  approvals_reviewer : Ty.approvals_reviewer constrained_with_source;
  sandbox_mode : Ty.sandbox_mode constrained_with_source;
  web_search_mode : Ty.web_search_mode constrained_with_source;
  windows_sandbox_mode : string option constrained_with_source;
  enforce_residency : string option constrained_with_source;
  feature_requirements : (string * bool) list;
  source : requirement_source;
}

let allow_any_with_source initial =
  { constrained = constrained_allow_any initial; source = None }

let constrained_from_allowed ~field_name ~source ~show allowed =
  match allowed with
  | [] -> Error (Empty_field { field_name = "allowed_" ^ field_name })
  | initial :: _ ->
      let validator candidate =
        if List.mem candidate allowed then Ok ()
        else
          Error
            (Invalid_value
               {
                 field_name;
                 candidate = show candidate;
                 allowed = debug_list show allowed;
                 requirement_source = source;
               })
      in
      (match constrained_new initial validator with
      | Ok constrained -> Ok { constrained; source = Some source }
      | Error e -> Error e)

(* try_into: build every ConstrainedWithSource, with upstream empty /
   must-include-read-only / web-search-initial / windows-prefer-elevated
   rules and ConstraintError wording. *)
let constrained_requirements_of req =
  let ( let* ) = Result.bind in
  let* approval_policy =
    match req.allowed_approval_policies with
    | None -> Ok (allow_any_with_source Ty.default_ask_for_approval)
    | Some policies ->
        let policies = List.filter_map approval_of_string policies in
        if policies = [] then
          Error (Empty_field { field_name = "allowed_approval_policies" })
        else
          constrained_from_allowed ~field_name:"approval_policy"
            ~source:req.source ~show:approval_debug policies
  in
  let* approvals_reviewer =
    match req.allowed_approvals_reviewers with
    | None -> Ok (allow_any_with_source Ty.User)
    | Some reviewers ->
        let reviewers =
          List.filter_map Ty.approvals_reviewer_of_string reviewers
        in
        if reviewers = [] then
          Error (Empty_field { field_name = "allowed_approvals_reviewers" })
        else
          constrained_from_allowed ~field_name:"approvals_reviewer"
            ~source:req.source ~show:reviewer_debug reviewers
  in
  let* sandbox_mode =
    match req.allowed_sandbox_modes with
    | None -> Ok (allow_any_with_source Ty.Read_only)
    | Some modes ->
        if not (List.mem Req_read_only modes) then
          Error
            (Invalid_value
               {
                 field_name = "allowed_sandbox_modes";
                 candidate = debug_list sandbox_requirement_debug modes;
                 allowed =
                   "must include 'read-only' to allow any PermissionProfile";
                 requirement_source = req.source;
               })
        else
          let validator candidate =
            let mode = sandbox_mode_requirement_of_mode candidate in
            if List.mem mode modes then Ok ()
            else
              Error
                (Invalid_value
                   {
                     field_name = "sandbox_mode";
                     candidate = sandbox_requirement_debug mode;
                     allowed = debug_list sandbox_requirement_debug modes;
                     requirement_source = req.source;
                   })
          in
          (match constrained_new Ty.Read_only validator with
          | Ok constrained ->
              Ok { constrained; source = Some req.source }
          | Error e -> Error e)
  in
  let* web_search_mode =
    match req.allowed_web_search_modes with
    | None -> Ok (allow_any_with_source Ty.Cached)
    | Some modes ->
        let modes = List.filter_map Ty.web_search_mode_of_string modes in
        (* Disabled is always accepted; initial prefers cached, then
           indexed, then live, else disabled (upstream). *)
        let accepted =
          List.sort_uniq compare (Ty.Disabled :: modes)
        in
        let initial =
          if List.mem Ty.Cached accepted then Ty.Cached
          else if List.mem Ty.Indexed accepted then Ty.Indexed
          else if List.mem Ty.Live accepted then Ty.Live
          else Ty.Disabled
        in
        let validator candidate =
          if List.mem candidate accepted then Ok ()
          else
            Error
              (Invalid_value
                 {
                   field_name = "web_search_mode";
                   candidate = web_search_debug candidate;
                   allowed = debug_list web_search_debug accepted;
                   requirement_source = req.source;
                 })
        in
        (match constrained_new initial validator with
        | Ok constrained -> Ok { constrained; source = Some req.source }
        | Error e -> Error e)
  in
  let* windows_sandbox_mode =
    let windows = T.get "windows" req.raw in
    let implementations =
      match windows with
      | Some (T.Table _ as w) ->
          string_list_of (T.get "allowed_sandbox_implementations" w)
      | _ -> None
    in
    let allow_mxc =
      match windows with
      | Some (T.Table _ as w) -> (
          match T.get "allow_mxc" w with
          | Some (T.Boolean b) -> Some b
          | _ -> None)
      | _ -> None
    in
    let* base =
      match implementations with
      | None -> Ok (allow_any_with_source None)
      | Some [] ->
          Error
            (Empty_field
               { field_name = "windows.allowed_sandbox_implementations" })
      | Some implementations ->
          let initial =
            if List.mem "elevated" implementations then Some "elevated"
            else Some "unelevated"
          in
          let validator = function
            | Some "mxc" -> Ok ()
            | Some ("elevated" | "unelevated" as mode)
              when List.mem mode implementations ->
                Ok ()
            | candidate ->
                Error
                  (Invalid_value
                     {
                       field_name = "windows.sandbox";
                       candidate =
                         (match candidate with
                         | None -> "None"
                         | Some mode -> "Some(" ^ mode ^ ")");
                       allowed =
                         "["
                         ^ String.concat ", " implementations
                         ^ "]";
                       requirement_source = req.source;
                     })
          in
          (match constrained_new initial validator with
          | Ok constrained ->
              Ok { constrained; source = Some req.source }
          | Error e -> Error e)
    in
    if allow_mxc = Some false then
      match
        constrained_add_validator base.constrained (function
          | Some "mxc" ->
              Error
                (Invalid_value
                   {
                     field_name = "windows.sandbox";
                     candidate = "Some(Mxc)";
                     allowed = "windows.allow_mxc = false";
                     requirement_source = req.source;
                   })
          | _ -> Ok ())
      with
      | Ok () -> Ok base
      | Error e -> Error e
    else Ok base
  in
  let* enforce_residency =
    match req.enforce_residency with
    | None -> Ok (allow_any_with_source None)
    | Some residency ->
        let required = Some residency in
        let validator candidate =
          if candidate = required then Ok ()
          else
            Error
              (Invalid_value
                 {
                   field_name = "enforce_residency";
                   candidate =
                     (match candidate with
                     | None -> "None"
                     | Some r -> "Some(" ^ r ^ ")");
                   allowed = "Some(" ^ residency ^ ")";
                   requirement_source = req.source;
                 })
        in
        (match constrained_new required validator with
        | Ok constrained -> Ok { constrained; source = Some req.source }
        | Error e -> Error e)
  in
  Ok
    {
      approval_policy;
      approvals_reviewer;
      sandbox_mode;
      web_search_mode;
      windows_sandbox_mode;
      enforce_residency;
      feature_requirements = req.feature_requirements;
      source = req.source;
    }

(* apply_requirement_constrained_value: a configured value the
   requirements disallow falls back to the constrained initial value
   and records the upstream startup warning verbatim. *)
let apply_constrained ~field_name ~show configured constrained_with_source
    warnings =
  match constrained_set constrained_with_source.constrained configured with
  | Ok () -> (configured, warnings)
  | Error err ->
      let fallback = constrained_get constrained_with_source.constrained in
      let message =
        Printf.sprintf
          "Configured value for `%s` is disallowed by requirements; \
           falling back to required value %s. Details: %s"
          field_name (show fallback) (constraint_error_to_string err)
      in
      (fallback, warnings @ [ message ])

let set_table_key entries key value =
  (key, value) :: List.filter (fun (k, _) -> k <> key) entries

(* Full requirements application over the merged effective TOML:
   apply_exact_to_config, feature pins, and constrained fallback for
   approval_policy / approvals_reviewer / sandbox_mode / web_search.
   Returns (effective, constrained, warnings) or the ConstraintError
   that upstream try_into would raise. *)
let apply_requirements_to_config req effective =
  match constrained_requirements_of req with
  | Error e -> Error e
  | Ok constrained -> (
      let effective = apply_exact_to_config req effective in
      match effective with
      | T.Table entries ->
          let warnings = ref [] in
          let entries = ref entries in
          let apply_string_field field_name show of_string to_string
              default cws =
            let configured =
              match List.assoc_opt field_name !entries with
              | Some (T.String s) -> (
                  match of_string s with Some v -> v | None -> default)
              | _ -> default
            in
            let value, ws =
              apply_constrained ~field_name ~show configured cws !warnings
            in
            warnings := ws;
            entries :=
              set_table_key !entries field_name (T.String (to_string value))
          in
          apply_string_field "approval_policy" approval_debug
            approval_of_string Ty.ask_for_approval_to_string
            Ty.default_ask_for_approval constrained.approval_policy;
          apply_string_field "approvals_reviewer" reviewer_debug
            Ty.approvals_reviewer_of_string reviewer_to_string Ty.User
            constrained.approvals_reviewer;
          apply_string_field "sandbox_mode"
            (fun m ->
              sandbox_requirement_debug (sandbox_mode_requirement_of_mode m))
            Ty.sandbox_mode_of_string Ty.sandbox_mode_to_string Ty.Read_only
            constrained.sandbox_mode;
          apply_string_field "web_search" web_search_debug
            Ty.web_search_mode_of_string Ty.web_search_mode_to_string
            Ty.Cached constrained.web_search_mode;
          (* feature_requirements pins override [features] *)
          if constrained.feature_requirements <> [] then (
            let features =
              match List.assoc_opt "features" !entries with
              | Some (T.Table fields) -> fields
              | _ -> []
            in
            let features =
              List.fold_left
                (fun features (key, enabled) ->
                  match List.assoc_opt key features with
                  | Some (T.Table sub) ->
                      let toggle =
                        Codex_config_fields.feature_toggle_field key
                      in
                      set_table_key features key
                        (T.Table
                           (set_table_key sub toggle (T.Boolean enabled)))
                  | _ -> set_table_key features key (T.Boolean enabled))
                features constrained.feature_requirements
            in
            entries := set_table_key !entries "features" (T.Table features));
          (* otel exact fields (apply_otel_requirements) *)
          (match T.get "otel" req.raw with
          | Some (T.Table otel_fields) ->
              let otel_exact =
                [
                  "headers_helper";
                  "headers_helper_refresh_interval_ms";
                  "tool_result";
                  "log_sse_deltas";
                  "log_user_prompt";
                  "log_agent_responses";
                  "log_guardian_assessments";
                  "environment";
                  "exporter";
                  "trace_exporter";
                  "metrics_exporter";
                ]
              in
              let existing =
                match List.assoc_opt "otel" !entries with
                | Some (T.Table fields) -> fields
                | _ -> []
              in
              let merged =
                List.fold_left
                  (fun acc field ->
                    match List.assoc_opt field otel_fields with
                    | Some v -> set_table_key acc field v
                    | None -> acc)
                  existing otel_exact
              in
              if merged <> [] then
                entries := set_table_key !entries "otel" (T.Table merged)
          | _ -> ());
          Ok (T.Table !entries, constrained, !warnings)
      | other -> Ok (other, constrained, []))

(* exact_requirement_for_config_path (managed-field overlap check) *)
let config_paths_overlap a b =
  let rec is_prefix x y =
    match (x, y) with
    | [], _ -> true
    | _ :: _, [] -> false
    | x :: xs, y :: ys -> x = y && is_prefix xs ys
  in
  is_prefix a b || is_prefix b a

let exact_requirement_for_config_path req segments =
  let has field = T.get field req.raw <> None in
  let otel_has field =
    match T.get "otel" req.raw with
    | Some (T.Table _ as otel) -> T.get field otel <> None
    | _ -> false
  in
  let managed =
    [
      (has "model_provider", [ "model_provider" ], "model_provider");
      (has "sqlite_home", [ "sqlite_home" ], "sqlite_home");
      (has "log_dir", [ "log_dir" ], "log_dir");
      (has "model_catalog_json", [ "model_catalog_json" ], "model_catalog_json");
      ( has "check_for_update_on_startup",
        [ "check_for_update_on_startup" ],
        "check_for_update_on_startup" );
      (has "allow_login_shell", [ "allow_login_shell" ], "allow_login_shell");
      ( (match T.get "feedback" req.raw with
        | Some (T.Table _ as fb) -> T.get "enabled" fb <> None
        | _ -> false),
        [ "feedback"; "enabled" ],
        "feedback.enabled" );
      ( has "cli_auth_credentials_store",
        [ "cli_auth_credentials_store" ],
        "cli_auth_credentials_store" );
      (has "chatgpt_base_url", [ "chatgpt_base_url" ], "chatgpt_base_url");
    ]
    @ List.map
        (fun field -> (otel_has field, [ "otel"; field ], "otel." ^ field))
        [
          "tool_result";
          "headers_helper";
          "headers_helper_refresh_interval_ms";
          "log_user_prompt";
          "log_sse_deltas";
          "log_agent_responses";
          "log_guardian_assessments";
          "environment";
          "exporter";
          "trace_exporter";
          "metrics_exporter";
        ]
  in
  if
    has "allowed_model_providers"
    && (config_paths_overlap segments [ "model_providers" ]
       || config_paths_overlap segments [ "openai_base_url" ])
  then Some "allowed_model_providers"
  else
    List.find_map
      (fun (is_managed, path, field) ->
        if is_managed && config_paths_overlap segments path then Some field
        else None)
      managed

(* into_toml normalization: sourced wrappers drop, feature_requirements
   alias canonicalizes to [features] only when it arrived under that
   name, permissions.network dual-publishes to top-level [network],
   gateway drops.  Raw table retained otherwise (lossless). *)
let requirements_into_toml req =
  match req.raw with
  | T.Table entries ->
      let entries =
        List.filter (fun (k, _) -> k <> "gateway") entries
      in
      let entries =
        match List.assoc_opt "permissions" entries with
        | Some (T.Table perm_fields) -> (
            match List.assoc_opt "network" perm_fields with
            | Some network when not (List.mem_assoc "network" entries) ->
                entries @ [ ("network", network) ]
            | _ -> entries)
        | _ -> entries
      in
      T.Table entries
  | other -> other

(* legacy_requirements_to_toml_value (loader/mod.rs): legacy
   managed_config.toml approval/reviewer/sandbox become allowlists,
   auto_review also allows user, sandbox always also allows read-only. *)
let legacy_requirements_value legacy =
  let entries = ref [] in
  (match T.get "approval_policy" legacy with
  | Some (T.String _ as v) ->
      entries := ("allowed_approval_policies", T.Array [ v ]) :: !entries
  | Some (T.Table _) ->
      entries :=
        ("allowed_approval_policies", T.Array [ T.String "granular" ])
        :: !entries
  | _ -> ());
  (match T.get "approvals_reviewer" legacy with
  | Some (T.String reviewer) ->
      let allowed =
        if reviewer = "auto_review" || reviewer = "guardian_subagent" then
          [ T.String "auto_review"; T.String "user" ]
        else [ T.String reviewer ]
      in
      entries := ("allowed_approvals_reviewers", T.Array allowed) :: !entries
  | _ -> ());
  (match T.get "sandbox_mode" legacy with
  | Some (T.String mode) ->
      let allowed =
        if mode = "read-only" then [ T.String "read-only" ]
        else [ T.String "read-only"; T.String mode ]
      in
      entries := ("allowed_sandbox_modes", T.Array allowed) :: !entries
  | _ -> ());
  T.Table (List.rev !entries)
