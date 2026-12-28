(* Dynamic tool task ownership, view-history stream
   application and backtrack browsing lifecycle surface.
   Upstream: app/dynamic_tool_tasks.rs (9 residual
   declarations), app/view_history.rs (9) and
   app_backtrack/browsing.rs (9) non-test bodies at
   52baeae.  Host app/view effects are explicit plans;
   cancellation rules, reflow decisions and browsing
   retention follow upstream.  ococ overlap: mini thread
   view shapes registered only; tool, history and browsing
   policy are codex surface. *)

(* ---- dynamic_tool_tasks.rs ---- *)

type deferred_tool = {
  turn_id : string;
  call_id : string;
  resume_present : bool;
}

(* wait_for_archive: keep checking cancellation even after
   the recovery read starts; a server cancellation can still
   be queued when the archive result arrives.  Paginated
   history first (full view, latest turn), falling back to
   thread_read only on pagination-unsupported. *)
type archive_read_plan =
  | Paginated_latest_turn
  | Thread_read_fallback
  | No_latest_turn

let archive_read_plan ~supports_paginated ~page_ok
    ~pagination_unsupported =
  if supports_paginated && page_ok then Paginated_latest_turn
  else if supports_paginated && not pagination_unsupported then
    No_latest_turn
  else Thread_read_fallback

(* Only a still-pending call may start after its source
   survives an archive: same turn, in progress, and no
   completed dynamic-tool item for the call. *)
let wait_for_archive_decision ~latest_turn_id ~turn_id
    ~turn_in_progress ~call_completed =
  latest_turn_id = Some turn_id && turn_in_progress
  && not call_completed

type dynamic_tool_task = {
  source : string;
  deferred : deferred_tool option;
  generation : string;
  task_present : bool;
}

type stale_event =
  | Request_resolved of string
  | Turn_started of string * string
  | Turn_completed of string * string
  | Item_completed_tool of string * string * string
  | Thread_closed of string
  | Thread_archived of string
  | Thread_deleted of string
  | Other_notification

(* cancel_stale_tools: turn transitions can cancel a server
   callback without a request-resolved event. *)
let task_is_stale ~owner_matches ~task_source event deferred =
  if not owner_matches then false
  else
    match event with
    | Request_resolved _ -> false
    | Turn_started (thread_id, turn_id) ->
        task_source = thread_id
        && (match deferred with
            | Some held -> turn_id <> held.turn_id
            | None -> false)
    | Turn_completed (thread_id, turn_id) ->
        task_source = thread_id
        && (match deferred with
            | Some held -> turn_id = held.turn_id
            | None -> false)
    | Item_completed_tool (thread_id, turn_id, call_id) ->
        task_source = thread_id
        && (match deferred with
            | Some held ->
                turn_id = held.turn_id && call_id = held.call_id
            | None -> false)
    | Thread_closed thread_id | Thread_archived thread_id
    | Thread_deleted thread_id ->
        task_source = thread_id && deferred <> None
    | Other_notification -> false

(* resume_tools_after_archive: a second subtree archive may
   still cover a surviving task, so resume only when the
   overview no longer blocks work; the sender is taken. *)
let resume_tool_after_archive ~owner_matches ~deferred_present
    ~source_parses ~archive_blocks ~resume_present =
  owner_matches && deferred_present && source_parses
  && not archive_blocks && resume_present

(* backend_completion_sender: one generation per backend,
   created on first use. *)
let backend_generation ~existing ~new_generation =
  match existing with Some generation -> generation | None -> new_generation

(* accept_backend_completion: stale generations drop; other
   events pass through. *)
let accept_backend_completion ~is_completion ~generation_matches =
  (not is_completion) || generation_matches

(* cancel_dynamic_tools_for_backend *)
let cancel_backend_effects =
  [ `Remove_generation; `Interrupt_thread_renames;
    `Retain_other_backends_tasks ]

(* queue_tool_reply: drop the task handle, hold the shutdown
   subscription across the spawned reply. *)
let queue_tool_reply_effects =
  [ `Drop_task; `Subscribe_shutdown; `Spawn_resolve; `Drop_pending ]

let reply_failed_warning = "failed to reply to dynamic tool call"
let serialize_failed_warning = "failed to serialize dynamic tool response"

(* resolve_dynamic_tool_reply *)
let resolve_dynamic_tool_reply ~serialize_ok ~resolve_ok =
  if not serialize_ok then `Warn serialize_failed_warning
  else if not resolve_ok then `Warn reply_failed_warning
  else `Resolved

(* ---- view_history.rs ---- *)

(* Only the focused view has an overlay or native scrollback
   to update after retained cells change. *)
type history_print =
  | Transcript_hint
  | Print_cell
  | Print_lines

type history_output = {
  overlay_present : bool;
  native_width : int option;
  print : history_print option;
  refresh_backtrack : bool;
  redraw : bool;
}

let history_output_default =
  { overlay_present = false; native_width = None; print = None;
    refresh_backtrack = false; redraw = false }

(* HistoryOutput::for_view: native width only off the owned
   screen, including entries queued in a parked view. *)
let history_output_for_view ~owned_screen ~wrap_width =
  { history_output_default with
    native_width = if owned_screen then None else Some wrap_width }

type stream_outcome = {
  reflow : string option;
  finalizes : bool;
}

let stream_outcome_default = { reflow = None; finalizes = false }

(* update_history output application order: print, backtrack
   refresh, redraw. *)
let history_output_effects output =
  (match output.print with
   | Some Transcript_hint -> [ `Insert_transcript_hint ]
   | Some Print_cell -> [ `Render_inserted_cell ]
   | Some Print_lines -> [ `Insert_rendered_lines ]
   | None -> [])
  @ (if output.refresh_backtrack then [ `Refresh_backtrack ] else [])
  @ (if output.redraw then [ `Schedule_frame ] else [])

type reflow_decision =
  | Preserve_reflow
  | If_resize_reflow_ran
  | Required_reflow
  | No_reflow

(* finish_stream_reflow *)
let finish_stream_reflow = function
  | Some "Preserve" -> Preserve_reflow
  | Some "IfResizeReflowRan" -> If_resize_reflow_ran
  | Some ("Required" | "VerifyTableRows") -> Required_reflow
  | _ -> No_reflow

(* apply_stream_event finalization side effects. *)
let stream_finalize_effects ~finalizes =
  if finalizes then
    [ `Mark_pending_history_finalized;
      `Note_stream_consolidation_completed;
      `Insert_pending_usage_output ]
  else []

(* belongs_to_reply: interrupted agent markdown or the
   pending placeholder for the same item. *)
let belongs_to_reply ~interrupted_item ~pending_item item =
  interrupted_item = Some item || pending_item = Some item

(* refresh_after_fragment_removal *)
let refresh_after_fragment_removal_effects ~overlay_is_transcript =
  [ `Retain_native_history; `Restart_search; `History_loaded_empty ]
  @ (if overlay_is_transcript then [ `Replace_overlay_cells ] else [])
  @ [ `Redraw ]

(* reconcile_reply_copy: previous agent markdown with raw
   lines, or a proposed plan cell, scanning backwards. *)
let reconcile_previous_index cells =
  let rec go index = function
    | [] -> None
    | (is_agent_markdown, has_raw_lines, is_plan) :: rest ->
        if (is_agent_markdown && has_raw_lines) || is_plan then
          Some index
        else go (index - 1) rest
  in
  go (List.length cells - 1) (List.rev cells)

(* consolidate_history_range: native width replaces the
   range, otherwise the group; redraw only off native
   scrollback or with a transcript overlay. *)
let consolidate_history_range ~native_width ~overlay_is_transcript =
  ( (if native_width then `Replace_range else `Replace_group),
    (not native_width) || overlay_is_transcript )

(* ConsolidateProposedPlan: fragments consolidate in place
   with required reflow; no fragments appends with
   resize-conditional reflow. *)
let consolidate_plan_decision ~start ~fragments =
  if start < start + fragments then `Consolidate_required
  else `Append_if_resize

(* DiscardCloudFragment: reserve the earliest position
   across all pieces; a steer or newer answer may be visible
   before the first line was committed.  Emitted cells make
   it preserve-reflow and finalizing. *)
let discard_fragment_outcome ~emitted_cells_present =
  { reflow =
      (if emitted_cells_present then Some "Preserve" else None);
    finalizes = emitted_cells_present }

(* CorrectFlushedAgentMessage passive comparison: replaying
   native scrollback would erase shell output from before
   Codex started, so interior changes print a transcript
   hint and pure extensions print only the tail. *)
type correction_print =
  | Correction_hint
  | Correction_tail
  | Correction_full
  | Correction_none

let correction_print_decision ~passive ~hidden ~old_in_native
    ~interior ~before_equals_after ~after_extends_before =
  if (not passive) || hidden || old_in_native then Correction_none
  else if interior && not before_equals_after then Correction_hint
  else if after_extends_before then Correction_tail
  else Correction_full

let correction_reflow ~hidden ~passive =
  if hidden then
    if passive then None else Some "Required"
  else if passive then Some "Preserve"
  else Some "Required"

(* ---- app_backtrack/browsing.rs ---- *)

(* Browsing lifecycle: retain the origin, load earlier
   prompts, cancel without rewinding. *)
type browsing_origin =
  | Owned_origin
  | Overlay_origin
  | Inline_origin

let no_selection = max_int

type backtrack_state = {
  origin : browsing_origin option;
  primed : bool;
  overlay_preview_active : bool;
  base_id_present : bool;
  nth_user_message : int;
}

let backtrack_default =
  { origin = None; primed = false; overlay_preview_active = false;
    base_id_present = false; nth_user_message = no_selection }

(* update_backtrack_selection *)
let update_backtrack_selection ~cell_index ~overlay_present =
  match cell_index with
  | Some index ->
      ( index,
        [ `Highlight_cell index ]
        @ (if overlay_present then [] else [ `Ensure_entry_visible ]) )
  | None -> (no_selection, [ `Clear_highlight ])

let reset_backtrack_state =
  ( backtrack_default,
    [ `Clear_highlight; `Clear_esc_backtrack_hint ] )

(* cancel_browsing restores the saved position and reports
   whether browsing opened the overlay (inline origin). *)
let cancel_browsing origin =
  match origin with
  | Some Owned_origin -> (false, [ `Restore_view_bookmark ])
  | Some Overlay_origin -> (false, [ `Restore_overlay_bookmark ])
  | Some Inline_origin -> (true, [])
  | None -> (false, [])

(* browsing_needs_history: a page can start inside an
   answer, leaving its oldest prompt far from the edge. *)
let browsing_needs_history state ~overlay_interaction
    ~view_interaction ~overlay_present =
  state.overlay_preview_active
  && (state.nth_user_message = 0
      || state.nth_user_message = no_selection)
  && not (if overlay_present then overlay_interaction
          else view_interaction)

type browsing_event =
  | Key_event of bool * bool (* is_esc, is_release *)
  | Mouse_event of bool (* is_moved *)
  | Paste_event of bool (* non-empty *)
  | Passive_event

let interrupts_escape_pair = function
  | Key_event (is_esc, is_release) -> (not is_esc) && not is_release
  | Mouse_event is_moved -> not is_moved
  | Paste_event non_empty -> non_empty
  | Passive_event -> false

(* cancel_primed_browsing_for_event *)
let cancel_primed_browsing state event =
  state.primed && not state.overlay_preview_active
  && state.nth_user_message = no_selection
  && interrupts_escape_pair event

(* remember_browsing_origin: first origin sticks. *)
let remember_browsing_origin ~existing ~overlay_is_transcript
    ~owned_screen =
  match existing with
  | Some origin -> origin
  | None ->
      if overlay_is_transcript then Overlay_origin
      else if owned_screen then Owned_origin
      else Inline_origin

(* cancel_transcript_browsing *)
let cancel_transcript_browsing ~opened_overlay =
  (if opened_overlay then [ `Close_transcript_overlay ] else [])
  @ [ `Schedule_frame ]

(* set_browsing_details / browsing_details *)
let set_browsing_details ~overlay_is_transcript ~selected_present =
  (if overlay_is_transcript then [ `Set_overlay_presentation ]
   else
     [ `Set_view_presentation ]
     @ (if selected_present then [ `Jump_to_entry ] else []))
  @ [ `Apply_backtrack_selection ]

let browsing_details ~overlay_is_transcript ~overlay_detailed
    ~view_detailed =
  if overlay_is_transcript then overlay_detailed else view_detailed
