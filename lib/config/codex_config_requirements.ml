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
module Ty = Codex_config_toml_types

(* Rust str::trim strips the Unicode White_Space property, not
   just the ASCII whitespace OCaml String.trim knows (round 52:
   an NBSP-padded workspace id / announcement id kept its
   padding, and an NBSP-only workspace survived the non-empty
   filter).  Strict UTF-8 decoding via Codex_toml.utf8_decode_at:
   overlong / surrogate sequences are not code points and never
   trim.  Copy-style: this module precedes the tui / fingerprint
   modules that carry the same trim in dune order. *)
let rust_trim s =
  let n = String.length s in
  let is_ws cp =
    Codex_config_unicode.property_matches "White_Space" cp
  in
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
      | Some (width, cp) when !i + width = !stop && is_ws cp ->
          stop := !i;
          retreat ()
      | _ -> ()
  in
  if !stop > !start then retreat ();
  if !stop <= !start then "" else String.sub s !start (!stop - !start)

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

(* allow_any_from_default: T::default() arrives injected. *)
let constrained_allow_any_from_default default = constrained_allow_any default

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

(* ConstraintError::empty_field constructor. *)
let constraint_error_empty_field field_name = Empty_field { field_name }

(* From<ConstraintError> for io::Error: ErrorKind::InvalidInput,
   Display wording as the payload.  (feature_policy
   validate_requests wraps FeatureNotAllowed in InvalidData
   instead; that arm lives with the feature-policy module.) *)
let constraint_error_io_kind _ = "InvalidInput"

(* Clone: the value copies, validator and normalizer are shared
   (Arc), and a later add_validator on either copy replaces only
   that copy's validator.  The record copy gives exactly that:
   [current] and [validator] are per-record mutable fields. *)
let constrained_clone c =
  { current = c.current; validator = c.validator; normalizer = c.normalizer }

(* Derived Debug shows only the value field; PartialEq compares
   only the value, never the validator or normalizer. *)
let constrained_debug ~show c =
  Printf.sprintf "Constrained { value: %s }" (show c.current)

let constrained_eq eq a b = eq a.current b.current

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
    (* serde aliases: features = feature_requirements,
       network_proxy / experimental_network = network *)
    "features";
    "network_proxy";
    "experimental_network";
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
  (* per-field Sourced attribution (upstream ConfigRequirements
     fields carry the layer that set them; a composite [source]
     alone misattributes ConstraintErrors) *)
  field_sources : (string * requirement_source) list;
}

let field_source req field =
  Option.value (List.assoc_opt field req.field_sources) ~default:req.source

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
    field_sources = [];
  }

let string_list_of = function
  | Some (T.Array xs) ->
      Some
        (List.filter_map (function T.String s -> Some s | _ -> None) xs)
  | _ -> None

let decode_requirements ~source raw =
  match raw with
  | T.Table entries ->
      (* ConfigRequirementsToml has no deny_unknown_fields: unknown
         top-level keys are ignored by older clients upstream. *)
      let unknown = None in
      let _ = entries in
      let provider_auth_error =
        match T.get "model_providers" raw with
        | Some (T.Table providers) ->
            List.find_map
              (fun (_id, provider) ->
                match T.get "auth" provider with
                | Some (T.Table _ as auth) ->
                    if T.get "command" auth = None then
                      Some "missing field `command`"
                    else None
                | _ -> None)
              providers
        | _ -> None
      in
      (* validate_model_providers (config_toml.rs) on the composed
         definitions: reserved built-in IDs, aws placement, non-empty
         name, gcp credential_file.  Per-layer fragments are decoded
         without model_providers, so incomplete fragments still merge. *)
      let provider_error =
        match T.get "model_providers" raw with
        | Some (T.Table providers) ->
            List.find_map
              (fun (id, provider) ->
                let bedrock =
                  id = "amazon-bedrock" || id = "amazon-bedrock-runtime"
                in
                let fields =
                  match provider with T.Table f -> f | _ -> []
                in
                let has k = List.mem_assoc k fields in
                let name =
                  match List.assoc_opt "name" fields with
                  | Some (T.String n) -> n
                  | _ -> ""
                in
                if
                  id = "openai"
                  && List.exists (fun (k, _) -> k <> "model_catalog_url") fields
                  || List.mem id [ "ollama"; "lmstudio" ]
                then
                  Some
                    (Printf.sprintf
                       "model_providers contains reserved built-in provider \
                        IDs: `%s`. Built-in providers cannot be overridden. \
                        Rename your custom provider (for example, \
                        `openai-custom`)."
                       id)
                else if (not bedrock) && has "aws" then
                  Some
                    (Printf.sprintf
                       "model_providers.%s: provider aws is only supported \
                        for `amazon-bedrock` or `amazon-bedrock-runtime`"
                       id)
                else if
                  (not bedrock) && id <> "gcp" && id <> "openai"
                  && String.trim name = ""
                then
                  Some
                    (Printf.sprintf
                       "model_providers.%s: provider name must not be empty"
                       id)
                else if
                  id = "gcp"
                  &&
                  match List.assoc_opt "credential_file" fields with
                  | Some (T.String path) -> Filename.is_relative path
                  | Some _ -> true
                  | None -> false
                then
                  Some
                    "model_providers.gcp: provider credential_file must be \
                     an absolute path"
                else None)
              providers
        | _ -> None
      in
      let approval_policy_error =
        match T.get "allowed_approval_policies" raw with
        | Some (T.Array entries) ->
            List.find_map
              (function
                | T.String
                    ("untrusted" | "on-failure" | "on-request" | "never") ->
                    None
                | T.String other ->
                    Some
                      (Printf.sprintf
                         "unknown variant `%s`, expected one of \
                          `untrusted`, `on-failure`, `on-request`, \
                          `granular`, `never`"
                         other)
                | T.Table [ ("granular", _) ] -> None
                | T.Table [ (other, _) ] ->
                    Some
                      (Printf.sprintf
                         "unknown variant `%s`, expected one of \
                          `untrusted`, `on-failure`, `on-request`, \
                          `granular`, `never`"
                         other)
                | v ->
                    Some
                      (Printf.sprintf
                         "invalid type: %s, expected a string for \
                          `allowed_approval_policies`"
                         (T.unexpected v)))
              entries
        | _ -> None
      in
      (* Round 78: allowed_sandbox_modes / allowed_web_search_modes
         extraction was filter_map-silent (bogus, ill-typed and
         duplicated sightings dropped); scan in document order
         with the validator's wording instead. *)
      let mode_list_error =
        let allowed_of = function
          | "allowed_sandbox_modes" ->
              [ "read-only"; "workspace-write"; "danger-full-access";
                "external-sandbox" ]
          | _ -> [ "disabled"; "cached"; "indexed"; "live" ]
        in
        let rec go seen = function
          | [] -> None
          | (key, value) :: rest
            when key = "allowed_sandbox_modes"
                 || key = "allowed_web_search_modes" ->
              if List.mem key seen then
                Some
                  (Printf.sprintf "duplicate field `%s` in requirements.toml"
                     key)
              else
                let element_error =
                  match value with
                  | T.Array items ->
                      List.find_map
                        (function
                          | T.String v | T.Datetime (v, _) ->
                              if List.mem v (allowed_of key) then None
                              else
                                Some
                                  (Printf.sprintf
                                     "unknown variant `%s` for `%s`" v key)
                          | v ->
                              Some
                                (Printf.sprintf
                                   "invalid type: %s, expected a string for \
                                    `%s`"
                                   (T.unexpected v) key))
                        items
                  | v ->
                      Some
                        (Printf.sprintf
                           "invalid type: %s, expected a list of strings for \
                            `%s`"
                           (T.unexpected v) key)
                in
                (match element_error with
                | Some _ as e -> e
                | None -> go (key :: seen) rest)
          | _ :: rest -> go seen rest
        in
        go [] entries
      in
      (match
         ( unknown,
           provider_auth_error,
           provider_error,
           approval_policy_error,
           mode_list_error )
       with
      | Some (k, _), _, _, _, _ ->
          Error
            (Printf.sprintf "unknown field `%s` in requirements.toml" k)
      | None, Some message, _, _, _ -> Error message
      | None, None, Some message, _, _ -> Error message
      | None, None, None, Some message, _ -> Error message
      | None, None, None, None, Some message -> Error message
      | None, None, None, None, None ->
          let get k = T.get k raw in
          let bool_opt k =
            match get k with Some (T.Boolean b) -> Some b | _ -> None
          in
          let string_opt k =
            match get k with Some (T.String s) -> Some s | _ -> None
          in
          let feature_requirements =
            match
              match get "feature_requirements" with
              | Some _ as v -> v
              | None -> get "features"
            with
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
                (match get "allowed_sandbox_modes" with
                | Some (T.Array items) ->
                    Some
                      (List.filter_map
                         (function
                           | T.String v | T.Datetime (v, _) ->
                               sandbox_mode_requirement_of_string v
                           | _ -> None)
                         items)
                | _ -> None);
              allowed_web_search_modes =
                (match get "allowed_web_search_modes" with
                | Some (T.Array items) ->
                    Some
                      (List.filter_map
                         (function
                           | T.String v | T.Datetime (v, _) -> Some v
                           | _ -> None)
                         items)
                | _ -> None);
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
              field_sources =
                (match raw with
                 | T.Table entries ->
                     List.map (fun (k, _) -> (k, source)) entries
                 | _ -> []);
            })
  | v ->
      Error
        (Printf.sprintf "invalid type: %s, expected struct \
                         ConfigRequirementsToml" (T.unexpected v))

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
          |> List.map rust_trim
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
      (* application.storage projects onto desktop.* camelCase keys,
         preserving unrelated desktop settings (round 6) *)
      let entries =
        let storage =
          Option.bind (T.get "application" req.raw) (T.get "storage")
        in
        match storage with
        | Some (T.Table _ as storage) ->
            let desktop =
              match List.assoc_opt "desktop" entries with
              | Some (T.Table fields) -> fields
              | _ -> []
            in
            let desktop =
              List.fold_left
                (fun desktop (managed_key, desktop_key) ->
                  match T.get managed_key storage with
                  | Some value ->
                      (desktop_key, value)
                      :: List.filter (fun (k, _) -> k <> desktop_key) desktop
                  | None -> desktop)
                desktop
                [
                  ("default_project_parent", "defaultProjectParent");
                  ("projectless_workspace_root", "projectlessWorkspaceRoot");
                ]
            in
            if desktop = [] then entries
            else
              ("desktop", T.Table desktop)
              :: List.filter (fun (k, _) -> k <> "desktop") entries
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

(* RequirementsCompositionError -> CloudConfigBundleLoadError
   (stack.rs): parser messages can contain the submitted TOML,
   including credentials, so the cloud surface is redacted to the
   layer identity; -> io::Error is InvalidData with the full
   Display above. *)
let composition_error_cloud_message = function
  | Parse_error { layer_source; _ } ->
      Printf.sprintf "invalid cloud config bundle: invalid requirements in %s"
        (requirement_source_to_string layer_source)
  | Conflict_error { existing_source; incoming_source; _ } ->
      Printf.sprintf
        "invalid cloud config bundle: conflicting requirements from %s and %s"
        (requirement_source_to_string existing_source)
        (requirement_source_to_string incoming_source)
  | Composed_parse_error _ ->
      "invalid cloud config bundle: invalid requirements"

let composition_error_io_kind _ = "InvalidData"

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
    "NetworkHeaderInjectionToml { host: %s, methods: [%s], \
     path_prefixes: [%s], header_names: [%s] }"
    (T.rust_debug_string injection.host)
    (String.concat ", " (List.map T.rust_debug_string injection.methods))
    (String.concat ", "
       (List.map T.rust_debug_string injection.path_prefixes))
    (String.concat ", "
       (List.map (fun (name, _) -> T.rust_debug_string name)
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
           (T.unexpected value))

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
      (* NetworkMitmTomlUnchecked deny_unknown_fields: only
         version/hooks/actions may appear under a profile's
         network.mitm, in requirements as in config. *)
      let mitm_error =
        match permissions with
        | T.Table profiles ->
            List.find_map
              (fun (_profile, profile) ->
                match T.get_path [ "network"; "mitm" ] profile with
                | Some (T.Table entries) -> (
                    (* NetworkMitmHookToml also deny_unknown_fields *)
                    let hook_unknown =
                      match List.assoc_opt "hooks" entries with
                      | Some (T.Table hooks) ->
                          List.find_map
                            (fun (_name, hook) ->
                              match hook with
                              | T.Table fields -> (
                                  match
                                    List.find_opt
                                      (fun (k, _) ->
                                        not
                                          (List.mem k
                                             [
                                               "schemes";
                                               "ports";
                                               "host";
                                               "methods";
                                               "path_prefixes";
                                               "query";
                                               "headers";
                                               "body";
                                               "action";
                                             ]))
                                      fields
                                  with
                                  | Some (k, _) -> Some k
                                  | None -> None)
                              | _ -> None)
                            hooks
                      | _ -> None
                    in
                    match
                      ( List.find_opt
                          (fun (k, _) ->
                            not (List.mem k [ "version"; "hooks"; "actions" ]))
                          entries,
                        hook_unknown )
                    with
                    | Some (k, _), _ | None, Some k ->
                        Some (Printf.sprintf "unknown field `%s`" k)
                    | None, None -> None)
                | _ -> None)
              profiles
        | _ -> None
      in
      match (network_error, credentials_error, filesystem_error, mitm_error) with
      | Some e, _, _, _ | _, Some e, _, _ | _, _, Some e, _
      | _, _, _, Some e ->
          Error e
      | None, None, None, None -> Ok ())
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

(* ---------- requirements layer preparation + gateway expansion
   (requirements_layers/{layer,gateway,hooks}.rs, semantic round 5) ---------- *)

module Prov = Codex_config_model_provider

let table_remove_key key = function
  | T.Table entries -> T.Table (List.filter (fun (k, _) -> k <> key) entries)
  | other -> other

let table_set_key key value = function
  | T.Table entries ->
      T.Table ((key, value) :: List.filter (fun (k, _) -> k <> key) entries)
  | other -> other

let is_enterprise_source = function
  | Enterprise_managed _ -> true
  | _ -> false

let is_local_managed_source = function
  | System_requirements_toml _ | Mdm_managed_preferences _ -> true
  | _ -> false

(* ---------- gateway discovery config shapes
   (config/src/config_server.rs ConfigServer / ConfigServerOAuth /
   OAuthDiscoveryOverrides / ConfigServerResolution,
   config/src/cloud_config_bundle.rs BundleConfigServer,
   requirements_layers/gateway.rs GatewayRequirementsToml /
   GatewayAuth; semantic round 6) ---------- *)

(* OAuthDiscoveryOverrides: every field optional; scopes [None]
   discovers protected-resource scopes, [Some []] opts out. *)
type gateway_discovery_overrides = {
  client_id : string option;
  scopes : string list option;
  resource : string option;
  redirect_port : int option;
  device_authorization_url : string option;
}

(* ConfigServerOAuth (untagged): explicit endpoints, or neither
   endpoint for discovery. *)
type gateway_configured_oauth =
  | Gateway_explicit_oauth of Prov.oauth_session_config
  | Gateway_discover_oauth of gateway_discovery_overrides

(* ConfigServer: the enrolled server as configured. *)
type gateway_configured_server = {
  base_url : string;
  oauth : gateway_configured_oauth option;
}

(* ConfigServerResolution, config side: the configured server the
   discovery ran for, plus the explicit OAuth it resolved to
   ([None] for anonymous configuration).  The proxy-policy fields
   of the upstream record live with the cloud-config resolution
   in Codex_config_cloud_bundle_delivery, which converts into this shape. *)
type gateway_discovery_resolution = {
  configured : gateway_configured_server;
  resolved_oauth : Prov.oauth_session_config option;
}

(* BundleConfigServer: a configured server whose discovery has
   not run, or a completed resolution kept with its policy. *)
type bundle_config_server =
  | Bundle_configured of gateway_configured_server
  | Bundle_resolved of gateway_discovery_resolution

let bundle_config_server_configured = function
  | Bundle_configured server -> server
  | Bundle_resolved resolution -> resolution.configured

let bundle_config_server_resolution = function
  | Bundle_configured _ -> None
  | Bundle_resolved resolution -> Some resolution

let config_server_oauth_expecting =
  "OAuth settings with both authorization_url and token_url (and \
   client_id), or neither endpoint for discovery"

(* Parse a ConfigServerOAuth table (config_server.oauth, or
   gateway.auth minus its delivery field).  Untagged-union
   semantics: the explicit variant (OAuthSessionConfig, no
   deny_unknown_fields, credentials_store serde-skipped) wins
   whenever authorization_url, token_url and client_id are all
   strings and the remaining known fields are well-typed,
   ignoring any other keys; otherwise the discovery variant
   (OAuthDiscoveryOverrides, deny_unknown_fields) wins when
   neither endpoint is present and every key is a known override
   (plus [extra_keys], gateway.auth's delivery).  Anything else
   -- one endpoint only, endpoints without client_id, a typo'd
   override key such as client_di, a mistyped scopes list or an
   out-of-u16-range redirect_port -- is the untagged expecting
   error. *)
let parse_configured_oauth ~extra_keys table =
  let entries =
    match table with T.Table entries -> entries | _ -> []
  in
  let str key =
    match T.get key table with
    | None -> Ok None
    | Some (T.String s) -> Ok (Some s)
    | Some _ -> Error ()
  in
  let scopes =
    match T.get "scopes" table with
    | None -> Ok None
    | Some (T.Array xs) ->
        if List.for_all (function T.String _ -> true | _ -> false) xs
        then
          Ok
            (Some
               (List.filter_map
                  (function T.String s -> Some s | _ -> None)
                  xs))
        else Error ()
    | Some _ -> Error ()
  in
  let redirect_port =
    match T.get "redirect_port" table with
    | None -> Ok None
    | Some (T.Integer i) when i >= 0L && i <= 65535L ->
        Ok (Some (Int64.to_int i))
    | Some _ -> Error ()
  in
  match
    ( str "authorization_url",
      str "token_url",
      str "client_id",
      str "device_authorization_url",
      str "resource",
      scopes,
      redirect_port )
  with
  | ( Ok authorization_url,
      Ok token_url,
      Ok client_id,
      Ok device_authorization_url,
      Ok resource,
      Ok scopes,
      Ok redirect_port ) -> (
      match (authorization_url, token_url, client_id) with
      | Some authorization_url, Some token_url, Some client_id ->
          Ok
            (Gateway_explicit_oauth
               {
                 Prov.authorization_url;
                 token_url;
                 device_authorization_url;
                 client_id;
                 resource;
                 scopes = Option.value scopes ~default:[];
                 redirect_port;
                 credentials_store = Prov.Keyring;
               })
      | None, None, _ ->
          let known =
            extra_keys
            @ [
                "client_id";
                "scopes";
                "resource";
                "redirect_port";
                "device_authorization_url";
              ]
          in
          if List.exists (fun (k, _) -> not (List.mem k known)) entries
          then Error config_server_oauth_expecting
          else
            Ok
              (Gateway_discover_oauth
                 {
                   client_id;
                   scopes;
                   resource;
                   redirect_port;
                   device_authorization_url;
                 })
      | _ -> Error config_server_oauth_expecting)
  | _ -> Error config_server_oauth_expecting

(* ConfigServer::validated_base_url over a parsed server:
   base_url through validate_endpoint_url (loopback HTTP allowed
   there, query rejected, normalized URL returned), OAuth
   endpoints HTTPS-only, client_id non-blank and redirect_port
   nonzero when specified.  Wording verbatim; the gateway path
   renames config_server -> gateway in the message. *)
let validated_configured_base_url server =
  let validate_https_url value =
    match Prov.validate_endpoint_url value "config_server" with
    | Ok url when url.Prov.scheme = "https" -> Ok ()
    | _ ->
        Error "config_server URLs must use HTTPS without userinfo or fragments"
  in
  match Prov.validate_endpoint_url server.base_url "config_server" with
  | Error e -> Error e
  | Ok endpoint ->
      if endpoint.Prov.query <> None then
        Error "config_server.base_url must not contain a query"
      else
        let ( let* ) = Result.bind in
        let oauth_check =
          match server.oauth with
          | None -> Ok ()
          | Some (Gateway_explicit_oauth oauth) ->
              let* () = validate_https_url oauth.Prov.authorization_url in
              let* () = validate_https_url oauth.Prov.token_url in
              let* () =
                match oauth.Prov.device_authorization_url with
                | None -> Ok ()
                | Some url -> validate_https_url url
              in
              if
                String.trim oauth.Prov.client_id = ""
                || oauth.Prov.redirect_port = Some 0
              then
                Error
                  "config_server OAuth requires a client ID and a nonzero \
                   redirect port when specified"
              else Ok ()
          | Some (Gateway_discover_oauth overrides) ->
              let* () =
                match overrides.device_authorization_url with
                | None -> Ok ()
                | Some url -> validate_https_url url
              in
              if
                (match overrides.client_id with
                | Some id -> String.trim id = ""
                | None -> false)
                || overrides.redirect_port = Some 0
              then
                Error
                  "config_server OAuth requires a client ID and a nonzero \
                   redirect port when specified"
              else Ok ()
        in
        (match oauth_check with
        | Error e -> Error e
        | Ok () -> Ok (Prov.endpoint_url_to_string endpoint))

(* Parse + validate a [config_server] table as the typed
   per-layer deserialize upstream does (ConfigServerInput
   deny_unknown_fields, then TryFrom validated_base_url), so an
   invalid enrollment fails its own layer even when a
   higher-priority layer would replace it. *)
let parse_config_server_table table =
  let ( let* ) = Result.bind in
  let* entries =
    match table with
    | T.Table entries -> Ok entries
    | v ->
        Error
          (Printf.sprintf "invalid type: %s, expected struct ConfigServer"
             (T.unexpected v))
  in
  let* () =
    match
      List.find_opt
        (fun (k, _) -> not (List.mem k [ "base_url"; "oauth" ]))
        entries
    with
    | Some (k, _) ->
        Error
          (Printf.sprintf
             "unknown field `%s`, expected `base_url` or `oauth`" k)
    | None -> Ok ()
  in
  let* base_url =
    match T.get "base_url" table with
    | Some (T.String s) -> Ok (Some s)
    | Some v ->
        Error
          (Printf.sprintf
             "invalid type: %s, expected a string for key `base_url`"
             (T.unexpected v))
    | None -> Ok None
  in
  let* oauth =
    match T.get "oauth" table with
    | None -> Ok None
    | Some (T.Table _ as oauth_table) ->
        Result.map Option.some
          (parse_configured_oauth ~extra_keys:[] oauth_table)
    | Some v ->
        Error
          (Printf.sprintf "invalid type: %s, expected %s" (T.unexpected v)
             config_server_oauth_expecting)
  in
  let* base_url =
    match base_url with
    | Some s -> Ok s
    | None -> Error "missing field `base_url`"
  in
  let server = { base_url; oauth } in
  let* _normalized = validated_configured_base_url server in
  Ok server

let local_only_auth_requirements =
  [
    "allowed_login_methods";
    "allowed_chatgpt_workspaces";
    "cli_auth_credentials_store";
    "chatgpt_base_url";
  ]

(* AbsolutePathBuf resolution against a layer base (POSIX host):
   "~"/"~/" expand against $HOME, relative paths join the base,
   "." / ".." normalize lexically without crossing the root. *)
let resolve_requirements_path ~base_dir path =
  let home = Sys.getenv_opt "HOME" in
  let expanded =
    match home with
    | Some home when path = "~" -> home
    | Some home
      when String.length path > 1 && path.[0] = '~' && path.[1] = '/' ->
        let rest = String.sub path 2 (String.length path - 2) in
        let rec strip s =
          if s <> "" && s.[0] = '/' then
            strip (String.sub s 1 (String.length s - 1))
          else s
        in
        let rest = strip rest in
        if rest = "" then home else home ^ "/" ^ rest
    | _ -> path
  in
  let joined =
    if expanded <> "" && expanded.[0] = '/' then expanded
    else
      match base_dir with
      | Some base -> base ^ "/" ^ expanded
      | None -> expanded
  in
  if joined = "" || joined.[0] <> '/' then joined
  else
    let segments =
      List.fold_left
        (fun acc segment ->
          match segment with
          | "" | "." -> acc
          | ".." -> (
              match List.rev acc with [] -> [] | _ :: rest -> List.rev rest)
          | name -> acc @ [ name ])
        [] (String.split_on_char '/' joined)
    in
    "/" ^ String.concat "/" segments

(* Rust {:?} for a string (round 38: delegate to the shared
   spelling in Codex_toml -- grapheme-extend and C1 controls
   escape as \u{..}; the byte-wise copy kept both verbatim). *)
let rust_debug_string = T.rust_debug_string

let unsupported_config_path path =
  Printf.sprintf "unsupported configuration path %s using POSIX path syntax"
    (rust_debug_string path)

let home_relative path =
  path = "~"
  || (String.length path > 1 && path.[0] = '~' && path.[1] = '/')

(* PathUri::resolve_config_path_uri under POSIX facts
   (utils/path-uri config_path.rs + path_context::resolve):
   validate_config_path_text rejects NUL; home-relative inputs
   require a home, other relative inputs require a base; the
   resolved spelling is lexically normalized.  Errors are the
   LegacyAppPathStringError Display wordings verbatim. *)
let resolve_config_path ~base_dir path =
  if String.contains path '\x00' then Error (unsupported_config_path path)
  else if home_relative path then
    match Sys.getenv_opt "HOME" with
    | None | Some "" ->
        Error
          (Printf.sprintf
             "cannot resolve home-relative path `%s` without an executor \
              home"
             path)
    | Some _ -> Ok (resolve_requirements_path ~base_dir path)
  else if path <> "" && path.[0] = '/' then
    Ok (resolve_requirements_path ~base_dir path)
  else
    match base_dir with
    | None ->
        Error
          (Printf.sprintf
             "path `%s` is not absolute using POSIX path syntax" path)
    | Some _ -> Ok (resolve_requirements_path ~base_dir path)

(* validate_glob_directory: a literal directory inserted into a
   glob must carry no glob metacharacters (star, question mark,
   brackets, braces); POSIX backslashes would escape the
   following pattern character. *)
let validate_glob_directory path =
  if
    String.exists
      (fun c ->
        c = '*' || c = '?' || c = '[' || c = ']' || c = '{' || c = '}'
        || c = '\\')
      path
  then Error (unsupported_config_path path)
  else Ok ()

let is_deny_read_glob_metacharacter = function
  | '*' | '?' | '[' -> true
  | _ -> false

(* split_glob_pattern (config_requirements.rs, POSIX separators):
   the literal directory prefix before the first glob segment. *)
let split_deny_read_glob pattern =
  let n = String.length pattern in
  let rec first_glob i =
    if i >= n then None
    else if is_deny_read_glob_metacharacter pattern.[i] then Some i
    else first_glob (i + 1)
  in
  match first_glob 0 with
  | None -> ("", pattern)
  | Some glob_index -> (
      let rec last_sep i =
        if i < 0 then None
        else if pattern.[i] = '/' then Some i
        else last_sep (i - 1)
      in
      match last_sep (glob_index - 1) with
      | Some 0 -> ("/", String.sub pattern 1 (n - 1))
      | Some index ->
          ( String.sub pattern 0 index,
            String.sub pattern (index + 1) (n - index - 1) )
      | None -> ("", pattern))

(* FilesystemDenyReadPattern::from_input (POSIX convention):
   literal patterns resolve and must be glob-directory-clean
   (metacharacters introduced by base/home facts reject, as do
   ] { } and backslashes in the literal itself); glob patterns
   resolve only their literal directory prefix, which must be
   glob-directory-clean before the suffix is appended verbatim. *)
let deny_read_from_input ~base_dir pattern =
  let ( let* ) = Result.bind in
  if String.contains pattern '\x00' then
    Error (unsupported_config_path pattern)
  else if not (String.exists is_deny_read_glob_metacharacter pattern) then
    let* resolved = resolve_config_path ~base_dir pattern in
    let* () = validate_glob_directory resolved in
    Ok resolved
  else
    let directory_prefix, suffix = split_deny_read_glob pattern in
    let* normalized_prefix =
      if directory_prefix = "" then resolve_config_path ~base_dir "."
      else resolve_config_path ~base_dir directory_prefix
    in
    let* () = validate_glob_directory normalized_prefix in
    let normalized =
      if suffix = "" then normalized_prefix
      else if normalized_prefix = "/" then "/" ^ suffix
      else normalized_prefix ^ "/" ^ suffix
    in
    if String.contains normalized '\x00' then
      Error (unsupported_config_path normalized)
    else Ok normalized

(* Fact-independent deny_read text check for the typed validator:
   NUL anywhere, and glob-directory violations in an absolute
   literal / absolute glob prefix, reject exactly as from_input
   would; relative spellings resolve against layer facts in the
   composer, so they are not judged here. *)
let deny_read_text_error pattern =
  if String.contains pattern '\x00' then
    Some (unsupported_config_path pattern)
  else if pattern = "" || pattern.[0] <> '/' then None
  else if not (String.exists is_deny_read_glob_metacharacter pattern) then
    let resolved = resolve_requirements_path ~base_dir:None pattern in
    (match validate_glob_directory resolved with
     | Error message -> Some message
     | Ok () -> None)
  else
    let directory_prefix, _suffix = split_deny_read_glob pattern in
    let resolved =
      resolve_requirements_path ~base_dir:None directory_prefix
    in
    (match validate_glob_directory resolved with
     | Error message -> Some message
     | Ok () -> None)

(* ComposableRequirementsLayer::from_entry guards, in upstream
   order, plus strip_cloud_auth_requirements, provider auth.cwd
   resolution, resolved-path materialization and the
   feature_requirements -> features alias rename. *)

(* Per-layer typed deserialize for [application] and
   [in_app_browser] (application_requirements.rs /
   in_app_browser_requirements.rs): an invalid layer is rejected
   even when a higher layer overrides it.  Application network
   normalization (enabled defaults true, domain keys lowercase
   with one trailing dot stripped) happens at deserialize time,
   so composition merges normalized tables. *)
let normalize_application_domain domain =
  let d = String.lowercase_ascii domain in
  if d <> "" && d.[String.length d - 1] = '.' then
    String.sub d 0 (String.length d - 1)
  else d

let validate_and_normalize_application_layer value =
  let entries_of = function T.Table entries -> entries | _ -> [] in
  let unknown_fields context allowed v =
    match
      List.find_opt (fun (k, _) -> not (List.mem k allowed)) (entries_of v)
    with
    | Some (k, _) ->
        Error (Printf.sprintf "unknown field `%s` in %s" k context)
    | None -> Ok ()
  in
  let ( let* ) = Result.bind in
  let validate_network network =
    let* () =
      unknown_fields "application.network" [ "enabled"; "domains" ] network
    in
    let* () =
      match T.get "enabled" network with
      | None | Some (T.Boolean _) -> Ok ()
      | Some v ->
          Error
            (Printf.sprintf
               "invalid type: %s, expected a boolean for \
                `application.network.enabled`"
               (T.unexpected v))
    in
    match T.get "domains" network with
    | None -> Ok network
    | Some domains ->
        let seen = ref [] in
        let* normalized =
          List.fold_left
            (fun acc (domain, permission) ->
              let* acc = acc in
              let normalized = normalize_application_domain domain in
              let label_ok label =
                label <> "" && String.length label <= 63
                && label.[0] <> '-'
                && label.[String.length label - 1] <> '-'
                && String.for_all
                     (fun c ->
                       (c >= 'a' && c <= 'z')
                       || (c >= '0' && c <= '9')
                       || c = '-')
                     label
              in
              if
                String.length normalized > 253
                || not
                     (List.for_all label_ok
                        (String.split_on_char '.' normalized))
              then
                Error
                  "application.network.domains requires exact ASCII \
                   domain names without URLs, ports, or wildcards"
              else if List.mem normalized !seen then
                Error
                  (Printf.sprintf
                     "duplicate application.network domain after \
                      normalization: %s"
                     (T.rust_debug_string domain))
              else (
                seen := normalized :: !seen;
                match permission with
                | T.String ("allow" | "deny") ->
                    Ok (acc @ [ (normalized, permission) ])
                | T.String v ->
                    Error
                      (Printf.sprintf
                         "unknown variant `%s` for \
                          `application.network.domains.%s`, expected \
                          `allow` or `deny`"
                         v domain)
                | v ->
                    Error
                      (Printf.sprintf
                         "invalid type: %s, expected a string for \
                          `application.network.domains.%s`"
                         (T.unexpected v) domain)))
            (Ok []) (entries_of domains)
        in
        (* enabled defaults true only after layer merging: a
           higher layer without enabled must not override a lower
           explicit false *)
        Ok (table_set_key "domains" (T.Table normalized) network)
  in
  let* value =
    match T.get "application" value with
    | None -> Ok value
    | Some application ->
        let* () =
          unknown_fields "application" [ "network"; "storage" ] application
        in
        let* application =
          match T.get "network" application with
          | None -> Ok application
          | Some network ->
              let* network = validate_network network in
              Ok (table_set_key "network" network application)
        in
        let* () =
          match T.get "storage" application with
          | None -> Ok ()
          | Some storage ->
              let* () =
                unknown_fields "application.storage"
                  [ "default_project_parent"; "projectless_workspace_root" ]
                  storage
              in
              List.fold_left
                (fun acc (key, path) ->
                  let* () = acc in
                  match path with
                  | T.String s when s <> "" && s.[0] = '/' -> Ok ()
                  | T.String _ ->
                      Error
                        (Printf.sprintf
                           "application.storage.%s must be an absolute path"
                           key)
                  | v ->
                      Error
                        (Printf.sprintf
                           "invalid type: %s, expected a string for \
                            `application.storage.%s`"
                           (T.unexpected v) key))
                (Ok ()) (entries_of storage)
        in
        Ok (table_set_key "application" application value)
  in
  match T.get "in_app_browser" value with
  | None -> Ok value
  | Some in_app ->
      let* () =
        unknown_fields "in_app_browser"
          [ "allow_external_browser_settings_import" ] in_app
      in
      (match T.get "allow_external_browser_settings_import" in_app with
      | None | Some (T.Boolean _) -> Ok value
      | Some v ->
          Error
            (Printf.sprintf
               "invalid type: %s, expected a boolean for \
                `in_app_browser.allow_external_browser_settings_import`"
               (T.unexpected v)))


(* Typed ConfigRequirementsToml validation, moved here from
   Codex_config_requirements_typed_surface (round 19) so the
   per-layer deserialize in compose_requirements
   (parse_layer_requirements, layer.rs) runs the full serde
   field validation instead of silently defaulting ill-typed
   fields.  Announcement limits/char counting transcribed from
   workspace_announcements.rs via Codex_config_tui. *)
let max_announcement_message_chars = 500
let max_announcement_label_chars = 100

let announcement_char_count s =
  let rec go i acc =
    if i >= String.length s then acc
    else if Char.code s.[i] land 0xc0 <> 0x80 then go (i + 1) (acc + 1)
    else go (i + 1) acc
  in
  go 0 0

let entries_of = function T.Table entries -> entries | _ -> []
let get key value = T.get key value
let is_table = function T.Table _ -> true | _ -> false

let string_of_value = function T.String s -> Some s | _ -> None
let bool_of_value = function T.Boolean b -> Some b | _ -> None

let string_list_of_value = function
  | T.Array xs ->
      if List.for_all (function T.String _ -> true | _ -> false) xs then
        Some (List.filter_map string_of_value xs)
      else None
  | _ -> None

let blank s = rust_trim s = ""

(* Canonical field names; serde aliases: features = feature_requirements,
   network_proxy / experimental_network = network. *)
let canonical_field = function
  | "features" -> "feature_requirements"
  | "network_proxy" | "experimental_network" -> "network"
  | other -> other

let requirements_fields =
  config_requirements_toml_fields
  @ [ "features"; "network_proxy"; "experimental_network" ]

let bool_fields =
  [
    "unsafe_enforce_sqlite_journal_mode";
    "check_for_update_on_startup";
    "allow_login_shell";
    "allow_managed_hooks_only";
    "allow_browser_and_computer_use";
    "allow_appshots";
    "allow_local";
    "allow_remote_control";
  ]

let string_fields =
  [
    "chatgpt_base_url";
    "sqlite_home";
    "log_dir";
    "model_catalog_json";
    "model_provider";
    "default_permissions";
    "additional_developer_instructions";
    "guardian_policy_config";
    "guardian_extra_policy";
  ]

let string_list_fields =
  [
    "allowed_chatgpt_workspaces";
    "allowed_model_providers";
  ]

let approvals_reviewers = [ "user"; "auto_review"; "guardian_subagent" ]
let sandbox_modes =
  [ "read-only"; "workspace-write"; "danger-full-access"; "external-sandbox" ]

let web_search_modes = [ "disabled"; "cached"; "indexed"; "live" ]
let windows_implementations = [ "elevated"; "unelevated" ]
let allow_deny = [ "allow"; "deny" ]

let err fmt = Printf.ksprintf (fun s -> Error s) fmt

(* Round 36: requirements-validator field errors spell the serde
   Unexpected value (rounds 33-35 did the config TOML/JSON sides);
   the "for `path`" suffix is the convention those rounds kept.
   A string-list field reports its first non-string element, as
   serde's Vec<String> does, not the whole sequence. *)
let invalid_type value expected path =
  err "invalid type: %s, expected %s for `%s`" (T.unexpected value)
    expected path

let string_list_error path = function
  | T.Array items -> (
      match
        List.find_opt
          (function T.String _ -> false | _ -> true)
          items
      with
      | Some bad -> invalid_type bad "a string" path
      | None -> invalid_type (T.Array items) "a list of strings" path)
  | value -> invalid_type value "a list of strings" path

(* serde-style unknown-variant diagnostic: the offending value and
   the expected variants, not just the field name.  Non-string
   values are a type error, as serde reports them. *)
(* Round 78: a TOML datetime deserializes as its string
   spelling, so it is an unknown variant, not an invalid type. *)
let unknown_variant context expected = function
  | T.String v | T.Datetime (v, _) ->
      err "unknown variant `%s` for `%s`, expected %s" v context expected
  | v -> invalid_type v "a string" context

let validate_bool_field context value key =
  match get key value with
  | None | Some (T.Boolean _) -> Ok ()
  | Some v -> invalid_type v "a boolean" (context ^ "." ^ key)

let validate_string_field context value key =
  match get key value with
  | None | Some (T.String _) -> Ok ()
  | Some v -> invalid_type v "a string" (context ^ "." ^ key)

let validate_string_list_field context value key =
  match get key value with
  | None -> Ok ()
  | Some v -> (
      match string_list_of_value v with
      | Some _ -> Ok ()
      | None -> string_list_error (context ^ "." ^ key) v)

(* Round 78: serde Vec<enum> decodes in element order, so an
   early bogus variant beats a later non-string element (the
   string-list pre-scan reported the non-string first), and a
   datetime element is an unknown variant by its spelling. *)
let validate_enum_list field allowed value =
  match value with
  | T.Array items ->
      List.fold_left
        (fun acc item ->
          Result.bind acc (fun () ->
          match item with
          | T.String v | T.Datetime (v, _) ->
              if List.mem v allowed then Ok ()
              else err "unknown variant `%s` for `%s`" v field
          | v -> invalid_type v "a string" field))
        (Ok ()) items
  | _ -> string_list_error field value

let ( let* ) = Result.bind

(* Round 27: serde derive processes map entries in document order
   (toml preserve_order upstream), so the first ill-typed present
   field in the document is the reported error, and a
   deny_unknown_fields unknown key errors at its own position --
   neither wins unconditionally.  Validators below register one
   check per field and run them in entry order; missing-required
   and post-deserialize semantic checks stay in the tail, as
   upstream.  Flattened fields are the exception: serde buffers
   them and processes them after the direct fields, so flatten
   carriers run two passes (see validate_hooks_requirements). *)
let entry_position value key =
  let rec go index = function
    | [] -> max_int
    | (k, _) :: _ when k = key -> index
    | _ :: rest -> go (index + 1) rest
  in
  go 0 (entries_of value)

(* Round 78: [duplicate_in] opts a struct site into serde's
   duplicate-field error for its registered fields: the second
   sighting errors at its own document position, before its
   value decodes and after earlier fields have checked (the
   get-based checks alone were first-wins silent).  Sites that
   do not opt in keep their existing behaviour. *)
let validate_fields_in_document_order ?unknown ?duplicate_in value checks =
  let checks =
    match unknown with
    | None -> checks
    | Some (allowed, unknown_error) -> (
        match
          List.find_opt
            (fun (k, _) -> not (List.mem k allowed))
            (entries_of value)
        with
        | None -> checks
        | Some (k, _) -> (k, fun () -> unknown_error k) :: checks)
  in
  let present =
    List.filter (fun (key, _) -> get key value <> None) checks
    |> List.map (fun (key, check) -> (entry_position value key, check))
  in
  let duplicates =
    match duplicate_in with
    | None -> []
    | Some context ->
        List.filter_map
          (fun (key, _) ->
            let positions =
              List.filter_map
                (fun (index, (k, _)) -> if k = key then Some index else None)
                (List.mapi (fun index entry -> (index, entry)) (entries_of value))
            in
            match positions with
            | _ :: second :: _ ->
                Some
                  ( second,
                    fun () ->
                      err "duplicate field `%s` in %s" key context )
            | _ -> None)
          checks
  in
  let ordered =
    List.stable_sort
      (fun (a, _) (b, _) -> compare a b)
      (present @ duplicates)
  in
  List.fold_left
    (fun acc (_, check) ->
      let* () = acc in
      check ())
    (Ok ()) ordered

(* Serde struct fields typed as tables reject scalars; entries_of
   alone would silently treat them as empty tables. *)
let require_table context = function
  | T.Table _ -> Ok ()
  | v -> invalid_type v "a table" context

let validate_enum_field context allowed = function
  | (T.String v | T.Datetime (v, _)) when List.mem v allowed -> Ok ()
  | v ->
      unknown_variant context
        (String.concat ", " (List.map (fun a -> "`" ^ a ^ "`") allowed))
        v

(* workspace_announcements.rs deserialize: the whole
   Vec<WorkspaceAnnouncementToml> deserializes first (structural
   errors in document order, missing id before missing message),
   and only then does the nonblank/unique/length validation loop
   run in index order (round 52: the interleaved version reported
   an early entry's blank id ahead of a later entry's type error,
   and a blank message ahead of a mistyped title).  Unknown keys
   are ignored by serde here (visible only to strict-config). *)
let validate_workspace_announcements value =
  match value with
  | T.Array items ->
      let structural index item =
        if not (is_table item) then
          err
            "workspace_announcements[%d] must be a table with id and \
             message"
            index
        else
          let rec fields = function
            | [] -> Ok ()
            | (key, v) :: rest ->
                if
                  List.mem key
                    [ "id"; "message"; "title"; "button_label" ]
                  && string_of_value v = None
                then
                  err "workspace_announcements[%d].%s must be a string"
                    index key
                else fields rest
          in
          let* () = fields (entries_of item) in
          if get "id" item = None then
            err "workspace_announcements[%d].id must be a string" index
          else if get "message" item = None then
            err "workspace_announcements[%d].message must be a string"
              index
          else Ok ()
      in
      let rec phase1 index = function
        | [] -> Ok ()
        | item :: rest ->
            let* () = structural index item in
            phase1 (index + 1) rest
      in
      let* () = phase1 0 items in
      let rec go index ids = function
        | [] -> Ok ()
        | item :: rest ->
            let id =
              Option.value
                (Option.bind (get "id" item) string_of_value)
                ~default:""
            in
            let message =
              Option.value
                (Option.bind (get "message" item) string_of_value)
                ~default:""
            in
            if blank id || List.mem id ids then
              err
                "workspace_announcements[%d].id must be nonblank and \
                 unique"
                index
            else
              let check_label field max_chars text =
                match text with
                | None -> Ok ()
                | Some text ->
                    if
                      blank text
                      || announcement_char_count text > max_chars
                    then
                      err
                        "workspace_announcements[%d].%s must be \
                         nonblank and at most %d characters"
                        index field max_chars
                    else Ok ()
              in
              let label field =
                Option.bind (get field item) string_of_value
              in
              let* () =
                check_label "message" max_announcement_message_chars
                  (Some message)
              in
              let* () =
                check_label "title" max_announcement_label_chars
                  (label "title")
              in
              let* () =
                check_label "button_label" max_announcement_label_chars
                  (label "button_label")
              in
              go (index + 1) (id :: ids) rest
      in
      go 0 [] items
  | v -> invalid_type v "a list" "workspace_announcements"

let validate_remote_sandbox_config value =
  match value with
  | T.Array items ->
      List.fold_left
        (fun acc item ->
          let* () = acc in
          let* () =
            validate_fields_in_document_order item
              [
                ( "hostname_patterns",
                  fun () ->
                    match get "hostname_patterns" item with
                    | Some (T.String _ as v) ->
                        err "invalid type: %s, expected a sequence for \
                             `hostname_patterns`"
                          (T.unexpected v)
                    | Some patterns -> (
                        match string_list_of_value patterns with
                        | None ->
                            string_list_error "hostname_patterns" patterns
                        | Some _ -> Ok ())
                    | None -> Ok () );
                ( "allowed_sandbox_modes",
                  fun () ->
                    match get "allowed_sandbox_modes" item with
                    | None -> Ok ()
                    | Some modes ->
                        validate_enum_list "allowed_sandbox_modes"
                          sandbox_modes modes );
              ]
          in
          if get "hostname_patterns" item = None then
            err "missing field `hostname_patterns` in remote_sandbox_config"
          else if get "allowed_sandbox_modes" item = None then
            err "missing field `allowed_sandbox_modes` in \
                 remote_sandbox_config"
          else Ok ())
        (Ok ()) items
  | v -> invalid_type v "a list" "remote_sandbox_config"

let validate_application_network value =
  let* () = require_table "application.network" value in
  (* Custom Deserialize upstream: the raw struct (deny_unknown,
     enabled, domains permission values) deserializes in document
     order first; domain-name validity / duplicate-after-
     normalization then run over the BTreeMap, i.e. sorted by the
     original domain spelling, not document order. *)
  let* () =
    validate_fields_in_document_order
      ~unknown:
        ( [ "enabled"; "domains" ],
          fun k -> err "unknown field `%s` in application.network" k )
      value
      [
        ( "enabled",
          fun () ->
            match get "enabled" value with
            | None | Some (T.Boolean _) -> Ok ()
            | Some v ->
                invalid_type v "a boolean" "application.network.enabled" );
        ( "domains",
          fun () ->
            match get "domains" value with
            | None -> Ok ()
            | Some domains ->
                let* () = require_table "application.network.domains" domains in
                List.fold_left
                  (fun acc (domain, permission) ->
                    let* () = acc in
                    match permission with
                    | T.String ("allow" | "deny") -> Ok ()
                    | v ->
                        unknown_variant
                          ("application.network.domains." ^ domain)
                          "`allow` or `deny`" v)
                  (Ok ()) (entries_of domains) );
      ]
  in
  match get "domains" value with
  | None -> Ok ()
  | Some domains ->
      let seen = ref [] in
      let sorted =
        List.stable_sort
          (fun (a, _) (b, _) -> String.compare a b)
          (entries_of domains)
      in
      List.fold_left
        (fun acc (domain, _permission) ->
          let* () = acc in
          let normalized =
            let d = String.lowercase_ascii domain in
            if d <> "" && d.[String.length d - 1] = '.' then
              String.sub d 0 (String.length d - 1)
            else d
          in
          let label_ok label =
            label <> "" && String.length label <= 63
            && label.[0] <> '-'
            && label.[String.length label - 1] <> '-'
            && String.for_all
                 (fun c ->
                   (c >= 'a' && c <= 'z')
                   || (c >= '0' && c <= '9')
                   || c = '-')
                 label
          in
          if
            String.length normalized > 253
            || not
                 (List.for_all label_ok
                    (String.split_on_char '.' normalized))
          then
            err
              "application.network.domains requires exact ASCII domain \
               names without URLs, ports, or wildcards"
          else if List.mem normalized !seen then
            err
              "duplicate application.network domain after normalization: %s"
              (T.rust_debug_string domain)
          else (
            seen := normalized :: !seen;
            Ok ()))
        (Ok ()) sorted

let validate_application value =
  let* () = require_table "application" value in
  validate_fields_in_document_order
    ~unknown:
      ([ "network"; "storage" ], fun k -> err "unknown field `%s` in application" k)
    value
    [
      ( "network",
        fun () ->
          match get "network" value with
          | None -> Ok ()
          | Some network -> validate_application_network network );
      ( "storage",
        fun () ->
          match get "storage" value with
          | None -> Ok ()
          | Some storage ->
              let* () = require_table "application.storage" storage in
              validate_fields_in_document_order
                ~unknown:
                  ( [ "default_project_parent"; "projectless_workspace_root" ],
                    fun k ->
                      err "unknown field `%s` in application.storage" k )
                storage
                (List.map
                   (fun key ->
                     ( key,
                       fun () ->
                         match get key storage with
                         | Some (T.String s) when s <> "" && s.[0] = '/' ->
                             Ok ()
                         | Some (T.String _) ->
                             err
                               "application.storage.%s must be an absolute \
                                path"
                               key
                         | Some v ->
                             invalid_type v "a string"
                               ("application.storage." ^ key)
                         | None -> Ok () ))
                   [ "default_project_parent"; "projectless_workspace_root" ]) );
    ]

let validate_origin_policy context value =
  let fields =
    [
      "access";
      "downloads";
      "uploads";
      "full_cdp_access";
      "auto_review";
      "persistent_approval";
      "access_approval_lifetime";
    ]
  in
  let _ = fields in
  (* BrowserUseOriginPolicyToml has no deny_unknown_fields *)
  let* () = require_table context value in
  (* Round 78: a duplicated known field is serde's
     duplicate-field error at the second sighting, before its
     value decodes; unknown keys stay ignored, repeated or not. *)
  let seen = ref [] in
  List.fold_left
    (fun acc (key, v) ->
      let* () = acc in
      match key with
      | k when not (List.mem k fields) -> Ok ()
      | k when List.mem k !seen ->
          err "duplicate field `%s` in %s" key context
      | _ ->
          seen := key :: !seen;
          (match key with
          | "persistent_approval" -> (
              match v with
              | T.Boolean _ -> Ok ()
              | v -> invalid_type v "a boolean" (context ^ "." ^ key))
          | "access_approval_lifetime" -> (
              match v with
              | T.String ("turn" | "thread")
              | T.Datetime (("turn" | "thread"), _) ->
                  Ok ()
              | v ->
                  unknown_variant (context ^ "." ^ key) "`turn` or `thread`"
                    v)
          | _ -> (
              match v with
              | (T.String s | T.Datetime (s, _)) when List.mem s allow_deny ->
                  Ok ()
              | v ->
                  unknown_variant (context ^ "." ^ key) "`allow` or `deny`" v)))
    (Ok ()) (entries_of value)

let validate_browser_use value =
  let* () = require_table "browser_use" value in
  (* BrowserUseRequirementsToml has no deny_unknown_fields: unknown
     subtables (e.g. [browser_use.iab]) are ignored, not rejected. *)
  validate_fields_in_document_order value
    (List.map
       (fun key ->
         ( key,
           fun () ->
             match get key value with
             | None | Some (T.Boolean _) -> Ok ()
             | Some v ->
                 invalid_type v "a boolean" ("browser_use." ^ key) ))
       [
         "allow_webmcp";
         "bypass_network_sandbox_policy";
         "allow_history_access";
         "disable_auto_review";
         "allow_global_persistent_approval";
       ]
    @ [
        ( "default_origin_policy",
          fun () ->
            match get "default_origin_policy" value with
            | None -> Ok ()
            | Some policy ->
                validate_origin_policy "browser_use.default_origin_policy"
                  policy );
        ( "origins",
          fun () ->
            match get "origins" value with
            | None -> Ok ()
            | Some origins ->
                let* () = require_table "browser_use.origins" origins in
                List.fold_left
                  (fun acc (origin, policy) ->
                    let* () = acc in
                    validate_origin_policy
                      ("browser_use.origins." ^ origin)
                      policy)
                  (Ok ()) (entries_of origins) );
        ( "extension",
          fun () ->
            match get "extension" value with
            | None -> Ok ()
            | Some extension ->
                let* () = require_table "browser_use.extension" extension in
                (* extension headers: list of {name, value} string pairs *)
                let headers = get "request_headers" extension in
                (match headers with
                | None -> Ok ()
                | Some (T.Array items) ->
                    List.fold_left
                      (fun acc item ->
                        let* () = acc in
                        match (get "name" item, get "value" item) with
                        | Some (T.String name), Some (T.String _)
                          when name <> ""
                               && List.for_all
                                    (fun (k, _) -> k = "name" || k = "value")
                                    (entries_of item) ->
                            Ok ()
                        | _ ->
                            err
                              "browser_use.extension.request_headers entries \
                               require nonempty name and string value")
                      (Ok ()) items
                | Some v ->
                    invalid_type v "a list"
                      "browser_use.extension.request_headers") );
      ])

let validate_computer_use value =
  (* ComputerUseRequirementsToml has no deny_unknown_fields *)
  let* () = require_table "computer_use" value in
  let check_map context table =
    let* () = require_table context table in
    List.fold_left
      (fun acc (key, v) ->
        let* () = acc in
        match v with
        | T.String ("allow" | "deny") -> Ok ()
        | v -> unknown_variant (context ^ "." ^ key) "`allow` or `deny`" v)
      (Ok ()) (entries_of table)
  in
  validate_fields_in_document_order value
    [
      ( "allow_locked_computer_use",
        fun () ->
          validate_bool_field "computer_use" value
            "allow_locked_computer_use" );
      ( "allow_persistent_approval",
        fun () ->
          validate_bool_field "computer_use" value
            "allow_persistent_approval" );
      ( "default_app_access",
        fun () ->
          match get "default_app_access" value with
          | None | Some (T.String ("allow" | "deny")) -> Ok ()
          | Some v ->
              unknown_variant "computer_use.default_app_access"
                "`allow` or `deny`" v );
      ( "macos",
        fun () ->
          match get "macos" value with
          | Some macos ->
              let* () = require_table "computer_use.macos" macos in
              (match get "bundle_ids" macos with
              | Some ids -> check_map "computer_use.macos.bundle_ids" ids
              | None -> Ok ())
          | None -> Ok () );
      ( "windows",
        fun () ->
          match get "windows" value with
          | None -> Ok ()
          | Some windows ->
              let* () = require_table "computer_use.windows" windows in
              validate_fields_in_document_order windows
                [
                  ( "aumids",
                    fun () ->
                      match get "aumids" windows with
                      | Some ids ->
                          check_map "computer_use.windows.aumids" ids
                      | None -> Ok () );
                  ( "exes",
                    fun () ->
                      match get "exes" windows with
                      | None -> Ok ()
                      | Some (T.Array items) ->
                          List.fold_left
                            (fun acc item ->
                              let* () = acc in
                              match
                                ( get "publisher_name" item,
                                  get "product_name" item,
                                  get "access" item,
                                  get "binary_name" item )
                              with
                              | ( Some (T.String _),
                                  Some (T.String _),
                                  Some (T.String ("allow" | "deny")),
                                  (None | Some (T.String _)) ) ->
                                  Ok ()
                              | _ ->
                                  err
                                    "computer_use.windows.exes entries \
                                     require publisher_name, product_name \
                                     and access")
                            (Ok ()) items
                      | Some v ->
                          invalid_type v "a list"
                            "computer_use.windows.exes" );
                ] );
    ]

let validate_apps value =
  let* () = require_table "apps" value in
  List.fold_left
    (fun acc (app_id, app) ->
      let* () = acc in
      (* AppRequirementToml has no deny_unknown_fields *)
      let* () = require_table ("apps." ^ app_id) app in
      validate_fields_in_document_order app
        [
          ( "enabled",
            fun () ->
              match get "enabled" app with
              | None | Some (T.Boolean _) -> Ok ()
              | Some v ->
                  invalid_type v "a boolean" ("apps." ^ app_id ^ ".enabled") );
          ( "tools",
            fun () ->
              match get "tools" app with
              | None -> Ok ()
              | Some tools ->
                  let* () =
                    require_table ("apps." ^ app_id ^ ".tools") tools
                  in
                  List.fold_left
                    (fun acc (tool_name, tool) ->
                      let* () = acc in
                      (* AppToolRequirementToml has no deny_unknown_fields *)
                      let* () =
                        require_table
                          ("apps." ^ app_id ^ ".tools." ^ tool_name)
                          tool
                      in
                      validate_fields_in_document_order
                        ~duplicate_in:
                          ("apps." ^ app_id ^ ".tools." ^ tool_name)
                        tool
                        [
                          ( "approval_mode",
                            fun () ->
                              (* AppToolApproval (mcp_types.rs) *)
                              match get "approval_mode" tool with
                              | None -> Ok ()
                              | Some (T.String mode)
                                when List.mem mode
                                       [ "auto"; "prompt"; "writes"; "approve" ]
                                ->
                                  Ok ()
                              | Some (T.String mode) ->
                                  err
                                    "unknown variant `%s`, expected one of \
                                     `auto`, `prompt`, `writes`, `approve`"
                                    mode
                              | Some v ->
                                  invalid_type v "a string"
                                    (Printf.sprintf
                                       "apps.%s.tools.%s.approval_mode" app_id
                                       tool_name) );
                          ( "analytics_result_source",
                            fun () ->
                              match get "analytics_result_source" tool with
                              | None -> Ok ()
                              | Some source ->
                                  let* () =
                                    require_table "analytics_result_source"
                                      source
                                  in
                                  let* () =
                                    validate_fields_in_document_order
                                      ~duplicate_in:"analytics_result_source"
                                      ~unknown:
                                        ( [ "format"; "type" ],
                                          fun k ->
                                            err
                                              "unknown field `%s` in \
                                               analytics_result_source"
                                              k )
                                      source
                                      [
                                        ( "format",
                                          fun () ->
                                            (* AppToolResultSourceFormat
                                               (round 78): manual
                                               Deserialize through String;
                                               unknown formats are kept
                                               as Unknown(String), never
                                               an unknown-variant error. *)
                                            match get "format" source with
                                            | Some (T.String _)
                                            | Some (T.Datetime _)
                                            | None ->
                                                Ok ()
                                            | Some v ->
                                                invalid_type v "a string"
                                                  "analytics_result_source.format"
                                        );
                                        ( "type",
                                          fun () ->
                                            validate_string_field
                                              "analytics_result_source" source
                                              "type" );
                                      ]
                                  in
                                  (match
                                     (get "format" source, get "type" source)
                                   with
                                  | Some _, Some _ -> Ok ()
                                  | _ ->
                                      err
                                        "analytics_result_source requires \
                                         format and type") );
                        ])
                    (Ok ()) (entries_of tools) );
        ])
    (Ok ()) (entries_of value)

let validate_feature_requirements value =
  let* () = require_table "features" value in
  List.fold_left
    (fun acc (key, v) ->
      let* () = acc in
      match v with
      | T.Boolean _ -> Ok ()
      | T.Table _ when key = "runtime_agent_instances" -> Ok ()
      | v -> invalid_type v "a boolean" ("features." ^ key))
    (Ok ()) (entries_of value)

let validate_windows value =
  (* WindowsRequirementsToml has no deny_unknown_fields *)
  let* () = require_table "windows" value in
  validate_fields_in_document_order ~duplicate_in:"windows" value
    [
      ("allow_mxc", fun () -> validate_bool_field "windows" value "allow_mxc");
      ( "require_mxc",
        fun () -> validate_bool_field "windows" value "require_mxc" );
      ( "allowed_sandbox_implementations",
        fun () ->
          match get "allowed_sandbox_implementations" value with
          | None -> Ok ()
          | Some implementations ->
              validate_enum_list "windows.allowed_sandbox_implementations"
                windows_implementations implementations );
    ]

let validate_models value =
  (* ModelsRequirementsToml has no deny_unknown_fields *)
  let* () = require_table "models" value in
  match get "new_thread" value with
  | None -> Ok ()
  | Some new_thread ->
      let* () = require_table "models.new_thread" new_thread in
      validate_fields_in_document_order new_thread
        [
          ( "model",
            fun () ->
              validate_string_field "models.new_thread" new_thread "model" );
          ( "service_tier",
            fun () ->
              validate_string_field "models.new_thread" new_thread
                "service_tier" );
          ( "model_reasoning_effort",
            fun () ->
              (* ReasoningEffort (openai_models.rs): known variants plus
                 Custom(any non-empty string), incl. "persistent"; only
                 the empty string is rejected. *)
              match get "model_reasoning_effort" new_thread with
              | None -> Ok ()
              | Some (T.String effort) when effort <> "" -> Ok ()
              | Some (T.String "") -> err "reasoning_effort must not be empty"
              | Some v ->
                  invalid_type v "a string"
                    "models.new_thread.model_reasoning_effort" );
        ]

let validate_marketplaces value =
  let* () = require_table "marketplaces" value in
  validate_fields_in_document_order
    ~unknown:
      ( [ "restrict_to_allowed_sources"; "allowed_sources" ],
        fun k -> err "unknown field `%s` in marketplaces" k )
    value
    [
      ( "restrict_to_allowed_sources",
        fun () ->
          validate_bool_field "marketplaces" value
            "restrict_to_allowed_sources" );
      ( "allowed_sources",
        fun () ->
          match get "allowed_sources" value with
          | None -> Ok ()
          | Some (T.Table sources) ->
              List.fold_left
                (fun acc (name, item) ->
                  let* () = acc in
                  let context = "marketplaces.allowed_sources." ^ name in
                  let* () = require_table context item in
                  validate_fields_in_document_order ~duplicate_in:context
                    ~unknown:
                      ( [ "source"; "url"; "ref"; "host_pattern"; "path" ],
                        fun k ->
                          err
                            "unknown field `%s` in \
                             marketplaces.allowed_sources"
                            k )
                    item
                    ([
                       ( "source",
                         fun () ->
                           match get "source" item with
                           | None -> Ok ()
                           | Some v ->
                               validate_enum_field (context ^ ".source")
                                 [ "git"; "host_pattern"; "local" ] v );
                     ]
                    @ List.map
                        (fun key ->
                          (key, fun () -> validate_string_field context item key))
                        [ "url"; "ref"; "host_pattern"; "path" ]))
                (Ok ()) sources
          | Some v ->
              invalid_type v "a table" "marketplaces.allowed_sources" );
    ]

let validate_otel_exporter context = function
  | T.String ("none" | "gateway" | "statsig") -> Ok ()
  | T.String v ->
      unknown_variant context
        "`none`, `gateway`, `statsig`, `otlp-http` or `otlp-grpc`"
        (T.String v)
  | T.Table [ (kind, body) ] when kind = "otlp-http" || kind = "otlp-grpc" ->
      let* () = require_table (context ^ "." ^ kind) body in
      let* () =
        validate_fields_in_document_order body
          [
            ( "endpoint",
              fun () ->
                match get "endpoint" body with
                | None | Some (T.String _) -> Ok ()
                | Some v ->
                    invalid_type v "a string"
                      (context ^ "." ^ kind ^ ".endpoint") );
            ( "headers",
              fun () ->
                match get "headers" body with
                | None -> Ok ()
                | Some headers ->
                    let* () =
                      require_table (context ^ "." ^ kind ^ ".headers") headers
                    in
                    List.fold_left
                      (fun acc (name, v) ->
                        let* () = acc in
                        match v with
                        | T.String _ -> Ok ()
                        | v ->
                            invalid_type v "a string"
                              (context ^ "." ^ kind ^ ".headers." ^ name))
                      (Ok ()) (entries_of headers) );
            ( "protocol",
              fun () ->
                if kind = "otlp-http" then
                  match get "protocol" body with
                  | Some v ->
                      validate_enum_field (context ^ ".otlp-http.protocol")
                        [ "binary"; "json" ] v
                  | None -> Ok ()
                else Ok () );
            ( "tls",
              fun () ->
                match get "tls" body with
                | None -> Ok ()
                | Some tls ->
                    let* () =
                      require_table (context ^ "." ^ kind ^ ".tls") tls
                    in
                    validate_fields_in_document_order tls
                      (List.map
                         (fun key ->
                           ( key,
                             fun () ->
                               validate_string_field
                                 (context ^ "." ^ kind ^ ".tls")
                                 tls key ))
                         [
                           "ca-certificate";
                           "client-certificate";
                           "client-private-key";
                         ]) );
          ]
      in
      if get "endpoint" body = None then
        err "missing field `endpoint` in `%s.%s`" context kind
      else if kind = "otlp-http" && get "protocol" body = None then
        err "missing field `protocol` in `%s.otlp-http`" context
      else Ok ()
  | T.Table [ (kind, _) ] ->
      unknown_variant context
        "`none`, `gateway`, `statsig`, `otlp-http` or `otlp-grpc`"
        (T.String kind)
  | v -> invalid_type v "an OTEL exporter" context

let validate_otel value =
  let* () = require_table "otel" value in
  let string_map context = function
    | None -> Ok ()
    | Some table ->
        let* () = require_table context table in
        List.fold_left
          (fun acc (name, v) ->
            let* () = acc in
            match v with
            | T.String _ -> Ok ()
            | v -> invalid_type v "a string" (context ^ "." ^ name))
          (Ok ()) (entries_of table)
  in
  validate_fields_in_document_order
    ~unknown:
      ( [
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
          "span_attributes";
          "resource_attributes";
          "tracestate";
        ],
        fun k -> err "unknown field `%s` in otel" k )
    value
    ([
       ( "headers_helper",
         fun () -> validate_string_field "otel" value "headers_helper" );
       ( "environment",
         fun () -> validate_string_field "otel" value "environment" );
       ( "headers_helper_refresh_interval_ms",
         fun () ->
           match get "headers_helper_refresh_interval_ms" value with
           | None -> Ok ()
           | Some (T.Integer n) when n > 0L -> Ok ()
           | Some (T.Integer n) ->
               err
                 "invalid value: integer `%Ld`, expected a nonzero u64 for \
                  `otel.headers_helper_refresh_interval_ms`"
                 n
           | Some v ->
               invalid_type v "a nonzero u64"
                 "otel.headers_helper_refresh_interval_ms" );
       ( "tool_result",
         fun () ->
           match get "tool_result" value with
           | None -> Ok ()
           | Some tool_result ->
               let* () = require_table "otel.tool_result" tool_result in
               (match get "max_bytes" tool_result with
               | None -> Ok ()
               | Some (T.Integer n) when n >= 0L -> Ok ()
               | Some (T.Integer n) ->
                   err
                     "invalid value: integer `%Ld`, expected a nonnegative \
                      integer for `otel.tool_result.max_bytes`"
                     n
               | Some v ->
                   invalid_type v "a nonnegative integer"
                     "otel.tool_result.max_bytes") );
       ( "span_attributes",
         fun () ->
           string_map "otel.span_attributes" (get "span_attributes" value) );
       ( "resource_attributes",
         fun () ->
           string_map "otel.resource_attributes"
             (get "resource_attributes" value) );
       ( "tracestate",
         fun () ->
           match get "tracestate" value with
           | None -> Ok ()
           | Some tracestate ->
               let* () = require_table "otel.tracestate" tracestate in
               List.fold_left
                 (fun acc (member, fields) ->
                   let* () = acc in
                   string_map ("otel.tracestate." ^ member) (Some fields))
                 (Ok ()) (entries_of tracestate) );
     ]
    @ List.map
        (fun key -> (key, fun () -> validate_bool_field "otel" value key))
        [
          "log_sse_deltas";
          "log_user_prompt";
          "log_agent_responses";
          "log_guardian_assessments";
        ]
    @ List.map
        (fun key ->
          ( key,
            fun () ->
              match get key value with
              | None -> Ok ()
              | Some exporter ->
                  validate_otel_exporter ("otel." ^ key) exporter ))
        [ "exporter"; "trace_exporter"; "metrics_exporter" ])

(* ---------- nested domain shapes (round 20) ----------
   gateway / config_server / hooks / mcp_servers / plugins / rules /
   network deserialize as part of ConfigRequirementsToml upstream
   (requirements_layers/gateway.rs, config_server.rs, hook_config.rs
   + protocol hooks.rs, protocol mcp_policy.rs,
   requirements_exec_policy.rs, RawNetworkRequirementsToml), so an
   ill-typed nested shape fails its own layer even when a higher
   layer overrides it.  Before this round these keys fell through
   to the domain composers, which silently dropped ill-typed
   fields (network enabled = "yes", hooks.managed_dir = 1, a rules
   decision typo, an mcp identity with neither command nor url).
   deny_unknown_fields applies only where upstream has it
   (gateway, config_server, value/command matchers); elsewhere
   unknown keys are ignored, matching the serde derives. *)

let fold_ok f items =
  List.fold_left (fun acc item -> let* () = acc in f item) (Ok ()) items

let validate_opt_nonnegative_int context value key =
  match get key value with
  | None -> Ok ()
  | Some (T.Integer n) when n >= 0L -> Ok ()
  | Some (T.Integer n) ->
      err
        "invalid value: integer `%Ld`, expected a nonnegative integer for \
         `%s.%s`"
        n context key
  | Some v ->
      invalid_type v "a nonnegative integer" (context ^ "." ^ key)

(* GatewayRequirementsToml: deny_unknown_fields, base_url required,
   auth = delivery + flattened ConfigServerOAuth, then the same
   validated_base_url / reserved-name checks into_requirements
   applies (gateway.rs), so a bad enrollment fails at deserialize
   time in its own layer. *)
let validate_gateway_requirements value =
  let* entries =
    match value with
    | T.Table entries -> Ok entries
    | v ->
        err "invalid type: %s, expected struct GatewayRequirementsToml"
          (T.unexpected v)
  in
  let _ = entries in
  let oauth = ref None in
  let* () =
    validate_fields_in_document_order
      ~unknown:
        ( [ "name"; "base_url"; "requires_openai_auth"; "auth" ],
          fun k ->
            err
              "unknown field `%s`, expected `name`, `base_url`, \
               `requires_openai_auth` or `auth`"
              k )
      value
      [
        ( "base_url",
          fun () ->
            match get "base_url" value with
            | Some (T.String _) -> Ok ()
            | Some v ->
                err "invalid type: %s, expected a string for key `base_url`"
                  (T.unexpected v)
            | None -> Ok () );
        ("name", fun () -> validate_string_field "gateway" value "name");
        ( "requires_openai_auth",
          fun () ->
            validate_bool_field "gateway" value "requires_openai_auth" );
        ( "auth",
          fun () ->
            match get "auth" value with
            | None -> Ok ()
            | Some (T.Table _ as auth) ->
                (* GatewayAuth: delivery is direct, oauth flattened,
                   so delivery errors win over oauth errors upstream;
                   decode_delivery first preserves that. *)
                let* _delivery = Prov.decode_delivery auth in
                (match
                   parse_configured_oauth ~extra_keys:[ "delivery" ] auth
                 with
                | Ok parsed ->
                    oauth := Some parsed;
                    Ok ()
                | Error message -> err "gateway.auth: %s" message)
            | Some v ->
                err "invalid type: %s, expected struct GatewayAuth"
                  (T.unexpected v) );
      ]
  in
  let* base_url =
    match get "base_url" value with
    | Some (T.String s) -> Ok s
    | _ -> err "missing field `base_url` in gateway"
  in
  let rename message =
    let needle = "config_server" in
    let n = String.length needle and m = String.length message in
    let buf = Buffer.create m in
    let rec go i =
      if i >= m then ()
      else if i + n <= m && String.sub message i n = needle then (
        Buffer.add_string buf "gateway";
        go (i + n))
      else (
        Buffer.add_char buf message.[i];
        go (i + 1))
    in
    go 0;
    Buffer.contents buf
  in
  let* () =
    match validated_configured_base_url { base_url; oauth = !oauth } with
    | Ok _ -> Ok ()
    | Error message -> err "%s" (rename message)
  in
  let name =
    String.trim
      (Option.value
         (Option.bind (get "name" value) string_of_value)
         ~default:"Gateway")
  in
  if
    name = "" || Prov.uses_builtin_auth name
    || String.lowercase_ascii name = "azure"
  then err "gateway.name must be a non-empty, non-reserved provider name"
  else Ok ()

(* ManagedHooksRequirementsToml: managed_dir / windows_managed_dir
   strings plus the flattened HookEventsToml.  Unknown keys are
   ignored (flatten drops them), snake_case event spellings
   included: HookEventsToml fields are PascalCase renames only.
   Handler variants
   are the serde-tagged HookHandlerConfig (command / mcp_tool /
   prompt / agent) with their typed optional fields. *)
(* Round 26: serde derive reports present-field errors during the
   map and missing-required only at end of map, in declaration
   order.  Validators below check present fields first, then call
   this for the required tail. *)
let validate_missing_fields context value keys =
  fold_ok
    (fun key ->
      if get key value = None then
        err "missing field `%s` in %s" key context
      else Ok ())
    keys

let validate_hook_handler context handler =
  let* () = require_table context handler in
  let opt_string key = validate_string_field context handler key in
  let opt_bool key = validate_bool_field context handler key in
  (* Internally tagged upstream: unknown/missing `type` wins over
     buffered content errors; within the variant, present fields
     error in document order. *)
  let common =
    [
      ( "timeout",
        fun () -> validate_opt_nonnegative_int context handler "timeout" );
      ("statusMessage", fun () -> opt_string "statusMessage");
      ( "onFailure",
        fun () ->
          match get "onFailure" handler with
          | None | Some (T.String ("continue" | "block")) -> Ok ()
          | Some v ->
              unknown_variant (context ^ ".onFailure")
                "one of `continue`, `block`" v );
      ("includeWorkspaceRoots", fun () -> opt_bool "includeWorkspaceRoots");
      ( "additionalContextLimit",
        fun () ->
          validate_opt_nonnegative_int context handler
            "additionalContextLimit" );
    ]
  in
  match get "type" handler with
  | Some (T.String "command") ->
      let windows_check key other =
        ( key,
          fun () ->
            (* command_windows is a serde alias of commandWindows:
               the duplicate errors at the second spelling's
               position, after the first spelling type-checks. *)
            if
              get other handler <> None
              && entry_position handler other < entry_position handler key
            then err "duplicate field `commandWindows` in %s" context
            else opt_string key )
      in
      let* () =
        validate_fields_in_document_order handler
          ([
             ("command", fun () -> opt_string "command");
             windows_check "commandWindows" "command_windows";
             windows_check "command_windows" "commandWindows";
             ("async", fun () -> opt_bool "async");
           ]
          @ common)
      in
      validate_missing_fields context handler [ "command" ]
  | Some (T.String "mcp_tool") ->
      let* () =
        validate_fields_in_document_order handler
          ([
             ("server", fun () -> opt_string "server");
             ("tool", fun () -> opt_string "tool");
             ( "input",
               fun () ->
                 match get "input" handler with
                 | None -> Ok ()
                 | Some input -> require_table (context ^ ".input") input );
           ]
          @ common)
      in
      validate_missing_fields context handler [ "server"; "tool" ]
  | Some (T.String ("prompt" | "agent")) -> Ok ()
  | Some v ->
      unknown_variant (context ^ ".type")
        "one of `command`, `mcp_tool`, `prompt`, `agent`" v
  | None -> err "missing field `type` in %s" context

let validate_hooks_requirements value =
  let* () = require_table "hooks" value in
  (* managed_dir / windows_managed_dir are direct fields;
     HookEventsToml is flattened, so serde buffers the events and
     processes them after the direct fields however they are
     ordered in the document.  Unknown keys are ignored (flatten
     drops them), snake_case event spellings included:
     HookEventsToml fields are PascalCase renames only. *)
  let* () =
    validate_fields_in_document_order value
      [
        ( "managed_dir",
          fun () -> validate_string_field "hooks" value "managed_dir" );
        ( "windows_managed_dir",
          fun () ->
            validate_string_field "hooks" value "windows_managed_dir" );
      ]
  in
  let events =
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
  in
  validate_fields_in_document_order value
    (List.map
       (fun event ->
         ( event,
           fun () ->
             match get event value with
             | None -> Ok ()
             | Some (T.Array groups) ->
                 fold_ok
                   (fun group ->
                     let context = "hooks." ^ event in
                     let* () = require_table context group in
                     validate_fields_in_document_order group
                       [
                         ( "matcher",
                           fun () ->
                             validate_string_field context group "matcher" );
                         ( "hooks",
                           fun () ->
                             match get "hooks" group with
                             | None -> Ok ()
                             | Some (T.Array handlers) ->
                                 fold_ok
                                   (validate_hook_handler (context ^ ".hooks"))
                                   handlers
                             | Some v ->
                                 invalid_type v "a list" (context ^ ".hooks") );
                       ])
                   groups
             | Some v -> invalid_type v "a list" ("hooks." ^ event) ))
       events)

(* McpServerRequirement (protocol mcp_policy.rs): the identity is
   an untagged union tried in order -- exact {command: String} /
   {url: String} (extra keys ignored), then the deny-unknown
   command matcher, then the deny-unknown url value matcher.  A
   regex expression is only a string at deserialize time; compile
   failures stay with the loader-side requirement validation that
   names the server.  Serde wording is exact (round 32): the
   untagged RawMcpServerIdentity buffers and discards every inner
   failure (bad matcher tag/payload, unknown fields, missing
   executable/args, sibling keys beside a matcher table,
   ill-typed command/url, non-table identity), so a no-variant
   identity reports only the bare did-not-match message; the
   requirement struct itself reports missing-field / invalid-type
   against RawMcpServerRequirement, and the BTreeMap containers
   report invalid-type against a map.  Entries are checked in
   document order, as serde encounters them while filling the
   BTreeMap; sorted iteration is only the loader-side regex
   validation over the deserialized map. *)
let no_mcp_identity_variant =
  "data did not match any variant of untagged enum RawMcpServerIdentity"

(* McpServerValueMatcher: serde tag [match], deny_unknown_fields. *)
let mcp_value_matcher_ok = function
  | T.Table entries -> (
      match List.assoc_opt "match" entries with
      | Some (T.String ("exact" | "prefix")) -> (
          match entries with
          | [ ("match", _); ("value", T.String _) ]
          | [ ("value", T.String _); ("match", _) ] ->
              true
          | _ -> false)
      | Some (T.String "regex") -> (
          match entries with
          | [ ("match", _); ("expression", T.String _) ]
          | [ ("expression", T.String _); ("match", _) ] ->
              true
          | _ -> false)
      | _ -> false)
  | _ -> false

let mcp_identity_ok identity =
  let keys = List.map fst (entries_of identity) in
  match (get "command" identity, get "url" identity) with
  | Some (T.String _), _ | _, Some (T.String _) -> true
  | Some (T.Table _ as matcher), None when keys = [ "command" ] -> (
      match
        ( List.sort String.compare (List.map fst (entries_of matcher)),
          get "executable" matcher,
          get "args" matcher )
      with
      | [ "args"; "executable" ], Some (T.String _), Some (T.Array items) ->
          List.for_all mcp_value_matcher_ok items
      | _ -> false)
  | None, Some (T.Table _ as matcher) when keys = [ "url" ] ->
      mcp_value_matcher_ok matcher
  | _ -> false

let validate_mcp_server_requirement _context = function
  | T.Table _ as value -> (
      match get "identity" value with
      | None -> err "missing field `identity`"
      | Some identity ->
          if mcp_identity_ok identity then Ok ()
          else err "%s" no_mcp_identity_variant)
  | other ->
      err "invalid type: %s, expected struct RawMcpServerRequirement"
        (T.unexpected other)

let validate_mcp_servers_map context = function
  | T.Table entries ->
      fold_ok
        (fun (name, requirement) ->
          validate_mcp_server_requirement (context ^ "." ^ name) requirement)
        entries
  | other -> err "invalid type: %s, expected a map" (T.unexpected other)

(* PluginRequirementsToml = PluginMcpRequirements: only
   mcp_servers is typed; other plugin keys are ignored. *)
let validate_plugins_requirements = function
  | T.Table plugins ->
      fold_ok
        (fun (plugin_id, plugin) ->
          match plugin with
          | T.Table _ -> (
              match get "mcp_servers" plugin with
              | None -> Ok ()
              | Some servers ->
                  validate_mcp_servers_map
                    ("plugins." ^ plugin_id ^ ".mcp_servers")
                    servers)
          | other ->
              err "invalid type: %s, expected struct PluginMcpRequirements"
                (T.unexpected other))
        plugins
  | other -> err "invalid type: %s, expected a map" (T.unexpected other)

(* RequirementsExecPolicyToml: prefix_rules is required (no serde
   default); each rule's pattern is required, canonical_matching
   defaults false, decision is the kebab-case enum or absent
   (missing/allow/empty-pattern are to_policy errors, not
   deserialize errors, so they stay accepted here). *)
let validate_rules_requirements value =
  let* () = require_table "rules" value in
  match get "prefix_rules" value with
  | None -> err "missing field `prefix_rules` in rules"
  | Some (T.Array rules) ->
      fold_ok
        (fun rule ->
          let* () = require_table "rules.prefix_rules" rule in
          let* () =
            validate_fields_in_document_order
              ~duplicate_in:"rules.prefix_rules" rule
              [
                ( "canonical_matching",
                  fun () ->
                    validate_bool_field "rules.prefix_rules" rule
                      "canonical_matching" );
                ( "justification",
                  fun () ->
                    validate_string_field "rules.prefix_rules" rule
                      "justification" );
                ( "decision",
                  fun () ->
                    match get "decision" rule with
                    | None -> Ok ()
                    | Some v ->
                        validate_enum_field "rules.prefix_rules.decision"
                          [ "allow"; "prompt"; "prompt-user"; "forbidden" ] v );
                ( "pattern",
                  fun () ->
                    match get "pattern" rule with
                    | None -> Ok ()
                    | Some (T.Array tokens) ->
                        fold_ok
                          (fun token ->
                            let context = "rules.prefix_rules.pattern" in
                            let* () = require_table context token in
                            validate_fields_in_document_order token
                              [
                                ( "token",
                                  fun () ->
                                    validate_string_field context token
                                      "token" );
                                ( "any_of",
                                  fun () ->
                                    validate_string_list_field context token
                                      "any_of" );
                              ])
                          tokens
                    | Some v ->
                        invalid_type v "a list" "rules.prefix_rules.pattern" );
              ]
          in
          if get "pattern" rule = None then
            err "missing field `pattern` in rules.prefix_rules"
          else Ok ())
        rules
  | Some v -> invalid_type v "a list" "rules.prefix_rules"

(* RawNetworkRequirementsToml: typed scalars (u16 ports, booleans),
   allow/deny permission maps, legacy list spellings, and the two
   verbatim combination errors.  Unknown keys are ignored.  The
   combination errors are custom-Deserialize tail checks upstream:
   they run after the whole raw struct (header_injections
   included) deserializes, in document order. *)
let validate_network_requirements ~context value =
  let* () = require_table context value in
  let permission_map key =
    match get key value with
    | None -> Ok ()
    | Some table ->
        let mcontext = context ^ "." ^ key in
        let* () = require_table mcontext table in
        fold_ok
          (fun (pattern, permission) ->
            match permission with
            | T.String ("allow" | "deny") -> Ok ()
            | v ->
                unknown_variant (mcontext ^ "." ^ pattern)
                  "one of `allow`, `deny`" v)
          (entries_of table)
  in
  let* () =
    validate_fields_in_document_order value
      (List.map
         (fun key -> (key, fun () -> validate_bool_field context value key))
         [
           "enabled";
           "allow_upstream_proxy";
           "transparent_tcp";
           "dangerously_allow_non_loopback_proxy";
           "dangerously_allow_all_unix_sockets";
           "managed_allowed_domains_only";
           "allow_local_binding";
         ]
      @ List.map
          (fun key ->
            ( key,
              fun () ->
                match get key value with
                | None -> Ok ()
                | Some (T.Integer n) when n >= 0L && n <= 65535L -> Ok ()
                | Some (T.Integer n) ->
                    err "invalid value: integer `%Ld`, expected u16 for `%s.%s`"
                      n context key
                | Some v ->
                    invalid_type v "u16" (context ^ "." ^ key) ))
          [ "http_port"; "socks_port" ]
      @ List.map
          (fun key -> (key, fun () -> permission_map key))
          [ "domains"; "unix_sockets" ]
      @ List.map
          (fun key ->
            (key, fun () -> validate_string_list_field context value key))
          [
            "review_domains";
            "allowed_domains";
            "denied_domains";
            "allow_unix_sockets";
          ]
      @ [
          ( "header_injections",
            fun () ->
              match get "header_injections" value with
              | None -> Ok ()
              | Some (T.Array injections) ->
                  fold_ok
                    (fun injection ->
                      let icontext = context ^ ".header_injections" in
                      let* () = require_table icontext injection in
                      let* () =
                        validate_fields_in_document_order injection
                          ([
                             ( "host",
                               fun () ->
                                 validate_string_field icontext injection
                                   "host" );
                             ( "headers",
                               fun () ->
                                 match get "headers" injection with
                                 | None -> Ok ()
                                 | Some headers ->
                                     let hcontext = icontext ^ ".headers" in
                                     let* () = require_table hcontext headers in
                                     fold_ok
                                       (fun (name, v) ->
                                         match v with
                                         | T.String _ -> Ok ()
                                         | v ->
                                             invalid_type v "a string"
                                               (hcontext ^ "." ^ name))
                                       (entries_of headers) );
                           ]
                          @ List.map
                              (fun key ->
                                ( key,
                                  fun () ->
                                    validate_string_list_field icontext
                                      injection key ))
                              [ "methods"; "path_prefixes" ])
                      in
                      validate_missing_fields icontext injection
                        [ "host"; "methods"; "path_prefixes"; "headers" ])
                    injections
              | Some v ->
                  invalid_type v "a list" (context ^ ".header_injections") );
        ])
  in
  let* () =
    if
      get "domains" value <> None
      && (get "allowed_domains" value <> None
         || get "denied_domains" value <> None)
    then
      err
        "`domains` cannot be combined with legacy `allowed_domains` or \
         `denied_domains` in managed network requirements"
    else Ok ()
  in
  if
    get "unix_sockets" value <> None
    && get "allow_unix_sockets" value <> None
  then
    err
      "`unix_sockets` cannot be combined with legacy `allow_unix_sockets` in \
       managed network requirements"
  else Ok ()

(* ---------- permissions profiles + model providers (round 21) ----------
   PermissionsRequirementsToml (config_requirements.rs) flattens
   named PermissionProfileToml entries beside the shared
   filesystem/network/credentials tables; ModelProviderInfo
   (model-provider-info) is the model_providers map value.  Both
   deserialize as part of ConfigRequirementsToml upstream, so
   ill-typed nested shapes fail the merged table exactly instead
   of being dropped by the profile/provider composers.  Serde
   deny_unknown_fields applies only where upstream has it
   (CredentialFileRule, NetworkMitmTomlUnchecked, hook/action/
   injected-header, GatewayOAuthConfig/settings/delivery);
   PermissionProfileToml / NetworkToml / CredentialPermissionsToml
   / ModelProviderInfo and its auth/aws/capabilities tables carry
   schemars-only deny, so unknown keys stay ignored. *)

let validate_required_string context value key =
  match get key value with
  | Some (T.String _) -> Ok ()
  | Some v -> invalid_type v "a string" (context ^ "." ^ key)
  | None -> err "missing field `%s` in %s" key context

let validate_opt_u16 context value key =
  match get key value with
  | None -> Ok ()
  | Some (T.Integer n) when n >= 0L && n <= 65535L -> Ok ()
  | Some (T.Integer n) ->
      err "invalid value: integer `%Ld`, expected u16 for `%s.%s`" n context
        key
  | Some v -> invalid_type v "u16" (context ^ "." ^ key)

let validate_opt_nonzero_int context value key =
  match get key value with
  | None -> Ok ()
  | Some (T.Integer n) when n > 0L -> Ok ()
  | Some (T.Integer n) ->
      err
        "invalid value: integer `%Ld`, expected a nonzero integer for `%s.%s`"
        n context key
  | Some v -> invalid_type v "a nonzero integer" (context ^ "." ^ key)

let validate_string_map context value key =
  match get key value with
  | None -> Ok ()
  | Some table ->
      let mcontext = context ^ "." ^ key in
      let* () = require_table mcontext table in
      fold_ok
        (fun (name, v) ->
          match v with
          | T.String _ -> Ok ()
          | v -> invalid_type v "a string" (mcontext ^ "." ^ name))
        (entries_of table)

(* CredentialPermissionsToml + CredentialFileRule (deny_unknown). *)
let validate_credential_permissions context value =
  let* () = require_table context value in
  validate_fields_in_document_order value
    [
      ("mask_files", fun () -> validate_bool_field context value "mask_files");
      ( "files",
        fun () ->
          match get "files" value with
          | None -> Ok ()
          | Some (T.Array rules) ->
              fold_ok
                (fun rule ->
                  let rcontext = context ^ ".files" in
                  let* () = require_table rcontext rule in
                  let* () =
                    validate_fields_in_document_order
                      ~unknown:
                        ( [ "path"; "extract"; "url_prefixes" ],
                          fun k ->
                            err "unknown field `%s` in %s" k rcontext )
                      rule
                      [
                        ( "path",
                          fun () ->
                            validate_string_field rcontext rule "path" );
                        ( "extract",
                          fun () ->
                            validate_string_field rcontext rule "extract" );
                        ( "url_prefixes",
                          fun () ->
                            validate_string_list_field rcontext rule
                              "url_prefixes" );
                      ]
                  in
                  validate_missing_fields rcontext rule
                    [ "path"; "url_prefixes" ])
                rules
          | Some v -> invalid_type v "a list" (context ^ ".files") );
    ]

(* ProxySecretSource (network-proxy aws_sigv4.rs): externally
   tagged enum, exactly one of env_var / file with a string
   payload. *)
let validate_secret_source context value =
  match value with
  | T.Table [ ((("env_var" | "file") as key), payload) ] -> (
      match payload with
      | T.String _ -> Ok ()
      | v -> invalid_type v "a string" (context ^ "." ^ key))
  | T.Table entries -> (
      match
        List.find_opt
          (fun (k, _) -> k <> "env_var" && k <> "file")
          entries
      with
      | Some (k, _) ->
          err
            "unknown variant `%s` for `%s`, expected one of `env_var`, `file`"
            k context
      | None ->
          invalid_type (T.Table entries)
            "exactly one of `env_var`, `file`" context)
  | v ->
      invalid_type v "a table with exactly one of `env_var`, `file`" context

(* AwsSigV4Config (network-proxy): deny_unknown, required
   placeholder/region/service strings and secret sources,
   optional session_token source, port u16 and max_body_bytes
   usize with serde defaults. *)
let validate_aws_sigv4 context value =
  let* () = require_table context value in
  let* () =
    validate_fields_in_document_order
      ~unknown:
        ( [
            "placeholder_access_key_id";
            "region";
            "service";
            "access_key_id";
            "secret_access_key";
            "session_token";
            "port";
            "max_body_bytes";
          ],
          fun k -> err "unknown field `%s` in %s" k context )
      value
      (List.map
         (fun key -> (key, fun () -> validate_string_field context value key))
         [ "placeholder_access_key_id"; "region"; "service" ]
      @ List.map
          (fun key ->
            ( key,
              fun () ->
                match get key value with
                | None -> Ok ()
                | Some source ->
                    validate_secret_source (context ^ "." ^ key) source ))
          [ "access_key_id"; "secret_access_key"; "session_token" ]
      @ [
          ("port", fun () -> validate_opt_u16 context value "port");
          ( "max_body_bytes",
            fun () ->
              validate_opt_nonnegative_int context value "max_body_bytes" );
        ])
  in
  validate_missing_fields context value
    [
      "placeholder_access_key_id";
      "region";
      "service";
      "access_key_id";
      "secret_access_key";
    ]

(* BodySecretSubstitutionConfig + BodySecretReplacement
   (network-proxy): deny_unknown, required replacements list of
   placeholder/secret pairs, port u16 / max_body_bytes usize
   with serde defaults. *)
let validate_body_secret_substitution context value =
  let* () = require_table context value in
  let* () =
    validate_fields_in_document_order
      ~unknown:
        ( [ "replacements"; "port"; "max_body_bytes" ],
          fun k -> err "unknown field `%s` in %s" k context )
      value
      [
        ( "replacements",
          fun () ->
            match get "replacements" value with
            | None -> Ok ()
            | Some (T.Array replacements) ->
                fold_ok
                  (fun replacement ->
                    let rcontext = context ^ ".replacements" in
                    let* () = require_table rcontext replacement in
                    let* () =
                      validate_fields_in_document_order
                        ~unknown:
                          ( [ "placeholder"; "secret" ],
                            fun k ->
                              err "unknown field `%s` in %s" k rcontext )
                        replacement
                        [
                          ( "placeholder",
                            fun () ->
                              validate_string_field rcontext replacement
                                "placeholder" );
                          ( "secret",
                            fun () ->
                              match get "secret" replacement with
                              | None -> Ok ()
                              | Some source ->
                                  validate_secret_source
                                    (rcontext ^ ".secret") source );
                        ]
                    in
                    validate_missing_fields rcontext replacement
                      [ "placeholder"; "secret" ])
                  replacements
            | Some v ->
                invalid_type v "a list" (context ^ ".replacements") );
        ("port", fun () -> validate_opt_u16 context value "port");
        ( "max_body_bytes",
          fun () ->
            validate_opt_nonnegative_int context value "max_body_bytes" );
      ]
  in
  validate_missing_fields context value [ "replacements" ]

(* NetworkMitmToml custom Deserialize (permissions_toml.rs):
   unchecked shape first (version u8, hooks require
   host/methods/path_prefixes/action, actions and injected
   headers deny_unknown with serde defaults, aws_sigv4 /
   body_secret_substitution payloads typed exactly), then
   validate_action_definitions. *)
let validate_mitm context value =
  let* () = require_table context value in
  let* () =
    validate_fields_in_document_order
      ~unknown:
        ( [ "version"; "hooks"; "actions" ],
          (* bare wording: the established compose-path diagnostic *)
          fun k -> err "unknown field `%s`" k )
      value
      [
        ( "version",
          fun () ->
            match get "version" value with
            | None -> Ok ()
            | Some (T.Integer n) when n >= 0L && n <= 255L -> Ok ()
            | Some (T.Integer n) ->
                err "invalid value: integer `%Ld`, expected u8 for `%s.version`"
                  n context
            | Some v -> invalid_type v "u8" (context ^ ".version") );
        ( "hooks",
          fun () ->
            match get "hooks" value with
            | None -> Ok ()
            | Some hooks ->
                let hcontext = context ^ ".hooks" in
                let* () = require_table hcontext hooks in
                fold_ok
                  (fun (name, hook) ->
                    let context = hcontext ^ "." ^ name in
                    let* () = require_table context hook in
                    let* () =
                      validate_fields_in_document_order
                        ~unknown:
                          ( [
                              "schemes";
                              "ports";
                              "host";
                              "methods";
                              "path_prefixes";
                              "query";
                              "headers";
                              "body";
                              "action";
                            ],
                            fun k -> err "unknown field `%s`" k )
                        hook
                        ([
                           ( "schemes",
                             fun () ->
                               validate_string_list_field context hook
                                 "schemes" );
                           ( "ports",
                             fun () ->
                               match get "ports" hook with
                               | None -> Ok ()
                               | Some (T.Array ports) ->
                                   fold_ok
                                     (fun port ->
                                       match port with
                                       | T.Integer n
                                         when n >= 0L && n <= 65535L ->
                                           Ok ()
                                       | T.Integer n ->
                                           err
                                             "invalid value: integer `%Ld`, \
                                              expected u16 for `%s.ports`"
                                             n context
                                       | v ->
                                           invalid_type v "u16"
                                             (context ^ ".ports"))
                                     ports
                               | Some v ->
                                   invalid_type v "a list"
                                     (context ^ ".ports") );
                           ( "host",
                             fun () ->
                               validate_string_field context hook "host" );
                           (* body: MitmHookBodyConfig is a transparent
                              serde_json::Value upstream, so any TOML
                              value deserializes; no check. *)
                         ]
                        @ List.map
                            (fun key ->
                              ( key,
                                fun () ->
                                  validate_string_list_field context hook key
                              ))
                            [ "methods"; "path_prefixes"; "action" ]
                        @ List.map
                            (fun key ->
                              ( key,
                                fun () ->
                                  match get key hook with
                                  | None -> Ok ()
                                  | Some table ->
                                      let mcontext = context ^ "." ^ key in
                                      let* () =
                                        require_table mcontext table
                                      in
                                      fold_ok
                                        (fun (entry, values) ->
                                          match string_list_of_value values with
                                          | Some _ -> Ok ()
                                          | None ->
                                              string_list_error
                                                (mcontext ^ "." ^ entry)
                                                values)
                                        (entries_of table) ))
                            [ "query"; "headers" ])
                    in
                    validate_missing_fields context hook
                      [ "host"; "methods"; "path_prefixes"; "action" ])
                  (entries_of hooks) );
        ( "actions",
          fun () ->
            match get "actions" value with
            | None -> Ok ()
            | Some actions ->
                let acontext = context ^ ".actions" in
                let* () = require_table acontext actions in
                fold_ok
                  (fun (name, action) ->
                    let context = acontext ^ "." ^ name in
                    let* () = require_table context action in
                    validate_fields_in_document_order
                      ~unknown:
                        ( [
                            "body_secret_substitution";
                            "aws_sigv4";
                            "strip_request_headers";
                            "inject_request_headers";
                          ],
                          fun k -> err "unknown field `%s` in %s" k context )
                      action
                      [
                        ( "body_secret_substitution",
                          fun () ->
                            match get "body_secret_substitution" action with
                            | None -> Ok ()
                            | Some payload ->
                                validate_body_secret_substitution
                                  (context ^ ".body_secret_substitution")
                                  payload );
                        ( "aws_sigv4",
                          fun () ->
                            match get "aws_sigv4" action with
                            | None -> Ok ()
                            | Some payload ->
                                validate_aws_sigv4
                                  (context ^ ".aws_sigv4") payload );
                        ( "strip_request_headers",
                          fun () ->
                            validate_string_list_field context action
                              "strip_request_headers" );
                        ( "inject_request_headers",
                          fun () ->
                            match get "inject_request_headers" action with
                            | None -> Ok ()
                            | Some (T.Array headers) ->
                                fold_ok
                                  (fun header ->
                                    let context =
                                      context ^ ".inject_request_headers"
                                    in
                                    let* () = require_table context header in
                                    validate_fields_in_document_order
                                      ~unknown:
                                        ( [
                                            "placeholder";
                                            "name";
                                            "secret_env_var";
                                            "secret_file";
                                            "prefix";
                                          ],
                                          fun k ->
                                            err "unknown field `%s` in %s" k
                                              context )
                                      header
                                      (List.map
                                         (fun key ->
                                           ( key,
                                             fun () ->
                                               validate_string_field context
                                                 header key ))
                                         [
                                           "placeholder";
                                           "name";
                                           "secret_env_var";
                                           "secret_file";
                                           "prefix";
                                         ]))
                                  headers
                            | Some v ->
                                invalid_type v "a list"
                                  (context ^ ".inject_request_headers") );
                      ])
                  (entries_of actions) );
      ]
  in
  (* validate_action_definitions (permissions_toml.rs), upstream
     order: version, per-action scoped/empty, per-hook signing /
     substitution / scoped / empty-action. *)
  let version =
    match get "version" value with
    | Some (T.Integer n) -> Some n
    | _ -> None
  in
  let actions = entries_of (Option.value (get "actions" value) ~default:(T.Table [])) in
  let hooks = entries_of (Option.value (get "hooks" value) ~default:(T.Table [])) in
  let action_has name field =
    match List.assoc_opt name actions with
    | Some action -> get field action <> None
    | None -> false
  in
  let* () =
    match version with
    | Some n when n <> 2L ->
        err "unsupported network.mitm.version %Ld" n
    | _ -> Ok ()
  in
  let* () =
    fold_ok
      (fun (name, action) ->
        let uses_placeholder =
          match get "inject_request_headers" action with
          | Some (T.Array headers) ->
              List.exists
                (fun header -> get "placeholder" header <> None)
                headers
          | _ -> false
        in
        let is_empty =
          get "body_secret_substitution" action = None
          && get "aws_sigv4" action = None
          && (match get "strip_request_headers" action with
              | Some (T.Array (_ :: _)) -> false
              | _ -> true)
          && (match get "inject_request_headers" action with
              | Some (T.Array (_ :: _)) -> false
              | _ -> true)
        in
        if
          version = None
          && (uses_placeholder
             || get "aws_sigv4" action <> None
             || get "body_secret_substitution" action <> None)
        then
          err "scoped MITM actions require network.mitm.version = 2"
        else if is_empty then
          err
            "network.mitm.actions.%s must define at least one operation"
            name
        else Ok ())
      actions
  in
  fold_ok
    (fun (name, hook) ->
      let selected =
        match get "action" hook with
        | Some v -> Option.value (string_list_of_value v) ~default:[]
        | None -> []
      in
      let count_with field =
        List.length
          (List.filter (fun action_name -> action_has action_name field)
             selected)
      in
      if count_with "aws_sigv4" > 1 then
        err
          "network.mitm.hooks.%s must select at most one AWS signing \
           action"
          name
      else if count_with "body_secret_substitution" > 1 then
        err
          "network.mitm.hooks.%s must select at most one body \
           substitution action"
          name
      else if
        version = None
        && ((match get "schemes" hook with
             | Some (T.Array (_ :: _)) -> true
             | _ -> false)
           || match get "ports" hook with
              | Some (T.Array (_ :: _)) -> true
              | _ -> false)
      then err "scoped MITM hooks require network.mitm.version = 2"
      else if selected = [] then
        err "network.mitm.hooks.%s.action must not be empty" name
      else Ok ())
    hooks

(* NetworkToml (profile network; distinct from the shared
   NetworkRequirementsToml): typed scalars, mode enum, allow/deny
   maps, mitm.  Unknown keys ignored (schemars-only deny). *)
let validate_profile_network context value =
  let* () = require_table context value in
  validate_fields_in_document_order value
    (List.map
       (fun key -> (key, fun () -> validate_bool_field context value key))
       [
         "enabled";
         "enable_socks5";
         "transparent_tcp";
         "enable_socks5_udp";
         "allow_upstream_proxy";
         "dangerously_allow_non_loopback_proxy";
         "dangerously_allow_all_unix_sockets";
         "allow_local_binding";
       ]
    @ List.map
        (fun key -> (key, fun () -> validate_string_field context value key))
        [ "proxy_url"; "socks_url" ]
    @ [
        ( "mode",
          fun () ->
            match get "mode" value with
            | None -> Ok ()
            | Some v ->
                validate_enum_field (context ^ ".mode") [ "limited"; "full" ]
                  v );
        ( "mitm",
          fun () ->
            match get "mitm" value with
            | None -> Ok ()
            | Some mitm -> validate_mitm (context ^ ".mitm") mitm );
      ]
    @ List.map
        (fun key ->
          ( key,
            fun () ->
              match get key value with
              | None -> Ok ()
              | Some table ->
                  let mcontext = context ^ "." ^ key in
                  let* () = require_table mcontext table in
                  fold_ok
                    (fun (pattern, permission) ->
                      match permission with
                      | T.String ("allow" | "deny") -> Ok ()
                      | v ->
                          unknown_variant (mcontext ^ "." ^ pattern)
                            "one of `allow`, `deny`" v)
                    (entries_of table) ))
        [ "domains"; "unix_sockets" ])

(* PermissionProfileToml: description/extends strings,
   workspace_roots bool map, filesystem access map (untagged
   Access | Scoped, legacy `none` alias for deny, plus the
   glob_scan_max_depth usize), network, credentials. *)
let validate_permission_profile context value =
  let* () = require_table context value in
  validate_fields_in_document_order value
    (List.map
       (fun key -> (key, fun () -> validate_string_field context value key))
       [ "description"; "extends" ]
    @ [
        ( "workspace_roots",
          fun () ->
            match get "workspace_roots" value with
            | None -> Ok ()
            | Some roots ->
                let rcontext = context ^ ".workspace_roots" in
                let* () = require_table rcontext roots in
                fold_ok
                  (fun (path, enabled) ->
                    match enabled with
                    | T.Boolean _ -> Ok ()
                    | v ->
                        invalid_type v "a boolean" (rcontext ^ "." ^ path))
                  (entries_of roots) );
        ( "filesystem",
          fun () ->
            match get "filesystem" value with
            | None -> Ok ()
            | Some filesystem ->
                let fcontext = context ^ ".filesystem" in
                let* () = require_table fcontext filesystem in
                fold_ok
                  (fun (path, permission) ->
                    if path = "glob_scan_max_depth" then
                      match permission with
                      | T.Integer n when n >= 0L -> Ok ()
                      | T.Integer n ->
                          err
                            "invalid value: integer `%Ld`, expected a \
                             nonnegative integer for \
                             `%s.glob_scan_max_depth`"
                            n fcontext
                      | v ->
                          invalid_type v "a nonnegative integer"
                            (fcontext ^ ".glob_scan_max_depth")
                    else
                      match permission with
                      | T.String ("read" | "write" | "deny" | "none") -> Ok ()
                      | T.Table scoped ->
                          fold_ok
                            (fun (subpath, access) ->
                              match access with
                              | T.String ("read" | "write" | "deny" | "none") ->
                                  Ok ()
                              | v ->
                                  unknown_variant
                                    (fcontext ^ "." ^ path ^ "." ^ subpath)
                                    "one of `read`, `write`, `deny`" v)
                            scoped
                      | v ->
                          unknown_variant (fcontext ^ "." ^ path)
                            "one of `read`, `write`, `deny`" v)
                  (entries_of filesystem) );
        ( "network",
          fun () ->
            match get "network" value with
            | None -> Ok ()
            | Some network ->
                validate_profile_network (context ^ ".network") network );
        ( "credentials",
          fun () ->
            match get "credentials" value with
            | None -> Ok ()
            | Some credentials ->
                validate_credential_permissions (context ^ ".credentials")
                  credentials );
      ])

(* PermissionsRequirementsToml: shared filesystem (deny_read list;
   pattern validity resolves against layer facts in the domain
   composer), shared network/credentials, flattened profiles. *)
let validate_permissions_toml value =
  let* () = require_table "permissions" value in
  (* PermissionsRequirementsToml: filesystem / network / credentials
     are direct fields, profiles are flattened, so the shared
     tables deserialize in document order first and profile tables
     after, however the document interleaves them.  The shared
     network/credentials rename check runs on the captured table
     before its typed validation (deserialize_shared_permission_
     table); the filesystem reservation runs after the raw table
     (deny_read included) deserializes. *)
  let* () =
    validate_fields_in_document_order value
      [
        ( "filesystem",
          fun () ->
            match get "filesystem" value with
            | None -> Ok ()
            | Some entry ->
                let* () = require_table "permissions.filesystem" entry in
                let* () =
                  validate_string_list_field "permissions.filesystem" entry
                    "deny_read"
                in
                (* FilesystemDenyReadPattern::from_input text validity:
                   fact-independent violations reject at deserialize;
                   relative patterns resolve against layer facts in
                   prepare_requirements_layer. *)
                let* () =
                  match get "deny_read" entry with
                  | Some (T.Array patterns) ->
                      List.fold_left
                        (fun acc pattern ->
                          let* () = acc in
                          match pattern with
                          | T.String pattern -> (
                              match deny_read_text_error pattern with
                              | Some message -> Error message
                              | None -> Ok ())
                          | _ -> Ok ())
                        (Ok ()) patterns
                  | _ -> Ok ()
                in
                if
                  List.exists
                    (fun key -> get key entry <> None)
                    [
                      "description";
                      "extends";
                      "workspace_roots";
                      "filesystem";
                      "network";
                      "credentials";
                    ]
                then
                  err
                    "`permissions.filesystem` is reserved for \
                     requirements-level filesystem constraints and cannot \
                     define a profile"
                else Ok () );
        ( "network",
          fun () ->
            match get "network" value with
            | None -> Ok ()
            | Some entry ->
                let* () = require_table "permissions.network" entry in
                (match
                   shared_permission_table_error
                     permissions_network_rename_error entry
                 with
                | Some message -> Error message
                | None ->
                    validate_network_requirements
                      ~context:"permissions.network" entry) );
        ( "credentials",
          fun () ->
            match get "credentials" value with
            | None -> Ok ()
            | Some entry ->
                let* () = require_table "permissions.credentials" entry in
                (match
                   shared_permission_table_error
                     permissions_credentials_rename_error entry
                 with
                | Some message -> Error message
                | None ->
                    validate_credential_permissions "permissions.credentials"
                      entry) );
      ]
  in
  fold_ok
    (fun (name, entry) ->
      if List.mem name [ "filesystem"; "network"; "credentials" ] then Ok ()
      else validate_permission_profile ("permissions." ^ name) entry)
    (entries_of value)

(* CredentialExportConfig / AwsAuthRefreshConfig: command required,
   args default, timeout_ms NonZeroU64 with default. *)
let validate_command_config context value =
  let* () = require_table context value in
  let* () =
    validate_fields_in_document_order value
      [
        ("command", fun () -> validate_string_field context value "command");
        ("args", fun () -> validate_string_list_field context value "args");
        ( "timeout_ms",
          fun () -> validate_opt_nonzero_int context value "timeout_ms" );
      ]
  in
  if get "command" value = None then err "missing field `command`"
  else Ok ()

(* GatewayOAuthConfig is untagged + deny_unknown: exactly one of
   OAuth settings (authorization_url/token_url/client_id required)
   or credential_export, each with typed delivery tables. *)
let validate_gateway_delivery context value key =
  match get key value with
  | None -> Ok ()
  | Some delivery -> (
      let context = context ^ "." ^ key in
      let* () = require_table context delivery in
      (* Internally tagged on `kind`: unknown tag wins over buffered
         content; unknown-field / name / scheme errors then follow
         document order, missing name in the tail. *)
      match get "kind" delivery with
      | Some (T.String ("header" | "cookie" as kind)) ->
          let allowed =
            if kind = "header" then [ "kind"; "name"; "scheme" ]
            else [ "kind"; "name" ]
          in
          let* () =
            validate_fields_in_document_order
              ~unknown:
                (allowed, fun k -> err "unknown field `%s` in %s" k context)
              delivery
              [
                ( "name",
                  fun () -> validate_string_field context delivery "name" );
                ( "scheme",
                  fun () ->
                    if kind = "header" then
                      validate_string_field context delivery "scheme"
                    else Ok () );
              ]
          in
          if get "name" delivery = None then
            err "missing field `kind` or `name` in %s" context
          else Ok ()
      | Some v ->
          unknown_variant (context ^ ".kind") "one of `header`, `cookie`" v
      | None -> err "missing field `kind` or `name` in %s" context)

let validate_openai_delivery context value =
  match get "openai_delivery" value with
  | None -> Ok ()
  | Some delivery ->
      let context = context ^ ".openai_delivery" in
      let* () = require_table context delivery in
      (* OpenAiDelivery is internally tagged on kind (header
         only), so kind is required exactly like the gateway
         delivery kind; a name-only table matches no variant. *)
      let* () =
        validate_fields_in_document_order
          ~unknown:
            ( [ "kind"; "name" ],
              fun k -> err "unknown field `%s` in %s" k context )
          delivery
          [
            ( "kind",
              fun () ->
                match get "kind" delivery with
                | Some (T.String "header") -> Ok ()
                | Some v ->
                    unknown_variant (context ^ ".kind") "`header`" v
                | None -> Ok () );
            ("name", fun () -> validate_string_field context delivery "name");
          ]
      in
      validate_missing_fields context delivery [ "kind"; "name" ]

let validate_gateway_oauth context value =
  let* () = require_table context value in
  let oauth_keys =
    [
      "authorization_url";
      "device_authorization_url";
      "token_url";
      "client_id";
      "resource";
      "scopes";
      "redirect_port";
      "credentials_store";
    ]
  in
  match get "credential_export" value with
  | Some export
    when not (List.exists (fun key -> get key value <> None) oauth_keys) ->
      validate_fields_in_document_order
        ~unknown:
          ( [ "credential_export"; "delivery"; "openai_delivery" ],
            fun k -> err "unknown field `%s` in %s" k context )
        value
        [
          ( "credential_export",
            fun () ->
              validate_command_config (context ^ ".credential_export") export );
          ( "delivery",
            fun () -> validate_gateway_delivery context value "delivery" );
          ( "openai_delivery",
            fun () -> validate_openai_delivery context value );
        ]
  | _ ->
      let* () =
        validate_fields_in_document_order
          ~unknown:
            ( oauth_keys @ [ "delivery"; "openai_delivery" ],
              fun k -> err "unknown field `%s` in %s" k context )
          value
          (List.map
             (fun key ->
               (key, fun () -> validate_string_field context value key))
             [
               "authorization_url";
               "token_url";
               "client_id";
               "device_authorization_url";
               "resource";
             ]
          @ [
              ( "scopes",
                fun () ->
                  validate_string_list_field context value "scopes" );
              ( "redirect_port",
                fun () -> validate_opt_u16 context value "redirect_port" );
              ( "credentials_store",
                fun () ->
                  match get "credentials_store" value with
                  | None -> Ok ()
                  | Some v ->
                      validate_enum_field (context ^ ".credentials_store")
                        [ "keyring"; "file" ] v );
              ( "delivery",
                fun () -> validate_gateway_delivery context value "delivery" );
              ( "openai_delivery",
                fun () -> validate_openai_delivery context value );
            ])
      in
      validate_missing_fields context value
        [ "authorization_url"; "token_url"; "client_id" ]

(* ModelProviderInfo full typing.  Per-layer fragments are exempt
   (model_providers is removed before per-layer validation, as
   upstream); the merged table validates here.  Unknown keys are
   ignored, including the serde-skipped include_internal_metadata. *)
let validate_model_provider context value =
  let* () = require_table context value in
  validate_fields_in_document_order value
    (List.map
       (fun key -> (key, fun () -> validate_string_field context value key))
       [
         "name";
         "base_url";
         "model_catalog_url";
         "usage_url";
         "env_key";
         "env_key_instructions";
         "experimental_bearer_token";
         "project_id";
         "location";
         "credential_file";
       ]
    @ List.map
        (fun key -> (key, fun () -> validate_bool_field context value key))
        [
          "requires_openai_auth";
          "supports_websockets";
          "supports_standalone_web_search";
        ]
    @ List.map
        (fun key ->
          (key, fun () -> validate_opt_nonnegative_int context value key))
        [
          "request_max_retries";
          "stream_max_retries";
          "stream_idle_timeout_ms";
          "websocket_connect_timeout_ms";
        ]
    @ [
        ( "wire_api",
          fun () ->
            match get "wire_api" value with
            | None | Some (T.String "responses") -> Ok ()
            | Some (T.String "chat") ->
                err "%s" Prov.chat_wire_api_removed_error
            | Some v ->
                unknown_variant (context ^ ".wire_api") "`responses`" v );
        ( "auth",
          fun () ->
            match get "auth" value with
            | None -> Ok ()
            | Some auth ->
                let acontext = context ^ ".auth" in
                let* () = require_table acontext auth in
                let* () =
                  validate_fields_in_document_order auth
                    [
                      ( "command",
                        fun () ->
                          validate_string_field acontext auth "command" );
                      ( "args",
                        fun () ->
                          validate_string_list_field acontext auth "args" );
                      ( "timeout_ms",
                        fun () ->
                          validate_opt_nonzero_int acontext auth "timeout_ms" );
                      ( "refresh_interval_ms",
                        fun () ->
                          validate_opt_nonnegative_int acontext auth
                            "refresh_interval_ms" );
                      ( "cwd",
                        fun () ->
                          validate_string_field acontext auth "cwd" );
                    ]
                in
                if get "command" auth = None then
                  err "missing field `command`"
                else Ok () );
        ( "aws",
          fun () ->
            match get "aws" value with
            | None -> Ok ()
            | Some aws ->
                let acontext = context ^ ".aws" in
                let* () = require_table acontext aws in
                validate_fields_in_document_order aws
                  (List.map
                     (fun key ->
                       (key, fun () -> validate_string_field acontext aws key))
                     [ "profile"; "region" ]
                  @ List.map
                      (fun key ->
                        ( key,
                          fun () ->
                            match get key aws with
                            | None -> Ok ()
                            | Some command ->
                                validate_command_config
                                  (acontext ^ "." ^ key) command ))
                      [ "credential_export"; "auth_refresh" ]) );
        ( "capabilities",
          fun () ->
            match get "capabilities" value with
            | None -> Ok ()
            | Some capabilities ->
                let ccontext = context ^ ".capabilities" in
                let* () = require_table ccontext capabilities in
                validate_fields_in_document_order capabilities
                  (List.map
                     (fun key ->
                       ( key,
                         fun () ->
                           validate_bool_field ccontext capabilities key ))
                     [ "cyber_access_programs"; "external_web_access" ]
                  @ [
                      ( "remote_compaction",
                        fun () ->
                          match get "remote_compaction" capabilities with
                          | None -> Ok ()
                          | Some v ->
                              validate_enum_field
                                (ccontext ^ ".remote_compaction")
                                [ "unsupported"; "v2" ] v );
                    ]) );
        ( "gateway_oauth",
          fun () ->
            match get "gateway_oauth" value with
            | None -> Ok ()
            | Some gateway ->
                validate_gateway_oauth (context ^ ".gateway_oauth") gateway );
      ]
    @ List.map
        (fun key -> (key, fun () -> validate_string_map context value key))
        [ "query_params"; "http_headers"; "env_http_headers" ])

let validate_model_providers value =
  let* () = require_table "model_providers" value in
  fold_ok
    (fun (id, provider) ->
      validate_model_provider ("model_providers." ^ id) provider)
    (entries_of value)

(* Full typed decode validation of one requirements table. *)
let validate_requirements_toml raw =
  match raw with
  | T.Table entries ->
      (* ConfigRequirementsToml has no deny_unknown_fields: older
         clients ignore unknown top-level keys (upstream comment on
         workload_grants).  Entries deserialize in document order;
         an alias duplicate (network_proxy / experimental_network,
         features / feature_requirements) errors when the second
         spelling is encountered, after earlier entries have
         type-checked and before the second value does. *)
      let _ = requirements_fields in
      let seen_aliases = ref [] in
      (* Round 78: duplicated allowed_sandbox_modes /
         allowed_web_search_modes are duplicate-field errors at
         the second sighting, not two silent validations. *)
      let seen_mode_lists = ref [] in
      List.fold_left
        (fun acc (key, value) ->
          let* () = acc in
          let alias_group =
            match key with
            | "network_proxy" | "experimental_network" -> Some "network"
            | "features" | "feature_requirements" -> Some "features"
            | _ -> None
          in
          let* () =
            match alias_group with
            | Some group when List.mem group !seen_aliases ->
                if group = "network" then
                  err
                    "duplicate field `network` in requirements.toml \
                     (network_proxy / experimental_network)"
                else err "duplicate field `features` in requirements.toml"
            | Some group ->
                seen_aliases := group :: !seen_aliases;
                Ok ()
            | None -> Ok ()
          in
          let* () =
            if
              key = "allowed_sandbox_modes"
              || key = "allowed_web_search_modes"
            then
              if List.mem key !seen_mode_lists then
                err "duplicate field `%s` in requirements.toml" key
              else (
                seen_mode_lists := key :: !seen_mode_lists;
                Ok ())
            else Ok ()
          in
          match canonical_field key with
          | k when List.mem k bool_fields -> (
              match value with
              | T.Boolean _ -> Ok ()
              | v -> invalid_type v "a boolean" k)
          | k when List.mem k string_fields -> (
              match value with
              | T.String s
                when List.mem k
                       [ "sqlite_home"; "log_dir"; "model_catalog_json" ]
                     && String.contains s '\x00' ->
                  (* AbsolutePathBuf deserialize runs
                     validate_config_path_text *)
                  Error (unsupported_config_path s)
              | T.String _ -> Ok ()
              | v -> invalid_type v "a string" k)
          | k when List.mem k string_list_fields -> (
              match string_list_of_value value with
              | Some _ -> Ok ()
              | None -> string_list_error k value)
          | "cli_auth_credentials_store" ->
              validate_enum_field key
                [ "file"; "keyring"; "auto"; "ephemeral" ] value
          | "enforce_residency" -> validate_enum_field key [ "us" ] value
          | "allowed_login_methods" ->
              validate_enum_list key [ "chatgpt"; "api" ] value
          | "allowed_approval_policies" ->
              (* AskForApproval: plain strings plus the granular
                 table variant; "granular" alone is not a unit
                 variant upstream. *)
              (match value with
              | T.Array items ->
                  List.fold_left
                    (fun acc item ->
                      let* () = acc in
                      match item with
                      | T.String
                          ("untrusted" | "on-failure" | "on-request"
                          | "never") ->
                          Ok ()
                      | T.Table [ ("granular", config) ] ->
                          let* () =
                            require_table
                              "allowed_approval_policies.granular" config
                          in
                          let fields =
                            [
                              "sandbox_approval";
                              "rules";
                              "skill_approval";
                              "request_permissions";
                              "mcp_elicitations";
                            ]
                          in
                          let* () =
                            validate_fields_in_document_order config
                              (List.map
                                 (fun field ->
                                   ( field,
                                     fun () ->
                                       match get field config with
                                       | None | Some (T.Boolean _) -> Ok ()
                                       | Some v ->
                                           invalid_type v "a boolean"
                                             ("granular." ^ field) ))
                                 fields)
                          in
                          List.fold_left
                            (fun acc field ->
                              let* () = acc in
                              if get field config = None then
                                err
                                  "missing field `%s` in granular approval \
                                   config"
                                  field
                              else Ok ())
                            (Ok ())
                            [ "sandbox_approval"; "rules"; "mcp_elicitations" ]
                      | T.Table [ (other, _) ] ->
                          unknown_variant "allowed_approval_policies"
                            "one of `untrusted`, `on-failure`, \
                             `on-request`, `granular`, `never`"
                            (T.String other)
                      | v ->
                          unknown_variant "allowed_approval_policies"
                            "one of `untrusted`, `on-failure`, \
                             `on-request`, `never`, `granular`"
                            v)
                    (Ok ()) items
              | v -> invalid_type v "a list" "allowed_approval_policies")
          | "allowed_approvals_reviewers" ->
              validate_enum_list key approvals_reviewers value
          | "allowed_sandbox_modes" ->
              validate_enum_list key sandbox_modes value
          | "allowed_web_search_modes" ->
              validate_enum_list key web_search_modes value
          | "allowed_permission_profiles" ->
              let* () = require_table key value in
              List.fold_left
                (fun acc (name, v) ->
                  let* () = acc in
                  match v with
                  | T.Boolean _ -> Ok ()
                  | v ->
                      invalid_type v "a boolean"
                        ("allowed_permission_profiles." ^ name))
                (Ok ()) (entries_of value)
          | "remote_sandbox_config" -> validate_remote_sandbox_config value
          | "workspace_announcements" ->
              validate_workspace_announcements value
          | "application" -> validate_application value
          | "browser_use" -> validate_browser_use value
          | "computer_use" -> validate_computer_use value
          | "in_app_browser" ->
              (* no deny_unknown_fields upstream *)
              let* () = require_table "in_app_browser" value in
              (match
                 get "allow_external_browser_settings_import" value
               with
              | None | Some (T.Boolean _) -> Ok ()
              | Some v ->
                  invalid_type v "a boolean"
                    "in_app_browser.allow_external_browser_settings_import")
          | "windows" -> validate_windows value
          | "feature_requirements" -> validate_feature_requirements value
          | "apps" -> validate_apps value
          | "models" -> validate_models value
          | "marketplaces" -> validate_marketplaces value
          | "auto_review" ->
              let* () = require_table "auto_review" value in
              validate_fields_in_document_order value
                (List.map
                   (fun field ->
                     ( field,
                       fun () ->
                         validate_string_list_field "auto_review" value field
                     ))
                   [ "required_on_models"; "ignore_rules" ])
          | "feedback" ->
              (* schemars deny only; serde ignores unknown fields *)
              let* () = require_table "feedback" value in
              validate_bool_field "feedback" value "enabled"
          | "otel" -> validate_otel value
          | "gateway" -> validate_gateway_requirements value
          | "config_server" -> (
              match parse_config_server_table value with
              | Ok _ -> Ok ()
              | Error message -> Error message)
          | "hooks" -> validate_hooks_requirements value
          | "mcp_servers" -> validate_mcp_servers_map "mcp_servers" value
          | "plugins" -> validate_plugins_requirements value
          | "rules" -> validate_rules_requirements value
          | "network" ->
              (* serde rename = "network_proxy", alias =
                 "experimental_network": a plain [network] table is
                 an unknown top-level key and is ignored, however
                 ill-typed.  The canonical [network] spelling in a
                 composed raw table is synthesized by composition,
                 never read back as requirements input. *)
              if key = "network" then Ok ()
              else validate_network_requirements ~context:key value
          | "permissions" -> validate_permissions_toml value
          | "model_providers" -> validate_model_providers value
          | _ -> Ok ())
        (Ok ()) entries
  | v ->
      err "invalid type: %s, expected struct ConfigRequirementsToml"
        (T.unexpected v)

(* parse_layer_requirements (layer.rs): each layer is deserialized
   as ConfigRequirementsToml before composition, with
   model_providers removed (fragments may be incomplete until
   merged).  Ill-typed fields therefore fail naming the layer,
   even when a higher layer would override them; unknown
   top-level fields are ignored (no deny_unknown_fields). *)
let requirements_layer_typed_error value =
  (* Full ConfigRequirementsToml deserialize (round 19): every
     field is type/variant-checked per layer, not just the
     allowed_* lists decode_requirements reads.  Ill-typed
     fields fail naming the layer even when a higher layer
     would override them. *)
  let without_providers = table_remove_key "model_providers" value in
  match validate_requirements_toml without_providers with
  | Error message -> Some message
  | Ok () -> None

let prepare_requirements_layer ?hostname layer value =
  let source = layer.source in
  let parse_error message = Error (Parse_error { layer_source = source; message }) in
  match validate_and_normalize_application_layer value with
  | Error message -> parse_error message
  | Ok value ->
  if T.get "gateway" value <> None && not (is_local_managed_source source)
  then
    parse_error "gateway may only be configured in local managed requirements"
  else if is_enterprise_source source && T.get "config_server" value <> None
  then
    parse_error
      "config_server may only be configured in local managed requirements"
  else if
    is_enterprise_source source
    && List.exists
         (fun key ->
           match T.get key value with
           | Some table -> T.get "daemon_updates" table <> None
           | None -> false)
         [ "features"; "feature_requirements" ]
  then
    parse_error
      "features.daemon_updates may only be configured in local managed \
       requirements"
  else if
    (match T.get "otel" value with
    | Some otel ->
        T.get "headers_helper" otel <> None
        || T.get "headers_helper_refresh_interval_ms" otel <> None
    | None -> false)
    && not (is_local_managed_source source)
  then
    parse_error
      "OTel headers helpers may only be configured in local managed \
       requirements"
  else if
    match T.get_path [ "otel"; "headers_helper" ] value with
    | Some (T.String command) ->
        not
          (command <> "" && command.[0] = '/'
          && not (String.contains command '\x00'))
    | _ -> false
  then
    parse_error
      "otel.headers_helper must be an absolute executable path in managed \
       requirements"
  else if
    (* typed per-layer deserialize: [config_server] shape +
       validated_base_url, even if a higher layer replaces it *)
    match T.get "config_server" value with
    | Some table -> (
        match parse_config_server_table table with
        | Ok _ -> false
        | Error _ -> true)
    | None -> false
  then
    match T.get "config_server" value with
    | Some table -> (
        match parse_config_server_table table with
        | Error message -> parse_error message
        | Ok _ -> assert false)
    | None -> assert false
  else
    (* strip_cloud_auth_requirements (layer.rs): local-only auth
       fields are ignored before validating cloud policy, so an
       ill-typed one in an enterprise layer does not fail the
       per-layer deserialize. *)
    let value =
      if is_enterprise_source source then
        List.fold_left
          (fun acc key -> table_remove_key key acc)
          value local_only_auth_requirements
      else value
    in
    match requirements_layer_typed_error value with
    | Some message -> parse_error message
    | None ->
    (* A plain [network] table is an unknown top-level key
       (serde rename = "network_proxy"): it does not survive
       composition, where [network] is the synthesized mirror
       of the domain-composed network requirements. *)
    let value = table_remove_key "network" value in
    (* model_providers.<id>.auth.cwd resolves against the layer base *)
    let cwd_result =
      match T.get "model_providers" value with
      | Some (T.Table providers) ->
          List.fold_left
            (fun acc (id, provider) ->
              match acc with
              | Error _ as e -> e
              | Ok acc -> (
                  match T.get_path [ "auth"; "cwd" ] provider with
                  | Some (T.String cwd) ->
                      if
                        layer.base_dir = None
                        && not (cwd <> "" && cwd.[0] = '/')
                        && cwd <> "~"
                        && not
                             (String.length cwd > 1 && cwd.[0] = '~'
                             && cwd.[1] = '/')
                      then
                        parse_error
                          (Printf.sprintf
                             "model_providers.%s.auth.cwd: AbsolutePathBuf \
                              deserialized without a base path"
                             id)
                      else
                        let resolved =
                          resolve_requirements_path ~base_dir:layer.base_dir
                            cwd
                        in
                        let provider =
                          match T.get "auth" provider with
                          | Some auth ->
                              table_set_key "auth"
                                (table_set_key "cwd" (T.String resolved) auth)
                                provider
                          | None -> provider
                        in
                        Ok (acc @ [ (id, provider) ])
                  | Some v ->
                      parse_error
                        (Printf.sprintf
                           "model_providers.%s.auth.cwd: invalid type: %s, \
                            expected a string"
                           id (T.unexpected v))
                  | None -> Ok (acc @ [ (id, provider) ])))
            (Ok []) providers
      | _ -> Ok []
    in
    match cwd_result with
    | Error _ as e -> e
    | Ok providers ->
        let value =
          if providers = [] then value
          else table_set_key "model_providers" (T.Table providers) value
        in
        (* materialize_resolved_path_requirements: AbsolutePathBuf
           fields deserialize through path_context::resolve, so a
           relative spelling without a layer base (or a
           home-relative spelling without a home) fails the layer
           instead of passing through unresolved. *)
        let paths_result =
          List.fold_left
            (fun acc key ->
              match acc with
              | Error _ as e -> e
              | Ok acc -> (
                  match T.get key acc with
                  | Some (T.String path) -> (
                      match
                        resolve_config_path ~base_dir:layer.base_dir path
                      with
                      | Ok resolved ->
                          Ok (table_set_key key (T.String resolved) acc)
                      | Error message -> Error message)
                  | _ -> Ok acc))
            (Ok value)
            [ "sqlite_home"; "log_dir"; "model_catalog_json" ]
        in
        match paths_result with
        | Error message -> parse_error message
        | Ok value ->
        (* materialize_remote_sandbox_config: per-layer hostname
           selection replaces allowed_sandbox_modes and the
           selector table never survives composition *)
        let value =
          match T.get "remote_sandbox_config" value with
          | Some (T.Array entries) ->
              let matched =
                match hostname with
                | Some hostname -> (
                    match normalize_hostname hostname with
                    | Some hostname ->
                        List.find_map
                          (fun entry ->
                            let patterns =
                              Option.value
                                (string_list_of
                                   (T.get "hostname_patterns" entry))
                                ~default:[]
                            in
                            if
                              List.exists
                                (fun pattern ->
                                  match normalize_hostname pattern with
                                  | Some pattern ->
                                      hostname_matches_pattern ~pattern
                                        hostname
                                  | None -> false)
                                patterns
                            then T.get "allowed_sandbox_modes" entry
                            else None)
                          entries
                    | None -> None)
                | None -> None
              in
              let value = table_remove_key "remote_sandbox_config" value in
              (match matched with
              | Some modes -> table_set_key "allowed_sandbox_modes" modes value
              | None -> value)
          | _ -> value
        in
        (* permissions.filesystem.deny_read patterns deserialize
           through FilesystemDenyReadPattern::from_input against
           the layer base / $HOME: invalid patterns (missing
           base/home facts, glob syntax in the literal prefix or
           introduced by the facts, NUL) fail the layer with the
           upstream wording instead of resolving silently. *)
        let deny_read_result =
          match
            T.get_path [ "permissions"; "filesystem"; "deny_read" ] value
          with
          | Some (T.Array patterns) -> (
              let resolved =
                List.fold_left
                  (fun acc pattern ->
                    match (acc, pattern) with
                    | (Error _ as e), _ -> e
                    | Ok acc, T.String pattern -> (
                        match
                          deny_read_from_input ~base_dir:layer.base_dir
                            pattern
                        with
                        | Ok resolved -> Ok (acc @ [ T.String resolved ])
                        | Error message -> Error message)
                    | Ok acc, other -> Ok (acc @ [ other ]))
                  (Ok []) patterns
              in
              match resolved with
              | Error _ as e -> e
              | Ok resolved -> (
                  match T.get "permissions" value with
                  | Some permissions ->
                      let filesystem =
                        Option.value (T.get "filesystem" permissions)
                          ~default:(T.Table [])
                      in
                      Ok
                        (table_set_key "permissions"
                           (table_set_key "filesystem"
                              (table_set_key "deny_read"
                                 (T.Array resolved) filesystem)
                              permissions)
                           value)
                  | None -> Ok value))
          | _ -> Ok value
        in
        (match deny_read_result with
         | Error message -> parse_error message
         | Ok value ->
             (* feature alias rename overwrites a same-layer
                [features] *)
             let value =
               match T.get "feature_requirements" value with
               | Some features ->
                   table_set_key "features" features
                     (table_remove_key "feature_requirements" value)
               | None -> value
             in
             Ok value)

(* GatewayRequirementsToml::into_requirements (gateway.rs).
   The highest-priority enrollment expands into config_server +
   model_providers.gateway.  Inference OAuth selection, in
   priority order: the enrollment's own explicit OAuth wins;
   otherwise, when discovery has already run for this exact
   enrollment (resolution.configured = the enrolled server with
   its base_url normalized and trailing slashes trimmed), the
   discovered explicit OAuth is reused; otherwise the provider
   carries no gateway_oauth yet (bootstrap composition) while
   config_server keeps the discovery overrides for the policy
   fetch.  A resolution for any other enrollment is ignored.
   Returns the {config_server, model_providers.gateway} table. *)
let gateway_into_requirements ?resolution gateway =
  let ( let* ) = Result.bind in
  let replace_config_server message =
    let needle = "config_server" in
    let n = String.length needle and m = String.length message in
    let buf = Buffer.create m in
    let rec go i =
      if i >= m then ()
      else if i + n <= m && String.sub message i n = needle then (
        Buffer.add_string buf "gateway";
        go (i + n))
      else (
        Buffer.add_char buf message.[i];
        go (i + 1))
    in
    go 0;
    Buffer.contents buf
  in
  let* entries =
    match gateway with
    | T.Table entries -> Ok entries
    | v ->
        Error
          (Printf.sprintf "invalid type: %s, expected struct \
                           GatewayRequirementsToml"
             (T.unexpected v))
  in
  let* () =
    match
      List.find_opt
        (fun (k, _) ->
          not
            (List.mem k
               [ "name"; "base_url"; "requires_openai_auth"; "auth" ]))
        entries
    with
    | Some (k, _) ->
        Error
          (Printf.sprintf
             "unknown field `%s`, expected `name`, `base_url`, \
              `requires_openai_auth` or `auth`"
             k)
    | None -> Ok ()
  in
  let* base_url =
    match T.get "base_url" gateway with
    | Some (T.String s) -> Ok s
    | Some v ->
        Error
          (Printf.sprintf "invalid type: %s, expected a string for key \
                           `base_url`"
             (T.unexpected v))
    | None -> Error "missing field `base_url`"
  in
  let* name =
    match T.get "name" gateway with
    | None -> Ok None
    | Some (T.String s) -> Ok (Some s)
    | Some v ->
        Error
          (Printf.sprintf
             "invalid type: %s, expected a string for key `name`"
             (T.unexpected v))
  in
  let* requires_openai_auth =
    match T.get "requires_openai_auth" gateway with
    | None -> Ok false
    | Some (T.Boolean b) -> Ok b
    | Some v ->
        Error
          (Printf.sprintf
             "invalid type: %s, expected a boolean for key \
              `requires_openai_auth`"
             (T.unexpected v))
  in
  (* auth: delivery (GatewayOAuthDelivery, default header
     Authorization/Bearer) + flattened ConfigServerOAuth *)
  let* delivery, oauth =
    match T.get "auth" gateway with
    | None -> Ok (Prov.default_gateway_delivery, None)
    | Some (T.Table _ as auth) ->
        let* delivery = Prov.decode_delivery auth in
        let* oauth =
          match parse_configured_oauth ~extra_keys:[ "delivery" ] auth with
          | Ok oauth -> Ok oauth
          | Error message -> Error ("gateway.auth: " ^ message)
        in
        Ok (delivery, Some oauth)
    | Some v ->
        Error
          (Printf.sprintf "invalid type: %s, expected struct GatewayAuth"
             (T.unexpected v))
  in
  (* ConfigServer::validated_base_url, errors renamed to gateway;
     the enrolled server keeps the normalized, slash-trimmed root *)
  let* root =
    match validated_configured_base_url { base_url; oauth } with
    | Error e -> Error (replace_config_server e)
    | Ok url ->
        let rec trim s =
          if s <> "" && s.[String.length s - 1] = '/' then
            trim (String.sub s 0 (String.length s - 1))
          else s
        in
        Ok (trim url)
  in
  let server = { base_url = root; oauth } in
  (* explicit enrollment OAuth first, then the discovery
     resolution for this exact enrollment *)
  let selected_auth =
    match oauth with
    | Some (Gateway_explicit_oauth oauth) -> Some oauth
    | _ -> (
        match resolution with
        | Some resolution when resolution.configured = server ->
            resolution.resolved_oauth
        | _ -> None)
  in
  let name = String.trim (Option.value name ~default:"Gateway") in
  if
    name = "" || Prov.uses_builtin_auth name
    || String.lowercase_ascii name = "azure"
  then
    Error "gateway.name must be a non-empty, non-reserved provider name"
  else
    let gateway_oauth =
      match selected_auth with
      | Some oauth ->
          Some
            (Prov.Oauth
               {
                 Prov.authorization_url = oauth.Prov.authorization_url;
                 device_authorization_url =
                   oauth.Prov.device_authorization_url;
                 token_url = oauth.Prov.token_url;
                 client_id = oauth.Prov.client_id;
                 resource = oauth.Prov.resource;
                 scopes = oauth.Prov.scopes;
                 redirect_port = oauth.Prov.redirect_port;
                 credentials_store = oauth.Prov.credentials_store;
                 delivery;
                 openai_delivery = None;
               })
      | _ -> None
    in
    let provider =
      {
        Prov.default_provider with
        Prov.name;
        base_url = Some (root ^ "/v1");
        model_catalog_url = Some (root ^ "/v1/models");
        usage_url = Some (root ^ "/v1/usage/me");
        wire_api = Prov.Responses;
        requires_openai_auth;
        gateway_oauth;
      }
    in
    match Prov.validate provider with
    | Error e -> Error e
    | Ok () ->
        let opt_string key = function
          | Some s -> [ (key, T.String s) ]
          | None -> []
        in
        let delivery_toml =
          match delivery with
          | Prov.Header { name; scheme } ->
              T.Table
                [
                  ("kind", T.String "header");
                  ("name", T.String name);
                  ("scheme", T.String scheme);
                ]
          | Prov.Cookie { name } ->
              T.Table [ ("kind", T.String "cookie"); ("name", T.String name) ]
        in
        let oauth_toml =
          match oauth with
          | None -> []
          | Some (Gateway_explicit_oauth oauth) ->
              [
                ( "oauth",
                  T.Table
                    ([
                       ("authorization_url", T.String oauth.Prov.authorization_url);
                       ("token_url", T.String oauth.Prov.token_url);
                     ]
                    @ opt_string "device_authorization_url"
                        oauth.Prov.device_authorization_url
                    @ [ ("client_id", T.String oauth.Prov.client_id) ]
                    @ opt_string "resource" oauth.Prov.resource
                    @ [
                        ( "scopes",
                          T.Array (List.map (fun s -> T.String s) oauth.Prov.scopes)
                        );
                      ]
                    @ (match oauth.Prov.redirect_port with
                      | Some port -> [ ("redirect_port", T.Integer (Int64.of_int port)) ]
                      | None -> [])) );
              ]
          | Some
              (Gateway_discover_oauth
                 { client_id; scopes; resource; redirect_port;
                   device_authorization_url = device_url }) ->
              [
                ( "oauth",
                  T.Table
                    (opt_string "client_id" client_id
                    @ (match scopes with
                      | Some scopes ->
                          [
                            ( "scopes",
                              T.Array (List.map (fun s -> T.String s) scopes) );
                          ]
                      | None -> [])
                    @ opt_string "resource" resource
                    @ (match redirect_port with
                      | Some port -> [ ("redirect_port", T.Integer (Int64.of_int port)) ]
                      | None -> [])
                    @ opt_string "device_authorization_url" device_url) );
              ]
        in
        let gateway_oauth_toml =
          match gateway_oauth with
          | None -> []
          | Some (Prov.Oauth settings) ->
              [
                ( "gateway_oauth",
                  T.Table
                    ([
                       ( "authorization_url",
                         T.String settings.Prov.authorization_url );
                     ]
                    @ opt_string "device_authorization_url"
                        settings.Prov.device_authorization_url
                    @ [
                        ("token_url", T.String settings.Prov.token_url);
                        ("client_id", T.String settings.Prov.client_id);
                      ]
                    @ opt_string "resource" settings.Prov.resource
                    @ [
                        ( "scopes",
                          T.Array
                            (List.map (fun s -> T.String s) settings.Prov.scopes)
                        );
                      ]
                    @ (match settings.Prov.redirect_port with
                      | Some port ->
                          [ ("redirect_port", T.Integer (Int64.of_int port)) ]
                      | None -> [])
                    (* credentials_store: skip_serializing_if keyring *)
                    @ (match settings.Prov.credentials_store with
                      | Prov.File ->
                          [ ("credentials_store", T.String "file") ]
                      | Prov.Keyring -> [])
                    @ [ ("delivery", delivery_toml) ]) );
              ]
          | Some (Prov.Export _) -> []
        in
        Ok
          (T.Table
             [
               ("config_server", T.Table (("base_url", T.String root) :: oauth_toml));
               ( "model_providers",
                 T.Table
                   [
                     ( "gateway",
                       T.Table
                         ([
                            ("name", T.String name);
                            ("base_url", T.String (root ^ "/v1"));
                            ( "model_catalog_url",
                              T.String (root ^ "/v1/models") );
                            ("usage_url", T.String (root ^ "/v1/usage/me"));
                            ("wire_api", T.String "responses");
                            ( "requires_openai_auth",
                              T.Boolean requires_openai_auth );
                            ("supports_websockets", T.Boolean false);
                            ("supports_standalone_web_search", T.Boolean false);
                          ]
                         @ gateway_oauth_toml) );
                   ] );
             ])

(* gateway::expand: the highest-priority enrollment wins; lower
   non-enterprise layers lose provider selection/definition keys;
   a separate config_server or model_providers.gateway anywhere
   conflicts.  Returns layers with [gateway] removed and the
   enrollment merged into its layer, plus the gateway source. *)
let expand_gateway_layers ?resolution layers =
  let indexed = List.mapi (fun i layer -> (i, layer)) layers in
  let enrollment =
    List.fold_left
      (fun acc (index, (layer, value)) ->
        match (acc, T.get "gateway" value) with
        | Error _ as e, _ -> e
        | Ok _, None -> acc
        | Ok _, Some gateway -> (
            match gateway_into_requirements ?resolution gateway with
            | Error message ->
                Error (Parse_error { layer_source = layer.source; message })
            | Ok requirements -> Ok (Some (index, requirements, layer.source))))
      (Ok None) indexed
  in
  match enrollment with
  | Error _ as e -> e
  | Ok None ->
      Ok
        ( List.map
            (fun (layer, value) -> (layer, table_remove_key "gateway" value))
            layers,
          None )
  | Ok (Some (enrollment_index, requirements, gateway_source)) ->
      let rec go position acc = function
        | [] -> Ok (List.rev acc)
        | (layer, value) :: rest ->
            let value =
              if
                position < enrollment_index
                && not (is_enterprise_source layer.source)
              then
                value
                |> table_remove_key "allowed_model_providers"
                |> table_remove_key "model_provider"
                |> table_remove_key "model_providers"
              else value
            in
            let conflict =
              if T.get "config_server" value <> None then
                Some "config_server"
              else if T.get_path [ "model_providers"; "gateway" ] value <> None
              then Some "model_providers.gateway"
              else None
            in
            (match conflict with
            | Some field ->
                Error
                  (Conflict_error
                     {
                       field;
                       existing_source = gateway_source;
                       incoming_source = layer.source;
                       message =
                         Printf.sprintf
                           "[gateway] supplies %s; remove the separate \
                            requirement"
                           field;
                     })
            | None ->
                let value = table_remove_key "gateway" value in
                let value =
                  if position = enrollment_index then
                    Codex_config_merge.merge_toml_values value requirements
                  else value
                in
                go (position + 1) ((layer, value) :: acc) rest)
      in
      (match go 0 [] layers with
      | Error _ as e -> e
      | Ok layers -> Ok (layers, Some gateway_source))

(* gateway::extend_mdm_allowlist + include_gateway, over the merged
   table.  [layers] are the post-expansion layers low-to-high. *)
let include_gateway_requirements ~bootstrap ~gateway_source ~layers merged =
  match gateway_source with
  | None -> Ok merged
  | Some gateway_source ->
      let string_list value =
        match value with
        | Some (T.Array xs) ->
            Some
              (List.filter_map (function T.String s -> Some s | _ -> None) xs)
        | _ -> None
      in
      let allowed = string_list (T.get "allowed_model_providers" merged) in
      let mdm_gateway =
        match gateway_source with
        | Mdm_managed_preferences _ -> true
        | _ -> false
      in
      let allowed =
        match (mdm_gateway, allowed) with
        | true, Some allowed ->
            (* only the highest enterprise layer extends the list *)
            let server =
              List.fold_left
                (fun acc (layer, value) ->
                  if is_enterprise_source layer.source then
                    match string_list (T.get "allowed_model_providers" value) with
                    | Some _ as found -> found
                    | None -> acc
                  else acc)
                None layers
            in
            (match server with
            | None -> Some allowed
            | Some server ->
                Some
                  (allowed
                  @ List.filter (fun id -> not (List.mem id allowed)) server))
        | _ -> allowed
      in
      let manages_chatgpt_route =
        match allowed with
        | None -> false
        | Some ids ->
            List.exists
              (fun id ->
                id = "openai"
                ||
                match T.get_path [ "model_providers"; id ] merged with
                | Some provider ->
                    T.get "name" provider = Some (T.String "OpenAI")
                    && (match T.get "base_url" provider with
                       | None -> true
                       | Some (T.String url) ->
                           let trimmed =
                             let rec strip s =
                               if s <> "" && s.[String.length s - 1] = '/' then
                                 strip (String.sub s 0 (String.length s - 1))
                               else s
                             in
                             strip url
                           in
                           trimmed = "https://chatgpt.com/backend-api/codex"
                       | _ -> false)
                | None -> false)
              ids
      in
      let merged =
        if mdm_gateway && manages_chatgpt_route then
          let chatgpt_source =
            List.fold_left
              (fun acc (layer, value) ->
                if T.get "chatgpt_base_url" value <> None then
                  Some layer.source
                else acc)
              None layers
          in
          if chatgpt_source <> None && chatgpt_source <> Some gateway_source
          then table_remove_key "chatgpt_base_url" merged
          else merged
        else merged
      in
      let allowed =
        "gateway"
        :: List.filter (fun id -> id <> "gateway")
             (Option.value allowed ~default:[])
      in
      if bootstrap then
        Ok
          (merged
          |> table_set_key "allowed_model_providers"
               (T.Array [ T.String "gateway" ])
          |> table_set_key "model_provider" (T.String "gateway"))
      else
        let pin =
          match T.get "model_provider" merged with
          | Some (T.String pin) -> Some pin
          | _ -> None
        in
        (match pin with
        | Some pin when not (List.mem pin allowed) ->
            let pin_source =
              List.fold_left
                (fun acc (layer, value) ->
                  if T.get "model_provider" value <> None then
                    Some layer.source
                  else acc)
                None layers
              |> Option.value ~default:Unknown
            in
            Error
              (Conflict_error
                 {
                   field = "model_provider";
                   existing_source = gateway_source;
                   incoming_source = pin_source;
                   message =
                     "model_provider must be gateway or listed in \
                      allowed_model_providers";
                 })
        | _ ->
            let merged =
              table_set_key "allowed_model_providers"
                (T.Array (List.map (fun id -> T.String id) allowed))
                merged
            in
            if pin = None && List.length allowed = 1 then
              Ok (table_set_key "model_provider" (T.String "gateway") merged)
            else Ok merged)

(* hooks::HookMergeState (Linux: managed_dir is the active field):
   event groups append high-priority-first, an active managed-dir
   conflict fails closed, the inactive windows dir is first-filled
   (highest layer wins). *)
(* protocol hooks HookEventsToml field names: PascalCase renames
   only, so snake_case spellings are unknown keys the flatten
   struct drops, exactly like any other unknown key. *)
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

type hook_directory_field = Managed_dir | Windows_managed_dir

let compose_hooks_requirements ?(hook_directory_field = Managed_dir) layers
    merged =
  let high_to_low = List.rev layers in
  let result =
    List.fold_left
      (fun acc (layer, value) ->
        match acc with
        | Error _ as e -> e
        | Ok (managed_dir, managed_source, windows_dir, windows_source, events)
          -> (
            match T.get "hooks" value with
            | Some (T.Table _ as hooks) ->
                let incoming_managed =
                  match T.get "managed_dir" hooks with
                  | Some (T.String s) -> Some s
                  | _ -> None
                in
                let incoming_windows =
                  match T.get "windows_managed_dir" hooks with
                  | Some (T.String s) -> Some s
                  | _ -> None
                in
                let incoming_events =
                  List.filter_map
                    (fun event ->
                      match T.get event hooks with
                      | Some (T.Array xs) when xs <> [] -> Some (event, xs)
                      | _ -> None)
                    hook_event_names
                in
                if
                  incoming_managed = None && incoming_windows = None
                  && incoming_events = []
                then acc
                else
                  let active_existing, active_source, active_incoming,
                      active_field =
                    match hook_directory_field with
                    | Managed_dir ->
                        ( managed_dir,
                          managed_source,
                          incoming_managed,
                          "hooks.managed_dir" )
                    | Windows_managed_dir ->
                        ( windows_dir,
                          windows_source,
                          incoming_windows,
                          "hooks.windows_managed_dir" )
                  in
                  (match (active_existing, active_incoming) with
                  | Some existing, Some incoming when existing <> incoming ->
                      Error
                        (Conflict_error
                           {
                             field = active_field;
                             existing_source =
                               Option.value active_source
                                 ~default:layer.source;
                             incoming_source = layer.source;
                             message =
                               Printf.sprintf "`%s` conflicts with `%s`"
                                 existing incoming;
                           })
                  | _ ->
                      let managed_dir, managed_source =
                        match (managed_dir, incoming_managed) with
                        | None, Some _ ->
                            (incoming_managed, Some layer.source)
                        | _ -> (managed_dir, managed_source)
                      in
                      let windows_dir, windows_source =
                        match (windows_dir, incoming_windows) with
                        | None, Some _ ->
                            (incoming_windows, Some layer.source)
                        | _ -> (windows_dir, windows_source)
                      in
                      let events =
                        List.fold_left
                          (fun events (event, xs) ->
                            let existing =
                              Option.value (List.assoc_opt event events)
                                ~default:[]
                            in
                            (event, existing @ xs)
                            :: List.filter (fun (e, _) -> e <> event) events)
                          events incoming_events
                      in
                      Ok
                        ( managed_dir,
                          managed_source,
                          windows_dir,
                          windows_source,
                          events ))
            | _ -> acc))
      (Ok (None, None, None, None, []))
      high_to_low
  in
  match result with
  | Error _ as e -> e
  | Ok (managed_dir, _, windows_dir, _, events) ->
      if managed_dir = None && windows_dir = None && events = [] then
        Ok (table_remove_key "hooks" merged)
      else
        let entries =
          (match managed_dir with
          | Some dir -> [ ("managed_dir", T.String dir) ]
          | None -> [])
          @ (match windows_dir with
            | Some dir -> [ ("windows_managed_dir", T.String dir) ]
            | None -> [])
          @ List.filter_map
              (fun event ->
                match List.assoc_opt event events with
                | Some xs -> Some (event, T.Array xs)
                | None -> None)
              hook_event_names
        in
        Ok (table_set_key "hooks" (T.Table entries) merged)

(* merge_otel_requirements (config_requirements.rs): exact fields
   replace atomically per layer (exporters whole, so a higher
   exporter drops lower headers), span/resource attributes merge
   key-wise, tracestate merges per member; empty metadata maps
   contribute nothing and are dropped, an otel table with no
   contributing field composes to absent.  Relative TLS paths in
   an exporter resolve against the owning layer base_dir
   (requirements_layers/layer.rs materialization). *)
let otel_exact_fields =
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

let resolve_otel_tls_paths base_dir exporter =
  let resolve_path value =
    match (base_dir, value) with
    | Some base, T.String path
      when path <> "" && path.[0] <> '/' ->
        T.String (base ^ "/" ^ path)
    | _ -> value
  in
  let rec go value =
    match value with
    | T.Table entries ->
        T.Table
          (List.map
             (fun (k, v) ->
               if k = "tls" then
                 match v with
                 | T.Table tls ->
                     ( k,
                       T.Table
                         (List.map (fun (tk, tv) -> (tk, resolve_path tv)) tls)
                     )
                 | other -> (k, other)
               else (k, go v))
             entries)
    | other -> other
  in
  go exporter

let compose_otel_requirements layers merged =
  let entries_of = function T.Table entries -> entries | _ -> [] in
  let merge_string_map existing incoming =
    List.fold_left
      (fun acc (k, v) -> (k, v) :: List.filter (fun (ek, _) -> ek <> k) acc)
      existing (entries_of incoming)
  in
  let exact = ref [] in
  let span = ref [] in
  let resource = ref [] in
  let tracestate = ref [] in
  List.iter
    (fun (layer, value) ->
      match T.get "otel" value with
      | Some (T.Table _ as otel) ->
          List.iter
            (fun field ->
              match T.get field otel with
              | Some v ->
                  let v =
                    if
                      List.mem field
                        [ "exporter"; "trace_exporter"; "metrics_exporter" ]
                    then resolve_otel_tls_paths layer.base_dir v
                    else v
                  in
                  exact :=
                    (field, v)
                    :: List.filter (fun (k, _) -> k <> field) !exact
              | None -> ())
            otel_exact_fields;
          (match T.get "span_attributes" otel with
          | Some (T.Table (_ :: _) as attrs) ->
              span := merge_string_map !span attrs
          | _ -> ());
          (match T.get "resource_attributes" otel with
          | Some (T.Table (_ :: _) as attrs) ->
              resource := merge_string_map !resource attrs
          | _ -> ());
          (match T.get "tracestate" otel with
          | Some (T.Table members) ->
              List.iter
                (fun (member, attrs) ->
                  match attrs with
                  | T.Table (_ :: _) ->
                      let existing =
                        Option.value (List.assoc_opt member !tracestate)
                          ~default:[]
                      in
                      tracestate :=
                        (member, merge_string_map existing attrs)
                        :: List.filter (fun (k, _) -> k <> member) !tracestate
                  | _ -> ())
                members
          | _ -> ())
      | _ -> ())
    layers;
  let metadata =
    (if !span = [] then [] else [ ("span_attributes", T.Table !span) ])
    @ (if !resource = [] then []
       else [ ("resource_attributes", T.Table !resource) ])
    @
    if !tracestate = [] then []
    else
      [
        ( "tracestate",
          T.Table
            (List.map (fun (m, attrs) -> (m, T.Table attrs)) !tracestate) );
      ]
  in
  let fields = !exact @ metadata in
  if fields = [] then table_remove_key "otel" merged
  else table_set_key "otel" (T.Table fields) merged

(* Layers compose lowest precedence first, highest last; TOML merge
   policy matches config (scalar/list replace, tables recursive) via
   Codex_config_merge.  Domain exceptions transcribed: rules.prefix_rules
   and auto_review.required_on_models union high-priority-first,
   permissions.filesystem.deny_read union high-priority-first. *)
let compose_requirements ?(bootstrap = false) ?resolution
    ?(hook_directory_field = Managed_dir) ~hostname layers =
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
            | Ok value -> (
                match prepare_requirements_layer ?hostname layer value with
                | Error _ as e -> e
                | Ok value -> Ok (acc @ [ (layer, value) ]))))
      (Ok []) layers
  in
  match parsed with
  | Error e -> Error e
  | Ok [] -> Ok None
  | Ok layers -> (
      match expand_gateway_layers ?resolution layers with
      | Error _ as e -> e
      | Ok (layers, gateway_source) ->
      let merged =
        List.fold_left
          (fun acc (_layer, value) ->
            (* config_server is replaced as a whole: endpoint and
               credentials must come from the same layer *)
            let acc =
              if T.get "config_server" value <> None then
                table_remove_key "config_server" acc
              else acc
            in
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
                | Error message ->
                    Error
                      (Parse_error
                         { layer_source = layer.source; message })
                | Ok () -> (
                    (* layer.rs: legacy and permissions.network in
                       one layer must describe the same policy *)
                    let legacy =
                      match T.get "network_proxy" value with
                      | Some _ as v -> v
                      | None -> T.get "experimental_network" value
                    in
                    let nested =
                      T.get_path [ "permissions"; "network" ] value
                    in
                    match (legacy, nested) with
                    | Some legacy, Some nested -> (
                        match
                          ( decode_network_requirements legacy,
                            decode_network_requirements nested )
                        with
                        | Ok legacy, Ok nested
                          when not
                                 (network_describes_same_policy legacy
                                    nested) ->
                            Error
                              (Parse_error
                                 {
                                   layer_source = layer.source;
                                   message =
                                     "legacy and permissions.network \
                                      requirements must describe the \
                                      same network policy";
                                 })
                        | _ -> Ok ())
                    | _ -> Ok ())))
          (Ok ()) layers
      in
      (match layer_validation with
      | Error e -> Error e
      | Ok () -> (
          match compose_network_requirements layers with
          | Error e -> Error e
          | Ok network ->
              let merged = compose_otel_requirements layers merged in
              let merged =
                match network with
                | None -> merged
                | Some (network, _source) ->
                    (* into_toml public view: canonical [network]
                       plus the permissions.network mirror; the
                       legacy alias tables do not survive. *)
                    let network_toml = network_requirements_to_toml network in
                    let merged =
                      table_remove_key "network_proxy"
                        (table_remove_key "experimental_network" merged)
                    in
                    let merged = set_path merged [ "network" ] network_toml in
                    set_path merged [ "permissions"; "network" ] network_toml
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
              (match
                compose_hooks_requirements ~hook_directory_field layers merged
              with
              | Error _ as e -> e
              | Ok merged -> (
                  match
                    include_gateway_requirements ~bootstrap ~gateway_source
                      ~layers merged
                  with
                  | Error _ as e -> e
                  | Ok merged ->
                      if merged = T.Table [] then Ok None
                      else
                        let merged =
                          match
                            T.get_path [ "application"; "network" ] merged
                          with
                          | Some network
                            when T.get "enabled" network = None ->
                              let application =
                                Option.value (T.get "application" merged)
                                  ~default:(T.Table [])
                              in
                              table_set_key "application"
                                (table_set_key "network"
                                   (table_set_key "enabled"
                                      (T.Boolean true) network)
                                   application)
                                merged
                          | _ -> merged
                        in
                        let source =
                          composite_source
                            (List.rev (List.map (fun (l, _) -> l.source) layers))
                        in
                        (match
                           (* composed deserialize (stack.rs): the
                              merged table is deserialized as
                              ConfigRequirementsToml again, so a
                              merge that only becomes ill-typed
                              once combined still fails.  The
                              synthesized network mirrors are not
                              part of upstream's merged regular
                              TOML (network is domain-composed and
                              stripped), so they are removed here;
                              an empty mirror would otherwise trip
                              the shared-table rename error. *)
                           let merged_for_validation =
                             let merged =
                               table_remove_key "network" merged
                             in
                             match T.get "permissions" merged with
                             | Some permissions ->
                                 table_set_key "permissions"
                                   (table_remove_key "network"
                                      permissions)
                                   merged
                             | None -> merged
                           in
                           match
                             validate_requirements_toml
                               merged_for_validation
                           with
                           | Error message -> Error message
                           | Ok () -> decode_requirements ~source merged
                         with
                        | Ok req ->
                            let field_sources =
                              List.map
                                (fun (field, default_source) ->
                                  (* source_for_top_level_keys (stack.rs):
                                     a table-valued winning field is
                                     attributed to every contributing
                                     table layer, high-to-low composite;
                                     config_server and non-table winners
                                     keep the winning layer alone.  The
                                     features/feature_requirements alias
                                     pair counts as one field. *)
                                  let keys =
                                    if field = "features" then
                                      [ "features"; "feature_requirements" ]
                                    else [ field ]
                                  in
                                  let matching =
                                    List.filter_map
                                      (fun (layer, value) ->
                                        List.find_map
                                          (fun key -> T.get key value)
                                          keys
                                        |> Option.map (fun v ->
                                               (layer.source, v)))
                                      layers
                                  in
                                  let mdm_gateway_allowlist_source =
                                    (* extend_mdm_allowlist (gateway.rs):
                                       when MDM enrolls a gateway, only
                                       the effective (highest) enterprise
                                       server list may extend the MDM
                                       allowlist; if it adds providers,
                                       the field source becomes
                                       composite([mdm, server]). *)
                                    if field <> "allowed_model_providers"
                                    then None
                                    else
                                      let ids_of = function
                                        | T.Array xs ->
                                            List.filter_map
                                              (function
                                                | T.String id -> Some id
                                                | _ -> None)
                                              xs
                                        | _ -> []
                                      in
                                      let gateway_enrolled =
                                        match gateway_source with
                                        | Some
                                            (Mdm_managed_preferences _) ->
                                            true
                                        | _ -> false
                                      in
                                      match List.rev matching with
                                      | ( (Mdm_managed_preferences _ as
                                           mdm_source),
                                          winning_value )
                                        :: _
                                        when gateway_enrolled -> (
                                          let winning_ids =
                                            ids_of winning_value
                                          in
                                          match
                                            List.find_opt
                                              (fun (source, _) ->
                                                match source with
                                                | Enterprise_managed _ ->
                                                    true
                                                | _ -> false)
                                              (List.rev matching)
                                          with
                                          | Some (server_source, server_value)
                                            when List.exists
                                                   (fun id ->
                                                     not
                                                       (List.mem id
                                                          winning_ids))
                                                   (ids_of server_value) ->
                                              Some
                                                (composite_source
                                                   [ mdm_source;
                                                     server_source ])
                                          | _ -> None)
                                      | _ -> None
                                  in
                                  let source =
                                    match mdm_gateway_allowlist_source with
                                    | Some source -> source
                                    | None ->
                                    if field = "auto_review" then
                                      (* AutoReviewModelsMergeState
                                         (models.rs): the source
                                         composite covers only layers
                                         that contribute a new slug,
                                         high-to-low; an empty
                                         required_on_models layer
                                         contributes nothing. *)
                                      let _, contributors =
                                        List.fold_left
                                          (fun (seen, contributors)
                                               (source, value) ->
                                            let slugs =
                                              match
                                                T.get "required_on_models"
                                                  value
                                              with
                                              | Some (T.Array xs) ->
                                                  List.filter_map
                                                    (function
                                                      | T.String s -> Some s
                                                      | _ -> None)
                                                    xs
                                              | _ -> []
                                            in
                                            let fresh =
                                              List.filter
                                                (fun slug ->
                                                  not (List.mem slug seen))
                                                slugs
                                            in
                                            if fresh = [] then
                                              (seen, contributors)
                                            else
                                              ( seen @ fresh,
                                                contributors @ [ source ] ))
                                          ([], []) (List.rev matching)
                                      in
                                      match contributors with
                                      | [] -> default_source
                                      | _ -> composite_source contributors
                                    else
                                      match List.rev matching with
                                      | [] -> default_source
                                    | (winning_source, winning_value) :: _ ->
                                        if
                                          List.mem field
                                            [ "application"; "in_app_browser" ]
                                        then
                                          (* domain-merged whole tables:
                                             the highest non-empty table
                                             layer owns the field; an
                                             empty table is unconfigured *)
                                          match
                                            List.find_opt
                                              (fun (_, value) ->
                                                match value with
                                                | T.Table entries ->
                                                    entries <> []
                                                | _ -> true)
                                              (List.rev matching)
                                          with
                                          | Some (source, _) -> source
                                          | None -> winning_source
                                        else if
                                          field = "config_server"
                                          || (match winning_value with
                                             | T.Table _ -> false
                                             | _ -> true)
                                        then winning_source
                                        else
                                          let table_sources =
                                            List.rev matching
                                            |> List.filter_map
                                                 (fun (source, value) ->
                                                   match value with
                                                   | T.Table _ -> Some source
                                                   | _ -> None)
                                          in
                                          if List.length table_sources > 1
                                          then
                                            composite_source table_sources
                                          else winning_source
                                  in
                                  (field, source))
                                req.field_sources
                            in
                            Ok
                              (Some
                                 (apply_remote_sandbox_config
                                    { req with field_sources } hostname))
                        | Error message ->
                            Error (Composed_parse_error { message })))))))

(* compose_requirements_with_config_server (stack.rs): with no
   applied config server the composition is the bootstrap one
   (gateway pinned, allowlist truncated to it, sessions still
   require the fetched policy); with a configured-but-unresolved
   server there is no discovery reuse yet; with a resolution,
   gateway expansion reuses its discovered OAuth for the
   matching enrollment. *)
(* compose_requirements_with_hostname_resolver (stack.rs): hostname
   lookup may block on DNS, so the resolver runs only when some
   layer carries remote_sandbox_config selectors, and at most once
   however many such layers there are. *)
let compose_requirements_with_hostname_resolver ~hostname_resolver layers =
  let needs_hostname =
    List.exists
      (fun layer ->
        match T.parse layer.contents with
        | Ok value -> T.get "remote_sandbox_config" value <> None
        | Error _ -> false)
      layers
  in
  let hostname = if needs_hostname then hostname_resolver () else None in
  compose_requirements ~hostname layers

let compose_requirements_with_config_server ~hostname ~applied layers =
  compose_requirements ~bootstrap:(applied = None)
    ?resolution:
      (match applied with
      | Some applied -> bundle_config_server_resolution applied
      | None -> None)
    ~hostname layers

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
            ~source:(field_source req "allowed_approval_policies") ~show:approval_debug policies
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
            ~source:(field_source req "allowed_approvals_reviewers") ~show:reviewer_debug reviewers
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
                 requirement_source = (field_source req "allowed_sandbox_modes");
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
                     requirement_source = (field_source req "allowed_sandbox_modes");
                   })
          in
          (match constrained_new Ty.Read_only validator with
          | Ok constrained ->
              Ok { constrained; source = Some (field_source req "allowed_sandbox_modes") }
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
                   requirement_source = (field_source req "allowed_web_search_modes");
                 })
        in
        (match constrained_new initial validator with
        | Ok constrained -> Ok { constrained; source = Some (field_source req "allowed_web_search_modes") }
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
                       requirement_source = (field_source req "windows");
                     })
          in
          (match constrained_new initial validator with
          | Ok constrained ->
              Ok { constrained; source = Some (field_source req "windows") }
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
                     requirement_source = (field_source req "windows");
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
                   requirement_source = (field_source req "enforce_residency");
                 })
        in
        (match constrained_new required validator with
        | Ok constrained -> Ok { constrained; source = Some (field_source req "enforce_residency") }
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
                        Codex_config_toml_field_tables.feature_toggle_field key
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
  (* application.storage is consulted first upstream; its zip
     comparison means [] and ["desktop"] match the first managed
     storage key while sibling desktop keys do not *)
  let storage_match =
    let storage =
      Option.bind (T.get "application" req.raw) (T.get "storage")
    in
    match storage with
    | Some (T.Table _ as storage) ->
        List.find_map
          (fun (managed_key, desktop_key) ->
            if T.get managed_key storage = None then None
            else
              let path = [ "desktop"; desktop_key ] in
              let rec zip_all xs ys =
                match (xs, ys) with
                | [], _ | _, [] -> true
                | x :: xs, y :: ys -> x = y && zip_all xs ys
              in
              if zip_all segments path then
                Some ("desktop." ^ desktop_key)
              else None)
          [
            ("default_project_parent", "defaultProjectParent");
            ("projectless_workspace_root", "projectlessWorkspaceRoot");
          ]
    | _ -> None
  in
  match storage_match with
  | Some _ as hit -> hit
  | None ->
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
