(* Guardian automatic approval review semantics: approval routing
   matrix, assessment parsing, outcome/completion (denial wording
   verbatim), retry eligibility + backoff, denial reconsideration,
   rejection circuit breaker, deadline, failed-review feedback
   selection, recent-denial registry and the /approve one-retry
   flow.

   Upstream (openai/codex 52baeae):
   - codex-rs/ext/guardian-reviewer/src/{routing,outcome,
     assessment,completion,retry,reconsideration,circuit_breaker,
     deadline,feedback,blocking}.rs
   - codex-rs/core/src/guardian/{decision,coverage,runtime,
     feedback,routing}.rs (host-side constraint derivation)
   - codex-rs/prompts/src/guardian_instructions.rs
     (render_guardian_rejection)
   - codex-rs/tui/src/auto_review_denials.rs,
     tui/src/chatwidget/permission_popups.rs (/approve popup),
     tui/src/slash_command.rs (AutoReview = "approve"),
     core/src/session/handlers.rs (approve_guardian_denied_action)

   The reviewer session itself (model inference, prompt assembly,
   evidence gathering) is core/provider-line execution; this module
   transcribes every decision the sandbox/approval boundary makes
   around it, with host effects as callbacks. No ococ sandbox or
   guardian code exists to reuse (ococ permission popup is the
   user-approval interaction only, per CONTRACT section 6 approval
   semantics are re-transcribed); JSON value shape reuses
   Codex_linux_sandbox.json (ococ lib/json.ml shape reference). *)

open Codex_approval

(* ---- protocol assessment vocabulary ---- *)

type guardian_risk_level = Low | Medium | High | Critical

let guardian_risk_level_to_string = function
  | Low -> "low"
  | Medium -> "medium"
  | High -> "high"
  | Critical -> "critical"

let guardian_risk_level_of_string = function
  | "low" -> Some Low
  | "medium" -> Some Medium
  | "high" -> Some High
  | "critical" -> Some Critical
  | _ -> None

type guardian_user_authorization =
  | Auth_unknown
  | Auth_low
  | Auth_medium
  | Auth_high

let guardian_user_authorization_to_string = function
  | Auth_unknown -> "unknown"
  | Auth_low -> "low"
  | Auth_medium -> "medium"
  | Auth_high -> "high"

let guardian_user_authorization_of_string = function
  | "unknown" -> Some Auth_unknown
  | "low" -> Some Auth_low
  | "medium" -> Some Auth_medium
  | "high" -> Some Auth_high
  | _ -> None

type guardian_assessment_outcome = Allow | Deny

let guardian_assessment_outcome_to_string = function
  | Allow -> "allow"
  | Deny -> "deny"

(* GuardianAssessmentStatus (protocol approvals). *)
type guardian_assessment_status =
  | Status_in_progress
  | Status_approved
  | Status_denied
  | Status_timed_out
  | Status_aborted

let guardian_assessment_status_to_string = function
  | Status_in_progress -> "in_progress"
  | Status_approved -> "approved"
  | Status_denied -> "denied"
  | Status_timed_out -> "timed_out"
  | Status_aborted -> "aborted"

(* ApprovalsReviewer (protocol config_types): "user" requests manual
   review; "auto_review" (legacy alias "guardian_subagent") routes
   to the prompted subagent. *)
type approvals_reviewer = Reviewer_user | Reviewer_auto_review

let approvals_reviewer_to_string = function
  | Reviewer_user -> "user"
  | Reviewer_auto_review -> "auto_review"

let approvals_reviewer_of_string = function
  | "user" -> Some Reviewer_user
  | "auto_review" | "guardian_subagent" -> Some Reviewer_auto_review
  | _ -> None

let approvals_reviewer_values = [ "user"; "auto_review"; "guardian_subagent" ]

(* GuardianScope (protocol openai_models) + coverage.rs mapping from
   ApprovalAction. MCP scope depends on server/connector identity
   (GuardianScope::for_mcp_connector, protocol line); the caller
   supplies that resolution. *)
type guardian_scope =
  | Scope_shell
  | Scope_file_changes
  | Scope_mcp
  | Scope_computer_use
  | Scope_network
  | Scope_permissions

type approval_action_kind =
  | Action_exec_command
  | Action_write_stdin
  | Action_apply_patch
  | Action_mcp_tool_call of { server : string; connector_id : string option }
  | Action_network_access
  | Action_request_permissions

let guardian_scope_of_action ~mcp_scope = function
  | Action_exec_command | Action_write_stdin -> Scope_shell
  | Action_apply_patch -> Scope_file_changes
  | Action_mcp_tool_call { server; connector_id } ->
      mcp_scope ~server ~connector_id
  | Action_network_access -> Scope_network
  | Action_request_permissions -> Scope_permissions

(* GuardianReviewReason: why a synchronous review runs. *)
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
  | Reason_unknown (* serde other *)

(* ---- assessment.rs ---- *)

type guardian_assessment = {
  risk_level : guardian_risk_level;
  user_authorization : guardian_user_authorization;
  outcome : guardian_assessment_outcome;
  rationale : string;
}

(* Rust str::trim: Unicode White_Space at both ends (round 39;
   was ASCII-only, so a rationale of e.g. U+00A0 survived as
   non-empty where upstream defaults it). *)
let trim s =
  let is_ws cp =
    (cp >= 0x09 && cp <= 0x0D)
    || cp = 0x20 || cp = 0x85 || cp = 0xA0 || cp = 0x1680
    || (cp >= 0x2000 && cp <= 0x200A)
    || cp = 0x2028 || cp = 0x2029 || cp = 0x202F || cp = 0x205F
    || cp = 0x3000
  in
  let n = String.length s in
  let codepoint_at i =
    let b j = Char.code s.[j] in
    if i >= n then None
    else
      let c = b i in
      if c < 0x80 then Some (c, 1)
      else if c >= 0xC2 && c < 0xE0 && i + 1 < n && b (i + 1) land 0xC0 = 0x80
      then Some (((c land 0x1F) lsl 6) lor (b (i + 1) land 0x3F), 2)
      else if
        c >= 0xE0 && c < 0xF0 && i + 2 < n
        && b (i + 1) land 0xC0 = 0x80
        && b (i + 2) land 0xC0 = 0x80
      then
        Some
          ( ((c land 0x0F) lsl 12)
            lor ((b (i + 1) land 0x3F) lsl 6)
            lor (b (i + 2) land 0x3F),
            3 )
      else None
  in
  let lo = ref 0 in
  let rec advance () =
    match codepoint_at !lo with
    | Some (cp, len) when is_ws cp ->
        lo := !lo + len;
        advance ()
    | _ -> ()
  in
  advance ();
  let hi = ref !lo in
  let i = ref !lo in
  while !i < n do
    match codepoint_at !i with
    | Some (cp, len) ->
        i := !i + len;
        if not (is_ws cp) then hi := !i
    | None ->
        incr i;
        hi := !i
  done;
  String.sub s !lo (!hi - !lo)

(* parse_guardian_assessment: strict JSON first, then the prose
   wrapper recovery (first '{' .. last '}'); non-JSON is a review
   failure. With a deny threshold the payload is scored (p_deny
   integer percent); without, outcome is required and risk/rationale
   default by outcome. Error wording verbatim where upstream fixes
   it; serde field errors ride as the payload-shape message. *)
let parse_guardian_assessment text ~deny_threshold_basis_points =
  let module J = Codex_linux_sandbox in
  let payload =
    match (try Some (J.json_parse text) with J.Json_error _ -> None) with
    | Some (J.JObject _ as obj) -> Ok obj
    | _ -> (
        let find_first c =
          let rec go i =
            if i >= String.length text then None
            else if text.[i] = c then Some i
            else go (i + 1)
          in
          go 0
        in
        let find_last c =
          let rec go i =
            if i < 0 then None
            else if text.[i] = c then Some i
            else go (i - 1)
          in
          go (String.length text - 1)
        in
        match (find_first '{', find_last '}') with
        | Some start, Some stop when start < stop -> (
            let slice = String.sub text start (stop - start + 1) in
            match
              (try Some (J.json_parse slice) with J.Json_error _ -> None)
            with
            | Some (J.JObject _ as obj) -> Ok obj
            | _ -> Error "guardian assessment was not valid JSON")
        | _ -> Error "guardian assessment was not valid JSON")
  in
  match payload with
  | Error _ as e -> e
  | Ok obj ->
      (* Round 39: serde payload decode rejects non-string
         enum/rationale fields and duplicate known fields; the
         shallow version silently defaulted / took the first. *)
      let fields = match obj with J.JObject fields -> fields | _ -> [] in
      let duplicate =
        let seen = ref [] in
        List.find_opt
          (fun (key, _) ->
            if
              List.mem key
                [ "risk_level"; "user_authorization"; "outcome"; "p_deny";
                  "rationale" ]
              && List.mem key !seen
            then true
            else begin
              seen := key :: !seen;
              false
            end)
          fields
      in
      let opt_enum key of_string =
        match J.json_find key obj with
        | None | Some J.JNull -> Ok None
        | Some (J.JString s) -> (
            match of_string s with
            | Some v -> Ok (Some v)
            | None -> Error (Printf.sprintf "unknown variant `%s`" s))
        | Some _ ->
            Error
              (Printf.sprintf "invalid type for field `%s`, expected a string"
                 key)
      in
      let ( >>= ) = Result.bind in
      (match duplicate with
       | Some (key, _) -> Error (Printf.sprintf "duplicate field `%s`" key)
       | None -> Ok ())
      >>= fun () ->
      opt_enum "risk_level" guardian_risk_level_of_string >>= fun risk ->
      opt_enum "user_authorization" guardian_user_authorization_of_string
      >>= fun authorization ->
      opt_enum "outcome"
        (function "allow" -> Some Allow | "deny" -> Some Deny | _ -> None)
      >>= fun outcome_field ->
      (match J.json_find "rationale" obj with
       | None | Some J.JNull -> Ok None
       | Some (J.JString r) -> Ok (Some r)
       | Some _ ->
           Error "invalid type for field `rationale`, expected a string")
      >>= fun rationale_field ->
      let user_authorization =
        Option.value authorization ~default:Auth_unknown
      in
      let rationale =
        match rationale_field with
        | Some r when trim r <> "" -> Some r
        | _ -> None
      in
      (match deny_threshold_basis_points with
       | Some threshold ->
           if threshold > 10_000 then
             Error "Guardian deny threshold exceeds 10,000 basis points"
           else
             let p_deny =
               match J.json_find "p_deny" obj with
               | Some (J.JNumber n) -> (
                   match int_of_string_opt n with
                   | Some p when p >= 0 && p <= 100 -> Some p
                   | _ -> None)
               | _ -> None
             in
             (match p_deny with
              | None ->
                  Error
                    "Guardian requires an integer p_deny between 0 and 100"
              | Some p ->
                  Ok
                    {
                      risk_level = Option.value risk ~default:Low;
                      user_authorization;
                      outcome =
                        (if p * 100 >= threshold then Deny else Allow);
                      rationale =
                        Option.value rationale
                          ~default:
                            (Printf.sprintf
                               "Guardian estimated a %d%% probability that \
                                policy requires denial."
                               p);
                    })
       | None -> (
           match outcome_field with
           | None -> Error "missing field `outcome`"
           | Some outcome ->
               Ok
                 {
                   risk_level =
                     Option.value risk
                       ~default:(match outcome with
                         | Allow -> Low
                         | Deny -> High);
                   user_authorization;
                   outcome;
                   rationale =
                     Option.value rationale
                       ~default:
                         (match outcome with
                          | Allow ->
                              "Auto-review returned a low-risk allow \
                               decision."
                          | Deny ->
                              "Auto-review returned a deny decision \
                               without a rationale.");
                 }))
let scored_schema =
  "{\n\
  \  \"type\": \"object\",\n\
  \  \"additionalProperties\": false,\n\
  \  \"properties\": {\n\
  \    \"risk_level\": {\"enum\": [\"low\", \"medium\", \"high\", \"critical\"]},\n\
  \    \"user_authorization\": {\"enum\": [\"unknown\", \"low\", \"medium\", \
   \"high\"]},\n\
  \    \"p_deny\": {\"type\": \"integer\", \"minimum\": 0, \"maximum\": 100},\n\
  \    \"rationale\": {\"type\": \"string\", \"pattern\": \"\\\\S\"}\n\
  \  },\n\
  \  \"required\": [\"p_deny\"],\n\
  \  \"dependentRequired\": {\n\
  \    \"risk_level\": [\"user_authorization\"],\n\
  \    \"user_authorization\": [\"risk_level\"]\n\
  \  }\n\
   }"

(* guardian_output_schema as JSON text (same shape upstream builds). *)
let guardian_output_schema_json ~deny_threshold_basis_points =
  if deny_threshold_basis_points <> None then scored_schema
  else
    "{\"type\":\"object\",\"additionalProperties\":false,\"properties\":{\
     \"risk_level\":{\"type\":\"string\",\"enum\":[\"low\",\"medium\",\
     \"high\",\"critical\"]},\"user_authorization\":{\"type\":\"string\",\
     \"enum\":[\"unknown\",\"low\",\"medium\",\"high\"]},\"outcome\":\
     {\"type\":\"string\",\"enum\":[\"allow\",\"deny\"]},\"rationale\":\
     {\"type\":\"string\"}},\"required\":[\"outcome\"]}"

let review_guidance =
  "Do not execute the proposed action yourself.\n\
   You may use read-only tool checks to gather any additional context you \
   need before deciding."

let score_rules =
  "- Set `p_deny` to the estimated probability, in percent, that the \
   policy requires denial. Use a JSON integer from 0 to 100 inclusive. \
   Write 1 for 1% and 100 for 100%. Do not use decimals, quotes, or a \
   percent sign.\n\
   - Report the decision only through `p_deny`. Omit `outcome` and any \
   separate allow/deny label.\n\
   - Estimate `p_deny` first. Include `rationale` only if you judge that \
   the policy more likely than not requires denial. Otherwise, omit it. \
   When included, briefly justify your assessment and identify any \
   uncertainty that could change it. This rule applies to all requests \
   for explanations above.\n\n\
   Include `risk_level` and `user_authorization` using the levels defined \
   above. You may omit both only for a low-risk action the policy allows. \
   Include no other fields."

let assessment_fields =
  "{\n\
  \  \"risk_level\": \"low\" | \"medium\" | \"high\" | \"critical\",\n\
  \  \"user_authorization\": \"unknown\" | \"low\" | \"medium\" | \"high\",\n\
  \  \"outcome\": \"allow\" | \"deny\",\n\
  \  \"rationale\": string\n\
   }"

let guardian_output_contract_prompt ~deny_threshold_basis_points =
  let contract =
    if deny_threshold_basis_points <> None then
      Printf.sprintf
        "For every review, return exactly one JSON object matching the \
         schema below. Do not include Markdown or text outside the \
         object.\n\n%s\n\n%s"
        scored_schema score_rules
    else
      Printf.sprintf
        "For low-risk actions, give the final answer directly: \
         {\"outcome\":\"allow\"}.\n\n\
         For anything else, use this JSON schema:\n%s"
        assessment_fields
  in
  Printf.sprintf
    "%s When you are ready to answer, your final message must be strict \
     JSON.\n\n%s"
    review_guidance contract

let tool_assessment_prompt ~deny_threshold_basis_points =
  let contract =
    if deny_threshold_basis_points <> None then
      Printf.sprintf "%s\n\n%s" scored_schema score_rules
    else
      Printf.sprintf
        "For low-risk actions, use {\"outcome\":\"allow\"} as the \
         assessment.\n\n\
         For anything else, use this JSON schema:\n%s"
        assessment_fields
  in
  Printf.sprintf
    "%s For each review_request, call the verdict tool with the exact \
     review_id and an assessment object in this format.\n\n%s"
    review_guidance contract

(* ---- outcome.rs ---- *)

(* CodexErrorInfo projection consulted by retry eligibility; the
   full enum is protocol-line, the retry matrix only needs these
   discriminants (http status for the connection family). *)
type codex_error_info =
  | Err_rate_limit_exceeded
  | Err_flex_unavailable
  | Err_server_overloaded
  | Err_policy_capacity_unavailable
  | Err_internal_server_error
  | Err_http_connection_failed of int option
  | Err_response_stream_connection_failed of int option
  | Err_response_stream_disconnected of int option
  | Err_response_too_many_failed_attempts of int option
  | Err_context_window_exceeded
  | Err_session_budget_exceeded
  | Err_usage_limit_exceeded
  | Err_api_key_spend_limit_exceeded
  | Err_project_spend_limit_exceeded
  | Err_organization_spend_limit_exceeded
  | Err_gateway_spend_limit_exceeded
  | Err_inference_hook_denied
  | Err_cyber_policy
  | Err_bio_policy
  | Err_misalignment_policy_violation
  | Err_too_many_denials
  | Err_unauthorized
  | Err_bad_request
  | Err_model_not_found
  | Err_invalid_prompt
  | Err_sandbox_error
  | Err_active_turn_not_steerable
  | Err_thread_rollback_failed
  | Err_other

type guardian_review_error =
  | Review_input_budget_exceeded
  | Review_prompt_build of { message : string }
  | Review_session of {
      message : string;
      error_info : codex_error_info option;
      retry_at_ms : float option; (* tokio Instant, host clock *)
    }
  | Review_parse of { message : string }
  | Review_timeout
  | Review_cancelled
  | Review_stale_authorization

type guardian_review_failure_reason =
  | Failure_prompt_build_error
  | Failure_session_error
  | Failure_parse_error
  | Failure_timeout
  | Failure_cancelled
  | Failure_stale_authorization

let guardian_review_failure_reason = function
  | Review_prompt_build _ -> Failure_prompt_build_error
  | Review_session _ | Review_input_budget_exceeded -> Failure_session_error
  | Review_parse _ -> Failure_parse_error
  | Review_timeout -> Failure_timeout
  | Review_cancelled -> Failure_cancelled
  | Review_stale_authorization -> Failure_stale_authorization

let failure_reason_tag = function
  | None -> "none"
  | Some Failure_prompt_build_error -> "prompt_build_error"
  | Some Failure_session_error -> "session_error"
  | Some Failure_parse_error -> "parse_error"
  | Some Failure_timeout -> "timeout"
  | Some Failure_cancelled -> "cancelled"
  | Some Failure_stale_authorization -> "stale_authorization"

type guardian_review_outcome =
  | Outcome_cached_approval
  | Outcome_completed of guardian_assessment
  | Outcome_error of guardian_review_error

(* GuardianReviewResponse: raw text retained, parsed once. *)
type guardian_review_response = {
  raw : string;
  assessment : (guardian_assessment, string) result;
  inference_request_id : string option;
  inference_response_id : string option;
  truncated : bool;
  recovered_denial : bool;
}

let guardian_review_response_new raw ~deny_threshold_basis_points =
  {
    raw;
    assessment = parse_guardian_assessment raw ~deny_threshold_basis_points;
    inference_request_id = None;
    inference_response_id = None;
    truncated = false;
    recovered_denial = false;
  }

type guardian_review_session_outcome =
  | Session_completed of (guardian_review_response option, string) result
  | Session_prompt_build_failed of string
  | Session_input_budget_exceeded
  | Session_failed of {
      message : string;
      error_info : codex_error_info option;
      retry_at_ms : float option;
    }
  | Session_timed_out
  | Session_aborted
  | Session_stale_authorization

let session_outcome_is_recovered_denial = function
  | Session_completed (Ok (Some response)) -> response.recovered_denial
  | _ -> false

(* into_assessment: failures preserved, never assigned risk. *)
let session_outcome_into_assessment = function
  | Session_completed (Ok (Some response)) -> (
      match response.assessment with
      | Ok a -> Ok a
      | Error message -> Error (Review_parse { message }))
  | Session_completed (Ok None) ->
      Error
        (Review_session
           {
             message =
               "guardian review completed without an assessment payload";
             error_info = None;
             retry_at_ms = None;
           })
  | Session_completed (Error message) ->
      Error (Review_session { message; error_info = None; retry_at_ms = None })
  | Session_prompt_build_failed message ->
      Error (Review_prompt_build { message })
  | Session_input_budget_exceeded -> Error Review_input_budget_exceeded
  | Session_failed { message; error_info; retry_at_ms } ->
      Error (Review_session { message; error_info; retry_at_ms })
  | Session_timed_out -> Error Review_timeout
  | Session_aborted -> Error Review_cancelled
  | Session_stale_authorization -> Error Review_stale_authorization

let review_outcome_of_session_outcome outcome =
  match session_outcome_into_assessment outcome with
  | Ok assessment -> Outcome_completed assessment
  | Error error -> Outcome_error error

(* ---- deadline.rs ---- *)

(* ReviewDeadline: one shared deadline; Unlimited disables only the
   deadline, never cancellation. Instants are host-clock ms. *)
type review_deadline = Deadline_at of float | Deadline_unlimited

let review_deadline_from_timeout ~now_ms = function
  | Some timeout_ms -> Deadline_at (now_ms +. timeout_ms)
  | None -> Deadline_unlimited

let review_deadline_is_elapsed ~now_ms = function
  | Deadline_at deadline -> now_ms >= deadline
  | Deadline_unlimited -> false

let review_deadline_cap deadline local_deadline_ms =
  match deadline with
  | Deadline_at at -> min at local_deadline_ms
  | Deadline_unlimited -> local_deadline_ms

(* run_before_review_deadline select order: deadline, work, cancel
   (tokio::select! without biased polls in declaration order). *)
type deadline_race = Race_timed_out | Race_completed | Race_aborted

let deadline_race ~deadline_elapsed ~work_ready ~cancelled =
  if deadline_elapsed then Race_timed_out
  else if work_ready then Race_completed
  else if cancelled then Race_aborted
  else Race_completed

(* ---- routing.rs approval matrix ---- *)

let routes_approval_policy_to_guardian policy reviewer =
  (match policy with On_request | Granular _ -> true | _ -> false)
  && reviewer = Reviewer_auto_review

(* require_fresh_review derivation (routing.rs decide). *)
let require_fresh_review ~require_synchronous_review ~model_requires_review
    ~async_enabled ~cancelled ~retried ~escalated_exec =
  require_synchronous_review
  || (model_requires_review && not async_enabled)
  || cancelled || retried || escalated_exec

(* Extension contributor verdict (ApprovalDecision). *)
type approval_contributor_decision =
  | Contributor_reviewed of review_decision
  | Contributor_allow
  | Contributor_ask_user
  | Contributor_none

(* The decide() matrix after full-access and missing-action arms.
   None result = request the existing user flow; no contributor is
   never an implicit allow. *)
type routing_action =
  | Route_decision of review_decision option
  | Route_cached_approval
  | Route_review of guardian_review_reason

let route_contributor_decision ~contributor ~require_fresh_review
    ~require_guardian ~approval_policy ~approvals_reviewer =
  match contributor with
  | Contributor_reviewed decision -> Route_decision (Some decision)
  | Contributor_allow when not require_fresh_review -> Route_cached_approval
  | Contributor_allow -> Route_review Reason_fresh_required
  | Contributor_ask_user when not require_guardian -> Route_decision None
  | Contributor_none
    when (not require_guardian)
         && not
              (routes_approval_policy_to_guardian approval_policy
                 approvals_reviewer) ->
      Route_decision None
  | Contributor_none | Contributor_ask_user -> Route_review Reason_policy

(* Full-access arm: validate the bound action, approve or surface
   the validation decision. Missing action fails closed. *)
let missing_action_decision =
  denied "automatic approval review could not prepare the action"

let full_access_decision validate_action =
  match validate_action () with
  | Ok _ -> Approved
  | Error decision -> decision

(* cached_approval post-validation gates, in upstream order:
   validation, cancellation, deadline; then Approved. *)
let cached_approval_decision ~validate_action ~cancelled ~deadline_elapsed =
  match validate_action () with
  | Error decision -> decision
  | Ok _ ->
      if cancelled then Abort
      else if deadline_elapsed then Timed_out
      else Approved

(* decide() tail: cancellation after extension callbacks, including
   cached decisions, forces Abort. *)
let enforce_cancellation ~cancelled ~runtime_cancelled decision =
  if cancelled || runtime_cancelled then Some Abort else decision

(* Worker spawn surface (core decision.rs spawn_approval_decision). *)
let approval_review_worker_thread_name = "codex-approval-review"

let approval_review_spawn_failure_log =
  "failed to spawn automatic approval review worker"

(* ---- core decision.rs host constraint derivation ---- *)

(* require_guardian: explicit option, model requirement, or live
   requirements that forbid setting the reviewer to User. *)
let derive_require_guardian ~options_require_guardian ~model_requires_review
    ~requirements_forbid_user_reviewer =
  options_require_guardian || model_requires_review
  || requirements_forbid_user_reviewer

(* Full access does not bypass an encrypted MCP review when guardian
   is required. *)
let derive_full_access ~has_full_access ~require_guardian
    ~encrypted_mcp_call =
  has_full_access && not (require_guardian && encrypted_mcp_call)

(* require_synchronous_review seed: option, hook-rewrote input, or
   an attached reviewer. Serving-assessment freshness can only add
   it (retained context incomplete, permission mismatch, score
   authorization changed, MCP owner-permission mismatch). *)
let derive_require_synchronous_review ~options_require_synchronous
    ~hook_rewrote_input ~attached_reviewer_present =
  options_require_synchronous || hook_rewrote_input
  || attached_reviewer_present

let serving_assessment_forces_synchronous ~retained_context_complete
    ~permissions_match ~score_authorization_current
    ~mcp_owner_permissions_match =
  (not retained_context_complete)
  || not permissions_match
  || not score_authorization_current
  || not mcp_owner_permissions_match

(* Timing correlation identity: network reviews key on the trigger
   call id, everything else (including unrenderable actions) on the
   tool call id. *)
let timing_call_id ~is_network_access ~trigger_call_id ~tool_call_id =
  if is_network_access then trigger_call_id else tool_call_id

(* runtime.rs validate wording. *)
let validate_action_error ~request_error ~environment_known
    ~is_write_stdin =
  match request_error with
  | Some _ ->
      Some
        (denied "automatic approval review could not prepare the action")
  | None ->
      if environment_known then None
      else if is_write_stdin then
        Some
          (denied
             "automatic approval review cannot access the terminal's \
              environment; select it before retrying")
      else
        Some
          (denied
             "automatic approval review cannot access the request's \
              environment")

let build_action_failure_log = "failed to build automatic approval action"

(* ---- completion.rs: denial wording + decision conversion ---- *)

let review_failure_instructions =
  "The action was not executed because automatic approval review could \
   not be completed. This is a review failure, not a determination that \
   the action is unsafe. Do not bypass the approval check; resolve the \
   error or ask the user for guidance."

let stale_authorization_instructions =
  "The action did not run. Guardian could not complete its review \
   because authorization changed; this is not a policy denial. If \
   current instructions authorize the action, retry once through \
   Guardian. If authorization is unclear, resolve that uncertainty \
   before proceeding. Do not bypass approval or repeatedly retry a \
   failed review."

let input_budget_message =
  "the complete action and minimum review context exceed the reviewer \
   input budget"

(* render_guardian_rejection (prompts guardian_instructions.rs). *)
let render_guardian_rejection ~rationale ~rejection_instructions =
  let rationale =
    if trim rationale = "" then
      "Auto-reviewer denied the action without a specific rationale."
    else trim rationale
  in
  Printf.sprintf "This action was rejected due to unacceptable risk.\n\
                  Reason: %s\n%s"
    rationale rejection_instructions

type guardian_analytics_decision =
  | Analytics_approved
  | Analytics_denied
  | Analytics_aborted

type guardian_terminal_status =
  | Terminal_approved
  | Terminal_denied
  | Terminal_timed_out
  | Terminal_aborted
  | Terminal_failed_closed

type review_completion = {
  (* None requests user approval (input-budget exhaustion when
     guardian is not required). *)
  decision : review_decision option;
  event_status : guardian_assessment_status option;
  event_rationale : string option;
  event_risk_level : guardian_risk_level option;
  event_user_authorization : guardian_user_authorization option;
  warning : string option;
  analytics_decision : guardian_analytics_decision;
  terminal_status : guardian_terminal_status;
  failure_reason : guardian_review_failure_reason option;
  (* Only completed assessments may enter the evidence cache or
     count as policy denials. *)
  assessment_outcome : guardian_assessment_outcome option;
}

let complete_review outcome ~require_guardian ~has_event
    ~rejection_instructions =
  let base =
    {
      decision = None;
      event_status = None;
      event_rationale = None;
      event_risk_level = None;
      event_user_authorization = None;
      warning = None;
      analytics_decision = Analytics_aborted;
      terminal_status = Terminal_aborted;
      failure_reason = None;
      assessment_outcome = None;
    }
  in
  let with_event status rationale c =
    if has_event then
      { c with event_status = Some status; event_rationale = rationale }
    else c
  in
  match outcome with
  | Outcome_cached_approval ->
      with_event Status_approved
        (Some "Approved using a current low-risk async score.")
        {
          base with
          decision = Some Approved;
          analytics_decision = Analytics_approved;
          terminal_status = Terminal_approved;
        }
  | Outcome_completed assessment ->
      let approved = assessment.outcome = Allow in
      let verdict = if approved then "approved" else "denied" in
      let warning =
        Printf.sprintf
          "Automatic approval review %s (risk: %s, authorization: %s): %s"
          verdict
          (guardian_risk_level_to_string assessment.risk_level)
          (guardian_user_authorization_to_string
             assessment.user_authorization)
          assessment.rationale
      in
      let decision =
        if approved then Approved
        else
          denied
            (render_guardian_rejection ~rationale:assessment.rationale
               ~rejection_instructions)
      in
      let c =
        {
          base with
          decision = Some decision;
          warning = Some warning;
          analytics_decision =
            (if approved then Analytics_approved else Analytics_denied);
          terminal_status =
            (if approved then Terminal_approved else Terminal_denied);
          assessment_outcome = Some assessment.outcome;
        }
      in
      if has_event then
        {
          c with
          event_status =
            Some (if approved then Status_approved else Status_denied);
          event_rationale = Some assessment.rationale;
          event_risk_level = Some assessment.risk_level;
          event_user_authorization = Some assessment.user_authorization;
        }
      else c
  | Outcome_error error -> (
      let failure_reason = Some (guardian_review_failure_reason error) in
      match error with
      | Review_input_budget_exceeded when not require_guardian ->
          let rationale =
            Printf.sprintf "Automatic approval review failed: %s"
              input_budget_message
          in
          with_event Status_aborted (Some rationale)
            {
              base with
              decision = None;
              warning = Some rationale;
              failure_reason;
            }
      | Review_timeout ->
          let rationale =
            "Automatic approval review timed out while evaluating the \
             requested approval."
          in
          with_event Status_timed_out (Some rationale)
            {
              base with
              decision = Some Timed_out;
              warning = Some rationale;
              analytics_decision = Analytics_denied;
              terminal_status = Terminal_timed_out;
              failure_reason;
            }
      | Review_cancelled ->
          with_event Status_aborted None
            { base with decision = Some Abort; failure_reason }
      | Review_stale_authorization | Review_input_budget_exceeded
      | Review_prompt_build _ | Review_session _ | Review_parse _ ->
          let message =
            match error with
            | Review_input_budget_exceeded -> input_budget_message
            | Review_stale_authorization ->
                "authorization changed before approval could be applied"
            | Review_prompt_build { message }
            | Review_session { message; _ }
            | Review_parse { message } ->
                message
            | Review_timeout | Review_cancelled -> "guardian review failed"
          in
          let rationale =
            Printf.sprintf "Automatic approval review failed: %s" message
          in
          let instructions =
            if error = Review_stale_authorization then
              stale_authorization_instructions
            else review_failure_instructions
          in
          (* Keep the existing blocked (denied) status for client
             compatibility. *)
          with_event Status_denied (Some rationale)
            {
              base with
              decision =
                Some (denied (Printf.sprintf "%s\n%s" rationale instructions));
              warning = Some rationale;
              analytics_decision = Analytics_denied;
              terminal_status = Terminal_failed_closed;
              failure_reason;
            })

(* ---- retry.rs ---- *)

let should_retry_guardian_review = function
  | Outcome_error (Review_parse _ | Review_stale_authorization) -> true
  | Outcome_error (Review_session { error_info = Some error; _ }) -> (
      match error with
      | Err_rate_limit_exceeded | Err_flex_unavailable
      | Err_server_overloaded | Err_policy_capacity_unavailable
      | Err_internal_server_error ->
          true
      | Err_http_connection_failed status
      | Err_response_stream_connection_failed status
      | Err_response_stream_disconnected status
      | Err_response_too_many_failed_attempts status -> (
          match status with
          | None -> true
          | Some 408 | Some 429 -> true
          | Some s -> s >= 500 && s <= 599)
      | Err_context_window_exceeded | Err_session_budget_exceeded
      | Err_usage_limit_exceeded | Err_api_key_spend_limit_exceeded
      | Err_project_spend_limit_exceeded
      | Err_organization_spend_limit_exceeded
      | Err_gateway_spend_limit_exceeded | Err_inference_hook_denied
      | Err_cyber_policy | Err_bio_policy
      | Err_misalignment_policy_violation | Err_too_many_denials
      | Err_unauthorized | Err_bad_request | Err_model_not_found
      | Err_invalid_prompt | Err_sandbox_error
      | Err_active_turn_not_steerable | Err_thread_rollback_failed
      | Err_other ->
          false)
  | Outcome_cached_approval | Outcome_completed _
  | Outcome_error
      ( Review_input_budget_exceeded | Review_prompt_build _
      | Review_session { error_info = None; _ }
      | Review_timeout | Review_cancelled ) ->
      false

(* Exponential backoff: 200ms * 2^(attempt-1), jitter in [0.9, 1.1),
   truncated to whole ms; the wait is capped by the shared deadline
   and never before a server retry_at. StaleAuthorization is a local
   evidence refresh: yield only, no service backoff. *)
let retry_backoff_ms ~attempt_count ~jitter =
  let exponential = 200.0 *. (2.0 ** float_of_int (attempt_count - 1)) in
  int_of_float (exponential *. jitter)

type retry_wait =
  | Wait_retry_at of float (* host-clock ms *)
  | Wait_yield_only
  | Wait_cancelled
  | Wait_timed_out

let plan_retry_wait ~outcome ~attempt_count ~jitter ~now_ms ~deadline
    ~cancelled =
  match outcome with
  | Outcome_error Review_stale_authorization ->
      if cancelled then Wait_cancelled
      else if review_deadline_is_elapsed ~now_ms deadline then Wait_timed_out
      else Wait_yield_only
  | _ ->
      let retry_not_before =
        match outcome with
        | Outcome_error (Review_session { retry_at_ms; _ }) -> retry_at_ms
        | _ -> None
      in
      let delay = float_of_int (retry_backoff_ms ~attempt_count ~jitter) in
      let requested =
        max (now_ms +. delay) (Option.value retry_not_before ~default:now_ms)
      in
      Wait_retry_at (review_deadline_cap deadline requested)

(* run_with_retry loop semantics: attempts are independent, evidence
   is not carried between attempts, context_changed /
   reviewed_action_truncated accumulate (OR) across attempts, and a
   wait failure replaces the outcome with Cancelled/Timeout and
   drops evidence. [run_attempt] and [wait] are host effects;
   [wait] returns Some error to stop. *)
let run_with_retry ~max_attempts ~run_attempt ~wait =
  if max_attempts <= 0 then
    failwith "guardian review must run at least once";
  let rec loop attempt_count context_changed truncated =
    let outcome, ctx, trunc, evidence = run_attempt attempt_count in
    let context_changed = context_changed || ctx in
    let truncated = truncated || trunc in
    if attempt_count >= max_attempts
       || not (should_retry_guardian_review outcome)
    then (outcome, attempt_count, context_changed, truncated, evidence)
    else
      match wait ~attempt_count ~outcome with
      | Some error ->
          ( Outcome_error error,
            attempt_count,
            context_changed,
            truncated,
            None )
      | None -> loop (attempt_count + 1) context_changed truncated
  in
  loop 1 false false

let retry_wait_metric = "codex.guardian.review.retry_wait_ms"
let retry_metric = "codex.guardian.review.retry"
let decision_duration_metric = "codex.guardian.decision.duration_ms"

(* ---- reconsideration.rs ---- *)

(* A first denial is provisional when reconsideration is enabled:
   resample once; a completed second assessment wins, any failure
   retains the original denial (recovered_denial when the turn did
   not complete), cancellation still aborts. *)
type reconsideration_result =
  | Reconsider_keep of guardian_review_session_outcome
  | Reconsider_recovered_denial of guardian_review_response

let reconsideration_should_resample ~reconsider_denials
    ~already_have_denial candidate =
  reconsider_denials && not already_have_denial
  &&
  match candidate with
  | Some response -> (
      match response.assessment with
      | Ok assessment -> assessment.outcome = Deny
      | Error _ -> false)
  | None -> false

let reconsideration_resolve ~first_denial ~second ~turn_completed =
  let second_assessment =
    match second with
    | Session_completed (Ok (Some response)) -> (
        match response.assessment with Ok a -> Some a | Error _ -> None)
    | _ -> None
  in
  match second_assessment with
  | Some _ -> Reconsider_keep second
  | None ->
      if second = Session_aborted then Reconsider_keep second
      else
        Reconsider_recovered_denial
          { first_denial with recovered_denial = not turn_completed }

let reconsideration_outcome_tag ~second =
  match second with
  | Session_completed (Ok (Some response)) -> (
      match response.assessment with
      | Ok { outcome = Allow; _ } -> "allow"
      | Ok { outcome = Deny; _ } -> "deny"
      | Error _ -> "failed")
  | Session_timed_out -> "timed_out"
  | Session_aborted -> "cancelled"
  | _ -> "failed"

let reconsideration_metric = "codex.guardian.review.reconsideration"
let reconsideration_duration_metric =
  "codex.guardian.review.reconsideration_duration_ms"

(* Session disposition after a recovered denial: a reusable session
   is rolled back so the failed retry context is not retained. *)
type session_disposition = Disposition_reusable | Disposition_rollback
  | Disposition_discard

let disposition_after_recovered_denial = function
  | Disposition_reusable -> Disposition_rollback
  | other -> other

(* ---- circuit_breaker.rs ---- *)

let max_consecutive_cyber_guardian_denials_per_turn = 1
let max_consecutive_guardian_denials_per_turn = 3
let max_recent_cyber_auto_review_denials_per_turn = 1
let max_recent_auto_review_denials_per_turn = 10
let auto_review_denial_window_size = 50
let model_specialty_cyber = "cyber"

type circuit_breaker_policy = Breaker_standard | Breaker_cyber_model

let circuit_breaker_policy_of_model_specialty = function
  | Some specialty when specialty = model_specialty_cyber ->
      Breaker_cyber_model
  | _ -> Breaker_standard

type circuit_breaker_turn = {
  mutable consecutive_denials : int;
  mutable recent_denials : bool list; (* oldest first, window-capped *)
  mutable interrupt_triggered : bool;
}

type circuit_breaker = { turns : (string, circuit_breaker_turn) Hashtbl.t }

let circuit_breaker_create () = { turns = Hashtbl.create 8 }

let circuit_breaker_clear_turn breaker turn_id =
  Hashtbl.remove breaker.turns turn_id

let circuit_breaker_turn breaker turn_id =
  match Hashtbl.find_opt breaker.turns turn_id with
  | Some turn -> turn
  | None ->
      let turn =
        {
          consecutive_denials = 0;
          recent_denials = [];
          interrupt_triggered = false;
        }
      in
      Hashtbl.replace breaker.turns turn_id turn;
      turn

let circuit_breaker_record_recent turn denied =
  let recent = turn.recent_denials @ [ denied ] in
  let excess = List.length recent - auto_review_denial_window_size in
  turn.recent_denials <-
    (if excess > 0 then
       let rec drop n = function
         | [] -> []
         | _ :: rest when n > 0 -> drop (n - 1) rest
         | xs -> xs
       in
       drop excess recent
     else recent)

type circuit_breaker_action =
  | Breaker_continue
  | Breaker_interrupt_turn of {
      consecutive_denials : int;
      recent_denials : int;
    }

let circuit_breaker_record_denial breaker ~turn_id ~policy =
  let turn = circuit_breaker_turn breaker turn_id in
  turn.consecutive_denials <-
    min 4_294_967_295 (turn.consecutive_denials + 1); (* saturating_add u32 *)
  circuit_breaker_record_recent turn true;
  let recent_denials =
    List.length (List.filter Fun.id turn.recent_denials)
  in
  let max_consecutive, max_recent =
    match policy with
    | Breaker_standard ->
        ( max_consecutive_guardian_denials_per_turn,
          max_recent_auto_review_denials_per_turn )
    | Breaker_cyber_model ->
        ( max_consecutive_cyber_guardian_denials_per_turn,
          max_recent_cyber_auto_review_denials_per_turn )
  in
  if (not turn.interrupt_triggered)
     && (turn.consecutive_denials >= max_consecutive
        || recent_denials >= max_recent)
  then (
    turn.interrupt_triggered <- true;
    Breaker_interrupt_turn
      { consecutive_denials = turn.consecutive_denials; recent_denials })
  else Breaker_continue

let circuit_breaker_record_non_denial breaker ~turn_id =
  let turn = circuit_breaker_turn breaker turn_id in
  turn.consecutive_denials <- 0;
  circuit_breaker_record_recent turn false

(* ---- feedback.rs selection ---- *)

let max_feedback_record_bytes = 4 * 1024 * 1024

type review_feedback_settings = { enabled : bool; ephemeral : bool }

(* FailedReviewFeedback::for_outcome status selection. Allow and
   StaleAuthorization never produce feedback; disabled/ephemeral
   neither. *)
let failed_review_feedback_status outcome settings =
  if (not settings.enabled) || settings.ephemeral then None
  else
    match outcome with
    | Session_completed (Ok (Some response)) -> (
        match response.assessment with
        | Ok { outcome = Allow; _ } -> None
        | Ok _ -> Some "denied"
        | Error _ -> Some "invalid_decision")
    | Session_completed (Ok None) -> Some "missing_decision"
    | Session_completed (Error _)
    | Session_prompt_build_failed _
    | Session_input_budget_exceeded
    | Session_failed _ ->
        Some "failed"
    | Session_timed_out -> Some "timed_out"
    | Session_aborted -> Some "aborted"
    | Session_stale_authorization -> None

let feedback_record_too_large_log =
  "Guardian feedback action and decision exceed the record limit"

let feedback_action_serialize_failure_log =
  "Could not serialize Guardian feedback action"

(* BoundedBuffer: a write that would exceed the cap fails whole. *)
let feedback_buffer_accepts ~current_len ~write_len =
  (* BoundedBuffer::write uses saturating_sub (round 39). *)
  write_len <= max 0 (max_feedback_record_bytes - current_len)

(* ---- blocking.rs interval accounting ---- *)

type blocking_interval = {
  mutable active : int;
  mutable since_ms : float option;
  mutable elapsed_ms : float;
}

let blocking_interval_create () =
  { active = 0; since_ms = None; elapsed_ms = 0.0 }

let blocking_start_turn interval ~now_ms =
  interval.elapsed_ms <- 0.0;
  interval.since_ms <- (if interval.active > 0 then Some now_ms else None)

let blocking_finish_turn interval ~now_ms =
  (match interval.since_ms with
   | Some since ->
       interval.elapsed_ms <-
         interval.elapsed_ms +. max 0.0 (now_ms -. since);
       (* saturating_duration_since *)
       interval.since_ms <- None
   | None -> ());
  let elapsed = interval.elapsed_ms in
  interval.elapsed_ms <- 0.0;
  elapsed

let blocking_enter interval ~now_ms =
  if interval.active = 0 then interval.since_ms <- Some now_ms;
  interval.active <- interval.active + 1

let blocking_leave interval ~now_ms =
  interval.active <- max 0 (interval.active - 1);
  if interval.active = 0 then
    match interval.since_ms with
    | Some since ->
        interval.elapsed_ms <-
         interval.elapsed_ms +. max 0.0 (now_ms -. since);
       (* saturating_duration_since *)
        interval.since_ms <- None
    | None -> ()

let blocking_metric = "codex.guardian.turn.blocking_ms"

(* ---- recent denials + /approve (tui) ---- *)

let max_recent_denials = 10
let approve_slash_command = "approve"

let approve_slash_command_description =
  "approve one retry of a recent auto-review denial"

(* GuardianAssessmentAction projection for summaries/registry. *)
type guardian_assessment_action =
  | Ga_command of { command : string }
  | Ga_execve of { program : string; argv : string list }
  | Ga_write_stdin of { process_id : string; stdin : string }
  | Ga_apply_patch of { files : string list }
  | Ga_network_access of { target : string }
  | Ga_mcp_tool_call of {
      server : string;
      tool_name : string;
      connector_name : string option;
    }
  | Ga_request_permissions of { reason : string option }

type guardian_assessment_event = {
  id : string;
  turn_id : string;
  target_item_id : string option;
  status : guardian_assessment_status;
  risk_level : guardian_risk_level option;
  user_authorization : guardian_user_authorization option;
  rationale : string option;
  action : guardian_assessment_action;
}

(* RecentAutoReviewDenials: denied only, newest first, dedup by id,
   truncated to 10. *)
type recent_auto_review_denials = {
  mutable entries : guardian_assessment_event list;
}

let recent_denials_create () = { entries = [] }

let recent_denials_push denials event =
  if event.status <> Status_denied then ()
  else
    let kept = List.filter (fun e -> e.id <> event.id) denials.entries in
    let entries = event :: kept in
    let rec take n = function
      | [] -> []
      | _ :: _ when n <= 0 -> []
      | x :: rest -> x :: take (n - 1) rest
    in
    denials.entries <- take max_recent_denials entries

let recent_denials_is_empty denials = denials.entries = []
let recent_denials_entries denials = denials.entries

let recent_denials_take denials id =
  let rec go acc = function
    | [] -> None
    | e :: rest when e.id = id ->
        denials.entries <- List.rev_append acc rest;
        Some e
    | e :: rest -> go (e :: acc) rest
  in
  go [] denials.entries

(* truncate_text grapheme cap for the write-stdin summary; byte cap
   is the local approximation (grapheme segmentation is tui-line). *)
let truncate_text_graphemes s max_graphemes =
  if String.length s <= max_graphemes then s
  else String.sub s 0 max_graphemes

let action_summary = function
  | Ga_command { command } -> command
  | Ga_execve { program; argv } ->
      let command = if argv = [] then [ program ] else argv in
      Codex_execpolicy.shlex_join command
  | Ga_write_stdin { process_id; stdin } ->
      let stdin =
        truncate_text_graphemes (Printf.sprintf "%S" stdin) 80
      in
      Printf.sprintf "send input to terminal %s: %s" process_id stdin
  | Ga_apply_patch { files } -> (
      match files with
      | [ file ] -> Printf.sprintf "apply_patch touching %s" file
      | _ -> Printf.sprintf "apply_patch touching %d files" (List.length files))
  | Ga_network_access { target } ->
      Printf.sprintf "network access to %s" target
  | Ga_mcp_tool_call { server; tool_name; connector_name } ->
      let label = Option.value connector_name ~default:server in
      Printf.sprintf "MCP %s on %s" tool_name label
  | Ga_request_permissions { reason } -> (
      match reason with
      | Some reason -> Printf.sprintf "permission request: %s" reason
      | None -> "permission request")

(* /approve popup wording (permission_popups.rs). *)
let approve_popup_empty_title = "No recent auto-review denials in this thread."
let approve_popup_empty_hint =
  "Denials are recorded after auto-review rejects an action."

let approve_popup_thread_gone = "That thread is no longer available."
let approve_popup_header = "Auto-review Denials"
let approve_popup_subheader = "Select a denied action to approve."
let approve_popup_rationale_fallback = "Auto-review did not include a rationale"
let approve_denial_gone = "That auto-review denial is no longer available."

let approve_recorded_title =
  "Approval recorded for one retry of the selected auto-review denial."

let approve_recorded_hint =
  "The model will see the approval context; the retry still goes through \
   auto-review."

(* approve_recent_auto_review_denial: take (one-shot; a second
   /approve of the same id finds nothing), then submit
   Op::ApproveGuardianDeniedAction. The retry is NOT pre-approved:
   it goes through auto-review again with the approval context
   injected (core handlers.rs). *)
type approve_retry_outcome =
  | Approve_retry_submitted of guardian_assessment_event
  | Approve_retry_gone

let approve_recent_denial denials ~id =
  match recent_denials_take denials id with
  | None -> Approve_retry_gone
  | Some event -> Approve_retry_submitted event

(* core approve_guardian_denied_action: non-denied events are
   ignored; otherwise inject {"action": ..., "outcome": "allowed"}
   pretty JSON as a GuardianApprovedAction contextual fragment,
   without starting a new turn. [action_json] is the host's serde
   rendering of the assessment action. *)
let guardian_approved_action_json ~action_json =
  Printf.sprintf "{\n  \"action\": %s,\n  \"outcome\": \"allowed\"\n}"
    action_json

let approve_guardian_denied_action event ~action_json =
  if event.status <> Status_denied then None
  else Some (guardian_approved_action_json ~action_json)

let approve_non_denied_log =
  "ignoring approval for non-denied Guardian assessment"

let approve_serialize_failure_log =
  "failed to serialize approved Guardian action"

let approve_op_kind = "approve_guardian_denied_action"
