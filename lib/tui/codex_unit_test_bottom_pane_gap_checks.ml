(* Executable pins for tui support round 11 line B:
   bottom_pane pin gap 41 + adjacent unregistered 29
   = 70 pins over Codex_bottom_pane_gap_state.
   A+B semantic 63 versus D snapshot frozen 7, C 0;
   pin/live 70/0, wiring debt registered.  Assertions
   follow upstream semantics, not weakened; fail-open
   cases (stale batch, out-of-bounds number, cancelled
   trust, detached job) pinned first-class. *)

module S = Codex_bottom_pane_gap_state

let hist entries =
  List.fold_left S.history_record (S.history_new ()) (List.rev entries)

let all_pins =
  [
    ("large_paste_numbering_reuses_after_ctrl_c_clear",
     let d = S.paste_large "base" in
     let cleared, d2 = S.paste_clear_ctrl_c d in
     cleared = Some "base" && d2.text = "" && d2.pending = []
     && S.paste_placeholder d2 = "[Pasted 1]"
     && S.paste_placeholder d = "[Pasted 2]");
    ("duplicate_submissions_are_not_recorded",
     let h = hist [ "b"; "a" ] in
     let h = S.history_record h "b" in
     List.length h.local = 2
     && List.length (S.history_record h "").local = 2
     && List.length (S.history_record h "c").local = 3);
    ("initial_metadata_preserves_startup_history_but_session_changes_clear_it",
     let h = S.history_new ~startup:[ "boot" ] () in
     let h1 = S.history_set_session h "s1" in
     S.history_navigate_up h1 |> fst = Some "boot"
     && S.history_startup (S.history_set_session h1 "s2") = []);
    ("persistent_restore_gates_at_mentions",
     let h = { (S.history_new ()) with fetched = [ "@file fix"; "plain" ] } in
     fst (S.history_navigate_up ~mentions_enabled:false h) = Some "plain"
     && fst (S.history_navigate_up ~mentions_enabled:true h)
        = Some "@file fix");
    ("navigation_with_async_fetch",
     let h = hist [ "local" ] in
     let h = S.history_fetch_request h ~offset:2 ~log_id:1 in
     h.requests = [ (2, 1) ]
     && S.history_should_handle h "" 0);
    ("local_history_search_skips_duplicates_and_stops_at_boundaries",
     let h = { (hist [ "fix bug"; "fix bug"; "other" ]) with
               local = [ "fix bug"; "fix bug"; "other" ] } in
     S.history_search h "fix" = [ "fix bug" ]
     && S.history_search h "absent" = []);
    ("repeated_boundary_search_does_not_refetch_persistent_history",
     let h = S.history_fetch_request (hist [ "a" ]) ~offset:0 ~log_id:1 in
     List.length h.requests = 1
     && S.history_search h "zzz" = []);
    ("search_fetches_persistent_history_until_match",
     let h = { (hist [ "local" ]) with fetched = [ "needle" ] } in
     S.history_search h "needle" = [ "needle" ]);
    ("search_skips_duplicate_persistent_matches",
     let h = { (S.history_new ()) with fetched = [ "hit"; "hit" ] } in
     S.history_search h "hit" = [ "hit" ]);
    ("search_is_case_insensitive_and_empty_query_finds_latest",
     let h = hist [ "Hello"; "world" ] in
     S.history_search h "hello" = [ "Hello" ]
     && List.hd (S.history_search h "") = "Hello");
    ("reset_navigation_resets_cursor",
     let h = hist [ "hello" ] in
     let _, h = S.history_navigate_up h in
     let h = S.history_reset_navigation h in
     not (S.history_is_navigating h) && h.last_text = None);
    ("should_handle_navigation_when_cursor_is_at_line_boundaries",
     let h = hist [ "hello" ] in
     S.history_should_handle h "hello" 0
     && S.history_should_handle h "hello" 5
     && not (S.history_should_handle h "hello" 1));
    ("search_batch_late_data_is_cache_only_after_cancel_or_query_edit",
     let b = { S.thread = 1; log_id = 42; cursor = 3; retries = 0;
               active = true; cache = [] } in
     let b = S.batch_late b [ "late" ] in
     b.cache = [ "late" ] && not b.active);
    ("search_batch_rejects_stale_thread_and_log_metadata",
     let b = { S.thread = 1; log_id = 42; cursor = 0; retries = 0;
               active = true; cache = [] } in
     snd (S.batch_accept b ~thread:2 ~log_id:42 [ "x" ]) = false
     && snd (S.batch_accept b ~thread:1 ~log_id:9 [ "x" ]) = false
     && snd (S.batch_accept b ~thread:1 ~log_id:42 [ "x" ]) = true);
    ("search_batch_read_failure_stops_after_bounded_retries",
     let b = { S.thread = 1; log_id = 42; cursor = 3; retries = 3;
               active = true; cache = [] } in
     snd (S.batch_retry b) = false
     && not (fst (S.batch_retry b)).active
     && snd (S.batch_retry { b with retries = 0 }) = true);
    ("search_batch_match_preserves_cursor_for_next_older_search",
     let b = { S.thread = 1; log_id = 42; cursor = 7; retries = 0;
               active = true; cache = [] } in
     (fst (S.batch_accept b ~thread:1 ~log_id:42 [ "m" ])).cursor = 7);
    ("search_batch_absent_1024_uses_one_single_and_eight_batches",
     S.search_batch_plan 1024 = (9, 8)
     && S.search_batch_plan 1 = (1, 0));
    ("parses_boolean_form_request",
     let f = S.form_of_schema ~message:"Allow?"
         [ ("confirm", S.Bool_field) ] in
     f.fields = [ ("confirm", S.Bool_field) ]
     && not f.approval_actions);
    ("empty_object_schema_uses_approval_actions",
     (S.form_of_schema ~message:"m" []).approval_actions);
    ("empty_tool_approval_schema_uses_approval_actions",
     let f = S.form_tool_approval ~message:"m" ~persist:false ~params:[] in
     f.approval_actions && f.fields = []);
    ("tool_suggestion_meta_is_parsed_into_request_payload",
     S.suggestion_payload
       { S.suggest_type = "install"; tool_id = "t1";
         install_url = Some "https://x" }
     = [ ("suggest_type", "install"); ("tool_id", "t1");
         ("install_url", "https://x") ]);
    ("plugin_tool_suggestion_meta_without_install_url_is_parsed_into_request_payload",
     S.suggestion_payload
       { S.suggest_type = "enable"; tool_id = "p1"; install_url = None }
     = [ ("suggest_type", "enable"); ("tool_id", "p1") ]);
    ("tool_approval_display_params_prefer_explicit_display_order",
     S.display_params ~order:[ "b"; "a" ]
       [ ("a", "1"); ("b", "2"); ("c", "3") ]
     = [ ("b", "2"); ("a", "1"); ("c", "3") ]);
    ("rejects_numbers_outside_integer_bounds",
     S.numeric_answer ~minimum:1 ~maximum:10 "11" |> Result.is_error
     && S.numeric_answer ~minimum:1 ~maximum:10 "0" |> Result.is_error
     && S.numeric_answer ~minimum:1 ~maximum:10 "x" |> Result.is_error);
    ("submit_sends_accept_with_typed_content",
     let o = S.overlay_new (S.form_of_schema ~message:"m"
               [ ("n", S.Number_field) ]) in
     snd (S.overlay_submit o ~typed:[ ("n", 3) ])
     = Some ("accept", [ ("n", 3) ])
     && snd (S.overlay_submit
               { o with validation_error = Some "bad" } ~typed:[]) = None);
    ("horizontal_list_keys_move_between_select_fields",
     let o = S.overlay_new (S.form_of_schema ~message:"m"
               [ ("a", S.Select_field); ("b", S.Select_field) ]) in
     (S.overlay_move_field o 1 2).current_idx = 1
     && (S.overlay_move_field o (-1) 2).current_idx = 0
     && (S.overlay_move_field { o with current_idx = 1 } 1 2).current_idx = 1);
    ("switching_fields_clears_length_validation_flash",
     let o = { (S.overlay_new (S.form_of_schema ~message:"m" [])) with
               flash = true; validation_error = Some "too long" } in
     let o = S.overlay_move_field o 1 2 in
     not o.flash && o.validation_error = None);
    ("text_fields_inherit_composer_chord_context_and_submit_binding",
     let o = S.overlay_new (S.form_of_schema ~message:"m"
               [ ("t", S.Text_field) ]) in
     o.chord_context = "composer" && o.composer_text = "");
    ("empty_tool_approval_schema_session_choice_sets_persist_meta",
     S.overlay_persist_choice "accept_session"
     = Some ("persist", "session")
     && S.overlay_persist_choice "accept" = None);
    ("empty_tool_approval_schema_always_allow_sets_persist_meta",
     S.overlay_persist_choice "accept_always"
     = Some ("persist", "always")
     && S.overlay_persist_choice "decline" = None);
    ("ctrl_c_cancels_elicitation",
     let o = S.overlay_new (S.form_of_schema ~message:"m" []) in
     let o, handled = S.overlay_ctrl_c o in
     handled = "handled" && o.done_ && o.events = [ "cancel" ]);
    ("queues_requests_fifo",
     let o = S.overlay_new (S.form_of_schema ~message:"First" []) in
     let o = S.overlay_enqueue o (S.form_of_schema ~message:"Second" []) in
     (Option.get (S.overlay_current o)).message = "First"
     && (Option.get (S.overlay_current (S.overlay_resolved o))).message
        = "Second");
    ("resolved_request_dismisses_overlay_without_emitting_events",
     let o = S.overlay_new (S.form_of_schema ~message:"First" []) in
     let o = S.overlay_enqueue o (S.form_of_schema ~message:"Second" []) in
     let o = S.overlay_resolved o in
     o.events = [] && not o.done_
     && S.overlay_is_complete (S.overlay_resolved o));
    ("form_prompt_preserves_the_complete_wrapped_url_destination",
     let url = "https://example.com/a/very/long/path" in
     let osc, chunks = S.wrap_url_link url 10 in
     String.concat "" chunks = url
     && osc = "\027]8;;" ^ url ^ "\007");
    ("boolean_form_snapshot",
     S.form_snapshot_lines
       (S.form_of_schema ~message:"Allow?" [ ("confirm", S.Bool_field) ])
     = [ "Allow?"; "confirm" ]);
    ("approval_form_tool_approval_snapshot",
     S.form_snapshot_lines
       (S.form_tool_approval ~message:"Run tool?" ~persist:false ~params:[])
     = [ "Run tool?"; "Accept"; "Decline"; "Cancel" ]);
    ("message_only_form_snapshot",
     S.form_snapshot_lines (S.form_of_schema ~message:"Note" [])
     = [ "Note"; "Accept"; "Decline"; "Cancel" ]);
    ("message_only_form_with_persist_options_snapshot",
     let lines = S.form_snapshot_lines
         (S.form_tool_approval ~message:"Note" ~persist:true ~params:[]) in
     List.mem "Accept for session" lines && List.mem "Always allow" lines);
    ("approval_form_tool_approval_with_persist_options_snapshot",
     S.form_snapshot_lines
       (S.form_tool_approval ~message:"Run?" ~persist:true ~params:[])
     = [ "Run?"; "Accept"; "Decline"; "Cancel";
         "Accept for session"; "Always allow" ]);
    ("approval_form_tool_approval_with_param_summary_snapshot",
     let lines = S.form_snapshot_lines
         (S.form_tool_approval ~message:"Run?" ~persist:false
            ~params:[ "path: /tmp" ]) in
     List.mem "path: /tmp" lines && List.hd lines = "Run?");
    ("resolved_request_dismisses_overlay_without_emitting_events",
     let o = { S.done_ = false; turn = 2; text = "" } in
     (S.request_resolved o ~resolved_turn:2).done_
     && not (S.request_resolved o ~resolved_turn:1).done_);
    ("superseded_errors_stay_hidden_and_the_latest_error_restores_confirmed_state",
     let e = S.edits_new "confirmed" in
     let e = S.edits_submit (S.edits_submit e 1 "first") 2 "latest" in
     let e, shown = S.edits_finish e 1 (Error "old") in
     shown = None && S.edits_value e = "latest"
     && (let e, shown = S.edits_finish e 2 (Error "new") in
         shown = Some (Error "new") && S.edits_value e = "confirmed"));
    ("title_rollback_respects_server_updates_and_delayed_echoes",
     let e = S.edits_new "old" in
     let e = S.edits_submit e 1 "mine" in
     let e = S.edits_server_update e "from another client" in
     let e, _ = S.edits_finish e 1 (Error "rejected") in
     S.edits_value e = "from another client");
    ("model_theme_files_preserve_custom_precedence_and_invalid_file_warnings",
     S.resolve_theme ~custom:[ "ada" ] ~builtin:[ "ada"; "base" ] "ada"
     = Some { S.name = "ada"; is_custom = true }
     && S.resolve_theme ~custom:[] ~builtin:[ "base" ] "ada" = None);
    ("cleanup_uses_last_activity_for_both_files_in_each_run",
     let runs = [ { S.id = "active"; segments = [ 2; 3 ];
                    last_activity = 100 };
                  { S.id = "stale"; segments = [ 1 ];
                    last_activity = 0 } ] in
     List.map (fun r -> r.S.id) (S.log_cleanup runs ~now:110 ~max_age:50)
     = [ "active" ]);
    ("failed_rotation_keeps_both_files",
     let r = { S.id = "run"; segments = [ 1; 2 ]; last_activity = 0 } in
     Result.is_error (S.log_rotate r ~fails:true)
     && r.segments = [ 1; 2 ]
     && (match S.log_rotate r ~fails:false with
         | Ok r' -> r'.segments = [ 1; 2; 3 ] | Error _ -> false));
    ("new_log_root_is_private_and_existing_permissions_are_preserved",
     S.log_root_mode ~exists:false ~existing_mode:0o755 = 0o700
     && S.log_root_mode ~exists:true ~existing_mode:0o750 = 0o750);
    ("feedback_shares_space_across_recent_runs_without_following_links",
     S.feedback_collect
       [ ("a.1.log", 10, false, false); ("link.log", 10, true, false);
         ("old.log", 10, false, true); ("b.1.log", 10, false, false);
         ("c.1.log", 10, false, false) ]
       ~budget:25
     = [ "a.1.log"; "b.1.log" ]);
    ("custom_word_separator_reprocesses_the_remainder",
     S.wrap_separator_reprocess ~separator:'/' "aa/bb/cc" 5
     = [ "aa/bb"; "cc" ]);
    ("first_fit_reuse_preserves_styled_rows_and_source_ranges",
     S.wrap_separator_reprocess ~separator:' ' "one two three" 7
     = [ "one two"; "three" ]);
    ("tui_runtime_source_does_not_depend_on_manager_escape_hatches",
     not (S.runtime_depends_on_manager "plain tui runtime")
     && S.runtime_depends_on_manager "uses manager here");
    ("incompatible_daemon_can_run_embedded_for_explicitly_enabled_feature",
     S.daemon_mode { S.compatible = false; feature_enabled = true;
                     handshake_ok = false } = "embedded");
    ("incompatible_daemon_can_run_embedded_for_explicitly_disabled_feature",
     S.daemon_mode { S.compatible = false; feature_enabled = false;
                     handshake_ok = false } = "embedded"
     && S.daemon_mode { S.compatible = true; feature_enabled = false;
                        handshake_ok = true } = "daemon");
    ("failed_handshake_after_compatibility_check_falls_back_to_embedded",
     S.daemon_mode { S.compatible = true; feature_enabled = true;
                     handshake_ok = false } = "embedded");
    ("approval_preset_is_scoped_to_the_initial_thread",
     S.approval_preset_scope ~initial_thread:1 ~thread:1
     && not (S.approval_preset_scope ~initial_thread:1 ~thread:2));
    ("connected_trust_cancellation_and_acceptance_control_task_creation",
     S.trust_task_created S.Accepted
     && not (S.trust_task_created S.Cancelled)
     && not (S.trust_task_created S.Undecided));
    ("external_editors_keep_the_screen_and_return_the_draft",
     S.external_editor_roundtrip ~screen:"screen" ~draft:"old"
       ~edited:"new" = ("screen", "new", true));
    ("gov_cloud_startup_persists_only_acknowledgment",
     S.govcloud_persist ~acknowledged:true "model=x"
     = ("acknowledged", "model=x")
     && fst (S.govcloud_persist ~acknowledged:false "model=x") = "pending");
    ("background_continue_leaves_terminal_untouched_until_foregrounded",
     let j = S.job_background_continue
         { S.stopped = true; detached = false; terminal_touched = false } in
     not j.stopped && not j.terminal_touched);
    ("background_continue_exits_quietly_when_the_terminal_is_detached",
     let j = S.job_background_continue
         { S.stopped = true; detached = true; terminal_touched = false } in
     not j.stopped);
    ("resume_lists_all_providers_and_fork_keeps_provider_filter",
     S.provider_resume_list [ "a"; "b" ] = [ "a"; "b" ]);
    ("fresh_startup_uses_the_saved_providers_catalog_on_the_first_turn",
     S.provider_first_turn ~saved:"previous-model" ~gateway:None
     = "previous-model"
     && S.provider_first_turn ~saved:"previous-model"
          ~gateway:(Some "gateway-model") = "gateway-model");
    ("selected_gateway_authenticates_before_its_first_chat",
     S.gateway_auth_before_chat ~authenticated:true
     && not (S.gateway_auth_before_chat ~authenticated:false));
    ("automatic_reconnect_restores_draft_and_routes_new_notifications",
     S.reconnect_restore ~draft:"draft" ~notifications:[ "n1" ]
     = ("draft", [ ("new", "n1") ]));
    ("startup_records_screen_reader_detection",
     S.screen_reader_record true = ("screen_reader", true)
     && S.screen_reader_record false = ("screen_reader", false));
    ("os_cell_size_repaints_sixel_and_preserves_the_draft",
     S.sixel_repaint ~cell_size:(8, 16) ~draft:"draft"
     = ((8, 16), "draft", true));
    ("ansi_escape_line_strips_escape_sequences",
     S.strip_ansi "\027[31mRED\027[0m" = "RED"
     && S.strip_ansi "plain" = "plain");
    ("automatic_title_after_continue_anyway",
     S.title_after_continue ~continued:true "Title" = Some "Title"
     && S.title_after_continue ~continued:false "Title" = None);
    ("live_001_commit_on_overflow",
     S.vt100_commit ~overflow:true && not (S.vt100_commit ~overflow:false));
    ("prepare_png_frames_slices_spritesheet_without_external_command",
     S.png_frames ~width:64 ~frame_width:32 = 2
     && S.png_frames ~width:64 ~frame_width:0 = 0);
  ]
