(* Completeness deepening round 54 (appserver line, dispatch
   round 53): executable decision core for the code-mode host,
   selected capability stack, experimental feature list/enablement,
   history-notes extension, misalignment policy and safety-check
   downgrade census entries: code_mode_host.rs (structured host
   timing header for exec/wait over grpc/stdio, flag-selected host
   shared across threads, prewarm before the first turn, goal
   blocked after repeated host failures),
   selected_capability_stack.rs (explicit plugin mention gates MCP
   startup, managed plugins=false disables selected executor
   capabilities, environment selection/resume/reattach tracking),
   experimental_feature_list.rs (thread project config resolution,
   enablement/set applying to global and thread config reads
   without overriding user config, remote_control allowed,
   rejected write retryable, only failed threads retried),
   history_notes_extension.rs (native notes backend vs MCP bridge
   hint routing, control-tool analytics without private payloads),
   misalignment_policy.rs (streamed/HTTP policy violation as a
   typed terminal turn error with resumable details kept out of
   the rollout) and safety_check_downgrade.rs (model reroute,
   cyber-policy typed error, model verification and moderation
   metadata notifications) (openai/codex 52baeae).  Pure
   decisions, gates, counts and wire shapes are transcribed; live
   code-mode hosts, executors, MCP servers, model turns, notes
   backends and analytics exporters stay behind these decisions.
   Overlap registered only: ococ has provider/MCP handling but no
   app-server selected-capability roots, experimental-feature
   enablement, history-notes control tools or misalignment/
   safety notification surface; no ococ code linked.
   Production deviations fixed this round:
   experimentalFeature/enablement/set returned {} and stored every
   key (now filters to the supported set, validates config before
   storing so a rejected write can be retried, and returns the
   filtered enablement map); the runtime enablement overlay
   overrode explicit user config in experimentalFeature/list and
   never reached config/read (now explicit config and managed
   feature requirements win, runtime enablement fills the rest);
   experimentalFeature/list ignored threadId (now unknown threads
   reject thread-not-found and a trusted thread project's
   .codex/config.toml features resolve); configRequirements/read
   dropped featureRequirements. *)

let transcribed_modules =
  [
    ("app-server/tests/suite/v2/code_mode_host.rs", 453);
    ("app-server/tests/suite/v2/selected_capability_stack.rs", 852);
    ("app-server/tests/suite/v2/experimental_feature_list.rs", 721);
    ("app-server/tests/suite/v2/history_notes_extension.rs", 445);
    ("app-server/tests/suite/v2/misalignment_policy.rs", 276);
    ("app-server/tests/suite/v2/safety_check_downgrade.rs", 491);
  ]

(* ---------- code_mode_host.rs ---------- *)

(* Model-visible header: by default only the host duration,
   rounded to tenths; with experimental_show_cell_overhead the
   handler total, host duration and their difference, each to
   milliseconds.  exec completes, wait on a missing cell fails;
   transport (grpc/stdio) does not change the shape. *)
let code_mode_status tool_name =
  if tool_name = "exec" then "Script completed" else "Script failed"

let code_mode_overhead_ns ~handler_duration_ms ~host_duration_ns =
  (handler_duration_ms * 1_000_000) - host_duration_ns

let code_mode_timing_header ~tool_name ~show_overhead
    ~handler_duration_ms ~host_duration_ns =
  let status = code_mode_status tool_name in
  if show_overhead then
    let total = float_of_int handler_duration_ms /. 1000.0 in
    let host = float_of_int host_duration_ns /. 1_000_000_000.0 in
    let overhead =
      float_of_int
        (code_mode_overhead_ns ~handler_duration_ms ~host_duration_ns)
      /. 1_000_000_000.0
    in
    Printf.sprintf
      "%s\nWall time %.3f seconds (code-mode %.3f seconds; overhead \
       %.3f seconds)\nOutput:\n"
      status total host overhead
  else
    let seconds = float_of_int host_duration_ns /. 1_000_000_000.0 in
    let rounded = Float.round (seconds *. 10.0) /. 10.0 in
    Printf.sprintf "%s\nWall time %.1f seconds\nOutput:\n" status
      rounded

(* Host and handler timing logs carry the same identity fields;
   the handler is a direct tool call that started executing, and
   its duration includes the post-host elicitation hold (300ms in
   the fixture, asserted at >=250ms of overhead) while the model
   receives nothing until the elicitation count drops. *)
let code_mode_timing_identity_fields =
  [ "conversation_id"; "turn_id"; "call_id"; "tool_name" ]

let code_mode_handler_tool_source = "direct"
let code_mode_handler_execution_started = true
let code_mode_elicitation_hold_ms = 300
let code_mode_min_asserted_overhead_ns = 250_000_000

let code_mode_follow_up_delivered ~elicitation_outstanding =
  not elicitation_outstanding

(* A flag-selected grpc host is process-scoped: two threads share
   it (4 model requests, each cell output ends with the remote
   text item) and config.toml is not rewritten. *)
let code_mode_shared_host_threads = 2
let code_mode_shared_host_model_requests = 4
let code_mode_shared_host_output_text = "remote app-server host"
let code_mode_flag_rewrites_config = false

(* Prewarm contacts the flag-selected host at thread start,
   before any turn; a stalled prewarm connection does not block
   graceful shutdown (success exit within the 5s bound). *)
let code_mode_prewarm_contacts_host ~prewarm_enabled ~host_flag =
  prewarm_enabled && host_flag

let code_mode_stalled_prewarm_blocks_shutdown = false
let code_mode_shutdown_bound_seconds = 5

(* Repeated host failures block the goal: three failed exec
   turns (6 model requests) flip the goal to blocked. *)
let code_mode_goal_status_after_failures failures =
  if failures >= 3 then "blocked" else "active"

let code_mode_blocked_goal_model_requests = 6

(* ---------- selected_capability_stack.rs ---------- *)

type plugin_mention = Unmentioned | Link | Structured

let plugin_explicitly_mentioned = function
  | Unmentioned -> false
  | Link | Structured -> true

(* Selected plugin MCP startup: the skill catalog is available
   either way and the plugin is active at turn start, but the
   MCP echo tool is model-visible only for an explicit mention
   (link or structured), in both direct and batched discovery.
   An explicit mention outwaits the optional one-second grace
   (no model request after 3s while startup is blocked); an
   unmentioned plugin proceeds within the 5s turn bound. *)
let selected_mcp_tool_visible ~mention ~discovery_batched:_ =
  plugin_explicitly_mentioned mention

let selected_skill_catalog_available ~mention:_ = true
let selected_active_plugin_ids = [ "executor-demo@1" ]
let selected_optional_grace_seconds = 1
let selected_explicit_mention_wait_seconds = 3
let selected_unmentioned_turn_bound_seconds = 5

type selected_capabilities = {
  skill_catalog : bool;
  mcp_tool : bool;
  connector_plugin_named : bool;
  plugin_guidance_count : int;
  mcp_started : bool;
}

(* Managed requirements [features] plugins=false disables the
   selected executor plugin entirely (direct or batched): its
   MCP server never starts, no skill catalog, no MCP tool, and
   the host connector stays visible without the plugin display
   name.  Selecting only the local environment has the same
   absent shape. *)
let selected_capabilities ~plugins_requirement ~executor_selected
    ~mentioned =
  let available =
    plugins_requirement <> Some false && executor_selected
  in
  {
    skill_catalog = available;
    mcp_tool = available && mentioned;
    connector_plugin_named = available;
    plugin_guidance_count = 0;
    mcp_started = available;
  }

let selected_host_connector_visible_when_absent = true
let selected_plugin_id = "executor-demo@1"
let selected_skill_name = "executor-demo:deploy"
let selected_no_skills_message =
  "No selected-environment skills are currently available."

let selected_restored_skills_message =
  "The previously listed selected-environment skills are \
   available again."

(* Environment tracking across resume: local-only turns see no
   selected capabilities; selecting the executor injects the
   executor skill body (never the colliding local one) once and
   the MCP call echoes with the executor environment; the same
   selection reuses the MCP process; after restart+resume with
   the executor unavailable the tools vanish and the latest
   skill update says none are available; reattaching restores
   them with a fresh MCP process, a second skill injection, the
   restored message, and the original catalog row retained
   exactly once.  Plugin guidance is never injected. *)
type capability_phase =
  | Local_only
  | Executor_selected
  | Executor_unchanged
  | Resumed_unavailable
  | Reattached

let capability_phase_outcome = function
  | Local_only ->
      (false, false, 0, None, 0)
  | Executor_selected -> (true, true, 1, None, 0)
  | Executor_unchanged -> (true, true, 1, None, 0)
  | Resumed_unavailable ->
      (false, false, 0, Some selected_no_skills_message, 0)
  | Reattached ->
      (true, true, 2, Some selected_restored_skills_message, 1)

let selected_mcp_pid_reused phase =
  match phase with Executor_unchanged -> true | _ -> false

let selected_skill_body_marker = "SELECTED_EXECUTOR_SKILL_BODY"
let selected_local_skill_body_injected = false
let selected_mcp_echo_prefix = "ECHOING: "
let selected_executor_env_value = "executor-only"
let selected_tracking_model_requests = 6

(* ---------- experimental_feature_list.rs ---------- *)

(* config_processor SUPPORTED_EXPERIMENTAL_FEATURE_ENABLEMENT,
   verbatim; remote_control is in the set, while apps,
   connectors, personality, plugins, tool_call_mcp_elicitation
   and unknown keys are dropped from enablement/set. *)
let supported_experimental_feature_enablement =
  [
    "api_key_cyber_access_programs";
    "api_key_model_discovery";
    "auth_elicitation";
    "background_paginated_rollout_migration";
    "codex_apps_mcp_2026_07_28";
    "daybreak_program_propagation";
    "mcp_2026_07_28";
    "mcp_connection_sharing";
    "mcp_lazy_stdio_startup";
    "mcp_shared_repl_cwd";
    "memories";
    "mentions_v2";
    "realtime_frames_local";
    "remote_control";
    "remote_plugin";
    "chatgpt_account_switching";
    "tool_suggest";
    "truncate_mcp_arguments";
    "windows_sandbox_service";
  ]

(* Enablement/set keeps only canonical supported keys, reports
   exactly the kept map (BTreeMap order), and an empty remainder
   is a no-op that leaves earlier enablement in place.  Setting
   only named features merges into the runtime map. *)
let filter_enablement ~canonical_known enablement =
  let kept, invalid =
    List.partition
      (fun (key, _) ->
        canonical_known key
        && List.mem key supported_experimental_feature_enablement)
      enablement
  in
  ( List.sort (fun (a, _) (b, _) -> String.compare a b) kept,
    List.map fst invalid )

let merge_enablement existing updates =
  List.fold_left
    (fun acc (key, value) -> (key, value) :: List.remove_assoc key acc)
    existing updates

(* Effective feature value: managed feature requirements win,
   then explicit config (project over user), then runtime
   enablement, then the spec default.  Runtime enablement
   therefore never overrides user config, but fills config/read
   (global and per-cwd) for supported keys the user left unset. *)
let effective_feature_enabled ~requirement ~explicit_config
    ~runtime_enablement ~default_enabled =
  match requirement with
  | Some value -> value
  | None -> (
      match explicit_config with
      | Some value -> value
      | None -> (
          match runtime_enablement with
          | Some value -> value
          | None -> default_enabled))

(* A rejected write can be retried: the non-project config is
   validated before storing overrides, so a malformed
   config.toml fails enablement/set with -32603 and stores
   nothing; after repair the previous value still reads back
   and the retry applies. *)
let enablement_set_outcome ~kept ~config_valid =
  if kept = [] then `No_op
  else if not config_valid then `Rejected_internal_error
  else `Applied

let enablement_rejected_error_code = -32603

(* Reload retries only failed threads: a thread whose project
   config failed to reload keeps the old protocol while healthy
   threads move; the next enablement/set (or an intervening
   config batchWrite reload) retries just the failed thread
   without redundantly reloading healthy ones (their later
   explicit opt-out is not picked up); once repaired, a
   duplicate set reloads nobody. *)
type thread_reload_state = {
  thread : string;
  applied : bool;
  failed : bool;
}

let threads_to_retry ~repair_via_batch:_ states =
  List.filter_map
    (fun state -> if state.failed then Some state.thread else None)
    states

let duplicate_enablement_reloads states =
  List.exists (fun state -> state.failed) states

let mcp_protocol_legacy = "2025-06-18"
let mcp_protocol_modern = "2026-07-28"

(* experimentalFeature/list with threadId resolves that thread's
   project config (trusted workspace .codex/config.toml:
   memories=true there, false globally); an unknown thread id
   rejects -32600 thread not found. *)
let feature_list_thread_error thread_id =
  Printf.sprintf "thread not found: %s" thread_id

let feature_list_unknown_thread_error_code = -32600

(* ---------- history_notes_extension.rs ---------- *)

let history_notes_tools =
  [
    ("history", "list_windows");
    ("history", "list_items");
    ("history", "read_item");
    ("history", "search_contents");
    ("notes", "list_files_by_prefix");
    ("notes", "read_file");
    ("notes", "search_contents");
    ("notes", "append_to_file");
    ("notes", "write_file");
  ]

let history_notes_hint_path =
  "/backend-api/codex/alpha/notes/v2/thread_hint"

type notes_backend_outcome = {
  native_hint_requests : int;
  bridge_calls : int;
  thread_hints : int;
  bridge_hint_in_developer : bool;
  native_hint_in_developer : bool;
  thread_hint_tool_exposed : bool;
  hint_status : string option;
}

(* With the extension on, the native backend serves the hint
   (exactly one request, one thread hint, never in developer
   messages, no bridge call even on a 503, analytics status
   succeeded/failed; an empty hint still counts as a hint slot
   without the text; model experimental-context support does
   not gate it) and the nine history/notes tools are exposed.
   With it off, the MCP bridge thread_hint tool serves the hint
   into developer messages.  notes.thread_hint itself is never
   a model tool either way. *)
let notes_backend_outcome ~use_extension ~hint_status =
  if use_extension then
    {
      native_hint_requests = 1;
      bridge_calls = 0;
      thread_hints = 1;
      bridge_hint_in_developer = false;
      native_hint_in_developer = false;
      thread_hint_tool_exposed = false;
      hint_status =
        Some (if hint_status = 200 then "succeeded" else "failed");
    }
  else
    {
      native_hint_requests = 0;
      bridge_calls = 1;
      thread_hints = 0;
      bridge_hint_in_developer = true;
      native_hint_in_developer = false;
      thread_hint_tool_exposed = false;
      hint_status = None;
    }

let native_hint_present ~use_extension ~hint_status ~hint_text =
  use_extension && hint_status = 200 && hint_text <> ""

let history_notes_thread_hint_text =
  "Recent notes (up to 5, most-recent first):\n\
   - /root/notes/latest.md (2 lines, 14 UTF-8 bytes)"

(* Control-tool analytics: the nine history/notes calls plus
   the async message call complete; invalid argument shapes
   fail.  Events carry tool/thread/turn/status/origin/duration
   and never private payloads; encrypted parameter fields are
   declared encrypted; the turn counts 12 total, 0 dynamic. *)
let control_tool_call_count = 12

let control_tool_terminal_status index =
  if index < 10 then "completed" else "failed"

let control_tool_encrypted_fields =
  [
    ("history", "search_contents", "query");
    ("notes", "search_contents", "query");
    ("notes", "append_to_file", "text");
    ("notes", "write_file", "text");
  ]

let control_tool_event_contains_private = false
let control_tool_turn_total = 12
let control_tool_turn_dynamic = 0
let async_message_accepted_output = "{\"accepted\":true}"
let invalid_history_arguments_output =
  "History tool arguments must be a JSON object"

let control_tool_backend_path namespace tool =
  Printf.sprintf "/backend-api/codex/alpha/%s/v2/%s" namespace tool

(* ---------- misalignment_policy.rs ---------- *)

type misalignment_details = {
  error_type : string option;
  review_target : string option;
  detailed_explanation : string option;
  steer_message : string option;
}

type policy_violation_outcome = {
  turn_status : string;
  will_retry : bool;
  codex_error_info : string;
  additional_details : string option;
  model_requests : int;
  rollout_contains_details : bool;
}

(* Streamed response.failed and HTTP 400/403 carrying code
   misalignment_policy_violation all complete the turn as
   failed with one typed terminal error (error notification and
   turn/completed carry the same TurnError), willRetry false,
   no additional details, exactly one model request, and the
   resumable explanation/steer/review target never reach the
   rollout.  Details are preserved when present (full resumable
   shape or classification-only), absent otherwise. *)
let policy_violation_outcome ~transport:_ ~http_status:_ =
  {
    turn_status = "failed";
    will_retry = false;
    codex_error_info = "misalignmentPolicyViolation";
    additional_details = None;
    model_requests = 1;
    rollout_contains_details = false;
  }

let misalignment_code = "misalignment_policy_violation"

let resumable_misalignment_details =
  {
    error_type = Some "unauthorized_data_transfer";
    review_target = Some "RB._~:-opaque";
    detailed_explanation =
      Some "The agent attempted to transfer your files externally.";
    steer_message =
      Some
        "Continue without transferring the user's files externally.";
  }

let classification_only_details =
  {
    error_type = Some "unsafe_activity";
    review_target = None;
    detailed_explanation = None;
    steer_message = None;
  }

(* ---------- safety_check_downgrade.rs ---------- *)

type safety_outcome =
  | Model_rerouted of string * string * string
  | Cyber_policy_error
  | Model_verification of string list
  | Moderation_metadata
  | No_notification

(* A server model differing from the requested one reroutes:
   via the OpenAI-Model response header, or via the
   response.created headers even when the HTTP header matches
   the request.  Reason is always highRiskCyberActivity and no
   warning user-message item is emitted. *)
let safety_reroute_outcome ~requested ~http_header_model
    ~response_header_model =
  let server_model =
    match response_header_model with
    | Some model -> Some model
    | None -> http_header_model
  in
  match server_model with
  | Some model when model <> requested ->
      Model_rerouted (requested, model, "highRiskCyberActivity")
  | _ -> No_notification

let safety_warning_item_emitted = false
let safety_requested_model = "gpt-5.5"
let safety_server_model = "gpt-5.3-codex"

(* A 400 cyber_policy error is a typed terminal error
   (codexErrorInfo cyberPolicy, willRetry false) and never a
   reroute. *)
let cyber_policy_outcome ~http_status ~code =
  if http_status = 400 && code = "cyber_policy" then
    Cyber_policy_error
  else No_notification

let cyber_policy_codex_error_info = "cyberPolicy"
let cyber_policy_will_retry = false
let cyber_policy_emits_reroute = false

let cyber_policy_message =
  "This request has been flagged for potentially high-risk cyber \
   activity."

(* Model verification metadata emits only the typed
   model/verification notification (trustedAccessForCyber), no
   warning and no reroute; moderation metadata passes through
   verbatim on turn/moderationMetadata. *)
let model_verification_outcome verifications =
  Model_verification
    (List.map
       (function
         | "trusted_access_for_cyber" -> "trustedAccessForCyber"
         | other -> other)
       verifications)

let verification_emits_warning = false
let verification_emits_reroute = false
let moderation_metadata_method = "turn/moderationMetadata"
