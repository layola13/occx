(* Guardian reviewer call semantics at the provider boundary:
   assessment parsing, outcome/error classification, retry with
   shared deadline, denial circuit breaker, completion decision.
   Upstream: ext/guardian-reviewer/src/{assessment,outcome,
   retry,deadline,circuit_breaker,completion,lib}.rs and
   prompts/src/guardian_instructions.rs render_guardian_rejection.
   Codex_guardian_reviewer holds the request-side surface (replay
   tools, metadata, model selection); this module is the
   response/call side. Reuse: Codex_json for payload parsing.
   No ococ guardian equivalent exists, so semantics are
   transcribed new; the reviewer inference itself travels the
   ordinary Responses transport (Codex_transport/Codex_responses_websocket). *)

module J = Codex_json
module U = Codex_encoding_utilities

let max_review_attempts = 3

(* ---------- assessment.rs ---------- *)

type risk_level = Low_risk | Medium_risk | High_risk | Critical_risk

let risk_level_to_string = function
  | Low_risk -> "low"
  | Medium_risk -> "medium"
  | High_risk -> "high"
  | Critical_risk -> "critical"

let risk_level_of_string = function
  | "low" -> Some Low_risk
  | "medium" -> Some Medium_risk
  | "high" -> Some High_risk
  | "critical" -> Some Critical_risk
  | _ -> None

type user_authorization =
  | Unknown_authorization
  | Low_authorization
  | Medium_authorization
  | High_authorization

let user_authorization_to_string = function
  | Unknown_authorization -> "unknown"
  | Low_authorization -> "low"
  | Medium_authorization -> "medium"
  | High_authorization -> "high"

let user_authorization_of_string = function
  | "unknown" -> Some Unknown_authorization
  | "low" -> Some Low_authorization
  | "medium" -> Some Medium_authorization
  | "high" -> Some High_authorization
  | _ -> None

type assessment_outcome = Allow | Deny

type assessment = {
  risk_level : risk_level;
  user_authorization : user_authorization;
  outcome : assessment_outcome;
  rationale : string;
}

(* GuardianAssessmentPayload: risk_level/user_authorization/
   outcome/rationale are Option (absent or null); a present
   non-null value of the wrong shape fails the whole parse, as
   serde does. p_deny is an untyped Value (ignored when
   probability prompting is off).  The serde derive also
   rejects a non-object payload and any duplicated known
   field (including p_deny and an escaped spelling of a known
   key); unknown fields, duplicated or not, are ignored.
   Duplicated outcome/risk/p_deny must never resolve
   last-wins: a deny followed by an allow is a parse failure,
   not an allow. *)
type assessment_payload = {
  p_risk_level : risk_level option;
  p_user_authorization : user_authorization option;
  p_outcome : assessment_outcome option;
  p_deny : J.t option;
  p_rationale : string option;
}

let payload_of_json json =
  let known_fields =
    [ "risk_level"; "user_authorization"; "outcome"; "p_deny"; "rationale" ]
  in
  let duplicate =
    match json with
    | J.Obj fields ->
        List.find_opt
          (fun name ->
            List.length (List.filter (fun (k, _) -> k = name) fields) > 1)
          known_fields
    | _ -> None
  in
  match (json, duplicate) with
  | J.Obj _, Some name -> Error ("duplicate field `" ^ name ^ "`")
  | J.Obj _, None ->
  let opt_field name parse =
    match J.get name json with
    | None | Some J.Null -> Ok None
    | Some v -> (
        match parse v with
        | Some parsed -> Ok (Some parsed)
        | None -> Error ("invalid type for field `" ^ name ^ "`"))
  in
  let ( let* ) = Result.bind in
  let* p_risk_level =
    opt_field "risk_level" (fun v ->
        Option.bind (J.as_string v) risk_level_of_string)
  in
  let* p_user_authorization =
    opt_field "user_authorization" (fun v ->
        Option.bind (J.as_string v) user_authorization_of_string)
  in
  let* p_outcome =
    opt_field "outcome" (fun v ->
        match J.as_string v with
        | Some "allow" -> Some Allow
        | Some "deny" -> Some Deny
        | _ -> None)
  in
  let* p_rationale = opt_field "rationale" J.as_string in
  Ok
    {
      p_risk_level;
      p_user_authorization;
      p_outcome;
      p_deny = J.get "p_deny" json;
      p_rationale;
    }
  | _ -> Error "invalid type: expected struct GuardianAssessmentPayload"

(* parse_guardian_assessment: strict JSON first, then the
   outermost {...} slice of a prose wrapper. *)
let parse_guardian_assessment text deny_threshold_basis_points =
  let payload_result =
    let try_parse s =
      match J.of_string s with
      | Ok json -> payload_of_json json
      | Error _ -> Error "not JSON"
    in
    match try_parse text with
    | Ok payload -> Ok payload
    | Error _ -> (
        match (String.index_opt text '{', String.rindex_opt text '}') with
        | Some start, Some stop when start < stop ->
            try_parse (String.sub text start (stop - start + 1))
        | _ -> Error "guardian assessment was not valid JSON")
  in
  match payload_result with
  | Error err -> Error err
  | Ok payload ->
      let user_authorization =
        Option.value payload.p_user_authorization
          ~default:Unknown_authorization
      in
      let rationale =
        Option.bind payload.p_rationale (fun r ->
            if U.trim r = "" then None else Some r)
      in
      (match deny_threshold_basis_points with
       | Some threshold ->
           if threshold > 10_000 then
             Error "Guardian deny threshold exceeds 10,000 basis points"
           else
             let p_deny =
               match payload.p_deny with
               | Some value ->
                   (* Value::as_u64 then filter <= 100: -0 is
                      u64 zero; fractions, exponents, negatives
                      and above-u64 spellings are absent *)
                   (match J.as_u64 value with
                    | Some n
                      when Int64.unsigned_compare n 100L <= 0 ->
                        Some (Int64.to_int n)
                    | _ -> None)
               | None -> None
             in
             (match p_deny with
              | None ->
                  Error
                    "Guardian requires an integer p_deny between 0 and 100"
              | Some p_deny ->
                  Ok
                    {
                      risk_level =
                        Option.value payload.p_risk_level ~default:Low_risk;
                      user_authorization;
                      outcome =
                        (if p_deny * 100 >= threshold then Deny else Allow);
                      rationale =
                        Option.value rationale
                          ~default:
                            (Printf.sprintf
                               "Guardian estimated a %d%% probability that \
                                policy requires denial."
                               p_deny);
                    })
       | None -> (
           match payload.p_outcome with
           | None -> Error "missing field `outcome`"
           | Some outcome ->
               Ok
                 {
                   risk_level =
                     Option.value payload.p_risk_level
                       ~default:
                         (match outcome with
                          | Allow -> Low_risk
                          | Deny -> High_risk);
                   user_authorization;
                   outcome;
                   rationale =
                     Option.value rationale
                       ~default:
                         (match outcome with
                          | Allow ->
                              "Auto-review returned a low-risk allow decision."
                          | Deny ->
                              "Auto-review returned a deny decision without \
                               a rationale.");
                 }))

let scored_schema =
  {|{
  "type": "object",
  "additionalProperties": false,
  "properties": {
    "risk_level": {"enum": ["low", "medium", "high", "critical"]},
    "user_authorization": {"enum": ["unknown", "low", "medium", "high"]},
    "p_deny": {"type": "integer", "minimum": 0, "maximum": 100},
    "rationale": {"type": "string", "pattern": "\\S"}
  },
  "required": ["p_deny"],
  "dependentRequired": {
    "risk_level": ["user_authorization"],
    "user_authorization": ["risk_level"]
  }
}|}

let guardian_output_schema deny_threshold_basis_points =
  match deny_threshold_basis_points with
  | Some _ -> (match J.of_string scored_schema with Ok j -> j | Error _ -> J.obj [])
  | None ->
      J.obj
        [
          ("type", J.str "object");
          ("additionalProperties", J.bool false);
          ( "properties",
            J.obj
              [
                ( "risk_level",
                  J.obj
                    [
                      ("type", J.str "string");
                      ( "enum",
                        J.arr
                          (List.map J.str
                             [ "low"; "medium"; "high"; "critical" ]) );
                    ] );
                ( "user_authorization",
                  J.obj
                    [
                      ("type", J.str "string");
                      ( "enum",
                        J.arr
                          (List.map J.str
                             [ "unknown"; "low"; "medium"; "high" ]) );
                    ] );
                ( "outcome",
                  J.obj
                    [
                      ("type", J.str "string");
                      ("enum", J.arr [ J.str "allow"; J.str "deny" ]);
                    ] );
                ("rationale", J.obj [ ("type", J.str "string") ]);
              ] );
          ("required", J.arr [ J.str "outcome" ]);
        ]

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
  {|{
  "risk_level": "low" | "medium" | "high" | "critical",
  "user_authorization": "unknown" | "low" | "medium" | "high",
  "outcome": "allow" | "deny",
  "rationale": string
}|}

let guardian_output_contract_prompt deny_threshold_basis_points =
  let contract =
    match deny_threshold_basis_points with
    | Some _ ->
        Printf.sprintf
          "For every review, return exactly one JSON object matching the \
           schema below. Do not include Markdown or text outside the \
           object.\n\n%s\n\n%s"
          scored_schema score_rules
    | None ->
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

let tool_assessment_prompt deny_threshold_basis_points =
  let contract =
    match deny_threshold_basis_points with
    | Some _ -> Printf.sprintf "%s\n\n%s" scored_schema score_rules
    | None ->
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

(* render_guardian_rejection (prompts guardian_instructions). *)
let render_guardian_rejection ~rationale ~rejection_instructions =
  let rationale =
    if U.trim rationale = "" then
      "Auto-reviewer denied the action without a specific rationale."
    else U.trim rationale
  in
  Printf.sprintf
    "This action was rejected due to unacceptable risk.\nReason: %s\n%s"
    rationale rejection_instructions

(* ---------- outcome.rs ---------- *)

(* protocol::CodexErrorInfo surface the retry policy matches on. *)
type codex_error_info =
  | Context_window_exceeded
  | Session_budget_exceeded
  | Usage_limit_exceeded
  | Api_key_spend_limit_exceeded
  | Project_spend_limit_exceeded
  | Organization_spend_limit_exceeded
  | Gateway_spend_limit_exceeded
  | Rate_limit_exceeded
  | Flex_unavailable
  | Server_overloaded
  | Model_not_found
  | Policy_capacity_unavailable
  | Inference_hook_denied
  | Cyber_policy
  | Bio_policy
  | Misalignment_policy_violation
  | Too_many_denials
  | Http_connection_failed of int option
  | Response_stream_connection_failed of int option
  | Internal_server_error
  | Unauthorized
  | Bad_request
  | Invalid_prompt
  | Sandbox_error
  | Response_stream_disconnected of int option
  | Response_too_many_failed_attempts of int option
  | Active_turn_not_steerable
  | Thread_rollback_failed
  | Other_error

type review_error =
  | Input_budget_exceeded
  | Prompt_build of string
  | Session_error of {
      message : string;
      error_info : codex_error_info option;
      retry_at : float option;
    }
  | Parse_error of string
  | Timeout
  | Cancelled
  | Stale_authorization

type review_outcome =
  | Cached_approval
  | Completed of assessment
  | Error_outcome of review_error

type failure_reason =
  | Prompt_build_error_reason
  | Session_error_reason
  | Parse_error_reason
  | Timeout_reason
  | Cancelled_reason
  | Stale_authorization_reason

let failure_reason = function
  | Prompt_build _ -> Prompt_build_error_reason
  | Session_error _ | Input_budget_exceeded -> Session_error_reason
  | Parse_error _ -> Parse_error_reason
  | Timeout -> Timeout_reason
  | Cancelled -> Cancelled_reason
  | Stale_authorization -> Stale_authorization_reason

(* GuardianReviewSessionOutcome -> outcome (into_assessment). *)
type session_outcome =
  | Session_completed of (assessment option, string) result
  | Session_prompt_build_failed of string
  | Session_input_budget_exceeded
  | Session_failed of {
      message : string;
      error_info : codex_error_info option;
      retry_at : float option;
    }
  | Session_timed_out
  | Session_aborted
  | Session_stale_authorization

let outcome_of_session = function
  | Session_completed (Ok (Some assessment)) -> Completed assessment
  | Session_completed (Ok None) ->
      Error_outcome
        (Session_error
           {
             message =
               "guardian review completed without an assessment payload";
             error_info = None;
             retry_at = None;
           })
  | Session_completed (Error message) ->
      Error_outcome
        (Session_error { message; error_info = None; retry_at = None })
  | Session_prompt_build_failed message ->
      Error_outcome (Prompt_build message)
  | Session_input_budget_exceeded -> Error_outcome Input_budget_exceeded
  | Session_failed { message; error_info; retry_at } ->
      Error_outcome (Session_error { message; error_info; retry_at })
  | Session_timed_out -> Error_outcome Timeout
  | Session_aborted -> Error_outcome Cancelled
  | Session_stale_authorization -> Error_outcome Stale_authorization

(* ---------- deadline.rs ---------- *)

type review_deadline = At of float | Unlimited

let deadline_from_timeout ~now = function
  | Some timeout -> At (now +. timeout)
  | None -> Unlimited

let deadline_is_elapsed ~now = function
  | At deadline -> now >= deadline
  | Unlimited -> false

let deadline_cap deadline local =
  match deadline with At d -> min d local | Unlimited -> local

(* run_before_review_deadline decision: deadline wins ties in
   upstream select order (deadline branch first), then the work,
   then cancellation. *)
type deadline_race = Race_timed_out | Race_completed | Race_aborted

let deadline_race ~now deadline ~cancelled ~completed =
  if deadline_is_elapsed ~now deadline then Race_timed_out
  else if completed then Race_completed
  else if cancelled then Race_aborted
  else Race_completed

(* ---------- retry.rs ---------- *)

let should_retry_guardian_review = function
  | Error_outcome (Parse_error _ | Stale_authorization) -> true
  | Error_outcome (Session_error { error_info = Some error; _ }) -> (
      match error with
      | Rate_limit_exceeded | Flex_unavailable | Server_overloaded
      | Policy_capacity_unavailable | Internal_server_error ->
          true
      | Http_connection_failed status
      | Response_stream_connection_failed status
      | Response_stream_disconnected status
      | Response_too_many_failed_attempts status -> (
          match status with
          | None -> true
          | Some (408 | 429) -> true
          | Some s -> s >= 500 && s <= 599)
      | Context_window_exceeded | Session_budget_exceeded
      | Usage_limit_exceeded | Api_key_spend_limit_exceeded
      | Project_spend_limit_exceeded | Organization_spend_limit_exceeded
      | Gateway_spend_limit_exceeded | Inference_hook_denied | Cyber_policy
      | Bio_policy | Misalignment_policy_violation | Too_many_denials
      | Unauthorized | Bad_request | Model_not_found | Invalid_prompt
      | Sandbox_error | Active_turn_not_steerable | Thread_rollback_failed
      | Other_error ->
          false)
  | Cached_approval | Completed _
  | Error_outcome
      ( Input_budget_exceeded | Prompt_build _
      | Session_error { error_info = None; _ }
      | Timeout | Cancelled ) ->
      false

type analytics = {
  mutable attempt_count : int;
  mutable context_changed : bool;
  mutable reviewed_action_truncated : bool;
}

(* wait_before_guardian_retry: stale authorization is a local
   evidence refresh (yield only, then cancel/deadline checks);
   otherwise exponential 200ms * 2^(attempt-1) with jitter in
   [0.9, 1.1), floored at the server retry_at, capped at the
   deadline; waking at/after the deadline is a Timeout, external
   cancellation during the wait is Cancelled. *)
let wait_before_retry ~now ~sleep ~cancelled ~jitter ~attempt_count ~outcome
    ~retry_not_before ~deadline =
  match outcome with
  | Error_outcome Stale_authorization ->
      if cancelled () then Some Cancelled
      else if deadline_is_elapsed ~now:(now ()) deadline then Some Timeout
      else None
  | _ ->
      let exponential_ms =
        200.0 *. (2.0 ** float_of_int (max 0 (attempt_count - 1)))
      in
      let retry_delay = exponential_ms *. jitter () /. 1000.0 in
      let start = now () in
      let requested =
        max (start +. retry_delay) (Option.value retry_not_before ~default:start)
      in
      let retry_at = deadline_cap deadline requested in
      let wait = retry_at -. start in
      if wait > 0.0 then sleep wait;
      if cancelled () then Some Cancelled
      else if deadline_is_elapsed ~now:(now ()) deadline then Some Timeout
      else None

(* run_with_retry: attempt budget + shared deadline; analytics
   attempt_count/context_changed/reviewed_action_truncated are
   cumulative across attempts; a wait failure replaces the
   outcome and drops the evidence. *)
let run_with_retry ~now ~sleep ~cancelled ~jitter ~max_attempts ~deadline
    run_attempt =
  assert (max_attempts > 0);
  let attempt_count = ref 1 in
  let context_changed = ref false in
  let reviewed_action_truncated = ref false in
  let rec loop () =
    let outcome, analytics, evidence = run_attempt deadline in
    analytics.attempt_count <- !attempt_count;
    context_changed := !context_changed || analytics.context_changed;
    analytics.context_changed <- !context_changed;
    reviewed_action_truncated :=
      !reviewed_action_truncated || analytics.reviewed_action_truncated;
    analytics.reviewed_action_truncated <- !reviewed_action_truncated;
    if !attempt_count >= max_attempts
       || not (should_retry_guardian_review outcome)
    then (outcome, analytics, evidence)
    else
      let retry_at =
        match outcome with
        | Error_outcome (Session_error { retry_at; _ }) -> retry_at
        | _ -> None
      in
      match
        wait_before_retry ~now ~sleep ~cancelled ~jitter
          ~attempt_count:!attempt_count ~outcome ~retry_not_before:retry_at
          ~deadline
      with
      | Some error -> (Error_outcome error, analytics, None)
      | None ->
          incr attempt_count;
          loop ()
  in
  loop ()

(* ---------- circuit_breaker.rs ---------- *)

let max_consecutive_cyber_guardian_denials_per_turn = 1
let max_consecutive_guardian_denials_per_turn = 3
let max_recent_cyber_auto_review_denials_per_turn = 1
let max_recent_auto_review_denials_per_turn = 10
let auto_review_denial_window_size = 50

type circuit_policy = Standard_policy | Cyber_model_policy

(* ModelInfo::model_specialty == MODEL_SPECIALTY_CYBER. *)
let circuit_policy_of_specialty = function
  | Some "cyber" -> Cyber_model_policy
  | _ -> Standard_policy

type circuit_action =
  | Continue
  | Interrupt_turn of { consecutive_denials : int; recent_denials : int }

type circuit_turn = {
  mutable consecutive_denials : int;
  mutable recent_denials : bool list;
  mutable interrupt_triggered : bool;
}

type circuit_breaker = { turns : (string, circuit_turn) Hashtbl.t }

let circuit_create () = { turns = Hashtbl.create 16 }

let circuit_clear_turn breaker turn_id = Hashtbl.remove breaker.turns turn_id

let circuit_turn breaker turn_id =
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
      Hashtbl.add breaker.turns turn_id turn;
      turn

let circuit_record_recent turn denied =
  let recent = turn.recent_denials @ [ denied ] in
  turn.recent_denials <-
    (if List.length recent > auto_review_denial_window_size then
       List.filteri (fun i _ -> i > 0) recent
     else recent)

let circuit_record_denial breaker ~turn_id ~policy =
  let turn = circuit_turn breaker turn_id in
  turn.consecutive_denials <- turn.consecutive_denials + 1;
  circuit_record_recent turn true;
  let recent_denials =
    List.length (List.filter (fun d -> d) turn.recent_denials)
  in
  let max_consecutive, max_recent =
    match policy with
    | Standard_policy ->
        ( max_consecutive_guardian_denials_per_turn,
          max_recent_auto_review_denials_per_turn )
    | Cyber_model_policy ->
        ( max_consecutive_cyber_guardian_denials_per_turn,
          max_recent_cyber_auto_review_denials_per_turn )
  in
  if (not turn.interrupt_triggered)
     && (turn.consecutive_denials >= max_consecutive
         || recent_denials >= max_recent)
  then begin
    turn.interrupt_triggered <- true;
    Interrupt_turn
      { consecutive_denials = turn.consecutive_denials; recent_denials }
  end
  else Continue

let circuit_record_non_denial breaker ~turn_id =
  let turn = circuit_turn breaker turn_id in
  turn.consecutive_denials <- 0;
  circuit_record_recent turn false

(* ---------- completion.rs ---------- *)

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

type review_decision =
  | Approved
  | Denied_decision of string
  | Timed_out_decision
  | Abort_decision

type completion = {
  (* None requests user approval (optional review, budget). *)
  decision : review_decision option;
  event_status : string option;
  event_rationale : string option;
  warning : string option;
  (* Only completed assessments may enter the evidence cache or
     count as policy denials. *)
  assessment_outcome : assessment_outcome option;
}

let complete_review ~require_guardian ~rejection_instructions outcome =
  match outcome with
  | Cached_approval ->
      {
        decision = Some Approved;
        event_status = Some "approved";
        event_rationale =
          Some "Approved using a current low-risk async score.";
        warning = None;
        assessment_outcome = None;
      }
  | Completed assessment ->
      let approved = assessment.outcome = Allow in
      let verdict = if approved then "approved" else "denied" in
      let warning =
        Printf.sprintf
          "Automatic approval review %s (risk: %s, authorization: %s): %s"
          verdict
          (risk_level_to_string assessment.risk_level)
          (user_authorization_to_string assessment.user_authorization)
          assessment.rationale
      in
      {
        decision =
          Some
            (if approved then Approved
             else
               Denied_decision
                 (render_guardian_rejection ~rationale:assessment.rationale
                    ~rejection_instructions));
        event_status = Some (if approved then "approved" else "denied");
        event_rationale = Some assessment.rationale;
        warning = Some warning;
        assessment_outcome = Some assessment.outcome;
      }
  | Error_outcome error -> (
      match error with
      | Input_budget_exceeded when not require_guardian ->
          let rationale =
            "Automatic approval review failed: " ^ input_budget_message
          in
          {
            decision = None;
            event_status = Some "aborted";
            event_rationale = Some rationale;
            warning = Some rationale;
            assessment_outcome = None;
          }
      | Timeout ->
          let rationale =
            "Automatic approval review timed out while evaluating the \
             requested approval."
          in
          {
            decision = Some Timed_out_decision;
            event_status = Some "timed_out";
            event_rationale = Some rationale;
            warning = Some rationale;
            assessment_outcome = None;
          }
      | Cancelled ->
          {
            decision = Some Abort_decision;
            event_status = Some "aborted";
            event_rationale = None;
            warning = None;
            assessment_outcome = None;
          }
      | Stale_authorization | Input_budget_exceeded | Prompt_build _
      | Session_error _ | Parse_error _ ->
          let message =
            match error with
            | Input_budget_exceeded -> input_budget_message
            | Stale_authorization ->
                "authorization changed before approval could be applied"
            | Prompt_build message | Parse_error message -> message
            | Session_error { message; _ } -> message
            | Timeout | Cancelled -> "guardian review failed"
          in
          let rationale = "Automatic approval review failed: " ^ message in
          let instructions =
            if error = Stale_authorization then
              stale_authorization_instructions
            else review_failure_instructions
          in
          {
            decision =
              Some (Denied_decision (rationale ^ "\n" ^ instructions));
            event_status = Some "denied";
            event_rationale = Some rationale;
            warning = Some rationale;
            assessment_outcome = None;
          })

(* ---------- protocol codex_error_info.rs wire codec ---------- *)

(* snake_case externally-tagged; unknown classifications decode
   as Other so enclosing records stay readable, while known
   payloads validate strictly. *)
let codex_error_info_to_json = function
  | Context_window_exceeded -> J.str "context_window_exceeded"
  | Session_budget_exceeded -> J.str "session_budget_exceeded"
  | Usage_limit_exceeded -> J.str "usage_limit_exceeded"
  | Api_key_spend_limit_exceeded -> J.str "api_key_spend_limit_exceeded"
  | Project_spend_limit_exceeded -> J.str "project_spend_limit_exceeded"
  | Organization_spend_limit_exceeded ->
      J.str "organization_spend_limit_exceeded"
  | Gateway_spend_limit_exceeded -> J.str "gateway_spend_limit_exceeded"
  | Rate_limit_exceeded -> J.str "rate_limit_exceeded"
  | Flex_unavailable -> J.str "flex_unavailable"
  | Server_overloaded -> J.str "server_overloaded"
  | Model_not_found -> J.str "model_not_found"
  | Policy_capacity_unavailable -> J.str "policy_capacity_unavailable"
  | Inference_hook_denied -> J.str "inference_hook_denied"
  | Cyber_policy -> J.str "cyber_policy"
  | Bio_policy -> J.str "bio_policy"
  | Misalignment_policy_violation -> J.str "misalignment_policy_violation"
  | Too_many_denials -> J.str "too_many_denials"
  | Http_connection_failed status ->
      J.obj
        [
          ( "http_connection_failed",
            J.obj
              [
                ( "http_status_code",
                  match status with Some s -> J.int s | None -> J.null );
              ] );
        ]
  | Response_stream_connection_failed status ->
      J.obj
        [
          ( "response_stream_connection_failed",
            J.obj
              [
                ( "http_status_code",
                  match status with Some s -> J.int s | None -> J.null );
              ] );
        ]
  | Internal_server_error -> J.str "internal_server_error"
  | Unauthorized -> J.str "unauthorized"
  | Bad_request -> J.str "bad_request"
  | Invalid_prompt -> J.str "invalid_prompt"
  | Sandbox_error -> J.str "sandbox_error"
  | Response_stream_disconnected status ->
      J.obj
        [
          ( "response_stream_disconnected",
            J.obj
              [
                ( "http_status_code",
                  match status with Some s -> J.int s | None -> J.null );
              ] );
        ]
  | Response_too_many_failed_attempts status ->
      J.obj
        [
          ( "response_too_many_failed_attempts",
            J.obj
              [
                ( "http_status_code",
                  match status with Some s -> J.int s | None -> J.null );
              ] );
        ]
  | Active_turn_not_steerable ->
      J.obj
        [
          ( "active_turn_not_steerable",
            J.obj [ ("turn_kind", J.str "review") ] );
        ]
  | Thread_rollback_failed -> J.str "thread_rollback_failed"
  | Other_error -> J.str "other"

let codex_error_info_unit_of_string = function
  | "context_window_exceeded" -> Some Context_window_exceeded
  | "session_budget_exceeded" -> Some Session_budget_exceeded
  | "usage_limit_exceeded" -> Some Usage_limit_exceeded
  | "api_key_spend_limit_exceeded" -> Some Api_key_spend_limit_exceeded
  | "project_spend_limit_exceeded" -> Some Project_spend_limit_exceeded
  | "organization_spend_limit_exceeded" ->
      Some Organization_spend_limit_exceeded
  | "gateway_spend_limit_exceeded" -> Some Gateway_spend_limit_exceeded
  | "rate_limit_exceeded" -> Some Rate_limit_exceeded
  | "flex_unavailable" -> Some Flex_unavailable
  | "server_overloaded" -> Some Server_overloaded
  | "model_not_found" -> Some Model_not_found
  | "policy_capacity_unavailable" -> Some Policy_capacity_unavailable
  | "inference_hook_denied" -> Some Inference_hook_denied
  | "cyber_policy" -> Some Cyber_policy
  | "bio_policy" -> Some Bio_policy
  | "misalignment_policy_violation" -> Some Misalignment_policy_violation
  | "too_many_denials" -> Some Too_many_denials
  | "internal_server_error" -> Some Internal_server_error
  | "unauthorized" -> Some Unauthorized
  | "bad_request" -> Some Bad_request
  | "invalid_prompt" -> Some Invalid_prompt
  | "sandbox_error" -> Some Sandbox_error
  | "thread_rollback_failed" -> Some Thread_rollback_failed
  | "other" -> Some Other_error
  | _ -> None

let codex_error_info_of_json json =
  match json with
  | J.Str tag -> (
      match codex_error_info_unit_of_string tag with
      | Some info -> Ok info
      | None -> Ok Other_error)
  | J.Obj [ (tag, payload) ] -> (
      let status () =
        match J.get "http_status_code" payload with
        | Some J.Null -> Ok None
        | Some (J.Num raw) -> (
            match int_of_string_opt raw with
            | Some s when s >= 0 && s <= 65535 -> Ok (Some s)
            | _ -> Error "invalid http_status_code")
        | _ -> Error "missing field `http_status_code`"
      in
      match tag with
      | "http_connection_failed" ->
          Result.map (fun s -> Http_connection_failed s) (status ())
      | "response_stream_connection_failed" ->
          Result.map
            (fun s -> Response_stream_connection_failed s)
            (status ())
      | "response_stream_disconnected" ->
          Result.map (fun s -> Response_stream_disconnected s) (status ())
      | "response_too_many_failed_attempts" ->
          Result.map
            (fun s -> Response_too_many_failed_attempts s)
            (status ())
      | "active_turn_not_steerable" -> (
          match J.get_string "turn_kind" payload with
          | Some _ -> Ok Active_turn_not_steerable
          | None -> Error "missing field `turn_kind`")
      | _ ->
          (* Unknown single-key payloads are discarded as Other;
             "other" with a payload stays strict. *)
          if tag = "other" then Error "unknown variant `other` payload"
          else Ok Other_error)
  | _ -> Error "invalid CodexErrorInfo"

let codex_error_info_is_usage_limit = function
  | Usage_limit_exceeded | Api_key_spend_limit_exceeded
  | Project_spend_limit_exceeded | Organization_spend_limit_exceeded
  | Gateway_spend_limit_exceeded ->
      true
  | _ -> false
