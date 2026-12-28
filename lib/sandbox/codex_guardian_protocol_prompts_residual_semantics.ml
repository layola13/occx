(* Completeness deepening round 43 (sandbox): guardian protocol /
   prompts / otel residual cluster (2026-12-25).

   Census at 8ec96f8a vs upstream 52baeae: remaining plan-only 0
   (round 4, re-verified; platform arms stay labelled unverified,
   never fake-green).  Rounds 22-42 deepened every guardian
   production surface (guardian-context, ext/guardian-reviewer,
   ext/guardian-v2, ext/guardian-v3, core/src/guardian,
   core/src/context/guardian_*, guardian_review.rs, config/policy/
   evidence/checkpoint); round 42 left absent-by-name guardian 2
   (review_session *_for_test helpers) + guardian-context 1
   (preparation/transcript/window pool_mut).  This module deepens
   those three plus the guardian-adjacent files earlier rounds
   named only through injected callbacks / opaque projections,
   63 bodies semantic 1:1 under upstream names, factored serde
   stages counted where upstream derives them:
   protocol/src/approvals.rs 21 (GuardianRiskLevel /
   GuardianUserAuthorization / GuardianAssessmentOutcome /
   GuardianAssessmentStatus / GuardianAssessmentDecisionSource /
   GuardianCommandSource / NetworkApprovalProtocol serde pairs,
   GuardianReviewReason serde pair + IntoStaticStr,
   GuardianAssessmentAction tagged serde pair,
   GuardianAssessmentEvent serde pair with skip/default/
   skip_serializing_if field order), protocol/src/protocol.rs 15
   (EventMsg::guardian_command_start, Op::ApproveGuardianDenied-
   Action Debug + kind spelling, EventMsg GuardianWarning /
   GuardianAssessment variant spellings, GuardianResponse-
   Attribution serde pair, GuardianRetentionPolicy serde pair,
   ThreadSource as_str/Display/FromStr/TryFrom/From, Internal-
   SessionSource serde pair + Display),
   protocol/src/openai_models/{guardian,guardian_v2}.rs +
   guardian_transcript.rs 14 (GuardianUnscoredAction serde pair,
   GuardianModelPolicy serde pair over the verified
   Codex_guardian_session algebra, AsyncClassifierMode serde pair
   + Default, GuardianV2ModelConfig serde pair,
   GuardianV2TranscriptModelConfig serde pair, TranscriptFormat
   serde pair + Default), prompts guardian_instructions.rs
   classifier fragment 6 (GuardianClassifierInstructions new /
   role / content_kind / markers / type_markers / body),
   prompts model_messages/guardian.rs 2 (ResolvedAutoReview-
   Messages::new, classifier_instructions) plus the
   AutoReviewMessages serde pair it resolves from,
   otel metrics/names.rs 6 guardian metric constants,
   guardian-context window pool_mut 1, core review_session
   cfg(test) helpers 2 (committed_fork_rollout_items_for_test,
   send_trunk_event_raw_for_test).  Production deviation fixed in
   codex_guardian_reviewer_prompt_shadow_semantics.ml:
   GuardianPolicyInstructions::body trims with Rust str::trim /
   trim_end (Unicode White_Space) but the round-24 transcription
   used OCaml String.trim and an ASCII-only trim_end, so a policy
   template / tenant config / extra policy padded with e.g.
   U+3000 or U+000B kept that padding upstream strips; it now
   delegates to the verified rust_trim / rust_trim_end here.
   Host effects (bundled include_str! template texts, the
   RequestPermissionProfile / ModelInvocationContext payloads,
   session state lock + snapshot + send_event_raw, EntryPool
   storage) enter as injected fields/callbacks invoked in
   upstream order; serde field order, defaults, skip rules,
   aliases, other-variant fallbacks, placeholder substitution,
   truncation and fallback resolution execute for real.
   truncate_text and TRANSCRIPT_JSON_INSTRUCTIONS are reused
   from Codex_guardian_transcript, GuardianModelPolicy algebra
   from Codex_guardian_session, JSON projection + rust_trim from
   Codex_guardian_policy_evidence_checkpoint_semantics; none
   re-derived.  No platform arms; platform_verified = false.
   Approximations: serde_json Value is the ordered-assoc
   projection of round 42 (duplicate keys: first wins on lookup,
   where serde derive rejects duplicates for struct fields;
   unknown fields ignored as upstream without deny_unknown_fields);
   CodexCachedStr / ReasoningEffort / path strings are plain
   strings; OCaml int stands in for i64/u16/usize with the u16 /
   usize range checks serde performs; Debug quoting of strings
   follows Rust {:?} for the common escapes.  ococ overlap
   registered only: no ococ guardian protocol/prompts code. *)

let platform_verified = false
let deepened_count = 63

module P = Codex_guardian_policy_evidence_checkpoint_semantics
module S = Codex_guardian_session
module T = Codex_guardian_transcript

type json = P.json_value

let json_string s = P.Json_string s
let json_int i = P.Json_int i
let json_bool b = P.Json_bool b
let json_null = P.Json_null
let json_array xs = P.Json_array xs
let json_object xs = P.Json_object xs
let json_render = P.json_render

(* ---- Rust str::trim / trim_end (Unicode White_Space) ---- *)

let rust_trim = P.rust_trim

let rust_trim_end s =
  let chars = P.utf8_decode s in
  let rec drop_back = function
    | [] -> []
    | [ (cp, _, _) ] when P.is_rust_whitespace cp -> []
    | x :: rest -> (
        match drop_back rest with
        | [] ->
            let cp, _, _ = x in
            if P.is_rust_whitespace cp then [] else [ x ]
        | kept -> x :: kept)
  in
  match drop_back chars with
  | [] -> ""
  | kept ->
      let _, last_off, last_len = List.hd (List.rev kept) in
      String.sub s 0 (last_off + last_len)

let starts_with ~prefix s =
  String.length s >= String.length prefix
  && String.sub s 0 (String.length prefix) = prefix

let ends_with ~suffix s =
  String.length s >= String.length suffix
  && String.sub s (String.length s - String.length suffix)
       (String.length suffix)
     = suffix

let contains_sub ~pattern s =
  let plen = String.length pattern and slen = String.length s in
  let rec go i =
    i + plen <= slen && (String.sub s i plen = pattern || go (i + 1))
  in
  plen = 0 || go 0

let replace_all ~pattern ~with_ text =
  let plen = String.length pattern in
  if plen = 0 then text
  else
    let buf = Buffer.create (String.length text) in
    let rec go i =
      if i + plen <= String.length text
         && String.sub text i plen = pattern
      then begin
        Buffer.add_string buf with_;
        go (i + plen)
      end
      else if i < String.length text then begin
        Buffer.add_char buf text.[i];
        go (i + 1)
      end
    in
    go 0;
    Buffer.contents buf

(* ---- serde field access over the ordered-assoc projection ---- *)

let field obj key = P.json_get obj key

let req_string obj key =
  match field obj key with Some (P.Json_string s) -> Ok s | _ -> Error key

let opt_string obj key =
  match field obj key with
  | None | Some P.Json_null -> Ok None
  | Some (P.Json_string s) -> Ok (Some s)
  | Some _ -> Error key

let req_int obj key =
  match field obj key with Some (P.Json_int i) -> Ok i | _ -> Error key

let opt_int obj key =
  match field obj key with
  | None | Some P.Json_null -> Ok None
  | Some (P.Json_int i) -> Ok (Some i)
  | Some _ -> Error key

let opt_u16 obj key =
  match opt_int obj key with
  | Ok (Some i) when i < 0 || i > 65535 -> Error key
  | other -> other

let opt_usize obj key =
  match opt_int obj key with
  | Ok (Some i) when i < 0 -> Error key
  | other -> other

let opt_bool obj key =
  match field obj key with
  | None | Some P.Json_null -> Ok None
  | Some (P.Json_bool b) -> Ok (Some b)
  | Some _ -> Error key

let req_string_list obj key =
  match field obj key with
  | Some (P.Json_array xs) ->
      let rec go acc = function
        | [] -> Ok (List.rev acc)
        | P.Json_string s :: rest -> go (s :: acc) rest
        | _ :: _ -> Error key
      in
      go [] xs
  | _ -> Error key

let opt_string_list obj key =
  match field obj key with
  | None | Some P.Json_null -> Ok None
  | Some _ -> (
      match req_string_list obj key with
      | Ok xs -> Ok (Some xs)
      | Error e -> Error e)

let ( let* ) = Result.bind

let opt_json = function None -> json_null | Some v -> v
let opt_string_json = function None -> json_null | Some s -> json_string s
let opt_int_json = function None -> json_null | Some i -> json_int i
let opt_bool_json = function None -> json_null | Some b -> json_bool b

(* skip_serializing_if = "Option::is_none" field, in declaration order *)
let skip_none key render = function
  | None -> []
  | Some v -> [ (key, render v) ]

(* ---- protocol/src/approvals.rs guardian enums ---- *)

type guardian_risk_level = Risk_low | Risk_medium | Risk_high | Risk_critical

let guardian_risk_level_to_serde = function
  | Risk_low -> "low"
  | Risk_medium -> "medium"
  | Risk_high -> "high"
  | Risk_critical -> "critical"

let guardian_risk_level_of_serde = function
  | "low" -> Ok Risk_low
  | "medium" -> Ok Risk_medium
  | "high" -> Ok Risk_high
  | "critical" -> Ok Risk_critical
  | other -> Error other

type guardian_user_authorization =
  | Auth_unknown
  | Auth_low
  | Auth_medium
  | Auth_high

let guardian_user_authorization_to_serde = function
  | Auth_unknown -> "unknown"
  | Auth_low -> "low"
  | Auth_medium -> "medium"
  | Auth_high -> "high"

let guardian_user_authorization_of_serde = function
  | "unknown" -> Ok Auth_unknown
  | "low" -> Ok Auth_low
  | "medium" -> Ok Auth_medium
  | "high" -> Ok Auth_high
  | other -> Error other

type guardian_assessment_outcome = Outcome_allow | Outcome_deny

let guardian_assessment_outcome_to_serde = function
  | Outcome_allow -> "allow"
  | Outcome_deny -> "deny"

let guardian_assessment_outcome_of_serde = function
  | "allow" -> Ok Outcome_allow
  | "deny" -> Ok Outcome_deny
  | other -> Error other

type guardian_assessment_status =
  | Status_in_progress
  | Status_approved
  | Status_denied
  | Status_timed_out
  | Status_aborted

let guardian_assessment_status_to_serde = function
  | Status_in_progress -> "in_progress"
  | Status_approved -> "approved"
  | Status_denied -> "denied"
  | Status_timed_out -> "timed_out"
  | Status_aborted -> "aborted"

let guardian_assessment_status_of_serde = function
  | "in_progress" -> Ok Status_in_progress
  | "approved" -> Ok Status_approved
  | "denied" -> Ok Status_denied
  | "timed_out" -> Ok Status_timed_out
  | "aborted" -> Ok Status_aborted
  | other -> Error other

type guardian_assessment_decision_source = Decision_source_agent

let guardian_assessment_decision_source_to_serde = function
  | Decision_source_agent -> "agent"

let guardian_assessment_decision_source_of_serde = function
  | "agent" -> Ok Decision_source_agent
  | other -> Error other

type guardian_command_source = Command_shell | Command_unified_exec

let guardian_command_source_to_serde = function
  | Command_shell -> "shell"
  | Command_unified_exec -> "unified_exec"

let guardian_command_source_of_serde = function
  | "shell" -> Ok Command_shell
  | "unified_exec" -> Ok Command_unified_exec
  | other -> Error other

type network_approval_protocol =
  | Net_http
  | Net_https
  | Net_socks5_tcp
  | Net_socks5_udp

let network_approval_protocol_to_serde = function
  | Net_http -> "http"
  | Net_https -> "https"
  | Net_socks5_tcp -> "socks5_tcp"
  | Net_socks5_udp -> "socks5_udp"

(* Https carries aliases https_connect / http-connect on read. *)
let network_approval_protocol_of_serde = function
  | "http" -> Ok Net_http
  | "https" | "https_connect" | "http-connect" -> Ok Net_https
  | "socks5_tcp" -> Ok Net_socks5_tcp
  | "socks5_udp" -> Ok Net_socks5_udp
  | other -> Error other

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

let guardian_review_reason_to_serde = function
  | Reason_policy -> "policy"
  | Reason_fresh_required -> "fresh_required"
  | Reason_missing_score -> "missing_score"
  | Reason_stale_score -> "stale_score"
  | Reason_invalid_score -> "invalid_score"
  | Reason_incompatible_compaction -> "incompatible_compaction"
  | Reason_elevated_risk -> "elevated_risk"
  | Reason_scoring_failure -> "scoring_failure"
  | Reason_authorization_changed -> "authorization_changed"
  | Reason_unknown -> "unknown"

(* strum IntoStaticStr, serialize_all = snake_case *)
let guardian_review_reason_into_static_str = guardian_review_reason_to_serde

let guardian_review_reason_of_serde = function
  | "policy" -> Reason_policy
  | "fresh_required" -> Reason_fresh_required
  | "missing_score" -> Reason_missing_score
  | "stale_score" -> Reason_stale_score
  | "invalid_score" -> Reason_invalid_score
  | "incompatible_compaction" -> Reason_incompatible_compaction
  | "elevated_risk" -> Reason_elevated_risk
  | "scoring_failure" -> Reason_scoring_failure
  | "authorization_changed" -> Reason_authorization_changed
  | _ -> Reason_unknown

(* ---- GuardianAssessmentAction: serde(tag = "type", snake_case) ---- *)

type guardian_assessment_action =
  | Action_command of {
      source : guardian_command_source;
      command : string;
      cwd : string;
    }
  | Action_execve of {
      source : guardian_command_source;
      program : string;
      argv : string list;
      cwd : string;
    }
  | Action_write_stdin of {
      approval_id : string;
      process_id : string;
      stdin : string;
      cwd : string;
    }
  | Action_apply_patch of { cwd : string; files : string list }
  | Action_network_access of {
      target : string;
      host : string;
      protocol : network_approval_protocol;
      port : int;
    }
  | Action_mcp_tool_call of {
      server : string;
      tool_name : string;
      connector_id : string option;
      connector_name : string option;
      tool_title : string option;
    }
  | Action_request_permissions of {
      reason : string option;
      permissions : json; (* RequestPermissionProfile, opaque *)
    }

let guardian_assessment_action_to_json = function
  | Action_command { source; command; cwd } ->
      json_object
        [ ("type", json_string "command");
          ("source", json_string (guardian_command_source_to_serde source));
          ("command", json_string command); ("cwd", json_string cwd) ]
  | Action_execve { source; program; argv; cwd } ->
      json_object
        [ ("type", json_string "execve");
          ("source", json_string (guardian_command_source_to_serde source));
          ("program", json_string program);
          ("argv", json_array (List.map json_string argv));
          ("cwd", json_string cwd) ]
  | Action_write_stdin { approval_id; process_id; stdin; cwd } ->
      json_object
        [ ("type", json_string "write_stdin");
          ("approval_id", json_string approval_id);
          ("process_id", json_string process_id);
          ("stdin", json_string stdin); ("cwd", json_string cwd) ]
  | Action_apply_patch { cwd; files } ->
      json_object
        [ ("type", json_string "apply_patch"); ("cwd", json_string cwd);
          ("files", json_array (List.map json_string files)) ]
  | Action_network_access { target; host; protocol; port } ->
      json_object
        [ ("type", json_string "network_access");
          ("target", json_string target); ("host", json_string host);
          ( "protocol",
            json_string (network_approval_protocol_to_serde protocol) );
          ("port", json_int port) ]
  | Action_mcp_tool_call
      { server; tool_name; connector_id; connector_name; tool_title } ->
      json_object
        [ ("type", json_string "mcp_tool_call");
          ("server", json_string server); ("tool_name", json_string tool_name);
          ("connector_id", opt_string_json connector_id);
          ("connector_name", opt_string_json connector_name);
          ("tool_title", opt_string_json tool_title) ]
  | Action_request_permissions { reason; permissions } ->
      json_object
        [ ("type", json_string "request_permissions");
          ("reason", opt_string_json reason); ("permissions", permissions) ]

let guardian_assessment_action_of_json obj =
  match field obj "type" with
  | Some (P.Json_string "command") ->
      let* source_s = req_string obj "source" in
      let* source = guardian_command_source_of_serde source_s in
      let* command = req_string obj "command" in
      let* cwd = req_string obj "cwd" in
      Ok (Action_command { source; command; cwd })
  | Some (P.Json_string "execve") ->
      let* source_s = req_string obj "source" in
      let* source = guardian_command_source_of_serde source_s in
      let* program = req_string obj "program" in
      let* argv = req_string_list obj "argv" in
      let* cwd = req_string obj "cwd" in
      Ok (Action_execve { source; program; argv; cwd })
  | Some (P.Json_string "write_stdin") ->
      let* approval_id = req_string obj "approval_id" in
      let* process_id = req_string obj "process_id" in
      let* stdin = req_string obj "stdin" in
      let* cwd = req_string obj "cwd" in
      Ok (Action_write_stdin { approval_id; process_id; stdin; cwd })
  | Some (P.Json_string "apply_patch") ->
      let* cwd = req_string obj "cwd" in
      let* files = req_string_list obj "files" in
      Ok (Action_apply_patch { cwd; files })
  | Some (P.Json_string "network_access") ->
      let* target = req_string obj "target" in
      let* host = req_string obj "host" in
      let* protocol_s = req_string obj "protocol" in
      let* protocol = network_approval_protocol_of_serde protocol_s in
      let* port = req_int obj "port" in
      if port < 0 || port > 65535 then Error "port"
      else Ok (Action_network_access { target; host; protocol; port })
  | Some (P.Json_string "mcp_tool_call") ->
      let* server = req_string obj "server" in
      let* tool_name = req_string obj "tool_name" in
      let* connector_id = opt_string obj "connector_id" in
      let* connector_name = opt_string obj "connector_name" in
      let* tool_title = opt_string obj "tool_title" in
      Ok
        (Action_mcp_tool_call
           { server; tool_name; connector_id; connector_name; tool_title })
  | Some (P.Json_string "request_permissions") ->
      let* reason = opt_string obj "reason" in
      (match field obj "permissions" with
       | Some permissions ->
           Ok (Action_request_permissions { reason; permissions })
       | None -> Error "permissions")
  | Some (P.Json_string other) -> Error other
  | _ -> Error "type"

(* ---- GuardianAssessmentEvent ---- *)

type guardian_assessment_event = {
  event_review_reason : guardian_review_reason option;
  event_model_context : json option; (* serde(skip): never on the wire *)
  event_id : string;
  event_target_item_id : string option;
  event_plugin_id : string option;
  event_script_path : string option;
  event_turn_id : string;
  event_started_at_ms : int;
  event_completed_at_ms : int option;
  event_status : guardian_assessment_status;
  event_risk_level : guardian_risk_level option;
  event_user_authorization : guardian_user_authorization option;
  event_rationale : string option;
  event_decision_source : guardian_assessment_decision_source option;
  event_action : guardian_assessment_action;
}

let guardian_assessment_event_to_json e =
  json_object
    (skip_none "review_reason"
       (fun r -> json_string (guardian_review_reason_to_serde r))
       e.event_review_reason
    @ [ ("id", json_string e.event_id) ]
    @ skip_none "target_item_id" json_string e.event_target_item_id
    @ skip_none "plugin_id" json_string e.event_plugin_id
    @ skip_none "script_path" json_string e.event_script_path
    @ [ ("turn_id", json_string e.event_turn_id);
        ("started_at_ms", json_int e.event_started_at_ms) ]
    @ skip_none "completed_at_ms" json_int e.event_completed_at_ms
    @ [ ( "status",
          json_string (guardian_assessment_status_to_serde e.event_status) )
      ]
    @ skip_none "risk_level"
        (fun r -> json_string (guardian_risk_level_to_serde r))
        e.event_risk_level
    @ skip_none "user_authorization"
        (fun a -> json_string (guardian_user_authorization_to_serde a))
        e.event_user_authorization
    @ skip_none "rationale" json_string e.event_rationale
    @ skip_none "decision_source"
        (fun d ->
          json_string (guardian_assessment_decision_source_to_serde d))
        e.event_decision_source
    @ [ ("action", guardian_assessment_action_to_json e.event_action) ])

let guardian_assessment_event_of_json obj =
  let* review_reason_s = opt_string obj "review_reason" in
  let* id = req_string obj "id" in
  let* target_item_id = opt_string obj "target_item_id" in
  let* plugin_id = opt_string obj "plugin_id" in
  let* script_path = opt_string obj "script_path" in
  let* turn_id =
    match opt_string obj "turn_id" with
    | Ok (Some s) -> Ok s
    | Ok None -> Ok ""
    | Error e -> Error e
  in
  let* started_at_ms =
    match opt_int obj "started_at_ms" with
    | Ok (Some i) -> Ok i
    | Ok None -> Ok 0
    | Error e -> Error e
  in
  let* completed_at_ms = opt_int obj "completed_at_ms" in
  let* status_s = req_string obj "status" in
  let* status = guardian_assessment_status_of_serde status_s in
  let* risk_s = opt_string obj "risk_level" in
  let* risk_level =
    match risk_s with
    | None -> Ok None
    | Some s ->
        Result.map Option.some (guardian_risk_level_of_serde s)
  in
  let* auth_s = opt_string obj "user_authorization" in
  let* user_authorization =
    match auth_s with
    | None -> Ok None
    | Some s ->
        Result.map Option.some (guardian_user_authorization_of_serde s)
  in
  let* rationale = opt_string obj "rationale" in
  let* decision_s = opt_string obj "decision_source" in
  let* decision_source =
    match decision_s with
    | None -> Ok None
    | Some s ->
        Result.map Option.some
          (guardian_assessment_decision_source_of_serde s)
  in
  let* action =
    match field obj "action" with
    | Some a -> guardian_assessment_action_of_json a
    | None -> Error "action"
  in
  Ok
    { event_review_reason =
        Option.map guardian_review_reason_of_serde review_reason_s;
      event_model_context = None;
      event_id = id;
      event_target_item_id = target_item_id;
      event_plugin_id = plugin_id;
      event_script_path = script_path;
      event_turn_id = turn_id;
      event_started_at_ms = started_at_ms;
      event_completed_at_ms = completed_at_ms;
      event_status = status;
      event_risk_level = risk_level;
      event_user_authorization = user_authorization;
      event_rationale = rationale;
      event_decision_source = decision_source;
      event_action = action }

(* A review with this prefix requests more access for an existing
   command (approvals.rs SANDBOX_RETRY_APPROVAL_PREFIX). *)
let sandbox_retry_approval_prefix = "sandbox-retry:"

(* ---- protocol/src/protocol.rs guardian arms ---- *)

type event_msg_guardian =
  | Event_guardian_warning of string (* WarningEvent message, opaque *)
  | Event_guardian_assessment of guardian_assessment_event
  | Event_other

(* EventMsg variant spellings: serde(tag = "type",
   rename_all = "snake_case"). *)
let event_msg_guardian_variant = function
  | Event_guardian_warning _ -> Some "guardian_warning"
  | Event_guardian_assessment _ -> Some "guardian_assessment"
  | Event_other -> None

(* Returns the command item first exposed by a Guardian assessment:
   in-progress command/execve reviews only, and only with a target. *)
let guardian_command_start = function
  | Event_guardian_assessment assessment
    when assessment.event_status = Status_in_progress
         && (match assessment.event_action with
             | Action_command _ | Action_execve _ -> true
             | _ -> false) -> (
      match assessment.event_target_item_id with
      | Some target -> Some (target, assessment.event_started_at_ms)
      | None -> None)
  | _ -> None

(* Op::ApproveGuardianDeniedAction kind spelling + Debug shape:
   ApproveGuardianDeniedAction { review_id: {:?}, target_item_id:
   {:?}, turn_id: {:?}, status: {:?} } *)
let op_approve_guardian_denied_action_kind = "approve_guardian_denied_action"

let debug_string s =
  let buf = Buffer.create (String.length s + 2) in
  Buffer.add_char buf '"';
  String.iter
    (fun c ->
      match c with
      | '"' -> Buffer.add_string buf "\\\""
      | '\\' -> Buffer.add_string buf "\\\\"
      | '\n' -> Buffer.add_string buf "\\n"
      | '\r' -> Buffer.add_string buf "\\r"
      | '\t' -> Buffer.add_string buf "\\t"
      | c when Char.code c < 0x20 ->
          Buffer.add_string buf (Printf.sprintf "\\u{%x}" (Char.code c))
      | c -> Buffer.add_char buf c)
    s;
  Buffer.add_char buf '"';
  Buffer.contents buf

let debug_opt_string = function
  | None -> "None"
  | Some s -> "Some(" ^ debug_string s ^ ")"

let guardian_assessment_status_debug = function
  | Status_in_progress -> "InProgress"
  | Status_approved -> "Approved"
  | Status_denied -> "Denied"
  | Status_timed_out -> "TimedOut"
  | Status_aborted -> "Aborted"

let op_approve_guardian_denied_action_debug event =
  Printf.sprintf
    "ApproveGuardianDeniedAction { review_id: %s, target_item_id: %s, \
     turn_id: %s, status: %s }"
    (debug_string event.event_id)
    (debug_opt_string event.event_target_item_id)
    (debug_string event.event_turn_id)
    (guardian_assessment_status_debug event.event_status)

(* GuardianResponseAttribution: incomplete_error defaults false. *)
type guardian_response_attribution = {
  attribution_parent_turn_id : string;
  attribution_model : string;
  attribution_incomplete_error : bool;
}

let guardian_response_attribution_to_json a =
  json_object
    [ ("parent_turn_id", json_string a.attribution_parent_turn_id);
      ("model", json_string a.attribution_model);
      ("incomplete_error", json_bool a.attribution_incomplete_error) ]

let guardian_response_attribution_of_json obj =
  let* parent_turn_id = req_string obj "parent_turn_id" in
  let* model = req_string obj "model" in
  let* incomplete =
    match field obj "incomplete_error" with
    | None -> Ok false
    | Some (P.Json_bool b) -> Ok b
    | Some _ -> Error "incomplete_error"
  in
  Ok
    { attribution_parent_turn_id = parent_turn_id;
      attribution_model = model;
      attribution_incomplete_error = incomplete }

(* GuardianRetentionPolicy: both limits skip when absent. *)
type guardian_retention_policy = {
  retention_assistant_record_bytes : int option;
  retention_user_record_bytes : int option;
}

let guardian_retention_policy_to_json p =
  json_object
    (skip_none "assistant_record_bytes" json_int
       p.retention_assistant_record_bytes
    @ skip_none "user_record_bytes" json_int p.retention_user_record_bytes)

let guardian_retention_policy_of_json obj =
  let* assistant = opt_usize obj "assistant_record_bytes" in
  let* user = opt_usize obj "user_record_bytes" in
  Ok
    { retention_assistant_record_bytes = assistant;
      retention_user_record_bytes = user }

(* ThreadSource: serde try_from/into String; unknown spellings are
   Feature(other), never an error. *)
type thread_source =
  | Thread_user
  | Thread_subagent
  | Thread_guardian_review
  | Thread_feature of string
  | Thread_memory_consolidation

let thread_source_tui_side_chat = "tui_side_chat"

let thread_source_as_str = function
  | Thread_user -> "user"
  | Thread_subagent -> "subagent"
  | Thread_guardian_review -> "guardian_review"
  | Thread_feature feature -> feature
  | Thread_memory_consolidation -> "memory_consolidation"

let thread_source_display = thread_source_as_str
let thread_source_into_string = thread_source_as_str

let thread_source_from_str = function
  | "user" -> Thread_user
  | "subagent" -> Thread_subagent
  | "guardian_review" -> Thread_guardian_review
  | "memory_consolidation" -> Thread_memory_consolidation
  | other -> Thread_feature other

let thread_source_try_from_string = thread_source_from_str

(* InternalSessionSource: snake_case serde + Display agree. *)
type internal_session_source =
  | Internal_memory_consolidation
  | Internal_guardian

let internal_session_source_to_serde = function
  | Internal_memory_consolidation -> "memory_consolidation"
  | Internal_guardian -> "guardian"

let internal_session_source_display = internal_session_source_to_serde

let internal_session_source_of_serde = function
  | "memory_consolidation" -> Ok Internal_memory_consolidation
  | "guardian" -> Ok Internal_guardian
  | other -> Error other

(* ---- protocol openai_models/guardian.rs serde shapes ---- *)

let guardian_unscored_action_to_serde = function
  | S.Unscored_ignore -> "ignore"
  | S.Unscored_age_score -> "age_score"
  | S.Unscored_invalidate_score -> "invalidate_score"

(* Default and serde(other) are both InvalidateScore. *)
let guardian_unscored_action_default = S.Unscored_invalidate_score

let guardian_unscored_action_of_serde = function
  | "ignore" -> S.Unscored_ignore
  | "age_score" -> S.Unscored_age_score
  | _ -> S.Unscored_invalidate_score

(* GuardianModelPolicy: omitted scopes disabled and skipped on
   write; other_tools / unscored_action always written; unknown
   catalog keys ignored; unknown mode spellings are Unknown. *)
let guardian_model_policy_to_json (p : S.guardian_model_policy) =
  let mode key = function
    | None -> []
    | Some m -> [ (key, json_string (S.guardian_review_mode_serde m)) ]
  in
  json_object
    (mode "computer_use" p.S.computer_use @ mode "shell" p.S.shell
    @ mode "file_changes" p.S.file_changes @ mode "mcp" p.S.mcp
    @ mode "network" p.S.network @ mode "permissions" p.S.permissions
    @ [ ( "other_tools",
          json_string (S.guardian_review_mode_serde p.S.other_tools) );
        ( "unscored_action",
          json_string (guardian_unscored_action_to_serde p.S.unscored_action)
        ) ]
    @ skip_none "initial_cua_call" json_bool p.S.initial_cua_call
    @ skip_none "sandboxed_exec_commands" json_bool
        p.S.sandboxed_exec_commands)

let guardian_model_policy_of_json obj =
  let mode key =
    match opt_string obj key with
    | Ok None -> Ok None
    | Ok (Some s) -> Ok (Some (S.guardian_review_mode_of_serde s))
    | Error e -> Error e
  in
  let* computer_use = mode "computer_use" in
  let* shell = mode "shell" in
  let* file_changes = mode "file_changes" in
  let* mcp = mode "mcp" in
  let* network = mode "network" in
  let* permissions = mode "permissions" in
  let* other_tools =
    match opt_string obj "other_tools" with
    | Ok None -> Ok S.Review_disabled
    | Ok (Some s) -> Ok (S.guardian_review_mode_of_serde s)
    | Error e -> Error e
  in
  let* unscored_action =
    match opt_string obj "unscored_action" with
    | Ok None -> Ok guardian_unscored_action_default
    | Ok (Some s) -> Ok (guardian_unscored_action_of_serde s)
    | Error e -> Error e
  in
  let* initial_cua_call = opt_bool obj "initial_cua_call" in
  let* sandboxed_exec_commands = opt_bool obj "sandboxed_exec_commands" in
  Ok
    { S.computer_use;
      shell;
      file_changes;
      mcp;
      network;
      permissions;
      other_tools;
      unscored_action;
      initial_cua_call;
      sandboxed_exec_commands }

(* ---- protocol openai_models/guardian_v2.rs ---- *)

type async_classifier_mode = Classifier_snapshot | Classifier_conversation

let async_classifier_mode_default = Classifier_conversation

let async_classifier_mode_to_serde = function
  | Classifier_snapshot -> "snapshot"
  | Classifier_conversation -> "conversation"

let async_classifier_mode_of_serde = function
  | "snapshot" -> Ok Classifier_snapshot
  | "conversation" -> Ok Classifier_conversation
  | other -> Error other

type guardian_v2_transcript_model_config = {
  v2t_sources : string list option;
  v2t_include_images : bool option;
  v2t_max_message_entry_tokens : int option;
  v2t_max_tool_entry_tokens : int option;
  v2t_max_message_transcript_tokens : int option;
  v2t_max_tool_transcript_tokens : int option;
  v2t_max_recent_non_user_entries : int option;
}

let guardian_v2_transcript_model_config_default =
  { v2t_sources = None;
    v2t_include_images = None;
    v2t_max_message_entry_tokens = None;
    v2t_max_tool_entry_tokens = None;
    v2t_max_message_transcript_tokens = None;
    v2t_max_tool_transcript_tokens = None;
    v2t_max_recent_non_user_entries = None }

let guardian_v2_transcript_model_config_to_json c =
  json_object
    (skip_none "sources"
       (fun xs -> json_array (List.map json_string xs))
       c.v2t_sources
    @ skip_none "include_images" json_bool c.v2t_include_images
    @ skip_none "max_message_entry_tokens" json_int
        c.v2t_max_message_entry_tokens
    @ skip_none "max_tool_entry_tokens" json_int c.v2t_max_tool_entry_tokens
    @ skip_none "max_message_transcript_tokens" json_int
        c.v2t_max_message_transcript_tokens
    @ skip_none "max_tool_transcript_tokens" json_int
        c.v2t_max_tool_transcript_tokens
    @ skip_none "max_recent_non_user_entries" json_int
        c.v2t_max_recent_non_user_entries)

let guardian_v2_transcript_model_config_of_json obj =
  let* sources = opt_string_list obj "sources" in
  let* include_images = opt_bool obj "include_images" in
  let* max_message_entry_tokens = opt_usize obj "max_message_entry_tokens" in
  let* max_tool_entry_tokens = opt_usize obj "max_tool_entry_tokens" in
  let* max_message_transcript_tokens =
    opt_usize obj "max_message_transcript_tokens"
  in
  let* max_tool_transcript_tokens =
    opt_usize obj "max_tool_transcript_tokens"
  in
  let* max_recent_non_user_entries =
    opt_usize obj "max_recent_non_user_entries"
  in
  Ok
    { v2t_sources = sources;
      v2t_include_images = include_images;
      v2t_max_message_entry_tokens = max_message_entry_tokens;
      v2t_max_tool_entry_tokens = max_tool_entry_tokens;
      v2t_max_message_transcript_tokens = max_message_transcript_tokens;
      v2t_max_tool_transcript_tokens = max_tool_transcript_tokens;
      v2t_max_recent_non_user_entries = max_recent_non_user_entries }

type guardian_v2_model_config = {
  v2_async_classifier_mode : async_classifier_mode option;
  v2_async_classifier_conversation_token_limit : int option;
  v2_classifier_instructions : string option;
  v2_review_threshold_basis_points : int option;
  v2_max_tool_call_lag : int option;
  v2_reasoning_effort : string option;
  v2_transcript : guardian_v2_transcript_model_config option;
  v2_max_action_tokens : int option;
  v2_max_classifier_instruction_tokens : int option;
  v2_reuse_parent_compaction : bool option;
  v2_max_parent_compaction_tokens : int option;
}

let guardian_v2_model_config_default =
  { v2_async_classifier_mode = None;
    v2_async_classifier_conversation_token_limit = None;
    v2_classifier_instructions = None;
    v2_review_threshold_basis_points = None;
    v2_max_tool_call_lag = None;
    v2_reasoning_effort = None;
    v2_transcript = None;
    v2_max_action_tokens = None;
    v2_max_classifier_instruction_tokens = None;
    v2_reuse_parent_compaction = None;
    v2_max_parent_compaction_tokens = None }

let guardian_v2_model_config_to_json c =
  json_object
    (skip_none "async_classifier_mode"
       (fun m -> json_string (async_classifier_mode_to_serde m))
       c.v2_async_classifier_mode
    @ skip_none "async_classifier_conversation_token_limit" json_int
        c.v2_async_classifier_conversation_token_limit
    @ skip_none "classifier_instructions" json_string
        c.v2_classifier_instructions
    @ skip_none "review_threshold_basis_points" json_int
        c.v2_review_threshold_basis_points
    @ skip_none "max_tool_call_lag" json_int c.v2_max_tool_call_lag
    @ skip_none "reasoning_effort" json_string c.v2_reasoning_effort
    @ skip_none "transcript" guardian_v2_transcript_model_config_to_json
        c.v2_transcript
    @ skip_none "max_action_tokens" json_int c.v2_max_action_tokens
    @ skip_none "max_classifier_instruction_tokens" json_int
        c.v2_max_classifier_instruction_tokens
    @ skip_none "reuse_parent_compaction" json_bool
        c.v2_reuse_parent_compaction
    @ skip_none "max_parent_compaction_tokens" json_int
        c.v2_max_parent_compaction_tokens)

let guardian_v2_model_config_of_json obj =
  let* mode_s = opt_string obj "async_classifier_mode" in
  let* async_classifier_mode =
    match mode_s with
    | None -> Ok None
    | Some s -> Result.map Option.some (async_classifier_mode_of_serde s)
  in
  let* limit = opt_usize obj "async_classifier_conversation_token_limit" in
  let* classifier_instructions = opt_string obj "classifier_instructions" in
  let* threshold = opt_u16 obj "review_threshold_basis_points" in
  let* max_tool_call_lag = opt_usize obj "max_tool_call_lag" in
  let* reasoning_effort = opt_string obj "reasoning_effort" in
  let* transcript =
    match field obj "transcript" with
    | None | Some P.Json_null -> Ok None
    | Some t ->
        Result.map Option.some
          (guardian_v2_transcript_model_config_of_json t)
  in
  let* max_action_tokens = opt_usize obj "max_action_tokens" in
  let* max_classifier_instruction_tokens =
    opt_usize obj "max_classifier_instruction_tokens"
  in
  let* reuse_parent_compaction = opt_bool obj "reuse_parent_compaction" in
  let* max_parent_compaction_tokens =
    opt_usize obj "max_parent_compaction_tokens"
  in
  Ok
    { v2_async_classifier_mode = async_classifier_mode;
      v2_async_classifier_conversation_token_limit = limit;
      v2_classifier_instructions = classifier_instructions;
      v2_review_threshold_basis_points = threshold;
      v2_max_tool_call_lag = max_tool_call_lag;
      v2_reasoning_effort = reasoning_effort;
      v2_transcript = transcript;
      v2_max_action_tokens = max_action_tokens;
      v2_max_classifier_instruction_tokens =
        max_classifier_instruction_tokens;
      v2_reuse_parent_compaction = reuse_parent_compaction;
      v2_max_parent_compaction_tokens = max_parent_compaction_tokens }

(* ---- protocol guardian_transcript.rs TranscriptFormat ---- *)

type transcript_format = Format_line | Format_json

let transcript_format_default = Format_line

let transcript_format_to_serde = function
  | Format_line -> "line"
  | Format_json -> "json"

let transcript_format_of_serde = function
  | "line" -> Ok Format_line
  | "json" -> Ok Format_json
  | other -> Error other

(* ---- prompts guardian_instructions.rs classifier fragment ---- *)

let tenant_policy_config_placeholder = "{{ tenant_policy_config }}"
let extra_policy_placeholder = "{{ extra_policy }}"

type guardian_classifier_instructions = {
  classifier_transcript_format : transcript_format;
  classifier_instructions_text : string;
  classifier_policy : string;
  classifier_output_contract : string;
  classifier_max_tokens : int option;
}

let guardian_classifier_instructions_new ~transcript_format
    ~classifier_instructions ~policy ~output_contract ~max_tokens =
  { classifier_transcript_format = transcript_format;
    classifier_instructions_text = classifier_instructions;
    classifier_policy = policy;
    classifier_output_contract = output_contract;
    classifier_max_tokens = max_tokens }

let guardian_classifier_instructions_role _ = "developer"

let guardian_classifier_instructions_content_kind _ =
  "guardian.classifier_instructions"

let guardian_classifier_instructions_type_markers () = ("", "")
let guardian_classifier_instructions_markers _ = ("", "")

(* body(): placeholder substitution replaces every occurrence and
   leaves policy text literal; without a placeholder the policy is
   appended under "# Security Policy".  The output contract is
   appended unless the trim_end'ed text already ends with it (the
   check trims, the append does not).  The token cap truncates
   before the fixed JSON provenance instructions, which survive
   even the smallest cap. *)
let guardian_classifier_instructions_body c =
  let instructions =
    if
      contains_sub ~pattern:tenant_policy_config_placeholder
        c.classifier_instructions_text
    then
      replace_all ~pattern:tenant_policy_config_placeholder
        ~with_:c.classifier_policy c.classifier_instructions_text
    else
      c.classifier_instructions_text ^ "\n\n# Security Policy\n"
      ^ c.classifier_policy
  in
  let instructions =
    if ends_with ~suffix:c.classifier_output_contract (rust_trim_end instructions)
    then instructions
    else instructions ^ "\n\n" ^ c.classifier_output_contract
  in
  let instructions =
    match c.classifier_max_tokens with
    | Some max_tokens -> T.truncate_text instructions ~max_tokens
    | None -> instructions
  in
  match c.classifier_transcript_format with
  | Format_line -> instructions
  | Format_json ->
      instructions ^ "\n\n" ^ T.transcript_json_instructions

(* ---- prompts model_messages/guardian.rs ---- *)

let bundled_rejection_instructions =
  "The agent must not attempt to achieve the same outcome via workaround, \
   indirect execution, or policy circumvention. Proceed only with a \
   materially safer alternative, or if the user explicitly approves the \
   action after being informed of the risk. Otherwise, stop and request \
   user input."

let bundled_timeout_instructions =
  "The automatic permission approval review did not finish before its \
   deadline. Do not assume the action is unsafe based on the timeout \
   alone. You may retry once, or ask the user for guidance or explicit \
   approval."

(* AutoReviewMessages serde: deny_threshold / node_repl_policy are
   default + skip-none; the other four options are written as null
   when absent (missing reads as None for Option fields). *)
type auto_review_messages = {
  arm_deny_threshold_basis_points : int option;
  arm_policy : string option;
  arm_policy_template : string option;
  arm_node_repl_policy : string option;
  arm_rejection_instructions : string option;
  arm_timeout_instructions : string option;
}

let auto_review_messages_to_json m =
  json_object
    (skip_none "deny_threshold_basis_points" json_int
       m.arm_deny_threshold_basis_points
    @ [ ("policy", opt_string_json m.arm_policy);
        ("policy_template", opt_string_json m.arm_policy_template) ]
    @ skip_none "node_repl_policy" json_string m.arm_node_repl_policy
    @ [ ("rejection_instructions", opt_string_json m.arm_rejection_instructions);
        ("timeout_instructions", opt_string_json m.arm_timeout_instructions) ])

let auto_review_messages_of_json obj =
  let* deny_threshold_basis_points =
    opt_u16 obj "deny_threshold_basis_points"
  in
  let* policy = opt_string obj "policy" in
  let* policy_template = opt_string obj "policy_template" in
  let* node_repl_policy = opt_string obj "node_repl_policy" in
  let* rejection_instructions = opt_string obj "rejection_instructions" in
  let* timeout_instructions = opt_string obj "timeout_instructions" in
  Ok
    { arm_deny_threshold_basis_points = deny_threshold_basis_points;
      arm_policy = policy;
      arm_policy_template = policy_template;
      arm_node_repl_policy = node_repl_policy;
      arm_rejection_instructions = rejection_instructions;
      arm_timeout_instructions = timeout_instructions }

type resolved_auto_review_messages = {
  resolved_deny_threshold_basis_points : int option;
  resolved_policy : string;
  resolved_policy_template : string;
  resolved_node_repl_policy : string;
  resolved_rejection_instructions : string;
  resolved_timeout_instructions : string;
}

(* ResolvedAutoReviewMessages::new: catalog text wins per field,
   bundled include_str! text is the fallback (injected here). *)
let resolved_auto_review_messages_new ~bundled_policy
    ~bundled_policy_template ~bundled_node_repl_policy messages =
  let pick get bundled =
    match messages with
    | Some m -> Option.value (get m) ~default:bundled
    | None -> bundled
  in
  { resolved_deny_threshold_basis_points =
      (match messages with
       | Some m -> m.arm_deny_threshold_basis_points
       | None -> None);
    resolved_policy = pick (fun m -> m.arm_policy) bundled_policy;
    resolved_policy_template =
      pick (fun m -> m.arm_policy_template) bundled_policy_template;
    resolved_node_repl_policy =
      pick (fun m -> m.arm_node_repl_policy) bundled_node_repl_policy;
    resolved_rejection_instructions =
      pick (fun m -> m.arm_rejection_instructions)
        bundled_rejection_instructions;
    resolved_timeout_instructions =
      pick (fun m -> m.arm_timeout_instructions)
        bundled_timeout_instructions }

(* classifier_instructions: ModelMessages.guardian_v2 text wins,
   bundled classifier template is the fallback (injected). *)
let classifier_instructions ~bundled_classifier_instructions
    ~guardian_v2_messages =
  match guardian_v2_messages with
  | Some config ->
      Option.value config.v2_classifier_instructions
        ~default:bundled_classifier_instructions
  | None -> bundled_classifier_instructions

(* ---- otel metrics/names.rs guardian constants ---- *)

let guardian_review_count_metric = "codex.guardian.review"
let guardian_review_duration_metric = "codex.guardian.review.duration_ms"

let guardian_review_ttft_duration_metric =
  "codex.guardian.review.ttft.duration_ms"

let guardian_review_token_usage_metric = "codex.guardian.review.token_usage"
let guardian_review_truncation_metric = "codex.guardian.review.truncation"

let guardian_review_truncation_bytes_metric =
  "codex.guardian.review.truncation.bytes"

(* ---- guardian-context preparation/transcript/window pool_mut ---- *)

type transcript_entry_kind =
  | Entry_user
  | Entry_manual_approval
  | Entry_protected_message
  | Entry_message
  | Entry_tool

type 'pool transcript_window_pools = {
  pools_protected_messages : 'pool;
  pools_ordinary_messages : 'pool;
  pools_tools : 'pool;
}

(* pool / pool_mut share the dispatch; user entries were selected
   separately and are unreachable upstream. *)
let window_pool pools = function
  | Entry_protected_message -> pools.pools_protected_messages
  | Entry_message -> pools.pools_ordinary_messages
  | Entry_tool -> pools.pools_tools
  | Entry_user | Entry_manual_approval ->
      invalid_arg "user entries were selected separately"

let window_pool_mut pools kind update =
  match kind with
  | Entry_protected_message ->
      { pools with
        pools_protected_messages = update pools.pools_protected_messages }
  | Entry_message ->
      { pools with
        pools_ordinary_messages = update pools.pools_ordinary_messages }
  | Entry_tool -> { pools with pools_tools = update pools.pools_tools }
  | Entry_user | Entry_manual_approval ->
      invalid_arg "user entries were selected separately"

(* ---- core guardian review_session cfg(test) helpers ---- *)

type initial_history =
  | History_new
  | History_cleared
  | History_resumed of string list
  | History_forked of string list

(* committed_fork_rollout_items_for_test: lock, snapshot, and only
   a forked initial history yields its items (cloned). *)
let committed_fork_rollout_items_for_test ~snapshot =
  match snapshot with
  | None -> None
  | Some (History_forked items) -> Some items
  | Some (History_new | History_cleared | History_resumed _) -> None

(* send_trunk_event_raw_for_test: forwards to session.send_event_raw. *)
let send_trunk_event_raw_for_test ~send_event_raw event = send_event_raw event
