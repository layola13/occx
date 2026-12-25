(* Completeness deepening round 60 (appserver line, dispatch
   round 59): executable decision core for the remaining
   unpinned runtime-surface census entries:
   fs/unique_directory.rs (concurrent claims, permitted
   redirects), rollout_compress_tests.rs (startup run with
   compression disabled, experimental gate),
   daemon_shutdown_tests.rs (pid-matched consumption, invalid
   requests kept), stderr_log_tests.rs (legacy writer position,
   bounded previous tail, live prune with handoff exclusion,
   stalled worker drop count), managed_install_path_tests.rs
   (package/legacy discovery, stable installer-owned updater,
   older binary probe), update_policy_tests.rs (managed policy),
   thread_sample_cancel_context_tests.rs (matching contexts
   only), client_tool_catalog_tests.rs (live call releases
   state, accepted task permit), websocket_compression_tests.rs
   and connection_handling_websocket_compression_tests.rs
   (negotiation on tcp/local/public listeners), thread_state.rs
   (shutdown cancels listeners before releasing watches),
   process_exec.rs (spawn-before-exit, exec-failure handle
   release, kill), event_mapping.rs (executor path convention,
   optional completion count), v2/config_tests.rs (null
   excludeOrigins), main_tests.rs (CLI overrides, grpc code-mode
   host, invalid host redaction), rpc_delay_tests.rs (delay/EOF,
   shared deadline, write error, zero-delay loopback),
   test_app_server_tests.rs (partial message preservation),
   agent_message_board.rs (shared namespace in three cases),
   attestation.rs (header round trip in two cases),
   auth_storage_originator_tests.rs (per-connection and thread
   originators), output_schema.rs (per-turn schema), plan_item.rs
   (proposed-plan block), request_user_input.rs (blocking plan
   vs non-blocking default), server_diagnostics.rs (process and
   thread gauge, experimental gate) and thread_loaded_list.rs
   (loaded ids, cursor pagination) (openai/codex 52baeae).
   Pure decisions, gates, counts and wire shapes are
   transcribed; live executors, daemon processes, sockets,
   model turns, sqlite stores and websocket handshakes stay
   behind these decisions.  Overlap registered only: ococ has
   no app-server daemon install layout, websocket compression
   negotiation, message board or attestation surface; no ococ
   code linked.  Production deviations fixed this round:
   fs/createUniqueDirectory omitted subdirectoriesCreated, never
   created the requested subdirectories and used a timestamp
   suffix after the numbered candidates instead of a UUID;
   thread/loaded/list ignored cursor/limit pagination;
   rollout/compress demanded a thread and answered a fabricated
   path shape instead of the empty RolloutCompressResponse;
   server/diagnostics omitted the core.threads.live gauge. *)

let transcribed_modules =
  [
    ("app-server/tests/suite/v2/fs/unique_directory.rs", 223);
    ("app-server/tests/suite/v2/rollout_compress_tests.rs", 162);
    ("app-server-transport/src/daemon_shutdown_tests.rs", 22);
    ("app-server-daemon/src/backend/stderr_log_tests.rs", 217);
    ("app-server-daemon/src/managed_install_path_tests.rs", 130);
    ("app-server-daemon/src/update_policy_tests.rs", 17);
    ("app-server/src/thread_sample_cancel_context_tests.rs", 56);
    ("codex-mcp/src/client_tool_catalog_tests.rs", 89);
    ( "app-server-transport/src/transport/\
       websocket_compression_tests.rs",
      201 );
    ( "app-server/tests/suite/v2/\
       connection_handling_websocket_compression_tests.rs",
      84 );
    ("app-server/src/thread_state.rs", 1101);
    ("app-server/tests/suite/v2/process_exec.rs", 426);
    ("app-server-protocol/src/protocol/event_mapping.rs", 761);
    ("app-server-protocol/src/protocol/v2/config_tests.rs", 40);
    ("app-server/src/main_tests.rs", 85);
    ("app-server/tests/common/rpc_delay_tests.rs", 176);
    ("app-server/tests/common/test_app_server_tests.rs", 35);
    ("app-server/tests/suite/v2/agent_message_board.rs", 387);
    ("app-server/tests/suite/v2/attestation.rs", 204);
    ("app-server/tests/suite/v2/auth_storage_originator_tests.rs", 268);
    ("app-server/tests/suite/v2/output_schema.rs", 220);
    ("app-server/tests/suite/v2/plan_item.rs", 253);
    ("app-server/tests/suite/v2/request_user_input.rs", 179);
    ("app-server/tests/suite/v2/server_diagnostics.rs", 112);
    ("app-server/tests/suite/v2/thread_loaded_list.rs", 98);
  ]

(* ---------- fs unique directory ---------- *)

(* Concurrent identical claims separate: the first claim takes
   the preferred name, the second the -2 sibling, each with the
   requested subdirectories created and reported.  Redirects
   resolve only through the explicitly permitted root: without
   resolveSymlinksThrough the claim is rejected before anything
   is created in the target, a redirect below the permitted
   root is rejected, and a symlink at the preferred name itself
   is skipped to the -2 candidate inside the permitted target,
   leaving the outside directory empty.  Every rejection carries
   directoryClaimAttempted=false. *)
let unique_directory_method = "fs/createUniqueDirectory"

let unique_directory_candidates base =
  base :: List.init 99 (fun i -> Printf.sprintf "%s-%d" base (i + 2))

let unique_directory_claim ~taken base =
  List.find_opt (fun candidate -> not (List.mem candidate taken))
    (unique_directory_candidates base)

let unique_directory_subdirectories_created = true
let unique_directory_error_code = -32600
let unique_directory_claim_attempted_on_reject = false

type redirect_position = At_permitted_root | Below_permitted_root
  | At_preferred_name

let redirect_resolves ~permitted = function
  | At_permitted_root -> permitted
  | Below_permitted_root -> false
  | At_preferred_name -> false

(* ---------- rollout compress ---------- *)

(* rollout/compress takes no params and answers the empty
   response; the worker then replaces the plain rollout with
   its .jsonl.zst sibling even when local thread store
   compression was disabled at startup, and resume by relative
   path reads identical turns.  Without the experimentalApi
   capability the request is rejected before dispatch. *)
let rollout_compress_method = "rollout/compress"
let rollout_compress_response_fields = []
let rollout_compress_runs_when_disabled_at_startup = true
let rollout_compressed_extension = "jsonl.zst"
let rollout_compress_resume_turns_identical = true

let experimental_gate_error method_name =
  (-32600, method_name ^ " requires experimentalApi capability", None)

(* ---------- daemon shutdown request ---------- *)

(* The shutdown file holds exactly the target pid as decimal
   text: only that pid consumes it (exactly once); a descendant
   inheriting the control path cannot consume another process's
   request, and empty, truncated, junk-suffixed or non-UTF8
   contents are never consumed and stay on disk. *)
let shutdown_request_consumed ~contents ~pid =
  contents = string_of_int pid

let shutdown_request_kept_after_invalid = true

(* ---------- daemon stderr log ---------- *)

(* Bounds: the live log prunes past 1MiB keeping a 256KiB
   previous tail; the nonblocking writer queues 64 records of
   at most 16KiB and drops (counting) beyond that instead of
   waiting for a stalled worker, and process shutdown does not
   wait either. *)
let stderr_max_current_bytes = 1024 * 1024
let stderr_max_previous_bytes = 256 * 1024
let stderr_queued_records = 64
let stderr_max_record_bytes = 16 * 1024

let stderr_previous_tail ~contents =
  let len = String.length contents in
  if len <= stderr_max_previous_bytes then contents
  else String.sub contents (len - stderr_max_previous_bytes)
         stderr_max_previous_bytes

(* preserve: no current log creates no previous file; an empty
   launch keeps the earlier tail; a non-empty launch replaces
   it with its own bounded tail. *)
let stderr_preserve ~current ~previous =
  match current with
  | None -> previous
  | Some "" -> previous
  | Some contents -> Some (stderr_previous_tail ~contents)

(* prune: at or under the cap nothing changes; a failed tail
   publication leaves the live log untouched; handoff disables
   pruning (successful handoff keeps it disabled after unlock,
   failed handoff restores it); inherited append handles keep
   writing into the pruned file.  A legacy non-append writer's
   offset is reset by pruning, so its next writes land at the
   start with no sparse hole. *)
let stderr_prune_due ~size = size > stderr_max_current_bytes

let stderr_prune_applies ~size ~pruning_enabled ~tail_publish_ok =
  stderr_prune_due ~size && pruning_enabled && tail_publish_ok

let stderr_append_handle_survives_prune = true
let stderr_legacy_writer_position_reset = true

let stderr_dropped_lines ~queued ~capacity =
  max 0 (queued - capacity)

let stderr_logging_waits_for_worker = false

(* ---------- managed install path ---------- *)

(* Discovery: with nothing installed the dedicated
   packages/app-server-daemon/current/bin path is the default.
   A legacy standalone install is adopted only once the daemon
   has actually run from it (app-server.stderr.log present;
   settings/lock files alone do not establish ownership), and
   the packaged bin/ layout wins over the legacy flat layout.
   Once migrated (daemon.stderr.log / daemon.pid evidence),
   losing the dedicated selection never reactivates the old
   CLI; an unreadable dedicated selection still wins. *)
type install_evidence = {
  app_server_stderr_log : bool;
  daemon_stderr_log : bool;
  app_server_pid : bool;
  daemon_pid : bool;
  dedicated_unreadable : bool;
}

type package_root = Dedicated | Standalone

let package_root_of_evidence e =
  if e.dedicated_unreadable || e.daemon_pid then Dedicated
  else if e.daemon_stderr_log && not e.app_server_stderr_log then
    Standalone
  else if e.app_server_pid && not e.app_server_stderr_log then
    Standalone
  else Dedicated

let managed_bin_layout ~packaged_bin_exists =
  if packaged_bin_exists then "current/bin" else "current"

let legacy_adopted ~app_server_stderr_log = app_server_stderr_log

(* The updater runs only for a stable, installer-owned release:
   current must point at a non-prerelease release whose name
   matches the auto-update-version marker; a stale marker, a
   pinned (absent) marker, an alpha release or a local build
   all refuse.  An older managed binary that exits nonzero on
   the update-loop probe does not claim support. *)
let is_stable_release_name name =
  not (String.contains name '-')
  || (let parts = String.split_on_char '-' name in
      match parts with
      | _version :: _target -> true
      | _ -> false)

let stable_standalone_release ~release_name ~marker ~is_prerelease
    ~is_local_build =
  (not is_prerelease) && (not is_local_build)
  && marker = Some release_name

let supports_update_loop ~probe_exit_code = probe_exit_code = 0

(* ---------- daemon update policy ---------- *)

(* Managed requirements: absent policy allows updates,
   daemon_updates=false forbids them, and an invalid policy
   value is an error rather than a silent allow. *)
type update_policy = Policy_absent | Policy_bool of bool
  | Policy_invalid

let updates_allowed = function
  | Policy_absent -> Ok true
  | Policy_bool allowed -> Ok allowed
  | Policy_invalid -> Error "invalid daemon_updates policy"

(* ---------- thread sample cancellation ---------- *)

(* thread/sample/cancel signals only a context whose connection
   id and request id (integer vs string distinct) match exactly
   and whose method is thread/sample; every other method
   (including the cancel itself and userVerification methods) is
   untouched, repeat cancels are harmless, the context stays
   registered until its connection closes. *)
type request_id = Integer_id of int | String_id of string

let sample_cancel_signals ~method_name ~target_connection
    ~target_request ~connection ~request =
  method_name = "thread/sample"
  && connection = target_connection && request = target_request

let sample_context_count_after_cancel = 1
let sample_context_count_after_close = 0

(* ---------- MCP client tool catalog ---------- *)

(* A live call releases catalog state (the current snapshot is
   writable while the call runs); refreshes fetch serially, a
   fetch may finish while a call runs, and cancelling the
   earlier fetch unblocks the queued refresh.  Once a task is
   accepted its permit can be dropped without ending the task,
   so refresh and new calls proceed while it stays pending. *)
let catalog_live_call_holds_state = false
let catalog_refreshes_fetch_serially = true
let catalog_fetch_finishes_during_call = true
let catalog_cancel_unblocks_refresh = true
let catalog_accepted_task_blocks_refresh = false
let catalog_accepted_task_blocks_new_calls = false

(* ---------- websocket compression ---------- *)

(* Negotiation is identical on the TCP listener, the local
   control socket and the public RPC listener: the
   zstd-stream-v1 offer is echoed only when the server feature
   is enabled and the offer matches exactly; no offer or a
   future protocol stays plain.  Negotiated peers exchange
   binary zstd frames retaining stream history across messages,
   plain peers exchange text, ping still answers pong with the
   same payload, and close surfaces ConnectionClosed. *)
let websocket_compression_header = "x-codex-app-server-compression"
let zstd_stream_protocol = "zstd-stream-v1"

let compression_negotiated ~server_enabled ~offer =
  server_enabled && offer = Some zstd_stream_protocol

type frame_kind = Text_frame | Binary_frame

let frame_kind_of_negotiation negotiated =
  if negotiated then Binary_frame else Text_frame

let compression_history_retained = true
let ping_payload_echoed_in_pong = true
let compression_feature_flag = "features.app_server_websocket_compression"

(* ---------- thread state shutdown ---------- *)

(* clear_all_listeners cancels every listener before releasing
   its file watches: the cancel signal is already delivered
   while the returned watch registration still reports success,
   so shutdown never drops watches under a live listener. *)
let shutdown_order = [ "cancel_listeners"; "release_watches" ]
let watch_registration_succeeds_at_shutdown = true

(* ---------- process exec ---------- *)

(* process/spawn answers {} as soon as the handle is registered,
   before exit; identity env vars (OpenAI_Federation_Rule_Id,
   OPENAI_IDENTITY_TOKEN_FILE) are stripped from the child;
   process/exited then carries handle, exit code,
   outputDrainTimedOut=false and uncapped stdout/stderr.
   An exec failure answers "failed to spawn process: ..." and
   releases the handle so the same handle retries.  process/kill
   answers {} and the exited notification reports a nonzero
   code with empty, uncapped output. *)
let process_spawn_response_fields = []
let process_kill_response_fields = []

let process_env_stripped name =
  name = "OpenAI_Federation_Rule_Id"
  || name = "OPENAI_IDENTITY_TOKEN_FILE"

let process_spawn_failure_prefix = "failed to spawn process:"
let process_handle_released_on_exec_failure = true
let process_exited_drain_timed_out = Some false
let process_kill_exit_code_nonzero = true

(* ---------- event mapping ---------- *)

(* A streamed rename resolves the move path under the
   executor's own path convention: a Windows drive cwd keeps
   the UNC double slash (env://build//server/share/new.txt)
   while a relative workspace cwd does not
   (env://build/server/share/new.txt); the source pathUri joins
   the cwd verbatim.  contentTokenCount is optional envelope
   metadata: null, 0 and 23 all serialize, and a wire payload
   without the field deserializes back to None. *)
let rename_move_path_uri ~cwd_is_windows_drive ~move_path =
  if cwd_is_windows_drive then "env://build" ^ move_path
  else
    let rec strip i =
      if i < String.length move_path && move_path.[i] = '/' then
        strip (i + 1)
      else String.sub move_path i (String.length move_path - i)
    in
    "env://build/" ^ strip 0

let completion_count_field = "contentTokenCount"
let completion_count_optional_on_wire = true

(* ---------- config read params ---------- *)

(* Python clients send excludeOrigins: null; null and omitted
   deserialize identically (cwd null likewise). *)
let config_read_null_option_equals_omitted = true

(* ---------- app-server CLI ---------- *)

(* -c/--config overrides parse in order into TOML values;
   --listen off is accepted alongside them.  A process-scoped
   grpc code-mode host must be a bare https origin: other
   schemes, paths, fragments, queries and embedded credentials
   are ValueValidation errors whose rendering never leaks the
   credential user or secret. *)
let cli_config_override_keys overrides = List.map fst overrides
let cli_listen_off_accepted = true

let code_mode_host_accepted url =
  let starts prefix =
    String.length url >= String.length prefix
    && String.sub url 0 (String.length prefix) = prefix
  in
  starts "https://"
  && (let rest = String.sub url 8 (String.length url - 8) in
      rest <> "" && not (String.contains rest '/')
      && not (String.contains rest '#')
      && not (String.contains rest '?')
      && not (String.contains rest '@'))

let code_mode_host_error_kind = "ValueValidation"
let code_mode_host_error_redacts_credentials = true

(* ---------- rpc delay interposer ---------- *)

(* The test delay proxy holds each direction for the configured
   delay: nothing arrives before it, the payload and then EOF
   flush after it; burst chunks share one deadline from the
   first chunk rather than delaying per chunk.  A write error
   (BrokenPipe) cancels and drops the reader.  Zero delay is a
   plain loopback forward, and dropping the interposer closes
   both active sockets (reads return 0). *)
let delay_flushes_payload_then_eof = true
let delay_burst_shares_one_deadline = true
let delay_write_error_kind = "BrokenPipe"
let delay_write_error_drops_reader = true
let delay_drop_closes_both_sockets = true

let delay_deadline ~first_chunk_at ~delay_ms = first_chunk_at + delay_ms

(* ---------- test app server harness ---------- *)

(* A timed-out notification read preserves the partial line:
   peek_stdout shows the fragment, assert_no_notification for
   another method times out cleanly, and once the rest of the
   line arrives the completed notification parses whole. *)
let partial_message_preserved_across_timeout = true

(* ---------- agent message board ---------- *)

(* Board tools share the multi-agent namespace (default
   "collaboration", or the configured tool_namespace) with
   identical descriptions, so strict collision checking passes
   and spawn_agent/get_channels/post are all advertised under
   it; get_channels on an empty board answers the empty page.
   Delivery bypasses the host callback: automatic, SQLite and
   in-memory boards all reach the native child through
   thread/inject_items as a CHANNEL_POST agent_message, queued
   mail included, with the host notification list staying
   empty. *)
let board_default_namespace = "collaboration"
let board_tools = [ "spawn_agent"; "get_channels"; "post" ]

let board_namespace configured =
  Option.value configured ~default:board_default_namespace

let board_empty_channels_page =
  {|{"results":[],"n_returned":0,"has_more":false,"next_cursor":null}|}

let board_delivery_bypasses_host_callback = true
let board_message_type = "CHANNEL_POST"
let board_server_name = "codex_message_board"

(* ---------- attestation ---------- *)

(* With request_attestation capability, attestation/generate
   server requests are serviced whenever they arrive (prewarm
   included, persistent and ephemeral threads alike) and the
   returned token rides the responses websocket handshake as
   x-oai-attestation {"v":1,"s":0,"t":<token>}. *)
let attestation_header_name = "x-oai-attestation"

let attestation_header_value token =
  Printf.sprintf {|{"v":1,"s":0,"t":"%s"}|} token

let attestation_serviced_during_prewarm = true

(* ---------- auth storage originator ---------- *)

(* Storage-save metrics attribute each connection's own
   originator (Codex Desktop -> codex_desktop, codex_vscode
   stays, unknown clients collapse to other) even when all
   connections initialized before any login; a turn-time token
   refresh (401, reload, refresh, retry) saves under the
   thread's originator.  The metric is
   codex.auth_storage.operation with credential_kind=codex and
   operation=save. *)
let storage_originator client_name =
  match client_name with
  | "Codex Desktop" | "codex_desktop" -> "codex_desktop"
  | "codex_vscode" -> "codex_vscode"
  | _ -> "other"

let auth_storage_metric = "codex.auth_storage.operation"
let auth_storage_credential_kind = "codex"
let auth_storage_operation = "save"
let turn_refresh_authorization_attempts = 3

(* ---------- output schema ---------- *)

(* turn/start outputSchema forwards as text.format
   {name: codex_output_schema, type: json_schema, strict: true,
   schema} for that turn only; the next turn without a schema
   carries no text.format at all. *)
let output_schema_format_name = "codex_output_schema"
let output_schema_format_type = "json_schema"
let output_schema_strict = true
let output_schema_per_turn_only = true

(* ---------- plan item ---------- *)

(* In plan mode the <proposed_plan> block becomes the plan
   item: deltas stream exactly the block body under the plan
   item id, one completed Plan item carries the same text, and
   the agent message is still emitted alongside.  Without a
   proposed-plan block no plan item and no plan deltas appear. *)
let proposed_plan_open = "<proposed_plan>"
let proposed_plan_close = "</proposed_plan>"

let extract_proposed_plan message =
  let find needle from =
    let nlen = String.length needle and mlen = String.length message in
    let rec scan i =
      if i + nlen > mlen then None
      else if String.sub message i nlen = needle then Some i
      else scan (i + 1)
    in
    scan from
  in
  match find proposed_plan_open 0 with
  | None -> None
  | Some open_at -> (
      let body_start = open_at + String.length proposed_plan_open in
      match find proposed_plan_close body_start with
      | None -> None
      | Some close_at ->
          let body =
            String.sub message body_start (close_at - body_start)
          in
          let body =
            if String.length body > 0 && body.[0] = '\n' then
              String.sub body 1 (String.length body - 1)
            else body
          in
          Some body)

let plan_agent_message_still_emitted = true

(* ---------- request user input ---------- *)

(* request_user_input forwards thread/turn/item ids, the
   questions verbatim and autoResolutionMs null; it is blocking
   in plan mode and non-blocking in default mode with the
   default-mode feature enabled.  serverRequest/resolved (same
   thread and request id) arrives before turn/completed. *)
let user_input_blocking ~plan_mode ~default_mode_feature =
  plan_mode || not default_mode_feature

let user_input_auto_resolution_ms = None
let user_input_resolved_before_turn_completed = true
let user_input_resolved_method = "serverRequest/resolved"

(* ---------- server diagnostics ---------- *)

(* server/diagnostics answers the process id (>0), resident
   memory bytes, physical footprint only on macOS (null
   elsewhere), an app.requests.in_flight gauge of 1 or 2 while
   startup finishes, and core.threads.live counting registered
   threads.  Without experimentalApi it is rejected with the
   capability wording and no data. *)
let diagnostics_in_flight_gauge = "app.requests.in_flight"
let diagnostics_threads_live_gauge = "core.threads.live"
let diagnostics_physical_footprint_macos_only = true

let diagnostics_in_flight_plausible value = value = 1 || value = 2

(* ---------- thread loaded list ---------- *)

(* thread/loaded/list answers loaded thread ids sorted, paged
   by an exclusive cursor: limit 1 over two threads returns the
   first with nextCursor set to it, then the second with
   nextCursor null; unpaged it returns everything with a null
   cursor. *)
let loaded_list_page ~ids ~cursor ~limit =
  let sorted = List.sort String.compare ids in
  let after =
    match cursor with
    | None -> sorted
    | Some c -> List.filter (fun id -> id > c) sorted
  in
  match limit with
  | None -> (after, None)
  | Some n ->
      let rec take n acc = function
        | [] -> (List.rev acc, [])
        | rest when n = 0 -> (List.rev acc, rest)
        | x :: xs -> take (n - 1) (x :: acc) xs
      in
      let page, rest = take n [] after in
      let next =
        match (page, rest) with
        | [], _ | _, [] -> None
        | _ -> Some (List.nth page (List.length page - 1))
      in
      (page, next)
