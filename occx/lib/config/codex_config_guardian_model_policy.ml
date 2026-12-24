(* Guardian model policy + legacy loader (config/src/guardian.rs
   over protocol GuardianModelPolicy, baseline 52baeae),
   completeness round 6.

   Catalog policies take precedence over the legacy guardianv2
   switch and feature requirements; the legacy scope only shapes
   the default policy for models without a catalog policy, and
   managed reviewer requirements constrain every resolved policy. *)

type review_mode = Disabled | Synchronous | Adaptive | Unknown_mode

type unscored_action = Ignore | Age_score | Invalidate_score

type guardian_model_policy = {
  computer_use : review_mode option;
  shell : review_mode option;
  file_changes : review_mode option;
  mcp : review_mode option;
  network : review_mode option;
  permissions : review_mode option;
  other_tools : review_mode;
  unscored_action : unscored_action;
  initial_cua_call : bool option;
  sandboxed_exec_commands : bool option;
}

let default_policy =
  {
    computer_use = None;
    shell = None;
    file_changes = None;
    mcp = None;
    network = None;
    permissions = None;
    other_tools = Disabled;
    unscored_action = Invalidate_score;
    initial_cua_call = None;
    sandboxed_exec_commands = None;
  }

let review_mode_of_string = function
  | "disabled" -> Disabled
  | "synchronous" -> Synchronous
  | "adaptive" -> Adaptive
  | _ -> Unknown_mode

let review_mode_to_string = function
  | Disabled -> "disabled"
  | Synchronous -> "synchronous"
  | Adaptive -> "adaptive"
  | Unknown_mode -> "unknown"

let unscored_action_of_string = function
  | "ignore" -> Ignore
  | "age_score" -> Age_score
  | _ -> Invalidate_score

(* Catalog JSON decode: omitted scopes are disabled, unknown
   fields/modes retain synchronous-review semantics (Unknown). *)
let policy_of_fields fields =
  let mode key =
    match List.assoc_opt key fields with
    | Some value -> Some (review_mode_of_string value)
    | None -> None
  in
  {
    computer_use = mode "computer_use";
    shell = mode "shell";
    file_changes = mode "file_changes";
    mcp = mode "mcp";
    network = mode "network";
    permissions = mode "permissions";
    other_tools =
      (match List.assoc_opt "other_tools" fields with
      | Some value -> review_mode_of_string value
      | None -> Disabled);
    unscored_action =
      (match List.assoc_opt "unscored_action" fields with
      | Some value -> unscored_action_of_string value
      | None -> Invalidate_score);
    initial_cua_call = None;
    sandboxed_exec_commands = None;
  }

let scoring_enabled policy =
  List.mem (Some Adaptive)
    [
      policy.computer_use;
      policy.shell;
      policy.file_changes;
      policy.mcp;
      policy.network;
      policy.permissions;
    ]

(* disable_scoring: adaptive scopes become synchronous and
   other_tools is forced synchronous; disabled/unknown scopes and
   the unscored action are untouched. *)
let disable_scoring policy =
  let downgrade = function
    | Some Adaptive -> Some Synchronous
    | other -> other
  in
  {
    policy with
    computer_use = downgrade policy.computer_use;
    shell = downgrade policy.shell;
    file_changes = downgrade policy.file_changes;
    mcp = downgrade policy.mcp;
    network = downgrade policy.network;
    permissions = downgrade policy.permissions;
    other_tools = Synchronous;
  }

let allows_initial_cua_call policy =
  match policy.initial_cua_call with
  | Some allowed -> allowed
  | None -> policy.computer_use = Some Adaptive

(* Legacy FeatureToml<GuardianV2ConfigToml>: either a bare bool or
   a config table carrying review_scope + enabled. *)
type legacy_config = {
  enabled : bool option;
  computer_use_only : bool option;
  sandboxed_exec_commands : bool option;
}

type legacy_guardian =
  | Legacy_enabled of bool
  | Legacy_config of legacy_config

let legacy_enabled = function
  | Legacy_enabled enabled -> Some enabled
  | Legacy_config { enabled; _ } -> enabled

type guardian_policy_loader = {
  default : guardian_model_policy;
  scoring_disabled : bool;
}

let loader_new legacy =
  let scope =
    match legacy with
    | Some (Legacy_config config) -> Some config
    | Some (Legacy_enabled _) | None -> None
  in
  let computer_use_only =
    match scope with
    | Some { computer_use_only = Some value; _ } -> value
    | _ -> true
  in
  let other = if computer_use_only then Synchronous else Adaptive in
  let default =
    {
      computer_use = Some Adaptive;
      shell = Some other;
      file_changes = Some other;
      mcp = Some other;
      network = Some other;
      permissions = Some other;
      other_tools = other;
      unscored_action = (if computer_use_only then Ignore else Age_score);
      initial_cua_call = Some computer_use_only;
      sandboxed_exec_commands =
        Some
          ((not computer_use_only)
          &&
          match scope with
          | Some { sandboxed_exec_commands = Some value; _ } -> value
          | _ -> false);
    }
  in
  let enabled =
    match legacy with Some legacy -> legacy_enabled legacy | None -> None
  in
  {
    default;
    scoring_disabled = not (Option.value enabled ~default:false);
  }

(* Managed constraints (ConfigRequirements): a reviewer allowlist
   that excludes user or auto_review disables all scoring for
   every model; a protected model keeps only its initial CUA
   allowance.  [reviewer_can_set] answers the allowlist check,
   [auto_review_required] the protected-model check. *)
let constrain_policy ~reviewer_can_set ~auto_review_required policy =
  if
    (not (reviewer_can_set "user"))
    || not (reviewer_can_set "auto_review")
  then disable_scoring policy
  else if auto_review_required then
    let computer_use = policy.computer_use in
    let initial = allows_initial_cua_call policy in
    let policy = disable_scoring policy in
    if initial then { policy with computer_use } else policy
  else policy

(* resolve: catalog wins outright (legacy gate bypassed); without
   a catalog policy a model that does not require node-repl review
   loses the initial CUA call, and a disabled legacy switch
   disables scoring.  Managed constraints apply last either way. *)
let resolve loader ~catalog ~model_present ~node_repl_auto_review_required
    ~reviewer_can_set ~auto_review_required =
  let policy = Option.value catalog ~default:loader.default in
  let policy =
    if
      catalog = None && allows_initial_cua_call policy && model_present
      && not node_repl_auto_review_required
    then
      {
        policy with
        computer_use = Some Synchronous;
        initial_cua_call = Some false;
        unscored_action = Invalidate_score;
      }
    else policy
  in
  let policy =
    if loader.scoring_disabled && catalog = None then disable_scoring policy
    else policy
  in
  constrain_policy ~reviewer_can_set ~auto_review_required policy

(* auto_review_required_for_model slug handling: a single
   namespace/ prefix of [A-Za-z0-9_-] is stripped before the
   protected-set lookup; any other slash shape never matches. *)
let auto_review_required_for_model ~protected_models model =
  let is_namespace_char c =
    (c >= 'a' && c <= 'z')
    || (c >= 'A' && c <= 'Z')
    || (c >= '0' && c <= '9')
    || c = '_' || c = '-'
  in
  match String.index_opt model '/' with
  | None -> List.mem model protected_models
  | Some i ->
      let namespace = String.sub model 0 i in
      let suffix =
        String.sub model (i + 1) (String.length model - i - 1)
      in
      if
        namespace = "" || String.contains suffix '/'
        || not (String.for_all is_namespace_char namespace)
      then false
      else List.mem suffix protected_models
