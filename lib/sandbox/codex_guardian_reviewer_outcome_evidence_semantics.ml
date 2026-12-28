(* Completeness deepening round 39 (sandbox): ext/guardian-reviewer
   residual cluster (2026-12-25), the sweep candidate round 38 left.
   Census vs upstream 52baeae: remaining plan-only 0 (round 4,
   re-verified; platform arms stay labelled unverified, never
   fake-green).  Rounds 22-25 deepened the reviewer crate's
   metrics/elicitation/execution/state/request/evidence/prompt/
   shadow/pool/reporting/blocking/circuit/routing/retry/review
   files; the files named only by the early shallow transcription
   in Codex_guardian_review / Codex_guardian_session were lib.rs,
   assessment.rs, outcome.rs, completion.rs, reconsideration.rs,
   feedback.rs and review_evidence.rs.  This module deepens those
   seven files body-level, 50 bodies semantic 1:1 under upstream
   names, factored stages counted where upstream inlines them in
   one large body (round 32..38 precedent): lib.rs 2
   (MAX_REVIEW_ATTEMPTS, REVIEW_TIMEOUT), assessment.rs 6
   (parse_guardian_assessment factored {payload decode with serde
   field-type/duplicate validation, scored arm, unscored arm},
   guardian_output_schema, guardian_output_contract_prompt,
   tool_assessment_prompt), outcome.rs 12 (GuardianReviewError
   prompt_build/session/session_with_error_info/parse/
   failure_reason, GuardianReviewResponse new/raw/assessment/
   Debug, is_recovered_denial, into_assessment, From session
   outcome), completion.rs 7 (complete_review factored
   {cached-approval arm, completed arm, input-budget arm, timeout
   arm, cancelled arm, failed-closed arm}), reconsideration.rs 6
   (ReviewResponseSelection new/reconsider_denials/
   record_truncation/record_completion/finish,
   ProvisionalDenial resolve), feedback.rs 5
   (FailedReviewFeedback for_outcome/into_record,
   ReviewFeedbackRecord into_record, BoundedBuffer write/flush),
   review_evidence.rs 9 (GuardianReviewEvidence new/
   user_input_snapshot/authorization_version/record_trusted_skill/
   trusted_skill_paths/record/snapshot, record render/
   storage_bytes), plus 3 derived defaults (GuardianReviewEvidence
   Default, ReviewRetention Default, Selection Default).
   Production deviations fixed in the shallow modules this round:
   Codex_guardian_review.parse_guardian_assessment silently
   defaulted non-string risk_level/user_authorization/outcome/
   rationale fields and took the first of duplicate fields, where
   serde payload decode fails both; its rationale trim was
   ASCII-only where Rust str::trim is Unicode whitespace;
   feedback_buffer_accepts subtracted without saturation where
   BoundedBuffer::write uses saturating_sub.  Host effects
   (model-message rejection instructions, telemetry, clocks,
   history snapshot, verified-answer rendering, delivery-id
   minting, elastic budget config) enter as injected callbacks /
   projections invoked in upstream order; decision order, bounds
   and wording execute for real.  Reused verified sandbox
   transcriptions, not re-derived: assessment vocabulary, error /
   failure-reason types, prompt literals and rejection rendering
   (Codex_guardian_review), JSON value shape + parser
   (Codex_linux_sandbox), serde_json string escaping, review
   evidence rendering, fragment fits and authorization-version
   shape (Codex_guardian_transcript / Codex_guardian_session),
   evidence-changes notifications
   (Codex_guardian_reviewer_prompt_shadow_semantics), elastic
   section limits (Codex_guardian_context_composition_budget_
   semantics).  No platform arms; platform_verified = false.
   Approximations: anyhow errors ride as their Display string;
   serde decode error wording is reproduced without line/column
   and number-spelling edges (e.g. -0) follow the JSON projection;
   tokio Instant is host-clock ms float; Mutex poison recovery is
   the identity on the single-threaded projection; size_of::<
   GuardianReviewEvidenceRecord> is a fixed projection constant
   (see storage_bytes); ThreadId / ResponseItemId / ResponseItem
   are string / JSON projections; OCaml int stands in for
   usize/u64/i64.  ococ overlap registered only: no ococ guardian
   reviewer outcome/evidence code. *)

let platform_verified = false
let deepened_count = 50

module G = Codex_guardian_review
module J = Codex_linux_sandbox
module T = Codex_guardian_transcript
module S = Codex_guardian_reviewer_prompt_shadow_semantics
module C = Codex_guardian_context_composition_budget_semantics

(* ---- lib.rs ---- *)

let max_review_attempts = 3
let review_timeout_ms = 90_000

(* ---- shared JSON rendering (serde_json::Value compact) ---- *)

let rec json_to_string = function
  | J.JNull -> "null"
  | J.JBool true -> "true"
  | J.JBool false -> "false"
  | J.JNumber n -> n
  | J.JString s -> T.json_escape_string s
  | J.JArray xs ->
      "[" ^ String.concat "," (List.map json_to_string xs) ^ "]"
  | J.JObject fields ->
      "{"
      ^ String.concat ","
          (List.map
             (fun (k, v) -> T.json_escape_string k ^ ":" ^ json_to_string v)
             fields)
      ^ "}"

let json_opt_string = function
  | None -> J.JNull
  | Some s -> J.JString s

(* ---- assessment.rs ---- *)

(* Rust str::trim: Unicode White_Space at both ends.  Decodes UTF-8
   codepoints; invalid bytes are not whitespace and stop the trim. *)
let is_unicode_whitespace cp =
  (cp >= 0x09 && cp <= 0x0D)
  || cp = 0x20 || cp = 0x85 || cp = 0xA0 || cp = 0x1680
  || (cp >= 0x2000 && cp <= 0x200A)
  || cp = 0x2028 || cp = 0x2029 || cp = 0x202F || cp = 0x205F
  || cp = 0x3000

let utf8_codepoint_at s i =
  let n = String.length s in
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

let trim_unicode s =
  let n = String.length s in
  let lo = ref 0 in
  let rec advance () =
    match utf8_codepoint_at s !lo with
    | Some (cp, len) when is_unicode_whitespace cp ->
        lo := !lo + len;
        advance ()
    | _ -> ()
  in
  advance ();
  (* Walk codepoints from lo, remembering the end of the last
     non-whitespace one. *)
  let hi = ref !lo in
  let i = ref !lo in
  while !i < n do
    match utf8_codepoint_at s !i with
    | Some (cp, len) ->
        i := !i + len;
        if not (is_unicode_whitespace cp) then hi := !i
    | None ->
        incr i;
        hi := !i
  done;
  String.sub s !lo (!hi - !lo)

type guardian_assessment_payload = {
  payload_risk_level : G.guardian_risk_level option;
  payload_user_authorization : G.guardian_user_authorization option;
  payload_outcome : G.guardian_assessment_outcome option;
  payload_p_deny : J.json;
  payload_rationale : string option;
}

let json_type_name = function
  | J.JNull -> "null"
  | J.JBool _ -> "boolean"
  | J.JNumber _ -> "number"
  | J.JString _ -> "string"
  | J.JArray _ -> "sequence"
  | J.JObject _ -> "map"

(* GuardianAssessmentPayload serde decode: Option fields accept
   missing/null, reject other types and unknown enum variants;
   duplicate known fields fail; extra fields are ignored whatever
   their shape; p_deny keeps any Value (default Null). *)
let decode_assessment_payload fields =
  let risk = ref None in
  let authorization = ref None in
  let outcome = ref None in
  let p_deny = ref J.JNull in
  let rationale = ref None in
  let seen = ref [] in
  let opt_enum key value of_string expected =
    match value with
    | J.JNull -> Ok None
    | J.JString s -> (
        match of_string s with
        | Some v -> Ok (Some v)
        | None ->
            Error
              (Printf.sprintf "unknown variant `%s`, expected %s" s expected))
    | other ->
        Error
          (Printf.sprintf "invalid type: %s, expected enum %s for field `%s`"
             (json_type_name other) expected key)
  in
  let rec go = function
    | [] ->
        Ok
          {
            payload_risk_level = !risk;
            payload_user_authorization = !authorization;
            payload_outcome = !outcome;
            payload_p_deny = !p_deny;
            payload_rationale = !rationale;
          }
    | (key, value) :: rest ->
        if
          List.mem key
            [ "risk_level"; "user_authorization"; "outcome"; "p_deny";
              "rationale" ]
          && List.mem key !seen
        then Error (Printf.sprintf "duplicate field `%s`" key)
        else begin
          seen := key :: !seen;
          let step =
            match key with
            | "risk_level" -> (
                match
                  opt_enum key value G.guardian_risk_level_of_string
                    "one of `low`, `medium`, `high`, `critical`"
                with
                | Ok v ->
                    risk := v;
                    Ok ()
                | Error _ as e -> e)
            | "user_authorization" -> (
                match
                  opt_enum key value G.guardian_user_authorization_of_string
                    "one of `unknown`, `low`, `medium`, `high`"
                with
                | Ok v ->
                    authorization := v;
                    Ok ()
                | Error _ as e -> e)
            | "outcome" -> (
                match
                  opt_enum key value
                    (function
                      | "allow" -> Some G.Allow
                      | "deny" -> Some G.Deny
                      | _ -> None)
                    "`allow` or `deny`"
                with
                | Ok v ->
                    outcome := v;
                    Ok ()
                | Error _ as e -> e)
            | "p_deny" ->
                p_deny := value;
                Ok ()
            | "rationale" -> (
                match value with
                | J.JNull ->
                    rationale := None;
                    Ok ()
                | J.JString s ->
                    rationale := Some s;
                    Ok ()
                | other ->
                    Error
                      (Printf.sprintf
                         "invalid type: %s, expected a string for field \
                          `rationale`"
                         (json_type_name other)))
            | _ -> Ok ()
          in
          match step with Ok () -> go rest | Error _ as e -> e
        end
  in
  go fields

(* Strict payload first; on any failure the first-'{'..last-'}'
   prose slice is decoded and its error propagates; without such a
   slice the fixed bail wording. *)
let parse_assessment_payload text =
  let decode_json json_text =
    match J.json_parse json_text with
    | J.JObject fields -> decode_assessment_payload fields
    | _ -> Error "invalid type: expected struct GuardianAssessmentPayload"
  in
  let strict =
    try decode_json text with J.Json_error msg -> Error msg
  in
  match strict with
  | Ok _ as ok -> ok
  | Error _ -> (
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
      | Some start, Some stop when start < stop ->
          let slice = String.sub text start (stop - start + 1) in
          (try decode_json slice with J.Json_error msg -> Error msg)
      | _ -> Error "guardian assessment was not valid JSON")

(* Value::as_u64: only a non-negative integer spelling qualifies. *)
let json_as_u64 = function
  | J.JNumber n ->
      let len = String.length n in
      let digits =
        len > 0
        && (let rec go i =
              i >= len || (n.[i] >= '0' && n.[i] <= '9' && go (i + 1))
            in
            go 0)
      in
      if digits then int_of_string_opt n else None
  | _ -> None

let parse_guardian_assessment text ~deny_threshold_basis_points =
  match parse_assessment_payload text with
  | Error _ as e -> e
  | Ok payload ->
      let user_authorization =
        Option.value payload.payload_user_authorization
          ~default:G.Auth_unknown
      in
      let rationale =
        match payload.payload_rationale with
        | Some r when trim_unicode r <> "" -> Some r
        | _ -> None
      in
      (match deny_threshold_basis_points with
       | Some threshold ->
           if threshold < 0 || threshold > 10_000 then
             Error "Guardian deny threshold exceeds 10,000 basis points"
           else
             (match
                Option.bind (json_as_u64 payload.payload_p_deny) (fun p ->
                    if p <= 100 then Some p else None)
              with
              | None ->
                  Error
                    "Guardian requires an integer p_deny between 0 and 100"
              | Some p_deny ->
                  Ok
                    {
                      G.risk_level =
                        Option.value payload.payload_risk_level
                          ~default:G.Low;
                      G.user_authorization;
                      G.outcome =
                        (if p_deny * 100 >= threshold then G.Deny
                         else G.Allow);
                      G.rationale =
                        Option.value rationale
                          ~default:
                            (Printf.sprintf
                               "Guardian estimated a %d%% probability that \
                                policy requires denial."
                               p_deny);
                    })
       | None -> (
           match payload.payload_outcome with
           | None -> Error "missing field `outcome`"
           | Some outcome ->
               Ok
                 {
                   G.risk_level =
                     Option.value payload.payload_risk_level
                       ~default:
                         (match outcome with
                          | G.Allow -> G.Low
                          | G.Deny -> G.High);
                   G.user_authorization;
                   G.outcome;
                   G.rationale =
                     Option.value rationale
                       ~default:
                         (match outcome with
                          | G.Allow ->
                              "Auto-review returned a low-risk allow \
                               decision."
                          | G.Deny ->
                              "Auto-review returned a deny decision \
                               without a rationale.");
                 }))

(* guardian_output_schema: scored arm parses the fixed SCORED_SCHEMA
   literal; unscored arm builds the json! object in declaration
   order. *)
let guardian_output_schema ~deny_threshold_basis_points =
  if deny_threshold_basis_points <> None then J.json_parse G.scored_schema
  else
    let enum_schema values =
      J.JObject
        [
          ("type", J.JString "string");
          ("enum", J.JArray (List.map (fun v -> J.JString v) values));
        ]
    in
    J.JObject
      [
        ("type", J.JString "object");
        ("additionalProperties", J.JBool false);
        ( "properties",
          J.JObject
            [
              ( "risk_level",
                enum_schema [ "low"; "medium"; "high"; "critical" ] );
              ( "user_authorization",
                enum_schema [ "unknown"; "low"; "medium"; "high" ] );
              ("outcome", enum_schema [ "allow"; "deny" ]);
              ( "rationale",
                J.JObject [ ("type", J.JString "string") ] );
            ] );
        ("required", J.JArray [ J.JString "outcome" ]);
      ]

let guardian_output_schema_json ~deny_threshold_basis_points =
  json_to_string (guardian_output_schema ~deny_threshold_basis_points)

let guardian_output_contract_prompt ~deny_threshold_basis_points =
  let contract =
    if deny_threshold_basis_points <> None then
      Printf.sprintf
        "For every review, return exactly one JSON object matching the \
         schema below. Do not include Markdown or text outside the \
         object.\n\n%s\n\n%s"
        G.scored_schema G.score_rules
    else
      Printf.sprintf
        "For low-risk actions, give the final answer directly: \
         {\"outcome\":\"allow\"}.\n\n\
         For anything else, use this JSON schema:\n%s"
        G.assessment_fields
  in
  Printf.sprintf
    "%s When you are ready to answer, your final message must be strict \
     JSON.\n\n%s"
    G.review_guidance contract

let tool_assessment_prompt ~deny_threshold_basis_points =
  let contract =
    if deny_threshold_basis_points <> None then
      Printf.sprintf "%s\n\n%s" G.scored_schema G.score_rules
    else
      Printf.sprintf
        "For low-risk actions, use {\"outcome\":\"allow\"} as the \
         assessment.\n\n\
         For anything else, use this JSON schema:\n%s"
        G.assessment_fields
  in
  Printf.sprintf
    "%s For each review_request, call the verdict tool with the exact \
     review_id and an assessment object in this format.\n\n%s"
    G.review_guidance contract

(* ---- outcome.rs ---- *)

type review_inference = {
  inference_request_id : string option;
  inference_response_id : string;
}

(* TruncatedBytes projection: BTreeMap<ElasticSection, usize> pairs
   in ElasticSection declaration order (its Ord). *)
type elastic_section =
  | Section_transcript_messages
  | Section_transcript_tools
  | Section_transcript_selected_exec_results
  | Section_transcript_audio
  | Section_root_conversation_messages
  | Section_retained_user_instructions
  | Section_trusted_user_answers
  | Section_sender_user_messages
  | Section_planned_action
  | Section_previous_reviews
  | Section_trusted_tools
  | Section_trusted_skills
  | Section_transcript_images
  | Section_node_repl_evidence
  | Section_permission_context

let elastic_section_name = function
  | Section_transcript_messages -> "transcript_messages"
  | Section_transcript_tools -> "transcript_tools"
  | Section_transcript_selected_exec_results ->
      "transcript_selected_exec_results"
  | Section_transcript_audio -> "transcript_audio"
  | Section_root_conversation_messages -> "root_conversation_messages"
  | Section_retained_user_instructions -> "retained_user_instructions"
  | Section_trusted_user_answers -> "trusted_user_answers"
  | Section_sender_user_messages -> "sender_user_messages"
  | Section_planned_action -> "planned_action"
  | Section_previous_reviews -> "previous_reviews"
  | Section_trusted_tools -> "trusted_tools"
  | Section_trusted_skills -> "trusted_skills"
  | Section_transcript_images -> "transcript_images"
  | Section_node_repl_evidence -> "node_repl_evidence"
  | Section_permission_context -> "permission_context"

let elastic_section_ord section =
  let all =
    [
      Section_transcript_messages;
      Section_transcript_tools;
      Section_transcript_selected_exec_results;
      Section_transcript_audio;
      Section_root_conversation_messages;
      Section_retained_user_instructions;
      Section_trusted_user_answers;
      Section_sender_user_messages;
      Section_planned_action;
      Section_previous_reviews;
      Section_trusted_tools;
      Section_trusted_skills;
      Section_transcript_images;
      Section_node_repl_evidence;
      Section_permission_context;
    ]
  in
  let rec go i = function
    | [] -> i
    | s :: _ when s = section -> i
    | _ :: rest -> go (i + 1) rest
  in
  go 0 all

type truncated_bytes = {
  truncated_per_item : (elastic_section * int) list;
  truncated_holistic : (elastic_section * int) list;
}

let truncated_bytes_to_json truncated =
  let map_json pairs =
    (* BTreeMap: last insert wins, iterated in Ord order. *)
    let dedup =
      List.fold_left
        (fun acc (section, bytes) ->
          (section, bytes) :: List.remove_assoc section acc)
        [] pairs
    in
    let sorted =
      List.sort
        (fun (a, _) (b, _) ->
          compare (elastic_section_ord a) (elastic_section_ord b))
        dedup
    in
    J.JObject
      (List.map
         (fun (section, bytes) ->
           (elastic_section_name section, J.JNumber (string_of_int bytes)))
         sorted)
  in
  J.JObject
    [
      ("per_item", map_json truncated.truncated_per_item);
      ("holistic", map_json truncated.truncated_holistic);
    ]

(* GuardianReviewResponse: raw retained, parsed once; inference /
   truncated / recovered_denial are filled in by selection. *)
type guardian_review_response = {
  response_raw : string;
  response_assessment : (G.guardian_assessment, string) result;
  mutable response_inference : review_inference option;
  mutable response_truncated : truncated_bytes option;
  mutable response_recovered_denial : bool;
}

let guardian_review_response_new raw ~deny_threshold_basis_points =
  {
    response_raw = raw;
    response_assessment =
      parse_guardian_assessment raw ~deny_threshold_basis_points;
    response_inference = None;
    response_truncated = None;
    response_recovered_denial = false;
  }

let guardian_review_response_raw response = response.response_raw

let guardian_review_response_assessment response =
  response.response_assessment

(* Debug: debug_struct non-exhaustive, valid only. *)
let guardian_review_response_debug response =
  Printf.sprintf "GuardianReviewResponse { valid: %b, .. }"
    (Result.is_ok response.response_assessment)

type guardian_review_session_outcome =
  | Session_completed of (guardian_review_response option, string) result
  | Session_prompt_build_failed of string
  | Session_input_budget_exceeded
  | Session_failed of {
      session_error : string;
      session_error_info : G.codex_error_info option;
      session_retry_at_ms : float option;
    }
  | Session_timed_out
  | Session_aborted
  | Session_stale_authorization

type guardian_review_outcome =
  | Outcome_cached_approval
  | Outcome_completed of G.guardian_assessment
  | Outcome_error of G.guardian_review_error

let guardian_review_error_prompt_build message =
  G.Review_prompt_build { message }

let guardian_review_error_session message =
  G.Review_session { message; error_info = None; retry_at_ms = None }

(* #[cfg(test)] upstream; transcribed for parity. *)
let guardian_review_error_session_with_error_info message error_info =
  G.Review_session
    { message; error_info = Some error_info; retry_at_ms = None }

let guardian_review_error_parse message = G.Review_parse { message }

let guardian_review_error_failure_reason =
  G.guardian_review_failure_reason

let session_outcome_is_recovered_denial = function
  | Session_completed (Ok (Some response)) ->
      response.response_recovered_denial
  | _ -> false

let session_outcome_into_assessment = function
  | Session_completed (Ok (Some response)) -> (
      match response.response_assessment with
      | Ok assessment -> Ok assessment
      | Error message -> Error (guardian_review_error_parse message))
  | Session_completed (Ok None) ->
      Error
        (guardian_review_error_session
           "guardian review completed without an assessment payload")
  | Session_completed (Error message) ->
      Error (guardian_review_error_session message)
  | Session_prompt_build_failed message ->
      Error (guardian_review_error_prompt_build message)
  | Session_input_budget_exceeded -> Error G.Review_input_budget_exceeded
  | Session_failed { session_error; session_error_info; session_retry_at_ms }
    ->
      Error
        (G.Review_session
           {
             message = session_error;
             error_info = session_error_info;
             retry_at_ms = session_retry_at_ms;
           })
  | Session_timed_out -> Error G.Review_timeout
  | Session_aborted -> Error G.Review_cancelled
  | Session_stale_authorization -> Error G.Review_stale_authorization

let review_outcome_of_session_outcome outcome =
  match session_outcome_into_assessment outcome with
  | Ok assessment -> Outcome_completed assessment
  | Error error -> Outcome_error error

(* ---- completion.rs ---- *)

(* GuardianAssessmentEvent projection: only the fields complete_review
   mutates; [event_rest] stands for every other field, retained
   untouched (incl. rationale on the cancelled arm). *)
type guardian_assessment_event = {
  event_id : string;
  event_turn_id : string;
  event_target_item_id : string option;
  event_completed_at_ms : int option;
  mutable event_status : G.guardian_assessment_status;
  mutable event_risk_level : G.guardian_risk_level option;
  mutable event_user_authorization : G.guardian_user_authorization option;
  mutable event_rationale : string option;
  mutable event_decision_source : string option;
  event_rest : string;
}

(* GuardianReviewAnalyticsResult projection: fields complete_review /
   selection finish mutate; [analytics_rest] retained untouched. *)
type guardian_review_analytics = {
  mutable analytics_decision : G.guardian_analytics_decision;
  mutable analytics_terminal_status : G.guardian_terminal_status;
  mutable analytics_failure_reason : G.guardian_review_failure_reason option;
  mutable analytics_risk_level : G.guardian_risk_level option;
  mutable analytics_user_authorization : G.guardian_user_authorization option;
  mutable analytics_outcome : G.guardian_assessment_outcome option;
  mutable analytics_guardian_response_id : string option;
  analytics_rest : string;
}

type review_completion = {
  completion_decision : Codex_approval.review_decision option;
  completion_event : guardian_assessment_event option;
  completion_warning : string option;
  completion_analytics : guardian_review_analytics;
  completion_assessment_outcome : G.guardian_assessment_outcome option;
}

let complete_review outcome ~require_guardian ~event ~analytics
    ~rejection_instructions =
  let completed_assessment =
    match outcome with
    | Outcome_completed assessment -> Some assessment.G.outcome
    | Outcome_cached_approval | Outcome_error _ -> None
  in
  match outcome with
  | Outcome_cached_approval ->
      (match event with
       | Some event ->
           event.event_status <- G.Status_approved;
           event.event_decision_source <- None;
           event.event_rationale <-
             Some "Approved using a current low-risk async score."
       | None -> ());
      analytics.analytics_decision <- G.Analytics_approved;
      analytics.analytics_terminal_status <- G.Terminal_approved;
      analytics.analytics_failure_reason <- None;
      {
        completion_decision = Some Codex_approval.Approved;
        completion_event = event;
        completion_warning = None;
        completion_analytics = analytics;
        completion_assessment_outcome = None;
      }
  | Outcome_error error -> (
      analytics.analytics_failure_reason <-
        Some (guardian_review_error_failure_reason error);
      match error with
      | G.Review_input_budget_exceeded when not require_guardian ->
          let rationale =
            Printf.sprintf "Automatic approval review failed: %s"
              G.input_budget_message
          in
          analytics.analytics_decision <- G.Analytics_aborted;
          analytics.analytics_terminal_status <- G.Terminal_aborted;
          (match event with
           | Some event ->
               event.event_status <- G.Status_aborted;
               event.event_rationale <- Some rationale
           | None -> ());
          {
            completion_decision = None;
            completion_event = event;
            completion_warning = Some rationale;
            completion_analytics = analytics;
            completion_assessment_outcome = None;
          }
      | G.Review_timeout ->
          let rationale =
            "Automatic approval review timed out while evaluating the \
             requested approval."
          in
          analytics.analytics_decision <- G.Analytics_denied;
          analytics.analytics_terminal_status <- G.Terminal_timed_out;
          (match event with
           | Some event ->
               event.event_status <- G.Status_timed_out;
               event.event_rationale <- Some rationale
           | None -> ());
          {
            completion_decision = Some Codex_approval.Timed_out;
            completion_event = event;
            completion_warning = Some rationale;
            completion_analytics = analytics;
            completion_assessment_outcome = None;
          }
      | G.Review_cancelled ->
          analytics.analytics_decision <- G.Analytics_aborted;
          analytics.analytics_terminal_status <- G.Terminal_aborted;
          (match event with
           | Some event -> event.event_status <- G.Status_aborted
           | None -> ());
          {
            completion_decision = Some Codex_approval.Abort;
            completion_event = event;
            completion_warning = None;
            completion_analytics = analytics;
            completion_assessment_outcome = None;
          }
      | G.Review_stale_authorization | G.Review_input_budget_exceeded
      | G.Review_prompt_build _ | G.Review_session _ | G.Review_parse _ ->
          let message =
            match error with
            | G.Review_input_budget_exceeded -> G.input_budget_message
            | G.Review_stale_authorization ->
                "authorization changed before approval could be applied"
            | G.Review_prompt_build { message }
            | G.Review_session { message; _ }
            | G.Review_parse { message } ->
                message
            | G.Review_timeout | G.Review_cancelled ->
                "guardian review failed"
          in
          analytics.analytics_decision <- G.Analytics_denied;
          analytics.analytics_terminal_status <- G.Terminal_failed_closed;
          let rationale =
            Printf.sprintf "Automatic approval review failed: %s" message
          in
          let instructions =
            if error = G.Review_stale_authorization then
              G.stale_authorization_instructions
            else G.review_failure_instructions
          in
          (match event with
           | Some event ->
               event.event_status <- G.Status_denied;
               event.event_rationale <- Some rationale
           | None -> ());
          {
            completion_decision =
              Some
                (Codex_approval.denied
                   (Printf.sprintf "%s\n%s" rationale instructions));
            completion_event = event;
            completion_warning = Some rationale;
            completion_analytics = analytics;
            completion_assessment_outcome = None;
          })
  | Outcome_completed assessment ->
      let approved = assessment.G.outcome = G.Allow in
      analytics.analytics_decision <-
        (if approved then G.Analytics_approved else G.Analytics_denied);
      analytics.analytics_terminal_status <-
        (if approved then G.Terminal_approved else G.Terminal_denied);
      analytics.analytics_failure_reason <- None;
      analytics.analytics_risk_level <- Some assessment.G.risk_level;
      analytics.analytics_user_authorization <-
        Some assessment.G.user_authorization;
      analytics.analytics_outcome <- Some assessment.G.outcome;
      let verdict = if approved then "approved" else "denied" in
      let warning =
        Printf.sprintf
          "Automatic approval review %s (risk: %s, authorization: %s): %s"
          verdict
          (G.guardian_risk_level_to_string assessment.G.risk_level)
          (G.guardian_user_authorization_to_string
             assessment.G.user_authorization)
          assessment.G.rationale
      in
      (match event with
       | Some event ->
           event.event_status <-
             (if approved then G.Status_approved else G.Status_denied);
           event.event_risk_level <- Some assessment.G.risk_level;
           event.event_user_authorization <-
             Some assessment.G.user_authorization;
           event.event_rationale <- Some assessment.G.rationale
       | None -> ());
      let decision =
        if approved then Codex_approval.Approved
        else
          Codex_approval.denied
            (G.render_guardian_rejection ~rationale:assessment.G.rationale
               ~rejection_instructions:(rejection_instructions ()))
      in
      {
        completion_decision = Some decision;
        completion_event = event;
        completion_warning = Some warning;
        completion_analytics = analytics;
        completion_assessment_outcome = completed_assessment;
      }

(* ---- reconsideration.rs ---- *)

type session_disposition =
  | Disposition_reusable
  | Disposition_rollback
  | Disposition_discard

(* ReviewTurnResult projection (execution.rs). *)
type review_turn_result = {
  mutable result_outcome : guardian_review_session_outcome;
  mutable result_disposition : session_disposition;
  result_turn_completed : bool;
}

type provisional_denial = {
  denial_response : guardian_review_response;
  denial_started_ms : float;
}

type selection_state = {
  mutable selection_truncated : truncated_bytes option;
  mutable selection_inference : review_inference option;
  mutable selection_denial : provisional_denial option;
}

let selection_state_default () =
  {
    selection_truncated = None;
    selection_inference = None;
    selection_denial = None;
  }

type review_response_selection = {
  selection_reconsider_denials : bool;
  selection_deny_threshold_basis_points : int option;
  selection_state : selection_state;
  selection_now_ms : unit -> float;
}

let review_response_selection_new ~reconsider_denials
    ~deny_threshold_basis_points ~now_ms =
  {
    selection_reconsider_denials = reconsider_denials;
    selection_deny_threshold_basis_points = deny_threshold_basis_points;
    selection_state = selection_state_default ();
    selection_now_ms = now_ms;
  }

let review_response_selection_reconsider_denials selection =
  selection.selection_reconsider_denials

let review_response_selection_record_truncation selection truncated =
  selection.selection_state.selection_truncated <- Some truncated

(* Records this inference; true iff the caller should resample a
   terminal denial, retaining the original response and its IDs. *)
let review_response_selection_record_completion selection ~request_id
    ~response_id ~candidate =
  let candidate =
    Option.map
      (fun raw ->
        guardian_review_response_new raw
          ~deny_threshold_basis_points:
            selection.selection_deny_threshold_basis_points)
      candidate
  in
  let state = selection.selection_state in
  state.selection_inference <-
    Some
      {
        inference_request_id = request_id;
        inference_response_id = response_id;
      };
  match candidate with
  | Some response
    when selection.selection_reconsider_denials
         && state.selection_denial = None
         && (match response.response_assessment with
             | Ok assessment -> assessment.G.outcome = G.Deny
             | Error _ -> false) ->
      response.response_inference <- state.selection_inference;
      state.selection_inference <- None;
      state.selection_denial <-
        Some
          {
            denial_response = response;
            denial_started_ms = selection.selection_now_ms ();
          };
      true
  | _ -> false

type session_telemetry = {
  telemetry_counter : string -> int -> (string * string) list -> unit;
  telemetry_record_duration_ms :
    string -> float -> (string * string) list -> unit;
}

let provisional_denial_resolve denial result ~telemetry ~now_ms =
  let assessment =
    match result.result_outcome with
    | Session_completed (Ok (Some response)) -> (
        match response.response_assessment with
        | Ok assessment -> Some assessment
        | Error _ -> None)
    | Session_completed (Ok None)
    | Session_completed (Error _)
    | Session_prompt_build_failed _
    | Session_input_budget_exceeded
    | Session_failed _
    | Session_stale_authorization
    | Session_timed_out
    | Session_aborted ->
        None
  in
  (match telemetry with
   | Some telemetry ->
       let outcome =
         match Option.map (fun a -> a.G.outcome) assessment with
         | Some G.Allow -> "allow"
         | Some G.Deny -> "deny"
         | None -> (
             match result.result_outcome with
             | Session_timed_out -> "timed_out"
             | Session_aborted -> "cancelled"
             | Session_completed _
             | Session_prompt_build_failed _
             | Session_input_budget_exceeded
             | Session_failed _
             | Session_stale_authorization ->
                 "failed")
       in
       let tags = [ ("outcome", outcome) ] in
       telemetry.telemetry_counter "codex.guardian.review.reconsideration" 1
         tags;
       telemetry.telemetry_record_duration_ms
         "codex.guardian.review.reconsideration_duration_ms"
         (now_ms () -. denial.denial_started_ms)
         tags
   | None -> ());
  if
    assessment = None
    && (match result.result_outcome with
        | Session_aborted -> false
        | _ -> true)
  then begin
    denial.denial_response.response_recovered_denial <-
      not result.result_turn_completed;
    result.result_outcome <-
      Session_completed (Ok (Some denial.denial_response));
    if result.result_disposition = Disposition_reusable then
      result.result_disposition <- Disposition_rollback
  end

(* Completes accounting and preserves the denial if the retry could
   not finish.  Order: take selection, stamp the surviving response
   with the latest inference, resolve any provisional denial, then
   attach truncation + analytics response id to the final response. *)
let review_response_selection_finish selection result ~telemetry ~analytics =
  let state = selection.selection_state in
  let taken =
    {
      selection_truncated = state.selection_truncated;
      selection_inference = state.selection_inference;
      selection_denial = state.selection_denial;
    }
  in
  state.selection_truncated <- None;
  state.selection_inference <- None;
  state.selection_denial <- None;
  (match result.result_outcome with
   | Session_completed (Ok (Some response)) ->
       response.response_inference <- taken.selection_inference
   | _ -> ());
  (match taken.selection_denial with
   | Some denial ->
       provisional_denial_resolve denial result ~telemetry
         ~now_ms:selection.selection_now_ms
   | None -> ());
  (match result.result_outcome with
   | Session_completed (Ok (Some response)) ->
       response.response_truncated <- taken.selection_truncated;
       analytics.analytics_guardian_response_id <-
         Option.map
           (fun ids -> ids.inference_response_id)
           response.response_inference
   | _ -> ());
  result

(* ---- feedback.rs ---- *)

let max_record_bytes = 4 * 1024 * 1024

type review_feedback_context = {
  context_review_id : string option;
  context_reviewed_thread_id : string;
  context_reviewed_turn_id : string;
  context_target_item_id : string option;
  context_reviewer_thread_id : string;
  context_model : string;
  context_action : string;
  context_action_truncated : bool;
  context_instructions : string option;
  context_history : J.json list; (* ResponseItem JSON projections *)
}

type review_feedback_settings = {
  settings_enabled : bool;
  settings_ephemeral : bool;
}

type failed_review_feedback = {
  feedback_status : string;
  feedback_response : guardian_review_response option;
}

let failed_review_feedback_for_outcome outcome settings =
  if (not settings.settings_enabled) || settings.settings_ephemeral then
    None
  else
    match outcome with
    | Session_completed (Ok (Some response)) -> (
        match response.response_assessment with
        | Ok assessment when assessment.G.outcome = G.Allow -> None
        | Ok _ ->
            Some
              { feedback_status = "denied"; feedback_response = Some response }
        | Error _ ->
            Some
              {
                feedback_status = "invalid_decision";
                feedback_response = Some response;
              })
    | Session_completed (Ok None) ->
        Some { feedback_status = "missing_decision"; feedback_response = None }
    | Session_completed (Error _)
    | Session_prompt_build_failed _
    | Session_input_budget_exceeded
    | Session_failed _ ->
        Some { feedback_status = "failed"; feedback_response = None }
    | Session_timed_out ->
        Some { feedback_status = "timed_out"; feedback_response = None }
    | Session_aborted ->
        Some { feedback_status = "aborted"; feedback_response = None }
    | Session_stale_authorization -> None

(* BoundedBuffer: a write that would exceed the cap fails whole
   (saturating_sub on the remaining room). *)
type bounded_buffer = { mutable buffer_bytes : string }

let bounded_buffer_new () = { buffer_bytes = "" }

let bounded_buffer_write buffer bytes =
  if
    String.length bytes
    > max 0 (max_record_bytes - String.length buffer.buffer_bytes)
  then Error "Guardian feedback record exceeds its size limit"
  else begin
    buffer.buffer_bytes <- buffer.buffer_bytes ^ bytes;
    Ok (String.length bytes)
  end

let bounded_buffer_flush _buffer = Ok ()

type guardian_review_record = {
  record_reviewed_thread_id : string;
  record_payload : string;
}

type review_feedback_record = {
  mutable record_review_id : string option;
  record_reviewed_thread_id : string;
  record_reviewed_turn_id : string;
  record_target_item_id : string option;
  record_reviewer_thread_id : string;
  record_reviewer_request_id : string option;
  record_reviewer_response_id : string option;
  record_truncated : truncated_bytes option;
  record_model : string;
  record_status : string;
  record_decision : string option;
  record_action : string;
  record_action_truncated : bool;
  mutable record_instructions : string option;
  mutable record_history : J.json list;
  mutable record_context_omitted : bool;
}

(* ReviewFeedbackRecord serde shape, declaration order. *)
let review_feedback_record_to_json record =
  J.JObject
    [
      ("review_id", json_opt_string record.record_review_id);
      ("reviewed_thread_id", J.JString record.record_reviewed_thread_id);
      ("reviewed_turn_id", J.JString record.record_reviewed_turn_id);
      ("target_item_id", json_opt_string record.record_target_item_id);
      ("reviewer_thread_id", J.JString record.record_reviewer_thread_id);
      ( "reviewer_request_id",
        json_opt_string record.record_reviewer_request_id );
      ( "reviewer_response_id",
        json_opt_string record.record_reviewer_response_id );
      ( "truncated",
        match record.record_truncated with
        | None -> J.JNull
        | Some truncated -> truncated_bytes_to_json truncated );
      ("model", J.JString record.record_model);
      ("status", J.JString record.record_status);
      ("decision", json_opt_string record.record_decision);
      ("action", J.JString record.record_action);
      ("action_truncated", J.JBool record.record_action_truncated);
      ("instructions", json_opt_string record.record_instructions);
      ("history", J.JArray record.record_history);
      ("context_omitted", J.JBool record.record_context_omitted);
    ]

let review_feedback_record_into_record record ~warn =
  let serialize () =
    let buffer = bounded_buffer_new () in
    match
      bounded_buffer_write buffer
        (json_to_string (review_feedback_record_to_json record))
    with
    | Ok _ -> Some buffer.buffer_bytes
    | Error _ -> None
  in
  match serialize () with
  | Some payload ->
      Some
        {
          record_reviewed_thread_id = record.record_reviewed_thread_id;
          record_payload = payload;
        }
  | None ->
      (* Preserve action and decision when optional history is too
         large. *)
      record.record_instructions <- None;
      record.record_history <- [];
      record.record_context_omitted <- true;
      (match serialize () with
       | Some payload ->
           Some
             {
               record_reviewed_thread_id = record.record_reviewed_thread_id;
               record_payload = payload;
             }
       | None ->
           warn "Guardian feedback action and decision exceed the record limit";
           None)

let failed_review_feedback_into_record feedback context ~warn =
  let inference =
    Option.bind feedback.feedback_response (fun response ->
        response.response_inference)
  in
  review_feedback_record_into_record
    {
      record_review_id = context.context_review_id;
      record_reviewed_thread_id = context.context_reviewed_thread_id;
      record_reviewed_turn_id = context.context_reviewed_turn_id;
      record_target_item_id = context.context_target_item_id;
      record_reviewer_thread_id = context.context_reviewer_thread_id;
      record_reviewer_request_id =
        Option.bind inference (fun ids -> ids.inference_request_id);
      record_reviewer_response_id =
        Option.map (fun ids -> ids.inference_response_id) inference;
      record_truncated =
        Option.bind feedback.feedback_response (fun response ->
            response.response_truncated);
      record_model = context.context_model;
      record_status = feedback.feedback_status;
      record_decision =
        Option.map guardian_review_response_raw feedback.feedback_response;
      record_action = context.context_action;
      record_action_truncated = context.context_action_truncated;
      record_instructions = context.context_instructions;
      record_history = context.context_history;
      record_context_omitted = false;
    }
    ~warn

(* ---- review_evidence.rs ---- *)

let max_trusted_skills = 16
let max_trusted_skill_paths_bytes = 2_048
let max_review_evidence_bytes = 4 * 1024 * 1024
let max_previous_reviews = 8

type guardian_authorization_version =
  Codex_guardian_session.authorization_version

type guardian_root_snapshot = {
  root_thread_id : string;
  root_history_reset_version : int;
  root_authorization_version : guardian_authorization_version;
  root_review_context_revision : int;
  root_messages : string list; (* GuardianRootMessage projections *)
  root_request_candidates : string option;
  root_trusted_skill_paths : string list;
}

type guardian_user_input_snapshot = {
  snapshot_fragments : string list;
  snapshot_authorization_version : guardian_authorization_version;
}

type review_evidence_record = {
  evidence_delivery_id : string;
  evidence_authorization_version : guardian_authorization_version;
  evidence_review_context_revision : int;
  evidence_root_authorization_version : guardian_authorization_version option;
  evidence_root_review_context_revision : int option;
  evidence_completed_at_ms : int;
  mutable evidence_fits_entry_limit : bool;
  evidence_correlation : J.json;
  evidence_decision : J.json;
  evidence_action : string;
  evidence_rationale : string option;
}

(* size_of::<GuardianReviewEvidenceRecord> projection: delivery id
   (String) + authorization version + 2 revisions + 2 options +
   completed_at_ms + bool + 2 Values + action String + rationale
   Option<String>; fixed at 256 bytes on 64-bit upstream layout
   class.  Only relative bound behaviour is observable here. *)
let review_evidence_record_size_of = 256

let review_evidence_record_storage_bytes record =
  review_evidence_record_size_of
  + String.length record.evidence_delivery_id
  + String.length (json_to_string record.evidence_correlation)
  + String.length (json_to_string record.evidence_decision)
  + String.length record.evidence_action
  + Option.value ~default:0
      (Option.map String.length record.evidence_rationale)

let review_evidence_record_render record ~budgeting =
  T.render_review_evidence ~budgeting
    ~correlation_json:(json_to_string record.evidence_correlation)
    ~decision_json:(json_to_string record.evidence_decision)
    ~action:record.evidence_action ~rationale:record.evidence_rationale

type review_retention =
  | Retention_fixed
  | Retention_elastic of {
      mutable retained_bytes : int;
      max_entry_tokens : int;
    }

let review_retention_default () = Retention_fixed

type guardian_review_evidence_state = {
  mutable state_reviews : review_evidence_record list; (* oldest first *)
  state_retention : review_retention;
  mutable state_trusted_skill_turn_id : string option;
  mutable state_trusted_skill_paths : string list; (* BTreeSet, sorted *)
}

type guardian_review_evidence = {
  evidence_state : guardian_review_evidence_state;
  evidence_changes : S.guardian_evidence_changes;
}

let guardian_review_evidence_default () =
  {
    evidence_state =
      {
        state_reviews = [];
        state_retention = review_retention_default ();
        state_trusted_skill_turn_id = None;
        state_trusted_skill_paths = [];
      };
    evidence_changes = S.guardian_evidence_changes_create ();
  }

(* Retention selected once from the async classifier budget:
   PreviousReviews section entry cap. *)
let guardian_review_evidence_new budget =
  let evidence = guardian_review_evidence_default () in
  match budget with
  | None -> evidence
  | Some budget ->
      let limits = C.section_limits budget C.Previous_reviews_section in
      {
        evidence with
        evidence_state =
          {
            evidence.evidence_state with
            state_retention =
              Retention_elastic
                {
                  retained_bytes = 0;
                  max_entry_tokens = C.max_section_entry_tokens limits;
                };
          };
      }

(* History snapshot projection: retained context answers are
   rendered by the host (render_verified_answers) into fragments +
   completeness; absent context is empty + complete. *)
type history_snapshot = {
  history_retained_answers : (string list * bool) option;
  history_user_message_revision : int;
}

let guardian_review_evidence_user_input_snapshot _evidence history =
  match history.history_retained_answers with
  | Some (fragments, complete) ->
      {
        snapshot_fragments = fragments;
        snapshot_authorization_version =
          {
            Codex_guardian_session.root_runtime_id = None;
            user_message_revision = history.history_user_message_revision;
            retained_context_complete = complete;
          };
      }
  | None ->
      {
        snapshot_fragments = [];
        snapshot_authorization_version =
          {
            Codex_guardian_session.root_runtime_id = None;
            user_message_revision = history.history_user_message_revision;
            retained_context_complete = true;
          };
      }

let guardian_review_evidence_authorization_version evidence history =
  (guardian_review_evidence_user_input_snapshot evidence history)
    .snapshot_authorization_version

let guardian_review_evidence_record_trusted_skill evidence ~turn_id ~path =
  if turn_id = "" then ()
  else begin
    let state = evidence.evidence_state in
    let changed_turn = state.state_trusted_skill_turn_id <> Some turn_id in
    if changed_turn then begin
      state.state_trusted_skill_turn_id <- Some turn_id;
      state.state_trusted_skill_paths <- []
    end;
    let total_bytes =
      List.fold_left
        (fun acc p -> acc + String.length p)
        0 state.state_trusted_skill_paths
    in
    if
      List.mem path state.state_trusted_skill_paths
      || List.length state.state_trusted_skill_paths >= max_trusted_skills
      || total_bytes + String.length path > max_trusted_skill_paths_bytes
    then begin
      if changed_turn then
        S.guardian_evidence_changes_notify evidence.evidence_changes
    end
    else begin
      state.state_trusted_skill_paths <-
        List.sort String.compare (path :: state.state_trusted_skill_paths);
      S.guardian_evidence_changes_notify evidence.evidence_changes
    end
  end

let guardian_review_evidence_trusted_skill_paths evidence ~turn_id =
  let state = evidence.evidence_state in
  if state.state_trusted_skill_turn_id <> Some turn_id then []
  else state.state_trusted_skill_paths

(* Records a genuine allow/deny assessment.  Elastic retention
   renders outside the lock, drops over-bound records before
   storing, inserts by completed_at_ms (partition_point: after
   equal timestamps), then evicts oversized entries first while
   over the byte bound.  Fixed retention keeps the latest
   MAX_PREVIOUS_REVIEWS, popping one front entry per insert. *)
let guardian_review_evidence_record evidence ~assessment ~action
    ~authorization_version ~review_context_revision ~root_versions
    ~next_delivery_id =
  match assessment.event_completed_at_ms with
  | None -> ()
  | Some completed_at_ms ->
      let root_authorization_version, root_review_context_revision =
        match root_versions with
        | Some (version, revision) -> (Some version, Some revision)
        | None -> (None, None)
      in
      let record =
        {
          evidence_delivery_id = next_delivery_id "guardian_review";
          evidence_authorization_version = authorization_version;
          evidence_review_context_revision = review_context_revision;
          evidence_root_authorization_version = root_authorization_version;
          evidence_root_review_context_revision =
            root_review_context_revision;
          evidence_completed_at_ms = completed_at_ms;
          evidence_fits_entry_limit = true;
          evidence_correlation =
            J.JObject
              [
                ("review_id", J.JString assessment.event_id);
                ("turn_id", J.JString assessment.event_turn_id);
                ( "target_item_id",
                  json_opt_string assessment.event_target_item_id );
                ( "completed_at_ms",
                  J.JNumber (string_of_int completed_at_ms) );
              ];
          evidence_decision =
            J.JObject
              [
                ( "status",
                  J.JString
                    (G.guardian_assessment_status_to_string
                       assessment.event_status) );
                ( "risk_level",
                  match assessment.event_risk_level with
                  | None -> J.JNull
                  | Some risk ->
                      J.JString (G.guardian_risk_level_to_string risk) );
                ( "user_authorization",
                  match assessment.event_user_authorization with
                  | None -> J.JNull
                  | Some authorization ->
                      J.JString
                        (G.guardian_user_authorization_to_string
                           authorization) );
              ];
          evidence_action = action;
          evidence_rationale = assessment.event_rationale;
        }
      in
      let state = evidence.evidence_state in
      let accepted =
        match state.state_retention with
        | Retention_fixed -> true
        | Retention_elastic { max_entry_tokens; _ } ->
            if review_evidence_record_storage_bytes record
               > max_review_evidence_bytes
            then false
            else begin
              let entry =
                review_evidence_record_render record
                  ~budgeting:T.Budgeting_elastic
              in
              record.evidence_fits_entry_limit <-
                T.review_fragment_fits ~body:entry.T.body
                  ~max_tokens:max_entry_tokens;
              true
            end
      in
      if accepted then begin
        let rec insert = function
          | [] -> [ record ]
          | (head :: rest) as reviews ->
              if head.evidence_completed_at_ms <= completed_at_ms then
                head :: insert rest
              else record :: reviews
        in
        state.state_reviews <- insert state.state_reviews;
        match state.state_retention with
        | Retention_fixed ->
            if List.length state.state_reviews > max_previous_reviews then
              state.state_reviews <-
                (match state.state_reviews with
                 | _ :: rest -> rest
                 | [] -> [])
        | Retention_elastic retention ->
            retention.retained_bytes <-
              retention.retained_bytes
              + review_evidence_record_storage_bytes record;
            let rec evict () =
              if retention.retained_bytes > max_review_evidence_bytes then
                let index =
                  let rec find i = function
                    | [] -> 0
                    | r :: _ when not r.evidence_fits_entry_limit -> i
                    | _ :: rest -> find (i + 1) rest
                  in
                  find 0 state.state_reviews
                in
                let rec remove_at i = function
                  | [] -> []
                  | r :: rest when i = 0 ->
                      retention.retained_bytes <-
                        retention.retained_bytes
                        - review_evidence_record_storage_bytes r;
                      rest
                  | r :: rest -> r :: remove_at (i - 1) rest
                in
                state.state_reviews <- remove_at index state.state_reviews;
                evict ()
            in
            evict ()
      end

let guardian_review_evidence_snapshot evidence =
  evidence.evidence_state.state_reviews
