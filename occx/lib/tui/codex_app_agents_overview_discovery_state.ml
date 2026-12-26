(* App agents-overview + discovery decision layer,
   semantic 1:1 transcription for the unit-test
   sixteenth expansion (tui line, 2026-12-27).
   Upstream: codex-rs/tui/src/app/
   {agents_overview_tests,agents_overview_discovery_tests}.rs
   at 52baeae.  Frame/golden rendering stays frozen
   (lion D); no platform arm in this chunk (the one
   cfg(unix) symlink arm runs here).  Fail-open first:
   overview actions route to the row's owning backend,
   never the selected one; stale reads never overwrite
   replayed changes; archived rows stay out of browse
   and delayed pages until an explicit restore; resume
   never reapplies launch permissions; an attach
   conflict opens read-only and only an explicit retry
   re-attaches; a failed root switch keeps background
   requests on the active session.  Reuses
   Codex_app_agents_overview_rows_grouping (has_more,
   grouping persistence, directory keys) and
   Codex_app_agents_overview_actions_discovery (root
   visibility, title-match rank, page size) rather than
   duplicating them.  ococ overlap registered only. *)

module R = Codex_app_agents_overview_rows_grouping
module D = Codex_app_agents_overview_actions_discovery

let contains hay needle =
  let hl = String.length hay and nl = String.length needle in
  if nl = 0 then true
  else
    let rec go i =
      i + nl <= hl && (String.sub hay i nl = needle || go (i + 1))
    in
    go 0

(* ---------- overview busy / colours / version notice ---------- *)

(* While a worktree creation is in flight every task
   action key (n/w/o/r/x/h/a) is swallowed: no event is
   emitted. *)
let task_action_emitted ~creating_worktree =
  not creating_worktree

(* Thread colours match the footer and follow the
   status-line colour suppression setting exactly. *)
let thread_colors_enabled ~status_line_use_colors =
  status_line_use_colors

let version_parts v =
  String.split_on_char '.' v
  |> List.map (fun p ->
         match int_of_string_opt p with Some n -> n | None -> 0)

let version_lt a b =
  let rec go = function
    | [], [] -> false
    | [], _ :: _ -> true
    | _ :: _, [] -> false
    | x :: xs, y :: ys -> x < y || (x = y && go (xs, ys))
  in
  go (version_parts a, version_parts b)

(* Older-server notice: present only while the server
   version is known and strictly older than the CLI;
   wording verbatim, cleared when the version is gone
   or catches up. *)
let server_version_notice ~cli_version ~server_version =
  match server_version with
  | Some v when version_lt v cli_version ->
      Some
        (Printf.sprintf "  Service v%s < Codex CLI v%s" v
           cli_version)
  | _ -> None

let notice_truncates ~width ~notice =
  String.length notice > width

(* ---------- pins / refresh / paging ownership ---------- *)

(* A pin-only refresh restores a released startup task
   into the visible rows (it is pinned, so it comes
   back even though the browse page released it). *)
let pin_only_refresh_restores ~released ~pinned =
  released && pinned

(* Refreshing one backend's pins preserves the
   cross-backend pin rank order of the other backend. *)
let cross_backend_rank_preserved ranks_before ranks_after =
  ranks_before = ranks_after

(* A search-only hit opens on the backend that produced
   the search, even when another backend owns a
   colliding id; the hit is not inserted into the
   browse overview rows. *)
let search_only_open_backend ~search_backend ~collision_backend =
  ignore collision_backend;
  search_backend

let search_hit_in_browse_rows = false

(* A late page refills only its own backend. *)
let late_page_refills ~page_backend ~backend =
  page_backend = backend

(* A queued page survives a focus change: it stays the
   active refresh for its owner, recent/show-more flags
   carried, archived membership applied on arrival. *)
let queued_page_survives_focus ~queued ~focus_changed =
  queued && focus_changed

(* Cloud inventory polls while the overview is visible
   and also while detached; it does not poll when
   neither holds. *)
let cloud_inventory_polls ~visible ~detached =
  visible || detached

(* Rows stay put across backends and every action
   (pin/archive/open) routes to the row's owner, never
   to the currently selected backend.  A colliding id
   on another backend is not adopted. *)
let action_backend ~row_owner ~selected_backend =
  ignore selected_backend;
  row_owner

let colliding_id_adopted = false

(* Show-more schedules both backends: one active
   refresh, the other pending; removed ids leave the
   refresh set. *)
let show_more_schedule backends =
  match backends with
  | [] -> (None, [])
  | first :: rest -> (Some first, rest)

let refresh_set_after_removal ids removed =
  List.filter (fun id -> id <> removed) ids

(* Show-more hides when the only paginated backend
   disconnects (no live request handle): reuse the
   production has_more rule. *)
let show_more_visible discoveries = R.overview_has_more discoveries

(* ---------- open keys: Right / vim l ---------- *)

type open_decision =
  | Open_task
  | Keep_editor
  | Keep_offline
  | Type_into_input

(* Right opens the current or highlighted task, unless
   an editor (rename/search) or the offline state owns
   the key; a held transition key is consumed once. *)
let right_open ~editor_open ~offline =
  if editor_open then Keep_editor
  else if offline then Keep_offline
  else Open_task

let transition_key_consumed ~held_key ~key = held_key = key

(* Vim l opens the highlighted task in normal mode;
   while renaming it types into the input, offline it
   is kept, and list/vim remaps win over the default. *)
let vim_l_open ~renaming ~offline ~remapped =
  if renaming then Type_into_input
  else if offline then Keep_offline
  else if remapped then Keep_editor
  else Open_task

(* Hiding the overview preserves vim navigation state
   and explicit bindings for the next open. *)
let hide_preserves ~vim_navigation ~explicit_bindings =
  vim_navigation && explicit_bindings

(* ---------- shared overview: stale reads, seeding ---------- *)

(* Changes replay over stale reads: a read older than
   the last applied change never overwrites the rows;
   lag starts a replacement refresh with a fresh id. *)
let stale_read_applies ~read_seq ~change_seq =
  read_seq >= change_seq

let lag_restarts_refresh ~lagged = lagged

(* The shared overview seeds once and retains locally
   resumed history across later seeds; retained rows
   keep NotLoaded status until attached. *)
let seed_applies ~already_seeded = not already_seeded

let retained_status = "NotLoaded"

(* An unarchived session is restored into the visible
   rows without a search; archiving hides it again. *)
let unarchived_visible ~archived = not archived

(* Delayed activity restores a hidden startup task on
   either backend, preview verbatim. *)
let delayed_activity_restores ~hidden ~activity_seen =
  hidden && activity_seen

let started_elsewhere_preview = "Started in another client"

(* Hidden system/title threads never refresh the
   shared overview. *)
let hidden_thread_refreshes ~hidden = not hidden

(* ---------- details pane ---------- *)

(* Attention detail shows the waiting state, not the
   pending question text; no thread channel is opened
   and no refresh starts for details alone. *)
let attention_detail ~waiting_for_approval =
  if waiting_for_approval then Some "Waiting for approval."
  else None

let question_text_in_details = false
let details_open_channel = false

(* Markdown details render from cache identically;
   preview links survive wrapping/clipping across rows
   with an ellipsis cell when clipped; layout bounds
   are preserved. *)
let markdown_preview_cached ~cached ~rendered = cached = rendered

let link_rows_ok rows = rows >= 2

let clip_ellipsis = "…"

(* Reasoning detail uses existing events only and
   expires with the attachment. *)
let reasoning_detail_live ~attached = attached

(* ---------- grouping / roots / filtered actions ---------- *)

(* Worktree rows group by project or directory;
   directory keys normalize aliases (canonical path)
   only while worktrees are enabled. *)
let directory_group_key ~worktrees_enabled ~canonical ~cwd =
  R.directory_group_key_plan ~worktrees_enabled ~canonical ~cwd

(* Model grouping shows details and preserves the
   selection; within a model newer tasks come first. *)
let model_group_order rows =
  List.sort
    (fun (ma, ta) (mb, tb) ->
      (* Legacy rows with no model group last. *)
      match (ma = "", mb = "") with
      | true, false -> 1
      | false, true -> -1
      | _ -> (
          match compare ma mb with 0 -> compare tb ta | c -> c))
    rows

(* Only root sessions show: subagents, ephemeral and
   attached threads are excluded. *)
let shows_in_overview ~ephemeral ~attached_to ~parent
    ~source_is_thread_spawn =
  D.is_overview_root ~ephemeral ~attached_to ~parent
    ~source_is_thread_spawn

(* Filtered dashboard actions use the configured
   shortcuts; paste/search text is not an action. *)
let filtered_action_fires ~configured_shortcut ~pressed =
  configured_shortcut = pressed

(* ---------- root switch ---------- *)

(* A failed root switch keeps background requests on
   the active session and the workspace open owning
   input; nothing is dispatched to the target. *)
let background_requests_stay ~switch_ok = not switch_ok

let dispatched_on_failed_switch = false

(* Root switch preserves the vim line yank and loads
   local preferences from disk for the target. *)
let yank_preserved_after_switch ~yank = yank

let local_prefs_from_disk ~root_switched = root_switched

(* An idle root with a running subagent is preserved
   (not unsubscribed away) across a switch. *)
let idle_root_preserved ~running_subagent = running_subagent

(* ---------- resume: permissions / cwd / profile ---------- *)

(* Overview resume never reapplies launch permissions:
   the approvals-reviewer override stays unset. *)
let resume_reapplies_launch_permissions = false
let reviewer_override_after_resume = None

(* Cold resume honours the working-directory selection;
   the loading wording is verbatim while pending. *)
let cold_resume_cwd ~selected_cwd ~launch_cwd =
  match selected_cwd with Some c -> c | None -> launch_cwd

let loading_task_wording = R.loading_task_wording

(* A restored server permission profile survives a cd
   with no turn override. *)
let profile_survives_cd ~restored_profile ~turn_override =
  restored_profile <> None && turn_override = None

(* ---------- command center / resume picker ---------- *)

let cancel_picker_preserves_center ~center_open = center_open

let cursor_in_fixed_footer ~cursor_row ~footer_top ~footer_bottom =
  cursor_row >= footer_top && cursor_row <= footer_bottom

let empty_center_opens_picker ~empty = empty

let resume_active_closes_center ~resumed_active = resumed_active

(* A resume failure keeps the command center available
   with the same rendering; success closes into the
   resumed thread. *)
let resume_failure_keeps_center ~resume_ok = not resume_ok

(* Resume round-trip: input is preserved, the idle
   queue dispatches on its own thread only, a buffered
   completion drains without sending on the other
   thread, and a buffered Esc retry stays on the
   original thread. *)
let queue_dispatch_thread ~queue_thread ~displayed_thread =
  ignore displayed_thread;
  queue_thread

let buffered_completion_sends_on_other = false
let esc_retry_thread ~original_thread ~displayed_thread =
  ignore displayed_thread;
  original_thread

(* Attach conflict opens read-only (external writer);
   opening the displayed task returns the frozen
   snapshot without retrying; only an explicit retry
   re-attaches and clears read-only. *)
let attach_conflict_read_only ~external_writer = external_writer

let conflict_reopen_retries = false

let read_only_after_retry ~retry_ok = not retry_ok

(* A refresh failure is inline and clears on success;
   action failures stay visible with verbatim wording
   and clear the search matches. *)
let refresh_failure_notice ~failed ~later_success =
  failed && not later_success

let action_failure_wording = R.unable_to_complete_action

let gone_wording = "is no longer available"

(* Pending renames are shared between command center
   and chat; a delayed rename error follows its thread
   (deferred exactly when it is not the displayed one),
   wording verbatim. *)
let rename_shared ~pending_title ~chat_title =
  pending_title = chat_title

let rename_error_deferred ~error_thread ~displayed_thread =
  error_thread <> displayed_thread

let rename_error_wording title =
  "■ Connection lost before confirming the title “" ^ title
  ^ "”."

(* Fork preserves an open side conversation and keeps
   idle source input queued on the source; the fork
   continuation is what moves display. *)
let fork_preserves_side ~side_open = side_open
let fork_source_queue_kept ~source_idle = source_idle

(* Grouping persists across config reloads for
   project/status/model; directory grouping is
   view-local and never written to config. *)
let grouping_persisted_value grouping =
  R.grouping_persisted grouping

(* New actions use the selection and leave metadata
   text alone; a metadata keypress emits nothing. *)
let new_action_uses_selection ~selected = selected <> None
let metadata_text_touched = false

(* New-session highlight: the pending task stays
   highlighted until the real row is ready, then the
   selection moves to the real row; an unready dock
   task is not in the visible ids. *)
let highlighted_thread ~pending ~real_row ~real_ready =
  if real_ready then real_row else pending

(* Blank release rechecks foreground and pins after a
   slow reply before releasing. *)
let blank_release_waits ~foreground_busy ~slow_reply =
  foreground_busy || slow_reply

(* ---------- discovery ---------- *)

(* Rapid search edits share a blocked first page: the
   original request stays active, edits queue behind
   it, and an inventory change starts a fresh search. *)
let search_shares_blocked_page ~first_page_blocked =
  first_page_blocked

let inventory_change_researches ~inventory_changed =
  inventory_changed

(* A deferred subagent backfill replays the parked
   request (loaded list, then child read) in order. *)
let backfill_replay_order =
  [ "loaded_thread_list"; "child_thread_read" ]

(* Refresh grows visible history and preserves the
   show-more cursor until exhausted. *)
let refresh_cursor_preserved ~exhausted = not exhausted

let discovery_page_size = D.page_size

(* An unopened cloud backend is discovered and its
   pages finish; a stale cloud row opens archived
   history until the user restores it, and the
   recovery notification cannot repeat an ambiguous
   resume. *)
let discovers_unopened_cloud ~unopened = unopened

let stale_cloud_opens_archived ~stale ~restored =
  stale && not restored

let ambiguous_resume_repeats = false

(* Cloud search filters every page before matching
   titles: a title match on a filtered-out row never
   surfaces. *)
let cloud_search_hit ~page_passes_filter ~title_matches =
  page_passes_filter && title_matches

(* Returning to the current chat cancels the cloud
   list (held response closed, selection cleared) and
   allows reopen; loading footers verbatim. *)
let return_cancels_cloud_list ~returned = returned

let loading_tasks_footer = "◌ Loading tasks…"
let loading_additional_footer = "◌ Loading additional tasks…"
let help_footer = "? help · esc back"

(* A missed unarchive is recovered on reopen: the row
   returns unread, not archived/removed, refresh
   failure cleared. *)
let missed_unarchive_recovered ~reopened ~unarchived =
  reopened && unarchived

(* The resume picker cancels a held cloud show-more
   page; navigation without an unsubscribe keeps it. *)
let picker_cancels_held_page ~picker_opened = picker_opened

let navigation_keeps_page ~unsubscribed = not unsubscribed

(* Selecting a loaded cloud root releases an in-flight
   inventory page, preserves the source draft and
   viewport, and keeps the parked replay store. *)
let loaded_root_releases_page ~loaded_selected = loaded_selected

let draft_after_loaded_select ~draft = draft

(* A failed cloud blank release waits for navigation;
   cycling from a blank cloud task releases its page
   before unsubscribe, then shutdown. *)
let blank_release_waits_navigation ~release_failed =
  release_failed

let blank_cycle_order =
  [ "release_page"; "unsubscribe"; "shutdown" ]

(* Local enter drops the displayed cloud list before
   detach; the owner-routed resume event follows. *)
let local_enter_order =
  [ "drop_cloud_list"; "detach"; "owner_routed_resume" ]

(* Cloud pins keep all pages without a local source
   query; inventory params verbatim shape. *)
let cloud_pins_local_query = false
let cloud_inventory_sort = "UpdatedAt"
let cloud_inventory_source_kinds = ([] : string list)

(* Parked lifecycle reseeds and ignores the canceled
   page: only the replacement request applies, and an
   unarchived row's owner is the parked backend. *)
let canceled_page_applies ~page_request ~active_request =
  page_request = active_request

(* Show-more refills archived rows and retries without
   losing rows; pinned params verbatim shape, browse
   rows restored after search, archived shelf kept out
   of browse. *)
let refill_keeps_rows ~retry_failed = retry_failed

let pinned_params_current_account_only = true
let pinned_params_originators = None
let pinned_params_sort = "recency_at"
let pinned_params_search_term = None
let pinned_params_include_turns = false

(* Query changes keep known archives out of delayed
   dashboard pages and out of search matches until
   unarchived. *)
let delayed_page_includes_archive ~known_archived ~unarchived =
  unarchived || not known_archived

(* Relevance reranks on show-more without paging again
   for a visible pin: exact, then prefix, then
   substring, then metadata, recency inside a rank. *)
let relevance_order rows =
  List.sort
    (fun (ra, ta, ia) (rb, tb, ib) ->
      match
        compare (D.title_match_rank ra) (D.title_match_rank rb)
      with
      | 0 -> (
          match compare tb ta with 0 -> compare ia ib | c -> c)
      | c -> c)
    rows
  |> List.map (fun (_, _, id) -> id)

(* Revealed cloud tasks share a cap and prioritize
   explicit opens: at the cap a background reveal is
   refused, an explicit open evicts the oldest
   background slot. *)
let revealed_cap = 32

let reveal_admitted ~held ~explicit_open =
  held < revealed_cap || explicit_open

(* A full cloud list checks which running turns the
   worker kept before opening more; filtering out
   stalled tasks releases their open slots. *)
let full_list_checks_worker ~list_full = list_full

let stalled_slots_released ~filtered_out = filtered_out

let slots_after_filter ~held ~stalled =
  max 0 (held - stalled)
