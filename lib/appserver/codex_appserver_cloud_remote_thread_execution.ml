(* Cloud / remote / thread execution-body semantics (T8
   appserver): the foreground reply stream, parked background
   threads, visible preload/commit, transcript event conversion,
   realtime voice session, worker command routing and prepared
   resume of app-server-client cloud_backend, plus the daemon
   remote-control client RPC.  Earlier rounds transcribed cloud
   dispatch decisions and request mapping; this file transcribes
   the execution bodies behind them as pure folds / decision
   functions / ordered plans.  Nothing opens a cloud stream,
   socket or voice session, and no login/dialogue flow runs (12h
   hard rule to 2026-12-24 07:36 CST); live execution and
   differential execution stay deferred past the hard rule.  All
   1:1 first, masking later (user rule): upstream constants and
   wordings in scope are copied verbatim; no credential value
   exists in this surface, so none is registered.

   Upstream (openai/codex 52baeae):
   - Cloud_replies   app-server-client/src/cloud_backend/mod.rs
                     (1,805 lines: Replies, Attachment, replace,
                     install, forward_next, report_loss)
   - Cloud_worker    start_worker, command_thread,
                     run_worker_with_prepared, handle_request,
                     prepared resume, forward/send_notification
   - Cloud_visible   visible.rs (346: Replies/Preloads/Commit,
                     can_preload)
   - Cloud_events    events.rs (204: turn/transcript/item_summary)
   - Cloud_realtime  realtime.rs (345) + realtime_closes.rs (145)
   - Remote_control_client app-server-daemon/src/
                     remote_control_client.rs (835)
   - Thread_surface  thread-scoped cloud operations and wordings
   - Differential_scan / Precision

   Reuse (iron rule, CONTRACT section 6, copy-style only, no dune
   dependency on ocaml_opencode_lib): Codex_json/Codex_rpc (ococ
   lib/json.ml accessor shape, lib/mcp.ml + lib/acp.ml framing
   ancestry); Codex_appserver_thread_daemon_remote string
   helpers.  ococ has no cloud backend or daemon remote-control
   client, so those bodies are new writes. *)

module J = Codex_json
module R = Codex_rpc
module H = Codex_appserver_thread_daemon_remote

let trim = H.trim
let starts_with = H.starts_with
let contains_sub = H.contains_sub
let dedupe_preserve = H.dedupe_preserve

(* ---------------------------------------------------------------- *)
(* Cloud_replies: attachment state, set_active, forward_next.         *)
(* ---------------------------------------------------------------- *)

module Cloud_replies = struct
  let reopen_cloud_thread =
    "Cloud stream ended. Reopen the conversation to reconnect."

  let missing_reply_attachment =
    "Cloud stream is not connected. Reopen the conversation before \
     sending."

  let activation_stream_error =
    "Cloud conversation activated but its stream did not connect. \
     Reopen it before sending."

  (* check_reply_stream separates immediate EOF from a quiet,
     successfully attached stream: ready None is Err(None), ready
     error is Err(Some), ready event is Ok(Some), pending is
     Ok(None).  Unconstrained poll: one ready frame only. *)
  let check_reply_stream = function
    | `Ready_none -> `Err_none
    | `Ready_error -> `Err_some
    | `Ready_event -> `Ok_some
    | `Pending -> `Ok_none

  (* Attachment fields; RunningTurn turn_id None matches any id
     (retained turn may have only active-thread status until its
     first frame).  RestoredTurn Running/Completed. *)
  let attachment_fields =
    [ "turn"; "settings_changed_at"; "identified"; "thread_id";
      "stream" ]

  let running_turn_matches ~turn_id ~id =
    match turn_id with None -> true | Some current -> current = id

  (* Replies fields, declaration order. *)
  let replies_fields =
    [ "stopping"; "plugin_catalog"; "visible"; "settings_read_at";
      "catching_up"; "restored_turn"; "probe_suspended"; "idle";
      "active"; "active_reservation"; "reserved_frames"; "refresh";
      "turn_revision"; "admission_completions"; "parked";
      "poll_parked_first"; "attached"; "generation"; "stream_losses";
      "voice"; "voice_closes"; "latest_status" ]

  (* set_active: refresh/restored/probe/catching-up/turn-revision/
     reservation/reserved-frames reset always; generation wraps
     +1 only when installing Some; attached mirrors presence.
     Dropping the refresh signal also cancels its metadata read;
     an activation snapshot cannot override a newer transcript
     event (turn_revision); terminal ids tracked only while an
     admission receipt is outstanding; latest_status survives EOF
     until unload. *)
  let set_active_effects ~installing =
    [ "refresh = None"; "restored_turn = None";
      "probe_suspended = false" ]
    @ (if installing then [ "generation = generation.wrapping_add(1)" ]
       else [])
    @ [ "catching_up = false"; "turn_revision = 0";
        "active_reservation = default"; "reserved_frames.clear()";
        "active = value"; "attached.store(presence, Relaxed)" ]

  (* next_event fairness: no parked -> foreground; otherwise a
     poll_fn alternates parked-first / foreground-first, flipping
     poll_parked_first on each ready arm, so neither starves and
     selection cancellation keeps all streams in the worker. *)
  let next_event_decision ~parked_empty ~poll_parked_first
      ~parked_ready ~foreground_ready =
    if parked_empty then `Foreground
    else if poll_parked_first && parked_ready then `Parked_flip
    else if foreground_ready then `Foreground_flip
    else if not poll_parked_first then `Parked_poll
    else `Pending

  (* next_foreground_event held-recovery arm: await held open,
     clear held, permit check (ack Err io other reason), prepared
     stream check (ack reply_stream_error), ack Ok is the commit
     point (closed ack drops the stream held), installed stamp,
     observed_idle cleared, stream_losses supersede, install,
     catching_up mirrors active presence. *)
  let held_recovery_plan =
    [ "await held open; take root; held = None";
      "check_permit or ack Err(other reason)";
      "check_prepared_stream or ack Err(reply_stream_error)";
      "ack Ok commit; closed ack drops stream";
      "installed = now; observed_idle = None";
      "stream_losses.supersede(root)";
      "install(root, stream, first, restored)";
      "catching_up = active.is_some()" ]

  (* forward_next pending-recovery arm: login permit check maps
     failure to None reason; success installs, keeps last idle
     observation (same-thread Attach can stay quiet), notifies
     connected unless observed_idle is Some(false); failure sets
     IdleReconnect::Inactive and reports loss. *)
  let pending_recovery_plan =
    [ "await pending open; clear pending";
      "login permit check";
      "install(root, stream, first, None)";
      "notify_connected unless observed_idle == Some(false)";
      "failure: state Inactive, report_loss" ]

  (* Reserved-frame holding: while a reservation is live,
     inventory changes (Archived/Unarchived/Refresh) for other
     threads forward immediately (inventory belongs to the whole
     account), other events queue; at 256 queued frames the
     reservation drops (busy stream beats stalled snapshot);
     stream end replays queued frames, drops reservation, and
     leaves the ended frame for the next write poll.  Unreserved
     polls replay first. *)
  let reserved_frames_cap = 256

  let reserved_frame_decision ~inventory_change ~status_for_active
      ~queued =
    if (not status_for_active) && inventory_change then `Forward_now
    else if queued + 1 >= reserved_frames_cap then `Queue_drop_reservation
    else `Queue

  (* Catching-up / completed-restored polling: one immediately
     available event per poll (navigation can cancel); none ready
     with a completed restored turn refreshes history for that
     turn; none ready otherwise ends catching-up, sends
     IdleReconnect::CaughtUp + ThreadStreamReconnected.
     Probe-suspended with an active turn awaits normally so
     navigation can park the newer reply.  Refresh signal arm is
     biased after the stream; a fired refresh refreshes history
     with no turn id. *)
  let catching_up_decision ~completed_turn ~probe_suspended
      ~active_turn ~event_ready =
    if completed_turn && probe_suspended && active_turn then
      `Await_event
    else if event_ready then `Forward_one
    else if completed_turn then `Refresh_history_turn
    else `Caught_up_notify

  (* Stream end: unload voice; idle recovery stable when
     installed at least 15s ago (or never), attempts reset when
     stable; offer recovery only when observed idle, no completed
     turn, stable, transient error; reason is blocked-recovery
     reason, else REOPEN when not transient; report loss for the
     completed turn so startup can drain it; set_active None. *)
  let stable_stream_secs = 15

  let stream_end_decision ~installed_elapsed_secs ~observed_idle
      ~completed ~transient ~blocked_reason =
    let stable =
      match installed_elapsed_secs with
      | None -> true
      | Some secs -> secs >= stable_stream_secs
    in
    let offer = observed_idle && not completed && stable && transient in
    let reason =
      match blocked_reason with
      | Some r -> Some r
      | None -> if transient then None else Some reopen_cloud_thread
    in
    (stable, offer, reason)

  (* refresh_history: take active or no-op, reset idle, unload
     voice, report loss (reason None => will_retry), set_active
     None.  report_loss records the stream loss, unsupported
     login forces REOPEN, error will_retry is reason.is_none(),
     turn id cloned in when present, ThreadStreamDisconnected
     send is best-effort. *)
  let report_loss ~reason ~unsupported_login ~turn_id =
    let reason =
      match reason with
      | Some r -> Some r
      | None -> if unsupported_login then Some reopen_cloud_thread else None
    in
    let message =
      match reason with Some r -> r | None -> reopen_cloud_thread
    in
    (message, reason = None, turn_id)

  (* while_listening: biased select, future result beats the next
     event; events keep forwarding while awaiting. *)
  let while_listening_biased = [ "future result"; "next_event" ]

  (* replace: parked reply for the id is connectivity-checked and
     promoted; otherwise open_attachment (admit_turn success means
     already attached, None) then install_replacement.
     open_attachment opens while listening, then check_reply_stream
     with activation error mapping. *)
  let replace_plan =
    [ "parked reply? check_connected, promote_parked, Ok";
      "open_attachment: admit_turn ok -> None";
      "while_listening(open); check_reply_stream";
      "install_replacement when opened" ]

  (* prepare_replacement: poll outgoing turn, reset idle,
     supersede stream losses, park outgoing, take active (unload
     voice, notify released when a different thread), clear
     latest_status.  install: settings_changed_at = now (missed
     updates possible), voice native close transport_closed
     before forwarding replacement events, restored turn Running,
     first event forwarded last. *)
  let prepare_replacement_plan =
    [ "poll_outgoing_turn"; "idle.reset";
      "stream_losses.supersede(id)"; "park_outgoing(checking)";
      "take active: unload_voice, notify_released if different";
      "latest_status = None" ]

  let install_plan =
    [ "set_active(Attachment{restored turn, settings_changed_at=now})";
      "voice_closes.native Closed transport_closed";
      "restored_turn = Running(restored id)";
      "forward first event" ]

  let voice_close_reason = "transport_closed"

  (* detach: unload voice; reset idle when held/pending/active
     names the id; clear latest_status for the id; set_active
     None when active matches; parked retain others.
     admit_turn: real write drops the reservation for the same
     thread, one unconstrained forward_next notices a ready
     disconnect (continuous events still let commands progress),
     missing/different active is MissingReplyAttachment. *)
  let detach_plan =
    [ "unload_voice(id)"; "idle.reset when scoped to id";
      "latest_status clear for id"; "set_active(None) when active";
      "parked.retain(thread_id != id)" ]

  let admit_turn_decision ~active_thread ~id =
    if active_thread = Some id then `Admitted else `Missing_attachment
end

(* ---------------------------------------------------------------- *)
(* Cloud_worker: start, command routing, prepared resume, forward.   *)
(* ---------------------------------------------------------------- *)

module Cloud_worker = struct
  (* start_worker: viewer is (non-blank user_id, login account);
     channel capacity 32 with native client, viewer, title
     client, plugins; Requests carries account + user config
     files, loaded/warned_partial_history None; Replies seeded
     from handle (plugin catalog, attached, visible, idle
     recovery, stream losses, stopping); worker spawned. *)
  let channel_capacity = 32

  let viewer_decision ~user_id =
    match user_id with
    | Some user when trim user <> "" -> `Viewer user
    | _ -> `No_viewer

  let start_worker_plan =
    [ "viewer from account user_id + login account";
      "CloudClient::channel_with_native(32, client, viewer, title, plugins)";
      "Requests{client, account, user_config_files, None, None}";
      "Replies seeded from handle + idle Recovery";
      "spawn run_worker"; "AppServerClient::Cloud" ]

  (* command_thread: only work scoped to another task can pass an
     archive; a later request never jumps its own earlier
     command.  ThreadTurnsList/ThreadItemsList name their thread
     directly; other requests use serialization_scope Thread;
     prepare/select/fork/probe/resume/unsubscribe/submit/name
     operations name theirs; everything else is unscoped. *)
  let command_thread_operations =
    [ "ThreadTurnsList"; "ThreadItemsList";
      "serialization_scope Thread"; "PrepareVisibleThread";
      "PrepareThreadResume"; "SelectLoadedThread"; "ForkThread";
      "ProbeRestoredTurn"; "ResumeDisconnectedThread";
      "UnsubscribeIfIdle"; "SubmitUserMessage"; "ThreadNameSaved" ]

  (* run_worker_with_prepared: voice unbounded channel + stop
     oneshot, voice worker spawned with client + plugin catalog;
     command loop interleaves voice, stopping, replies events and
     archive gating by command_thread. *)
  let worker_channels =
    [ "commands"; "voice unbounded"; "stop_voice oneshot";
      "output unbounded" ]

  (* Prepared resume: prepare_thread_resume reads scoped history
     (advance_prepared_resume), commit requires the scoped
     history handle, attachment settings must return, history
     page shape checked, only the prepared conversation's history
     may be read; recovery history read for idle reconnect. *)
  let prepared_resume_wordings =
    [ "Cloud resume commit requires its scoped history handle.";
      "This cloud conversation no longer has a reply attachment to \
       restore.";
      "Cloud resume did not return attachment settings.";
      "Expected a Cloud history page.";
      "Only the prepared Cloud conversation's history may be read \
       here." ]

  (* handle_request rejections and unsupported surfaces, verbatim. *)
  let request_wordings =
    [ "Cloud client notifications are not supported yet.";
      "Answer this cloud approval in another client; TUI approval \
       replies are not supported yet.";
      "Not sent. Check your Cloud login. If it changed, save your \
       draft and restart Codex.";
      "Reopen Cloud to load the selected ChatGPT skill.";
      "Skill download canceled. Prompt not sent.";
      "The cloud sent an unsupported transcript event.";
      "This cloud turn requested an unsupported interaction. Open \
       it in another client to continue." ]

  (* send_rejection wraps preflight failures; archived thread
     error data carries errorType thread_archived + threadId;
     missing reply attachment marker is the JSON string
     "missingReplyAttachment"; history nextCursor is null at the
     end page. *)
  let archived_error_json thread_id =
    J.obj
      [ ("errorType", J.str "thread_archived");
        ("threadId", J.str thread_id) ]

  let missing_reply_marker = "missingReplyAttachment"

  (* forward/send_notification/cloud_error: transcript updates
     become server notifications through Cloud_events; voice and
     output deltas are dropped there; cloud_error builds the
     ErrorNotification with will_retry set by the caller. *)
  let forward_plan =
    [ "transcript update -> Cloud_events::transcript";
      "None updates dropped";
      "send_notification best-effort";
      "cloud_error(id, message) ErrorNotification" ]
end

(* ---------------------------------------------------------------- *)
(* Cloud_visible: preloads, commit, can_preload.                     *)
(* ---------------------------------------------------------------- *)

module Cloud_visible = struct
  (* stream_error maps a missing stream error to the reopen
     wording; present errors keep their display. *)
  let stream_error = function
    | None -> Cloud_replies.reopen_cloud_thread
    | Some message -> message

  (* Preloads: visible-thread preloads are superseded by newer
     selections ("Cloud preload superseded."), commit requires
     attachment settings from resume, and only replies that can
     preload (not active, not parked, visible) start work. *)
  let preload_superseded = "Cloud preload superseded."

  let can_preload ~is_active ~is_parked ~is_visible =
    (not is_active) && (not is_parked) && is_visible

  let visible_plan =
    [ "track visible thread set (watch)";
      "preload visible non-active non-parked threads";
      "supersede stale preloads on selection change";
      "commit preload on select; attachment settings required";
      "release preloads leaving the visible set" ]
end

(* ---------------------------------------------------------------- *)
(* Cloud_events: turn summary + transcript conversion.               *)
(* ---------------------------------------------------------------- *)

module Cloud_events = struct
  let unsupported_turn_status = "The cloud returned an unsupported turn status."

  (* turn(): items empty, items_view NotLoaded, client/root turn
     ids None; status map Completed/Interrupted/Failed/
     InProgress, Unknown bails; error keeps message +
     additional_details, codex_error_info/misalignment None;
     started/completed/duration pass through. *)
  let turn_status_wire = function
    | `Completed -> Ok "completed"
    | `Interrupted -> Ok "interrupted"
    | `Failed -> Ok "failed"
    | `In_progress -> Ok "inProgress"
    | `Unknown -> Error unsupported_turn_status

  let turn_fields =
    [ "id"; "client_turn_id"; "root_turn_id"; "items"; "items_view";
      "status"; "error"; "started_at"; "completed_at"; "duration_ms" ]

  (* TurnCompleted with Unknown status is terminal anyway:
     status becomes Failed and a failure with the unsupported
     wording is inserted only when no error exists. *)
  let completed_unknown_decision ~has_error =
    ( "failed",
      if has_error then `Keep_error else `Insert_unsupported_error )

  (* transcript arms: TurnStarted/TurnCompleted notifications;
     AgentMessageDelta with delta_encoded None; ItemStarted/
     ItemCompleted through item_summary (None drops the update),
     started_at_ms None on completion; Voice, CommandOutputDelta,
     FileChangeOutputDelta, FileChangePatchUpdated drop.  Executor
     paths are not interpreted locally. *)
  let transcript_arms =
    [ ("TurnStarted", "TurnStartedNotification");
      ("TurnCompleted", "TurnCompletedNotification");
      ("AgentMessageDelta", "AgentMessageDeltaNotification");
      ("ItemStarted", "ItemStartedNotification");
      ("ItemCompleted", "ItemCompletedNotification");
      ("Voice", "drop"); ("CommandOutputDelta", "drop");
      ("FileChangeOutputDelta", "drop");
      ("FileChangePatchUpdated", "drop") ]

  (* item_summary: UserMessage (text+elements byte ranges, image
     url/file-id + detail auto/low/high/original, mention),
     AgentMessage (file environment legacy paths, phase
     commentary/final/partial, questions title+options;
     moderation/memory_citation/delivery/intelligent_ui None);
     Reasoning, CommandExecution, FileChange return None.
     Items are untimed. *)
  let item_summary_arms =
    [ ("UserMessage", "payload"); ("AgentMessage", "payload");
      ("Reasoning", "none"); ("CommandExecution", "none");
      ("FileChange", "none") ]

  let image_detail_wire = function
    | `Auto -> "auto"
    | `Low -> "low"
    | `High -> "high"
    | `Original -> "original"

  let agent_phase_wire = function
    | `Commentary -> "commentary"
    | `Final_answer -> "final_answer"
    | `Partial_answer -> "partial_answer"

  let agent_message_none_fields =
    [ "moderation"; "memory_citation"; "delivery"; "intelligent_ui" ]
end

(* ---------------------------------------------------------------- *)
(* Cloud_realtime: voice session lifecycle + closes.                 *)
(* ---------------------------------------------------------------- *)

module Cloud_realtime = struct
  let request_timeout_secs = 30

  (* Session/Voice: one voice session per thread; start requires
     an existing call and no active call; wire params gain
     startBeforeUnixMs deadline and realtimeSessionId call id. *)
  let start_guards ~existing_call ~active_call =
    if not existing_call then
      Error "Cloud voice requires an existing call."
    else if active_call then
      Error "Stop the active Cloud voice call first."
    else Ok ()

  let startup_cancelled = "Cloud voice startup was cancelled."
  let not_connected = "Cloud voice is not connected to this thread."
  let exchange_timeout = "Timed out waiting for Cloud voice."
  let exchange_rejected = "Cloud rejected the voice request."
  let exchange_invalid = "Invalid Cloud voice response."

  let unconfirmed_disconnect =
    "Your local voice call ended, but Cloud did not confirm that \
     it disconnected."

  (* next_stop/shutdown reasons: requested vs transport_closed;
     listen loop forwards captions until close; closes are
     recorded once (local/native), captions drain, no reopen. *)
  let stop_reasons = [ "requested"; "transport_closed" ]

  (* stop_session wire: id, method thread/realtime/stop, params
     threadId + realtimeSessionId; shutdown id
     "cloud-voice-shutdown", one retry "cloud-voice-shutdown-retry"
     when a requested stop returns an error result; unconfirmed
     requested stop surfaces the disconnect wording and the close
     reason becomes transport_closed. *)
  let stop_wire ~id ~thread_id ~session_id =
    J.obj
      [ ("id", J.str id); ("method", J.str "thread/realtime/stop");
        ( "params",
          J.obj
            [ ("threadId", J.str thread_id);
              ("realtimeSessionId", J.str session_id) ] ) ]

  let shutdown_id = "cloud-voice-shutdown"
  let shutdown_retry_id = "cloud-voice-shutdown-retry"

  let stop_retry_decision ~reason ~result_is_error =
    reason = Some "requested" && result_is_error

  (* exchange: 30s timeout, rejected vs invalid response split. *)
  let exchange_outcome = function
    | `Timeout -> Error exchange_timeout
    | `Rejected -> Error exchange_rejected
    | `Invalid -> Error exchange_invalid
    | `Ok value -> Ok value
end

(* ---------------------------------------------------------------- *)
(* Remote_control_client: daemon RPC over the control socket.        *)
(* ---------------------------------------------------------------- *)

module Remote_control_client = struct
  let ready_timeout_secs = 10
  (* Allow the daemon's 30-second pairing request to finish. *)
  let pairing_timeout_secs = 35
  let request_id = 2
  let invalid_params_error_code = -32602

  (* initialize_client: client::initialize with experimental_api
     true, then the initialized notification (params None);
     send context pinned. *)
  let initialize_plan =
    [ "client::initialize(experimental_api=true)";
      "send initialized notification (params None)" ]

  let initialized_send_error = "failed to send initialized notification"

  let send_request_error method_name =
    "failed to send " ^ method_name ^ " request"

  (* Enable/disable params are ephemeral true; pairing params
     manual_code true.  Enable waits for status only while
     Connecting; disable closes after the response; pairing has
     no per-message timeout inside the 35s outer timeout and
     InvalidParams is its own wording (no legacy fallback). *)
  let enable_params = J.obj [ ("ephemeral", J.bool true) ]
  let disable_params = J.obj [ ("ephemeral", J.bool true) ]
  let pairing_params = J.obj [ ("manualCode", J.bool true) ]

  let pairing_timeout_error =
    "timed out waiting for remoteControl/pairing/start response"

  let pairing_rejected_error =
    "remoteControl/pairing/start rejected manual pairing parameters"

  let enable_waits ~status = status = "connecting"

  (* Legacy fallback: send with params; InvalidParams (-32602)
     resends the same id/method with params None; a second
     InvalidParams is "{method} rejected legacy params".  Other
     errors are "{method} failed: {message}"; response parse and
     wait contexts pinned; status notifications are skipped while
     reading; unrelated messages ignored. *)
  let legacy_rejected_error method_name =
    method_name ^ " rejected legacy params"

  let method_failed_error method_name message =
    method_name ^ " failed: " ^ message

  let parse_response_error method_name =
    "failed to parse " ^ method_name ^ " response"

  let wait_response_error method_name =
    "timed out waiting for " ^ method_name ^ " response"

  type read_outcome =
    | Success
    | Invalid_params
    | Failed of string
    | Skip_status_notification
    | Ignore

  let classify_message ~id_matches ~is_response ~error_code
      ~is_status_notification method_name message =
    if id_matches && is_response then Success
    else if id_matches && error_code = Some invalid_params_error_code
    then Invalid_params
    else if id_matches && error_code <> None then
      Failed (method_failed_error method_name message)
    else if is_status_notification then Skip_status_notification
    else Ignore

  (* connect_with_retry: retry until the connect deadline, sleep
     the retry delay between attempts; final error context names
     the socket path. *)
  let connect_ready_error socket_path =
    "app server did not become ready on " ^ socket_path

  (* wait_for_remote_control_status: deadline-bounded reads;
     timeout returns latest with timed_out true (not an error);
     non-notification and unparsable status messages continue;
     first non-Connecting status returns; expiry after the loop
     also sets timed_out. *)
  let wait_status_decision ~status ~timed_out =
    if timed_out then `Return_timed_out
    else if status <> "connecting" then `Return_status
    else `Continue

  (* Ready status conversion drops installation_id and sets
     timed_out false, identically for enable, disable and status
     changed notification shapes. *)
  let ready_status_fields =
    [ "status"; "server_name"; "environment_id"; "timed_out" ]

  let dropped_fields = [ "installation_id" ]
  let status_changed_method = "remoteControl/status/changed"

  (* Test identity facts (registered, not run): initialize id 1,
     server name and codex home fixtures. *)
  let test_facts =
    [ ("initialize_request_id", "1"); ("server_name", "owen-mbp");
      ("codex_home", "/tmp/codex-home") ]
end

(* ---------------------------------------------------------------- *)
(* Thread_surface: thread-scoped cloud operations.                   *)
(* ---------------------------------------------------------------- *)

module Thread_surface = struct
  (* Loaded-thread queries report reply attachments, not retained
     resume metadata; a replacement becomes active only after its
     native attachment opens successfully. *)
  let loaded_thread_rule =
    "loaded queries report reply attachments, not resume metadata"

  let replacement_rule =
    "replacement active only after native attachment opens"

  (* Thread operations routed through the worker keep per-thread
     order (command_thread); parked background threads observe
     turn ids, inventory changes and terminal release; idle
     recovery offers only under the stream-end gates above. *)
  let thread_operations =
    [ "resume"; "fork"; "turns list"; "items list"; "submit";
      "name saved"; "unsubscribe if idle"; "probe restored turn";
      "resume disconnected"; "select loaded"; "prepare visible";
      "prepare resume" ]

  let parked_rules =
    [ "known turn terminal releases parked reply";
      "inventory archived/unarchived/refresh observed";
      "promote parked on replace for same thread";
      "check_connected before promotion" ]
end

module Differential_scan = struct
  let entries =
    [ "cloud check reply stream|app-server-client/src/cloud_backend/mod.rs|codex_appserver_cloud_remote_thread_execution Cloud_replies|notification-order|immediate eof quiet attach split";
      "cloud set active resets|app-server-client/src/cloud_backend/mod.rs|codex_appserver_cloud_remote_thread_execution Cloud_replies|state-compare|generation only on install attached mirror";
      "cloud next event fairness|app-server-client/src/cloud_backend/mod.rs|codex_appserver_cloud_remote_thread_execution Cloud_replies|notification-order|parked foreground alternate flip";
      "cloud held recovery commit|app-server-client/src/cloud_backend/mod.rs|codex_appserver_cloud_remote_thread_execution Cloud_replies|notification-order|ack is commit closed ack drops";
      "cloud pending recovery notify|app-server-client/src/cloud_backend/mod.rs|codex_appserver_cloud_remote_thread_execution Cloud_replies|notification-order|observed idle false suppresses connected";
      "cloud reserved frames inventory|app-server-client/src/cloud_backend/mod.rs|codex_appserver_cloud_remote_thread_execution Cloud_replies|notification-order|inventory forwards cap two five six drops";
      "cloud catching up poll|app-server-client/src/cloud_backend/mod.rs|codex_appserver_cloud_remote_thread_execution Cloud_replies|notification-order|one ready event caught up notify";
      "cloud stream end recovery offer|app-server-client/src/cloud_backend/mod.rs|codex_appserver_cloud_remote_thread_execution Cloud_replies|notification-order|stable fifteen idle transient gates";
      "cloud report loss will retry|app-server-client/src/cloud_backend/mod.rs|codex_appserver_cloud_remote_thread_execution Cloud_replies|jsonrpc-bytes|reason none retry unsupported reopen";
      "cloud replace parked promote|app-server-client/src/cloud_backend/mod.rs|codex_appserver_cloud_remote_thread_execution Cloud_replies|notification-order|check connected before promotion";
      "cloud prepare replacement|app-server-client/src/cloud_backend/mod.rs|codex_appserver_cloud_remote_thread_execution Cloud_replies|state-compare|park outgoing notify released different";
      "cloud install voice close|app-server-client/src/cloud_backend/mod.rs|codex_appserver_cloud_remote_thread_execution Cloud_replies|notification-order|transport closed before first event";
      "cloud detach scoping|app-server-client/src/cloud_backend/mod.rs|codex_appserver_cloud_remote_thread_execution Cloud_replies|state-compare|idle status active parked scoped clear";
      "cloud admit turn disconnect|app-server-client/src/cloud_backend/mod.rs|codex_appserver_cloud_remote_thread_execution Cloud_replies|jsonrpc-bytes|one poll notice missing attachment wording";
      "cloud worker start viewer|app-server-client/src/cloud_backend/mod.rs|codex_appserver_cloud_remote_thread_execution Cloud_worker|state-compare|blank user no viewer capacity thirty two";
      "cloud command thread archive|app-server-client/src/cloud_backend/mod.rs|codex_appserver_cloud_remote_thread_execution Cloud_worker|notification-order|scoped work passes archive own order kept";
      "cloud prepared resume handle|app-server-client/src/cloud_backend/mod.rs|codex_appserver_cloud_remote_thread_execution Cloud_worker|jsonrpc-bytes|scoped history commit attachment settings";
      "cloud request unsupported surfaces|app-server-client/src/cloud_backend/mod.rs|codex_appserver_cloud_remote_thread_execution Cloud_worker|jsonrpc-bytes|notifications approval skill wordings";
      "cloud archived error data|app-server-client/src/cloud_backend/mod.rs|codex_appserver_cloud_remote_thread_execution Cloud_worker|jsonrpc-bytes|thread archived type id missing marker";
      "cloud visible preload supersede|app-server-client/src/cloud_backend/visible.rs|codex_appserver_cloud_remote_thread_execution Cloud_visible|state-compare|superseded wording can preload gates";
      "cloud events turn status|app-server-client/src/cloud_backend/events.rs|codex_appserver_cloud_remote_thread_execution Cloud_events|jsonrpc-bytes|unknown bails completed unknown failed";
      "cloud events transcript drops|app-server-client/src/cloud_backend/events.rs|codex_appserver_cloud_remote_thread_execution Cloud_events|notification-order|voice output deltas dropped item none";
      "cloud events item summary|app-server-client/src/cloud_backend/events.rs|codex_appserver_cloud_remote_thread_execution Cloud_events|jsonrpc-bytes|user agent payloads reasoning none";
      "cloud realtime start guards|app-server-client/src/cloud_backend/realtime.rs|codex_appserver_cloud_remote_thread_execution Cloud_realtime|jsonrpc-bytes|existing call active call order";
      "cloud realtime stop retry|app-server-client/src/cloud_backend/realtime.rs|codex_appserver_cloud_remote_thread_execution Cloud_realtime|notification-order|requested error one retry shutdown id";
      "cloud realtime exchange split|app-server-client/src/cloud_backend/realtime.rs|codex_appserver_cloud_remote_thread_execution Cloud_realtime|jsonrpc-bytes|timeout rejected invalid thirty seconds";
      "remote client initialize|app-server-daemon/src/remote_control_client.rs|codex_appserver_cloud_remote_thread_execution Remote_control_client|jsonrpc-bytes|experimental true initialized params none";
      "remote client enable wait|app-server-daemon/src/remote_control_client.rs|codex_appserver_cloud_remote_thread_execution Remote_control_client|notification-order|connecting waits ten seconds timed out flag";
      "remote client legacy fallback|app-server-daemon/src/remote_control_client.rs|codex_appserver_cloud_remote_thread_execution Remote_control_client|jsonrpc-bytes|invalid params resend none second wording";
      "remote client pairing timeout|app-server-daemon/src/remote_control_client.rs|codex_appserver_cloud_remote_thread_execution Remote_control_client|jsonrpc-bytes|thirty five outer manual code rejected";
      "remote client read classify|app-server-daemon/src/remote_control_client.rs|codex_appserver_cloud_remote_thread_execution Remote_control_client|jsonrpc-bytes|status notifications skipped unrelated ignored";
      "remote client connect retry|app-server-daemon/src/remote_control_client.rs|codex_appserver_cloud_remote_thread_execution Remote_control_client|state-compare|deadline retry ready wording socket path";
      "remote client ready status shape|app-server-daemon/src/remote_control_client.rs|codex_appserver_cloud_remote_thread_execution Remote_control_client|jsonrpc-bytes|installation id dropped timed out false";
      "cloud thread loaded attachments|app-server-client/src/cloud_backend/mod.rs|codex_appserver_cloud_remote_thread_execution Thread_surface|state-compare|reply attachments not resume metadata";
      "cloud parked terminal release|app-server-client/src/cloud_backend/parked.rs|codex_appserver_cloud_remote_thread_execution Thread_surface|notification-order|known turn terminal inventory observed";
      "filename norm scan cloud remote|occx/lib/appserver|codex_appserver_cloud_remote_thread_execution Differential_scan|file-compare|standing item zero residue" ]

  let entry_count = List.length entries
  let first_index = 331
  let last_index = first_index + entry_count - 1
end

module Precision = struct
  let constants =
    [ ("reserved_frames_cap", "256");
      ("stable_stream_secs", "15");
      ("channel_capacity", "32");
      ("realtime_request_timeout_secs", "30");
      ("remote_ready_timeout_secs", "10");
      ("remote_pairing_timeout_secs", "35");
      ("remote_request_id", "2");
      ("invalid_params_error_code", "-32602") ]

  let ordering_corners =
    [ "generation increments only when installing an attachment";
      "ack success is the held-recovery commit point";
      "inventory frames bypass reserved holding";
      "voice close precedes replacement first event";
      "admit_turn polls once before rejecting";
      "completed unknown turn status becomes failed";
      "requested voice stop retries exactly once";
      "legacy fallback resends same id with no params";
      "pairing invalid params has no legacy fallback";
      "ready status timeout is a flag not an error" ]

  let self_check_values =
    [ Cloud_replies.reserved_frames_cap;
      Cloud_worker.channel_capacity;
      Remote_control_client.request_id;
      Differential_scan.entry_count;
      List.length Cloud_events.transcript_arms ]
end
