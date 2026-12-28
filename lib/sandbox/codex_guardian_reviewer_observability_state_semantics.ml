(* Completeness deepening round 47 (sandbox): guardian-reviewer
   observability + execution-state cluster (2026-12-25).

   Census at cf5ff860 vs upstream 52baeae: remaining plan-only 0
   (round 4, re-verified; platform arms stay labelled unverified,
   never fake-green).  Guardian production surfaces are absent-by-
   name 0 since round 43, so this round deepens the thinnest
   guardian cluster body-by-body against upstream:
   ext/guardian-reviewer/src/{metrics,elicitation,execution,
   conversation,review_state}.rs plus the TokenUsage helpers in
   protocol/src/protocol.rs and sanitize_metric_tag_value in
   utils/string/src/lib.rs, 52 bodies semantic 1:1 under upstream
   names (factored stages counted where upstream inlines them):
   metrics 16 (token_usage_delta, cached_input, non_cached_input,
   blended_total, sanitize_metric_tag_value, emit_guardian_review_
   metrics {counter tags, duration, attempt histogram, retry
   counter, ttft, token gate}, emit_guardian_token_usage_
   histograms, guardian_review_metric_tags, decision_tag,
   terminal_status_tag, failure_reason_tag, approval_request_
   source_tag, reviewed_action_tag, session_kind_tag, optional_
   bool_tag, bool_tag, risk_level_tag, user_authorization_tag,
   outcome_tag), elicitation 8 (guardian_elicitation_review_
   request, meta_requests_approval_request, metadata_str,
   metadata_owned_string, mcp_elicitation_response_from_guardian_
   decision, mcp_elicitation_decline_with_message, mcp_elicitation_
   decline_without_message, mcp_elicitation_auto_meta), execution
   9 (submit_turn/next_event/admit_context/interrupt/retry_at
   runtime record, start_review_turn, wait_for_guardian_review,
   event_matches_turn, interrupt_and_drain_turn), conversation 11
   (ConversationCheckpoint::history, ConversationState::{default,
   from, cursor, completed_review_count, reset_transcript, admit_
   transcript, complete_review, commit_snapshot, checkpoint_with,
   snapshot, take_history} counted as 11 with default/from merged
   constructors), review_state 8 (GuardianReviewState::
   {transcript_mode, record_transcript, for_session, commit_
   snapshot, fork_snapshot, fork_history}, admit_node_repl_
   evidence, ReviewerSelection/GuardianTranscriptSource shapes).
   Total 52.

   Deviations found in the round-22/23 modules and fixed both
   there and here: metadata_owned_string trimmed ASCII whitespace
   only where Rust str::trim is Unicode; sanitize_metric_tag_value
   mapped bytes where Rust maps chars (one '_' per non-ASCII
   char, not per UTF-8 byte); metadata lookup took the first
   assoc entry where a serde_json Map keeps the last inserted
   value; TurnInputSubmission::NotSubmitted rendered its reason
   as a raw string where upstream Debug renders the
   NotSubmittedReason variant name.  Host effects (telemetry
   sinks, runtime futures, deadline/cancel races, history
   capture) enter as injected fields/callbacks invoked in
   upstream order; tag tables/order, validation order/wording,
   drain/admission order and checkpoint bookkeeping execute for
   real.  No platform arms; platform_verified = false.
   Approximations: async races are injected fired-flags polled
   timeout, cancel, event (upstream tokio::select! is unbiased);
   durations are integer milliseconds; JSON meta is an ordered
   assoc projection with serde Map last-wins lookup.  ococ
   overlap registered only: no ococ guardian reviewer metrics,
   elicitation, execution or conversation-state code. *)

let platform_verified = false
let deepened_count = 52

module M = Codex_guardian_reviewer_metrics_elicitation_semantics
module E = Codex_guardian_reviewer_execution_state_semantics

(* ---- UTF-8 / Rust char semantics ---- *)

(* Decode UTF-8 into code points; invalid bytes become U+FFFD,
   matching Rust String char iteration over valid UTF-8 input. *)
let utf8_codepoints s =
  let n = String.length s in
  let rec go i acc =
    if i >= n then List.rev acc
    else
      let b = Char.code s.[i] in
      if b < 0x80 then go (i + 1) (b :: acc)
      else if b >= 0xC2 && b < 0xE0 && i + 1 < n then
        go (i + 2) (((b land 0x1F) lsl 6) lor (Char.code s.[i + 1] land 0x3F) :: acc)
      else if b >= 0xE0 && b < 0xF0 && i + 2 < n then
        go (i + 3)
          (((b land 0x0F) lsl 12)
           lor ((Char.code s.[i + 1] land 0x3F) lsl 6)
           lor (Char.code s.[i + 2] land 0x3F) :: acc)
      else if b >= 0xF0 && b < 0xF5 && i + 3 < n then
        go (i + 4)
          (((b land 0x07) lsl 18)
           lor ((Char.code s.[i + 1] land 0x3F) lsl 12)
           lor ((Char.code s.[i + 2] land 0x3F) lsl 6)
           lor (Char.code s.[i + 3] land 0x3F) :: acc)
      else go (i + 1) (0xFFFD :: acc)
  in
  go 0 []

let utf8_of_codepoint buf cp =
  if cp < 0x80 then Buffer.add_char buf (Char.chr cp)
  else if cp < 0x800 then begin
    Buffer.add_char buf (Char.chr (0xC0 lor (cp lsr 6)));
    Buffer.add_char buf (Char.chr (0x80 lor (cp land 0x3F)))
  end
  else if cp < 0x10000 then begin
    Buffer.add_char buf (Char.chr (0xE0 lor (cp lsr 12)));
    Buffer.add_char buf (Char.chr (0x80 lor ((cp lsr 6) land 0x3F)));
    Buffer.add_char buf (Char.chr (0x80 lor (cp land 0x3F)))
  end
  else begin
    Buffer.add_char buf (Char.chr (0xF0 lor (cp lsr 18)));
    Buffer.add_char buf (Char.chr (0x80 lor ((cp lsr 12) land 0x3F)));
    Buffer.add_char buf (Char.chr (0x80 lor ((cp lsr 6) land 0x3F)));
    Buffer.add_char buf (Char.chr (0x80 lor (cp land 0x3F)))
  end

let string_of_codepoints cps =
  let buf = Buffer.create 32 in
  List.iter (utf8_of_codepoint buf) cps;
  Buffer.contents buf

(* Rust char::is_whitespace (Unicode White_Space property). *)
let char_is_whitespace cp =
  match cp with
  | 0x09 | 0x0A | 0x0B | 0x0C | 0x0D | 0x20 | 0x85 | 0xA0 | 0x1680
  | 0x2000 | 0x2001 | 0x2002 | 0x2003 | 0x2004 | 0x2005 | 0x2006
  | 0x2007 | 0x2008 | 0x2009 | 0x200A | 0x2028 | 0x2029 | 0x202F
  | 0x205F | 0x3000 -> true
  | _ -> false

(* Rust str::trim: Unicode whitespace both ends. *)
let rust_trim s =
  let cps = utf8_codepoints s in
  let rec drop = function
    | cp :: rest when char_is_whitespace cp -> drop rest
    | rest -> rest
  in
  string_of_codepoints (List.rev (drop (List.rev (drop cps))))

(* Rust Debug for String: quoted, escapes for quote, backslash,
   \n \r \t \0, other control chars as \u{..}. *)
let rust_debug_string s =
  let buf = Buffer.create (String.length s + 2) in
  Buffer.add_char buf '"';
  List.iter
    (fun cp ->
      match cp with
      | 0x22 -> Buffer.add_string buf "\\\""
      | 0x5C -> Buffer.add_string buf "\\\\"
      | 0x0A -> Buffer.add_string buf "\\n"
      | 0x0D -> Buffer.add_string buf "\\r"
      | 0x09 -> Buffer.add_string buf "\\t"
      | 0x00 -> Buffer.add_string buf "\\0"
      | cp when cp < 0x20 || cp = 0x7F ->
          Buffer.add_string buf (Printf.sprintf "\\u{%x}" cp)
      | cp -> utf8_of_codepoint buf cp)
    (utf8_codepoints s);
  Buffer.add_char buf '"';
  Buffer.contents buf

(* ---- metrics.rs + protocol TokenUsage + utils/string ---- *)

type token_usage = M.token_usage

let cached_input (usage : token_usage) = max 0 usage.cached_input_tokens

let non_cached_input (usage : token_usage) =
  max 0 (usage.input_tokens - cached_input usage)

let blended_total (usage : token_usage) =
  max 0 (non_cached_input usage + max 0 usage.output_tokens)

let token_usage_delta (start : token_usage) (end_ : token_usage) : token_usage =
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

(* sanitize_metric_tag_value: char-wise; ASCII alnum and . _ - /
   survive, every other char becomes one '_'; trim '_'; empty or
   no ASCII alnum becomes "unspecified"; cap 256 bytes (the
   trimmed string is pure ASCII by then, so byte cap is exact). *)
let sanitize_metric_tag_value value =
  let sanitized =
    List.map
      (fun cp ->
        if (cp >= 0x61 && cp <= 0x7A)
           || (cp >= 0x41 && cp <= 0x5A)
           || (cp >= 0x30 && cp <= 0x39)
           || cp = 0x2E || cp = 0x5F || cp = 0x2D || cp = 0x2F
        then cp
        else 0x5F)
      (utf8_codepoints value)
  in
  let rec drop_underscore = function
    | 0x5F :: rest -> drop_underscore rest
    | rest -> rest
  in
  let trimmed =
    List.rev (drop_underscore (List.rev (drop_underscore sanitized)))
  in
  let has_alnum =
    List.exists
      (fun cp ->
        (cp >= 0x61 && cp <= 0x7A)
        || (cp >= 0x41 && cp <= 0x5A)
        || (cp >= 0x30 && cp <= 0x39))
      trimmed
  in
  if trimmed = [] || not has_alnum then "unspecified"
  else
    let s = string_of_codepoints trimmed in
    if String.length s <= 256 then s else String.sub s 0 256

let decision_tag = M.decision_tag
let terminal_status_tag = M.terminal_status_tag
let failure_reason_tag = M.failure_reason_tag
let approval_request_source_tag = M.approval_request_source_tag
let reviewed_action_tag = M.reviewed_action_tag
let session_kind_tag = M.session_kind_tag
let optional_bool_tag = M.optional_bool_tag
let bool_tag = M.bool_tag
let risk_level_tag = M.risk_level_tag
let user_authorization_tag = M.user_authorization_tag
let outcome_tag = M.outcome_tag

(* Tag order is the upstream vec! order; model/effort sanitized,
   absent becomes "none", context_mode absent becomes "unknown". *)
let guardian_review_metric_tags (result : M.analytics_result)
    approval_request_source reviewed_action =
  [ ("context_mode",
     Option.value result.guardian_context_mode ~default:"unknown");
    ("decision", decision_tag result.decision);
    ("terminal_status", terminal_status_tag result.terminal_status);
    ("failure_reason", failure_reason_tag result.failure_reason);
    ("approval_request_source",
     approval_request_source_tag approval_request_source);
    ("action", reviewed_action_tag reviewed_action);
    ("session_kind", session_kind_tag result.guardian_session_kind);
    ("had_prior_review_context",
     optional_bool_tag result.had_prior_review_context);
    ("reviewed_action_truncated", bool_tag result.reviewed_action_truncated);
    ("risk_level", risk_level_tag result.risk_level);
    ("user_authorization", user_authorization_tag result.user_authorization);
    ("outcome", outcome_tag result.outcome);
    ("guardian_model",
     match result.guardian_model with
     | Some model -> sanitize_metric_tag_value model
     | None -> "none");
    ("guardian_reasoning_effort",
     match result.guardian_reasoning_effort with
     | Some effort -> sanitize_metric_tag_value effort
     | None -> "none") ]

type emission =
  | Counter of string * int * (string * string) list
  | Duration_ms of string * int * (string * string) list
  | Histogram of string * int * (string * string) list
  | Histogram_boundaries of string * int * float list * (string * string) list

let emit_guardian_token_usage_histograms sink (usage : token_usage) base_tags =
  List.iter
    (fun (token_type, value) ->
      sink
        (Histogram
           ( M.guardian_review_token_usage_metric, value,
             base_tags @ [ ("token_type", token_type) ] )))
    [ ("total", max 0 usage.total_tokens);
      ("input", max 0 usage.input_tokens);
      ("cached_input", cached_input usage);
      ("cache_write_input", max 0 usage.cache_write_input_tokens);
      ("non_cached_input", non_cached_input usage);
      ("output", max 0 usage.output_tokens);
      ("reasoning_output", max 0 usage.reasoning_output_tokens) ]

(* Emission order: count counter (base + OpenAI-Apps-only tool tag
   + context_changed + turn_origin), duration, attempt histogram
   with boundaries [0;1;2;3], retry counter, optional TTFT,
   optional token histograms.  Duration/attempt/retry/TTFT/token
   carry base tags only. *)
let emit_guardian_review_metrics sink (result : M.analytics_result)
    approval_request_source reviewed_action turn_origin elapsed_ms =
  let tags =
    guardian_review_metric_tags result approval_request_source reviewed_action
  in
  let mcp_tags =
    match reviewed_action with
    | M.Mcp_tool_call (server, tool_name)
      when server = M.codex_apps_mcp_server_name ->
        [ ("tool", sanitize_metric_tag_value tool_name) ]
    | _ -> []
  in
  sink
    (Counter
       ( M.guardian_review_count_metric, 1,
         tags @ mcp_tags
         @ [ ("context_changed", bool_tag result.context_changed);
             ("turn_origin", turn_origin) ] ));
  sink (Duration_ms (M.guardian_review_duration_metric, elapsed_ms, tags));
  sink
    (Histogram_boundaries
       ("codex.guardian.review.attempt_count", result.attempt_count,
        [ 0.; 1.; 2.; 3. ], tags));
  sink
    (Counter
       ( "codex.guardian.review.retry_outcome", 1,
         tags @ [ ("retried", bool_tag (result.attempt_count > 1)) ] ));
  (match result.time_to_first_token_ms with
   | Some ms ->
       sink (Duration_ms (M.guardian_review_ttft_duration_metric, ms, tags))
   | None -> ());
  match result.token_usage with
  | Some usage -> emit_guardian_token_usage_histograms sink usage tags
  | None -> ()

(* ---- elicitation.rs ---- *)

type json_value = M.json_value

(* serde_json Map lookup: duplicate keys keep the last value. *)
let metadata_get meta key =
  List.fold_left
    (fun acc (k, v) -> if k = key then Some v else acc)
    None meta

let metadata_str meta key =
  match metadata_get meta key with
  | Some (M.Json_string value) -> Some value
  | _ -> None

let metadata_owned_string meta key =
  match metadata_str meta key with
  | Some value ->
      let trimmed = rust_trim value in
      if trimmed = "" then None else Some trimmed
  | None -> None

let meta_requests_approval_request meta =
  match meta with
  | Some meta ->
      metadata_str meta M.mcp_elicitation_request_type_key
      = Some M.mcp_elicitation_request_type_approval_request
  | None -> false

(* Validation order: mode, meta presence, request type, approval
   kind, empty schema, non-empty tool_name, object tool_params. *)
let guardian_elicitation_review_request (request : M.elicitation_review_request)
    originating_call_id =
  match request.elicitation with
  | M.Mcp_url meta ->
      if meta_requests_approval_request meta then
        M.Decline
          "guardian MCP elicitation review only supports form elicitations"
      else M.Not_requested
  | M.Mcp_other_mode ->
      M.Decline
        "guardian MCP elicitation review does not support this elicitation mode"
  | M.Openai_form | M.Openai_elicitation_form | M.User_verification ->
      M.Not_requested
  | M.Mcp_form (meta, schema_nonempty) -> (
      match meta with
      | None -> M.Not_requested
      | Some meta ->
          if metadata_str meta M.mcp_elicitation_request_type_key
             <> Some M.mcp_elicitation_request_type_approval_request
          then M.Not_requested
          else if metadata_str meta M.mcp_elicitation_approval_kind_key
                  <> Some M.mcp_elicitation_approval_kind_mcp_tool_call
          then
            M.Decline
              "guardian MCP elicitation metadata must declare mcp_tool_call \
               approval kind"
          else if schema_nonempty then
            M.Decline
              "guardian MCP elicitation review only supports empty form schemas"
          else
            match metadata_owned_string meta M.mcp_elicitation_tool_name_key with
            | None ->
                M.Decline
                  "guardian MCP elicitation metadata must include a non-empty \
                   tool_name"
            | Some tool_name -> (
                match metadata_get meta M.mcp_elicitation_tool_params_key with
                | Some (M.Json_object _ as arguments) ->
                    M.Approval_request
                      ( { M.request_id_field =
                            (match originating_call_id with
                             | Some id -> id
                             | None ->
                                 Printf.sprintf "mcp_elicitation:%s:%s"
                                   request.server_name request.request_id);
                          request_server = request.server_name;
                          request_tool_name = tool_name;
                          request_arguments = Some arguments;
                          request_connector_id =
                            metadata_owned_string meta
                              M.mcp_elicitation_connector_id_key;
                          request_connector_name =
                            metadata_owned_string meta
                              M.mcp_elicitation_connector_name_key;
                          request_connector_description =
                            metadata_owned_string meta
                              M.mcp_elicitation_connector_description_key;
                          request_connected_account_email = None;
                          request_tool_title =
                            metadata_owned_string meta
                              M.mcp_elicitation_tool_title_key;
                          request_tool_description =
                            metadata_owned_string meta
                              M.mcp_elicitation_tool_description_key },
                        originating_call_id )
                | Some _ ->
                    M.Decline
                      "guardian MCP elicitation tool_params must be an object"
                | None ->
                    M.Approval_request
                      ( { M.request_id_field =
                            (match originating_call_id with
                             | Some id -> id
                             | None ->
                                 Printf.sprintf "mcp_elicitation:%s:%s"
                                   request.server_name request.request_id);
                          request_server = request.server_name;
                          request_tool_name = tool_name;
                          request_arguments = Some (M.Json_object []);
                          request_connector_id =
                            metadata_owned_string meta
                              M.mcp_elicitation_connector_id_key;
                          request_connector_name =
                            metadata_owned_string meta
                              M.mcp_elicitation_connector_name_key;
                          request_connector_description =
                            metadata_owned_string meta
                              M.mcp_elicitation_connector_description_key;
                          request_connected_account_email = None;
                          request_tool_title =
                            metadata_owned_string meta
                              M.mcp_elicitation_tool_title_key;
                          request_tool_description =
                            metadata_owned_string meta
                              M.mcp_elicitation_tool_description_key },
                        originating_call_id )))

let mcp_elicitation_auto_meta () =
  M.Json_object
    [ (M.mcp_elicitation_approvals_reviewer_key, M.Json_string "auto_review") ]

let mcp_elicitation_decline_with_message message =
  { M.response_action = M.Decline_action;
    response_content = None;
    response_meta =
      Some
        (M.Json_object
           [ (M.mcp_elicitation_decline_message_key, M.Json_string message);
             (M.mcp_elicitation_approvals_reviewer_key,
              M.Json_string "auto_review") ]) }

let mcp_elicitation_decline_without_message () =
  { M.response_action = M.Decline_action;
    response_content = None;
    response_meta = Some (mcp_elicitation_auto_meta ()) }

let mcp_elicitation_response_from_guardian_decision decision
    ~timeout_instructions =
  match decision with
  | M.Decision_approved | M.Decision_approved_for_session
  | M.Decision_approved_mcp_policy_amendment
  | M.Decision_approved_execpolicy_amendment
  | M.Decision_network_policy_amendment ->
      { M.response_action = M.Accept;
        response_content = Some (M.Json_object []);
        response_meta = Some (mcp_elicitation_auto_meta ()) }
  | M.Decision_denied rejection ->
      mcp_elicitation_decline_with_message rejection
  | M.Decision_timed_out ->
      mcp_elicitation_decline_with_message timeout_instructions
  | M.Decision_abort ->
      { M.response_action = M.Cancel;
        response_content = None;
        response_meta = Some (mcp_elicitation_auto_meta ()) }

(* ---- execution.rs ---- *)

type not_submitted_reason =
  | Superseded
  | Server_draining
  | Not_idle
  | Pending_trigger_turn
  | Plan_mode

let not_submitted_reason_debug = function
  | Superseded -> "Superseded"
  | Server_draining -> "ServerDraining"
  | Not_idle -> "NotIdle"
  | Pending_trigger_turn -> "PendingTriggerTurn"
  | Plan_mode -> "PlanMode"

type turn_input_submission =
  | Accepted
  | Started of {
      turn_id : string;
      root_turn_id : string;
      user_item_uuid : string option;
    }
  | Steered of {
      turn_id : string;
      root_turn_id : string;
      user_item_uuid : string option;
    }
  | Not_submitted of { reason : not_submitted_reason }

(* Derived Rust Debug: strings quoted/escaped, uuid bare. *)
let turn_input_submission_debug = function
  | Accepted -> "Accepted"
  | Started { turn_id; root_turn_id; user_item_uuid } ->
      Printf.sprintf
        "Started { turn_id: %s, root_turn_id: %s, user_item_uuid: %s }"
        (rust_debug_string turn_id) (rust_debug_string root_turn_id)
        (match user_item_uuid with
         | None -> "None"
         | Some uuid -> Printf.sprintf "Some(%s)" uuid)
  | Steered { turn_id; root_turn_id; user_item_uuid } ->
      Printf.sprintf
        "Steered { turn_id: %s, root_turn_id: %s, user_item_uuid: %s }"
        (rust_debug_string turn_id) (rust_debug_string root_turn_id)
        (match user_item_uuid with
         | None -> "None"
         | Some uuid -> Printf.sprintf "Some(%s)" uuid)
  | Not_submitted { reason } ->
      Printf.sprintf "NotSubmitted { reason: %s }"
        (not_submitted_reason_debug reason)

type reviewer_runtime = {
  submit_turn : string -> (turn_input_submission, string) result;
  next_event : unit -> (E.event, string) result;
  admit_context : E.event -> unit;
  interrupt : unit -> (unit, string) result;
  retry_at : string -> int option;
}

let guardian_interrupt_drain_timeout_secs = 5

(* Only Started yields the turn id; deadline/cancel outcomes pass
   through; any other submission or submit error is SessionFailed
   with no error_info and no retry_at. *)
let start_review_turn runtime ~request ~deadline_elapsed ~cancelled =
  if deadline_elapsed then Error E.Timed_out
  else if cancelled then Error E.Aborted
  else
    match runtime.submit_turn request with
    | Ok (Started { turn_id; _ }) -> Ok turn_id
    | result ->
        Error
          (E.Session_failed
             { error =
                 (match result with
                  | Ok submission ->
                      Printf.sprintf
                        "guardian review input was not started: %s"
                        (turn_input_submission_debug submission)
                  | Error error -> error);
               error_info = None;
               retry_at = None })

let event_matches_turn (event : E.event) expected_turn_id =
  if event.id <> expected_turn_id then false
  else
    match event.msg with
    | E.Turn_complete turn_complete -> turn_complete.turn_id = expected_turn_id
    | E.Turn_aborted turn_id -> turn_id = Some expected_turn_id
    | _ -> true

(* Interrupt result ignored; drain admits matching events only,
   ends on matching TurnAborted/TurnComplete, read errors
   propagate, 5s timeout wording verbatim. *)
let interrupt_and_drain_turn runtime ~expected_turn_id ~drain_timed_out =
  let _ = runtime.interrupt () in
  let rec drain () =
    if drain_timed_out () then
      Error "timed out draining guardian review session after interrupt"
    else
      match runtime.next_event () with
      | Error error -> Error error
      | Ok event ->
          if not (event_matches_turn event expected_turn_id) then drain ()
          else begin
            runtime.admit_context event;
            match event.msg with
            | E.Turn_aborted _ | E.Turn_complete _ -> Ok ()
            | _ -> drain ()
          end
  in
  drain ()

type review_turn_result = E.Execution.review_turn_result

let wait_for_guardian_review runtime ~expected_turn_id ~timeout_fired
    ~cancel_fired ~drain_timed_out ~(analytics_result : E.analytics_result)
    ~deny_threshold_basis_points : review_turn_result =
  let last_error = ref None in
  let interrupt_disposition () =
    match interrupt_and_drain_turn runtime ~expected_turn_id ~drain_timed_out with
    | Ok () -> E.Rollback
    | Error _ -> E.Discard
  in
  let rec loop () : review_turn_result =
    if timeout_fired () then
      { outcome = E.Timed_out;
        disposition = interrupt_disposition ();
        turn_completed = false }
    else if cancel_fired () then
      { outcome = E.Aborted;
        disposition = interrupt_disposition ();
        turn_completed = false }
    else
      match runtime.next_event () with
      | Error err ->
          { outcome = E.Completed (Error err);
            disposition = E.Discard;
            turn_completed = false }
      | Ok event when not (event_matches_turn event expected_turn_id) -> loop ()
      | Ok ({ msg = E.Item_completed | E.Raw_response_item _; _ } as event) ->
          runtime.admit_context event;
          loop ()
      | Ok { msg = E.Turn_complete turn_complete; _ } ->
          analytics_result.time_to_first_token_ms <-
            (match turn_complete.time_to_first_token_ms with
             | Some ms when ms >= 0 -> Some ms
             | _ -> None);
          (match (turn_complete.last_agent_message, !last_error) with
           | None, Some (error : E.error_event) ->
               { outcome =
                   E.Session_failed
                     { error = error.message;
                       error_info = error.codex_error_info;
                       retry_at = runtime.retry_at expected_turn_id };
                 disposition = E.Reusable;
                 turn_completed = true }
           | last_agent_message, _ ->
               { outcome =
                   E.Completed
                     (Ok
                        (Option.map
                           (fun raw ->
                             E.guardian_review_response_new raw
                               deny_threshold_basis_points)
                           last_agent_message));
                 disposition = E.Reusable;
                 turn_completed = true })
      | Ok { msg = E.Error_msg error; _ } ->
          last_error := Some error;
          loop ()
      | Ok { msg = E.Turn_aborted _; _ } ->
          { outcome = E.Aborted; disposition = E.Rollback; turn_completed = false }
      | Ok _ -> loop ()
  in
  loop ()

(* ---- conversation.rs ---- *)

module Conversation = struct
  type 'h checkpoint = 'h E.Conversation.checkpoint
  type 'h state = 'h E.Conversation.state

  let history = E.Conversation.history
  let default = E.Conversation.default
  let from_checkpoint = E.Conversation.from_checkpoint
  let cursor = E.Conversation.cursor
  let completed_review_count = E.Conversation.completed_review_count
  let reset_transcript = E.Conversation.reset_transcript
  let admit_transcript = E.Conversation.admit_transcript
  let complete_review = E.Conversation.complete_review
  let checkpoint_with = E.Conversation.checkpoint_with
  let commit_snapshot = E.Conversation.commit_snapshot
  let snapshot = E.Conversation.snapshot
  let take_history = E.Conversation.take_history
end

(* ---- review_state.rs ---- *)

module Review_state = struct
  let guardian_transcript_start = ">>> TRANSCRIPT START\n"
  let guardian_transcript_delta_start = ">>> TRANSCRIPT DELTA START\n"

  type guardian_transcript_source = E.Review_state.guardian_transcript_source
  type reviewer_selection = E.Review_state.reviewer_selection
  type guardian_review_state = E.Review_state.guardian_review_state

  let transcript_mode = E.Review_state.transcript_mode
  let record_transcript = E.Review_state.record_transcript
  let for_session = E.Review_state.for_session
  let fork_history = E.Review_state.fork_history
  let commit_snapshot = E.Review_state.commit_snapshot
  let fork_snapshot = E.Review_state.fork_snapshot
  let admit_node_repl_evidence = E.Review_state.admit_node_repl_evidence
end
