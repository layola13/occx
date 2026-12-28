(* Completeness deepening round 64 (appserver line, dispatch
   round 63): executable decision core for the remaining
   non-platform census entries:
   process_exec_processor_tests.rs (slow client writes still
   deliver the whole post-exit tail; an inherited pipe gets one
   shared drain grace, not one per chunk; a capped stderr
   reader closes on timeout while stdout stays open),
   command_exec.rs (cancellation expiration keeps the process
   alive until explicit terminate, then a nonzero exit),
   otel.rs (account switch reloads log/trace/metric collectors
   to the new endpoint, preserves the parent trace context and
   collector headers, and can enable a trace exporter that was
   disabled at startup), dynamic_tool_audio_tests.rs (local,
   injected, uploaded and mixed audio reach the first guardian
   review only as transcripts, gated by the thread override),
   realtime_conversation.rs (accepted steering seals the
   realtime transcript segment before the steering item,
   rejected steering does not; promoted inline artifacts are
   persisted before their final item; a delegated shell turn
   returns one function-call output; sideband audio is not
   blocked by a gated delegated turn),
   realtime_transcript_tests.rs (handoff transcripts reconcile
   a final that expands or lags the live deltas without
   changing the live notifications), realtime_voice_backend_
   tests.rs (voice-backend start requires host opt-in, routes
   only its own call, defaults to v3, sends Desktop history
   only for live_ calls and preserves ordinary start),
   user_verification.rs + user_verification_mcp.rs (methods
   require experimental opt-in, stdio requires initialization
   before challenge validation, an MCP round trip in full
   access still requires the proof and discards untrusted
   meta), user_verification_activation_tests.rs (initialize
   owns advertisement and eligibility: in-process codex-tui or
   stdio Codex Desktop, opt-in and provider support),
   user_verification_cancel_context_tests.rs (cancel signals
   only matching native request contexts, never the cancel
   itself or turn/start; a proof cancelled while queued is
   replaced by the error and the context is cleaned up),
   user_verification_cancel_tests.rs (cancel is registered
   before native dispatch, cannot target another connection
   or id type, stops native work and frees the worker),
   user_verification_ownership_tests.rs (one owner receives
   and resolves the verification, disconnect during
   registration leaves no callback, no connected app leaves
   no pending callback, an account switch during the
   eligibility wait does not reassign it),
   user_verification_rpc_tests.rs (disconnect and dropped
   caller cancel native work and release the single slot),
   user_verification_tests.rs (enrollment reuses the key,
   status/delete have no signing effects, a cancelled
   operation cannot create a key), schema_generator.rs (the
   exporter runs the fixture writer on an 8 MiB stack and
   propagates panics), thread_resume_account_tests.rs (a
   loaded thread denied under another account recovers after
   switching back, session meta unchanged), turn_cost_otel.rs
   (ChatGPT turn cost reaches OTLP once with turn/conversation/
   auth attributes after settlement queries),
   prompt_prefix.rs + resume_tests.rs (same catalog and inputs
   give a byte-identical model prefix; resume retains the
   prefix and appends only the changed tool declaration),
   thread_environments.rs (environments follow the loaded
   selection, an empty turn selection reports [], unloaded
   reads report null, a late subscriber reads the selection),
   thread_resume_network_tests.rs (cold resume restores live
   proxy grants and persists new approvals),
   thread_unload.rs (idle unload finishes while writer
   coordination is locked and the thread resumes after),
   view_image.rs (fresh-context subagents and the guardian
   reviewer inherit a disabled view_image while keeping MCP
   and execution tools), fs/unique_directory.rs (a non-UTF8
   redirect target is rejected before claiming a directory)
   (openai/codex 52baeae).  Pure decisions, gates, counts and
   wire shapes are transcribed; live model turns, sockets,
   native biometric prompts, OTLP collectors and websocket
   sidebands stay behind these decisions.  The 22 remaining
   blocked entries are windows/macOS platform arms.  Overlap
   registered only: ococ has no app-server user-verification,
   realtime observer, otel reload or thread-environment
   surface; no ococ code linked.  Production deviations fixed
   this round: userVerification status/unavailable/verify/
   cancel shapes (providerUnavailable, -32603 typed data,
   base64url challenge bounds with empty description allowed,
   cancel requestId validation); voice-backend observer gate
   runs before thread lookup (host opt-in and v3 wording);
   thread environments report the explicit selection instead
   of always local/cwd; fs/createUniqueDirectory validates
   inputs and the resolveSymlinksThrough boundary (including
   non-UTF8 resolved targets) before claiming, with the
   numbered-then-five-UUID candidate rule. *)

let transcribed_modules =
  [
    ("app-server/src/request_processors/process_exec_processor_tests.rs", 234);
    ("app-server/src/command_exec.rs", 1109);
    ("app-server/tests/suite/v2/otel.rs", 363);
    ("app-server/tests/suite/v2/dynamic_tool_audio_tests.rs", 290);
    ("app-server/tests/suite/v2/realtime_conversation.rs", 4951);
    ("app-server/tests/suite/v2/realtime_transcript_tests.rs", 215);
    ("app-server/tests/suite/v2/realtime_voice_backend_tests.rs", 233);
    ("app-server/tests/suite/v2/user_verification.rs", 238);
    ("app-server/tests/suite/v2/user_verification_mcp.rs", 223);
    ("app-server/src/user_verification_activation_tests.rs", 127);
    ("app-server/src/user_verification_cancel_context_tests.rs", 127);
    ("app-server/src/user_verification_cancel_tests.rs", 172);
    ("app-server/src/user_verification_ownership_tests.rs", 312);
    ("app-server/src/user_verification_rpc_tests.rs", 228);
    ("app-server/src/user_verification_tests.rs", 197);
    ("app-server-protocol/schema_generator.rs", 17);
    ("app-server/tests/suite/v2/thread_resume_account_tests.rs", 253);
    ("app-server/tests/suite/v2/turn_cost_otel.rs", 325);
    ("app-server/tests/prompt_prefix.rs", 374);
    ("app-server/tests/prompt_prefix/resume_tests.rs", 175);
    ("app-server/tests/suite/v2/thread_environments.rs", 232);
    ("app-server/tests/suite/v2/thread_resume_network_tests.rs", 327);
    ("app-server/tests/suite/v2/thread_unload.rs", 117);
    ("app-server/tests/suite/v2/view_image.rs", 276);
    ("app-server/tests/suite/v2/fs/unique_directory.rs", 223);
  ]

let starts_with prefix s =
  String.length s >= String.length prefix
  && String.sub s 0 (String.length prefix) = prefix

(* ---------- process output drain / command exec ---------- *)

(* collect_spawn_process_output: the drain grace is one shared
   deadline from process exit.  A chunk already queued is
   delivered however slow the client write is (each write may
   take twice the grace); a descendant holding the pipe open
   does not restart the deadline per chunk, and expiry marks
   the capture incomplete. *)
let drain_deadline_ms ~exit_ms ~grace_ms = exit_ms + grace_ms

let drain_chunk_delivered ~queued_ms ~deadline_ms = queued_ms <= deadline_ms

let slow_write_drops_tail ~write_ms:_ ~grace_ms:_ = false

let inherited_pipe_restarts_grace = false

let drain_output_incomplete ~pipe_open_at_deadline ~cap_reached =
  pipe_open_at_deadline && not cap_reached

(* A capped stream keeps exactly the cap bytes, reports
   capReached, closes its OS reader on the genuine timeout so
   the descendant observes a closed pipe, and leaves the
   sibling stdout reader open. *)
let capped_capture_text ~cap text =
  if String.length text <= cap then text else String.sub text 0 cap

let capped_reader_closes_on_timeout = true
let sibling_stream_stays_open = true

(* ExecExpiration::Cancellation: no default timeout fires; the
   command stays active (no response within the probe window)
   until command/exec/terminate, whose deferred response has a
   nonzero exit code and empty stdout. *)
type expiration = Default_timeout | Cancellation | Timeout_ms of int

let expiration_fires_without_terminate = function
  | Cancellation -> false
  | Default_timeout | Timeout_ms _ -> true

let terminated_exit_code_nonzero = true
let terminated_stdout = ""

(* ---------- otel account switch / turn cost ---------- *)

(* otel_reloader: an account switch rebuilds the collectors
   from the new config/requirements; logs carry the new
   account identity to the new endpoint, the TRACEPARENT
   parent trace id survives the reload, log requests keep the
   configured collector header, and thread-start metrics
   (codex.thread.started with is_worktree) reach the new
   metrics endpoint.  A trace exporter disabled at startup
   exports nothing until requirements enable it and the
   account switch reloads. *)
let otel_reloaded_event = "codex.app_server.otel_reloaded"
let otel_collector_header = ("x-collector-key", "test-collector-key")
let otel_thread_started_metric = "codex.thread.started"
let otel_thread_started_tag = "is_worktree"

let otel_trace_exported ~exporter_enabled ~reloaded_after_switch =
  exporter_enabled && reloaded_after_switch

let otel_endpoint_after_switch ~initial:_ ~next = next
let otel_trace_context_preserved = true

(* Turn cost: settlement queries include settled response ids,
   run again after the 301s timer advance (two queries for the
   one turn), and record exactly one codex.turn.cost_microusd
   point attributed by turn.id / conversation.id / auth_mode;
   a second timer advance does not duplicate the point. *)
let turn_cost_metric = "codex.turn.cost_microusd"
let turn_cost_include_settled = true
let turn_cost_query_count = 2
let turn_cost_point_count = 1
let turn_cost_timer_advance_secs = 301
let turn_cost_attributes = [ "turn.id"; "conversation.id"; "auth_mode" ]
let turn_cost_auth_mode = "Chatgpt"

let turn_cost_query_threads ~thread_id ~turn_id =
  [ (thread_id, [ turn_id ]) ]

(* ---------- guardian audio transcription ---------- *)

type recording = Local | Injected | Uploaded | Mixed

(* enabled = thread override when present, else the startup
   feature.  Inline audio (local/injected/mixed) is
   transcribed before the first parent request, tool audio
   before the review, and a later manual turn's local audio
   is captured too: 2*enabled + (enabled && has_inline)
   transcription calls.  Uploaded file audio has no inline
   bytes, so a mixed turn warns that at least one recording
   has no transcript.  Transcripts appear only in the
   guardian review (x-openai-subagent: guardian), never in a
   parent request. *)
let guardian_audio_enabled ~startup_enabled ~thread_override =
  Option.value thread_override ~default:startup_enabled

let recording_has_inline = function Uploaded -> false | _ -> true
let recording_has_file = function Mixed | Uploaded -> true | _ -> false

let transcription_calls ~enabled ~recording =
  (2 * if enabled then 1 else 0)
  + if enabled && recording_has_inline recording then 1 else 0

let guardian_missing_transcript_notice recording = recording = Mixed

let guardian_speech_entries ~enabled ~recording ~turn_id ~call_id
    ~user_text ~tool_text =
  (if enabled && recording_has_inline recording then
     [
       Printf.sprintf "audio transcript (recording submitted on user turn %S): %S"
         turn_id user_text;
     ]
   else [])
  @
  if enabled then
    [ Printf.sprintf "tool audio transcript (call %S): %S" call_id tool_text ]
  else []

let guardian_review_subagent = "guardian"
let parent_request_contains_transcript = false
let guardian_audio_model_requests = 5

(* ---------- realtime timeline / delegated tool ---------- *)

type steer_outcome = Steer_accepted | Steer_rejected

(* Only accepted steering seals the active transcript segment;
   empty input and a stale expected turn id are rejected
   (-32600) and speech after a rejection joins the same
   segment.  The sealed segment precedes the steering item in
   the timeline.  Inline artifacts are promoted while
   streaming, before their final item; session-started items
   carry realtime-session-start:{session} ids, other realtime
   items UUIDv7.  A bounded timeline page still reports the
   active realtime session at page start. *)
let steer_seals_transcript = function
  | Steer_accepted -> true
  | Steer_rejected -> false

let steer_rejection_code = -32600

let transcript_before_steering ~transcript_index ~steering_index =
  transcript_index < steering_index

let promoted_artifact_order = [ "promotion"; "artifact" ]

let realtime_session_started_id session_id =
  "realtime-session-start:" ^ session_id

let realtime_item_id_is_uuid_v7 version = version = 7

(* Delegated v2 tool call: the sideband background_agent call
   starts a delegated turn; its shell tool runs to completion,
   the output reaches the follow-up Responses request, and
   realtime receives a progress update then exactly one
   function-call output for the original call id.  Sideband
   audio deltas fan out while the delegated turn is gated;
   the function-call output follows the audio. *)
let delegated_progress_before_output = true
let delegated_function_call_output_count = 1
let sideband_audio_blocked_by_delegated_turn = false

let delegated_order ~audio_before_release =
  if audio_before_release then [ "audio"; "progress"; "functionCallOutput" ]
  else [ "progress"; "functionCallOutput" ]

(* ---------- realtime transcript reconciliation ---------- *)

(* Live delta/done notifications are forwarded verbatim.  The
   handoff active transcript reconciles the assistant final
   against the concatenated deltas: a final that expands the
   partial replaces it; a delayed final that is a prefix of
   newer speech keeps the newer speech appended. *)
let reconcile_assistant_transcript ~deltas ~final =
  let spoken = String.concat "" deltas in
  if starts_with spoken final then final
  else if starts_with final spoken then spoken
  else final ^ spoken

let handoff_delegation_text ~input ~user ~assistant =
  Printf.sprintf
    "<realtime_delegation>\n  <input>%s</input>\n  <transcript_delta>user: %s\nassistant: %s</transcript_delta>\n</realtime_delegation>"
    input user assistant

let live_notifications_rewritten_by_reconciliation = false

(* ---------- voice backend ---------- *)

(* Host opt-in is the CODEX_VOICE_BACKEND_URL endpoint (or the
   trusted live gateway for live_ calls); without it, or with
   an external non-loopback endpoint, start fails -32600 with
   a Voice Backend message before the thread is loaded.  An
   omitted version defaults to v3 for the observer while an
   ordinary start keeps the configured version; the observer
   connects to {endpoint}/{callId} with openai-alpha
   quicksilver=v2 plus thread-id / voice-session-id headers,
   sends session.history only for live_ Desktop calls, never
   touches the ordinary sideband, and a later ordinary
   existingCall start still routes to the ordinary endpoint
   (/v1/live/{call} for explicit v3, the quicksilver query
   form otherwise) without creating another TC session. *)
let voice_backend_env = "CODEX_VOICE_BACKEND_URL"
let voice_backend_alpha_header = ("openai-alpha", "quicksilver=v2")

let voice_backend_observer_version version =
  Option.value version ~default:"v3"

let voice_backend_history_sent ~call_id = starts_with "live_" call_id

let voice_backend_sideband_path ~endpoint_path ~call_id =
  endpoint_path ^ "/" ^ call_id

let ordinary_existing_call_path ~version ~call_id =
  match version with
  | Some _ -> "/v1/live/" ^ call_id
  | None -> "/v1/realtime?intent=quicksilver&call_id=" ^ call_id

let voice_backend_touches_ordinary_sideband = false
let existing_call_creates_tc_session = false

(* ---------- user verification ---------- *)

let verification_methods =
  [
    "userVerification/status";
    "userVerification/enroll";
    "userVerification/delete";
    "userVerification/verify";
    "userVerification/cancel";
  ]

(* Every method is experimental: without the opt-in the error
   is -32600 "{method} requires experimentalApi capability"
   with no data.  Before initialize the answer is -32600
   "Not initialized" ahead of any challenge validation. *)
let verification_experimental_error method_name =
  (-32600, method_name ^ " requires experimentalApi capability")

let verification_not_initialized_error = (-32600, "Not initialized")

(* Typed error data: invalidRequest is -32602, every other
   category -32603; data is {type, reason} with no native
   diagnostics. *)
let verification_error_code = function
  | "invalidRequest" -> -32602
  | _ -> -32603

let verification_unavailable =
  ( -32603,
    "User verification is not available in this build or account.",
    ("unavailable", "providerUnavailable") )

let verification_cancelled_error =
  (-32603, "User verification was cancelled.", ("cancelled", "interrupted"))

let verification_status_without_provider =
  (None, Some "providerUnavailable", Some (let _, message, _ = verification_unavailable in message))

(* adapter validate(): challenge is unpadded base64url of
   1..4096 bytes (encoded length at most 5462), title 1..256
   bytes, description at most 4096 bytes and may be empty. *)
let base64url_value = function
  | 'A' .. 'Z' as c -> Some (Char.code c - Char.code 'A')
  | 'a' .. 'z' as c -> Some (Char.code c - Char.code 'a' + 26)
  | '0' .. '9' as c -> Some (Char.code c - Char.code '0' + 52)
  | '-' -> Some 62
  | '_' -> Some 63
  | _ -> None

let decode_base64url_no_pad s =
  let n = String.length s in
  if n mod 4 = 1 then None
  else
    let buf = Buffer.create (n * 3 / 4 + 3) in
    let rec go i acc bits =
      if i = n then
        if bits >= 8 then None else Some (Buffer.contents buf)
      else
        match base64url_value s.[i] with
        | None -> None
        | Some value ->
            let acc = (acc lsl 6) lor value in
            let bits = bits + 6 in
            if bits >= 8 then begin
              let bits = bits - 8 in
              Buffer.add_char buf
                (Char.chr ((acc lsr bits) land 0xff));
              go (i + 1) (acc land ((1 lsl bits) - 1)) bits
            end
            else go (i + 1) acc bits
    in
    go 0 0 0

let verification_challenge_valid ~challenge ~title ~description =
  String.length challenge <= 5462
  && String.length title >= 1
  && String.length title <= 256
  && String.length description <= 4096
  &&
  match decode_base64url_no_pad challenge with
  | Some bytes ->
      String.length bytes >= 1 && String.length bytes <= 4096
  | None -> false

(* Cancel params are a closed struct: exactly requestId, an
   integer or string id.  Unknown or finished ids still
   acknowledge {} and never cancel the next operation. *)
type request_id = Integer_id of int | String_id of string

let verification_cancel_params_valid fields =
  match fields with
  | [ ("requestId", Integer_id _) ] -> true
  | [ ("requestId", String_id _) ] -> true
  | _ -> false

let verification_cancel_ack = "{}"

(* Activation: advertisement in the elicitation extension and
   response eligibility share one gate -- (in-process,
   codex-tui) or (stdio, Codex Desktop), experimental opt-in,
   provider supported.  A proof from another connection does
   not resolve the request; with no eligible connection the
   request errors and nothing is sent. *)
type connection_origin = In_process | Stdio | Web_socket | Remote_control

let verification_eligible ~origin ~client_name ~opt_in ~supported =
  opt_in && supported
  &&
  match (origin, client_name) with
  | In_process, "codex-tui" -> true
  | Stdio, "Codex Desktop" -> true
  | _ -> false

let verification_extension_id = "openai/elicitation"
let verification_extension_settings = {|{"userVerification":{}}|}

(* Cancel context matching: connection and typed id must both
   match, and only native operation methods are signalled --
   never userVerification/cancel itself or turn/start.  The
   context survives the cancel (count stays 1) until the
   connection closes; a proof whose send is queued behind a
   full outbound channel is rechecked at enqueue, so a cancel
   landing in the queue replaces the proof with the cancelled
   error and the context is removed either way. *)
let verification_cancel_signals ~method_name ~target_connection
    ~target_request ~connection ~request =
  List.mem method_name
    [
      "userVerification/status";
      "userVerification/enroll";
      "userVerification/delete";
      "userVerification/verify";
    ]
  && target_connection = connection && target_request = request

let verification_context_count_after_cancel = 1
let verification_context_count_after_close = 0
let queued_proof_rechecked_at_enqueue = true

(* Registration before dispatch: a cancel issued before the
   spawned RPC handler is polled still wins and the native
   provider is never called.  The worker slot is held until
   native exit (concurrent operations fail providerError),
   then released; disconnect and a dropped caller both cancel
   the native work and release the slot. *)
let verification_worker_permits = 1
let verification_provider_calls_when_cancelled_early = 0

let verification_concurrent_error =
  "Another user verification operation is still running."

(* Ownership: the request is delivered to the one eligible
   owner even when listed after other connections; other
   connections can neither resolve nor error it, and replay
   to a late connection does not redeliver it.  Owner
   disconnect cancels; disconnect during registration leaves
   no callback and no request; an empty connection set leaves
   no pending callback; an account switch while waiting for
   the eligibility lock errors instead of reassigning, and a
   switch-back proof is rejected before the watcher runs
   because the auth revision moved. *)
let verification_owner ~eligible ~candidates =
  List.find_opt (fun id -> List.mem id eligible) candidates

let verification_replay_redelivers = false
let verification_no_app_pending_callbacks = 0
let verification_account_switch_reassigns = false
let verification_proof_after_auth_revision_change_accepted = false

(* Local key lifecycle: enroll creates once and reuses,
   returning credentialId/algorithm/publicKey; status reports
   the credential with null unavailable fields; delete is {}
   and idempotent; none of status/delete signs.  A guard
   cancelled before ensure_key creates no key and answers the
   cancelled error. *)
let verification_algorithm = "ecdsaP256Sha256X962"

let verification_enroll_created ~existing_key = not existing_key
let verification_status_signs = false
let verification_delete_signs = false
let cancelled_enroll_creates_key = false

(* MCP round trip: even in full access (approval never,
   permission profile disabled) the codex_apps tool call
   blocks on the openai/userVerification elicitation; only
   the accepted proof {credentialId, signature} is returned
   as {action: accept, content: proof} and untrusted meta is
   discarded. *)
let verification_mcp_server = "codex_apps"
let verification_mcp_mode = "openai/userVerification"
let verification_mcp_requires_proof_in_full_access = true
let verification_mcp_untrusted_meta_forwarded = false

(* ---------- thread environments / resume / unload ---------- *)

type thread_environment = {
  environment_id : string;
  env_cwd : string;
  runtime_workspace_roots : string list;
}

(* Loaded threads report the live selection (explicit roots
   preserved; a selection without roots defaults them to
   [cwd]); a turn/start environments override is sticky,
   including the empty selection reporting []; unloaded
   read/list report null; cold resume selects fresh defaults
   instead of reviving the old empty selection; resuming the
   loaded thread keeps its selection, which a late subscriber
   also reads. *)
let normalize_environment ~environment_id ~cwd ~roots =
  {
    environment_id;
    env_cwd = cwd;
    runtime_workspace_roots =
      (match roots with Some roots -> roots | None -> [ cwd ]);
  }

let thread_environments_reported ~loaded ~selection =
  if loaded then Some selection else None

let cold_resume_selection ~cwd =
  [
    {
      environment_id = "local";
      env_cwd = cwd;
      runtime_workspace_roots = [ cwd ];
    };
  ]

(* Resume account check: with the feature on, a loaded thread
   created by (user, account) is denied while another account
   is active and allowed again after switching back; the
   session meta creator fields never change. *)
let resume_account_allowed ~feature_enabled ~creator_account
    ~active_account =
  (not feature_enabled) || creator_account = active_account

let resume_account_meta_rewritten = false

(* Cold resume network: the live proxy is initialized from
   the restored permissions (not the managed-default
   allowlist), previously granted hosts stay granted without
   a new approval, new host approvals persist, and the
   command cannot reach the origin outside the proxy. *)
let cold_resume_proxy_from_restored_permissions = true
let cold_resume_granted_host_reapproves = false
let cold_resume_new_approval_persists = true
let direct_origin_reachable_outside_proxy = false

(* Idle unload: writer-coordination contention times cleanup
   out without keeping the thread loaded or retaining writer
   ownership -- unsubscribe answers unsubscribed, thread/
   closed fires, loaded/list is empty, and after the lock is
   released the thread resumes with its persisted turns. *)
let idle_unload_blocked_by_writer_lock = false
let idle_unload_status = "unsubscribed"
let idle_unload_loaded_list_empty = true
let resume_after_unload_turns_preserved = true

(* view_image: features.view_image=false is inherited by
   fresh-context subagents and guardian reviewer turns; MCP
   tools stay visible/searchable and executable for the
   child, and the guardian keeps exec_command/write_stdin. *)
let view_image_visible ~feature_enabled = feature_enabled

let child_tools_after_view_image_disabled tools =
  List.filter (fun tool -> tool <> "view_image") tools

let guardian_execution_tools = [ "exec_command"; "write_stdin" ]

(* ---------- prompt prefix / schema generator / fs ---------- *)

(* Prompt prefix: identical catalog and inputs produce a
   byte-identical prefix across versions (metadata stripped,
   paths normalized); only the exact registered rollout
   substitutions are accepted.  Resume on a new binary
   retains the entire previous prefix and appends exactly one
   changed spawn_agent declaration after it. *)
let prompt_prefix_metadata_stripped = true
let prompt_prefix_same_inputs_identical = true
let resume_appended_declaration_count = 1
let resume_prefix_retained = true

(* schema_generator main: schema derives stay enabled under
   --cfg=test without the libtest harness; the fixture writer
   runs on an 8 MiB stack thread and a panic is resumed, not
   swallowed. *)
let schema_generator_stack_bytes = 8 * 1024 * 1024
let schema_generator_panic_swallowed = false
let schema_generator_env_driven = true

(* fs/createUniqueDirectory redirect boundary: only the
   explicitly named resolveSymlinksThrough prefix may be
   redirected; the resolved prefix must be UTF-8
   representable before any candidate is claimed, otherwise
   -32600 with directoryClaimAttempted=false and the target
   untouched.  Candidates are base, base-2..base-100, then
   five UUID suffixes. *)
let unique_directory_claim_attempted_on_prepare_error = false
let unique_directory_prepare_error_code = -32600
let unique_directory_numbered_candidates = 99
let unique_directory_uuid_candidates = 5
let unique_directory_base_name_max_bytes = 218
let unique_directory_children_max = 16

let is_valid_utf8 s =
  let n = String.length s in
  let rec go i =
    if i >= n then true
    else
      let c = Char.code s.[i] in
      if c < 0x80 then go (i + 1)
      else if c >= 0xc2 && c <= 0xdf then cont i 1 0x80
      else if c >= 0xe0 && c <= 0xef then cont i 2 0x800
      else if c >= 0xf0 && c <= 0xf4 then cont i 3 0x10000
      else false
  and cont i extra min_value =
    if i + extra >= n then false
    else
      let rec read j acc =
        if j > extra then
          acc >= min_value && acc <= 0x10ffff
          && not (acc >= 0xd800 && acc <= 0xdfff)
          && go (i + extra + 1)
        else
          let c = Char.code s.[i + j] in
          if c land 0xc0 <> 0x80 then false
          else read (j + 1) ((acc lsl 6) lor (c land 0x3f))
      in
      read 1 (Char.code s.[i] land (0x7f lsr (extra + 1)))
  in
  go 0

let unique_directory_redirect_accepted ~resolved_prefix =
  is_valid_utf8 resolved_prefix
