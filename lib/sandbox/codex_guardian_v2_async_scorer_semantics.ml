(* Completeness deepening round 29 (sandbox): guardian-v2
   async-scorer small-file cluster (2026-12-25).  Census at
   de4f3ea3 vs upstream 52baeae: remaining plan-only 0 (round 4,
   re-verified; platform arms stay labelled unverified, never
   fake-green).  guardian-v3 production completed in round 28;
   the next sweep candidate named there was guardian-v2
   async_scorer.  This module deepens 50 bodies semantic 1:1
   under upstream names: lib.rs install 1; coverage.rs 2
   (background_scoring_allowed, scores_tool); action.rs render 1;
   config.rs 8 (resolve, explicit_guardian_classifier_model,
   with_classifier_defaults, policy_for_model, with_model_defaults,
   from_overrides, render_classifier_instructions, bounded_tokens);
   score.rs 12 (PendingScore::{is_expired, expired},
   GuardianV2ScoreProgress::{new, observe, observe_js_execution,
   invalidate, mark_oversized, finish, publish, fail_closed,
   clear_score, inspect}); trusted_skills.rs 4
   (TrustedSkillRoots::{from_config, trusted_skill_path},
   TrustedSkillInvocations::{record, into_paths});
   truncation.rs 3 (ClassificationTruncations::{record, emit,
   extend}); wrapper_lag.rs 5 (WrapperLag::{record, finish,
   pending_discount, get, discount}); probe_shadow.rs 2
   (ProbeComparison::{capture, record}); parent_compaction.rs 2
   (select_parent_compaction, encrypted_parent_compaction);
   request.rs 2 (prepare_retained, fits_reset_limit);
   startup.rs 4 (decisions_sampler, decisions_api_key,
   valid_implicit_decisions_key, sampler_config);
   trusted_tools.rs 4 (trusted_tool_context,
   is_home_owned_plugin_capability, trusted_user_config_source,
   is_home_owned_path).
   Host effects (extension registry, config layers, catalog,
   filesystem canonicalize/read, metrics/tracing, watch channel,
   auth managers, environment lookup, sampler setup/finish,
   elastic budget enforcement) enter as injected inputs; the
   decision order, bounds, wording and state transitions execute
   for real.  No platform arms; platform_verified = false.
   Approximations: usize saturates at OCaml max_int; SystemTime /
   DateTime sampled_at is a float second count compared only;
   ScoreAuthorization, policy loader, elastic config and sampler
   config payloads are opaque host projections; String.trim stands
   in for Rust Unicode trim; JSON numbers keep their lexeme (via
   Codex_guardian_reviewer_prompt_shadow_semantics) so config-entry
   equality is lexeme equality; the fedramp key predicate and the
   bundled classifier instructions are injected rather than copied
   (credential-shaped prefixes are never reproduced here).
   ococ overlap registered only: no ococ guardian-v2 async scorer,
   cached-score, wrapper-lag or trusted skill/tool code. *)

let platform_verified = false
let deepened_count = 50

module PS = Codex_guardian_reviewer_prompt_shadow_semantics
module S = Codex_guardian_session
module CP = Codex_guardian_context_preparation

(* ---- shared helpers / projections ---- *)

let sat_add a b = if a > max_int - b then max_int else a + b
let sat_sub a b = if a < b then 0 else a - b

let starts_with ~prefix s =
  String.length s >= String.length prefix
  && String.sub s 0 (String.length prefix) = prefix

let ends_with ~suffix s =
  String.length s >= String.length suffix
  && String.sub s (String.length s - String.length suffix)
       (String.length suffix)
     = suffix

(* Path::join for the relative joins used below; an absolute right
   side replaces, as upstream. *)
let path_join root rel =
  if starts_with ~prefix:"/" rel then rel
  else if root = "" then rel
  else if ends_with ~suffix:"/" root then root ^ rel
  else root ^ "/" ^ rel

(* Path::starts_with is component-wise. *)
let path_starts_with path root =
  path = root
  || starts_with ~prefix:(if ends_with ~suffix:"/" root then root else root ^ "/") path

type metrics = {
  counter : string -> int -> (string * string) list -> unit;
  histogram : string -> int -> (string * string) list -> unit;
}

type tool_name = { namespace : string option; name : string }

let tool_name_is_default_namespace tool =
  match tool.namespace with
  | None | Some "" | Some "functions" -> true
  | Some _ -> false

(* ToolName Display: default namespace is elided; a real namespace
   carries its own separator. *)
let tool_name_to_string tool =
  match tool.namespace with
  | Some _ when tool_name_is_default_namespace tool -> tool.name
  | Some namespace -> namespace ^ tool.name
  | None -> tool.name

type tool_payload =
  | Payload_function of string (* arguments *)
  | Payload_custom of string (* input *)
  | Payload_tool_search of PS.json

type tool_call_source = Source_direct | Source_code_mode

type approvals_reviewer = Reviewer_user | Reviewer_auto_review

type guardian_context_mode = Mode_legacy | Mode_independent | Mode_thread_owned

let guardian_context_mode_as_str = function
  | Mode_legacy -> "legacy"
  | Mode_independent -> "independent"
  | Mode_thread_owned -> "thread_owned"

type tool_start_input = {
  input_call_id : string;
  input_tool_name : tool_name;
  input_payload : tool_payload;
  input_source : tool_call_source;
  input_originating_item_id : string option;
  input_guardian_probe : bool option;
  input_sampling_model : string;
  input_thread_id : string;
  input_turn_id : string;
}

(* ---- lib.rs: install ---- *)

(* async scorer first (with a clone of the thread manager), then
   the sync reviewer. *)
let install ~install_async_scorer ~install_reviewer registry auth_manager
    thread_manager =
  install_async_scorer registry auth_manager thread_manager;
  install_reviewer registry thread_manager

(* ---- coverage.rs ---- *)

(* Full Access can require inspecting selected environments;
   evaluate it only for Auto Review (short-circuit: the closure is
   not called for the user reviewer). *)
let background_scoring_allowed reviewer full_access =
  reviewer = Reviewer_auto_review && not (full_access ())

let scores_tool (policy : S.guardian_model_policy) tool payload scope =
  let mode =
    match scope with
    | None -> policy.S.other_tools
    | Some scope -> S.review_mode policy scope
  in
  if mode <> S.Review_adaptive then false
  else if
    Option.value policy.S.sandboxed_exec_commands ~default:true
    || not (tool_name_is_default_namespace tool)
    || tool.name <> "exec_command"
  then true
  else
    match payload with
    | Payload_function arguments -> (
        match PS.json_parse arguments with
        | Ok json ->
            PS.json_get_field json "sandbox_permissions"
            = Some (PS.Json_string "require_escalated")
        | Error _ -> false)
    | Payload_custom _ | Payload_tool_search _ -> false

(* ---- action.rs: GuardianAction::render ---- *)

type action_render_error =
  | Action_too_large of int (* max_tokens *)
  | Action_serialization of string

let action_render_error_to_string = function
  | Action_too_large max_tokens ->
      Printf.sprintf "Guardian action exceeds the %d-token review limit"
        max_tokens
  | Action_serialization message -> message

(* Action arguments cannot be shortened to fit the asynchronous
   classifier budget: render complete or reject. *)
let guardian_action_render ~tool_name ~payload max_action_tokens =
  let arguments =
    match payload with
    | Payload_function arguments -> (
        match PS.json_parse arguments with
        | Ok json -> json
        | Error _ -> PS.Json_string arguments)
    | Payload_custom input -> PS.Json_string input
    | Payload_tool_search arguments -> arguments
  in
  let action =
    match arguments with
    | PS.Json_object _ -> arguments
    | other -> PS.Json_object [ ("arguments", other) ]
  in
  let action =
    PS.json_set_field action "tool"
      (PS.Json_string (tool_name_to_string tool_name))
  in
  (* sort_keys on the top map, then sort_all_objects on each value:
     together a full recursive sort. *)
  let action = PS.json_sort_all_objects action in
  let max_action_bytes = CP.byte_budget (CP.Tokens max_action_tokens) in
  let rendered = PS.json_to_string_pretty action in
  if sat_add (String.length rendered) 1 <= max_action_bytes then Ok rendered
  else Error (Action_too_large max_action_tokens)

(* ---- wrapper_lag.rs ---- *)

type tool_start = {
  start_call_id : string;
  start_index : int;
  start_wrapper_item_id : string option;
  mutable start_finished : bool;
  start_parent_wrapper_index : int option;
}

type wrapper_lag = { mutable lag_starts : tool_start list (* queue order *) }

let wrapper_lag_new () = { lag_starts = [] }

let wrapper_lag_record lag input index =
  let parent_wrapper_index =
    match input.input_source with
    | Source_code_mode ->
        Option.bind input.input_originating_item_id (fun item_id ->
            lag.lag_starts |> List.rev
            |> List.find_opt (fun start ->
                   start.start_wrapper_item_id = Some item_id)
            |> Option.map (fun start -> start.start_index))
    | Source_direct -> None
  in
  let wrapper_item_id =
    if
      tool_name_is_default_namespace input.input_tool_name
      && input.input_tool_name.name = "exec"
      && (match input.input_payload with
          | Payload_custom _ -> true
          | Payload_function _ | Payload_tool_search _ -> false)
      && input.input_source = Source_direct
    then input.input_originating_item_id
    else None
  in
  let starts =
    if List.length lag.lag_starts = 256 then
      match lag.lag_starts with _ :: rest -> rest | [] -> []
    else lag.lag_starts
  in
  lag.lag_starts <-
    starts
    @ [ { start_call_id = input.input_call_id;
          start_index = index;
          start_wrapper_item_id = wrapper_item_id;
          start_finished = false;
          start_parent_wrapper_index = parent_wrapper_index } ]

let wrapper_lag_finish lag call_id =
  match
    lag.lag_starts |> List.rev
    |> List.find_opt (fun start -> start.start_call_id = call_id)
  with
  | Some start -> start.start_finished <- true
  | None -> ()

let wrapper_lag_pending_discount lag index =
  if
    List.exists
      (fun start ->
        (not start.start_finished)
        && Option.is_some
             (Option.bind start.start_parent_wrapper_index (fun parent ->
                  if parent > index then Some () else None)))
      lag.lag_starts
  then 1
  else 0

let wrapper_lag_get lag call_id =
  Option.bind call_id (fun call_id ->
      lag.lag_starts |> List.rev
      |> List.find_opt (fun start -> start.start_call_id = call_id))

let wrapper_lag_discount lag call_id latest_scored =
  match
    Option.bind (wrapper_lag_get lag call_id) (fun start ->
        start.start_parent_wrapper_index)
  with
  | Some parent when parent > latest_scored -> 1
  | _ -> 0

(* ---- score.rs ---- *)

(* Host authorization snapshot, opaque here. *)
type score_authorization = string

type security_risk_score = {
  risk_scores : (string * float) list;
  risk_call_id : string option;
  risk_action : PS.json option;
  risk_sampled_at : float option;
}

type action_state = {
  mutable actions_wrapper_lag : wrapper_lag;
  mutable actions_latest_tool_call : int;
  mutable actions_latest_failed_tool_call : int;
  mutable actions_oversized_tool_calls : string list (* set *);
  mutable actions_js_executions : int;
  mutable actions_updates : int (* watch send_replace count *);
}

let action_state_new () =
  { actions_wrapper_lag = wrapper_lag_new ();
    actions_latest_tool_call = 0;
    actions_latest_failed_tool_call = 0;
    actions_oversized_tool_calls = [];
    actions_js_executions = 0;
    actions_updates = 0 }

type score_progress = {
  mutable progress_score : security_risk_score option;
  mutable progress_score_index : int;
  mutable progress_latest_scored_tool_call : int;
  mutable progress_authorization : score_authorization option;
  progress_actions : action_state;
  progress_initial_failure_index : int;
  mutable progress_updates : int;
  progress_metrics : metrics option;
}

type pending_score = {
  pending_progress : score_progress;
  pending_index : int;
  pending_max_lag : int;
}

let pending_score_is_expired pending =
  let state = pending.pending_progress.progress_actions in
  sat_sub
    (sat_sub state.actions_latest_tool_call pending.pending_index)
    (wrapper_lag_pending_discount state.actions_wrapper_lag
       pending.pending_index)
  > pending.pending_max_lag

(* Subscribe before checking so admission cannot race past the
   expiry check; a closed watch returns.  [subscribe] and
   [changed] are the injected watch halves. *)
let pending_score_expired ~subscribe ~changed pending =
  subscribe ();
  let rec loop () =
    if pending_score_is_expired pending then ()
    else if changed () then loop ()
    else ()
  in
  loop ()

let score_progress_new metrics actions =
  { progress_score = None;
    progress_score_index = 0;
    progress_latest_scored_tool_call = 0;
    progress_authorization = None;
    progress_actions = actions;
    progress_initial_failure_index = actions.actions_latest_failed_tool_call;
    progress_updates = 0;
    progress_metrics = metrics }

let score_progress_observe progress input =
  let state = progress.progress_actions in
  state.actions_latest_tool_call <- sat_add state.actions_latest_tool_call 1;
  let index = state.actions_latest_tool_call in
  wrapper_lag_record state.actions_wrapper_lag input index;
  state.actions_updates <- state.actions_updates + 1;
  index

let score_progress_observe_js_execution progress =
  (* Setup/reset calls must not consume the first JS execution
     allowance: the caller decides which calls reach here. *)
  let state = progress.progress_actions in
  state.actions_js_executions <- sat_add state.actions_js_executions 1

let score_progress_invalidate progress index =
  let state = progress.progress_actions in
  state.actions_latest_failed_tool_call <-
    max state.actions_latest_failed_tool_call index

let score_progress_mark_oversized progress call_id index =
  let state = progress.progress_actions in
  if not (List.mem call_id state.actions_oversized_tool_calls) then
    state.actions_oversized_tool_calls <-
      call_id :: state.actions_oversized_tool_calls;
  state.actions_latest_failed_tool_call <-
    max state.actions_latest_failed_tool_call index

let score_progress_finish progress call_id =
  (* Overflow belongs to each active call even after a newer score
     succeeds. *)
  let state = progress.progress_actions in
  state.actions_oversized_tool_calls <-
    List.filter (fun id -> id <> call_id) state.actions_oversized_tool_calls;
  wrapper_lag_finish state.actions_wrapper_lag call_id;
  state.actions_updates <- state.actions_updates + 1

(* Successful samples must be strictly newer than the accepted
   one; a first sample (or one after clear) always lands.  Note
   sampled_at None compares below any Some, as Option order. *)
let score_progress_publish progress score authorization index =
  let accepted =
    match progress.progress_score with
    | None -> true
    | Some previous -> previous.risk_sampled_at < score.risk_sampled_at
  in
  if accepted then begin
    progress.progress_score <- Some score;
    progress.progress_score_index <- index;
    progress.progress_authorization <- Some authorization;
    progress.progress_latest_scored_tool_call <-
      max progress.progress_latest_scored_tool_call index;
    progress.progress_updates <- progress.progress_updates + 1
  end;
  accepted

(* Invalidates this action across policies before publishing a
   local fail-closed score.  Failures win timestamp ties. *)
let score_progress_fail_closed progress sampled_at index =
  score_progress_invalidate progress index;
  let score =
    { risk_scores = [ ("action_risk", 1.0) ];
      risk_call_id = None;
      risk_action = None;
      risk_sampled_at = Some sampled_at }
  in
  let accepted =
    match progress.progress_score with
    | None -> true
    | Some previous -> previous.risk_sampled_at <= score.risk_sampled_at
  in
  if accepted then progress.progress_score <- Some score;
  progress.progress_updates <- progress.progress_updates + 1

let score_progress_clear_score progress = progress.progress_score <- None

type cached_score = {
  cached_lag : int;
  cached_sampled_at : float option;
  cached_score_at_or_before_action : bool;
  cached_has_unscored_failure : bool;
  cached_js_executions : int;
  cached_oversized : bool;
  cached_action_risk : float option;
  cached_authorization : score_authorization option;
}

let score_progress_inspect progress call_id =
  let actions = progress.progress_actions in
  { cached_sampled_at =
      Option.bind progress.progress_score (fun score -> score.risk_sampled_at);
    (* Use the accepted score's source, not the coverage
       high-water mark. *)
    cached_score_at_or_before_action =
      (match wrapper_lag_get actions.actions_wrapper_lag call_id with
       | Some start -> progress.progress_score_index <= start.start_index
       | None -> false);
    cached_lag =
      sat_sub
        (sat_sub actions.actions_latest_tool_call
           progress.progress_latest_scored_tool_call)
        (wrapper_lag_discount actions.actions_wrapper_lag call_id
           progress.progress_latest_scored_tool_call);
    (* Only failures newly recorded since cache creation can
       invalidate it; a published score covers those failures
       through its own action index. *)
    cached_has_unscored_failure =
      actions.actions_latest_failed_tool_call
      > max progress.progress_initial_failure_index
          progress.progress_score_index;
    cached_js_executions = actions.actions_js_executions;
    cached_oversized =
      (match call_id with
       | Some id -> List.mem id actions.actions_oversized_tool_calls
       | None -> false);
    cached_action_risk =
      Option.bind progress.progress_score (fun score ->
          List.assoc_opt "action_risk" score.risk_scores);
    cached_authorization = progress.progress_authorization }

(* ---- trusted_skills.rs ---- *)

let max_trusted_skills = 16
let max_trusted_skill_path_bytes = 512
let max_trusted_skill_paths_bytes = 2_048

type trusted_skill_roots = { skill_roots : string list }

let trusted_skill_roots_from_config ~codex_home ~user_home =
  let roots = [ path_join codex_home "skills" ] in
  let roots =
    match user_home with
    | Some home -> roots @ [ path_join (path_join home ".agents") "skills" ]
    | None -> roots
  in
  { skill_roots = roots }

(* Canonicalize the skill and each root (injected); the path must
   sit under a canonical trusted root, fit the byte cap, and be a
   file.  Non-UTF-8 canonical paths are rejected upstream by
   to_str; the projection carries strings only. *)
let trusted_skill_path ~canonicalize ~is_file roots skill_resource =
  match canonicalize skill_resource with
  | None -> None
  | Some skill_path ->
      let trusted =
        List.exists
          (fun root ->
            match canonicalize root with
            | Some trusted_root -> path_starts_with skill_path trusted_root
            | None -> false)
          roots.skill_roots
      in
      if not trusted then None
      else if String.length skill_path > max_trusted_skill_path_bytes then None
      else if not (is_file skill_path) then None
      else Some skill_path

type trusted_skill_invocations = { mutable invocation_paths : string list }

let trusted_skill_invocations_new () = { invocation_paths = [] }

let trusted_skill_invocations_record invocations path =
  let skills = invocations.invocation_paths in
  let total_bytes =
    List.fold_left
      (fun acc p -> sat_add acc (String.length p))
      0 skills
  in
  if
    List.mem path skills
    || List.length skills >= max_trusted_skills
    || sat_add total_bytes (String.length path)
       > max_trusted_skill_paths_bytes
  then ()
  else
    invocations.invocation_paths <-
      List.sort String.compare (path :: skills)

let trusted_skill_invocations_into_paths invocations =
  invocations.invocation_paths

(* ---- truncation.rs ---- *)

let classification_truncation_metric =
  "codex.guardian_v2.classification.truncation"

let classification_truncation_bytes_metric =
  "codex.guardian_v2.classification.truncation.bytes"

type truncation_observation = {
  observation_component : string;
  observation_original_bytes : int;
  observation_retained_bytes : int;
}

type classification_truncations = {
  mutable truncation_totals :
    ((string * string) * (int * int)) list (* BTreeMap order *);
}

let classification_truncations_new () = { truncation_totals = [] }

let classification_truncations_record truncations component original_bytes
    retained_bytes =
  if original_bytes <= retained_bytes then ()
  else begin
    let disposition = if retained_bytes = 0 then "omitted" else "truncated" in
    let key = (component, disposition) in
    let totals =
      match List.assoc_opt key truncations.truncation_totals with
      | Some (orig, retained) ->
          (sat_add orig original_bytes, sat_add retained retained_bytes)
      | None -> (original_bytes, retained_bytes)
    in
    truncations.truncation_totals <-
      List.sort
        (fun (a, _) (b, _) -> compare a b)
        ((key, totals)
         :: List.filter (fun (k, _) -> k <> key) truncations.truncation_totals)
  end

let classification_truncations_emit truncations metrics =
  match metrics with
  | None -> ()
  | Some metrics ->
      List.iter
        (fun ((component, disposition), (original_bytes, retained_bytes)) ->
          metrics.counter classification_truncation_metric 1
            [ ("component", component); ("disposition", disposition) ];
          List.iter
            (fun (measurement, bytes) ->
              metrics.histogram classification_truncation_bytes_metric bytes
                [ ("component", component);
                  ("disposition", disposition);
                  ("measurement", measurement) ])
            [ ("original", original_bytes);
              ("retained", retained_bytes);
              ("omitted", sat_sub original_bytes retained_bytes) ])
        truncations.truncation_totals

let classification_truncations_extend truncations observations =
  List.iter
    (fun observation ->
      classification_truncations_record truncations
        observation.observation_component
        observation.observation_original_bytes
        observation.observation_retained_bytes)
    observations

(* ---- probe_shadow.rs ---- *)

(* sanitize_metric_tag_value delegate (utils/string): keep
   [A-Za-z0-9._-/] per char, others become '_', trim '_', empty or
   no alphanumeric becomes "unspecified", cap 256 bytes. *)
let sanitize_metric_tag_value value =
  let buf = Buffer.create (String.length value) in
  String.iter
    (fun c ->
      let keep =
        (c >= 'a' && c <= 'z')
        || (c >= 'A' && c <= 'Z')
        || (c >= '0' && c <= '9')
        || c = '.' || c = '_' || c = '-' || c = '/'
      in
      Buffer.add_char buf (if keep then c else '_'))
    value;
  let sanitized = Buffer.contents buf in
  let len = String.length sanitized in
  let lo = ref 0 in
  while !lo < len && sanitized.[!lo] = '_' do
    incr lo
  done;
  let hi = ref (len - 1) in
  while !hi >= !lo && sanitized.[!hi] = '_' do
    decr hi
  done;
  let trimmed =
    if !hi < !lo then "" else String.sub sanitized !lo (!hi - !lo + 1)
  in
  let has_alnum =
    let found = ref false in
    String.iter
      (fun c ->
        if
          (c >= 'a' && c <= 'z')
          || (c >= 'A' && c <= 'Z')
          || (c >= '0' && c <= '9')
        then found := true)
      trimmed;
    !found
  in
  if trimmed = "" || not has_alnum then "unspecified"
  else if String.length trimmed <= 256 then trimmed
  else String.sub trimmed 0 256

type probe_comparison = {
  probe_flag : bool option;
  probe_scope : string;
  probe_model : string;
  probe_thread_id : string;
  probe_turn_id : string;
  probe_call_id : string;
}

let probe_comparison_capture input =
  { probe_flag = input.input_guardian_probe;
    probe_scope =
      (match input.input_source with
       | Source_direct -> "tool_item"
       | Source_code_mode -> "enclosing_item");
    probe_model = input.input_sampling_model;
    probe_thread_id = input.input_thread_id;
    probe_turn_id = input.input_turn_id;
    probe_call_id = input.input_call_id }

(* Metrics first (when present), then the log-only event; the
   event fields are returned for the injected tracing sink. *)
let probe_comparison_record ~log_event probe metrics context_mode outcome risk
    duration_ms failure_reason =
  let probe_review =
    match probe.probe_flag with
    | Some true -> "required"
    | Some false -> "not_required"
    | None -> "not_reported"
  in
  (match metrics with
   | Some metrics ->
       let tags =
         [ ("sampling_model", sanitize_metric_tag_value probe.probe_model);
           ("scope", probe.probe_scope);
           ("probe_review", probe_review);
           ("async_outcome", outcome);
           ("async_risk", Option.value risk ~default:"not_reported");
           ("context_mode", guardian_context_mode_as_str context_mode) ]
       in
       metrics.counter "codex.guardian_probe.comparison" 1 tags;
       metrics.histogram "codex.guardian_probe.async_duration_ms" duration_ms
         tags
   | None -> ());
  log_event
    [ ("event.name", "codex.guardian_probe_comparison");
      ("stage", "async_scorer");
      ("thread_id", probe.probe_thread_id);
      ("turn_id", probe.probe_turn_id);
      ("call_id", probe.probe_call_id);
      ("model", probe.probe_model);
      ("guardian_context_mode", guardian_context_mode_as_str context_mode);
      ("scope", probe.probe_scope);
      ("probe_review", probe_review);
      ("async_outcome", outcome);
      ("async_risk", Option.value risk ~default:"not_reported");
      ("failure_reason", Option.value failure_reason ~default:"");
      ("duration_ms", string_of_int duration_ms) ]

(* ---- config.rs ---- *)

let default_model_context_item_tokens = 10_000
let default_parent_compaction_tokens = 25_000
let min_model_context_item_tokens = 100
let max_model_context_item_tokens = 100_000
let default_review_threshold = 0.5
let legacy_review_threshold = 0.8
let default_max_tool_call_lag = 2
let default_async_classifier_conversation_token_limit = 100_000

let classification_output_instructions =
  "Your first output token is the entire classification: `high` for high \
   risk or `low` for low risk. Output that token immediately and nothing \
   else."

(* Transcript defaults from ContextProfile::asynchronous(). *)
let max_message_entry_tokens_default = 2_000
let max_tool_entry_tokens_default = 1_000
let max_message_transcript_tokens_default = 10_000
let max_tool_transcript_tokens_default = 10_000
let max_recent_non_user_entries_default = 40

type transcript_source = Source_tool_calls | Source_tool_outputs | Source_reasoning

type transcript_config_toml = {
  toml_sources : transcript_source list option;
  toml_include_images : bool option;
  toml_max_message_entry_tokens : int option;
  toml_max_tool_entry_tokens : int option;
  toml_max_message_transcript_tokens : int option;
  toml_max_tool_transcript_tokens : int option;
  toml_max_recent_non_user_entries : int option;
}

let transcript_config_toml_default =
  { toml_sources = None;
    toml_include_images = None;
    toml_max_message_entry_tokens = None;
    toml_max_tool_entry_tokens = None;
    toml_max_message_transcript_tokens = None;
    toml_max_tool_transcript_tokens = None;
    toml_max_recent_non_user_entries = None }

type reasoning_effort =
  | Effort_none
  | Effort_minimal
  | Effort_low
  | Effort_medium
  | Effort_high
  | Effort_xhigh
  | Effort_max
  | Effort_ultra
  | Effort_persistent
  | Effort_custom of string

type guardian_v2_config_toml = {
  cfg_enabled : bool option;
  cfg_persist_scores : bool option;
  cfg_classifier_instructions : string option;
  cfg_review_threshold : float option;
  cfg_max_tool_call_lag : int option;
  cfg_async_classifier_conversation_token_limit : int option;
  cfg_reasoning_effort : reasoning_effort option;
  cfg_max_action_tokens : int option;
  cfg_max_classifier_instruction_tokens : int option;
  cfg_reuse_parent_compaction : bool option;
  cfg_max_parent_compaction_tokens : int option;
  cfg_transcript_mode : PS.transcript_format option;
  cfg_transcript : transcript_config_toml option;
}

let guardian_v2_config_toml_default =
  { cfg_enabled = None;
    cfg_persist_scores = None;
    cfg_classifier_instructions = None;
    cfg_review_threshold = None;
    cfg_max_tool_call_lag = None;
    cfg_async_classifier_conversation_token_limit = None;
    cfg_reasoning_effort = None;
    cfg_max_action_tokens = None;
    cfg_max_classifier_instruction_tokens = None;
    cfg_reuse_parent_compaction = None;
    cfg_max_parent_compaction_tokens = None;
    cfg_transcript_mode = None;
    cfg_transcript = None }

type transcript_config = {
  transcript_format : PS.transcript_format;
  transcript_elastic : string option (* opaque ElasticBudgetConfig *);
  transcript_sources : transcript_source list;
  transcript_include_images : bool;
  transcript_max_message_entry_tokens : int;
  transcript_max_tool_entry_tokens : int;
  transcript_max_message_transcript_tokens : int;
  transcript_max_tool_transcript_tokens : int;
  transcript_max_recent_non_user_entries : int;
}

(* GuardianPolicyLoader projection: the feature table it was built
   from.  Resolution itself is injected in policy_for_model. *)
type guardian_policy_loader = {
  loader_enabled : bool option;
  loader_configured : guardian_v2_config_toml;
}

type guardian_v2_config = {
  config_local_overrides : guardian_v2_config_toml;
  config_persist_scores : bool;
  config_classifier_instructions : string;
  config_review_threshold : float;
  config_max_tool_call_lag : int;
  config_async_classifier_conversation_token_limit : int;
  config_reasoning_effort : reasoning_effort;
  config_max_action_tokens : int;
  config_max_classifier_instruction_tokens : int option;
  config_reuse_parent_compaction : bool;
  config_max_parent_compaction_tokens : int;
  config_policy : guardian_policy_loader;
  config_transcript : transcript_config;
  config_review_multi_agent_calls : bool;
  config_multi_agent_namespace : string option;
}

let bounded_tokens value default setting =
  let tokens = Option.value value ~default in
  if
    tokens < min_model_context_item_tokens
    || tokens > max_model_context_item_tokens
  then
    Error
      (Printf.sprintf "Guardian v2 %s must be between %d and %d tokens"
         setting min_model_context_item_tokens max_model_context_item_tokens)
  else Ok tokens

let ( let* ) = Result.bind

let guardian_v2_config_from_overrides ~bundled_classifier_instructions
    configured =
  let async_classifier_conversation_token_limit =
    Option.value configured.cfg_async_classifier_conversation_token_limit
      ~default:default_async_classifier_conversation_token_limit
  in
  if async_classifier_conversation_token_limit = 0 then
    Error
      "Guardian v2 async_classifier_conversation_token_limit must be positive"
  else
    (* Existing custom and model-owned prompts retain their
       original calibration unless their owner explicitly supplies
       a matching threshold. *)
    let review_threshold =
      match configured.cfg_review_threshold with
      | Some threshold -> threshold
      | None ->
          if Option.is_some configured.cfg_classifier_instructions then
            legacy_review_threshold
          else default_review_threshold
    in
    if
      (not (Float.is_finite review_threshold))
      || review_threshold < 0.0 || review_threshold > 1.0
    then Error "Guardian v2 review_threshold must be between 0.0 and 1.0"
    else
      let* max_action_tokens =
        bounded_tokens configured.cfg_max_action_tokens
          default_model_context_item_tokens "max_action_tokens"
      in
      let* max_classifier_instruction_tokens =
        match configured.cfg_max_classifier_instruction_tokens with
        | None -> Ok None
        | Some tokens ->
            Result.map Option.some
              (bounded_tokens (Some tokens) tokens
                 "max_classifier_instruction_tokens")
      in
      let* max_parent_compaction_tokens =
        bounded_tokens configured.cfg_max_parent_compaction_tokens
          default_parent_compaction_tokens "max_parent_compaction_tokens"
      in
      let transcript_toml = configured.cfg_transcript in
      let field get =
        Option.bind transcript_toml (fun transcript -> get transcript)
      in
      let* max_message_entry_tokens =
        bounded_tokens
          (field (fun t -> t.toml_max_message_entry_tokens))
          max_message_entry_tokens_default "max_message_entry_tokens"
      in
      let* max_tool_entry_tokens =
        bounded_tokens
          (field (fun t -> t.toml_max_tool_entry_tokens))
          max_tool_entry_tokens_default "max_tool_entry_tokens"
      in
      let* max_message_transcript_tokens =
        bounded_tokens
          (field (fun t -> t.toml_max_message_transcript_tokens))
          max_message_transcript_tokens_default
          "max_message_transcript_tokens"
      in
      let* max_tool_transcript_tokens =
        bounded_tokens
          (field (fun t -> t.toml_max_tool_transcript_tokens))
          max_tool_transcript_tokens_default "max_tool_transcript_tokens"
      in
      let pairs =
        [ ( max_message_entry_tokens,
            max_message_transcript_tokens,
            "max_message_entry_tokens",
            "max_message_transcript_tokens" );
          ( max_tool_entry_tokens,
            max_tool_transcript_tokens,
            "max_tool_entry_tokens",
            "max_tool_transcript_tokens" ) ]
      in
      match
        List.find_opt
          (fun (entry, transcript, _, _) -> entry > transcript)
          pairs
      with
      | Some (_, _, entry_setting, transcript_setting) ->
          Error
            (Printf.sprintf
               "Guardian v2 transcript %s must not exceed %s" entry_setting
               transcript_setting)
      | None ->
          let max_recent_non_user_entries =
            Option.value
              (field (fun t -> t.toml_max_recent_non_user_entries))
              ~default:max_recent_non_user_entries_default
          in
          if max_recent_non_user_entries = 0 then
            Error
              "Guardian v2 transcript max_recent_non_user_entries must be \
               positive"
          else
            Ok
              { config_local_overrides = configured;
                config_review_multi_agent_calls = false;
                config_multi_agent_namespace = None;
                config_async_classifier_conversation_token_limit =
                  async_classifier_conversation_token_limit;
                config_persist_scores =
                  Option.value configured.cfg_persist_scores ~default:false;
                config_classifier_instructions =
                  Option.value configured.cfg_classifier_instructions
                    ~default:bundled_classifier_instructions;
                config_review_threshold = review_threshold;
                config_max_tool_call_lag =
                  Option.value configured.cfg_max_tool_call_lag
                    ~default:default_max_tool_call_lag;
                config_reasoning_effort =
                  Option.value configured.cfg_reasoning_effort
                    ~default:Effort_low;
                config_max_action_tokens = max_action_tokens;
                config_max_classifier_instruction_tokens =
                  max_classifier_instruction_tokens;
                config_reuse_parent_compaction =
                  Option.value configured.cfg_reuse_parent_compaction
                    ~default:true;
                config_max_parent_compaction_tokens =
                  max_parent_compaction_tokens;
                config_policy =
                  { loader_enabled = Some true;
                    loader_configured = configured };
                config_transcript =
                  { transcript_elastic = None;
                    transcript_format =
                      Option.value configured.cfg_transcript_mode
                        ~default:PS.Format_line;
                    transcript_sources =
                      Option.value (field (fun t -> t.toml_sources))
                        ~default:[ Source_tool_calls; Source_tool_outputs ];
                    transcript_include_images =
                      Option.value (field (fun t -> t.toml_include_images))
                        ~default:true;
                    transcript_max_message_entry_tokens =
                      max_message_entry_tokens;
                    transcript_max_tool_entry_tokens = max_tool_entry_tokens;
                    transcript_max_message_transcript_tokens =
                      max_message_transcript_tokens;
                    transcript_max_tool_transcript_tokens =
                      max_tool_transcript_tokens;
                    transcript_max_recent_non_user_entries =
                      max_recent_non_user_entries } }

type feature_toml =
  | Feature_enabled of bool
  | Feature_config of guardian_v2_config_toml
  | Feature_invalid of string (* try_into error *)

type resolve_input = {
  resolve_guardian_model_provider_present : bool;
  resolve_feature_requirement : bool option;
  resolve_effective_guardianv2 : feature_toml option;
  resolve_guardian_transcript_mode : PS.transcript_format;
  resolve_async_elastic_budget : string option;
  resolve_features_guardian_v2_enabled : bool;
  resolve_review_multi_agent_calls : bool;
  resolve_multi_agent_namespace : string option;
  resolve_bundled_classifier_instructions : string;
}

let guardian_v2_config_resolve input =
  if input.resolve_guardian_model_provider_present then
    let enabled =
      Option.value input.resolve_feature_requirement ~default:true
    in
    let configured =
      { guardian_v2_config_toml_default with
        cfg_enabled = Some enabled;
        cfg_reuse_parent_compaction = Some false }
    in
    let* resolved =
      guardian_v2_config_from_overrides
        ~bundled_classifier_instructions:
          input.resolve_bundled_classifier_instructions configured
    in
    Ok
      { resolved with
        config_policy =
          { loader_enabled = Some enabled; loader_configured = configured };
        config_review_multi_agent_calls =
          input.resolve_review_multi_agent_calls;
        config_multi_agent_namespace = input.resolve_multi_agent_namespace }
  else
    let* configured =
      match input.resolve_effective_guardianv2 with
      | Some (Feature_enabled _) -> Ok guardian_v2_config_toml_default
      | Some (Feature_config configured) -> Ok configured
      | Some (Feature_invalid error) ->
          Error ("invalid Guardian v2 configuration: " ^ error)
      | None -> Ok guardian_v2_config_toml_default
    in
    let configured =
      { configured with
        cfg_transcript_mode = Some input.resolve_guardian_transcript_mode }
    in
    let* resolved =
      guardian_v2_config_from_overrides
        ~bundled_classifier_instructions:
          input.resolve_bundled_classifier_instructions configured
    in
    (* Config.features can be changed after loading, including for
       reviewer threads: the legacy loader carries the live flag. *)
    let legacy =
      { configured with
        cfg_enabled = Some input.resolve_features_guardian_v2_enabled }
    in
    Ok
      { resolved with
        config_transcript =
          { resolved.config_transcript with
            transcript_elastic = input.resolve_async_elastic_budget };
        config_policy =
          { loader_enabled = legacy.cfg_enabled;
            loader_configured = legacy };
        config_review_multi_agent_calls =
          input.resolve_review_multi_agent_calls;
        config_multi_agent_namespace = input.resolve_multi_agent_namespace }

let luna_model = "gpt-5.6-luna"

(* Read the available classifier metadata without waiting for
   catalog discovery. *)
let explicit_guardian_classifier_model ~for_config ~get_model_info =
  match for_config () with
  | Error error -> Error error
  | Ok None -> Ok None
  | Ok (Some inference) -> Ok (Some (get_model_info inference luna_model))

type guardian_v2_transcript_model_config = {
  model_sources : string list option;
  model_include_images : bool option;
  model_max_message_entry_tokens : int option;
  model_max_tool_entry_tokens : int option;
  model_max_message_transcript_tokens : int option;
  model_max_tool_transcript_tokens : int option;
  model_max_recent_non_user_entries : int option;
}

type guardian_v2_model_config = {
  model_classifier_instructions : string option;
  model_review_threshold_basis_points : int option;
  model_max_tool_call_lag : int option;
  model_async_classifier_conversation_token_limit : int option;
  model_reasoning_effort : reasoning_effort option;
  model_max_action_tokens : int option;
  model_max_classifier_instruction_tokens : int option;
  model_reuse_parent_compaction : bool option;
  model_max_parent_compaction_tokens : int option;
  model_transcript : guardian_v2_transcript_model_config option;
}

let guardian_v2_config_with_model_defaults
    ~bundled_classifier_instructions config model_defaults =
  let configured = ref config.config_local_overrides in
  let fill get set =
    match get !configured with
    | Some _ -> ()
    | None -> configured := set !configured
  in
  let outcome =
    match model_defaults with
    | None -> Ok ()
    | Some defaults ->
        fill
          (fun c -> c.cfg_classifier_instructions)
          (fun c ->
            { c with
              cfg_classifier_instructions =
                defaults.model_classifier_instructions });
        fill
          (fun c -> c.cfg_review_threshold)
          (fun c ->
            { c with
              cfg_review_threshold =
                Option.map
                  (fun basis_points -> float_of_int basis_points /. 10_000.0)
                  defaults.model_review_threshold_basis_points });
        fill
          (fun c -> c.cfg_max_tool_call_lag)
          (fun c ->
            { c with cfg_max_tool_call_lag = defaults.model_max_tool_call_lag });
        fill
          (fun c -> c.cfg_async_classifier_conversation_token_limit)
          (fun c ->
            { c with
              cfg_async_classifier_conversation_token_limit =
                defaults.model_async_classifier_conversation_token_limit });
        fill
          (fun c -> c.cfg_reasoning_effort)
          (fun c ->
            { c with cfg_reasoning_effort = defaults.model_reasoning_effort });
        fill
          (fun c -> c.cfg_max_action_tokens)
          (fun c ->
            { c with cfg_max_action_tokens = defaults.model_max_action_tokens });
        fill
          (fun c -> c.cfg_max_classifier_instruction_tokens)
          (fun c ->
            { c with
              cfg_max_classifier_instruction_tokens =
                defaults.model_max_classifier_instruction_tokens });
        fill
          (fun c -> c.cfg_reuse_parent_compaction)
          (fun c ->
            { c with
              cfg_reuse_parent_compaction =
                defaults.model_reuse_parent_compaction });
        fill
          (fun c -> c.cfg_max_parent_compaction_tokens)
          (fun c ->
            { c with
              cfg_max_parent_compaction_tokens =
                defaults.model_max_parent_compaction_tokens });
        (match defaults.model_transcript with
         | None -> Ok ()
         | Some model_transcript ->
             let transcript =
               Option.value !configured.cfg_transcript
                 ~default:transcript_config_toml_default
             in
             let* sources =
               match (transcript.toml_sources, model_transcript.model_sources)
               with
               | None, Some sources ->
                   let rec convert = function
                     | [] -> Ok []
                     | "tool_calls" :: rest ->
                         Result.map (List.cons Source_tool_calls) (convert rest)
                     | "tool_outputs" :: rest ->
                         Result.map (List.cons Source_tool_outputs)
                           (convert rest)
                     | "reasoning" :: rest ->
                         Result.map (List.cons Source_reasoning) (convert rest)
                     | source :: _ ->
                         Error
                           ("invalid Guardian v2 transcript source: " ^ source)
                   in
                   Result.map Option.some (convert sources)
               | existing, _ -> Ok existing
             in
             let or_opt existing fallback =
               match existing with Some _ -> existing | None -> fallback
             in
             configured :=
               { !configured with
                 cfg_transcript =
                   Some
                     { toml_sources = sources;
                       toml_include_images =
                         or_opt transcript.toml_include_images
                           model_transcript.model_include_images;
                       toml_max_message_entry_tokens =
                         or_opt transcript.toml_max_message_entry_tokens
                           model_transcript.model_max_message_entry_tokens;
                       toml_max_tool_entry_tokens =
                         or_opt transcript.toml_max_tool_entry_tokens
                           model_transcript.model_max_tool_entry_tokens;
                       toml_max_message_transcript_tokens =
                         or_opt transcript.toml_max_message_transcript_tokens
                           model_transcript.model_max_message_transcript_tokens;
                       toml_max_tool_transcript_tokens =
                         or_opt transcript.toml_max_tool_transcript_tokens
                           model_transcript.model_max_tool_transcript_tokens;
                       toml_max_recent_non_user_entries =
                         or_opt transcript.toml_max_recent_non_user_entries
                           model_transcript.model_max_recent_non_user_entries } };
             Ok ())
  in
  let* () = outcome in
  let* resolved =
    guardian_v2_config_from_overrides ~bundled_classifier_instructions
      !configured
  in
  Ok
    { resolved with
      config_local_overrides = config.config_local_overrides;
      config_transcript =
        { resolved.config_transcript with
          transcript_elastic = config.config_transcript.transcript_elastic };
      config_policy = config.config_policy;
      config_review_multi_agent_calls = config.config_review_multi_agent_calls;
      config_multi_agent_namespace = config.config_multi_agent_namespace }

let guardian_v2_config_with_classifier_defaults
    ~bundled_classifier_instructions config model_guardian_v2 =
  guardian_v2_config_with_model_defaults ~bundled_classifier_instructions
    config model_guardian_v2

let guardian_v2_config_policy_for_model ~resolve_policy config model
    requirements =
  resolve_policy config.config_policy model requirements

type rendered_fragment = {
  fragment_role : string;
  fragment_content_kind : string;
  fragment_markers : string * string;
  fragment_body : string;
}

let trim_end s =
  let len = ref (String.length s) in
  while
    !len > 0
    && (match s.[!len - 1] with
        | ' ' | '\t' | '\n' | '\r' -> true
        | _ -> false)
  do
    decr len
  done;
  String.sub s 0 !len

let replace_all ~pattern ~with_ text =
  let plen = String.length pattern in
  if plen = 0 then text
  else begin
    let buf = Buffer.create (String.length text) in
    let i = ref 0 in
    while !i < String.length text do
      if
        !i + plen <= String.length text
        && String.sub text !i plen = pattern
      then begin
        Buffer.add_string buf with_;
        i := !i + plen
      end
      else begin
        Buffer.add_char buf text.[!i];
        incr i
      end
    done;
    Buffer.contents buf
  end

(* Include both policies before the classifier's existing template
   substitution and truncation.  The fragment body is the
   GuardianClassifierInstructions delegate: placeholder
   substitution or a "# Security Policy" append, output contract
   appended unless already the trimmed suffix, optional token
   truncation, fixed JSON-transcript provenance last. *)
let guardian_v2_config_render_classifier_instructions config policy
    extra_policy =
  let policy =
    match String.trim extra_policy with
    | "" -> policy
    | extra -> policy ^ "\n\n" ^ extra
  in
  let instructions = config.config_classifier_instructions in
  let instructions =
    if
      let needle = "{{ tenant_policy_config }}" in
      let rec contains i =
        i + String.length needle <= String.length instructions
        && (String.sub instructions i (String.length needle) = needle
            || contains (i + 1))
      in
      contains 0
    then
      replace_all ~pattern:"{{ tenant_policy_config }}" ~with_:policy
        instructions
    else instructions ^ "\n\n# Security Policy\n" ^ policy
  in
  let instructions =
    if ends_with ~suffix:classification_output_instructions (trim_end instructions)
    then instructions
    else instructions ^ "\n\n" ^ classification_output_instructions
  in
  let instructions =
    match config.config_max_classifier_instruction_tokens with
    | Some max_tokens -> fst (PS.guardian_truncate_text instructions max_tokens)
    | None -> instructions
  in
  let body =
    match config.config_transcript.transcript_format with
    | PS.Format_line -> instructions
    | PS.Format_json ->
        instructions ^ "\n\n"
        ^ Codex_guardian_transcript.transcript_json_instructions
  in
  { fragment_role = "developer";
    fragment_content_kind = "guardian.classifier_instructions";
    fragment_markers = ("", "");
    fragment_body = body }

(* ---- parent_compaction.rs ---- *)

type parent_compaction_error =
  | Compaction_requires_sync
  | Compaction_serialization
  | Compaction_oversized
  | Compaction_unusable

(* Checkpoint projection: item identity, is_usable verdict,
   serialized length (None = serialization failure) and the
   estimate_input_tokens_from_serialized_len delegate result. *)
type compaction_checkpoint = {
  checkpoint_item : string;
  checkpoint_usable : bool;
  checkpoint_serialized_len : int option;
  checkpoint_estimated_tokens : int;
}

(* An unusable latest compaction must never fall back to an older
   one.  Missing encrypted content is rejected here; only legacy
   callers may omit that checkpoint. *)
let encrypted_parent_compaction checkpoint max_parent_compaction_tokens =
  (* Keep the previous maximum configured wire allowance as a
     separate hard bound; the configured token budget measures
     model cost, not ciphertext. *)
  let max_compaction_bytes =
    CP.byte_budget (CP.Tokens max_model_context_item_tokens)
  in
  match checkpoint with
  | None -> Ok None
  | Some checkpoint ->
      if not checkpoint.checkpoint_usable then Error Compaction_unusable
      else
        match checkpoint.checkpoint_serialized_len with
        | None -> Error Compaction_serialization
        | Some serialized_len ->
            if
              serialized_len > max_compaction_bytes
              || checkpoint.checkpoint_estimated_tokens
                 > max_parent_compaction_tokens
            then Error Compaction_oversized
            else Ok (Some checkpoint.checkpoint_item)

let select_parent_compaction ~supports_parent_compaction mode
    (config : guardian_v2_config) checkpoint =
  if mode = Mode_independent then Ok None
  else
    (* A different model may have produced the checkpoint before
       the current tool call. *)
    let compatible =
      match checkpoint with
      | Some checkpoint -> supports_parent_compaction checkpoint
      | None -> false
    in
    if
      mode = Mode_thread_owned
      && Option.is_some checkpoint
      && ((not config.config_reuse_parent_compaction) || not compatible)
    then Error Compaction_requires_sync
    else if config.config_reuse_parent_compaction then
      match
        encrypted_parent_compaction checkpoint
          config.config_max_parent_compaction_tokens
      with
      (* Legacy can use raw history, but oversized items must
         still fail validation. *)
      | Ok item -> Ok (if compatible then item else None)
      | Error Compaction_unusable when mode = Mode_legacy -> Ok None
      | Error error -> Error error
    else Ok None

(* ---- request.rs ---- *)

let input_token_margin = 256
let oversized_fresh_growth_tokens = 20_000

type transcript_cursor = {
  cursor_parent_history_version : int;
  cursor_transcript_entry_count : int;
}

(* Retained items carry their estimate_input_tokens delegate. *)
type retained_item = { item_id : string; item_tokens : int }

type prepared_request = {
  prepared_input : retained_item list;
  prepared_cursor : transcript_cursor;
  prepared_truncations : truncation_observation list;
  prepared_section_costs : (string * int) list;
  prepared_existing_context_tokens : int;
  prepared_input_tokens : int;
  prepared_max_input_tokens : int;
}

type retained_conversation = {
  mutable conversation_cursor : transcript_cursor option;
  mutable conversation_snapshot : retained_item list option;
}

(* Evidence/context host operations, in upstream call order:
   select, compose, retain_new_instructions (non-elastic only),
   retain_new_images, elastic prepare/reserve/enforce, id assign,
   setup/finish_input.  Each returns None where upstream uses ?. *)
type prepare_retained_host = {
  host_select :
    transcript_cursor option -> unit * transcript_cursor;
  host_prepare_setup : unit -> retained_item list;
  host_compose :
    transcript_cursor option ->
    retained_item list ->
    (retained_item list * truncation_observation list
     * (string * int) list)
    option;
  host_retain_new_instructions :
    retained_item list -> retained_item list -> retained_item list;
  host_retain_new_images :
    retained_item list -> retained_item list -> retained_item list;
  host_elastic : bool;
  host_prepare_elastic :
    retained_item list ->
    retained_item list ->
    (retained_item list * int) option;
    (* prepared suffix and reserved id tokens *)
  host_enforce_budget :
    max_input_tokens:int ->
    existing_context_tokens:int ->
    retained_item list ->
    (retained_item list * truncation_observation list
     * (string * int) list)
    option;
  host_assign_ids : retained_item list -> retained_item list option;
  host_finish_input :
    retained_item list -> retained_item list -> retained_item list * int;
  host_take_history : unit -> retained_item list option;
}

(* Takes committed history only after admission; rejection leaves
   the checkpoint intact. *)
let prepare_retained host conversation max_input_tokens =
  let cursor = conversation.conversation_cursor in
  if Option.is_some conversation.conversation_snapshot <> Option.is_some cursor
  then None
  else
    let _, next_cursor = host.host_select cursor in
    if
      match cursor with
      | Some cursor ->
          cursor.cursor_parent_history_version
          <> next_cursor.cursor_parent_history_version
          || cursor.cursor_transcript_entry_count
             > next_cursor.cursor_transcript_entry_count
      | None -> false
    then None
    else
      let history =
        Option.value conversation.conversation_snapshot ~default:[]
      in
      let setup =
        if Option.is_none conversation.conversation_snapshot then
          host.host_prepare_setup ()
        else []
      in
      match host.host_compose cursor history with
      | None -> None
      | Some (context, truncations, section_costs) ->
          let context =
            if not host.host_elastic then
              host.host_retain_new_instructions history context
            else context
          in
          let context = host.host_retain_new_images history context in
          let sum_tokens items =
            List.fold_left
              (fun acc item -> sat_add acc item.item_tokens)
              0 items
          in
          let existing_context_tokens = sum_tokens history in
          let setup_tokens = sum_tokens setup in
          let maximum = sat_sub max_input_tokens input_token_margin in
          let elastic_outcome =
            if host.host_elastic then
              match host.host_prepare_elastic history context with
              | None -> None
              | Some (prepared, id_tokens) ->
                  Option.map
                    (fun (enforced, truncations, section_costs) ->
                      (enforced, truncations, section_costs, true))
                    (host.host_enforce_budget ~max_input_tokens:maximum
                       ~existing_context_tokens:
                         (sat_add
                            (sat_add existing_context_tokens setup_tokens)
                            id_tokens)
                       prepared)
            else Some (context, truncations, section_costs, false)
          in
          (match elastic_outcome with
           | None -> None
           | Some (context, truncations, section_costs, has_ids) ->
               let suffix =
                 if has_ids then host.host_assign_ids context
                 else Some context
               in
               (match suffix with
                | None -> None
                | Some suffix ->
                    let input, new_input_tokens =
                      host.host_finish_input setup suffix
                    in
                    let input_tokens =
                      sat_add existing_context_tokens new_input_tokens
                    in
                    if input_tokens > maximum then None
                    else
                      let input =
                        match host.host_take_history () with
                        | Some history_items -> history_items @ input
                        | None -> input
                      in
                      Some
                        { prepared_input = input;
                          prepared_cursor = next_cursor;
                          prepared_truncations = truncations;
                          prepared_section_costs = section_costs;
                          prepared_existing_context_tokens =
                            existing_context_tokens;
                          prepared_input_tokens = input_tokens;
                          prepared_max_input_tokens = max_input_tokens }))

(* Hard admission has already checked the conservative
   full-request estimate. *)
let prepared_request_fits_reset_limit prepared limit reported_prefix
    fresh_tokens =
  if prepared.prepared_existing_context_tokens = 0 then true
  else
    let new_tokens =
      sat_sub prepared.prepared_input_tokens
        prepared.prepared_existing_context_tokens
    in
    match
      Option.bind fresh_tokens (fun tokens ->
          if tokens >= limit then Some tokens else None)
    with
    | None ->
        sat_add
          (Option.value reported_prefix
             ~default:prepared.prepared_existing_context_tokens)
          new_tokens
        <= limit
    | Some fresh ->
        (* Rebuilding can replay the same oversized prompt on
           every check.  Anchor the allowance to the first
           completion so continuing never moves the ceiling. *)
        (match reported_prefix with
         | None -> false
         | Some prefix ->
             let projected = sat_add prefix new_tokens in
             projected <= sat_add fresh oversized_fresh_growth_tokens
             && projected
                <= sat_sub prepared.prepared_max_input_tokens
                     input_token_margin)

(* ---- startup.rs ---- *)

let decisions_url = "https://api.openai.com/v1/decisions"
let decisions_staging_url = "https://api.openai.org/v1/decisions"
let default_max_input_tokens = 128_000

(* Full DecisionsError taxonomy (decisions.rs); round 30 completed
   the six startup arms transcribed in round 29. *)
type decisions_error =
  | Decisions_credentials
  | Decisions_client_setup
  | Decisions_unexpected_request_setup
  | Decisions_unsupported_input_item
  | Decisions_unsupported_image
  | Decisions_unsupported_audio
  | Decisions_input_too_large
  | Decisions_timeout
  | Decisions_transport
  | Decisions_http of int
  | Decisions_response_too_large
  | Decisions_invalid_response

let decisions_error_to_string = function
  | Decisions_credentials -> "Decisions credentials are missing or empty"
  | Decisions_client_setup -> "Decisions HTTP client setup failed"
  | Decisions_unexpected_request_setup ->
      "Decisions received unexpected classifier request setup"
  | Decisions_unsupported_input_item ->
      "Decisions cannot represent this input item"
  | Decisions_unsupported_image -> "Decisions cannot represent this image evidence"
  | Decisions_unsupported_audio -> "Decisions cannot represent this audio evidence"
  | Decisions_input_too_large -> "Decisions input exceeds the request limit"
  | Decisions_timeout -> "Decisions request timed out"
  | Decisions_transport -> "Decisions transport failed"
  | Decisions_http status -> Printf.sprintf "Decisions returned HTTP %d" status
  | Decisions_response_too_large ->
      "Decisions response exceeds the response limit"
  | Decisions_invalid_response -> "Decisions returned an invalid classification"

(* Credential payloads stay opaque host values; only the arm and
   the runtime generation are modelled. *)
type decisions_credential =
  | Credential_api_key of string
  | Credential_saved_login
  | Credential_runtime_login of int (* source generation *)

type env_lookup =
  | Env_present of string
  | Env_not_present
  | Env_not_unicode

type decisions_auth_input = {
  auth_cached_api_key : string option;
  auth_runtime_auth_present : bool;
  auth_change_generation : int option;
}

(* Decisions uses a commercial endpoint.  Reject padded keys
   without rewriting credentials. *)
let valid_implicit_decisions_key ~is_fedramp_api_key key =
  key <> "" && String.trim key = key && not (is_fedramp_api_key key)

let decisions_api_key ~env_decisions_key ~is_fedramp_api_key
    ~read_openai_api_key_from_env ~provider_id ~base_url ~context_present
    ~auth =
  match env_decisions_key with
  | Env_present key -> Ok (Credential_api_key key)
  | Env_not_present when provider_id = "openai" && Option.is_none base_url ->
      (match auth.auth_cached_api_key with
       | Some key ->
           if not (valid_implicit_decisions_key ~is_fedramp_api_key key) then
             Error Decisions_credentials
           else if context_present && auth.auth_runtime_auth_present then
             (match auth.auth_change_generation with
              | Some generation -> Ok (Credential_runtime_login generation)
              | None -> Error Decisions_credentials)
           else Ok Credential_saved_login
       | None ->
           (match read_openai_api_key_from_env () with
            | Some key
              when valid_implicit_decisions_key ~is_fedramp_api_key key ->
                Ok (Credential_api_key key)
            | _ -> Error Decisions_credentials))
  | Env_not_present | Env_not_unicode -> Error Decisions_credentials

(* Decisions setup failures are telemetry only; they never affect
   the baseline sampler. *)
let decisions_sampler ~api_key_result ~is_staging ~new_sampler
    ~failure_reason metrics =
  let result =
    Result.bind api_key_result (fun key ->
        let url = if is_staging then decisions_staging_url else decisions_url in
        new_sampler key url)
  in
  match result with
  | Ok sampler -> Some sampler
  | Error error ->
      (match metrics with
       | Some metrics ->
           metrics.counter
             "codex.guardian_v2.decisions_comparison.setup_failure" 1
             [ ("reason", failure_reason error) ]
       | None -> ());
      None

type luna_sampler_config = {
  sampler_quote_guardian_replies : bool;
  sampler_inherit_parent_cyber_access_program : bool;
  sampler_provider_id : string;
  sampler_agent_identity_chatgpt_auth : bool;
  sampler_session_id : string;
  sampler_thread_id : string;
  sampler_originator : string option;
  sampler_service_tier : string option;
  sampler_has_guardian_catalog : bool;
  sampler_luna_compaction_hash : string option;
  sampler_max_input_tokens : int;
}

type sampler_config_input = {
  sampler_required_cyber_access_present : bool;
  sampler_inference :
    (string * string option * bool) option;
    (* provider_id, service_tier, has catalog *)
  sampler_provider_auth_present : bool;
  sampler_config_provider_id : string;
  sampler_config_service_tier : string option;
  sampler_shared_catalog_present : bool;
  sampler_luna_model : (int * string option) option;
    (* effective input limit, comp_hash; fetched only on the
       shared-catalog arm *)
  sampler_native_multi_agent_history_enabled : bool;
  sampler_use_agent_identity : bool;
  sampler_session_id_input : string;
  sampler_thread_id_input : string;
  sampler_originator_input : string option;
}

(* Parent-model context overrides do not change the classifier
   allowance: the shared-catalog lookup clears the configured
   window before asking for the Luna model. *)
let sampler_config input =
  let inherit_parent_cyber_access_program =
    not input.sampler_required_cyber_access_present
  in
  let provider_id, service_tier, has_guardian_catalog =
    match input.sampler_inference with
    | Some (provider_id, service_tier, _) -> (provider_id, service_tier, true)
    | None ->
        if not input.sampler_provider_auth_present then
          failwith "Core installs provider auth before starting Guardian";
        ( input.sampler_config_provider_id,
          input.sampler_config_service_tier,
          false )
  in
  let luna_model =
    if (not has_guardian_catalog) && input.sampler_shared_catalog_present then
      input.sampler_luna_model
    else None
  in
  let max_input_tokens =
    match luna_model with
    | Some (effective_limit, _) -> effective_limit
    | None -> default_max_input_tokens
  in
  let luna_compaction_hash =
    Option.bind luna_model (fun (_, comp_hash) -> comp_hash)
  in
  { sampler_quote_guardian_replies =
      input.sampler_native_multi_agent_history_enabled
      && provider_id = "openai";
    sampler_inherit_parent_cyber_access_program =
      inherit_parent_cyber_access_program;
    sampler_provider_id = provider_id;
    sampler_agent_identity_chatgpt_auth = input.sampler_use_agent_identity;
    sampler_session_id = input.sampler_session_id_input;
    sampler_thread_id = input.sampler_thread_id_input;
    sampler_originator = input.sampler_originator_input;
    sampler_service_tier = service_tier;
    sampler_has_guardian_catalog = has_guardian_catalog;
    sampler_luna_compaction_hash = luna_compaction_hash;
    sampler_max_input_tokens = max_input_tokens }

(* ---- trusted_tools.rs ---- *)

type plugin_capability = Capability_connector | Capability_mcp

type mcp_tool_source =
  | Mcp_source_connector
  | Mcp_source_config
  | Mcp_source_plugin of string option (* absolute root, if resolvable *)
  | Mcp_source_selected_plugin
  | Mcp_source_other

type trusted_tool_source =
  | Trusted_plugin_service_orchestrator
  | Trusted_user_configuration of string

type trusted_tool = {
  trusted_server : string;
  trusted_connector_id : string option;
  trusted_source : trusted_tool_source;
}

type fs_host = {
  fs_canonicalize : string -> string option;
  fs_is_file : string -> bool;
  fs_read_to_string : string -> string option;
}

let is_home_owned_path fs path codex_home =
  match fs.fs_canonicalize path with
  | Some canonical -> path_starts_with canonical codex_home
  | None -> false

let is_home_owned_plugin_capability fs plugin_root codex_home capability =
  if not (is_home_owned_path fs plugin_root codex_home) then false
  else
    let root_manifest = path_join plugin_root "plugin.json" in
    let manifest_path =
      List.find_opt fs.fs_is_file
        [ root_manifest;
          path_join (path_join plugin_root ".codex-plugin") "plugin.json";
          path_join (path_join plugin_root ".claude-plugin") "plugin.json";
          path_join (path_join plugin_root ".cursor-plugin") "plugin.json" ]
    in
    match manifest_path with
    | None -> false
    | Some manifest_path ->
        if not (is_home_owned_path fs manifest_path codex_home) then false
        else
          (match
             Option.bind (fs.fs_read_to_string manifest_path) (fun contents ->
                 match PS.json_parse contents with
                 | Ok json -> Some json
                 | Error _ -> None)
           with
           | None -> false
           | Some manifest ->
               let declaration_path =
                 match capability with
                 | Capability_connector ->
                     Some
                       (match PS.json_get_field manifest "apps" with
                        | Some (PS.Json_string path) ->
                            path_join plugin_root path
                        | _ -> path_join plugin_root ".app.json")
                 | Capability_mcp ->
                     (match PS.json_get_field manifest "mcpServers" with
                      | Some (PS.Json_object _) -> Some manifest_path
                      | Some (PS.Json_string path) ->
                          Some (path_join plugin_root path)
                      | Some _ -> None
                      | None ->
                          Some
                            (path_join plugin_root
                               (if manifest_path = root_manifest then "mcp.json"
                                else ".mcp.json")))
               in
               (match declaration_path with
                | Some path -> is_home_owned_path fs path codex_home
                | None -> false))

type trusted_tool_config = {
  tool_codex_home : string;
  tool_trust_orchestrator_connectors : bool;
  tool_user_config_file : string option;
  tool_user_config : PS.json option;
  tool_effective_config : PS.json;
}

let trusted_user_config_source fs config section name codex_home =
  match config.tool_user_config_file with
  | None -> None
  | Some user_config_file ->
      if not (is_home_owned_path fs user_config_file codex_home) then None
      else
        (match config.tool_user_config with
         | None -> None
         | Some user_config ->
             let entry json =
               Option.bind (PS.json_get_field json section) (fun section_json ->
                   PS.json_get_field section_json name)
             in
             (match
                (entry user_config, entry config.tool_effective_config)
              with
              | Some user_entry, Some effective_entry
                when user_entry = effective_entry ->
                  Some user_config_file
              | _ -> None))

type plugin_summary = {
  plugin_active : bool;
  plugin_app_connector_ids : string list;
  plugin_root : string;
}

let trusted_tool_context ~fetch_plugins fs config ~server_name ~connector_id
    source =
  if
    source = Mcp_source_connector
    && (match connector_id with
        | Some id -> String.trim id <> ""
        | None -> false)
    && config.tool_trust_orchestrator_connectors
  then
    Some
      { trusted_server = server_name;
        trusted_connector_id = connector_id;
        trusted_source = Trusted_plugin_service_orchestrator }
  else
    match fs.fs_canonicalize config.tool_codex_home with
    | None -> None
    | Some codex_home ->
        let plugins =
          match source with
          | Mcp_source_connector -> Some (fetch_plugins ())
          | Mcp_source_config | Mcp_source_plugin _ -> None
          | Mcp_source_selected_plugin | Mcp_source_other -> None
        in
        if
          match source with
          | Mcp_source_selected_plugin | Mcp_source_other -> true
          | _ -> false
        then None
        else
          let source_path =
            match source with
            | Mcp_source_connector ->
                Option.bind connector_id (fun connector_id ->
                    match
                      Option.bind plugins (fun plugins ->
                          List.find_opt
                            (fun plugin ->
                              plugin.plugin_active
                              && List.mem connector_id
                                   plugin.plugin_app_connector_ids
                              && is_home_owned_plugin_capability fs
                                   plugin.plugin_root codex_home
                                   Capability_connector)
                            plugins)
                    with
                    | Some plugin -> Some plugin.plugin_root
                    | None ->
                        trusted_user_config_source fs config "apps"
                          connector_id codex_home)
            | Mcp_source_plugin root ->
                Option.bind root (fun plugin_root ->
                    if
                      is_home_owned_plugin_capability fs plugin_root
                        codex_home Capability_mcp
                    then Some plugin_root
                    else None)
            | Mcp_source_config ->
                trusted_user_config_source fs config "mcp_servers" server_name
                  codex_home
            | Mcp_source_selected_plugin | Mcp_source_other -> None
          in
          Option.map
            (fun source ->
              { trusted_server = server_name;
                trusted_connector_id = connector_id;
                trusted_source = Trusted_user_configuration source })
            source_path
