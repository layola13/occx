(* App startup-frame / transcript decision state (tui
   support round 8 line A, 2026-12-27).  Semantic 1:1
   decision surfaces for the app fresh-sparkle,
   startup-frame, startup-prompts, startup-warnings,
   model-welcome, empty-state, conversation-width,
   local-command-scroll, resize-reflow, transcript-export,
   transcript-composer and statusline-picker clusters;
   form not copied.  Fail-open first: the sparkle/logo
   shows only on a confirmed empty untouched task and any
   real input or work consumes it, a picker change arms
   it only when confirmed at application, startup
   warnings deduplicate without swallowing a recurrence
   after clearing, keymap bindings validate before any
   save/apply, transcript export excludes hidden review
   prompts and nested duplicates and a file replacement
   needs explicit consent for the exact resolved path
   (a redirected directory or changed file is rejected),
   statusline discovery starts a reader only on explicit
   selection and its warning never carries RPC details,
   and a dismissed setup never contacts the server.
   Snapshot-golden entries are pinned on state/wording
   only; the golden format stays frozen.  Registered
   unwired gap: the live app loop does not yet delegate
   to this module end to end, so the live-wired count is
   0 while the executable pin count is 86 (pin/live
   double count, never mixed).  ococ overlap registered
   only; no replacement. *)

let contains hay needle =
  let n = String.length needle and h = String.length hay in
  let rec go i =
    i + n <= h && (String.sub hay i n = needle || go (i + 1))
  in
  n = 0 || go 0

let count_occurrences hay needle =
  let n = String.length needle and h = String.length hay in
  let rec go i acc =
    if i + n > h then acc
    else if String.sub hay i n = needle then go (i + n) (acc + 1)
    else go (i + 1) acc
  in
  if n = 0 then 0 else go 0 0

let dedup xs =
  let rec go seen = function
    | [] -> []
    | x :: rest ->
        if List.mem x seen then go seen rest
        else x :: go (x :: seen) rest
  in
  go [] xs

(* ---- fresh sparkle / empty-state logo gates ---- *)

type task_origin =
  | Fresh_empty
  | Empty_resume
  | Fork
  | Replay
  | Initial_prompt
  | Parent_owned

(* Only a confirmed empty new task shows the sparkle;
   resume/fork/replay/initial-prompt/parent-owned never
   do, and any consumption ends it for good. *)
let sparkle_visible ~origin ~confirmed ~untouched ~consumed =
  origin = Fresh_empty && confirmed && untouched
  && not consumed

type sparkle_input =
  | Read_only_command
  | Mention_command
  | Typed_draft
  | Inserted_draft
  | Paste
  | Turn_or_review
  | Overlay_or_chord
  | Disconnected_routed_input

(* Commands may precede the sparkle and a read-only
   command can return to active stars, but a mention,
   typed/inserted draft, paste, real work, or input
   routed while disconnected consumes the opportunity.
   Overlays, shortcuts and key chords leave it untouched. *)
let sparkle_consumed_by = function
  | Read_only_command | Overlay_or_chord -> false
  | Mention_command | Typed_draft | Inserted_draft | Paste
  | Turn_or_review | Disconnected_routed_input -> true

(* Only a confirmed picker model change arms the sparkle:
   escape, ctrl-c, picking the same model, an automatic
   update while the picker is open, or an old task do not.
   Confirmation happens at application time, so an
   automatic update in between is rechecked. *)
let sparkle_armed ~confirmed_at_application ~model_changed
    ~untouched_task =
  confirmed_at_application && model_changed && untouched_task

let logo_visible ~ordinary_composer ~has_history
    ~submitted_once =
  ordinary_composer && not has_history && not submitted_once

(* ---- startup frame / getting started ---- *)

(* Getting-started disappears on first submission but
   survives startup notices until a queued command runs. *)
let getting_started_visible ~submitted ~queued_command_ran =
  not submitted && not queued_command_ran

(* Owned startup hides the tip in the transcript and
   preserves loading until resume replay is applied;
   visible decisions/overview render before pending
   events, and inline startup renders with pending
   history instead of blocking on it. *)
let startup_tip_in_transcript ~owned = not owned

let startup_loading ~owned ~replay_applied =
  owned && not replay_applied

let startup_renders_before_pending ~owned ~has_decision =
  owned && has_decision

(* ---- startup prompts: skill-load warnings ---- *)

(* Relative add-dirs resolve against the base; absolute
   entries pass through unchanged. *)
let resolve_add_dir ~base dir =
  if String.length dir > 0 && dir.[0] = '/' then dir
  else base ^ "/" ^ dir

(* Skill-load warning state: repeats for an active path
   are suppressed until cleared; a new message for the
   active path displays, and after an error clears the
   same warning re-emits (recurrence is never swallowed). *)
type skill_warning = { path : string; message : string }

let skill_warning_shown ~active ~cleared_since warning =
  match active with
  | None -> true
  | Some current ->
      cleared_since || current.path <> warning.path
      || current.message <> warning.message

(* ---- startup warnings ---- *)

(* Deprecation delivery deduplicates the retained
   transcript: the same notice lands once, updated
   guidance still lands. *)
let warning_delivery ~retained notice =
  if List.mem notice retained then retained
  else retained @ [ notice ]

(* MCP startup summary counts every server and names
   only the sign-in subset. *)
let mcp_summary ~servers ~sign_in =
  Printf.sprintf "MCP · %d servers, %d sign-in required"
    (List.length servers) (List.length sign_in)

(* Startup warnings wait for the splash, then coalesce
   with full details (never dropped, never duplicated). *)
let warnings_released ~splash_done ~queued =
  if splash_done then dedup queued else []

(* ---- model welcome / offers ---- *)

(* An intro retires on a successor model or at midnight
   Pacific, whichever comes first. *)
let intro_active ~has_successor ~past_midnight_pacific =
  not has_successor && not past_midnight_pacific

(* Offers respect version family and supported efforts:
   a custom model or an unsupported effort gets no offer. *)
let offer_eligible ~family_matches ~effort_supported
    ~is_custom =
  family_matches && effort_supported && not is_custom

(* Fresh and resumed trials accept only a visible action;
   restored threads preserve effort and require an
   enterprise opt-in before any upgrade applies. *)
let trial_accepted ~action_visible = action_visible

let restored_upgrade_applies ~enterprise_opt_in
    ~effort_preserved =
  enterprise_opt_in && effort_preserved

(* New threads follow access but preserve a deliberate
   choice over any default. *)
let new_thread_pick ~deliberate ~access_default =
  match deliberate with
  | Some _ -> deliberate
  | None -> access_default

(* ---- conversation width ---- *)

(* The cap narrows the pane/frame without moving it or
   resizing the terminal; a dialog stays centered over
   the capped backdrop. *)
let capped_width ~terminal ~cap =
  if cap <= 0 then terminal else min terminal cap

let centered_offset ~backdrop ~dialog =
  max 0 ((backdrop - dialog) / 2)

(* ---- local command scroll / reading anchor ---- *)

(* Local commands, inline errors, settings confirmations
   and save failures reveal their history output; modals
   and background insertions preserve the reading anchor;
   a copy shortcut reveals feedback without touching the
   draft; a dynamic service-tier command returns to the
   latest rows. *)
let reveals_output ~is_local_command ~is_error =
  is_local_command || is_error

let anchor_preserved ~modal_open ~background_insert =
  modal_open || background_insert

(* Keymap daemon validates before saving or applying:
   an invalid binding is neither saved nor applied. *)
let keymap_applied ~valid = valid
let keymap_saved ~valid = valid

(* ---- resize reflow / scrollback cap ---- *)

(* Configured scrollback is preserved beyond the visible
   viewport; an explicitly unlimited history stays
   unlimited; a capped reflow prepends a transcript
   notice (counting its wrapped rows) without changing
   the transcript, except a one-row cap preserves the
   conversation instead of the notice.  Refill loads
   older pages only for an underfilled row cap. *)
let retained_rows ~cap ~available =
  if cap <= 0 then available else min cap available

let reflow_notice ~cap ~truncated =
  truncated && cap > 1

let refill_loads_older ~cap ~filled =
  cap > 0 && filled < cap

(* ---- transcript export ---- *)

(* Export excludes hidden review prompts and nested
   duplicates, captures streamed markdown once without
   ending the stream, and preserves messages/activity. *)
let export_rows rows =
  dedup
    (List.filter
       (fun r -> not (contains r "hidden-review:"))
       rows)

let stream_continues_after_export = true

(* A transcript file requires explicit replacement of
   the resolved path; a redirected directory or a file
   changed since resolution is rejected outright. *)
let replacement_allowed ~explicit ~same_resolved_path
    ~redirected ~changed_since_resolve =
  explicit && same_resolved_path && not redirected
  && not changed_since_resolve

(* ---- transcript composer / analytics ---- *)

(* Interleaved warnings/notices preserve the answer and
   their order in transcript and reflow; analytics
   preserves the draft and view, keeps queued/late
   startup history out of the overlay, and a transcript
   flag off preserves the viewer and backtracking. *)
let interleaved_preserved rows = dedup rows

let analytics_overlay_rows rows =
  List.filter
    (fun r ->
      not
        (contains r "queued-startup:"
        || contains r "late-startup:"))
    rows

(* ---- statusline picker / discovery ---- *)

(* A quick second Enter opens the picker without
   selecting; create after dismissing setup is ignored
   and never contacts the server; a disconnect leaves
   the item editor open. *)
let second_enter_selects = false
let create_after_dismiss_contacts_server = false
let editor_open_after_disconnect = true

(* Discovery keeps the highlight across batches, starts
   a reader only on explicit selection, and shows a
   bounded warning that never carries RPC details. *)
let discovery_reader_started ~explicit_selection =
  explicit_selection

let discovery_warning =
  "Status line provider discovery is unavailable."

let warning_leaks_rpc_details warning =
  contains warning "credentials"
  || contains warning "private"
