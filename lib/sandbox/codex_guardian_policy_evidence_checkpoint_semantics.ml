(* Completeness deepening round 42 (sandbox): guardian policy /
   root-evidence / checkpoint cluster (2026-12-25).

   Census at 365ba11b vs upstream 52baeae: remaining plan-only 0
   (round 4, re-verified; platform arms stay labelled unverified,
   never fake-green).  A non-test function-name sweep over every
   guardian surface (guardian-context, ext/guardian-reviewer,
   ext/guardian-v2, ext/guardian-v3, core/src/guardian,
   core/src/context/guardian_*, guardian_review.rs) found only 13
   absent-by-name bodies of 826, concentrated in the small
   guardian-adjacent files the earlier rounds named only through
   injected callbacks: config/src/guardian.rs +
   config/src/guardian_policy.rs, core/src/config/guardian_policy.rs,
   core/src/agent/control/{guardian_root_evidence,root_handoff}.rs,
   core/src/agent/host/{guardian,mcp_metadata}.rs,
   core/src/session/guardian_checkpoint.rs,
   analytics/src/guardian_v2.rs and
   codex-api/src/guardian_assessment.rs.  This module deepens that
   whole cluster, 52 bodies semantic 1:1 under upstream names:
   config guardian 4 (GuardianPolicyLoader::new / resolve,
   disables_all_guardian_scoring, constrain_guardian_policy),
   config guardian_policy 4 (copy_guardian_requirements,
   GuardianPolicySnapshot::from_requirements,
   GuardianFallbackLayer::new / project), core config
   guardian_policy 5 (requires_trusted_guardian_template,
   allows_guardian_threshold, apply_guardian_policy,
   resolve_guardian_policy_text, resolve_guardian_reviewer) plus
   its config/mod.rs helpers 2 (guardian_policy_config_from_
   requirements, normalize_guardian_policy_config),
   config_requirements 1 (auto_review_required_for_model),
   features 1 (FeatureToml::enabled), protocol agent_path 11
   (root / morpheus / from_string / as_str / is_root / name / join /
   resolve + the three validators), root_handoff 7 (handoffs,
   handoff_boundaries, recipient, native_handoff_name,
   exact_recipient, handoff_argument, guardian_mcp_handoff) plus
   tools code_mode_name_for_tool_name and host
   GuardianMcpHandoffRecipient::matches, root evidence 6 (Debug,
   project, capture_guardian_root_evidence, local_guardian_snapshot,
   capture_root, RootCapture::project), host guardian 1
   (AgentGuardianContext::root_snapshot trait surface), session
   checkpoint 3 (guardian_history_checkpoint,
   guardian_root_history_version, guardian_fork_history), analytics
   guardian_v2 4 (serde shapes of GuardianV2EventKind /
   GuardianV2Event / GuardianV2EventParams / GuardianV2EventRequest)
   and codex-api 1 (parse_guardian_assessment).  The verified
   GuardianModelPolicy algebra (review_mode / scoring_enabled /
   disable_scoring / allows_initial_cua_call) is reused from
   Codex_guardian_session, not re-derived.  Production deviation
   fixed in codex_guardian_attached_recorded_config_semantics.ml:
   trim_is_empty used OCaml String.trim (space/tab/CR/LF only) where
   Rust str::trim is Unicode White_Space, so a call id or root user
   message of e.g. U+3000 / U+000B alone passed the nonempty guard
   upstream rejects; it now decodes UTF-8 against the White_Space
   codepoint set, as rust_trim here does.  Host effects (the
   approvals-reviewer constraint validator, requirements
   try_from/into_toml conversion, config-layer-stack application
   and guardian_config read, history clone / candidates /
   authorization version / trusted skills / handoff metadata,
   DefaultHasher, rollout item payloads, catalog lookup) enter as
   injected fields/callbacks invoked in upstream order; policy
   resolution, fallback projection, handoff scanning, checkpoint
   assembly and serde field order execute for real.  No platform
   arms; platform_verified = false.  Approximations: opaque
   upstream values (RequirementSource, AutoReviewRequirementsToml,
   CloudConfigBundleBinding, ConfigLayerSource, PreparedRoot-
   Candidates, GuardianAuthorizationVersion beyond its two mutated
   fields, RolloutItem payloads, client/runtime metadata) are
   string/record projections; HashSet/BTreeSet membership is list
   membership; OCaml int stands in for u64/usize; serde_json Value
   and toml::Value are ordered-assoc projections preserving
   declaration/insertion order; DefaultHasher is an injected
   callback because SipHash keys are process-random upstream too.
   ococ overlap registered only: no ococ guardian policy/evidence
   code. *)

let platform_verified = false

module S = Codex_guardian_session

(* ---- small helpers ---- *)

let starts_with s prefix =
  let n = String.length prefix in
  String.length s >= n && String.sub s 0 n = prefix

let strip_prefix_opt s prefix =
  if starts_with s prefix then
    Some (String.sub s (String.length prefix)
            (String.length s - String.length prefix))
  else None

let contains_char s c =
  let rec go i = i < String.length s && (s.[i] = c || go (i + 1)) in
  go 0

(* Rust char::is_whitespace is the Unicode White_Space property. *)
let is_rust_whitespace cp =
  (cp >= 0x09 && cp <= 0x0D) || cp = 0x20 || cp = 0x85 || cp = 0xA0
  || cp = 0x1680 || (cp >= 0x2000 && cp <= 0x200A) || cp = 0x2028
  || cp = 0x2029 || cp = 0x202F || cp = 0x205F || cp = 0x3000

(* Decode UTF-8 into (codepoint, byte offset, byte length); invalid
   bytes decode as their own non-whitespace codepoint. *)
let utf8_decode s =
  let n = String.length s in
  let byte i = Char.code s.[i] in
  let rec go i acc =
    if i >= n then List.rev acc
    else
      let b = byte i in
      if b < 0x80 then go (i + 1) ((b, i, 1) :: acc)
      else if b >= 0xC2 && b <= 0xDF && i + 1 < n
              && byte (i + 1) land 0xC0 = 0x80 then
        go (i + 2)
          ((((b land 0x1F) lsl 6) lor (byte (i + 1) land 0x3F), i, 2)
           :: acc)
      else if b >= 0xE0 && b <= 0xEF && i + 2 < n
              && byte (i + 1) land 0xC0 = 0x80
              && byte (i + 2) land 0xC0 = 0x80 then
        go (i + 3)
          ((((b land 0x0F) lsl 12)
            lor ((byte (i + 1) land 0x3F) lsl 6)
            lor (byte (i + 2) land 0x3F), i, 3)
           :: acc)
      else if b >= 0xF0 && b <= 0xF4 && i + 3 < n
              && byte (i + 1) land 0xC0 = 0x80
              && byte (i + 2) land 0xC0 = 0x80
              && byte (i + 3) land 0xC0 = 0x80 then
        go (i + 4)
          ((((b land 0x07) lsl 18)
            lor ((byte (i + 1) land 0x3F) lsl 12)
            lor ((byte (i + 2) land 0x3F) lsl 6)
            lor (byte (i + 3) land 0x3F), i, 4)
           :: acc)
      else go (i + 1) ((b, i, 1) :: acc)
  in
  go 0 []

(* str::trim *)
let rust_trim s =
  let chars = utf8_decode s in
  let rec drop_front = function
    | (cp, _, _) :: rest when is_rust_whitespace cp -> drop_front rest
    | rest -> rest
  in
  let rec drop_back = function
    | [] -> []
    | [ (cp, _, _) ] when is_rust_whitespace cp -> []
    | x :: rest -> (
        match drop_back rest with
        | [] ->
            let cp, _, _ = x in
            if is_rust_whitespace cp then [] else [ x ]
        | kept -> x :: kept)
  in
  match drop_back (drop_front chars) with
  | [] -> ""
  | kept ->
      let _, first, _ = List.hd kept in
      let _, last_off, last_len = List.hd (List.rev kept) in
      String.sub s first (last_off + last_len - first)

let trim_is_empty s = rust_trim s = ""

(* ---- serde_json::Value / toml::Value projections ---- *)

type json_value =
  | Json_null
  | Json_bool of bool
  | Json_int of int
  | Json_float of string (* literal spelling, as parsed *)
  | Json_string of string
  | Json_array of json_value list
  | Json_object of (string * json_value) list

let json_get value key =
  match value with
  | Json_object fields -> List.assoc_opt key fields
  | _ -> None

let json_as_str = function Json_string s -> Some s | _ -> None
let json_as_bool = function Json_bool b -> Some b | _ -> None

let json_escape s =
  let buf = Buffer.create (String.length s + 2) in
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
      | '\012' -> Buffer.add_string buf "\\f"
      | c when Char.code c < 0x20 ->
          Buffer.add_string buf (Printf.sprintf "\\u%04x" (Char.code c))
      | c -> Buffer.add_char buf c)
    s;
  Buffer.add_char buf '"';
  Buffer.contents buf

let rec json_render = function
  | Json_null -> "null"
  | Json_bool b -> if b then "true" else "false"
  | Json_int i -> string_of_int i
  | Json_float lit -> lit
  | Json_string s -> json_escape s
  | Json_array items ->
      "[" ^ String.concat "," (List.map json_render items) ^ "]"
  | Json_object fields ->
      "{"
      ^ String.concat ","
          (List.map
             (fun (k, v) -> json_escape k ^ ":" ^ json_render v)
             fields)
      ^ "}"

type toml_value =
  | Toml_string of string
  | Toml_integer of int
  | Toml_float of string
  | Toml_bool of bool
  | Toml_datetime of string
  | Toml_array of toml_value list
  | Toml_table of (string * toml_value) list

let toml_get value key =
  match value with
  | Toml_table fields -> List.assoc_opt key fields
  | _ -> None

(* ---- protocol ApprovalsReviewer / ModelOrigin ---- *)

type approvals_reviewer = Reviewer_user | Reviewer_auto_review

let approvals_reviewer_serde = function
  | Reviewer_user -> "user"
  | Reviewer_auto_review -> "auto_review"

(* serde rename + alias guardian_subagent *)
let approvals_reviewer_of_serde = function
  | "user" -> Some Reviewer_user
  | "auto_review" | "guardian_subagent" -> Some Reviewer_auto_review
  | _ -> None

type model_origin =
  | Origin_bundled
  | Origin_provider
  | Origin_explicit_config
  | Origin_synthetic

(* ---- config requirements projections ---- *)

(* ConstrainedWithSource<ApprovalsReviewer>: the validator closure
   and requirement source are host-supplied; value/can_set are the
   only operations the guardian cluster performs. *)
type constrained_reviewer = {
  constrained_value : approvals_reviewer;
  constrained_can_set : approvals_reviewer -> (unit, string) result;
}

let constrained_value c = c.constrained_value
let constrained_can_set c candidate = c.constrained_can_set candidate

type config_requirements = {
  req_approvals_reviewer : constrained_reviewer;
  (* Sourced<BTreeSet<String>> projected to its value set *)
  req_auto_review_required_models : string list option;
  req_guardian_policy_config_source : string option;
  req_guardian_extra_policy_source : string option;
}

type auto_review_toml = { auto_review_policy : string option }

type config_requirements_toml = {
  toml_allowed_approvals_reviewers : approvals_reviewer list option;
  toml_auto_review : toml_value option;
  toml_guardian_policy_config : string option;
  toml_guardian_extra_policy : string option;
}

let config_requirements_toml_default =
  { toml_allowed_approvals_reviewers = None;
    toml_auto_review = None;
    toml_guardian_policy_config = None;
    toml_guardian_extra_policy = None }

(* config_requirements.rs auto_review_required_for_model: a single
   provider-alias namespace segment ([A-Za-z0-9_-]+, non-empty,
   suffix without further '/') is stripped before the exact set
   lookup; any other '/' shape never matches. *)
let auto_review_required_for_model requirements model =
  match requirements.req_auto_review_required_models with
  | None -> false
  | Some protected -> (
      let model =
        match String.index_opt model '/' with
        | None -> Some model
        | Some slash ->
            let namespace = String.sub model 0 slash in
            let suffix =
              String.sub model (slash + 1)
                (String.length model - slash - 1)
            in
            let namespace_ok =
              namespace <> ""
              && (not (contains_char suffix '/'))
              && String.for_all
                   (fun c ->
                     (c >= 'a' && c <= 'z')
                     || (c >= 'A' && c <= 'Z')
                     || (c >= '0' && c <= '9')
                     || c = '_' || c = '-')
                   namespace
            in
            if namespace_ok then Some suffix else None
      in
      match model with
      | None -> false
      | Some model -> List.mem model protected)

(* ---- features FeatureToml<GuardianV2ConfigToml> ---- *)

type guardian_v2_review_scope = {
  scope_computer_use_only : bool option;
  scope_sandboxed_exec_commands : bool option;
}

type guardian_v2_config_toml = {
  cfg_enabled : bool option;
  cfg_review_scope : guardian_v2_review_scope option;
}

type 'a feature_toml = Feature_enabled of bool | Feature_config of 'a

(* FeatureToml::enabled via FeatureConfig::enabled *)
let feature_toml_enabled = function
  | Feature_enabled enabled -> Some enabled
  | Feature_config config -> config.cfg_enabled

(* ---- config/src/guardian.rs ---- *)

type guardian_policy_loader = {
  loader_default : S.guardian_model_policy;
  loader_scoring_disabled : bool;
}

(* GuardianPolicyLoader::new: legacy scope translation.  Catalog
   policies take precedence over legacy scope and feature settings
   (in resolve); computer_use_only defaults true. *)
let guardian_policy_loader_new legacy =
  let scope =
    match legacy with
    | Some (Feature_config config) -> config.cfg_review_scope
    | Some (Feature_enabled _) | None -> None
  in
  let computer_use_only =
    Option.value
      (Option.bind scope (fun s -> s.scope_computer_use_only))
      ~default:true
  in
  let other =
    if computer_use_only then S.Review_synchronous else S.Review_adaptive
  in
  let default =
    { S.computer_use = Some S.Review_adaptive;
      shell = Some other;
      file_changes = Some other;
      mcp = Some other;
      network = Some other;
      permissions = Some other;
      other_tools = other;
      unscored_action =
        (if computer_use_only then S.Unscored_ignore
         else S.Unscored_age_score);
      initial_cua_call = Some computer_use_only;
      sandboxed_exec_commands =
        Some
          ((not computer_use_only)
           && Option.value
                (Option.bind scope
                   (fun s -> s.scope_sandboxed_exec_commands))
                ~default:false) }
  in
  let enabled = Option.bind legacy feature_toml_enabled in
  { loader_default = default;
    loader_scoring_disabled = not (Option.value enabled ~default:false) }

type model_info_guardian = {
  model_slug : string;
  model_guardian : S.guardian_model_policy option;
  model_node_repl_auto_review_required : bool;
}

(* ConfigRequirements::disables_all_guardian_scoring *)
let disables_all_guardian_scoring requirements =
  List.exists
    (fun reviewer ->
      Result.is_error
        (constrained_can_set requirements.req_approvals_reviewer reviewer))
    [ Reviewer_user; Reviewer_auto_review ]

(* ConfigRequirements::constrain_guardian_policy: the reviewer
   allowlist applies even when model metadata is unavailable; a
   model-required review preserves the computer-use mode only when
   the initial CUA call was allowed. *)
let constrain_guardian_policy requirements policy model =
  if disables_all_guardian_scoring requirements then
    S.disable_scoring policy
  else if
    Option.fold ~none:false
      ~some:(auto_review_required_for_model requirements)
      model
  then
    let computer_use = policy.S.computer_use in
    let initial_cua_call = S.allows_initial_cua_call policy in
    let policy = S.disable_scoring policy in
    if initial_cua_call then { policy with S.computer_use } else policy
  else policy

(* GuardianPolicyLoader::resolve *)
let guardian_policy_loader_resolve loader model requirements =
  let catalog = Option.bind model (fun m -> m.model_guardian) in
  let policy = Option.value catalog ~default:loader.loader_default in
  let policy =
    if
      catalog = None
      && S.allows_initial_cua_call policy
      && Option.fold ~none:false
           ~some:(fun m -> not m.model_node_repl_auto_review_required)
           model
    then
      { policy with
        S.computer_use = Some S.Review_synchronous;
        initial_cua_call = Some false;
        unscored_action = S.Unscored_invalidate_score }
    else policy
  in
  (* Preserve the legacy feature gate: explicit catalog policies
     bypass it. *)
  let policy =
    if loader.loader_scoring_disabled && catalog = None then
      S.disable_scoring policy
    else policy
  in
  constrain_guardian_policy requirements policy
    (Option.map (fun m -> m.model_slug) model)

(* ---- config/src/guardian_policy.rs ---- *)

type guardian_policy = {
  policy_requirements : config_requirements;
  policy_requirements_toml : config_requirements_toml;
}

(* copy_guardian_requirements: the same four parsed and four raw
   fields travel together during publication and preservation. *)
let copy_guardian_requirements ~parsed:_ ~raw:_ ~source ~source_raw =
  let parsed =
    { req_approvals_reviewer = source.req_approvals_reviewer;
      req_auto_review_required_models =
        source.req_auto_review_required_models;
      req_guardian_policy_config_source =
        source.req_guardian_policy_config_source;
      req_guardian_extra_policy_source =
        source.req_guardian_extra_policy_source }
  in
  let raw =
    { toml_allowed_approvals_reviewers =
        source_raw.toml_allowed_approvals_reviewers;
      toml_auto_review = source_raw.toml_auto_review;
      toml_guardian_policy_config = source_raw.toml_guardian_policy_config;
      toml_guardian_extra_policy = source_raw.toml_guardian_extra_policy }
  in
  (parsed, raw)

type guardian_fallback_layer = {
  fallback_source : string; (* ConfigLayerSource projection *)
  fallback_value : toml_value;
}

(* GuardianFallbackLayer::new: a table keeps only its policy key;
   a scalar passes through untouched (and fails validation later). *)
let guardian_fallback_layer_new source value =
  let value =
    match value with
    | Toml_table fields ->
        Toml_table
          (List.filter (fun (key, _) -> key = "policy") fields)
    | other -> other
  in
  { fallback_source = source; fallback_value = value }

(* GuardianFallbackLayer::project: an omitted section contributes
   nothing; a table, even an empty one, replaces an earlier scalar. *)
let guardian_fallback_layer_project ~source config =
  match toml_get config "auto_review" with
  | None -> None
  | Some (Toml_table table) ->
      let value =
        Toml_table
          (match List.assoc_opt "policy" table with
           | Some policy -> [ ("policy", policy) ]
           | None -> [])
      in
      Some { fallback_source = source; fallback_value = value }
  | Some value -> Some { fallback_source = source; fallback_value = value }

type guardian_policy_snapshot = {
  snapshot_revision : int;
  snapshot_binding : string option; (* CloudConfigBundleBinding *)
  snapshot_policy : guardian_policy;
  snapshot_managed_config : guardian_fallback_layer list;
}

(* GuardianPolicySnapshot::from_requirements: parsed conversion may
   fail before anything is published; the raw form is the same
   requirements projected into_toml. *)
let guardian_policy_snapshot_from_requirements ~revision ~requirements
    ~binding ~managed_config ~try_from_requirements ~into_toml =
  match try_from_requirements requirements with
  | Error e -> Error e
  | Ok parsed ->
      Ok
        { snapshot_revision = revision;
          snapshot_binding = binding;
          snapshot_policy =
            { policy_requirements = parsed;
              policy_requirements_toml = into_toml requirements };
          snapshot_managed_config = managed_config }

(* ---- core/src/config/guardian_policy.rs ---- *)

(* normalize_guardian_policy_config (core config/mod.rs): Unicode
   trim, empty after trim is absent. *)
let normalize_guardian_policy_config value =
  Option.bind value (fun value ->
      let trimmed = rust_trim value in
      if trimmed = "" then None else Some trimmed)

(* guardian_policy_config_from_requirements (core config/mod.rs) *)
let guardian_policy_config_from_requirements requirements_toml =
  normalize_guardian_policy_config
    requirements_toml.toml_guardian_policy_config

(* resolve_guardian_policy_text: managed policy wins over the
   retained fallback; extra policy comes only from requirements. *)
let resolve_guardian_policy_text requirements fallback =
  let policy =
    match guardian_policy_config_from_requirements requirements with
    | Some _ as policy -> policy
    | None ->
        normalize_guardian_policy_config
          (Option.bind fallback (fun f -> f.auto_review_policy))
  in
  let extra =
    normalize_guardian_policy_config requirements.toml_guardian_extra_policy
  in
  (policy, extra)

type guardian_config_state = {
  state_managed_guardian_policy : string option;
  state_guardian_extra_policy : string option;
  state_guardian_policy_config : string option;
  state_guardian_policy_revision : int;
  state_loaded_model_catalog_is_pinned : bool;
  state_has_managed_guardian_fallback : bool;
}

(* Config::requires_trusted_guardian_template *)
let requires_trusted_guardian_template state =
  state.state_managed_guardian_policy <> None
  || Option.fold ~none:false
       ~some:(fun policy -> not (trim_is_empty policy))
       state.state_guardian_extra_policy

(* Config::allows_guardian_threshold: only an organization-pinned
   local catalog may tune a managed review. *)
let allows_guardian_threshold state origin =
  origin <> Origin_explicit_config
  || state.state_loaded_model_catalog_is_pinned
  || not
       (requires_trusted_guardian_template state
        || state.state_has_managed_guardian_fallback)

(* Config::apply_guardian_policy: layer-stack application first,
   then the fallback read may fail, then text resolution and the
   revision stamp. *)
let apply_guardian_policy state snapshot ~apply_to_layer_stack
    ~guardian_config ~requirements_toml =
  apply_to_layer_stack snapshot;
  match guardian_config () with
  | Error e -> Error e
  | Ok fallback ->
      let policy, extra =
        resolve_guardian_policy_text (requirements_toml ()) (Some fallback)
      in
      Ok
        { state with
          state_guardian_policy_config = policy;
          state_guardian_extra_policy = extra;
          state_guardian_policy_revision = snapshot.snapshot_revision }

(* resolve_guardian_reviewer: a model-required review forces
   AutoReview, a permitted request is kept, otherwise the
   constrained value wins; the final can_set may still reject
   (trusted private reviewers omit the model to bypass). *)
let resolve_guardian_reviewer ~requested ~model requirements =
  let reviewer =
    if
      Option.fold ~none:false
        ~some:(auto_review_required_for_model requirements)
        model
    then Reviewer_auto_review
    else if
      Result.is_ok
        (constrained_can_set requirements.req_approvals_reviewer requested)
    then requested
    else constrained_value requirements.req_approvals_reviewer
  in
  match
    constrained_can_set requirements.req_approvals_reviewer reviewer
  with
  | Error e -> Error e
  | Ok () -> Ok reviewer

(* ---- protocol/src/agent_path.rs ---- *)

type agent_path = string

let agent_path_root_const = "/root"
let agent_path_morpheus_const = "/morpheus"
let agent_path_root_segment = "root"

let agent_path_root () = agent_path_root_const
let agent_path_morpheus () = agent_path_morpheus_const
let agent_path_as_str path = path
let agent_path_is_root path = path = agent_path_root_const

let validate_agent_name agent_name =
  if agent_name = "" then Error "agent_name must not be empty"
  else if agent_name = agent_path_root_segment then
    Error "agent_name `root` is reserved"
  else if agent_name = "." || agent_name = ".." then
    Error (Printf.sprintf "agent_name `%s` is reserved" agent_name)
  else if contains_char agent_name '/' then
    Error "agent_name must not contain `/`"
  else if
    not
      (String.for_all
         (fun c ->
           (c >= 'a' && c <= 'z') || (c >= '0' && c <= '9') || c = '_')
         agent_name)
  then
    Error
      "agent_name must use only lowercase letters, digits, and underscores"
  else Ok ()

let validate_absolute_path path =
  if path = agent_path_morpheus_const then Ok ()
  else
    match strip_prefix_opt path "/" with
    | None ->
        Error
          "absolute agent paths must start with `/root` or be `/morpheus`"
    | Some stripped -> (
        match String.split_on_char '/' stripped with
        | [] -> Error "absolute agent path must not be empty"
        | root :: segments ->
            if root <> agent_path_root_segment then
              Error
                "absolute agent paths must start with `/root` or be \
                 `/morpheus`"
            else if
              String.length stripped > 0
              && stripped.[String.length stripped - 1] = '/'
            then Error "absolute agent path must not end with `/`"
            else
              let rec check = function
                | [] -> Ok ()
                | segment :: rest -> (
                    match validate_agent_name segment with
                    | Error e -> Error e
                    | Ok () -> check rest)
              in
              check segments)

let validate_relative_reference reference =
  if
    String.length reference > 0
    && reference.[String.length reference - 1] = '/'
  then Error "relative agent path must not end with `/`"
  else
    let rec check = function
      | [] -> Ok ()
      | segment :: rest -> (
          match validate_agent_name segment with
          | Error e -> Error e
          | Ok () -> check rest)
    in
    check (String.split_on_char '/' reference)

let agent_path_from_string path =
  match validate_absolute_path path with
  | Error e -> Error e
  | Ok () -> Ok path

let agent_path_name path =
  if agent_path_is_root path then agent_path_root_segment
  else
    match List.rev (String.split_on_char '/' path) with
    | segment :: _ when segment <> "" -> segment
    | _ -> agent_path_root_segment

let agent_path_join path agent_name =
  match validate_agent_name agent_name with
  | Error e -> Error e
  | Ok () -> agent_path_from_string (path ^ "/" ^ agent_name)

let agent_path_resolve path reference =
  if reference = "" then Error "agent path must not be empty"
  else if reference = agent_path_root_const then Ok (agent_path_root ())
  else if starts_with reference "/" then agent_path_from_string reference
  else
    match validate_relative_reference reference with
    | Error e -> Error e
    | Ok () -> agent_path_from_string (path ^ "/" ^ reference)

(* ---- tools code_mode_name_for_tool_name ---- *)

let code_mode_name_for_tool_name ~namespace ~name ~is_default_namespace =
  if is_default_namespace then name
  else
    match namespace with
    | Some namespace
      when (String.length namespace > 0
            && namespace.[String.length namespace - 1] = '_')
           || (String.length name > 0 && name.[0] = '_') ->
        namespace ^ name
    | Some namespace -> namespace ^ "__" ^ name
    | None -> name

(* ---- core/src/agent/control/root_handoff.rs ---- *)

type retained_context_order =
  | Order_local of int
  | Order_inherited of int

type root_handoff = {
  handoff_recipient : agent_path;
  handoff_boundary : retained_context_order;
}

let handoff_argument = function
  | "spawn_agent" -> Some "task_name"
  | "send_message" | "followup_task" -> Some "target"
  | _ -> None

let native_handoff_name name =
  match strip_prefix_opt name "collaboration." with
  | Some rest -> rest
  | None -> (
      match strip_prefix_opt name "collaboration__" with
      | Some rest -> rest
      | None -> name)

let exact_recipient name args =
  match handoff_argument name with
  | None -> None
  | Some field -> (
      match Option.bind (json_get args field) json_as_str with
      | None -> None
      | Some target -> (
          match agent_path_resolve (agent_path_root ()) target with
          | Ok path when not (agent_path_is_root path) -> Some path
          | _ -> None))

let recipient name args = exact_recipient (native_handoff_name name) args

type executed_tool_call = {
  executed_name : string;
  (* Raw arguments only; other argument shapes are skipped *)
  executed_raw_args : json_value option;
}

type handoff_envelope = {
  envelope_inherited_user_message : bool;
  envelope_user_input_order : int option;
  (* metadata.guardian_mcp_handoff.recipient, when the handoff
     metadata itself is present *)
  envelope_mcp_handoff : agent_path option option;
  envelope_function_call : (string * string option * string) option;
  (* name, namespace, arguments JSON text *)
  envelope_executed_calls : executed_tool_call list option;
}

(* handoffs: history position approximates dispatch order; a
   preceding non-inherited user-input order is required before any
   handoff is recorded, MCP handoff metadata short-circuits the
   envelope, and only recorded nested invocations are evidence. *)
let handoffs history tool_namespace ~parse_arguments
    ~is_default_namespace =
  let configured_handoff_names =
    List.map
      (fun name ->
        ( code_mode_name_for_tool_name ~namespace:tool_namespace ~name
            ~is_default_namespace:
              (is_default_namespace tool_namespace name),
          name ))
      [ "spawn_agent"; "send_message"; "followup_task" ]
  in
  let rec go preceding_order acc = function
    | [] -> List.rev acc
    | envelope :: rest ->
        let preceding_order =
          if
            (not envelope.envelope_inherited_user_message)
            && envelope.envelope_user_input_order <> None
          then
            Some
              (Order_local
                 (Option.value envelope.envelope_user_input_order
                    ~default:0))
          else preceding_order
        in
        (match preceding_order with
         | None -> go preceding_order acc rest
         | Some boundary -> (
             match envelope.envelope_mcp_handoff with
             | Some mcp_recipient ->
                 let acc =
                   match mcp_recipient with
                   | Some recipient_path ->
                       { handoff_recipient = recipient_path;
                         handoff_boundary = boundary }
                       :: acc
                   | None -> acc
                 in
                 go preceding_order acc rest
             | None ->
                 let acc =
                   match envelope.envelope_function_call with
                   | Some (name, namespace, arguments)
                     when (match namespace with
                           | None -> true
                           | Some ns ->
                               ns = "collaboration"
                               || Some ns = tool_namespace
                               || is_default_namespace (Some ns) name) -> (
                       match parse_arguments arguments with
                       | Error _ -> acc
                       | Ok args -> (
                           match recipient name args with
                           | Some recipient_path ->
                               { handoff_recipient = recipient_path;
                                 handoff_boundary = boundary }
                               :: acc
                           | None -> acc))
                   | _ -> acc
                 in
                 let acc =
                   match envelope.envelope_executed_calls with
                   | None -> acc
                   | Some calls ->
                       List.fold_left
                         (fun acc call ->
                           match call.executed_raw_args with
                           | None -> acc
                           | Some args ->
                               let name =
                                 match
                                   List.assoc_opt call.executed_name
                                     configured_handoff_names
                                 with
                                 | Some name -> name
                                 | None -> call.executed_name
                               in
                               (match recipient name args with
                                | Some recipient_path ->
                                    { handoff_recipient = recipient_path;
                                      handoff_boundary = boundary }
                                    :: acc
                                | None -> acc))
                         acc calls
                 in
                 go preceding_order acc rest))
  in
  go None [] history

(* handoff_boundaries: exact recipient or a descendant worker. *)
let handoff_boundaries handoffs worker =
  List.filter_map
    (fun handoff ->
      if
        worker = handoff.handoff_recipient
        || Option.fold ~none:false
             ~some:(fun suffix -> starts_with suffix "/")
             (strip_prefix_opt worker handoff.handoff_recipient)
      then Some handoff.handoff_boundary
      else None)
    handoffs

(* host GuardianMcpHandoffRecipient::matches *)
type mcp_server_source =
  | Mcp_source_plugin of string
  | Mcp_source_extension of string
  | Mcp_source_other of string

type guardian_mcp_handoff_recipient = {
  recipient_server_name : string;
  recipient_source : mcp_server_source;
  recipient_transport : string;
}

type mcp_catalog_registration = {
  registration_name : string;
  registration_is_local_environment : bool;
  registration_source : mcp_server_source;
  registration_transport : string;
}

let guardian_mcp_handoff_recipient_matches recipient registration =
  (match recipient.recipient_source with
   | Mcp_source_plugin _ | Mcp_source_extension _ -> true
   | Mcp_source_other _ -> false)
  && Option.fold ~none:false
       ~some:(fun registration ->
         registration.registration_name = recipient.recipient_server_name
         && registration.registration_is_local_environment
         && registration.registration_source = recipient.recipient_source
         && registration.registration_transport
            = recipient.recipient_transport)
       registration

type guardian_mcp_handoff = { mcp_handoff_recipient : agent_path option }

(* guardian_mcp_handoff: record proposed direct calls using the
   same immutable tool plan that routes them. *)
let guardian_mcp_handoff ~item ~opt_in ~disable_native_tools
    ~registered_mcp_tool ~parse_arguments =
  match item with
  | None -> None
  | Some (name, namespace, arguments) ->
      if opt_in = None && not disable_native_tools then None
      else
        let info = registered_mcp_tool ~namespace ~name in
        if
          handoff_argument (native_handoff_name name) = None
          && Option.fold ~none:true
               ~some:(fun tool_name -> handoff_argument tool_name = None)
               info
        then None
        else
          match parse_arguments arguments with
          | Error _ -> None
          | Ok args -> (
              match info with
              | None ->
                  if disable_native_tools && recipient name args <> None
                  then Some { mcp_handoff_recipient = None }
                  else None
              | Some tool_name ->
                  let target = exact_recipient tool_name args in
                  if target = None && recipient name args = None then None
                  else
                    Some
                      { mcp_handoff_recipient =
                          (match (target, opt_in) with
                           | Some _, Some matches when matches () -> target
                           | _ -> None) })

(* ---- core/src/agent/control/guardian_root_evidence.rs ---- *)

type prepared_root_candidates = {
  candidates_latest_user_turn_id : string option;
  candidates_payload : string; (* opaque prepared candidates *)
}

type guardian_authorization_version = {
  auth_root_runtime_id : string option;
  auth_retained_context_complete : bool;
  auth_payload : string;
}

type root_capture = {
  capture_history_reset_version : int;
  capture_authorization_version : guardian_authorization_version;
  capture_root_review_revision : int;
  capture_trusted_skill_paths : string list;
  capture_fixed : prepared_root_candidates;
  capture_handoffs : root_handoff list;
}

type guardian_root_evidence = {
  evidence_sequence : int;
  evidence_root_thread_id : string;
  evidence_capture : root_capture;
  evidence_elastic : prepared_root_candidates;
}

type prepared_root_conversation = {
  prepared_messages : string list;
  prepared_missing_root_instructions : bool;
  prepared_handoff_selection : string option;
}

type guardian_root_snapshot = {
  snapshot_root_thread_id : string;
  snapshot_history_reset_version : int;
  snapshot_authorization_version : guardian_authorization_version;
  snapshot_review_context_revision : int;
  snapshot_messages : string list;
  snapshot_trusted_skill_paths : string list;
  snapshot_has_request_candidates : bool;
}

(* Debug for GuardianRootEvidence: root_thread_id and sequence
   only, non-exhaustive. *)
let guardian_root_evidence_debug evidence =
  Printf.sprintf
    "GuardianRootEvidence { root_thread_id: %s, sequence: %d, .. }"
    evidence.evidence_root_thread_id evidence.evidence_sequence

(* RootCapture::project: boundaries only for a worker path, fixed
   preparation first, missing root instructions mark the retained
   context incomplete, and a handoff selection rehashes the review
   revision with the selection (DefaultHasher injected). *)
let root_capture_project capture ~root_thread_id ~worker_path ~elastic
    ~prepare_fixed ~hash_revision =
  let boundaries =
    match worker_path with
    | Some path -> handoff_boundaries capture.capture_handoffs path
    | None -> []
  in
  let prepared =
    prepare_fixed ~fixed:capture.capture_fixed ~boundaries ~elastic
  in
  let authorization_version =
    if prepared.prepared_missing_root_instructions then
      { capture.capture_authorization_version with
        auth_retained_context_complete = false }
    else capture.capture_authorization_version
  in
  let review_context_revision =
    match prepared.prepared_handoff_selection with
    | Some selected ->
        hash_revision capture.capture_root_review_revision selected
    | None -> capture.capture_root_review_revision
  in
  { snapshot_root_thread_id = root_thread_id;
    snapshot_history_reset_version = capture.capture_history_reset_version;
    snapshot_authorization_version = authorization_version;
    snapshot_review_context_revision = review_context_revision;
    snapshot_messages = prepared.prepared_messages;
    snapshot_trusted_skill_paths = capture.capture_trusted_skill_paths;
    snapshot_has_request_candidates = true }

(* GuardianRootEvidence::project: the host must verify the source
   and resolve the worker's path from session membership. *)
let guardian_root_evidence_project evidence worker_path ~prepare_fixed
    ~hash_revision =
  if agent_path_is_root worker_path then
    Error "Guardian root evidence requires a non-root worker path"
  else
    Ok
      (root_capture_project evidence.evidence_capture
         ~root_thread_id:evidence.evidence_root_thread_id
         ~worker_path:(Some worker_path)
         ~elastic:(fun () -> evidence.evidence_elastic)
         ~prepare_fixed ~hash_revision)

type root_history = {
  history_reset_version : int;
  history_annotated_items : handoff_envelope list;
  history_fixed_candidates : prepared_root_candidates;
  history_elastic_candidates : prepared_root_candidates;
  history_review_context_revision : int;
  history_authorization_version : guardian_authorization_version;
}

(* capture_root: history is frozen first; turn-matched trusted
   skills are read after freezing, keyed by the fixed candidates'
   latest user turn. *)
let capture_root ~clone_history ~include_handoffs ~tool_namespace
    ~parse_arguments ~is_default_namespace ~trusted_skill_paths =
  let history = clone_history () in
  let captured_handoffs =
    if include_handoffs then
      handoffs history.history_annotated_items tool_namespace
        ~parse_arguments ~is_default_namespace
    else []
  in
  let fixed = history.history_fixed_candidates in
  let trusted_skill_paths =
    match fixed.candidates_latest_user_turn_id with
    | Some turn_id -> trusted_skill_paths turn_id
    | None -> []
  in
  let capture =
    { capture_history_reset_version = history.history_reset_version;
      capture_authorization_version = history.history_authorization_version;
      capture_root_review_revision = history.history_review_context_revision;
      capture_trusted_skill_paths = trusted_skill_paths;
      capture_fixed = fixed;
      capture_handoffs = captured_handoffs }
  in
  (capture, history)

(* capture_guardian_root_evidence: root thread only; the change
   sequence is read before capture so concurrent changes are
   observable, and the root runtime id is stamped afterwards. *)
let capture_guardian_root_evidence ~root_thread_id ~session_id
    ~sequence ~handoff_context_enabled ~agent_tree_id ~capture =
  if session_id <> root_thread_id then
    Error "Guardian root evidence must be captured on the root thread"
  else
    let sequence = sequence () in
    let capture, history = capture handoff_context_enabled in
    let capture =
      { capture with
        capture_authorization_version =
          { capture.capture_authorization_version with
            auth_root_runtime_id = Some agent_tree_id } }
    in
    Ok
      { evidence_sequence = sequence;
        evidence_root_thread_id = root_thread_id;
        evidence_capture = capture;
        evidence_elastic = history.history_elastic_candidates }

(* local_guardian_snapshot: handoffs are included exactly when a
   worker path is present. *)
let local_guardian_snapshot ~thread_id ~worker_path ~capture
    ~prepare_fixed ~hash_revision =
  let capture, history = capture (worker_path <> None) in
  root_capture_project capture ~root_thread_id:thread_id ~worker_path
    ~elastic:(fun () -> history.history_elastic_candidates)
    ~prepare_fixed ~hash_revision

(* ---- core/src/agent/host/guardian.rs ---- *)

(* AgentGuardianContext trait surface: each read captures root
   runtime id, history, authorization revisions, completeness and
   request candidates from the same trusted snapshot; freshness is
   best effort and a later update never retracts an approval. *)
type agent_guardian_context = {
  root_snapshot : unit -> (guardian_root_snapshot, string) result;
}

let agent_guardian_context_root_snapshot context = context.root_snapshot ()

(* ---- core/src/session/guardian_checkpoint.rs ---- *)

type session_state_guardian = {
  state_trusted_guardian_reviewer : bool;
  state_history_checkpoint : string option;
  state_reset_version : int;
}

(* guardian_history_checkpoint: a private reviewer has no reviewer
   of its own; its model window is already in replacement_history. *)
let guardian_history_checkpoint state =
  if state.state_trusted_guardian_reviewer then None
  else state.state_history_checkpoint

type multi_agent_version = Multi_agent_v1 | Multi_agent_v2 | Multi_agent_other

let multi_agent_uses_v2_runtime = function
  | Multi_agent_v2 -> true
  | Multi_agent_v1 | Multi_agent_other -> false

(* guardian_root_history_version: only MultiAgent V2 workers use a
   separate root history for review. *)
let guardian_root_history_version ~multi_agent_version ~thread_id
    ~reset_version =
  if
    not
      (Option.fold ~none:false ~some:multi_agent_uses_v2_runtime
         multi_agent_version)
  then None
  else Some (thread_id, reset_version ())

type rollout_item =
  | Rollout_compacted of {
      compacted_message : string;
      compacted_replacement_history : string list option;
      compacted_guardian_history : string option;
      compacted_retained_context : string option;
      compacted_mcp_resource_origins : string;
      compacted_window_number : int option;
      compacted_first_window_id : string option;
      compacted_previous_window_id : string option;
      compacted_window_id : string option;
      compacted_compaction_response_id : string option;
      compacted_latest_token_usage_record : string option;
      compacted_resume_metadata : string option;
    }
  | Rollout_world_state of string
  | Rollout_turn_context of string
  | Rollout_token_count of string option (* info; rate_limits None *)

(* guardian_fork_history: compacted checkpoint first, then world
   state and reference context when present, then token count. *)
let guardian_fork_history ~state ~annotated_items ~retained_context
    ~mcp_resource_origins ~window_number ~first_window_id
    ~previous_window_id ~window_id ~latest_token_usage_record
    ~world_state_checkpoint ~reference_context_item ~token_info =
  let items =
    [ Rollout_compacted
        { compacted_message = "";
          compacted_replacement_history = Some annotated_items;
          compacted_guardian_history = guardian_history_checkpoint state;
          compacted_retained_context = Some retained_context;
          compacted_mcp_resource_origins = mcp_resource_origins;
          compacted_window_number = Some window_number;
          compacted_first_window_id = Some first_window_id;
          compacted_previous_window_id = previous_window_id;
          compacted_window_id = Some window_id;
          compacted_compaction_response_id = None;
          compacted_latest_token_usage_record = latest_token_usage_record;
          compacted_resume_metadata = None } ]
  in
  let items =
    match world_state_checkpoint with
    | Some world_state -> items @ [ Rollout_world_state world_state ]
    | None -> items
  in
  let items =
    match reference_context_item with
    | Some context -> items @ [ Rollout_turn_context context ]
    | None -> items
  in
  items @ [ Rollout_token_count token_info ]

(* ---- analytics/src/guardian_v2.rs ---- *)

type guardian_v2_event_kind =
  | Guardian_v2_classification of {
      classification_context_mode : string;
      classification_outcome : string;
      classification_risk_level : string option;
      classification_duration_ms : int;
      classification_classifier_turn_id : string option;
    }
  | Guardian_v2_fast_decision of { fast_decision : string }

(* serde untagged flatten: variant fields inline, declaration
   order, Option fields serialize as null (no skip). *)
let guardian_v2_event_kind_fields = function
  | Guardian_v2_classification c ->
      [ ("guardian_context_mode", Json_string c.classification_context_mode);
        ("outcome", Json_string c.classification_outcome);
        ( "risk_level",
          Option.fold ~none:Json_null
            ~some:(fun s -> Json_string s)
            c.classification_risk_level );
        ("duration_ms", Json_int c.classification_duration_ms);
        ( "classifier_turn_id",
          Option.fold ~none:Json_null
            ~some:(fun s -> Json_string s)
            c.classification_classifier_turn_id ) ]
  | Guardian_v2_fast_decision d ->
      [ ("decision", Json_string d.fast_decision) ]

type guardian_v2_event = {
  event_thread_id : string;
  event_turn_id : string;
  event_item_id : string option;
  event_model : string option;
  event_occurred_at_ms : int;
  event_kind : guardian_v2_event_kind;
}

let guardian_v2_event_fields event =
  [ ("thread_id", Json_string event.event_thread_id);
    ("turn_id", Json_string event.event_turn_id);
    ( "item_id",
      Option.fold ~none:Json_null ~some:(fun s -> Json_string s)
        event.event_item_id );
    ( "model",
      Option.fold ~none:Json_null ~some:(fun s -> Json_string s)
        event.event_model );
    ("occurred_at_ms", Json_int event.event_occurred_at_ms) ]
  @ guardian_v2_event_kind_fields event.event_kind

let guardian_v2_event_to_json event =
  Json_object (guardian_v2_event_fields event)

type guardian_v2_event_params = {
  params_session_id : string;
  params_app_server_client : json_value;
  params_runtime : json_value;
  params_thread_source : string option;
  params_subagent_source : string option;
  params_parent_thread_id : string option;
  params_guardian_v2 : guardian_v2_event;
}

let guardian_v2_event_params_to_json params =
  Json_object
    ([ ("session_id", Json_string params.params_session_id);
       ("app_server_client", params.params_app_server_client);
       ("runtime", params.params_runtime);
       ( "thread_source",
         Option.fold ~none:Json_null ~some:(fun s -> Json_string s)
           params.params_thread_source );
       ( "subagent_source",
         Option.fold ~none:Json_null ~some:(fun s -> Json_string s)
           params.params_subagent_source );
       ( "parent_thread_id",
         Option.fold ~none:Json_null ~some:(fun s -> Json_string s)
           params.params_parent_thread_id ) ]
     @ guardian_v2_event_fields params.params_guardian_v2)

type guardian_v2_event_request = {
  request_event_type : string;
  request_event_params : guardian_v2_event_params;
}

let guardian_v2_event_request_to_json request =
  Json_object
    [ ("event_type", Json_string request.request_event_type);
      ( "event_params",
        guardian_v2_event_params_to_json request.request_event_params ) ]

(* ---- codex-api/src/guardian_assessment.rs ---- *)

type guardian_assessment = {
  assessment_response_id : string;
  assessment_item_id : string;
  assessment_requires_review : bool;
}

(* parse_guardian_assessment: missing or malformed metadata stays
   unavailable; empty response/item ids are rejected.  This does
   not grant permission to execute. *)
let parse_guardian_assessment response_id metadata =
  match response_id with
  | None -> None
  | Some response_id -> (
      match Option.bind metadata (fun m -> json_get m "guardian") with
      | None -> None
      | Some guardian -> (
          match
            ( Option.bind (json_get guardian "item_id") json_as_str,
              Option.bind (json_get guardian "requires_review")
                json_as_bool )
          with
          | Some item_id, Some requires_review
            when response_id <> "" && item_id <> "" ->
              Some
                { assessment_response_id = response_id;
                  assessment_item_id = item_id;
                  assessment_requires_review = requires_review }
          | _ -> None))
