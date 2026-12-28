(* Completeness deepening round 50 (appserver line, dispatch
   round 49): executable decision core for the daemon recovery,
   remote-control and workspace-routing census entries:
   daemon_update_recovery.rs (managed restart resumes loaded
   threads and goal without a client, graceful vs force
   shutdown, snapshot candidate eligibility, admitted resume
   preservation, blocked rollout writer, child result received
   during drain, interrupted-turn recording across outcomes),
   remote_control.rs (managed-requirements gate on every RPC,
   explicit startup failure, listen-off persisted preference,
   enable/disable/status/pairing/client-management shapes,
   durable vs ephemeral preference, daemon-lock persistence,
   stdio EOF exit and writer release) and workspace_routing.rs
   (saved-workspace discovery once, no-selected-workspace and
   api-only preservation, failed/malformed discovery never
   unrestricted, reused refresh token, login/switch/logout
   notification order, late discovery discard, requirements
   failure without startup fallback, backend-config change
   retry) (openai/codex 52baeae).  Pure decisions, gates,
   counts and wire shapes are transcribed; live daemon process
   control, rollout/sqlite persistence, model turns, relay
   enrollment/pairing, accounts/check discovery and saved-login
   store stay behind these decisions.  Overlap registered only:
   ococ has session/daemon-adjacent handling but no app-server
   daemon recovery snapshot, remoteControl or workspace-routing
   dispatch; no ococ code linked.  Production deviations fixed
   this round: remoteControl/* ignored requirements.toml
   allow_remote_control = false (status/read still answered
   disabled, the rest reported unavailable); every remoteControl
   RPC now rejects with -32600 "remote control is disabled by
   managed requirements" when the requirement disables it, and
   remoteControl/disable returns the disabled status shape
   instead of the unavailable error. *)

let transcribed_modules =
  [
    ("app-server/tests/suite/v2/daemon_update_recovery.rs", 1143);
    ("app-server/tests/suite/v2/remote_control.rs", 1542);
    ("app-server/tests/suite/v2/workspace_routing.rs", 600);
  ]

(* ---------- daemon update recovery ---------- *)

(* Snapshot candidates are the loaded persistent root threads:
   ephemeral, archived, child (sub-agent) and parented threads
   are skipped; a snapshot write failure is tolerated and the
   shutdown still succeeds. *)
type snapshot_thread_kind =
  | Persistent_root
  | Ephemeral_thread
  | Archived_thread
  | Child_thread
  | Parented_thread

let snapshot_candidate = function
  | Persistent_root -> true
  | Ephemeral_thread | Archived_thread | Child_thread
  | Parented_thread ->
      false

let snapshot_write_failure_tolerated = true
let snapshot_scenarios =
  [ "write_failure"; "ephemeral"; "archived"; "child"; "parented" ]

(* Graceful shutdown waits for active work: a running turn, an
   admitted resume still initializing, or a blocked rollout
   writer.  A second shutdown request forces exit even with
   active work or a blocked writer. *)
type shutdown_phase = Graceful_wait | Force_exit

let shutdown_phase ~requests ~active_work =
  if requests >= 2 then Force_exit
  else if active_work then Graceful_wait
  else Force_exit

let graceful_waits_for_active_turn = true
let graceful_waits_for_admitted_resume = true
let graceful_waits_for_blocked_rollout_writer = true
let force_shutdown_exits_with_active_work = true
let force_shutdown_exits_with_blocked_writer = true

(* Admitted resume: the recovery file is not written while the
   resume is still admitted-but-unfinished; once it completes
   the resumed thread id is the sole candidate. *)
let admitted_resume_snapshot_before_release = false
let admitted_resume_preserved_in_snapshot = true

(* Restart: an invalid pre-existing recovery file is discarded
   at startup; after a graceful shutdown the snapshot holds
   exactly the loaded thread ids (active and idle alike);
   missing candidates are skipped on recovery, the recovery
   file is removed once consumed, loaded threads resume and
   an active goal continues without any client reconnecting,
   preserving model, conversation, dynamic tools and the
   thread id; the idle thread appears in thread/loaded/list. *)
let invalid_recovery_file_discarded_at_startup = true
let snapshot_includes_active_and_idle_loaded = true
let missing_recovery_candidate_skipped = true
let recovery_file_removed_after_consumption = true
let restart_resumes_without_client = true
let restart_goal_continues_without_client = true
let restart_preserves_model_and_dynamic_tools = true

(* Drain: a child result received during drain is preserved
   into the parent conversation; new work admitted during
   drain is rejected, but the guard turn keeps the drain open
   until it finishes. *)
let drain_new_work_error = "Server is draining"
let drain_preserves_child_result = true
let drain_guard_turn_keeps_drain_open = true

(* Interrupted-turn recording: every outcome except completed,
   canceled and compacting records the interrupted turn (turn
   id, output schema, service tier "default", local
   environment) alongside the loaded set; the legacy candidate
   array still contains the thread id so older binaries can
   read it.  On recovery the interrupted turn shows status
   "interrupted" ahead of the continuation "inProgress", the
   continuation is a new turn id carrying the original input
   plus "Continue the unfinished work", the output schema and
   (plan mode) the plan-mode collaboration instructions, in
   exactly one extra inference request. *)
let interrupted_outcomes =
  [
    "running";
    "plan";
    "read_only";
    "stricter_config";
    "different_environment";
    "legacy_snapshot";
  ]

let non_interrupted_outcomes = [ "completed"; "canceled"; "compacting" ]

let records_interrupted_turn outcome =
  List.mem outcome interrupted_outcomes

let interrupted_service_tier = "default"
let legacy_snapshot_contains_thread_id = true
let recovered_turn_statuses = [ "interrupted"; "inProgress" ]
let continuation_prompt = "Continue the unfinished work"
let continuation_new_turn_id = true

(* ---------- remote control ---------- *)

let disabled_by_requirements_message =
  "remote control is disabled by managed requirements"

let disabled_by_requirements_error =
  (-32600, disabled_by_requirements_message)

(* allow_remote_control = false rejects every remoteControl
   RPC (enable, disable, status/read, pairing/start,
   pairing/status, client/list, client/revoke) with the
   requirements error, and the status notification reports
   disabled with no environment id.  allow_remote_control =
   true neither enables nor blocks: status/read still reports
   disabled until an explicit enable. *)
let remote_control_rpcs =
  [
    "remoteControl/enable";
    "remoteControl/disable";
    "remoteControl/status/read";
    "remoteControl/pairing/start";
    "remoteControl/pairing/status";
    "remoteControl/client/list";
    "remoteControl/client/revoke";
  ]

(* requirements.toml: a top-level allow_remote_control boolean;
   absent or unparsable means no requirement. *)
let allow_remote_control_of_requirements text =
  let found = ref None in
  List.iter
    (fun line ->
      let line = String.trim line in
      if
        String.length line > 20
        && String.sub line 0 20 = "allow_remote_control"
      then
        match String.index_opt line '=' with
        | Some eq ->
            let value =
              String.trim
                (String.sub line (eq + 1)
                   (String.length line - eq - 1))
            in
            if value = "false" then found := Some false
            else if value = "true" then found := Some true
        | None -> ())
    (String.split_on_char '\n' text);
  !found

let rpc_rejected_by_requirements ~allow_remote_control method_ =
  allow_remote_control = Some false
  && List.mem method_ remote_control_rpcs

let allow_true_enables_remote_control = false
let allow_true_blocks_remote_control = false

(* Explicit remote-control startup under disabled requirements
   fails with InvalidInput carrying the requirements message
   before the listen socket is created. *)
let explicit_startup_failure_kind = "InvalidInput"
let explicit_startup_creates_socket = false

(* Listen-off startup: a persisted enable is honored (the
   server stays up serving remote control); without a
   persisted enable (absent or false) it exits; a persisted
   enable is ignored when requirements disable remote control
   (nonzero exit, no connection, enrollment stays persisted). *)
type listen_off_outcome = Serve_remote_control | Exit_without_serving

let listen_off_outcome ~allow_remote_control ~persisted_enable =
  if allow_remote_control = Some false then Exit_without_serving
  else if persisted_enable = Some true then Serve_remote_control
  else Exit_without_serving

let listen_off_requirements_keeps_enrollment_persisted = true

(* Status shapes: disable and status/read before enable report
   disabled with a non-empty server name and installation id
   and no environment id; enable waits for enrollment, then
   reports connecting with the enrolled environment id;
   status/read after enable also reports connecting. *)
type connection_status = Disabled | Connecting

let status_wire = function Disabled -> "disabled" | Connecting -> "connecting"

let disable_status = Disabled
let status_read_before_enable = Disabled
let enable_status_after_enrollment = Connecting
let status_read_after_enable = Connecting
let enable_response_waits_for_enrollment = true
let disabled_environment_id = None
let enrolled_environment_id = Some "environment-id"

(* Pairing: pairing/start returns pairing artifacts (no
   serverId in the result) after the enrolled status
   notification, pairing/status tracks the code, and pairing
   also works after an ephemeral enable.  Client management
   (list with cursor/limit/order, revoke) works while remote
   control is disabled, hitting the environments clients
   endpoints. *)
let pairing_result_has_server_id = false
let pairing_works_after_ephemeral_enable = true
let client_management_works_while_disabled = true
let clients_list_path environment_id =
  "/backend-api/wham/remote/control/environments/" ^ environment_id
  ^ "/clients"

let clients_revoke_path environment_id client_id =
  clients_list_path environment_id ^ "/" ^ client_id

(* Durable vs ephemeral: a plain enable/disable RPC updates
   the durable preference (state db, or app-server-daemon/
   settings.json {"remoteControlEnabled": bool} for a managed
   daemon); an ephemeral RPC never writes it.  A busy daemon
   lock neither blocks the RPC nor lets it overwrite settings
   being changed by the daemon.  Disable waits for an
   in-flight durable enable before answering disabled. *)
let rpc_updates_durable_preference ~ephemeral = not ephemeral
let managed_settings_key = "remoteControlEnabled"
let busy_daemon_lock_blocks_rpc = false
let busy_daemon_lock_overwrites_settings = false
let disable_waits_for_in_flight_enable = true

(* Stdio EOF exits cleanly even with a live remote-control
   connection, and releases the thread writer held by a
   pending enable so a secondary client can resume the thread
   (the in-flight resume first errors -32600 while the writer
   is held). *)
let stdio_eof_exits_with_connection = true
let stdio_eof_releases_thread_writer = true
let held_writer_resume_error_code = -32600

(* ---------- workspace routing ---------- *)

(* A saved ChatGPT login with a selected workspace discovers
   routing once (accounts/check plus the cloud bundle, four
   backend calls even when responses are slow; a very slow
   accounts response is retried once), reports the selected
   account (never the default account) with its origin and
   constraint, emits workspaceRoutingReady, and serves repeat
   reads from cache.  Without a selected workspace, or for an
   api-key-only login, no discovery runs and the account is
   preserved with workspaceRouting null. *)
let saved_workspace_discovery_calls = 4
let saved_workspace_accounts_retries_when_slow = 2
let saved_workspace_is_default_account = false
let routing_ready_reason = "workspaceRoutingReady"

let discovery_runs ~auth_mode ~selected_workspace =
  auth_mode = "chatgpt" && selected_workspace

let no_selected_workspace_routing = None
let api_only_login_routing = None

(* Failed, unavailable or malformed discovery never returns
   an unrestricted success: stable clients get the
   "workspace routing discovery failed" error, and a later
   healthy discovery recovers the selected routing. *)
let discovery_failed_message = "workspace routing discovery failed"
let failed_discovery_returns_unrestricted = false
let discovery_recovers_after_failure = true

(* A reused refresh token fails the turn as Unauthorized with
   a sign-in-again message. *)
let reused_refresh_token_error_code = "refresh_token_reused"
let reused_refresh_token_turn_error = "unauthorized"
let reused_refresh_token_message_parts =
  [ "refresh token was already used"; "sign in again" ]

(* Login and workspace switch notify account/updated only
   after routing is ready for the new account; logout clears
   routing (account null, workspaceRouting null).  Late
   startup discovery is discarded on workspace switch and on
   logout, so reads keep serving the current account. *)
let notify_after_routing_ready = true
let logout_clears_routing = true
let late_discovery_discarded_on_switch = true
let late_discovery_discarded_on_logout = true

(* Failed workspace requirements (invalid requirements or a
   non-file config) do not fall back to startup config: login
   completes unsuccessfully and account/read errors -32603
   with the requirements message.  A backend config change
   during discovery is retried with fresh config: the first
   login completes with the configuration-changed error and
   the retry serves the new origin/constraint. *)
let requirements_failure_falls_back_to_startup = false
let requirements_failure_error_code = -32603

let config_changed_during_discovery_error =
  "configuration changed during workspace routing discovery; retry \
   account/read"

let config_changed_retries_with_fresh_config = true
