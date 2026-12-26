(* Unit-test surface, sixteenth expansion pins (tui
   line, 2026-12-27).  Semantic 1:1 pins for
   agents_overview (63) + agents_overview_discovery
   (23) = 86, form not copied; assertions not weakened.
   Fail-open first: actions route to the row owner,
   stale reads never overwrite replayed changes,
   archived rows stay out until explicit restore,
   resume never reapplies launch permissions, attach
   conflict is read-only until explicit retry, failed
   root switch keeps background requests put.
   Snapshot entries pinned on state/wording only.
   Negative probes permanent. *)

module S = Codex_app_agents_overview_discovery_state
module R = Codex_app_agents_overview_rows_grouping
module D = Codex_app_agents_overview_actions_discovery

let all_pins =
  [ (* ---- agents_overview (63) ---- *)
    ("worktree creation busy swallows action keys",
     not (S.task_action_emitted ~creating_worktree:true)
     && S.task_action_emitted ~creating_worktree:false);
    ("thread colors match footer suppression",
     S.thread_colors_enabled ~status_line_use_colors:true
     && not (S.thread_colors_enabled ~status_line_use_colors:false));
    ("older server notice visible",
     S.server_version_notice ~cli_version:"0.153.0"
       ~server_version:(Some "0.152.1")
     = Some "  Service v0.152.1 < Codex CLI v0.153.0");
    ("server notice updates and clears",
     S.server_version_notice ~cli_version:"0.153.0"
       ~server_version:(Some "0.151.0")
     = Some "  Service v0.151.0 < Codex CLI v0.153.0"
     && S.server_version_notice ~cli_version:"0.153.0"
          ~server_version:None
        = None
     && S.server_version_notice ~cli_version:"0.153.0"
          ~server_version:(Some "0.153.0")
        = None);
    ("older notice truncates narrow",
     S.notice_truncates ~width:12
       ~notice:"  Service v0.152.1 < Codex CLI v0.153.0"
     && not
          (S.notice_truncates ~width:80
             ~notice:"  Service v0.152.1 < Codex CLI v0.153.0"));
    ("pin only refresh restores released startup",
     S.pin_only_refresh_restores ~released:true ~pinned:true
     && not (S.pin_only_refresh_restores ~released:true ~pinned:false));
    ("pin refresh preserves cross backend rank",
     S.cross_backend_rank_preserved [ 1; 2 ] [ 1; 2 ]
     && not (S.cross_backend_rank_preserved [ 1; 2 ] [ 2; 1 ]));
    ("search only task opens on search backend",
     S.search_only_open_backend ~search_backend:"cloud"
       ~collision_backend:"local"
     = "cloud"
     && not S.search_hit_in_browse_rows);
    ("late page refills own backend only",
     S.late_page_refills ~page_backend:"cloud" ~backend:"cloud"
     && not (S.late_page_refills ~page_backend:"cloud" ~backend:"local"));
    ("queued page survives focus change",
     S.queued_page_survives_focus ~queued:true ~focus_changed:true
     && not (S.queued_page_survives_focus ~queued:false ~focus_changed:true));
    ("cloud inventory polls visible and detached",
     S.cloud_inventory_polls ~visible:true ~detached:false
     && S.cloud_inventory_polls ~visible:false ~detached:true
     && not (S.cloud_inventory_polls ~visible:false ~detached:false));
    ("rows kept actions route to owner",
     S.action_backend ~row_owner:"cloud" ~selected_backend:"local"
     = "cloud"
     && not S.colliding_id_adopted);
    ("show more schedules both backends",
     S.show_more_schedule [ "local"; "cloud" ]
     = (Some "local", [ "cloud" ])
     && S.refresh_set_after_removal [ "a"; "b" ] "a" = [ "b" ]);
    ("show more hides disconnected paginated backend",
     not (S.show_more_visible [ (false, true) ])
     && S.show_more_visible [ (true, true) ]
     && not (S.show_more_visible [ (true, false) ]));
    ("right opens current or highlighted",
     S.right_open ~editor_open:false ~offline:false = S.Open_task
     && S.transition_key_consumed ~held_key:"Right" ~key:"Right"
     && not (S.transition_key_consumed ~held_key:"Right" ~key:"Left"));
    ("vim l opens highlighted",
     S.vim_l_open ~renaming:false ~offline:false ~remapped:false
     = S.Open_task);
    ("hide preserves vim navigation bindings",
     S.hide_preserves ~vim_navigation:true ~explicit_bindings:true
     && not (S.hide_preserves ~vim_navigation:false ~explicit_bindings:true));
    ("vim l preserves rename offline",
     S.vim_l_open ~renaming:true ~offline:false ~remapped:false
     = S.Type_into_input
     && S.vim_l_open ~renaming:false ~offline:true ~remapped:false
        = S.Keep_offline);
    ("vim l respects list vim remaps",
     S.vim_l_open ~renaming:false ~offline:false ~remapped:true
     = S.Keep_editor);
    ("right preserves editors offline",
     S.right_open ~editor_open:true ~offline:false = S.Keep_editor
     && S.right_open ~editor_open:false ~offline:true = S.Keep_offline);
    ("shared overview replays over stale reads",
     not (S.stale_read_applies ~read_seq:1 ~change_seq:2)
     && S.stale_read_applies ~read_seq:2 ~change_seq:2
     && S.lag_restarts_refresh ~lagged:true);
    ("shared overview seeds once retains history",
     S.seed_applies ~already_seeded:false
     && not (S.seed_applies ~already_seeded:true)
     && S.retained_status = "NotLoaded");
    ("restores unarchived without search",
     S.unarchived_visible ~archived:false
     && not (S.unarchived_visible ~archived:true));
    ("delayed activity restores hidden startup",
     S.delayed_activity_restores ~hidden:true ~activity_seen:true
     && not (S.delayed_activity_restores ~hidden:true ~activity_seen:false)
     && S.started_elsewhere_preview = "Started in another client");
    ("hidden system thread no refresh",
     not (S.hidden_thread_refreshes ~hidden:true));
    ("hidden title thread no refresh",
     not (S.hidden_thread_refreshes ~hidden:true)
     && S.hidden_thread_refreshes ~hidden:false);
    ("details show available attention",
     S.attention_detail ~waiting_for_approval:true
     = Some "Waiting for approval."
     && not S.question_text_in_details
     && not S.details_open_channel);
    ("details render markdown cached",
     S.markdown_preview_cached ~cached:"x" ~rendered:"x"
     && not (S.markdown_preview_cached ~cached:"x" ~rendered:"y"));
    ("preview links survive wrapping clipping",
     S.link_rows_ok 2 && not (S.link_rows_ok 1)
     && S.clip_ellipsis = "…");
    ("markdown preview preserves layout bounds",
     S.markdown_preview_cached ~cached:"bounded" ~rendered:"bounded");
    ("reasoning uses events expires attachment",
     S.reasoning_detail_live ~attached:true
     && not (S.reasoning_detail_live ~attached:false));
    ("worktrees group project or directory",
     S.directory_group_key ~worktrees_enabled:true
       ~canonical:(Some "/repo") ~cwd:"/alias"
     = "/repo"
     && R.grouping_default = R.Group_project);
    ("directory group keys normalize aliases",
     S.directory_group_key ~worktrees_enabled:true
       ~canonical:(Some "/checkout") ~cwd:"/alias"
     = "/checkout"
     && S.directory_group_key ~worktrees_enabled:false
          ~canonical:(Some "/checkout") ~cwd:"/alias"
        = "/alias");
    ("model grouping details preserves selection",
     S.model_group_order [ ("model-a", 1); ("model-b", 2);
                           ("model-a", 3); ("", 4) ]
     = [ ("model-a", 3); ("model-a", 1); ("model-b", 2); ("", 4) ]);
    ("shared overview only root sessions",
     S.shows_in_overview ~ephemeral:false ~attached_to:None
       ~parent:None ~source_is_thread_spawn:false
     && not
          (S.shows_in_overview ~ephemeral:false ~attached_to:None
             ~parent:(Some "root") ~source_is_thread_spawn:true)
     && not
          (S.shows_in_overview ~ephemeral:true ~attached_to:None
             ~parent:None ~source_is_thread_spawn:false));
    ("filtered actions configured shortcuts",
     S.filtered_action_fires ~configured_shortcut:"ctrl-p"
       ~pressed:"ctrl-p"
     && not
          (S.filtered_action_fires ~configured_shortcut:"ctrl-p"
             ~pressed:"p"));
    ("failed root switch keeps background requests",
     S.background_requests_stay ~switch_ok:false
     && not S.dispatched_on_failed_switch
     && not (S.background_requests_stay ~switch_ok:true));
    ("root switch preserves vim line yank",
     S.yank_preserved_after_switch ~yank:"saved line" = "saved line");
    ("new session highlights pending until ready",
     S.highlighted_thread ~pending:"pending" ~real_row:"real"
       ~real_ready:false
     = "pending"
     && S.highlighted_thread ~pending:"pending" ~real_row:"real"
          ~real_ready:true
        = "real");
    ("blank release rechecks foreground pins",
     S.blank_release_waits ~foreground_busy:true ~slow_reply:false
     && S.blank_release_waits ~foreground_busy:false ~slow_reply:true
     && not (S.blank_release_waits ~foreground_busy:false ~slow_reply:false));
    ("root switch loads local prefs disk",
     S.local_prefs_from_disk ~root_switched:true
     && not (S.local_prefs_from_disk ~root_switched:false));
    ("root switch preserves idle running subagent",
     S.idle_root_preserved ~running_subagent:true
     && not (S.idle_root_preserved ~running_subagent:false));
    ("resume without reapplying launch permissions",
     not S.resume_reapplies_launch_permissions
     && S.reviewer_override_after_resume = None);
    ("cold resume honors cwd selection",
     S.cold_resume_cwd ~selected_cwd:(Some "/chosen")
       ~launch_cwd:"/launch"
     = "/chosen"
     && S.cold_resume_cwd ~selected_cwd:None ~launch_cwd:"/launch"
        = "/launch"
     && S.loading_task_wording = "Loading task…");
    ("restored profile survives cd no override",
     S.profile_survives_cd ~restored_profile:(Some "server")
       ~turn_override:None
     && not
          (S.profile_survives_cd ~restored_profile:(Some "server")
             ~turn_override:(Some "launch")));
    ("cancel picker preserves center state",
     S.cancel_picker_preserves_center ~center_open:true);
    ("cursor tracks fixed footer",
     S.cursor_in_fixed_footer ~cursor_row:10 ~footer_top:9
       ~footer_bottom:11
     && not
          (S.cursor_in_fixed_footer ~cursor_row:8 ~footer_top:9
             ~footer_bottom:11));
    ("empty center opens resume picker",
     S.empty_center_opens_picker ~empty:true
     && not (S.empty_center_opens_picker ~empty:false));
    ("resuming active closes center",
     S.resume_active_closes_center ~resumed_active:true);
    ("resume failure keeps center available",
     S.resume_failure_keeps_center ~resume_ok:false
     && not (S.resume_failure_keeps_center ~resume_ok:true));
    ("round trip preserves input dispatches queue",
     S.queue_dispatch_thread ~queue_thread:"target"
       ~displayed_thread:"other"
     = "target");
    ("round trip drains completion not other thread",
     not S.buffered_completion_sends_on_other);
    ("round trip esc retry original thread",
     S.esc_retry_thread ~original_thread:"orig"
       ~displayed_thread:"other"
     = "orig");
    ("center handles resume failure success",
     S.resume_failure_keeps_center ~resume_ok:false
     && S.resume_active_closes_center ~resumed_active:true);
    ("attach conflict read only retries explicit",
     S.attach_conflict_read_only ~external_writer:true
     && not S.conflict_reopen_retries
     && not (S.read_only_after_retry ~retry_ok:true)
     && S.read_only_after_retry ~retry_ok:false);
    ("refresh failure inline clears success",
     S.refresh_failure_notice ~failed:true ~later_success:false
     && not (S.refresh_failure_notice ~failed:true ~later_success:true));
    ("center chat share pending renames",
     S.rename_shared ~pending_title:"Latest edit"
       ~chat_title:"Latest edit"
     && not (S.rename_shared ~pending_title:"Latest edit" ~chat_title:"External"));
    ("delayed rename error follows thread",
     S.rename_error_deferred ~error_thread:"a" ~displayed_thread:"b"
     && not (S.rename_error_deferred ~error_thread:"a" ~displayed_thread:"a")
     && S.rename_error_wording "Draft"
        = "■ Connection lost before confirming the title “Draft”.");
    ("action failures remain visible",
     S.action_failure_wording = "Unable to complete action"
     && S.contains ("Unable to complete action: task "
                    ^ S.gone_wording)
          "is no longer available");
    ("fork preserves open side conversation",
     S.fork_preserves_side ~side_open:true);
    ("fork keeps idle source input queued",
     S.fork_source_queue_kept ~source_idle:true
     && S.queue_dispatch_thread ~queue_thread:"source"
          ~displayed_thread:"fork"
        = "source");
    ("grouping persists config reloads",
     S.grouping_persisted_value R.Group_project = Some "project"
     && S.grouping_persisted_value R.Group_status = Some "status"
     && S.grouping_persisted_value R.Group_model = Some "model"
     && S.grouping_persisted_value R.Group_directory = None);
    ("new actions selection metadata alone",
     S.new_action_uses_selection ~selected:(Some "task")
     && not (S.new_action_uses_selection ~selected:None)
     && not S.metadata_text_touched);
    (* ---- agents_overview_discovery (23) ---- *)
    ("rapid search shares blocked first page",
     S.search_shares_blocked_page ~first_page_blocked:true
     && S.inventory_change_researches ~inventory_changed:true
     && D.apply_search_page_plan ~page_search_id:2
          ~current_search_id:2
     && not
          (D.apply_search_page_plan ~page_search_id:1
             ~current_search_id:2));
    ("deferred backfill replays parked request",
     S.backfill_replay_order
     = [ "loaded_thread_list"; "child_thread_read" ]);
    ("refresh grows history preserves cursor",
     S.refresh_cursor_preserved ~exhausted:false
     && not (S.refresh_cursor_preserved ~exhausted:true)
     && S.discovery_page_size = 10);
    ("discovers unopened cloud finishes pages",
     S.discovers_unopened_cloud ~unopened:true
     && not (S.discovers_unopened_cloud ~unopened:false));
    ("stale cloud archived until restore",
     S.stale_cloud_opens_archived ~stale:true ~restored:false
     && not (S.stale_cloud_opens_archived ~stale:true ~restored:true));
    ("archived recovery cannot repeat ambiguous",
     not S.ambiguous_resume_repeats
     && S.stale_cloud_opens_archived ~stale:true ~restored:false);
    ("cloud search filters every page first",
     S.cloud_search_hit ~page_passes_filter:true ~title_matches:true
     && not (S.cloud_search_hit ~page_passes_filter:false ~title_matches:true)
     && not (S.cloud_search_hit ~page_passes_filter:true ~title_matches:false));
    ("return chat cancels cloud list reopen",
     S.return_cancels_cloud_list ~returned:true
     && S.loading_tasks_footer = "◌ Loading tasks…"
     && S.loading_additional_footer = "◌ Loading additional tasks…");
    ("recovers cloud after missed unarchive",
     S.missed_unarchive_recovered ~reopened:true ~unarchived:true
     && not (S.missed_unarchive_recovered ~reopened:true ~unarchived:false)
     && S.help_footer = "? help · esc back");
    ("picker cancels held show more page",
     S.picker_cancels_held_page ~picker_opened:true);
    ("navigation no unsubscribe keeps page",
     S.navigation_keeps_page ~unsubscribed:false
     && not (S.navigation_keeps_page ~unsubscribed:true));
    ("loaded root releases inventory page",
     S.loaded_root_releases_page ~loaded_selected:true
     && S.draft_after_loaded_select ~draft:"source draft"
        = "source draft");
    ("failed blank release waits navigation",
     S.blank_release_waits_navigation ~release_failed:true
     && not (S.blank_release_waits_navigation ~release_failed:false));
    ("cycling blank releases before unsubscribe",
     S.blank_cycle_order
     = [ "release_page"; "unsubscribe"; "shutdown" ]);
    ("local enter drops cloud list before detach",
     S.local_enter_order
     = [ "drop_cloud_list"; "detach"; "owner_routed_resume" ]
     && S.action_backend ~row_owner:"local" ~selected_backend:"cloud"
        = "local");
    ("cloud pins all pages no local query",
     not S.cloud_pins_local_query
     && S.cloud_inventory_sort = "UpdatedAt"
     && S.cloud_inventory_source_kinds = []
     && D.pinned_page_limit = 100);
    ("parked lifecycle reseeds ignores canceled",
     not (S.canceled_page_applies ~page_request:1 ~active_request:2)
     && S.canceled_page_applies ~page_request:2 ~active_request:2);
    ("show more refills archived retries rows",
     S.refill_keeps_rows ~retry_failed:true
     && S.pinned_params_current_account_only
     && S.pinned_params_originators = None
     && S.pinned_params_sort = "recency_at"
     && S.pinned_params_search_term = None
     && not S.pinned_params_include_turns);
    ("query changes archives out delayed pages",
     not (S.delayed_page_includes_archive ~known_archived:true
            ~unarchived:false)
     && S.delayed_page_includes_archive ~known_archived:true
          ~unarchived:true);
    ("relevance reranks show more visible pin",
     S.relevance_order
       [ (D.Match_substring, 30, "contains");
         (D.Match_exact, 10, "exact");
         (D.Match_prefix, 20, "prefix");
         (D.Match_none, 40, "metadata") ]
     = [ "exact"; "prefix"; "contains"; "metadata" ]);
    ("revealed cloud cap prioritizes explicit",
     S.revealed_cap = 32
     && S.reveal_admitted ~held:31 ~explicit_open:false
     && not (S.reveal_admitted ~held:32 ~explicit_open:false)
     && S.reveal_admitted ~held:32 ~explicit_open:true);
    ("full cloud list checks worker kept turns",
     S.full_list_checks_worker ~list_full:true
     && not (S.full_list_checks_worker ~list_full:false));
    ("filtering stalled releases open slots",
     S.stalled_slots_released ~filtered_out:true
     && S.slots_after_filter ~held:32 ~stalled:1 = 31
     && S.slots_after_filter ~held:0 ~stalled:1 = 0) ]
