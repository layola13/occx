(* Completeness deepening round 22 (sandbox): guardian-reviewer
   metrics + MCP elicitation bodies (2026-12-25).

   Census at e0da71f7 vs upstream 52baeae: remaining plan-only 0
   (round 4, re-verified); the same non-test function-name sweep
   found ext/guardian-reviewer/src/metrics.rs (736 lines incl.
   tests, 13 production bodies absent by name across all of occx)
   and ext/guardian-reviewer/src/elicitation.rs (211 lines, all 8
   bodies absent) named by no sandbox module.  This module
   transcribes both files semantic 1:1 under upstream names:
   token_usage_delta, emit_guardian_review_metrics,
   emit_guardian_token_usage_histograms, guardian_review_metric_tags,
   decision_tag, terminal_status_tag, failure_reason_tag,
   approval_request_source_tag, reviewed_action_tag, session_kind_tag,
   optional_bool_tag, bool_tag, risk_level_tag, user_authorization_tag,
   outcome_tag, guardian_elicitation_review_request,
   meta_requests_approval_request, metadata_str,
   metadata_owned_string, mcp_elicitation_response_from_guardian_decision,
   mcp_elicitation_decline_with_message,
   mcp_elicitation_decline_without_message, mcp_elicitation_auto_meta.

   Host effects (SessionTelemetry counter/duration/histogram sinks,
   sanitize_metric_tag_value from codex-utils-string, resolved
   timeout instructions) enter as injected inputs; tag tables and
   order, the OpenAI-Apps-only MCP tool tag gate, attempt/retry/TTFT
   emission order, token histogram order and clamping, elicitation
   mode/metadata/schema/tool_name/tool_params validation order and
   wording, synthetic-id construction and decision-to-response
   mapping execute for real.  No platform arms (platform_verified =
   false per convention).  Approximations registered:
   GuardianReviewAnalyticsResult / GuardianReviewedAction /
   Elicitation / meta JSON are projections (meta values are a tagged
   JSON projection; only string/object shape is inspected, exactly
   as upstream); ApprovalsReviewer::AutoReview serializes as
   "auto_review" in the meta projection.  ococ overlap registered
   only: no ococ guardian metrics or MCP elicitation review. *)

let platform_verified = false
let deepened_count = 23

(* ---- metrics.rs ---- *)

let guardian_review_count_metric = "codex.guardian.review"
let guardian_review_duration_metric = "codex.guardian.review.duration_ms"
let guardian_review_ttft_duration_metric =
  "codex.guardian.review.ttft.duration_ms"
let guardian_review_token_usage_metric = "codex.guardian.review.token_usage"
let codex_apps_mcp_server_name = "codex_apps"

type token_usage = {
  input_tokens : int;
  cached_input_tokens : int;
  cache_write_input_tokens : int;
  output_tokens : int;
  reasoning_output_tokens : int;
  total_tokens : int;
  codex_rollout_budget_units : int option;
}

let token_usage_zero =
  { input_tokens = 0; cached_input_tokens = 0; cache_write_input_tokens = 0;
    output_tokens = 0; reasoning_output_tokens = 0; total_tokens = 0;
    codex_rollout_budget_units = None }

let cached_input usage = max 0 usage.cached_input_tokens
let non_cached_input usage = max 0 (usage.input_tokens - cached_input usage)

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

type review_decision = Approved | Denied | Aborted

type terminal_status =
  | Status_approved
  | Status_denied
  | Status_aborted
  | Status_timed_out
  | Status_failed_closed

type failure_reason =
  | Timeout
  | Cancelled
  | Stale_authorization
  | Prompt_build_error
  | Session_error
  | Parse_error

type approval_request_source = Main_turn | Delegated_subagent

type reviewed_action =
  | Native_tool_call
  | Shell
  | Unified_exec
  | Write_stdin
  | Execve
  | Apply_patch
  | Network_access
  | Mcp_tool_call of string * string (* server, tool_name *)
  | Request_permissions

type session_kind = Trunk_new | Trunk_reused | Ephemeral_forked
type risk_level = Low | Medium | High | Critical
type user_authorization = Auth_unknown | Auth_low | Auth_medium | Auth_high
type assessment_outcome = Allow | Deny

type analytics_result = {
  guardian_context_mode : string option;
  decision : review_decision;
  terminal_status : terminal_status;
  failure_reason : failure_reason option;
  guardian_session_kind : session_kind option;
  had_prior_review_context : bool option;
  reviewed_action_truncated : bool;
  risk_level : risk_level option;
  user_authorization : user_authorization option;
  outcome : assessment_outcome option;
  guardian_model : string option;
  guardian_reasoning_effort : string option;
  context_changed : bool;
  attempt_count : int;
  time_to_first_token_ms : int option;
  token_usage : token_usage option;
}

let decision_tag = function
  | Approved -> "approved"
  | Denied -> "denied"
  | Aborted -> "aborted"

let terminal_status_tag = function
  | Status_approved -> "approved"
  | Status_denied -> "denied"
  | Status_aborted -> "aborted"
  | Status_timed_out -> "timed_out"
  | Status_failed_closed -> "failed_closed"

let failure_reason_tag = function
  | Some Timeout -> "timeout"
  | Some Cancelled -> "cancelled"
  | Some Stale_authorization -> "stale_authorization"
  | Some Prompt_build_error -> "prompt_build_error"
  | Some Session_error -> "session_error"
  | Some Parse_error -> "parse_error"
  | None -> "none"

let approval_request_source_tag = function
  | Main_turn -> "main_turn"
  | Delegated_subagent -> "delegated_subagent"

let reviewed_action_tag = function
  | Native_tool_call -> "native_tool_call"
  | Shell -> "shell"
  | Unified_exec -> "unified_exec"
  | Write_stdin -> "write_stdin"
  | Execve -> "execve"
  | Apply_patch -> "apply_patch"
  | Network_access -> "network_access"
  | Mcp_tool_call _ -> "mcp_tool_call"
  | Request_permissions -> "request_permissions"

let session_kind_tag = function
  | Some Trunk_new -> "trunk_new"
  | Some Trunk_reused -> "trunk_reused"
  | Some Ephemeral_forked -> "ephemeral_forked"
  | None -> "none"

let optional_bool_tag = function
  | Some true -> "true"
  | Some false -> "false"
  | None -> "unknown"

let bool_tag value = if value then "true" else "false"

let risk_level_tag = function
  | Some Low -> "low"
  | Some Medium -> "medium"
  | Some High -> "high"
  | Some Critical -> "critical"
  | None -> "none"

let user_authorization_tag = function
  | Some Auth_unknown -> "unknown"
  | Some Auth_low -> "low"
  | Some Auth_medium -> "medium"
  | Some Auth_high -> "high"
  | None -> "none"

let outcome_tag = function
  | Some Allow -> "allow"
  | Some Deny -> "deny"
  | None -> "none"

(* sanitize_metric_tag_value (codex-utils-string): ASCII alnum and
   . _ - / survive, everything else becomes '_', trim '_', empty or
   no-alnum becomes "unspecified", cap 256 bytes.  Char-wise upstream;
   non-ASCII chars collapse to one '_' each, reproduced byte-wise
   round 47 char-wise. *)
let sanitize_metric_tag_value value =
  (* Round 47: Rust maps chars, so a multi-byte char collapses
     to one '_', not one per UTF-8 byte. *)
  let sanitized =
    let buf = Buffer.create (String.length value) in
    String.iter
      (fun c ->
        let code = Char.code c in
        if code >= 0x80 && code < 0xC0 then ()
        else if (c >= 'a' && c <= 'z')
                || (c >= 'A' && c <= 'Z')
                || (c >= '0' && c <= '9')
                || c = '.' || c = '_' || c = '-' || c = '/'
        then Buffer.add_char buf c
        else Buffer.add_char buf '_')
      value;
    Buffer.contents buf
  in
  let len = String.length sanitized in
  let lo = ref 0 and hi = ref len in
  while !lo < !hi && sanitized.[!lo] = '_' do incr lo done;
  while !hi > !lo && sanitized.[!hi - 1] = '_' do decr hi done;
  let trimmed = String.sub sanitized !lo (!hi - !lo) in
  let has_alnum =
    let found = ref false in
    String.iter
      (fun c ->
        if (c >= 'a' && c <= 'z') || (c >= 'A' && c <= 'Z')
           || (c >= '0' && c <= '9')
        then found := true)
      trimmed;
    !found
  in
  if trimmed = "" || not has_alnum then "unspecified"
  else if String.length trimmed <= 256 then trimmed
  else String.sub trimmed 0 256

let guardian_review_metric_tags result approval_request_source reviewed_action =
  [ ("context_mode", Option.value result.guardian_context_mode ~default:"unknown");
    ("decision", decision_tag result.decision);
    ("terminal_status", terminal_status_tag result.terminal_status);
    ("failure_reason", failure_reason_tag result.failure_reason);
    ("approval_request_source",
     approval_request_source_tag approval_request_source);
    ("action", reviewed_action_tag reviewed_action);
    ("session_kind", session_kind_tag result.guardian_session_kind);
    ("had_prior_review_context", optional_bool_tag result.had_prior_review_context);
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

type telemetry_sink = {
  counter : string -> int -> (string * string) list -> unit;
  record_duration_ms : string -> int -> (string * string) list -> unit;
  histogram : string -> int -> (string * string) list -> unit;
  histogram_with_boundaries :
    string -> int -> float list -> (string * string) list -> unit;
}

let emit_guardian_token_usage_histograms sink usage base_tags =
  List.iter
    (fun (token_type, value) ->
      sink.histogram guardian_review_token_usage_metric value
        (base_tags @ [ ("token_type", token_type) ]))
    [ ("total", max 0 usage.total_tokens);
      ("input", max 0 usage.input_tokens);
      ("cached_input", cached_input usage);
      ("cache_write_input", max 0 usage.cache_write_input_tokens);
      ("non_cached_input", non_cached_input usage);
      ("output", max 0 usage.output_tokens);
      ("reasoning_output", max 0 usage.reasoning_output_tokens) ]

let emit_guardian_review_metrics sink result approval_request_source
    reviewed_action turn_origin elapsed_ms =
  let tags =
    guardian_review_metric_tags result approval_request_source reviewed_action
  in
  (* Custom MCP tool names may contain user data; only attribute tools
     from the OpenAI Apps server. *)
  let mcp_tags =
    match reviewed_action with
    | Mcp_tool_call (server, tool_name)
      when server = codex_apps_mcp_server_name ->
        [ ("tool", sanitize_metric_tag_value tool_name) ]
    | _ -> []
  in
  let counter_tags =
    tags @ mcp_tags
    @ [ ("context_changed", bool_tag result.context_changed);
        ("turn_origin", turn_origin) ]
  in
  sink.counter guardian_review_count_metric 1 counter_tags;
  sink.record_duration_ms guardian_review_duration_metric elapsed_ms tags;
  sink.histogram_with_boundaries "codex.guardian.review.attempt_count"
    result.attempt_count [ 0.; 1.; 2.; 3. ] tags;
  sink.counter "codex.guardian.review.retry_outcome" 1
    (tags @ [ ("retried", bool_tag (result.attempt_count > 1)) ]);
  (match result.time_to_first_token_ms with
   | Some ms ->
       sink.record_duration_ms guardian_review_ttft_duration_metric ms tags
   | None -> ());
  match result.token_usage with
  | Some usage -> emit_guardian_token_usage_histograms sink usage tags
  | None -> ()

(* ---- elicitation.rs ---- *)

let mcp_elicitation_approval_kind_key = "codex_approval_kind"
let mcp_elicitation_approval_kind_mcp_tool_call = "mcp_tool_call"
let mcp_elicitation_approvals_reviewer_key = "approvals_reviewer"
let mcp_elicitation_connector_description_key = "connector_description"
let mcp_elicitation_connector_id_key = "connector_id"
let mcp_elicitation_connector_name_key = "connector_name"
let mcp_elicitation_request_type_approval_request = "approval_request"
let mcp_elicitation_request_type_key = "codex_request_type"
let mcp_elicitation_tool_description_key = "tool_description"
let mcp_elicitation_tool_name_key = "tool_name"
let mcp_elicitation_tool_params_key = "tool_params"
let mcp_elicitation_tool_title_key = "tool_title"
let mcp_elicitation_decline_message_key = "message"

type json_value =
  | Json_string of string
  | Json_object of (string * json_value) list
  | Json_other of string

type elicitation =
  | Mcp_form of (string * json_value) list option * bool
    (* meta, schema properties non-empty *)
  | Mcp_url of (string * json_value) list option
  | Mcp_other_mode
  | Openai_form
  | Openai_elicitation_form
  | User_verification

type elicitation_review_request = {
  server_name : string;
  request_id : string;
  elicitation : elicitation;
}

type guardian_approval_request = {
  request_id_field : string;
  request_server : string;
  request_tool_name : string;
  request_arguments : json_value option;
  request_connector_id : string option;
  request_connector_name : string option;
  request_connector_description : string option;
  request_connected_account_email : string option;
  request_tool_title : string option;
  request_tool_description : string option;
}

type guardian_elicitation_review =
  | Not_requested
  | Decline of string
  | Approval_request of guardian_approval_request * string option

let metadata_str meta key =
  match
    List.fold_left
      (fun acc (k, v) -> if k = key then Some v else acc)
      None meta
  with
  | Some (Json_string value) -> Some value
  | _ -> None

(* Rust str::trim is Unicode White_Space; round 47 fixes the
   earlier ASCII-only trim.  Multi-byte whitespace sequences are
   matched whole at both ends. *)
let trim value =
  let ws =
    [ "\t"; "\n"; "\x0b"; "\x0c"; "\r"; " ";
      "\xc2\x85"; "\xc2\xa0"; "\xe1\x9a\x80";
      "\xe2\x80\x80"; "\xe2\x80\x81"; "\xe2\x80\x82";
      "\xe2\x80\x83"; "\xe2\x80\x84"; "\xe2\x80\x85";
      "\xe2\x80\x86"; "\xe2\x80\x87"; "\xe2\x80\x88";
      "\xe2\x80\x89"; "\xe2\x80\x8a"; "\xe2\x80\xa8";
      "\xe2\x80\xa9"; "\xe2\x80\xaf"; "\xe2\x81\x9f";
      "\xe3\x80\x80" ]
  in
  let starts s p =
    String.length s >= String.length p
    && String.sub s 0 (String.length p) = p
  in
  let ends s p =
    String.length s >= String.length p
    && String.sub s (String.length s - String.length p) (String.length p) = p
  in
  let rec strip_front s =
    match List.find_opt (starts s) ws with
    | Some p -> strip_front (String.sub s (String.length p) (String.length s - String.length p))
    | None -> s
  in
  let rec strip_back s =
    match List.find_opt (ends s) ws with
    | Some p -> strip_back (String.sub s 0 (String.length s - String.length p))
    | None -> s
  in
  strip_back (strip_front value)

let metadata_owned_string meta key =
  match metadata_str meta key with
  | Some value ->
      let trimmed = trim value in
      if trimmed = "" then None else Some trimmed
  | None -> None

let meta_requests_approval_request meta =
  match meta with
  | Some meta ->
      metadata_str meta mcp_elicitation_request_type_key
      = Some mcp_elicitation_request_type_approval_request
  | None -> false

let guardian_elicitation_review_request request originating_call_id =
  match request.elicitation with
  | Mcp_url meta ->
      if meta_requests_approval_request meta then
        Decline
          "guardian MCP elicitation review only supports form elicitations"
      else Not_requested
  | Mcp_other_mode ->
      Decline
        "guardian MCP elicitation review does not support this elicitation \
         mode"
  | Openai_form | Openai_elicitation_form | User_verification -> Not_requested
  | Mcp_form (meta, schema_nonempty) -> (
      match meta with
      | None -> Not_requested
      | Some meta ->
          if metadata_str meta mcp_elicitation_request_type_key
             <> Some mcp_elicitation_request_type_approval_request
          then Not_requested
          else if metadata_str meta mcp_elicitation_approval_kind_key
                  <> Some mcp_elicitation_approval_kind_mcp_tool_call
          then
            Decline
              "guardian MCP elicitation metadata must declare mcp_tool_call \
               approval kind"
          else if schema_nonempty then
            Decline
              "guardian MCP elicitation review only supports empty form \
               schemas"
          else
            match metadata_owned_string meta mcp_elicitation_tool_name_key with
            | None ->
                Decline
                  "guardian MCP elicitation metadata must include a \
                   non-empty tool_name"
            | Some tool_name -> (
                let arguments =
                  match
                  List.fold_left
                    (fun acc (k, v) ->
                      if k = mcp_elicitation_tool_params_key then Some v
                      else acc)
                    None meta
                with
                  | Some (Json_object _ as value) -> Ok (Some value)
                  | Some _ ->
                      Error
                        "guardian MCP elicitation tool_params must be an object"
                  | None -> Ok (Some (Json_object []))
                in
                match arguments with
                | Error message -> Decline message
                | Ok arguments ->
                    Approval_request
                      ( { request_id_field =
                            (match originating_call_id with
                             | Some id -> id
                             | None ->
                                 Printf.sprintf "mcp_elicitation:%s:%s"
                                   request.server_name request.request_id);
                          request_server = request.server_name;
                          request_tool_name = tool_name;
                          request_arguments = arguments;
                          request_connector_id =
                            metadata_owned_string meta
                              mcp_elicitation_connector_id_key;
                          request_connector_name =
                            metadata_owned_string meta
                              mcp_elicitation_connector_name_key;
                          request_connector_description =
                            metadata_owned_string meta
                              mcp_elicitation_connector_description_key;
                          request_connected_account_email = None;
                          request_tool_title =
                            metadata_owned_string meta
                              mcp_elicitation_tool_title_key;
                          request_tool_description =
                            metadata_owned_string meta
                              mcp_elicitation_tool_description_key },
                        originating_call_id )))

type review_decision_input =
  | Decision_approved
  | Decision_approved_for_session
  | Decision_approved_mcp_policy_amendment
  | Decision_approved_execpolicy_amendment
  | Decision_network_policy_amendment
  | Decision_denied of string
  | Decision_timed_out
  | Decision_abort

type elicitation_action = Accept | Decline_action | Cancel

type elicitation_response = {
  response_action : elicitation_action;
  response_content : json_value option;
  response_meta : json_value option;
}

let mcp_elicitation_auto_meta () =
  Json_object
    [ (mcp_elicitation_approvals_reviewer_key, Json_string "auto_review") ]

let mcp_elicitation_decline_with_message message =
  { response_action = Decline_action;
    response_content = None;
    response_meta =
      Some
        (Json_object
           [ (mcp_elicitation_decline_message_key, Json_string message);
             (mcp_elicitation_approvals_reviewer_key,
              Json_string "auto_review") ]) }

let mcp_elicitation_decline_without_message () =
  { response_action = Decline_action; response_content = None;
    response_meta = Some (mcp_elicitation_auto_meta ()) }

let mcp_elicitation_response_from_guardian_decision decision
    ~timeout_instructions =
  match decision with
  | Decision_approved | Decision_approved_for_session
  | Decision_approved_mcp_policy_amendment
  | Decision_approved_execpolicy_amendment
  | Decision_network_policy_amendment ->
      { response_action = Accept;
        response_content = Some (Json_object []);
        response_meta = Some (mcp_elicitation_auto_meta ()) }
  | Decision_denied rejection ->
      mcp_elicitation_decline_with_message rejection
  | Decision_timed_out ->
      mcp_elicitation_decline_with_message timeout_instructions
  | Decision_abort ->
      { response_action = Cancel; response_content = None;
        response_meta = Some (mcp_elicitation_auto_meta ()) }
