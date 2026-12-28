(* Executable pins for tui support round 8 line F:
   top-level startup/session/misc remainder, 82 pins
   over Codex_top_startup_session_misc_state.
   A+B semantic 69 versus D snapshot frozen 13 (format
   frozen, wording/state pinned, never auto-accepted);
   pin/live dual count 82/0, wiring debt registered.
   Assertions follow upstream semantics, not weakened;
   fail-open first. *)

module S = Codex_top_startup_session_misc_state

let row ?(sqlite = None) ?(legacy = None) ?(archived = false)
    ?(stale = false) ?(exec = false) id =
  { S.id; sqlite_name = sqlite; legacy_name = legacy;
    archived; stale; exec }

let home ?(auth = false) ?(confirmable = true)
    ?(workload = false) ?(system = false) ?(managed = false) () =
  { S.has_auth_state = auth; home_confirmable = confirmable;
    workload_identity_marker = workload;
    system_config_possible = system;
    managed_config_possible = managed }

let cfg ?(model = None) ?(effort = None) ?(provider = "default")
    ?(tier = None) () =
  { S.model; reasoning_effort = effort; provider;
    service_tier = tier }

let pump ?(pending = false) ?(ambiguity = false)
    ?(binding = "enter") text =
  { S.draft_text = text; submission_pending = pending;
    paste_ambiguity = ambiguity; submit_binding = binding }

let all_pins =
  [
    (* startup hooks review *)
    ("bypass_hook_trust_suppresses_startup_review",
     not (S.review_is_needed ~bypass_hook_trust:true
            [ S.Untrusted; S.Modified ]));
    ("untrusted_hooks_need_review_without_bypass",
     S.review_is_needed ~bypass_hook_trust:false [ S.Untrusted ]
     && not (S.review_is_needed ~bypass_hook_trust:false
               [ S.Trusted ]));
    ("fragmented_terminal_response_cannot_grant_startup_hook_trust",
     (* OSC reply fragments: digits/semicolons/letters
        never complete the trust row; only explicit
        enter on the selected trust row does. *)
     List.for_all
       (fun c ->
         S.shortcut_choice ~trusting_all:false c
         <> Some S.Trust_all_and_continue)
       [ '2'; '0'; ';'; 'r'; 'g'; 'b'; ':'; 'f'; '/' ]
     && S.shortcut_selection '2' = Some 1
     && S.selected_choice ~complete:true (Some 1)
        = Some S.Trust_all_and_continue);
    ("non_trust_startup_hook_shortcuts_remain_immediate",
     S.shortcut_choice ~trusting_all:false '1'
       = Some S.Review_hooks
     && S.shortcut_choice ~trusting_all:false '3'
        = Some S.Continue_without_trusting);
    ("renders_prompt",
     S.review_prompt_lines ~count:2 ~trust_error:None
       ~trusting_all:false
     = [ "Hooks need review"; "2 hooks are new or changed.";
         "Hooks can run outside the sandbox after you trust them.";
         "Review hooks"; "Trust all and continue";
         "Continue without trusting (hooks won't run)" ]);
    ("renders_prompt_with_trust_error",
     List.mem "Failed to trust hooks: config/batchWrite failed"
       (S.review_prompt_lines ~count:1
          ~trust_error:
            (Some "Failed to trust hooks: config/batchWrite failed")
          ~trusting_all:false)
     && List.mem "1 hook is new or changed."
          (S.review_prompt_lines ~count:1 ~trust_error:None
             ~trusting_all:false));
    ("picker_progress_blocks_selection",
     S.shortcut_choice ~trusting_all:true '1' = None
     && S.selected_choice ~complete:false (Some 1) = None
     && List.mem "Trusting hooks..."
          (S.review_prompt_lines ~count:1 ~trust_error:None
             ~trusting_all:true));
    ("physical_ctrl_c_cannot_confirm_startup_hook_trust_through_layout_binding",
     S.ctrl_c_action ~physical_ctrl_c:false
       ~layout_maps_to_ctrl_c:true ~ambiguous_config:false
     = `Ignore
     && S.ctrl_c_action ~physical_ctrl_c:true
          ~layout_maps_to_ctrl_c:false ~ambiguous_config:false
        = `Cancel_picker
     && S.ctrl_c_action ~physical_ctrl_c:true
          ~layout_maps_to_ctrl_c:true ~ambiguous_config:true
        = `Config_error);
    (* startup recovery *)
    ("draft_cleanup_preserves_the_hint_until_chat_or_stderr_takes_it",
     let cell = { S.hint = Some "migration" } in
     S.take_hint cell = Some "migration" && S.take_hint cell = None);
    ("recovery_keeps_edits_and_pastes_after_chatwidget_handoff",
     S.recovery_take ~submitted:false ~startup_complete:false
       ~snapshot:"startup draft"
     = Some "startup draft"
     && S.queued_pastes ~before_burst:[] ~queued_result:[ "p" ]
        = [ "p" ]);
    ("recovery_after_handoff_preserves_pending_vim_replace_key",
     S.apply_pending_replace
       { S.text = "abcd"; pastes = []; pending_replace = Some 'X' }
     = "Xbcd"
     && S.apply_pending_replace
          { S.text = "abcd"; pastes = []; pending_replace = None }
        = "abcd");
    ("recovery_refresh_stops_after_submission_or_startup_completion",
     S.recovery_take ~submitted:true ~startup_complete:false
       ~snapshot:"confirmed submission"
     = Some "confirmed submission"
     && S.recovery_take ~submitted:false ~startup_complete:true
          ~snapshot:"merged draft"
        = None);
    ("recovery_keeps_buffered_input_on_exit_or_queued_submission",
     S.recovered_text ~draft_text:"startup draft" ~buffered:"xy"
     = "startup draftxy");
    ("recovery_uses_pending_pastes_from_the_actual_queued_result",
     S.queued_pastes ~before_burst:[ "stale" ]
       ~queued_result:[ "actual" ]
     = [ "actual" ]);
    (* startup preflight *)
    ("startup_delays_composer_for_homes_without_authentication_state",
     S.delay_composer_for_first_login (home ())
     && not (S.delay_composer_for_first_login (home ~auth:true ())));
    ("startup_keeps_composer_when_home_state_cannot_be_confirmed",
     not (S.delay_composer_for_first_login
            (home ~confirmable:false ())));
    ("startup_keeps_composer_for_workload_identity_markers",
     not (S.delay_composer_for_first_login (home ~workload:true ())));
    ("startup_keeps_composer_when_system_configuration_is_possible",
     not (S.delay_composer_for_first_login (home ~system:true ())));
    ("startup_keeps_composer_when_managed_configuration_is_possible",
     not (S.delay_composer_for_first_login (home ~managed:true ())));
    (* startup presentation *)
    ("selected_profile_controls_submit_before_the_first_frame",
     S.profile_presentation ~submit:[] ~disable_paste_burst:true
       ~width:(Some 80) ~missing_local_parent:true
     = ([], true, Some 80)
     && S.profile_presentation ~submit:[ "f12" ]
          ~disable_paste_burst:true ~width:(Some 80)
          ~missing_local_parent:true
        = ([ "f12" ], true, Some 80));
    ("first_frame_respects_screen_and_status_line_overrides",
     S.first_frame_screen ~no_alt_screen:false
       ~fullscreen_transcript:None ~alternate_never:false
       ~status_line_empty:false
     = (true, true, true)
     && S.first_frame_screen ~no_alt_screen:true
          ~fullscreen_transcript:(Some true) ~alternate_never:false
          ~status_line_empty:false
        = (false, false, true)
     && S.first_frame_screen ~no_alt_screen:false
          ~fullscreen_transcript:(Some false) ~alternate_never:false
          ~status_line_empty:false
        = (true, false, true)
     && S.first_frame_screen ~no_alt_screen:false
          ~fullscreen_transcript:(Some true) ~alternate_never:true
          ~status_line_empty:true
        = (false, false, false));
    ("bootstrap_precedes_motion_but_first_frame_respects_it",
     S.bootstrap_motion ~config_valid:true ~animations_config:true
       ~motion_reduced:true
     = Ok (false, true)
     && (match
           S.bootstrap_motion ~config_valid:false
             ~animations_config:true ~motion_reduced:false
         with Error _ -> true | Ok _ -> false));
    (* startup orchestration *)
    ("websocket_credentials_and_payloads_are_not_recorded_even_at_trace",
     not (S.log_line_kept ~apply_filter:true
            ~target:"tungstenite::handshake::client")
     && S.log_line_kept ~apply_filter:true ~target:"codex_tui"
     && S.log_line_kept ~apply_filter:false
          ~target:"tungstenite::handshake::client");
    ("embedded_override_classification_needs_no_wizard_auth",
     let e =
       { S.excluded = true; overrides_block_discovery = true;
         overrides_may_block_auto_start = false;
         wizard_possible = false }
     in
     S.override_label e "in_process" = "discovery_only"
     && S.override_label
          { e with overrides_may_block_auto_start = true }
          "in_process"
        = "auto_start"
     && not
          (S.needs_wizard_auth
             { e with overrides_may_block_auto_start = true;
                      wizard_possible = true })
     && S.override_label
          { e with overrides_may_block_auto_start = true;
                   wizard_possible = true }
          "in_process"
        = "auto_start_unknown"
     && S.override_label e "unconfirmed" = "none");
    (* session archive commands *)
    ("archives_by_sqlite_name",
     match
       S.resolve_unique_name
         [ row ~sqlite:(Some "task") "t1" ] "task"
     with Ok r -> r.S.id = "t1" | Error _ -> false);
    ("unarchives_by_sqlite_name",
     match
       S.resolve_unique_name
         [ row ~sqlite:(Some "task") ~archived:true "t1" ] "task"
     with Ok r -> r.S.archived | Error _ -> false);
    ("session_commands_require_unique_explicit_exec_names",
     (match
        S.resolve_unique_name
          [ row ~sqlite:(Some "dup") ~exec:true "a";
            row ~sqlite:(Some "dup") ~exec:true "b" ]
          "dup"
      with Error e -> e = "Multiple sessions match" | Ok _ -> false));
    ("delete_refuses_same_label_in_active_and_archived_sessions",
     (match
        S.delete_by_name
          [ row ~sqlite:(Some "x") "a";
            row ~sqlite:(Some "x") ~archived:true "b" ]
          "x"
      with Error _ -> true | Ok _ -> false));
    ("refuses_action_with_stale_sqlite_collection",
     (match
        S.resolve_unique_name
          [ row ~sqlite:(Some "x") ~stale:true "a" ] "x"
      with Error _ -> true | Ok _ -> false));
    ("trusts_sqlite_name_over_legacy_index_for_delete",
     match
       S.delete_by_name
         [ row ~sqlite:(Some "real") ~legacy:(Some "old") "a" ]
         "real"
     with Ok r -> r.S.id = "a" | Error _ -> false);
    ("queues_non_interactive_and_custom_sessions_by_server_label",
     (match
        S.queue_by_server_label
          [ row ~sqlite:(Some "exec-label") ~exec:true "e1" ]
          "exec-label"
      with Ok r -> r.S.id = "e1" | Error _ -> false)
     && (match
           S.queue_by_server_label
             [ row ~sqlite:(Some "custom") "c1" ] "custom"
         with Ok r -> r.S.id = "c1" | Error _ -> false));
    (* unarchive prompt *)
    ("resume_prompt_snapshot",
     S.unarchive_prompt_lines ~action:"resume"
       ~thread_id:"019e72f4-e09a-70f2-b2c2-a153a57b8cc0"
       ~selected_cancel:false
     = [ "This conversation is archived";
         "  019e72f4-e09a-70f2-b2c2-a153a57b8cc0"; "";
         "› 1. Unarchive and resume"; "  2. Cancel"; "";
         "  enter continue · esc cancel" ]);
    ("fork_prompt_cancel_snapshot",
     List.mem "› 2. Cancel"
       (S.unarchive_prompt_lines ~action:"fork"
          ~thread_id:"019e72f4-e09a-70f2-b2c2-a153a57b8cc0"
          ~selected_cancel:true)
     && S.unarchive_key ~selected_cancel:true ~release:false "enter"
        = Some S.Cancel);
    ("confirmation_requires_an_accept_key",
     List.for_all
       (fun k ->
         S.unarchive_key ~selected_cancel:false ~release:false k
         = Some S.Cancel)
       [ "esc"; "n"; "2" ]
     && List.for_all
          (fun k ->
            S.unarchive_key ~selected_cancel:false ~release:false k
            = Some S.Quit)
          [ "ctrl-c"; "ctrl-d" ]
     && S.unarchive_key ~selected_cancel:false ~release:true "enter"
        = None
     && S.unarchive_key ~selected_cancel:false ~release:false "enter"
        = Some S.Unarchive_and_continue);
    ("inline_prompt_preserves_shell_context_snapshot",
     S.prompt_viewport ~inline:true ~content_height:6 ~original:24
     = (6, false));
    ("narrow_inline_prompt_wraps_snapshot",
     S.prompt_viewport ~inline:true ~content_height:9 ~original:24
     = (9, false)
     && List.length
          (S.unarchive_prompt_lines ~action:"resume"
             ~thread_id:"id" ~selected_cancel:false)
        = 7);
    ("inline_prompt_only_claims_content_height",
     fst (S.prompt_viewport ~inline:true ~content_height:5
            ~original:40)
     = 5
     && S.prompt_restored ~inline:true ~original:40 = (40, false));
    ("alternate_prompt_restores_original_viewport",
     S.prompt_viewport ~inline:false ~content_height:5 ~original:40
     = (40, true)
     && S.prompt_restored ~inline:false ~original:40 = (40, false));
    (* named session lookup *)
    ("resolves_name_and_preview_from_server_list",
     match
       S.lookup_paginated
         [ [ row ~sqlite:(Some "named") "t9" ] ] "named"
         ~index_name:(Some "named")
     with Ok r -> r.S.id = "t9" | Error _ -> false);
    ("paginated_exec_names_require_agreement_with_the_index",
     (match
        S.lookup_paginated
          [ [ row ~sqlite:(Some "exec-name") ~exec:true "e" ] ]
          "exec-name" ~index_name:(Some "other")
      with Error _ -> true | Ok _ -> false));
    ("rejects_duplicate_labels_across_server_pages",
     (match
        S.lookup_paginated
          [ [ row ~sqlite:(Some "dup") "a" ];
            [ row ~sqlite:(Some "dup") "b" ] ]
          "dup" ~index_name:(Some "dup")
      with Error _ -> true | Ok _ -> false));
    ("skips_stale_listed_thread_before_valid_label",
     match
       S.lookup_paginated
         [ [ row ~sqlite:(Some "x") ~stale:true "stale";
             row ~sqlite:(Some "x") "valid" ] ]
         "x" ~index_name:(Some "x")
     with Ok r -> r.S.id = "valid" | Error _ -> false);
    ("verifies_name_uniqueness_across_server_pages",
     (match
        S.lookup_paginated
          [ [ row ~sqlite:(Some "only") "a" ];
            [ row ~sqlite:(Some "other") "b" ] ]
          "only" ~index_name:(Some "only")
      with Ok r -> r.S.id = "a" | Error _ -> false)
     && (match
           S.lookup_paginated
             [ [ row ~sqlite:(Some "only") "a" ];
               [ row ~sqlite:(Some "only") "b" ] ]
             "only" ~index_name:(Some "only")
         with Error _ -> true | Ok _ -> false));
    (* managed new-thread defaults *)
    ("applies_managed_defaults_to_a_new_thread_config",
     let c =
       S.apply_managed_defaults ~config:(cfg ())
         ~managed_model:(Some "managed") ~managed_effort:(Some "high")
         ~explicit_model:false ~explicit_effort:false
         ~launch_model:None ~project_shadow_model:None
     in
     c.S.model = Some "managed" && c.S.reasoning_effort = Some "high");
    ("explicit_model_skips_managed_model_and_reasoning_effort",
     let c =
       S.apply_managed_defaults
         ~config:(cfg ~model:(Some "mine") ())
         ~managed_model:(Some "managed") ~managed_effort:(Some "high")
         ~explicit_model:true ~explicit_effort:false
         ~launch_model:None ~project_shadow_model:None
     in
     c.S.model = Some "mine" && c.S.reasoning_effort = None);
    ("explicit_reasoning_effort_skips_managed_model_and_reasoning_effort",
     let c =
       S.apply_managed_defaults
         ~config:(cfg ~effort:(Some "low") ())
         ~managed_model:(Some "managed") ~managed_effort:(Some "high")
         ~explicit_model:false ~explicit_effort:true
         ~launch_model:None ~project_shadow_model:None
     in
     c.S.model = None && c.S.reasoning_effort = Some "low");
    ("explicit_launch_overrides_take_precedence",
     let c =
       S.apply_managed_defaults ~config:(cfg ())
         ~managed_model:(Some "managed") ~managed_effort:(Some "high")
         ~explicit_model:false ~explicit_effort:false
         ~launch_model:(Some "launch") ~project_shadow_model:None
     in
     c.S.model = Some "launch");
    ("selected_custom_provider_and_service_tier_preserve_the_profile_model",
     let c =
       S.apply_managed_defaults
         ~config:
           (cfg ~model:(Some "custom-model") ~provider:"custom"
              ~tier:(Some "fast") ())
         ~managed_model:(Some "managed") ~managed_effort:(Some "high")
         ~explicit_model:false ~explicit_effort:false
         ~launch_model:None ~project_shadow_model:None
     in
     c.S.model = Some "custom-model" && c.S.provider = "custom"
     && c.S.service_tier = Some "fast");
    ("managed_defaults_win_when_a_project_setting_shadows_the_selected_profile",
     let c =
       S.apply_managed_defaults ~config:(cfg ())
         ~managed_model:(Some "managed") ~managed_effort:(Some "high")
         ~explicit_model:false ~explicit_effort:false
         ~launch_model:None
         ~project_shadow_model:(Some "project-model")
     in
     c.S.model = Some "managed");
    (* worktree startup *)
    ("recovery_message_names_checkout_and_safe_manual_action",
     let m = S.worktree_recovery_message ~checkout:"/tmp/wt" in
     String.length m > 20
     && (let rec has i =
           i + 7 <= String.length m
           && (String.sub m i 7 = "/tmp/wt" || has (i + 1))
         in
         has 0));
    ("explicit_remote_worktree_rejection_is_snapshotted",
     S.remote_worktree_error ~remote:true ~explicit:true
     = Some "`--worktree` is only supported for local sessions"
     && S.remote_worktree_error ~remote:false ~explicit:true = None);
    ("latest_directory_uses_turn_context_and_preserves_fallback",
     S.latest_directory ~turn_context_dir:(Some "/turn")
       ~fallback:"/fallback"
     = "/turn"
     && S.latest_directory ~turn_context_dir:None ~fallback:"/fallback"
        = "/fallback");
    ("refreshed_bundle_rechecks_source_during_config_reload",
     (match S.reload_bundle ~source_trusted:false with
      | Error e -> e = "explicitly untrusted source"
      | Ok () -> false)
     && S.reload_bundle ~source_trusted:true = Ok ());
    (* session start *)
    ("archived_session_requires_confirmation_before_resume_or_fork",
     (match
        S.start_archived ~confirmed:false ~action:`Resume
          ~thread_id:"t1"
      with Error _ -> true | Ok _ -> false)
     && S.start_archived ~confirmed:true ~action:`Resume
          ~thread_id:"t1"
        = Ok "t1"
     && (match
           S.start_archived ~confirmed:true ~action:`Fork
             ~thread_id:"t1"
         with Ok id -> id <> "t1" | Error _ -> false));
    ("session_start_error_surfaces_archived_guidance_without_rollout_path",
     let e =
       S.session_start_error ~archived:true
         ~rollout_path:"/secret/rollout.jsonl"
     in
     e = "Session is archived; unarchive it before resuming.");
    (* startup draft submission *)
    ("startup_enter_confirms_one_visible_draft_and_escape_cancels",
     let p = S.pump_key (pump "draft") "enter" in
     let taken, p = S.take_submission_intent p in
     taken && fst (S.take_submission_intent p) = false
     && (S.pump_key (pump "draft") "esc").S.submission_pending
        = false);
    ("startup_submission_honors_configured_submit_binding",
     let p = pump ~binding:"ctrl-enter" "ab\nc" in
     (S.pump_key p "enter").S.submission_pending = false
     && (S.pump_key p "ctrl-enter").S.submission_pending);
    ("startup_submission_accepts_enter_after_paste_ambiguity_expires",
     (S.pump_key (pump ~ambiguity:true "pasted draft") "enter")
       .S.submission_pending
     = false
     && (S.pump_key (pump ~ambiguity:false "pasted draft") "enter")
          .S.submission_pending);
    ("startup_submission_redirect_to_agents_preserves_only_editable_text",
     let p =
       S.preserve_editable_only (pump ~pending:true "editable")
     in
     p.S.draft_text = "editable" && not p.S.submission_pending);
    ("startup_submission_thread_change_preserves_only_editable_text",
     let p =
       S.preserve_editable_only
         (pump ~pending:true ~ambiguity:true "retained draft")
     in
     p.S.draft_text = "retained draft"
     && not p.S.submission_pending && not p.S.paste_ambiguity);
    (* startup draft layout *)
    ("owned_startup_keeps_the_live_bottom_geometry",
     S.startup_geometry ~owned:true ~live_bottom:12 ~fallback:4 = 12
     && S.startup_geometry ~owned:false ~live_bottom:12 ~fallback:4
        = 4);
    ("new_startup_decoration_tracks_draft_and_session_action",
     S.decoration_visible ~has_draft:true ~session_action:false
       ~welcome_opt_out:false
     && S.decoration_visible ~has_draft:false ~session_action:true
          ~welcome_opt_out:false
     && not
          (S.decoration_visible ~has_draft:false
             ~session_action:false ~welcome_opt_out:false));
    ("configured_welcome_opt_out_disables_blossom_and_clicks",
     not (S.blossom_click_enabled ~welcome_opt_out:true)
     && S.blossom_click_enabled ~welcome_opt_out:false
     && not
          (S.decoration_visible ~has_draft:true ~session_action:true
             ~welcome_opt_out:true));
    (* pagination / logs *)
    ("later_page_error_preserves_loaded_sessions",
     let p =
       S.page_error
         { S.loaded = 1; is_loading = true;
           next_cursor = Some "c"; pending_target = Some "t" }
     in
     p.S.loaded = 1 && not p.S.is_loading
     && p.S.next_cursor = None && p.S.pending_target = None);
    ("memory_and_file_logs_filter_events_and_spans_independently",
     S.log_contains ~disk:false ~private_span:true ~shared:true
     && not (S.log_contains ~disk:true ~private_span:true
               ~shared:false)
     && S.log_contains ~disk:true ~private_span:false ~shared:true);
    (* sidebar image *)
    ("sequential_jpeg_above_raster_limit_opens_at_sidebar_size",
     S.sidebar_label ~format:"JPG" ~width:6544 ~height:1721
     = "JPG · 6544 × 1721");
    ("split_progressive_preview_requires_intact_scans_and_enough_memory",
     S.progressive_preview ~intact_scans:true ~memory:100
       ~required:100
     && not
          (S.progressive_preview ~intact_scans:true ~memory:99
             ~required:100)
     && not
          (S.progressive_preview ~intact_scans:false ~memory:100
             ~required:100));
    ("sidebar_sends_pixels_directly_even_on_file_based_terminals",
     let file, payload = S.sidebar_payload ~file_based:true in
     file = None && String.length payload > 8);
    (* reactive *)
    ("bindings_share_work_and_keep_the_last_value_on_refresh_failure",
     let b = { S.value = None; generation = 0 } in
     S.binding_refresh b (Ok 42) = Ok 42
     && b.S.value = Some 42
     && S.binding_refresh b (Error "offline") = Error "offline"
     && b.S.value = Some 42);
    ("clearing_detaches_old_results_and_changing_input_cancels_orphaned_reads",
     let b = { S.value = Some 1; generation = 0 } in
     S.binding_clear b;
     b.S.value = None && not (S.binding_accepts b 0)
     && S.binding_accepts b b.S.generation);
    ("guarded_refresh_retains_cached_history_until_revocation",
     S.guarded_snapshot ~revoked:false ~cached:(Some 7) = Some 7
     && S.guarded_snapshot ~revoked:true ~cached:(Some 7) = None);
    ("task_progress_and_cancellation_do_not_require_ui_polls",
     let slot = { S.task = Some 42 } in
     S.task_take slot = Some 42 && S.task_take slot = None);
    (* realtime call *)
    ("local_calls_share_runtime_and_follow_auth_changes",
     not (S.realtime_permit_valid ~permit_account:"a"
            ~current_account:"b")
     && S.realtime_permit_valid ~permit_account:"b"
          ~current_account:"b"
     && S.assertion_fresh ~call_index:2 ~last_assertion_index:1
     && not (S.assertion_fresh ~call_index:1 ~last_assertion_index:1));
    ("local_calls_require_chatgpt_even_with_provider_credentials",
     not (S.realtime_call_allowed ~chatgpt_auth:false
            ~provider_credentials:true)
     && S.realtime_call_allowed ~chatgpt_auth:true
          ~provider_credentials:false);
    (* thread links *)
    ("only_exact_thread_links_are_navigable",
     let id = "019e60fc-0518-7c21-9596-980fe97225ba" in
     S.thread_id_of_destination ("codex://threads/" ^ id) = Some id
     && List.for_all
          (fun d -> S.thread_id_of_destination d = None)
          [ "https://threads/" ^ id;
            "codex://threads/" ^ id ^ "/extra";
            "codex://threads/" ^ id ^ "?other=1";
            "codex://threads/" ^ id ^ "#fragment";
            "codex://threads/not-a-thread" ]);
    ("thread_links_are_clickable_without_desktop_hyperlinks",
     S.thread_link_spans
       "codex://threads/019e60fc-0518-7c21-9596-980fe97225ba"
     = 1
     && S.thread_link_spans "https://example.test" = 0);
    (* image decode / truncation *)
    ("decodes_images_in_display_orientation",
     S.oriented_size ~width:40 ~height:20 ~orientation:(Some 6)
     = (20, 40)
     && S.oriented_size ~width:40 ~height:20 ~orientation:(Some 1)
        = (40, 20)
     && S.oriented_size ~width:40 ~height:20 ~orientation:None
        = (40, 20));
    ("rejects_images_larger_than_the_pixel_budget",
     S.within_pixel_budget ~width:100 ~height:100 ~budget:10_000
     && not
          (S.within_pixel_budget ~width:101 ~height:100
             ~budget:10_000));
    ("halfwidth_sound_marks_stay_with_their_grapheme_when_truncated",
     (* "ab" + halfwidth kana cluster + "c": width 5 *)
     S.truncate_clusters [ "a"; "b"; "ｶﾞ"; "c" ] 3 = [ "a"; "b" ]
     && S.truncate_clusters [ "a"; "b"; "ｶﾞ"; "c" ] 4
        = [ "a"; "b"; "ｶﾞ" ]);
    (* footer selection *)
    ("rendered_selection_preserves_unicode_links_and_the_selected_revision",
     S.selection_revision_kept ~rendered_revision:3
       ~selected_revision:3
     && S.selection_copy_text ~visible:"link text" ~hidden:"secret"
        = "link text");
    ("release_copy_and_cross_surface_drags_use_only_visible_text",
     S.selection_copy_text ~visible:"commit…" ~hidden:"hidden"
     = "commit…");
    ("stationary_clicks_are_deferred_but_dragging_back_does_not_activate",
     not (S.click_activates ~stationary:true ~dragged_back:false)
     && not (S.click_activates ~stationary:false ~dragged_back:true)
     && S.click_activates ~stationary:false ~dragged_back:false);
  ]

let pin_count = List.length all_pins
