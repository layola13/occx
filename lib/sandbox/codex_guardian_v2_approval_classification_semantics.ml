(* Completeness deepening round 31 (sandbox): guardian-v2
   approval/classification cluster (2026-12-25).  Census at
   5d73a4f3 vs upstream 52baeae: remaining plan-only 0 (round 4,
   re-verified; platform arms stay labelled unverified, never
   fake-green).  Round 30 left approval, classification,
   conversation, observation and the sampler family; this module
   deepens the whole of async_scorer/approval.rs (432 lines) and
   async_scorer/classification.rs (558 lines) semantic 1:1 as 50
   bodies under upstream names: approval 26 (GuardianApproval
   Reviewer::decide, decide_request and its full-access/ask-user
   gate, review-scope-model selection, base-config resolution,
   guardian-config lazy cell, initial policy, explicit-provider
   hardening, constrained_live_policy, mode gate, reason
   selection, async-approval wait, route metric, synchronous
   dispatch, cached_evidence and its missing-cache, inspect,
   action-fits, readiness, compaction, initial-CUA,
   authorization, score-age, lag, verdict and cached-context
   bodies); classification 24 (Classification::run, pending-score
   construction, metadata race, superseded early record,
   root-snapshot failure, trusted-skill collection,
   authorization rewrite, action section/budgeting, review
   fragments, transcript collection, context-build failure,
   review-model selection, instructions rendering, sampling
   request, conversation request, prepare/spawn, score race,
   decisions-skipped, output risk parse, SecurityRiskScore
   build, currency gate, publish/persist, final outcome record,
   tail decisions).
   Host effects (thread manager/thread/config stores, classifier
   catalog, policy loader/requirements, conversation backend,
   history snapshot, sampler presence, authorization snapshot,
   metrics/tracing/analytics/warning sinks, reservation prepare,
   task spawn, decisions sampler, rollout append, clocks, uuid)
   enter as injected callbacks/inputs invoked in upstream order;
   the decision order, bounds, wording and state transitions
   execute for real.  No platform arms; platform_verified =
   false.  Approximations: async bodies resolve synchronously
   through the injected host (biased select is expiry-check
   first, then the metadata/score future, with the upstream
   post-metadata expiry recheck; a score future that expires
   while awaiting reports Superseded from the host); the pending
   async-approval future is a thunk the synchronous reviewer may
   invoke, returning None where upstream stays pending forever;
   durations are integer milliseconds; sampled_at is float
   seconds; ModelInfo/Config/requirements/permissions/evidence
   payloads are opaque host projections, never logged;
   ScoreAuthorization equality is by host identity string, the
   same identity the score cache stores.  ococ overlap
   registered only: no ococ guardian-v2 approval/classification
   code. *)

let platform_verified = false
let deepened_count = 50

module V = Codex_guardian_v2_async_scorer_semantics
module L = Codex_guardian_v2_lifecycle_decisions_semantics
module S = Codex_guardian_session
module CP = Codex_guardian_context_preparation
module PS = Codex_guardian_reviewer_prompt_shadow_semantics
module P = Codex_guardian_reviewer_pool_reporting_semantics

let sat_add a b = if a > max_int - b then max_int else a + b

(* ---- shared projections ---- *)

type metrics = L.extension_metrics

(* AskForApproval (protocol.rs): granular carries its config. *)
type granular_approval_config = {
  granular_sandbox_approval : bool;
  granular_rules : bool;
  granular_skill_approval : bool;
  granular_request_permissions : bool;
  granular_mcp_elicitations : bool;
}

type ask_for_approval =
  | Approval_unless_trusted (* serde "untrusted" *)
  | Approval_on_request (* default; alias "on-failure" *)
  | Approval_granular of granular_approval_config
  | Approval_never

(* ApprovalDecision (extension-api approval_review.rs).  Reviewed
   carries the host ReviewDecision projection. *)
type approval_decision =
  | Decision_allow
  | Decision_reviewed of string
  | Decision_ask_user

(* GuardianScoreAuthorization projection: identity for cache
   equality plus the fields approval/classification read. *)
type score_authorization = {
  sa_identity : string;
  sa_permissions : string;
  sa_local_user_message_revision : int;
  sa_local_retained_context_complete : bool;
  sa_review_context_revision : int;
  sa_root : CP.guardian_authorization_version option;
  sa_root_review_context_revision : int option;
}

(* ConversationBackend projection: score progress plus the watch
   halves and activity predicate. *)
type conversation_cache = {
  cc_progress : V.score_progress;
  cc_subscribe : unit -> unit;
  cc_changed : unit -> bool; (* false = watch closed *)
  cc_is_active : unit -> bool;
}

(* The pending async-approval future: Some context (possibly
   None context) once cached evidence authorizes, None where
   upstream stays pending. *)
type async_approval = unit -> CP.cached_approval_context option option

type approval_config = { ac_guardian_model_provider_present : bool }

type approval_input = {
  ai_approval_id : string;
  ai_thread_id : string;
  ai_full_access : bool;
  ai_require_guardian : bool;
  ai_approvals_reviewer : V.approvals_reviewer;
  ai_approval_policy : ask_for_approval;
  ai_sampling_model : string; (* ModelInfo projection *)
  ai_sampling_model_slug : string;
  ai_category : S.guardian_scope;
  ai_require_fresh_review : bool;
  ai_serving_assessment : bool option; (* requires_review *)
  ai_tool_call_id : string option;
  ai_action : PS.json;
  ai_permissions : string option;
  ai_metrics : metrics option;
  ai_synchronous_reviewer :
    P.guardian_review_reason -> async_approval option -> string option;
}

type approval_host = {
  ah_upgrade_manager : unit -> string option;
  ah_get_thread : string -> (string, string) result;
  ah_get_turn_config : unit -> approval_config option;
  ah_explicit_classifier_model :
    approval_config -> (string option, string) result;
  ah_thread_store_config : unit -> V.guardian_v2_config option;
  ah_resolve_config :
    approval_config -> (V.guardian_v2_config, string) result;
  ah_with_classifier_defaults :
    V.guardian_v2_config -> string option ->
    (V.guardian_v2_config, string) result;
  ah_policy_loader_resolve : string option -> S.guardian_model_policy;
  ah_policy_for_model :
    V.guardian_v2_config -> string option -> S.guardian_model_policy;
  ah_constrain_config_requirements :
    S.guardian_model_policy -> string option -> S.guardian_model_policy;
  ah_constrain_live_requirements :
    S.guardian_model_policy -> string option -> S.guardian_model_policy;
  ah_conversation_for_review : approval_input -> conversation_cache option;
  ah_history_context_mode : unit -> V.guardian_context_mode;
  ah_sampler_present : unit -> bool;
  ah_select_parent_compaction :
    V.guardian_context_mode -> V.guardian_v2_config -> (unit, string) result;
  ah_is_current_sampling_model : string -> bool;
  ah_score_authorization_current :
    string -> (score_authorization, string) result;
  ah_now_seconds : unit -> float;
  ah_debug : (string * string) list -> unit;
}

(* ---- approval.rs: gates and policy assembly ---- *)

(* Full access allows outright; otherwise a non-required review
   for the user reviewer, or under a policy other than
   OnRequest/Granular, asks the user. *)
let decide_request_gate input =
  if input.ai_full_access then Some Decision_allow
  else if
    (not input.ai_require_guardian)
    && (input.ai_approvals_reviewer = V.Reviewer_user
        || not
             (match input.ai_approval_policy with
              | Approval_on_request | Approval_granular _ -> true
              | Approval_unless_trusted | Approval_never -> false))
  then Some Decision_ask_user
  else None

(* Only an explicit provider reviews under the classifier model;
   otherwise the sampling model determines the review policy. *)
let review_scope_model ~has_explicit_guardian_provider ~classifier_model
    ~model =
  if has_explicit_guardian_provider then classifier_model else Some model

(* Thread-store config wins; otherwise resolve from the turn
   config, dropping resolution errors. *)
let base_config host config =
  match host.ah_thread_store_config () with
  | Some config -> Some config
  | None -> (
      match host.ah_resolve_config config with
      | Ok config -> Some config
      | Error _ -> None)

(* LazyCell: forced at most once, on first deref. *)
type 'a lazy_cell = { mutable lc_value : 'a option; lc_init : unit -> 'a }

let lazy_cell_new init = { lc_value = None; lc_init = init }

let lazy_cell_force cell =
  match cell.lc_value with
  | Some value -> value
  | None ->
      let value = cell.lc_init () in
      cell.lc_value <- Some value;
      value

(* No base config: the policy loader with the feature forced on.
   Otherwise the config's own policy for the review-scope model. *)
let initial_policy host base review_scope_model =
  match base with
  | None -> host.ah_policy_loader_resolve review_scope_model
  | Some config -> host.ah_policy_for_model config review_scope_model

(* Explicit provider: an unresolvable classifier config disables
   scoring, then config requirements constrain under the sampling
   model slug (not the classifier's). *)
let explicit_provider_hardening host ~guardian_config policy model_slug =
  let policy =
    if Option.is_none (lazy_cell_force guardian_config) then
      S.disable_scoring policy
    else policy
  in
  host.ah_constrain_config_requirements policy (Some model_slug)

(* constrained_live_policy: clone, then live thread requirements
   constrain under the sampling model slug. *)
let constrained_live_policy host policy model_slug =
  host.ah_constrain_live_requirements policy (Some model_slug)

(* Mode gate: non-adaptive records out_of_scope even when the
   next line asks the user; disabled without a guardian
   requirement asks the user; adaptive excludes fresh-required,
   and counts the adaptive review. *)
let mode_gate input mode =
  if mode <> S.Review_adaptive then
    L.record_fast_decision input.ai_metrics "deferred" "out_of_scope";
  if mode = S.Review_disabled && not input.ai_require_guardian then
    Error Decision_ask_user
  else begin
    let adaptive = mode = S.Review_adaptive && not input.ai_require_fresh_review in
    if adaptive then
      (match input.ai_metrics with
       | Some metrics ->
           metrics.counter "codex.guardian_v2.adaptive_review" 1 []
       | None -> ());
    Ok adaptive
  end

(* ---- approval.rs: cached_evidence ---- *)

(* No cache: readiness false, deferred missing_score. *)
let cached_missing_cache (metrics : metrics option) =
  (match metrics with
   | Some metrics ->
       metrics.counter "codex.guardian_v2.score_readiness" 1
         [ ("ready", "false") ]
   | None -> ());
  L.record_fast_decision metrics "deferred" "missing_score";
  Error P.Reason_missing_score

(* A switch can happen while collecting evidence or waiting for
   a late score: inspect only counts while the sampling model is
   still current. *)
let inspect_current host input cache =
  let cached = V.score_progress_inspect cache.cc_progress input.ai_tool_call_id in
  if host.ah_is_current_sampling_model input.ai_sampling_model then Ok cached
  else Error P.Reason_missing_score

(* action_for_review drops the two MCP description fields;
   pretty JSON plus one byte must fit the token byte budget
   (approx_bytes_for_tokens = tokens * 4, saturating). *)
let action_fits action max_action_tokens =
  let action =
    match PS.json_get_field action "tool" with
    | Some (PS.Json_string "mcp_tool_call") -> (
        match action with
        | PS.Json_object fields ->
            PS.Json_object
              (List.filter
                 (fun (key, _) ->
                   key <> "tool_description"
                   && key <> "connector_description")
                 fields)
        | other -> other)
    | _ -> action
  in
  let max_action_bytes =
    if max_action_tokens > max_int / 4 then max_int
    else max_action_tokens * 4
  in
  sat_add (String.length (PS.json_to_string_pretty action)) 1
  <= max_action_bytes

let score_readiness_metric (metrics : metrics option) (cached : V.cached_score) =
  match metrics with
  | Some metrics ->
      metrics.counter "codex.guardian_v2.score_readiness" 1
        [ ( "ready",
            if Option.is_some cached.V.cached_action_risk then "true"
            else "false" ) ]
  | None -> ()

(* Non-legacy context needs the sampler and a compatible parent
   compaction; a missing sampler is a silent MissingScore. *)
let compaction_gate host input config context_mode =
  if context_mode = V.Mode_legacy then Ok ()
  else if not (host.ah_sampler_present ()) then Error P.Reason_missing_score
  else
    match host.ah_select_parent_compaction context_mode config with
    | Ok () -> Ok ()
    | Error _ ->
        L.record_fast_decision input.ai_metrics "deferred"
          "incompatible_compaction";
        Error P.Reason_incompatible_compaction

(* Initial CUA call: computer-use scope, policy allowance, js /
   browser_js on a node-repl-backed connector, exactly one JS
   execution so far; live policy must still allow it adaptively,
   else a silent Policy error. *)
let initial_cua_gate input policy permitted (cached : V.cached_score)
    (metrics : metrics option) =
  let action = input.ai_action in
  let tool_name =
    match PS.json_get_field action "tool_name" with
    | Some (PS.Json_string name) -> Some name
    | _ -> None
  in
  let server =
    match PS.json_get_field action "server" with
    | Some (PS.Json_string server) -> server
    | _ -> ""
  in
  let connector_id =
    match PS.json_get_field action "connector_id" with
    | Some (PS.Json_string id) -> Some id
    | _ -> None
  in
  if
    input.ai_category = S.Scope_computer_use
    && S.allows_initial_cua_call policy
    && (tool_name = Some "js" || tool_name = Some "browser_js")
    && S.is_node_repl_backed_connector ~server ~connector_id
    && cached.V.cached_js_executions = 1
  then
    if
      (not (S.allows_initial_cua_call permitted))
      || S.review_mode permitted input.ai_category <> S.Review_adaptive
    then Some (Error P.Reason_policy)
    else begin
      L.record_fast_decision metrics "approved" "initial_cua_call";
      Some (Ok None)
    end
  else None

(* Permissions must resolve and the current authorization
   snapshot must be collectable; both failures are
   AuthorizationChanged with distinct fast-decision labels. *)
let authorization_current host input (metrics : metrics option) =
  match input.ai_permissions with
  | None ->
      L.record_fast_decision metrics "deferred"
        "permission_resolution_error";
      Error P.Reason_authorization_changed
  | Some permissions -> (
      match host.ah_score_authorization_current permissions with
      | Ok current -> Ok current
      | Error _ ->
          L.record_fast_decision metrics "deferred"
            "root_evidence_unavailable";
          Error P.Reason_authorization_changed)

(* Age of the sampled input including inference time, clamped at
   zero for a future timestamp (duration_since unwrap_or_default)
   and at i64::MAX milliseconds. *)
let score_age_metric host (metrics : metrics option) (cached : V.cached_score) =
  match (metrics, cached.V.cached_sampled_at) with
  | Some metrics, Some sampled_at ->
      let age_seconds = max 0.0 (host.ah_now_seconds () -. sampled_at) in
      let age_ms = int_of_float (age_seconds *. 1000.0) in
      metrics.histogram "codex.guardian_v2.score_age_ms" age_ms []
  | _ -> ()

let lag_metric (metrics : metrics option) (cached : V.cached_score) =
  match metrics with
  | Some metrics ->
      metrics.histogram L.tool_call_lag_metric cached.V.cached_lag []
  | None -> ()

(* Low-risk cached context: only a score at or before the action
   supplies context for cancelling a pending review; root
   versions zip root with its review-context revision. *)
let cached_context current (cached : V.cached_score) =
  if cached.V.cached_score_at_or_before_action then
    Some
      { CP.cac_user_message_revision =
          current.sa_local_user_message_revision;
        CP.cac_review_context_revision = current.sa_review_context_revision;
        CP.cac_root_versions =
          (match (current.sa_root, current.sa_root_review_context_revision) with
           | Some root, Some revision -> Some (root, revision)
           | _ -> None) }
  else None

(* The verdict match, in upstream arm order: unscored failure
   beats missing, lag beats unscored failure when a score
   exists, then authorization, action ordering, live-policy
   adaptivity (silent Policy), low-risk approval, elevated,
   and NaN falls through to invalid. *)
let cached_verdict host input config permitted current (cached : V.cached_score)
    (metrics : metrics option) =
  let deferred reason label =
    host.ah_debug
      [ ("approval_id", input.ai_approval_id);
        ("fallback_reason", label);
        ("message", "requesting synchronous review") ];
    L.record_fast_decision metrics "deferred" label;
    Error reason
  in
  match cached.V.cached_action_risk with
  | None when cached.V.cached_has_unscored_failure ->
      deferred P.Reason_scoring_failure "scoring_failure"
  | None -> deferred P.Reason_missing_score "missing_score"
  | Some _ when cached.V.cached_lag > config.V.config_max_tool_call_lag ->
      (match metrics with
       | Some metrics ->
           metrics.counter L.review_fallback_metric 1
             [ ("fallback_reason", "score_lag") ]
       | None -> ());
      deferred P.Reason_stale_score "stale_score"
  | Some _ when cached.V.cached_has_unscored_failure ->
      deferred P.Reason_scoring_failure "scoring_failure"
  | Some score when score < config.V.config_review_threshold ->
      if cached.V.cached_authorization <> Some current.sa_identity then
        deferred P.Reason_authorization_changed "authorization_changed"
      else if
        Option.is_some input.ai_tool_call_id
        && not cached.V.cached_score_at_or_before_action
      then deferred P.Reason_missing_score "missing_score"
      else if
        S.review_mode permitted input.ai_category <> S.Review_adaptive
      then Error P.Reason_policy
      else begin
        L.record_fast_decision metrics "approved" "low_risk";
        Ok (cached_context current cached)
      end
  | Some score when score >= config.V.config_review_threshold ->
      deferred P.Reason_elevated_risk "elevated_risk"
  | Some _ -> deferred P.Reason_invalid_score "invalid_score"

(* Any success permits initial approval.  Host order: action
   fits, history snapshot, live policy, inspect, readiness,
   oversized, compaction, initial CUA, authorization, live
   policy again, inspect again, age, oversized again, retained
   completeness, lag, verdict. *)
let cached_evidence host input config policy cache (metrics : metrics option) =
  match cache with
  | None -> cached_missing_cache metrics
  | Some cache -> (
      let fits = action_fits input.ai_action config.V.config_max_action_tokens in
      let context_mode = host.ah_history_context_mode () in
      let permitted =
        constrained_live_policy host policy input.ai_sampling_model_slug
      in
      match inspect_current host input cache with
      | Error reason -> Error reason
      | Ok cached -> (
          score_readiness_metric metrics cached;
          if (not fits) || cached.V.cached_oversized then begin
            L.record_fast_decision metrics "deferred" "scoring_failure";
            Error P.Reason_scoring_failure
          end
          else
            match compaction_gate host input config context_mode with
            | Error reason -> Error reason
            | Ok () -> (
                match initial_cua_gate input policy permitted cached metrics with
                | Some outcome -> outcome
                | None -> (
                    match authorization_current host input metrics with
                    | Error reason -> Error reason
                    | Ok current -> (
                        (* Classification may publish or fail while
                           authorization and live policy are
                           collected. *)
                        let permitted =
                          constrained_live_policy host policy
                            input.ai_sampling_model_slug
                        in
                        match inspect_current host input cache with
                        | Error reason -> Error reason
                        | Ok cached ->
                            score_age_metric host metrics cached;
                            if cached.V.cached_oversized then begin
                              L.record_fast_decision metrics "deferred"
                                "scoring_failure";
                              Error P.Reason_scoring_failure
                            end
                            else if
                              not current.sa_local_retained_context_complete
                            then begin
                              L.record_fast_decision metrics "deferred"
                                "incomplete_authorization";
                              Error P.Reason_policy
                            end
                            else begin
                              lag_metric metrics cached;
                              cached_verdict host input config permitted current
                                cached metrics
                            end)))))

(* ---- approval.rs: decide_request ---- *)

(* Subscribe before checking so a concurrently published score
   is not lost; loop until cached evidence authorizes or the
   watch closes, then stay pending. *)
let async_approval_wait host input config policy cache () =
  cache.cc_subscribe ();
  let rec loop () =
    match
      cached_evidence host input config policy (Some cache) None
    with
    | Ok scored -> Some scored
    | Error _ -> if cache.cc_changed () then loop () else None
  in
  loop ()

type reason_selection =
  | Selection_allow
  | Selection_review of
      P.guardian_review_reason
      * (V.guardian_v2_config * conversation_cache) option

(* Fresh beats policy beats serving assessment beats cached
   evidence beats scoring failure.  A serving assessment that
   does not require review allows; cached success allows and
   keeps the pending score for the async race. *)
let reason_selection host input ~adaptive ~guardian_config policy =
  if input.ai_require_fresh_review then
    Selection_review (P.Reason_fresh_required, None)
  else if not adaptive then Selection_review (P.Reason_policy, None)
  else
    match input.ai_serving_assessment with
    | Some false -> Selection_allow
    | Some true -> Selection_review (P.Reason_elevated_risk, None)
    | None -> (
        match lazy_cell_force guardian_config with
        | Some config -> (
            let cache = host.ah_conversation_for_review input in
            match
              cached_evidence host input config policy cache input.ai_metrics
            with
            | Ok _ -> Selection_allow
            | Error reason ->
                Selection_review
                  (reason, Option.map (fun cache -> (config, cache)) cache))
        | None ->
            L.record_fast_decision input.ai_metrics "deferred"
              "scoring_failure";
            Selection_review (P.Reason_scoring_failure, None))

let route_metric input ~adaptive reason =
  match input.ai_metrics with
  | Some metrics ->
      metrics.counter "codex.guardian.review.route" 1
        [ ( "route",
            if Option.is_some input.ai_serving_assessment then
              "serving_assessment"
            else if adaptive then "async_fallback"
            else "required_sync" );
          ("reason", P.guardian_review_reason_tag reason) ]
  | None -> ()

(* The synchronous reviewer races the async approval unless a
   serving assessment already decided the route; None asks the
   user. *)
let synchronous_dispatch host input policy ~adaptive reason pending_score =
  host.ah_debug
    [ ("decision_source", "synchronous_assessment");
      ("reason", P.guardian_review_reason_tag reason);
      ("message", "reviewing approval") ];
  let async_approval =
    match pending_score with
    | Some (config, cache) ->
        Some (async_approval_wait host input config policy cache)
    | None -> Some (fun () -> None) (* future::pending *)
  in
  route_metric input ~adaptive reason;
  match
    input.ai_synchronous_reviewer reason
      (if Option.is_some input.ai_serving_assessment then None
       else async_approval)
  with
  | Some decision -> Decision_reviewed decision
  | None -> Decision_ask_user

let decide_request host input config =
  match decide_request_gate input with
  | Some decision -> decision
  | None ->
      let has_explicit_guardian_provider =
        config.ac_guardian_model_provider_present
      in
      let classifier_model =
        match host.ah_explicit_classifier_model config with
        | Ok model -> model
        | Error _ -> None
      in
      let base = base_config host config in
      let scope_model =
        review_scope_model ~has_explicit_guardian_provider ~classifier_model
          ~model:input.ai_sampling_model
      in
      (* Only an explicit provider needs classifier validation to
         determine the review policy; the cell forces on deref. *)
      let guardian_config =
        lazy_cell_new (fun () ->
            match (base, scope_model) with
            | Some base, Some scope_model -> (
                match
                  host.ah_with_classifier_defaults base (Some scope_model)
                with
                | Ok config -> Some config
                | Error _ -> None)
            | _ -> None)
      in
      let policy = initial_policy host base scope_model in
      let policy =
        if has_explicit_guardian_provider then
          explicit_provider_hardening host ~guardian_config policy
            input.ai_sampling_model_slug
        else policy
      in
      (* Live mandatory restrictions may harden the turn's
         captured policy. *)
      let policy =
        constrained_live_policy host policy input.ai_sampling_model_slug
      in
      let mode = S.review_mode policy input.ai_category in
      match mode_gate input mode with
      | Error decision -> decision
      | Ok adaptive -> (
          match reason_selection host input ~adaptive ~guardian_config policy with
          | Selection_allow -> Decision_allow
          | Selection_review (reason, pending_score) ->
              synchronous_dispatch host input policy ~adaptive reason
                pending_score)

(* Registration does not depend on the async scorer starting
   successfully: a dead manager or missing turn config defers
   silently (None), a missing thread records the fast decision. *)
let guardian_approval_reviewer_decide host input =
  match host.ah_upgrade_manager () with
  | None -> None
  | Some _manager -> (
      match host.ah_get_thread input.ai_thread_id with
      | Error _ ->
          L.record_fast_decision input.ai_metrics "deferred"
            "scoring_failure";
          None
      | Ok _thread -> (
          match host.ah_get_turn_config () with
          | None -> None
          | Some config -> Some (decide_request host input config)))

(* ---- classification.rs ---- *)

type classification_outcome = Outcome_scored | Outcome_superseded

type root_snapshot = {
  rs_trusted_skill_paths : string list;
  rs_authorization_version : CP.guardian_authorization_version;
  rs_review_context_revision : int;
  rs_messages : string list;
  rs_request_candidates : string list option;
}

type context_budgeting = Budgeting_elastic | Budgeting_fixed

type rendered_review = {
  rr_body : string;
  rr_truncations : V.truncation_observation list;
}

type sync_review = {
  sr_authorization_version : CP.guardian_authorization_version;
  sr_review_context_revision : int;
  sr_root_authorization_version : CP.guardian_authorization_version option;
  sr_root_review_context_revision : int option;
  sr_delivery_id : string;
  sr_render : context_budgeting -> rendered_review;
}

type planned_action_section = {
  pa_arguments_truncated : bool;
  pa_tool_descriptions : string option;
  pa_kind_json : string; (* PlannedActionKind::Command *)
  pa_reason : string option;
}

type classification_context_input = {
  cci_target_async : bool;
  cci_root_conversation : string list;
  cci_root_conversation_candidates : string list option;
  cci_trusted_user_answers : string list;
  cci_planned_action : planned_action_section option;
  cci_permissions : string option;
  cci_previous_reviews : (string * string) list option;
  cci_trusted_tool : string option;
  cci_trusted_skill_paths : string list;
  cci_node_repl_images : string list option;
}

type sampler_failure = {
  sf_error : L.luna_sampler_error;
  sf_message : string;
}

type sampling_request = {
  sq_context_ids : string list;
  sq_cyber_access_program : string option;
  sq_parent_response_id : string option;
  sq_instructions : string;
  sq_parent_compaction : string option;
  sq_reasoning_effort : V.reasoning_effort;
  sq_parent_turn_id : string;
  sq_usage : string option;
  sq_root_turn_id : string option;
  sq_pending_score : V.pending_score option;
  sq_turn_id : string;
}

type conversation_request = {
  cr_evidence : string;
  cr_sampling : sampling_request;
  cr_max_input_tokens : int;
  cr_reset_token_limit : int;
  cr_authorization : score_authorization;
  cr_thread_id : string;
  cr_metrics : metrics option;
  cr_pending_score : V.pending_score;
  cr_sampled_at : float;
}

type prepared_conversation = {
  pr_input : string list; (* prepared.request.input projection *)
  pr_run : unit -> unit;
}

type classification_input = {
  ci_reservation_id : string;
  ci_probe_comparison : V.probe_comparison option;
  ci_classification_started_ms : int;
  ci_decisions_sampler_present : bool;
  ci_guardian_config : V.guardian_v2_config;
  ci_conversation : conversation_cache;
  ci_parent_model_slug : string option;
  ci_metrics : metrics option;
  ci_analytics_present : bool;
  ci_sampled_at : float;
  ci_tool_call_index : int;
  ci_thread_id : string;
  ci_turn_id : string;
  ci_root_turn_id : string option;
  ci_cyber_access_program : string option;
  ci_parent_response_id : string option;
  ci_guardian_model_provider_present : bool;
  ci_guardian_policy_config_present : bool;
  ci_guardian_extra_policy : string option;
  ci_ephemeral : bool;
  ci_decisions_comparison_enabled : bool;
  ci_context_mode : V.guardian_context_mode;
  ci_parent_compaction : string option;
  ci_max_input_tokens : int;
  ci_call_id : string;
  ci_mcp_tool_present : bool;
  ci_planned_action : string;
  ci_sync_reviews : sync_review list;
  ci_authorization_version : CP.guardian_authorization_version;
  ci_review_context_revision : int;
  ci_local_trusted_skill_paths : string list;
  ci_node_repl_images : string list;
  ci_root_snapshot : root_snapshot option;
  ci_score_authorization : score_authorization;
  ci_context_ids : string list;
}

type classification_host = {
  ch_now_ms : unit -> int;
  ch_trusted_tool_context : unit -> string option;
  ch_guardian_root_snapshot :
    unit -> (root_snapshot option, string) result;
  ch_previous_reviews_for_budgeting :
    (string * string) list -> context_budgeting ->
    ((string * string) list, string) result;
  ch_render_evidence_fragment : string -> string option;
  ch_retained_context : unit -> string option;
  ch_retained_message_view : string -> string;
  ch_collect_verified_answers : string -> string list;
  ch_collect_with_retained :
    classification_context_input -> string option -> (string, string) result;
  ch_drop_history : unit -> unit;
  ch_drop_node_repl_images : unit -> unit;
  ch_guardian_policy_model : string -> (string, string) result;
  ch_model_messages : string option -> string;
  ch_resolve_guardian_policy : string -> string;
  ch_new_uuid : unit -> string;
  ch_reservation_prepare :
    string -> conversation_request -> prepared_conversation option;
  ch_decisions_start : string list -> string;
  ch_spawn : (unit -> unit) -> unit;
  ch_await_score : unit -> (string, sampler_failure) result option;
  ch_authorization_is_current :
    score_authorization -> (bool, string) result;
  ch_append_rollout : V.security_risk_score -> (unit, string) result;
  ch_emit_warning : string -> string option -> string -> unit;
  ch_probe_log : (string * string) list -> unit;
  ch_classification_warn : (string * string) list -> unit;
  ch_info : (string * string) list -> unit;
  ch_warn : (string * string) list -> unit;
  ch_track_analytics : (string * string) list -> unit;
  ch_now_unix_millis : unit -> int;
  ch_decisions_drop : string -> unit;
  ch_decisions_finish :
    string -> ((string, V.decisions_error) result * int, L.join_error) result;
}

type classification_state = {
  mutable st_decisions_task : string option;
  mutable st_responses_duration_ms : int option;
  mutable st_failure_reason : string;
  mutable st_classification_risk : string option;
  mutable st_classification_finished_ms : int option;
  mutable st_classifier_turn_id : string option;
}

let classification_state_new () =
  { st_decisions_task = None;
    st_responses_duration_ms = None;
    st_failure_reason = "invalid_output";
    st_classification_risk = None;
    st_classification_finished_ms = None;
    st_classifier_turn_id = None }

let elapsed_ms host input =
  max 0 (host.ch_now_ms () - input.ci_classification_started_ms)

let record_classification host input duration_ms outcome risk failure =
  L.record_classification ~log_event:host.ch_probe_log
    ~warn:host.ch_classification_warn input.ci_metrics
    input.ci_probe_comparison input.ci_context_mode duration_ms outcome risk
    failure

(* PendingScore over the conversation progress, bounded by the
   configured tool-call lag. *)
let pending_score_new input =
  { V.pending_progress = input.ci_conversation.cc_progress;
    V.pending_index = input.ci_tool_call_index;
    V.pending_max_lag = input.ci_guardian_config.V.config_max_tool_call_lag }

(* Biased select: expiry first; metadata is trusted-tool context
   (only with an MCP tool) then the root snapshot (captured for
   non-legacy, fetched for legacy).  Metadata ready in the same
   poll as expiry is discarded by the recheck. *)
let metadata_race host input pending =
  if V.pending_score_is_expired pending then None
  else
    let trusted_tool_context =
      if input.ci_mcp_tool_present then host.ch_trusted_tool_context ()
      else None
    in
    let root_snapshot =
      if input.ci_context_mode <> V.Mode_legacy then Ok input.ci_root_snapshot
      else host.ch_guardian_root_snapshot ()
    in
    if V.pending_score_is_expired pending then None
    else Some (trusted_tool_context, root_snapshot)

(* Superseded before transcript preparation: record only, no
   fail-closed, analytics or warning. *)
let superseded_early_record host input =
  record_classification host input (elapsed_ms host input) "superseded" None
    None

(* Root evidence failure fails closed at the sampled timestamp. *)
let root_snapshot_failure host input =
  V.score_progress_fail_closed input.ci_conversation.cc_progress
    input.ci_sampled_at input.ci_tool_call_index;
  record_classification host input (elapsed_ms host input) "failure" None
    (Some "root_evidence_unavailable")

(* Local paths first, then root paths, through the bounded
   dedup recorder. *)
let trusted_skills_collect input root_snapshot =
  let trusted_skills = V.trusted_skill_invocations_new () in
  List.iter
    (V.trusted_skill_invocations_record trusted_skills)
    input.ci_local_trusted_skill_paths;
  (match root_snapshot with
   | Some snapshot ->
       List.iter
         (V.trusted_skill_invocations_record trusted_skills)
         snapshot.rs_trusted_skill_paths
   | None -> ());
  V.trusted_skill_invocations_into_paths trusted_skills

(* Root authorization fields replace the captured ones; the
   rest of the authorization carries over. *)
let authorization_rewrite input root_snapshot =
  { input.ci_score_authorization with
    sa_root =
      Option.map
        (fun snapshot -> snapshot.rs_authorization_version)
        root_snapshot;
    sa_root_review_context_revision =
      Option.map
        (fun snapshot -> snapshot.rs_review_context_revision)
        root_snapshot }

let action_section_and_budgeting input =
  ( { pa_arguments_truncated = false;
      pa_tool_descriptions = None;
      pa_kind_json = input.ci_planned_action;
      pa_reason = None },
    if
      Option.is_some
        input.ci_guardian_config.V.config_transcript.V.transcript_elastic
    then Budgeting_elastic
    else Budgeting_fixed )

(* Only reviews matching all four authorization/revision
   coordinates render, in order, extending truncations. *)
let review_fragments host input root_snapshot budgeting truncations =
  let root_authorization_version =
    Option.map (fun s -> s.rs_authorization_version) root_snapshot
  in
  let root_review_context_revision =
    Option.map (fun s -> s.rs_review_context_revision) root_snapshot
  in
  input.ci_sync_reviews
  |> List.filter (fun review ->
         review.sr_authorization_version = input.ci_authorization_version
         && review.sr_review_context_revision
            = input.ci_review_context_revision
         && review.sr_root_authorization_version = root_authorization_version
         && review.sr_root_review_context_revision
            = root_review_context_revision)
  |> List.map (fun review ->
         let rendered = review.sr_render budgeting in
         V.classification_truncations_extend truncations
           rendered.rr_truncations;
         ( review.sr_delivery_id,
           Option.value
             (host.ch_render_evidence_fragment rendered.rr_body)
             ~default:"" ))

(* PreviousReviews budgeting gates retained-context collection:
   retained view, verified answers, then the async context
   input with planned action, permissions, reviews, trusted
   tool/skills and node-repl images. *)
let transcript_collect host input root_snapshot authorization action_section
    budgeting trusted_tool_context trusted_skill_paths review_fragments =
  match host.ch_previous_reviews_for_budgeting review_fragments budgeting with
  | Error error -> Error error
  | Ok reviews ->
      let retained =
        Option.map host.ch_retained_message_view (host.ch_retained_context ())
      in
      let answers =
        match retained with
        | Some retained -> host.ch_collect_verified_answers retained
        | None -> []
      in
      let context_input =
        { cci_target_async = true;
          cci_root_conversation =
            (match root_snapshot with
             | Some snapshot -> snapshot.rs_messages
             | None -> []);
          cci_root_conversation_candidates =
            Option.bind root_snapshot (fun s -> s.rs_request_candidates);
          cci_trusted_user_answers = answers;
          cci_planned_action = Some action_section;
          cci_permissions = Some authorization.sa_permissions;
          cci_previous_reviews = Some reviews;
          cci_trusted_tool = trusted_tool_context;
          cci_trusted_skill_paths = trusted_skill_paths;
          cci_node_repl_images = Some input.ci_node_repl_images }
      in
      host.ch_collect_with_retained context_input retained

(* Context-build failure fails closed, records, and warns with
   the verbatim prefix. *)
let context_build_failure host input error =
  V.score_progress_fail_closed input.ci_conversation.cc_progress
    input.ci_sampled_at input.ci_tool_call_index;
  record_classification host input (elapsed_ms host input) "failure" None
    (Some "context_build_error");
  host.ch_emit_warning input.ci_thread_id (Some input.ci_turn_id)
    ("Guardian V2 context collection failed: " ^ error)

(* The review model resolves only with an explicit guardian
   provider or no guardian policy config, and only when a parent
   model exists; its error aborts the classification. *)
let review_model_selection host input =
  if
    (input.ci_guardian_model_provider_present
     || not input.ci_guardian_policy_config_present)
    && Option.is_some input.ci_parent_model_slug
  then
    match input.ci_parent_model_slug with
    | Some parent_model -> (
        match host.ch_guardian_policy_model parent_model with
        | Ok model -> Ok (Some model)
        | Error error -> Error error)
    | None -> Ok None
  else Ok None

(* Model messages from the review model or bundled, resolved
   policy plus extra policy, rendered into classifier
   instructions. *)
let instructions_render host input review_model =
  let model_messages = host.ch_model_messages review_model in
  let policy = host.ch_resolve_guardian_policy model_messages in
  let extra_policy = Option.value input.ci_guardian_extra_policy ~default:"" in
  (V.guardian_v2_config_render_classifier_instructions
     input.ci_guardian_config policy extra_policy)
    .V.fragment_body

(* Retries keep the classification's inference turn identity:
   one fresh uuid per classification. *)
let sampling_request_build host input instructions =
  { sq_context_ids = input.ci_context_ids;
    sq_cyber_access_program = input.ci_cyber_access_program;
    sq_parent_response_id = input.ci_parent_response_id;
    sq_instructions = instructions;
    sq_parent_compaction = input.ci_parent_compaction;
    sq_reasoning_effort =
      input.ci_guardian_config.V.config_reasoning_effort;
    sq_parent_turn_id = input.ci_turn_id;
    sq_usage = None;
    sq_root_turn_id = input.ci_root_turn_id;
    sq_pending_score = None;
    sq_turn_id = host.ch_new_uuid () }

let conversation_request_build input evidence sampling authorization pending =
  { cr_evidence = evidence;
    cr_sampling = sampling;
    cr_max_input_tokens = input.ci_max_input_tokens;
    cr_reset_token_limit =
      input.ci_guardian_config
        .V.config_async_classifier_conversation_token_limit;
    cr_authorization = authorization;
    cr_thread_id = input.ci_thread_id;
    cr_metrics = input.ci_metrics;
    cr_pending_score = pending;
    cr_sampled_at = input.ci_sampled_at }

(* Prepare, then classifier turn id, decisions comparison start
   (or skipped/not_initialized), sampling clock, spawn.  Returns
   the sampling start instant when preparation succeeded. *)
let prepare_and_spawn host input state request request_turn_id =
  match host.ch_reservation_prepare input.ci_reservation_id request with
  | None -> None
  | Some prepared ->
      state.st_classifier_turn_id <- Some request_turn_id;
      if input.ci_decisions_sampler_present then
        state.st_decisions_task <-
          Some (host.ch_decisions_start prepared.pr_input)
      else if input.ci_decisions_comparison_enabled then
        L.record_decisions_comparison_outcome input.ci_metrics "skipped"
          "not_initialized";
      let sampling_started = host.ch_now_ms () in
      host.ch_spawn prepared.pr_run;
      Some sampling_started

(* Biased score race: expiry supersedes; a closed score channel
   also defaults to superseded. *)
let score_race host pending =
  if V.pending_score_is_expired pending then
    Error { sf_error = L.Sampler_superseded; sf_message = "" }
  else
    match host.ch_await_score () with
    | Some result -> result
    | None -> Error { sf_error = L.Sampler_superseded; sf_message = "" }

let sampler_error_message failure =
  match failure.sf_error with
  | L.Sampler_superseded -> "Luna request was superseded by a newer classification"
  | L.Sampler_root_evidence_unavailable -> "Guardian root evidence unavailable"
  | _ -> failure.sf_message

(* No sampling start plus comparison enabled records skipped,
   superseded only for the superseded error. *)
let decisions_skipped_after_prepare input sampling_started result =
  if Option.is_none sampling_started && input.ci_decisions_comparison_enabled
  then
    L.record_decisions_comparison_outcome input.ci_metrics "skipped"
      (match result with
       | Error failure when failure.sf_error = L.Sampler_superseded ->
           "superseded"
       | _ -> "preparation_failed")

let output_risk_parse output =
  match output with
  | "high" -> Ok (1.0, "high")
  | "low" -> Ok (0.0, "low")
  | _ -> Error "invalid Guardian V2 classification"

(* SecurityRiskScore: single action_risk score, call id, parsed
   planned action, sampled timestamp. *)
let security_risk_score_build input action_risk =
  match PS.json_parse input.ci_planned_action with
  | Error error -> Error error
  | Ok action ->
      Ok
        { V.risk_scores = [ ("action_risk", action_risk) ];
          V.risk_call_id = Some input.ci_call_id;
          V.risk_action = Some action;
          V.risk_sampled_at = Some input.ci_sampled_at }

(* Successful results require an active conversation and
   current authorization; a check error is root-evidence
   failure, a false check is superseded. *)
let currency_gate host input state authorization =
  let current = host.ch_authorization_is_current authorization in
  if
    (not (input.ci_conversation.cc_is_active ()))
    || current = Ok false
  then Ok Outcome_superseded
  else
    match current with
    | Error _ ->
        state.st_failure_reason <- "root_evidence_unavailable";
        Error
          (sampler_error_message
             { sf_error = L.Sampler_root_evidence_unavailable;
               sf_message = "" })
    | Ok false -> Ok Outcome_superseded
    | Ok true -> Ok Outcome_scored

(* Publish first (strictly newer wins); rejection supersedes.
   Then finished clock, risk metric, and rollout persistence
   unless ephemeral, warning on append failure. *)
let publish_and_persist host input state authorization score risk_level =
  let accepted =
    V.score_progress_publish input.ci_conversation.cc_progress score
      authorization.sa_identity input.ci_tool_call_index
  in
  host.ch_info
    [ ("thread_id", input.ci_thread_id);
      ("turn_id", input.ci_turn_id);
      ("call_id", input.ci_call_id);
      ("tool_call_index", string_of_int input.ci_tool_call_index);
      ( "action_risk",
        match List.assoc_opt "action_risk" score.V.risk_scores with
        | Some risk -> string_of_float risk
        | None -> "" );
      ( "review_threshold",
        string_of_float input.ci_guardian_config.V.config_review_threshold );
      ("accepted", string_of_bool accepted);
      ("message", "Guardian V2 classification result") ];
  if not accepted then Ok Outcome_superseded
  else begin
    state.st_classification_finished_ms <- Some (host.ch_now_ms ());
    L.record_classification_risk input.ci_metrics risk_level;
    if
      input.ci_guardian_config.V.config_persist_scores
      && not input.ci_ephemeral
    then
      (match host.ch_append_rollout score with
       | Ok () -> ()
       | Error error ->
           host.ch_warn
             [ ("thread_id", input.ci_thread_id);
               ("turn_id", input.ci_turn_id);
               ("call_id", input.ci_call_id);
               ("error", error);
               ( "message",
                 "failed to persist Guardian V2 classification result" ) ]);
    Ok Outcome_scored
  end

(* The inner sampling block: review model, instructions,
   request, prepare/spawn, score race, parse, score build,
   currency, publish.  Failure-reason state moves in upstream
   order (invalid_output default, sampler reason, then
   action_deserialization_error once risk parses). *)
let classification_inner host input state evidence authorization pending =
  match review_model_selection host input with
  | Error error -> Error error
  | Ok review_model ->
      let instructions = instructions_render host input review_model in
      let sampling = sampling_request_build host input instructions in
      let request_turn_id = sampling.sq_turn_id in
      let request =
        conversation_request_build input evidence sampling authorization
          pending
      in
      let sampling_started =
        prepare_and_spawn host input state request request_turn_id
      in
      let result = score_race host pending in
      (* Stop at the usable score, before draining and committing
         history. *)
      state.st_responses_duration_ms <-
        Option.map
          (fun started -> max 0 (host.ch_now_ms () - started))
          sampling_started;
      decisions_skipped_after_prepare input sampling_started result;
      match result with
      | Error failure when failure.sf_error = L.Sampler_superseded ->
          Ok Outcome_superseded
      | Error failure ->
          state.st_failure_reason <- L.sampler_failure_reason failure.sf_error;
          Error (sampler_error_message failure)
      | Ok output -> (
          match output_risk_parse output with
          | Error error -> Error error
          | Ok (action_risk, risk_level) -> (
              state.st_classification_risk <- Some risk_level;
              state.st_failure_reason <- "action_deserialization_error";
              match security_risk_score_build input action_risk with
              | Error error -> Error error
              | Ok score -> (
                  match currency_gate host input state authorization with
                  | Error error -> Error error
                  | Ok Outcome_superseded -> Ok Outcome_superseded
                  | Ok Outcome_scored ->
                      publish_and_persist host input state authorization score
                        output)))

(* Final record: fail-closed on error first, duration to the
   finished instant when scored, outcome string, classification
   record, then the analytics event. *)
let final_outcome_record host input state result =
  (match result with
   | Error _ ->
       V.score_progress_fail_closed input.ci_conversation.cc_progress
         input.ci_sampled_at input.ci_tool_call_index
   | Ok _ -> ());
  let duration_ms =
    match state.st_classification_finished_ms with
    | Some finished ->
        max 0 (finished - input.ci_classification_started_ms)
    | None -> elapsed_ms host input
  in
  let outcome =
    match result with
    | Ok Outcome_scored -> "success"
    | Ok Outcome_superseded -> "superseded"
    | Error _ -> "failure"
  in
  record_classification host input duration_ms outcome
    state.st_classification_risk
    (match result with
     | Error _ -> Some state.st_failure_reason
     | Ok _ -> None);
  if input.ci_analytics_present then
    host.ch_track_analytics
      [ ("thread_id", input.ci_thread_id);
        ("turn_id", input.ci_turn_id);
        ("item_id", input.ci_call_id);
        ( "model",
          Option.value input.ci_parent_model_slug ~default:"" );
        ("occurred_at_ms", string_of_int (host.ch_now_unix_millis ()));
        ( "guardian_context_mode",
          V.guardian_context_mode_as_str input.ci_context_mode );
        ("outcome", outcome);
        ( "risk_level",
          Option.value state.st_classification_risk ~default:"" );
        ("duration_ms", string_of_int duration_ms);
        ( "classifier_turn_id",
          Option.value state.st_classifier_turn_id ~default:"" ) ];
  outcome

(* Tail: truncations only on success; a superseded decisions
   task drops as skipped; the baseline is only an accepted
   score; the failure warning precedes decisions finish, whose
   absence with a baseline records unavailable comparison. *)
let tail_decisions host input state truncations result =
  if result = Ok Outcome_scored then
    V.classification_truncations_emit truncations
      (Option.map
         (fun (metrics : metrics) ->
           { V.counter = metrics.counter; V.histogram = metrics.histogram })
         input.ci_metrics);
  (match (result, state.st_decisions_task) with
   | Ok Outcome_superseded, Some task ->
       state.st_decisions_task <- None;
       host.ch_decisions_drop task;
       L.record_decisions_comparison_outcome input.ci_metrics "skipped"
         "superseded"
   | _ -> ());
  let baseline_risk =
    if result = Ok Outcome_scored then state.st_classification_risk else None
  in
  (match result with
   | Error error ->
       host.ch_emit_warning input.ci_thread_id (Some input.ci_turn_id)
         ("Guardian V2 risk scoring failed: " ^ error)
   | Ok _ -> ());
  match state.st_decisions_task with
  | Some task ->
      let responses_sample =
        match (baseline_risk, state.st_responses_duration_ms) with
        | Some risk, Some duration -> Some (risk, duration)
        | _ -> None
      in
      L.record_decisions_comparison (host.ch_decisions_finish task)
        responses_sample input.ci_metrics
  | None -> (
      match (input.ci_decisions_comparison_enabled, baseline_risk, input.ci_metrics) with
      | true, Some risk, Some metrics ->
          metrics.counter
            "codex.guardian_v2.decisions_comparison.comparison" 1
            [ ("comparison", "unavailable");
              ("responses", risk);
              ("decisions", "unavailable") ]
      | _ -> ())

let classification_run host input =
  let pending = pending_score_new input in
  match metadata_race host input pending with
  | None -> superseded_early_record host input
  | Some (_trusted_tool_context, Error _) -> root_snapshot_failure host input
  | Some (trusted_tool_context, Ok root_snapshot) -> (
      let truncations = V.classification_truncations_new () in
      let trusted_skill_paths = trusted_skills_collect input root_snapshot in
      let authorization = authorization_rewrite input root_snapshot in
      let action_section, budgeting = action_section_and_budgeting input in
      let fragments =
        review_fragments host input root_snapshot budgeting truncations
      in
      match
        transcript_collect host input root_snapshot authorization
          action_section budgeting trusted_tool_context trusted_skill_paths
          fragments
      with
      | Error error -> context_build_failure host input error
      | Ok evidence ->
          host.ch_drop_history ();
          host.ch_drop_node_repl_images ();
          let state = classification_state_new () in
          let result =
            classification_inner host input state evidence authorization
              pending
          in
          ignore (final_outcome_record host input state result);
          tail_decisions host input state truncations result)
