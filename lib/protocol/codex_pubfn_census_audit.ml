(* Protocol round 21, part 5: pub-fn census remainder
   deltas (T2 protocol, 2026-12-23; transcription only,
   hard rule until 2026-12-24 07:36 CST).

   Round-20 census left ~600 pub fns "unnamed in this
   track". Auditing cluster by cluster (this round:
   error.rs, retained-context, rollout image/list,
   item_builders/event_mapping/live projection) shows
   most were already transcribed under other names:
   - error.rs taxonomy/Display/retry/to_codex_protocol_
     error/http_status/get_error_message_ui/
     is_runtime_auth_denial/usage-limit copy live in
     Codex_protocol_error_state_decisions (round 5+); missing were
     only the compatibility constructors, Debug shape,
     downcast_ref and From<&CodexErr> for CodexErrKind
     -- transcribed below.
   - retained_context.rs + retained_source.rs +
     retained_assistant_messages.rs + reconciled_
     retained_context.rs live in Codex_history (round
     2+); missing were MessageRetention::saved,
     RetainedInputSource::from(metadata), and the
     ptr-identity source() lookup -- below.
   - rollout image_fields.rs/images.rs/image_envelope.rs
     live in Codex_rollout_filesystem (slots/collect/replace/
     encode/decode/discard) + Codex_state_db
     (externalize/hydrate store); missing were
     rollout_image_dimensions and the pure batching/
     hydration decision cores -- below.
   - permissions materialize_*: Codex_protocol_auxiliary_types
     has the workspace-roots form; the path-uri form's
     glob expansion + legacy home-relative deny guard
     (clear-all-grants) is below.
   Census tables at the end map every audited upstream
   pub fn to its occx name (registration data).

   Reuse (iron rule): Codex_protocol_error_state_decisions error
   types, Codex_history retained types, Codex_rollout_
   fs image slots/representations, Codex_json (ococ
   lib/json.ml shape). No dune dependency on the ococ
   library. Constants verbatim (copy-first). *)

module J = Codex_json
module Sem = Codex_protocol_error_state_decisions
module H = Codex_history
module Fs = Codex_rollout_filesystem

(* ================= error.rs constructors ================= *)

(* codex_err_unit_constructors!: associated consts, each
   with subreason/retry_after/agent_context = None. *)
let err_turn_aborted = Sem.codex_err_new Sem.Details_turn_aborted

let err_session_budget_exceeded =
  Sem.codex_err_new Sem.Details_session_budget_exceeded

let err_context_window_exceeded =
  Sem.codex_err_new Sem.Details_context_window_exceeded

let err_session_configured_not_first_event =
  Sem.codex_err_new Sem.Details_session_configured_not_first_event

let err_timeout = Sem.codex_err_new Sem.Details_timeout
let err_request_timeout = Sem.codex_err_new Sem.Details_request_timeout
let err_spawn = Sem.codex_err_new Sem.Details_spawn
let err_interrupted = Sem.codex_err_new Sem.Details_interrupted
let err_server_overloaded = Sem.codex_err_new Sem.Details_server_overloaded
let err_quota_exceeded = Sem.codex_err_new Sem.Details_quota_exceeded
let err_usage_not_included = Sem.codex_err_new Sem.Details_usage_not_included

let err_internal_server_error =
  Sem.codex_err_new Sem.Details_internal_server_error

let err_internal_agent_died =
  Sem.codex_err_new Sem.Details_internal_agent_died

let err_linux_sandbox_executable_not_provided =
  Sem.codex_err_new Sem.Details_linux_sandbox_executable_not_provided

(* codex_err_tuple_constructors! *)
let err_stream message = Sem.codex_err_new (Sem.Details_stream message)

let err_thread_not_found thread_id =
  Sem.codex_err_new (Sem.Details_thread_not_found thread_id)

let err_unexpected_status error =
  Sem.codex_err_new (Sem.Details_unexpected_status error)

let err_invalid_request message =
  Sem.codex_err_new (Sem.Details_invalid_request message)

let err_usage_limit_reached error =
  Sem.codex_err_new (Sem.Details_usage_limit_reached error)

let err_response_stream_failed error =
  Sem.codex_err_new (Sem.Details_response_stream_failed error)

let err_connection_failed error =
  Sem.codex_err_new (Sem.Details_connection_failed error)

let err_retry_limit error =
  Sem.codex_err_new (Sem.Details_retry_limit error)

let err_sandbox error = Sem.codex_err_new (Sem.Details_sandbox error)

let err_unsupported_operation message =
  Sem.codex_err_new (Sem.Details_unsupported_operation message)

let err_refresh_token_failed error =
  Sem.codex_err_new (Sem.Details_refresh_token_failed error)

let err_fatal message = Sem.codex_err_new (Sem.Details_fatal message)

let err_usage_accounting_failed message =
  Sem.codex_err_new (Sem.Details_usage_accounting_failed message)

let err_io message = Sem.codex_err_new (Sem.Details_io message)
let err_json message = Sem.codex_err_new (Sem.Details_json message)

let err_tokio_join message =
  Sem.codex_err_new (Sem.Details_tokio_join message)

let err_env_var error = Sem.codex_err_new (Sem.Details_env_var error)

(* InvalidImageRequest() compatibility constructor *)
let err_invalid_image_request () =
  Sem.codex_err_new Sem.Details_invalid_image_request

(* From<&CodexErr> for CodexErrKind = details discriminant *)
let codex_err_kind e = Sem.codex_error_kind_to_string e.Sem.ce_details

(* Rust derived-Debug string escaping. *)
let rust_debug_string s =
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
      | '\000' -> Buffer.add_string buf "\\0"
      | c when Char.code c < 0x20 || Char.code c = 0x7f ->
          Buffer.add_string buf (Printf.sprintf "\\u{%x}" (Char.code c))
      | c -> Buffer.add_char buf c)
    s;
  Buffer.add_char buf '"';
  Buffer.contents buf

let rust_debug_option_string = function
  | None -> "None"
  | Some s -> "Some(" ^ rust_debug_string s ^ ")"

let rust_debug_option_int = function
  | None -> "None"
  | Some n -> Printf.sprintf "Some(%d)" n

(* Debug for CodexErr: Stream is a debug tuple of
   (message, server_retry_delay); every other variant
   delegates to the derived details Debug (fix round 10:
   unit, string-tuple, message-struct and the simple
   nested records render exactly; variants whose payload
   is a foreign error type -- io/serde_json/JoinError,
   SandboxErr, usage-limit/rate-limit snapshots -- keep
   the modelled kind-name rendering). *)
let codex_err_debug ~now e =
  let unexpected (u : Sem.unexpected_response_error) =
    Printf.sprintf
      "UnexpectedResponseError { status: %d, body: %s, user_message: %s, \
       url: %s, cf_ray: %s, request_id: %s, \
       identity_authorization_error: %s, identity_error_code: %s }"
      u.Sem.ure_status (rust_debug_string u.Sem.ure_body)
      (rust_debug_option_string u.Sem.ure_user_message)
      (rust_debug_option_string u.Sem.ure_url)
      (rust_debug_option_string u.Sem.ure_cf_ray)
      (rust_debug_option_string u.Sem.ure_request_id)
      (rust_debug_option_string u.Sem.ure_identity_authorization_error)
      (rust_debug_option_string u.Sem.ure_identity_error_code)
  in
  match e.Sem.ce_details with
  | Sem.Details_stream message ->
      let delay =
        match Sem.codex_err_server_retry_delay_ms ~now e with
        | None -> "None"
        | Some ms -> Printf.sprintf "Some(%dms)" ms
      in
      Printf.sprintf "Stream(%s, %s)" (rust_debug_string message) delay
  | Sem.Details_turn_aborted -> "TurnAborted"
  | Sem.Details_session_budget_exceeded -> "SessionBudgetExceeded"
  | Sem.Details_websocket_message_too_large -> "WebsocketMessageTooLarge"
  | Sem.Details_content_filter -> "ContentFilter"
  | Sem.Details_context_window_exceeded -> "ContextWindowExceeded"
  | Sem.Details_session_configured_not_first_event ->
      "SessionConfiguredNotFirstEvent"
  | Sem.Details_timeout -> "Timeout"
  | Sem.Details_request_timeout -> "RequestTimeout"
  | Sem.Details_spawn -> "Spawn"
  | Sem.Details_interrupted -> "Interrupted"
  | Sem.Details_invalid_image_request -> "InvalidImageRequest()"
  | Sem.Details_server_overloaded -> "ServerOverloaded"
  | Sem.Details_policy_capacity_unavailable -> "PolicyCapacityUnavailable"
  | Sem.Details_flex_unavailable -> "FlexUnavailable"
  | Sem.Details_quota_exceeded -> "QuotaExceeded"
  | Sem.Details_usage_not_included -> "UsageNotIncluded"
  | Sem.Details_internal_server_error -> "InternalServerError"
  | Sem.Details_internal_agent_died -> "InternalAgentDied"
  | Sem.Details_linux_sandbox_executable_not_provided ->
      "LinuxSandboxExecutableNotProvided"
  | Sem.Details_rate_limit_exceeded message ->
      Printf.sprintf "RateLimitExceeded(%s)" (rust_debug_string message)
  | Sem.Details_thread_not_found thread_id ->
      Printf.sprintf "ThreadNotFound(%s)" (rust_debug_string thread_id)
  | Sem.Details_invalid_request message ->
      Printf.sprintf "InvalidRequest(%s)" (rust_debug_string message)
  | Sem.Details_tool_collision name ->
      Printf.sprintf "ToolCollision(%s)" (rust_debug_string name)
  | Sem.Details_unsupported_operation message ->
      Printf.sprintf "UnsupportedOperation(%s)" (rust_debug_string message)
  | Sem.Details_gateway_login_required message ->
      Printf.sprintf "GatewayLoginRequired(%s)" (rust_debug_string message)
  | Sem.Details_fatal message ->
      Printf.sprintf "Fatal(%s)" (rust_debug_string message)
  | Sem.Details_usage_accounting_failed message ->
      Printf.sprintf "UsageAccountingFailed(%s)" (rust_debug_string message)
  | Sem.Details_agent_limit_reached { max_threads } ->
      Printf.sprintf "AgentLimitReached { max_threads: %d }" max_threads
  | Sem.Details_invalid_prompt { message } ->
      Printf.sprintf "InvalidPrompt { message: %s }"
        (rust_debug_string message)
  | Sem.Details_inference_hook_denied { message } ->
      Printf.sprintf "InferenceHookDenied { message: %s }"
        (rust_debug_string message)
  | Sem.Details_bio_policy { message } ->
      Printf.sprintf "BioPolicy { message: %s }" (rust_debug_string message)
  | Sem.Details_model_not_found { message; status } ->
      Printf.sprintf "ModelNotFound { message: %s, status: %s }"
        (rust_debug_string message) (rust_debug_option_int status)
  | Sem.Details_content_policy_violation { message; status } ->
      Printf.sprintf "ContentPolicyViolation { message: %s, status: %s }"
        (rust_debug_string message) (rust_debug_option_int status)
  | Sem.Details_unexpected_status u ->
      Printf.sprintf "UnexpectedStatus(%s)" (unexpected u)
  | Sem.Details_workspace_access_denied u ->
      Printf.sprintf "WorkspaceAccessDenied(%s)" (unexpected u)
  | Sem.Details_api_spend_limit_exceeded scope ->
      Printf.sprintf "APISpendLimitExceeded(%s)"
        (match scope with
         | Sem.Spend_api_key -> "ApiKey"
         | Sem.Spend_project -> "Project"
         | Sem.Spend_organization -> "Organization")
  | Sem.Details_retry_limit r ->
      Printf.sprintf
        "RetryLimit(RetryLimitReachedError { status: %d, request_id: %s })"
        r.Sem.rlre_status
        (rust_debug_option_string r.Sem.rlre_request_id)
  | Sem.Details_env_var v ->
      Printf.sprintf "EnvVar(EnvVarError { var: %s, instructions: %s })"
        (rust_debug_string v.Sem.eve_var)
        (rust_debug_option_string v.Sem.eve_instructions)
  | details -> Sem.codex_error_kind_to_string details

(* downcast_ref<T>: identity only -- Some(self) when the
   requested type is CodexErr itself, modelled by tag. *)
let codex_err_downcast_ref tag e =
  if tag = "CodexErr" then Some e else None

(* ================= retained-context deltas ================= *)

(* RetainedInputSource::from(Option<&CodexHarnessMetadata>) *)
let retained_input_source_of_metadata metadata =
  match metadata with
  | Some m
    when (match J.find "inherited_user_message" m with
          | Some (J.Bool true) -> true
          | _ -> false) ->
      H.Source_inherited
  | Some m -> H.Source_local (J.opt_int64 m "user_input_order")
  | None -> H.Source_local None

let message_retention_of_json j =
  match J.opt_string j "thread_id" with
  | None -> None
  | Some thread_id ->
      Some
        { H.retention_thread_id = thread_id;
          H.retention_policy =
            { H.assistant_record_bytes =
                (match J.opt_int64 j "assistant_record_bytes" with
                 | Some v -> Some (Int64.to_int v)
                 | None -> None);
              H.user_record_bytes =
                (match J.opt_int64 j "user_record_bytes" with
                 | Some v -> Some (Int64.to_int v)
                 | None -> None) } }

(* MessageRetention::saved: scan newest-first; the first
   ThreadSettingsApplied for this thread decides (its
   guardian_retention may be None -> overall None, no
   fallthrough), else a Compacted checkpoint whose
   retained_context carries a retention for this thread
   decides; other items are skipped. Rollout envelope
   JSON in ({type,payload}). *)
let message_retention_saved items thread_id =
  let rec go = function
    | [] -> None
    | item :: rest -> (
        match J.opt_string item "type" with
        | Some "event_msg" -> (
            let event =
              Option.value (J.find "payload" item)
                ~default:(J.Object [])
            in
            if
              J.opt_string event "type"
              = Some "thread_settings_applied"
              && J.opt_string event "thread_id" = Some thread_id
            then
              let settings =
                Option.value (J.find "thread_settings" event)
                  ~default:(J.Object [])
              in
              match J.find "guardian_retention" settings with
              | None | Some J.Null -> None
              | Some policy ->
                  Some
                    { H.retention_thread_id = thread_id;
                      H.retention_policy =
                        { H.assistant_record_bytes =
                            (match
                               J.opt_int64 policy
                                 "assistant_record_bytes"
                             with
                             | Some v -> Some (Int64.to_int v)
                             | None -> None);
                          H.user_record_bytes =
                            (match
                               J.opt_int64 policy "user_record_bytes"
                             with
                             | Some v -> Some (Int64.to_int v)
                             | None -> None) } }
            else go rest)
        | Some "compacted" -> (
            let payload =
              Option.value (J.find "payload" item)
                ~default:(J.Object [])
            in
            match J.find "retained_context" payload with
            | None | Some J.Null -> go rest
            | Some retained -> (
                match J.find "message_retention" retained with
                | None | Some J.Null -> go rest
                | Some retention -> (
                    match message_retention_of_json retention with
                    | Some r
                      when r.H.retention_thread_id = thread_id ->
                        Some r
                    | _ -> go rest)))
        | _ -> go rest)
  in
  go (List.rev items)

(* RetainedContext::source(entry): ptr-identity lookup in
   the owning family; VerifiedAnswer has no source.
   Modelled: caller passes the entry's index identity as
   (family, message_id, turn_id) and we require an exact
   retained entry match, then build the source from its
   revision (None when id/revision missing). *)
type retained_entry_ref =
  | Entry_user of H.retained_user_message
  | Entry_assistant of H.retained_user_message
  | Entry_verified_answer

let retained_context_source ctx = function
  | Entry_verified_answer -> None
  | Entry_user message ->
      let rec find = function
        | [] -> None
        | (entry : H.retained_user_message H.ordered) :: rest ->
            if entry.H.ord_value == message then
              H.ordered_source H.Role_user entry
            else find rest
      in
      find ctx.H.rc_user_messages
  | Entry_assistant message ->
      let rec find = function
        | [] -> None
        | (entry : H.retained_user_message H.ordered) :: rest ->
            if entry.H.ord_value == message then
              H.ordered_source H.Role_assistant entry
            else find rest
      in
      find ctx.H.rc_assistant_messages

(* ================= rollout image deltas ================= *)

(* rollout_image_dimensions: parse the reference token,
   dimensions filtered when either side is zero. *)
let rollout_image_dimensions value =
  let prefix = Fs.image_reference_prefix in
  if
    String.length value <= String.length prefix
    || String.sub value 0 (String.length prefix) <> prefix
  then None
  else
    let json =
      String.sub value (String.length prefix)
        (String.length value - String.length prefix)
    in
    match J.of_string_result json with
    | Error _ -> None
    | Ok image -> (
        match J.find "dimensions" image with
        | Some (J.Array [ J.Number w; J.Number h ]) -> (
            match (int_of_string_opt w, int_of_string_opt h) with
            | Some w, Some h when w <> 0 && h <> 0 -> Some (w, h)
            | _ -> None)
        | _ -> None)

(* externalize_with_db decision core: given inline slots
   (prefix, encoded_len, decoded_len option, digest
   option) in visit order, decide batching exactly as
   upstream: skip non-inline/empty/over-remaining,
   flush when staged+capacity exceeds the batch bytes,
   dedupe payloads by digest (staged bytes count once,
   at first sight), remaining decrements per slot.
   Returns (batches of digests, accepted slot indexes). *)
type externalize_slot = {
  es_inline : bool;
  es_encoded_len : int;
  es_decoded_len : int option;
  es_digest : string option;
}

let base64_decoded_len_estimate encoded_len =
  encoded_len / 4 * 3 + 3

let externalize_plan slots =
  let remaining = ref Fs.max_record_image_bytes in
  let staged_bytes = ref 0 in
  let payloads = ref [] in
  let batches = ref [] in
  let accepted = ref [] in
  let seen_digests = ref [] in
  List.iteri
    (fun index slot ->
      if slot.es_inline then begin
        let capacity = base64_decoded_len_estimate slot.es_encoded_len in
        if slot.es_encoded_len <> 0 && capacity <= !remaining then begin
          if
            !payloads <> []
            && !staged_bytes + capacity > Fs.image_write_batch_bytes
          then begin
            batches := List.rev !payloads :: !batches;
            payloads := [];
            staged_bytes := 0
          end;
          match (slot.es_decoded_len, slot.es_digest) with
          | Some decoded_len, Some digest ->
              remaining := !remaining - decoded_len;
              if not (List.mem digest !seen_digests) then begin
                seen_digests := digest :: !seen_digests;
                staged_bytes := !staged_bytes + decoded_len;
                payloads := digest :: !payloads
              end;
              accepted := index :: !accepted
          | _ -> ()
        end
      end)
    slots;
  if !payloads <> [] then
    batches := List.rev !payloads :: !batches;
  (List.rev !batches, List.rev !accepted)

(* restore_fields decision core: per reference field,
   outcome given parse result + store result.
   Replay-source parse/store-InvalidData failures count
   as invalid_replay_sources; other parse errors and
   InvalidData store errors abort; missing store/bytes
   mark the digest unavailable; already-unavailable
   digests and cached variants short-circuit. *)
type hydrate_outcome =
  | Hydrate_restored
  | Hydrate_cached_variant
  | Hydrate_unavailable
  | Hydrate_invalid_replay
  | Hydrate_abort of string
  | Hydrate_skip

type hydrate_field = {
  hf_is_reference : bool;
  hf_is_replay : bool;
  hf_parse : (string * string, string) result option;
      (* None = not a reference payload (Ok(None)) *)
  hf_store : [ `No_store | `Missing | `Invalid_data | `Bytes | `Error ];
}

let hydrate_plan fields =
  let unavailable_digests = ref [] in
  let invalid_replay_sources = ref 0 in
  let cached = ref [] in
  let outcomes = ref [] in
  let aborted = ref None in
  List.iter
    (fun field ->
      if !aborted <> None then outcomes := Hydrate_skip :: !outcomes
      else if not field.hf_is_reference then
        outcomes := Hydrate_skip :: !outcomes
      else
        match field.hf_parse with
        | None -> outcomes := Hydrate_skip :: !outcomes
        | Some (Error e) ->
            if field.hf_is_replay then begin
              incr invalid_replay_sources;
              outcomes := Hydrate_invalid_replay :: !outcomes
            end
            else begin
              aborted := Some e;
              outcomes := Hydrate_abort e :: !outcomes
            end
        | Some (Ok (digest, _prefix)) ->
            if List.mem digest !unavailable_digests then
              outcomes := Hydrate_unavailable :: !outcomes
            else if List.mem digest !cached then
              outcomes := Hydrate_cached_variant :: !outcomes
            else
              (match field.hf_store with
               | `No_store | `Missing | `Error ->
                   unavailable_digests := digest :: !unavailable_digests;
                   outcomes := Hydrate_unavailable :: !outcomes
               | `Invalid_data ->
                   if field.hf_is_replay then begin
                     incr invalid_replay_sources;
                     outcomes := Hydrate_invalid_replay :: !outcomes
                   end
                   else begin
                     aborted := Some "invalid data";
                     outcomes :=
                       Hydrate_abort "invalid data" :: !outcomes
                   end
               | `Bytes ->
                   cached := digest :: !cached;
                   outcomes := Hydrate_restored :: !outcomes))
    fields;
  ( List.rev !outcomes,
    List.rev !unavailable_digests,
    !invalid_replay_sources,
    !aborted )

(* ================= permissions materialize delta ================= *)

module Aux = Codex_protocol_auxiliary_types
module Models = Codex_models

let project_roots_glob_prefix = Aux.project_roots_glob_pattern_prefix

(* PathConvention::home_relative_suffix, POSIX convention:
   "~" or "~/..."; named-user "~someone/..." is not
   home-relative. *)
let home_relative_suffix subpath =
  Codex_permissions_materialization.home_relative_suffix ~windows:false subpath

(* materialize_project_roots_with_path_uris over policy
   JSON: decode to the typed policy, run the transcribed
   try-materialize (ProjectRoots specials and
   codex-project-roots:// globs expand per root; a Deny
   whose subpath is home-relative under a root convention,
   or an unresolvable write, clears ALL grants to
   restricted-empty; an unresolvable non-write falls back
   to Deny at the root), and re-encode in the canonical
   policy JSON shape. An undecodable policy is returned
   unchanged (upstream callers hold the typed value). *)
let materialize_project_roots_with_path_uris policy workspace_roots =
  match Models.fs_policy_of_json policy with
  | Error _ -> policy
  | Ok typed ->
      Models.fs_policy_to_json
        (Codex_permissions_materialization.materialize_project_roots_with_roots workspace_roots typed)

(* ================= census tables (registration) ================= *)

type census_entry = {
  ce_upstream : string;
  ce_occx : string;
  ce_status : string; (* transcribed | modelled | deferred *)
}

let census_error_rs =
  [ { ce_upstream = "CodexErr::new/details/subreason/with_subreason";
      ce_occx = "Codex_protocol_error_state_decisions.codex_err_new/ce_*";
      ce_status = "transcribed" };
    { ce_upstream = "requires_http_fallback/retry_delay/retry_after/server_retry_delay/with_retry_after";
      ce_occx = "Codex_protocol_error_state_decisions.codex_err_*";
      ce_status = "transcribed" };
    { ce_upstream = "to_codex_protocol_error/to_error_event/http_status_code_value";
      ce_occx = "Codex_protocol_error_state_decisions.codex_err_*";
      ce_status = "transcribed" };
    { ce_upstream = "is_runtime_auth_denial/extract_error_message/get_error_message_ui";
      ce_occx = "Codex_protocol_error_state_decisions";
      ce_status = "transcribed" };
    { ce_upstream = "unit/tuple constructors + InvalidImageRequest()";
      ce_occx = "Codex_pubfn_census_audit.err_*";
      ce_status = "transcribed" };
    { ce_upstream = "Debug/Display/downcast_ref/From<&CodexErr> kind";
      ce_occx = "codex_pubfn_census_audit.codex_err_debug/downcast/kind";
      ce_status = "modelled" } ]

let census_retained =
  [ { ce_upstream = "RetainedContext::new/retains_*/elastic_*/empty_with_same_limits/fixed_message_view";
      ce_occx = "Codex_history.retained_context_new/rc_*";
      ce_status = "transcribed" };
    { ce_upstream = "accepted_file_audio/sender_user_messages/record_sender_user_messages/reserve_order";
      ce_occx = "Codex_history.rc_*";
      ce_status = "transcribed" };
    { ce_upstream = "verified_answers*/user_messages_complete/has_missing/mark_incomplete/has_inherited/ordered_entries";
      ce_occx = "Codex_history.rc_*";
      ce_status = "transcribed" };
    { ce_upstream = "record_user_message/recover_user_message_excerpts/record/record_and_capture";
      ce_occx = "Codex_history.rc_record_*";
      ce_status = "transcribed" };
    { ce_upstream = "restore/retain_answers/rollback/restore_source_revision";
      ce_occx = "Codex_history.rc_*";
      ce_status = "transcribed" };
    { ce_upstream = "record_assistant_message/has_omitted_assistant_messages";
      ce_occx = "Codex_history.rc_*";
      ce_status = "transcribed" };
    { ce_upstream = "ReconciledRetainedContext::new/ordered_entries/unmatched_user_messages";
      ce_occx = "Codex_history.reconciled_*";
      ce_status = "transcribed" };
    { ce_upstream = "MessageRetention::saved";
      ce_occx = "codex_pubfn_census_audit.message_retention_saved";
      ce_status = "transcribed" };
    { ce_upstream = "RetainedInputSource::acceptance_order/From<metadata>";
      ce_occx = "Codex_history.retained_source_acceptance_order + r21 delta";
      ce_status = "transcribed" };
    { ce_upstream = "RetainedContext::source (ptr identity)";
      ce_occx = "codex_pubfn_census_audit.retained_context_source";
      ce_status = "modelled" } ]

let census_rollout_image =
  [ { ce_upstream = "RolloutImageFields::{data_urls,base64,rollout,function_output}";
      ce_occx = "Codex_rollout_filesystem.*_image_slots";
      ce_status = "transcribed" };
    { ce_upstream = "UnavailableRolloutImages::{is_empty,replace_in_rollout}";
      ce_occx = "Codex_rollout_filesystem.unavailable_images_*/replace_unavailable_*";
      ce_status = "transcribed" };
    { ce_upstream = "rollout_image_references/rollout_items_contain_externalizable_images";
      ce_occx = "Codex_rollout_filesystem.rollout_image_reference_slots/rollout_items_contain_externalizable_images";
      ce_status = "transcribed" };
    { ce_upstream = "encode_rollout_line/decode/discard_untrusted_references";
      ce_occx = "Codex_rollout_filesystem.encode/decode_rollout_line_images";
      ce_status = "transcribed" };
    { ce_upstream = "externalize_rollout_images/hydrate_rollout_image_fields (store IO)";
      ce_occx = "Codex_state_db store + r21 externalize/hydrate_plan";
      ce_status = "modelled" };
    { ce_upstream = "rollout_image_dimensions";
      ce_occx = "codex_pubfn_census_audit.rollout_image_dimensions";
      ce_status = "transcribed" } ]

let census_permissions_materialize =
  [ { ce_upstream = "materialize_project_roots_with_workspace_roots";
      ce_occx = "Codex_permissions_materialization.materialize_project_roots";
      ce_status = "transcribed" };
    { ce_upstream = "materialize_project_roots_with_path_uris";
      ce_occx = "codex_pubfn_census_audit.materialize_project_roots_with_path_uris";
      ce_status = "modelled" } ]
