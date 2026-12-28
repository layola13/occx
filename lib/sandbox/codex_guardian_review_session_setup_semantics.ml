(* Completeness deepening round 37 (sandbox): core guardian review /
   review_request / review_session / review_session_setup cluster
   (2026-12-25), the last core-guardian production files.  Census vs
   upstream 52baeae: remaining plan-only 0 (round 4, re-verified;
   platform arms stay labelled unverified, never fake-green).  Round
   36 left review, review_request and review_session + setup; this
   module deepens all four files, 81 bodies semantic 1:1 under
   upstream names, factored stages counted where upstream inlines
   them in one large body (round-32..36 precedent): review.rs 14
   (plugin attribution, review id, select synchronous reviewer,
   session config factored {resolve, reviewer/inference,
   managed/threshold, spawn, assemble}, into_params, transcript
   assess, before-deadline factored {config stage, assemble}, cfg(test)
   retry wrappers x2), review_request.rs 20 (root history/versions,
   invalidation factored {error stage, invalidation}, approval
   inputs, prepare_approval factored {attached stage, assemble},
   host permissions/servicing/shadow, prepare factored {attribution
   stage, prepare}, attempt factored {capture stage, attempt},
   cached context, validate, emit, record evidence, interrupt),
   review_session.rs 29 (had-prior, reuse key build + 3 stamps,
   turn start/turn, has-full-transcript, run-on-session factored
   {prepare, compaction, prompt, assemble}, followup reminder,
   prepare verdict, finish budgeted, fork snapshot, run-sync-verdict
   factored {install, assemble}, analytics, usage baseline/record,
   runtime submit/next/admit/interrupt/retry-at, session
   context/snapshot, rollout path), review_session_setup.rs 18
   (prepared prepare/matches/can-share/reuse-key/thread-options/
   bind-thread, prepared-review accessors x5, run factored
   {recovery stage, validation stage, run}, run session,
   prepare review/prewarm x2).  Host effects (session/history
   stores, pool, transport, clocks, uuid, tracing, analytics sink)
   enter as injected callbacks invoked in upstream order; decision
   order, bounds, wording and state transitions execute for real.
   No platform arms; platform_verified = false.  Approximations:
   async bodies resolve synchronously through the host, biased
   tokio::select! races enter as explicit race outcomes (winner
   already chosen in biased order), opaque projections carry only
   inspected fields, foreign error Debug/Display is the
   host-supplied string, instants are integer ms.  ococ overlap
   registered only: no ococ core-guardian review/session/setup code. *)

let platform_verified = false
let deepened_count = 81

(* ---- shared projections ---- *)
type disposition = Reusable | Rollback | Discard
type session_kind = Trunk_new | Trunk_reused | Ephemeral_forked
type reviewer_selection = Reuse_if_available | Fresh_parent_checkpoint
type review_context_policy =
  | Legacy
  | Legacy_with_checkpoint_reuse
  | Thread_owned
  | Independent
type retrieval =
  | Conversation_history
  | Extension_retrieval of string
  | Persistent_shadow of string
type completed_response = {
  assessment_ok : bool; recovered_denial : bool;
}

(* GuardianReviewSessionOutcome; Completed carries
   Result<Option<GuardianReviewResponse>>. *)
type session_outcome =
  | Completed of (completed_response option, string) result
  | Prompt_build_failed of string
  | Input_budget_exceeded
  | Session_failed of {
      error : string; error_info : string option;
      retry_at_ms : int option;
    }
  | Timed_out
  | Aborted
  | Stale_authorization

let session_outcome_has_assessment = function
  | Completed (Ok (Some response)) -> response.assessment_ok
  | Completed _ | Prompt_build_failed _ | Input_budget_exceeded
  | Session_failed _ | Timed_out | Aborted | Stale_authorization -> false

let session_outcome_is_recovered_denial = function
  | Completed (Ok (Some response)) -> response.recovered_denial
  | Completed _ | Prompt_build_failed _ | Input_budget_exceeded
  | Session_failed _ | Timed_out | Aborted | Stale_authorization -> false
type review_error =
  | Review_cancelled
  | Review_prompt_build of string
  | Review_session_error of string

(* GuardianReviewOutcome projection. *)
type review_outcome =
  | Completed_assessment of string
  | Cached_approval
  | Error_outcome of review_error

(* ReviewDecision projection: only the arms these bodies produce. *)
type review_decision = Decision_abort | Decision_denied of string
type token_usage = {
  input_tokens : int; cached_input_tokens : int;
  cache_write_input_tokens : int; output_tokens : int;
  reasoning_output_tokens : int; total_tokens : int;
  codex_rollout_budget_units : int option;
}

let token_usage_zero =
  { input_tokens = 0; cached_input_tokens = 0;
    cache_write_input_tokens = 0; output_tokens = 0;
    reasoning_output_tokens = 0; total_tokens = 0;
    codex_rollout_budget_units = None }

(* token_usage_delta (ext metrics): per-field saturating delta,
   rollout budget units always dropped. *)
let token_usage_delta start end_ =
  { input_tokens = max 0 (end_.input_tokens - start.input_tokens);
    cached_input_tokens =
      max 0 (end_.cached_input_tokens - start.cached_input_tokens);
    cache_write_input_tokens =
      max 0 (end_.cache_write_input_tokens - start.cache_write_input_tokens);
    output_tokens = max 0 (end_.output_tokens - start.output_tokens);
    reasoning_output_tokens =
      max 0 (end_.reasoning_output_tokens - start.reasoning_output_tokens);
    total_tokens = max 0 (end_.total_tokens - start.total_tokens);
    codex_rollout_budget_units = None }
type analytics = {
  mutable an_guardian_thread_id : string option; mutable an_session_kind : session_kind option;
  mutable an_guardian_model : string option; mutable an_reasoning_effort : string option;
  mutable an_default_review_model_id : string option;
  mutable an_catalog_contains_auto_review : bool option; mutable an_model_overridden : bool option;
  mutable an_model_override : string option; mutable an_model_provider_id : string option;
  mutable an_had_prior_review_context : bool option; mutable an_context_changed : bool;
  mutable an_reviewed_action_truncated : bool; mutable an_verdict_validated : bool;
  mutable an_guardian_context_mode : string option; mutable an_token_usage : token_usage option;
}

let analytics_without_session () =
  { an_guardian_thread_id = None; an_session_kind = None;
    an_guardian_model = None; an_reasoning_effort = None;
    an_default_review_model_id = None;
    an_catalog_contains_auto_review = None; an_model_overridden = None;
    an_model_override = None; an_model_provider_id = None;
    an_had_prior_review_context = None; an_context_changed = false;
    an_reviewed_action_truncated = false; an_verdict_validated = false;
    an_guardian_context_mode = None; an_token_usage = None }
type review_model = {
  rm_model : string; rm_reasoning_effort : string option;
  rm_default_review_model_id : string; rm_catalog_contains_auto_review : bool;
  rm_model_overridden : bool; rm_model_override : string option;
}

(* GuardianReviewContext projection: fields these bodies inspect. *)
type review_context = {
  ctx_turn_id : string; ctx_model_slug : string;
  ctx_computer_use_review_required : bool; ctx_reasoning_summary : string option;
  ctx_personality : string option; ctx_request_country : string option;
  mutable ctx_review_id : string option; ctx_root_evidence : string option;
  (* (connector id, declaration identity) of the encrypted MCP call. *)
  ctx_encrypted_namespace : (string option * string) option; ctx_parent_response_id : string option;
  ctx_reviewed_action_root_turn_id : string option; ctx_guardian_probe : bool option;
  ctx_originator : string; ctx_project_instructions : string option;
}

(* Spawn Config projection; the three fields review.rs mutates
   after build are mutable. *)
type spawn_config = {
  sc_model : string option; sc_model_provider_id : string;
  sc_model_provider : string; mutable sc_model_context_window : int option;
  mutable sc_model_auto_compact_token_limit : int option;
  sc_model_auto_compact_token_limit_scope : string; sc_model_reasoning_effort : string option;
  sc_model_reasoning_summary : string option; sc_personality : string option;
  sc_permissions : string; sc_developer_instructions : string option;
  mutable sc_base_instructions : string option; sc_compact_prompt : string option;
  sc_cwd : string; sc_mcp_servers : string;
  sc_codex_linux_sandbox_exe : string option; sc_features : string list;
  sc_feedback_enabled : bool; sc_ephemeral : bool;
  sc_guardian_sync_elastic_budget : string option;
}

let spawn_config_feature_enabled config feature =
  List.mem feature config.sc_features
type root_snapshot = {
  root_thread_id : string; root_runtime_id : string option;
  history_reset_version : int; authorization_version : string;
  review_context_revision : int;
}

(* RootHistory = (root thread id, root runtime id, history reset
   version); the original history lifetime cannot advance on retry. *)
type root_history_key = string * string option * int
type review_authorization = {
  ra_user_message_revision : int; ra_review_context_revision : int;
  ra_root_history : root_history_key option; ra_root_authorization_version : string option;
  ra_root_review_context_revision : int option; ra_history_reset_cancelled : bool;
}

(* GuardianApprovalRequest projection. *)
type approval_request =
  | Exec_command_request of {
      environment_id : string; command : string list;
      cwd : string; cwd_abs_path : string option;
    }
  | Other_request of string
type approval_reasons = {
  retry_reason : string option; approval_reason : string option;
}

let guardian_transcript_start = ">>> TRANSCRIPT START\n"
let guardian_plugin_attribution_timeout_ms = 5_000

(* Winner of a biased select!, already resolved in biased order. *)
type 'a race = Race_cancelled | Race_deadline | Race_ready of 'a

(* ---- review.rs ---- *)
type plugin_attribution = {
  plugin_id : string option; script_path : string option;
}
type plugin_attribution_host = {
  (* turn environments: (environment id, is_remote) in order. *)
  pah_environments : (string * bool) list;
  pah_for_executor_command :
    string list -> string -> plugin_attribution option;
  pah_for_command : string list -> string -> plugin_attribution option;
}

(* plugin_attribution_for_guardian_request: only ExecCommand is
   attributed; a missing turn environment yields None, remote
   environments go through the executor filesystem, local ones
   need an absolute cwd first. *)
let plugin_attribution_for_guardian_request host request =
  match request with
  | Other_request _ -> None
  | Exec_command_request { environment_id; command; cwd; cwd_abs_path } ->
      (match
         List.find_opt (fun (id, _) -> id = environment_id)
           host.pah_environments
       with
       | None -> None
       | Some (_, true) -> host.pah_for_executor_command command cwd
       | Some (_, false) ->
           (match cwd_abs_path with
            | None -> None
            | Some abs -> host.pah_for_command command abs))

(* new_guardian_review_id: a fresh v4 uuid string. *)
let new_guardian_review_id ~uuid_v4 = uuid_v4 ()
type session_config = {
  cfg_spawn_config : spawn_config; cfg_reviewer_header_model : string option;
  cfg_node_repl_policy : string; cfg_review_model : review_model;
  cfg_deny_threshold_basis_points : int option; cfg_model_info_slug : string;
  cfg_model_info_origin : string;
}

(* select_synchronous_reviewer: the thread's reviewer pool, or
   None; configuration resolution stays under the caller's
   deadline, so it is returned as a thunk, not run here. *)
let select_synchronous_reviewer ~pool ~config =
  match pool with None -> None | Some pool -> Some (pool, config)
type session_config_host = {
  (* Live network config: proxy present -> its current cfg. *)
  sch_network_proxy_present : bool; sch_current_cfg : unit -> (string, string) result;
  sch_resolve_review_model :
    unit -> (review_model * string * string, string) result;
    (* review model, guardian model slug, guardian model origin *)
  sch_reviewer_config_installed : bool; sch_build_reviewer_config : unit -> (string, string) result;
  (* GuardianInferenceContext::for_config presence + configure. *)
  sch_inference_present : bool; sch_configure_reviewer : string -> string;
  sch_managed_reviewer : unit -> (string * string) option;
    (* managed slug, managed origin *)
  sch_model_messages :
    string -> int option * string;
    (* deny threshold, node-repl policy text, for a model slug *)
  sch_allows_guardian_threshold : string -> bool;
  sch_build_spawn_config :
    string -> string option -> review_model -> string option ->
    string option -> int option -> retrieval -> string option ->
    (spawn_config, string) result;
    (* reviewer config, live network, model, reasoning summary,
       personality, threshold, retrieval, managed slug *)
  sch_enable_retain_client_developer_messages :
    spawn_config -> (unit, string) result;
  sch_node_repl_policy_of_messages : string -> string;
}

(* guardian_review_session_config, resolve stage: live network
   config first (its error propagates), then the review model. *)
let guardian_review_session_config_resolve_stage host =
  let live_network =
    if host.sch_network_proxy_present then
      match host.sch_current_cfg () with
      | Ok cfg -> Ok (Some cfg)
      | Error _ as error -> error
    else Ok None
  in
  match live_network with
  | Error _ as error -> error
  | Ok live_network ->
      (match host.sch_resolve_review_model () with
       | Error _ as error -> error
       | Ok resolved -> Ok (live_network, resolved))

(* guardian_review_session_config, reviewer/inference stage: the
   reviewer config must be installed; an inference context
   reconfigures it and resets summary/personality to defaults,
   otherwise the parent context's values carry over. *)
let guardian_review_session_config_reviewer_stage host context =
  if not host.sch_reviewer_config_installed then
    Error "Guardian reviewer configuration is not installed"
  else
    match host.sch_build_reviewer_config () with
    | Error _ as error -> error
    | Ok reviewer_config ->
        if host.sch_inference_present then
          Ok (host.sch_configure_reviewer reviewer_config, None, None)
        else
          Ok
            ( reviewer_config, context.ctx_reasoning_summary,
              context.ctx_personality )

(* guardian_review_session_config, managed/threshold stage: a
   refresh can change the template and threshold without changing
   the reviewer slug, so messages come from the managed reviewer
   when present; the threshold survives only when the reviewer
   config allows it for the guardian model's origin. *)
let guardian_review_session_config_managed_stage host
    ~guardian_slug ~guardian_origin =
  let managed = host.sch_managed_reviewer () in
  let messages_slug =
    match managed with Some (slug, _) -> slug | None -> guardian_slug
  in
  let threshold, node_repl_policy_text =
    host.sch_model_messages messages_slug
  in
  let threshold =
    match threshold with
    | Some _ as threshold
      when host.sch_allows_guardian_threshold guardian_origin -> threshold
    | Some _ | None -> None
  in
  (managed, threshold, node_repl_policy_text)

(* guardian_review_session_config, spawn stage: build, then the
   computer-use arms -- persistent shadow installs the node-repl
   policy into base instructions at startup (mail can share a
   turn), and RetainClientDeveloperMessages must enable. *)
let guardian_review_session_config_spawn_stage host context retrieval
    ~reviewer_config ~live_network ~review_model ~reasoning_summary
    ~personality ~threshold ~managed_slug ~node_repl_policy_text =
  match
    host.sch_build_spawn_config reviewer_config live_network review_model
      reasoning_summary personality threshold retrieval managed_slug
  with
  | Error _ as error -> error
  | Ok spawn_config ->
      if not context.ctx_computer_use_review_required then Ok spawn_config
      else begin
        let persistent =
          match retrieval with Persistent_shadow _ -> true | _ -> false
        in
        if persistent then
          (match spawn_config.sc_base_instructions with
           | Some instructions ->
               spawn_config.sc_base_instructions <-
                 Some (instructions ^ "\n\n" ^ node_repl_policy_text)
           | None -> ());
        match
          host.sch_enable_retain_client_developer_messages spawn_config
        with
        | Ok () -> Ok spawn_config
        | Error error ->
            Error
              ("guardian review session could not preserve REPL \
                developer policy: " ^ error)
      end

(* guardian_review_session_config: stages in upstream order; a
   reviewer model different from the parent's clears the context
   window and auto-compact limit, and the header model is set
   only when the managed slug differs from the default review
   model id. *)
let guardian_review_session_config host context retrieval =
  match guardian_review_session_config_resolve_stage host with
  | Error _ as error -> error
  | Ok (live_network, (review_model, guardian_slug, guardian_origin)) ->
      (match guardian_review_session_config_reviewer_stage host context with
       | Error _ as error -> error
       | Ok (reviewer_config, reasoning_summary, personality) ->
           let managed, threshold, node_repl_policy_text =
             guardian_review_session_config_managed_stage host
               ~guardian_slug ~guardian_origin
           in
           let managed_slug = Option.map fst managed in
           (match
              guardian_review_session_config_spawn_stage host context
                retrieval ~reviewer_config ~live_network ~review_model
                ~reasoning_summary ~personality ~threshold ~managed_slug
                ~node_repl_policy_text
            with
            | Error _ as error -> error
            | Ok spawn_config ->
                if review_model.rm_model <> context.ctx_model_slug then begin
                  spawn_config.sc_model_context_window <- None;
                  spawn_config.sc_model_auto_compact_token_limit <- None
                end;
                let reviewer_header_model =
                  match managed with
                  | Some (slug, _)
                    when slug <> review_model.rm_default_review_model_id ->
                      Some slug
                  | Some _ | None -> None
                in
                Ok
                  { cfg_spawn_config = spawn_config;
                    cfg_reviewer_header_model = reviewer_header_model;
                    cfg_node_repl_policy =
                      host.sch_node_repl_policy_of_messages
                        node_repl_policy_text;
                    cfg_review_model = review_model;
                    cfg_deny_threshold_basis_points = threshold;
                    cfg_model_info_slug = guardian_slug;
                    cfg_model_info_origin = guardian_origin }))
type review_attempt_options = {
  ao_authorization : review_authorization option; ao_external_cancel : bool;
  ao_deadline_ms : int option;
}
type review_input = {
  ri_session_id : string; ri_context : review_context;
  ri_history_version : int; ri_request : approval_request;
  ri_reasons : approval_reasons;
}
type session_params = {
  sp_parent_session_id : string; sp_parent_context : review_context;
  sp_parent_history_version : int; sp_spawn_config : spawn_config;
  sp_reviewer_header_model : string option; sp_node_repl_policy : string;
  sp_request : approval_request; sp_category : string;
  sp_reasons : approval_reasons; sp_authorization : review_authorization option;
  sp_deny_threshold_basis_points : int option; sp_review_model : review_model;
  sp_external_cancel : bool; sp_deadline_ms : int option;
}

(* ReviewInput::into_params: field-for-field assembly. *)
let review_input_into_params input config category options =
  { sp_parent_session_id = input.ri_session_id;
    sp_parent_context = input.ri_context;
    sp_parent_history_version = input.ri_history_version;
    sp_spawn_config = config.cfg_spawn_config;
    sp_reviewer_header_model = config.cfg_reviewer_header_model;
    sp_node_repl_policy = config.cfg_node_repl_policy;
    sp_request = input.ri_request; sp_category = category;
    sp_reasons = input.ri_reasons;
    sp_authorization = options.ao_authorization;
    sp_deny_threshold_basis_points =
      config.cfg_deny_threshold_basis_points;
    sp_review_model = config.cfg_review_model;
    sp_external_cancel = options.ao_external_cancel;
    sp_deadline_ms = options.ao_deadline_ms }

type transcript_reviewer_host = {
  trh_pool : string option; trh_config : unit -> (session_config, string) result;
  trh_category : approval_request -> string;
  trh_run_session :
    string -> session_params -> session_outcome * analytics;
  trh_into_assessment : session_outcome -> (string, review_error) result;
}

(* ReviewInput::assess_with_transcript_reviewer: no pool is a
   session error, config failure a prompt-build error; the caller
   enforces deadline and cancellation during setup. *)
let assess_with_transcript_reviewer host input ~deadline_ms =
  match
    select_synchronous_reviewer ~pool:host.trh_pool ~config:host.trh_config
  with
  | None -> Error (Review_session_error "Guardian reviewer is unavailable")
  | Some (pool, config) ->
      (match config () with
       | Error message -> Error (Review_prompt_build message)
       | Ok config ->
           let category = host.trh_category input.ri_request in
           let params =
             review_input_into_params input config category
               { ao_authorization = None; ao_external_cancel = true;
                 ao_deadline_ms = deadline_ms }
           in
           let outcome, _analytics = host.trh_run_session pool params in
           host.trh_into_assessment outcome)

type before_deadline_host = {
  bdh_pool : string option;
  (* run_before_review_deadline over the config future: the race
     winner, already resolved in biased order. *)
  bdh_config_race : (session_config, string) result race; bdh_clone_history_version : unit -> int;
  bdh_run_session :
    string -> session_params -> session_outcome * analytics;
  bdh_outcome_into_review : session_outcome -> review_outcome;
}

(* run_guardian_review_session_before_deadline, config stage: no
   pool and config/deadline failures all report without a session;
   only the wording differs. *)
let run_guardian_review_session_config_stage host =
  match host.bdh_pool with
  | None ->
      Error
        ( Error_outcome
            (Review_prompt_build
               "Guardian extension is not installed for this thread"),
          analytics_without_session () )
  | Some pool ->
      (match host.bdh_config_race with
       | Race_cancelled ->
           Error
             ( host.bdh_outcome_into_review Aborted,
               analytics_without_session () )
       | Race_deadline ->
           Error
             ( host.bdh_outcome_into_review Timed_out,
               analytics_without_session () )
       | Race_ready (Error message) ->
           Error
             ( Error_outcome (Review_prompt_build message),
               analytics_without_session () )
       | Race_ready (Ok config) -> Ok (pool, config))

(* run_guardian_review_session_before_deadline: history is cloned
   only after the config resolves under the deadline. *)
let run_guardian_review_session_before_deadline host ~session_id ~context
    ~request ~category ~reasons ~options =
  match run_guardian_review_session_config_stage host with
  | Error result -> result
  | Ok (pool, config) ->
      let input =
        { ri_session_id = session_id; ri_context = context;
          ri_history_version = host.bdh_clone_history_version ();
          ri_request = request; ri_reasons = reasons }
      in
      let params = review_input_into_params input config category options in
      let outcome, analytics = host.bdh_run_session pool params in
      (host.bdh_outcome_into_review outcome, analytics)

(* cfg(test) run_guardian_review_session_with_retry_before_deadline:
   run_with_retry drives attempts; each attempt re-derives the
   category from the request and carries no authorization. *)
let run_guardian_review_session_with_retry_before_deadline
    ~run_with_retry ~attempt =
  let outcome, analytics, _extra = run_with_retry attempt in
  (outcome, analytics)

(* cfg(test) run_guardian_review_session_with_retry: limits are
   the caller's max attempts under the standard review timeout. *)
let run_guardian_review_session_with_retry ~review_timeout_ms
    ~max_attempts ~run_with_retry ~attempt =
  run_guardian_review_session_with_retry_before_deadline
    ~run_with_retry:(fun attempt' ->
      run_with_retry ~max_attempts ~deadline_ms:review_timeout_ms attempt')
    ~attempt

(* ---- review_request.rs ---- *)

let root_history_key root =
  (root.root_thread_id, root.root_runtime_id, root.history_reset_version)

let root_versions root =
  (root.authorization_version, root.review_context_revision)

type review_invalidation = {
  inv_outcome : session_outcome; inv_context_changed : bool;
}

(* invalidation, snapshot-error stage: a root-evidence timeout
   with no concurrent stop is TimedOut; anything else aborts and
   warns.  Context is not marked changed on this arm. *)
let review_authorization_invalidation_error_stage ~error_is_timeout
    ~stopped ~warn =
  if error_is_timeout && not stopped then
    { inv_outcome = Timed_out; inv_context_changed = false }
  else begin
    warn "Guardian root evidence unavailable during validation";
    { inv_outcome = Aborted; inv_context_changed = false }
  end

type invalidation_host = {
  ih_root_snapshot : unit -> (root_snapshot option, bool) result;
    (* Error carries error_is_timeout *)
  ih_history_revisions : unit -> int * int;
    (* user message revision, guardian review context revision *)
  ih_warn : string -> unit; ih_info_invalidated : bool -> bool -> unit;
}

(* ReviewAuthorization::invalidation: root history, root review
   revision and root authorization are compared against the
   snapshot, then local revisions; an actual stop or history
   reset wins over a concurrent evidence change (Aborted), a pure
   evidence change is StaleAuthorization. *)
let review_authorization_invalidation host authorization
    ~cancellation_cancelled =
  let stopped () =
    authorization.ra_history_reset_cancelled || cancellation_cancelled
  in
  match host.ih_root_snapshot () with
  | Error error_is_timeout ->
      Some
        (review_authorization_invalidation_error_stage ~error_is_timeout
           ~stopped:(stopped ()) ~warn:host.ih_warn)
  | Ok root_snapshot ->
      let root_history_changed =
        authorization.ra_root_history
        <> Option.map root_history_key root_snapshot
      in
      let root_review_changed =
        authorization.ra_root_review_context_revision
        <> Option.map (fun root -> root.review_context_revision)
             root_snapshot
      in
      let authorization_changed =
        authorization.ra_root_authorization_version
        <> Option.map (fun root -> root.authorization_version)
             root_snapshot
      in
      let user_revision, review_revision = host.ih_history_revisions () in
      let authorization_changed =
        authorization_changed
        || authorization.ra_user_message_revision <> user_revision
      in
      let review_context_changed =
        root_review_changed
        || authorization.ra_review_context_revision <> review_revision
      in
      let context_changed =
        authorization_changed || review_context_changed
      in
      let outcome =
        if stopped () || root_history_changed then Some Aborted
        else if context_changed then begin
          host.ih_info_invalidated authorization_changed
            review_context_changed;
          Some Stale_authorization
        end
        else None
      in
      Option.map
        (fun outcome -> { inv_outcome = outcome;
                          inv_context_changed = context_changed })
        outcome

type prepared_approval = {
  pa_request : approval_request; pa_category : string;
  pa_context : review_context; pa_root_history : root_history_key option;
  mutable pa_formatted_action : string option; pa_attached : string option;
}

type approval_inputs_host = {
  aih_validate :
    unit -> (approval_request, review_decision) result;
  aih_capture_project_instructions : review_context -> review_context;
}

(* approval_inputs: validate first, then capture project
   instructions into a cloned context. *)
let approval_inputs host context =
  match host.aih_validate () with
  | Error _ as error -> error
  | Ok request -> Ok (request, host.aih_capture_project_instructions context)

type preparation_error =
  | Preparation_cancelled
  | Preparation_failed of string

type prepare_approval_host = {
  pah_attached_provider : string option;
  pah_root_history_version :
    string -> (root_history_key option, string) result;
  pah_log_preparation_started : string -> unit;
    (* probe_review spelling *)
  pah_attached_prepare :
    string -> (string, preparation_error) result;
  pah_cancellation_cancelled : bool; pah_log_preparation_finished : bool -> string option -> unit;
  pah_root_snapshot : unit -> (root_snapshot option, string) result; pah_category : string;
}

(* prepare_approval, attached stage: root history is read before
   reserving; preparation is logged with the probe spelling; a
   cancellation observed after prepare overrides its result;
   Cancelled maps to Abort, other failures to a denial naming
   Guardian V3 evidence preparation. *)
let prepare_approval_attached_stage host context provider =
  match host.pah_root_history_version provider with
  | Error message -> Error (Decision_denied message)
  | Ok root_history ->
      let probe =
        match context.ctx_guardian_probe with
        | Some true -> "required"
        | Some false -> "not_required"
        | None -> "not_reported"
      in
      host.pah_log_preparation_started probe;
      let result = host.pah_attached_prepare provider in
      let result =
        if host.pah_cancellation_cancelled then
          Error Preparation_cancelled
        else result
      in
      host.pah_log_preparation_finished
        (match result with Ok _ -> true | Error _ -> false)
        (match result with
         | Ok _ -> None
         | Error Preparation_cancelled -> Some "Cancelled"
         | Error (Preparation_failed message) -> Some message);
      (match result with
       | Error Preparation_cancelled -> Error Decision_abort
       | Error (Preparation_failed message) ->
           Error
             (Decision_denied
                ("Guardian V3 could not prepare the evidence for this \
                  action: " ^ message))
       | Ok attached -> Ok (root_history, Some attached))

(* prepare_approval: reserve the reviewer after any live plugin
   lookup, so that lookup never holds the slot; without an
   attached provider the root snapshot supplies the history key.
   The review id is stamped onto the context last. *)
let prepare_approval host ~review_id ~request ~context =
  let staged =
    match host.pah_attached_provider with
    | Some provider -> prepare_approval_attached_stage host context provider
    | None ->
        (match host.pah_root_snapshot () with
         | Error message -> Error (Decision_denied message)
         | Ok root -> Ok (Option.map root_history_key root, None))
  in
  match staged with
  | Error _ as error -> error
  | Ok (root_history, attached) ->
      context.ctx_review_id <- Some review_id;
      Ok
        { pa_request = request; pa_category = host.pah_category;
          pa_context = context; pa_root_history = root_history;
          pa_formatted_action = None; pa_attached = attached }

(* ReviewHost::permissions: an invalid request or a permissions
   error both collapse to None. *)
let review_host_permissions ~request ~for_request =
  match request with
  | Error _ -> None
  | Ok request ->
      (match for_request request with
       | Ok permissions -> permissions
       | Error _ -> None)

(* ReviewHost::servicing_turn: only a running active turn
   services; its sub id and model are reported. *)
let review_host_servicing_turn ~active_turn =
  match active_turn with
  | Some (Some (sub_id, model)) -> Some (sub_id, model)
  | Some None | None -> None

(* ReviewHost::start_shadow: delegates to attached shadow start. *)
let review_host_start_shadow ~start ~approval_id ~reason =
  start approval_id reason

type review_metadata = {
  md_thread_id : string; md_turn_id : string;
  md_root_turn_id : string option; md_turn_trigger : string option;
  md_review_id : string; md_target_item_id : string option;
  md_plugin_id : string option; md_script_path : string option;
  md_approval_request_source : string; md_reviewed_action : string;
  md_action : string; md_review_reason : string;
  md_model_context : string; md_timeout_ms : int option;
}

type prepare_host = {
  prh_approval_inputs :
    unit -> (approval_request * review_context, review_decision) result;
  prh_model_context : review_context -> string;
  prh_target_item_id : approval_request -> string option;
  prh_request_turn_id : approval_request -> string -> string;
  prh_turn_trigger : unit -> string option;
  prh_plugin_attribution_override : plugin_attribution option;
  (* ExecCommand arm race: cancel, or attribution under the
     5s-capped deadline (Error = timeout). *)
  prh_attribution_race :
    (plugin_attribution option, unit) result race;
  prh_plugin_attribution :
    review_context -> approval_request -> plugin_attribution option;
  prh_warn_attribution_timeout : int -> unit; prh_thread_id : string;
  prh_approval_request_source : string; prh_reviewed_action : approval_request -> string;
  prh_assessment_action : approval_request -> string; prh_review_timeout_ms : int option;
  prh_prepare_approval :
    string -> approval_request -> review_context ->
    (prepared_approval, review_decision) result;
  prh_format_action_pretty : approval_request -> (string, string) result;
}

(* prepare, plugin-attribution stage: an override wins outright;
   an ExecCommand without one races cancellation against the
   capped attribution lookup (timeout warns and yields None);
   other requests attribute directly. *)
let review_host_prepare_attribution_stage host context request =
  match host.prh_plugin_attribution_override with
  | Some attribution -> Ok (Some attribution)
  | None ->
      (match request with
       | Exec_command_request _ ->
           (match host.prh_attribution_race with
            | Race_cancelled -> Error Decision_abort
            | Race_deadline ->
                host.prh_warn_attribution_timeout
                  guardian_plugin_attribution_timeout_ms;
                Ok None
            | Race_ready (Ok attribution) -> Ok attribution
            | Race_ready (Error ()) ->
                host.prh_warn_attribution_timeout
                  guardian_plugin_attribution_timeout_ms;
                Ok None)
       | Other_request _ ->
           Ok (host.prh_plugin_attribution context request))

(* ReviewHost::prepare: inputs, metadata (an explicit action turn
   outside this context has unknown lineage, so its root turn id
   is dropped), attribution, then approval preparation; the
   formatted action is best-effort. *)
let review_host_prepare host ~review_id ~review_reason =
  match host.prh_approval_inputs () with
  | Error _ as error -> error
  | Ok (request, context) ->
      let model_context = host.prh_model_context context in
      let target_item_id = host.prh_target_item_id request in
      let assessment_turn_id =
        host.prh_request_turn_id request context.ctx_turn_id
      in
      let root_turn_id =
        if assessment_turn_id = context.ctx_turn_id then
          context.ctx_reviewed_action_root_turn_id
        else None
      in
      (match review_host_prepare_attribution_stage host context request with
       | Error _ as error -> error
       | Ok attribution ->
           let plugin_id, script_path =
             match attribution with
             | Some attribution ->
                 (attribution.plugin_id, attribution.script_path)
             | None -> (None, None)
           in
           let metadata =
             { md_thread_id = host.prh_thread_id;
               md_turn_id = assessment_turn_id;
               md_root_turn_id = root_turn_id;
               md_turn_trigger = host.prh_turn_trigger ();
               md_review_id = review_id;
               md_target_item_id = target_item_id;
               md_plugin_id = plugin_id; md_script_path = script_path;
               md_approval_request_source =
                 host.prh_approval_request_source;
               md_reviewed_action = host.prh_reviewed_action request;
               md_action = host.prh_assessment_action request;
               md_review_reason = review_reason;
               md_model_context = model_context;
               md_timeout_ms = host.prh_review_timeout_ms }
           in
           (match host.prh_prepare_approval review_id request context with
            | Error _ as error -> error
            | Ok prepared ->
                prepared.pa_formatted_action <-
                  (match host.prh_format_action_pretty prepared.pa_request with
                   | Ok formatted -> Some formatted
                   | Error _ -> None);
                Ok (prepared, metadata)))

type approval_evidence = {
  ev_store : string; ev_authorization_version : string;
  ev_review_context_revision : int; ev_root_versions : (string * int) option;
}

type attempt_host = {
  ath_history_reset_cancelled : bool; ath_cancellation_cancelled : bool;
  ath_evidence_store : string option; ath_attached_reviewer_registered : bool;
  ath_attached_attempt :
    string -> prepared_approval -> review_outcome * analytics;
  ath_root_snapshot : unit -> (root_snapshot option, string) result;
  ath_history_revisions : unit -> int * int; ath_store_authorization_version : string -> string;
  ath_run_session :
    prepared_approval -> review_authorization option ->
    review_outcome * analytics;
}

(* attempt, capture stage: the verdict is attributed to the
   history versions at the start of this attempt; a root-history
   move since preparation cancels before any reviewer runs. *)
let review_host_attempt_capture_stage host prepared =
  match host.ath_root_snapshot () with
  | Error message ->
      Error
        ( Error_outcome (Review_prompt_build message),
          analytics_without_session (), None )
  | Ok root_snapshot ->
      if prepared.pa_root_history
         <> Option.map root_history_key root_snapshot
      then
        Error
          ( Error_outcome Review_cancelled,
            analytics_without_session (), None )
      else
        let root_versions = Option.map root_versions root_snapshot in
        let root_authorization_version, root_review_context_revision =
          match root_versions with
          | Some (version, revision) -> (Some version, Some revision)
          | None -> (None, None)
        in
        let user_revision, review_revision =
          host.ath_history_revisions ()
        in
        let evidence =
          Option.map
            (fun store ->
              { ev_store = store;
                ev_authorization_version =
                  host.ath_store_authorization_version store;
                ev_review_context_revision = review_revision;
                ev_root_versions = root_versions })
            host.ath_evidence_store
        in
        Ok
          ( evidence,
            { ra_user_message_revision = user_revision;
              ra_review_context_revision = review_revision;
              ra_root_history = prepared.pa_root_history;
              ra_root_authorization_version = root_authorization_version;
              ra_root_review_context_revision =
                root_review_context_revision;
              ra_history_reset_cancelled =
                host.ath_history_reset_cancelled } )

(* ReviewHost::attempt: a cancelled reset/caller short-circuits;
   only the thread's live reviewer publishes previous reviews, so
   an observer or storeless attached attempt returns no evidence;
   otherwise capture, dispatch attached vs session, and keep
   evidence only for a completed outcome. *)
let review_host_attempt host prepared =
  if host.ath_history_reset_cancelled || host.ath_cancellation_cancelled
  then
    ( Error_outcome Review_cancelled, analytics_without_session (), None )
  else
    match prepared.pa_attached with
    | Some attached
      when host.ath_evidence_store = None
           || not host.ath_attached_reviewer_registered ->
        let outcome, analytics = host.ath_attached_attempt attached prepared in
        (outcome, analytics, None)
    | Some _ | None ->
        (match review_host_attempt_capture_stage host prepared with
         | Error result -> result
         | Ok (evidence, authorization) ->
             let outcome, analytics =
               match prepared.pa_attached with
               | Some attached -> host.ath_attached_attempt attached prepared
               | None ->
                   host.ath_run_session prepared (Some authorization)
             in
             let evidence =
               match outcome with
               | Completed_assessment _ -> evidence
               | Cached_approval | Error_outcome _ -> None
             in
             (outcome, analytics, evidence))

type cached_context_host = {
  cch_root_snapshot : unit -> (root_snapshot option, string) result;
  cch_history_revisions : unit -> int * int; cch_history_reset_cancelled : bool;
  cch_validate_action : unit -> (unit, review_decision) result;
}

(* ReviewHost::cached_approval_context: snapshot failure, a
   cancelled reset, an invalid action, or a root-history move
   each withhold the cached context. *)
let review_host_cached_approval_context host prepared =
  match host.cch_root_snapshot () with
  | Error _ -> None
  | Ok root ->
      let user_revision, review_revision = host.cch_history_revisions () in
      if host.cch_history_reset_cancelled
         || (match host.cch_validate_action () with
             | Error _ -> true | Ok () -> false)
         || prepared.pa_root_history <> Option.map root_history_key root
      then None
      else
        Some (user_revision, review_revision, Option.map root_versions root)

(* ReviewHost::validate_action: turn id defaults to the context
   turn; target item id is optional. *)
let review_host_validate_action ~validate ~request_turn_id
    ~target_item_id ~context_turn_id =
  match validate () with
  | Error _ as error -> error
  | Ok request ->
      Ok (request_turn_id request context_turn_id, target_item_id request)

(* ReviewHost::emit: forward the event on the context turn. *)
let review_host_emit ~send_event ~context ~event =
  send_event context event

(* ReviewHost::record_evidence: only a formatted action records. *)
let review_host_record_evidence ~record prepared evidence ~event =
  match prepared.pa_formatted_action with
  | Some action ->
      record evidence.ev_store event action
        evidence.ev_authorization_version
        evidence.ev_review_context_revision evidence.ev_root_versions
  | None -> ()

(* ReviewHost::interrupt: an unknown turn is a no-op; the error
   event rides along only under the Strict circuit-break action. *)
let review_host_interrupt ~turn_for_sub_id ~interrupt_turn ~turn_id
    ~warning ~error ~circuit_break_strict =
  match turn_for_sub_id turn_id with
  | None -> ()
  | Some turn ->
      interrupt_turn turn warning
        (if circuit_break_strict then Some error else None)

(* ---- review_session.rs ---- *)

type prompt_mode = Prompt_full | Prompt_delta of int

let had_prior_review_context = function
  | Prompt_delta _ -> true
  | Prompt_full -> false

type session_instructions = {
  si_user : string option; si_thread : string option;
  si_project_snapshot : string option;
}

(* GuardianReviewSessionReuseKey: only settings that affect
   spawned-session behavior and parent history rewrites that
   invalidate existing reviewer context. *)
type reuse_key = {
  mutable rk_parent_history_version : int; mutable rk_parent_reset_version : int;
  mutable rk_encrypted_namespace : (string option * string) option;
  mutable rk_root_evidence : string option; mutable rk_root_review_version : (string * int) option;
  mutable rk_node_repl_auto_review_required : bool; mutable rk_node_repl_policy : string;
  rk_model : string option; mutable rk_reviewer_header_model : string option;
  rk_model_provider_id : string; rk_model_provider : string;
  rk_model_context_window : int option; rk_model_auto_compact_token_limit : int option;
  rk_model_auto_compact_token_limit_scope : string; rk_model_reasoning_effort : string option;
  rk_model_reasoning_summary : string option; rk_omit_personality : bool;
  rk_permissions : string; rk_developer_instructions : string option;
  rk_base_instructions : string option; mutable rk_user_instructions : string option;
  mutable rk_thread_instructions : string option; rk_project_instructions : string option;
  rk_compact_prompt : string option; rk_cwd : string;
  rk_mcp_servers : string; rk_codex_linux_sandbox_exe : string option;
  rk_features : string list; mutable rk_environment_ids : string list;
}

(* GuardianReviewSessionReuseKey::from_spawn_config: legacy and
   independent policies do not key on parent history version;
   checkpoint-reuse and thread-owned do.  Root/namespace/policy
   fields start empty and are stamped by the caller. *)
let reuse_key_from_spawn_config config instructions
    ~parent_history_version ~context_policy =
  { rk_parent_history_version =
      (match context_policy with
       | Legacy | Independent -> 0
       | Legacy_with_checkpoint_reuse | Thread_owned ->
           parent_history_version);
    rk_parent_reset_version = 0; rk_encrypted_namespace = None;
    rk_root_evidence = None; rk_root_review_version = None;
    rk_node_repl_auto_review_required = false; rk_node_repl_policy = "";
    rk_model = config.sc_model; rk_reviewer_header_model = None;
    rk_model_provider_id = config.sc_model_provider_id;
    rk_model_provider = config.sc_model_provider;
    rk_model_context_window = config.sc_model_context_window;
    rk_model_auto_compact_token_limit =
      config.sc_model_auto_compact_token_limit;
    rk_model_auto_compact_token_limit_scope =
      config.sc_model_auto_compact_token_limit_scope;
    rk_model_reasoning_effort = config.sc_model_reasoning_effort;
    rk_model_reasoning_summary = config.sc_model_reasoning_summary;
    rk_omit_personality = config.sc_personality = Some "none";
    rk_permissions = config.sc_permissions;
    rk_developer_instructions = config.sc_developer_instructions;
    rk_base_instructions = config.sc_base_instructions;
    rk_user_instructions = instructions.si_user;
    rk_thread_instructions = instructions.si_thread;
    rk_project_instructions = instructions.si_project_snapshot;
    rk_compact_prompt = config.sc_compact_prompt; rk_cwd = config.sc_cwd;
    rk_mcp_servers = config.sc_mcp_servers;
    rk_codex_linux_sandbox_exe = config.sc_codex_linux_sandbox_exe;
    rk_features = config.sc_features; rk_environment_ids = [] }

(* with_environments: captured environment ids, sorted. *)
let reuse_key_with_environments key environment_ids =
  key.rk_environment_ids <- List.sort String.compare environment_ids;
  key

let reuse_key_with_node_repl_policy_eligibility key required =
  key.rk_node_repl_auto_review_required <- required;
  key

(* with_node_repl_policy: the rendered policy body, or empty. *)
let reuse_key_with_node_repl_policy key policy_body =
  key.rk_node_repl_policy <- Option.value policy_body ~default:"";
  key

type cyber_access_program = Cyber_standard | Cyber_daybreak_blue
  | Cyber_daybreak_red

(* guardian_cyber_access_program (ext settings): either Daybreak
   selection reviews under Blue. *)
let guardian_cyber_access_program = function
  | Some Cyber_standard -> Some Cyber_standard
  | Some (Cyber_daybreak_blue | Cyber_daybreak_red) ->
      Some Cyber_daybreak_blue
  | None -> None

type turn_start = {
  ts_turn_trigger : string option; ts_cyber_access_program : cyber_access_program option;
  ts_parent_turn_id : string option; ts_root_turn_id : string option;
}

(* review_turn_start: the parent cyber program is inherited only
   when the thread requires none of its own. *)
let review_turn_start context ~parent_cyber_program
    ~thread_requires_cyber_program ~root_turn_id =
  let program =
    if thread_requires_cyber_program then None else parent_cyber_program
  in
  { ts_turn_trigger = Some "guardian_review";
    ts_cyber_access_program = guardian_cyber_access_program program;
    ts_parent_turn_id = Some context.ctx_turn_id;
    ts_root_turn_id = root_turn_id }

type reviewer_turn = {
  rt_items : string list; rt_fallback_cwd : string;
  rt_environments : (string * string) list;
    (* environment id, ready config identity *)
  rt_permission_profile : string; rt_reasoning_summary : string;
  rt_personality : string option; rt_model : string;
  rt_reasoning_effort : string option; rt_start : turn_start;
  rt_parent_response_id : string option; rt_deny_threshold_basis_points : int option;
}

type review_turn_host = {
  rth_environments : (string * string) list; rth_resolved_env_cwd_abs : string option;
  rth_config_cwd : string; rth_permission_profile : string;
  rth_reasoning_summary : string option; rth_personality : string option;
  rth_start : turn_start;
}

(* review_turn: parent selections are re-marked Ready with their
   captured config; the legacy fallback cwd is the resolved
   environment's absolute cwd or the turn config cwd. *)
let review_turn host context config review_model items
    deny_threshold_basis_points =
  { rt_items = items;
    rt_fallback_cwd =
      Option.value host.rth_resolved_env_cwd_abs
        ~default:host.rth_config_cwd;
    rt_environments = host.rth_environments;
    rt_permission_profile = host.rth_permission_profile;
    rt_reasoning_summary =
      Option.value host.rth_reasoning_summary ~default:"auto";
    rt_personality = host.rth_personality;
    rt_model = review_model.rm_model;
    rt_reasoning_effort = review_model.rm_reasoning_effort;
    rt_start = host.rth_start;
    rt_parent_response_id = context.ctx_parent_response_id;
    rt_deny_threshold_basis_points = deny_threshold_basis_points;
    (* config is the spawn config the profile/summary derive from *)
  }
  |> fun turn -> ignore config; turn

type history_item = {
  hi_role : string; hi_texts : string list;
}

(* has_full_transcript: a user message carrying the transcript
   start marker. *)
let has_full_transcript items =
  List.exists
    (fun item ->
      item.hi_role = "user"
      && List.exists (fun text -> text = guardian_transcript_start)
           item.hi_texts)
    items

type session_result = {
  sr_outcome : session_outcome; sr_disposition : disposition;
  sr_analytics : analytics;
}

let session_result_discard outcome analytics =
  { sr_outcome = outcome; sr_disposition = Discard; sr_analytics = analytics }

type run_review_host = {
  rrh_inherited_turn : bool;
    (* parent has no guardian model provider *)
  rrh_model_info : bool -> string option;
    (* inherited -> default reasoning effort *)
  rrh_prior_review_count : int; rrh_had_prior_context : bool;
  rrh_analytics : string option -> bool -> analytics; rrh_ensure_followup_reminder : unit -> unit;
  rrh_prepare_verdict_race : (unit, string) result race; rrh_token_budget_enabled : bool;
  rrh_context_window_limit_reached : unit -> bool;
  rrh_should_compact : unit -> (bool, string) result;
  rrh_compact_race : (string, string) result race;
  rrh_wait_compact : string -> session_outcome * disposition * bool;
  rrh_finish_execution_observation : bool -> unit; rrh_reviewer_history_version : int;
  rrh_reviewer_has_full_transcript : bool; rrh_transcript_history_version : int;
  rrh_checkpoint_recovery_present : bool; rrh_request_checkpoint_recovery : unit -> unit;
  rrh_transcript_mode : bool -> prompt_mode; rrh_last_admitted_node_repl_sequence : int;
  rrh_previous_transcript_source : string option;
  rrh_prompt_race :
    (string * string list * string * int, string) result race;
    (* context, items, transcript source, node-repl sequence *)
  rrh_loaded_parent_checkpoint : bool; rrh_token_usage_baseline : unit -> token_usage;
  rrh_run_sync_verdict :
    string list -> int option -> (session_outcome * disposition, session_outcome) result;
  rrh_record_verdict_usage : token_usage -> analytics -> unit;
}

(* run_review_on_session, prepare stage: model info comes from
   the parent's manager on an inherited turn, else the review
   session's; analytics seed from prior context; the followup
   reminder precedes verdict preparation, which runs under the
   deadline and discards on any failure. *)
let run_review_on_session_prepare_stage host params =
  let default_effort = host.rrh_model_info host.rrh_inherited_turn in
  let analytics =
    host.rrh_analytics default_effort host.rrh_had_prior_context
  in
  if host.rrh_prior_review_count > 0 then
    host.rrh_ensure_followup_reminder ();
  ignore params;
  match host.rrh_prepare_verdict_race with
  | Race_ready (Ok ()) -> Ok analytics
  | Race_ready (Error error) ->
      Error
        (session_result_discard
           (Session_failed
              { error; error_info = None; retry_at_ms = None })
           analytics)
  | Race_cancelled ->
      Error (session_result_discard Aborted analytics)
  | Race_deadline ->
      Error (session_result_discard Timed_out analytics)

(* run_review_on_session, compaction stage: only a token-budget
   session at its limit consults should_compact; compaction runs
   under the deadline, its wait outcome must complete, and the
   followup reminder is re-ensured afterwards. *)
let run_review_on_session_compaction_stage host analytics =
  let needs_compaction =
    host.rrh_token_budget_enabled
    && host.rrh_context_window_limit_reached ()
  in
  let should_compact =
    if not needs_compaction then Ok false else host.rrh_should_compact ()
  in
  match should_compact with
  | Error error ->
      Error (session_result_discard (Prompt_build_failed error) analytics)
  | Ok false -> Ok ()
  | Ok true ->
      (match host.rrh_compact_race with
       | Race_ready (Error error) ->
           Error
             (session_result_discard
                (Session_failed
                   { error; error_info = None; retry_at_ms = None })
                analytics)
       | Race_cancelled ->
           Error (session_result_discard Aborted analytics)
       | Race_deadline ->
           Error (session_result_discard Timed_out analytics)
       | Race_ready (Ok compact_turn_id) ->
           let outcome, disposition, turn_completed =
             host.rrh_wait_compact compact_turn_id
           in
           host.rrh_finish_execution_observation turn_completed;
           (match outcome with
            | Completed (Ok _) ->
                if host.rrh_prior_review_count > 0 then
                  host.rrh_ensure_followup_reminder ();
                Ok ()
            | Completed (Error _) | Prompt_build_failed _
            | Input_budget_exceeded | Session_failed _ | Timed_out
            | Aborted | Stale_authorization ->
                Error
                  { sr_outcome = outcome; sr_disposition = disposition;
                    sr_analytics = analytics }))

(* run_review_on_session, prompt stage: a reviewer history
   version move with checkpoint recovery armed restarts from the
   parent checkpoint; the transcript source decides whether the
   delta mode survives; prompt building runs under the deadline. *)
let run_review_on_session_prompt_stage host analytics =
  if host.rrh_transcript_history_version
     <> host.rrh_reviewer_history_version
     && host.rrh_checkpoint_recovery_present
  then begin
    host.rrh_request_checkpoint_recovery ();
    Error
      (session_result_discard
         (Prompt_build_failed
            "Guardian history changed; restart from the parent checkpoint")
         analytics)
  end
  else
    let prompt_mode =
      host.rrh_transcript_mode host.rrh_reviewer_has_full_transcript
    in
    let transcript_source =
      if host.rrh_loaded_parent_checkpoint then "LoadedParentCheckpoint"
      else "Retained"
    in
    let prompt_mode =
      if host.rrh_previous_transcript_source = Some transcript_source
      then prompt_mode
      else Prompt_full
    in
    analytics.an_had_prior_review_context <-
      Some (had_prior_review_context prompt_mode);
    match host.rrh_prompt_race with
    | Race_cancelled -> Error (session_result_discard Aborted analytics)
    | Race_deadline -> Error (session_result_discard Timed_out analytics)
    | Race_ready (Error error) ->
        Error (session_result_discard (Prompt_build_failed error) analytics)
    | Race_ready (Ok built) -> Ok built

(* run_review_on_session: prepare, compact, prompt, then the
   verdict turn; node-repl evidence is admitted only when its
   sequence advances; usage is recorded against the baseline
   taken before the turn starts. *)
let run_review_on_session host params =
  match run_review_on_session_prepare_stage host params with
  | Error result -> result
  | Ok analytics ->
      (match run_review_on_session_compaction_stage host analytics with
       | Error result -> result
       | Ok () ->
           (match run_review_on_session_prompt_stage host analytics with
            | Error result -> result
            | Ok (_context, items, _source, node_repl_sequence) ->
                let admission =
                  if node_repl_sequence
                     > host.rrh_last_admitted_node_repl_sequence
                  then Some node_repl_sequence
                  else None
                in
                let baseline = host.rrh_token_usage_baseline () in
                (match host.rrh_run_sync_verdict items admission with
                 | Error outcome ->
                     session_result_discard outcome analytics
                 | Ok (outcome, disposition) ->
                     host.rrh_record_verdict_usage baseline analytics;
                     { sr_outcome = outcome;
                       sr_disposition = disposition;
                       sr_analytics = analytics })))

(* ensure_guardian_followup_reminder: inject once; an identical
   developer message already in history suppresses reinjection. *)
let ensure_guardian_followup_reminder ~reminder_text ~history_items
    ~inject =
  let already =
    List.exists
      (fun item ->
        item.hi_role = "developer"
        && List.exists (fun text -> text = reminder_text) item.hi_texts)
      history_items
  in
  if not already then inject reminder_text

type prepare_verdict_host = {
  pvh_update_request_country : string option -> (unit, string) result;
  pvh_history_items : history_item list; pvh_reference_context_present : bool;
  pvh_initialize_context : unit -> (unit, string) result;
  pvh_inject_policy : string -> (unit, string) result;
}

(* prepare_verdict_session: request country always updates; the
   node-repl policy injects only for a computer-use category on a
   computer-use-required model, only when non-empty and not
   already present, initializing step context first when no
   reference context exists. *)
let prepare_verdict_session host context ~category ~policy_body =
  match host.pvh_update_request_country context.ctx_request_country with
  | Error _ as error -> error
  | Ok () ->
      if (not context.ctx_computer_use_review_required)
         || category <> "ComputerUse"
      then Ok ()
      else
        let body = Option.value policy_body ~default:"" in
        if body = "" then Ok ()
        else
          let already =
            List.exists
              (fun item ->
                item.hi_role = "developer"
                && List.exists (fun text -> text = body) item.hi_texts)
              host.pvh_history_items
          in
          if already then Ok ()
          else
            let initialized =
              if host.pvh_reference_context_present then Ok ()
              else host.pvh_initialize_context ()
            in
            (match initialized with
             | Error _ as error -> error
             | Ok () -> host.pvh_inject_policy body)

type exhausted_budget = Budget_detected | Budget_other

(* finish_budgeted_verdict: any exhausted budget discards; a
   detected budget rewrites a context-window session failure to
   InputBudgetExceeded. *)
let finish_budgeted_verdict outcome disposition budget =
  match budget with
  | None -> (outcome, disposition)
  | Some budget ->
      let outcome =
        match budget, outcome with
        | Budget_detected,
          Session_failed { error_info = Some "ContextWindowExceeded"; _ } ->
            Input_budget_exceeded
        | Budget_detected, _ | Budget_other, _ -> outcome
      in
      (outcome, Discard)

(* GuardianReviewSession::fork_snapshot: pair the idle reviewer's
   window with its cursor before the next review starts. *)
let guardian_review_session_fork_snapshot ~fork_history ~state_snapshot =
  state_snapshot (fork_history ())

type sync_verdict_host = {
  svh_reconsideration_enabled : bool; svh_install_selection : bool -> int option -> unit;
  svh_install_evidence : string -> unit; svh_install_pending_routing : string option -> unit;
  svh_install_observation : unit -> bool -> unit;
  svh_start_turn : unit -> (string, session_outcome) result;
  svh_set_pending_node_repl : string -> int -> unit;
  svh_wait : string -> session_outcome * disposition * bool;
  svh_remove_exhausted_budget : unit -> exhausted_budget option;
  svh_cleanup_store : unit -> (int option * bool);
    (* admitted optional count, shadow session present *)
  svh_selection_finish :
    (session_outcome * disposition, session_outcome) result ->
    bool -> analytics -> session_outcome * disposition * bool;
    (* telemetry present -> outcome, disposition, turn completed *)
  svh_record_transcript : string -> int -> string option -> bool -> unit;
}

(* run_sync_verdict, install stage: selection, evidence and
   pending routing install in that order; the planned-action
   truncation flag lands on analytics before evidence installs. *)
let run_sync_verdict_install_stage host analytics
    ~deny_threshold_basis_points ~planned_action_truncated ~evidence
    ~parent_response_id =
  host.svh_install_selection host.svh_reconsideration_enabled
    deny_threshold_basis_points;
  analytics.an_reviewed_action_truncated <- planned_action_truncated;
  host.svh_install_evidence evidence;
  host.svh_install_pending_routing parent_response_id

(* GuardianReviewSession::run_sync_verdict: start, pin pending
   node-repl admission to the turn, wait, finish the budget;
   store cleanup always runs; telemetry is suppressed for shadow
   sessions; the transcript cursor records on completion, or on
   an admitted reusable completed turn. *)
let run_sync_verdict host analytics ~deny_threshold_basis_points
    ~planned_action_truncated ~evidence ~parent_response_id
    ~node_repl_evidence_sequence ~transcript =
  run_sync_verdict_install_stage host analytics
    ~deny_threshold_basis_points ~planned_action_truncated ~evidence
    ~parent_response_id;
  let finish_observation = host.svh_install_observation () in
  let result =
    match host.svh_start_turn () with
    | Error _ as error -> error
    | Ok turn_id ->
        (match node_repl_evidence_sequence with
         | Some sequence -> host.svh_set_pending_node_repl turn_id sequence
         | None -> ());
        let outcome, disposition, turn_completed = host.svh_wait turn_id in
        finish_observation turn_completed;
        let budget = host.svh_remove_exhausted_budget () in
        let outcome, disposition =
          finish_budgeted_verdict outcome disposition budget
        in
        Ok (outcome, disposition)
  in
  let admitted, shadow_present = host.svh_cleanup_store () in
  match result with
  | Error _ as error ->
      ignore admitted; ignore shadow_present; error
  | Ok _ ->
      let outcome, disposition, turn_completed =
        host.svh_selection_finish result (not shadow_present) analytics
      in
      let completed =
        match outcome with Completed _ -> true | _ -> false
      in
      (match transcript with
       | Some (cursor, reviewer_version, source)
         when completed
              || (admitted <> None && turn_completed
                  && disposition = Reusable) ->
           host.svh_record_transcript cursor reviewer_version source
             completed
       | Some _ | None -> ());
      Ok (outcome, disposition, admitted)

(* GuardianReviewSession::analytics: effort falls back to the
   model default; every identity field is Some. *)
let guardian_review_session_analytics ~thread_id ~kind ~review_model
    ~default_effort ~provider_id ~had_prior_context =
  let analytics = analytics_without_session () in
  analytics.an_guardian_thread_id <- Some thread_id;
  analytics.an_session_kind <- Some kind;
  analytics.an_guardian_model <- Some review_model.rm_model;
  analytics.an_reasoning_effort <-
    (match review_model.rm_reasoning_effort with
     | Some _ as effort -> effort
     | None -> default_effort);
  analytics.an_default_review_model_id <-
    Some review_model.rm_default_review_model_id;
  analytics.an_catalog_contains_auto_review <-
    Some review_model.rm_catalog_contains_auto_review;
  analytics.an_model_overridden <- Some review_model.rm_model_overridden;
  analytics.an_model_override <- review_model.rm_model_override;
  analytics.an_model_provider_id <- Some provider_id;
  analytics.an_had_prior_review_context <- Some had_prior_context;
  analytics

(* token_usage_baseline: total usage, or zero when unreported. *)
let token_usage_baseline ~total_token_usage =
  Option.value total_token_usage ~default:token_usage_zero

(* record_verdict_usage: only usage reported on the verdict
   thread since this attempt started; unreported end usage leaves
   analytics untouched. *)
let record_verdict_usage analytics ~start ~end_usage =
  match end_usage with
  | Some end_usage ->
      analytics.an_token_usage <- Some (token_usage_delta start end_usage)
  | None -> ()

(* ReviewerRuntime::submit_turn: resolve client input, then
   submit StartIfIdle. *)
let reviewer_runtime_submit_turn ~resolve_client_input ~submit_turn_input
    request =
  match resolve_client_input request with
  | Error _ as error -> error
  | Ok resolved -> submit_turn_input resolved "StartIfIdle"

let reviewer_runtime_next_event ~next_event = next_event ()

(* ReviewerRuntime::admit_context: node-repl evidence admission. *)
let reviewer_runtime_admit_context ~admit_node_repl_evidence event =
  admit_node_repl_evidence event

(* ReviewerRuntime::interrupt: submit Op::Interrupt. *)
let reviewer_runtime_interrupt ~submit_interrupt =
  match submit_interrupt () with
  | Ok _ -> Ok ()
  | Error _ as error -> error

(* ReviewerRuntime::retry_at: only advice for this turn counts. *)
let reviewer_runtime_retry_at ~advice turn_id =
  match advice with
  | Some (advice_turn_id, retry_at) when advice_turn_id = turn_id ->
      retry_at
  | Some _ | None -> None

(* ReviewerSession::context. *)
let reviewer_session_context reuse_key = reuse_key

(* ReviewerSession::snapshot: the conversation snapshot, if any. *)
let reviewer_session_snapshot ~conversation_snapshot = conversation_snapshot

(* GuardianReviewSession::rollout_path: materialize first; a
   resolution error warns and yields None. *)
let guardian_review_session_rollout_path ~ensure_materialized
    ~current_rollout_path ~warn =
  ensure_materialized "Standard";
  match current_rollout_path () with
  | Ok path -> path
  | Error error ->
      warn ("failed to resolve guardian trunk rollout path: " ^ error);
      None

(* ---- review_session_setup.rs ---- *)

type prepared_context = {
  pc_parent_id : string; pc_context : review_context;
  pc_config : spawn_config; pc_inference_present : bool;
  pc_context_policy : review_context_policy; pc_key : reuse_key;
  pc_parent_compaction : string option; mutable pc_reviewer_selection : reviewer_selection;
  pc_history_reset_cancelled : bool;
}

type prepare_context_host = {
  pch_history_reset : unit -> int * bool;
    (* reset version, reset token already cancelled *)
  pch_cancel_history_reset : unit -> unit; pch_context_policy : review_context_policy;
  pch_root_review_version :
    review_context_policy -> ((string * int) option, string) result;
  pch_parent_compaction : unit -> (string option, string) result;
  pch_inherited_instructions : unit -> session_instructions;
  pch_capture_project_instructions : review_context -> string option;
  pch_environment_ids : string list; pch_node_repl_policy_body : string option;
  pch_inference : unit -> (bool, string) result;
}

(* PreparedGuardianContext::prepare: a reset-version race cancels
   the reset token; root review version and parent compaction
   exist only for root-evidence reviewers (board-backed reviewers
   never inherit the agent's compaction summary as a fallback);
   the key stamps header model, root evidence/version, reset
   version and encrypted namespace; inference resolves last. *)
let prepared_guardian_context_prepare host ~parent_id ~context ~config
    ~reviewer_header_model ~history_reset_version ~history_version
    ~uses_root_evidence =
  let reset_version, reset_cancelled = host.pch_history_reset () in
  let reset_cancelled =
    if reset_version <> history_reset_version then begin
      host.pch_cancel_history_reset ();
      true
    end
    else reset_cancelled
  in
  let root_review_version =
    if uses_root_evidence then
      host.pch_root_review_version host.pch_context_policy
    else Ok None
  in
  match root_review_version with
  | Error _ as error -> error
  | Ok root_review_version ->
      (match host.pch_parent_compaction () with
       | Error _ as error -> error
       | Ok parent_compaction ->
           let parent_compaction =
             if uses_root_evidence then parent_compaction else None
           in
           let instructions = host.pch_inherited_instructions () in
           let project_snapshot =
             host.pch_capture_project_instructions context
           in
           let instructions =
             { instructions with si_project_snapshot = project_snapshot }
           in
           let key =
             reuse_key_from_spawn_config config instructions
               ~parent_history_version:history_version
               ~context_policy:host.pch_context_policy
           in
           let key =
             reuse_key_with_environments key host.pch_environment_ids
           in
           let key =
             reuse_key_with_node_repl_policy_eligibility key
               context.ctx_computer_use_review_required
           in
           let key =
             reuse_key_with_node_repl_policy key
               host.pch_node_repl_policy_body
           in
           (* A header change requires a new client even when the
              rendered prompt is identical. *)
           key.rk_reviewer_header_model <- reviewer_header_model;
           key.rk_root_evidence <- context.ctx_root_evidence;
           key.rk_root_review_version <- root_review_version;
           key.rk_parent_reset_version <- history_reset_version;
           key.rk_encrypted_namespace <- context.ctx_encrypted_namespace;
           (match host.pch_inference () with
            | Error _ as error -> error
            | Ok inference_present ->
                Ok
                  { pc_parent_id = parent_id; pc_context = context;
                    pc_config = config;
                    pc_inference_present = inference_present;
                    pc_context_policy = host.pch_context_policy;
                    pc_key = key;
                    pc_parent_compaction = parent_compaction;
                    pc_reviewer_selection = Reuse_if_available;
                    pc_history_reset_cancelled = reset_cancelled }))

(* matches_session_configuration: reviewer settings and the
   parent's history-reset version; root review version and parent
   history version are compared by callers separately, so they
   are borrowed from the previous key before comparing. *)
let prepared_matches_session_configuration prepared previous_key =
  let key = { prepared.pc_key with rk_features = prepared.pc_key.rk_features } in
  key.rk_root_review_version <- previous_key.rk_root_review_version;
  key.rk_parent_history_version <- previous_key.rk_parent_history_version;
  key = previous_key

(* can_share_session: agent mail keeps the recipient's country
   and workspaces; ready environments must match pairwise in
   order, ignoring reviewer-only permissions. *)
let prepared_can_share_session prepared previous_key
    ~current_request_country ~current_workspaces ~inherited_workspaces =
  prepared_matches_session_configuration prepared previous_key
  && current_request_country = prepared.pc_context.ctx_request_country
  && current_workspaces = inherited_workspaces

(* reuse_key: without a decryptable summary and outside
   thread-owned policy, the existing reviewer may hold the only
   remaining authorization, so its parent history version keys
   the reuse. *)
let prepared_reuse_key prepared previous_key =
  let key = { prepared.pc_key with rk_features = prepared.pc_key.rk_features } in
  (match previous_key with
   | Some previous
     when prepared.pc_context_policy <> Thread_owned
          && prepared.pc_parent_compaction = None ->
       key.rk_parent_history_version <- previous.rk_parent_history_version
   | Some _ | None -> ());
  key

type thread_options = {
  to_request_country : string option; to_prompt_cache_key : string;
  to_history_mode : string; to_internal_parent_thread_id : string;
  to_originator : string; to_inherited_instructions : session_instructions;
  to_initial_history : string; to_environments : string list;
  to_inherited_environments : bool; to_client_mcp_extensions : bool;
  to_skip_executor_capability_discovery : bool; to_quote_guardian_replies : bool;
  to_reviewer_inference : bool; to_inherit_websocket_settings : bool;
  to_reviewer_header_model : string option; to_config : spawn_config;
}

type thread_options_host = {
  toh_for_session :
    session_kind -> string option -> reviewer_selection ->
    string option -> string * string option;
    (* state identity, initial history *)
  toh_prompt_cache_key : string; toh_environment_selections : string list;
  toh_quotes_subagent_replies : bool; toh_reviewer_headers_model : string;
}

(* PreparedGuardianContext::thread_options: fork history moves
   into startup options (only reusable reviewers retain a
   rollback checkpoint); guardian tools use no executor
   inventory; inference presence swaps websocket inheritance for
   the reviewer inference extension; the header model overrides
   the computed reviewer headers. *)
let prepared_thread_options host prepared kind snapshot =
  let _state, initial_history =
    host.toh_for_session kind snapshot prepared.pc_reviewer_selection
      prepared.pc_parent_compaction
  in
  let header_model =
    match prepared.pc_key.rk_reviewer_header_model with
    | Some _ as model -> model
    | None -> Some host.toh_reviewer_headers_model
  in
  { to_request_country = prepared.pc_context.ctx_request_country;
    to_prompt_cache_key = host.toh_prompt_cache_key;
    to_history_mode = "Paginated";
    to_internal_parent_thread_id = prepared.pc_parent_id;
    to_originator = prepared.pc_context.ctx_originator;
    to_inherited_instructions =
      { si_user = prepared.pc_key.rk_user_instructions;
        si_thread = prepared.pc_key.rk_thread_instructions;
        si_project_snapshot = prepared.pc_key.rk_project_instructions };
    to_initial_history = Option.value initial_history ~default:"New";
    to_environments = host.toh_environment_selections;
    to_inherited_environments = true;
    to_client_mcp_extensions = true;
    to_skip_executor_capability_discovery = true;
    to_quote_guardian_replies = host.toh_quotes_subagent_replies;
    to_reviewer_inference = prepared.pc_inference_present;
    to_inherit_websocket_settings = not prepared.pc_inference_present;
    to_reviewer_header_model = header_model;
    to_config = prepared.pc_config }

type bind_thread_host = {
  bth_insert_encrypted_declaration : string -> unit; bth_shadow_session_present : bool;
  bth_install_guardian_parent : unit -> unit; bth_recorded_items_enabled : bool;
  bth_install_parent_observer : unit -> unit;
  bth_inherited_instructions : unit -> session_instructions; bth_history_version : int;
  bth_latest_checkpoint_matches_parent : bool; bth_emit_subagent_started : string -> unit;
    (* guardian reviewer name *)
}

(* PreparedGuardianContext::bind_thread: encrypted declaration
   installs for compaction replay; non-shadow sessions get the
   guardian parent weak ref and, when recorded items are on, the
   parent observer; state transcript version and fresh-checkpoint
   flag bind to the started history; inherited instructions
   replace the key's. *)
let prepared_bind_thread host prepared key ~fresh_parent_checkpoint =
  (match key.rk_encrypted_namespace with
   | Some (_, declaration) ->
       host.bth_insert_encrypted_declaration declaration
   | None -> ());
  if not host.bth_shadow_session_present then begin
    host.bth_install_guardian_parent ();
    if host.bth_recorded_items_enabled then
      host.bth_install_parent_observer ()
  end;
  let inherited = host.bth_inherited_instructions () in
  let fresh_parent_checkpoint =
    fresh_parent_checkpoint && host.bth_latest_checkpoint_matches_parent
  in
  key.rk_user_instructions <- inherited.si_user;
  key.rk_thread_instructions <- inherited.si_thread;
  host.bth_emit_subagent_started "guardian";
  ignore prepared;
  (key, host.bth_history_version, fresh_parent_checkpoint)

type prepared_review = {
  pr_context : prepared_context; pr_params : session_params;
  mutable pr_recovery_requested : bool;
}

let prepared_review_setup prepared = prepared.pr_context

let prepared_review_context prepared previous_key =
  prepared_reuse_key prepared.pr_context previous_key

let prepared_review_requires_fresh_session prepared =
  prepared.pr_context.pc_reviewer_selection = Fresh_parent_checkpoint

let prepared_review_deadline prepared = prepared.pr_params.sp_deadline_ms

let prepared_review_cancellation prepared =
  prepared.pr_params.sp_external_cancel

type prepared_run_host = {
  prh_take_fresh_parent_checkpoint : unit -> bool;
  prh_install_checkpoint_recovery : bool -> int -> unit;
  prh_remove_checkpoint_recovery : unit -> unit; prh_history_version : unit -> int;
  prh_run_review : session_kind -> session_result;
  prh_capture_checkpoint :
    unit -> (string * int) option;
  prh_invalidation : unit -> review_invalidation option;
  prh_commit_snapshot : string -> int -> unit; prh_record_failed_review : session_outcome -> unit;
}

(* PreparedReview::run, recovery-install stage: a prewarmed
   session can already be fresh; consume that before running,
   since even a failed review can leave new input in history.
   Checkpoint recovery arms only with a parent compaction. *)
let prepared_review_run_recovery_stage host prepared =
  let fresh = host.prh_take_fresh_parent_checkpoint () in
  if prepared.pr_context.pc_parent_compaction <> None then
    host.prh_install_checkpoint_recovery fresh (host.prh_history_version ())
  else host.prh_remove_checkpoint_recovery ()

(* PreparedReview::run, validation stage: all checkpoint capture
   precedes validation and no await follows a valid assessment
   before publication; a timeout invalidation keeps a recovered
   denial; stale authorization rolls back a reusable session,
   anything else discards.  Returns the result to publish, or
   None to continue to checkpoint commit. *)
let prepared_review_run_validation_stage host prepared result checkpoint =
  ignore checkpoint;
  let has_assessment = session_outcome_has_assessment result.sr_outcome in
  match prepared.pr_params.sp_authorization with
  | Some _ when has_assessment ->
      (match host.prh_invalidation () with
       | None -> None
       | Some invalidation ->
           if invalidation.inv_outcome = Timed_out
              && session_outcome_is_recovered_denial result.sr_outcome
           then begin
             result.sr_analytics.an_verdict_validated <- true;
             Some result
           end
           else begin
             result.sr_analytics.an_context_changed <-
               result.sr_analytics.an_context_changed
               || invalidation.inv_context_changed;
             let disposition =
               if invalidation.inv_outcome = Stale_authorization
                  && result.sr_disposition = Reusable
               then Rollback
               else Discard
             in
             Some
               { sr_outcome = invalidation.inv_outcome;
                 sr_disposition = disposition;
                 sr_analytics = result.sr_analytics }
           end)
  | Some _ | None -> None

(* PreparedReview::run: recovery flag forces Discard; the
   checkpoint captures only a reusable completed non-ephemeral
   result; verdict validation stamps analytics; failed-review
   recording is skipped only for a recovery-requested reuse
   attempt. *)
let prepared_review_run host prepared kind =
  prepared_review_run_recovery_stage host prepared;
  let result = host.prh_run_review kind in
  let recovery_requested = prepared.pr_recovery_requested in
  let result =
    if recovery_requested then
      { result with sr_disposition = Discard }
    else result
  in
  let checkpoint =
    if result.sr_disposition = Reusable
       && (match result.sr_outcome with Completed _ -> true | _ -> false)
       && kind <> Ephemeral_forked
    then host.prh_capture_checkpoint ()
    else None
  in
  match
    prepared_review_run_validation_stage host prepared result checkpoint
  with
  | Some result -> result
  | None ->
      if session_outcome_has_assessment result.sr_outcome then
        result.sr_analytics.an_verdict_validated <- true;
      (match checkpoint with
       | Some (items, history_version) ->
           host.prh_commit_snapshot items history_version
       | None -> ());
      if prepared.pr_context.pc_reviewer_selection
         = Fresh_parent_checkpoint
         || not recovery_requested
      then host.prh_record_failed_review result.sr_outcome;
      result

type run_session_host = {
  rsh_context_mode : string;
  rsh_prepare_review :
    session_params -> (prepared_review, string) result;
  rsh_pool_review :
    prepared_review -> session_outcome * analytics;
}

(* run_guardian_review_session: one recovery restart only, under
   the original deadline, as a fresh parent checkpoint; the
   second analytics OR-merge context-changed and truncation from
   the first; the captured context mode stamps even on failure. *)
let run_guardian_review_session host params =
  let outcome, analytics =
    match host.rsh_prepare_review params with
    | Error error ->
        (Prompt_build_failed error, analytics_without_session ())
    | Ok prepared ->
        let first = host.rsh_pool_review prepared in
        if prepared.pr_recovery_requested then begin
          prepared.pr_context.pc_reviewer_selection <-
            Fresh_parent_checkpoint;
          prepared.pr_recovery_requested <- false;
          let outcome, analytics = host.rsh_pool_review prepared in
          let _first_outcome, first_analytics = first in
          analytics.an_context_changed <-
            analytics.an_context_changed
            || first_analytics.an_context_changed;
          analytics.an_reviewed_action_truncated <-
            analytics.an_reviewed_action_truncated
            || first_analytics.an_reviewed_action_truncated;
          (outcome, analytics)
        end
        else first
  in
  analytics.an_guardian_context_mode <- Some host.rsh_context_mode;
  (outcome, analytics)

(* prepare_review: root evidence always used on the live path. *)
let prepare_review ~prepare_context params =
  match prepare_context params true with
  | Error _ as error -> error
  | Ok context ->
      Ok { pr_context = context; pr_params = params;
           pr_recovery_requested = false }

(* prepare_prewarm: root evidence only for conversation-history
   retrieval; config resolves before history clones. *)
let prepare_prewarm ~session_config ~clone_history_version
    ~prepare_context retrieval =
  let uses_root_evidence =
    match retrieval with Conversation_history -> true | _ -> false
  in
  match session_config retrieval with
  | Error _ as error -> error
  | Ok config ->
      let history_version = clone_history_version () in
      prepare_context config history_version uses_root_evidence

(* prepare_review_prewarm: a startup prewarm turn under the
   initial submit id; the caller owns scheduling and the pool. *)
let prepare_review_prewarm ~new_startup_prewarm_turn ~prepare_prewarm
    retrieval =
  let turn = new_startup_prewarm_turn "" (* INITIAL_SUBMIT_ID *) in
  prepare_prewarm turn retrieval
