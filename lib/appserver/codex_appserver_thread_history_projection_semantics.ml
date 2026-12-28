(* Completeness deepening round 15 (overall round 14, appserver
   line): behavioral 1:1 transcription of the thread-history
   projection surface.  The two backend/long-tail-note Partial
   modules flipped here are protocol/thread_history_projection
   and protocol/turn_items_view; the precision rules below also
   deepen the already-transcribed protocol/thread_history,
   live_thread_projection, item_builders, common (client-response
   JSON-RPC parts) and schema_fixtures modules
   (openai/codex 52baeae).  Event dispatch, turn targeting,
   late-completion assignment, rollback, legacy reconstruction
   admission, stateless rollout projection, summary-view item
   selection, live replay retention/eviction, item-builder path
   presentation and schema canonicalization are transcribed as
   pure decisions; rollout storage, the live notification stream
   and schema generation backends stay in COVERAGE.md.  Overlap
   registered only: ococ lib/json.ml shapes overlap in JSON
   framing; no ococ code linked or copied. *)

module J = Codex_json

let transcribed_modules =
  [
    ("app-server-protocol/src/protocol/thread_history_projection.rs", 108);
    ("app-server-protocol/src/protocol/turn_items_view.rs", 93);
  ]

let precision_modules =
  [
    ("app-server-protocol/src/protocol/thread_history.rs", 1974);
    ("app-server-protocol/src/protocol/live_thread_projection.rs", 455);
    ("app-server-protocol/src/protocol/item_builders.rs", 471);
    ("app-server-protocol/src/schema_fixtures.rs", 467);
  ]

let starts_with prefix s =
  let n = String.length prefix in
  String.length s >= n && String.sub s 0 n = prefix

let ends_with suffix s =
  let n = String.length suffix in
  String.length s >= n
  && String.sub s (String.length s - n) n = suffix

let contains needle s =
  let n = String.length needle and m = String.length s in
  let rec go i =
    i + n <= m && (String.sub s i n = needle || go (i + 1))
  in
  n = 0 || go 0

let trim s =
  let is_space = function ' ' | '\t' | '\n' | '\r' -> true | _ -> false in
  let len = String.length s in
  let rec first i = if i < len && is_space s.[i] then first (i + 1) else i in
  let rec last i =
    if i > 0 && is_space s.[i - 1] then last (i - 1) else i
  in
  let a = first 0 and b = last len in
  if b <= a then "" else String.sub s a (b - a)

(* ---------- thread_history.rs event dispatch ---------- *)

(* Every EventMsg variant the builder handles; anything else
   (hook lifecycle, token counts, unknown future events) is a
   no-op and never creates a turn. *)
let history_handled_events =
  [
    "userMessage"; "agentMessage"; "agentReasoning";
    "agentReasoningRawContent"; "webSearchBegin"; "webSearchEnd";
    "execCommandBegin"; "execCommandEnd"; "guardianAssessment";
    "applyPatchApprovalRequest"; "patchApplyBegin"; "patchApplyEnd";
    "dynamicToolCallRequest"; "dynamicToolCallResponse";
    "mcpToolCallBegin"; "mcpToolCallEnd"; "viewImageToolCall";
    "imageGenerationBegin"; "imageGenerationEnd";
    "collabAgentSpawnBegin"; "collabAgentSpawnEnd";
    "collabAgentInteractionBegin"; "collabAgentInteractionEnd";
    "subAgentActivity"; "collabWaitingBegin"; "collabWaitingEnd";
    "collabCloseBegin"; "collabCloseEnd"; "collabResumeBegin";
    "collabResumeEnd"; "contextCompacted"; "enteredReviewMode";
    "exitedReviewMode"; "itemStarted"; "itemCompleted"; "error";
    "threadRolledBack"; "turnAborted"; "turnStarted"; "turnComplete";
  ]

let history_event_handled event = List.mem event history_handled_events

(* Rollout items: only event messages, compaction markers and
   response items reach the builder; context/token/world-state/
   realtime/session-meta records are ignored. *)
let rollout_item_dispatch = function
  | "eventMsg" -> `Event
  | "compacted" -> `Compaction_marker
  | "responseItem" -> `Response_item
  | _ -> `Ignored

(* A response item rebuilds only a user-role hook prompt; plain
   user response items in rollout replay are ignored. *)
let response_item_rebuilds ~role ~is_hook_prompt =
  role = "user" && is_hook_prompt

(* User messages stay in explicitly opened turns; in an implicit
   turn they close it and open a fresh one, except a
   compaction-only implicit turn which absorbs the message. *)
let user_message_closes_current ~opened_explicitly ~saw_compaction
    ~items_empty =
  (not opened_explicitly) && not (saw_compaction && items_empty)

let agent_message_recorded ~message = message <> ""
let reasoning_recorded ~text = text <> ""

(* Reasoning appends to the trailing reasoning item (summary for
   AgentReasoning, content for raw content); any interleaving
   item splits it into a new reasoning item. *)
let reasoning_append_target ~last_item_kind =
  if last_item_kind = Some "reasoning" then `Append_last
  else `New_item

(* Canonical item lifecycle: only these payload kinds upsert
   from ItemStarted/ItemCompleted (plan only when non-empty,
   image view only with an environment); user/agent/reasoning/
   web-search/image-generation/mcp/compaction lifecycle events
   are ignored because legacy events rebuild them. *)
let materialized_lifecycle_upserts ~kind ~plan_text_empty
    ~has_environment =
  match kind with
  | "plan" -> not plan_text_empty
  | "hookPrompt" | "functionCallOutput" | "fileChange"
  | "commandExecution" | "dynamicToolCall" | "collabAgentToolCall"
  | "subAgentActivity" | "extension" | "enteredReviewMode"
  | "exitedReviewMode" -> true
  | "imageView" -> has_environment
  | _ -> false

(* Synthetic-ID legacy copies cannot carry canonical lifecycle
   timestamps: a matching ID string alone does not attribute
   started/completed times to them. *)
let has_idless_legacy_copy = function
  | "userMessage" | "agentMessage" | "reasoning"
  | "contextCompaction" -> true
  | _ -> false

let record_item_times_admitted ~kind ~turn_known =
  (not (has_idless_legacy_copy kind)) && turn_known

(* Zero completed_at_ms is untimed, never the epoch. *)
let canonical_completed_at_ms = function 0 -> None | n -> Some n

(* Guardian assessments synthesize a command item except when
   approved (no item) or the action is not command/execve;
   denied/aborted decline, timeout fails. *)
let guardian_history_status = function
  | "inProgress" -> Some "inProgress"
  | "denied" | "aborted" -> Some "declined"
  | "timedOut" -> Some "failed"
  | _ -> None

let dynamic_tool_status ~success =
  if success then "completed" else "failed"

let mcp_tool_status ~success =
  if success then "completed" else "failed"

(* Collab spawn completes only with a receiver and a
   non-error status; interaction/close/resume complete unless
   errored/not-found; wait fails if any waited agent errored. *)
let collab_spawn_status ~agent_status ~has_receiver =
  match agent_status with
  | "errored" | "notFound" -> "failed"
  | _ -> if has_receiver then "completed" else "failed"

let collab_end_status = function
  | "errored" | "notFound" -> "failed"
  | _ -> "completed"

let collab_wait_status agent_statuses =
  if
    List.exists
      (fun s -> s = "errored" || s = "notFound")
      agent_statuses
  then "failed"
  else "completed"

(* A terminal wait item is never overwritten by a late duplicate
   wait-end (legacy wait end preserves the canonical failure). *)
let collab_wait_end_ignored ~existing_tool ~existing_status =
  existing_tool = Some "wait"
  && (existing_status = Some "completed"
     || existing_status = Some "failed")

(* Wait receiver IDs are sorted for a stable snapshot. *)
let collab_wait_receivers ids = List.sort String.compare ids

let review_entered_text = function
  | Some hint -> hint
  | None -> "Review requested."

let review_fallback_message = "Reviewer failed to output a response."

let review_exited_text = function
  | Some text -> text
  | None -> review_fallback_message

(* Review items with an explicit unknown turn id open that turn
   (finishing the current one) so persisted IDs replay even
   without a turn-started event; without an id they land in the
   current turn. *)
let review_upsert_target ~turn_id ~current_matches ~known_turn =
  match turn_id with
  | None -> `Current
  | Some _ when current_matches || known_turn -> `Named
  | Some _ -> `Open_named

(* Errors that do not affect turn status never fail or create a
   turn; affecting errors fail only the current turn. *)
let error_fails_current ~affects_turn_status ~has_current =
  affects_turn_status && has_current

(* Abort targeting: exact current, then exact finished, then
   fallback only when the abort or the active turn lacks an
   explicit ID -- a late abort for another turn never
   interrupts the active turn. *)
type turn_target = Target_current | Target_finished | Target_none

let abort_target ~abort_turn_id ~current_id ~current_generated
    ~finished_ids =
  match abort_turn_id with
  | Some id when current_id = Some id -> Target_current
  | Some id when List.mem id finished_ids -> Target_finished
  | _ ->
      if
        current_id <> None
        && (abort_turn_id = None || current_generated)
      then Target_current
      else Target_none

(* Completion targeting: exact current closes it, exact finished
   updates it in place (late completion never closes the active
   turn), otherwise the active turn absorbs the completion. *)
let complete_target ~complete_turn_id ~current_id ~finished_ids =
  if current_id = Some complete_turn_id then Target_current
  else if List.mem complete_turn_id finished_ids then Target_finished
  else if current_id <> None then Target_current
  else Target_none

(* Embedded error fails the turn; without one, only
   completed/in-progress turns become completed -- a failed or
   interrupted status is preserved. *)
let completed_turn_status ~has_error ~status =
  if has_error then "failed"
  else if status = "completed" || status = "inProgress" then
    "completed"
  else status

(* Rollback finishes the current turn first, drops the last n
   turns (all when n exceeds history, none for zero), reports
   removed IDs in history order, and reseeds the synthetic item
   counter to remaining items + 1. *)
let rollback_removed_ids ~turn_ids ~num_turns =
  let total = List.length turn_ids in
  if num_turns >= total then turn_ids
  else if num_turns <= 0 then []
  else
    List.filteri (fun i _ -> i >= total - num_turns) turn_ids

let rollback_next_item_index ~remaining_item_count =
  remaining_item_count + 1

(* A finished turn is kept when it has items, was opened
   explicitly, or saw compaction (compaction-only turns are
   preserved); empty implicit turns drop. *)
let finish_keeps_turn ~items_empty ~opened_explicitly ~saw_compaction =
  (not items_empty) || opened_explicitly || saw_compaction

(* Generated turn IDs: UUIDv7 before any rollout index exists,
   otherwise rollout-<index> so replay is deterministic. *)
let generated_turn_id ~next_rollout_index ~current_rollout_index =
  if next_rollout_index = 0 then `Uuid_v7
  else `Rollout_index current_rollout_index

(* Turn-scoped items for an unknown turn id are dropped, never
   redirected into the current turn; unscoped items ensure a
   current turn.  This is what assigns late exec/mcp
   completions to their original turn. *)
let upsert_target ~turn_id ~known_turn =
  match turn_id with
  | None -> `Current
  | Some _ -> if known_turn then `Named else `Dropped

let scoped_turn_id = function "" -> None | id -> Some id

(* Active-turn metadata snapshot tracks the lifecycle: present
   only while a turn is current, explicit-id queries exclude
   generated IDs. *)
let active_turn_id_if_explicit ~current_id ~generated =
  if generated then None else current_id

(* ---------- legacy user-input reconstruction ---------- *)

(* Text is included when there are text elements (even on a
   blank message, preserving them) or non-blank text. *)
let user_text_included ~message ~has_text_elements =
  has_text_elements || trim message <> ""

(* Complete image order interleaves inline/file images in the
   recorded order; incomplete order falls back to legacy order:
   all inline images, then all file images.  Local images
   always follow. *)
type image_source = Inline_image of int | File_image of int

let user_image_order ~complete_order ~order ~inline_count ~file_count =
  if complete_order then
    let inline_seen = ref 0 and file_seen = ref 0 in
    List.filter_map
      (function
        | `Inline ->
            let i = !inline_seen in
            incr inline_seen;
            if i < inline_count then Some (Inline_image i) else None
        | `File ->
            let i = !file_seen in
            incr file_seen;
            if i < file_count then Some (File_image i) else None)
      order
  else
    List.init inline_count (fun i -> Inline_image i)
    @ List.init file_count (fun i -> File_image i)

(* Audio mirrors images under a complete order; otherwise file
   references win over inline audio when both are present, and
   local audio always follows. *)
let user_audio_source ~complete_order ~has_references ~has_inline =
  if complete_order then `Ordered
  else if has_references then `References
  else if has_inline then `Inline
  else `None

(* Dynamic-tool content items keep their kind verbatim. *)
let dynamic_content_kind = function
  | "inputText" -> Some "inputText"
  | "inputImage" -> Some "inputImage"
  | "inputAudio" -> Some "inputAudio"
  | _ -> None

(* ---------- thread_history_projection.rs (stateless) ---------- *)

(* One durable rollout line projects without earlier state:
   turn started/complete/aborted (identified only) become turn
   metadata, canonical item-completed becomes an item change,
   every other record -- including legacy abort without a turn
   id and context-only records -- projects to an empty change
   set.  Callers replay suffixes in ordinal order. *)
type projection_change =
  | Project_turn of string (* status *)
  | Project_item
  | Project_empty

let project_rollout_line ~item_kind ~event_kind ~has_error
    ~has_turn_id =
  match (item_kind, event_kind) with
  | "eventMsg", "turnStarted" -> Project_turn "inProgress"
  | "eventMsg", "turnComplete" ->
      Project_turn (if has_error then "failed" else "completed")
  | "eventMsg", "turnAborted" ->
      if has_turn_id then Project_turn "interrupted"
      else Project_empty
  | "eventMsg", "itemCompleted" -> Project_item
  | _ -> Project_empty

let projection_ignored_kinds =
  [
    "dynamicToolsUpdated"; "sessionMeta"; "responseItem";
    "interAgentCommunication"; "interAgentCommunicationMetadata";
    "compacted"; "turnContext"; "tokenUsageRecord"; "worldState";
    "realtimeItem"; "retainedContext"; "securityRiskScore";
  ]

(* Projected metadata carries root/client turn ids and the
   event timestamps verbatim; started turns have no completion
   fields.  A foreign saved image keeps its location because
   the canonical item payload is carried through unchanged. *)
let projected_turn_fields =
  [
    "turnId"; "rootTurnId"; "clientTurnId"; "status"; "error";
    "startedAt"; "completedAt"; "durationMs";
  ]

(* ---------- turn_items_view.rs ---------- *)

type summary_item = {
  summary_id : string;
  summary_kind : string;
  summary_delivered_prompt : bool;
}

(* NotLoaded copies nothing, Full copies everything, Summary
   keeps the opening prompt (first non-compaction item when it
   is a delivered prompt, else the first user message) plus the
   final agent message, deduplicated by id. *)
let project_summary_items view items =
  match view with
  | `Not_loaded -> []
  | `Full -> items
  | `Summary ->
      let opening =
        match
          List.find_opt
            (fun i -> i.summary_kind <> "contextCompaction")
            items
        with
        | Some first when first.summary_delivered_prompt -> Some first
        | _ ->
            List.find_opt
              (fun i -> i.summary_kind = "userMessage")
              items
      in
      let final_agent =
        List.find_opt
          (fun i -> i.summary_kind = "agentMessage")
          (List.rev items)
      in
      (match (opening, final_agent) with
      | Some prompt, Some agent
        when prompt.summary_id <> agent.summary_id ->
          [ prompt; agent ]
      | Some prompt, _ -> [ prompt ]
      | None, Some agent -> [ agent ]
      | None, None -> [])

let has_field open_tag close_tag text =
  match String.index_opt text open_tag.[0] with
  | _ -> contains open_tag text && contains close_tag text

(* Delivered-prompt detection: only non-steer function-call
   output with text; an explicit prompt kind needs nonblank
   text; legacy envelopes are recognized per namespace/name
   with their exact wrappers. *)
let is_delivered_prompt ~kind_is_prompt ~has_kind ~namespace ~name
    ~text ~is_steer =
  if is_steer then false
  else if has_kind then kind_is_prompt && trim text <> ""
  else
    match (namespace, name) with
    | ( Some ("codex_app" | "codex_tui"),
        ("create_thread" | "send_message_to_thread") )
    | Some "codex_app", "handoff_thread"
    | Some "cloud_threads", "send_message" ->
        let text = trim text in
        starts_with "<codex_delegation>" text
        && has_field "<source_thread_id>" "</source_thread_id>" text
        && has_field "<input>" "</input>" text
        && ends_with "</codex_delegation>" text
    | Some "agent", "automation_run" -> trim text <> ""
    | Some "codex_app", "automation_update" ->
        let trimmed = trim text in
        (starts_with "Automation: " text
        && contains "\nAutomation ID: " text)
        || (starts_with "<heartbeat>" trimmed
           && has_field "<current_time_iso>" "</current_time_iso>"
                trimmed
           && has_field "<instructions>" "</instructions>" trimmed
           && ends_with "</heartbeat>" trimmed)
    | _ -> false

(* ---------- live_thread_projection.rs ---------- *)

let command_output_char_limit = 20_000
let truncated_output_prefix = "[output truncated]\n"
let indexed_text_index_limit = 1024

(* Retention: all-items keeps completed items (optionally only
   the latest completed agent message text), in-progress-only
   forgets each item on completion and forces NotLoaded
   snapshots.  Setting agent-message retention is a no-op for
   in-progress-only projections. *)
let live_snapshot_view ~in_progress_only ~requested =
  if in_progress_only then `Not_loaded else requested

let live_retention_settable ~in_progress_only = not in_progress_only

(* Observe: turn started replaces the current turn, turn
   completed resets only on an event-id match, item lifecycle
   upserts only for the current event turn, deltas mutate the
   matching item kind, a non-retry error fails the matching
   turn; everything else is ignored.  Replay covers only the
   current turn, best effort. *)
let live_observe_effect = function
  | "turnStarted" -> `Start_turn
  | "turnCompleted" -> `Reset_if_matching
  | "itemStarted" -> `Upsert_open
  | "itemCompleted" -> `Upsert_completed
  | "agentMessageDelta" | "planDelta" | "reasoningSummaryTextDelta"
  | "reasoningSummaryPartAdded" | "reasoningTextDelta"
  | "commandExecutionOutputDelta" | "fileChangePatchUpdated" ->
      `Mutate_item
  | "error" -> `Fail_if_not_retrying
  | _ -> `Ignored

let live_error_fails ~will_retry ~turn_matches =
  (not will_retry) && turn_matches

(* In-progress replay: items with a start time and no
   completion, in item order, under the event turn id (a
   delegate's announced id stays in snapshots). *)
let live_replay_includes ~started_at_ms ~completed_at_ms =
  started_at_ms <> None && completed_at_ms = None

(* Keep-latest-text eviction: a newly completed agent message
   evicts the previous evictable one's text/UI program (only
   when it had either) and records its id; a correction of an
   already-completed message is never evicted and clears its
   own evictable slot; any upsert un-records the id. *)
let live_eviction ~corrected ~previous_has_text_or_ui =
  if corrected then `Keep_corrected
  else if previous_has_text_or_ui then `Evict_previous
  else `Track_only

(* Indexed reasoning text: negative or >=1024 indices are
   dropped (a malformed index must not allocate), otherwise
   parts resize with empties up to the index. *)
let append_indexed_text parts index delta =
  if index < 0 || index >= indexed_text_index_limit then parts
  else
    let parts =
      if List.length parts <= index then
        parts
        @ List.init (index + 1 - List.length parts) (fun _ -> "")
      else parts
    in
    List.mapi
      (fun i part -> if i = index then part ^ delta else part)
      parts

(* Command output keeps the latest 20,000 characters behind
   the truncation prefix; the prefix itself is not counted
   against the limit and is never duplicated. *)
let utf8_char_offsets s =
  let len = String.length s in
  let rec go i acc =
    if i >= len then List.rev acc
    else
      let width =
        let c = Char.code s.[i] in
        if c < 0x80 then 1
        else if c < 0xe0 then 2
        else if c < 0xf0 then 3
        else 4
      in
      go (min len (i + width)) (i :: acc)
  in
  go 0 []

let last_chars limit s =
  let offsets = utf8_char_offsets s in
  let count = List.length offsets in
  if count <= limit then (false, s)
  else
    let start = List.nth offsets (count - limit) in
    (true, String.sub s start (String.length s - start))

let append_capped_command_output output delta =
  if delta = "" then output
  else
    let output = Option.value output ~default:"" in
    let truncated_delta, delta_tail =
      last_chars command_output_char_limit delta
    in
    if truncated_delta then
      Some (truncated_output_prefix ^ delta_tail)
    else
      let already = starts_with truncated_output_prefix output in
      let body =
        if already then
          String.sub output
            (String.length truncated_output_prefix)
            (String.length output
            - String.length truncated_output_prefix)
        else output
      in
      let truncated, tail =
        last_chars command_output_char_limit (body ^ delta)
      in
      if truncated || already then
        Some (truncated_output_prefix ^ tail)
      else Some tail

(* Saved MCP results are released only for the current turn's
   completed call whose live result still equals the saved one. *)
let release_saved_mcp_result ~entry_turn_matches ~entry_completed
    ~live_completed ~results_equal =
  entry_turn_matches && entry_completed && live_completed
  && results_equal

(* ---------- item_builders.rs ---------- *)

let sandbox_retry_approval_prefix = "sandbox-retry:"

(* Command presentation redacts secrets from the shell-joined
   command and every parsed action; a read action whose path
   cannot join the executor cwd is omitted, other actions keep
   their shape. *)
let command_action_admitted ~kind ~join_ok =
  match kind with "read" -> join_ok | _ -> true

let command_begin_fields =
  [
    "id"; "pluginId"; "scriptPath"; "command"; "cwd"; "processId";
    "source"; "status"; "commandActions"; "aggregatedOutput";
    "exitCode"; "durationMs";
  ]

(* End items: empty aggregated output is null, duration
   saturates at i64 max. *)
let command_end_output = function "" -> None | s -> Some s

(* Guardian item synthesis: command actions need a target item
   and are suppressed for sandbox retries; execve rebuilds
   argv as program + argv[1..] (or just the program); stdin
   reviews preserve the parent command (no synthesized item),
   as do patch/network/mcp/permission actions. *)
let guardian_item_admitted ~action ~assessment_id ~has_target =
  match action with
  | "command" ->
      has_target
      && not (starts_with sandbox_retry_approval_prefix assessment_id)
  | "execve" -> has_target
  | _ -> false

let guardian_execve_argv ~program ~argv =
  match argv with
  | [] -> [ program ]
  | _ :: rest -> program :: rest

(* Guardian review notification: in-progress is started, every
   terminal status is completed with completed_at defaulting
   to started_at and decision source defaulting to agent; an
   empty assessment turn id falls back to the event turn id. *)
let guardian_review_notification ~status =
  if status = "inProgress" then `Started else `Completed

let guardian_review_turn_id ~assessment_turn_id ~event_turn_id =
  if assessment_turn_id = "" then event_turn_id
  else assessment_turn_id

(* Patch changes convert sorted by path; update diffs append
   the legacy move trailer, and diff_body strips exactly that
   trailer (prefix + destination) and nothing else. *)
let move_prefix = "\n\nMoved to: "

let format_file_change_diff ~kind ~content ~move_path =
  match (kind, move_path) with
  | "update", Some path -> content ^ move_prefix ^ path
  | _ -> content

let diff_body ~diff ~move_path =
  match move_path with
  | None -> diff
  | Some path ->
      if ends_with path diff then
        let without_path =
          String.sub diff 0 (String.length diff - String.length path)
        in
        if ends_with move_prefix without_path then
          String.sub without_path 0
            (String.length without_path - String.length move_prefix)
        else diff
      else diff

(* Display paths: a rename inherits the other end's owner when
   only one URI is available (foreign renames keep both paths,
   labelled with the owner environment); cwd shortening only
   under the native convention; paths containing an arrow,
   quote or control character are debug-quoted. *)
let display_path_needs_quoting path =
  contains "\xe2\x86\x92" path || contains "\"" path
  || String.exists (fun c -> Char.code c < 0x20) path

let display_label paths = String.concat " \xe2\x86\x92 " paths

let rename_owner ~path_owner ~move_owner =
  match path_owner with Some _ -> path_owner | None -> move_owner

(* ---------- common.rs client-response JSON-RPC parts ---------- *)

(* Typed client responses split into (request id, untagged
   payload JSON) without an intermediate value for the payload
   itself; serialization errors propagate unchanged.  The
   legacy interrupt payload stays JSON-RPC-only: it has no
   typed ClientResponse form.  FsReadFileBytes converts into
   the typed fs/readFile response. *)
let payload_into_client_response = function
  | "interruptConversation" -> None
  | "fsReadFileBytes" -> Some "fs/readFile"
  | method_ -> Some method_

let jsonrpc_parts_preserve ~request_id ~payload_json =
  (request_id, payload_json)

(* ---------- schema_fixtures.rs ---------- *)

let schema_root_env = "CODEX_APP_SERVER_SCHEMA_ROOT"
let schema_prettier_env = "CODEX_APP_SERVER_SCHEMA_PRETTIER"
let schema_experimental_env = "CODEX_APP_SERVER_SCHEMA_EXPERIMENTAL"

let schema_experimental_of_env = function
  | Some "0" -> Ok false
  | Some "1" -> Ok true
  | Some value ->
      Error
        (Printf.sprintf
           "CODEX_APP_SERVER_SCHEMA_EXPERIMENTAL must be 0 or 1, \
            got %S"
           value)
  | None ->
      Error "CODEX_APP_SERVER_SCHEMA_EXPERIMENTAL must be set"

let schema_root_of_env = function
  | Some root -> Ok root
  | None -> Error "CODEX_APP_SERVER_SCHEMA_ROOT must be set"

(* Experimental writes go to the precomputed bundle only;
   stable writes regenerate typescript/ + json/ trees and the
   stable bundle (with internal schema). *)
let schema_write_route ~experimental_api =
  if experimental_api then `Experimental_bundle
  else `Stable_trees_and_bundle

let generated_ts_header = "// GENERATED CODE! DO NOT MODIFY BY HAND!\n\n"

(* Fixture reads normalize CRLF/CR to LF and strip the
   generated banner from TypeScript; JSON is canonicalized. *)
let normalize_ts_fixture text =
  let buf = Buffer.create (String.length text) in
  let len = String.length text in
  let rec go i =
    if i < len then
      if text.[i] = '\r' then (
        Buffer.add_char buf '\n';
        go (if i + 1 < len && text.[i + 1] = '\n' then i + 2 else i + 1))
      else (
        Buffer.add_char buf text.[i];
        go (i + 1))
  in
  go 0;
  let text = Buffer.contents buf in
  if starts_with generated_ts_header text then
    String.sub text
      (String.length generated_ts_header)
      (String.length text - String.length generated_ts_header)
  else text

(* Canonical JSON: object keys sort; an array sorts only when
   every element derives a stable key (null/bool/number/string
   or an object with $ref, else title), tie-broken by the
   serialized element; unsortable arrays keep their order. *)
let schema_array_item_sort_key = function
  | J.Null -> Some "null"
  | J.Bool b -> Some ("b:" ^ string_of_bool b)
  | J.Number n -> Some ("n:" ^ n)
  | J.String s -> Some ("s:" ^ s)
  | J.Object fields -> (
      match List.assoc_opt "$ref" fields with
      | Some (J.String reference) -> Some ("ref:" ^ reference)
      | _ -> (
          match List.assoc_opt "title" fields with
          | Some (J.String title) -> Some ("title:" ^ title)
          | _ -> None))
  | J.Array _ -> None

let rec canonicalize_json = function
  | J.Array items ->
      let items = List.map canonicalize_json items in
      let keyed =
        List.map
          (fun item ->
            Option.map
              (fun key -> (key, J.to_string item, item))
              (schema_array_item_sort_key item))
          items
      in
      if List.exists Option.is_none keyed then J.Array items
      else
        J.Array
          (List.map
             (fun (_, _, item) -> item)
             (List.sort
                (fun (k1, s1, _) (k2, s2, _) ->
                  match String.compare k1 k2 with
                  | 0 -> String.compare s1 s2
                  | other -> other)
                (List.filter_map (fun x -> x) keyed)))
  | J.Object fields ->
      J.Object
        (List.sort
           (fun (a, _) (b, _) -> String.compare a b)
           (List.map
              (fun (k, v) -> (k, canonicalize_json v))
              fields))
  | other -> other
