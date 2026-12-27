(* Unit-test surface, tui support round 3 line D pins
   (tools line supporting tui, 2026-12-27): 85 executable
   pins copied from the upstream app thread/session/routing
   tests at 52baeae, assertions not weakened, fail-open
   first (own-thread-only resolution, resolved prompts
   never replay, stale closes never exit, private voice
   reasoning never surfaces).  A+B semantic pins 81 versus
   D snapshot entries 4, dual caliber never mixed;
   snapshot entries pin state/wording only, golden format
   frozen. *)

open Codex_app_thread_session_routing_state

let req ?approval_id ?server_name ?turn_id ?localizable ~id
    ~thread ~kind ~item () =
  make_request ~request_id:id ~thread_id:thread ~kind
    ~item_id:item ?approval_id ?server_name ?turn_id
    ?localizable ()

let delta_texts store =
  List.filter_map
    (function B_delta (_, _, _, text) -> Some text | _ -> None)
    (snapshot_events store)

let repeat_string s n =
  let buffer = Buffer.create (String.length s * n) in
  for _ = 1 to n do
    Buffer.add_string buffer s
  done;
  Buffer.contents buffer

(* ---- app_server_event_targets (7) ---- *)

let warning_notifications_without_threads_are_global =
  notification_target Warning None = Global

let warning_notifications_route_to_threads_when_thread_id_is_present =
  notification_target Warning (Some "thread-1")
  = Thread_target "thread-1"

let guardian_warning_notifications_route_to_threads =
  notification_target Guardian_warning (Some "thread-1")
  = Thread_target "thread-1"

let mcp_startup_notifications_route_to_threads =
  notification_target Mcp_startup (Some "thread-1")
  = Thread_target "thread-1"

let mcp_startup_notifications_without_threads_are_app_scoped =
  notification_target Mcp_startup None = App_scoped

let thread_settings_updated_notifications_route_to_threads =
  notification_target Thread_settings_updated (Some "thread-1")
  = Thread_target "thread-1"

let thread_attachment_updated_notifications_route_to_threads =
  notification_target Thread_attachment_updated (Some "thread-1")
  = Thread_target "thread-1"

(* ---- app_server_requests (10) ---- *)

let resolves_exec_approval_through_app_server_request_id =
  let pending = empty_pending () in
  note_server_request pending
    (req ~id:"41" ~thread:"thread-1" ~kind:Exec_approval
       ~item:"call-1" ~approval_id:"approval-1" ())
  = None
  &&
  match
    take_resolution pending "thread-1"
      (Op_exec_approval ("approval-1", "accept"))
  with
  | Some resolution ->
      resolution.request_id = "41"
      && resolution.result = "{\"decision\":\"accept\"}"
  | None -> false

let colliding_approvals_resolve_only_on_their_own_thread =
  let uuid_a = "aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaaa" in
  let uuid_b = "bbbbbbbb-bbbb-bbbb-bbbb-bbbbbbbbbbbb" in
  let wire_a = String.uppercase_ascii uuid_a in
  let wire_b = String.concat "" (String.split_on_char '-' uuid_b) in
  let check kind op =
    let pending = empty_pending () in
    let first =
      req ~id:"1" ~thread:wire_a ~kind ~item:"shared-id" ()
    in
    let second =
      req ~id:"1" ~thread:wire_b ~kind ~item:"shared-id" ()
    in
    note_server_request pending first = None
    && note_server_request pending second = None
    && contains_server_request pending first
    && contains_server_request pending second
    && take_resolution pending "unrelated-thread" op = None
    &&
    (match resolve_notification pending uuid_a "1" with
     | Some (thread, _) -> thread = uuid_a
     | None -> false)
    && take_resolution pending uuid_a op = None
    &&
    match take_resolution pending uuid_b op with
    | Some resolution -> resolution.request_id = "1"
    | None -> false
  in
  check Exec_approval (Op_exec_approval ("shared-id", "accept"))
  && check Patch_approval (Op_patch_approval ("shared-id", "accept"))
  && check Permissions_approval
       (Op_permissions_response ("1", "{}"))

let rejects_permissions_with_paths_that_cannot_be_localized =
  let pending = empty_pending () in
  match
    note_server_request pending
      (req ~id:"7" ~thread:"thread-1" ~kind:Permissions_approval
         ~item:"perm-1" ~localizable:false ())
  with
  | Some unsupported ->
      unsupported.request_id = "7"
      && contains unsupported.message
           "failed to localize requested filesystem paths: "
      && pending.pending = []
  | None -> false

let resolves_permissions_and_user_input_through_app_server_request_id =
  let pending = empty_pending () in
  let permission id =
    req ~id ~thread:"thread-1" ~kind:Permissions_approval
      ~item:"perm-1" ()
  in
  note_server_request pending (permission "7") = None
  && note_server_request pending (permission "9") = None
  && resolve_notification pending "thread-1" "9" <> None
  && note_server_request pending
       (req ~id:"8" ~thread:"thread-1" ~kind:User_input
          ~item:"tool-1" ~turn_id:"turn-2" ())
     = None
  &&
  (match
     take_resolution pending "thread-1"
       (Op_permissions_response
          ( "7",
            "{\"permissions\":{\"network\":{\"enabled\":true},\
             \"fileSystem\":{\"read\":[\"/tmp/read-only\"],\
             \"write\":[\"/tmp/write\"],\"entries\":[\
             {\"path\":\"/tmp/read-only\",\"access\":\"read\"},\
             {\"path\":\"/tmp/write\",\"access\":\"write\"}]}},\
             \"scope\":\"session\"}" ))
   with
   | Some resolution ->
       resolution.request_id = "7"
       && contains resolution.result "\"scope\":\"session\""
       && contains resolution.result "/tmp/read-only"
       && contains resolution.result "/tmp/write"
   | None -> false)
  &&
  match
    take_resolution pending "thread-1"
      (Op_user_input_answer ("8", "{\"answers\":{\"question\":[\"yes\"]}}"))
  with
  | Some resolution ->
      resolution.request_id = "8"
      && contains resolution.result "\"yes\""
  | None -> false

let correlates_mcp_elicitation_server_request_with_resolution =
  let pending = empty_pending () in
  note_server_request pending
    (req ~id:"12" ~thread:"thread-1" ~kind:Mcp_elicitation
       ~item:"" ~server_name:"example" ())
  = None
  &&
  match
    take_resolution pending "thread-1"
      (Op_resolve_elicitation
         ( "example", "12",
           "{\"action\":\"accept\",\"content\":{\"answer\":\"yes\"},\
            \"_meta\":{\"source\":\"tui\"}}" ))
  with
  | Some resolution ->
      resolution.request_id = "12"
      && contains resolution.result "\"action\":\"accept\""
      && contains resolution.result "\"source\":\"tui\""
  | None -> false

let does_not_mark_chatgpt_auth_refresh_as_unsupported =
  let pending = empty_pending () in
  note_server_request pending
    (req ~id:"100" ~thread:"" ~kind:Chatgpt_auth_refresh
       ~item:"" ())
  = None

let resolves_patch_approval_through_app_server_request_id =
  let pending = empty_pending () in
  note_server_request pending
    (req ~id:"13" ~thread:"thread-1" ~kind:Patch_approval
       ~item:"patch-1" ())
  = None
  &&
  match
    take_resolution pending "thread-1"
      (Op_patch_approval ("patch-1", "cancel"))
  with
  | Some resolution ->
      resolution.request_id = "13"
      && resolution.result = "{\"decision\":\"cancel\"}"
  | None -> false

let resolve_notification_returns_resolved_exec_request =
  let pending = empty_pending () in
  let thread = "cccccccc-cccc-cccc-cccc-cccccccccccc" in
  note_server_request pending
    (req ~id:"41" ~thread:(String.uppercase_ascii thread)
       ~kind:Exec_approval ~item:"call-1"
       ~approval_id:"approval-1" ())
  = None
  && resolve_notification pending
       (String.concat "" (String.split_on_char '-' thread))
       "41"
     = Some (thread, Resolved_exec (thread, "approval-1"))
  && resolve_notification pending thread "41" = None

let resolve_notification_returns_resolved_mcp_request =
  let pending = empty_pending () in
  note_server_request pending
    (req ~id:"12" ~thread:"thread-1" ~kind:Mcp_elicitation
       ~item:"" ~server_name:"example" ())
  = None
  && resolve_notification pending "thread-1" "12"
     = Some ("thread-1", Resolved_mcp ("example", "12"))

let resolve_notification_returns_resolved_user_input_request_id =
  let pending = empty_pending () in
  ignore
    (note_server_request pending
       (req ~id:"8" ~thread:"thread-1" ~kind:User_input
          ~item:"tool-1" ()));
  resolve_notification pending "thread-1" "8"
  = Some ("thread-1", Resolved_user_input "8")

(* ---- background_requests (9) ---- *)

let fetch_thread_usage_uses_app_server_auth_after_persisted_account_changes =
  let account, usage =
    fetch_thread_usage ~app_server_account:"account-123"
      ~persisted_account:"different-account"
      ~thread_id:"thread-1" ~native_usd_micros:(Some 750_000)
  in
  account = "account-123"
  && usage.thread_id = "thread-1"
  && usage.estimated_credits_micros = 0
  && usage.estimated_usd_micros = Some 0
  && usage.native_usd_micros = Some 750_000
  && usage.groups = []

let marketplace_add_source_for_request_resolves_relative_local_paths =
  let cwd = "/workspace/project" in
  marketplace_add_source_for_request cwd "./marketplace"
  = "/workspace/project/marketplace"
  && marketplace_add_source_for_request cwd "./marketplace#main"
     = "/workspace/project/marketplace#main"
  && marketplace_add_source_for_request cwd "owner/repo"
     = "owner/repo"
  && marketplace_add_source_for_request cwd "~/marketplace"
     = "~/marketplace"

let hide_cli_only_plugin_marketplaces_removes_openai_bundled =
  hide_cli_only_plugin_marketplaces
    [ "openai-bundled"; "openai-curated" ]
  = [ "openai-curated" ]

let plugin_location_request_params_select_exactly_one_location =
  plugin_location_request_params
    (Local_marketplace "/marketplaces/local")
  = (Some "/marketplaces/local", None)
  && plugin_location_request_params
       (Remote_marketplace "workspace-directory")
     = (None, Some "workspace-directory")

let plugin_remote_section_error_message_adds_concrete_next_steps =
  let cases =
    [ ( "Workspace",
        "chatgpt authentication required for remote plugin catalog",
        "Sign in to ChatGPT, then try loading this section again" );
      ( "OpenAI Curated",
        "chatgpt authentication required for remote plugin \
         catalog; api key auth is not supported",
        "Sign in with ChatGPT auth; API key auth cannot load \
         remote plugin catalogs" );
      ( "Shared with me",
        "remote plugin catalog request failed with status 404: \
         missing",
        "Check that you are signed in to the correct workspace \
         and still have access" );
      ( "Shared with me", "workspace access mismatch",
        "Switch to the matching workspace or ask the sharer for \
         access" );
      ( "Shared with me", "old build fallback",
        "Update Codex, then try opening the shared plugin again" );
      ( "Shared with me", "remote service unavailable",
        "Try again later; local plugin functionality is still \
         available" );
      ( "Workspace", "plugin disabled by admin",
        "Ask a workspace admin to confirm plugin access" );
      ( "Shared with me", "plugin sharing is not enabled",
        "Ask a workspace admin to enable Codex plugins or plugin \
         sharing" ) ]
  in
  List.for_all
    (fun (label, err, next_step) ->
      plugin_remote_section_error_message label err
      = err ^ " " ^ next_step)
    cases

let plugin_sharing_disabled_remote_section_error_targets_shared_with_me =
  plugin_sharing_disabled_remote_section_error
  = { section_id = "shared-with-me"; label = "Shared with me";
      message =
        "Enable plugin sharing for this Codex session to load \
         shared plugins" }

let mcp_inventory_omits_thread_id_for_closed_agent_thread =
  mcp_inventory_request_thread_id ~closed:false (Some "thread-1")
  = Some "thread-1"
  && mcp_inventory_request_thread_id ~closed:true (Some "thread-1")
     = None

let build_feedback_params_includes_thread_id_and_rollout_path =
  let params =
    build_feedback_params ~thread_id:(Some "thread-1")
      ~rollout_path:(Some "/tmp/rollout.jsonl")
      ~classification:"safety_check"
      ~reason:(Some "needs follow-up") ~turn_id:(Some "turn-123")
      ~include_logs:true
  in
  params.classification = "safety_check"
  && params.reason = Some "needs follow-up"
  && params.thread_id = Some "thread-1"
  && params.turn_tag = Some "turn-123"
  && params.include_logs
  && params.extra_log_files = Some [ "/tmp/rollout.jsonl" ]

let build_feedback_params_omits_rollout_path_without_logs =
  let params =
    build_feedback_params ~thread_id:None
      ~rollout_path:(Some "/tmp/rollout.jsonl")
      ~classification:"good_result" ~reason:None ~turn_id:None
      ~include_logs:false
  in
  params.classification = "good_result"
  && params.reason = None && params.thread_id = None
  && params.turn_tag = None && not params.include_logs
  && params.extra_log_files = None

(* ---- loaded_threads (1) ---- *)

let finds_loaded_subagent_tree_for_primary_thread =
  let thread id parent nickname role can_accept status =
    { id; parent_id = parent; nickname; role;
      can_accept_direct_input = can_accept; status }
  in
  let root = "00000000-0000-0000-0000-000000000001" in
  let child = "00000000-0000-0000-0000-000000000002" in
  let grandchild = "00000000-0000-0000-0000-000000000003" in
  find_loaded_subagent_threads
    [ thread root None None None None `Idle;
      thread child (Some root) (Some "Scout") (Some "explorer")
        (Some true) `Active;
      thread grandchild (Some child) (Some "Atlas")
        (Some "worker") (Some false) `Not_loaded;
      thread "00000000-0000-0000-0000-000000000005"
        (Some "00000000-0000-0000-0000-000000000004")
        (Some "Other") (Some "researcher") None `Idle ]
    root
  = [ { blocks_direct_input = false; thread_id = child;
        agent_nickname = Some "Scout";
        agent_role = Some "explorer"; agent_path = None;
        is_running = true; is_closed = false };
      { blocks_direct_input = true; thread_id = grandchild;
        agent_nickname = Some "Atlas";
        agent_role = Some "worker"; agent_path = None;
        is_running = false; is_closed = true } ]

(* ---- pending_interactive_replay (13) ---- *)

let user_input_request id item =
  req ~id ~thread:"thread-1" ~kind:User_input ~item ()

let exec_request item approval_id turn =
  req ~id:"2" ~thread:"thread-1" ~kind:Exec_approval ~item
    ?approval_id ~turn_id:turn ()

let thread_event_snapshot_keeps_pending_request_user_input =
  let store = new_store 8 in
  push_request store (user_input_request "1" "call-1");
  match snapshot_events store with
  | [ B_request request ] -> request.item_id = "call-1"
  | _ -> false

let thread_event_snapshot_drops_resolved_request_user_input_after_user_answer =
  let store = new_store 8 in
  push_request store (user_input_request "1" "call-1");
  note_outbound_op store (Op_user_input_answer ("1", "{}"));
  snapshot_events store = []

let thread_event_snapshot_drops_resolved_request_user_input_after_server_resolution =
  let store = new_store 8 in
  push_request store (user_input_request "1" "call-1");
  push_notification store (N_request_resolved "1");
  pending_replay_requests store = []

let thread_event_snapshot_drops_resolved_exec_approval_after_outbound_approval_id =
  let store = new_store 8 in
  push_request store (exec_request "call-1" (Some "approval-1") "turn-1");
  note_outbound_op store (Op_exec_approval ("approval-1", "accept"));
  snapshot_events store = []

let thread_event_snapshot_drops_resolved_exec_approval_after_server_resolution =
  let store = new_store 8 in
  push_request store (exec_request "call-1" (Some "approval-1") "turn-1");
  push_notification store (N_request_resolved "2");
  pending_replay_requests store = []

let thread_event_snapshot_drops_answered_request_user_input_for_multi_prompt_turn =
  let store = new_store 8 in
  push_request store (user_input_request "1" "call-1");
  note_outbound_op store (Op_user_input_answer ("1", "{}"));
  push_request store (user_input_request "2" "call-2");
  match snapshot_events store with
  | [ B_request request ] -> request.item_id = "call-2"
  | _ -> false

let answering_the_second_question_preserves_the_first_even_with_the_same_item_id =
  let store = new_store 8 in
  let first = user_input_request "1" "same" in
  push_request store first;
  push_request store (user_input_request "2" "same");
  note_outbound_op store (Op_user_input_answer ("2", "{}"));
  snapshot_events store = [ B_request first ]

let thread_event_snapshot_drops_resolved_patch_approval_after_outbound_approval =
  let store = new_store 8 in
  push_request store
    (req ~id:"3" ~thread:"thread-1" ~kind:Patch_approval
       ~item:"call-1" ~turn_id:"turn-1" ());
  note_outbound_op store (Op_patch_approval ("call-1", "accept"));
  snapshot_events store = []

let thread_event_snapshot_drops_pending_approvals_when_turn_completes =
  let store = new_store 8 in
  push_request store
    (exec_request "exec-call-1" (Some "approval-1") "turn-1");
  push_request store
    (req ~id:"3" ~thread:"thread-1" ~kind:Patch_approval
       ~item:"patch-call-1" ~turn_id:"turn-1" ());
  push_notification store (N_turn_completed ("turn-1", Completed));
  pending_replay_requests store = []

let thread_event_snapshot_drops_resolved_elicitation_after_outbound_resolution =
  let check op =
    let store = new_store 8 in
    push_request store
      (req ~id:"request-1" ~thread:"thread-1"
         ~kind:Mcp_elicitation ~item:"" ~server_name:"server-1"
         ~turn_id:"turn-1" ());
    List.length (snapshot_events store) = 1
    && (note_outbound_op store op; snapshot_events store = [])
  in
  check (Op_resolve_elicitation ("server-1", "request-1", "{}"))
  && check (Op_resolve_user_verification ("server-1", "request-1"))

let thread_event_store_reports_pending_thread_approvals =
  let store = new_store 8 in
  not (has_pending_thread_approvals store)
  && (push_request store (exec_request "call-1" None "turn-1");
      has_pending_thread_approvals store)
  && (note_outbound_op store (Op_exec_approval ("call-1", "accept"));
      not (has_pending_thread_approvals store))

let request_user_input_does_not_count_as_pending_thread_approval =
  let store = new_store 8 in
  push_request store (user_input_request "1" "call-1");
  not (has_pending_thread_approvals store)

let thread_event_snapshot_drops_pending_requests_when_thread_closes =
  let store = new_store 8 in
  push_request store (exec_request "call-1" None "turn-1");
  push_notification store N_thread_closed;
  pending_replay_requests store = []

(* ---- session_lifecycle (3) + side (4) ---- *)

let closed_state_for_thread_read_error_preserves_live_state_without_cache_on_transient_error =
  not
    (closed_state_for_thread_read_error
       "thread/read failed during TUI session lookup: \
        thread/read transport error: broken pipe"
       None)

let closed_state_for_thread_read_error_marks_terminal_uncached_threads_closed =
  closed_state_for_thread_read_error
    "thread/read failed during TUI session lookup: thread/read \
     failed: thread not loaded: thr_123"
    None

let include_turns_fallback_detection_handles_unmaterialized_and_ephemeral_threads =
  can_fallback_from_include_turns_error
    "thread thr_123 is not materialized yet; includeTurns is \
     unavailable before first user message"
  && can_fallback_from_include_turns_error
       "ephemeral threads do not support includeTurns"

let side_boundary_prompt_marks_inherited_history_reference_only =
  List.for_all (contains side_boundary_prompt)
    [ "Side conversation boundary.";
      "Everything before this boundary is inherited history";
      "It is not your current task.";
      "Only messages submitted after this boundary are active";
      "Do not continue, execute, or complete";
      "separate from the main thread";
      "External tools may be available according to this \
       thread's current";
      "Any tool calls or outputs visible before this boundary \
       happened";
      "Sub-agents are off-limits in this side conversation.";
      "Do not modify files" ]

let side_start_error_message_explains_missing_first_prompt =
  side_start_error_message
    "thread/fork failed during TUI bootstrap: thread/fork \
     failed: no rollout found for thread id \
     019da1a1-bed9-7a43-88a2-b49d43915021"
  = "'/side' is unavailable until the current conversation has \
     started. Send a message first, then try /side again."

let side_start_error_message_uses_generic_start_wording =
  side_start_error_message "transport disconnected"
  = "Failed to start side conversation: transport disconnected"

let side_developer_instructions_appends_existing_policy =
  let instructions =
    side_developer_instructions (Some "Existing developer policy.")
  in
  contains instructions "Existing developer policy."
  && contains instructions
       "You are in a side conversation, not the main thread."
  && contains instructions
       "Sub-agents are off-limits in this side conversation."

(* ---- thread_event_buffer (1) ---- *)

let thread_event_store_coalesces_only_adjacent_matching_agent_message_deltas =
  let thread = "thread-1" in
  let store = new_store 6 in
  let delta turn item text =
    push_notification store (N_delta (thread, turn, item, text))
  in
  delta "turn-1" "item-1" "hello";
  delta "turn-1" "item-1" " world";
  delta "turn-1" "item-2" "another";
  delta "turn-2" "item-2" "next";
  push_notification store
    (N_delta ("other-thread", "turn-2", "item-2", "other thread"));
  push_request store
    (req ~id:"9" ~thread ~kind:Exec_approval ~item:"approval-1"
       ~turn_id:"turn-2" ());
  delta "turn-2" "item-2" "after approval";
  let first =
    delta_texts store
    = [ "hello world"; "another"; "next"; "other thread";
        "after approval" ]
    && has_pending_thread_approvals store
  in
  let e_acute = "\xc3\xa9" in
  let remaining =
    max_coalesced_delta_bytes - String.length "after approval"
  in
  let exact_limit = repeat_string e_acute (remaining / 2) in
  let full_chunk =
    repeat_string e_acute (max_coalesced_delta_bytes / 2)
  in
  let emoji = "\xf0\x9f\x99\x82" in
  delta "turn-2" "item-2" exact_limit;
  delta "turn-2" "item-2" emoji;
  delta "turn-2" "item-2" full_chunk;
  delta "turn-2" "item-2" emoji;
  delta "turn-2" "item-2" full_chunk;
  delta "turn-2" "item-2" emoji;
  let second =
    delta_texts store
    = [ "after approval" ^ exact_limit; emoji; full_chunk; emoji;
        full_chunk; emoji ]
    && not (has_pending_thread_approvals store)
  in
  let installing = new_store 2 in
  push_notification installing (N_delta (thread, "old", "old", "evicted"));
  push_notification installing
    (N_delta (thread, "turn", "item", "already in snapshot"));
  installing.attachment_prefix <- List.length installing.buffer;
  push_notification installing (N_delta (thread, "turn", "item", "during"));
  push_notification installing (N_delta (thread, "turn", "item", " install"));
  rebase_buffer_after_session_refresh installing;
  let third = delta_texts installing = [ "during install" ] in
  let budget = new_store thread_event_channel_capacity in
  push_request budget
    (req ~id:"10" ~thread ~kind:Exec_approval
       ~item:"approval-budget" ~turn_id:"turn-budget" ());
  for chunk = 0 to 64 do
    let fragment = Printf.sprintf "%08d" chunk in
    for _ = 1 to max_coalesced_delta_bytes / 8 do
      push_notification budget
        (N_delta (thread, "turn-budget", "item-budget", fragment))
    done
  done;
  let expected_budget =
    List.init 64 (fun i ->
        repeat_string (Printf.sprintf "%08d" (i + 1))
          (max_coalesced_delta_bytes / 8))
  in
  let fourth =
    delta_texts budget = expected_budget
    && not (has_pending_thread_approvals budget)
  in
  let oversized_store = new_store 4 in
  push_notification oversized_store (N_turn_started "turn-oversized");
  push_request oversized_store
    (req ~id:"11" ~thread ~kind:Exec_approval
       ~item:"approval-oversized" ~turn_id:"turn-oversized" ());
  push_notification oversized_store
    (N_delta (thread, "turn-oversized", "item-oversized", "retained"));
  let expected_events = snapshot_events oversized_store in
  let oversized =
    repeat_string "\xf0\x9f\x99\x82"
      (max_buffered_delta_bytes / 4 + 1)
  in
  push_notification oversized_store
    (N_delta (thread, "turn-oversized", "item-oversized", oversized));
  push_notification oversized_store
    (N_delta (thread, "turn-oversized", "item-oversized", oversized));
  let fifth =
    snapshot_events oversized_store = expected_events
    && has_pending_thread_approvals oversized_store
    && delta_bytes oversized_store = String.length "retained"
  in
  push_notification oversized_store
    (N_delta (thread, "turn-oversized", "item-oversized", " text"));
  first && second && third && fourth && fifth
  && delta_texts oversized_store = [ "retained text" ]
  && has_pending_thread_approvals oversized_store

(* ---- thread_events (13) ---- *)

let make_turn id status items =
  { turn_id = id; status; error = None; items_view = `Full; items }

let thread_event_store_tracks_active_turn_lifecycle =
  let store = new_store 8 in
  active_turn_id store = None
  && (push_notification store (N_turn_started "turn-1");
      active_turn_id store = Some "turn-1")
  && (push_notification store
        (N_turn_completed ("turn-2", Completed));
      active_turn_id store = Some "turn-1")
  && (push_notification store
        (N_turn_completed ("turn-1", Interrupted));
      active_turn_id store = None)

let thread_event_store_preserves_recap_progress_across_replay =
  let store = new_store 8 in
  set_turns store
    [ make_turn "turn-1" Completed []; make_turn "turn-2" Failed [] ];
  push_notification store (N_turn_completed ("turn-3", Completed));
  push_notification store (N_turn_completed ("turn-4", Interrupted));
  merge_recap_progress store 2 (Some 2);
  recap_progress store = (2, Some 2)

let revert_invalidates_feedback_until_a_fresh_turn_or_snapshot =
  let store = new_store 8 in
  set_turns store [ make_turn "b" Completed [] ];
  push_notification store N_revert;
  feedback_turn_id store (Some "b") = None
  && feedback_turn_id store None = None
  && (push_notification store (N_turn_started "c");
      feedback_turn_id store (Some "b") = None
      && feedback_turn_id store (Some "c") = Some "c")
  && (push_notification store N_revert;
      set_turns store [ make_turn "a" Completed [] ];
      feedback_turn_id store None = Some "a")

let thread_event_store_restores_active_turn_from_snapshot_turns =
  let turns =
    [ make_turn "turn-1" Completed [];
      make_turn "turn-2" In_progress [] ]
  in
  let store = new_store 8 in
  set_turns store turns;
  let first = active_turn_id store = Some "turn-2" in
  let refreshed = new_store 8 in
  set_turns refreshed turns;
  refreshed.attachment_prefix <- 0;
  push_notification refreshed (N_thread_status `Idle);
  push_notification refreshed (N_thread_status `Active);
  set_turns refreshed turns;
  rebase_buffer_after_session_refresh refreshed;
  let second =
    active_turn_id refreshed = Some "turn-2"
    && List.length (snapshot_events refreshed) = 1
  in
  refreshed.attachment_prefix <- 0;
  push_notification refreshed (N_thread_status `Idle);
  set_turns refreshed turns;
  rebase_buffer_after_session_refresh refreshed;
  let third = active_turn_id refreshed = None in
  push_notification refreshed (N_turn_started "turn-3");
  push_notification refreshed (N_thread_status `Idle);
  first && second && third
  && active_turn_id refreshed = Some "turn-3"

let thread_event_store_clear_active_turn_id_resets_cached_turn =
  let store = new_store 8 in
  push_notification store (N_turn_started "turn-1");
  clear_active_turn_id store;
  active_turn_id store = None

let mcp_tool_call_progress_replays_only_the_last_live_update_after_a_thread_switch =
  let store = new_store 4 in
  let messages () =
    List.filter_map
      (function B_mcp_progress (_, message) -> Some message | _ -> None)
      (snapshot_events store)
  in
  let item completed =
    { item_id = "query"; text = ""; questions = None;
      item_completed = completed }
  in
  push_notification store (N_turn_started "turn");
  store.attachment_prefix <- List.length store.buffer;
  push_notification store (N_item_started ("query", "mcpToolCall"));
  List.iter
    (fun status ->
      push_notification store (N_mcp_progress ("query", status)))
    [ "Queued"; "Scanning"; "Aggregating"; "Finishing" ];
  let first = messages () = [ "Finishing" ] && not store.buffer_truncated in
  set_turns store [ make_turn "turn" In_progress [] ];
  rebase_buffer_after_session_refresh store;
  let second = messages () = [ "Finishing" ] in
  push_notification store (N_mcp_progress ("query", "Saving"));
  let third = messages () = [ "Saving" ] in
  set_turns store [ make_turn "turn" In_progress [ item false ] ];
  rebase_buffer_after_session_refresh store;
  let fourth =
    messages () = [ "Saving" ]
    && not (repeats_cloud_history store "query")
  in
  store.attachment_prefix <- List.length store.buffer;
  push_notification store (N_item_completed ("query", "mcpToolCall"));
  set_turns store [ make_turn "turn" In_progress [ item false ] ];
  rebase_buffer_after_session_refresh store;
  push_notification store (N_mcp_progress ("query", "Too late"));
  let fifth = messages () = [] in
  set_turns store [ make_turn "turn" Completed [ item true ] ];
  first && second && third && fourth && fifth
  && repeats_cloud_history store "query"

let thread_event_store_skips_large_replay_irrelevant_notifications =
  let store = new_store 2 in
  push_notification store (N_turn_started "turn-1");
  let approval =
    req ~id:"2" ~thread:"thread-1" ~kind:Exec_approval
      ~item:"command-approval" ~turn_id:"turn-1" ()
  in
  push_request store approval;
  push_request store approval;
  let deduped = pending_replay_requests store = [ approval ] in
  for _ = 1 to 32 do
    push_notification store N_diff_updated;
    push_notification store N_attachment_updated;
    push_notification store
      (N_mcp_progress ("mcp-1", repeat_string "x" (1024 * 1024)));
    push_notification store N_realtime_audio
  done;
  deduped
  && List.length store.buffer = 2
  && has_pending_thread_approvals store
  && active_turn_id store = Some "turn-1"

let thread_event_store_rebase_preserves_resolved_request_state =
  let store = new_store 8 in
  push_request store
    (req ~id:"1" ~thread:"thread-1" ~kind:Exec_approval
       ~item:"call-approval" ~turn_id:"turn-approval" ());
  push_notification store (N_request_resolved "1");
  rebase_buffer_after_session_refresh store;
  snapshot_events store = []
  && not (has_pending_thread_approvals store)

let preloaded_failure_waits_for_its_history_page =
  let store = new_store 8 in
  let failure =
    { turn_id = "failed"; status = Failed;
      error = Some "failure"; items_view = `Not_loaded; items = [] }
  in
  set_turns store [ failure ];
  let first = snapshot_turns store = [ failure ] in
  store.preloaded <- true;
  let second =
    match snapshot_turns store with
    | [ turn ] -> turn.error = None
    | _ -> false
  in
  set_turns store [ { failure with items_view = `Summary } ];
  first && second
  && snapshot_turns store = [ { failure with items_view = `Summary } ]

let refresh_retains_live_questions_without_replaying_their_text =
  let store = new_store 8 in
  let item =
    { item_id = "question"; text = "already in the snapshot";
      questions = Some [ "Which way?" ]; item_completed = true }
  in
  set_turns store [ make_turn "turn" In_progress [ item ] ];
  push_notification store
    (N_question_completed
       ("question", "already in the snapshot",
        Some [ "Which way?" ]));
  rebase_buffer_after_session_refresh store;
  let first =
    snapshot_events store
    = [ B_question_completed ("question", "", Some [ "Which way?" ]) ]
  in
  store.preloaded <- true;
  push_notification store (N_turn_completed ("turn", Completed));
  let second =
    match snapshot_events store with
    | B_question_completed (_, _, None) :: _ -> true
    | _ -> false
  in
  first && second && item.questions = None
  && item.text = "already in the snapshot"

let thread_event_store_rebase_preserves_hook_notifications =
  let store = new_store 8 in
  push_notification store (N_hook "hook_started:turn-hook");
  push_notification store (N_hook "hook_completed:turn-hook");
  rebase_buffer_after_session_refresh store;
  snapshot_events store
  = [ B_hook "hook_started:turn-hook";
      B_hook "hook_completed:turn-hook" ]

let thread_event_store_rebase_preserves_mcp_startup_notifications =
  let store = new_store 8 in
  push_notification store (N_mcp_startup "sentry:failed");
  rebase_buffer_after_session_refresh store;
  snapshot_events store = [ B_mcp_startup "sentry:failed" ]

let buffered_voice_handoff_retains_only_preexisting_typed_reasoning =
  let store = new_store 16 in
  push_notification store (N_item_started ("typed-reasoning", "reasoning"));
  push_notification store N_voice_marker;
  push_notification store
    (N_reasoning_delta ("typed-reasoning", "Typed tail"));
  push_notification store
    (N_reasoning_completed ("typed-reasoning", "Typed tail"));
  push_notification store
    (N_item_started ("private-reasoning", "reasoning"));
  push_notification store
    (N_reasoning_delta
       ("private-reasoning", "Private voice reasoning"));
  push_notification store
    (N_reasoning_completed
       ("private-reasoning", "Private voice reasoning"));
  let retained =
    List.filter_map
      (function
        | B_reasoning_delta (_, text) -> Some text
        | B_reasoning_completed (_, text) -> Some text
        | _ -> None)
      (snapshot_events store)
  in
  retained = [ "Typed tail"; "Typed tail" ]

(* ---- thread_goal_actions (6) ---- *)

let thread_goal_pause_after_replacement_suggests_retry =
  goal_pause_outcome
    ~set_error:"cannot update goal for thread thread-1: no goal exists"
    ~current_goal_exists:true
  = "\xe2\x96\xa0 Couldn't update the goal. Use `/goal edit` to \
     check the current objective before retrying."

let thread_goal_error_message_explains_temporary_session =
  thread_goal_error_message "read"
    "ephemeral thread does not support goals: thread-1"
  = ephemeral_thread_goal_error_message

let thread_goal_ephemeral_error_message_renders_snapshot =
  (* D snapshot: wording pinned, golden format frozen. *)
  ephemeral_thread_goal_error_message
  = "Goals need a saved session. This session is temporary.\n\
     Run `codex` to start a saved session, or `codex resume` / \
     `/resume` to reopen one."

let thread_goal_error_message_preserves_generic_failure_context =
  thread_goal_error_message "read" "thread/goal/get failed in TUI"
  = "Failed to read thread goal: thread/goal/get failed in TUI"

let completed_goal_does_not_require_replace_confirmation =
  not (should_confirm_before_replacing_goal Goal_complete)

let unfinished_goals_require_replace_confirmation =
  List.for_all should_confirm_before_replacing_goal
    [ Goal_active; Goal_paused; Goal_blocked; Goal_usage_limited;
      Goal_budget_limited ]

(* ---- thread_routing (3) ---- *)

let turn_permissions_use_active_profile_when_available =
  turn_permissions_override ~active_profile:(Some ":workspace")
    ~runtime_override:None ~effective_profile:"workspace-write"
  = Active_profile ":workspace"

let turn_permissions_preserve_server_snapshot_without_local_override =
  turn_permissions_override ~active_profile:None
    ~runtime_override:None ~effective_profile:"read-only"
  = Preserve_server_snapshot

let turn_permissions_send_legacy_sandbox_for_local_override =
  turn_permissions_override ~active_profile:None
    ~runtime_override:(Some "workspace-write")
    ~effective_profile:"workspace-write"
  = Legacy_sandbox "workspace-write"

(* ---- thread_session_state (4) ---- *)

let base_session thread_id =
  { thread_id; approval_policy = "never";
    approvals_reviewer = "user"; permission_profile = "read-only";
    active_permission_profile = None; service_tier = None;
    forked_from_id = None; fork_parent_title = None;
    confirmed_permissions = None }

let permission_settings_sync_updates_active_snapshot_without_rewriting_side_thread =
  let main = base_session "main" in
  let side =
    { (base_session "side") with
      approval_policy = "on-request";
      permission_profile = "workspace-write" }
  in
  let synced =
    sync_permission_settings ~active_thread:"main"
      ~approval_policy:"on-request" ~approvals_reviewer:"auto-review"
      ~permission_profile:"workspace-write"
      ~active_permission_profile:(Some ":workspace") [ main; side ]
  in
  synced
  = [ { main with
        approval_policy = "on-request";
        approvals_reviewer = "auto-review";
        permission_profile = "workspace-write";
        active_permission_profile = Some ":workspace" };
      side ]

let permission_settings_sync_preserves_active_profile_only_rules =
  let profile = "managed:root-read,deny:**/.env" in
  let session =
    { (base_session "main") with permission_profile = profile }
  in
  let synced =
    sync_permission_settings ~active_thread:"main"
      ~approval_policy:"on-request" ~approvals_reviewer:"user"
      ~permission_profile:"workspace-write"
      ~active_permission_profile:None [ session ]
  in
  synced
  = [ { session with approval_policy = "on-request" } ]

let service_tier_sync_updates_active_cached_session =
  let session =
    { (base_session "main") with service_tier = Some "fast" }
  in
  sync_service_tier ~active_thread:"main" ~service_tier:None
    [ session ]
  = [ { session with service_tier = None } ]

let reconstructed_session_uses_target_lineage_and_active_permissions =
  let base =
    { (base_session "root") with
      forked_from_id = Some "previous";
      fork_parent_title = Some "Previous parent";
      permission_profile = "workspace-write" }
  in
  let session =
    reconstructed_session ~read_thread_id:"read"
      ~read_forked_from:(Some "other-parent")
      ~active_permission_profile:"read-only" ~base
  in
  session.forked_from_id = Some "other-parent"
  && session.fork_parent_title = None
  && session.confirmed_permissions = None
  && session.permission_profile = "read-only"
  && session.permission_profile <> "workspace-write"

(* ---- tests/thread_usage (3) ---- *)

let account_updated_with_backend_only_auth_enables_thread_usage =
  let account, events =
    account_updated ~auth_mode:"agent_identity"
      ~plan_label:(Some "Business")
  in
  not account.has_chatgpt_account && account.has_backend_auth
  && events = [ "fetch_models"; "refresh_plugin_mentions" ]

let quota_reply_updates_account_in_open_status_view =
  (* D snapshot: rendered account line pinned. *)
  let account =
    { has_chatgpt_account = true; has_backend_auth = true;
      plan_label = Some "Plus"; email = Some "user@example.com" }
  in
  let before = status_popup_account_line account in
  let updated, history =
    quota_reply_updates_status account ~plan_label:"Pro 200"
  in
  before = "user@example.com (Plus)"
  && status_popup_account_line updated = "user@example.com (Pro 200)"
  && history = []

let thread_usage_reply_updates_only_the_open_status_modal =
  (* D snapshot: popup content pinned for open/dismissed. *)
  thread_usage_reply ~modal_open:true ~credits_label:"50 credits"
  = Some "50 credits"
  && thread_usage_reply ~modal_open:false ~credits_label:"50 credits"
     = None

(* ---- tests/resume_shutdown_tests (2) ---- *)

let thread_close_exits_only_when_displayed_thread_is_unloaded =
  not (thread_close_exits ~displayed:true ~unloaded:false ~stale:true)
  && thread_close_exits ~displayed:true ~unloaded:true ~stale:false
  && not (thread_close_exits ~displayed:false ~unloaded:true ~stale:false)

let failed_close_status_read_reconnects_remote_or_closes_embedded =
  let cases =
    [ ("disconnect", 1, true, false); ("timeout", 1, true, false);
      ("transient", 2, false, false); ("persistent", 2, true, false);
      ("embedded", 2, false, true); ("unsupported", 1, false, true) ]
  in
  List.for_all
    (fun (failure, reads, offline, exits) ->
      failed_close_status_read failure
      = { reads; offline; exits })
    cases

(* ---- tests/saved_chat_loading_tests (6) ---- *)

let docked_replay_finishes_while_skills_refresh_is_pending =
  let outcome = docked_replay_outcome ~cwd:"D:\\workspace" in
  outcome.skills_cwds = [ "D:\\workspace" ]
  && outcome.force_reload && not outcome.awaiting_replay
  && outcome.pending_refresh_cleared

let sidebar_reopens_saved_side_chat_after_restart =
  let outcome = reopen_saved_side_chat Navigate in
  outcome.displayed_is_parent && outcome.sidebar_choice_restored
  && outcome.live_read_receipt_kept

let closed_saved_chat_keeps_its_live_read_receipt_during_install =
  let outcome = reopen_saved_side_chat Close in
  outcome.live_read_receipt_kept && outcome.displayed_is_child

let saved_chat_replays_approval_after_a_stale_runtime_close =
  let outcome = reopen_saved_side_chat Approval in
  outcome.approval_replayed && outcome.displayed_is_child

let fork_releases_a_provisional_saved_chat_on_its_original_connection =
  let outcome = reopen_saved_side_chat Fork in
  outcome.provisional_released_on_original
  && outcome.displayed_is_child

let saved_chat_retry_and_supersession_with_pending_requests =
  (* D snapshot: waiting/retry rows pinned by state. *)
  let queue = saved_chat_retry_supersession () in
  queue.read_order = [ 0; 1; 3; 3; 3; 3 ]
  && queue.provisional = [ 1 ]
  && not queue.opening_after && queue.displayed_is_parent
  && queue.tabs_empty

let all_pins =
  [ ("warning_notifications_without_threads_are_global",
     warning_notifications_without_threads_are_global);
    ("warning_notifications_route_to_threads_when_thread_id_is_present",
     warning_notifications_route_to_threads_when_thread_id_is_present);
    ("guardian_warning_notifications_route_to_threads",
     guardian_warning_notifications_route_to_threads);
    ("mcp_startup_notifications_route_to_threads",
     mcp_startup_notifications_route_to_threads);
    ("mcp_startup_notifications_without_threads_are_app_scoped",
     mcp_startup_notifications_without_threads_are_app_scoped);
    ("thread_settings_updated_notifications_route_to_threads",
     thread_settings_updated_notifications_route_to_threads);
    ("thread_attachment_updated_notifications_route_to_threads",
     thread_attachment_updated_notifications_route_to_threads);
    ("resolves_exec_approval_through_app_server_request_id",
     resolves_exec_approval_through_app_server_request_id);
    ("colliding_approvals_resolve_only_on_their_own_thread",
     colliding_approvals_resolve_only_on_their_own_thread);
    ("rejects_permissions_with_paths_that_cannot_be_localized",
     rejects_permissions_with_paths_that_cannot_be_localized);
    ("resolves_permissions_and_user_input_through_app_server_request_id",
     resolves_permissions_and_user_input_through_app_server_request_id);
    ("correlates_mcp_elicitation_server_request_with_resolution",
     correlates_mcp_elicitation_server_request_with_resolution);
    ("does_not_mark_chatgpt_auth_refresh_as_unsupported",
     does_not_mark_chatgpt_auth_refresh_as_unsupported);
    ("resolves_patch_approval_through_app_server_request_id",
     resolves_patch_approval_through_app_server_request_id);
    ("resolve_notification_returns_resolved_exec_request",
     resolve_notification_returns_resolved_exec_request);
    ("resolve_notification_returns_resolved_mcp_request",
     resolve_notification_returns_resolved_mcp_request);
    ("resolve_notification_returns_resolved_user_input_request_id",
     resolve_notification_returns_resolved_user_input_request_id);
    ("fetch_thread_usage_uses_app_server_auth_after_persisted_account_changes",
     fetch_thread_usage_uses_app_server_auth_after_persisted_account_changes);
    ("marketplace_add_source_for_request_resolves_relative_local_paths",
     marketplace_add_source_for_request_resolves_relative_local_paths);
    ("hide_cli_only_plugin_marketplaces_removes_openai_bundled",
     hide_cli_only_plugin_marketplaces_removes_openai_bundled);
    ("plugin_location_request_params_select_exactly_one_location",
     plugin_location_request_params_select_exactly_one_location);
    ("plugin_remote_section_error_message_adds_concrete_next_steps",
     plugin_remote_section_error_message_adds_concrete_next_steps);
    ("plugin_sharing_disabled_remote_section_error_targets_shared_with_me",
     plugin_sharing_disabled_remote_section_error_targets_shared_with_me);
    ("mcp_inventory_omits_thread_id_for_closed_agent_thread",
     mcp_inventory_omits_thread_id_for_closed_agent_thread);
    ("build_feedback_params_includes_thread_id_and_rollout_path",
     build_feedback_params_includes_thread_id_and_rollout_path);
    ("build_feedback_params_omits_rollout_path_without_logs",
     build_feedback_params_omits_rollout_path_without_logs);
    ("finds_loaded_subagent_tree_for_primary_thread",
     finds_loaded_subagent_tree_for_primary_thread);
    ("thread_event_snapshot_keeps_pending_request_user_input",
     thread_event_snapshot_keeps_pending_request_user_input);
    ("thread_event_snapshot_drops_resolved_request_user_input_after_user_answer",
     thread_event_snapshot_drops_resolved_request_user_input_after_user_answer);
    ("thread_event_snapshot_drops_resolved_request_user_input_after_server_resolution",
     thread_event_snapshot_drops_resolved_request_user_input_after_server_resolution);
    ("thread_event_snapshot_drops_resolved_exec_approval_after_outbound_approval_id",
     thread_event_snapshot_drops_resolved_exec_approval_after_outbound_approval_id);
    ("thread_event_snapshot_drops_resolved_exec_approval_after_server_resolution",
     thread_event_snapshot_drops_resolved_exec_approval_after_server_resolution);
    ("thread_event_snapshot_drops_answered_request_user_input_for_multi_prompt_turn",
     thread_event_snapshot_drops_answered_request_user_input_for_multi_prompt_turn);
    ("answering_the_second_question_preserves_the_first_even_with_the_same_item_id",
     answering_the_second_question_preserves_the_first_even_with_the_same_item_id);
    ("thread_event_snapshot_drops_resolved_patch_approval_after_outbound_approval",
     thread_event_snapshot_drops_resolved_patch_approval_after_outbound_approval);
    ("thread_event_snapshot_drops_pending_approvals_when_turn_completes",
     thread_event_snapshot_drops_pending_approvals_when_turn_completes);
    ("thread_event_snapshot_drops_resolved_elicitation_after_outbound_resolution",
     thread_event_snapshot_drops_resolved_elicitation_after_outbound_resolution);
    ("thread_event_store_reports_pending_thread_approvals",
     thread_event_store_reports_pending_thread_approvals);
    ("request_user_input_does_not_count_as_pending_thread_approval",
     request_user_input_does_not_count_as_pending_thread_approval);
    ("thread_event_snapshot_drops_pending_requests_when_thread_closes",
     thread_event_snapshot_drops_pending_requests_when_thread_closes);
    ("closed_state_for_thread_read_error_preserves_live_state_without_cache_on_transient_error",
     closed_state_for_thread_read_error_preserves_live_state_without_cache_on_transient_error);
    ("closed_state_for_thread_read_error_marks_terminal_uncached_threads_closed",
     closed_state_for_thread_read_error_marks_terminal_uncached_threads_closed);
    ("include_turns_fallback_detection_handles_unmaterialized_and_ephemeral_threads",
     include_turns_fallback_detection_handles_unmaterialized_and_ephemeral_threads);
    ("side_boundary_prompt_marks_inherited_history_reference_only",
     side_boundary_prompt_marks_inherited_history_reference_only);
    ("side_start_error_message_explains_missing_first_prompt",
     side_start_error_message_explains_missing_first_prompt);
    ("side_start_error_message_uses_generic_start_wording",
     side_start_error_message_uses_generic_start_wording);
    ("side_developer_instructions_appends_existing_policy",
     side_developer_instructions_appends_existing_policy);
    ("thread_event_store_coalesces_only_adjacent_matching_agent_message_deltas",
     thread_event_store_coalesces_only_adjacent_matching_agent_message_deltas);
    ("thread_event_store_tracks_active_turn_lifecycle",
     thread_event_store_tracks_active_turn_lifecycle);
    ("thread_event_store_preserves_recap_progress_across_replay",
     thread_event_store_preserves_recap_progress_across_replay);
    ("revert_invalidates_feedback_until_a_fresh_turn_or_snapshot",
     revert_invalidates_feedback_until_a_fresh_turn_or_snapshot);
    ("thread_event_store_restores_active_turn_from_snapshot_turns",
     thread_event_store_restores_active_turn_from_snapshot_turns);
    ("thread_event_store_clear_active_turn_id_resets_cached_turn",
     thread_event_store_clear_active_turn_id_resets_cached_turn);
    ("mcp_tool_call_progress_replays_only_the_last_live_update_after_a_thread_switch",
     mcp_tool_call_progress_replays_only_the_last_live_update_after_a_thread_switch);
    ("thread_event_store_skips_large_replay_irrelevant_notifications",
     thread_event_store_skips_large_replay_irrelevant_notifications);
    ("thread_event_store_rebase_preserves_resolved_request_state",
     thread_event_store_rebase_preserves_resolved_request_state);
    ("preloaded_failure_waits_for_its_history_page",
     preloaded_failure_waits_for_its_history_page);
    ("refresh_retains_live_questions_without_replaying_their_text",
     refresh_retains_live_questions_without_replaying_their_text);
    ("thread_event_store_rebase_preserves_hook_notifications",
     thread_event_store_rebase_preserves_hook_notifications);
    ("thread_event_store_rebase_preserves_mcp_startup_notifications",
     thread_event_store_rebase_preserves_mcp_startup_notifications);
    ("buffered_voice_handoff_retains_only_preexisting_typed_reasoning",
     buffered_voice_handoff_retains_only_preexisting_typed_reasoning);
    ("thread_goal_pause_after_replacement_suggests_retry",
     thread_goal_pause_after_replacement_suggests_retry);
    ("thread_goal_error_message_explains_temporary_session",
     thread_goal_error_message_explains_temporary_session);
    ("thread_goal_ephemeral_error_message_renders_snapshot",
     thread_goal_ephemeral_error_message_renders_snapshot);
    ("thread_goal_error_message_preserves_generic_failure_context",
     thread_goal_error_message_preserves_generic_failure_context);
    ("completed_goal_does_not_require_replace_confirmation",
     completed_goal_does_not_require_replace_confirmation);
    ("unfinished_goals_require_replace_confirmation",
     unfinished_goals_require_replace_confirmation);
    ("turn_permissions_use_active_profile_when_available",
     turn_permissions_use_active_profile_when_available);
    ("turn_permissions_preserve_server_snapshot_without_local_override",
     turn_permissions_preserve_server_snapshot_without_local_override);
    ("turn_permissions_send_legacy_sandbox_for_local_override",
     turn_permissions_send_legacy_sandbox_for_local_override);
    ("permission_settings_sync_updates_active_snapshot_without_rewriting_side_thread",
     permission_settings_sync_updates_active_snapshot_without_rewriting_side_thread);
    ("permission_settings_sync_preserves_active_profile_only_rules",
     permission_settings_sync_preserves_active_profile_only_rules);
    ("service_tier_sync_updates_active_cached_session",
     service_tier_sync_updates_active_cached_session);
    ("reconstructed_session_uses_target_lineage_and_active_permissions",
     reconstructed_session_uses_target_lineage_and_active_permissions);
    ("account_updated_with_backend_only_auth_enables_thread_usage",
     account_updated_with_backend_only_auth_enables_thread_usage);
    ("quota_reply_updates_account_in_open_status_view",
     quota_reply_updates_account_in_open_status_view);
    ("thread_usage_reply_updates_only_the_open_status_modal",
     thread_usage_reply_updates_only_the_open_status_modal);
    ("thread_close_exits_only_when_displayed_thread_is_unloaded",
     thread_close_exits_only_when_displayed_thread_is_unloaded);
    ("failed_close_status_read_reconnects_remote_or_closes_embedded",
     failed_close_status_read_reconnects_remote_or_closes_embedded);
    ("docked_replay_finishes_while_skills_refresh_is_pending",
     docked_replay_finishes_while_skills_refresh_is_pending);
    ("sidebar_reopens_saved_side_chat_after_restart",
     sidebar_reopens_saved_side_chat_after_restart);
    ("closed_saved_chat_keeps_its_live_read_receipt_during_install",
     closed_saved_chat_keeps_its_live_read_receipt_during_install);
    ("saved_chat_replays_approval_after_a_stale_runtime_close",
     saved_chat_replays_approval_after_a_stale_runtime_close);
    ("fork_releases_a_provisional_saved_chat_on_its_original_connection",
     fork_releases_a_provisional_saved_chat_on_its_original_connection);
    ("saved_chat_retry_and_supersession_with_pending_requests",
     saved_chat_retry_and_supersession_with_pending_requests) ]
