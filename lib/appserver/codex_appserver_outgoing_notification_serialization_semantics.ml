(* Completeness deepening round 22 (appserver line): typed
   server-notification serialization goldens from
   app-server/src/outgoing_message.rs (openai/codex 52baeae), the
   9 verify_*_serialization census entries plus
   server_request_response_from_result_decodes_typed_response that
   stayed Blocked on un-re-pinned goldens.

   Mirrored rules: a ServerNotification serializes as
   {method, params} with the strum method string; the transport
   envelope flattens that object and appends emittedAtMs only when
   present (skip_serializing_if none).  Account payloads keep
   explicit nulls for absent Option fields (loginId/error/
   onboardingEntrypoint, every RateLimitSnapshot slot, account
   reason), while ConfigWarning omits path/range when absent.
   PlanType::SelfServeBusinessProLite is snake_case on the wire
   (self_serve_business_prolite) even inside camelCase params;
   AuthMode::Chatgpt is "chatgpt"; reroute/verification reasons
   are camelCase.  response_from_result decodes the typed result
   object for the originating server request and preserves its
   request id.  Live writer queues stay pending per COVERAGE.md.
   ococ overlap registered only. *)

module J = Codex_json

let transcribed_modules =
  [ ("app-server/src/outgoing_message.rs", 2087) ]

let nil_uuid = "00000000-0000-0000-0000-000000000000"

type rate_limit_window = {
  used_percent : int;
  window_duration_mins : int option;
  resets_at : int option;
}

type rate_limit_snapshot = {
  limit_id : string option;
  limit_name : string option;
  normal_model_slug : string option;
  primary : rate_limit_window option;
  secondary : rate_limit_window option;
  credits : J.t option;
  individual_limit : J.t option;
  spend_control_reached : bool option;
  plan_type : string option; (* core PlanType variant name *)
  rate_limit_reached_type : string option;
}

(* PlanType wire names are snake_case, unlike the camelCase params
   that carry them. *)
let plan_type_to_wire = function
  | "SelfServeBusinessProLite" -> Some "self_serve_business_prolite"
  | "Free" -> Some "free"
  | "Go" -> Some "go"
  | "Plus" -> Some "plus"
  | "Pro" -> Some "pro"
  | "ProLite" -> Some "prolite"
  | "Team" -> Some "team"
  | "SelfServeBusinessUsageBased" ->
      Some "self_serve_business_usage_based"
  | "Business" -> Some "business"
  | "EnterpriseCbpUsageBased" -> Some "enterprise_cbp_usage_based"
  | "Enterprise" -> Some "enterprise"
  | "Edu" -> Some "edu"
  | "Unknown" -> Some "unknown"
  | _ -> None

let auth_mode_to_wire = function
  | "Chatgpt" -> Some "chatgpt"
  | "ApiKey" -> Some "apikey"
  | "AmazonBedrock" -> Some "amazonBedrock"
  | _ -> None

let opt_int = function None -> J.Null | Some n -> J.int n
let opt_bool = function None -> J.Null | Some b -> J.Bool b
let opt_json = function None -> J.Null | Some json -> json

let rate_limit_window_to_json w =
  J.Object
    [
      ("usedPercent", J.int w.used_percent);
      ("windowDurationMins", opt_int w.window_duration_mins);
      ("resetsAt", opt_int w.resets_at);
    ]

let opt_window = function
  | None -> J.Null
  | Some w -> rate_limit_window_to_json w

let rate_limit_snapshot_to_json s =
  J.Object
    [
      ("limitId", J.opt_string s.limit_id);
      ("limitName", J.opt_string s.limit_name);
      ("normalModelSlug", J.opt_string s.normal_model_slug);
      ("primary", opt_window s.primary);
      ("secondary", opt_window s.secondary);
      ("credits", opt_json s.credits);
      ("individualLimit", opt_json s.individual_limit);
      ("spendControlReached", opt_bool s.spend_control_reached);
      ( "planType",
        match s.plan_type with
        | None -> J.Null
        | Some variant -> (
            match plan_type_to_wire variant with
            | Some wire -> J.String wire
            | None -> J.Null) );
      ("rateLimitReachedType", J.opt_string s.rate_limit_reached_type);
    ]

type notification =
  | Account_login_completed of {
      login_id : string option;
      success : bool;
      error : string option;
      onboarding_entrypoint : string option;
    }
  | Account_rate_limits_updated of { rate_limits : rate_limit_snapshot }
  | Account_updated of {
      reason : string option;
      auth_mode : string option; (* core AuthMode variant name *)
      plan_type : string option;
    }
  | Config_warning of {
      summary : string;
      details : string option;
      path : string option;
      range : J.t option;
    }
  | Guardian_warning of { thread_id : string; message : string }
  | Model_rerouted of {
      thread_id : string;
      turn_id : string;
      from_model : string;
      to_model : string;
      reason : string; (* core ModelRerouteReason variant name *)
    }
  | Model_verification of {
      thread_id : string;
      turn_id : string;
      verifications : string list; (* core variant names *)
    }
  | Turn_moderation_metadata of {
      thread_id : string;
      turn_id : string;
      metadata : J.t;
    }

let method_of_notification = function
  | Account_login_completed _ -> "account/login/completed"
  | Account_rate_limits_updated _ -> "account/rateLimits/updated"
  | Account_updated _ -> "account/updated"
  | Config_warning _ -> "configWarning"
  | Guardian_warning _ -> "guardianWarning"
  | Model_rerouted _ -> "model/rerouted"
  | Model_verification _ -> "model/verification"
  | Turn_moderation_metadata _ -> "turn/moderationMetadata"

(* camelCase conversion for unit-variant wire names:
   HighRiskCyberActivity -> highRiskCyberActivity,
   TrustedAccessForCyber -> trustedAccessForCyber. *)
let camel_case_variant variant =
  if variant = "" then variant
  else
    let first = Char.lowercase_ascii variant.[0] in
    String.make 1 first ^ String.sub variant 1 (String.length variant - 1)

let params_of_notification = function
  | Account_login_completed { login_id; success; error; onboarding_entrypoint } ->
      J.Object
        [
          ("loginId", J.opt_string login_id);
          ("success", J.Bool success);
          ("error", J.opt_string error);
          ("onboardingEntrypoint", J.opt_string onboarding_entrypoint);
        ]
  | Account_rate_limits_updated { rate_limits } ->
      J.Object [ ("rateLimits", rate_limit_snapshot_to_json rate_limits) ]
  | Account_updated { reason; auth_mode; plan_type } ->
      let wire conv = function
        | None -> J.Null
        | Some variant -> (
            match conv variant with
            | Some w -> J.String w
            | None -> J.Null)
      in
      J.Object
        [
          ("authMode", wire auth_mode_to_wire auth_mode);
          ("planType", wire plan_type_to_wire plan_type);
          ("reason", J.opt_string reason);
        ]
  | Config_warning { summary; details; path; range } ->
      (* path/range are skip_serializing_if none; summary/details
         are always present (details may be null). *)
      J.Object
        ([ ("summary", J.String summary); ("details", J.opt_string details) ]
        @ (match path with None -> [] | Some p -> [ ("path", J.String p) ])
        @ match range with None -> [] | Some r -> [ ("range", r) ])
  | Guardian_warning { thread_id; message } ->
      J.Object
        [ ("threadId", J.String thread_id); ("message", J.String message) ]
  | Model_rerouted { thread_id; turn_id; from_model; to_model; reason } ->
      J.Object
        [
          ("threadId", J.String thread_id);
          ("turnId", J.String turn_id);
          ("fromModel", J.String from_model);
          ("toModel", J.String to_model);
          ("reason", J.String (camel_case_variant reason));
        ]
  | Model_verification { thread_id; turn_id; verifications } ->
      J.Object
        [
          ("threadId", J.String thread_id);
          ("turnId", J.String turn_id);
          ( "verifications",
            J.Array
              (List.map
                 (fun v -> J.String (camel_case_variant v))
                 verifications) );
        ]
  | Turn_moderation_metadata { thread_id; turn_id; metadata } ->
      J.Object
        [
          ("threadId", J.String thread_id);
          ("turnId", J.String turn_id);
          ("metadata", metadata);
        ]

let notification_to_json notification =
  J.Object
    [
      ("method", J.String (method_of_notification notification));
      ("params", params_of_notification notification);
    ]

(* Transport envelope: flattened {method, params} plus emittedAtMs
   only when populated. *)
let envelope_to_json ~emitted_at_ms notification =
  match notification_to_json notification with
  | J.Object fields ->
      J.Object
        (fields
        @ match emitted_at_ms with
          | None -> []
          | Some ms -> [ ("emittedAtMs", J.int ms) ])
  | other -> other

(* ---------- typed server-request response decoding ---------- *)

type request_id = Integer of int | String_id of string

type approval_decision =
  | Accept
  | Accept_for_session
  | Accept_with_execpolicy_amendment of J.t
  | Apply_network_policy_amendment of J.t
  | Decline
  | Cancel

let approval_decision_of_json json =
  match json with
  | J.String "accept" -> Some Accept
  | J.String "acceptForSession" -> Some Accept_for_session
  | J.String "decline" -> Some Decline
  | J.String "cancel" -> Some Cancel
  | J.Object fields -> (
      match List.assoc_opt "acceptWithExecpolicyAmendment" fields with
      | Some amendment -> Some (Accept_with_execpolicy_amendment amendment)
      | None -> (
          match List.assoc_opt "applyNetworkPolicyAmendment" fields with
          | Some amendment -> Some (Apply_network_policy_amendment amendment)
          | None -> None))
  | _ -> None

type server_response =
  | Command_execution_request_approval of {
      request_id : request_id;
      decision : approval_decision;
    }

(* response_from_result: decode the result object against the
   originating request kind; the request id is carried through
   unchanged, unknown decisions are a decode error. *)
let command_approval_response_from_result ~request_id result =
  match J.find "decision" result with
  | Some decision_json -> (
      match approval_decision_of_json decision_json with
      | Some decision ->
          Ok (Command_execution_request_approval { request_id; decision })
      | None -> Error "unknown command execution approval decision")
  | None -> Error "missing decision field"
