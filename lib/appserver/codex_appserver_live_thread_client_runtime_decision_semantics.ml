(* Completeness deepening round 63 (appserver line, dispatch
   round 62): executable decision core for the remaining
   live thread / skills / hooks / config-reload / MCP-runtime /
   client-facade / feedback-log / mock-config / clock-tool
   census entries:
   memory_reset.rs (reset clears both memory roots and stage1
   rows but preserves threads and their memory mode; status
   requires a successful v2 consolidation plus a usable v2
   summary artifact once a v1 workspace exists, fresh profiles
   are ready, default threshold 20),
   thread_state.rs (a withdrawn user-input prompt leaves the
   replay set before the listener acknowledges, so the finish
   future resolves to none with no pending request),
   thread_status.rs (thread/status/changed carries active
   running flags then idle, and initialize opt-out suppresses
   it entirely),
   skills_list.rs (config/requirements/permission-profile
   reads complete alongside a force-reload skills/list;
   skills/changed fires after a skill edit and the reload
   sees the new description; remote installed plugin skills
   appear only after the installed-cache refresh, enabled
   under linear@openai-curated-remote),
   hooks_list.rs (automatic marketplace upgrade and plugin
   install refresh the loaded session hook runtime, external
   store updates move trust trusted->modified->trusted across
   versions and rollbacks, hooks/list warms plugin MCP
   capabilities for thread/start),
   config_processor.rs (reload preserves a promoted MCP
   allowlist denial while applying user edits; repeated
   feature sync finishes a late user reload after MCP refresh
   exactly once, catches up a late start, then retries only
   the guardian policy),
   thread_replay_tests.rs (a stalled resume replay can be
   replaced by a second resume or unsubscribed, and a lost
   write receipt lets replay advance),
   mcp_server_status.rs (status/list waits for live stdio
   metadata instead of answering cached tools; required
   servers report independent startup durations),
   mcp_resource.rs (metadata and MCP requests complete while
   an unrelated resume is still loading config),
   turn_steer.rs (steer returns the active turn id in both
   context modes, context precedes the steered user input,
   accepted analytics carry expected/accepted ids),
   thread_list.rs (originator from service_name survives
   start notification, list, read and resume across restart),
   conversation_summary.rs (summary by thread id reads the
   rollout, by relative rollout path resolves from codex
   home, pathless store threads report empty path/cwd),
   thread_memory_mode_set.rs (loaded and stored thread memory
   mode updates persist disabled/enabled),
   thread_name_persistence.rs (a named empty paginated thread
   resumes with its name before any turn and after restart),
   thread_name_websocket.rs (name updates broadcast to both
   websocket clients for loaded and stored threads, exactly
   once each, legacy name file updated),
   thread_search_streaming_tests.rs (streaming search is
   incremental, filtered, deduplicated and matches the plain
   final response; cancel/disconnect stop only the owning
   search; experimental gate and term-size errors),
   thread_start.rs (cloud config bundle load errors surface
   on model/list and thread/start with the relogin detail;
   thread-initialized analytics carry originator/model/mode),
   submission_tests.rs (cloud submission uses one admission,
   preflight guards reject before admission, lost receipts
   stay uncertain), lib.rs (shutdown completes promptly
   without retained managers, inside the 1s budget not the
   5s fallback), server_request_tests.rs (in-process replies
   keep their worker and request id, stale handles break),
   progress_tests.rs (MCP tool-call progress coalesces per
   thread/turn/item while the next event is paused, remote
   progress coalesces across initialize without blocking
   replies), reply_tests.rs (remote reply handles keep the
   original connection; post-shutdown replies are invalid
   input, stale ones broken pipe),
   remote_compression.rs (compressed session negotiates
   fragments, retains history, rejects uncompressed frames),
   task_progress.rs (task progress stays on the original MCP
   tool item through repeated working statuses),
   auth_changes_tests.rs (auth notifications require the
   experimental opt-in and a receiver, then follow client
   lifetime with generation/ownerGeneration),
   auth_tests.rs (deferred runtime connection keeps its
   runtime source and captured account policy, unsupported
   destinations fail before registration, assertion rotates),
   network_policy_tests.rs (a recovered session keeps one
   captured call authority; legacy servers get caller meta
   only, negotiated servers get the policy meta once),
   apps_tool_refresh_tests.rs (a stale apps refresh does not
   publish; invalidation and logout revoke hook admission),
   runtime_shared_connection_tests.rs (forced refresh
   replaces a pending connection without interrupting other
   chats), feedback_log_snapshot_tests.rs (flush and query
   failures land in the same submission, hook logs are
   thread-scoped), config_tests.rs (mock responses config
   composition and the legacy writer preserve provider/auth/
   feature overrides), sleep.rs (clock tools emit control
   tool analytics without private content)
   (openai/codex 52baeae).  Pure decisions, gates, counts and
   wire shapes are transcribed; live model turns, sockets,
   sqlite stores, filesystem watchers and cloud fetches stay
   behind these decisions.  Overlap registered only: ococ has
   no app-server thread-status broadcast, skills/hooks list,
   MCP runtime or app-server-client facade surface; no ococ
   code linked.  Production deviations fixed this round:
   memory/reset was a no-op and memory/status always
   answered 0/false (fresh profiles are v2-ready, reset
   clears both memory roots without creating them);
   thread/search read a [query] field instead of the
   required [searchTerm], never trimmed/validated it, and
   ignored archived/limit/sortDirection;
   getConversationSummary read [threadId] instead of
   [conversationId], had no [rolloutPath] variant, and
   answered integer timestamps with an empty path. *)

let transcribed_modules =
  [
    ("app-server/tests/suite/v2/memory_reset.rs", 274);
    ("app-server/src/thread_state.rs", 1101);
    ("app-server/tests/suite/v2/thread_status.rs", 202);
    ("app-server/tests/suite/v2/skills_list.rs", 1441);
    ("app-server/tests/suite/v2/hooks_list.rs", 1821);
    ("app-server/src/request_processors/config_processor.rs", 1660);
    ("app-server/src/request_processors/thread_replay_tests.rs", 174);
    ("app-server/tests/suite/v2/mcp_server_status.rs", 2332);
    ("app-server/tests/suite/v2/mcp_resource.rs", 1774);
    ("app-server/tests/suite/v2/turn_steer.rs", 611);
    ("app-server/tests/suite/v2/thread_list.rs", 3627);
    ("app-server/tests/suite/conversation_summary.rs", 270);
    ("app-server/tests/suite/v2/thread_memory_mode_set.rs", 112);
    ("app-server/tests/suite/v2/thread_name_persistence.rs", 104);
    ("app-server/tests/suite/v2/thread_name_websocket.rs", 196);
    ("app-server/tests/suite/v2/thread_search_streaming_tests.rs", 418);
    ("app-server/tests/suite/v2/thread_start.rs", 2548);
    ("app-server-client/src/cloud_backend/submission_tests.rs", 215);
    ("app-server-client/src/lib.rs", 2320);
    ("app-server-client/src/server_request_tests.rs", 105);
    ("app-server-client/src/tests/progress_tests.rs", 168);
    ("app-server-client/src/tests/reply_tests.rs", 101);
    ("app-server-client/tests/remote_compression.rs", 116);
    ("app-server/tests/suite/v2/mcp_tool/task_progress.rs", 185);
    ("codex-mcp/src/auth_changes_tests.rs", 104);
    ("codex-mcp/src/auth_tests.rs", 267);
    ("codex-mcp/src/connection_manager/network_policy_tests.rs", 295);
    ("codex-mcp/src/runtime/apps_tool_refresh_tests.rs", 102);
    ("codex-mcp/src/runtime_shared_connection_tests.rs", 181);
    ( "app-server/src/request_processors/feedback_log_snapshot_tests.rs",
      198 );
    ("app-server/tests/common/config_tests.rs", 69);
    ("app-server/tests/suite/v2/sleep.rs", 167);
  ]

(* ---------- memory reset / status ---------- *)

type memory_version = V1 | V2

let memory_directory = function V1 -> "memories" | V2 -> "memories_v2"

(* Reset clears the contents of both roots and the stage1 rows
   of both versions; it never creates a root that does not
   exist and never touches threads or their memory mode. *)
let memory_reset_creates_root ~root_exists:_ = false

let memory_reset_preserves_threads = true
let memory_reset_preserves_memory_mode = "enabled"

let memory_status_default_minimum = 20

let memory_status_minimum params_minimum =
  Option.value params_minimum ~default:memory_status_default_minimum

let memory_status_minimum_error minimum =
  if minimum >= 1 && minimum <= 4096 then None
  else Some "minConsolidatedThreads must be between 1 and 4096"

let memory_status_minimum_code = -32602

(* is_valid_v2_summary (memories/write workspace.rs): first
   line v1, under 10_000 bytes, all four headings present as
   trimmed lines. *)
let v2_summary_headings =
  [
    "## User Profile";
    "## User preferences";
    "## General Tips";
    "## What's in Memory";
  ]

let is_valid_v2_summary summary =
  let lines = String.split_on_char '\n' summary in
  (match lines with "v1" :: _ -> true | _ -> false)
  && String.length summary < 10_000
  && List.for_all
       (fun heading ->
         List.exists (fun line -> String.trim line = heading) lines)
       v2_summary_headings

(* Fresh profiles (no v1 workspace) start on v2 without
   consolidating; otherwise readiness needs the consolidated
   count at the threshold AND a usable artifact.  A completed
   phase2 job alone, a wrong-owner completion, or deleting a
   source thread afterwards changes neither count nor gate. *)
let memory_v2_ready ~has_v1_workspace ~consolidated ~minimum ~summary =
  (not has_v1_workspace)
  || consolidated >= minimum
     && Option.value (Option.map is_valid_v2_summary summary)
          ~default:false

let phase2_wrong_owner_completes = false
let memory_status_after_reset_count = 0

(* ---------- withdrawn prompt / thread status ---------- *)

(* Withdrawal removes the pending request from replay before
   the listener ack; the resolve command carries the original
   request id and finish resolves to none. *)
type prompt_finish = Pending | Resolved_none

let withdrawn_prompt_pending_after ~withdrawn =
  if withdrawn then [] else [ "request" ]

let withdrawn_prompt_finish ~withdrawn ~acknowledged =
  if withdrawn && not acknowledged then Resolved_none else Pending

let thread_status_changed_method = "thread/status/changed"

type thread_status = Active_running | Idle | System_error | Not_loaded

let thread_status_wire = function
  | Active_running -> "active"
  | Idle -> "idle"
  | System_error -> "systemError"
  | Not_loaded -> "notLoaded"

(* A turn emits active with the running flag, then idle after
   completion; opt-out at initialize suppresses every
   thread/status/changed for that connection. *)
let status_sequence_for_turn = [ Active_running; Idle ]

let status_delivered ~opt_out_methods =
  not (List.mem thread_status_changed_method opt_out_methods)

(* ---------- skills / hooks list ---------- *)

(* Config reads are not serialized behind a force-reload
   skills/list: layers absent without includeLayers,
   requirements carry supportsIndependentSpeedModes, and the
   skills answer still has one entry per cwd. *)
let config_reads_blocked_by_skills_list = false
let skills_list_entries_per_cwd = 1
let requirements_supports_independent_speed_modes = true
let skills_changed_method = "skills/changed"

(* Remote installed skills are invisible until the installed
   cache refresh (plugin/list) lands; then skills/changed
   fires and the cached skill is enabled under its remote
   plugin id with no list errors. *)
let remote_skill_visible ~installed_cache_refreshed =
  installed_cache_refreshed

let remote_skill_name = "linear:triage-issues"
let remote_skill_plugin_id = "linear@openai-curated-remote"
let remote_skill_enabled = true
let plugin_list_scope_limit = 200

(* Hook runtime refresh: a marketplace upgrade replaces the
   old cache root with the new one for the loaded session;
   plugin install does the same, applies staged user config,
   and the refreshed hook lists disabled until re-trusted;
   archive runs the newest version. *)
let hook_cache_root ~version = "plugins/cache/test/demo/" ^ version

let hook_log_after_upgrade = "1\n3\n"
let upgraded_hook_enabled_before_retrust = false
let hooks_list_warms_plugin_mcp = true
let warmed_plugin_mcp_name = "plugin-server"
let mcp_startup_status_method = "mcpServer/startupStatus/updated"

type hook_trust = Trusted | Modified | Untrusted

let hook_trust_wire = function
  | Trusted -> "trusted"
  | Modified -> "modified"
  | Untrusted -> "untrusted"

(* External store updates: each version change flips trust to
   modified until the new hash is trusted, including the
   0.9.0 rollback; the saved state keeps both the declaration
   hash (older clients) and the content hash suffix. *)
let external_hook_trust_sequence =
  [
    ("1.0.0", Trusted);
    ("2.0.0", Modified);
    ("2.0.0", Trusted);
    ("0.9.0", Modified);
    ("0.9.0", Trusted);
  ]

let hook_content_hash current_hash =
  match String.index_opt current_hash '/' with
  | Some slash ->
      String.sub current_hash (slash + 1)
        (String.length current_hash - slash - 1)
  | None -> current_hash

(* ---------- config reload / feature sync ---------- *)

(* Promoting the MCP allowlist into requirements and then
   emptying it leaves the enterprise server disabled after a
   user reload, while unrelated user edits still apply. *)
let enterprise_mcp_enabled_after_reload ~allowlist_promoted_denial =
  not allowlist_promoted_denial

let reload_applies_user_edits = true

type reload_scope = All | Unapplied

(* Repeated sync: the first Unapplied reload publishes the
   pending user layer (guardian fallback) even when MCP
   refresh already delivered feature defaults; a duplicate
   sync does not re-read the user layer.  A late start first
   picks up runtime defaults, then only the guardian policy
   is retried: a failed local retry still publishes managed
   policy, a policy failure keeps the local feature state and
   revision, and a successful account refresh consumes the
   policy retry. *)
let user_layer_published ~already_published ~scope =
  match scope with All -> true | Unapplied -> not already_published

let duplicate_sync_rereads_user_layer = false
let failed_local_retry_publishes_managed_policy = true
let policy_failure_keeps_revision = true
let account_refresh_consumes_policy_retry = true
let runtime_feature_key = "mcp_2026_07_28"

(* ---------- replay / MCP status / resource ---------- *)

(* A second resume replaces a stalled replay instead of
   waiting on its write receipt; unsubscribe also settles it,
   and dropping the receipt lets the queued requests advance
   in order. *)
let resume_blocked_by_stalled_replay = false
let replay_advances_on_lost_receipt = true
let replay_request_order_preserved = true

(* status/list with ToolsAndAuthOnly waits for the live stdio
   server to initialize (new pid metadata) rather than
   answering the cached tool list. *)
let status_list_uses_cached_tools_while_initializing = false
let mcp_status_detail_tools_and_auth_only = "toolsAndAuthOnly"

(* Required servers measure startup independently: the slow
   server duration covers its delay and exceeds the fast
   one; both report ready with a measured durationMs. *)
let startup_durations_independent ~fast_ms ~slow_ms ~delay_ms =
  slow_ms >= delay_ms && fast_ms < slow_ms

let startup_status_ready = "ready"

(* An unrelated resume stuck in config loading does not block
   thread/name/set, metadata update, section move or MCP
   resource reads for another thread. *)
let metadata_blocked_by_unrelated_resume = false
let mcp_read_blocked_by_unrelated_resume = false

(* ---------- turn steer / originator ---------- *)

(* Steer is accepted into the active turn in both context
   modes; named context lands as a function_call_output
   (agent/browser), legacy as external_browser_info text, in
   both cases before the steered user message. *)
type steer_context_mode = Legacy_context | Named_context

let steer_context_shape = function
  | Named_context -> "function_call_output:agent/browser"
  | Legacy_context -> "<external_browser_info>tab one</external_browser_info>"

let steer_context_precedes_user_input = true
let steer_analytics_event = "codex_turn_steer_event"
let steer_analytics_result = "accepted"
let steer_client_message_id = "client-steer-message-1"

let steer_response_turn_id ~active_turn_id ~expected_turn_id =
  if active_turn_id = expected_turn_id then Some active_turn_id else None

(* service_name becomes the thread originator and is
   preserved verbatim in the start response, thread/started,
   list (state-db only), read and resume, across restart. *)
let originator_preserved_in =
  [ "start"; "thread/started"; "list"; "read"; "resume" ]

let originator_example = "codex_work_desktop"

(* ---------- conversation summary / memory mode / name ---------- *)

type summary_lookup = By_thread_id | By_rollout_path

(* Relative rollout paths resolve from codex home; a
   pathless store thread reports empty path and cwd with the
   stored model provider. *)
let resolve_rollout_path ~codex_home ~rollout_path =
  if String.length rollout_path > 0 && rollout_path.[0] = '/' then
    rollout_path
  else Filename.concat codex_home rollout_path

let pathless_summary_path = ""
let pathless_summary_cwd = ""
let summary_preview_example = "Summarize this conversation"

type memory_mode = Enabled | Disabled

let memory_mode_wire = function
  | Enabled -> "enabled"
  | Disabled -> "disabled"

(* Loaded and stored threads both persist the set mode; the
   stored sequence disabled -> enabled ends enabled. *)
let memory_mode_set_applies ~loaded:_ ~mode = memory_mode_wire mode

(* Naming an empty paginated thread materializes it: resume
   returns the name immediately and after restart, and the
   first turn then completes normally. *)
let named_empty_thread_resumes = true
let thread_name_updated_method = "thread/name/updated"

(* Name updates broadcast to every websocket client exactly
   once for loaded and stored threads alike, and the legacy
   name record is updated; no duplicate follows. *)
let name_broadcast_recipients ~loaded:_ = 2
let name_broadcast_duplicates = 0

(* ---------- thread search streaming ---------- *)

let search_stream_method = "thread/search/stream"
let search_stream_cancel_method = "thread/search/stream/cancel"
let search_partial_method = "thread/search/partial"
let search_max_stream_term_bytes = 65_536
let search_experimental_code = -32600
let search_invalid_params_code = -32602

let search_experimental_error method_name =
  method_name ^ " requires experimentalApi capability"

(* Term validation: trimmed, non-empty for both deliveries;
   streaming additionally caps UTF-8 bytes. *)
let search_term_error ~streaming term =
  let trimmed = String.trim term in
  if trimmed = "" then
    Some (-32600, "thread/search requires a non-empty searchTerm")
  else if streaming && String.length trimmed > search_max_stream_term_bytes
  then
    Some
      ( search_invalid_params_code,
        Printf.sprintf
          "thread/search/stream searchTerm exceeds %d UTF-8 bytes"
          search_max_stream_term_bytes )
  else None

(* Partial batches are deduplicated against already-emitted
   ids and capped at the remaining page size; the final
   streamed response equals the plain thread/search response
   and plain search never emits partials. *)
let search_partial_accepted ~emitted ~batch ~page_size =
  let seen = ref emitted in
  let accepted = ref [] in
  List.iter
    (fun id ->
      if
        (not (List.mem id !seen))
        && List.length !accepted < page_size - List.length emitted
      then begin
        seen := id :: !seen;
        accepted := id :: !accepted
      end)
    batch;
  List.rev !accepted

let plain_search_emits_partials = false
let streamed_matches_plain = true

(* Cancel ownership: only the owning connection and the
   matching cancel method stop a search; the wrong method or
   another connection leaves the child running, disconnect
   reaps it, and the cancelled search errors with
   "cancelled" while the cancel itself is acknowledged. *)
let search_cancel_stops ~owner ~method_matches = owner && method_matches
let search_cancelled_message_contains = "cancelled"
let search_disconnect_reaps_child = true

(* ---------- thread start cloud bundle / analytics ---------- *)

(* A 401 cloud config bundle (revoked refresh token) surfaces
   on config-dependent requests after startup fallback:
   message contains "failed to load configuration" and data
   carries the relogin action. *)
let cloud_bundle_error_message_contains = "failed to load configuration"
let cloud_bundle_reason = "cloudConfigBundle"
let cloud_bundle_error_code = "Auth"
let cloud_bundle_action = "relogin"
let cloud_bundle_status_code = 401

let cloud_bundle_detail =
  "Your access token could not be refreshed because your refresh \
   token was revoked. Please log out and sign in again."

let cloud_bundle_surfaces_on = [ "model/list"; "thread/start" ]

(* Thread-initialized analytics: exactly one event, stdio
   transport, ephemeral false, null subagent/parent, mode
   new and the requested thread source. *)
let thread_initialized_events = 1
let thread_initialized_transport = "stdio"
let thread_initialized_mode = "new"
let thread_initialized_ephemeral = false

(* ---------- app-server-client facade ---------- *)

(* Cloud submission: one admission for native submission and
   typed turn/start (StartIfIdle), a lost receipt is an
   uncertain -32000 "mutation outcome unknown", and every
   preflight guard (foreign thread, empty input, missing
   client id, service tier, queued local image, invalid
   image, disconnected stream) fails -32602 before admission
   or dispatch. *)
let cloud_submission_admissions = 1
let cloud_lost_receipt_code = -32000
let cloud_lost_receipt_message_contains = "mutation outcome unknown"
let cloud_preflight_code = -32602

let cloud_queued_image_message =
  "Prepare local images before sending them to Cloud."

type submission_guard =
  | Foreign_thread
  | Empty_input
  | Missing_client_id
  | Service_tier_override
  | Queued_local_image
  | Invalid_image
  | Disconnected_stream

let submission_guard_rejects_before_admission = function
  | Foreign_thread | Empty_input | Missing_client_id
  | Service_tier_override | Queued_local_image | Invalid_image
  | Disconnected_stream ->
      true

(* Shutdown without retained managers completes inside 1s,
   never waiting for the 5s fallback. *)
let shutdown_budget_seconds = 1
let shutdown_fallback_seconds = 5
let shutdown_waits_for_fallback = false

(* Reply handles are bound to (worker, request id): the debug
   form is redacted, resolving on one worker never wakes the
   other, and a stale handle fails BrokenPipe. *)
let reply_handle_debug = "AppServerReplyHandle([redacted])"
let reply_stale_error = "BrokenPipe"
let reply_after_shutdown_error = "InvalidInput"

let reply_delivered_to ~handle_worker ~target_worker ~handle_id ~target_id =
  handle_worker = target_worker && handle_id = target_id

(* Progress coalescing: capacity 4 distinct
   (thread, turn, item) keys; repeats of a key keep only the
   latest message in the original slot, other keys keep
   their order, a new key at capacity waits for the drain,
   and non-progress events (input prompt) keep their place
   after the coalesced progress.  Remote progress arriving
   before the initialize response coalesces the same way and
   never blocks replies. *)
type progress_key = { thread : string; turn : string; item : string }

let progress_capacity = 4

let coalesce_progress entries =
  let rec go acc = function
    | [] -> List.rev acc
    | (key, message) :: rest ->
        if List.exists (fun (k, _) -> k = key) acc then
          go
            (List.map
               (fun (k, m) -> if k = key then (k, message) else (k, m))
               acc)
            rest
        else if List.length acc >= progress_capacity then go acc rest
        else go ((key, message) :: acc) rest
  in
  go [] entries

let remote_progress_blocks_replies = false
let progress_coalesces_across_initialize = true

(* Remote compression: zstd binary frames, initialize exceeds
   the frame limit and fragments, history is retained across
   echo, and an uncompressed frame disconnects with
   "expected compressed binary". *)
let compression_header = "x-codex-websocket-max-unfragmented-message-bytes"
let compression_methods = [ "initialize"; "initialized"; "echo" ]
let uncompressed_disconnect_contains = "expected compressed binary"

(* ---------- MCP task progress / auth / policy ---------- *)

(* Task progress repeats (Queued, Scanning) stay on the
   original tool item; tasks/cancel completes the task. *)
let task_progress_item_stable = true
let task_id_example = "warehouse-task-7"
let task_progress_statuses = [ "Queued"; "Scanning" ]

(* Auth-change notifications need both the experimental
   capability and a receiver; the watcher sends the current
   generation immediately, coalesces bursts to the latest
   (generation 3, ownerGeneration 2), and dropping it closes
   the watch channel. *)
let auth_notification_requires_opt_in = true
let auth_notification_requires_receiver = true

let auth_notification_params ~generation ~owner_generation =
  Printf.sprintf
    "{\"_meta\": {}, \"generation\": %d, \"ownerGeneration\": %d}"
    generation owner_generation

let auth_watcher_drop_closes_channel = true

(* Deferred runtime auth: nothing registers until resolve, an
   unsupported OpenAI destination fails UnsupportedOperation
   before registration, the captured account policy is kept,
   and the assertion header rotates with the source token in
   both header modes. *)
type runtime_auth_mode = Dual_header | Assertion_only

let assertion_header = function
  | Dual_header -> "x-openai-agent-assertion"
  | Assertion_only -> "authorization"

let deferred_registers_before_resolve = false
let unsupported_destination_error = "UnsupportedOperation"
let assertion_rotates_with_source = true

(* Network-policy meta: caller-forged policy meta is stripped,
   legacy servers receive only caller meta and never consume
   the captured authority, negotiated servers receive the
   captured policy exactly once per call, and a missing
   provider errors only for negotiated servers. *)
let network_policy_meta_key = "codex/network-policy-meta"

let policy_meta_included ~negotiated ~provider_available =
  negotiated && provider_available

let policy_authority_consumptions ~negotiated_calls = negotiated_calls
let missing_provider_error_contains = "source is unavailable"

(* Stale apps refresh: invalidation or logout revokes hook
   admission before publication, the refresh resolves to
   none, stale tools never reach the shared cache, and the
   existing catalog revision stays stable. *)
let stale_refresh_publishes = false
let invalidation_revokes_hook_admission = true
let logout_revokes_hook_admission = true
let stale_tools_reach_cache = false

(* Forced refresh replaces the pending shared connection;
   other chats' pending bindings are not interrupted. *)
let forced_refresh_interrupts_other_chats = false
let forced_refresh_replaces_pending = true

(* ---------- feedback logs / mock config / clock tools ---------- *)

type feedback_scenario = Healthy | Write_failure | Corruption

(* Flush and query failures are reported in the same
   submission: sqlite logs exist only when healthy, the
   flush error line appears once on write failure and
   corruption, the query error only on corruption, and hook
   timing logs are included only for the reported thread. *)
let feedback_sqlite_logs_present = function
  | Healthy -> true
  | Write_failure | Corruption -> false

let feedback_flush_error_lines = function
  | Healthy -> 0
  | Write_failure | Corruption -> 1

let feedback_query_error_present = function
  | Corruption -> true
  | Healthy | Write_failure -> false

let feedback_flush_error_prefix = "failed to flush logs to SQLite"
let feedback_query_error_prefix = "failed to query feedback logs from sqlite"
let feedback_legacy_logs = None
let hook_log_included ~reported_thread ~log_thread =
  reported_thread = log_thread

(* Mock responses config composition: root, provider, feature
   and extra tables compose; the legacy writer derives the
   /v1 openai base url and preserves auth/feature overrides. *)
let mock_config_lines =
  [
    "model = \"custom-model\"";
    "approval_policy = \"on-request\"";
    "sandbox_mode = \"workspace-write\"";
    "model_provider = \"openai-custom\"";
    "shell_snapshot = false";
    "fast_mode = true";
    "[model_providers.openai-custom]\nname = \"OpenAI\"";
    "requires_openai_auth = true";
    "[extra]\nenabled = true";
  ]

let legacy_mock_config_lines =
  [
    "compact_prompt = \"compact this\"";
    "model_auto_compact_token_limit = 321";
    "openai_base_url = \"http://127.0.0.1:1234/v1\"";
    "shell_snapshot = false";
    "fast_mode = true";
    "[model_providers.openai]\nname = \"OpenAI\"";
    "supports_websockets = false";
    "requires_openai_auth = true";
  ]

(* Clock control tools: curr_time and sleep emit
   codex_control_tool_call_event per call (completed,
   completed for the invalid duration, interrupted for the
   long sleep) with tool clock.<name>, originating response
   and a numeric duration, never the private arguments or
   output text; the turn counts them as non-dynamic tools. *)
let control_tool_event = "codex_control_tool_call_event"

let clock_tool_calls =
  [
    ("clock.curr_time", "completed");
    ("clock.sleep", "completed");
    ("clock.sleep", "completed");
    ("clock.sleep", "interrupted");
  ]

let control_event_leaks_private_content = false
let clock_tools_dynamic_count = 0
