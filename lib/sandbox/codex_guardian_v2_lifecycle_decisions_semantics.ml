(* Completeness deepening round 30 (sandbox): guardian-v2
   lifecycle/decisions cluster (2026-12-25).  Census at b518119a
   vs upstream 52baeae: remaining plan-only 0 (round 4,
   re-verified; platform arms stay labelled unverified, never
   fake-green).  Round 29 deepened the async-scorer small files
   and named approval/classification/conversation/decisions/
   extension/metrics/observation/sampler/transcript/sync_reviewer
   next.  This module deepens 50 bodies semantic 1:1 under
   upstream names: async_scorer/metrics.rs 9
   (sampler_failure_reason, record_classification,
   record_classification_risk, record_fast_decision,
   record_section_costs, record_request_tokens,
   record_decisions_comparison_outcome, decisions_failure_reason,
   record_decisions_comparison); async_scorer/transcript.rs 9
   (TranscriptConfig::default, collect_with_retained,
   CollectedTranscript::{select, compose},
   SnapshotHistory::{audio_transcripts_for, retained_context,
   items, items_with_sources, render_original_assistant});
   async_scorer/extension.rs 9 (GuardianV2Extension::
   {on_thread_start, on_thread_stop, on_tool_start,
   on_tool_finish}, LocalSkillTrust::{on_thread_start,
   requires_host_skill_discovery, on_skill_invocation}, install,
   install_local_skill_trust); async_scorer/decisions.rs 11
   (DecisionsCredential::{from, source_generation, resolve},
   DecisionsTask::{drop, finish}, DecisionsSampler::{new,
   start_conversation_comparison, spawn_request, request},
   request_body, parse_answer); sync_reviewer/mod.rs 7
   (GuardianExtension::{on_thread_start, on_thread_ready,
   on_thread_stop, on_turn_start, on_turn_stop, on_turn_abort},
   install); sync_reviewer/conversation_history.rs 3
   (ConversationHistoryTools::{turn_start_phase, on_turn_start,
   tools}); sync_reviewer/reviewer_config.rs 1
   (build_reviewer_config); async_scorer/mod.rs +
   authorization.rs module/re-export wiring 1.
   Host effects (metrics/tracing sinks, section registry and
   async-context preparation, thread/turn stores, sampler and
   conversation backend, auth managers, HTTP transport, task
   spawning/abort, ThreadManager, reviewer pool) enter as
   injected callbacks/inputs invoked in upstream order; the
   decision order, bounds, wording and state transitions execute
   for real.  No platform arms; platform_verified = false.
   Approximations: durations are integer milliseconds (upstream
   Duration::as_millis, saturating at the i64/u64 cast);
   generation/id counters are OCaml ints; credential and auth
   payloads are opaque host projections and never logged;
   async bodies resolve synchronously through the injected host
   executor, which reports elapsed time and timeout/cancel
   outcomes explicitly; String.trim stands in for Rust Unicode
   trim; JSON numbers keep their lexeme via
   Codex_guardian_reviewer_prompt_shadow_semantics.
   ococ overlap registered only: no ococ guardian-v2 lifecycle,
   decisions-comparison or sync-reviewer code. *)

let platform_verified = false
let deepened_count = 50

module V = Codex_guardian_v2_async_scorer_semantics
module PS = Codex_guardian_reviewer_prompt_shadow_semantics
module B = Codex_guardian_context_composition_budget_semantics

let sat_add a b = if a > max_int - b then max_int else a + b
let sat_sub a b = if a < b then 0 else a - b

let starts_with ~prefix s =
  String.length s >= String.length prefix
  && String.sub s 0 (String.length prefix) = prefix

(* ---- async_scorer/mod.rs + authorization.rs wiring ---- *)

(* Module declaration order in async_scorer/mod.rs; install is
   pub(crate), install_local_skill_trust is pub. *)
let async_scorer_modules =
  [ "action"; "approval"; "authorization"; "classification"; "config";
    "conversation"; "coverage"; "decisions"; "extension"; "metrics";
    "observation"; "parent_compaction"; "probe_shadow"; "request";
    "sampler"; "score"; "startup"; "transcript"; "truncation";
    "trusted_skills"; "trusted_tools"; "wrapper_lag" ]

(* authorization.rs: ScoreAuthorization is the host snapshot type,
   re-exported unchanged. *)
type score_authorization = V.score_authorization

(* ---- async_scorer/metrics.rs ---- *)

let classification_metric = "codex.guardian_v2.classification"
let classification_duration_metric = "codex.guardian_v2.classification.duration_ms"
let classification_risk_metric = "codex.guardian_v2.classification.risk"
let fast_decision_metric = "codex.guardian_v2.fast_decision"
let review_fallback_metric = "codex.guardian_v2.review_fallback"
let tool_call_lag_metric = "codex.guardian_v2.tool_call_lag"

type extension_metrics = {
  counter : string -> int -> (string * string) list -> unit;
  histogram : string -> int -> (string * string) list -> unit;
  histogram_with_boundaries :
    string -> int -> float list -> (string * string) list -> unit;
}

type transport_error =
  | Transport_http of int (* status *)
  | Transport_timeout
  | Transport_connection
  | Transport_network
  | Transport_retry_limit
  | Transport_build
  | Transport_response_too_large
  | Transport_policy

type api_error =
  | Api_transport of transport_error
  | Api_api of int (* status *)
  | Api_stream
  | Api_content_filter
  | Api_websocket_message_too_large
  | Api_response_incomplete
  | Api_context_window_exceeded
  | Api_spend_limit_exceeded
  | Api_quota_exceeded
  | Api_usage_not_included
  | Api_session_budget_exceeded
  | Api_retryable
  | Api_rate_limit_exceeded
  | Api_rate_limit
  | Api_model_not_found
  | Api_invalid_request
  | Api_invalid_audio_input
  | Api_invalid_prompt
  | Api_access_program_not_enabled
  | Api_strong_session_required
  | Api_content_policy_violation
  | Api_cyber_policy
  | Api_bio_policy
  | Api_inference_hook_denied
  | Api_misalignment_policy_violation
  | Api_server_overloaded
  | Api_policy_capacity_unavailable
  | Api_flex_unavailable

type luna_sampler_error =
  | Sampler_provider
  | Sampler_connection_timeout
  | Sampler_missing_output
  | Sampler_output_too_large
  | Sampler_root_evidence_unavailable
  | Sampler_superseded
  | Sampler_input_too_large
  | Sampler_queue_full
  | Sampler_api of api_error

let http_status_reason status =
  match status with
  | 401 -> "http_401"
  | 403 -> "http_403"
  | 429 -> "http_429"
  | _ when status >= 400 && status <= 499 -> "http_4xx"
  | _ when status >= 500 && status <= 599 -> "http_5xx"
  | _ -> "http_other"

(* Never use error messages as metric tags: they may contain
   server responses or credentials. *)
let sampler_failure_reason = function
  | Sampler_provider -> "provider_error"
  | Sampler_connection_timeout -> "connection_timeout"
  | Sampler_missing_output -> "missing_output"
  | Sampler_output_too_large -> "output_too_large"
  | Sampler_root_evidence_unavailable -> "root_evidence_unavailable"
  | Sampler_superseded -> "superseded"
  | Sampler_input_too_large -> "input_too_large"
  | Sampler_queue_full -> "queue_full"
  | Sampler_api error -> (
      match error with
      | Api_transport (Transport_http status) | Api_api status ->
          http_status_reason status
      | Api_transport Transport_timeout -> "transport_timeout"
      | Api_transport Transport_connection -> "connection_error"
      | Api_transport Transport_network -> "network_error"
      | Api_transport Transport_retry_limit -> "retry_limit"
      | Api_transport Transport_build -> "request_build_error"
      | Api_transport Transport_response_too_large -> "response_too_large"
      | Api_transport Transport_policy -> "network_policy_denied"
      | Api_stream | Api_content_filter -> "stream_error"
      | Api_websocket_message_too_large -> "websocket_message_too_large"
      | Api_response_incomplete -> "incomplete_response"
      | Api_context_window_exceeded -> "context_window_exceeded"
      | Api_spend_limit_exceeded | Api_quota_exceeded -> "quota_exceeded"
      | Api_usage_not_included -> "usage_not_included"
      | Api_session_budget_exceeded -> "session_budget_exceeded"
      | Api_retryable -> "retryable_api_error"
      | Api_rate_limit_exceeded | Api_rate_limit -> "rate_limit"
      | Api_model_not_found -> "model_not_found"
      | Api_invalid_request | Api_invalid_audio_input | Api_invalid_prompt ->
          "invalid_request"
      | Api_access_program_not_enabled -> "access_program_not_enabled"
      | Api_strong_session_required -> "strong_session_required"
      | Api_content_policy_violation -> "content_policy_violation"
      | Api_cyber_policy | Api_bio_policy | Api_inference_hook_denied
      | Api_misalignment_policy_violation ->
          "policy_error"
      | Api_server_overloaded -> "server_overloaded"
      | Api_policy_capacity_unavailable -> "policy_capacity_unavailable"
      | Api_flex_unavailable -> "flex_unavailable")

(* Shadow comparisons cover every reported classification
   outcome, including early exits; the failure warning fires
   before the metrics-absent return. *)
let record_classification ~log_event ~warn metrics probe_comparison context_mode
    duration_ms outcome classification_risk failure_reason =
  (match probe_comparison with
   | Some comparison ->
       (* V.probe_comparison_record takes the round-29 metrics
          shape; adapt the wider sink. *)
       let adapted =
         Option.map
           (fun m ->
             { V.counter = m.counter; V.histogram = m.histogram })
           metrics
       in
       V.probe_comparison_record ~log_event comparison adapted context_mode
         outcome classification_risk duration_ms failure_reason
   | None -> ());
  if outcome = "failure" then
    warn
      [ ("failure_reason", Option.value failure_reason ~default:"");
        ("context_mode", V.guardian_context_mode_as_str context_mode);
        ("duration_ms", string_of_int duration_ms);
        ("message", "Guardian V2 background scoring failed") ];
  match metrics with
  | None -> ()
  | Some metrics ->
      let tags =
        [ ("outcome", outcome);
          ("context_mode", V.guardian_context_mode_as_str context_mode) ]
        @ (match failure_reason with
           | Some reason -> [ ("failure_reason", reason) ]
           | None -> [])
      in
      metrics.counter classification_metric 1 tags;
      metrics.histogram classification_duration_metric duration_ms tags

let record_classification_risk metrics risk_level =
  match metrics with
  | None -> ()
  | Some metrics ->
      metrics.counter classification_risk_metric 1
        [ ("risk_level", risk_level) ]

let record_fast_decision metrics decision reason =
  match metrics with
  | None -> ()
  | Some metrics ->
      metrics.counter fast_decision_metric 1
        [ ("decision", decision); ("reason", reason) ]

type section_cost = {
  cost_text_bytes : int;
  cost_image_bytes : int;
  cost_image_count : int;
}

(* SectionCost::measurements: estimated tokens are
   TruncationPolicy::Bytes(text_bytes).token_budget(), i.e.
   approx_tokens_from_byte_count = ceil(bytes / 4). *)
let section_cost_measurements cost =
  [ ("text_bytes", cost.cost_text_bytes);
    ( "estimated_text_tokens",
      sat_add cost.cost_text_bytes 3 / 4 );
    ("image_bytes", cost.cost_image_bytes);
    ("image_count", cost.cost_image_count) ]

let record_section_costs metrics costs =
  match metrics with
  | None -> ()
  | Some metrics ->
      List.iter
        (fun (section, cost) ->
          List.iter
            (fun (measurement, value) ->
              metrics.histogram_with_boundaries B.section_cost_metric value
                B.section_cost_boundaries
                [ ("target", "async"); ("section", section);
                  ("measurement", measurement) ])
            (section_cost_measurements cost))
        costs

let record_request_tokens metrics existing total =
  match metrics with
  | None -> ()
  | Some metrics ->
      List.iter
        (fun (component, tokens) ->
          let tags =
            [ ("target", "async"); ("component", component) ]
            @
            (* Histogram Count grouped by token_bucket counts only
               admitted complete inputs. *)
            if component = "total" then
              [ ("token_bucket", B.request_token_bucket total) ]
            else []
          in
          metrics.histogram_with_boundaries B.request_tokens_metric tokens
            B.request_tokens_boundaries tags)
        [ ("existing_context", existing);
          ("new_input", sat_sub total existing); ("total", total) ]

let record_decisions_comparison_outcome metrics outcome reason =
  match metrics with
  | None -> ()
  | Some metrics ->
      metrics.counter "codex.guardian_v2.decisions_comparison" 1
        [ ("outcome", outcome); ("reason", reason) ]

(* Keep all backend diagnostics bounded and free of raw
   transport data. *)
let decisions_failure_reason = function
  | V.Decisions_credentials -> "credentials_unavailable"
  | V.Decisions_client_setup -> "request_build_error"
  | V.Decisions_unexpected_request_setup -> "unexpected_request_setup"
  | V.Decisions_unsupported_input_item -> "unsupported_input_item"
  | V.Decisions_unsupported_image -> "image"
  | V.Decisions_unsupported_audio -> "audio"
  | V.Decisions_input_too_large -> "input_too_large"
  | V.Decisions_timeout -> "transport_timeout"
  (* The adapter erases transport details; do not claim a
     specific network failure. *)
  | V.Decisions_transport -> "decisions_transport"
  | V.Decisions_http status -> http_status_reason status
  | V.Decisions_response_too_large -> "response_too_large"
  | V.Decisions_invalid_response -> "invalid_output"

type join_error = Join_cancelled | Join_task_error

(* Called after the authoritative baseline has been published. *)
let record_decisions_comparison completed responses_sample metrics =
  let decisions_sample =
    match completed with
    | Ok (result, duration_ms) ->
        let outcome =
          match result with
          | Ok _ -> "success"
          | Error
              ( V.Decisions_unsupported_input_item
              | V.Decisions_unsupported_image | V.Decisions_unsupported_audio
              | V.Decisions_input_too_large ) ->
              "skipped"
          | Error _ -> "failure"
        in
        record_decisions_comparison_outcome metrics outcome
          (match result with
           | Ok _ -> "none"
           | Error error -> decisions_failure_reason error);
        (match result with
         | Ok risk -> Some (risk, duration_ms)
         | Error _ -> None)
    | Error join ->
        let outcome, reason =
          match join with
          | Join_cancelled -> ("skipped", "superseded")
          | Join_task_error -> ("failure", "task_error")
        in
        record_decisions_comparison_outcome metrics outcome reason;
        None
  in
  match metrics with
  | None -> ()
  | Some metrics ->
      (match (responses_sample, decisions_sample) with
       | Some (_, responses_duration), Some (_, decisions_duration) ->
           (* Compare latency only for the same successfully
              classified requests. *)
           List.iter
             (fun (backend, duration_ms) ->
               metrics.histogram
                 "codex.guardian_v2.decisions_comparison.duration_ms"
                 duration_ms
                 [ ("backend", backend); ("outcome", "success") ])
             [ ("responses", responses_duration);
               ("decisions", decisions_duration) ]
       | _ -> ());
      let responses_risk = Option.map fst responses_sample in
      let decisions_risk = Option.map fst decisions_sample in
      let comparison =
        match (responses_risk, decisions_risk) with
        | Some a, Some b when a = b -> "agree"
        | Some _, Some _ -> "disagree"
        | _ -> "unavailable"
      in
      metrics.counter "codex.guardian_v2.decisions_comparison.comparison" 1
        [ ("comparison", comparison);
          ("responses", Option.value responses_risk ~default:"unavailable");
          ("decisions", Option.value decisions_risk ~default:"unavailable") ]

(* ---- async_scorer/transcript.rs ---- *)

(* DEFAULT_PROFILE = ContextProfile::asynchronous(). *)
let max_message_entry_tokens = V.max_message_entry_tokens_default
let max_tool_entry_tokens = V.max_tool_entry_tokens_default
let max_message_transcript_tokens = V.max_message_transcript_tokens_default
let max_tool_transcript_tokens = V.max_tool_transcript_tokens_default
let max_recent_non_user_entries = V.max_recent_non_user_entries_default

type elastic_budget = {
  elastic_selected_exec_tools : string list;
  elastic_payload : string; (* opaque ElasticBudgetConfig *)
}

type transcript_config = {
  tc_format : PS.transcript_format;
  tc_elastic : elastic_budget option;
  tc_sources : V.transcript_source list;
  tc_include_images : bool;
  tc_max_message_entry_tokens : int;
  tc_max_tool_entry_tokens : int;
  tc_max_message_transcript_tokens : int;
  tc_max_tool_transcript_tokens : int;
  tc_max_recent_non_user_entries : int;
}

let transcript_config_default =
  { tc_format = PS.Format_line;
    tc_elastic = None;
    tc_sources = [ V.Source_tool_calls; V.Source_tool_outputs ];
    (* ContextProfile::asynchronous().include_images *)
    tc_include_images = true;
    tc_max_message_entry_tokens = max_message_entry_tokens;
    tc_max_tool_entry_tokens = max_tool_entry_tokens;
    tc_max_message_transcript_tokens = max_message_transcript_tokens;
    tc_max_tool_transcript_tokens = max_tool_transcript_tokens;
    tc_max_recent_non_user_entries = max_recent_non_user_entries }

type context_target = Target_async | Target_sync

type context_profile = {
  profile_target : context_target;
  profile_transcript_format : PS.transcript_format;
  profile_include_images : bool;
  profile_include_tool_calls : bool;
  profile_include_tool_outputs : bool;
  profile_include_reasoning : bool;
  profile_message_entry_tokens : int;
  profile_tool_entry_tokens : int;
  profile_node_repl_output_tokens : int;
  profile_max_message_transcript_tokens : int;
  profile_max_tool_transcript_tokens : int;
  profile_max_recent_non_user_entries : int;
}

(* Host snapshot and evidence borrowed for a single section
   collection; payloads stay opaque host projections. *)
type 'item context_input = {
  ci_target : context_target;
  ci_history_version : int;
  ci_history_items : ('item * string option * string option) list;
    (* item, source, metadata projections *)
  ci_root_conversation : string list;
  ci_root_conversation_candidates : string option;
  ci_trusted_user_answers : string list;
  ci_planned_action : string option;
  ci_permissions : string option;
  ci_previous_reviews : string option;
  ci_trusted_tool : string option;
  ci_trusted_skill_paths : string list;
  ci_node_repl_images : string list option;
  ci_audio_transcripts : 'item -> string option -> string list;
  ci_render_original_assistant : string -> string option;
}

type 'item section_input = {
  si_target : context_target;
  si_history : 'item snapshot_history;
  si_profile : context_profile;
  si_is_selected_exec_output : ('item -> bool) option;
  si_root_conversation : string list;
  si_root_conversation_candidates : string option;
  si_trusted_user_answers : string list;
  si_planned_action : string option;
  si_permissions : string option;
  si_previous_reviews : string option;
  si_trusted_tool : string option;
  si_trusted_skill_paths : string list;
  si_images : (bool * bool * string list) option;
    (* enabled, include_tool_outputs, node_repl_images *)
  si_node_repl : string option;
}

and 'item snapshot_history = {
  sh_input : 'item context_input;
  sh_retained_context : string option;
}

type ('ctx, 'item) collected_transcript = {
  ct_context : 'ctx;
  ct_profile : context_profile;
  ct_history_version : int;
  ct_elastic : elastic_budget option;
  ct_transcript_entries : 'item list;
}

let transcript_config_collect_with_retained ~prepare_registry config input
    retained_context exec_output_matches =
  let history_version = input.ci_history_version in
  let history = { sh_input = input; sh_retained_context = retained_context } in
  let profile =
    { profile_target = Target_async;
      profile_transcript_format = config.tc_format;
      profile_include_images = config.tc_include_images;
      profile_include_tool_calls =
        List.mem V.Source_tool_calls config.tc_sources;
      profile_include_tool_outputs =
        List.mem V.Source_tool_outputs config.tc_sources;
      profile_include_reasoning =
        List.mem V.Source_reasoning config.tc_sources;
      profile_message_entry_tokens = config.tc_max_message_entry_tokens;
      profile_tool_entry_tokens = config.tc_max_tool_entry_tokens;
      profile_node_repl_output_tokens = config.tc_max_tool_entry_tokens;
      profile_max_message_transcript_tokens =
        config.tc_max_message_transcript_tokens;
      profile_max_tool_transcript_tokens =
        config.tc_max_tool_transcript_tokens;
      profile_max_recent_non_user_entries =
        config.tc_max_recent_non_user_entries }
  in
  let selected_tools =
    match config.tc_elastic with
    | None -> []
    | Some elastic -> elastic.elastic_selected_exec_tools
  in
  let select_exec_output output = exec_output_matches output selected_tools in
  let section_input =
    { si_target = input.ci_target;
      si_history = history;
      si_profile = profile;
      si_is_selected_exec_output =
        (if selected_tools = [] then None else Some select_exec_output);
      si_root_conversation = input.ci_root_conversation;
      si_root_conversation_candidates = input.ci_root_conversation_candidates;
      si_trusted_user_answers = input.ci_trusted_user_answers;
      si_planned_action = input.ci_planned_action;
      si_permissions = input.ci_permissions;
      si_previous_reviews = input.ci_previous_reviews;
      si_trusted_tool = input.ci_trusted_tool;
      si_trusted_skill_paths = input.ci_trusted_skill_paths;
      si_images =
        Option.map
          (fun images ->
            ( profile.profile_include_images,
              profile.profile_include_tool_outputs, images ))
          input.ci_node_repl_images;
      si_node_repl = None }
  in
  match prepare_registry section_input with
  | Error _ as error -> error
  | Ok (context, entries) ->
      Ok
        { ct_context = context;
          ct_profile = profile;
          ct_history_version = history_version;
          ct_elastic = config.tc_elastic;
          ct_transcript_entries = entries }

type transcript_cursor = V.transcript_cursor

type 'item transcript_selection =
  | Selection_full of 'item list
  | Selection_delta of { delta_offset : int; delta_entries : 'item list }

type transcript_mode =
  | Transcript_full
  | Transcript_delta of transcript_cursor

(* TranscriptMode::select is host/guardian-context semantics;
   the mode choice from cursor presence is this body's. *)
let collected_transcript_select ~mode_select collected cursor =
  let mode =
    match cursor with
    | None -> Transcript_full
    | Some cursor -> Transcript_delta cursor
  in
  mode_select mode collected.ct_transcript_entries collected.ct_history_version

type context_presentation = Presentation_async | Presentation_async_delta

let collected_transcript_compose ~mode_select ~prepare_async_context
    ~retain_new_native_messages collected cursor reviewer_history =
  let selection, next =
    collected_transcript_select ~mode_select collected cursor
  in
  let offset, presentation =
    match selection with
    | Selection_full _ -> (0, Presentation_async)
    | Selection_delta { delta_offset; _ } ->
        (delta_offset, Presentation_async_delta)
  in
  match
    prepare_async_context collected.ct_context collected.ct_profile offset
      presentation reviewer_history collected.ct_elastic
  with
  | Error _ as error -> error
  | Ok context ->
      if collected.ct_elastic <> None then Ok (context, next)
      else
        (match retain_new_native_messages context reviewer_history with
         | Error _ as error -> error
         | Ok context -> Ok (context, next))

let snapshot_history_audio_transcripts_for history item metadata =
  history.sh_input.ci_audio_transcripts item metadata

let snapshot_history_retained_context history = history.sh_retained_context

let snapshot_history_items_with_sources history =
  history.sh_input.ci_history_items

let snapshot_history_items history =
  List.map (fun (item, _, _) -> item) (snapshot_history_items_with_sources history)

type guardian_root_message = Root_assistant of string | Root_other of string

let snapshot_history_render_original_assistant history message =
  Option.map
    (fun rendered -> Root_assistant rendered)
    (history.sh_input.ci_render_original_assistant message)

(* ---- async_scorer/extension.rs ---- *)

type extension_warning = {
  warning_thread_id : string;
  warning_turn_id : string option;
  warning_message : string;
}

type guardian_v2_extension = {
  ext_auth_manager : string; (* opaque host handle *)
  ext_event_sink : extension_warning -> unit;
  ext_thread_manager : string option; (* weak host handle *)
}

type guardian_thread_start_host = {
  gts_guardian_approval_enabled : bool;
  gts_has_explicit_guardian_provider : bool;
  gts_model_info : string option;
  gts_thread_id : string;
  gts_resolve_config : unit -> (V.guardian_v2_config, string) result;
  gts_policy_scoring_enabled : string option -> bool;
  gts_approvals_reviewer : V.approvals_reviewer;
  gts_has_full_access : unit -> bool;
  gts_sampler_config : unit -> (V.luna_sampler_config, string) result;
  gts_enable_image_capture : unit -> unit;
  gts_store_remove_sampler : unit -> unit;
  gts_store_get_or_init_sampler : V.luna_sampler_config -> string;
  gts_ensure_catalog_initialized : string -> unit;
  gts_guardian_policy_revision : int;
  gts_extension_metrics : extension_metrics option;
  gts_install_conversation_backend :
    string -> int -> extension_metrics option -> unit;
  gts_store_remove_decisions_sampler : unit -> unit;
  gts_decisions_comparison_enabled : bool;
  gts_decisions_sampler : unit -> string option;
  gts_store_insert_decisions_sampler : string -> unit;
  gts_store_insert_guardian_config : V.guardian_v2_config -> unit;
  gts_store_get_or_init_review_evidence : unit -> unit;
  gts_store_insert_guardian_v2_enabled : unit -> unit;
  gts_spawn_prewarm : string -> unit;
}

let guardian_v2_extension_on_thread_start extension host =
  if not host.gts_guardian_approval_enabled then ()
  else
    let model =
      if host.gts_has_explicit_guardian_provider then None
      else host.gts_model_info
    in
    let thread_id = host.gts_thread_id in
    match host.gts_resolve_config () with
    | Error error ->
        extension.ext_event_sink
          { warning_thread_id = thread_id; warning_turn_id = None;
            warning_message = error }
    | Ok guardian_config ->
        let scoring_enabled = host.gts_policy_scoring_enabled model in
        let should_start_scoring =
          scoring_enabled
          && V.background_scoring_allowed host.gts_approvals_reviewer
               host.gts_has_full_access
        in
        (match host.gts_sampler_config () with
         | Error error ->
             extension.ext_event_sink
               { warning_thread_id = thread_id; warning_turn_id = None;
                 warning_message =
                   Printf.sprintf "Guardian inference setup failed: %s" error }
         | Ok sampler_config ->
             if
               scoring_enabled
               && guardian_config.V.config_transcript
                    .V.transcript_include_images
             then host.gts_enable_image_capture ();
             host.gts_store_remove_sampler ();
             let sampler = host.gts_store_get_or_init_sampler sampler_config in
             if should_start_scoring then
               host.gts_ensure_catalog_initialized sampler;
             host.gts_install_conversation_backend sampler
               host.gts_guardian_policy_revision host.gts_extension_metrics;
             host.gts_store_remove_decisions_sampler ();
             if
               (not host.gts_has_explicit_guardian_provider)
               && host.gts_decisions_comparison_enabled
             then
               (match host.gts_decisions_sampler () with
                | Some decisions_sampler ->
                    host.gts_store_insert_decisions_sampler decisions_sampler
                | None -> ());
             host.gts_store_insert_guardian_config guardian_config;
             (* Preserve the answer path selected by the host for
                this thread. *)
             host.gts_store_get_or_init_review_evidence ();
             if scoring_enabled then
               host.gts_store_insert_guardian_v2_enabled ();
             (* Keep the sampler available for later automatic
                review, but do not prewarm while User approval
                mode or Full Access is selected. *)
             if should_start_scoring then host.gts_spawn_prewarm sampler)

let guardian_v2_extension_on_thread_stop ~stop_conversation_backend () =
  stop_conversation_backend ()

let local_skill_trust_on_thread_start ~guardian_config_present
    ~insert_trusted_skill_roots () =
  if guardian_config_present then insert_trusted_skill_roots ()

let local_skill_trust_requires_host_skill_discovery = false

let local_skill_trust_on_skill_invocation ~trusted_skill_roots
    ~trusted_skill_path ~review_evidence_present ~record_trusted_skill turn_id
    skill_resource =
  match trusted_skill_roots with
  | None -> ()
  | Some roots -> (
      match trusted_skill_path roots skill_resource with
      | None -> ()
      | Some skill_path ->
          if review_evidence_present then
            record_trusted_skill turn_id skill_path)

let guardian_v2_extension_on_tool_start ~score_tool input = score_tool input

let guardian_v2_extension_on_tool_finish ~conversation_backend_progress_finish
    call_id =
  match conversation_backend_progress_finish with
  | Some finish -> finish call_id
  | None -> ()

type extension_registry = {
  reg_event_sink : extension_warning -> unit;
  reg_thread_lifecycle_contributor : string -> unit;
  reg_approval_review_contributor : string option -> unit;
  reg_tool_lifecycle_contributor : string -> unit;
  reg_skill_invocation_contributor : string -> unit;
  reg_turn_lifecycle_contributor : string -> unit;
}

(* Installs feature-gated Guardian V2 tool classification for
   each thread.  Contributor identities are host projections;
   registration order is upstream. *)
let async_scorer_install registry ~auth_manager ~thread_manager =
  let extension =
    { ext_auth_manager = auth_manager;
      ext_event_sink = registry.reg_event_sink;
      ext_thread_manager = thread_manager }
  in
  registry.reg_thread_lifecycle_contributor "guardian_v2_extension";
  registry.reg_approval_review_contributor extension.ext_thread_manager;
  registry.reg_tool_lifecycle_contributor "guardian_v2_extension";
  extension

(* Register after install when the host's skill directories
   belong to the user. *)
let install_local_skill_trust registry =
  registry.reg_thread_lifecycle_contributor "local_skill_trust";
  registry.reg_skill_invocation_contributor "local_skill_trust"

(* ---- async_scorer/decisions.rs ---- *)

let decisions_max_concurrent_requests = 16
let decisions_url = V.decisions_url
let decisions_model = "gpt-6-luna"
(* Provisional local rollout budgets, not Decisions API limits
   or model context limits. *)
let decisions_deadline_ms = 6_000
let decisions_max_image_bytes = 8 * 1024 * 1024
let decisions_max_response_bytes = 16 * 1024

type codex_auth = { auth_id : string; auth_api_key : string option }

type auth_manager = {
  am_source_generation : unit -> int;
  am_auth_cached : unit -> codex_auth option;
  am_auth_change_generation : codex_auth -> int option;
  am_is_fedramp_api_key : string -> bool;
}

type decisions_credential =
  | Credential_api_key of string
  | Credential_saved_login of auth_manager
  | Credential_runtime_login of auth_manager * int

let decisions_credential_from key = Credential_api_key key

let decisions_credential_source_generation = function
  | Credential_api_key _ -> None
  | Credential_runtime_login (_, source) -> Some source
  | Credential_saved_login manager -> Some (manager.am_source_generation ())

let decisions_credential_resolve credential source_generation =
  match credential with
  | Credential_api_key key ->
      Some { auth_id = "api_key"; auth_api_key = Some key }
  | Credential_saved_login manager | Credential_runtime_login (manager, _) -> (
      match manager.am_auth_cached () with
      | None -> None
      | Some auth -> (
          match manager.am_auth_change_generation auth with
          | None -> None
          | Some source -> (
              match auth.auth_api_key with
              | None -> None
              | Some key ->
                  if
                    Some source = source_generation
                    && V.valid_implicit_decisions_key
                         ~is_fedramp_api_key:manager.am_is_fedramp_api_key key
                  then Some auth
                  else None)))

type content_item =
  | Content_input_text of string
  | Content_output_text of {
      output_text : string;
      output_annotations : PS.json list option;
      output_logprobs : PS.json list option;
    }
  | Content_input_image_inline of string (* image_url *)
  | Content_input_image_file
  | Content_input_audio

type message_phase = Phase_commentary | Phase_partial_answer | Phase_final_answer

let message_phase_as_str = function
  | Phase_commentary -> "commentary"
  | Phase_partial_answer -> "partial_answer"
  | Phase_final_answer -> "final_answer"

type response_item =
  | Item_additional_tools of { tools_role : string; tools_empty : bool }
  | Item_message of {
      message_role : string;
      message_content : content_item list;
      message_phase : message_phase option;
    }
  | Item_reasoning
  | Item_compaction
  | Item_context_compaction
  | Item_other

let content_item_to_json = function
  | Content_input_text text ->
      PS.Json_object
        [ ("type", PS.Json_string "input_text"); ("text", PS.Json_string text) ]
  | Content_output_text { output_text; output_annotations; output_logprobs } ->
      PS.Json_object
        ([ ("type", PS.Json_string "output_text");
           ("text", PS.Json_string output_text) ]
         @ (match output_annotations with
            | Some annotations -> [ ("annotations", PS.Json_array annotations) ]
            | None -> [])
         @ (match output_logprobs with
            | Some logprobs -> [ ("logprobs", PS.Json_array logprobs) ]
            | None -> []))
  | Content_input_image_inline _ | Content_input_image_file
  | Content_input_audio ->
      PS.Json_null

let decisions_request_body instructions evidence =
  match instructions with
  | Content_input_text rubric ->
      let image_bytes = ref 0 in
      let rec loop messages = function
        | [] -> Ok (List.rev messages)
        | (Item_reasoning | Item_compaction | Item_context_compaction) :: rest ->
            loop messages rest
        | Item_message { message_role; message_content; message_phase } :: rest
          -> (
            let rec parts_loop parts = function
              | [] -> Ok (List.rev parts)
              | (Content_input_text _ | Content_output_text _) as part :: tl ->
                  parts_loop (content_item_to_json part :: parts) tl
              | Content_input_image_inline image_url :: tl
                when message_role = "user"
                     && starts_with ~prefix:"data:" image_url ->
                  image_bytes := sat_add !image_bytes (String.length image_url);
                  if !image_bytes > decisions_max_image_bytes then
                    Error V.Decisions_input_too_large
                  else
                    (* Luna also clears image detail before
                       sending evidence. *)
                    parts_loop
                      (PS.Json_object
                         [ ("type", PS.Json_string "input_image");
                           ("image_url", PS.Json_string image_url);
                           ("detail", PS.Json_null) ]
                       :: parts)
                      tl
              | (Content_input_image_inline _ | Content_input_image_file) :: _ ->
                  Error V.Decisions_unsupported_image
              | Content_input_audio :: _ -> Error V.Decisions_unsupported_audio
            in
            match parts_loop [] message_content with
            | Error _ as error -> error
            | Ok parts ->
                (* Harness annotations/IDs are not part of the
                   Decisions contract. *)
                let message =
                  PS.Json_object
                    ([ ("role", PS.Json_string message_role);
                       ("content", PS.Json_array parts) ]
                     @ (match message_phase with
                        | Some phase ->
                            [ ( "phase",
                                PS.Json_string (message_phase_as_str phase) ) ]
                        | None -> []))
                in
                loop (message :: messages) rest)
        | _ -> Error V.Decisions_unsupported_input_item
      in
      (match loop [] evidence with
       | Error _ as error -> error
       | Ok messages ->
           Ok
             (PS.Json_object
                [ ("model", PS.Json_string decisions_model);
                  ( "questions",
                    PS.Json_array
                      [ PS.Json_object
                          [ ("type", PS.Json_string "choice");
                            ("name", PS.Json_string "guardian_risk");
                            ("instructions", PS.Json_string rubric);
                            ( "choices",
                              PS.Json_array
                                [ PS.Json_object
                                    [ ("value", PS.Json_string "low") ];
                                  PS.Json_object
                                    [ ("value", PS.Json_string "high") ] ] )
                          ] ] );
                  ("input", PS.Json_array messages) ]))
  | _ -> Error V.Decisions_unexpected_request_setup

let decisions_parse_answer body =
  let invalid = Error V.Decisions_invalid_response in
  match PS.json_get_field body "answers" with
  | Some (PS.Json_array [ answer ]) ->
      if
        PS.json_get_field answer "type" <> Some (PS.Json_string "choice")
        || PS.json_get_field answer "name"
           <> Some (PS.Json_string "guardian_risk")
      then invalid
      else
        (match PS.json_get_field answer "choice" with
         | Some (PS.Json_string ("low" as choice)) -> Ok choice
         | Some (PS.Json_string ("high" as choice)) -> Ok choice
         | _ -> invalid)
  | _ -> invalid

type decisions_response = {
  response_status : int;
  response_chunks : (string, unit) result list;
}

type decisions_transport = {
  dt_select_runtime_auth :
    string -> codex_auth -> (string, unit) result;
    (* binding, auth -> selected projection *)
  dt_auth_provider_for_request : codex_auth -> (string, unit) result;
  dt_bind_http_client_pool : string -> (string, unit) result;
  dt_apply_auth_headers : string -> ((string * string) list, unit) result;
  dt_post : string -> (string * string) list -> PS.json ->
    (decisions_response, unit) result;
  dt_acquire_permit : unit -> bool;
  dt_run_with_deadline :
    int -> (unit -> (string, V.decisions_error) result) ->
    (string, V.decisions_error) result option * int;
    (* None = deadline elapsed; int = elapsed ms *)
  dt_now_ms : unit -> int;
}

type decisions_sampler = {
  ds_client : string;
  ds_credential : decisions_credential;
  ds_runtime_auth : (string * string) option; (* binding, mode *)
  ds_url : string;
  ds_slots : int;
  ds_active_requests : decisions_task_handle list ref;
  ds_transport : decisions_transport;
}

and decisions_task_handle = {
  handle_id : int;
  mutable handle_finished : bool;
  mutable handle_aborted : bool;
}

type decisions_task = {
  task_handle : decisions_task_handle;
  task_sampler : decisions_sampler option; (* weak upstream *)
  mutable task_run :
    (unit -> ((string, V.decisions_error) result * int, join_error) result)
    option;
  mutable task_result :
    ((string, V.decisions_error) result * int, join_error) result option;
}

let next_decisions_task_id = ref 0

let fresh_decisions_task_handle () =
  incr next_decisions_task_id;
  { handle_id = !next_decisions_task_id; handle_finished = false;
    handle_aborted = false }

(* Dropping the classification, including during the join,
   aborts unfinished work and unregisters the handle. *)
let decisions_task_drop task =
  if not task.task_handle.handle_finished then
    task.task_handle.handle_aborted <- true;
  match task.task_sampler with
  | None -> ()
  | Some sampler ->
      sampler.ds_active_requests :=
        List.filter
          (fun handle -> handle.handle_id <> task.task_handle.handle_id)
          !(sampler.ds_active_requests)

let decisions_task_finish task =
  match task.task_result with
  | Some result -> result
  | None ->
      let result =
        if task.task_handle.handle_aborted then Error Join_cancelled
        else
          match task.task_run with
          | None -> Error Join_task_error
          | Some run -> run ()
      in
      task.task_handle.handle_finished <- true;
      task.task_result <- Some result;
      result

type decisions_sampler_host = {
  dsh_is_openai_api_url : string -> bool;
  dsh_validate_runtime_environment : string -> string option -> (unit, unit) result;
  dsh_bind_api_key : string -> string -> string;
  dsh_bind_manager : auth_manager -> string;
  dsh_with_sensitive_header_protection : string -> string;
  dsh_new_client_pool : string -> string;
}

type decisions_auth_context = {
  dac_runtime_auth : (string * string) option; (* runtime, mode *)
  dac_runtime_config : string;
}

let decisions_sampler_new host transport ~factory credential url auth_context =
  match credential with
  | Credential_api_key key when String.trim key = "" ->
      Error V.Decisions_credentials
  | _ -> (
      let runtime_auth_result =
        match auth_context with
        | Some context
          when host.dsh_is_openai_api_url url
               && context.dac_runtime_auth <> None -> (
            let runtime, mode = Option.get context.dac_runtime_auth in
            match
              host.dsh_validate_runtime_environment runtime (Some url)
            with
            | Error () -> Error V.Decisions_client_setup
            | Ok () ->
                let binding =
                  match credential with
                  | Credential_api_key key ->
                      host.dsh_bind_api_key key context.dac_runtime_config
                  | Credential_saved_login manager
                  | Credential_runtime_login (manager, _) ->
                      host.dsh_bind_manager manager
                in
                Ok (Some (binding, mode)))
        | _ -> Ok None
      in
      match runtime_auth_result with
      | Error _ as error -> error
      | Ok runtime_auth ->
          let factory =
            if runtime_auth <> None then
              host.dsh_with_sensitive_header_protection factory
            else factory
          in
          Ok
            { ds_client = host.dsh_new_client_pool factory;
              ds_credential = credential;
              ds_runtime_auth = runtime_auth;
              ds_url = url;
              ds_slots = decisions_max_concurrent_requests;
              ds_active_requests = ref [];
              ds_transport = transport })

let decisions_sampler_request sampler body source_generation =
  match decisions_credential_resolve sampler.ds_credential source_generation with
  | None -> Error V.Decisions_credentials
  | Some auth -> (
      let resolved =
        match sampler.ds_runtime_auth with
        | Some (binding, _mode) ->
            Result.map_error
              (fun () -> V.Decisions_credentials)
              (sampler.ds_transport.dt_select_runtime_auth binding auth)
        | None ->
            Result.map_error
              (fun () -> V.Decisions_credentials)
              (sampler.ds_transport.dt_auth_provider_for_request auth)
      in
      match resolved with
      | Error _ as error -> error
      | Ok resolved -> (
          match
            Result.map_error
              (fun () -> V.Decisions_client_setup)
              (sampler.ds_transport.dt_bind_http_client_pool resolved)
          with
          | Error _ as error -> error
          | Ok _client -> (
              match
                Result.map_error
                  (fun () -> V.Decisions_credentials)
                  (sampler.ds_transport.dt_apply_auth_headers resolved)
              with
              | Error _ as error -> error
              | Ok headers -> (
                  match sampler.ds_transport.dt_post sampler.ds_url headers body with
                  | Error () -> Error V.Decisions_transport
                  | Ok response ->
                      if response.response_status < 200
                         || response.response_status >= 300
                      then Error (V.Decisions_http response.response_status)
                      else
                        let rec collect bytes chunks =
                          match chunks with
                          | [] -> Ok bytes
                          | Error () :: _ -> Error V.Decisions_transport
                          | Ok chunk :: rest ->
                              if
                                sat_add (String.length bytes)
                                  (String.length chunk)
                                > decisions_max_response_bytes
                              then Error V.Decisions_response_too_large
                              else collect (bytes ^ chunk) rest
                        in
                        (match collect "" response.response_chunks with
                         | Error _ as error -> error
                         | Ok bytes -> (
                             match PS.json_parse bytes with
                             | Error _ -> Error V.Decisions_invalid_response
                             | Ok parsed -> decisions_parse_answer parsed))))))

let decisions_sampler_spawn_request sampler body started_ms source_generation =
  match body with
  | Error error ->
      let elapsed = sat_sub (sampler.ds_transport.dt_now_ms ()) started_ms in
      { task_handle = fresh_decisions_task_handle ();
        task_sampler = None;
        task_run = Some (fun () -> Ok (Error error, elapsed));
        task_result = None }
  | Ok body ->
      sampler.ds_active_requests :=
        List.filter
          (fun handle -> not handle.handle_finished)
          !(sampler.ds_active_requests);
      if List.length !(sampler.ds_active_requests)
         = decisions_max_concurrent_requests
      then
        (match !(sampler.ds_active_requests) with
         | oldest :: rest ->
             oldest.handle_aborted <- true;
             sampler.ds_active_requests := rest
         | [] -> ());
      let handle = fresh_decisions_task_handle () in
      let run () =
        if not (sampler.ds_transport.dt_acquire_permit ()) then
          Ok
            ( Error V.Decisions_transport,
              sat_sub (sampler.ds_transport.dt_now_ms ()) started_ms )
        else
          let outcome, elapsed =
            sampler.ds_transport.dt_run_with_deadline decisions_deadline_ms
              (fun () ->
                decisions_sampler_request sampler body source_generation)
          in
          Ok
            ( (match outcome with
               | Some result -> result
               | None -> Error V.Decisions_timeout),
              elapsed )
      in
      sampler.ds_active_requests := !(sampler.ds_active_requests) @ [ handle ];
      { task_handle = handle; task_sampler = Some sampler;
        task_run = Some run; task_result = None }

let decisions_sampler_start_conversation_comparison sampler input =
  let started_ms = sampler.ds_transport.dt_now_ms () in
  let source_generation =
    decisions_credential_source_generation sampler.ds_credential
  in
  let body =
    match input with
    | tools :: instructions :: evidence -> (
        match tools with
        | Item_additional_tools { tools_role; tools_empty }
          when tools_role = "developer" && tools_empty -> (
            match instructions with
            | Item_message
                { message_role; message_content = [ rubric ]; _ }
              when message_role = "developer" ->
                decisions_request_body rubric evidence
            | _ -> Error V.Decisions_unexpected_request_setup)
        | _ -> Error V.Decisions_unexpected_request_setup)
    | _ -> Error V.Decisions_unexpected_request_setup
  in
  decisions_sampler_spawn_request sampler body started_ms source_generation

(* ---- sync_reviewer/reviewer_config.rs ---- *)

type feature =
  | Feature_collab
  | Feature_multi_agent_v2
  | Feature_guardian_v2
  | Feature_token_budget
  | Feature_context_management
  | Feature_async_compaction
  | Feature_async_compaction_root_only
  | Feature_codex_hooks
  | Feature_apps
  | Feature_plugins
  | Feature_web_search_request
  | Feature_web_search_cached
  | Feature_guardian_conversation_history_tools

let feature_key = function
  | Feature_collab -> "multi_agent"
  | Feature_multi_agent_v2 -> "multi_agent_v2"
  | Feature_guardian_v2 -> "guardianv2"
  | Feature_token_budget -> "token_budget"
  | Feature_context_management -> "context_management"
  | Feature_async_compaction -> "async_compaction"
  | Feature_async_compaction_root_only -> "async_compaction_root_only"
  | Feature_codex_hooks -> "hooks"
  | Feature_apps -> "apps"
  | Feature_plugins -> "plugins"
  | Feature_web_search_request -> "web_search_request"
  | Feature_web_search_cached -> "web_search_cached"
  | Feature_guardian_conversation_history_tools ->
      "guardian_conversation_history_tools"

type reviewer_config = {
  mutable rc_model_provider_request_max_retries : int option;
  mutable rc_model_provider_stream_max_retries : int option;
  mutable rc_model_post_turn_compact_threshold_percent : int;
  mutable rc_include_skill_instructions : bool;
  mutable rc_memories_use_memories : bool;
  mutable rc_memories_dedicated_tools : bool;
  mutable rc_token_budget_startup_config : string option;
  mutable rc_token_budget : string option;
  mutable rc_history_notes_disabled : bool;
  mutable rc_notify : string option;
  mutable rc_developer_instructions : string option;
  mutable rc_approval_policy : string;
  mutable rc_permission_profile : string;
  mutable rc_include_apps_instructions : bool;
  mutable rc_mcp_servers : (string * string) list;
  mutable rc_features : (feature * bool) list;
  rc_guardian_model_provider : string option;
}

let reviewer_config_clone config = { config with rc_features = config.rc_features }

let reviewer_feature_enabled config feature =
  Option.value (List.assoc_opt feature config.rc_features) ~default:false

type reviewer_config_host = {
  rch_reviewer_permission_profile : string -> string;
  rch_set_permission_profile : reviewer_config -> string -> (unit, string) result;
  rch_clear_mcp_servers : reviewer_config -> (unit, string) result;
  rch_disable_feature : reviewer_config -> feature -> (unit, string) result;
  rch_warn : string -> unit;
}

(* Applies Guardian's reviewer settings to a fresh copy of the
   captured parent configuration. *)
let build_reviewer_config host parent_config =
  let config = reviewer_config_clone parent_config in
  config.rc_model_provider_request_max_retries <- Some 1;
  config.rc_model_provider_stream_max_retries <- Some 1;
  (* Approvals wait for TurnComplete; post-turn compaction must
     not delay it. *)
  config.rc_model_post_turn_compact_threshold_percent <- 0;
  config.rc_include_skill_instructions <- false;
  config.rc_memories_use_memories <- false;
  config.rc_memories_dedicated_tools <- false;
  (* An explicit disabled config prevents model defaults from
     reactivating it. *)
  config.rc_token_budget_startup_config <- None;
  config.rc_token_budget <- Some "default";
  config.rc_history_notes_disabled <- true;
  config.rc_notify <- None;
  config.rc_developer_instructions <- None;
  config.rc_approval_policy <- "never";
  match
    host.rch_set_permission_profile config
      (host.rch_reviewer_permission_profile config.rc_permission_profile)
  with
  | Error err ->
      Error
        (Printf.sprintf
           "guardian review session could not set permission profile: %s" err)
  | Ok () -> (
      config.rc_include_apps_instructions <- false;
      match host.rch_clear_mcp_servers config with
      | Error err ->
          Error
            (Printf.sprintf
               "guardian review session could not clear MCP servers: %s" err)
      | Ok () ->
          let conversation_history_tools =
            reviewer_feature_enabled config
              Feature_guardian_conversation_history_tools
          in
          let features =
            [ Feature_collab; Feature_multi_agent_v2; Feature_guardian_v2;
              Feature_token_budget; Feature_context_management;
              Feature_async_compaction; Feature_async_compaction_root_only;
              Feature_codex_hooks; Feature_apps; Feature_plugins;
              Feature_web_search_request; Feature_web_search_cached ]
          in
          let rec loop = function
            | [] -> Ok config
            | feature :: rest ->
                if
                  (feature = Feature_apps && conversation_history_tools)
                  || ((feature = Feature_async_compaction
                       || feature = Feature_async_compaction_root_only)
                      && parent_config.rc_guardian_model_provider = None)
                then loop rest
                else
                  (match host.rch_disable_feature config feature with
                   | Error err ->
                       Error
                         (Printf.sprintf
                            "guardian review session could not disable \
                             `features.%s`: %s"
                            (feature_key feature) err)
                   | Ok () ->
                       if reviewer_feature_enabled config feature then
                         host.rch_warn
                           (Printf.sprintf
                              "guardian review session could not disable \
                               `features.%s`; continuing with the feature \
                               enabled"
                              (feature_key feature));
                       loop rest)
          in
          loop features)

(* ---- sync_reviewer/conversation_history.rs ---- *)

type turn_start_phase = Phase_regular_task_start | Phase_other

let conversation_history_tools_turn_start_phase = Phase_regular_task_start

type conversation_history_host = {
  chh_parent_present : bool;
  chh_parent_max_output_tokens : int option;
  chh_conversation_history_tools : int -> string list option;
  chh_insert_history_tools : string list -> unit;
}

let conversation_history_tools_on_turn_start host =
  let tools =
    if host.chh_parent_present then
      let max_output_tokens =
        match host.chh_parent_max_output_tokens with
        | Some tokens when tokens > 0 -> tokens
        | _ -> 4_000
      in
      Option.value (host.chh_conversation_history_tools max_output_tokens)
        ~default:[]
    else []
  in
  host.chh_insert_history_tools tools

let conversation_history_tools_tools stored = Option.value stored ~default:[]

(* ---- sync_reviewer/mod.rs ---- *)

type guardian_extension = { ge_thread_manager : string option }

type reviewer_spawn_context = {
  spawn_history_reset_cancelled : bool;
  spawn_runtime_cancelled : bool;
  spawn_cancel_cancelled : bool;
  spawn_kind_ephemeral_forked : bool;
  spawn_conversation_history_tools_enabled : bool;
}

type reviewer_thread_options = {
  mutable opt_ephemeral : bool;
  mutable opt_session_source : string option;
  mutable opt_thread_source : string option;
  mutable opt_session_isolation : string option;
  mutable opt_isolated_extensions : string option;
  mutable opt_tool_policy_allowed : string list option;
  mutable opt_tool_policy : string option;
}

let reviewer_tool_policy_allowed_tools =
  [ "exec_command"; "write_stdin"; "environment_info"; "view_image"; "exec";
    "wait" ]

type reviewer_spawn_host = {
  rsh_register_task_token : unit -> unit;
  rsh_manager_available : bool;
  rsh_thread_options : unit -> reviewer_thread_options * string;
  rsh_parent_thread_id : string;
  rsh_get_parent_thread : string -> (string, string) result;
  rsh_start_thread_until :
    reviewer_thread_options -> (string, string) result;
  rsh_bind_thread : string -> string -> (string, string) result;
}

(* The pool factory closure inside on_thread_start: register
   before checking cancellation so parent stop also joins a
   spawn racing with shutdown. *)
let reviewer_pool_spawn host context =
  host.rsh_register_task_token ();
  if
    context.spawn_runtime_cancelled || context.spawn_cancel_cancelled
    || context.spawn_history_reset_cancelled
  then Error "Guardian is stopping"
  else if not host.rsh_manager_available then
    Error "thread manager is no longer available"
  else
    let options, state = host.rsh_thread_options () in
    if context.spawn_kind_ephemeral_forked then options.opt_ephemeral <- true;
    options.opt_session_source <- Some "internal:guardian";
    options.opt_thread_source <- Some "guardian_review";
    options.opt_session_isolation <- Some "isolated";
    let allowed_tools = ref (Some reviewer_tool_policy_allowed_tools) in
    let history_result =
      if context.spawn_conversation_history_tools_enabled then
        match host.rsh_get_parent_thread host.rsh_parent_thread_id with
        | Error _ as error -> error
        | Ok _parent ->
            options.opt_isolated_extensions <-
              Some "conversation_history_tools";
            allowed_tools :=
              Some
                (Option.value !allowed_tools ~default:[]
                 @ [ "user_message.search_messages";
                     "user_message.read_messages" ]);
            Ok ()
      else Ok ()
    in
    (match history_result with
     | Error _ as error -> error
     | Ok () ->
         options.opt_tool_policy_allowed <- !allowed_tools;
         options.opt_tool_policy <- Some "reviewer_tool_policy";
         (match host.rsh_start_thread_until options with
          | Error _ as error -> error
          | Ok spawned_thread -> host.rsh_bind_thread spawned_thread state))

type sync_thread_start_host = {
  ssh_session_source_internal : bool;
  ssh_insert_reviewer_config : unit -> unit;
  ssh_get_or_init_reviewer_tasks : unit -> unit;
  ssh_get_or_init_review_blocking : unit -> unit;
  ssh_get_or_init_reviewer_pool : unit -> unit;
}

let guardian_extension_on_thread_start _extension host =
  if host.ssh_session_source_internal then ()
  else begin
    host.ssh_insert_reviewer_config ();
    host.ssh_get_or_init_reviewer_tasks ();
    host.ssh_get_or_init_review_blocking ();
    host.ssh_get_or_init_reviewer_pool ()
  end

type approval_policy = Policy_on_request | Policy_granular | Policy_other

type sync_thread_ready_host = {
  srh_session_source_internal : bool;
  srh_attached_reviewer_present : bool;
  srh_approval_policy : approval_policy;
  srh_approvals_reviewer : V.approvals_reviewer;
  srh_reviewer_tasks_present : bool;
  srh_register_task_token : unit -> unit;
  srh_runtime_cancelled : bool;
  srh_manager_available : bool;
  srh_thread_id : string;
  srh_thread_id_valid : bool;
  srh_get_parent_thread : string -> (string, string) result;
  srh_pool_present : bool;
  srh_spawn_prewarm : string -> (unit, string) result;
  srh_cancelled_before_prewarm : bool;
  srh_warn : string -> unit;
}

let guardian_extension_on_thread_ready _extension host =
  if
    host.srh_session_source_internal
    || host.srh_attached_reviewer_present
    || not
         (host.srh_approval_policy = Policy_on_request
          || host.srh_approval_policy = Policy_granular)
    || host.srh_approvals_reviewer <> V.Reviewer_auto_review
  then ()
  else if not host.srh_reviewer_tasks_present then ()
  else begin
    host.srh_register_task_token ();
    if host.srh_runtime_cancelled then ()
    else if not host.srh_manager_available then ()
    else if not host.srh_thread_id_valid then ()
    else
      match host.srh_get_parent_thread host.srh_thread_id with
      | Error _ -> ()
      | Ok parent ->
          if not host.srh_pool_present then ()
          else if host.srh_cancelled_before_prewarm then ()
          else
            (match host.srh_spawn_prewarm parent with
             | Ok () -> ()
             | Error error ->
                 host.srh_warn
                   (Printf.sprintf "failed to prewarm Guardian reviewer: %s"
                      error))
  end

let guardian_extension_on_thread_stop ~pool_shutdown =
  match pool_shutdown with
  | Some shutdown -> shutdown ()
  | None -> ()

type sync_turn_host = {
  sth_reviewer_tasks_present : bool;
  sth_telemetry_present : bool;
  sth_get_or_init_review_blocking : unit -> unit;
  sth_get_or_init_blocking_turn : string -> unit;
  sth_clear_turn_denials : string -> unit;
}

let guardian_extension_on_turn_start host turn_id =
  if host.sth_reviewer_tasks_present && host.sth_telemetry_present then begin
    host.sth_get_or_init_review_blocking ();
    host.sth_get_or_init_blocking_turn turn_id
  end;
  host.sth_clear_turn_denials turn_id

let guardian_extension_on_turn_stop ~tracker_finish_turn ~clear_turn_denials
    turn_store_level_id =
  (match tracker_finish_turn with
   | Some finish -> finish "completed"
   | None -> ());
  clear_turn_denials turn_store_level_id

let guardian_extension_on_turn_abort ~tracker_finish_turn ~clear_turn_denials
    turn_store_level_id =
  (match tracker_finish_turn with
   | Some finish -> finish "aborted"
   | None -> ());
  clear_turn_denials turn_store_level_id

(* Registers the synchronous reviewer and its thread and turn
   cleanup. *)
let sync_reviewer_install registry ~thread_manager =
  let extension = { ge_thread_manager = thread_manager } in
  registry.reg_thread_lifecycle_contributor "guardian_extension";
  registry.reg_turn_lifecycle_contributor "guardian_extension";
  extension
