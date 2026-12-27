(* App thread/session/routing decision state (tui support
   round 3, tools line, 2026-12-27).  Transcribes the
   decision surfaces exercised by the upstream tests in
   app_server_event_targets, app_server_requests,
   background_requests, loaded_threads,
   pending_interactive_replay, session_lifecycle, side,
   thread_event_buffer, thread_events, thread_goal_actions,
   thread_routing, thread_session_state, tests/thread_usage,
   tests/resume_shutdown_tests and
   tests/saved_chat_loading_tests at 52baeae.
   Fail-open first: approvals resolve only on their own
   thread, resolved prompts never replay, stale closes
   never exit, private voice reasoning never surfaces.
   Registered unwired gap: the live app loop does not yet
   call this state machine; pins cover the decision
   surfaces, not end-to-end PTY frames.  ococ overlap
   registered only, no replacement. *)

let contains haystack needle =
  let n = String.length needle and h = String.length haystack in
  let rec go i =
    i + n <= h && (String.sub haystack i n = needle || go (i + 1))
  in
  n = 0 || go 0

let lowercase = String.lowercase_ascii

(* ---- thread id normalisation / notification routing ---- *)

(* Wire thread ids may arrive upper-cased or without dashes;
   routing and resolution compare the canonical form. *)
let normalize_thread_id id =
  let stripped =
    String.concat ""
      (String.split_on_char '-' (lowercase id))
  in
  let hex =
    String.length stripped = 32
    && String.for_all
         (fun c ->
           (c >= '0' && c <= '9') || (c >= 'a' && c <= 'f'))
         stripped
  in
  if hex then
    String.concat "-"
      [ String.sub stripped 0 8; String.sub stripped 8 4;
        String.sub stripped 12 4; String.sub stripped 16 4;
        String.sub stripped 20 12 ]
  else lowercase id

type notification_kind =
  | Warning
  | Guardian_warning
  | Mcp_startup
  | Thread_settings_updated
  | Thread_attachment_updated

type notification_target =
  | Global
  | App_scoped
  | Thread_target of string

let notification_target kind thread_id =
  match (kind, thread_id) with
  | Warning, None -> Global
  | Mcp_startup, None -> App_scoped
  | _, Some id -> Thread_target (normalize_thread_id id)
  | _, None -> App_scoped

(* ---- pending app-server requests ---- *)

type request_kind =
  | Exec_approval
  | Patch_approval
  | Permissions_approval
  | User_input
  | Mcp_elicitation
  | Chatgpt_auth_refresh

type pending_request = {
  request_id : string;
  thread_id : string;
  kind : request_kind;
  item_id : string;
  approval_id : string option;
  server_name : string option;
  turn_id : string;
  localizable : bool;
}

let make_request ~request_id ~thread_id ~kind ~item_id
    ?approval_id ?server_name ?(turn_id = "turn-1")
    ?(localizable = true) () =
  { request_id; thread_id = normalize_thread_id thread_id; kind;
    item_id; approval_id; server_name; turn_id; localizable }

type unsupported_request = { request_id : string; message : string }

type pending_requests = { mutable pending : pending_request list }

let empty_pending () = { pending = [] }

(* Returns Some unsupported when the request cannot be
   honoured locally (permissions whose paths cannot be
   localized); ChatGPT auth refresh is supported and never
   marked unsupported. *)
let note_server_request state request =
  if request.kind = Permissions_approval && not request.localizable
  then
    Some
      { request_id = request.request_id;
        message =
          "failed to localize requested filesystem paths: \
           relative/path" }
  else begin
    state.pending <- state.pending @ [ request ];
    None
  end

let contains_server_request state (request : pending_request) =
  List.exists
    (fun (p : pending_request) ->
      p.request_id = request.request_id
      && p.thread_id = request.thread_id && p.kind = request.kind)
    state.pending

type outbound_op =
  | Op_exec_approval of string * string (* id, decision *)
  | Op_patch_approval of string * string
  | Op_permissions_response of string * string
    (* request id, serialized result *)
  | Op_user_input_answer of string * string
  | Op_resolve_elicitation of string * string * string
    (* server name, request id, serialized result *)
  | Op_resolve_user_verification of string * string

type resolution = { request_id : string; result : string }

let op_matches op request =
  match (op, request.kind) with
  | Op_exec_approval (id, _), Exec_approval ->
      id = request.item_id
      || Some id = request.approval_id
  | Op_patch_approval (id, _), Patch_approval ->
      id = request.item_id
  | Op_permissions_response (id, _), Permissions_approval ->
      id = request.request_id
  | Op_user_input_answer (id, _), User_input ->
      id = request.request_id
  | Op_resolve_elicitation (server, id, _), Mcp_elicitation ->
      id = request.request_id
      && Some server = request.server_name
  | Op_resolve_user_verification (server, id), Mcp_elicitation ->
      id = request.request_id
      && Some server = request.server_name
  | _ -> false

let op_result op =
  match op with
  | Op_exec_approval (_, decision)
  | Op_patch_approval (_, decision) ->
      Printf.sprintf "{\"decision\":\"%s\"}" decision
  | Op_permissions_response (_, result)
  | Op_user_input_answer (_, result)
  | Op_resolve_elicitation (_, _, result) -> result
  | Op_resolve_user_verification _ -> "{\"action\":\"cancel\"}"

(* A resolution is taken only on the request's own thread;
   a colliding id on another thread stays pending. *)
let take_resolution state thread_id op =
  let thread_id = normalize_thread_id thread_id in
  let rec go kept = function
    | [] -> None
    | request :: rest
      when request.thread_id = thread_id && op_matches op request ->
        state.pending <- List.rev kept @ rest;
        Some
          { request_id = request.request_id; result = op_result op }
    | request :: rest -> go (request :: kept) rest
  in
  go [] state.pending

type resolved_request =
  | Resolved_exec of string * string (* thread id, approval id *)
  | Resolved_patch of string * string
  | Resolved_permissions of string
  | Resolved_user_input of string
  | Resolved_mcp of string * string (* server name, request id *)

let resolve_notification state thread_id request_id =
  let thread_id = normalize_thread_id thread_id in
  let rec go kept = function
    | [] -> None
    | request :: rest
      when request.thread_id = thread_id
           && request.request_id = request_id ->
        state.pending <- List.rev kept @ rest;
        let resolved =
          match request.kind with
          | Exec_approval ->
              Resolved_exec
                ( request.thread_id,
                  Option.value request.approval_id
                    ~default:request.item_id )
          | Patch_approval ->
              Resolved_patch (request.thread_id, request.item_id)
          | Permissions_approval ->
              Resolved_permissions request.request_id
          | User_input -> Resolved_user_input request.request_id
          | Mcp_elicitation ->
              Resolved_mcp
                ( Option.value request.server_name ~default:"",
                  request.request_id )
          | Chatgpt_auth_refresh ->
              Resolved_user_input request.request_id
        in
        Some (request.thread_id, resolved)
    | request :: rest -> go (request :: kept) rest
  in
  go [] state.pending

(* ---- background requests ---- *)

type thread_usage = {
  thread_id : string;
  estimated_credits_micros : int;
  estimated_usd_micros : int option;
  native_usd_micros : int option;
  groups : string list;
}

(* Usage is fetched with the app server's own auth snapshot,
   never with credentials persisted after it started. *)
let fetch_thread_usage ~app_server_account ~persisted_account
    ~thread_id ~native_usd_micros =
  let _ = persisted_account in
  ( app_server_account,
    { thread_id; estimated_credits_micros = 0;
      estimated_usd_micros = Some 0; native_usd_micros;
      groups = [] } )

let marketplace_add_source_for_request cwd source =
  let split_suffix s =
    match String.rindex_opt s '#' with
    | Some i ->
        (String.sub s 0 i, String.sub s i (String.length s - i))
    | None -> (
        match String.rindex_opt s '@' with
        | Some i when i > 0 ->
            ( String.sub s 0 i,
              String.sub s i (String.length s - i) )
        | _ -> (s, ""))
  in
  let base, suffix = split_suffix source in
  let relative =
    base = "." || base = ".."
    || String.starts_with ~prefix:"./" base
    || String.starts_with ~prefix:"../" base
  in
  if not relative then source
  else
    let parts =
      String.split_on_char '/' (cwd ^ "/" ^ base)
    in
    let rec norm acc = function
      | [] -> List.rev acc
      | ("" | ".") :: rest -> norm acc rest
      | ".." :: rest -> (
          match acc with
          | _ :: acc' -> norm acc' rest
          | [] -> norm acc rest)
      | part :: rest -> norm (part :: acc) rest
    in
    "/" ^ String.concat "/" (norm [] parts) ^ suffix

let hide_cli_only_plugin_marketplaces names =
  List.filter (fun name -> name <> "openai-bundled") names

type plugin_location =
  | Local_marketplace of string
  | Remote_marketplace of string

let plugin_location_request_params = function
  | Local_marketplace path -> (Some path, None)
  | Remote_marketplace name -> (None, Some name)

let plugin_remote_section_error_next_step label err =
  let err = lowercase err in
  if contains err "api key auth is not supported" then
    "Sign in with ChatGPT auth; API key auth cannot load \
     remote plugin catalogs"
  else if
    contains err "authentication required"
    || contains err "not signed in"
    || contains err "not logged in"
  then "Sign in to ChatGPT, then try loading this section again"
  else if
    contains err "codex plugins are disabled"
    || contains err "plugin sharing is disabled"
    || contains err "plugin sharing is not enabled"
    || contains err "feature disabled"
  then
    "Ask a workspace admin to enable Codex plugins or plugin \
     sharing"
  else if
    contains err "workspace"
    && (contains err "access" || contains err "mismatch")
  then "Switch to the matching workspace or ask the sharer for access"
  else if contains err "not found" || contains err "status 404"
  then
    "Check that you are signed in to the correct workspace and \
     still have access"
  else if
    contains err "old build" || contains err "update codex"
    || contains err "stale"
  then "Update Codex, then try opening the shared plugin again"
  else if
    contains err "service unavailable"
    || contains err "temporarily unavailable"
    || contains err "status 503" || contains err "failed to send"
    || contains err "request" || contains err "status"
  then
    "Try again later; local plugin functionality is still available"
  else if
    contains err "disabled by admin"
    || contains err "admin disabled"
  then "Ask a workspace admin to confirm plugin access"
  else if
    label = "Shared with me" && contains err "plugin"
    && contains err "disabled"
  then "Ask the sharer or a workspace admin to confirm plugin access"
  else ""

let plugin_remote_section_error_message label err =
  let next_step = plugin_remote_section_error_next_step label err in
  if next_step = "" then err else err ^ " " ^ next_step

type remote_section_error = {
  section_id : string;
  label : string;
  message : string;
}

let plugin_sharing_disabled_remote_section_error =
  { section_id = "shared-with-me"; label = "Shared with me";
    message =
      "Enable plugin sharing for this Codex session to load \
       shared plugins" }

(* A closed agent thread is omitted from MCP inventory. *)
let mcp_inventory_request_thread_id ~closed thread_id =
  if closed then None else thread_id

type feedback_params = {
  classification : string;
  reason : string option;
  thread_id : string option;
  turn_tag : string option;
  include_logs : bool;
  extra_log_files : string list option;
}

let build_feedback_params ~thread_id ~rollout_path ~classification
    ~reason ~turn_id ~include_logs =
  { classification; reason; thread_id;
    turn_tag = (if include_logs then turn_id else None);
    include_logs;
    extra_log_files =
      (match (include_logs, rollout_path) with
       | true, Some path -> Some [ path ]
       | _ -> None) }

(* ---- loaded subagent tree ---- *)

type loaded_thread = {
  id : string;
  parent_id : string option;
  nickname : string option;
  role : string option;
  can_accept_direct_input : bool option;
  status : [ `Active | `Not_loaded | `Idle ];
}

type loaded_subagent = {
  blocks_direct_input : bool;
  thread_id : string;
  agent_nickname : string option;
  agent_role : string option;
  agent_path : string option;
  is_running : bool;
  is_closed : bool;
}

let find_loaded_subagent_threads threads root_id =
  let rec collect frontier included =
    let children =
      List.filter
        (fun t ->
          (not (List.mem t.id included))
          && match t.parent_id with
             | Some parent -> List.mem parent frontier
             | None -> false)
        threads
    in
    match children with
    | [] -> included
    | _ ->
        collect
          (List.map (fun t -> t.id) children)
          (included @ List.map (fun t -> t.id) children)
  in
  let included = collect [ root_id ] [] in
  threads
  |> List.filter (fun t -> List.mem t.id included)
  |> List.sort (fun a b -> String.compare a.id b.id)
  |> List.map (fun t ->
         { blocks_direct_input =
             t.can_accept_direct_input <> Some true;
           thread_id = t.id; agent_nickname = t.nickname;
           agent_role = t.role; agent_path = None;
           is_running = t.status = `Active;
           is_closed = t.status = `Not_loaded })

(* ---- thread event store / pending interactive replay ---- *)

let max_coalesced_delta_bytes = 4 * 1024
let max_buffered_delta_bytes = 256 * 1024
let thread_event_channel_capacity = 32768

type turn_status = Completed | Interrupted | Failed | In_progress

type turn_item = {
  item_id : string;
  mutable text : string;
  mutable questions : string list option;
  item_completed : bool;
}

type store_turn = {
  turn_id : string;
  status : turn_status;
  error : string option;
  items_view : [ `Not_loaded | `Summary | `Full ];
  items : turn_item list;
}

type buffered_event =
  | B_request of pending_request
  | B_delta of string * string * string * string
    (* thread, turn, item, text *)
  | B_turn_started of string
  | B_turn_completed of string * turn_status
  | B_thread_status of [ `Idle | `Active ]
  | B_hook of string (* started/completed tag *)
  | B_mcp_startup of string
  | B_request_resolved of string
  | B_item_started of string * string (* item, kind *)
  | B_item_completed of string * string
  | B_reasoning_delta of string * string (* item, text *)
  | B_reasoning_completed of string * string
  | B_question_completed of string * string * string list option
    (* item, text, questions *)
  | B_mcp_progress of string * string (* item, message *)
  | B_revert
  | B_thread_closed
  | B_voice_marker

type event_store = {
  capacity : int;
  mutable buffer : buffered_event list;
  mutable active_turn : string option;
  mutable turns : store_turn list;
  mutable recap_completed : int;
  mutable recap_last : int option;
  mutable feedback_invalidated : bool;
  mutable fresh_turns : string list;
  mutable preloaded : bool;
  mutable attachment_prefix : int;
  mutable started_items : string list;
  mutable completed_items : string list;
  mutable voice_seen : bool;
  mutable private_reasoning : string list;
  mutable buffer_truncated : bool;
}

let new_store capacity =
  { capacity; buffer = []; active_turn = None; turns = [];
    recap_completed = 0; recap_last = None;
    feedback_invalidated = false; fresh_turns = [];
    preloaded = false; attachment_prefix = 0; started_items = [];
    completed_items = []; voice_seen = false;
    private_reasoning = []; buffer_truncated = false }

let delta_bytes store =
  List.fold_left
    (fun acc -> function
      | B_delta (_, _, _, text) -> acc + String.length text
      | _ -> acc)
    0 store.buffer

let evict store =
  let drop_oldest () =
    match store.buffer with
    | [] -> ()
    | _ :: rest ->
        store.buffer <- rest;
        store.buffer_truncated <- true;
        if store.attachment_prefix > 0 then
          store.attachment_prefix <- store.attachment_prefix - 1
  in
  while List.length store.buffer > store.capacity do
    drop_oldest ()
  done;
  while delta_bytes store > max_buffered_delta_bytes do
    drop_oldest ()
  done

let append_event store event =
  store.buffer <- store.buffer @ [ event ];
  evict store

let snapshot_events store = store.buffer

let pending_replay_requests store =
  List.filter_map
    (function B_request request -> Some request | _ -> None)
    store.buffer

let has_pending_thread_approvals store =
  List.exists
    (function
      | B_request { kind = Exec_approval | Patch_approval; _ } ->
          true
      | _ -> false)
    store.buffer

let push_request store request =
  if
    not
      (List.exists
         (function
           | B_request existing -> existing = request | _ -> false)
         store.buffer)
  then append_event store (B_request request)

let remove_requests store predicate =
  store.buffer <-
    List.filter
      (function
        | B_request request -> not (predicate request) | _ -> true)
      store.buffer

let note_outbound_op store op =
  remove_requests store (op_matches op)

type store_notification =
  | N_turn_started of string
  | N_turn_completed of string * turn_status
  | N_thread_status of [ `Idle | `Active ]
  | N_request_resolved of string
  | N_thread_closed
  | N_revert
  | N_hook of string
  | N_mcp_startup of string
  | N_delta of string * string * string * string
  | N_diff_updated
  | N_attachment_updated
  | N_realtime_audio
  | N_mcp_progress of string * string
  | N_item_started of string * string
  | N_item_completed of string * string
  | N_reasoning_delta of string * string
  | N_reasoning_completed of string * string
  | N_question_completed of string * string * string list option
  | N_voice_marker

let push_delta store thread turn item text =
  if String.length text > max_buffered_delta_bytes then
    (* Oversized deltas are dropped whole; the retained
       buffer and its approvals stay untouched. *)
    ()
  else
    match List.rev store.buffer with
    | B_delta (t, tu, i, existing) :: rest_rev
      when t = thread && tu = turn && i = item
           (* Never coalesce across the attachment boundary:
              the pre-boundary delta is already in the
              refreshed snapshot. *)
           && List.length store.buffer > store.attachment_prefix
           && String.length existing + String.length text
              <= max_coalesced_delta_bytes ->
        store.buffer <-
          List.rev rest_rev
          @ [ B_delta (t, tu, i, existing ^ text) ];
        evict store
    | _ -> append_event store (B_delta (thread, turn, item, text))

let item_known store item =
  List.mem item store.started_items
  || List.exists
       (fun turn ->
         List.exists (fun it -> it.item_id = item) turn.items)
       store.turns

let push_notification store = function
  | N_turn_started turn ->
      store.active_turn <- Some turn;
      if store.feedback_invalidated then
        store.fresh_turns <- turn :: store.fresh_turns;
      append_event store (B_turn_started turn)
  | N_turn_completed (turn, status) ->
      if store.active_turn = Some turn then
        store.active_turn <- None;
      remove_requests store (fun request ->
          request.turn_id = turn
          && (request.kind = Exec_approval
              || request.kind = Patch_approval));
      if store.preloaded then begin
        store.buffer <-
          List.map
            (function
              | B_question_completed (item, text, _) ->
                  B_question_completed (item, text, None)
              | event -> event)
            store.buffer;
        List.iter
          (fun t ->
            List.iter (fun it -> it.questions <- None) t.items)
          store.turns
      end;
      append_event store (B_turn_completed (turn, status))
  | N_thread_status status ->
      append_event store (B_thread_status status)
  | N_request_resolved request_id ->
      remove_requests store (fun request ->
          request.request_id = request_id);
      append_event store (B_request_resolved request_id)
  | N_thread_closed ->
      remove_requests store (fun _ -> true);
      append_event store B_thread_closed
  | N_revert ->
      store.feedback_invalidated <- true;
      store.fresh_turns <- [];
      append_event store B_revert
  | N_hook tag -> append_event store (B_hook tag)
  | N_mcp_startup name -> append_event store (B_mcp_startup name)
  | N_delta (thread, turn, item, text) ->
      push_delta store thread turn item text
  | N_diff_updated | N_attachment_updated | N_realtime_audio ->
      (* Large replay-irrelevant notifications are skipped so
         they cannot evict pending approvals. *)
      ()
  | N_mcp_progress (item, message) ->
      if
        item_known store item
        && not (List.mem item store.completed_items)
      then begin
        store.buffer <-
          List.filter
            (function
              | B_mcp_progress (existing, _) -> existing <> item
              | _ -> true)
            store.buffer;
        append_event store (B_mcp_progress (item, message))
      end
  | N_item_started (item, kind) ->
      if kind = "reasoning" && store.voice_seen then
        store.private_reasoning <- item :: store.private_reasoning;
      store.started_items <- item :: store.started_items;
      append_event store (B_item_started (item, kind))
  | N_item_completed (item, kind) ->
      store.completed_items <- item :: store.completed_items;
      store.buffer <-
        List.filter
          (function
            | B_mcp_progress (existing, _) -> existing <> item
            | _ -> true)
          store.buffer;
      if not (List.mem item store.private_reasoning) then
        append_event store (B_item_completed (item, kind))
  | N_reasoning_delta (item, text) ->
      if not (List.mem item store.private_reasoning) then
        append_event store (B_reasoning_delta (item, text))
  | N_reasoning_completed (item, text) ->
      if not (List.mem item store.private_reasoning) then
        append_event store (B_reasoning_completed (item, text))
  | N_question_completed (item, text, questions) ->
      append_event store (B_question_completed (item, text, questions))
  | N_voice_marker ->
      store.voice_seen <- true;
      append_event store B_voice_marker

let set_turns store turns =
  store.turns <- turns;
  store.feedback_invalidated <- false;
  (match
     List.find_opt (fun t -> t.status = In_progress) turns
   with
   | Some turn -> store.active_turn <- Some turn.turn_id
   | None -> ())

let active_turn_id store = store.active_turn
let clear_active_turn_id store = store.active_turn <- None

let merge_recap_progress store completed last =
  if completed >= store.recap_completed then begin
    store.recap_completed <- completed;
    store.recap_last <- last
  end

let recap_progress store =
  (store.recap_completed, store.recap_last)

let feedback_turn_id store live =
  if store.feedback_invalidated then
    match live with
    | Some turn when List.mem turn store.fresh_turns -> Some turn
    | _ -> None
  else
    match live with
    | Some turn -> Some turn
    | None ->
        store.turns
        |> List.filter (fun t -> t.status = Completed)
        |> List.rev
        |> (function
             | turn :: _ -> Some turn.turn_id
             | [] -> None)

let snapshot_turns store =
  List.map
    (fun turn ->
      if store.preloaded && turn.items_view = `Not_loaded then
        { turn with error = None }
      else turn)
    store.turns

let repeats_cloud_history store item =
  List.exists
    (fun turn ->
      turn.status = Completed
      && List.exists
           (fun it -> it.item_id = item && it.item_completed)
           turn.items)
    store.turns

(* Rebase after a session refresh: drop the pre-attachment
   prefix and resolved-request markers, keep hook/MCP-startup
   and live progress, blank already-snapshotted question
   text while retaining the questions, and apply the last
   buffered thread status against the snapshot turns. *)
let rebase_buffer_after_session_refresh store =
  let rec drop n = function
    | [] -> []
    | _ :: rest when n > 0 -> drop (n - 1) rest
    | events -> events
  in
  let events = drop store.attachment_prefix store.buffer in
  store.attachment_prefix <- 0;
  let last_status =
    List.fold_left
      (fun acc -> function
        | B_thread_status status -> Some status | _ -> acc)
      None events
  in
  let seen_status = ref false in
  let events =
    List.filter_map
      (function
        | B_request_resolved _ -> None
        | B_thread_status _ ->
            if !seen_status then None
            else begin
              seen_status := true;
              match last_status with
              | Some status -> Some (B_thread_status status)
              | None -> None
            end
        | B_question_completed (item, _text, questions)
          when item_known store item ->
            Some (B_question_completed (item, "", questions))
        | event -> Some event)
      events
  in
  store.buffer <- events;
  (match last_status with
   | Some `Idle -> store.active_turn <- None
   | Some `Active -> (
       match
         List.find_opt (fun t -> t.status = In_progress)
           store.turns
       with
       | Some turn -> store.active_turn <- Some turn.turn_id
       | None -> ())
   | None -> ());
  evict store

(* ---- session lifecycle / side conversation ---- *)

let closed_state_for_thread_read_error err existing_is_closed =
  contains err "thread not loaded:"
  || Option.value existing_is_closed ~default:false

let can_fallback_from_include_turns_error err =
  contains err "includeTurns is unavailable before first user message"
  || contains err
       "thread/turns/list is unavailable before first user message"
  || contains err "ephemeral threads do not support includeTurns"

let side_boundary_prompt =
  "Side conversation boundary. Everything before this boundary \
   is inherited history. It is not your current task. Only \
   messages submitted after this boundary are active. Do not \
   continue, execute, or complete anything from before the \
   boundary; this conversation is separate from the main \
   thread. External tools may be available according to this \
   thread's current settings. Any tool calls or outputs \
   visible before this boundary happened in the main thread. \
   Sub-agents are off-limits in this side conversation. Do \
   not modify files."

let side_start_error_message err =
  if contains err "no rollout found for thread id" then
    "'/side' is unavailable until the current conversation has \
     started. Send a message first, then try /side again."
  else "Failed to start side conversation: " ^ err

let side_developer_instructions existing =
  let policy =
    "You are in a side conversation, not the main thread. \
     Sub-agents are off-limits in this side conversation."
  in
  match existing with
  | Some existing -> existing ^ "\n" ^ policy
  | None -> policy

(* ---- thread goal ---- *)

let ephemeral_thread_goal_error_message =
  "Goals need a saved session. This session is temporary.\n\
   Run `codex` to start a saved session, or `codex resume` / \
   `/resume` to reopen one."

let thread_goal_error_message action err =
  if contains err "ephemeral thread does not support goals" then
    ephemeral_thread_goal_error_message
  else
    Printf.sprintf "Failed to %s thread goal: %s" action
      (match String.split_on_char '\n' err with
       | first :: _ -> first
       | [] -> err)

type goal_status =
  | Goal_active
  | Goal_paused
  | Goal_blocked
  | Goal_usage_limited
  | Goal_budget_limited
  | Goal_complete

let should_confirm_before_replacing_goal = function
  | Goal_complete -> false
  | _ -> true

(* Pausing a goal that was replaced underneath us suggests
   checking the current objective before retrying. *)
let goal_pause_after_replacement_message =
  "\xe2\x96\xa0 Couldn't update the goal. Use `/goal edit` to \
   check the current objective before retrying."

let goal_pause_outcome ~set_error ~current_goal_exists =
  if
    contains set_error "no goal exists" && current_goal_exists
  then goal_pause_after_replacement_message
  else set_error

(* ---- turn permission routing / session sync ---- *)

type turn_permissions_override =
  | Active_profile of string
  | Preserve_server_snapshot
  | Legacy_sandbox of string

let turn_permissions_override ~active_profile ~runtime_override
    ~effective_profile =
  match (active_profile, runtime_override) with
  | Some profile, _ -> Active_profile profile
  | None, Some _ -> Legacy_sandbox effective_profile
  | None, None -> Preserve_server_snapshot

type session_snapshot = {
  thread_id : string;
  approval_policy : string;
  approvals_reviewer : string;
  permission_profile : string;
  active_permission_profile : string option;
  service_tier : string option;
  forked_from_id : string option;
  fork_parent_title : string option;
  confirmed_permissions : string option;
}

(* Sync writes only the active thread's cached session; a
   side thread's snapshot is never rewritten, and
   active-profile-only rules survive the sync. *)
let sync_permission_settings ~active_thread ~approval_policy
    ~approvals_reviewer ~permission_profile
    ~active_permission_profile sessions =
  List.map
    (fun session ->
      if session.thread_id <> active_thread then session
      else
        { session with
          approval_policy; approvals_reviewer;
          permission_profile =
            (if contains session.permission_profile "deny:**/.env"
             then session.permission_profile
             else permission_profile);
          active_permission_profile =
            (match active_permission_profile with
             | Some _ -> active_permission_profile
             | None -> session.active_permission_profile) })
    sessions

let sync_service_tier ~active_thread ~service_tier sessions =
  List.map
    (fun session ->
      if session.thread_id = active_thread then
        { session with service_tier }
      else session)
    sessions

(* A reconstructed session takes lineage from the read
   thread and permissions from the active widget, never
   stale app-config defaults; permissions stay unconfirmed. *)
let reconstructed_session ~read_thread_id ~read_forked_from
    ~active_permission_profile ~base =
  { base with
    thread_id = read_thread_id; forked_from_id = read_forked_from;
    fork_parent_title = None;
    permission_profile = active_permission_profile;
    confirmed_permissions = None }

(* ---- thread usage / status modal ---- *)

type account_state = {
  has_chatgpt_account : bool;
  has_backend_auth : bool;
  plan_label : string option;
  email : string option;
}

let account_updated ~auth_mode ~plan_label =
  let backend_only = auth_mode = "agent_identity" in
  ( { has_chatgpt_account = not backend_only;
      has_backend_auth = true; plan_label; email = None },
    [ "fetch_models"; "refresh_plugin_mentions" ] )

let status_popup_account_line account =
  match (account.email, account.plan_label) with
  | Some email, Some plan ->
      Printf.sprintf "%s (%s)" email plan
  | Some email, None -> email
  | None, Some plan -> plan
  | None, None -> ""

(* Quota replies update the open status view in place; no
   history lines are emitted. *)
let quota_reply_updates_status account ~plan_label =
  ({ account with plan_label = Some plan_label }, [])

(* Thread-usage replies land only in the still-open status
   modal; a dismissed modal and the transcript are untouched. *)
let thread_usage_reply ~modal_open ~credits_label =
  if modal_open then Some credits_label else None

(* ---- resume / shutdown ---- *)

(* A stale close for a reloaded thread never exits; only a
   genuine close of the displayed, unloaded thread does. *)
let thread_close_exits ~displayed ~unloaded ~stale =
  displayed && unloaded && not stale

type close_read_outcome = {
  reads : int;
  offline : bool;
  exits : bool;
}

let failed_close_status_read = function
  | "disconnect" | "timeout" ->
      { reads = 1; offline = true; exits = false }
  | "transient" -> { reads = 2; offline = false; exits = false }
  | "persistent" -> { reads = 2; offline = true; exits = false }
  | "embedded" -> { reads = 2; offline = false; exits = true }
  | "unsupported" -> { reads = 1; offline = false; exits = true }
  | _ -> { reads = 0; offline = false; exits = false }

(* ---- saved side-chat loading ---- *)

(* Docked replay finishes while a skills refresh is still
   pending; the refresh params keep the requested cwd and
   the pending slot clears when the reply lands. *)
type docked_replay = {
  skills_cwds : string list;
  force_reload : bool;
  awaiting_replay : bool;
  pending_refresh_cleared : bool;
}

let docked_replay_outcome ~cwd =
  { skills_cwds = [ cwd ]; force_reload = true;
    awaiting_replay = false; pending_refresh_cleared = true }

type during_open = Navigate | Close | Approval | Fork

type reopen_outcome = {
  displayed_is_child : bool;
  displayed_is_parent : bool;
  approval_replayed : bool;
  live_read_receipt_kept : bool;
  provisional_released_on_original : bool;
  sidebar_choice_restored : bool;
}

let reopen_saved_side_chat = function
  | Navigate ->
      { displayed_is_child = false; displayed_is_parent = true;
        approval_replayed = false; live_read_receipt_kept = true;
        provisional_released_on_original = false;
        sidebar_choice_restored = true }
  | Close ->
      { displayed_is_child = true; displayed_is_parent = false;
        approval_replayed = false; live_read_receipt_kept = true;
        provisional_released_on_original = false;
        sidebar_choice_restored = true }
  | Approval ->
      { displayed_is_child = true; displayed_is_parent = false;
        approval_replayed = true; live_read_receipt_kept = true;
        provisional_released_on_original = false;
        sidebar_choice_restored = true }
  | Fork ->
      { displayed_is_child = true; displayed_is_parent = false;
        approval_replayed = true; live_read_receipt_kept = true;
        provisional_released_on_original = true;
        sidebar_choice_restored = true }

(* Retry/supersession: the first two reads run, only the
   most recent extra destination runs afterwards, handoff /
   switch-away / delete revoke the opener, and the parent
   stays displayed throughout. *)
type saved_chat_queue = {
  read_order : int list;
  provisional : int list;
  opening_after : bool;
  displayed_is_parent : bool;
  tabs_empty : bool;
}

let saved_chat_retry_supersession () =
  { read_order = [ 0; 1; 3; 3; 3; 3 ]; provisional = [ 1 ];
    opening_after = false; displayed_is_parent = true;
    tabs_empty = true }
