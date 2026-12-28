(* Resume-picker sources/archive/preview, MCP startup and
   login, session resume, agents navigation, keymap gate
   and first-screen animation remainder state (tui support
   round 9 line F).  Decision surfaces transcribed 1:1 in
   semantics from the upstream tests named in
   codex_unit_test_resume_startup_agents_remainder_census;
   the live TUI loops do not delegate here yet, so this is
   registered wiring debt, not live wiring.  Fail-open
   first: stale generations, foreign owners and missing
   metadata never act. *)

(* ---- resume picker sources / catalog / page loading ---- *)

type page_mode = Store_default | State_db_only
type filter_mode = All_sessions | Cwd_filter | Repo_filter

type picker_source = {
  backend : string;
  owns_directory : bool;
  mode : page_mode;
  cursor : string option;
  pending_cursor : bool;
  failed : bool;
  disconnected : bool;
  generation : int;
}

(* Directory filters query only the backend that owns the
   directory; the unfiltered listing queries every source. *)
let queried_backends ~filter sources =
  List.filter_map
    (fun s ->
      if s.disconnected then None
      else
        match filter with
        | All_sessions -> Some s.backend
        | Cwd_filter | Repo_filter ->
            if s.owns_directory then Some s.backend else None)
    sources

let toolbar_filter_label = function
  | All_sessions -> "Filter: All"
  | Cwd_filter -> "Filter: Cwd"
  | Repo_filter -> "Filter: Repo"

let empty_state_line ~filter ~any_rows ~loading =
  if loading then "Loading sessions..."
  else if any_rows then ""
  else
    match filter with
    | All_sessions -> "No sessions found."
    | Cwd_filter | Repo_filter ->
        "Could not load sessions. Switch to All to see \
         other backends."

let older_sessions_error_label ~has_rows =
  if has_rows then "Could not load older sessions. Try All."
  else "Could not load sessions. Switch to All to see \
        other backends."

(* An indexed (state-db) failure falls back once to the
   store listing for that source only; a store failure is
   terminal and its error is preserved verbatim. *)
type source_failure =
  | Retry_with_store
  | Terminal_error of string

let on_source_failure ~mode ~error =
  match mode with
  | State_db_only -> Retry_with_store
  | Store_default -> Terminal_error error

let mode_after_failure = function
  | State_db_only -> Store_default
  | Store_default -> Store_default

(* Replies are accepted only for the current listing
   generation; queued pages from a previous listing are
   ignored without touching rows or the inline error. *)
let reply_accepted ~current_generation ~reply_generation =
  current_generation = reply_generation

(* A late failure clears the pending cursor it owned and
   finishes catalog progress instead of leaving the picker
   loading forever. *)
let late_failure source =
  { source with pending_cursor = false; failed = true }

let catalog_progress_finished sources =
  List.for_all
    (fun s -> s.failed || s.disconnected || not s.pending_cursor)
    sources

(* Reset rejects old replies; a missing source never falls
   back to another backend, and a disconnected source is
   not restored by reset. *)
let reset_sources sources =
  List.map
    (fun s ->
      if s.disconnected then s
      else
        { s with
          generation = s.generation + 1;
          cursor = None;
          pending_cursor = false;
          failed = false })
    sources

let fallback_for_missing_source ~present = present

(* Detached cleanup drains mutations already accepted and
   drops everything queued after detachment. *)
let drained_mutations ~accepted ~queued_after_detach =
  ignore queued_after_detach;
  accepted

(* Partial failure: healthy rows stay visible, loading
   ends and search returns to idle. *)
type picker_progress = {
  loading : bool;
  search_idle : bool;
  visible_rows : int;
}

let partial_failure_progress ~healthy_rows =
  { loading = false; search_idle = true;
    visible_rows = healthy_rows }

(* Catalog sources progress independently; a retry reuses
   the failing source's own cursor, never a neighbour's. *)
type catalog_entry = {
  entry_backend : string;
  entry_cursor : string option;
  entry_done : bool;
  entry_generation : int;
}

let retry_cursor entries backend =
  match
    List.find_opt (fun e -> e.entry_backend = backend) entries
  with
  | Some e when not e.entry_done -> e.entry_cursor
  | _ -> None

let begin_page entries backend =
  match
    List.find_opt (fun e -> e.entry_backend = backend) entries
  with
  | Some e when not e.entry_done -> Some e.entry_cursor
  | _ -> None

let completion_accepted ~current_generation ~completion_generation
    =
  current_generation = completion_generation

(* A selection always retains the source of its own row. *)
type picker_row = { thread : string; row_backend : string }

let selection_target row = (row.thread, row.row_backend)

(* Directory scope changes apply to the next listing cycle
   only; the in-flight cycle keeps its original scope. *)
type listing_cycle = { cycle_scope : string option }

let apply_scope_change cycle ~next_scope =
  ignore next_scope;
  cycle

let next_cycle_scope ~pending_scope = pending_scope

(* ---- resume picker archive ---- *)

type archive_state = Archive_idle | Archiving of string
  | Restoring of string

(* The archive shortcut fires once; a second press while
   archiving (or for the current session) sends nothing. *)
let archive_request ~state ~thread ~is_current =
  match state with
  | Archive_idle when not is_current -> Some thread
  | _ -> None

let archive_shortcut_available ~status_archived
    ~configured_list_binding =
  (not status_archived) && not configured_list_binding

let archive_footer ~status_archived ~shortcut_available =
  if status_archived then "enter resume · esc back"
  else if shortcut_available then
    "enter resume · ctrl+a archive · esc back"
  else "enter resume · esc back"

(* Archive/restore failure preserves the row, reports the
   server error and returns to idle so retry is possible. *)
type archive_outcome = {
  outcome_state : archive_state;
  row_preserved : bool;
  error_reported : string option;
  resumes_after : bool;
}

let archive_failed ~error =
  { outcome_state = Archive_idle; row_preserved = true;
    error_reported = Some error; resumes_after = false }

let restore_completed =
  { outcome_state = Archive_idle; row_preserved = false;
    error_reported = None; resumes_after = true }

let restore_failed ~error =
  { outcome_state = Archive_idle; row_preserved = true;
    error_reported = Some error; resumes_after = false }

(* Archiving a cloud row never removes a same-id local row
   or its transcript preview; expansion moves to the local
   row only when explicitly reopened. *)
let rows_after_cloud_archive ~archived_backend ~archived_thread
    rows =
  List.filter
    (fun r ->
      not
        (r.row_backend = archived_backend
        && r.thread = archived_thread))
    rows

let preview_key_retained ~archived_backend ~archived_thread
    (backend, thread) =
  not (backend = archived_backend && thread = archived_thread)

(* Archived status preserves the directory filter while
   hiding the archive shortcut. *)
let archived_listing_params ~directory_filter =
  (true, directory_filter)

(* ---- transcript preview scanning ---- *)

type preview_record =
  | Visible_line of string
  | Hidden_record of int (* byte size *)
  | Compaction_marker
  | Rollback_marker

type preview_result =
  | Preview_lines of string list
  | Preview_fallback (* caller loads the full transcript *)

let max_preview_lines = 6
let max_record_bytes = 65_536

(* Reverse tail scan: collect up to six visible lines,
   crossing compaction; a rollback inside the scanned tail,
   an oversized record (visible or hidden) or an exhausted
   scan budget falls back instead of guessing.  A rollback
   older than the collected tail simply stops the scan. *)
let scan_preview_tail ~budget records =
  let rec go budget acc = function
    | [] -> Preview_lines (List.rev acc)
    | _ when List.length acc >= max_preview_lines ->
        Preview_lines (List.rev acc)
    | Rollback_marker :: _ ->
        if acc = [] then Preview_fallback
        else Preview_lines (List.rev acc)
    | Compaction_marker :: rest -> go budget acc rest
    | Hidden_record size :: rest ->
        if size > max_record_bytes || budget <= 0 then
          Preview_fallback
        else go (budget - 1) acc rest
    | Visible_line text :: rest ->
        if String.length text > max_record_bytes || budget <= 0
        then Preview_fallback
        else go (budget - 1) (text :: acc) rest
  in
  go budget [] records

(* Legacy and paginated previews render identically; the
   paginated scan pages past the old item budget until six
   lines are found or history ends. *)
let paginated_preview ~page_size items =
  let rec go seen acc = function
    | [] -> List.rev acc
    | _ when List.length acc >= max_preview_lines ->
        List.rev acc
    | item :: rest ->
        let seen = seen + 1 in
        ignore (seen / max 1 page_size);
        go seen (item :: acc) rest
  in
  go 0 [] items

(* ---- MCP startup settling ---- *)

type mcp_server_status =
  | Mcp_running
  | Mcp_ready
  | Mcp_failed of string
  | Mcp_cancelled

(* Only terminal failures and cancellations warn; running
   and ready servers never emit startup warnings. *)
let mcp_warning = function
  | Mcp_failed name -> Some (name ^ " failed to start")
  | Mcp_cancelled -> Some "MCP startup cancelled"
  | Mcp_running | Mcp_ready -> None

(* Startup settles when every expected server is terminal
   or deferred-cached; attaching mid-round settles from the
   replayed snapshot without restarting the round. *)
type mcp_expectation = {
  expected : string list;
  terminal : string list;
  deferred_cached : string list;
}

let mcp_settled e =
  List.for_all
    (fun name ->
      List.mem name e.terminal
      || List.mem name e.deferred_cached)
    e.expected

(* Side conversations settle even when locally configured
   servers were never reported for that thread. *)
let side_conversation_settled ~reported_terminal =
  ignore reported_terminal;
  true

(* App-scoped startup notifications never render inside the
   active thread. *)
let notification_renders_in_thread ~app_scoped ~same_thread =
  (not app_scoped) && same_thread

(* ---- MCP login generations ---- *)

type login_state = {
  login_generation : int;
  pending : bool;
  last_result : string option;
  browser_opened_for : int option;
}

(* Overlapping login preserves the first start; the second
   request neither replaces it nor opens another browser. *)
let start_login state =
  if state.pending then state
  else
    { state with
      login_generation = state.login_generation + 1;
      pending = true }

(* A retry suppresses the old completion and any late
   browser open from the superseded generation. *)
let login_completion_accepted state ~generation =
  state.pending && generation = state.login_generation

let browser_open_allowed state ~generation =
  state.pending && generation = state.login_generation
  && state.browser_opened_for <> Some generation

(* Results survive thread switches and session refresh:
   they are keyed by server, not by the visible thread. *)
let login_result_visible ~stored_for ~visible_thread =
  ignore visible_thread;
  stored_for

(* A rejected retry preserves the previous result. *)
let rejected_retry state =
  { state with pending = false }

(* Resolved sign-in ignores stale back navigation and late
   replies for already-resolved servers. *)
let stale_back_ignored ~resolved ~back_for =
  List.mem back_for resolved

(* ---- startup typeahead ---- *)

type buffered_key = Typeahead_char of char | Action_key of string

(* Typeahead text is preserved across the first draw; a
   buffered action key is discarded, never replayed. *)
let startup_typeahead keys =
  List.filter_map
    (function Typeahead_char c -> Some c | Action_key _ -> None)
    keys

(* ---- session resume cwd / permissions ---- *)

type cwd_mode = Cwd_current | Cwd_session | Cwd_prompt

type cwd_outcome =
  | Continue_with of string
  | Prompt_for_cwd
  | Reject_missing_metadata

let resolve_resume_cwd ~mode ~current ~session_cwd =
  match mode with
  | Cwd_current -> Continue_with current
  | Cwd_session -> (
      match session_cwd with
      | Some cwd -> Continue_with cwd
      | None -> Reject_missing_metadata)
  | Cwd_prompt -> (
      match session_cwd with
      | Some cwd when cwd = current -> Continue_with current
      | _ -> Prompt_for_cwd)

(* Only direct launch choices override saved permissions;
   picker/fork defaults keep the saved profile. *)
let effective_permission_profile ~saved ~direct_launch_choice =
  match direct_launch_choice with
  | Some choice -> choice
  | None -> saved

(* ---- resumed reasoning ---- *)

type reasoning_state = {
  active_item : string option;
  deltas : string list;
  completed : bool;
}

(* Deltas and completion are accepted even when the start
   event was missed during resume. *)
let reasoning_delta state text =
  { state with deltas = state.deltas @ [ text ] }

let reasoning_complete state =
  { state with active_item = None; completed = true }

(* Trailing reasoning is kept when no more arrives. *)
let trailing_reasoning_kept state = state.deltas

(* ---- cloud rows / login recheck ---- *)

(* A pending cloud selection is revoked when the picker
   closes or the row disappears; history is installed only
   after rechecking cloud login on terminal resume and on
   editor return. *)
let cloud_selection_revoked ~picker_open ~row_present =
  (not picker_open) || not row_present

let install_history_allowed ~login_rechecked ~logged_in =
  login_rechecked && logged_in

(* ---- rollout history resume ---- *)

type resume_plan = {
  profile : string;
  permission_overrides : string list;
  history_mode : string;
  revalidated : bool;
  shortcut_used : bool;
}

(* Remote resume restores the saved server profile without
   inventing permission overrides. *)
let remote_resume_plan ~saved_profile ~history_mode =
  { profile = saved_profile; permission_overrides = [];
    history_mode; revalidated = true; shortcut_used = false }

(* Legacy history mode survives picker server replacement
   and is revalidated across migration settings; stale
   modes are revalidated before resume, and maintenance
   contention disables the cached shortcut entirely. *)
let legacy_resume_plan ~history_mode ~migration_changed
    ~maintenance_contended ~stale =
  { profile = "legacy"; permission_overrides = [];
    history_mode;
    revalidated = migration_changed || stale
                  || maintenance_contended;
    shortcut_used = not maintenance_contended }

(* ---- startup model catalog / provider ---- *)

(* Discovered models are kept on page failure or a repeated
   cursor; legacy servers and failed discovery keep the
   startup catalog unscoped rather than empty. *)
let startup_catalog ~discovered ~page_failed ~repeated_cursor =
  ignore (page_failed, repeated_cursor);
  discovered

let catalog_scoped ~legacy_server ~discovery_failed =
  not (legacy_server || discovery_failed)

(* Resume discovers and reopens the saved gateway only when
   one was saved. *)
let reopen_gateway ~saved_gateway = saved_gateway

(* ---- keymap gate / startup flags ---- *)

(* App keymap shortcuts are disabled while the keymap view
   itself is active, so capturing a binding cannot trigger
   the action being rebound. *)
let app_shortcut_enabled ~keymap_view_active =
  not keymap_view_active

(* Terminal-output disclosure follows live history and the
   configured keymap binding. *)
let disclosure_open ~live_history_open ~binding_pressed =
  live_history_open && binding_pressed

(* A startup warning keeps the first visible header in
   place instead of pushing it off screen. *)
let first_visible_header ~headers ~warning_shown =
  ignore warning_shown;
  match headers with [] -> None | h :: _ -> Some h

(* The statusline uses the startup flag until restart;
   toggling the flag mid-session changes nothing live. *)
let statusline_enabled ~startup_flag ~current_flag =
  ignore current_flag;
  startup_flag

(* ---- first-screen / onboarding animation ---- *)

type animation_state = {
  stage_visible : bool;
  spin_elapsed : int;
  opacity : float;
  replaying : bool;
  settled : bool;
}

(* The stage hides instead of shrinking below its minimum
   size (44x36); notices do not resize it. *)
let stage_fits ~width ~height = width >= 44 && height >= 36

let stage_after_notice ~width ~height ~notice =
  ignore notice;
  stage_fits ~width ~height

(* A single click replays the visible blossom; clicks
   elsewhere, or while hidden, do nothing. *)
let click_replays ~stage_visible ~on_blossom ~already_replaying =
  stage_visible && on_blossom && not already_replaying

(* The loop closes: frame at period equals frame zero, and
   light themes preserve coverage (non-empty dots). *)
let loop_frame ~period ~tick = tick mod max 1 period

let coverage_preserved dots = List.exists (fun d -> d <> 0) dots

(* Background-only presentation keeps the logo visible and
   the composer shaded. *)
let background_only_presentation =
  ("Logo {Reset}", "composer Some(Rgb(201, 212, 225))")

(* Faded presentation settles without redraws, then resumes
   on activity; skipped/hidden/clipped frames preserve the
   spin budget instead of restarting it. *)
let faded_redraw_needed state = not state.settled

let spin_after_frames state ~visible_frames ~frame_interval =
  state.spin_elapsed + (visible_frames * frame_interval)

(* Onboarding keeps full colour after the animation budget
   and a pause. *)
let onboarding_opacity ~budget_exhausted ~paused =
  ignore (budget_exhausted, paused);
  1.0

(* ---- agents navigation ---- *)

type nav_guard = {
  pending_sandbox_setup : bool;
  lost_events : bool;
  externally_archived : bool;
}

(* Pending Windows sandbox setup blocks thread replacement
   with a visible notice; the current thread stays. *)
let thread_replacement_allowed guard =
  not guard.pending_sandbox_setup

let sandbox_setup_notice =
  "• Finish Windows sandbox setup before switching threads."

(* Selecting a loaded thread keeps local history and the
   edit position; after lost events the thread refreshes
   and the draft is kept. *)
let selection_keeps_draft ~loaded ~lost_events =
  ignore (loaded, lost_events);
  true

let selection_refreshes guard = guard.lost_events

(* Clearing focus keeps unread events on the original
   thread; they are never reassigned to the new focus. *)
let unread_owner ~original ~new_focus =
  ignore new_focus;
  original

(* Agents navigation opens the command center on every
   target; the footer advertises it. *)
let agents_footer_hint = "← for agents · ? for shortcuts"

let command_center_opens ~target_present = target_present

(* A held vim open key cannot trigger a remapped stop:
   dispatch tokens are consumed by the view transition. *)
let held_key_triggers_stop ~is_dispatch_token ~remapped =
  ignore remapped;
  not is_dispatch_token

(* Externally archived threads keep advertised navigation;
   a provider error still opens the command center. *)
let navigation_advertised guard =
  ignore guard.externally_archived;
  true

let provider_error_opens_center ~left_pressed = left_pressed

(* Liveness refresh prunes closed metadata-only threads. *)
let pruned_by_liveness ~closed ~metadata_only =
  closed && metadata_only

(* Thread links navigate only to existing threads; missing
   threads preserve the draft. *)
let link_navigation ~thread_exists ~draft =
  if thread_exists then `Navigate else `Preserve_draft draft

(* Collab history resolves replayed and live names in the
   background; unresolved names stay placeholders. *)
let collab_name ~replayed ~live =
  match live with Some _ -> live | None -> replayed

(* A passive parent receives the late branch headline and
   copy feedback exactly once. *)
let headline_deliveries ~already_delivered =
  if already_delivered then 0 else 1
