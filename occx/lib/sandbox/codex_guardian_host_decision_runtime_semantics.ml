(* Completeness deepening round 34 (sandbox): core guardian host
   decision/runtime cluster (2026-12-25).  Census at 16b129d2 vs
   upstream 52baeae: remaining plan-only 0 (round 4, re-verified;
   platform arms stay labelled unverified, never fake-green).
   Round 33 completed ext/guardian-v2; this module deepens the
   next cluster, core/src/guardian host-side files named only by
   shallow summaries in earlier rounds, 50 bodies semantic 1:1
   under upstream names, factored stages counted where upstream
   inlines them in one large body (the round-32/33 precedent):
   mod.rs 8 (GuardianReviewContext::{capture_project_instructions,
   model_context, from_resolved_settings, turn, environments},
   From<&StepContext>, From<TurnContext>, From<&TurnContext>),
   coverage.rs 1 (ApprovalAction::guardian_scope),
   feedback.rs 3 (record_failed_review::{outcome gate, serialize
   gate, capture + record}), score_authorization.rs 3
   (ScoreAuthorization::{is_current, current, for_session}),
   inference.rs 3 (GuardianInferenceContext::{resolve, for_config,
   configure_reviewer}), runtime.rs 4 (from_approval_action::
   {cwd convention, category/serialize/convert}, validate::
   {request gate, environment gate}), permissions.rs 7
   (check_environment_id, for_request, for_mcp_environment,
   for_tool, for_environment, executor_permissions,
   host_permissions), response_resampling.rs 4
   (ResponseResampling::{new, next, filter, finish_response}),
   shadow.rs 6 (ShadowReviewer::cancel_for_turn, start::{reason/
   observer/feature gates, cancellation gates + cohort setup,
   shadow runtime clone, prepared outcome arms, attempt + finish
   arms, spawn select/drain}), decision.rs 11
   (spawn_approval_decision, decide_approval::{timing attribution,
   critical-path blocker, cancellation binding, requirements +
   require_guardian, full-access/attached selection, serving
   revalidation, MCP owner revalidation, actor capture,
   ReviewRequest build + decide, post-decision cancellation}).
   approval_request.rs/routing.rs are re-export/type-only files;
   their vocabulary (ParentResponse, PendingReviewRouting) is
   carried here.  Host effects (session stores, history snapshots,
   extension registry, telemetry, tracing, task/thread spawn,
   clocks) enter as injected callbacks/inputs invoked in upstream
   order; decision order, bounds, wording and state transitions
   execute for real.  No platform arms; platform_verified = false.
   Approximations: async bodies resolve synchronously through the
   injected host (the shadow spawn select checks the abort/reset
   flags before running the review, then drains it after cancelling
   on interrupt, preserving final state); durations are integer
   milliseconds; session/config/profile/payload values are opaque
   host projections compared by identity strings where upstream
   compares values; RAII drops are explicit note_drop callbacks in
   upstream drop order.  ococ overlap registered only: no ococ
   core-guardian host decision/runtime code. *)

let platform_verified = false
let deepened_count = 50

module S = Codex_guardian_session

type guardian_scope = S.guardian_scope

(* ---- constants (verbatim) ---- *)

let guardian_max_root_message_tokens = 900

let auto_review_denied_action_approval_developer_prefix =
  "The user has manually approved a specific action that was previously \
   `Rejected`."

let default_mcp_server_environment_id = "local"
let max_guardian_environment_id_bytes = 256
let default_async_compaction_threshold_percent = 65
let thread_stack_size_bytes = 16 * 1024 * 1024
let approval_review_thread_name = "codex-approval-review"

(* ---- shared projections ---- *)

(* tokio CancellationToken: child tokens observe parent cancellation;
   drop guards cancel their token when dropped. *)
type cancellation_token = {
  mutable ct_cancelled : bool;
  ct_parent : cancellation_token option;
}

let cancellation_token_new () = { ct_cancelled = false; ct_parent = None }

let cancellation_child_token parent =
  { ct_cancelled = false; ct_parent = Some parent }

let rec cancellation_is_cancelled token =
  token.ct_cancelled
  ||
  match token.ct_parent with
  | Some parent -> cancellation_is_cancelled parent
  | None -> false

let cancellation_cancel token = token.ct_cancelled <- true

type drop_guard = { dg_token : cancellation_token }

let cancellation_drop_guard token = { dg_token = token }
let drop_guard_drop guard = cancellation_cancel guard.dg_token

type review_decision =
  | Decision_approved
  | Decision_denied of string
  | Decision_abort
  | Decision_timed_out

(* ReviewDecision::denied *)
let review_decision_denied rejection = Decision_denied rejection

type guardian_review_reason =
  | Reason_policy
  | Reason_fresh_required
  | Reason_missing_score
  | Reason_stale_score
  | Reason_invalid_score
  | Reason_incompatible_compaction
  | Reason_elevated_risk
  | Reason_scoring_failure
  | Reason_authorization_changed
  | Reason_unknown

type sandbox_permissions =
  | Sandbox_use_default
  | Sandbox_require_escalated
  | Sandbox_with_additional_permissions

(* SandboxPermissions::requires_escalated_permissions *)
let sandbox_permissions_requires_escalated_permissions = function
  | Sandbox_require_escalated -> true
  | Sandbox_use_default | Sandbox_with_additional_permissions -> false

type path_convention = Convention_windows | Convention_posix

(* routing.rs: the cookie never enters serialized metadata/history. *)
type parent_response = {
  pr_id : string;
  pr_routing_affinity : string option;
}

(* Installed for the exclusive lifetime of one review. *)
type pending_review_routing = {
  mutable prr_parent : parent_response option;
}

(* GuardianPermissionContext (context): denied roots/globs only. *)
type guardian_permission_context = {
  gpc_environment_id : string option;
  gpc_denied_paths : string list;
  gpc_denied_globs : string list;
  mutable gpc_reviewing_escalated_exec : bool;
}

(* PermissionProfile projection: the unreadable-root/glob queries
   permissions.rs makes, host- and executor-context flavours. *)
type permission_profile_projection = {
  ppp_id : string;
  ppp_unreadable_roots_with_cwd : string -> string list;
  ppp_unreadable_globs_with_cwd : string -> string list;
  ppp_unreadable_roots_with_context :
    string -> (string list, string) result;
  ppp_unreadable_globs_with_context :
    string -> (string list, string) result;
}

let permission_profile_projection_empty id =
  { ppp_id = id;
    ppp_unreadable_roots_with_cwd = (fun _ -> []);
    ppp_unreadable_globs_with_cwd = (fun _ -> []);
    ppp_unreadable_roots_with_context = (fun _ -> Ok []);
    ppp_unreadable_globs_with_context = (fun _ -> Ok []) }

(* FileSystemSandboxContext projection for MCP prompt permissions. *)
type file_system_sandbox_context = {
  fssc_cwd : string;
  fssc_cwd_abs : (string, string) result;
  fssc_permissions : permission_profile_projection;
  fssc_policy_context : string;
}

type guardian_request_kind =
  | Req_exec_command
  | Req_write_stdin
  | Req_apply_patch
  | Req_mcp_tool_call
  | Req_native_tool_call
  | Req_network_access
  | Req_request_permissions

(* GuardianApprovalRequest projection: only the fields the host
   files in this cluster read. *)
type guardian_approval_request = {
  gar_kind : guardian_request_kind;
  gar_target_environment_id : string option;
  gar_tool_call_id : string option;
  gar_turn_id : string option;
  gar_sandbox_permissions : sandbox_permissions option;
  gar_prompt_permissions :
    (string * file_system_sandbox_context) option;
  gar_network_trigger_call_id : string option;
  gar_server : string option;
  gar_connector_id : string option;
}

let guardian_approval_request_empty kind =
  { gar_kind = kind;
    gar_target_environment_id = None;
    gar_tool_call_id = None;
    gar_turn_id = None;
    gar_sandbox_permissions = None;
    gar_prompt_permissions = None;
    gar_network_trigger_call_id = None;
    gar_server = None;
    gar_connector_id = None }

let guardian_request_target_environment_id request =
  request.gar_target_environment_id

(* guardian_request_turn_id: network/permissions carry their own
   turn; every other kind falls back to the context turn. *)
let guardian_request_turn_id request context_turn_id =
  match request.gar_kind with
  | Req_network_access | Req_request_permissions -> (
      match request.gar_turn_id with
      | Some turn_id -> turn_id
      | None -> context_turn_id)
  | Req_exec_command | Req_write_stdin | Req_apply_patch
  | Req_mcp_tool_call | Req_native_tool_call ->
      context_turn_id

let guardian_request_target_item_id request = request.gar_tool_call_id

(* ApprovalAction projection (tools/sandboxing). *)
type approval_action_exec = {
  ae_environment_id : string;
  ae_cwd : string;
}

type approval_action_mcp = {
  am_server : string;
  am_connector_id : string option;
}

type approval_action =
  | Action_exec_command of approval_action_exec
  | Action_write_stdin
  | Action_apply_patch
  | Action_mcp_tool_call of approval_action_mcp
  | Action_network_access
  | Action_request_permissions

(* coverage.rs: ApprovalAction::guardian_scope *)
let guardian_scope_of_approval_action = function
  | Action_exec_command _ | Action_write_stdin -> S.Scope_shell
  | Action_apply_patch -> S.Scope_file_changes
  | Action_mcp_tool_call mcp ->
      (* GuardianScope::for_mcp_connector *)
      if S.is_node_repl_backed_connector ~server:mcp.am_server
           ~connector_id:mcp.am_connector_id
      then S.Scope_computer_use
      else S.Scope_mcp
  | Action_network_access -> S.Scope_network
  | Action_request_permissions -> S.Scope_permissions

(* ---- score_authorization.rs ---- *)

type guardian_authorization_version = {
  gav_id : string;
  gav_retained_context_complete : bool;
}

type score_authorization = {
  sa_permissions : guardian_permission_context;
  sa_settings : string;
  sa_environments : string list;
  sa_local : guardian_authorization_version;
  sa_review_context_revision : int;
  sa_root : guardian_authorization_version option;
  sa_root_review_context_revision : int option;
  sa_model : string option;
}

type serving_assessment = {
  sv_requires_review : bool;
  sv_authorization : score_authorization;
}

type score_authorization_host = {
  sah_guardian_root_snapshot :
    unit ->
    ( (guardian_authorization_version * int) option,
      string )
    result;
  sah_conversation_history_snapshot :
    unit -> guardian_authorization_version * int;
  sah_thread_settings_snapshot : unit -> string;
  sah_environment_selections : unit -> string list;
  sah_model_info : unit -> string option;
}

(* ScoreAuthorization::for_session *)
let score_authorization_for_session host permissions =
  match host.sah_guardian_root_snapshot () with
  | Error _ as error -> error
  | Ok root ->
      let local, review_context_revision =
        host.sah_conversation_history_snapshot ()
      in
      Ok
        { sa_permissions = permissions;
          sa_settings = host.sah_thread_settings_snapshot ();
          sa_environments = host.sah_environment_selections ();
          sa_local = local;
          sa_review_context_revision = review_context_revision;
          sa_root = Option.map fst root;
          sa_root_review_context_revision = Option.map snd root;
          sa_model = host.sah_model_info () }

(* ScoreAuthorization::current *)
let score_authorization_current host permissions =
  score_authorization_for_session host permissions

(* ScoreAuthorization::is_current *)
let score_authorization_is_current host authorization =
  match
    score_authorization_current host authorization.sa_permissions
  with
  | Ok current -> Ok (authorization = current)
  | Error _ as error -> error

(* ---- mod.rs: GuardianReviewContext ---- *)

type encrypted_mcp_call = {
  emc_call : string;
  emc_connector_id : string option;
  emc_declaration : string;
}

type turn_environment_projection = {
  tep_selection_environment_id : string;
  tep_executor_platform_os : string option;
  tep_is_remote : bool;
  tep_cwd : string;
  tep_cwd_abs : (string, string) result;
  tep_permission_profile : permission_profile_projection;
  tep_policy_context : string;
}

type turn_context_projection = {
  tcp_turn_id : string;
  tcp_config_id : string;
  tcp_cwd : string;
  tcp_parent_response : parent_response option;
  tcp_root_turn_id : string option;
  tcp_initial_environments : turn_environment_projection list;
  tcp_model_slug : string;
  tcp_model_default_reasoning_level : string option;
  tcp_reasoning_effort : string option;
  tcp_reasoning_summary : string;
  tcp_personality : string option;
  tcp_approval_policy : string;
  tcp_approvals_reviewer : string;
  tcp_request_country : string;
  tcp_guardian_review_timeout_ms : int;
  tcp_feature_guardian_v2 : bool;
  tcp_feature_guardian_v3_shadow : bool;
  tcp_feature_critical_path_timing : bool;
  tcp_work_budget_config_present : bool;
  tcp_effective_permission_profile : string;
}

let turn_context_projection_default turn_id =
  { tcp_turn_id = turn_id;
    tcp_config_id = "config";
    tcp_cwd = "/workspace";
    tcp_parent_response = None;
    tcp_root_turn_id = None;
    tcp_initial_environments = [];
    tcp_model_slug = "model";
    tcp_model_default_reasoning_level = None;
    tcp_reasoning_effort = None;
    tcp_reasoning_summary = "auto";
    tcp_personality = None;
    tcp_approval_policy = "on-request";
    tcp_approvals_reviewer = "auto_review";
    tcp_request_country = "";
    tcp_guardian_review_timeout_ms = 90000;
    tcp_feature_guardian_v2 = false;
    tcp_feature_guardian_v3_shadow = false;
    tcp_feature_critical_path_timing = false;
    tcp_work_budget_config_present = false;
    tcp_effective_permission_profile = "workspace" }

type guardian_review_context = {
  mutable grc_review_id : string option;
  mutable grc_root_evidence : string option;
  grc_request_country : string;
  grc_serving_assessment : serving_assessment option;
  grc_guardian_probe : bool option;
  grc_hook_rewrote_input : bool;
  grc_parent_response : parent_response option;
  mutable grc_enclosing_invocation_id : string option;
  grc_encrypted_mcp_call : encrypted_mcp_call option;
  grc_turn : turn_context_projection;
  grc_reviewed_action_root_turn_id : string option;
  mutable grc_review_execution : string option;
  grc_environments : turn_environment_projection list;
  mutable grc_project_instructions : string option;
  grc_model_slug : string;
  grc_model_default_reasoning_level : string option;
  grc_reasoning_effort : string option;
  grc_reasoning_summary : string;
  grc_personality : string option;
  grc_approval_policy : string;
  grc_approvals_reviewer : string;
}

let guardian_review_context_clone context =
  { context with grc_review_id = context.grc_review_id }

(* GuardianReviewContext::capture_project_instructions: keep the
   issuing instructions across retries. *)
let guardian_review_context_capture_project_instructions host_snapshot
    context =
  if context.grc_project_instructions = None then
    context.grc_project_instructions <- host_snapshot context

type model_invocation_context = {
  mic_model_slug : string;
  mic_reasoning_effort : string option;
}

(* GuardianReviewContext::model_context *)
let guardian_review_context_model_context context =
  { mic_model_slug = context.grc_model_slug;
    mic_reasoning_effort =
      (match context.grc_reasoning_effort with
       | Some _ as effort -> effort
       | None -> context.grc_model_default_reasoning_level) }

type resolved_step_settings = {
  rss_request_country : string;
  rss_model_slug : string;
  rss_model_default_reasoning_level : string option;
  rss_reasoning_effort : string option;
  rss_reasoning_summary : string;
  rss_personality : string option;
  rss_approval_policy : string;
  rss_approvals_reviewer : string;
}

(* GuardianReviewContext::from_resolved_settings *)
let guardian_review_context_from_resolved_settings turn settings
    environments reviewed_action_root_turn_id =
  { grc_review_id = None;
    grc_root_evidence = None;
    grc_request_country = settings.rss_request_country;
    grc_serving_assessment = None;
    grc_guardian_probe = None;
    grc_hook_rewrote_input = false;
    grc_parent_response = turn.tcp_parent_response;
    grc_enclosing_invocation_id = None;
    grc_encrypted_mcp_call = None;
    grc_turn = turn;
    grc_reviewed_action_root_turn_id = reviewed_action_root_turn_id;
    grc_review_execution = None;
    grc_environments = environments;
    grc_project_instructions = None;
    grc_model_slug = settings.rss_model_slug;
    grc_model_default_reasoning_level =
      settings.rss_model_default_reasoning_level;
    grc_reasoning_effort = settings.rss_reasoning_effort;
    grc_reasoning_summary = settings.rss_reasoning_summary;
    grc_personality = settings.rss_personality;
    grc_approval_policy = settings.rss_approval_policy;
    grc_approvals_reviewer = settings.rss_approvals_reviewer }

(* GuardianReviewContext::turn / ::environments *)
let guardian_review_context_turn context = context.grc_turn
let guardian_review_context_environments context = context.grc_environments

type step_context_projection = {
  scp_turn : turn_context_projection;
  scp_settings : resolved_step_settings;
  scp_serving_assessment : serving_assessment option;
  scp_guardian_probe : bool option;
  scp_hook_rewrote_input : bool;
  scp_environments : turn_environment_projection list;
  scp_loaded_agents_md : string option;
}

(* From<&Arc<StepContext>>: project instructions default to the
   empty LoadedAgentsMd when the step loaded none. *)
let guardian_review_context_from_step_context step =
  { grc_review_id = None;
    grc_root_evidence = None;
    grc_request_country = step.scp_settings.rss_request_country;
    grc_serving_assessment = step.scp_serving_assessment;
    grc_guardian_probe = step.scp_guardian_probe;
    grc_hook_rewrote_input = step.scp_hook_rewrote_input;
    grc_parent_response = step.scp_turn.tcp_parent_response;
    grc_enclosing_invocation_id = None;
    grc_encrypted_mcp_call = None;
    grc_turn = step.scp_turn;
    grc_reviewed_action_root_turn_id = step.scp_turn.tcp_root_turn_id;
    grc_review_execution = None;
    grc_environments = step.scp_environments;
    grc_project_instructions =
      Some
        (match step.scp_loaded_agents_md with
         | Some loaded -> loaded
         | None -> "");
    grc_model_slug = step.scp_settings.rss_model_slug;
    grc_model_default_reasoning_level =
      step.scp_settings.rss_model_default_reasoning_level;
    grc_reasoning_effort = step.scp_settings.rss_reasoning_effort;
    grc_reasoning_summary = step.scp_settings.rss_reasoning_summary;
    grc_personality = step.scp_settings.rss_personality;
    grc_approval_policy = step.scp_settings.rss_approval_policy;
    grc_approvals_reviewer = step.scp_settings.rss_approvals_reviewer }

(* From<Arc<TurnContext>>: initial settings/environments, no
   serving assessment, no project instructions yet. *)
let guardian_review_context_from_turn_context turn =
  { grc_review_id = None;
    grc_root_evidence = None;
    grc_request_country = turn.tcp_request_country;
    grc_serving_assessment = None;
    grc_guardian_probe = None;
    grc_hook_rewrote_input = false;
    grc_parent_response = turn.tcp_parent_response;
    grc_enclosing_invocation_id = None;
    grc_encrypted_mcp_call = None;
    grc_turn = turn;
    grc_reviewed_action_root_turn_id = turn.tcp_root_turn_id;
    grc_review_execution = None;
    grc_environments = turn.tcp_initial_environments;
    grc_project_instructions = None;
    grc_model_slug = turn.tcp_model_slug;
    grc_model_default_reasoning_level =
      turn.tcp_model_default_reasoning_level;
    grc_reasoning_effort = turn.tcp_reasoning_effort;
    grc_reasoning_summary = turn.tcp_reasoning_summary;
    grc_personality = turn.tcp_personality;
    grc_approval_policy = turn.tcp_approval_policy;
    grc_approvals_reviewer = turn.tcp_approvals_reviewer }

(* From<&Arc<TurnContext>> *)
let guardian_review_context_from_turn_context_ref turn =
  guardian_review_context_from_turn_context turn

(* ---- inference.rs ---- *)

type model_provider_projection = {
  mpp_id : string;
  mutable mpp_request_max_retries : int;
  mutable mpp_stream_max_retries : int;
}

type guardian_config_projection = {
  mutable gcp_model_provider_id : string;
  mutable gcp_model_provider : model_provider_projection;
  mutable gcp_model_providers : (string * model_provider_projection) list;
  mutable gcp_guardian_policy_config : string option;
  mutable gcp_guardian_transcript_mode : string;
  mutable gcp_guardian_conversation_history_prompt : string option;
  mutable gcp_guardian_model_provider : string option;
  mutable gcp_model_catalog : string option;
  mutable gcp_model_context_window : int option;
  mutable gcp_async_compaction_threshold_percent : int;
  mutable gcp_model_auto_compact_token_limit : int option;
  mutable gcp_model_auto_compact_token_limit_scope : string;
  mutable gcp_tool_output_token_limit : int option;
  mutable gcp_model_verbosity : string option;
  mutable gcp_compact_prompt : string option;
  mutable gcp_service_tier : string option;
  gcp_managed_guardian_policy : string option;
  gcp_http_client_factory_for_provider : string -> string;
}

type guardian_inference_context = {
  gic_auth : string;
  gic_provider_id : string;
  gic_provider : model_provider_projection;
  gic_models_manager : string;
  gic_http_client_factory : string;
  gic_service_tier : string option;
}

(* GuardianInferenceContext::resolve: the actor's tier belongs to a
   different inference provider, so service_tier starts None. *)
let guardian_inference_context_resolve config selected_id auth provider
    models_manager =
  { gic_auth = auth;
    gic_provider_id = selected_id;
    gic_provider = provider;
    gic_models_manager = models_manager;
    gic_http_client_factory =
      config.gcp_http_client_factory_for_provider selected_id;
    gic_service_tier = None }

(* GuardianInferenceContext::for_config *)
let guardian_inference_context_for_config config store_get =
  if config.gcp_guardian_model_provider = None then Ok None
  else
    match store_get () with
    | Some context -> Ok (Some context)
    | None ->
        Error
          "host-selected Guardian inference context is not initialized"

(* GuardianInferenceContext::configure_reviewer: the reviewer config
   already contains the host's blocking-review retry policy, so the
   selected provider inherits those retry counts before replacing
   the actor provider wholesale. *)
let guardian_inference_context_configure_reviewer context config =
  let provider = { context.gic_provider with mpp_id = context.gic_provider.mpp_id } in
  provider.mpp_request_max_retries <-
    config.gcp_model_provider.mpp_request_max_retries;
  provider.mpp_stream_max_retries <-
    config.gcp_model_provider.mpp_stream_max_retries;
  config.gcp_model_providers <-
    List.remove_assoc config.gcp_model_provider_id
      config.gcp_model_providers;
  config.gcp_model_provider_id <- context.gic_provider_id;
  config.gcp_model_provider <- provider;
  config.gcp_model_providers <-
    (context.gic_provider_id, provider)
    :: List.remove_assoc context.gic_provider_id
         config.gcp_model_providers;
  config.gcp_guardian_policy_config <- config.gcp_managed_guardian_policy;
  config.gcp_guardian_transcript_mode <- "default";
  config.gcp_guardian_conversation_history_prompt <- None;
  config.gcp_guardian_model_provider <- None;
  config.gcp_model_catalog <- None;
  config.gcp_model_context_window <- None;
  config.gcp_async_compaction_threshold_percent <-
    default_async_compaction_threshold_percent;
  config.gcp_model_auto_compact_token_limit <- None;
  config.gcp_model_auto_compact_token_limit_scope <- "default";
  config.gcp_tool_output_token_limit <- None;
  config.gcp_model_verbosity <- None;
  config.gcp_compact_prompt <- None;
  config.gcp_service_tier <- context.gic_service_tier

(* ---- permissions.rs ---- *)

(* check_environment_id: bound both JSON and permission evidence
   without restricting manual approvals. *)
let check_environment_id = function
  | Some id when String.length id > max_guardian_environment_id_bytes ->
      Error
        (Printf.sprintf
           "approval environment id exceeds Guardian's %d-byte limit"
           max_guardian_environment_id_bytes)
  | Some _ | None -> Ok ()

(* host_permissions *)
let host_permissions environment_id profile cwd =
  { gpc_environment_id = environment_id;
    gpc_denied_paths = profile.ppp_unreadable_roots_with_cwd cwd;
    gpc_denied_globs = profile.ppp_unreadable_globs_with_cwd cwd;
    gpc_reviewing_escalated_exec = false }

(* executor_permissions: remote restrictions must not be interpreted
   using the filesystem running Guardian; denied globs are sorted
   and deduped, errors propagate as messages. *)
let executor_permissions environment_id profile policy_context =
  match profile.ppp_unreadable_globs_with_context policy_context with
  | Error _ as error -> error
  | Ok denied_globs -> (
      match
        profile.ppp_unreadable_roots_with_context policy_context
      with
      | Error _ as error -> error
      | Ok denied_paths ->
          let denied_globs =
            List.sort_uniq String.compare denied_globs
          in
          Ok
            { gpc_environment_id = Some environment_id;
              gpc_denied_paths = denied_paths;
              gpc_denied_globs = denied_globs;
              gpc_reviewing_escalated_exec = false })

(* for_mcp_environment *)
let for_mcp_environment environment_id sandbox =
  match check_environment_id (Some environment_id) with
  | Error _ as error -> error
  | Ok () ->
      if environment_id = default_mcp_server_environment_id then
        match sandbox.fssc_cwd_abs with
        | Ok cwd ->
            Ok
              (host_permissions (Some environment_id)
                 sandbox.fssc_permissions cwd)
        | Error _ ->
            executor_permissions environment_id sandbox.fssc_permissions
              sandbox.fssc_policy_context
      else
        executor_permissions environment_id sandbox.fssc_permissions
          sandbox.fssc_policy_context

type environment_resolution_host = {
  erh_resolve_env :
    string option -> (turn_environment_projection, string) result;
  erh_turn_permission_profile : unit -> permission_profile_projection;
}

(* for_environment *)
let for_environment host context environment_id =
  let turn = guardian_review_context_turn context in
  let environment_result =
    match environment_id with
    | Some id -> (
        match host.erh_resolve_env (Some id) with
        | Ok environment -> Ok (Some environment)
        | Error _ as error -> error)
    | None -> (
        match host.erh_resolve_env None with
        | Ok environment -> Ok (Some environment)
        | Error _ -> Ok None)
  in
  match environment_result with
  | Error _ as error -> error
  | Ok environment ->
      let native_cwd =
        match environment with
        | Some environment when not environment.tep_is_remote -> (
            match environment.tep_cwd_abs with
            | Ok cwd -> Some cwd
            | Error _ -> None)
        | Some _ | None -> None
      in
      let permission_profile =
        match environment with
        | Some environment -> environment.tep_permission_profile
        | None -> host.erh_turn_permission_profile ()
      in
      (match (environment, native_cwd) with
       | Some environment, None ->
           executor_permissions
             environment.tep_selection_environment_id permission_profile
             environment.tep_policy_context
       | _ ->
           let cwd =
             match native_cwd with
             | Some cwd -> cwd
             | None -> turn.tcp_cwd
           in
           Ok
             (host_permissions
                (Option.map
                   (fun environment ->
                     environment.tep_selection_environment_id)
                   environment)
                permission_profile cwd))

(* for_request: MCP prompt permissions win over the turn context;
   escalated exec is stamped onto whichever context resolved. *)
let for_request host request context =
  let permissions_result =
    match (request.gar_kind, request.gar_prompt_permissions) with
    | Req_mcp_tool_call, Some (environment_id, sandbox) -> (
        match for_mcp_environment environment_id sandbox with
        | Ok permissions -> Ok (Some permissions)
        | Error _ as error -> error)
    | _ -> (
        match context with
        | None -> Ok None
        | Some context -> (
            match
              for_environment host context
                (guardian_request_target_environment_id request)
            with
            | Ok permissions -> Ok (Some permissions)
            | Error _ as error -> error))
  in
  match permissions_result with
  | Error _ as error -> error
  | Ok permissions ->
      (match (permissions, request.gar_kind) with
       | Some permissions, Req_exec_command ->
           permissions.gpc_reviewing_escalated_exec <-
             (match request.gar_sandbox_permissions with
              | Some sandbox_permissions ->
                  sandbox_permissions_requires_escalated_permissions
                    sandbox_permissions
              | None -> false)
       | _ -> ());
      Ok permissions

type tool_invocation_projection = {
  tip_context : guardian_review_context;
  tip_is_mcp_environments : bool;
  tip_single_environment_id : string option;
  tip_local_selection_present : bool;
}

(* for_tool: host MCP tools can serve remote-only turns, where
   Guardian needs the turn's permissions rather than the server
   owner's local environment. *)
let for_tool host invocation =
  let environment_id =
    if invocation.tip_is_mcp_environments
       && invocation.tip_single_environment_id
          = Some default_mcp_server_environment_id
       && not invocation.tip_local_selection_present
    then None
    else invocation.tip_single_environment_id
  in
  for_environment host invocation.tip_context environment_id

(* ---- runtime.rs ---- *)

type review_action = {
  ra_category : guardian_scope;
  ra_action : (string, string) result;
  ra_tool_call_id : string option;
  ra_request : (guardian_approval_request, string) result;
}

type approval_request_reasons = { arr_retry : string option }

type guardian_review_options = {
  gro_require_guardian : bool;
  gro_require_synchronous_review : bool;
  mutable gro_external_cancel : cancellation_token option;
}

type review_runtime = {
  rr_attached_reviewer : string option;
  mutable rr_captured_actor_history : string option;
  rr_session_id : string;
  rr_history_reset : cancellation_token;
  mutable rr_context : guardian_review_context;
  rr_request : review_action;
  rr_reasons : approval_request_reasons;
  rr_options : guardian_review_options;
}

type from_approval_action_host = {
  faah_serialize_action : approval_action -> (string, string) result;
  faah_into_guardian_request :
    approval_action ->
    path_convention option ->
    (guardian_approval_request, string) result;
  faah_infer_path_convention : string -> path_convention option;
  faah_native_convention : path_convention;
  faah_review_action_from_request :
    guardian_approval_request -> string * string option;
}

(* from_approval_action cwd-convention stage: legacy executors did
   not report their OS, so spelling-based inference is preserved. *)
let exec_command_cwd_convention host context action =
  match action with
  | Action_exec_command exec ->
      let executor_platform_os =
        match
          List.find_opt
            (fun environment ->
              environment.tep_selection_environment_id
              = exec.ae_environment_id)
            context.grc_environments
        with
        | Some environment -> environment.tep_executor_platform_os
        | None -> None
      in
      Some
        (match executor_platform_os with
         | Some "windows" -> Convention_windows
         | Some _ -> Convention_posix
         | None -> (
             match host.faah_infer_path_convention exec.ae_cwd with
             | Some convention -> convention
             | None -> host.faah_native_convention))
  | Action_write_stdin | Action_apply_patch | Action_mcp_tool_call _
  | Action_network_access | Action_request_permissions ->
      None

(* from_approval_action *)
let from_approval_action host action context =
  let convention = exec_command_cwd_convention host context action in
  let category = guardian_scope_of_approval_action action in
  let original = host.faah_serialize_action action in
  match host.faah_into_guardian_request action convention with
  | Ok request ->
      let action_json, tool_call_id =
        host.faah_review_action_from_request request
      in
      { ra_category = category;
        ra_action = Ok action_json;
        ra_tool_call_id = tool_call_id;
        ra_request = Ok request }
  | Error error ->
      { ra_category = category;
        ra_action = original;
        ra_tool_call_id = None;
        ra_request = Error error }

(* validate: preserve the checks previously made before entering
   Guardian from tool approvals. *)
let validate_review_action log_error action context =
  match action.ra_request with
  | Error error ->
      log_error error "failed to build automatic approval action";
      Error
        (review_decision_denied
           "automatic approval review could not prepare the action")
  | Ok request -> (
      match guardian_request_target_environment_id request with
      | Some environment_id
        when not
               (List.exists
                  (fun environment ->
                    environment.tep_selection_environment_id
                    = environment_id)
                  context.grc_environments) ->
          let message =
            if request.gar_kind = Req_write_stdin then
              "automatic approval review cannot access the terminal's \
               environment; select it before retrying"
            else
              "automatic approval review cannot access the request's \
               environment"
          in
          Error (review_decision_denied message)
      | Some _ | None -> Ok request)

(* ---- feedback.rs ---- *)

type review_feedback_context = {
  rfc_review_id : string option;
  rfc_reviewed_thread_id : string;
  rfc_reviewed_turn_id : string;
  rfc_target_item_id : string option;
  rfc_reviewer_thread_id : string;
  rfc_model : string;
  rfc_action : string;
  rfc_action_truncated : bool;
  rfc_instructions : string option;
  rfc_history : string list;
}

type failed_review_feedback = {
  frf_into_record : review_feedback_context -> string option;
}

type record_failed_review_host = {
  rfrh_for_outcome : string -> failed_review_feedback option;
  rfrh_format_action_pretty :
    guardian_approval_request -> (string, string) result;
  rfrh_warn : string -> unit;
  rfrh_get_prompt_base_instructions : unit -> string;
  rfrh_clone_history : unit -> string list;
  rfrh_record_guardian_review_failure : string -> unit;
  rfrh_parent_thread_id : string;
  rfrh_reviewer_thread_id : string;
}

(* record_failed_review: capture before reviewer cleanup; a
   serialization failure warns and retains nothing. *)
let record_failed_review host context request model outcome =
  match host.rfrh_for_outcome outcome with
  | None -> ()
  | Some feedback -> (
      match host.rfrh_format_action_pretty request with
      | Error _ ->
          host.rfrh_warn "Could not serialize Guardian feedback action"
      | Ok action ->
          let instructions = host.rfrh_get_prompt_base_instructions () in
          let history = host.rfrh_clone_history () in
          let record =
            feedback.frf_into_record
              { rfc_review_id = context.grc_review_id;
                rfc_reviewed_thread_id = host.rfrh_parent_thread_id;
                rfc_reviewed_turn_id =
                  guardian_request_turn_id request
                    context.grc_turn.tcp_turn_id;
                rfc_target_item_id =
                  guardian_request_target_item_id request;
                rfc_reviewer_thread_id = host.rfrh_reviewer_thread_id;
                rfc_model = model;
                rfc_action = action;
                rfc_action_truncated = false;
                rfc_instructions = Some instructions;
                rfc_history = history }
          in
          (match record with
           | Some record ->
               host.rfrh_record_guardian_review_failure record
           | None -> ()))

(* ---- response_resampling.rs ---- *)

type response_item_projection = {
  rip_id : string;
  rip_assistant_text : string option;
  (* ToolRouter::build_tool_call outcome: Ok None means no dispatch. *)
  rip_build_tool_call : (string option, string) result;
}

type response_event =
  | Event_output_item_done of response_item_projection
  | Event_output_item_added
  | Event_output_text_delta
  | Event_tool_call_input_delta
  | Event_reasoning_summary_delta
  | Event_reasoning_summary_done
  | Event_reasoning_content_delta
  | Event_reasoning_summary_part_added
  | Event_created
  | Event_completed
  | Event_safety_buffering
  | Event_server_model
  | Event_model_verifications
  | Event_turn_moderation_metadata
  | Event_guardian_assessment
  | Event_server_reasoning_included
  | Event_rate_limits
  | Event_models_etag
  | Event_model_etag

type review_response_selection = {
  rrs_reconsider_denials : bool;
  rrs_record_completion :
    string option -> string -> string option -> bool;
}

type buffered_review = {
  mutable br_retry_prompt : string option;
  mutable br_output : response_item_projection list;
}

type response_resampling = {
  rs_selection : review_response_selection option;
  mutable rs_review : buffered_review option;
  mutable rs_accepted_output : response_item_projection list;
  mutable rs_update_usage_boundary : bool;
}

(* ResponseResampling::new *)
let response_resampling_new selection prompt =
  { rs_selection = selection;
    rs_review =
      (match selection with
       | Some selection when selection.rrs_reconsider_denials ->
           Some { br_retry_prompt = Some prompt; br_output = [] }
       | Some _ | None -> None);
    rs_accepted_output = [];
    rs_update_usage_boundary = false }

(* ResponseResampling::next: accepted output replays before the
   live stream is polled again. *)
let response_resampling_next state stream_next =
  match state.rs_accepted_output with
  | item :: rest ->
      state.rs_accepted_output <- rest;
      Some (Ok (Event_output_item_done item))
  | [] -> stream_next ()

(* ResponseResampling::filter: provisional output is buffered;
   tool calls proceed immediately with their preceding reasoning,
   deltas are swallowed, lifecycle events pass through. *)
let response_resampling_filter state event =
  match state.rs_review with
  | None -> Some event
  | Some review -> (
      match event with
      | Event_output_item_done item ->
          let dispatch =
            match item.rip_build_tool_call with
            | Ok None -> false
            | Ok (Some _) | Error _ -> true
          in
          review.br_output <- review.br_output @ [ item ];
          if dispatch then begin
            state.rs_accepted_output <-
              state.rs_accepted_output @ review.br_output;
            review.br_output <- [];
            state.rs_review <- None
          end;
          None
      | Event_output_item_added | Event_output_text_delta
      | Event_tool_call_input_delta | Event_reasoning_summary_delta
      | Event_reasoning_summary_done | Event_reasoning_content_delta
      | Event_reasoning_summary_part_added ->
          None
      | Event_created | Event_completed | Event_safety_buffering
      | Event_server_model | Event_model_verifications
      | Event_turn_moderation_metadata | Event_guardian_assessment
      | Event_server_reasoning_included | Event_rate_limits
      | Event_models_etag | Event_model_etag ->
          Some event)

let last_assistant_message items =
  List.fold_left
    (fun found item ->
      match item.rip_assistant_text with
      | Some _ as text -> text
      | None -> found)
    None items

(* ResponseResampling::finish_response: accepts buffered output or
   returns the original prompt to retry after accounting; buffering
   continues until the second verdict can be replayed. *)
let response_resampling_finish_response state end_turn has_usage
    request_id response_id =
  match state.rs_selection with
  | None -> None
  | Some selection ->
      let candidate =
        match state.rs_review with
        | Some review
          when review.br_retry_prompt <> None
               && end_turn <> Some false ->
            last_assistant_message review.br_output
        | Some _ | None -> None
      in
      if selection.rrs_record_completion request_id response_id candidate
      then
        match state.rs_review with
        | None -> None
        | Some review ->
            review.br_output <- [];
            let retry_prompt = review.br_retry_prompt in
            review.br_retry_prompt <- None;
            retry_prompt
      else
        match state.rs_review with
        | None -> None
        | Some review ->
            state.rs_review <- None;
            state.rs_update_usage_boundary <-
              has_usage && review.br_output <> [];
            state.rs_accepted_output <-
              state.rs_accepted_output @ review.br_output;
            None

(* ---- shadow.rs ---- *)

type shadow_turn = { st_aborted : cancellation_token }

(* ShadowReviewer::cancel_for_turn *)
let shadow_cancel_for_turn get_or_init_shadow_turn =
  cancellation_cancel (get_or_init_shadow_turn ()).st_aborted

type cohort_sample = {
  cs_id : string;
  cs_preparation_failed : review_decision -> int -> unit;
  cs_finish : string -> string -> unit;
}

type attached_review_projection = {
  mutable arp_feedback_enabled : bool;
  mutable arp_posts_at_start : int option;
  arp_attempt :
    review_runtime ->
    string ->
    approval_request_reasons ->
    string option ->
    int ->
    cancellation_token ->
    string * string;
}

type prepared_approval_projection = {
  mutable pap_attached : attached_review_projection option;
  pap_id : string;
}

type shadow_observer = {
  so_reviewer_id : string;
  so_replay_actor_history : bool;
  so_cancellation : cancellation_token;
  so_variant_label : string;
  so_subscribed_post_count : unit -> int;
}

type shadow_start_host = {
  ssh_get_observer : unit -> shadow_observer option;
  ssh_routes_approval_policy_to_guardian : string -> string -> bool;
  ssh_validate_action : unit -> (unit, review_decision) result;
  ssh_get_reviewer_tasks : unit -> cancellation_token option;
  ssh_get_or_init_shadow_turn : unit -> shadow_turn;
  ssh_cohort_start :
    guardian_scope -> string -> cohort_sample * cohort_sample;
  ssh_spawn : (unit -> unit) -> unit;
  ssh_run_before_review_deadline :
    int ->
    cancellation_token ->
    (unit ->
     (prepared_approval_projection, review_decision) result) ->
    ( (prepared_approval_projection, review_decision) result,
      review_decision )
    result;
  ssh_approval_inputs :
    review_runtime -> (guardian_approval_request * string, review_decision) result;
  ssh_prepare_approval :
    review_runtime ->
    string ->
    guardian_approval_request ->
    string ->
    int ->
    cancellation_token ->
    (prepared_approval_projection, review_decision) result;
  ssh_debug : string -> unit;
  ssh_note_drop : string -> unit;
}

(* start gates stage: a fresh review cannot be cut short by a late
   async approval; even an unenforced budget can add reminders to
   the live agent's prompt, so a configured budget also excludes. *)
let shadow_start_gates host live reason =
  if reason <> Reason_fresh_required then None
  else
    match host.ssh_get_observer () with
    | None -> None
    | Some observer ->
        let turn = live.rr_context.grc_turn in
        if live.rr_attached_reviewer <> None
           || (observer.so_replay_actor_history
               && live.rr_captured_actor_history = None)
           || not turn.tcp_feature_guardian_v3_shadow
           || not turn.tcp_feature_guardian_v2
           || not
                (host.ssh_routes_approval_policy_to_guardian
                   live.rr_context.grc_approval_policy
                   live.rr_context.grc_approvals_reviewer)
           || turn.tcp_work_budget_config_present
           || (match host.ssh_validate_action () with
               | Error _ -> true
               | Ok () -> false)
        then None
        else Some observer

(* start: runs a best-effort GV3 verdict alongside each required
   fresh GV2 verdict; no evidence, client events or feedback are
   published. *)
let shadow_start host live approval_id reason =
  match shadow_start_gates host live reason with
  | None -> None
  | Some observer -> (
      match host.ssh_get_reviewer_tasks () with
      | None -> None
      | Some runtime_cancellation ->
          let shadow_turn = host.ssh_get_or_init_shadow_turn () in
          if cancellation_is_cancelled live.rr_history_reset
             || cancellation_is_cancelled runtime_cancellation
             || cancellation_is_cancelled shadow_turn.st_aborted
             || cancellation_is_cancelled observer.so_cancellation
          then None
          else
            let turn = live.rr_context.grc_turn in
            let category = live.rr_request.ra_category in
            let posts_at_start = observer.so_subscribed_post_count () in
            let baseline, candidate =
              host.ssh_cohort_start category observer.so_variant_label
            in
            let deadline_ms = turn.tcp_guardian_review_timeout_ms in
            let shadow_context =
              guardian_review_context_clone live.rr_context
            in
            shadow_context.grc_review_execution <- None;
            let shadow =
              { live with
                rr_attached_reviewer = Some observer.so_reviewer_id;
                rr_captured_actor_history =
                  (if observer.so_replay_actor_history then
                     live.rr_captured_actor_history
                   else None);
                rr_context = shadow_context }
            in
            let review_id = approval_id in
            let cancel =
              cancellation_child_token observer.so_cancellation
            in
            let pending = cancellation_drop_guard cancel in
            let cancel_on_interrupt = cancellation_drop_guard cancel in
            let review () =
              let prepared =
                host.ssh_run_before_review_deadline deadline_ms cancel
                  (fun () ->
                    match host.ssh_approval_inputs shadow with
                    | Error _ as error -> error
                    | Ok (request, context) ->
                        host.ssh_prepare_approval shadow review_id
                          request context deadline_ms cancel)
              in
              if cancellation_is_cancelled cancel then ()
              else
                let prepared =
                  match prepared with
                  | Ok (Ok prepared) -> Some prepared
                  | Error Decision_timed_out ->
                      host.ssh_debug
                        "Guardian shadow preparation timed out";
                      candidate.cs_preparation_failed Decision_timed_out
                        deadline_ms;
                      None
                  | Error _ -> None
                  | Ok (Error decision) ->
                      host.ssh_debug
                        "Guardian shadow preparation failed";
                      candidate.cs_preparation_failed decision
                        deadline_ms;
                      None
                in
                (match prepared with
                 | None -> ()
                 | Some prepared -> (
                     match prepared.pap_attached with
                     | None -> ()
                     | Some attached ->
                         prepared.pap_attached <- None;
                         attached.arp_feedback_enabled <- false;
                         attached.arp_posts_at_start <-
                           Some posts_at_start;
                         (* A retry could observe instructions that
                            arrived after the live decision: one
                            attempt only. *)
                         if cancellation_is_cancelled
                              shadow.rr_history_reset
                            || cancellation_is_cancelled cancel
                         then ()
                         else
                           let outcome, analytics =
                             attached.arp_attempt shadow prepared.pap_id
                               shadow.rr_reasons
                               shadow.rr_captured_actor_history
                               deadline_ms cancel
                           in
                           host.ssh_note_drop "attached";
                           host.ssh_note_drop "prepared";
                           if cancellation_is_cancelled cancel
                              && String.length outcome >= 6
                              && String.sub outcome 0 6 = "error:"
                           then
                             host.ssh_debug
                               "Guardian shadow review cancelled"
                           else begin
                             candidate.cs_finish outcome analytics;
                             host.ssh_debug
                               ("Guardian shadow outcome " ^ outcome)
                           end))
            in
            let history_reset = live.rr_history_reset in
            host.ssh_spawn (fun () ->
                if cancellation_is_cancelled shadow_turn.st_aborted
                   || cancellation_is_cancelled history_reset
                then begin
                  drop_guard_drop cancel_on_interrupt;
                  (* Drain the cancelled attempt before releasing
                     its reviewer. *)
                  review ()
                end
                else review ());
            Some (pending, baseline))

(* ---- decision.rs ---- *)

type spawn_approval_decision_host = {
  sadh_spawn_thread :
    string -> int -> (unit -> review_decision option) ->
    (unit, string) result;
  sadh_block_on : (unit -> review_decision option) -> review_decision option;
  sadh_send : review_decision option -> unit;
  sadh_log_error : string -> string -> unit;
}

(* spawn_approval_decision *)
let spawn_approval_decision host decide =
  let spawn_result =
    host.sadh_spawn_thread approval_review_thread_name
      thread_stack_size_bytes (fun () ->
        let decision = host.sadh_block_on decide in
        host.sadh_send decision;
        decision)
  in
  match spawn_result with
  | Ok () -> ()
  | Error error ->
      host.sadh_log_error error
        "failed to spawn automatic approval review worker"

type requirements_projection = {
  rp_id : string;
  rp_auto_review_required_for_model : string -> bool;
  rp_approvals_reviewer_can_set_user : (unit, string) result;
}

type review_request_projection = {
  rrp_model_slug : string;
  rrp_turn_id : string;
  rrp_serving_assessment_requires_review : bool option;
  rrp_host : review_runtime;
  rrp_approval_id : string;
  rrp_tool_call_id : string option;
  rrp_action : string option;
  rrp_thread_id : string;
  rrp_category : guardian_scope;
  rrp_approval_policy : string;
  rrp_approvals_reviewer : string;
  rrp_require_guardian : bool;
  rrp_require_synchronous_review : bool;
  rrp_model_requires_review : bool;
  rrp_async_enabled : bool;
  rrp_retried : bool;
  rrp_escalated_exec : bool;
  rrp_full_access : bool;
  rrp_cancellation : cancellation_token;
  rrp_timeout_ms : int;
  rrp_host_deadline_ms : int option;
  rrp_log_assessments : bool;
}

type decide_approval_host = {
  dah_start_review_for_turn : string -> string -> string option;
  dah_invalidate_critical_path : string -> unit;
  dah_start_critical_path_blocker : string -> string;
  dah_history_reset : unit -> cancellation_token;
  dah_cancel_when_either :
    cancellation_token -> cancellation_token -> cancellation_token;
  dah_insert_turn_config : string -> unit;
  dah_live_requirements : unit -> requirements_projection;
  dah_turn_requirements : unit -> requirements_projection;
  dah_has_full_access : string -> string -> bool;
  dah_get_attached_reviewer : unit -> string option;
  dah_host_guardian_context_present : unit -> bool;
  dah_environment_host : environment_resolution_host;
  dah_with_root_evidence_limits :
    int option ->
    cancellation_token ->
    (unit -> (score_authorization, string) result) ->
    (score_authorization, string) result;
  dah_score_authorization_host : score_authorization_host;
  dah_get_shadow_replay_actor_history : unit -> bool;
  dah_conversation_history_snapshot : unit -> string;
  dah_decide : review_request_projection -> review_decision option;
  dah_log_assessments : bool;
  dah_thread_id : string;
  dah_note_drop : string -> unit;
}

(* decide_approval timing stage: network display identity differs
   from its owning tool invocation, so timing correlation stays
   separate from reviewer provenance. *)
let decide_approval_timing_call_id request =
  match request.ra_request with
  | Ok request when request.gar_kind = Req_network_access ->
      request.gar_network_trigger_call_id
  | Ok _ | Error _ -> request.ra_tool_call_id

(* decide_approval: [None] requests the existing user flow; no
   contributor is never an implicit allow. *)
let decide_approval host context review_id request reasons options =
  let turn = context.grc_turn in
  let review_timing =
    if turn.tcp_feature_critical_path_timing then
      let timing =
        match decide_approval_timing_call_id request with
        | Some call_id ->
            host.dah_start_review_for_turn call_id turn.tcp_turn_id
        | None -> None
      in
      if timing = None then
        host.dah_invalidate_critical_path "UnattributedReview";
      timing
    else None
  in
  (* A network decision can outlive its original tool timer. *)
  let network_review =
    match request.ra_request with
    | Ok request -> request.gar_kind = Req_network_access
    | Error _ -> false
  in
  let review_blocker =
    if network_review || review_timing = None then
      Some (host.dah_start_critical_path_blocker "UnattributedReview")
    else None
  in
  context.grc_review_execution <- review_timing;
  let history_reset = host.dah_history_reset () in
  let cancellation =
    match options.gro_external_cancel with
    | Some external_cancel ->
        options.gro_external_cancel <- None;
        host.dah_cancel_when_either external_cancel history_reset
    | None -> cancellation_child_token history_reset
  in
  let cancel_on_drop = cancellation_drop_guard cancellation in
  host.dah_insert_turn_config turn.tcp_config_id;
  let mcp_requirements =
    let is_mcp =
      match request.ra_request with
      | Ok request -> request.gar_kind = Req_mcp_tool_call
      | Error _ ->
          request.ra_category = S.Scope_mcp
          || request.ra_category = S.Scope_computer_use
    in
    if is_mcp then Some (host.dah_turn_requirements ()) else None
  in
  (* Live requirements can harden review; MCP also keeps mandatory
     restrictions from the issuing turn. *)
  let requirements =
    host.dah_live_requirements ()
    :: (match mcp_requirements with
        | Some requirements -> [ requirements ]
        | None -> [])
  in
  let model_requires_review =
    List.exists
      (fun requirements ->
        requirements.rp_auto_review_required_for_model
          context.grc_model_slug)
      requirements
  in
  let require_guardian =
    options.gro_require_guardian || model_requires_review
    || List.exists
         (fun requirements ->
           match requirements.rp_approvals_reviewer_can_set_user with
           | Error _ -> true
           | Ok () -> false)
         requirements
  in
  let has_full_access =
    host.dah_has_full_access context.grc_approval_policy
      turn.tcp_effective_permission_profile
  in
  let requires_encrypted_review =
    require_guardian && context.grc_encrypted_mcp_call <> None
  in
  let full_access = has_full_access && not requires_encrypted_review in
  let attached_reviewer =
    if full_access then None else host.dah_get_attached_reviewer ()
  in
  let require_synchronous_review =
    ref
      (options.gro_require_synchronous_review
       || context.grc_hook_rewrote_input
       || attached_reviewer <> None)
  in
  let host_deadline_ms =
    if host.dah_host_guardian_context_present () then
      Some turn.tcp_guardian_review_timeout_ms
    else None
  in
  if (not !require_synchronous_review)
     && context.grc_serving_assessment <> None
  then begin
    let assessment =
      match context.grc_serving_assessment with
      | Some assessment -> assessment
      | None -> assert false
    in
    let permissions =
      match request.ra_request with
      | Ok request -> (
          match
            for_environment host.dah_environment_host context
              (guardian_request_target_environment_id request)
          with
          | Ok permissions -> Some permissions
          | Error _ -> None)
      | Error _ -> None
    in
    require_synchronous_review :=
      (not
         assessment.sv_authorization.sa_local
           .gav_retained_context_complete)
      || permissions <> Some assessment.sv_authorization.sa_permissions
      || (match
            host.dah_with_root_evidence_limits host_deadline_ms
              cancellation (fun () ->
                score_authorization_for_session
                  host.dah_score_authorization_host
                  assessment.sv_authorization.sa_permissions)
          with
          | Ok current -> assessment.sv_authorization <> current
          | Error _ -> true);
    (* MCP prepares the call after the response is scored; the score
       must also match the handling server's rules. *)
    if not !require_synchronous_review then
      match request.ra_request with
      | Ok request
        when request.gar_kind = Req_mcp_tool_call
             && request.gar_prompt_permissions <> None -> (
          match request.gar_prompt_permissions with
          | Some (environment_id, sandbox) ->
              let owner_permissions =
                match for_mcp_environment environment_id sandbox with
                | Ok permissions -> Some permissions
                | Error _ -> None
              in
              require_synchronous_review :=
                owner_permissions
                <> Some assessment.sv_authorization.sa_permissions
          | None -> ())
      | Ok _ | Error _ -> ()
  end;
  let retried = reasons.arr_retry <> None in
  (* Capture the actor before the live verdict releases the call. *)
  let capture =
    attached_reviewer <> None
    || host.dah_get_shadow_replay_actor_history ()
  in
  let captured_actor_history =
    if capture then Some (host.dah_conversation_history_snapshot ())
    else None
  in
  let escalated_exec =
    match request.ra_request with
    | Ok request when request.gar_kind = Req_exec_command -> (
        match request.gar_sandbox_permissions with
        | Some sandbox_permissions ->
            sandbox_permissions_requires_escalated_permissions
              sandbox_permissions
        | None -> false)
    | Ok _ | Error _ -> false
  in
  let decision =
    host.dah_decide
      { rrp_model_slug = context.grc_model_slug;
        rrp_turn_id = turn.tcp_turn_id;
        rrp_serving_assessment_requires_review =
          Option.map
            (fun assessment -> assessment.sv_requires_review)
            context.grc_serving_assessment;
        rrp_host =
          { rr_attached_reviewer = attached_reviewer;
            rr_captured_actor_history = captured_actor_history;
            rr_session_id = host.dah_thread_id;
            rr_history_reset = history_reset;
            rr_context = context;
            rr_request = request;
            rr_reasons = reasons;
            rr_options = options };
        rrp_approval_id = review_id;
        rrp_tool_call_id = request.ra_tool_call_id;
        rrp_action =
          (match request.ra_action with
           | Ok action -> Some action
           | Error _ -> None);
        rrp_thread_id = host.dah_thread_id;
        rrp_category = request.ra_category;
        rrp_approval_policy = context.grc_approval_policy;
        rrp_approvals_reviewer = context.grc_approvals_reviewer;
        rrp_require_guardian = require_guardian;
        rrp_require_synchronous_review = !require_synchronous_review;
        rrp_model_requires_review = model_requires_review;
        rrp_async_enabled = turn.tcp_feature_guardian_v2;
        rrp_retried = retried;
        rrp_escalated_exec = escalated_exec;
        rrp_full_access = full_access;
        rrp_cancellation = cancellation;
        rrp_timeout_ms = turn.tcp_guardian_review_timeout_ms;
        rrp_host_deadline_ms = host_deadline_ms;
        rrp_log_assessments = host.dah_log_assessments }
  in
  (* Enforce cancellation after extension callbacks too, including
     cached decisions. *)
  let decision =
    if cancellation_is_cancelled history_reset
       || cancellation_is_cancelled cancellation
    then Some Decision_abort
    else decision
  in
  (match review_timing with
   | Some _ -> host.dah_note_drop "review_timing"
   | None -> ());
  (match review_blocker with
   | Some _ -> host.dah_note_drop "review_blocker"
   | None -> ());
  drop_guard_drop cancel_on_drop;
  decision
