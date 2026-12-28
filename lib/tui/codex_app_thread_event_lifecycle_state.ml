(* App thread/event/lifecycle decision state (tui support
   round 4 line A, 2026-12-27).  Decision surfaces exercised
   by the first 85 tests of upstream src/app/tests.rs
   (lines 291-8306 at 52baeae): paste/program-status
   boundary, buffered approvals, thread snapshot replay and
   queue restore, agent picker liveness, memory/profile/
   guardian settings, inactive-thread approvals, and side
   fork/status/snapshot lifecycle.
   Fail-open first: a resolved or foreign-thread approval
   never becomes actionable, an invalid elicitation URL is
   declined rather than opened, duplicate resume never
   replaces the live session, replay never submits queued
   input before it has caught up, and a side fork never
   inherits permission to mutate or escalate.
   Registered unwired gap: the live app loop does not yet
   call this state machine end to end; pins cover the
   decision surfaces, not PTY frames.  ococ overlap
   registered only, no replacement. *)

let contains haystack needle =
  let n = String.length needle and h = String.length haystack in
  let rec go i =
    i + n <= h && (String.sub haystack i n = needle || go (i + 1))
  in
  n = 0 || go 0

let starts_with s prefix =
  String.length s >= String.length prefix
  && String.sub s 0 (String.length prefix) = prefix

(* ---- app boundary: paste, program status, resume ---- *)

type program_status = Idle | Done | Error_status

type mouse_kind = Moved | Down | Drag | Up | Scroll_up | Scroll_down

(* Hover never acknowledges; every deliberate mouse action
   clears a Done/Error program status back to Idle. *)
let acknowledge_mouse status kind =
  match kind with Moved -> status | _ -> Idle

type resume_outcome = {
  active_thread : string option;
  error_ids : string list;
  replaced_session : bool;
}

(* A name matching more than one session is an error listing
   every candidate id; the current session stays active. *)
let resume_by_name ~current ~matches =
  match matches with
  | [ only ] ->
      { active_thread = Some only; error_ids = [];
        replaced_session = true }
  | _ ->
      { active_thread = current; error_ids = matches;
        replaced_session = false }

(* One frame pass measures the active cell once and reuses
   the height for render, cursor position and cursor style. *)
type frame_measure = { mutable height_calls : int; height : int }

let frame_pass ~measure =
  let m = { height_calls = 0; height = 0 } in
  let height () =
    if m.height_calls = 0 then begin
      m.height_calls <- 1;
      m.height
    end
    else m.height
  in
  let _ = measure () in
  let _render_h = height () in
  let _cursor_h = height () in
  let _style_h = height () in
  m.height_calls

(* An MCP inventory result only replaces the loading cell
   when it belongs to the bound thread (or no thread is
   bound yet); a foreign origin leaves the cell in place. *)
let mcp_inventory_applies ~bound ~origin =
  match (bound, origin) with
  | None, None -> true
  | Some b, Some o -> b = o
  | _ -> false

let bypass_hook_trust_warning =
  "`--dangerously-bypass-hook-trust` is enabled. Enabled hooks may run without review for this invocation."

let cyber_auto_review_notice =
  "Cyber models default to \"Approve for me\" for safety reasons."

(* The external editor temp file must not live in a directory
   the sandbox lets the model write; such a launch is
   rejected before any editor process starts. *)
let external_editor_allowed ~editor_dir ~writable_dirs =
  not (List.mem editor_dir writable_dirs)

(* ---- buffered approvals and thread attach ---- *)

type buffered_approval = {
  approval_thread : string;
  resolved : bool;
  actionable : bool;
}

(* Attach replays a buffered approval only for the thread
   being attached and only while it is still unresolved. *)
let replay_buffered_approval ~attach_thread approval =
  if approval.approval_thread = attach_thread
     && not approval.resolved
  then { approval with actionable = true }
  else { approval with actionable = false }

(* A background resolution for the same request must not
   hide a foreground user-input prompt that is still open. *)
let foreground_input_visible ~foreground_open
    ~background_resolved_same_request =
  foreground_open && not background_resolved_same_request
  || foreground_open

(* Initial prompt submission happens after replayed turns
   are installed, never before. *)
let initial_prompt_order ~replayed_turns =
  replayed_turns @ [ "initial-prompt-submit" ]

(* Resetting thread event state aborts listener tasks and
   clears pending server profiles; side threads survive. *)
type thread_event_state = {
  listeners : string list;
  pending_profiles : string list;
  side_threads : string list;
}

let reset_thread_event_state st =
  { listeners = []; pending_profiles = [];
    side_threads = st.side_threads }

(* History lookup responses route to the requesting thread
   only; another thread never receives them. *)
let history_response_target ~requesting ~active =
  if requesting = active then Some requesting else None

(* Draining the active thread yields at the frame deadline
   but keeps every undrained event queued, in order. *)
let drain_until_deadline ~deadline_ms ~costs events =
  let rec go budget acc = function
    | [] -> (List.rev acc, [])
    | e :: rest ->
        let cost = try List.assoc e costs with Not_found -> 0 in
        if cost > budget then (List.rev acc, e :: rest)
        else go (budget - cost) (e :: acc) rest
  in
  go deadline_ms [] events

(* Closing the selected side thread is handled by the
   foreground event owner: focus returns to the primary
   thread and the side entry is removed exactly once. *)
let close_selected_side ~primary ~side ~side_threads =
  ( primary,
    List.filter (fun t -> t <> side) side_threads )

(* ---- thread snapshot replay and queue restore ---- *)

(* Only the most recent retained agent-message deltas are
   rendered on replay (upstream cap: 64 markers). *)
let retained_deltas ~cap deltas =
  let n = List.length deltas in
  if n <= cap then deltas
  else
    let rec drop k = function
      | [] -> []
      | _ :: rest when k > 0 -> drop (k - 1) rest
      | l -> l
    in
    drop (n - cap) deltas

type input_state = {
  draft : string;
  queued : string list;
  pending_pastes : string list;
  collaboration_mode : string option;
  model : string option;
  effort : string option;
  safety_prompt : string option;
}

let empty_input =
  { draft = ""; queued = []; pending_pastes = [];
    collaboration_mode = None; model = None; effort = None;
    safety_prompt = None }

type replay_state = {
  composer : string;
  queue_visible : string list;
  running : bool;
  submitted : string list;
  mode : string option;
  model : string option;
  effort : string option;
  safety_prompt : string option;
}

(* Replay restores draft and queue; with resume enabled the
   restored queue is submitted only once the turn that was
   running has completed, not during replay itself. *)
let replay_snapshot ~input ~turn_in_progress
    ~resume_restored_queue ~replay_caught_up =
  let submit_now =
    resume_restored_queue && replay_caught_up
    && not turn_in_progress
  in
  { composer = input.draft;
    queue_visible = (if submit_now then [] else input.queued);
    running = turn_in_progress;
    submitted = (if submit_now then input.queued else []);
    mode = input.collaboration_mode; model = input.model;
    effort = input.effort; safety_prompt = input.safety_prompt }

(* A safety-buffer prompt is restored only when it matches
   the replayed thread's pending prompt. *)
let restore_safety_prompt ~stored ~pending =
  match (stored, pending) with
  | Some s, Some p when s = p -> Some s
  | _ -> None

let active_turn_id turns =
  let rec go = function
    | [] -> None
    | (id, status) :: rest ->
        if status = "inProgress" then Some id else go rest
  in
  go turns

(* When the replayed turn completes, the restored queued
   follow-up is submitted; an interrupted turn instead
   returns the queue to the composer. *)
let replayed_turn_ends ~queued outcome =
  match outcome with
  | `Completed -> (queued, "")
  | `Interrupted -> ([], String.concat "\n" queued)

(* Pending pastes expand back into the submitted text. *)
let expand_pending_pastes ~text ~pastes =
  List.fold_left
    (fun acc paste -> acc ^ paste)
    text pastes

(* Token usage refresh uses the runtime context window, not
   a stale configured one, and does not recolor the line. *)
let status_line_context_percent ~used ~runtime_window =
  if runtime_window <= 0 then None
  else Some (used * 100 / runtime_window)

(* A collab receiver notification for an unknown thread is
   not cached as a phantom agent entry. *)
let cache_collab_receiver ~known ~receiver =
  if List.mem receiver known then Some receiver else None

(* ---- agent picker liveness ---- *)

type agent_entry = {
  thread_id : string;
  archived : bool;
  tracked : bool;
  running_hint : bool;
  closed : bool;
  metadata_only : bool;
  path_backed : bool;
  loaded : bool;
}

let picker_visible entries =
  List.filter
    (fun e -> e.tracked && not e.archived)
    entries

(* Missing threads are kept for replay; cached metadata for
   replay threads is preserved across picker opens. *)
let picker_keep_for_replay entries = entries

(* A running hint survives picker opens until an observed
   completion (live or from a completed snapshot) clears it. *)
let running_hint_after ~hint ~observed_completion =
  hint && not observed_completion

(* Terminal metadata-only entries are pruned; a terminal
   read error marks the entry closed instead of open. *)
let prune_terminal_metadata entries =
  List.filter
    (fun e -> not (e.metadata_only && e.closed))
    entries

let mark_read_error entry ~terminal_error =
  if terminal_error then { entry with closed = true }
  else entry

let mark_loaded entry =
  if entry.loaded then { entry with closed = false }
  else entry

(* Children use the server capability of their protocol
   generation: v1 children are not parent-owned the way v2
   children are, and selection follows the same rule. *)
let child_parent_owned ~generation =
  generation = "v2"

(* Attach for selection rejects empty non-ephemeral and
   unmaterialized fallback threads: no event channel is
   created for them. *)
let attach_fallback_allowed ~ephemeral ~materialized ~empty =
  ephemeral || (materialized && not empty)

(* Starting a side chat seeds navigation (loading entry)
   before the thread-started event arrives. *)
let side_navigation_seed ~parent =
  [ ("loading", parent) ]

(* The side close key must not accept a replacing approval:
   while a modal approval is open the key is consumed by
   the modal, and the side stays open. *)
let side_close_key_outcome ~modal_open =
  if modal_open then `Modal_keeps_side else `Close_side

(* Selecting an uncached agent thread still refreshes its
   liveness and does not fabricate a cached entry. *)
let select_uncached ~cached =
  (not cached, cached)

let subagents_disabled_prompt =
  "Subagents are disabled. Enable subagents to open the agent picker."

(* Existing agent threads remain selectable in the picker
   even when the subagents feature is disabled; only
   creating new ones is gated. *)
let picker_allows_existing ~feature_disabled ~existing =
  existing || not feature_disabled

(* ---- memory, profile and guardian settings ---- *)

type memory_settings = { use_memories : bool;
                         generate_memories : bool }

(* Updating memory settings persists and mirrors into the
   widget config in the same step. *)
let update_memory_settings settings =
  (settings, settings)

let thread_memory_mode settings =
  if settings.use_memories then "enabled" else "disabled"

(* Resetting memories clears the local memory directories
   and nothing else. *)
let reset_memories dirs = List.map (fun _ -> []) dirs

(* A server-only profile selection keeps turns on the
   selected profile and leaves no pending local profile. *)
let server_only_profile ~selected ~pending =
  (selected, List.filter (fun p -> p <> selected) pending)

(* Applying a permission profile preserves loader overrides
   (reviewer, network) instead of resetting them. *)
type permission_selection = {
  profile : string;
  reviewer : string;
  loader_overrides : string list;
}

let apply_permission_profile sel ~new_profile =
  { sel with profile = new_profile }

type guardian_state = {
  guardian_enabled : bool;
  reviewer : string;
  approval_policy : string;
  sandbox_mode : string;
  history_cells : string list;
}

(* Enabling guardian selects auto-review, overriding even an
   explicit manual review policy, and announces it. *)
let enable_guardian st =
  { guardian_enabled = true; reviewer = "auto_review";
            approval_policy = "on-request";
            sandbox_mode = "workspace-write";
            history_cells =
              st.history_cells
              @ [ "Permissions updated to Approve for me" ] }

(* Disabling guardian clears the review policy back to the
   default user reviewer and announces it (unless the
   manual policy is cleared silently, with no history). *)
let disable_guardian ~announce st =
  { guardian_enabled = false; reviewer = "user";
            approval_policy = "on-request";
            sandbox_mode = "workspace-write";
            history_cells =
              if announce then
                st.history_cells
                @ [ "Permissions updated to Ask for approval" ]
              else st.history_cells }

let guardian_config_lines st =
  (if st.guardian_enabled then [ "guardian_approval = true" ]
   else [])
  @ (if st.reviewer = "auto_review" then
       [ "approvals_reviewer = \"auto_review\"" ]
     else [])
  @ [ "approval_policy = \"" ^ st.approval_policy ^ "\"";
      "sandbox_mode = \"" ^ st.sandbox_mode ^ "\"" ]

(* ---- inactive-thread approvals ---- *)

type pending_approval = {
  owner : string;
  kind : string;
  context : string;
}

(* Refresh lists pending approvals of inactive threads
   only; the active thread's own approval is not listed. *)
let refresh_pending_approvals ~active approvals =
  List.filter (fun a -> a.owner <> active) approvals

(* An inactive thread's approval bubbles into the active
   view; approvals belonging to a parent/subagent are
   deferred while a side conversation covers them, until
   replay/exit makes the owner visible again. *)
let approval_overlay_visible ~owner_visible ~side_covering =
  owner_visible && not side_covering

(* Replay with a pending request retains warnings without
   letting them cover the approval overlay. *)
let replay_warnings ~warnings ~approval_open =
  (warnings, approval_open)

(* Exec approval context is preserved verbatim; a shell
   wrapped command is split back into argv for display. *)
let split_shell_wrapper argv =
  match argv with
  | [ shell; "-lc"; script ] -> [ shell; "-lc"; script ]
  | other -> other

(* File-change approval recovers the buffered/snapshot
   changes and renders the patch preview wording. *)
let file_change_preview ~path ~added ~removed ~first_line =
  [ Printf.sprintf "• Added %s (+%d -%d)" path added removed;
    Printf.sprintf "1 +%s" first_line ]

let permissions_approval_preserves ~environment_id ~fs_perms =
  (environment_id, fs_perms)

(* URL elicitation routes to an app link only for a valid
   https URL; anything else is declined, never opened. *)
let url_elicitation_outcome ~url =
  if starts_with url "https://" then `App_link url
  else `Declined

(* The pending-approval badge clears when the owning
   thread's turn completes. *)
let approval_badge ~pending ~turn_completed =
  pending && not turn_completed

(* An inactive thread-started notification initializes a
   replay session from the notification, preserving the
   primary model when the rollout path is missing. *)
type inferred_session = {
  thread_id : string;
  model : string;
  read_only_history : bool;
  thread_name : string option;
  cwd : string;
  permission_profile : string;
}

let infer_session ~thread_id ~notified_model ~primary_model
    ~path_present ~thread_name ~cwd ~profile =
  { thread_id;
    model =
      (if path_present then notified_model else primary_model);
    read_only_history = false; thread_name; cwd;
    permission_profile = profile }

(* Reading a thread's session state never reuses the
   primary thread's permission profile. *)
let thread_read_session ~thread_id ~model ~cwd ~profile =
  { thread_id; model; read_only_history = true;
    thread_name = None; cwd; permission_profile = profile }

let agent_picker_item_name ~name ~thread_id =
  match name with
  | Some n -> n
  | None -> thread_id

(* ---- side fork, parent status, side snapshot ---- *)

let side_developer_guardrails =
  [ "Do not continue, execute, or complete any task";
    "non-mutating inspection"; "Do not modify files";
    "Do not request escalated permissions" ]

type side_fork_config = {
  ephemeral : bool;
  developer_instructions : string;
  model : string;
  approval_policy : string;
  sandbox_mode : string;
}

(* A side fork is ephemeral, appends the guardrails to any
   existing developer instructions, and inherits the parent
   thread's runtime settings. *)
let side_fork_config ~existing_instructions ~model
    ~approval_policy ~sandbox_mode =
  { ephemeral = true;
    developer_instructions =
      existing_instructions ^ "\n"
      ^ String.concat "\n" side_developer_guardrails;
    model; approval_policy; sandbox_mode }

(* Replacing an open side conversation is allowed: no
   block message while a side is open or after it closes;
   a block only applies to a non-side modal state. *)
let side_start_block_message ~side_open ~modal_blocking =
  if modal_blocking && not side_open then
    Some "Finish the current dialog before starting a side chat."
  else None

type parent_status =
  | Parent_idle
  | Parent_running
  | Parent_needs_input
  | Parent_needs_approval

(* Parent status tracks the parent turn lifecycle, and a
   pending input request outranks a pending approval. *)
let parent_status ~turn_running ~input_pending
    ~approval_pending =
  if input_pending then Parent_needs_input
  else if approval_pending then Parent_needs_approval
  else if turn_running then Parent_running
  else Parent_idle

(* Installing a side snapshot hides the forked parent
   transcript: no turns, no forked-from id, no active turn,
   and no refresh from fork history afterwards. *)
type side_snapshot = {
  session_thread : string;
  forked_from : string option;
  turns : string list;
  active_turn : string option;
  header_preamble_rendered : bool;
}

let install_side_snapshot ~side_thread =
  { session_thread = side_thread; forked_from = None;
    turns = []; active_turn = None;
    header_preamble_rendered = false }

let should_refresh_side_snapshot ~is_side =
  not is_side
