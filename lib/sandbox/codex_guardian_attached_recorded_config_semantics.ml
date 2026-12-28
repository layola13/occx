(* Completeness deepening round 36 (sandbox): core guardian
   attached-review / recorded-tool-call / reviewer-config /
   review-session-context cluster (2026-12-25).  Census vs upstream
   52baeae: remaining plan-only 0 (round 4, re-verified; platform
   arms stay labelled unverified, never fake-green).  Round 35 left
   attached_review, recorded_tool_call, review, review_request, the
   review_session family and reviewer_config; this module deepens
   the attached/recorded/config cluster plus review_session_context,
   52 bodies semantic 1:1 under upstream names, factored stages
   counted where upstream inlines them in one large body (the
   round-32..35 precedent):
   review_session_context.rs 4 (host_guardian_context,
   guardian_root_snapshot factored {limits select, snapshot +
   validation}, root_review_version),
   attached_review.rs 13 (root_history_version,
   AttachedApproval::prepare factored {inner, biased select},
   reserve, attempt factored {root_error, prepare stage, actor
   collect/compose stage, planned-action stage, mail verdict, sync
   verdict, post-verdict race, finish/disposition, attempt}),
   recorded_tool_call.rs 21 (is_permission_request, review_tool_call
   factored {supported-builtin classify, history/root-evidence
   guards, resolve {tool lookup, preparation classify, invocation +
   pre-tool-use, MCP/native arm, exec arm, patch/permissions arm,
   requirement-to-approval mapping, approval arm, resolve},
   transcript mode, attached mode, outer cancel select},
   before_deadline, prepare_attached_reviewer,
   assess_with_attached_reviewer, assessment_error, root_messages,
   tool_error),
   reviewer_config.rs 14 (build_guardian_review_session_config
   factored {model fields + websocket timeout, policy template,
   retrieval guidance, output contract, build + live network},
   managed_reviewer factored {gate, catalog verify + min priority},
   resolve_review_model, resolve_review_model_from_catalog,
   guardian_policy_model, resolve_explicit_guardian_reviewer,
   resolve_catalog_review_model, with_reviewer_config_overrides,
   eligible_review_models).
   Host effects (session/history stores, provider reservation,
   catalog, transport, clocks, tracing) enter as injected callbacks
   invoked in upstream order; decision order, bounds, wording and
   state transitions execute for real.  No platform arms;
   platform_verified = false.  Approximations: async bodies resolve
   synchronously through the host, biased tokio::select! races enter
   as explicit race outcomes (winner already chosen in biased
   order), opaque session/config/item projections carry only the
   fields these bodies inspect, Debug formatting of foreign errors
   is the host-supplied debug string.  ococ overlap registered
   only: no ococ core-guardian attached/recorded/config code. *)

let platform_verified = false
let deepened_count = 52

(* ---- shared projections ---- *)

type codex_error =
  | Turn_aborted
  | Request_timeout
  | Timeout
  | Fatal of string
  | Invalid_request of string

let codex_error_to_string = function
  | Turn_aborted -> "TurnAborted"
  | Request_timeout -> "RequestTimeout"
  | Timeout -> "Timeout"
  | Fatal message -> message
  | Invalid_request message -> message

(* Winner of a biased select!, already resolved in biased order. *)
type 'a race = Race_cancelled | Race_deadline | Race_ready of 'a

(* Rust str::trim is Unicode White_Space, not OCaml String.trim
   (space/tab/CR/LF only): a call id or root message made solely of
   e.g. U+000B, U+00A0 or U+3000 is empty upstream.  Round 42 fix. *)
let trim_is_empty s =
  let is_whitespace cp =
    (cp >= 0x09 && cp <= 0x0D) || cp = 0x20 || cp = 0x85 || cp = 0xA0
    || cp = 0x1680 || (cp >= 0x2000 && cp <= 0x200A) || cp = 0x2028
    || cp = 0x2029 || cp = 0x202F || cp = 0x205F || cp = 0x3000
  in
  let n = String.length s in
  let byte i = Char.code s.[i] in
  let cont i = i < n && byte i land 0xC0 = 0x80 in
  let rec go i =
    if i >= n then true
    else
      let b = byte i in
      if b < 0x80 then is_whitespace b && go (i + 1)
      else if b >= 0xC2 && b <= 0xDF && cont (i + 1) then
        is_whitespace (((b land 0x1F) lsl 6) lor (byte (i + 1) land 0x3F))
        && go (i + 2)
      else if b >= 0xE0 && b <= 0xEF && cont (i + 1) && cont (i + 2) then
        is_whitespace
          (((b land 0x0F) lsl 12)
           lor ((byte (i + 1) land 0x3F) lsl 6)
           lor (byte (i + 2) land 0x3F))
        && go (i + 3)
      else if
        b >= 0xF0 && b <= 0xF4 && cont (i + 1) && cont (i + 2)
        && cont (i + 3)
      then
        is_whitespace
          (((b land 0x07) lsl 18)
           lor ((byte (i + 1) land 0x3F) lsl 12)
           lor ((byte (i + 2) land 0x3F) lsl 6)
           lor (byte (i + 3) land 0x3F))
        && go (i + 4)
      else false
  in
  go 0

(* ---- review_session_context.rs ---- *)

type agent_runtime =
  | Host_services of string option (* guardian_context present *)
  | Non_host_services

type session_identity = {
  session_id : string;
  thread_id_as_session_id : string;
  agent_runtime : agent_runtime;
}

(* host_guardian_context: only a hosted worker whose session id is
   not its own thread id exposes the host context. *)
let host_guardian_context session =
  match session.agent_runtime with
  | Host_services context when session.session_id <> session.thread_id_as_session_id ->
      context
  | Host_services _ | Non_host_services -> None

type root_snapshot = {
  root_thread_id : string;
  root_runtime_id : string option;
  request_candidates_present : bool;
  authorization_version : string;
  review_context_revision : int;
}

type root_evidence_limits = {
  limits_deadline_expired : bool;
  limits_cancelled : bool;
}

(* guardian_root_snapshot, limits stage: ambient root-evidence
   limits win; background scoring/prewarm outside an approval fall
   back to the configured review timeout + history-reset cancel. *)
let guardian_root_snapshot_limits_select ambient ~config_timeout_expired
    ~history_reset_cancelled =
  match ambient with
  | Some limits -> limits
  | None ->
      { limits_deadline_expired = config_timeout_expired;
        limits_cancelled = history_reset_cancelled }

type root_snapshot_host = {
  rsh_ambient_limits : root_evidence_limits option;
  rsh_config_timeout_expired : bool;
  rsh_history_reset_cancelled : bool;
  (* provider.root_snapshot() outcome, raced biased cancel/deadline *)
  rsh_provider_race : (root_snapshot, string) result race;
  rsh_guardian_package : unit -> root_snapshot option;
}

(* guardian_root_snapshot: hosted sessions validate the host
   snapshot (root id, runtime id, request candidates); everyone
   else reads the agent-control guardian package. *)
let guardian_root_snapshot session host =
  match host_guardian_context session with
  | Some _provider ->
      let limits =
        guardian_root_snapshot_limits_select host.rsh_ambient_limits
          ~config_timeout_expired:host.rsh_config_timeout_expired
          ~history_reset_cancelled:host.rsh_history_reset_cancelled
      in
      ignore limits;
      (match host.rsh_provider_race with
       | Race_cancelled -> Error Turn_aborted
       | Race_deadline -> Error Timeout
       | Race_ready (Error _) ->
           Error (Fatal "Guardian root evidence unavailable")
       | Race_ready (Ok snapshot) ->
           if snapshot.root_thread_id <> session.session_id
              || snapshot.root_runtime_id = None
              || not snapshot.request_candidates_present
           then
             Error
               (Invalid_request
                  "Guardian evidence requires the session root ID, root \
                   runtime ID and request candidates")
           else Ok (Some snapshot))
  | None -> Ok (host.rsh_guardian_package ())

type review_context_policy =
  | Legacy
  | Legacy_with_checkpoint_reuse
  | Thread_owned
  | Independent

(* root_review_version: legacy policies never reuse, so no snapshot
   is even read. *)
let root_review_version policy ~snapshot =
  match policy with
  | Legacy | Legacy_with_checkpoint_reuse -> Ok None
  | Thread_owned | Independent ->
      (match snapshot () with
       | Error _ as error -> error
       | Ok None -> Ok None
       | Ok (Some snapshot) ->
           Ok
             (Some
                (snapshot.authorization_version,
                 snapshot.review_context_revision)))

(* ---- attached_review.rs ---- *)

(* RootHistory: (root thread id, root runtime id, history reset version). *)
type root_history = (string * string option * int) option

type retrieval =
  | Conversation_history
  | Extension of string
  | Persistent_shadow of string

type preparation_error =
  | Reviewer_unavailable
  | Preparation_cancelled
  | Preparation_timed_out

(* root_history_version: a hosted worker's authoritative runtime and
   reset version come from its host; otherwise the reviewer's root
   thread supplies (id, None, version). *)
let root_history_version ~host_present ~host_snapshot ~root_history_key
    ~reviewer_root =
  if host_present then
    match host_snapshot () with
    | Error _ as error -> error
    | Ok None -> Ok None
    | Ok (Some snapshot) -> Ok (Some (root_history_key snapshot))
  else
    match reviewer_root () with
    | None -> Ok None
    | Some (id, version) -> Ok (Some (id, None, version))

type attached_config = {
  ac_review_model : string;
  ac_default_reasoning : string option;
  ac_provider_id : string;
  ac_spawn_config : string;
  ac_node_repl_policy : string;
  ac_deny_threshold_basis_points : int option;
  ac_model_info : string;
  ac_elastic_budget : string option;
  ac_feedback_enabled : bool;
  ac_ephemeral : bool;
}

type shadow_mail = { mail_id : string }

type reservation = {
  res_id : string;
  res_optional_inputs : string list;
  res_runtime_id : string;
  res_session_kind : string;
  res_has_prior_review_context : bool;
  res_shadow_mail : shadow_mail option;
}

type attached_approval = {
  aa_provider_id : string;
  aa_config : attached_config;
  aa_posts_at_start : int option;
  aa_first : reservation option ref;
}

(* AttachedApproval::prepare, inner stage: text mail cannot replay
   an encrypted proposal, rejected before reserving a conversation
   with a different connector or namespace; config and reservation
   failures both collapse to ReviewerUnavailable. *)
let attached_prepare_inner ~retrieval ~encrypted_mcp_call_present
    ~build_config ~reserve ~provider_id =
  match retrieval with
  | Persistent_shadow _ when encrypted_mcp_call_present ->
      Error Reviewer_unavailable
  | Conversation_history | Extension _ | Persistent_shadow _ ->
      (match build_config retrieval with
       | Error _ -> Error Reviewer_unavailable
       | Ok config ->
           (match reserve config with
            | Error _ as error -> error
            | Ok reserved ->
                Ok
                  { aa_provider_id = provider_id;
                    aa_config = config;
                    aa_posts_at_start = None;
                    aa_first = ref (Some reserved) }))

(* AttachedApproval::prepare: biased select, cancel beats deadline
   beats the prepare future. *)
let attached_prepare race =
  match race with
  | Race_cancelled -> Error Preparation_cancelled
  | Race_deadline -> Error Preparation_timed_out
  | Race_ready result -> result

(* AttachedApproval::reserve: context preparation failure collapses
   to ReviewerUnavailable; the provider's own prepare error passes
   through.  uses_root_evidence is false. *)
let attached_reserve ~prepare_context ~provider_prepare =
  match prepare_context ~uses_root_evidence:false with
  | Error _ -> Error Reviewer_unavailable
  | Ok setup -> provider_prepare setup

type session_outcome =
  | Completed_response of {
      assessment_ok : bool;
      recovered_denial : bool;
    }
  | Completed_none
  | Completed_error of string
  | Prompt_build_failed of string
  | Input_budget_exceeded
  | Session_failed of string
  | Session_timed_out
  | Session_aborted
  | Stale_authorization

let session_outcome_is_recovered_denial = function
  | Completed_response { recovered_denial; _ } -> recovered_denial
  | Completed_none | Completed_error _ | Prompt_build_failed _
  | Input_budget_exceeded | Session_failed _ | Session_timed_out
  | Session_aborted | Stale_authorization -> false

type disposition = Reusable | Discard

type analytics = {
  an_base : string;
  mutable an_context_changed : bool;
  mutable an_verdict_validated : bool;
}

let analytics_without_session =
  { an_base = "without_session"; an_context_changed = false;
    an_verdict_validated = false }

type review_error =
  | Review_cancelled
  | Review_timeout
  | Review_session of string * string option
  | Review_other of string (* Debug rendering *)

type review_outcome =
  | Cached_approval
  | Completed_assessment of string
  | Error_outcome of review_error

type prepared_approval = {
  pa_root_history : root_history;
  pa_context_id : string;
  pa_review_id : string option;
  pa_category : string;
  pa_request_id : string;
  pa_retry_reason : string option;
  pa_approval_reason : string option;
  pa_native_agent_history_enabled : bool;
}

type attempt_prepared = {
  ap_reservation : reservation;
  ap_mail : shadow_mail option;
  ap_action_context : string;
  ap_optional : string list;
  ap_transcript : (int * int) option; (* cursor, reviewer version *)
  ap_shadow_capture : string option;
}

type attempt_host = {
  ah_root_version : unit -> (root_history, codex_error) result;
  ah_reserve : unit -> (reservation, preparation_error) result;
  ah_analytics : reservation -> analytics;
  ah_usage_baseline : unit -> string;
  ah_followup_reminder : unit -> unit;
  ah_prepare_verdict_session : unit -> (unit, string) result;
  ah_collect_prompt : string -> (string, string) result;
  ah_has_full_transcript : unit -> bool;
  ah_transcript_mode : bool -> string;
  ah_window_history_version : int;
  ah_compose_prompt : string -> string -> (string * int, string) result;
  ah_planned_action : string option -> (string, string) result;
  ah_permissions : unit -> (string option, string) result;
  ah_for_pending_action :
    string -> string option -> bool -> (string, string) result;
  ah_before_deadline :
    'a. (unit -> ('a, session_outcome) result) -> ('a, session_outcome) result;
  ah_mail_prepare : string -> (string, string) result;
  ah_mail_enforce : string -> int -> (string list, unit) result;
  ah_mail_review : string -> string list -> string option -> session_outcome;
  ah_review_turn : string -> string;
  ah_run_sync_verdict :
    string ->
    string list ->
    (int * int) option ->
    (session_outcome * disposition * int option, session_outcome) result;
  ah_post_race :
    [ `Cancelled
    | `Deadline
    | `Root of (root_history, codex_error) result ];
  ah_subscribed_post_count : unit -> int;
  ah_record_usage : string -> analytics -> unit;
  ah_record_failed_review : session_outcome -> unit;
  ah_outcome_from_session : session_outcome -> review_outcome;
  ah_should_retry : review_outcome -> bool;
  ah_finish : reservation -> disposition -> int -> unit;
}

let shadow_mail_tokens = 10_000 - 128
let guardian_transcript_start = ">>> TRANSCRIPT START\n"

(* attempt, root_error closure: only Timeout maps to TimedOut. *)
let attached_root_error = function
  | Timeout -> Session_timed_out
  | Turn_aborted | Request_timeout | Fatal _ | Invalid_request _ ->
      Session_aborted

(* attempt, actor stage: collect with ShadowMail scope when mail is
   present (capture becomes the shadow transcript, evidence then
   falls through to the planned action), else Actor scope and the
   composed prompt returns early with its transcript cursor. *)
let attached_attempt_actor_stage host approval reservation mail
    actor_history_present =
  if not actor_history_present then Ok None
  else
    let scope = if mail <> None then "ShadowMail" else "Actor" in
    match host.ah_collect_prompt scope with
    | Error message -> Error (Prompt_build_failed message)
    | Ok collected ->
        if mail <> None then Ok (Some (`Shadow collected))
        else
          let full = host.ah_has_full_transcript () in
          let mode = host.ah_transcript_mode full in
          (match host.ah_compose_prompt collected mode with
           | Error message -> Error (Prompt_build_failed message)
           | Ok (context, cursor) ->
               ignore approval;
               ignore reservation;
               Ok
                 (Some
                    (`Composed
                       (context, (cursor, host.ah_window_history_version)))))

(* attempt, planned-action stage: retry reason wins over approval
   reason; action, permissions and pending-action composition each
   fail as PromptBuildFailed. *)
let attached_attempt_action_context_stage host approval =
  let reason =
    match approval.pa_retry_reason with
    | Some _ as retry -> retry
    | None -> approval.pa_approval_reason
  in
  match host.ah_planned_action reason with
  | Error message -> Error (Prompt_build_failed message)
  | Ok action ->
      (match host.ah_permissions () with
       | Error message -> Error (Prompt_build_failed message)
       | Ok permissions ->
           (match
              host.ah_for_pending_action action permissions
                approval.pa_native_agent_history_enabled
            with
            | Error message -> Error (Prompt_build_failed message)
            | Ok context -> Ok context))

(* attempt, prepare stage: root version must still match, first
   reservation is taken once (retries reserve anew), analytics come
   from the runtime, shadow mail skips usage baseline / followup
   reminder / verdict-session preparation. *)
let attached_attempt_prepare_stage host approval attached reservation_ref
    usage_ref analytics_ref actor_history_present =
  match host.ah_root_version () with
  | Error error -> Error (attached_root_error error)
  | Ok current when current <> approval.pa_root_history ->
      Error Session_aborted
  | Ok _ ->
      let first = !(attached.aa_first) in
      attached.aa_first := None;
      let reserved =
        match first with
        | Some reservation -> Ok reservation
        | None ->
            (match host.ah_reserve () with
             | Ok reservation -> Ok reservation
             | Error Reviewer_unavailable ->
                 Error (Prompt_build_failed "ReviewerUnavailable")
             | Error Preparation_cancelled ->
                 Error (Prompt_build_failed "Cancelled")
             | Error Preparation_timed_out ->
                 Error (Prompt_build_failed "PreparationTimedOut"))
      in
      (match reserved with
       | Error _ as error -> error
       | Ok reservation ->
           reservation_ref := Some reservation;
           let optional = reservation.res_optional_inputs in
           analytics_ref := host.ah_analytics reservation;
           let mail = reservation.res_shadow_mail in
           let setup =
             if mail <> None then Ok ()
             else begin
               usage_ref := Some (host.ah_usage_baseline ());
               if reservation.res_has_prior_review_context then
                 host.ah_followup_reminder ();
               match host.ah_prepare_verdict_session () with
               | Ok () -> Ok ()
               | Error message -> Error (Prompt_build_failed message)
             end
           in
           (match setup with
            | Error _ as error -> error
            | Ok () ->
                (match
                   attached_attempt_actor_stage host approval reservation
                     mail actor_history_present
                 with
                 | Error _ as error -> error
                 | Ok (Some (`Composed (context, transcript))) ->
                     Ok
                       { ap_reservation = reservation; ap_mail = mail;
                         ap_action_context = context; ap_optional = optional;
                         ap_transcript = Some transcript;
                         ap_shadow_capture = None }
                 | Ok actor_result ->
                     let shadow =
                       match actor_result with
                       | Some (`Shadow capture) -> Some capture
                       | Some (`Composed _) | None -> None
                     in
                     (match
                        attached_attempt_action_context_stage host approval
                      with
                      | Error _ as error -> error
                      | Ok context ->
                          Ok
                            { ap_reservation = reservation; ap_mail = mail;
                              ap_action_context = context;
                              ap_optional = optional; ap_transcript = None;
                              ap_shadow_capture = shadow }))))

(* attempt, mail verdict: a shadow sample can answer several
   callers, so it is budgeted at SHADOW_MAIL_TOKENS with Preserve
   truncation, stays Reusable and charges 0 included tokens. *)
let attached_attempt_mail_verdict host approval prepared mail =
  ignore mail;
  match approval.pa_review_id with
  | None -> Error (Prompt_build_failed "Missing Guardian review ID")
  | Some review_id ->
      (match host.ah_mail_prepare prepared.ap_action_context with
       | Error message -> Error (Prompt_build_failed message)
       | Ok action ->
           (match host.ah_mail_enforce action shadow_mail_tokens with
            | Error () -> Error Input_budget_exceeded
            | Ok messages ->
                (match
                   host.ah_before_deadline (fun () ->
                       Ok
                         (host.ah_mail_review review_id messages
                            prepared.ap_shadow_capture))
                 with
                 | Error _ as error -> error
                 | Ok outcome -> Ok (outcome, Reusable, 0))))

(* attempt, sync verdict: final admission replaces the turn-start
   marker with the typed action and permissions; the runner may
   interrupt and drain before finalizing a provisional denial. *)
let attached_attempt_sync_verdict host prepared =
  let request = host.ah_review_turn guardian_transcript_start in
  match
    host.ah_run_sync_verdict request prepared.ap_optional
      prepared.ap_transcript
  with
  | Error _ as error -> error
  | Ok (outcome, disposition, admitted) ->
      Ok (outcome, disposition, Option.value admitted ~default:0)

(* attempt, post-verdict race: cancel aborts, deadline times out
   unless the outcome is a recovered denial, a root-version move
   aborts. *)
let attached_attempt_post_verdict host approval outcome =
  match host.ah_post_race with
  | `Cancelled -> Error Session_aborted
  | `Deadline ->
      if session_outcome_is_recovered_denial outcome then Ok ()
      else Error Session_timed_out
  | `Root (Error error) -> Error (attached_root_error error)
  | `Root (Ok current) ->
      if current <> approval.pa_root_history then Error Session_aborted
      else Ok ()

(* attempt, finish: usage is recorded only when a baseline was
   taken, failed-review recording always runs for a reservation,
   and a non-retryable error forces Discard. *)
let attached_attempt_finish host attached reservation usage analytics outcome
    disposition included =
  (match usage with
   | Some start -> host.ah_record_usage start analytics
   | None -> ());
  host.ah_record_failed_review outcome;
  let outcome = host.ah_outcome_from_session outcome in
  let disposition =
    match outcome with
    | Error_outcome _ when not (host.ah_should_retry outcome) -> Discard
    | Cached_approval | Completed_assessment _ | Error_outcome _ ->
        disposition
  in
  ignore attached;
  host.ah_finish reservation disposition included;
  (outcome, analytics)

(* AttachedApproval::attempt. *)
let attached_attempt host approval attached actor_history_present =
  let reservation_ref = ref None in
  let usage_ref = ref None in
  let analytics_ref = ref analytics_without_session in
  let prepared =
    host.ah_before_deadline (fun () ->
        attached_attempt_prepare_stage host approval attached
          reservation_ref usage_ref analytics_ref actor_history_present)
  in
  let result =
    match prepared with
    | Error _ as error -> error
    | Ok prepared ->
        let verdict =
          match prepared.ap_mail with
          | Some mail ->
              attached_attempt_mail_verdict host approval prepared mail
          | None -> attached_attempt_sync_verdict host prepared
        in
        (match verdict with
         | Error _ as error -> error
         | Ok (outcome, disposition, included) ->
             (match attached_attempt_post_verdict host approval outcome with
              | Error _ as error -> error
              | Ok () ->
                  (match outcome with
                   | Completed_response { assessment_ok = true; _ } ->
                       (match attached.aa_posts_at_start with
                        | Some before ->
                            (!analytics_ref).an_context_changed <-
                              host.ah_subscribed_post_count () <> before
                        | None -> ());
                       (!analytics_ref).an_verdict_validated <- true
                   | Completed_response _ | Completed_none
                   | Completed_error _ | Prompt_build_failed _
                   | Input_budget_exceeded | Session_failed _
                   | Session_timed_out | Session_aborted
                   | Stale_authorization -> ());
                  Ok (outcome, disposition, included)))
  in
  let outcome, disposition, included =
    match result with
    | Ok triple -> triple
    | Error outcome -> (outcome, Discard, 0)
  in
  match !reservation_ref with
  | None -> (host.ah_outcome_from_session outcome, !analytics_ref)
  | Some reservation ->
      attached_attempt_finish host attached reservation !usage_ref
        !analytics_ref outcome disposition included

(* ---- recorded_tool_call.rs ---- *)

let default_function_namespace = "functions"
let permissions_namespace = "permissions"
let request_permissions_tool_name = "request_permissions"

let is_default_namespace = function
  | None | Some "" | Some "functions" -> true
  | Some _ -> false

(* is_permission_request *)
let is_permission_request name namespace =
  name = request_permissions_tool_name
  && (match namespace with
      | None | Some "" | Some "functions" | Some "permissions" -> true
      | Some _ -> false)

type recorded_tool_call =
  | Function_call of {
      call_id : string;
      name : string;
      namespace : string option;
      status : string option;
      encrypted_args_absent_or_empty : bool;
    }
  | Custom_tool_call of {
      call_id : string;
      name : string;
      namespace : string option;
      status : string option;
    }
  | Other_item

let recorded_call_id = function
  | Function_call { call_id; _ } -> call_id
  | Custom_tool_call { call_id; _ } -> call_id
  | Other_item -> ""

(* review_tool_call, supported-builtin classify: a completed
   plaintext exec_command / apply_patch / request_permissions with a
   nonempty call id is a supported builtin; anything else may still
   be a native-agent or MCP call, decided after tool lookup, so the
   classify only rejects shapes that cannot be any of those:
   native-agent and MCP calls are FunctionCall shapes passing the
   same guard with is_supported_builtin = false. *)
let recorded_classify_supported_builtin tool_call =
  let completed = function None | Some "completed" -> true | Some _ -> false in
  match tool_call with
  | Function_call
      { call_id; name; namespace; status; encrypted_args_absent_or_empty }
    when encrypted_args_absent_or_empty
         && not (trim_is_empty call_id)
         && completed status ->
      Ok
        (is_permission_request name namespace
         || (name = "exec_command" && is_default_namespace namespace))
  | Custom_tool_call { call_id; name; namespace; status }
    when name = "apply_patch"
         && is_default_namespace namespace
         && not (trim_is_empty call_id)
         && completed status ->
      Ok true
  | Function_call _ | Custom_tool_call _ | Other_item ->
        Error
          (Invalid_request
             "expected a completed plaintext exec_command, apply_patch, \
              request_permissions, native agent, or MCP call with a \
              nonempty call ID")

type root_evidence_message = Root_user of string | Root_assistant of string

type root_evidence = {
  re_messages : root_evidence_message list;
  re_missing_user_instructions : bool;
  re_missing_assistant_context : bool;
}

(* review_tool_call, guards: replaying request_permissions from
   history is unsupported, and root evidence must carry a nonempty
   root user message. *)
let recorded_guards ~history_function_calls ~root_evidence =
  if
    List.exists
      (fun (name, namespace) -> is_permission_request name namespace)
      history_function_calls
  then
    Error
      (Invalid_request
         "direct review does not support replaying request_permissions")
  else
    match root_evidence with
    | Some evidence
      when not
             (List.exists
                (function
                  | Root_user text -> not (trim_is_empty text)
                  | Root_assistant _ -> false)
                evidence.re_messages) ->
        Error (Invalid_request "missing root user evidence")
    | Some _ | None -> Ok ()

type function_call_error =
  | Respond_to_model of string
  | Failed_before_execution of string
  | Blocked of string
  | Function_fatal of string

(* tool_error *)
let tool_error = function
  | Respond_to_model message | Failed_before_execution message
  | Blocked message -> Invalid_request message
  | Function_fatal message -> Fatal message

type pre_tool_use_error =
  | Pre_blocked of string
  | Pre_failed of function_call_error
  | Pre_cancelled

type parsed_call = {
  pc_call_id : string;
  pc_tool_name : string;
  pc_namespace : string option;
  pc_payload_kind : [ `Function of string | `Custom of string ];
  pc_direct_source : string;
}

type tool_lookup = {
  tl_mcp_tool_info : string option;
  tl_native_review_required : bool;
  tl_exposed : bool;
}

type review_preparation =
  | Mcp_preparation of string
  | Native_tool_call_preparation
  | Approval_action_preparation

type recorded_host = {
  rh_new_turn_id : unit -> string;
  rh_capture_step : string -> (string, codex_error) result;
  rh_build_tool_call :
    recorded_tool_call -> (parsed_call option, function_call_error) result;
  rh_registered_tool : parsed_call -> tool_lookup option;
  rh_environments_for_input :
    parsed_call -> (string list, function_call_error) result;
  rh_apply_pre_tool_use : parsed_call -> (unit, pre_tool_use_error) result;
  rh_mcp_prepare_request :
    parsed_call -> string -> (string, function_call_error) result;
  rh_native_prepare_request :
    parsed_call -> (string, function_call_error) result;
  rh_selected_executor :
    string list -> (string, function_call_error) result;
  rh_parse_exec :
    string -> string -> (string, function_call_error) result;
  rh_unified_exec_enabled : bool;
  rh_prepare_exec :
    string -> string -> (string * string, function_call_error) result;
  (* resolved command, cwd -> intercepted patch (requirement, action) *)
  rh_intercepted_patch :
    string ->
    string ->
    ((exec_requirement * string) option, function_call_error) result;
  rh_exec_requirement : string -> exec_requirement;
  rh_exec_action : string -> exec_requirement -> string;
  rh_prepare_patch :
    string -> string -> (exec_requirement * string, function_call_error) result;
  rh_parse_permissions :
    string -> string -> (string, function_call_error) result;
  rh_permissions_action : string -> string -> string;
  rh_turn_sub_id : string;
  rh_from_approval_action : string -> (string, string) result;
  rh_cancelled : unit -> bool;
}

and exec_requirement =
  | Skip_requirement
  | Needs_approval of string option
  | Needs_human_approval
  | Forbidden_requirement of string

(* resolve_recorded_call, tool lookup stage: build the call, then
   the tool must be both registered and exposed on this thread. *)
let recorded_resolve_tool_lookup host tool_call =
  let turn = host.rh_new_turn_id () in
  match host.rh_capture_step turn with
  | Error _ as error -> error
  | Ok _step ->
      (match host.rh_build_tool_call tool_call with
       | Error error -> Error (tool_error error)
       | Ok None ->
           Error
             (Invalid_request
                "expected an exec_command, apply_patch, \
                 request_permissions, native agent, or MCP call")
       | Ok (Some parsed) ->
           (match host.rh_registered_tool parsed with
            | Some lookup when lookup.tl_exposed -> Ok (parsed, lookup)
            | Some _ | None ->
                Error
                  (Invalid_request
                     "the requested tool is unavailable on this thread")))

(* resolve_recorded_call, preparation classify: MCP info wins, then
   native-review-required, then supported builtin. *)
let recorded_resolve_preparation_classify lookup is_supported_builtin =
  match lookup.tl_mcp_tool_info with
  | Some info -> Ok (Mcp_preparation info)
  | None ->
      if lookup.tl_native_review_required then
        Ok Native_tool_call_preparation
      else if is_supported_builtin then Ok Approval_action_preparation
      else Error (Invalid_request "unsupported tool for direct review")

(* resolve_recorded_call, invocation + pre-tool-use stage:
   environments are resolved before hooks, hook outcomes map
   Blocked/Failed/Cancelled distinctly. *)
let recorded_resolve_invocation_pretool host parsed =
  match host.rh_environments_for_input parsed with
  | Error error -> Error (tool_error error)
  | Ok environments ->
      (match host.rh_apply_pre_tool_use parsed with
       | Ok () -> Ok environments
       | Error (Pre_blocked reason) -> Error (Invalid_request reason)
       | Error (Pre_failed error) -> Error (tool_error error)
       | Error Pre_cancelled -> Error Turn_aborted)

(* resolve_recorded_call, MCP/native arm: no approval reason. *)
let recorded_resolve_mcp_native_arm host parsed preparation =
  let request =
    match preparation with
    | Mcp_preparation info -> host.rh_mcp_prepare_request parsed info
    | Native_tool_call_preparation -> host.rh_native_prepare_request parsed
    | Approval_action_preparation ->
        Error (Function_fatal "approval arm handled separately")
  in
  match request with
  | Error error -> Error (tool_error error)
  | Ok request -> Ok (None, request)

(* resolve_recorded_call, exec arm: lifetime follows the unified
   exec feature; an intercepted patch replaces the exec action and
   its requirement, and a cancelled interception aborts. *)
let recorded_resolve_exec_arm host parsed environments arguments =
  match host.rh_selected_executor environments with
  | Error error -> Error (tool_error error)
  | Ok environment ->
      (match host.rh_parse_exec arguments environment with
       | Error error -> Error (tool_error error)
       | Ok parsed_exec ->
           let lifetime =
             if host.rh_unified_exec_enabled then "Interactive"
             else "OneShot"
           in
           (match host.rh_prepare_exec parsed_exec lifetime with
            | Error error -> Error (tool_error error)
            | Ok (command, cwd) ->
                (match host.rh_intercepted_patch command cwd with
                 | Error error ->
                     if host.rh_cancelled () then Error Turn_aborted
                     else Error (tool_error error)
                 | Ok (Some (requirement, action)) ->
                     Ok (Some requirement, action)
                 | Ok None ->
                     let requirement = host.rh_exec_requirement parsed_exec in
                     Ok
                       ( Some requirement,
                         host.rh_exec_action parsed.pc_call_id requirement ))))

(* resolve_recorded_call, patch/permissions arm. *)
let recorded_resolve_patch_permissions_arm host parsed environments =
  match (parsed.pc_tool_name, parsed.pc_payload_kind) with
  | "apply_patch", `Custom input ->
      (match host.rh_selected_executor environments with
       | Error error -> Error (tool_error error)
       | Ok environment ->
           (match host.rh_prepare_patch input environment with
            | Error error -> Error (tool_error error)
            | Ok (requirement, action) -> Ok (Some requirement, action)))
  | "request_permissions", `Function arguments ->
      (match host.rh_selected_executor environments with
       | Error error -> Error (tool_error error)
       | Ok environment ->
           (match host.rh_parse_permissions arguments environment with
            | Error error -> Error (tool_error error)
            | Ok prepared ->
                Ok
                  ( None,
                    host.rh_permissions_action prepared host.rh_turn_sub_id )))
  | _ ->
      Error (Fatal "unsupported tool or payload for direct review")

(* resolve_recorded_call, requirement-to-approval mapping: Skip and
   no requirement need no approval reason, NeedsApproval carries
   its reason, human/forbidden are hard errors. *)
let recorded_requirement_approval = function
  | None | Some Skip_requirement -> Ok None
  | Some (Needs_approval reason) -> Ok reason
  | Some Needs_human_approval ->
      Error
        (Invalid_request "Managed command policy requires human approval.")
  | Some (Forbidden_requirement reason) -> Error (Invalid_request reason)

(* resolve_recorded_call, approval arm. *)
let recorded_resolve_approval_arm host parsed environments =
  let arm =
    match (parsed.pc_tool_name, parsed.pc_payload_kind) with
    | "exec_command", `Function arguments ->
        recorded_resolve_exec_arm host parsed environments arguments
    | "apply_patch", `Custom _ | "request_permissions", `Function _ ->
        recorded_resolve_patch_permissions_arm host parsed environments
    | _ -> Error (Fatal "unsupported tool or payload for direct review")
  in
  match arm with
  | Error _ as error -> error
  | Ok (requirement, action) ->
      (match recorded_requirement_approval requirement with
       | Error _ as error -> error
       | Ok approval ->
           (match host.rh_from_approval_action action with
            | Error message -> Error (Invalid_request message)
            | Ok request -> Ok (approval, request)))

type review_input = {
  ri_call_id : string;
  ri_root_evidence : root_evidence option;
  ri_request : string;
  ri_approval_reason : string option;
  ri_retry_reason : string option;
}

(* resolve_recorded_call: preparation never executes the tool or
   grants permissions. *)
let recorded_resolve_call host tool_call is_supported_builtin root_evidence =
  match recorded_resolve_tool_lookup host tool_call with
  | Error _ as error -> error
  | Ok (parsed, lookup) ->
      (match recorded_resolve_preparation_classify lookup is_supported_builtin with
       | Error _ as error -> error
       | Ok preparation ->
           (match recorded_resolve_invocation_pretool host parsed with
            | Error _ as error -> error
            | Ok environments ->
                let arm =
                  match preparation with
                  | Mcp_preparation _ | Native_tool_call_preparation ->
                      recorded_resolve_mcp_native_arm host parsed preparation
                  | Approval_action_preparation ->
                      recorded_resolve_approval_arm host parsed environments
                in
                (match arm with
                 | Error _ as error -> error
                 | Ok (approval, request) ->
                     Ok
                       { ri_call_id = parsed.pc_call_id;
                         ri_root_evidence = root_evidence;
                         ri_request = request;
                         ri_approval_reason = approval;
                         ri_retry_reason = None })))

(* before_deadline: deadline wins over the work. *)
let before_deadline race =
  match race with
  | Race_deadline -> Error Request_timeout
  | Race_cancelled -> Error Turn_aborted
  | Race_ready result -> result

(* assessment_error *)
let assessment_error = function
  | Review_cancelled -> Turn_aborted
  | Review_timeout -> Request_timeout
  | Review_session _ | Review_other _ as error ->
      let debug =
        match error with
        | Review_session (message, _) -> "Session { message: " ^ message ^ " }"
        | Review_other debug -> debug
        | Review_cancelled | Review_timeout -> ""
      in
      Fatal ("Guardian assessment failed: " ^ debug)

type review_decision =
  | Decision_abort
  | Decision_denied of string
  | Decision_other of string (* Debug rendering *)

(* prepare_attached_reviewer: a history reset since capture aborts;
   the runtime requires guardian + synchronous review, no plugin
   attribution override, MainTurn source; a preparation failure is
   an RPC error, never a denial. *)
let prepare_attached_reviewer ~captured_reset_version ~current_reset_version
    ~prepare =
  if current_reset_version <> captured_reset_version then Error Turn_aborted
  else
    let options =
      ( true (* require_guardian *), true (* require_synchronous_review *),
        None (* plugin_attribution_override *), "MainTurn" )
    in
    match prepare options with
    | Ok prepared -> Ok prepared
    | Error Decision_abort -> Error Turn_aborted
    | Error (Decision_denied rejection) -> Error (Fatal rejection)
    | Error (Decision_other debug) ->
        Error (Fatal ("Unexpected preparation decision: " ^ debug))

(* assess_with_attached_reviewer: assess without publishing or
   caching approval; a cached approval here is an error. *)
let assess_with_attached_reviewer outcome =
  match outcome with
  | Completed_assessment assessment -> Ok assessment
  | Error_outcome (Review_session (message, _)) -> Error (Fatal message)
  | Error_outcome error -> Error (assessment_error error)
  | Cached_approval ->
      Error (Fatal "Expected a fresh Guardian assessment")

type root_message =
  | Retained_context_scope
  | Incomplete_root_instructions
  | Incomplete_assistant_context
  | Root_message_user of string
  | Root_message_assistant of string

(* root_messages: scope marker first, incompleteness markers next,
   then the evidence messages in order. *)
let root_messages evidence =
  let messages = [ Retained_context_scope ] in
  let messages =
    if evidence.re_missing_user_instructions then
      messages @ [ Incomplete_root_instructions ]
    else messages
  in
  let messages =
    if evidence.re_missing_assistant_context then
      messages @ [ Incomplete_assistant_context ]
    else messages
  in
  messages
  @ List.map
      (function
        | Root_user text -> Root_message_user text
        | Root_assistant text -> Root_message_assistant text)
      evidence.re_messages

type recorded_mode =
  | Transcript_mode of root_evidence option
  | Attached_mode

type recorded_mode_host = {
  rmh_assess_transcript :
    review_input -> (string, review_error) result;
  rmh_attached_reviewer_present : bool;
  rmh_route_pending_history : (unit, string) result;
  rmh_prepare_attached :
    review_input -> (string, codex_error) result;
  rmh_assess_attached : string -> (string, codex_error) result;
  rmh_before_deadline :
    'a. (unit -> ('a, codex_error) result) -> ('a, codex_error) result;
}

(* review_tool_call, transcript mode: resolve and assess both run
   before the deadline. *)
let recorded_transcript_mode host mode_host tool_call is_supported_builtin
    root_evidence =
  mode_host.rmh_before_deadline (fun () ->
      match recorded_resolve_call host tool_call is_supported_builtin root_evidence with
      | Error _ as error -> error
      | Ok input ->
          (match mode_host.rmh_assess_transcript input with
           | Error error -> Error (assessment_error error)
           | Ok assessment -> Ok (input.ri_call_id, assessment)))

(* review_tool_call, attached mode: resolve, reviewer lookup,
   pending-history routing and preparation run before the deadline;
   assessment itself is left to the verdict runner's deadline. *)
let recorded_attached_mode host mode_host tool_call is_supported_builtin =
  match
    mode_host.rmh_before_deadline (fun () ->
        match recorded_resolve_call host tool_call is_supported_builtin None with
        | Error _ as error -> error
        | Ok input ->
            if not mode_host.rmh_attached_reviewer_present then
              Error (Fatal "Guardian reviewer is unavailable")
            else
              match mode_host.rmh_route_pending_history with
              | Error error ->
                  Error
                    (Fatal
                       ("Guardian could not prepare the evidence: " ^ error))
              | Ok () ->
                  (match mode_host.rmh_prepare_attached input with
                   | Error _ as error -> error
                   | Ok prepared -> Ok (input.ri_call_id, prepared)))
  with
  | Error _ as error -> error
  | Ok (call_id, prepared) ->
      (match mode_host.rmh_assess_attached prepared with
       | Error _ as error -> error
       | Ok assessment -> Ok (call_id, assessment))

(* review_tool_call: classify, guard, then dispatch by mode under
   the outer cancellation select. *)
let review_tool_call host mode_host tool_call ~history_function_calls mode
    ~cancelled =
  if cancelled then Error Turn_aborted
  else
    match recorded_classify_supported_builtin tool_call with
    | Error _ as error -> error
    | Ok is_supported_builtin ->
        let root_evidence =
          match mode with
          | Transcript_mode evidence -> evidence
          | Attached_mode -> None
        in
        (match recorded_guards ~history_function_calls ~root_evidence with
         | Error _ as error -> error
         | Ok () ->
             (match mode with
              | Transcript_mode evidence ->
                  recorded_transcript_mode host mode_host tool_call
                    is_supported_builtin evidence
              | Attached_mode ->
                  recorded_attached_mode host mode_host tool_call
                    is_supported_builtin))

(* ---- reviewer_config.rs ---- *)

let reviewer_websocket_connect_timeout_ms = 5_000

type guardian_config = {
  mutable gc_model : string option;
  mutable gc_reasoning_effort : string option;
  mutable gc_reasoning_summary : string option;
  mutable gc_personality : string option;
  gc_supports_websockets : bool;
  mutable gc_websocket_connect_timeout_ms : int option;
  gc_guardian_policy_template : string option;
  gc_requires_trusted_guardian_template : bool;
  gc_conversation_history_tools_enabled : bool;
  gc_apps_enabled : bool;
  gc_conversation_history_prompt : string option;
  gc_transcript_mode : string;
  gc_resolved_policy : string;
  gc_extra_policy : string option;
  mutable gc_base_instructions : string option;
  mutable gc_base_instructions_provenance : string option;
  gc_network_present : bool;
  mutable gc_network : string option;
  gc_network_constraints : string option;
  gc_permission_profile : string;
}

type model_messages = {
  mm_policy_template : string;
  mm_bundled_policy_template : string;
}

let contains_substring haystack needle =
  let h = String.length haystack and n = String.length needle in
  let rec search i =
    if i + n > h then false
    else if String.sub haystack i n = needle then true
    else search (i + 1)
  in
  n = 0 || search 0

(* build_guardian_review_session_config, model-fields stage:
   blocking reviews can wait through both connection attempts
   before HTTP fallback, so a missing websocket timeout becomes
   5,000 ms (an explicit one is kept). *)
let reviewer_config_model_fields config ~active_model ~reasoning_effort
    ~reasoning_summary ~personality =
  config.gc_model <- Some active_model;
  config.gc_reasoning_effort <- reasoning_effort;
  config.gc_reasoning_summary <- Some reasoning_summary;
  config.gc_personality <- personality;
  if config.gc_supports_websockets
     && config.gc_websocket_connect_timeout_ms = None
  then
    config.gc_websocket_connect_timeout_ms <-
      Some reviewer_websocket_connect_timeout_ms

(* build_guardian_review_session_config, policy-template stage:
   managed rules need a template with policy slots unless the host
   supplies its own. *)
let reviewer_config_policy_template config messages managed_template =
  match config.gc_guardian_policy_template with
  | Some template -> template
  | None ->
      (match managed_template with
       | Some template
         when contains_substring template "{{ tenant_policy_config }}" ->
           template
       | Some _ | None ->
           if config.gc_requires_trusted_guardian_template then
             messages.mm_bundled_policy_template
           else messages.mm_policy_template)

(* build_guardian_review_session_config, retrieval-guidance stage. *)
let reviewer_config_retrieval_guidance config retrieval ~render_history =
  match retrieval with
  | Conversation_history
    when config.gc_conversation_history_tools_enabled
         && config.gc_apps_enabled ->
      render_history config.gc_conversation_history_prompt
  | Conversation_history -> None
  | Extension prompt | Persistent_shadow prompt -> Some prompt

(* build_guardian_review_session_config, output-contract stage:
   persistent shadow uses the tool-assessment prompt, the other
   retrievals the guardian output contract. *)
let reviewer_config_output_contract retrieval ~deny_threshold_basis_points
    ~tool_assessment_prompt ~output_contract_prompt =
  match retrieval with
  | Persistent_shadow _ -> tool_assessment_prompt deny_threshold_basis_points
  | Conversation_history | Extension _ ->
      output_contract_prompt deny_threshold_basis_points

type build_config_host = {
  bch_managed_template : string option;
  bch_render_history : string option -> string option;
  bch_tool_assessment_prompt : int option -> string;
  bch_output_contract_prompt : int option -> string;
  bch_reviewer_instructions :
    string -> string -> string option -> string -> string -> string option -> string;
  bch_network_from_config :
    string -> string option -> string -> (string, string) result;
}

(* build_guardian_review_session_config: adds the captured model,
   policy prompt and live network rules before reuse selection.
   Live network rules apply only when both a live config and a
   configured network exist. *)
let build_guardian_review_session_config host config ~live_network_config
    ~active_model ~reasoning_effort ~reasoning_summary ~personality ~messages
    ~deny_threshold_basis_points ~retrieval =
  reviewer_config_model_fields config ~active_model ~reasoning_effort
    ~reasoning_summary ~personality;
  let policy_template =
    reviewer_config_policy_template config messages host.bch_managed_template
  in
  let retrieval_guidance =
    reviewer_config_retrieval_guidance config retrieval
      ~render_history:host.bch_render_history
  in
  let output_contract =
    reviewer_config_output_contract retrieval ~deny_threshold_basis_points
      ~tool_assessment_prompt:host.bch_tool_assessment_prompt
      ~output_contract_prompt:host.bch_output_contract_prompt
  in
  let instructions =
    host.bch_reviewer_instructions config.gc_transcript_mode
      config.gc_resolved_policy config.gc_extra_policy policy_template
      output_contract retrieval_guidance
  in
  config.gc_base_instructions <- Some instructions;
  config.gc_base_instructions_provenance <- Some "Custom";
  match live_network_config with
  | Some live when config.gc_network_present ->
      (match
         host.bch_network_from_config live config.gc_network_constraints
           config.gc_permission_profile
       with
       | Error _ as error -> error
       | Ok network ->
           config.gc_network <- Some network;
           Ok config)
  | Some _ | None -> Ok config

type catalog_entry = {
  ce_slug : string;
  ce_priority : int;
  ce_origin : string; (* Provider | ExplicitConfig | other *)
  ce_supported_in_api : bool;
  ce_auto_review_model_override : string option;
  ce_default_reasoning : string option;
  ce_model_id : string;
}

type managed_reviewer_gate = {
  mg_guardian_model_provider_present : bool;
  mg_enterprise_managed_source : bool;
  mg_managed_policy : string option;
  mg_guardian_policy_config : string option;
  mg_model_provider_id : string;
  mg_provider_is_openai : bool;
  mg_first_party_auth_path : bool;
  mg_provider_base_url_present : bool;
  mg_provider_catalog_url_present : bool;
  mg_model_catalog_present : bool;
  mg_parent_origin : string;
  mg_selected_origin : string;
  mg_auth_uses_codex_backend : bool;
}

(* managed_reviewer, gate stage: only a live first-party assignment
   can supply a managed reviewer's metadata. *)
let managed_reviewer_gate gate =
  not gate.mg_guardian_model_provider_present
  && gate.mg_enterprise_managed_source
  && gate.mg_managed_policy <> None
  && gate.mg_managed_policy = gate.mg_guardian_policy_config
  && gate.mg_model_provider_id = "openai"
  && gate.mg_provider_is_openai
  && gate.mg_first_party_auth_path
  && not gate.mg_provider_base_url_present
  && not gate.mg_provider_catalog_url_present
  && not gate.mg_model_catalog_present
  && gate.mg_parent_origin = "Provider"
  && gate.mg_selected_origin = "Provider"
  && gate.mg_auth_uses_codex_backend

(* managed_reviewer: provider metadata can come from disk, so verify
   the assignment and read the exact reviewer's template from one
   refreshed catalog response; ties on priority keep the last
   entry, as Iterator::min_by_key does. *)
let managed_reviewer gate ~parent_slug ~parent_override ~selected_slug
    ~preferred_model ~refreshed_catalog =
  if not (managed_reviewer_gate gate) then None
  else
    match refreshed_catalog () with
    | None -> None
    | Some catalog ->
        (match List.find_opt (fun e -> e.ce_slug = parent_slug) catalog with
         | None -> None
         | Some live_parent ->
             let assigned =
               Option.value live_parent.ce_auto_review_model_override
                 ~default:preferred_model
             in
             if live_parent.ce_auto_review_model_override <> parent_override
                || assigned <> selected_slug
             then None
             else
               List.fold_left
                 (fun best entry ->
                   if entry.ce_slug <> selected_slug then best
                   else
                     match best with
                     | None -> Some entry
                     | Some current ->
                         if entry.ce_priority <= current.ce_priority then
                           Some entry
                         else best)
                 None catalog)

type review_model = {
  rm_model : string;
  rm_reasoning_effort : string option;
  rm_default_review_model_id : string;
  rm_catalog_contains_auto_review : bool;
  rm_model_overridden : bool;
  rm_model_override : string option;
}

(* with_reviewer_config_overrides *)
let with_reviewer_config_overrides entry ~apply_overrides =
  { entry with ce_model_id = apply_overrides entry.ce_model_id }

(* eligible_review_models: preserve provider eligibility while
   selecting from the latest in-memory catalog; keep a successful
   refresh even if writing it to the disk cache failed. *)
let eligible_review_models catalog ~uses_codex_backend ~model_override =
  List.filter
    (fun entry ->
      (uses_codex_backend || entry.ce_supported_in_api)
      && (model_override <> None
          || entry.ce_origin = "Provider"
          || entry.ce_origin = "ExplicitConfig"))
    catalog

type catalog_host = {
  ch_eligible : string option -> catalog_entry list;
  ch_select_review_model :
    catalog_entry list -> review_model * catalog_entry option;
  ch_get_model_info : string -> catalog_entry;
  ch_apply_overrides : string -> string;
}

(* resolve_catalog_review_model: explicit names can resolve through
   aliases or synthetic metadata; otherwise the catalog reviewer
   gets config overrides. *)
let resolve_catalog_review_model host ~parent_override =
  let catalog = host.ch_eligible parent_override in
  let review_model, reviewer = host.ch_select_review_model catalog in
  let model_info =
    if review_model.rm_model_overridden then
      Some (host.ch_get_model_info review_model.rm_model)
    else
      Option.map
        (fun entry ->
          with_reviewer_config_overrides entry
            ~apply_overrides:host.ch_apply_overrides)
        reviewer
  in
  (review_model, model_info)

type explicit_host = {
  eh_preferred : string;
  eh_ensure_initialized : unit -> unit;
  eh_eligible : unit -> catalog_entry list;
  eh_select_catalog_reviewer : catalog_entry list -> catalog_entry option;
  eh_get_model_info : string -> catalog_entry;
  eh_apply_overrides : string -> string;
  eh_preferred_reasoning_effort :
    catalog_entry -> string option -> string option;
}

(* resolve_explicit_guardian_reviewer: async scoring uses the
   available metadata while its background retry runs
   (UseAvailable skips initialization); an advertised reviewer gets
   an explicit "none" when it has no default effort. *)
let resolve_explicit_guardian_reviewer host ~initialize_if_needed =
  if initialize_if_needed then host.eh_ensure_initialized ();
  let eligible = host.eh_eligible () in
  let reviewer = host.eh_select_catalog_reviewer eligible in
  let catalog_contains_auto_review = reviewer <> None in
  let model_info =
    match reviewer with
    | Some entry ->
        with_reviewer_config_overrides entry
          ~apply_overrides:host.eh_apply_overrides
    | None -> host.eh_get_model_info host.eh_preferred
  in
  let fallback_effort =
    match model_info.ce_default_reasoning with
    | Some _ as effort -> effort
    | None -> if catalog_contains_auto_review then Some "none" else None
  in
  let reasoning_effort =
    host.eh_preferred_reasoning_effort model_info fallback_effort
  in
  ( { rm_model = host.eh_preferred;
      rm_reasoning_effort = reasoning_effort;
      rm_default_review_model_id = host.eh_preferred;
      rm_catalog_contains_auto_review = catalog_contains_auto_review;
      rm_model_overridden = false;
      rm_model_override = None },
    model_info )

(* resolve_review_model_from_catalog: a missing catalog reviewer
   falls back to the parent model info. *)
let resolve_review_model_from_catalog host ~parent_override ~parent_model =
  let review_model, model_info =
    resolve_catalog_review_model host ~parent_override
  in
  (review_model, Option.value model_info ~default:parent_model)

type resolve_review_host = {
  rrh_inference : explicit_host option;
  rrh_refresh_completed : bool;
  rrh_resolve_from_catalog : unit -> review_model * catalog_entry;
  rrh_model_catalog_present : bool;
  rrh_provider_catalog_url_present : bool;
  rrh_basic_session_source : bool;
  rrh_refresh_once : unit -> unit;
}

(* resolve_review_model: inherited routing retries a missing
   default once before falling back to the parent; host-selected
   routing keeps its provider's preferred model on a catalog miss.
   The session retains the refresh task through waiter
   cancellation. *)
let resolve_review_model host =
  match host.rrh_inference with
  | Some inference ->
      Ok (resolve_explicit_guardian_reviewer inference ~initialize_if_needed:true)
  | None ->
      let resolved = host.rrh_resolve_from_catalog () in
      let review_model, _ = resolved in
      if (not host.rrh_refresh_completed)
         && review_model.rm_default_review_model_id = "codex-auto-review"
         && not review_model.rm_model_overridden
         && not review_model.rm_catalog_contains_auto_review
         && not host.rrh_model_catalog_present
         && not host.rrh_provider_catalog_url_present
         && not host.rrh_basic_session_source
      then begin
        host.rrh_refresh_once ();
        Ok (host.rrh_resolve_from_catalog ())
      end
      else Ok resolved

type policy_model_host = {
  pmh_inference : explicit_host option;
  pmh_provider_auth_present : bool;
  pmh_resolve_catalog : unit -> review_model * catalog_entry option;
}

(* guardian_policy_model: resolves async classification policy
   against the catalog used for Guardian requests; provider auth is
   a thread-startup invariant. *)
let guardian_policy_model host ~parent_model =
  match host.pmh_inference with
  | Some inference ->
      let _, model =
        resolve_explicit_guardian_reviewer inference
          ~initialize_if_needed:false
      in
      Ok model
  | None ->
      if not host.pmh_provider_auth_present then
        failwith "Core installs provider auth before starting Guardian"
      else
        let _, model_info = host.pmh_resolve_catalog () in
        Ok (Option.value model_info ~default:parent_model)
