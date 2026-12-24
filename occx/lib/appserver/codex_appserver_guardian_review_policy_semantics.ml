(* Completeness deepening round 17 (appserver line): behavioral
   1:1 transcription of the Guardian review policy surface behind
   the guardian census entries: model-owned review modes/scopes,
   legacy policy loading and managed-requirement constraints,
   score authorization currency, synchronous-review forcing,
   reviewer/policy-text resolution, history checkpoint lifetimes,
   transcript encoding and classifier analytics shape
   (openai/codex 52baeae).  Pure decisions, gates and wire shapes
   are transcribed; the live classifier/reviewer model sessions,
   websocket warmup, compaction/resume history plumbing and goal
   persistence stay in COVERAGE.md.  Overlap registered only:
   ococ has no guardian review surface; no ococ code linked. *)

let transcribed_modules =
  [
    ("protocol/src/openai_models/guardian.rs", 209);
    ("protocol/src/openai_models/guardian_v2.rs", 66);
    ("config/src/guardian.rs", 112);
    ("config/src/guardian_policy.rs", 101);
    ("core/src/config/guardian_policy.rs", 73);
    ("core/src/guardian/coverage.rs", 20);
    ("core/src/guardian/score_authorization.rs", 74);
    ("core/src/guardian/routing.rs", 15);
    ("core/src/guardian/decision.rs", 268);
    ("history/src/guardian_history.rs", 76);
    ("core/src/session/guardian_checkpoint.rs", 75);
    ("protocol/src/guardian_transcript.rs", 16);
    ("analytics/src/guardian_v2.rs", 52);
    ("core/src/context/guardian_policy.rs", 40);
  ]

(* ---------- protocol openai_models/guardian.rs ---------- *)

(* Missing policy preserves legacy behavior; unknown modes retain
   synchronous review and never enable the fast path. *)
type review_mode = Disabled | Synchronous | Adaptive | Unknown_mode

let review_mode_default = Disabled

let review_mode_wire = function
  | Disabled -> "disabled"
  | Synchronous -> "synchronous"
  | Adaptive -> "adaptive"
  | Unknown_mode -> "unknown"

let review_mode_of_wire = function
  | "disabled" -> Disabled
  | "synchronous" -> Synchronous
  | "adaptive" -> Adaptive
  | _ -> Unknown_mode

(* How actions outside adaptive coverage affect cached evidence. *)
type unscored_action = Ignore | Age_score | Invalidate_score

let unscored_action_default = Invalidate_score

let unscored_action_wire = function
  | Ignore -> "ignore"
  | Age_score -> "age_score"
  | Invalidate_score -> "invalidate_score"

let unscored_action_of_wire = function
  | "ignore" -> Ignore
  | "age_score" -> Age_score
  | _ -> Invalidate_score

(* Effect of an unscored action on a cached low score. *)
let unscored_score_effect = function
  | Ignore -> `Keep_score
  | Age_score -> `Age_score
  | Invalidate_score -> `Drop_score

type scope =
  | Computer_use
  | Shell
  | File_changes
  | Mcp
  | Network
  | Permissions
  | Native_tool

(* A complete model policy.  Omitted scopes are disabled; unknown
   fields are ignored.  Code Mode wrappers have no approval scope;
   their nested tools follow this policy. *)
type model_policy = {
  computer_use : review_mode option;
  shell : review_mode option;
  file_changes : review_mode option;
  mcp : review_mode option;
  network : review_mode option;
  permissions : review_mode option;
  other_tools : review_mode;
  unscored : unscored_action;
  initial_cua_call : bool option;
  sandboxed_exec_commands : bool option;
}

let empty_policy =
  {
    computer_use = None;
    shell = None;
    file_changes = None;
    mcp = None;
    network = None;
    permissions = None;
    other_tools = Disabled;
    unscored = Invalidate_score;
    initial_cua_call = None;
    sandboxed_exec_commands = None;
  }

let policy_fields =
  [
    "computer_use";
    "shell";
    "file_changes";
    "mcp";
    "network";
    "permissions";
    "other_tools";
    "unscored_action";
    "initial_cua_call";
    "sandboxed_exec_commands";
  ]

let review_mode_of policy = function
  | Computer_use -> Option.value policy.computer_use ~default:Disabled
  | Shell -> Option.value policy.shell ~default:Disabled
  | File_changes -> Option.value policy.file_changes ~default:Disabled
  | Mcp -> Option.value policy.mcp ~default:Disabled
  | Network -> Option.value policy.network ~default:Disabled
  | Permissions -> Option.value policy.permissions ~default:Disabled
  | Native_tool -> Synchronous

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

(* Adaptive scopes harden to synchronous; other tools always do. *)
let disable_scoring policy =
  let harden = function
    | Some Adaptive -> Some Synchronous
    | mode -> mode
  in
  {
    policy with
    computer_use = harden policy.computer_use;
    shell = harden policy.shell;
    file_changes = harden policy.file_changes;
    mcp = harden policy.mcp;
    network = harden policy.network;
    permissions = harden policy.permissions;
    other_tools = Synchronous;
  }

(* Omission retains the allowance for adaptive computer use. *)
let allows_initial_cua_call policy =
  Option.value policy.initial_cua_call
    ~default:(policy.computer_use = Some Adaptive)

(* Scope classification.  Node-REPL-backed MCP connectors/tools are
   computer use; other MCP is its own scope. *)
let scope_for_mcp_connector ~node_repl_backed =
  if node_repl_backed then Computer_use else Mcp

let multi_agent_state_changing_tools =
  [
    "spawn_agent";
    "send_message";
    "followup_task";
    "interrupt_agent";
    "stop_agent";
  ]

let scope_for_multi_agent_tool ~name ~namespace ~configured_namespace
    ~is_default_namespace =
  let matches_namespace =
    match configured_namespace with
    | Some configured -> namespace = Some configured
    | None -> is_default_namespace
  in
  if matches_namespace && List.mem name multi_agent_state_changing_tools
  then Some Native_tool
  else None

let starts_with prefix s =
  let n = String.length prefix in
  String.length s >= n && String.sub s 0 n = prefix

let scope_for_tool ~name ~namespace ~is_default_namespace ~node_repl_backed
    =
  if node_repl_backed then Some Computer_use
  else if
    (match namespace with
     | Some ns -> starts_with "mcp__" ns
     | None -> false)
    || starts_with "mcp__" name
  then Some Mcp
  else if
    name = "request_permissions"
    && (is_default_namespace || namespace = Some "permissions")
  then Some Permissions
  else if not is_default_namespace then None
  else
    match name with
    | "shell" | "shell_command" | "exec_command" | "write_stdin"
    | "execve" ->
        Some Shell
    | "apply_patch" -> Some File_changes
    | _ -> None

(* An absent map uses legacy config; an omitted scope in a supplied
   map is disabled.  The legacy metadata bit remains the transport
   understood by older CUA servers. *)
let guardian_review_mode ~catalog scope =
  Option.map (fun policy -> review_mode_of policy scope) catalog

let computer_use_review_required ~catalog ~node_repl_auto_review_required =
  match guardian_review_mode ~catalog Computer_use with
  | None -> node_repl_auto_review_required
  | Some mode -> mode <> Disabled

(* ---------- core guardian/coverage.rs ---------- *)

let scope_for_approval_action = function
  | `Exec_command | `Write_stdin -> Shell
  | `Apply_patch -> File_changes
  | `Mcp_tool_call node_repl_backed ->
      scope_for_mcp_connector ~node_repl_backed
  | `Network_access -> Network
  | `Request_permissions -> Permissions

(* ---------- config guardian.rs: legacy loader ---------- *)

(* Catalog policies take precedence over legacy scope/feature
   settings.  Computer-use-only is the legacy default scope. *)
let legacy_default_policy ~computer_use_only ~sandboxed_exec_commands =
  let other = if computer_use_only then Synchronous else Adaptive in
  {
    computer_use = Some Adaptive;
    shell = Some other;
    file_changes = Some other;
    mcp = Some other;
    network = Some other;
    permissions = Some other;
    other_tools = other;
    unscored = (if computer_use_only then Ignore else Age_score);
    initial_cua_call = Some computer_use_only;
    sandboxed_exec_commands =
      Some ((not computer_use_only) && sandboxed_exec_commands);
  }

(* Managed constraints: a reviewer allowlist that forbids user or
   auto review disables all scoring; a model-required review
   disables scoring except a retained initial-CUA computer-use
   mode. *)
let constrain_policy ~disables_all_scoring ~auto_review_required policy =
  if disables_all_scoring then disable_scoring policy
  else if auto_review_required then
    let computer_use = policy.computer_use in
    let initial = allows_initial_cua_call policy in
    let hardened = disable_scoring policy in
    if initial then { hardened with computer_use } else hardened
  else policy

let resolve_policy ~catalog ~legacy_default ~scoring_disabled
    ~node_repl_auto_review_required ~disables_all_scoring
    ~auto_review_required =
  let policy = Option.value catalog ~default:legacy_default in
  let policy =
    if
      catalog = None && allows_initial_cua_call policy
      && not node_repl_auto_review_required
    then
      {
        policy with
        computer_use = Some Synchronous;
        initial_cua_call = Some false;
        unscored = Invalidate_score;
      }
    else policy
  in
  (* Explicit catalog policies bypass the legacy feature gate. *)
  let policy =
    if scoring_disabled && catalog = None then disable_scoring policy
    else policy
  in
  constrain_policy ~disables_all_scoring ~auto_review_required policy

(* ---------- adaptive score decision ---------- *)

(* Adaptive: a current low-risk score allows fast; at/above the
   threshold, a stale authorization, or no score beyond the
   initial CUA allowance all require synchronous review.  A
   required-model policy has already hardened non-CUA scopes to
   synchronous, so a cached score is never reused there. *)
let action_decision ~mode ~score_basis_points ~threshold_basis_points
    ~authorization_current ~initial_allowance_available =
  match mode with
  | Disabled -> `No_guardian_review
  | Synchronous | Unknown_mode -> `Synchronous_review
  | Adaptive -> (
      match score_basis_points with
      | Some score
        when score < threshold_basis_points && authorization_current ->
          `Allow_with_current_low_score
      | Some _ -> `Synchronous_review
      | None ->
          if initial_allowance_available then
            `Allow_initial_cua_call
          else `Synchronous_review)

(* The synchronous CUA call consumes the initial allowance; later
   calls need a score or a full review. *)
let initial_allowance_after ~allowance ~scope ~synchronous_call =
  allowance && not (scope = Computer_use && synchronous_call)

(* User approval mode never scores; it does not change other modes. *)
let user_approval_skips_async ~reviewer_is_user = reviewer_is_user

(* Full access never scores and skips sensitive-action reviews,
   unless an encrypted MCP call requires guardian review. *)
let full_access_effective ~has_full_access ~require_guardian
    ~encrypted_mcp_call =
  has_full_access && not (require_guardian && encrypted_mcp_call)

(* ---------- score_authorization.rs / decision.rs ---------- *)

(* Authorization and policy captured for a score; consumers must
   revalidate before approval.  Currency is exact equality with a
   freshly captured snapshot. *)
type score_authorization = {
  permissions : string;
  settings : string;
  environments : string list;
  local_version : int;
  review_context_revision : int;
  root_version : int option;
  root_review_context_revision : int option;
  model_slug : string option;
  retained_context_complete : bool;
}

let authorization_is_current captured current = captured = current

(* A serving assessment lives with its invocation or code cell,
   without a separate cache. *)
type serving_assessment = {
  requires_review : bool;
  authorization : score_authorization;
}

(* Synchronous review is forced by an incomplete retained context,
   a permissions mismatch, a stale authorization, or (for MCP) an
   owner-permissions mismatch with the handling server's rules. *)
let serving_requires_synchronous ~assessment ~permissions
    ~current_authorization ~mcp_owner_permissions =
  (not assessment.authorization.retained_context_complete)
  || permissions <> Some assessment.authorization.permissions
  || not (authorization_is_current assessment.authorization
            current_authorization)
  ||
  match mcp_owner_permissions with
  | None -> false
  | Some owner -> owner <> assessment.authorization.permissions

(* Guardian is required by the caller, by a model-required review,
   or when requirements forbid the user reviewer. *)
let require_guardian ~requested ~model_requires_review
    ~user_reviewer_forbidden =
  requested || model_requires_review || user_reviewer_forbidden

(* An attached reviewer, a hook-rewritten input, or an explicit
   request each force synchronous review. *)
let require_synchronous_review ~requested ~hook_rewrote_input
    ~attached_reviewer_present =
  requested || hook_rewrote_input || attached_reviewer_present

(* No contributor is never an implicit allow: a missing decision
   requests the existing user flow.  Cancellation after extension
   callbacks, including cached decisions, aborts. *)
let final_decision ~cancelled decision =
  if cancelled then Some `Abort else decision

let approval_worker_thread_name = "codex-approval-review"

(* Routing pin: reviewers retain the parent-response snapshot
   through queueing/retries; the cookie never enters serialized
   request metadata or history. *)
let routing_cookie_serialized = false
let routing_pin_retained_through_retries = true

(* ---------- core config guardian_policy.rs ---------- *)

let requires_trusted_template ~managed_policy_present ~extra_policy =
  managed_policy_present
  ||
  match extra_policy with
  | Some policy -> String.trim policy <> ""
  | None -> false

(* Only an organization-pinned local catalog may tune a managed
   review threshold. *)
let allows_guardian_threshold ~origin_is_explicit_config
    ~catalog_pinned ~trusted_template_required ~managed_fallback =
  (not origin_is_explicit_config) || catalog_pinned
  || not (trusted_template_required || managed_fallback)

let normalize_policy_text = function
  | None -> None
  | Some value ->
      let trimmed = String.trim value in
      if trimmed = "" then None else Some trimmed

(* Requirements policy wins; the retained fallback only fills an
   absent requirements policy.  Extra policy is requirements-only. *)
let resolve_policy_text ~requirements_policy ~fallback_policy
    ~requirements_extra =
  let policy =
    match normalize_policy_text requirements_policy with
    | Some _ as present -> present
    | None -> normalize_policy_text fallback_policy
  in
  (policy, normalize_policy_text requirements_extra)

(* Effective reviewer: a required model forces auto review; an
   allowed request stands; otherwise the requirements value wins.
   The result must still pass the allowlist. *)
let resolve_reviewer ~requested ~model_required ~requested_allowed
    ~requirements_value ~result_allowed =
  let reviewer =
    if model_required then `Auto_review
    else if requested_allowed then requested
    else requirements_value
  in
  if result_allowed reviewer then Ok reviewer
  else Error "approvals reviewer not allowed by requirements"

(* ---------- config guardian_policy.rs ---------- *)

(* Reviewer permissions, model requirements and policy text always
   travel together in publication and preservation. *)
let copied_requirement_fields =
  [
    "approvals_reviewer";
    "auto_review_required_models";
    "guardian_policy_config_source";
    "guardian_extra_policy_source";
    "allowed_approvals_reviewers";
    "auto_review";
    "guardian_policy_config";
    "guardian_extra_policy";
  ]

(* Revisions are allocated before loading; publication records even
   unchanged observations to reject older in-flight work. *)
let snapshot_rejects_older ~published_revision ~incoming_revision =
  incoming_revision < published_revision

let snapshot_records_unchanged = true

(* Fallback layer projection: an omitted section contributes
   nothing; a table keeps only its policy key (even empty, it
   replaces an earlier scalar); a surviving scalar is retained and
   fails validation later. *)
let fallback_layer_projection = function
  | `Omitted -> None
  | `Table policy -> Some (`Table policy)
  | `Scalar value -> Some (`Scalar value)

(* ---------- protocol guardian_v2.rs ---------- *)

type async_classifier_mode = Snapshot | Conversation

(* Deprecated and ignored; classification always uses
   conversations. *)
let async_classifier_mode_default = Conversation
let async_classifier_mode_effective _ = Conversation

let async_classifier_mode_wire = function
  | Snapshot -> "snapshot"
  | Conversation -> "conversation"

let guardian_v2_model_config_fields =
  [
    "async_classifier_mode";
    "async_classifier_conversation_token_limit";
    "classifier_instructions";
    "review_threshold_basis_points";
    "max_tool_call_lag";
    "reasoning_effort";
    "transcript";
    "max_action_tokens";
    "max_classifier_instruction_tokens";
    "reuse_parent_compaction";
    "max_parent_compaction_tokens";
  ]

let guardian_v2_transcript_config_fields =
  [
    "sources";
    "include_images";
    "max_message_entry_tokens";
    "max_tool_entry_tokens";
    "max_message_transcript_tokens";
    "max_tool_transcript_tokens";
    "max_recent_non_user_entries";
  ]

(* Soft reset limit: past it, projected input may grow up to
   20,000 tokens beyond the fresh review's reported usage. *)
let async_history_soft_reset_growth_tokens = 20_000

let async_history_projection_cap ~token_limit ~reported_usage =
  max token_limit (reported_usage + async_history_soft_reset_growth_tokens)

(* ---------- history / checkpoint / transcript ---------- *)

let retained_omission_fields = [ "user_instructions"; "assistant_context" ]

(* Checkpoint entries carry the item plus optional guardian
   metadata, skipped when absent; readers also accept
   metadata-free checkpoints and legacy string IDs. *)
let checkpoint_entry_fields = [ "guardian_metadata" ]
let checkpoint_metadata_skipped_when_absent = true
let checkpoint_accepts_legacy_string_ids = true

(* Debug output exposes only the item count, never the items. *)
let checkpoint_debug ~item_count =
  Printf.sprintf "GuardianHistoryCheckpoint { items: %d }" item_count

(* A private reviewer has no reviewer of its own: no checkpoint. *)
let guardian_history_checkpoint_present ~trusted_guardian_reviewer
    ~history_has_checkpoint =
  (not trusted_guardian_reviewer) && history_has_checkpoint

(* Only MultiAgent V2 workers use a separate root history. *)
let guardian_root_history_version ~uses_v2_runtime ~thread_id
    ~reset_version =
  if uses_v2_runtime then Some (thread_id, reset_version) else None

(* Fork replay order: compacted checkpoint, optional world state,
   optional reference turn context, then token count. *)
let guardian_fork_history_order ~has_world_state ~has_reference_context =
  [ "compacted" ]
  @ (if has_world_state then [ "world_state" ] else [])
  @ (if has_reference_context then [ "turn_context" ] else [])
  @ [ "token_count" ]

type transcript_format = Line | Json

let transcript_format_default = Line

let transcript_format_wire = function Line -> "line" | Json -> "json"

(* ---------- analytics guardian_v2.rs ---------- *)

(* Payloads contain attribution and bounded outcomes, never prompts
   or tool arguments. *)
let guardian_v2_event_fields =
  [ "thread_id"; "turn_id"; "item_id"; "model"; "occurred_at_ms" ]

let guardian_v2_classification_fields =
  [
    "guardian_context_mode";
    "outcome";
    "risk_level";
    "duration_ms";
    "classifier_turn_id";
  ]

let guardian_v2_fast_decision_fields = [ "decision" ]
let guardian_v2_event_carries_prompt = false

(* The classifier turn id is shared across retries. *)
let classifier_turn_id_shared_across_retries = true

(* ---------- context guardian_policy.rs ---------- *)

(* The isolated developer policy provided to a Guardian reviewer. *)
let guardian_policy_fragment_role = "developer"
let guardian_policy_fragment_kind = "guardian.policy"
let guardian_policy_fragment_markers = ("", "")
