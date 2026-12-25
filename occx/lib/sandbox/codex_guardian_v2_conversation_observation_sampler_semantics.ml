(* Completeness deepening round 32 (sandbox): guardian-v2
   conversation/observation/sampler cluster (2026-12-25).  Census
   at 15033a94 vs upstream 52baeae: remaining plan-only 0 (round
   4, re-verified; platform arms stay labelled unverified, never
   fake-green).  Round 31 left conversation, observation and the
   sampler family; this module deepens 50 bodies semantic 1:1
   under upstream names: async_scorer/conversation.rs 14
   (ConversationBackend::{new, install, retire, stop,
   is_current_for_thread, matches, for_review, for_action,
   for_selection, is_active, reserve},
   Reservation::{validate_authorization, prepare},
   PreparedConversation::run); async_scorer/observation.rs 12
   (score_tool and its factored stages: is_js_execution,
   lookup_thread, early recovery, policy/scope derivation,
   wrapper gate, unscored handling, failure recording,
   skip-scoring, permitted recheck, compaction/action capture,
   evidence capture/spawn); async_scorer/sampler.rs 11
   (supports_parent_compaction, new, ensure_catalog_initialized,
   retry_catalog_initialization_in_background,
   max_input_tokens/prewarm, auth_owner, prepare_setup,
   finish_input, assign_item_ids, execution, sample_retained);
   sampler/telemetry.rs 7 (SampledScore::accept,
   SamplingTelemetry::{drop, new, undelivered_outcome,
   record_result, deliver}, record_retry);
   sampler/response.rs 5 (PendingResponse::{new, next, reuse,
   drop}, record_terminal_usage); LunaSamplerError Display 1.
   Remaining guardian-v2: sampler/execution.rs and
   sampler/connection_pool.rs only.
   Host effects (thread/turn stores, catalog, provider/auth,
   HTTP/WebSocket transport, execution run/finish, token-usage
   metric, task spawn, clocks, uuid, tracing/analytics/warning
   sinks) enter as injected callbacks/inputs invoked in upstream
   order; the decision order, bounds, wording and state
   transitions execute for real.  No platform arms;
   platform_verified = false.  Approximations: async bodies
   resolve synchronously through the injected host (biased
   selects report their winning arm explicitly; watch/semaphore
   state is explicit counters with explicit subscribe/drop/
   release where upstream is RAII); durations are integer
   milliseconds, sampled_at float seconds; ModelInfo/Config/
   evidence/permissions payloads are opaque host projections,
   never logged; Arc identity is a host identity string;
   generation liveness is an explicit flag the host clears when
   the owning backend is dropped.  ococ overlap registered only:
   no ococ guardian-v2 conversation/observation/sampler code. *)

let platform_verified = false
let deepened_count = 50

module V = Codex_guardian_v2_async_scorer_semantics
module L = Codex_guardian_v2_lifecycle_decisions_semantics
module S = Codex_guardian_session
module PS = Codex_guardian_reviewer_prompt_shadow_semantics

let sat_add a b = if a > max_int - b then max_int else a + b
let sat_sub a b = if a < b then 0 else a - b

(* ---- shared projections ---- *)

type metrics = L.extension_metrics

let adapt_metrics (m : metrics) : V.metrics =
  { V.counter = m.counter; V.histogram = m.histogram }

(* CatalogModel projection: identity is the outer Arc identity
   (a reselected inner ModelInfo must not revive old scores). *)
type catalog_model = {
  model_identity : string;
  model_slug : string;
  model_guardian : S.guardian_model_policy option;
}

(* watch::Sender<bool> projection. *)
type active_watch = {
  mutable active_value : bool;
  mutable active_receivers : int;
  mutable active_sends : int;
}

let active_watch_new () =
  { active_value = true; active_receivers = 0; active_sends = 0 }

let active_subscribe watch =
  watch.active_receivers <- watch.active_receivers + 1

let active_drop_receiver watch =
  watch.active_receivers <- max 0 (watch.active_receivers - 1)

let active_send_replace watch value =
  watch.active_value <- value;
  watch.active_sends <- watch.active_sends + 1

(* Arc<()> generation token: alive while the backend holds it. *)
type generation = { mutable generation_alive : bool }

(* Arc<Mutex<Arc<Semaphore>>> admission capacity, shared across
   selections of one thread. *)
type capacity = { mutable capacity_permits : int }

let max_outstanding = 16

(* ResponseItem / ResponseItemEnvelope projections.  Tokens carry
   the estimate_input_tokens delegate result; metadata is the
   host-only delivery proof that follows the unchanged prefix. *)
type response_item = {
  mutable item_id : string option;
  item_id_prefix : string option;
  item_kind : string;
  item_role : string option;
  item_text : string;
  (* ContentItem (kind, text) parts and Reasoning
     encrypted_content: execution.rs record() validity needs
     both (round 33 production fix; previously inexpressible). *)
  item_content : (string * string) list;
  item_encrypted_content : string option;
  item_tokens : int;
}

type envelope = { env_item : response_item; env_metadata : string option }

let envelope_new item = { env_item = item; env_metadata = None }

type retained_history = {
  retained_items : envelope list;
  retained_reported_tokens : int option;
}

(* ConversationCheckpoint / ConversationState<RetainedHistory>
   projections: a fork restores committed cursor and review
   count, not just history. *)
type conversation_checkpoint = {
  checkpoint_history : retained_history;
  checkpoint_cursor : string option;
  checkpoint_completed_reviews : int;
}

type conversation_state = {
  mutable state_snapshot : conversation_checkpoint option;
  mutable state_completed_reviews : int;
  mutable state_cursor : string option;
}

let conversation_state_default () =
  { state_snapshot = None; state_completed_reviews = 0; state_cursor = None }

let conversation_state_from checkpoint =
  { state_snapshot = Some checkpoint;
    state_completed_reviews = checkpoint.checkpoint_completed_reviews;
    state_cursor = checkpoint.checkpoint_cursor }

(* PreparedRequest (request.rs) with the upstream SectionCost
   shape; the round-29 projection flattened costs to ints, which
   cannot feed record_section_costs, so this module carries the
   typed costs and delegates only fits_reset_limit. *)
type prepared_request = {
  mutable prepared_input : envelope list;
  prepared_cursor : string;
  mutable prepared_truncations : V.truncation_observation list;
  prepared_section_costs : (string * L.section_cost) list;
  prepared_existing_context_tokens : int;
  prepared_input_tokens : int;
  prepared_max_input_tokens : int;
}

let prepared_fits_reset_limit prepared limit reported_prefix fresh_tokens =
  V.prepared_request_fits_reset_limit
    { V.prepared_input = [];
      V.prepared_cursor =
        { V.cursor_parent_history_version = 0;
          V.cursor_transcript_entry_count = 0 };
      V.prepared_truncations = [];
      V.prepared_section_costs = [];
      V.prepared_existing_context_tokens =
        prepared.prepared_existing_context_tokens;
      V.prepared_input_tokens = prepared.prepared_input_tokens;
      V.prepared_max_input_tokens = prepared.prepared_max_input_tokens }
    limit reported_prefix fresh_tokens

(* ScoreAuthorization projection: identity for reuse-key equality
   plus the live is_current check (Ok true/false, Err root
   evidence unavailable). *)
type score_authorization = {
  auth_identity : string;
  auth_is_current : string -> (bool, string) result;
}

(* ---- sampler.rs: error taxonomy + Display ---- *)

let input_token_margin = 256
let model = "gpt-5.6-luna"

let classification_token_usage_metric =
  "codex.guardian_v2.classification.token_usage"

let max_output_bytes = 8 * 1024
let initial_websocket_connections = 8 (* 2 under cfg(test) upstream *)
let max_concurrent_requests = 16

type luna_sampler_error =
  | Err_provider of string
  | Err_api of L.api_error * string
  | Err_connection_timeout
  | Err_missing_output
  | Err_output_too_large
  | Err_superseded
  | Err_root_evidence_unavailable
  | Err_input_too_large
  | Err_queue_full

let luna_sampler_error_to_string = function
  | Err_provider message ->
      "could not resolve the Luna model provider: " ^ message
  | Err_api (_, message) -> "Luna Responses request failed: " ^ message
  | Err_connection_timeout -> "Luna Responses WebSocket connection timed out"
  | Err_missing_output -> "Luna response did not contain assistant output"
  | Err_output_too_large -> "Luna response exceeded the output limit"
  | Err_superseded -> "Luna request was superseded by a newer classification"
  | Err_root_evidence_unavailable -> "Guardian root evidence unavailable"
  | Err_input_too_large -> "Luna input exceeds the complete request budget"
  | Err_queue_full -> "Guardian conversation queue is full"

let luna_sampler_error_failure_reason = function
  | Err_provider _ -> L.sampler_failure_reason L.Sampler_provider
  | Err_api (error, _) -> L.sampler_failure_reason (L.Sampler_api error)
  | Err_connection_timeout ->
      L.sampler_failure_reason L.Sampler_connection_timeout
  | Err_missing_output -> L.sampler_failure_reason L.Sampler_missing_output
  | Err_output_too_large -> L.sampler_failure_reason L.Sampler_output_too_large
  | Err_superseded -> L.sampler_failure_reason L.Sampler_superseded
  | Err_root_evidence_unavailable ->
      L.sampler_failure_reason L.Sampler_root_evidence_unavailable
  | Err_input_too_large -> L.sampler_failure_reason L.Sampler_input_too_large
  | Err_queue_full -> L.sampler_failure_reason L.Sampler_queue_full

(* ClassifierUsage: shutdown waits for the cancelled stream and
   any detached usage write through the active receiver. *)
type classifier_usage = {
  usage_thread_id : string;
  usage_parent_turn_id : string;
  usage_active : active_watch;
}

type luna_sampling_request = {
  sampling_context_ids : string -> string;
  sampling_cyber_access_program : string option;
  sampling_parent_response_id : string option;
  sampling_instructions : string;
  sampling_parent_compaction : response_item option;
  sampling_reasoning_effort : string;
  sampling_parent_turn_id : string;
  sampling_root_turn_id : string option;
  mutable sampling_usage : classifier_usage option;
  mutable sampling_pending_score : V.pending_score option;
  sampling_turn_id : string;
}

(* LunaSamplerConfig projection: provider/auth/routing payloads
   stay host-side behind callbacks. *)
type luna_sampler_config = {
  cfg_quote_guardian_replies : bool;
  cfg_provider_auth_present : bool;
  cfg_request_auth_owner : unit -> string option;
  cfg_inherit_parent_cyber_access_program : bool;
  cfg_session_id : string;
  cfg_thread_id : string;
  cfg_originator : string option;
  cfg_service_tier : string option;
  cfg_guardian_catalog_present : bool;
  cfg_catalog_needs_initialization : unit -> bool;
  cfg_ensure_catalog_initialized : unit -> unit;
  cfg_spawn_catalog_retry : (unit -> unit) -> string;
  cfg_luna_compaction_hash : string option;
  cfg_max_input_tokens : int;
  cfg_metrics : metrics option;
  cfg_prewarm_connections : unit -> unit;
  cfg_guardian_cyber_access_program : string option -> string option;
  cfg_subagent_reply_output : response_item -> response_item option;
  cfg_estimate_input_tokens : response_item -> int;
}

type luna_sampler = {
  sampler_config : luna_sampler_config;
  mutable sampler_catalog_lock_held : bool;
  sampler_connections_id : string;
}

(* ---- sampler/telemetry.rs ---- *)

type sampling_telemetry = {
  mutable telemetry_metrics : metrics option;
  mutable telemetry_pending_score : V.pending_score option;
  mutable telemetry_attempts : int;
  mutable telemetry_outcome : (string * string) option;
}

type sampled_score = {
  sampled_output : string;
  sampled_telemetry : sampling_telemetry;
}

let sampling_telemetry_new metrics pending_score =
  { telemetry_metrics = metrics;
    telemetry_pending_score = pending_score;
    telemetry_attempts = 0;
    telemetry_outcome = None }

(* An expiry-first select can drop sampling before it returns
   Superseded. *)
let sampling_telemetry_undelivered_outcome telemetry =
  match telemetry.telemetry_pending_score with
  | Some pending when V.pending_score_is_expired pending ->
      ("superseded", "superseded")
  | _ -> ("cancelled", "cancelled")

let sampled_score_accept score =
  score.sampled_telemetry.telemetry_outcome <- Some ("success", "none");
  score.sampled_output

let sampling_telemetry_drop telemetry =
  match telemetry.telemetry_metrics with
  | None -> ()
  | Some metrics ->
      let outcome, failure_reason =
        match telemetry.telemetry_outcome with
        | Some outcome -> outcome
        | None -> sampling_telemetry_undelivered_outcome telemetry
      in
      let tags =
        [ ("outcome", outcome);
          ("attempt_count", string_of_int telemetry.telemetry_attempts);
          ("retried", if telemetry.telemetry_attempts > 1 then "true" else "false");
          ("failure_reason", failure_reason) ]
      in
      (* One initial attempt, two ordinary retries and at most two
         auth recoveries. *)
      metrics.histogram_with_boundaries
        "codex.guardian_v2.sampling.attempt_count" telemetry.telemetry_attempts
        [ 0.0; 1.0; 2.0; 3.0; 4.0; 5.0 ] tags;
      metrics.counter "codex.guardian_v2.sampling.retry_outcome" 1 tags

let sampling_telemetry_record_result telemetry result =
  match telemetry.telemetry_outcome with
  | Some _ -> ()
  | None ->
      telemetry.telemetry_outcome <-
        Some
          (match result with
           | Ok _ -> ("success", "none")
           | Error Err_superseded -> ("superseded", "superseded")
           | Error error ->
               ("failure", luna_sampler_error_failure_reason error))

(* Retained scores carry telemetry until accepted or discarded by
   their consumer; a failed send records the undelivered outcome
   on the (now metric-less) replacement telemetry, matching the
   upstream mem::replace shape. *)
let sampling_telemetry_deliver telemetry ready result =
  (match result with
   | Error _ -> sampling_telemetry_record_result telemetry result
   | Ok _ -> ());
  let delivered =
    match result with
    | Ok output ->
        let carried =
          { telemetry_metrics = telemetry.telemetry_metrics;
            telemetry_pending_score = telemetry.telemetry_pending_score;
            telemetry_attempts = telemetry.telemetry_attempts;
            telemetry_outcome = telemetry.telemetry_outcome }
        in
        telemetry.telemetry_metrics <- None;
        telemetry.telemetry_pending_score <- None;
        telemetry.telemetry_attempts <- 0;
        telemetry.telemetry_outcome <- None;
        Ok { sampled_output = output; sampled_telemetry = carried }
    | Error error -> Error error
  in
  if not (ready delivered) then
    telemetry.telemetry_outcome <-
      Some (sampling_telemetry_undelivered_outcome telemetry)

let record_retry (metrics : metrics option) failure_reason kind =
  match metrics with
  | None -> ()
  | Some metrics ->
      metrics.counter "codex.guardian_v2.sampling.retry" 1
        [ ("failure_reason", failure_reason); ("kind", kind) ]

(* ---- sampler/response.rs ---- *)

type token_usage = {
  usage_total_tokens : int;
  usage_input_tokens : int;
  usage_cached_input_tokens : int;
  usage_cache_write_input_tokens : int;
  usage_output_tokens : int;
  usage_reasoning_output_tokens : int;
  usage_tokens_in_context_window : int;
}

type response_event =
  | Event_output_text_delta of string
  | Event_output_item_done of response_item
  | Event_completed of {
      completed_response_id : string;
      completed_token_usage : token_usage option;
    }
  | Event_other

type api_failure =
  | Failure_response_incomplete of {
      incomplete_response_id : string option;
      incomplete_token_usage : token_usage option;
    }
  | Failure_other of L.api_error * string

type response_stream = {
  mutable stream_events : (response_event, api_failure) result list;
  mutable stream_interrupt : (int -> unit) option;
  mutable stream_closed : bool;
}

type connection_lease = { lease_reuse : unit -> unit }

type pending_response = {
  mutable pending_response : (response_stream * connection_lease) option;
  mutable pending_metrics : metrics option;
  mutable pending_usage : classifier_usage option;
}

type guardian_response_attribution = {
  attribution_parent_turn_id : string;
  attribution_model : string;
  attribution_incomplete_error : bool;
}

type response_host = {
  rh_record_token_usage : metrics option -> token_usage option -> unit;
  rh_spawn_usage_write :
    classifier_usage -> guardian_response_attribution -> string ->
    token_usage -> unit;
  rh_spawn_drain : (unit -> unit) -> unit;
  rh_now_secs : unit -> int;
}

let pending_response_new stream lease metrics usage =
  { pending_response = Some (stream, lease);
    pending_metrics = metrics;
    pending_usage = usage }

let record_terminal_usage host metrics recorder event =
  let response_id, usage =
    match event with
    | Ok (Event_completed { completed_response_id; completed_token_usage }) ->
        host.rh_record_token_usage metrics completed_token_usage;
        (Some completed_response_id, completed_token_usage)
    | Error
        (Failure_response_incomplete
           { incomplete_response_id; incomplete_token_usage }) ->
        (incomplete_response_id, incomplete_token_usage)
    | _ -> (None, None)
  in
  match (recorder, response_id, usage) with
  | Some classifier, Some response_id, Some usage ->
      (* Keep storage off the decision path.  The classifier's
         receiver keeps thread shutdown waiting until this write
         finishes. *)
      host.rh_spawn_usage_write classifier
        { attribution_parent_turn_id = classifier.usage_parent_turn_id;
          attribution_model = model;
          attribution_incomplete_error = Result.is_error event }
        response_id usage
  | _ -> ()

let pending_response_next host pending =
  match pending.pending_response with
  | None -> None
  | Some (stream, _) -> (
      match stream.stream_events with
      | [] -> None
      | event :: rest ->
          stream.stream_events <- rest;
          record_terminal_usage host pending.pending_metrics
            pending.pending_usage event;
          Some event)

let pending_response_reuse pending =
  match pending.pending_response with
  | None -> ()
  | Some (_, lease) ->
      pending.pending_response <- None;
      lease.lease_reuse ()

(* Dropped work delegates interruption and bounded draining to
   the transport; cancellation before dispatch also returns the
   unused socket.  [runtime_present] is Handle::try_current. *)
let pending_response_drop host ~runtime_present pending =
  match pending.pending_response with
  | None -> ()
  | Some (stream, lease) ->
      pending.pending_response <- None;
      if runtime_present then begin
        (* Signal before cleanup is scheduled so the transport can
           skip undispatched work. *)
        (match stream.stream_interrupt with
         | Some interrupt ->
             stream.stream_interrupt <- None;
             interrupt (host.rh_now_secs () + 1)
         | None ->
             (* HTTP has no interrupt handshake.  Drain only events
                already buffered. *)
             stream.stream_closed <- true);
        let metrics = pending.pending_metrics in
        pending.pending_metrics <- None;
        let usage = pending.pending_usage in
        pending.pending_usage <- None;
        host.rh_spawn_drain (fun () ->
            let rec drain () =
              match stream.stream_events with
              | [] -> ()
              | event :: rest ->
                  stream.stream_events <- rest;
                  record_terminal_usage host metrics usage event;
                  (match event with
                   | Ok (Event_completed _) | Error _ -> ()
                   | Ok _ -> drain ())
            in
            drain ();
            (* The transport retires failed streams before reporting
               an error.  Clean EOF also leaves an unused socket
               reusable when cancellation preceded dispatch. *)
            lease.lease_reuse ())
      end

(* ---- sampler.rs ---- *)

(* CompactionCheckpoint::is_compatible_with the Luna hash. *)
let luna_sampler_supports_parent_compaction sampler checkpoint_hash =
  checkpoint_hash = sampler.sampler_config.cfg_luna_compaction_hash

let luna_sampler_new config =
  { sampler_config = config;
    sampler_catalog_lock_held = false;
    sampler_connections_id = "connection-pool" }

let luna_sampler_ensure_catalog_initialized sampler =
  if sampler.sampler_config.cfg_guardian_catalog_present then
    sampler.sampler_config.cfg_ensure_catalog_initialized ()

(* Retry catalog discovery without delaying tool dispatch or
   overlapping retries. *)
let luna_sampler_retry_catalog_initialization_in_background sampler =
  let config = sampler.sampler_config in
  if not config.cfg_guardian_catalog_present then None
  else if not (config.cfg_catalog_needs_initialization ()) then None
  else if sampler.sampler_catalog_lock_held then None
  else begin
    sampler.sampler_catalog_lock_held <- true;
    Some
      (config.cfg_spawn_catalog_retry (fun () ->
           luna_sampler_ensure_catalog_initialized sampler;
           sampler.sampler_catalog_lock_held <- false))
  end

let luna_sampler_max_input_tokens sampler =
  sampler.sampler_config.cfg_max_input_tokens

let luna_sampler_prewarm sampler =
  sampler.sampler_config.cfg_prewarm_connections ()

let luna_sampler_auth_owner sampler =
  if not sampler.sampler_config.cfg_provider_auth_present then
    sampler.sampler_config.cfg_request_auth_owner ()
  else None

(* Assign IDs once so retries reuse the same input item
   identities. *)
let luna_sampler_assign_item_ids request input =
  List.iter
    (fun envelope ->
      let item = envelope.env_item in
      match (item.item_id, item.item_id_prefix) with
      | None, Some prefix ->
          item.item_id <- Some (request.sampling_context_ids prefix)
      | _ -> ())
    input

(* Builds fresh classifier setup with stable IDs before evidence
   selection: empty developer AdditionalTools, instructions, then
   the opaque parent compaction when present. *)
let luna_sampler_prepare_setup request =
  let input =
    [ envelope_new
        { item_id = None;
          item_id_prefix = None;
          item_kind = "additional_tools";
          item_role = Some "developer";
          item_text = "";
          item_content = [];
          item_encrypted_content = None;
          item_tokens = 0 };
      envelope_new
        { item_id = None;
          item_id_prefix = Some "msg";
          item_kind = "instructions";
          item_role = Some "developer";
          item_text = request.sampling_instructions;
          item_content = [];
          item_encrypted_content = None;
          item_tokens = 0 } ]
    @ (match request.sampling_parent_compaction with
       | Some compaction -> [ envelope_new compaction ]
       | None -> [])
  in
  luna_sampler_assign_item_ids request input;
  input

(* Assigns IDs and counts prepared setup and evidence, excluding
   committed history. *)
let luna_sampler_finish_input config request input evidence =
  let input = input @ evidence in
  luna_sampler_assign_item_ids request input;
  let tokens =
    List.fold_left
      (fun acc envelope ->
        sat_add acc (config.cfg_estimate_input_tokens envelope.env_item))
      0 input
  in
  (input, tokens)

type responses_api_request = {
  api_request_country : string;
  api_model : string;
  mutable api_input : response_item list;
  api_tools : string list option;
  api_tool_choice : string;
  api_parallel_tool_calls : bool;
  api_reasoning_effort : string option;
  api_reasoning_summary : string option;
  api_reasoning_context : string option;
  api_store : bool;
  api_stream : bool;
  api_stream_options : string option;
  mutable api_include : string list;
  mutable api_service_tier : string option;
  api_prompt_cache_key : string option;
  api_prompt_cache_options : string option;
  api_text : string option;
  mutable api_client_metadata : (string * string) list option;
  mutable api_access_programs : string list option;
}

type sampling_execution = {
  exec_auth_owner : string option;
  exec_cyber_access_program : string option;
  exec_config : luna_sampler_config;
  exec_connections_id : string;
  exec_request : responses_api_request;
  exec_turn_id : string;
  exec_parent_response_id : string option;
  exec_parent_turn_id : string;
  exec_root_turn_id : string option;
  exec_usage : classifier_usage option;
}

let luna_sampler_execution sampler request input auth_owner =
  let api_request =
    { api_request_country = "";
      api_model = model;
      api_input = input;
      api_tools = None;
      api_tool_choice = "none";
      api_parallel_tool_calls = false;
      api_reasoning_effort = Some request.sampling_reasoning_effort;
      api_reasoning_summary = None;
      api_reasoning_context = Some "all_turns";
      api_store = false;
      api_stream = true;
      api_stream_options = None;
      api_include = [];
      api_service_tier = None;
      api_prompt_cache_key =
        Some ("guardian-v2:" ^ sampler.sampler_config.cfg_thread_id);
      api_prompt_cache_options = None;
      api_text = None;
      api_client_metadata = None;
      api_access_programs = None }
  in
  { exec_auth_owner = auth_owner;
    exec_cyber_access_program =
      sampler.sampler_config.cfg_guardian_cyber_access_program
        (if sampler.sampler_config.cfg_inherit_parent_cyber_access_program
         then request.sampling_cyber_access_program
         else None);
    exec_config = sampler.sampler_config;
    exec_connections_id = sampler.sampler_connections_id;
    exec_request = api_request;
    exec_turn_id = request.sampling_turn_id;
    exec_parent_response_id = request.sampling_parent_response_id;
    exec_parent_turn_id = request.sampling_parent_turn_id;
    exec_root_turn_id = request.sampling_root_turn_id;
    exec_usage = request.sampling_usage }

(* RetainedCompletion projection (execution.rs bodies land next
   round; run/finish enter as host callbacks here). *)
type retained_completion = {
  mutable completion_ready :
    ((sampled_score, luna_sampler_error) result -> bool) option;
  mutable completion_output : response_item list option;
  mutable completion_early_score : string option;
  mutable completion_reported_tokens : int option;
  mutable completion_remaining_tokens : int;
}

type conversation_sample = {
  sample_input : prepared_request;
  sample_sampling : luna_sampling_request;
}

type sampler_host = {
  sh_run_execution :
    sampling_execution -> retained_completion -> sampling_telemetry ->
    (string, luna_sampler_error) result;
  sh_finish_completion :
    retained_completion -> (string, luna_sampler_error) result ->
    sampling_telemetry -> response_item list option;
}

(* Publishes the early score and returns only validated,
   completed history. *)
let luna_sampler_sample_retained host sampler sample ready =
  let review_request = sample.sample_input in
  let sampling = sample.sample_sampling in
  let auth_owner = luna_sampler_auth_owner sampler in
  let completion =
    { completion_ready = Some ready;
      completion_output = Some [];
      completion_early_score = None;
      completion_reported_tokens = None;
      completion_remaining_tokens =
        sat_sub
          (sat_sub review_request.prepared_max_input_tokens input_token_margin)
          review_request.prepared_input_tokens }
  in
  (* Transport sees model items; delivery proof follows the
     unchanged input prefix. *)
  let input = List.map (fun e -> e.env_item) review_request.prepared_input in
  let metadata =
    List.map (fun e -> e.env_metadata) review_request.prepared_input
  in
  let execution = luna_sampler_execution sampler sampling input auth_owner in
  (* Only the request sees tool outputs.  Restore native replies
     for transcript deduplication. *)
  let native_replies = ref [] in
  if sampler.sampler_config.cfg_quote_guardian_replies then
    execution.exec_request.api_input <-
      List.mapi
        (fun index item ->
          match sampler.sampler_config.cfg_subagent_reply_output item with
          | Some output ->
              native_replies := (index, item) :: !native_replies;
              output
          | None -> item)
        execution.exec_request.api_input;
  execution.exec_request.api_include <- [ "reasoning.encrypted_content" ];
  let telemetry =
    sampling_telemetry_new sampler.sampler_config.cfg_metrics
      sampling.sampling_pending_score
  in
  let result = host.sh_run_execution execution completion telemetry in
  List.iter
    (fun (index, item) ->
      execution.exec_request.api_input <-
        List.mapi
          (fun i current -> if i = index then item else current)
          execution.exec_request.api_input)
    !native_replies;
  let reported_tokens = completion.completion_reported_tokens in
  match host.sh_finish_completion completion result telemetry with
  | None -> None
  | Some finished ->
      let items = execution.exec_request.api_input @ finished in
      let rec zip items metadata =
        match items with
        | [] -> []
        | item :: rest ->
            let meta, metadata =
              match metadata with
              | meta :: tail -> (meta, tail)
              | [] -> (None, [])
            in
            { env_item = item; env_metadata = meta } :: zip rest metadata
      in
      Some
        { retained_items = zip items metadata;
          retained_reported_tokens = reported_tokens }

(* ---- conversation.rs ---- *)

type reuse_key = {
  key_authorization : string;
  key_profile : string;
  key_instructions : string;
  key_parent_compaction : string option;
}

type completed_conversation = {
  completed_index : int;
  completed_key : reuse_key;
  (* Reported usage of the first completed request anchors the
     growth allowance. *)
  completed_fresh_tokens : int option;
  completed_state : conversation_state;
}

type conversation_backend = {
  backend_revision : int;
  backend_model : catalog_model option;
  backend_progress : V.score_progress;
  backend_history : completed_conversation option ref;
  backend_sampler : luna_sampler;
  backend_capacity : capacity;
  backend_generation : generation;
  backend_active : active_watch;
  backend_metrics : metrics option;
}

(* Thread/turn store projection: the thread owner cell is shared
   across turns, the retained backend and config revision are
   per-turn. *)
type backend_store = {
  store_latest : conversation_backend option ref;
  mutable store_turn_backend : conversation_backend option;
  mutable store_turn_revision : int option;
  store_is_current_model : catalog_model -> bool;
}

let conversation_backend_new sampler revision metrics =
  { backend_revision = revision;
    backend_model = None;
    backend_progress =
      V.score_progress_new (Option.map adapt_metrics metrics)
        (V.action_state_new ());
    backend_history = ref None;
    backend_sampler = sampler;
    backend_capacity = { capacity_permits = max_outstanding };
    backend_generation = { generation_alive = true };
    backend_active = active_watch_new ();
    backend_metrics = metrics }

let conversation_backend_is_active backend = backend.backend_active.active_value

let conversation_backend_retire store =
  match !(store.store_latest) with
  | None -> None
  | Some owner ->
      store.store_latest := None;
      let active = owner.backend_active in
      active_send_replace active false;
      Some active

let conversation_backend_install store backend =
  ignore (conversation_backend_retire store);
  store.store_latest := Some backend

(* Each classifier keeps a receiver through its final usage
   write; stop waits for the watch to close. *)
let conversation_backend_stop ~wait_closed store =
  match conversation_backend_retire store with
  | Some active -> wait_closed active
  | None -> ()

let conversation_backend_is_current_for_thread backend store =
  match !(store.store_latest) with
  | Some current -> current == backend
  | None -> false

(* The outer Arc identifies a selection.  The catalog can reuse
   the inner ModelInfo when A is selected again after B, but its
   old scores must stay retired. *)
let conversation_backend_matches backend revision model =
  backend.backend_revision = revision
  && (match backend.backend_model with
      | Some selected -> selected.model_identity = model.model_identity
      | None -> false)
  && conversation_backend_is_active backend

(* A review can only read a matching cache, never create or
   replace one. *)
let conversation_backend_for_review store ~sampling_model_current revision
    sampling_model =
  if not sampling_model_current then None
  else
    match (revision, !(store.store_latest)) with
    | Some revision, Some latest ->
        let backend =
          if revision < latest.backend_revision then store.store_turn_backend
          else Some latest
        in
        (match backend with
         | Some backend
           when conversation_backend_matches backend revision sampling_model ->
             Some backend
         | _ -> None)
    | _ -> None

(* Starts fresh score and history state while preserving the
   thread's admission limit. *)
let conversation_backend_for_selection backend revision model =
  { backend_revision = revision;
    backend_model = model;
    backend_progress =
      V.score_progress_new
        (Option.map adapt_metrics backend.backend_metrics)
        backend.backend_progress.V.progress_actions;
    backend_history = ref None;
    backend_sampler = backend.backend_sampler;
    backend_capacity = backend.backend_capacity;
    backend_generation = { generation_alive = true };
    backend_active = backend.backend_active;
    backend_metrics = backend.backend_metrics }

let conversation_backend_for_action store model =
  match (store.store_turn_revision, !(store.store_latest)) with
  | Some revision, Some latest ->
      if not (conversation_backend_is_active latest) then None
      else
        (* A yielded cell can start a tool after a newer selection
           has begun scoring.  It still shares action accounting,
           but cannot install the thread's cache. *)
        let selected = store.store_is_current_model model in
        let current = selected && revision >= latest.backend_revision in
        let retained =
          if current then None
          else
            match store.store_turn_backend with
            | Some backend
              when conversation_backend_matches backend revision model ->
                Some backend
            | _ -> None
        in
        (match retained with
         | Some backend -> Some backend
         | None ->
             let backend =
               if conversation_backend_matches latest revision model then latest
               else begin
                 let backend =
                   conversation_backend_for_selection latest revision
                     (Some model)
                 in
                 if current then store.store_latest := Some backend;
                 backend
               end
             in
             (* A delayed tool must preserve the selected model's
                cache on an older turn.  The first tool still
                attaches the shared action state for cleanup. *)
             if selected || Option.is_none store.store_turn_backend then
               store.store_turn_backend <- Some backend;
             Some backend)
  | _ -> None

type reservation = {
  reservation_index : int;
  reservation_history : completed_conversation option ref;
  reservation_sampler : luna_sampler;
  reservation_capacity : capacity;
  mutable reservation_permit_held : bool;
  reservation_generation : generation;
  reservation_active : active_watch;
}

let reservation_release_permit reservation =
  if reservation.reservation_permit_held then begin
    reservation.reservation_permit_held <- false;
    reservation.reservation_capacity.capacity_permits <-
      reservation.reservation_capacity.capacity_permits + 1
  end

(* Keep observation order and admission atomic, including when
   only one slot remains. *)
let conversation_backend_reserve backend observe =
  let index = observe () in
  let reservation =
    if backend.backend_capacity.capacity_permits <= 0 then
      Error Err_queue_full
    else begin
      backend.backend_capacity.capacity_permits <-
        backend.backend_capacity.capacity_permits - 1;
      Ok
        { reservation_index = index;
          reservation_history = backend.backend_history;
          reservation_sampler = backend.backend_sampler;
          reservation_capacity = backend.backend_capacity;
          reservation_permit_held = true;
          reservation_generation = backend.backend_generation;
          reservation_active = backend.backend_active }
    end
  in
  (index, reservation)

type conversation_request = {
  request_evidence_profile : string;
  request_sampling : luna_sampling_request;
  request_max_input_tokens : int;
  request_reset_token_limit : int;
  request_authorization : score_authorization;
  request_thread_id : string;
  request_ready : (sampled_score, luna_sampler_error) result -> bool;
  request_metrics : metrics option;
  request_pending_score : V.pending_score;
  request_sampled_at : float;
  (* LunaSamplingRequest::prepare_retained (request.rs, round 29
     delegate shape) against the forked state. *)
  request_prepare_retained :
    conversation_state -> int -> prepared_request option;
}

(* Owns an admitted history fork and its permit until execution
   completes or it is dropped. *)
type prepared_conversation = {
  prepared_reservation : reservation;
  mutable prepared_request : prepared_request;
  prepared_sampling : luna_sampling_request;
  prepared_key : reuse_key;
  prepared_authorization : score_authorization;
  prepared_fresh_tokens : int option;
  prepared_state : conversation_state;
  prepared_thread_id : string;
  prepared_ready : (sampled_score, luna_sampler_error) result -> bool;
  prepared_metrics : metrics option;
  prepared_pending_score : V.pending_score;
  prepared_sampled_at : float;
}

let reservation_validate_authorization reservation authorization thread_id
    pending =
  let active () =
    reservation.reservation_active.active_value
    && reservation.reservation_generation.generation_alive
  in
  if not (active ()) then Error Err_superseded
  else
    let current = authorization.auth_is_current thread_id in
    if (not (active ())) || V.pending_score_is_expired pending then
      Error Err_superseded
    else
      match current with
      | Ok true -> Ok ()
      | Ok false -> Error Err_superseded
      | Error _ -> Error Err_root_evidence_unavailable

let reservation_prepare reservation request =
  request.request_sampling.sampling_pending_score <-
    Some request.request_pending_score;
  match
    reservation_validate_authorization reservation request.request_authorization
      request.request_thread_id request.request_pending_score
  with
  | Error error ->
      ignore (request.request_ready (Error error));
      reservation_release_permit reservation;
      None
  | Ok () ->
      let key =
        { key_authorization = request.request_authorization.auth_identity;
          key_profile = request.request_evidence_profile;
          key_instructions = request.request_sampling.sampling_instructions;
          key_parent_compaction =
            Option.map
              (fun item -> item.item_text)
              request.request_sampling.sampling_parent_compaction }
      in
      (* Delayed preparation must never import a later action's
         evidence. *)
      let previous =
        match !(reservation.reservation_history) with
        | Some previous
          when previous.completed_index < reservation.reservation_index
               && previous.completed_key = key ->
            Some previous
        | _ -> None
      in
      let fresh_tokens =
        Option.bind previous (fun p -> p.completed_fresh_tokens)
      in
      let state =
        match
          Option.bind previous (fun p -> p.completed_state.state_snapshot)
        with
        | Some snapshot -> conversation_state_from snapshot
        | None -> conversation_state_default ()
      in
      let had_history = Option.is_some state.state_snapshot in
      let reported_prefix =
        Option.bind state.state_snapshot (fun checkpoint ->
            checkpoint.checkpoint_history.retained_reported_tokens)
      in
      let review_request =
        match
          request.request_prepare_retained state request.request_max_input_tokens
        with
        | Some prepared
          when prepared_fits_reset_limit prepared
                 request.request_reset_token_limit reported_prefix fresh_tokens ->
            Some prepared
        | _ ->
            if not had_history then None
            else begin
              state.state_snapshot <- None;
              state.state_completed_reviews <- 0;
              state.state_cursor <- None;
              request.request_prepare_retained state
                request.request_max_input_tokens
            end
      in
      (match review_request with
       | None ->
           ignore (request.request_ready (Error Err_input_too_large));
           reservation_release_permit reservation;
           None
       | Some review_request ->
           L.record_section_costs request.request_metrics
             review_request.prepared_section_costs;
           L.record_request_tokens request.request_metrics
             review_request.prepared_existing_context_tokens
             review_request.prepared_input_tokens;
           Some
             { prepared_reservation = reservation;
               prepared_request = review_request;
               prepared_sampling = request.request_sampling;
               prepared_key = key;
               prepared_authorization = request.request_authorization;
               prepared_fresh_tokens = fresh_tokens;
               prepared_state = state;
               prepared_thread_id = request.request_thread_id;
               prepared_ready = request.request_ready;
               prepared_metrics = request.request_metrics;
               prepared_pending_score = request.request_pending_score;
               prepared_sampled_at = request.request_sampled_at })

type prepared_run_host = {
  (* Biased select: active.changed, then pending expiry, then
     sample_retained; None where an earlier arm wins or sampling
     returns no history. *)
  prh_sample_retained :
    luna_sampler -> conversation_sample ->
    ((sampled_score, luna_sampler_error) result -> bool) ->
    retained_history option;
}

(* Publishes the first score, then drains and commits only valid
   completed history. *)
let prepared_conversation_run host prepared =
  let reservation = prepared.prepared_reservation in
  active_subscribe reservation.reservation_active;
  (* A caller can retain prepared input while authorization or
     admission expires. *)
  let authorization =
    reservation_validate_authorization reservation
      prepared.prepared_authorization prepared.prepared_thread_id
      prepared.prepared_pending_score
  in
  let history_superseded =
    match !(reservation.reservation_history) with
    | Some history -> history.completed_index > reservation.reservation_index
    | None -> false
  in
  let finish () =
    active_drop_receiver reservation.reservation_active;
    (* The permit is released only after completion and commit,
       not after the early score. *)
    reservation_release_permit reservation
  in
  (* Keep requests that can still contribute either a score or
     retained history. *)
  let inspected =
    V.score_progress_inspect
      prepared.prepared_pending_score.V.pending_progress None
  in
  if
    history_superseded
    && (match inspected.V.cached_sampled_at with
        | Some sampled_at -> sampled_at > prepared.prepared_sampled_at
        | None -> false)
  then begin
    ignore (prepared.prepared_ready (Error Err_superseded));
    finish ()
  end
  else
    match authorization with
    | Error error ->
        ignore (prepared.prepared_ready (Error error));
        finish ()
    | Ok () ->
        let cursor = prepared.prepared_request.prepared_cursor in
        let pending_truncations = prepared.prepared_request.prepared_truncations in
        prepared.prepared_request.prepared_truncations <- [];
        prepared.prepared_sampling.sampling_usage <-
          Some
            { usage_thread_id = prepared.prepared_thread_id;
              usage_parent_turn_id =
                prepared.prepared_sampling.sampling_parent_turn_id;
              usage_active = reservation.reservation_active };
        let sample =
          { sample_input = prepared.prepared_request;
            sample_sampling = prepared.prepared_sampling }
        in
        let history =
          host.prh_sample_retained reservation.reservation_sampler sample
            prepared.prepared_ready
        in
        (match history with
         | Some history
           when (match
                   prepared.prepared_authorization.auth_is_current
                     prepared.prepared_thread_id
                 with
                 | Ok true -> true
                 | _ -> false)
                && reservation.reservation_active.active_value
                && reservation.reservation_generation.generation_alive ->
             let truncations = V.classification_truncations_new () in
             V.classification_truncations_extend truncations pending_truncations;
             V.classification_truncations_emit truncations
               (Option.map adapt_metrics prepared.prepared_metrics);
             let fresh_tokens =
               if prepared.prepared_state.state_completed_reviews = 0 then
                 history.retained_reported_tokens
               else prepared.prepared_fresh_tokens
             in
             prepared.prepared_state.state_completed_reviews <-
               prepared.prepared_state.state_completed_reviews + 1;
             prepared.prepared_state.state_cursor <- Some cursor;
             prepared.prepared_state.state_snapshot <-
               Some
                 { checkpoint_history = history;
                   checkpoint_cursor = prepared.prepared_state.state_cursor;
                   checkpoint_completed_reviews =
                     prepared.prepared_state.state_completed_reviews };
             (match !(reservation.reservation_history) with
              | Some previous
                when previous.completed_index >= reservation.reservation_index ->
                  ()
              | _ ->
                  reservation.reservation_history :=
                    Some
                      { completed_index = reservation.reservation_index;
                        completed_key = prepared.prepared_key;
                        completed_fresh_tokens = fresh_tokens;
                        completed_state = prepared.prepared_state })
         | _ -> ());
        finish ()

(* ---- observation.rs ---- *)

type mcp_tool_info = {
  mcp_server_name : string;
  mcp_connector_id : string option;
  mcp_tool_name : string;
  mcp_resource_uri : string option;
}

type observation_input = {
  obs_tool_name : V.tool_name;
  obs_call_id : string;
  obs_turn_id : string;
  obs_thread_id : string;
  obs_root_turn_id : string option;
  obs_payload : V.tool_payload;
  obs_source : V.tool_call_source;
  obs_mcp_tool : mcp_tool_info option;
  obs_serving_assessment_present : bool;
  obs_sampling_model : catalog_model;
  obs_context_mode : V.guardian_context_mode;
  obs_guardian_probe : bool option;
  obs_originating_item_id : string option;
}

let observation_tool_start_input input =
  { V.input_call_id = input.obs_call_id;
    V.input_tool_name = input.obs_tool_name;
    V.input_payload = input.obs_payload;
    V.input_source = input.obs_source;
    V.input_originating_item_id = input.obs_originating_item_id;
    V.input_guardian_probe = input.obs_guardian_probe;
    V.input_sampling_model = input.obs_sampling_model.model_slug;
    V.input_thread_id = input.obs_thread_id;
    V.input_turn_id = input.obs_turn_id }

type thread_context = { ctx_manager_id : string; ctx_thread_id : string }

type classification_capture = {
  cap_probe_comparison : V.probe_comparison option;
  cap_reservation : reservation;
  cap_classification_started_ms : int;
  cap_decisions_sampler_present : bool;
  cap_guardian_config : V.guardian_v2_config;
  cap_conversation : conversation_backend;
  cap_parent_model : catalog_model option;
  cap_metrics : metrics option;
  cap_analytics_present : bool;
  cap_sampled_at : float;
  cap_tool_call_index : int;
  cap_thread_id : string;
  cap_turn_id : string;
  cap_root_turn_id : string option;
  cap_cyber_access_program : string option;
  cap_parent_response_id : string option;
  cap_manager_id : string;
  cap_thread : thread_context;
  cap_guardian_provider_present : bool;
  cap_context_mode : V.guardian_context_mode;
  cap_parent_compaction : response_item option;
  cap_max_input_tokens : int;
  cap_call_id : string;
  cap_mcp_tool : mcp_tool_info option;
  cap_planned_action : string;
  cap_sync_reviews : string list;
  cap_authorization_version : string;
  cap_history_id : string;
  cap_local_trusted_skill_paths : string list;
  cap_node_repl_images : string list;
  cap_root_snapshot : string option;
  cap_score_authorization : score_authorization;
}

type observation_host = {
  oh_now_ms : unit -> int;
  oh_get_sampler : unit -> luna_sampler option;
  oh_get_guardian_config : unit -> V.guardian_v2_config option;
  oh_store : backend_store;
  oh_get_turn_config : unit -> bool option;
  (* Some guardian_provider_present *)
  oh_parse_thread_id : string -> (string, string) result;
  oh_upgrade_thread_manager : unit -> string option;
  oh_get_thread : string -> string -> (thread_context, string) result;
  oh_needs_catalog_initialization : unit -> bool;
  oh_thread_full_access : thread_context -> bool;
  oh_approvals_reviewer : thread_context -> string -> V.approvals_reviewer;
  oh_disables_all_guardian_scoring : thread_context -> bool;
  oh_explicit_classifier_model :
    unit -> (catalog_model option, string) result;
  oh_policy_for_model :
    V.guardian_v2_config -> catalog_model -> S.guardian_model_policy;
  oh_constrain_guardian_policy :
    S.guardian_model_policy -> string -> S.guardian_model_policy;
  oh_set_enabled_if_current : catalog_model -> bool -> unit;
  oh_emit_warning : string -> string option -> string -> unit;
  oh_record_span_index : int -> unit;
  oh_analytics_present : unit -> bool;
  oh_sampled_at : unit -> float;
  oh_cyber_access_program : unit -> string option;
  oh_parent_response_id : unit -> string option;
  oh_live_requirements_constrain :
    thread_context -> S.guardian_model_policy -> string ->
    S.guardian_model_policy;
  oh_with_classifier_defaults :
    V.guardian_v2_config -> catalog_model ->
    (V.guardian_v2_config, string) result;
  oh_enable_image_capture : unit -> unit;
  oh_effective_input_token_limit : catalog_model -> int;
  oh_select_parent_compaction :
    V.guardian_context_mode -> V.guardian_v2_config -> luna_sampler ->
    (response_item option, V.parent_compaction_error) result;
  oh_snapshot_sync_reviews : unit -> string list;
  oh_authorization_version : unit -> string;
  oh_history_id : unit -> string;
  oh_trusted_skill_paths : string -> string list;
  oh_node_repl_images : unit -> string list;
  oh_guardian_root_snapshot : thread_context -> (string option, string) result;
  oh_permissions : unit -> score_authorization option;
  oh_decisions_sampler_present : unit -> bool;
  oh_spawn_classification : classification_capture -> unit;
  oh_log_event : (string * string) list -> unit;
  oh_classification_warn : (string * string) list -> unit;
}

let observation_is_js_execution input =
  match input.obs_mcp_tool with
  | None -> false
  | Some info ->
      S.is_node_repl_backed_connector ~server:info.mcp_server_name
        ~connector_id:info.mcp_connector_id
      &&
      if info.mcp_server_name = "codex_apps" then
        match info.mcp_resource_uri with
        | Some uri ->
            let trimmed =
              let rec strip_front s =
                if String.length s > 0 && s.[0] = '/' then
                  strip_front (String.sub s 1 (String.length s - 1))
                else s
              in
              let rec strip_back s =
                if String.length s > 0 && s.[String.length s - 1] = '/' then
                  strip_back (String.sub s 0 (String.length s - 1))
                else s
              in
              strip_back (strip_front uri)
            in
            let last =
              match String.rindex_opt trimmed '/' with
              | Some i ->
                  String.sub trimmed (i + 1) (String.length trimmed - i - 1)
              | None -> trimmed
            in
            last = "js"
        | None -> false
      else info.mcp_tool_name = "js"

let observation_lookup_thread host input =
  match host.oh_parse_thread_id input.obs_thread_id with
  | Error error -> Error error
  | Ok parsed -> (
      match host.oh_upgrade_thread_manager () with
      | None -> Error "thread manager is unavailable"
      | Some manager -> host.oh_get_thread manager parsed)

(* Hosted recovery: only an explicit guardian provider with an
   uninitialized inference catalog looks the thread up early. *)
let observation_early_recovery host input sampler has_explicit_provider =
  let needs_recovery =
    has_explicit_provider && host.oh_needs_catalog_initialization ()
  in
  if not needs_recovery then (None, None)
  else
    let context = observation_lookup_thread host input in
    let early_scoring_allowed =
      match context with
      | Ok thread ->
          let scoring_allowed =
            V.background_scoring_allowed
              (host.oh_approvals_reviewer thread input.obs_turn_id)
              (fun () -> host.oh_thread_full_access thread)
          in
          if
            scoring_allowed
            && not (host.oh_disables_all_guardian_scoring thread)
          then
            ignore
              (luna_sampler_retry_catalog_initialization_in_background sampler);
          Some scoring_allowed
      | Error _ -> None
    in
    (Some context, early_scoring_allowed)

type policy_derivation = {
  derived_classifier_model : catalog_model option;
  derived_scoring_config_model : catalog_model;
  derived_policy : S.guardian_model_policy;
  derived_scope : S.guardian_scope option;
  derived_wrapper_mode : S.guardian_review_mode;
}

let observation_policy_and_scope host input guardian_config
    has_explicit_provider =
  match host.oh_explicit_classifier_model () with
  | Error error -> Error error
  | Ok classifier_model ->
      (* Hosted Guardian always provides its own classifier
         metadata or fails; only ordinary Codex uses the parent
         model's Guardian V2 defaults. *)
      let scoring_config_model =
        Option.value classifier_model ~default:input.obs_sampling_model
      in
      let policy =
        host.oh_policy_for_model guardian_config scoring_config_model
      in
      let policy =
        if has_explicit_provider then
          host.oh_constrain_guardian_policy policy
            input.obs_sampling_model.model_slug
        else policy
      in
      if not (S.scoring_enabled policy) then
        host.oh_set_enabled_if_current input.obs_sampling_model false;
      let scope =
        match input.obs_mcp_tool with
        | Some info ->
            Some
              (S.guardian_scope_for_mcp_connector ~server:info.mcp_server_name
                 ~connector_id:info.mcp_connector_id)
        | None -> (
            let multi_agent =
              if guardian_config.V.config_review_multi_agent_calls then
                S.guardian_scope_for_multi_agent_tool
                  ~name:input.obs_tool_name.V.name
                  ~tool_namespace:input.obs_tool_name.V.namespace
                  ~namespace:guardian_config.V.config_multi_agent_namespace
                  ~is_default_namespace:
                    (V.tool_name_is_default_namespace input.obs_tool_name)
              else None
            in
            match multi_agent with
            | Some _ -> multi_agent
            | None ->
                S.guardian_scope_for_tool ~name:input.obs_tool_name.V.name
                  ~namespace:input.obs_tool_name.V.namespace
                  ~is_default_namespace:
                    (V.tool_name_is_default_namespace input.obs_tool_name))
      in
      (* Mandatory review constraints must not turn transparent
         catalog wrappers into actions.  The legacy all-tools
         policy still scores wrappers through other_tools. *)
      let wrapper_mode =
        match scoring_config_model.model_guardian with
        | Some catalog -> catalog.S.other_tools
        | None -> policy.S.other_tools
      in
      Ok
        { derived_classifier_model = classifier_model;
          derived_scoring_config_model = scoring_config_model;
          derived_policy = policy;
          derived_scope = scope;
          derived_wrapper_mode = wrapper_mode }

let observation_wrapper_gate input derived =
  Option.is_none derived.derived_scope
  && V.tool_name_is_default_namespace input.obs_tool_name
  && input.obs_tool_name.V.name = "exec"
  && (match input.obs_payload with V.Payload_custom _ -> true | _ -> false)
  && input.obs_source = V.Source_direct
  && derived.derived_wrapper_mode = S.Review_disabled

let observation_unscored host input conversation policy =
  let progress = conversation.backend_progress in
  let observe () =
    V.score_progress_observe progress (observation_tool_start_input input)
  in
  match policy.S.unscored_action with
  | S.Unscored_ignore
    when conversation_backend_is_current_for_thread conversation host.oh_store ->
      (* An older policy cannot hide actions from the current
         policy's cache. *)
      ()
  | S.Unscored_ignore | S.Unscored_age_score ->
      let index = observe () in
      (* Unscored permission widening must not reuse an earlier
         approval score. *)
      if
        V.tool_name_is_default_namespace input.obs_tool_name
        && input.obs_tool_name.V.name = "exec_command"
      then
        (match input.obs_payload with
         | V.Payload_function arguments -> (
             match PS.json_parse arguments with
             | Ok json
               when PS.json_get_field json "sandbox_permissions"
                    = Some (PS.Json_string "with_additional_permissions") ->
                 V.score_progress_invalidate progress index
             | _ -> ())
         | _ -> ())
  | S.Unscored_invalidate_score ->
      let index = observe () in
      V.score_progress_invalidate progress index

let observation_record_failure host input metrics probe duration_ms outcome
    failure_reason =
  L.record_classification ~log_event:host.oh_log_event
    ~warn:host.oh_classification_warn metrics probe input.obs_context_mode
    duration_ms outcome None failure_reason

(* Use the live reviewer, not the startup config or per-app
   reviewer overrides. *)
let observation_skip_scoring host input thread early_scoring_allowed =
  match early_scoring_allowed with
  | Some allowed -> not allowed
  | None ->
      host.oh_thread_full_access thread
      || host.oh_approvals_reviewer thread input.obs_turn_id
         = V.Reviewer_user

(* Keep live mandatory review gates without replacing the
   captured instructions. *)
let observation_permitted_recheck host input thread policy scope =
  let permitted =
    host.oh_live_requirements_constrain thread policy
      input.obs_sampling_model.model_slug
  in
  V.scores_tool permitted input.obs_tool_name input.obs_payload scope

type compaction_action =
  | Compaction_action_ok of response_item option * string
  | Compaction_action_failed of {
      failed_outcome : string;
      failed_reason : string option;
      failed_oversized : bool;
      failed_invalidate_first : bool;
      failed_warning : string option;
    }

let observation_compaction_and_action host input guardian_config sampler
    classifier_model =
  let max_input_tokens =
    match classifier_model with
    | Some model -> host.oh_effective_input_token_limit model
    | None -> luna_sampler_max_input_tokens sampler
  in
  match
    host.oh_select_parent_compaction input.obs_context_mode guardian_config
      sampler
  with
  | Error error ->
      let outcome, failure_reason, invalidate_first =
        match error with
        | V.Compaction_requires_sync -> ("skipped", None, true)
        | V.Compaction_serialization ->
            ("failure", Some "parent_compaction_serialization", false)
        | V.Compaction_oversized ->
            ("failure", Some "parent_compaction_oversized", false)
        | V.Compaction_unusable ->
            ("failure", Some "parent_compaction_unusable", false)
      in
      ( max_input_tokens,
        Compaction_action_failed
          { failed_outcome = outcome;
            failed_reason = failure_reason;
            failed_oversized = false;
            failed_invalidate_first = invalidate_first;
            failed_warning = None } )
  | Ok parent_compaction -> (
      match
        V.guardian_action_render ~tool_name:input.obs_tool_name
          ~payload:input.obs_payload guardian_config.V.config_max_action_tokens
      with
      | Ok planned_action ->
          (max_input_tokens, Compaction_action_ok (parent_compaction, planned_action))
      | Error (V.Action_too_large _) ->
          ( max_input_tokens,
            Compaction_action_failed
              { failed_outcome = "failure";
                failed_reason = Some "input_too_large";
                failed_oversized = true;
                failed_invalidate_first = false;
                failed_warning = None } )
      | Error error ->
          ( max_input_tokens,
            Compaction_action_failed
              { failed_outcome = "failure";
                failed_reason = Some "action_serialization_error";
                failed_oversized = false;
                failed_invalidate_first = false;
                failed_warning =
                  Some
                    ("Guardian V2 action serialization failed: "
                    ^ V.action_render_error_to_string error) } ))

(* Snapshot before spawning so a delayed sample cannot see later
   reviews; root evidence is captured before background metadata
   resolution or model I/O. *)
let observation_capture_and_spawn host input conversation reservation index
    guardian_config classifier_model parent_compaction planned_action
    max_input_tokens thread probe metrics sampled_at started_ms
    has_explicit_provider analytics_present cyber_access_program
    parent_response_id =
  let sync_reviews = host.oh_snapshot_sync_reviews () in
  let authorization_version = host.oh_authorization_version () in
  let history_id = host.oh_history_id () in
  let local_trusted_skill_paths = host.oh_trusted_skill_paths input.obs_turn_id in
  let node_repl_images =
    if guardian_config.V.config_transcript.V.transcript_include_images then
      host.oh_node_repl_images ()
    else []
  in
  let root_snapshot =
    if input.obs_context_mode <> V.Mode_legacy then
      match host.oh_guardian_root_snapshot thread with
      | Ok snapshot -> Ok snapshot
      | Error _ -> Error ()
    else Ok None
  in
  match root_snapshot with
  | Error () ->
      V.score_progress_fail_closed conversation.backend_progress sampled_at index;
      observation_record_failure host input metrics probe
        (max 0 (host.oh_now_ms () - started_ms))
        "failure" (Some "root_evidence_unavailable");
      reservation_release_permit reservation
  | Ok root_snapshot -> (
      match host.oh_permissions () with
      | None ->
          V.score_progress_fail_closed conversation.backend_progress sampled_at
            index;
          observation_record_failure host input metrics probe
            (max 0 (host.oh_now_ms () - started_ms))
            "failure" (Some "permission_resolution_error");
          reservation_release_permit reservation
      | Some score_authorization ->
          ignore classifier_model;
          host.oh_spawn_classification
            { cap_probe_comparison = probe;
              cap_reservation = reservation;
              cap_classification_started_ms = started_ms;
              cap_decisions_sampler_present =
                host.oh_decisions_sampler_present ();
              cap_guardian_config = guardian_config;
              cap_conversation = conversation;
              cap_parent_model = Some input.obs_sampling_model;
              cap_metrics = metrics;
              cap_analytics_present = analytics_present;
              cap_sampled_at = sampled_at;
              cap_tool_call_index = index;
              cap_thread_id = input.obs_thread_id;
              cap_turn_id = input.obs_turn_id;
              cap_root_turn_id = input.obs_root_turn_id;
              cap_cyber_access_program = cyber_access_program;
              cap_parent_response_id = parent_response_id;
              cap_manager_id = thread.ctx_manager_id;
              cap_thread = thread;
              cap_guardian_provider_present = has_explicit_provider;
              cap_context_mode = input.obs_context_mode;
              cap_parent_compaction = parent_compaction;
              cap_max_input_tokens = max_input_tokens;
              cap_call_id = input.obs_call_id;
              cap_mcp_tool = input.obs_mcp_tool;
              cap_planned_action = planned_action;
              cap_sync_reviews = sync_reviews;
              cap_authorization_version = authorization_version;
              cap_history_id = history_id;
              cap_local_trusted_skill_paths = local_trusted_skill_paths;
              cap_node_repl_images = node_repl_images;
              cap_root_snapshot = root_snapshot;
              cap_score_authorization = score_authorization })

let observation_score_tool host input =
  (* Polling a code cell does not introduce another action or age
     its score. *)
  if
    V.tool_name_is_default_namespace input.obs_tool_name
    && input.obs_tool_name.V.name = "wait"
  then ()
  else
    let started_ms = host.oh_now_ms () in
    match (host.oh_get_sampler (), host.oh_get_guardian_config ()) with
    | None, _ | _, None -> ()
    | Some sampler, Some guardian_config -> (
        match conversation_backend_for_action host.oh_store input.obs_sampling_model with
        | None -> ()
        | Some conversation ->
            let progress = conversation.backend_progress in
            (* Count execution attempts even when policy disables
               background scoring. *)
            if observation_is_js_execution input then
              V.score_progress_observe_js_execution progress;
            (match host.oh_get_turn_config () with
             | None -> V.score_progress_clear_score progress
             | Some has_explicit_provider ->
                 if input.obs_serving_assessment_present then begin
                   let index =
                     V.score_progress_observe progress
                       (observation_tool_start_input input)
                   in
                   V.score_progress_invalidate progress index
                 end
                 else
                   let probe =
                     Some
                       (V.probe_comparison_capture
                          (observation_tool_start_input input))
                   in
                   let early_context, early_scoring_allowed =
                     observation_early_recovery host input sampler
                       has_explicit_provider
                   in
                   (match
                      observation_policy_and_scope host input guardian_config
                        has_explicit_provider
                    with
                    | Error error ->
                        V.score_progress_clear_score progress;
                        host.oh_emit_warning input.obs_thread_id
                          (Some input.obs_turn_id) error
                    | Ok derived ->
                        if observation_wrapper_gate input derived then ()
                        else if
                          not
                            (V.scores_tool derived.derived_policy
                               input.obs_tool_name input.obs_payload
                               derived.derived_scope)
                        then
                          observation_unscored host input conversation
                            derived.derived_policy
                        else
                          let metrics = conversation.backend_metrics in
                          let analytics_present = host.oh_analytics_present () in
                          let sampled_at = host.oh_sampled_at () in
                          let index, reservation =
                            conversation_backend_reserve conversation (fun () ->
                                V.score_progress_observe progress
                                  (observation_tool_start_input input))
                          in
                          host.oh_record_span_index index;
                          let cyber_access_program =
                            host.oh_cyber_access_program ()
                          in
                          let parent_response_id =
                            host.oh_parent_response_id ()
                          in
                          (match reservation with
                           | Error error ->
                               V.score_progress_fail_closed progress sampled_at
                                 index;
                               observation_record_failure host input metrics
                                 probe
                                 (max 0 (host.oh_now_ms () - started_ms))
                                 "failure"
                                 (Some
                                    (luna_sampler_error_failure_reason error))
                           | Ok reservation ->
                               let thread_context =
                                 match early_context with
                                 | Some context -> context
                                 | None -> observation_lookup_thread host input
                               in
                               (match thread_context with
                                | Error error ->
                                    V.score_progress_invalidate progress index;
                                    observation_record_failure host input
                                      metrics probe
                                      (max 0 (host.oh_now_ms () - started_ms))
                                      "failure"
                                      (Some "thread_context_error");
                                    host.oh_emit_warning input.obs_thread_id
                                      (Some input.obs_turn_id)
                                      ("Guardian V2 risk scoring failed: "
                                      ^ error);
                                    reservation_release_permit reservation
                                | Ok thread ->
                                    if
                                      observation_skip_scoring host input
                                        thread early_scoring_allowed
                                    then begin
                                      (* A skipped call invalidates older
                                         scores, including ones still in
                                         flight. *)
                                      V.score_progress_invalidate progress
                                        index;
                                      reservation_release_permit reservation
                                    end
                                    else if
                                      not
                                        (observation_permitted_recheck host
                                           input thread derived.derived_policy
                                           derived.derived_scope)
                                    then begin
                                      V.score_progress_invalidate progress
                                        index;
                                      V.score_progress_clear_score progress;
                                      reservation_release_permit reservation
                                    end
                                    else begin
                                      host.oh_set_enabled_if_current
                                        input.obs_sampling_model true;
                                      match
                                        host.oh_with_classifier_defaults
                                          guardian_config
                                          derived.derived_scoring_config_model
                                      with
                                      | Error error ->
                                          V.score_progress_fail_closed progress
                                            sampled_at index;
                                          observation_record_failure host input
                                            metrics probe
                                            (max 0
                                               (host.oh_now_ms () - started_ms))
                                            "failure"
                                            (Some "configuration_error");
                                          host.oh_emit_warning
                                            input.obs_thread_id
                                            (Some input.obs_turn_id) error;
                                          reservation_release_permit reservation
                                      | Ok guardian_config ->
                                          if
                                            guardian_config.V.config_transcript
                                              .V.transcript_include_images
                                          then host.oh_enable_image_capture ();
                                          let max_input_tokens, action =
                                            observation_compaction_and_action
                                              host input guardian_config sampler
                                              derived.derived_classifier_model
                                          in
                                          (match action with
                                           | Compaction_action_failed failed ->
                                               if failed.failed_invalidate_first
                                               then
                                                 V.score_progress_invalidate
                                                   progress index;
                                               if failed.failed_oversized then
                                                 V.score_progress_mark_oversized
                                                   progress input.obs_call_id
                                                   index;
                                               V.score_progress_fail_closed
                                                 progress sampled_at index;
                                               observation_record_failure host
                                                 input metrics probe
                                                 (max 0
                                                    (host.oh_now_ms ()
                                                   - started_ms))
                                                 failed.failed_outcome
                                                 failed.failed_reason;
                                               (match failed.failed_warning with
                                                | Some warning ->
                                                    host.oh_emit_warning
                                                      input.obs_thread_id
                                                      (Some input.obs_turn_id)
                                                      warning
                                                | None -> ());
                                               reservation_release_permit
                                                 reservation
                                           | Compaction_action_ok
                                               (parent_compaction, planned_action)
                                             ->
                                               observation_capture_and_spawn
                                                 host input conversation
                                                 reservation index
                                                 guardian_config
                                                 derived.derived_classifier_model
                                                 parent_compaction planned_action
                                                 max_input_tokens thread probe
                                                 metrics sampled_at started_ms
                                                 has_explicit_provider
                                                 analytics_present
                                                 cyber_access_program
                                                 parent_response_id)
                                    end)))))
