(* Semantic round 19 (T8 appserver): COVERAGE long tail item by item --
   bespoke event handling arms, message-processor admission +
   connection RPC gate + request serialization queues, MCP tool
   catalog binding/startup decisions, remote-client endpoint/auth/
   compression/event-queue rules, websocket-auth settings/JWT claim
   validation, cloud account-plugins/model-defaults/project/preview/
   realtime-close folds, feedback diagnostics/upload retry rules and
   test-client plugin-analytics validation, crate goldens semantics,
   precision corners, and the differential-loop scan registry
   extension (registration only).
   Every item is an executable pure fold / decision function / ordered
   plan: nothing spawns a process or thread, opens a socket, dials
   remote/cloud, reads a secret file, uploads feedback, or runs a
   login/dialogue flow (12h hard rule to 2026-12-24 07:36 CST); live
   execution and differential execution stay deferred past the hard
   rule.  All 1:1 first, masking later (user rule): upstream embedded
   constants/endpoints/env names in scope are copied verbatim into
   code below; no credential value exists in this surface, so none
   is registered (upstream test fixtures carrying example proxy
   credentials are deliberately not transcribed).

   Upstream (openai/codex 52baeae):
   - Bespoke       app-server/src/bespoke_event_handling.rs
   - Message       app-server/src/message_processor.rs,
                     connection_rpc_gate.rs,
                     request_serialization.rs, outgoing_message.rs
   - Mcp_catalog   codex-mcp/src/connection_manager/
                     tool_catalog.rs
   - Remote_client app-server-remote-client/src/{lib,remote,
                     remote_websocket,websocket_compression,
                     event_queue}.rs, websocket-auth/src/lib.rs
   - Cloud         app-server-client/src/cloud_backend/
                     {account_plugins,model_defaults,cloud_project,
                     preview,realtime_closes,events}.rs
   - Feedback      feedback/src/{feedback_diagnostics,upload,
                     rollout_archive}.rs,
                     app-server-test-client/src/
                     plugin_analytics_{smoke,mutation_smoke,
                     capture}.rs
   - Goldens       per-crate counts measured locally at 52baeae +
                     insta snapshot header/naming semantics
   - Differential_scan  scan registry extension mirrored in
                     COVERAGE.md; registration only, no comparison
                     executed
   - Precision     constants + ordering corners

   Reuse (iron rule, CONTRACT section 6, copy-style only, no dune
   dependency on ocaml_opencode_lib): Codex_json/Codex_rpc (ococ
   lib/json.ml accessor shape, lib/mcp.ml + lib/acp.ml JSON-RPC
   framing ancestry) for wire values and error constructors;
   Codex_appserver_thread_daemon_remote string helpers; Codex_transport websocket shape
   (ococ lib/websocket.ml ancestry) referenced for the remote-client
   plans.  ococ has no app-server bespoke handler, message processor,
   MCP catalog binder, remote client, websocket-auth policy, cloud
   backend or feedback uploader, so those bodies are new writes over
   the reused wire/error shapes. *)

module J = Codex_json
module R = Codex_rpc
module H = Codex_appserver_thread_daemon_remote

let trim = H.trim
let starts_with = H.starts_with
let ends_with = H.ends_with
let contains_sub = H.contains_sub
let clamp = H.clamp
let dedupe_preserve = H.dedupe_preserve

let split_on_char = String.split_on_char

let lowercase = String.lowercase_ascii

let eq_ci a b = lowercase a = lowercase b

let opt_map f = function None -> None | Some x -> Some (f x)

let opt_or fallback = function None -> fallback | Some x -> x

let first_some = function
  | Some x :: _ -> Some x
  | _ :: rest ->
      let rec go = function
        | [] -> None
        | Some x :: _ -> Some x
        | None :: tl -> go tl
      in
      go rest
  | [] -> None

(* ---------------------------------------------------------------- *)
(* Bespoke: bespoke_event_handling.rs arm decisions.               *)
(* ---------------------------------------------------------------- *)

module Bespoke = struct
  (* A late terminal event must preserve the newer turn's requests
     and watch status: finishes_latest_turn is true only for
     TurnComplete/TurnAborted whose turn id is the last started
     (or no turn was ever started). *)
  let finishes_latest_turn ~event_kind ~event_turn_id ~last_started =
    (event_kind = "TurnComplete" || event_kind = "TurnAborted")
    &&
    match last_started with
    | None -> true
    | Some latest -> latest = event_turn_id

  (* TurnStarted aborts pending server requests before noting the
     turn started; TurnComplete answers pending interrupts first,
     then (latest only) notes completion with the failed flag read
     from the turn summary's last_error. *)
  let turn_started_plan =
    [ "abort_pending_server_requests"; "note_turn_started";
      "track_and_send:turn/started" ]

  let turn_complete_plan ~finishes_latest ~summary_last_error =
    [ "respond_to_pending_interrupts" ]
    @ (if finishes_latest then
         [ "note_turn_completed:failed="
           ^ string_of_bool summary_last_error ]
       else [])
    @ [ "handle_turn_complete" ]

  (* Turn object built for turn/started: empty items, NotLoaded
     view, InProgress, no error/completed/duration. *)
  let turn_started_turn ~turn_id ~client_turn_id ~root_turn_id
      ~started_at =
    J.obj
      [ ("id", J.str turn_id);
        ("clientTurnId", J.opt_string client_turn_id);
        ("rootTurnId", J.opt_string root_turn_id);
        ("items", J.Array []); ("itemsView", J.str "notLoaded");
        ("error", J.null); ("status", J.str "inProgress");
        ( "startedAt",
          match started_at with None -> J.null | Some n -> J.int n );
        ("completedAt", J.null); ("durationMs", J.null) ]

  (* turn_completed_notification: a last agent message becomes the
     single Summary item; without one the view stays NotLoaded. *)
  let completed_items_view has_last_agent_message =
    if has_last_agent_message then "summary" else "notLoaded"

  (* handle_turn_complete: a recorded last_error flips the terminal
     status to Failed and drops the last agent message; otherwise
     Completed with the message carried through.  Interrupted
     always drops the message and maps the abort error. *)
  let turn_complete_outcome ~last_error =
    match last_error with
    | Some _ -> ("failed", true, false)
    | None -> ("completed", false, true)

  let turn_interrupted_outcome = ("interrupted", false)

  (* respond_to_pending_interrupts extracts only entries for this
     turn id (extract_if), preserving order, and answers each with
     an empty TurnInterruptResponse. *)
  let pending_interrupts_for ~event_turn_id pending =
    List.filter_map
      (fun (turn_id, request_id) ->
        if turn_id = event_turn_id then Some request_id else None)
      pending

  (* McpStartupUpdate status mapping; Failed carries error and
     failure_reason through, the other arms clear both. *)
  let mcp_startup_state = function
    | "Starting" -> ("starting", false)
    | "Ready" -> ("ready", false)
    | "Cancelled" -> ("cancelled", false)
    | "Failed" -> ("failed", true)
    | other -> (lowercase other, false)

  (* Guardian assessment: empty assessment turn id falls back to
     the event turn id; a command-starting assessment starts the
     pending command item before the review notification; strict
     review is required only while InProgress with one of the five
     review reasons; Denied/Aborted complete as Declined, TimedOut
     as Failed, InProgress/Approved never complete here. *)
  let guardian_turn_id ~assessment_turn_id ~event_turn_id =
    if assessment_turn_id = "" then event_turn_id
    else assessment_turn_id

  let strict_review_reasons =
    [ "ElevatedRisk"; "StaleScore"; "IncompatibleCompaction";
      "ScoringFailure"; "AuthorizationChanged" ]

  let strict_review_required ~status ~review_reason =
    status = "InProgress"
    &&
    match review_reason with
    | Some reason -> List.mem reason strict_review_reasons
    | None -> false

  let guardian_completion_status = function
    | "Denied" | "Aborted" -> Some "declined"
    | "TimedOut" -> Some "failed"
    | "InProgress" | "Approved" -> None
    | _ -> None

  let guardian_plan ~assessment_starts_command ~has_pending_command
      ~strict_review ~completion_status =
    (if assessment_starts_command && has_pending_command then
       [ "start_command_execution_item" ]
     else [])
    @ [ "send:guardian_auto_approval_review" ]
    @ (if strict_review then [ "send:strict_review_required" ]
       else [])
    @
    match (completion_status, has_pending_command) with
    | Some status, true ->
        [ "complete_command_execution_item:" ^ status ]
    | _ -> []

  (* Command item start is first-start only (the projection's
     in-progress set decides); completion is dropped entirely when
     no started_at_ms was observed, and its completed_at falls back
     to now_unix_timestamp_ms (guardian supplies decision time). *)
  let command_start_emits ~already_in_progress =
    not already_in_progress

  let command_complete_emits ~observed_started_at_ms =
    observed_started_at_ms <> None

  let command_completed_at ~completed_at_ms ~now_ms =
    opt_or now_ms completed_at_ms

  (* Canonical ItemCompleted side effects: command execution keeps
     the approval-time observed start over the event's; an
     Interrupted sub-agent activity and a CloseAgent collab call
     remove watches for threads the manager no longer knows. *)
  let canonical_started_at ~observed ~event_started_at_ms =
    match observed with
    | Some _ -> observed
    | None -> event_started_at_ms

  let watch_removal_targets ~item_kind ~activity_kind ~tool
      ~agent_thread_id ~receiver_thread_ids =
    match item_kind with
    | "SubAgentActivity" when activity_kind = Some "Interrupted" ->
        opt_map (fun id -> [ id ]) agent_thread_id
        |> opt_or []
    | "CollabAgentToolCall" when tool = Some "CloseAgent" ->
        receiver_thread_ids
    | _ -> []

  let remove_watch_if_missing ~get_thread_is_err = get_thread_is_err

  (* track_and_send: observe into thread state first, then strip
     media only when omit_media (notifications only; full history
     needs the original item), then send. *)
  let track_and_send_plan ~omit_media =
    [ "observe_server_notification" ]
    @ (if omit_media then [ "without_notification_media" ] else [])
    @ [ "send_server_notification" ]

  (* TokenCount: usage notification only when info maps, rate
     limits notification independently when present; both, either
     or neither may fire, usage first. *)
  let token_count_plan ~has_info ~has_rate_limits =
    (if has_info then [ "send:thread/tokenUsage/updated" ] else [])
    @
    if has_rate_limits then [ "send:account/rateLimits/updated" ]
    else []

  (* Error arms: Error notes a system error first and returns
     early when it does not affect turn status; StreamError never
     touches the summary store and always will_retry=true;
     PermissionReplyError builds a bare TurnError (no misalignment,
     no codex_error_info, no additional_details) and goes through
     handle_error_notification (will_retry=false). *)
  let error_arm_plan ~affects_turn_status =
    [ "note_system_error" ]
    @ if affects_turn_status then [ "handle_error_notification" ]
      else [ "return" ]

  let stream_error_will_retry = true
  let error_notification_will_retry = false

  let bare_turn_error message =
    J.obj
      [ ("message", J.str message); ("misalignment", J.null);
        ("codexErrorInfo", J.null); ("additionalDetails", J.null) ]

  (* handle_error only records into an existing summary; a missing
     summary silently drops the error. *)
  let handle_error_records ~summary_exists = summary_exists

  (* Arms that are deliberately swallowed for v2 clients. *)
  let swallowed_events =
    [ "ContextCompacted"; "ViewImageToolCall"; "ThreadRolledBack";
      "ThreadQueueChanged" ]

  let is_swallowed event = List.mem event swallowed_events

  (* Delta arms forward the raw event unchanged; collab/dynamic/
     exec-begin-end/review-mode arms are canonical-item only. *)
  let delta_events =
    [ "AgentMessageContentDelta"; "McpToolCallProgress";
      "PlanDelta"; "ReasoningContentDelta";
      "ReasoningRawContentDelta"; "AgentReasoningSectionBreak" ]

  let canonical_only_events =
    [ "DynamicToolCallRequest"; "DynamicToolCallResponse";
      "CollabAgentSpawnBegin"; "CollabAgentSpawnEnd";
      "CollabAgentInteractionBegin"; "CollabAgentInteractionEnd";
      "CollabWaitingBegin"; "CollabWaitingEnd"; "CollabCloseBegin";
      "CollabCloseEnd"; "CollabResumeBegin"; "CollabResumeEnd";
      "SubAgentActivity"; "ExecCommandBegin"; "ExecCommandEnd";
      "EnteredReviewMode"; "ExitedReviewMode"; "McpToolCallBegin";
      "McpToolCallEnd"; "PatchApplyBegin"; "PatchApplyEnd" ]

  (* Realtime payload arms: ResponseCreated/ResponseDone and
     ConversationItemDone/NoopRequested are no-ops; the rest map
     one-to-one onto thread/realtime notifications. *)
  let realtime_noop_payloads =
    [ "ResponseCreated"; "ResponseDone"; "ConversationItemDone";
      "NoopRequested" ]

  let realtime_notification = function
    | "HistoryItemStarted" -> Some "thread/realtime/itemAdded"
    | "HistoryTranscriptDelta" ->
        Some "thread/realtime/transcript/delta"
    | "HistoryItemCompleted" -> Some "thread/realtime/itemAdded"
    | "InputAudioSpeechStarted" ->
        Some "thread/realtime/inputAudioBuffer/speechStarted"
    | "InputTranscriptDelta" ->
        Some "thread/realtime/transcript/delta"
    | "InputTranscriptDone" -> Some "thread/realtime/transcript/done"
    | "OutputTranscriptDelta" ->
        Some "thread/realtime/transcript/delta"
    | "OutputTranscriptDone" ->
        Some "thread/realtime/transcript/done"
    | "AudioOut" -> Some "thread/realtime/outputAudio/delta"
    | "ResponseCancelled" -> Some "thread/realtime/response/cancelled"
    | "ConversationItemAdded" -> Some "thread/realtime/itemAdded"
    | "HandoffRequested" -> Some "thread/realtime/handoff/requested"
    | "Error" -> Some "thread/realtime/error"
    | _ -> None

  (* Server-request response folds.  User input: deserialize
     failure, client rejection and transport failure all degrade
     to empty answers, except a turn-transition error which
     returns without answering at all. *)
  type client_result =
    | Ok_value
    | Err_turn_transition
    | Err_client of int
    | Err_transport

  let user_input_answers ~result ~deserialize_ok =
    match result with
    | Ok_value when deserialize_ok -> `Answers
    | Ok_value -> `Empty "failed to deserialize ToolRequestUserInputResponse"
    | Err_turn_transition -> `No_reply
    | Err_client _ -> `Empty "client rejected user input request"
    | Err_transport -> `Empty "request failed"

  let user_input_submit_error = "failed to submit UserInputAnswer"

  (* Elicitation: interrupted is anything but Ok(Ok(_)); the
     permission guard drops and the listener resolves before the
     response is interpreted. *)
  let elicitation_interrupted = function
    | Ok_value -> false
    | Err_turn_transition | Err_client _ | Err_transport -> true

  let elicitation_plan =
    [ "await_receiver"; "resolve_server_request_on_thread_listener";
      "drop_permission_guard"; "interpret_response" ]

  let elicitation_error_wordings =
    [ "failed to parse typed MCP elicitation schema";
      "failed to submit ResolveElicitation";
      "failed to deserialize McpServerElicitationRequestResponse";
      "request failed with client error" ]

  (* Permissions: strict auto review is only supported for
     turn-scoped grants; invalid granted paths interrupt the turn;
     rejection and deserialize failure wordings are pinned. *)
  let strict_auto_review_error =
    "strict auto review is only supported for turn-scoped \
     permission grants"

  let strict_auto_review_ok ~scope = scope = "turn"

  let permissions_error_wordings =
    [ "failed to localize granted filesystem paths";
      "failed to interrupt turn after invalid permission paths";
      "failed to submit RequestPermissionsResponse";
      "client rejected permission request";
      "failed to deserialize PermissionsRequestApprovalResponse" ]

  (* File-change approval decision mapping and command approval:
     invalid cwd rejects the approval instead of prompting. *)
  let file_change_decision = function
    | "accept" -> Some "approved"
    | "acceptForSession" -> Some "approved_for_session"
    | "decline" -> Some "denied"
    | "cancel" -> Some "abort"
    | _ -> None

  let file_change_error_wordings =
    [ "rejected by user";
      "failed to deserialize FileChangeRequestApprovalResponse";
      "approval request failed"; "failed to submit PatchApproval" ]

  let command_approval_error_wordings =
    [ "invalid command approval cwd";
      "failed to reject invalid command approval";
      "invalid approval response";
      "client approval request failed";
      "approval response channel closed";
      "failed to submit ExecApproval" ]

  (* Warning vs GuardianWarning: only the former allows a null
     thread id.  DeprecationNotice carries summary+details with no
     thread id at all. *)
  let warning_thread_id_optional = true
  let guardian_warning_thread_id_optional = false
  let deprecation_notice_fields = [ "summary"; "details" ]

  (* TurnDiff/TurnPlanUpdated are plain forwards; update_plan is a
     todo/checklist tool, not plan-mode. *)
  let turn_diff_fields = [ "threadId"; "turnId"; "diff" ]
  let turn_plan_fields = [ "threadId"; "turnId"; "explanation"; "plan" ]

  let now_unix_timestamp_ms ~secs ~subsec_ms = (secs * 1000) + subsec_ms
end

(* ---------------------------------------------------------------- *)
(* Message: message_processor + gate + serialization queues.       *)
(* ---------------------------------------------------------------- *)

module Message = struct
  let connection_rpc_drain_timeout_secs = 30
  let drain_timeout_wording = "timed out waiting for connection RPCs to drain"
  let not_initialized_wording = "Not initialized"

  let initialize_dispatch_wording =
    "Initialize should be handled before initialized request dispatch"

  (* deserialize_client_request failures are invalid_request with
     the serde wording embedded; obsolete fields and the removed
     permissionProfile are rejected before dispatch, only on the
     three thread/turn entry methods. *)
  let invalid_request_wording err = "Invalid request: " ^ err

  let permission_profile_methods =
    [ "thread/start"; "thread/resume"; "thread/fork"; "turn/start" ]

  let reject_removed_permission_profile ~method_name ~has_field =
    if has_field && List.mem method_name permission_profile_methods
    then
      Some
        ("`permissionProfile` is no longer supported for `"
        ^ method_name
        ^ "`; use `permissions` with a named profile id instead")
    else None

  (* Session state accessors read through the initialized state;
     opts_out / experimental flags default false, client name and
     version default to the "none" sentinel in logs. *)
  let log_client_name = function None -> "none" | Some name -> name

  let request_span_name method_name =
    "app-server request: " ^ method_name

  let typed_request_span_name = "app-server typed request"
  let notification_log_prefix = "<- notification: "
  let typed_notification_log_prefix = "<- typed notification: "

  (* Dispatch guards with pinned wordings. *)
  let guard_wordings =
    [ ("environment_attach", "environment attach requires the stdio host");
      ( "thread_prediction",
        "thread/prediction/request is not implemented yet" );
      ( "mcp_event_subscription",
        "MCP event subscription was not reserved before startup" );
      ( "gateway_oauth",
        "Gateway login requires account/gatewayOAuth/changed \
         notifications" );
      ("user_verification", "matched a user-verification request");
      ("daemon_restore", "failed to restore saved daemon thread");
      ( "guardian_boards",
        "failed to delete Guardian evidence boards" ) ]

  let gateway_oauth_notification = "account/gatewayOAuth/changed"

  (* Connection lifecycle order: initialize, activate, then
     initialized dispatch; close cancels active login, clears
     thread listeners, drains background tasks, shuts threads
     down. *)
  let connection_close_plan =
    [ "cancel_active_login"; "clear_all_thread_listeners";
      "drain_background_tasks"; "shutdown_threads" ]

  let connection_open_plan =
    [ "initialize"; "activate"; "finish_json_initialize";
      "connection_initialized" ]

  (* ConnectionRpcGate: closing prevents queued handlers from
     starting while token holders finish; is_closed also trips
     when the auth ownership is no longer current.  run drops the
     future without polling after close. *)
  type gate_state = {
    accepting : bool;
    tasks_closed : bool;
    auth_current : bool option;
    inflight : int;
  }

  let gate_new =
    { accepting = true; tasks_closed = false; auth_current = None;
      inflight = 0 }

  let gate_is_closed gate =
    gate.tasks_closed
    ||
    match gate.auth_current with
    | Some current -> not current
    | None -> false

  let gate_run_admits gate = gate.accepting && not (gate_is_closed gate)

  let gate_close gate =
    { gate with accepting = false; tasks_closed = true }

  (* shutdown = close then wait; inflight only drains as started
     runs finish, late runs are dropped while waiting. *)
  let gate_shutdown_plan = [ "close"; "tasks.wait" ]

  let gate_shutdown_complete gate = gate.inflight = 0

  (* RequestSerializationQueues: scope -> (key, access).  Only
     GlobalSharedRead is shared; every other scope is exclusive.
     Connection-scoped keys embed the connection id, thread/global
     keys do not. *)
  type queue_key =
    | Global of string
    | Thread of string
    | Thread_path of string
    | Command_exec_process of int * string
    | Process of int * string
    | Fuzzy_file_search_session of string
    | Fs_watch of int * string
    | Mcp_oauth of string

  type access = Exclusive | Shared_read

  let key_from_scope ~connection_id = function
    | `Global name -> (Global name, Exclusive)
    | `Global_shared_read name -> (Global name, Shared_read)
    | `Thread thread_id -> (Thread thread_id, Exclusive)
    | `Thread_path path -> (Thread_path path, Exclusive)
    | `Command_exec_process process_id ->
        (Command_exec_process (connection_id, process_id), Exclusive)
    | `Process process_handle ->
        (Process (connection_id, process_handle), Exclusive)
    | `Fuzzy_file_search_session session_id ->
        (Fuzzy_file_search_session session_id, Exclusive)
    | `Fs_watch watch_id ->
        (Fs_watch (connection_id, watch_id), Exclusive)
    | `Mcp_oauth server_name -> (Mcp_oauth server_name, Exclusive)

  let queued_requests_gauge = "app.requests.queued"
  let queue_span_name = "app_server.serialized_request_queue"

  (* enqueue: first request for a key spawns the drain task, later
     ones just notify; background work carries no gate. *)
  let enqueue_spawns_drain ~queue_exists = not queue_exists

  (* drain fold over one key's FIFO: an exclusive head runs alone;
     a shared-read head runs with the maximal consecutive run of
     shared reads behind it, and reads arriving while that batch
     runs join it (changed notification) instead of waiting for
     the next exclusive.  Empty queue removes the key. *)
  let drain_batches accesses =
    let rec take_reads acc = function
      | Shared_read :: rest -> take_reads (Shared_read :: acc) rest
      | rest -> (List.rev acc, rest)
    in
    let rec go acc = function
      | [] -> List.rev acc
      | Exclusive :: rest -> go ([ Exclusive ] :: acc) rest
      | Shared_read :: _ as xs ->
          let batch, rest = take_reads [] xs in
          go (batch :: acc) rest
    in
    go [] accesses

  let drain_removes_key ~queue_empty = queue_empty

  (* discard_closed retains requests with no gate (background) and
     requests whose gate is still open; a shrink notifies. *)
  let discard_closed ~gate_closed_list =
    let kept =
      List.filter
        (fun gate_closed ->
          match gate_closed with Some true -> false | _ -> true)
        gate_closed_list
    in
    (kept, List.length kept <> List.length gate_closed_list)

  (* QueuedInitializedRequest::run: gated requests go through the
     gate (and may be dropped), background runs directly. *)
  let queued_run_plan ~has_gate =
    if has_gate then [ "gate.run" ] else [ "future.await" ]
end

(* ---------------------------------------------------------------- *)
(* Mcp_catalog: connection_manager/tool_catalog.rs decisions.      *)
(* ---------------------------------------------------------------- *)

module Mcp_catalog = struct
  let search_model_switch_timeout_secs = 2
  let mcp_ui_meta_key = "ui"
  let mcp_ui_visibility_meta_key = "visibility"
  let mcp_ui_model_visibility = "model"
  let codex_apps_server_name = "codex_apps"

  (* tool_is_model_visible: no ui.visibility array in _meta means
     visible; with one, only an explicit "model" entry keeps the
     tool in model-facing declarations.  Non-string entries never
     match. *)
  let tool_is_model_visible ~visibility =
    match visibility with
    | None -> true
    | Some targets -> List.mem (Some mcp_ui_model_visibility) targets

  let visibility_of_meta meta =
    match J.find mcp_ui_meta_key meta with
    | Some ui -> (
        match J.find mcp_ui_visibility_meta_key ui with
        | Some (J.Array items) ->
            Some (List.map J.as_string items)
        | _ -> None)
    | None -> None

  (* is_search_tool keys off the connector id, not the tool name. *)
  let is_search_tool ~connector_id ~search_connector_id =
    connector_id = Some search_connector_id

  (* BindingCatalogRevision: a live revision or a cached u64;
     cached identity is only usable while the cached tools are
     still accepted for this view. *)
  type catalog_revision = Ready of int | Cached of int

  let cached_tool_revision ~has_cache_context ~accepts_cached
      ~current_revision =
    if has_cache_context && accepts_cached then
      Some (Cached current_revision)
    else None

  (* optional_startup_deadline: dormant startup recomputes
     now+grace every call, otherwise the first deadline is pinned;
     a cache context with zero retries may pull it earlier. *)
  let optional_startup_deadline ~dormant ~now_ms ~grace_ms ~pinned_ms
      ~cache_deadline_ms ~startup_retries =
    let deadline =
      if dormant then now_ms + grace_ms
      else opt_or (now_ms + grace_ms) pinned_ms
    in
    match cache_deadline_ms with
    | Some cache when startup_retries = 0 -> min deadline cache
    | _ -> deadline

  (* tracks_tool_list_changes excludes the Codex Apps server even
     when refresh is on; a pending change is a revision the
     catalog notifications have not caught up to. *)
  let tracks_tool_list_changes ~refresh_tool_list ~is_codex_apps =
    refresh_tool_list && not is_codex_apps

  let has_pending_tool_list_change ~tracks ~notifications_current =
    tracks && not notifications_current

  (* select_search_tools: only a model switch on a step that
     actually advertises Search re-lists, capped at
     min(refresh_timeout, 2s); a cached listing must match both
     model and catalog revision; replacement keeps only existing
     routes (a search tool missing from the new listing is
     dropped, non-search tools untouched) and never publishes
     into the shared Apps inventory. *)
  let search_relist_needed ~initial_model ~model ~has_search_tool =
    (match initial_model with
     | None -> false
     | Some initial -> initial <> model)
    && has_search_tool

  let search_listing_cache_hit ~cached_model ~cached_revision ~model
      ~revision =
    cached_model = model && cached_revision = revision

  let search_relist_timeout_ms ~refresh_timeout_ms =
    min refresh_timeout_ms (search_model_switch_timeout_secs * 1000)

  let apps_not_ready_wording = "Apps client is not ready"

  let replace_search_tools ~tools ~listing_names =
    List.filter
      (fun (name, is_search) ->
        (not is_search) || List.mem name listing_names)
      tools

  (* record_startup_readiness: INFO-gated, catalog-readiness
     servers only; cache_eligible needs pending startup plus a
     cached revision; explicitly_required is a required server or
     a selected plugin server whose plugin is required. *)
  let startup_readiness_observed ~info_enabled ~readiness =
    info_enabled && readiness = "catalog"

  let cache_eligible ~startup_pending ~has_cached_revision =
    startup_pending && has_cached_revision

  let explicitly_required ~required_server ~selected_plugin_server
      ~plugin_required =
    required_server || (selected_plugin_server && plugin_required)

  let startup_readiness_event = "mcp.startup_readiness"
  let startup_readiness_message = "MCP startup readiness observed"

  (* stable_catalog_revisions returns None (no stable snapshot)
     when a server is not startup-complete and may not fall back
     to cache: cache disallowed, cancel token tripped, explicitly
     required server/plugin, or no cached revision.  A catalog-
     readiness server without a ready client counts as incomplete
     even after startup completes. *)
  let catalog_incomplete ~startup_complete ~readiness ~has_ready_client
      =
    (not startup_complete)
    || (readiness = "catalog" && not has_ready_client)

  let stable_revision_blocked ~incomplete ~allows_cached ~cancelled
      ~explicitly_required ~has_cached_revision =
    incomplete
    && ((not allows_cached) || cancelled || explicitly_required
       || not has_cached_revision)

  let catalog_revision_wait_span = "mcp.binding.catalog_revision_wait"

  (* Startup wait outcomes recorded exactly once, including on
     drop mid-wait. *)
  let startup_wait_outcomes =
    [ "interrupted"; "already_complete"; "cached"; "timeout";
      "ready"; "error"; "cancelled" ]

  let startup_wait_wordings =
    [ "using cached MCP catalog without waiting for startup";
      "omitting pending optional MCP server";
      "startup still pending; omitted from this turn";
      "MCP server unavailable";
      "omitting MCP server without an exact ready client";
      "MCP server tools unavailable while building tool list";
      "built MCP tool list" ]

  let startup_wait_spans =
    [ "mcp.binding.server_startup_wait"; "mcp.binding.startup_wait";
      "mcp.binding.catalog_capture"; "mcp.binding_catalog";
      "mcp.apps.client_ready_wait" ]

  let startup_trace_target = "codex_mcp_startup"

  (* prepare_call: a tool without an exact ready client is
     omitted at list time and fails at call time; startup failure
     wording names the server. *)
  let prepare_call_wordings server_name =
    [ "omitting MCP tool without an exact ready client";
      "MCP tool call failed during startup";
      "Could not start MCP server `" ^ server_name ^ "`" ]

  let apps_call_wordings =
    [ "Apps runtime is unavailable"; "Could not start Apps server";
      "App hook tool is unavailable";
      "App hook tool name is ambiguous";
      "unknown MCP server 'codex_apps'" ]

  (* call_source classification: plugin, configured, legacy path
     trigger and explicit triggers are distinct labels. *)
  let call_source_labels =
    [ "plugin"; "configured"; "legacy"; "trigger"; "explicit";
      "path"; "live"; "cache"; "miss"; "unknown" ]

  (* Apps refresh: discovery failure keeps the current Search
     tools; a skipped publication is logged, not an error; the
     fetch ticket requires cache context. *)
  let apps_refresh_wordings =
    [ "keeping current Search tools after discovery failure";
      "Apps discovery refresh skipped publication";
      "failed to get client";
      "failed to refresh tools for MCP server 'codex_apps'";
      "Codex Apps fetch ticket requires cache context" ]

  (* Deferred servers are those still pending past their optional
     deadline; required servers never defer. *)
  let server_deferred ~required ~startup_pending ~past_deadline =
    (not required) && startup_pending && past_deadline

  (* list_tools_with_errors keeps per-server errors beside the
     tools instead of failing the whole list. *)
  let list_all_tools_plan =
    [ "list_catalogs_with_errors"; "normalize_tools_for_model";
      "filter_model_visible" ]
end

(* ---------------------------------------------------------------- *)
(* Remote_client: remote client + websocket-auth + compression.    *)
(* ---------------------------------------------------------------- *)

module Remote_client = struct
  let connect_timeout_secs = 10
  let initialize_timeout_secs = 10
  let shutdown_timeout_secs = 5
  let max_websocket_message_size = 128 lsl 20
  let uds_websocket_handshake_url = "ws://localhost/rpc"
  let default_max_frame_bytes = 16 lsl 20

  let max_unfragmented_header =
    "x-codex-websocket-max-unfragmented-message-bytes"

  let compression_header = "x-codex-app-server-compression"
  let zstd_stream_protocol = "zstd-stream-v1"
  let compression_level = -7
  let compression_window_log = 20
  let compression_buffer_size = 32 * 1024
  let compression_stats_interval_secs = 60

  (* websocket_url_supports_auth_token: wss anywhere, ws only on
     loopback (localhost domain case-insensitive, loopback IP);
     anything else refuses the token before dialing. *)
  let url_supports_auth_token ~scheme ~host_is_loopback
      ~host_is_localhost =
    scheme = "wss"
    || (scheme = "ws" && (host_is_loopback || host_is_localhost))

  let auth_token_refused_wording url =
    "remote auth tokens require `wss://` or loopback `ws://` URLs; \
     got `" ^ url ^ "`"

  let bearer_header token = "Bearer " ^ token

  let remote_error_wordings endpoint =
    [ "local daemon requires a Unix socket";
      "remote app server at `" ^ endpoint ^ "` write failed";
      "failed to close websocket app server `" ^ endpoint ^ "`";
      "failed to deliver remote app-server event";
      "failed to deliver remote app-server server request";
      "rejecting unknown remote app-server request";
      "remote app server at `" ^ endpoint
      ^ "` sent invalid JSON-RPC";
      "connection closed";
      "remote app server at `" ^ endpoint ^ "` disconnected";
      "remote app server at `" ^ endpoint ^ "` transport failed";
      "remote app server at `" ^ endpoint
      ^ "` closed the connection";
      "remote app-server worker channel is closed";
      "remote app-server notify channel is closed";
      "remote app-server resolve channel is closed";
      "remote app-server reject channel is closed";
      "remote app-server request channel is closed" ]

  let duplicate_request_id_wording request_id =
    "duplicate remote app-server request id `" ^ request_id ^ "`"

  let unsupported_request_wording method_name =
    "unsupported remote app-server request `" ^ method_name ^ "`"

  (* Initialize handshake: metadata fields read from the result;
     a rejection, invalid payload, close or timeout each has its
     own wording, and unknown server requests during initialize
     are rejected, not queued. *)
  let initialize_metadata_fields =
    [ "userAgent"; "codexHome"; "platformFamily"; "platformOs" ]

  let initialize_error_wordings endpoint =
    [ "remote app server at `" ^ endpoint
      ^ "` sent invalid initialize response";
      "remote app server at `" ^ endpoint ^ "` rejected initialize";
      "rejecting unknown remote app-server request during initialize";
      "connection closed during initialize";
      "remote app server at `" ^ endpoint
      ^ "` closed during initialize";
      "remote app server at `" ^ endpoint
      ^ "` transport failed during initialize";
      "timed out waiting for initialize response from `" ^ endpoint
      ^ "`";
      "remote app-server event consumer channel is closed" ]

  let connect_error_wordings url =
    [ "invalid websocket URL `" ^ url ^ "`";
      "invalid remote authorization header value";
      "timed out connecting to remote app server at `" ^ url ^ "`";
      "failed to connect to remote app server at `" ^ url ^ "`";
      "invalid UDS websocket handshake URL";
      "timed out upgrading remote app server at `" ^ url ^ "`";
      "failed to upgrade remote app server at `" ^ url ^ "`";
      "failed to write websocket message to `" ^ url ^ "`" ]

  let uds_endpoint_display path = "unix://" ^ path

  (* Serialization failures are expect() panics upstream, with
     these exact messages. *)
  let serialize_expect_wordings =
    [ "client request should serialize";
      "client request should encode as JSON-RPC request";
      "client notification should serialize";
      "client notification should encode as JSON-RPC notification" ]

  (* Compression negotiation: missing echo is Plain (older peers),
     the exact protocol string is Zstd, anything else is
     InvalidData.  Both directions must carry the header. *)
  type compression = Plain | Zstd

  let compression_from_response_header = function
    | None -> Ok Plain
    | Some value when value = zstd_stream_protocol -> Ok Zstd
    | Some _ ->
        Error "unsupported app-server WebSocket compression protocol"

  let compression_enabled ~request_header ~response_header =
    request_header = Some zstd_stream_protocol
    && response_header = Some zstd_stream_protocol

  (* One persistent zstd stream per direction, flushed per message
     with ZSTD_e_flush, frame never finished between messages,
     fresh streams on reconnect; decode bounds the decoded size
     and any error invalidates the stream (close connection). *)
  let decode_size_ok ~decoded_len ~written ~max_message_size =
    written <= max_message_size - decoded_len

  let decompressed_too_large_wording =
    "decompressed app-server WebSocket message exceeds size limit"

  let invalid_compressed_wording =
    "invalid app-server WebSocket compressed message"

  (* Stats: TX counts encoded payloads even when the socket write
     later fails; periodic report at 60s, final on drop;
     saved_percent is None until something was sent. *)
  let saved_percent ~uncompressed ~compressed =
    if uncompressed = 0 then None
    else
      Some
        (100.0
        *. (1.0
           -. (float_of_int compressed /. float_of_int uncompressed)))

  let stats_report_due ~elapsed_secs =
    elapsed_secs >= compression_stats_interval_secs

  let stats_report_kinds = [ "periodic"; "final" ]
  let stats_message = "app-server WebSocket compression payload totals"
  let stats_connection_kinds = [ "listener"; "native_client" ]
  let stats_directions = [ "tx"; "rx" ]

  (* Native client ids start at 1 and only ever increase. *)
  let first_native_connection_id = 1

  (* Event queue progress coalescing: only McpToolCallProgress
     notifications coalesce, keyed by (thread, turn, item); the
     first update reserves the queue position, later ones replace
     the pending message in place and are not enqueued; a new key
     past capacity is dropped silently (Ok), an existing key
     always updates.  Recv substitutes the latest pending message
     (empty string if none). *)
  type progress_key = string * string * string

  let progress_send_decision ~pending_keys ~capacity ~key =
    if List.mem key pending_keys then `Replace_in_place
    else if List.length pending_keys >= capacity then `Drop_silently
    else `Enqueue_and_reserve

  let progress_recv_message ~pending = opt_or "" pending

  let coalescable_event_kinds = [ "McpToolCallProgress" ]

  let passthrough_event_kinds =
    [ "ServerRequest"; "Lagged"; "CloudInventoryChanged";
      "ThreadStreamDisconnected"; "ThreadStreamReconnected";
      "Disconnected" ]

  (* websocket-auth settings validation, in upstream order:
     capability-token rejects signed-bearer flags first, then the
     token source exclusivity; signed-bearer rejects token flags,
     then requires the secret file; no mode rejects every flag.
     Issuer/audience normalize by trim, empty becomes None; clock
     skew defaults to 30s. *)
  let default_max_clock_skew_seconds = 30
  let min_signed_bearer_secret_bytes = 32
  let invalid_authorization_header = "invalid authorization header"

  let auth_cli_flags =
    [ ("--ws-auth", "MODE"); ("--ws-token-file", "PATH");
      ("--ws-token-sha256", "HEX");
      ("--ws-shared-secret-file", "PATH"); ("--ws-issuer", "ISSUER");
      ("--ws-audience", "AUDIENCE");
      ("--ws-max-clock-skew-seconds", "SECONDS") ]

  let auth_cli_modes = [ "capability-token"; "signed-bearer-token" ]

  let normalize_claim value =
    match value with
    | None -> None
    | Some raw ->
        let trimmed = trim raw in
        if trimmed = "" then None else Some trimmed

  type auth_args = {
    mode : string option;
    token_file : string option;
    token_sha256 : string option;
    shared_secret_file : string option;
    issuer : string option;
    audience : string option;
    max_clock_skew : int option;
  }

  let validate_auth_args args =
    let signed_flags_present =
      args.shared_secret_file <> None || args.issuer <> None
      || args.audience <> None || args.max_clock_skew <> None
    in
    match args.mode with
    | Some "capability-token" ->
        if signed_flags_present then
          Error
            "`--ws-shared-secret-file`, `--ws-issuer`, \
             `--ws-audience`, and `--ws-max-clock-skew-seconds` \
             require `--ws-auth signed-bearer-token`"
        else
          (match (args.token_file, args.token_sha256) with
           | Some _, Some _ ->
               Error
                 "`--ws-token-file` and `--ws-token-sha256` are \
                  mutually exclusive"
           | Some _, None -> Ok "capability-token:file"
           | None, Some _ -> Ok "capability-token:sha256"
           | None, None ->
               Error
                 "`--ws-token-file` or `--ws-token-sha256` is \
                  required when `--ws-auth capability-token` is set")
    | Some "signed-bearer-token" ->
        if args.token_file <> None || args.token_sha256 <> None then
          Error
            "`--ws-token-file` and `--ws-token-sha256` require \
             `--ws-auth capability-token`, not `signed-bearer-token`"
        else if args.shared_secret_file = None then
          Error
            "`--ws-shared-secret-file` is required when `--ws-auth \
             signed-bearer-token` is set"
        else Ok "signed-bearer-token"
    | _ ->
        if
          args.token_file <> None || args.token_sha256 <> None
          || signed_flags_present
        then
          Error
            "websocket auth flags require `--ws-auth \
             capability-token` or `--ws-auth signed-bearer-token`"
        else Ok "none"

  let clock_skew_or_default = function
    | None -> default_max_clock_skew_seconds
    | Some seconds -> seconds

  let clock_skew_wording =
    "websocket auth clock skew must fit in a signed 64-bit integer"

  (* Policy loading reads secrets once; later file changes do not
     update an existing policy.  Debug output is non-exhaustive
     and never carries secret material. *)
  let policy_debug_structs = [ "CapabilityToken"; "SignedBearerToken" ]
  let policy_reloads_on_file_change = false

  let is_unauthenticated_non_loopback ~bind_is_loopback ~has_mode =
    (not bind_is_loopback) && not has_mode

  (* authorize_upgrade: no mode admits everyone; otherwise the
     bearer token is extracted first (missing/invalid header
     wordings), capability tokens compare SHA-256 digests in
     constant time, signed tokens go through JWT validation.
     Expiry/revocation after upgrade are not enforced. *)
  let bearer_from_header header =
    match header with
    | None -> Error "missing websocket bearer token"
    | Some raw -> (
        match H.find_sub raw " " with
        | None -> Error invalid_authorization_header
        | Some idx ->
            let scheme = String.sub raw 0 idx in
            let token =
              trim
                (String.sub raw (idx + 1)
                   (String.length raw - idx - 1))
            in
            if not (eq_ci scheme "Bearer") then
              Error invalid_authorization_header
            else if token = "" then
              Error invalid_authorization_header
            else Ok token)

  let unauthorized_status = 401

  let auth_error_wordings =
    [ "invalid websocket bearer token"; "invalid websocket jwt";
      "expired websocket jwt"; "websocket jwt is not valid yet";
      "websocket jwt issuer mismatch";
      "websocket jwt audience mismatch";
      "missing websocket bearer token" ]

  (* JWT validation order: exp (now > exp+skew), nbf
     (now < nbf-skew), issuer exact, audience single-or-any.
     Decode uses HS256 with exp/nbf/aud validation disabled in
     the library and re-checked manually; required claims are
     cleared, so only exp is structurally required. *)
  let validate_jwt_claims ~now ~exp ~nbf ~iss ~aud ~issuer ~audience
      ~skew =
    if now > exp + skew then Error "expired websocket jwt"
    else if
      match nbf with Some nbf -> now < nbf - skew | None -> false
    then Error "websocket jwt is not valid yet"
    else if
      match issuer with
      | Some expected -> iss <> Some expected
      | None -> false
    then Error "websocket jwt issuer mismatch"
    else if
      match audience with
      | Some expected -> not (List.mem expected aud)
      | None -> false
    then Error "websocket jwt audience mismatch"
    else Ok ()

  let jwt_algorithm = "HS256"
  let jwt_required_claims = [ "exp" ]
  let jwt_optional_claims = [ "nbf"; "iss"; "aud" ]

  (* Secret file rules: trimmed, non-empty, signed secret at
     least 32 bytes; paths must be absolute; the sha256 arg is
     exactly 64 hex chars after trim. *)
  let secret_too_short_wording path =
    "signed websocket bearer secret " ^ path ^ " must be at least "
    ^ string_of_int min_signed_bearer_secret_bytes ^ " bytes"

  let secret_read_wording path = "failed to read websocket auth secret " ^ path
  let secret_empty_wording path =
    "websocket auth secret " ^ path ^ " must not be empty"

  let absolute_path_wording flag = flag ^ " must be an absolute path"

  let sha256_arg_wording flag =
    flag ^ " must be a 64-character hex SHA-256 digest"

  let hex_nibble c =
    if c >= '0' && c <= '9' then Some (Char.code c - Char.code '0')
    else if c >= 'a' && c <= 'f' then
      Some (Char.code c - Char.code 'a' + 10)
    else if c >= 'A' && c <= 'F' then
      Some (Char.code c - Char.code 'A' + 10)
    else None

  let parse_sha256_hex value =
    let trimmed = trim value in
    if String.length trimmed <> 64 then None
    else
      let bytes = Bytes.make 32 '\000' in
      let rec go i =
        if i >= 32 then Some (Bytes.to_string bytes)
        else
          match
            ( hex_nibble trimmed.[2 * i],
              hex_nibble trimmed.[(2 * i) + 1] )
          with
          | Some high, Some low ->
              Bytes.set bytes i (Char.chr ((high lsl 4) lor low));
              go (i + 1)
          | _ -> None
      in
      go 0
end

(* ---------------------------------------------------------------- *)
(* Cloud: account plugins / model defaults / project / preview.    *)
(* ---------------------------------------------------------------- *)

module Cloud = struct
  (* Account plugin catalog maps the signed-in account catalog to
     picker data without consulting local installations; every
     fetch failure collapses to -32603 with a pinned message, the
     underlying error is dropped. *)
  let internal_error message =
    R.make_error R.internal_error_code message

  let account_plugin_error_wordings =
    [ "Could not load the selected built-in skill files.";
      "Could not load your ChatGPT account skills.";
      "Could not load your ChatGPT account plugins." ]

  (* Installed mapping: marketplace path is None, interface
     display name is always Some, plugin local_version and
     share_context are None, source is Remote, installed_at is
     epoch seconds, marketplace_load_errors is empty. *)
  let installed_marketplace_fields =
    [ "name"; "path"; "interface"; "plugins" ]

  let installed_plugin_none_fields =
    [ "localVersion"; "shareContext" ]

  let installed_plugin_source = "remote"
  let marketplace_load_errors_empty = true

  (* The service config is built with sensitive-header protection
     on the HTTP factory. *)
  let sensitive_header_protection = true

  (* Model defaults: re-read user config layers on each start,
     later layers override per-field (profile over base), a
     missing file is skipped but any other read/parse error
     aborts to None; Ultra effort is filtered before the catalog
     check; nothing saved means no catalog query at all. *)
  let model_defaults_merge ~base_model ~base_effort ~layer_model
      ~layer_effort =
    ( (match layer_model with
       | Some _ -> layer_model
       | None -> base_model),
      match layer_effort with
      | Some _ -> layer_effort
      | None -> base_effort )

  let effort_leaves_device effort = effort <> Some "ultra"

  let model_defaults_query_needed ~model ~effort =
    model <> None || effort <> None

  (* Catalog confirmation: 2s timeout, at most 10 pages,
     include_hidden=false; the saved model matches by id, or the
     catalog default when nothing was saved.  A stale catalog,
     hidden model, cyber-specialty model or gpt-reserve all
     reject; effort must be the model default or a supported
     option; no surviving effort rejects when the model came
     from the catalog default or its default effort is Ultra. *)
  let model_defaults_timeout_secs = 2
  let model_defaults_max_pages = 10
  let model_defaults_include_hidden = false
  let model_specialty_cyber = "cyber"
  let reserved_model_id = "gpt-reserve"

  let model_catalog_accepts ~catalog_current ~hidden ~specialty
      ~model_id =
    catalog_current && not hidden
    && specialty <> Some model_specialty_cyber
    && model_id <> reserved_model_id

  let effort_confirmed ~effort ~default_effort ~supported =
    match effort with
    | None -> false
    | Some effort ->
        effort = default_effort || List.mem effort supported

  let model_defaults_reject_without_effort ~saved_model
      ~default_effort =
    saved_model = None || default_effort = "ultra"

  (* Cloud project from local cwd: only a real GitHub origin
     resolves; a relative github.com/org/repo path is not a
     network origin; ssh://git@ssh.github.com:443 is the one
     non-github.com host allowed; owner/repo parts are
     [A-Za-z0-9._-] and never "." or ".."; local paths never
     become executor cwd or wire fields. *)
  let project_part_ok part =
    part <> "" && part <> "." && part <> ".."
    && String.for_all
         (fun c ->
           (c >= 'a' && c <= 'z')
           || (c >= 'A' && c <= 'Z')
           || (c >= '0' && c <= '9')
           || c = '-' || c = '_' || c = '.')
         part

  let github_host_ok ~origin ~host =
    host = "github.com"
    || (starts_with "ssh://" origin && host = "ssh.github.com:443")

  let project_environment ~owner ~repository =
    J.obj
      [ ("name", J.str repository);
        ("cwd", J.str ("/workspace/" ^ owner ^ "/" ^ repository));
        ( "originUrls",
          J.Array
            [ J.str
                ("https://github.com/" ^ owner ^ "/" ^ repository) ]
        ) ]

  let origin_is_network ~origin =
    contains_sub origin "://"
    ||
    match H.find_sub origin ":" with
    | Some idx ->
        let host_part = String.sub origin 0 idx in
        let host =
          match H.rfind_sub host_part "@" with
          | Some at ->
              String.sub host_part (at + 1)
                (String.length host_part - at - 1)
          | None -> host_part
        in
        eq_ci host "github.com"
    | None -> false

  (* Preview reads: newest-first pages rendered chronologically
     (reverse, drop unsummaryable, item timestamps win over entry
     timestamps); login currency is checked before and after
     every fetch; reading history never attaches or authorizes. *)
  let chronological_order entries = List.rev entries

  let preview_timestamp ~item_ts ~entry_ts =
    match item_ts with Some _ -> item_ts | None -> entry_ts

  let preview_login_plan =
    [ "check_login"; "fetch"; "check_login" ]

  (* read_file: the link target must stay inside its registered
     root, the root must have a parent, and the path must differ
     from the root itself. *)
  let preview_file_ok ~root_has_parent ~path_is_root ~path_under_root
      ~link_target_ok =
    link_target_ok && root_has_parent && not path_is_root
    && path_under_root

  let preview_file_outside_wording =
    "File is outside this Cloud workspace."

  (* read_reference_turns: descending turns, descending items per
     turn, Summary view, cursors passed through; login checked
     before, between and after the fan-out. *)
  let reference_turns_plan =
    [ "check_login"; "list_turns:desc"; "check_login";
      "list_items:desc:per_turn"; "check_login" ]

  let reference_items_view = "summary"

  (* read_preview: 24 items, at most 4 pages behind tool-heavy
     turns, a repeated cursor is an error, exhaustion without a
     displayable message bails. *)
  let preview_page_limit = 24
  let preview_max_pages = 4
  let preview_repeated_cursor_wording =
    "Cloud history repeated its cursor."

  let preview_empty_wording =
    "Recent Cloud history contains no displayable messages."

  let preview_page_decision ~items_empty ~has_next_cursor
      ~cursor_repeated ~pages_left =
    if not items_empty then `Return_items
    else if not has_next_cursor then `Return_empty
    else if cursor_repeated then `Error_repeated_cursor
    else if pages_left <= 1 then `Error_no_displayable
    else `Next_page

  (* Realtime closes: a local stop can precede native Started or
     Closed; the close is reported once, captions may still
     arrive, the widget never reopens.  Native events for another
     thread are ignored; Started needs AwaitingStart plus the
     exact session id and version 1/2/3; Closed/TranscriptDone
     need Started; Delta/Error additionally need not locally
     closed.  A local close with no matching call still sends. *)
  type native_state = Awaiting_start | Started | Ended

  let realtime_version = function
    | 1 -> Some "v1"
    | 2 -> Some "v2"
    | 3 -> Some "v3"
    | _ -> None

  let local_close_decision ~has_matching_call ~locally_closed
      ~native =
    if has_matching_call && (locally_closed || native = Ended) then
      `Suppress
    else `Send_closed

  let native_event_decision ~event ~native ~locally_closed
      ~session_matches ~version =
    match event with
    | "Started" ->
        if native <> Awaiting_start || not session_matches then
          `Ignore
        else if realtime_version version = None then `Ignore
        else if locally_closed then `Drain_only
        else `Send_started
    | "Closed" ->
        if native <> Started then `Ignore
        else if locally_closed then `Mark_ended_only
        else `Send_closed
    | "TranscriptDone" ->
        if native = Started then `Send_transcript_done else `Ignore
    | "TranscriptDelta" ->
        if native = Started && not locally_closed then
          `Send_transcript_delta
        else `Ignore
    | "Error" ->
        if native = Started && not locally_closed then `Send_error
        else `Ignore
    | _ -> `Ignore

  (* Events projection helpers keep turn/transcript/item summary
     shapes in one place; unknown summaries drop out. *)
  let event_projection_kinds = [ "turn"; "transcript"; "item_summary" ]
end

(* ---------------------------------------------------------------- *)
(* Feedback: diagnostics, upload retry, plugin analytics smoke.    *)
(* ---------------------------------------------------------------- *)

module Feedback = struct
  let diagnostics_attachment_filename =
    "codex-connectivity-diagnostics.txt"

  (* Proxy env vars are reported in this fixed order, values
     verbatim (whitespace and empty values preserved), only when
     present; the headline is pinned. *)
  let proxy_env_vars =
    [ "HTTP_PROXY"; "http_proxy"; "HTTPS_PROXY"; "https_proxy";
      "ALL_PROXY"; "all_proxy" ]

  let proxy_headline =
    "Proxy environment variables are set and may affect \
     connectivity."

  let collect_proxy_details env =
    List.filter_map
      (fun key ->
        match List.assoc_opt key env with
        | Some value -> Some (key ^ " = " ^ value)
        | None -> None)
      proxy_env_vars

  (* Attachment text: title, blank line, "- headline", then
     "  - detail" lines; empty diagnostics produce no attachment. *)
  let attachment_text diagnostics =
    match diagnostics with
    | [] -> None
    | _ ->
        let lines =
          [ "Connectivity diagnostics"; "" ]
          @ List.concat_map
              (fun (headline, details) ->
                ("- " ^ headline)
                :: List.map (fun detail -> "  - " ^ detail) details)
              diagnostics
        in
        Some (String.concat "\n" lines)

  (* Upload envelope request: X-Sentry-Auth always, gzip
     Content-Encoding only when the body starts with the gzip
     magic (an uncompressed envelope starts with a JSON header). *)
  let gzip_magic = (0x1f, 0x8b)
  let sentry_auth_header = "X-Sentry-Auth"
  let content_encoding_header = "Content-Encoding"
  let gzip_encoding = "gzip"
  let default_rate_limit_secs = 60

  let body_is_gzip ~first ~second =
    (first, second) = gzip_magic

  (* send_envelope retry rules: at most two diagnostic retries
     (250ms, 500ms), the core Event is never replayed; retryable
     is 408/429/5xx or a timeout/connect/request/body error with
     no failure class; a 429 without Retry-After (or with retries
     exhausted) marks rate_limited so later files cannot bypass;
     an invalid Retry-After waits out the remaining deadline; a
     delay reaching the deadline marks rate_limited and stops. *)
  let retry_delays_ms = [ 250; 500 ]

  let status_retryable status =
    status = 408 || status = 429 || (status >= 500 && status <= 599)

  let error_retryable ~is_timeout ~has_failure_class ~is_connect
      ~is_request ~is_body =
    is_timeout
    || ((not has_failure_class)
       && (is_connect || is_request || is_body))

  let envelope_retry_decision ~kind ~retryable ~retries_left
      ~status ~has_retry_after =
    if kind = "event" || not retryable then `Stop
    else if status = Some 429 && (retries_left = 0 || not has_retry_after)
    then `Stop_rate_limited
    else if retries_left = 0 then `Stop
    else `Retry

  let upload_deadline_wording = "feedback upload deadline exceeded"
  let upload_failed_wording = "failed to upload feedback to Sentry"

  (* Even an accepted request can impose a quota: a nonzero
     Sentry rate-limit delay, or a success carrying a nonzero (or
     unparseable) Retry-After, marks rate_limited and stops. *)
  let accepted_but_rate_limited ~sentry_delay_secs ~status_success
      ~retry_after_secs ~retry_after_present =
    (match sentry_delay_secs with
     | Some delay -> delay <> 0
     | None -> false)
    || (status_success && retry_after_present
       && (match retry_after_secs with
           | None -> true
           | Some delay -> delay <> 0))

  (* X-Sentry-Rate-Limits parsing: comma quotas, seconds:categories;
     empty categories match everything, otherwise only error or
     attachment quotas count; unparseable seconds fall back to
     60s, fractional seconds ceil; the max delay wins. *)
  let rate_limit_categories = [ "error"; "attachment" ]

  let quota_applies categories =
    categories = []
    || List.exists
         (fun category -> List.mem category rate_limit_categories)
         categories

  let quota_delay_secs ~seconds =
    match seconds with
    | Some value -> int_of_float (ceil value)
    | None -> default_rate_limit_secs

  let sentry_rate_limit_delay quotas =
    List.fold_left
      (fun acc (seconds, categories) ->
        if quota_applies categories then
          let delay = quota_delay_secs ~seconds in
          match acc with
          | None -> Some delay
          | Some current -> Some (max current delay)
        else acc)
      None quotas

  let rate_limit_headers =
    [ "X-Sentry-Rate-Limits"; "Retry-After" ]

  (* parse_retry_after: integer seconds first, then HTTP-date
     (past dates clamp to zero), otherwise None. *)
  let retry_after_from_seconds value =
    match int_of_string_opt (trim value) with
    | Some seconds when seconds >= 0 -> Some seconds
    | _ -> None

  let retry_after_from_date ~date_epoch ~now_epoch =
    max 0 (date_epoch - now_epoch)

  (* encode_envelope: gzip fast, but when gzip does not shrink
     the body the raw envelope is sent instead; attachment and
     decoded envelope both bounded by MAX_DECODED_UPLOAD_BYTES
     with distinct wordings. *)
  let gzip_worth_sending ~compressed_len ~decoded_len =
    compressed_len < decoded_len

  let attachment_too_large_wording =
    "feedback attachment exceeds the size limit"

  let envelope_too_large_wording =
    "feedback attachment envelope exceeds the size limit"

  let sentry_wire_limit_mib = 200

  (* Rollout archive appends each rollout as its own entry;
     upload order is archive order. *)
  let rollout_archive_plan =
    [ "append_rollout:each"; "upload_archive" ]

  (* Test-client plugin analytics smoke: capture env vars, mock
     model/provider, timeouts and poll intervals verbatim. *)
  let analytics_capture_env_var = "CODEX_ANALYTICS_EVENTS_CAPTURE_FILE"
  let test_user_config_env_var = "CODEX_APP_SERVER_TEST_USER_CONFIG_FILE"
  let capture_ready_timeout_secs = 5
  let capture_timeout_secs = 10
  let capture_poll_interval_ms = 50
  let plugin_ready_timeout_secs = 30
  let plugin_ready_retry_interval_ms = 250
  let mock_model_slug = "plugin-analytics-smoke"
  let mock_provider_id = "plugin_analytics_smoke"
  let remote_marketplace_hint = "openai-curated-remote"
  let mutation_state_timeout_secs = 15
  let mutation_poll_interval_ms = 100

  let smoke_plan =
    [ "prepare_capture_file"; "wait_until_capture_is_ready";
      "write_plugin_enabled"; "run_plugin_turn";
      "wait_for_plugin_usage"; "read_plugin_events";
      "validate_plugin_events"; "wait_for_turn_analytics" ]

  let mutation_plan =
    [ "require_confirmation"; "validate_initial_plugin";
      "install_remote_plugin"; "wait_for_installed_state";
      "uninstall_remote_plugin"; "wait_for_installed_state";
      "restore_uninstalled_state"; "validate_mutation_events" ]

  (* Event validation: required types present, identity fields
     match the expected plugin, used-metadata strings non-empty;
     counts are exact per type. *)
  let event_count ~events ~event_type =
    List.length (List.filter (fun e -> e = event_type) events)

  let required_events_present ~events ~required =
    List.for_all (fun e -> List.mem e events) required

  let require_string value =
    match value with
    | Some s when trim s <> "" -> Ok s
    | _ -> Error "required string field missing or empty"

  let restoration_statuses =
    [ "restored"; "already_uninstalled"; "dirty" ]

  let dirty_recovery_plan =
    [ "print_dirty_recovery"; "print_recovery_command" ]
end

(* ---------------------------------------------------------------- *)
(* Goldens: crate counts re-measured locally at 52baeae.           *)
(* ---------------------------------------------------------------- *)

module Goldens = struct
  (* (crate, .rs files, lines, .snap files, tokio tests, unit
     tests); measured from the upstream tree during transcription,
     same method as rounds 14-18, now 11 crates including
     app-server-remote-client and the noop-macros crate. *)
  let crates =
    [ ("app-server", 436, 243372, 5, 1668, 163);
      ("app-server-protocol", 98, 43925, 0, 0, 394);
      ("codex-mcp", 73, 36538, 1, 164, 145);
      ("app-server-transport", 37, 19692, 0, 121, 49);
      ("app-server-daemon", 37, 13379, 0, 80, 25);
      ("app-server-client", 36, 14468, 0, 71, 34);
      ("app-server-test-client", 9, 3939, 0, 0, 5);
      ("feedback", 16, 4290, 0, 12, 34);
      ("websocket-auth", 2, 769, 0, 0, 14);
      ("app-server-remote-client", 6, 1923, 0, 2, 5);
      ("app-server-protocol-noop-macros", 1, 20, 0, 0, 0) ]

  let totals =
    List.fold_left
      (fun (rs, lines, snap, tokio, unit)
           (_, rs', lines', snap', tokio', unit') ->
        ( rs + rs', lines + lines', snap + snap', tokio + tokio',
          unit + unit' ))
      (0, 0, 0, 0, 0) crates

  (* The complete snapshot inventory: 5 app-server suite snapshots
     plus the codex-mcp init-error display snapshot. *)
  let snapshots =
    [ "all__suite__v2__guardian_v2__v3_sync__recorded_v3_review_request_history.snap";
      "all__suite__v2__thread_resume__account_tests__thread_resume_account_mismatch.snap";
      "all__suite__v2__thread_resume__model_written_goal_as_untrusted_tool_output.snap";
      "all__suite__v2__thread_sample__sample_compacted_parent_with_pending_tool_call.snap";
      "all__suite__v2__thread_sample__sample_inherits_parent_context.snap";
      "codex_mcp__connection_manager__tests__mcp_init_error_display_quotes_server_names.snap" ]

  (* Insta header parsing: source/assertion lines up to the ---
     separator are header, the rest is body; compare excludes the
     header. *)
  let split_insta text =
    let lines = split_on_char '\n' text in
    let rec go header = function
      | [] -> (List.rev header, [])
      | "---" :: rest -> (List.rev header, rest)
      | line :: rest -> go (line :: header) rest
    in
    go [] lines

  let insta_body text =
    let _, body = split_insta text in
    String.concat "\n" body

  let insta_bodies_equal a b = insta_body a = insta_body b

  let insta_update_modes = [ "auto"; "always"; "new"; "unseen"; "no" ]
end

(* ---------------------------------------------------------------- *)
(* Differential_scan: registry extension, registration only.       *)
(* ---------------------------------------------------------------- *)

module Differential_scan = struct
  let entries =
    [ "bespoke late terminal event|app-server/src/bespoke_event_handling.rs|codex_appserver_message_remote_client Bespoke|notification-order|late terminal preserves newer turn requests";
      "bespoke turn started abort|app-server/src/bespoke_event_handling.rs|codex_appserver_message_remote_client Bespoke|notification-order|abort pending before note_turn_started";
      "bespoke guardian strict review|app-server/src/bespoke_event_handling.rs|codex_appserver_message_remote_client Bespoke|notification-order|five review reasons while InProgress only";
      "bespoke guardian completion|app-server/src/bespoke_event_handling.rs|codex_appserver_message_remote_client Bespoke|notification-order|denied/aborted declined, timed out failed";
      "bespoke command item dedupe|app-server/src/bespoke_event_handling.rs|codex_appserver_message_remote_client Bespoke|notification-order|first start only, completion needs observed start";
      "bespoke error arms|app-server/src/bespoke_event_handling.rs|codex_appserver_message_remote_client Bespoke|notification-order|stream error will_retry, summary untouched";
      "bespoke user input degrade|app-server/src/bespoke_event_handling.rs|codex_appserver_message_remote_client Bespoke|jsonrpc-bytes|turn-transition error gets no reply";
      "bespoke elicitation interrupted|app-server/src/bespoke_event_handling.rs|codex_appserver_message_remote_client Bespoke|jsonrpc-bytes|interrupted is anything but ok-ok";
      "message permission profile reject|app-server/src/message_processor.rs|codex_appserver_message_remote_client Message|jsonrpc-bytes|four entry methods only";
      "message not initialized|app-server/src/message_processor.rs|codex_appserver_message_remote_client Message|jsonrpc-bytes|wording pinned";
      "connection rpc gate close|app-server/src/connection_rpc_gate.rs|codex_appserver_message_remote_client Message|state-compare|queued dropped unpolled, started finish";
      "connection rpc gate auth stale|app-server/src/connection_rpc_gate.rs|codex_appserver_message_remote_client Message|state-compare|non-current auth closes gate";
      "request serialization fifo|app-server/src/request_serialization.rs|codex_appserver_message_remote_client Message|notification-order|same key fifo, different keys concurrent";
      "request serialization shared read|app-server/src/request_serialization.rs|codex_appserver_message_remote_client Message|notification-order|consecutive reads batch, late reads join";
      "request serialization discard closed|app-server/src/request_serialization.rs|codex_appserver_message_remote_client Message|state-compare|background requests retained";
      "mcp tool model visibility|codex-mcp/src/connection_manager/tool_catalog.rs|codex_appserver_message_remote_client Mcp_catalog|jsonrpc-bytes|no metadata visible, model entry required";
      "mcp search model switch|codex-mcp/src/connection_manager/tool_catalog.rs|codex_appserver_message_remote_client Mcp_catalog|state-compare|2s cap, shared inventory untouched";
      "mcp stable catalog revisions|codex-mcp/src/connection_manager/tool_catalog.rs|codex_appserver_message_remote_client Mcp_catalog|state-compare|explicit requirement blocks cached fallback";
      "mcp startup readiness record|codex-mcp/src/connection_manager/tool_catalog.rs|codex_appserver_message_remote_client Mcp_catalog|state-compare|catalog readiness servers only";
      "remote auth token url gate|app-server-remote-client/src/remote.rs|codex_appserver_message_remote_client Remote_client|jsonrpc-bytes|wss or loopback ws only";
      "remote initialize metadata|app-server-remote-client/src/remote.rs|codex_appserver_message_remote_client Remote_client|jsonrpc-bytes|unknown server request rejected during initialize";
      "remote duplicate request id|app-server-remote-client/src/remote.rs|codex_appserver_message_remote_client Remote_client|jsonrpc-bytes|wording pinned";
      "remote compression negotiation|app-server-remote-client/src/websocket_compression.rs|codex_appserver_message_remote_client Remote_client|state-compare|missing echo plain, unknown invalid data";
      "remote compression stats|app-server-remote-client/src/websocket_compression.rs|codex_appserver_message_remote_client Remote_client|state-compare|tx counts failed writes, final on drop";
      "remote progress coalescing|app-server-remote-client/src/event_queue.rs|codex_appserver_message_remote_client Remote_client|notification-order|first reserves position, later replace in place";
      "websocket auth settings matrix|websocket-auth/src/lib.rs|codex_appserver_message_remote_client Remote_client|state-compare|flag exclusivity order pinned";
      "websocket auth bearer header|websocket-auth/src/lib.rs|codex_appserver_message_remote_client Remote_client|jsonrpc-bytes|scheme case-insensitive, empty token invalid";
      "websocket auth jwt claims|websocket-auth/src/lib.rs|codex_appserver_message_remote_client Remote_client|jsonrpc-bytes|exp then nbf then issuer then audience";
      "websocket auth secret files|websocket-auth/src/lib.rs|codex_appserver_message_remote_client Remote_client|state-compare|trimmed non-empty, 32 byte signed minimum";
      "cloud account plugins map|app-server-client/src/cloud_backend/account_plugins.rs|codex_appserver_message_remote_client Cloud|jsonrpc-bytes|fetch failure collapses to -32603";
      "cloud model defaults confirm|app-server-client/src/cloud_backend/model_defaults.rs|codex_appserver_message_remote_client Cloud|jsonrpc-bytes|ultra filtered, 10 pages, 2s";
      "cloud github project origin|app-server-client/src/cloud_backend/cloud_project.rs|codex_appserver_message_remote_client Cloud|jsonrpc-bytes|relative path is not an origin";
      "cloud preview paging|app-server-client/src/cloud_backend/preview.rs|codex_appserver_message_remote_client Cloud|jsonrpc-bytes|24 items, 4 pages, repeated cursor errors";
      "cloud realtime closes|app-server-client/src/cloud_backend/realtime_closes.rs|codex_appserver_message_remote_client Cloud|notification-order|close once, captions drain, no reopen";
      "feedback diagnostics attachment|feedback/src/feedback_diagnostics.rs|codex_appserver_message_remote_client Feedback|file-compare|proxy order fixed, values verbatim";
      "feedback upload retry|feedback/src/upload.rs|codex_appserver_message_remote_client Feedback|state-compare|event never replayed, 250/500ms" ]

  let count = List.length entries
  let first_index = 79

  let split_entry entry =
    match split_on_char '|' entry with
    | [ name; upstream; occx; meth; deviation ] ->
        Some (name, upstream, occx, meth, deviation)
    | _ -> None

  let methods =
    dedupe_preserve
      (List.filter_map
         (fun entry ->
           match split_entry entry with
           | Some (_, _, _, meth, _) -> Some meth
           | None -> None)
         entries)
end

(* ---------------------------------------------------------------- *)
(* Precision: constants + ordering corners.                         *)
(* ---------------------------------------------------------------- *)

module Precision = struct
  let constants =
    [ ("connection_rpc_drain_timeout_secs", "30");
      ("mcp_search_model_switch_timeout_secs", "2");
      ("remote_connect_timeout_secs", "10");
      ("remote_initialize_timeout_secs", "10");
      ("remote_shutdown_timeout_secs", "5");
      ("remote_max_websocket_message_bytes", "134217728");
      ("remote_default_max_frame_bytes", "16777216");
      ("compression_level", "-7");
      ("compression_window_log", "20");
      ("compression_buffer_bytes", "32768");
      ("compression_stats_interval_secs", "60");
      ("websocket_auth_default_clock_skew_secs", "30");
      ("websocket_auth_min_secret_bytes", "32");
      ("websocket_auth_sha256_hex_len", "64");
      ("cloud_model_defaults_timeout_secs", "2");
      ("cloud_model_defaults_max_pages", "10");
      ("cloud_preview_page_limit", "24");
      ("cloud_preview_max_pages", "4");
      ("feedback_default_rate_limit_secs", "60");
      ("feedback_retry_delays_ms", "250,500");
      ("feedback_sentry_wire_limit_mib", "200");
      ("plugin_capture_ready_timeout_secs", "5");
      ("plugin_capture_poll_ms", "50");
      ("plugin_ready_timeout_secs", "30");
      ("differential_scan19_entries",
       string_of_int Differential_scan.count);
      ("goldens19_crates",
       string_of_int (List.length Goldens.crates)) ]

  (* Embedded constants/endpoints/env names copied verbatim into
     code this round (copy-first rule); no credential value exists
     in this surface. *)
  let embedded_constants =
    [ Remote_client.uds_websocket_handshake_url;
      Remote_client.compression_header;
      Remote_client.zstd_stream_protocol;
      Remote_client.max_unfragmented_header;
      Mcp_catalog.codex_apps_server_name;
      Feedback.diagnostics_attachment_filename;
      Feedback.analytics_capture_env_var;
      Feedback.test_user_config_env_var;
      Feedback.mock_model_slug;
      Feedback.remote_marketplace_hint ]

  let ordering_corners =
    [ "late terminal event preserves newer turn pending requests";
      "turn started aborts pending before noting turn started";
      "pending interrupts answered before turn completion note";
      "guardian command start precedes review notification";
      "strict review only while assessment InProgress";
      "command completion dropped without observed start";
      "error arm notes system error before affects-turn check";
      "stream error never touches turn summary store";
      "user input turn-transition error returns without reply";
      "elicitation guard drops before response interpretation";
      "permissionProfile rejected only on four entry methods";
      "gate close drops queued futures without polling";
      "shared reads batch maximal consecutive run only";
      "discard_closed retains background (gateless) requests";
      "tool without visibility metadata stays model-visible";
      "search relist never publishes into shared Apps inventory";
      "explicit requirement blocks cached catalog fallback";
      "auth token refused before dialing non-loopback ws";
      "compression needs header in both directions";
      "progress first update reserves queue position";
      "auth settings flag exclusivity checked before source";
      "jwt exp checked before nbf issuer audience";
      "model defaults Ultra filtered before catalog query";
      "preview login checked before and after every fetch";
      "realtime local close with no call still sends";
      "feedback event envelope never replayed";
      "accepted upload can still mark rate_limited";
      "gzip envelope sent raw when not smaller" ]

  (* Pure self-check values (not executed this round). *)
  let self_checks =
    [ ( "late terminal preserves newer",
        not
          (Bespoke.finishes_latest_turn ~event_kind:"TurnComplete"
             ~event_turn_id:"t1" ~last_started:(Some "t2")) );
      ( "strict review reason gate",
        Bespoke.strict_review_required ~status:"InProgress"
          ~review_reason:(Some "ElevatedRisk") );
      ( "permission profile wording",
        Message.reject_removed_permission_profile
          ~method_name:"turn/start" ~has_field:true <> None );
      ( "shared read batching",
        Message.drain_batches
          [ Message.Shared_read; Message.Shared_read;
            Message.Exclusive; Message.Shared_read ]
        = [ [ Message.Shared_read; Message.Shared_read ];
            [ Message.Exclusive ]; [ Message.Shared_read ] ] );
      ( "tool visibility default",
        Mcp_catalog.tool_is_model_visible ~visibility:None );
      ( "tool visibility hidden",
        not
          (Mcp_catalog.tool_is_model_visible
             ~visibility:(Some [ Some "app" ])) );
      ( "compression missing echo plain",
        Remote_client.compression_from_response_header None
        = Ok Remote_client.Plain );
      ( "bearer scheme case",
        Remote_client.bearer_from_header (Some "bearer abc")
        = Ok "abc" );
      ( "jwt expired first",
        Remote_client.validate_jwt_claims ~now:100 ~exp:10
          ~nbf:(Some 200) ~iss:None ~aud:[] ~issuer:None
          ~audience:None ~skew:30
        = Error "expired websocket jwt" );
      ( "sha256 hex length",
        Remote_client.parse_sha256_hex (String.make 64 'a')
        <> None );
      ( "project part dotdot",
        not (Cloud.project_part_ok "..") );
      ( "preview repeated cursor",
        Cloud.preview_page_decision ~items_empty:true
          ~has_next_cursor:true ~cursor_repeated:true ~pages_left:3
        = `Error_repeated_cursor );
      ( "feedback event no retry",
        Feedback.envelope_retry_decision ~kind:"event"
          ~retryable:true ~retries_left:2 ~status:(Some 500)
          ~has_retry_after:false
        = `Stop );
      ( "scan entries parse",
        List.for_all
          (fun e -> Differential_scan.split_entry e <> None)
          Differential_scan.entries );
      ( "goldens snap total",
        (fun (_, _, s, _, _) -> s) Goldens.totals = 6) ]
end
