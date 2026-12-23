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
   Depth pass (cont.): [network] requirements are typed and composed
   per requirements_layers/network.rs (legacy network_proxy /
   experimental_network vs permissions.network mirrors, domain list
   replacement vs keyed updates, header_injections typed with
   names-only Debug), canonical domain patterns transcribed from
   network-proxy domain_matcher.rs/policy.rs, and credential file
   rules (CredentialPermissionsToml constrain_with,
   credential_files_for_profile, shared-table rename errors)
   transcribed; compose_requirements wires both.  The proxy data
   plane itself stays with the network/sandbox tracks. *)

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

(* ---------- network requirements (config_requirements.rs
   NetworkRequirementsToml + requirements_layers/network.rs) ---------- *)

type network_domain_permission = Domain_allow | Domain_deny

let network_domain_permission_to_string = function
  | Domain_allow -> "allow"
  | Domain_deny -> "deny"

type network_header_injection = {
  host : string;
  methods : string list;
  path_prefixes : string list;
  headers : (string * string) list; (* BTreeMap: sorted by name *)
}

(* Debug impl upstream prints header names only, never values. *)
let network_header_injection_debug injection =
  Printf.sprintf
    "NetworkHeaderInjectionToml { host: %S, methods: [%s], \
     path_prefixes: [%s], header_names: [%s] }"
    injection.host
    (String.concat ", "
       (List.map (Printf.sprintf "%S") injection.methods))
    (String.concat ", "
       (List.map (Printf.sprintf "%S") injection.path_prefixes))
    (String.concat ", "
       (List.map (fun (name, _) -> Printf.sprintf "%S" name)
          injection.headers))

type network_requirements = {
  enabled : bool option;
  http_port : int option;
  socks_port : int option;
  allow_upstream_proxy : bool option;
  transparent_tcp : bool option;
  dangerously_allow_non_loopback_proxy : bool option;
  dangerously_allow_all_unix_sockets : bool option;
  domains : (string * network_domain_permission) list option;
  review_domains : string list option;
  managed_allowed_domains_only : bool option;
  unix_sockets : (string * network_domain_permission) list option;
  allow_local_binding : bool option;
  header_injections : network_header_injection list option;
}

let empty_network_requirements =
  {
    enabled = None;
    http_port = None;
    socks_port = None;
    allow_upstream_proxy = None;
    transparent_tcp = None;
    dangerously_allow_non_loopback_proxy = None;
    dangerously_allow_all_unix_sockets = None;
    domains = None;
    review_domains = None;
    managed_allowed_domains_only = None;
    unix_sockets = None;
    allow_local_binding = None;
    header_injections = None;
  }

let sort_entries entries =
  List.sort (fun (a, _) (b, _) -> String.compare a b) entries

let network_allowed_domains domains =
  let allowed =
    List.filter_map
      (fun (pattern, rule) ->
        if rule = Domain_allow then Some pattern else None)
      domains
  in
  if allowed = [] then None else Some allowed

let network_denied_domains domains =
  let denied =
    List.filter_map
      (fun (pattern, rule) ->
        if rule = Domain_deny then Some pattern else None)
      domains
  in
  if denied = [] then None else Some denied

let network_allow_unix_sockets sockets =
  List.filter_map
    (fun (path, rule) -> if rule = Domain_allow then Some path else None)
    sockets

(* ---- IP literal helpers (network-proxy policy.rs/domain_matcher.rs;
   normalize_host itself lives in Codex_config_merge) ---- *)

let parse_ipv4_octets host =
  match String.split_on_char '.' host with
  | [ a; b; c; d ] ->
      let part s =
        if
          s <> ""
          && String.for_all (fun ch -> ch >= '0' && ch <= '9') s
          && not (String.length s > 1 && s.[0] = '0')
        then
          match int_of_string_opt s with
          | Some n when n <= 255 -> Some n
          | _ -> None
        else None
      in
      (match (part a, part b, part c, part d) with
      | Some a, Some b, Some c, Some d -> Some (a, b, c, d)
      | _ -> None)
  | _ -> None

let parse_ipv6_groups host =
  let parse_group s =
    if
      s <> "" && String.length s <= 4
      && String.for_all
           (fun ch ->
             (ch >= '0' && ch <= '9')
             || (ch >= 'a' && ch <= 'f')
             || (ch >= 'A' && ch <= 'F'))
           s
    then Some (int_of_string ("0x" ^ s))
    else None
  in
  let split_groups text =
    if text = "" then Some []
    else
      let parts = String.split_on_char ':' text in
      (* trailing IPv4 tail counts as two groups *)
      let rec go acc = function
        | [] -> Some (List.rev acc)
        | [ last ] when String.contains last '.' -> (
            match parse_ipv4_octets last with
            | Some (a, b, c, d) ->
                Some (List.rev (((c lsl 8) lor d) :: ((a lsl 8) lor b) :: acc))
            | None -> None)
        | part :: rest -> (
            match parse_group part with
            | Some g -> go (g :: acc) rest
            | None -> None)
      in
      go [] parts
  in
  let find_double_colon () =
    let n = String.length host in
    let rec go i =
      if i + 1 >= n then None
      else if host.[i] = ':' && host.[i + 1] = ':' then Some i
      else go (i + 1)
    in
    go 0
  in
  match find_double_colon () with
  | None -> (
      match split_groups host with
      | Some groups when List.length groups = 8 -> Some groups
      | _ -> None)
  | Some i -> (
      let left = String.sub host 0 i in
      let right =
        String.sub host (i + 2) (String.length host - i - 2)
      in
      if String.contains right ':' && String.length right >= 2
         && (let rec has_dc j =
               j + 1 < String.length right
               && ((right.[j] = ':' && right.[j + 1] = ':')
                   || has_dc (j + 1))
             in
             has_dc 0)
      then None
      else
        match (split_groups left, split_groups right) with
        | Some l, Some r when List.length l + List.length r < 8 ->
            Some
              (l
              @ List.init (8 - List.length l - List.length r)
                  (fun _ -> 0)
              @ r)
        | _ -> None)

(* Rust Ipv6Addr Display *)
let format_ipv6_groups groups =
  match groups with
  | [ 0; 0; 0; 0; 0; 0xFFFF; hi; lo ] ->
      Printf.sprintf "::ffff:%d.%d.%d.%d" (hi lsr 8) (hi land 0xff)
        (lo lsr 8) (lo land 0xff)
  | [ 0; 0; 0; 0; 0; 0; hi; lo ] when not (hi = 0 && lo <= 1) ->
      Printf.sprintf "::%d.%d.%d.%d" (hi lsr 8) (hi land 0xff)
        (lo lsr 8) (lo land 0xff)
  | _ ->
      let arr = Array.of_list groups in
      let best_start = ref (-1) and best_len = ref 0 in
      let i = ref 0 in
      while !i < 8 do
        if arr.(!i) = 0 then begin
          let j = ref !i in
          while !j < 8 && arr.(!j) = 0 do
            incr j
          done;
          if !j - !i > !best_len then begin
            best_start := !i;
            best_len := !j - !i
          end;
          i := !j
        end
        else incr i
      done;
      if !best_len < 2 then
        String.concat ":"
          (List.map (Printf.sprintf "%x") groups)
      else
        let buf = Buffer.create 32 in
        let i = ref 0 in
        while !i < 8 do
          if !i = !best_start then begin
            Buffer.add_string buf "::";
            i := !i + !best_len;
            if !i >= 8 then ()
            else begin
              Buffer.add_string buf (Printf.sprintf "%x" arr.(!i));
              incr i
            end
          end
          else begin
            if !i > 0 && Buffer.length buf > 0
               && Buffer.nth buf (Buffer.length buf - 1) <> ':'
            then Buffer.add_char buf ':';
            Buffer.add_string buf (Printf.sprintf "%x" arr.(!i));
            incr i
          end
        done;
        Buffer.contents buf

let ipv4_in_cidr (a, b, c, d) (ba, bb, bc, bd) prefix =
  let to_int (w, x, y, z) =
    (w lsl 24) lor (x lsl 16) lor (y lsl 8) lor z
  in
  let mask =
    if prefix = 0 then 0 else (0xFFFFFFFF lsl (32 - prefix)) land 0xFFFFFFFF
  in
  to_int (a, b, c, d) land mask = to_int (ba, bb, bc, bd) land mask

let is_non_public_ipv4 ((a, b, _, _) as ip) =
  a = 127 (* loopback *)
  || a = 10 || (a = 172 && b >= 16 && b <= 31) || (a = 192 && b = 168)
  || (a = 169 && b = 254) (* link-local *)
  || ip = (0, 0, 0, 0) || a >= 224 && a <= 239 (* multicast *)
  || ip = (255, 255, 255, 255)
  || ipv4_in_cidr ip (0, 0, 0, 0) 8
  || ipv4_in_cidr ip (100, 64, 0, 0) 10
  || ipv4_in_cidr ip (192, 0, 0, 0) 24
  || ipv4_in_cidr ip (192, 0, 2, 0) 24
  || ipv4_in_cidr ip (198, 18, 0, 0) 15
  || ipv4_in_cidr ip (198, 51, 100, 0) 24
  || ipv4_in_cidr ip (203, 0, 113, 0) 24
  || ipv4_in_cidr ip (240, 0, 0, 0) 4

let is_non_public_ip_text host =
  match parse_ipv4_octets host with
  | Some ip -> is_non_public_ipv4 ip
  | None -> (
      match parse_ipv6_groups host with
      | None -> false
      | Some groups -> (
          (* canonical_ip_for_restrictions: NAT64 well-known prefix *)
          match groups with
          | [ 0x64; 0xFF9B; 0; 0; 0; 0; hi; lo ] ->
              is_non_public_ipv4
                (hi lsr 8, hi land 0xff, lo lsr 8, lo land 0xff)
          | [ 0; 0; 0; 0; 0; 0xFFFF; hi; lo ]
          | [ 0; 0; 0; 0; 0; 0; hi; lo ] ->
              is_non_public_ipv4
                (hi lsr 8, hi land 0xff, lo lsr 8, lo land 0xff)
              || groups = [ 0; 0; 0; 0; 0; 0; 0; 1 ]
          | [ 0x64; 0xFF9B; 1; _; _; _; _; _ ] -> true
          | first :: _ ->
              groups = [ 0; 0; 0; 0; 0; 0; 0; 1 ]
              || List.for_all (fun g -> g = 0) groups
              || first land 0xFF00 = 0xFF00 (* multicast *)
              || first land 0xFE00 = 0xFC00 (* unique-local *)
              || first land 0xFFC0 = 0xFE80 (* link-local *)
          | [] -> false))

let unscoped_ip_literal host =
  match String.index_opt host '%' with
  | None -> None
  | Some i ->
      let ip = String.sub host 0 i in
      if parse_ipv4_octets ip <> None || parse_ipv6_groups ip <> None
      then Some ip
      else None

let is_local_literal host =
  let unscoped = Option.value (unscoped_ip_literal host) ~default:host in
  host = "localhost"
  || ((parse_ipv4_octets unscoped <> None
       || parse_ipv6_groups unscoped <> None)
      && is_non_public_ip_text unscoped)

(* ---- canonical domain patterns (domain_matcher.rs) ---- *)

let expand_domain_pattern pattern =
  let pattern = String.trim pattern in
  let strip prefix =
    if
      String.length pattern > String.length prefix
      && String.sub pattern 0 (String.length prefix) = prefix
    then
      Some
        (String.sub pattern (String.length prefix)
           (String.length pattern - String.length prefix))
    else None
  in
  match strip "**." with
  | Some domain ->
      let domain = String.trim domain in
      if domain = "" then [ "" ] else [ domain; "?*." ^ domain ]
  | None -> (
      match strip "*." with
      | Some domain ->
          let domain = String.trim domain in
          if domain = "" then [ "" ] else [ "?*." ^ domain ]
      | None -> [ pattern ])

let normalize_domain_pattern pattern =
  let pattern = String.trim pattern in
  if pattern = "*" then "*"
  else
    let strip prefix =
      if
        String.length pattern >= String.length prefix
        && String.sub pattern 0 (String.length prefix) = prefix
      then
        Some
          (String.sub pattern (String.length prefix)
             (String.length pattern - String.length prefix))
      else None
    in
    match strip "**." with
    | Some domain -> "**." ^ Codex_config_merge.normalize_host domain
    | None -> (
        match strip "*." with
        | Some domain -> "*." ^ Codex_config_merge.normalize_host domain
        | None -> Codex_config_merge.normalize_host pattern)

let is_global_wildcard_domain_pattern pattern =
  List.mem "*" (expand_domain_pattern (normalize_domain_pattern pattern))

type global_wildcard = Wildcard_allow | Wildcard_reject

let validated_domain_pattern pattern global_wildcard =
  if
    global_wildcard = Wildcard_reject
    && is_global_wildcard_domain_pattern pattern
  then
    Error
      "unsupported global wildcard domain pattern \"*\"; use exact \
       hosts or scoped wildcards like *.example.com or **.example.com"
  else
    let raw = String.trim pattern in
    if
      String.exists
        (fun c ->
          c = '{' || c = '}' || c = '\\' || c = '/'
          || c = ' ' || c = '\t' || c = '\n' || c = '\r')
        raw
    then Error (Printf.sprintf "unsupported domain pattern syntax: %s" pattern)
    else
      let host =
        let strip prefix =
          if
            String.length raw >= String.length prefix
            && String.sub raw 0 (String.length prefix) = prefix
          then
            String.sub raw (String.length prefix)
              (String.length raw - String.length prefix)
          else raw
        in
        if String.length raw >= 3 && String.sub raw 0 3 = "**." then
          strip "**."
        else strip "*."
      in
      let contains_double_star =
        let rec go i =
          i + 1 < String.length host
          && ((host.[i] = '*' && host.[i + 1] = '*') || go (i + 1))
        in
        go 0
      in
      if contains_double_star then
        Error (Printf.sprintf "unsupported repeated wildcard: %s" pattern)
      else if String.contains host '[' || String.contains host ']' then
        let literal_ok =
          if host <> "" && host.[0] = '[' then
            match String.index_opt host ']' with
            | Some close ->
                let ip = String.sub host 1 (close - 1) in
                let suffix =
                  String.sub host (close + 1)
                    (String.length host - close - 1)
                in
                let normalized =
                  Codex_config_merge.normalize_dns_host_or_ip_literal ip
                in
                let unscoped =
                  match String.index_opt normalized '%' with
                  | Some i -> String.sub normalized 0 i
                  | None -> normalized
                in
                (not (String.contains ip '[' || String.contains ip ']'))
                && (normalized = "*" || parse_ipv6_groups unscoped <> None)
                && (not
                      (String.contains suffix '['
                      || String.contains suffix ']'))
                && (String.for_all (fun c -> c = '.') suffix
                   || (suffix <> "" && suffix.[0] = ':'))
            | None -> false
          else false
        in
        if not literal_ok then
          Error
            (Printf.sprintf
               "brackets are only supported for IPv6 literals or [*]: %s"
               pattern)
        else
          let normalized = normalize_domain_pattern pattern in
          if List.mem normalized [ ""; "*."; "**." ] then
            Error "domain pattern is empty"
          else Ok normalized
      else
        let normalized = normalize_domain_pattern pattern in
        if List.mem normalized [ ""; "*."; "**." ] then
          Error "domain pattern is empty"
        else Ok normalized

let canonical_domain_pattern pattern global_wildcard =
  match validated_domain_pattern pattern global_wildcard with
  | Error e -> Error e
  | Ok normalized ->
      if
        String.length normalized >= 3
        && String.sub normalized 0 3 = "?*."
      then
        Ok
          ("*."
          ^ String.sub normalized 3 (String.length normalized - 3))
      else Ok normalized

let restrictive_pattern_identity pattern =
  match parse_ipv6_groups pattern with
  | Some groups -> format_ipv6_groups groups
  | None -> pattern

let canonical_allow_pattern pattern =
  match canonical_domain_pattern pattern Wildcard_allow with
  | Error e -> Error e
  | Ok host ->
      if
        (String.contains pattern '*' || String.contains pattern '?')
        && (not (String.contains host '*' || String.contains host '?'))
        && is_local_literal host
      then
        Ok
          (if String.contains host ':' then "[" ^ host ^ "]:*"
           else host ^ ":*")
      else Ok host

let canonical_deny_pattern pattern =
  Result.map restrictive_pattern_identity
    (canonical_domain_pattern pattern Wildcard_reject)

let canonical_review_pattern pattern =
  Result.map restrictive_pattern_identity
    (canonical_domain_pattern pattern Wildcard_allow)

let domain_pattern_identity rule pattern =
  let canonical =
    match rule with
    | Domain_allow -> canonical_allow_pattern pattern
    | Domain_deny -> canonical_deny_pattern pattern
  in
  match canonical with Ok identity -> identity | Error _ -> pattern

let validate_network_domain_patterns network =
  let rec go = function
    | [] -> Ok ()
    | (pattern, rule) :: rest -> (
        let result =
          match rule with
          | Domain_allow -> canonical_allow_pattern pattern
          | Domain_deny -> canonical_deny_pattern pattern
        in
        match result with Ok _ -> go rest | Error e -> Error e)
  in
  match go (Option.value network.domains ~default:[]) with
  | Error e -> Error e
  | Ok () ->
      let rec go_review = function
        | [] -> Ok ()
        | pattern :: rest -> (
            match canonical_review_pattern pattern with
            | Ok _ -> go_review rest
            | Error e -> Error e)
      in
      go_review (Option.value network.review_domains ~default:[])

(* describes_same_policy *)
let network_describes_same_policy a b =
  if a = b then true
  else
    let domain_rules network =
      Option.map
        (fun domains ->
          List.sort_uniq compare
            (List.map
               (fun (pattern, rule) ->
                 (rule, domain_pattern_identity rule pattern))
               domains))
        network.domains
    in
    let review_patterns network =
      Option.map
        (fun patterns ->
          List.sort_uniq String.compare
            (List.map
               (fun pattern ->
                 match canonical_review_pattern pattern with
                 | Ok identity -> identity
                 | Error _ -> pattern)
               patterns))
        network.review_domains
    in
    domain_rules a = domain_rules b
    && review_patterns a = review_patterns b
    && { b with domains = a.domains; review_domains = a.review_domains } = a

(* ---- decode / encode NetworkRequirementsToml ---- *)

let bool_field table key =
  match T.get key table with Some (T.Boolean b) -> Some b | _ -> None

let port_field table key =
  match T.get key table with
  | Some (T.Integer i) when i >= 0L && i <= 65535L ->
      Some (Int64.to_int i)
  | _ -> None

let string_list_field table key = string_list_of (T.get key table)

let permission_entries_of_table table =
  match table with
  | T.Table entries ->
      Some
        (sort_entries
           (List.filter_map
              (fun (pattern, value) ->
                match value with
                | T.String "allow" -> Some (pattern, Domain_allow)
                | T.String "deny" -> Some (pattern, Domain_deny)
                | _ -> None)
              entries))
  | _ -> None

let legacy_domain_permissions allowed denied =
  let entries =
    List.map (fun p -> (p, Domain_allow)) (Option.value allowed ~default:[])
    @ List.map (fun p -> (p, Domain_deny)) (Option.value denied ~default:[])
  in
  (* BTreeMap insert: later (deny) wins on duplicate keys *)
  let deduped =
    List.fold_left
      (fun acc (pattern, rule) ->
        (pattern, rule)
        :: List.filter (fun (p, _) -> p <> pattern) acc)
      [] entries
  in
  if deduped = [] then None else Some (sort_entries deduped)

let decode_header_injections table =
  match T.get "header_injections" table with
  | Some (T.Array items) ->
      Some
        (List.filter_map
           (fun item ->
             match
               ( T.get "host" item,
                 string_list_field item "methods",
                 string_list_field item "path_prefixes",
                 T.get "headers" item )
             with
             | Some (T.String host), Some methods, Some path_prefixes,
               Some (T.Table headers) ->
                 Some
                   {
                     host;
                     methods;
                     path_prefixes;
                     headers =
                       sort_entries
                         (List.filter_map
                            (fun (name, value) ->
                              match value with
                              | T.String v -> Some (name, v)
                              | _ -> None)
                            headers);
                   }
             | _ -> None)
           items)
  | _ -> None

(* RawNetworkRequirementsToml deserialize: legacy list spellings fold
   into keyed domains; combining spellings is an error (wording
   verbatim). *)
let decode_network_requirements table =
  match table with
  | T.Table _ ->
      let domains =
        Option.bind (T.get "domains" table) permission_entries_of_table
      in
      let allowed = string_list_field table "allowed_domains" in
      let denied = string_list_field table "denied_domains" in
      let unix_sockets =
        Option.bind (T.get "unix_sockets" table)
          permission_entries_of_table
      in
      let allow_unix = string_list_field table "allow_unix_sockets" in
      if domains <> None && (allowed <> None || denied <> None) then
        Error
          "`domains` cannot be combined with legacy `allowed_domains` \
           or `denied_domains` in managed network requirements"
      else if unix_sockets <> None && allow_unix <> None then
        Error
          "`unix_sockets` cannot be combined with legacy \
           `allow_unix_sockets` in managed network requirements"
      else
        Ok
          {
            enabled = bool_field table "enabled";
            http_port = port_field table "http_port";
            socks_port = port_field table "socks_port";
            allow_upstream_proxy = bool_field table "allow_upstream_proxy";
            transparent_tcp = bool_field table "transparent_tcp";
            dangerously_allow_non_loopback_proxy =
              bool_field table "dangerously_allow_non_loopback_proxy";
            dangerously_allow_all_unix_sockets =
              bool_field table "dangerously_allow_all_unix_sockets";
            domains =
              (match domains with
              | Some _ -> domains
              | None -> legacy_domain_permissions allowed denied);
            review_domains = string_list_field table "review_domains";
            managed_allowed_domains_only =
              bool_field table "managed_allowed_domains_only";
            unix_sockets =
              (match unix_sockets with
              | Some _ -> unix_sockets
              | None ->
                  let entries =
                    List.map
                      (fun path -> (path, Domain_allow))
                      (Option.value allow_unix ~default:[])
                  in
                  if entries = [] then None
                  else Some (sort_entries entries));
            allow_local_binding = bool_field table "allow_local_binding";
            header_injections = decode_header_injections table;
          }
  | value ->
      Error
        (Printf.sprintf "invalid type: %s, expected struct \
                         NetworkRequirementsToml"
           (T.type_name value))

let network_requirements_to_toml network =
  let entries = ref [] in
  let add key value = entries := (key, value) :: !entries in
  let add_bool key = function
    | Some b -> add key (T.Boolean b)
    | None -> ()
  in
  let add_port key = function
    | Some p -> add key (T.Integer (Int64.of_int p))
    | None -> ()
  in
  add_bool "enabled" network.enabled;
  add_port "http_port" network.http_port;
  add_port "socks_port" network.socks_port;
  add_bool "allow_upstream_proxy" network.allow_upstream_proxy;
  add_bool "transparent_tcp" network.transparent_tcp;
  add_bool "dangerously_allow_non_loopback_proxy"
    network.dangerously_allow_non_loopback_proxy;
  add_bool "dangerously_allow_all_unix_sockets"
    network.dangerously_allow_all_unix_sockets;
  (match network.domains with
  | Some domains ->
      add "domains"
        (T.Table
           (List.map
              (fun (pattern, rule) ->
                (pattern, T.String (network_domain_permission_to_string rule)))
              domains))
  | None -> ());
  (match network.review_domains with
  | Some patterns ->
      add "review_domains"
        (T.Array (List.map (fun p -> T.String p) patterns))
  | None -> ());
  add_bool "managed_allowed_domains_only"
    network.managed_allowed_domains_only;
  (match network.unix_sockets with
  | Some sockets ->
      add "unix_sockets"
        (T.Table
           (List.map
              (fun (path, rule) ->
                (path, T.String (network_domain_permission_to_string rule)))
              sockets))
  | None -> ());
  add_bool "allow_local_binding" network.allow_local_binding;
  (match network.header_injections with
  | Some injections ->
      add "header_injections"
        (T.Array
           (List.map
              (fun injection ->
                T.Table
                  [
                    ("host", T.String injection.host);
                    ( "methods",
                      T.Array
                        (List.map (fun m -> T.String m) injection.methods)
                    );
                    ( "path_prefixes",
                      T.Array
                        (List.map
                           (fun p -> T.String p)
                           injection.path_prefixes) );
                    ( "headers",
                      T.Table
                        (List.map
                           (fun (name, value) -> (name, T.String value))
                           injection.headers) );
                  ])
              injections))
  | None -> ());
  T.Table (List.rev !entries)

(* ---- requirements_layers/network.rs compose ---- *)

let network_domain_fields = [ "allowed_domains"; "denied_domains"; "domains" ]

let take_domain_fields entries =
  let fields =
    List.filter (fun (k, _) -> List.mem k network_domain_fields) entries
  in
  let rest =
    List.filter (fun (k, _) -> not (List.mem k network_domain_fields)) entries
  in
  (fields, rest)

let table_is_empty_list entries key =
  match List.assoc_opt key entries with
  | Some (T.Array []) -> true
  | _ -> false

(* toml::Table equality (IndexMap/BTreeMap): key order does not
   participate; values compare recursively (T.equal is likewise
   order-insensitive for nested tables, e.g. the domains map). *)
let domain_fields_equal a b = T.equal (T.Table a) (T.Table b)

let same_domain_operation left right =
  if domain_fields_equal left right then true
  else if List.mem_assoc "domains" left && List.mem_assoc "domains" right
  then true
  else if List.mem_assoc "domains" left || List.mem_assoc "domains" right
  then false
  else
    List.for_all
      (fun (key, rule) ->
        let identities fields =
          match List.assoc_opt key fields with
          | Some (T.Array items) ->
              Some
                (List.sort_uniq String.compare
                   (List.filter_map
                      (function
                        | T.String pattern ->
                            Some (domain_pattern_identity rule pattern)
                        | _ -> None)
                      items))
          | _ -> None
        in
        identities left = identities right)
      [ ("allowed_domains", Domain_allow); ("denied_domains", Domain_deny) ]

(* compose_domains: only the last list of each kind participates;
   keyed sources retain position relative to those replacements. *)
let compose_network_domains inputs has_empty_map source =
  let rposition key =
    let rec go i = function
      | [] -> None
      | (_, fields) :: rest ->
          if List.mem_assoc key fields then
            match go (i + 1) rest with
            | Some _ as found -> found
            | None -> Some i
          else go (i + 1) rest
    in
    go 0 inputs
  in
  let last_allow = rposition "allowed_domains" in
  let last_deny = rposition "denied_domains" in
  let clear =
    match last_allow with
    | Some i when table_is_empty_list (snd (List.nth inputs i)) "allowed_domains" ->
        Some i
    | _ -> None
  in
  let parse_fields fields layer_source =
    match decode_network_requirements (T.Table fields) with
    | Ok network -> Ok network.domains
    | Error message ->
        Error (Parse_error { layer_source; message })
  in
  let effective_result =
    if
      List.length inputs < 2
      || not
           (List.exists
              (fun (_, fields) -> List.mem_assoc "domains" fields)
              inputs)
    then
      let fields =
        List.fold_left
          (fun acc (_, input) ->
            List.fold_left
              (fun acc (k, v) ->
                (k, v) :: List.filter (fun (ek, _) -> ek <> k) acc)
              acc input)
          [] inputs
      in
      parse_fields fields source
    else
      (* selector -> (pattern -> rule), list_denials, keyed_denials,
         published spellings; association lists as BTreeMaps *)
      let domains = ref [] in
      let list_denials = ref [] in
      let keyed_denials = ref [] in
      let published = ref [] in
      let assoc_update table key value =
        (key, value) :: List.filter (fun (k, _) -> k <> key) table
      in
      let rec process i = function
        | [] -> Ok ()
        | (layer_source, fields) :: rest -> (
            let fields =
              if Some i <> last_allow then
                List.filter (fun (k, _) -> k <> "allowed_domains") fields
              else fields
            in
            let fields =
              if Some i <> last_deny then
                List.filter (fun (k, _) -> k <> "denied_domains") fields
              else fields
            in
            let lists = not (List.mem_assoc "domains" fields) in
            match parse_fields fields layer_source with
            | Error e -> Error e
            | Ok parsed ->
                let rules = Option.value parsed ~default:[] in
                let updates = ref [] in
                let rec apply_rules = function
                  | [] -> Ok ()
                  | (pattern, rule) :: rules_rest -> (
                      let selector_result =
                        match rule with
                        | Domain_allow -> canonical_review_pattern pattern
                        | Domain_deny -> canonical_deny_pattern pattern
                      in
                      match selector_result with
                      | Error message ->
                          Error
                            (Parse_error { layer_source; message })
                      | Ok selector ->
                          if
                            rule = Domain_allow
                            && (match clear with
                               | Some c -> i < c
                               | None -> false)
                          then apply_rules rules_rest
                          else begin
                            if lists then begin
                              keyed_denials :=
                                List.filter
                                  (fun (k, _) -> k <> selector)
                                  !keyed_denials;
                              if rule = Domain_deny then
                                let existing =
                                  Option.value
                                    (List.assoc_opt selector
                                       !list_denials)
                                    ~default:[]
                                in
                                list_denials :=
                                  assoc_update !list_denials selector
                                    (existing @ [ pattern ])
                            end
                            else if rule = Domain_deny then begin
                              let existing =
                                Option.value
                                  (List.assoc_opt selector !keyed_denials)
                                  ~default:[]
                              in
                              keyed_denials :=
                                assoc_update !keyed_denials selector
                                  (List.sort_uniq String.compare
                                     (pattern :: existing))
                            end
                            else
                              (match
                                 List.assoc_opt selector !keyed_denials
                               with
                              | Some denials ->
                                  keyed_denials :=
                                    assoc_update !keyed_denials selector
                                      (List.filter
                                         (fun p -> p <> pattern)
                                         denials)
                              | None -> ());
                            let entries =
                              Option.value
                                (List.assoc_opt selector !updates)
                                ~default:[]
                            in
                            updates :=
                              assoc_update !updates selector
                                (assoc_update entries pattern rule);
                            apply_rules rules_rest
                          end)
                in
                match apply_rules rules with
                | Error e -> Error e
                | Ok () ->
                    List.iter
                      (fun (selector, entries) ->
                        let entries =
                          if lists then
                            match List.assoc_opt selector !list_denials with
                            | Some denials ->
                                List.fold_left
                                  (fun acc pattern ->
                                    assoc_update acc pattern Domain_deny)
                                  entries denials
                            | None -> entries
                          else entries
                        in
                        let spellings =
                          List.fold_left
                            (fun acc (pattern, rule) ->
                              assoc_update acc pattern rule)
                            (Option.value
                               (List.assoc_opt selector !published)
                               ~default:[])
                            entries
                        in
                        published :=
                          assoc_update !published selector spellings;
                        let entries =
                          if
                            List.exists
                              (fun (_, rule) -> rule = Domain_deny)
                              entries
                          then spellings
                          else
                            match parse_ipv6_groups selector with
                            | Some groups -> (
                                match List.assoc_opt selector !domains with
                                | Some inherited
                                  when List.for_all
                                         (fun (_, rule) ->
                                           rule = Domain_allow)
                                         inherited ->
                                    domains :=
                                      List.filter
                                        (fun (k, _) -> k <> selector)
                                        !domains;
                                    let wildcard_port =
                                      is_non_public_ip_text selector
                                      && List.exists
                                           (fun (pattern, _) ->
                                             String.contains pattern '*'
                                             || String.contains pattern '?')
                                           entries
                                    in
                                    ignore groups;
                                    List.fold_left
                                      (fun acc (pattern, _) ->
                                        let pattern =
                                          if wildcard_port then
                                            "["
                                            ^ Codex_config_merge
                                              .normalize_host pattern
                                            ^ "]:*"
                                          else pattern
                                        in
                                        assoc_update acc pattern
                                          Domain_allow)
                                      entries inherited
                                | _ -> entries)
                            | None -> entries
                        in
                        domains := assoc_update !domains selector entries)
                      !updates;
                    process (i + 1) rest)
      in
      match process 0 inputs with
      | Error e -> Error e
      | Ok () ->
          let entries =
            List.fold_left
              (fun acc (_, selector_entries) ->
                List.fold_left
                  (fun acc (pattern, rule) ->
                    (pattern, rule)
                    :: List.filter (fun (p, _) -> p <> pattern) acc)
                  acc selector_entries)
              [] !domains
          in
          let entries =
            List.fold_left
              (fun acc (_, patterns) ->
                List.fold_left
                  (fun acc pattern ->
                    (pattern, Domain_deny)
                    :: List.filter (fun (p, _) -> p <> pattern) acc)
                  acc patterns)
              entries !keyed_denials
          in
          Ok (Some (sort_entries entries))
  in
  match effective_result with
  | Error e -> Error e
  | Ok effective ->
      Ok
        (match effective with
        | Some _ -> effective
        | None ->
            if clear <> None || has_empty_map then Some [] else None)

exception Non_table_network of requirement_source

(* compose (requirements_layers/network.rs) over parsed layers in
   low-to-high order.  Returns the sourced network requirements. *)
let compose_network_requirements layers =
  let merged = ref (T.Table []) in
  let sources = ref [] in
  let inputs = ref [] in
  let nested_inputs = ref None in
  let ambiguous_mirror = ref None in
  let has_empty_map = ref false in
  let has_legacy = ref false in
  let has_nested = ref false in
  let has_socket_paths = ref false in
  let rec process = function
    | [] -> Ok ()
    | (layer, value) :: rest -> (
        let legacy =
          match T.get "network_proxy" value with
          | Some _ as v -> v
          | None -> T.get "experimental_network" value
        in
        let nested = T.get_path [ "permissions"; "network" ] value in
        has_legacy := !has_legacy || legacy <> None;
        has_nested := !has_nested || nested <> None;
        let table_mirror =
          match (legacy, nested) with
          | Some (T.Table table), Some (T.Table mirror) ->
              Some (table, Some mirror)
          | Some (T.Table table), None -> Some (table, None)
          | None, Some (T.Table table) -> Some (table, None)
          | None, None -> None
          | _ -> raise (Non_table_network layer.source)
        in
        match table_mirror with
        | None -> process rest
        | Some (table, mirror) ->
            has_socket_paths :=
              !has_socket_paths
              || List.exists
                   (fun entries ->
                     List.mem_assoc "unix_sockets" entries
                     || List.mem_assoc "allow_unix_sockets" entries)
                   (table
                   :: (match mirror with
                      | Some m -> [ m ]
                      | None -> []));
            let fields, table = take_domain_fields table in
            let fields = ref fields in
            let alternative = ref None in
            let mirror_error = ref None in
            (match mirror with
            | None -> ()
            | Some mirror ->
                let other, _mirror_rest = take_domain_fields mirror in
                if
                  List.mem_assoc "allowed_domains" !fields
                  && List.mem_assoc "allowed_domains" other
                  && table_is_empty_list !fields "allowed_domains"
                     <> table_is_empty_list other "allowed_domains"
                then
                  mirror_error :=
                    Some
                      "legacy and permissions.network requirements \
                       specify different allowed_domains replacements"
                else begin
                  if
                    table_is_empty_list !fields "allowed_domains"
                    <> table_is_empty_list other "allowed_domains"
                    || table_is_empty_list !fields "denied_domains"
                       <> table_is_empty_list other "denied_domains"
                    || (!fields <> [] && other <> []
                        && not (same_domain_operation !fields other))
                  then ambiguous_mirror := Some layer.source;
                  if !fields = [] then fields := other
                  else if other <> [] && not (domain_fields_equal !fields other) then begin
                    if !nested_inputs = None then
                      nested_inputs := Some !inputs;
                    alternative := Some other
                  end
                end);
            (match !mirror_error with
            | Some message ->
                Error (Parse_error { layer_source = layer.source; message })
            | None ->
                if
                  match List.assoc_opt "domains" !fields with
                  | Some (T.Table []) -> true
                  | _ -> false
                then has_empty_map := true
                else if !fields <> [] then begin
                  (match !nested_inputs with
                  | Some nested ->
                      nested_inputs :=
                        Some
                          (nested
                          @ [
                              ( layer.source,
                                Option.value !alternative
                                  ~default:!fields );
                            ])
                  | None -> ());
                  inputs := !inputs @ [ (layer.source, !fields) ]
                end;
                sources := !sources @ [ layer.source ];
                merged :=
                  Codex_config_merge.merge_toml_values !merged
                    (T.Table table);
                process rest))
  in
  try
    match process layers with
    | Error e -> Error e
    | Ok () ->
        if !sources = [] then Ok None
        else
          let mixed =
            List.length !sources > 1 && !has_legacy && !has_nested
          in
          let source = composite_source (List.rev !sources) in
          if mixed && !has_socket_paths then
            Error
              (Parse_error
                 {
                   layer_source = source;
                   message =
                     "Unix socket path rules across sources require a \
                      single network table spelling";
                 })
          else if List.length !inputs > 1 && !ambiguous_mirror <> None
          then
            Error
              (Parse_error
                 {
                   layer_source = Option.get !ambiguous_mirror;
                   message =
                     "mirrored network domain rules must use the same \
                      list replacements or per-host updates when \
                      composed with another domain source";
                 })
          else
            match decode_network_requirements !merged with
            | Error message ->
                Error (Parse_error { layer_source = source; message })
            | Ok value -> (
                match
                  compose_network_domains !inputs !has_empty_map source
                with
                | Error e -> Error e
                | Ok domains ->
                    let value = { value with domains } in
                    let nested_check =
                      match !nested_inputs with
                      | Some nested when List.length nested > 1 -> (
                          match
                            compose_network_domains nested !has_empty_map
                              source
                          with
                          | Error e -> Error e
                          | Ok nested_domains ->
                              let restrictions domains =
                                let entries =
                                  Option.value domains ~default:[]
                                in
                                let has_allowlist =
                                  List.exists
                                    (fun (_, rule) ->
                                      rule = Domain_allow)
                                    entries
                                in
                                let denials =
                                  List.sort_uniq String.compare
                                    (List.filter_map
                                       (fun (pattern, rule) ->
                                         if rule = Domain_deny then
                                           Some
                                             (domain_pattern_identity
                                                rule pattern)
                                         else None)
                                       entries)
                                in
                                (has_allowlist, denials)
                              in
                              if
                                restrictions nested_domains
                                <> restrictions value.domains
                              then
                                Error
                                  (Parse_error
                                     {
                                       layer_source = source;
                                       message =
                                         "mirrored network domain rules \
                                          disagree after layer \
                                          composition";
                                     })
                              else Ok ())
                      | _ -> Ok ()
                    in
                    match nested_check with
                    | Error e -> Error e
                    | Ok () ->
                        if mixed then
                          match validate_network_domain_patterns value with
                          | Error message ->
                              Error
                                (Parse_error
                                   { layer_source = source; message })
                          | Ok () -> Ok (Some (value, source))
                        else Ok (Some (value, source)))
  with Non_table_network layer_source ->
    (* non-table network spelling: attributed to the layer that
       carries it, as upstream's in-loop return (not the first
       layer of the stack) *)
    Error
      (Parse_error
         {
           layer_source;
           message = "network requirements must be tables";
         })

(* ---------- credential file rules (permissions_toml.rs
   CredentialPermissionsToml + config_requirements.rs
   PermissionsRequirementsToml::credential_files_for_profile) ---------- *)

type credential_file_rule = {
  path : string;
  extract : string option;
  url_prefixes : string list;
}

type credential_permissions = {
  mask_files : bool option;
  files : credential_file_rule list option;
}

let empty_credential_permissions = { mask_files = None; files = None }

let decode_credential_permissions table =
  let files =
    match T.get "files" table with
    | Some (T.Array items) ->
        Some
          (List.filter_map
             (fun item ->
               match T.get "path" item with
               | Some (T.String path) ->
                   Some
                     {
                       path;
                       extract =
                         (match T.get "extract" item with
                         | Some (T.String e) -> Some e
                         | _ -> None);
                       url_prefixes =
                         Option.value
                           (string_list_field item "url_prefixes")
                           ~default:[];
                     }
               | _ -> None)
             items)
    | _ -> None
  in
  { mask_files = bool_field table "mask_files"; files }

let credential_permissions_to_toml credentials =
  let entries = ref [] in
  (match credentials.mask_files with
  | Some b -> entries := ("mask_files", T.Boolean b) :: !entries
  | None -> ());
  (match credentials.files with
  | Some files ->
      entries :=
        ( "files",
          T.Array
            (List.map
               (fun file ->
                 T.Table
                   ([
                      ("path", T.String file.path);
                      ( "url_prefixes",
                        T.Array
                          (List.map (fun u -> T.String u)
                             file.url_prefixes) );
                    ]
                   @
                   match file.extract with
                   | Some e -> [ ("extract", T.String e) ]
                   | None -> []))
               files) )
        :: !entries
  | None -> ());
  T.Table (List.rev !entries)

(* constrain_with: a managed false pins masking off; otherwise the
   incoming choice wins; file rules accumulate. *)
let constrain_credentials_with credentials other =
  let mask_files =
    if credentials.mask_files = Some false then credentials.mask_files
    else
      match other.mask_files with
      | Some _ -> other.mask_files
      | None -> credentials.mask_files
  in
  let files =
    match other.files with
    | None -> credentials.files
    | Some incoming ->
        Some (Option.value credentials.files ~default:[] @ incoming)
  in
  { mask_files; files }

(* deserialize_shared_permission_table rename errors, verbatim *)
let permissions_network_rename_error =
  "`permissions.network` in requirements.toml is reserved for shared \
   network constraints; rename the managed profile (for example, to \
   `network-access`) and update `default_permissions`, \
   `allowed_permission_profiles`, and `extends`; check saved session \
   profile references. Profiles named `network` in config.toml remain \
   valid"

let permissions_credentials_rename_error =
  "`permissions.credentials` in requirements.toml is reserved for \
   shared credential policy; rename the managed profile (for \
   example, to `credential-access`) and update `default_permissions`, \
   `allowed_permission_profiles`, and `extends`; check saved session \
   profile references. Profiles named `credentials` in config.toml \
   remain valid"

let shared_permission_table_error rename_error table =
  match table with
  | T.Table entries ->
      if
        entries = []
        || List.exists
             (fun key -> List.mem_assoc key entries)
             [
               "description";
               "extends";
               "workspace_roots";
               "filesystem";
               "network";
               "credentials";
             ]
      then Some rename_error
      else None
  | _ -> Some rename_error

(* PermissionsRequirementsToml shape validation for one requirements
   table: shared network/credentials tables and the filesystem
   profile reservation. *)
let validate_permissions_requirements raw =
  match T.get "permissions" raw with
  | Some (T.Table _ as permissions) -> (
      let network_error =
        match T.get "network" permissions with
        | Some table ->
            shared_permission_table_error
              permissions_network_rename_error table
        | None -> None
      in
      let credentials_error =
        match T.get "credentials" permissions with
        | Some table ->
            shared_permission_table_error
              permissions_credentials_rename_error table
        | None -> None
      in
      let filesystem_error =
        match T.get "filesystem" permissions with
        | Some (T.Table entries) ->
            if
              List.exists
                (fun key -> List.mem_assoc key entries)
                [
                  "description";
                  "extends";
                  "workspace_roots";
                  "filesystem";
                  "network";
                  "credentials";
                ]
            then
              Some
                "`permissions.filesystem` is reserved for \
                 requirements-level filesystem constraints and cannot \
                 define a profile"
            else None
        | _ -> None
      in
      match (network_error, credentials_error, filesystem_error) with
      | Some e, _, _ | _, Some e, _ | _, _, Some e -> Error e
      | None, None, None -> Ok ())
  | _ -> Ok ()

(* profile_ancestry (permissions_toml.rs): selected profile to root,
   cycle wording verbatim. *)
let profile_ancestry profile_name parent =
  let rec go names next =
    match next with
    | None -> Ok names
    | Some name -> (
        let rec position i = function
          | [] -> None
          | seen :: rest ->
              if seen = name then Some i else position (i + 1) rest
        in
        match position 0 names with
        | Some start ->
            let cycle =
              List.filteri (fun i _ -> i >= start) names @ [ name ]
            in
            Error
              (Printf.sprintf
                 "permissions profile inheritance cycle detected: %s"
                 (String.concat " -> " cycle))
        | None -> (
            match
              parent name
                (match List.rev names with
                | last :: _ -> Some last
                | [] -> None)
            with
            | Error e -> Error e
            | Ok next -> go (names @ [ name ]) next))
  in
  go [] profile_name

(* credential_files_for_profile: managed policy first; a personal
   profile opts in only when managed makes no choice, with its own
   file rules.  [managed] is the requirements [permissions] table,
   [profiles] the config [permissions] table (extends chain),
   [user] the raw user [permissions] table for personal rules. *)
let credential_files_for_profile ~managed ~profiles ~user profile_id =
  let managed_credentials table =
    match T.get "credentials" table with
    | Some (T.Table _ as t) -> Some (decode_credential_permissions t)
    | _ -> None
  in
  match
    profile_ancestry profile_id (fun id _ ->
        Ok
          (match T.get id profiles with
          | Some (T.Table _ as profile) -> (
              match T.get "extends" profile with
              | Some (T.String parent) -> Some parent
              | _ -> None)
          | _ -> None))
  with
  | Error e -> Error e
  | Ok ancestry ->
      let managed_policy =
        ref
          (Option.value (managed_credentials managed)
             ~default:empty_credential_permissions)
      in
      let personal = ref empty_credential_permissions in
      List.iter
        (fun id ->
          (match T.get id managed with
          | Some (T.Table _ as profile) -> (
              match managed_credentials profile with
              | Some policy ->
                  managed_policy :=
                    constrain_credentials_with !managed_policy policy
              | None -> ())
          | _ -> ());
          match user with
          | Some user_table -> (
              match T.get_path [ id; "credentials" ] user_table with
              | Some (T.Table _ as entry) ->
                  let local = decode_credential_permissions entry in
                  personal :=
                    {
                      mask_files =
                        (match !personal.mask_files with
                        | Some _ -> !personal.mask_files
                        | None -> local.mask_files);
                      files =
                        (match local.files with
                        | Some files ->
                            Some
                              (Option.value !personal.files ~default:[]
                              @ files)
                        | None -> !personal.files);
                    }
              | _ -> ())
          | None -> ())
        ancestry;
      let settings =
        if !managed_policy.mask_files <> None then !managed_policy
        else !personal
      in
      if settings.mask_files <> Some true then Ok []
      else
        let rules = Option.value settings.files ~default:[] in
        if rules = [] then
          Error "file masking requires at least one credential file rule"
        else
          let normalized =
            List.map
              (fun file ->
                {
                  file with
                  url_prefixes =
                    List.sort_uniq String.compare file.url_prefixes;
                })
              rules
          in
          Ok (List.sort_uniq compare normalized)

(* constrain_credentials across requirements layers (stack.rs):
   fold each layer's shared + per-profile credential policy into the
   accumulated [permissions] table. *)
let constrain_credentials_layers layers =
  let shared = ref empty_credential_permissions in
  let shared_seen = ref false in
  let profiles = ref [] in
  List.iter
    (fun (_layer, value) ->
      match T.get "permissions" value with
      | Some (T.Table entries as permissions) ->
          (match T.get "credentials" permissions with
          | Some (T.Table _ as table) ->
              shared :=
                constrain_credentials_with !shared
                  (decode_credential_permissions table);
              shared_seen := true
          | _ -> ());
          List.iter
            (fun (name, profile) ->
              if
                not
                  (List.mem name
                     [ "filesystem"; "network"; "credentials" ])
              then
                match T.get "credentials" profile with
                | Some (T.Table _ as table) ->
                    let existing =
                      Option.value (List.assoc_opt name !profiles)
                        ~default:empty_credential_permissions
                    in
                    profiles :=
                      ( name,
                        constrain_credentials_with existing
                          (decode_credential_permissions table) )
                      :: List.filter (fun (n, _) -> n <> name) !profiles
                | _ -> ())
            entries
      | _ -> ())
    layers;
  (!shared_seen, !shared, !profiles)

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
      (* network composition + credential constraints + shared-table
         validation (requirements_layers/{network,permissions,stack}.rs) *)
      let layer_validation =
        List.fold_left
          (fun acc (layer, value) ->
            match acc with
            | Error _ as e -> e
            | Ok () -> (
                match validate_permissions_requirements value with
                | Ok () -> Ok ()
                | Error message ->
                    Error
                      (Parse_error
                         { layer_source = layer.source; message })))
          (Ok ()) layers
      in
      (match layer_validation with
      | Error e -> Error e
      | Ok () -> (
          match compose_network_requirements layers with
          | Error e -> Error e
          | Ok network ->
              let merged =
                match network with
                | None -> merged
                | Some (network, _source) ->
                    set_path merged [ "network" ]
                      (network_requirements_to_toml network)
              in
              let shared_seen, shared, profile_credentials =
                constrain_credentials_layers layers
              in
              let merged =
                if shared_seen then
                  set_path merged
                    [ "permissions"; "credentials" ]
                    (credential_permissions_to_toml shared)
                else merged
              in
              let merged =
                List.fold_left
                  (fun merged (name, credentials) ->
                    set_path merged
                      [ "permissions"; name; "credentials" ]
                      (credential_permissions_to_toml credentials))
                  merged profile_credentials
              in
              let source =
                composite_source
                  (List.rev (List.map (fun (l, _) -> l.source) layers))
              in
              match decode_requirements ~source merged with
              | Ok req ->
                  Ok (Some (apply_remote_sandbox_config req hostname))
              | Error message ->
                  Error (Composed_parse_error { message })))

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


(* Typed [network] view of composed requirements (the composed raw
   table carries the normalized network table at top level). *)
let network_requirements_of req =
  match T.get "network" req.raw with
  | None -> Ok None
  | Some table -> (
      match decode_network_requirements table with
      | Ok network -> Ok (Some network)
      | Error e -> Error e)

let credential_permissions_of req =
  match T.get_path [ "permissions"; "credentials" ] req.raw with
  | Some (T.Table _ as table) -> Some (decode_credential_permissions table)
  | _ -> None
