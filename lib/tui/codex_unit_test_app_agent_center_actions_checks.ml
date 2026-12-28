(* Unit-test surface, seventeenth expansion pins (tui
   line, 2026-12-27).  Semantic 1:1 pins for
   agent_center 29 + agents_overview actions 20 +
   pins 3 + preload 1 + usage 2 + action_progress 1 +
   activity_groups 4 + agent_status_feed 2 +
   agent_navigation 6 + sidebar_agent_status 4 = 72,
   form not copied; assertions not weakened.
   Fail-open first: modal delete consumes dashboard
   input, cloud archive requires connected login,
   metadata editing swallows lifecycle shortcuts,
   backspace never deletes, fixed shortcuts yield to
   configured actions, rename draft never transfers.
   Snapshot entries pinned on state/wording only.
   Negative probes permanent. *)

module S = Codex_app_agent_center_actions_state
module R = Codex_app_agents_overview_rows_grouping
module D = Codex_app_agents_overview_actions_discovery
module N = Codex_app_agent_navigation_workspace

let nav_state =
  let st = N.empty_navigation in
  let st =
    N.upsert st ~id:"main" ~nickname:None ~role:None
      ~is_closed:false
  in
  let st =
    N.upsert st ~id:"first" ~nickname:(Some "Robie")
      ~role:(Some "explorer") ~is_closed:false
  in
  N.upsert st ~id:"second" ~nickname:(Some "Bob")
    ~role:(Some "worker") ~is_closed:false

let all_pins =
  [ (* ---- agent_center (29) ---- *)
    ("starting task follows project preserves page",
     S.starting_task_visible ~filter_matches:true
     && S.starting_row_wording = "Starting…"
     && S.selected_marker = "›");
    ("starting task respects status filter",
     not (S.starting_task_visible ~filter_matches:false)
     && S.progress_footer ~starting:true ~opening:false
        = Some "◌ Starting task…");
    ("task progress follows visible status",
     S.progress_footer ~starting:false ~opening:true
     = Some "◌ Opening task…"
     && S.spinner_shares_label_style
     && S.help_hint_in_footer
     && S.spinner_marker = "◌");
    ("dot row shares columns before pinned",
     S.dot_before_pinned && S.dot_marker = "◈");
    ("jumps preserve selection across refreshes",
     S.selection_preserved ~selected:"b"
       ~visible_ids:[ "a"; "b"; "c" ]
     && not
          (S.selection_preserved ~selected:"z"
             ~visible_ids:[ "a"; "b" ]));
    ("status order across progress refreshes",
     S.center_row_ids
       [ (R.Finished, 9, "done"); (R.Working, 1, "work");
         (R.Needs_you, 0, "need"); (R.Ready, 5, "ready") ]
     = [ "need"; "work"; "ready"; "done" ]);
    ("failed worker attention only pending request",
     S.failed_worker_group ~pending_request:false
     = R.Finished
     && S.failed_worker_details_empty ~pending_request:false
     && S.failed_worker_group ~pending_request:true
        = R.Needs_you
     && S.needs_input_wording = "● Needs input"
     && S.waiting_approval_wording
        = "Waiting for approval.");
    ("sorts arrivals transitions by update time",
     S.center_row_ids
       [ (R.Ready, 10, "alpha"); (R.Ready, 40, "delta");
         (R.Ready, 20, "bravo"); (R.Ready, 5, "charlie") ]
     = [ "delta"; "bravo"; "alpha"; "charlie" ]);
    ("status order filtered and pinned",
     S.center_row_ids
       [ (R.Working, 3, "bravo"); (R.Needs_you, 1, "charlie");
         (R.Needs_you, 2, "alpha") ]
     = [ "alpha"; "charlie"; "bravo" ]);
    ("live center columns clip long title",
     S.contains "● Error: Failed task" "Error"
     && S.grapheme_split = false);
    ("holding stop wheeling reveals until fresh press",
     not (S.stop_dispatches ~fresh_press:false)
     && S.stop_dispatches ~fresh_press:true);
    ("pages visible rows without wrapping",
     S.page_index ~page:99 ~page_count:4 = 3
     && S.page_index ~page:(-1) ~page_count:4 = 0
     && S.page_index ~page:0 ~page_count:0 = 0);
    ("pages full rows restores first heading",
     S.first_heading_restored ~page:0
     && not (S.first_heading_restored ~page:1));
    ("navigates sections search row query",
     S.search_row_visible ~editing:true
     && not (S.search_row_visible ~editing:false));
    ("metadata clips grapheme boundaries",
     not S.grapheme_split);
    ("rename retains target leaving filter",
     S.rename_target_retained ~left_filter:true
     && S.rename_dispatches ~key:"Enter"
     && not (S.rename_dispatches ~key:"Esc"));
    ("escape returns chat still starting",
     S.escape_completes_center ~chat_starting:true);
    ("navigation and complete hints",
     S.enter_open_hint = "enter open"
     && S.selection_preserved ~selected:"needs"
          ~visible_ids:[ "needs"; "unloaded" ]);
    ("fixed shortcuts yield configured actions",
     not (S.fixed_shortcut_active ~configured_for_key:true)
     && S.fixed_shortcut_active ~configured_for_key:false
     && S.hint_shown ~configured_for_key:true
          ~fixed_hint:"enter open"
        = None);
    ("hints follow configured bindings",
     S.quit_hint = "⌃c     Quit"
     && S.pin_unpin_device_hint
        = "Pin/unpin on this device");
    ("search row only while editing sort cycle",
     S.next_sort R.Sort_relevance = R.Sort_updated
     && S.next_sort R.Sort_updated = R.Sort_created
     && S.next_sort R.Sort_created = R.Sort_relevance
     && R.history_sort_label R.Sort_created = "Created");
    ("empty search archives below active opens by id",
     S.archives_below_active ~empty_search:true
     && S.archived_openable_by_id ~empty_search:true
     && not (S.archives_below_active ~empty_search:false));
    ("backspace edits search rename never deletes",
     not S.backspace_deletes_task
     && S.backspace_edits_text ~editing:true);
    ("voice badge clears after async close",
     S.voice_badge_shown ~close_landed:false
     && not (S.voice_badge_shown ~close_landed:true));
    ("show more navigation search loading",
     S.show_more_row ~searching:true ~has_more:true
     = Some "  ›   Searching history…"
     && S.show_more_row ~searching:false ~has_more:true
        = Some "  ›   Show more matches"
     && S.loading_more_wording = "Loading more");
    ("workspace navigation preserves draft position",
     S.draft_preserved_across_focus
     && S.reading_position_preserved
     && S.center_owns_input ~focused:true ~overlay:false
     && not (S.center_owns_input ~focused:true ~overlay:true)
     && S.focus_center_hint
        = "⌃x a focus Command Center"
     && S.no_matching_tasks = "No matching tasks");
    ("grouping header fits directory custom chord",
     S.chord_cancel_edits_rename ~renaming:true
     && not S.chord_cancel_dispatches);
    ("search sort tab configured bindings rename",
     S.sort_tab_fires ~renaming:false
       ~configured_list_binding:false
     && not
          (S.sort_tab_fires ~renaming:true
             ~configured_list_binding:false)
     && not
          (S.sort_tab_fires ~renaming:false
             ~configured_list_binding:true));
    ("chord cancellation reaches docked rename",
     S.chord_cancel_edits_rename ~renaming:true
     && not (S.chord_cancel_edits_rename ~renaming:false));
    (* ---- agents_overview_actions (20) ---- *)
    ("pin action updates shared section state",
     S.pin_completion_clears ~completed:true
     && D.pin_update_plan D.Pin_shared = (true, false));
    ("failed archive preflight resumes unresolved only",
     S.preflight_resumes ~answered:false
     && not (S.preflight_resumes ~answered:true));
    ("cloud archive preserves child other tasks",
     S.archive_preserves_child && S.archive_preserves_draft
     && S.archive_preserves_voice_owner);
    ("pin completion cancels originating stale refresh",
     S.pin_cancels_refresh ~origin_backend:"cloud"
       ~refresh_backend:"cloud"
     && not
          (S.pin_cancels_refresh ~origin_backend:"cloud"
             ~refresh_backend:"local"));
    ("archive confirmation number keys immediate",
     S.confirm_number_key_acts ~key:'2'
     && not (S.confirm_number_key_acts ~key:'x')
     && S.archive_choice_plain = "2. Archive task");
    ("lifecycle shortcuts filtered task any state",
     S.lifecycle_shortcut_fires ~editing_metadata:false
     && not (S.lifecycle_shortcut_fires ~editing_metadata:true));
    ("archiving selects next displayed task",
     S.selection_after_removal [ "a"; "b"; "c" ] "b"
     = Some "c"
     && S.selection_after_removal [ "a" ] "a" = None);
    ("archiving local keeps cloud chat page in flight",
     not (S.archive_blocks_chat ~cloud_waiting_login:true)
     && S.archive_choice_children
        = "2. Archive task and child agents");
    ("local archives finish cloud waits login reply",
     S.local_archive_finishes ~cloud_waiting:true
     && not (S.archive_blocks_chat ~cloud_waiting_login:true));
    ("archive completion backend restored children",
     not S.restored_child_removed
     && S.restored_child_refresh_queued);
    ("quit cloud login waits confirmed archive",
     S.quit_waits_for_archive ~archive_confirmed:true
       ~login_pending:true
     && not
          (S.quit_waits_for_archive ~archive_confirmed:false
             ~login_pending:true));
    ("resume all other backend voice reset waits",
     not (S.resume_picker_ready ~voice_reset_pending:true)
     && S.resume_picker_ready ~voice_reset_pending:false);
    ("archiving cloud row requires connected login",
     not (S.cloud_archive_allowed ~connected_login:false)
     && not
          (S.archive_removes_row ~connected_login:false
             ~confirmed:true)
     && S.archive_removes_row ~connected_login:true
          ~confirmed:true);
    ("external removals preserve adjacent selection",
     S.adjacent_selection [ "a"; "b"; "c" ] "a" = Some "b");
    ("hiding keeps selection adjacent display order",
     S.adjacent_selection [ "a"; "b"; "c" ] "b" = Some "c");
    ("hiding rename target draft not transfer",
     S.rename_draft_after_hide ~target_hidden:true
       ~draft:"draft"
     = None
     && S.rename_draft_after_hide ~target_hidden:false
          ~draft:"draft"
        = Some "draft");
    ("hidden stays hidden activity seed until resume",
     not
       (S.hidden_visible ~hidden:true ~activity_seen:true
          ~seeded:true ~explicit_resume:false)
     && S.hidden_visible ~hidden:true ~activity_seen:true
          ~seeded:true ~explicit_resume:true);
    ("rejected delete preserves attachment draft",
     S.delete_rejection_preserves ~rejected:true
     && S.could_not_delete = "Could not delete task");
    ("lifecycle removes background current keeps dashboard",
     S.dashboard_survives_removal
     && S.second_archive_runs_after_failure
     && S.could_not_archive = "Could not archive task"
     && S.work_may_have_stopped = "Work may have stopped.");
    ("fork shortcut respects metadata editing",
     not (S.lifecycle_shortcut_fires ~editing_metadata:true)
     && S.lifecycle_shortcut_fires ~editing_metadata:false);
    (* ---- pins (3) + preload (1) + usage (2) +
       action_progress (1) ---- *)
    ("cloud device pins order scope after search",
     S.pin_order ~shared:(D.Shared_listed [ "shared" ])
       ~visible_device:[ "first"; "second" ]
     = [ "shared"; "first"; "second" ]
     && D.pin_target_of ~shared:D.Shared_unknown
          ~device_ids:[] ~has_device:true "shared"
        = None
     && D.pin_target_of
          ~shared:(D.Shared_listed [ "shared"; "second" ])
          ~device_ids:[ "second" ] ~has_device:true "second"
        = Some D.Pin_shared_and_device
     && not S.pin_error_leaks_id
     && S.invalid_pin_file_untouched ~save_failed:true);
    ("unpin retries only device cleanup cloud succeeds",
     S.unpin_cloud_cleared_once
     && S.unpin_device_remains_until_cleanup
     && D.pin_update_plan D.Pin_shared_and_device
        = (true, true));
    ("inventory retries slow pins rechecks cached",
     S.pin_resolve_deadline_secs = 2 && S.pin_batch_cap = 8
     && D.pin_resolve_truncate ~refresh_older:false
          [ 1; 2; 3; 4; 5; 6; 7; 8; 9 ]
        = [ 1; 2; 3; 4; 5; 6; 7; 8 ]);
    ("preview scoped owner thread discarded reset",
     S.preview_visible ~owner_matches:true
       ~thread_matches:true ~discovery_reset:false
     && not
          (S.preview_visible ~owner_matches:false
             ~thread_matches:true ~discovery_reset:false)
     && not
          (S.preview_visible ~owner_matches:true
             ~thread_matches:true ~discovery_reset:true));
    ("selected usage cached account change discards",
     S.usage_cached ~same_thread:true ~account_matches:true
     && not
          (S.usage_result_applies ~account_matches:false
             ~reconnected:false)
     && not
          (S.usage_result_applies ~account_matches:true
             ~reconnected:true));
    ("incomplete billing no partial token totals",
     D.usage_lines_of_groups ~tokens:None
       ~groups:[ (Some 100, Some 10); (None, Some 20) ]
       ~credits_micros:(Some 0) ~native_usd_plan:false
       ~native_micros:None ~estimated_micros:None
       ~member_usage_hidden:false
     = [ "Tokens: 30 out"; "Est. usage: 0 credits" ]);
    ("dashboard more archives delete stays modal",
     S.dashboard_accepts_more S.Progress_archive
     && not (S.dashboard_accepts_more S.Progress_delete)
     && S.modal_consumes_input S.Progress_delete
     && not (S.modal_consumes_input S.Progress_archive));
    (* ---- activity_groups (4) + status_feed (2) ---- *)
    ("older page hydration keeps pending completion",
     S.hydration_keeps_pending_completion);
    ("trailing reasoning identity rejects other turn",
     S.reasoning_same_identity ~same_turn:true
       ~same_text:true
     && not
          (S.reasoning_same_identity ~same_turn:false
             ~same_text:true));
    ("every page split folds reasoning boundaries",
     S.reasoning_folds_before_answer);
    ("failed exploration retains following reasoning",
     S.failed_exploration_keeps_reasoning);
    ("agent status bounded buffered activity",
     S.status_feed_bounded);
    ("agent status reasoning summaries only",
     S.reasoning_summary_shown && not S.raw_reasoning_shown);
    (* ---- agent_navigation (6, pure, existing module) ---- *)
    ("upsert preserves first seen order",
     N.tracked_thread_ids
       (N.upsert nav_state ~id:"first"
          ~nickname:(Some "Robie") ~role:(Some "worker")
          ~is_closed:true)
     = [ "main"; "first"; "second" ]);
    ("parent owned removed with thread metadata",
     let st = N.mark_parent_owned nav_state "first" in
     N.is_parent_owned st "first"
     && not
          (N.is_parent_owned (N.remove_thread st "first")
             "first")
     && not
          (N.is_parent_owned
             (N.clear_navigation
                (N.mark_parent_owned nav_state "second"))
             "second"));
    ("picker refresh rejects responses before clear",
     let st, stale =
       N.begin_picker_refresh N.empty_navigation
         ~root:"thread" ~request_id:"stale"
     in
     let _, duplicate =
       N.begin_picker_refresh st ~root:"thread"
         ~request_id:"dup"
     in
     let st = N.clear_navigation st in
     let st, current =
       N.begin_picker_refresh st ~root:"thread"
         ~request_id:"current"
     in
     stale = Some "stale" && duplicate = None
     && current = Some "current"
     && snd
          (N.finish_picker_refresh st ~root:"thread"
             ~request_id:"stale")
        = None
     && (let st, finished =
           N.finish_picker_refresh st ~root:"thread"
             ~request_id:"current"
         in
         finished <> None
         && (N.set_picker_visibility st "unknown" N.Hidden)
              .N.picker_excluded
            = []));
    ("adjacent thread wraps spawn order",
     N.adjacent_thread_id nav_state ~current:(Some "second")
       N.Next
     = Some "main"
     && N.adjacent_thread_id nav_state
          ~current:(Some "second") N.Previous
        = Some "first"
     && N.adjacent_thread_id nav_state ~current:(Some "main")
          N.Previous
        = Some "second"
     && N.ordered_path_backed_subagents
          (N.set_picker_visibility
             (N.set_agent_path nav_state "first"
                (Some "/root/first"))
             "first" N.Hidden)
          ~root:(Some "main")
        = []);
    ("picker subtitle mentions shortcuts",
     S.contains N.picker_subtitle N.previous_agent_shortcut
     && S.contains N.picker_subtitle N.next_agent_shortcut);
    ("active agent label tracks current thread",
     N.active_agent_label nav_state ~current:(Some "first")
       ~root:(Some "main")
     = Some "Robie [explorer]"
     && N.active_agent_label nav_state ~current:(Some "main")
          ~root:(Some "main")
        = Some "Main [default]");
    (* ---- sidebar_agent_status (4) ---- *)
    ("idle preserves explicit outcome until new work",
     S.sidebar_after_idle S.Completed = S.Completed
     && S.sidebar_after_idle S.Failed = S.Failed
     && S.sidebar_after_idle S.Idle = S.Idle
     && S.sidebar_after_delayed_spawn S.Running = S.Running
     && S.sidebar_after_parent_activity ~completed:true);
    ("chooser lists subagents observed outcome",
     S.inflight_completion_wins
     && not S.discovery_overwrites_newer);
    ("discovery provisional no overwrite newer",
     not S.discovery_overwrites_newer
     && S.inflight_completion_wins);
    ("opens transcript beside parent returns chooser",
     S.docked_beside_parent && S.returns_to_chooser
     && S.passive_child_input_disabled
     && S.loading_transcript_wording
        = "Loading transcript…") ]
