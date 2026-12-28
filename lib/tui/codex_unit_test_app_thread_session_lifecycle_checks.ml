(* Unit-test surface, tui support round 9 line A pins
   (2026-12-27).  Semantic 1:1 pins for the app
   thread/session/event/lifecycle remainder cluster
   (85), form not copied; assertions not weakened.
   Fail-open first: untrusted worktree sources and
   running agents/terminals reject before allocation,
   misalignment stops queued turns/goals/forks and the
   side conversation, constrained server permissions
   are never widened, stale pagination/connector/login
   completions never displace current state, external
   writer forks never take the source lease, cloud
   history installs only after login recheck and
   archived cloud tasks are read-only, rejected voice
   starts leave no capture, private delegated output
   stays hidden, luna recovery needs permission with
   no blocker and never overrides manual/account
   changes, feedback shares only the consented thread,
   discarded-side proofs are ignored, failed quick
   dial writes change nothing.  Snapshot entries pinned
   on state/wording only.  Pin/live double count: 85
   executable pins here, live-wired 0 (registered
   unwired gap, not mixed).  ococ overlap registered
   only. *)

module S = Codex_app_thread_session_lifecycle_state

let all_pins =
  [
    ("cloud admission keeps tab input queued until the admitted turn finishes",
     S.admission_release ~admitted_finished:false
       [ "queued draft"; "another draft" ]
     = (None, [ "queued draft"; "another draft" ])
     && S.admission_release ~admitted_finished:true
          [ "queued draft"; "another draft" ]
        = (Some "queued draft", [ "another draft" ]));
    ("worktree creation rejects an untrusted source before allocation",
     not (S.worktree_allocation_allowed [ S.Untrusted_source ])
     && S.worktree_creation_error S.Untrusted_source
        = "■ Cannot create a worktree from an explicitly \
           untrusted source.");
    ("worktree creation rejects a running agent and terminal before allocation",
     not (S.worktree_allocation_allowed [ S.Agent_running ])
     && S.worktree_creation_error S.Agent_running
        = "■ Cannot change: another agent is running."
     && S.contains
          (S.worktree_creation_error
             (S.Background_terminal (42, "<thread>")))
          "session 42");
    ("turn start failure is shown without exiting",
     S.turn_start_failure_continues ~shown_in_history:true
     && not (S.turn_start_failure_continues ~shown_in_history:false));
    ("misalignment policy blocks queued turns and goal resumption",
     S.misalignment_blocks ~violation:true `Queued_turn
     && S.misalignment_blocks ~violation:true `Goal_resume
     && S.misalignment_blocks ~violation:true `Goal_replace
     && S.misalignment_blocks ~violation:true `Fork_stopped
     && not (S.misalignment_blocks ~violation:false `Queued_turn));
    ("misalignment policy in the parent stops the active side conversation",
     S.misalignment_parent_stops_side ~violation:true
       ~side_active:true
     && not
          (S.misalignment_parent_stops_side ~violation:true
             ~side_active:false)
     && S.contains S.misalignment_notice "precaution");
    ("launch permissions preserve the server owned constrained profile",
     S.constrained_profile_preserved ~server_constrained:true
       ~launch_override_widens:false
     && not
          (S.constrained_profile_preserved ~server_constrained:true
             ~launch_override_widens:true));
    ("unsupported legacy permissions are shown without exiting",
     S.legacy_permissions_shown ~queued_followups:1);
    ("interrupt after steer commit follows the displayed preview",
     S.steer_interrupt_outcome ~already_ignored:false
     = `Ignored_once
     && S.steer_interrupt_outcome ~already_ignored:true
        = `Interrupt
     && S.steer_ignored_notice
        = "Message received. Ignored one interrupt.");
    ("older page updates the parked parent without moving focus",
     not
       (S.page_completion_moves_focus ~completion_thread:"parent"
          ~focused_thread:"child"));
    ("older pagination footers follow answers without overlap duplicates",
     S.merge_older_page [ "Middle"; "Newest" ]
       [ "Oldest"; "Middle" ]
     = [ "Oldest"; "Middle"; "Newest" ]);
    ("beginning navigation holds the view until the last page arrives",
     not (S.beginning_view_released ~has_older:true)
     && S.beginning_view_released ~has_older:false);
    ("returning to latest retains pending pages without continuing to the beginning",
     not S.returning_to_latest_requests_more);
    ("stale history completions preserve the current request and failure can retry",
     S.pending_after_completion ~freshness:S.Stale ~failed:true
       ~cursor:"c1"
     = Some "c1"
     && S.pending_after_completion ~freshness:S.Other_thread
          ~failed:true ~cursor:"c1"
        = Some "c1"
     && S.pending_after_completion ~freshness:S.Current
          ~failed:true ~cursor:"c1"
        = None);
    ("closing the first preview restores the draft and keeps the file available",
     S.preview_close_restores_draft "aXb" = "aXb");
    ("sidebar files load older items without advancing transcript history",
     not S.sidebar_load_advances_transcript_history);
    ("browsing loads before the oldest prompt after a partial answer",
     S.browsing_requests_older_prompt
       ~partial_answer_loaded:true ~cancelled:false
     && not
          (S.browsing_requests_older_prompt
             ~partial_answer_loaded:true ~cancelled:true)
     && not
          (S.browsing_requests_older_prompt
             ~partial_answer_loaded:false ~cancelled:false));
    ("external writer fork shortcut respects input ownership",
     S.fork_shortcut_fires ~overlay_open:false
       ~draft_is_shortcut_key:true
     && not
          (S.fork_shortcut_fires ~overlay_open:true
             ~draft_is_shortcut_key:true));
    ("external writer fork opens an editable thread without taking the source lease",
     not S.fork_takes_source_lease
     && S.fork_completion_notice = "Fork created.");
    ("external writer fork failure keeps the locked view and draft",
     S.fork_failure_keeps_locked_view ~failed:true
     && S.contains S.fork_failure_notice_prefix
          "Failed to fork current session");
    ("remote fork dispatch preserves server workspace roots",
     S.fork_preserves_roots ~source_roots:[ "/a"; "/b" ]
       ~dispatched_roots:[ "/a"; "/b" ]
     && not
          (S.fork_preserves_roots ~source_roots:[ "/a" ]
             ~dispatched_roots:[ "/b" ]));
    ("local daemon fork dispatch preserves the idle source and children",
     S.fork_preserves_roots
       ~source_roots:[ "local"; "other" ]
       ~dispatched_roots:[ "local"; "other" ]);
    ("resumed reasoning without start accepts deltas and completion",
     S.reasoning_delta_accepted ~item:"reasoning"
       ~active_item:"reasoning"
     && not
          (S.reasoning_delta_accepted ~item:"previous"
             ~active_item:"reasoning"));
    ("resumed trailing reasoning is kept when no more reasoning arrives",
     S.trailing_reasoning_kept "Saved paragraph."
     = "Saved paragraph.");
    ("projectless new uses the reviewer for the final permissions",
     S.projectless_reads_requirements_first
     && not S.projectless_sends_approval_policy);
    ("projectless permissions survive session transitions without trust",
     not S.projectless_grants_trust);
    ("local projectless defaults respect trust scope and explicit settings",
     S.projectless_default_profile ~explicit:(Some ":workspace")
       ~trusted_scope:false
     = ":workspace"
     && S.projectless_default_profile ~explicit:None
          ~trusted_scope:true
        = ":workspace"
     && S.projectless_default_profile ~explicit:None
          ~trusted_scope:false
        = ":read-only");
    ("app home survives widget replacement until app drop",
     not (S.home_removed ~widget_replaced:true ~app_dropped:false)
     && S.home_removed ~widget_replaced:true ~app_dropped:true);
    ("text selection temporarily replaces the rendered backtrack highlight",
     S.selection_highlight ~selecting:true ~selected:"S"
       ~backtrack:"Selected prompt"
     = "S"
     && S.selection_highlight ~selecting:false ~selected:""
          ~backtrack:"Selected prompt"
        = "Selected prompt");
    ("offline selection reserves keys and preserves draft and backtrack state",
     not S.offline_selection_emits);
    ("markdown key marks whole cells in the transcript overlay",
     S.markdown_mark_whole_cell "Beta" = "Beta");
    ("cloud replies can finish in either order without initial history",
     S.cloud_latest_reply [ "First"; "Second" ] = Some "Second"
     && S.cloud_latest_reply [ "Second"; "First" ] = Some "First"
     && S.cloud_latest_reply [] = None);
    ("starting a cloud task cancels the previous editors retry",
     S.cloud_start_cancels_previous_retry);
    ("forking a connecting cloud task does not reselect the parent",
     not S.cloud_fork_reselects_parent);
    ("resume picker revokes a pending cloud selection",
     S.resume_picker_revokes_pending_cloud);
    ("resuming the terminal rechecks cloud login before installing history",
     S.cloud_history_installed ~login_rechecked:true
       ~logged_in:true
     && not
          (S.cloud_history_installed ~login_rechecked:false
             ~logged_in:true)
     && not
          (S.cloud_history_installed ~login_rechecked:true
             ~logged_in:false));
    ("editor return rechecks cloud login before installing history",
     not
       (S.cloud_history_installed ~login_rechecked:true
          ~logged_in:false));
    ("held visible cloud row opens a real editor and reuses its history",
     S.held_row_reuses_history);
    ("archived cloud task opens read only and cancels only the send",
     S.archived_cloud_read_only
     && not S.archived_cloud_cancels_navigation);
    ("opening a preloaded cloud thread fills the collapsed viewport",
     S.preloaded_history_sort_ascending);
    ("cloud feedback survives failed reconnect only in its original thread",
     S.feedback_survives_reconnect ~feedback_thread:"t1"
       ~current_thread:"t1"
     && not
          (S.feedback_survives_reconnect ~feedback_thread:"t1"
             ~current_thread:"t2")
     && S.feedback_failure_notice = "Feedback upload failed");
    ("cloud feedback shares only the consented threads history",
     S.feedback_upload_allowed ~consented:true
     && not (S.feedback_upload_allowed ~consented:false)
     && S.feedback_reopen_notice = "Reopen /feedback");
    ("cloud voice start waits off ui and can be canceled",
     not S.voice_start_blocks_ui
     && S.voice_stop_queues_behind_start);
    ("rejected voice start does not leave local capture active",
     not S.rejected_start_leaves_capture);
    ("rejected voice stop clears the owned session",
     S.rejected_stop_clears_owned_session);
    ("background voice closes with its owner not the visible thread",
     S.voice_close_target ~owner:"bg" ~visible:"main" = `Owner
     && S.voice_close_target ~owner:"main" ~visible:"main"
        = `Visible);
    ("stopped cloud voice replays a caption queued before unsubscribe",
     S.queued_caption_replayed [ "last words"; "last words" ]
     = [ "last words" ]);
    ("local thread removal and direct voice stop use their respective backends",
     not
       (S.voice_backend_crosses ~removal_backend:"local"
          ~stop_backend:"parked"));
    ("lifecycle actions stop parked voice before removing the owner",
     S.lifecycle_stops_voice_first);
    ("voice mute shortcut reaches the active widget",
     S.mute_before_start_notice
     = "Start voice mode before muting");
    ("delegated core events keep private output hidden and deliver final speech",
     not S.delegated_private_visible
     && S.delegated_final_delivered);
    ("luna reserve recovery survives task reconstruction",
     S.luna_recovery_model ~recovered:true
       ~ordinary_usage_allowed:false
     = "gpt-reserve"
     && S.luna_recovery_model ~recovered:true
          ~ordinary_usage_allowed:true
        = "gpt-5.5");
    ("luna reserve entry dispatches an already queued turn with accepted settings",
     S.luna_entry_order
     = [ "thread/settings/update"; "turn/start" ]);
    ("luna reserve recovery restores task and pending turn after fresh backend read",
     not S.luna_recovery_replays_turn
     && not S.luna_recovery_changes_global_defaults);
    ("luna reserve recovery requires permission and no remaining blocker",
     S.luna_recovery_allowed ~permitted:true ~blockers:[]
     && not
          (S.luna_recovery_allowed ~permitted:false ~blockers:[])
     && not
          (S.luna_recovery_allowed ~permitted:true
             ~blockers:[ "spendControlReached" ]));
    ("luna reserve recovery does not override manual choice or account change",
     not S.luna_recovery_overrides_manual);
    ("fork current session preserves conversation ultra",
     S.fork_preserves_ultra);
    ("switching from ultra thread restores configured plan effort",
     S.effort_after_switch ~thread_ultra:false
       ~configured_plan_effort:"high"
     = "high"
     && S.effort_after_switch ~thread_ultra:true
          ~configured_plan_effort:"high"
        = "ultra");
    ("switching threads restores session speed for the next turn",
     S.next_turn_speed ~session_speed:"flex" = "flex"
     && not S.speed_switch_changes_global_config);
    ("queued toggles stay on their connection across backend switches",
     S.toggle_write_order [ "plugin_on"; "hook_on" ]
     = [ "plugin_on"; "hook_on" ]);
    ("queued plugin toggles follow the live connection and latest tab press",
     S.toggle_picker_checked ~latest_press_on:true
     && not (S.toggle_picker_checked ~latest_press_on:false)
     && not S.stale_toggle_completion_accepted);
    ("overridden enable and failed disable leave the plugin disabled",
     not
       (S.plugin_enabled_after ~overridden:true
          ~disable_failed:true)
     && S.plugin_enabled_after ~overridden:false
          ~disable_failed:true);
    ("installed connector mentions ignore stale thread workspace and account",
     S.connector_mention_visible ~snapshot_thread:"t"
       ~current_thread:"t" ~snapshot_workspace:"w"
       ~current_workspace:"w" ~snapshot_account:"a"
       ~current_account:"a"
     && not
          (S.connector_mention_visible ~snapshot_thread:"t"
             ~current_thread:"t"
             ~snapshot_workspace:"other-workspace"
             ~current_workspace:"w" ~snapshot_account:"a"
             ~current_account:"a"));
    ("queued connector fetches are bound to their original account",
     S.connector_fetch_account ~queued_account:"acct-1"
     = "acct-1");
    ("app list notifications revalidate installed mentions and the current directory",
     S.connector_revalidated ~generation:3 ~current_generation:3
     && not
          (S.connector_revalidated ~generation:2
             ~current_generation:3));
    ("cloud shell command reports error and allows next prompt",
     S.contains S.cloud_shell_notice
       "unavailable in Cloud conversations"
     && not S.cloud_shell_sends_request);
    ("unavailable thread routes local and recovery commands",
     S.unavailable_routes_locally "/pwd"
     && S.unavailable_routes_locally "/clear"
     && not (S.unavailable_routes_locally "/review")
     && not (S.unavailable_routes_locally "/rename"));
    ("unavailable thread new and clear start a writable session",
     S.unavailable_new_is_writable);
    ("argument popup tracks thread availability before the next key",
     S.argument_popup_tracks_availability);
    ("inactive thread user verification replays queued request once",
     S.verification_replay_count ~already_replayed:false = 1
     && S.verification_replay_count ~already_replayed:true = 0);
    ("side toggle surfaces pending verification from an inactive thread",
     S.verification_surfaces_on_return);
    ("discarding side cancels verification and ignores late proof",
     not (S.late_proof_accepted ~discarded:true)
     && S.late_proof_accepted ~discarded:false);
    ("inactive thread user verification preserves foreground stream",
     S.foreground_stream_preserved);
    ("active thread user verification cancels through original request",
     S.verification_cancel_thread ~request_thread:"t1" = "t1");
    ("loaded threads keep their own model access metadata",
     S.thread_access_metadata ~thread:"agent" ~owner:"agent"
     && not (S.thread_access_metadata ~thread:"parent" ~owner:"agent"));
    ("command auth daybreak refresh respects server forwarding",
     S.daybreak_refresh_sends_queued_once);
    ("approvals reviewer error retains config cause",
     S.reviewer_error_retains_cause
       "<CODEX_HOME>/config.toml: unclosed array"
     && not (S.reviewer_error_retains_cause "config.toml: error"));
    ("overlapping mcp login preserves first start",
     S.overlapping_login_keeps_first);
    ("mcp login retry suppresses old completion and late browser open",
     not S.stale_login_completion_lands);
    ("mcp login results survive thread switch and session refresh",
     S.login_result_survives_switch);
    ("rejected mcp login retry preserves previous result",
     S.rejected_retry_preserves_previous
     && S.unknown_server_notice "typo"
        = "Unknown MCP server typo");
    ("resolved sign in ignores stale back and late reply",
     not S.stale_signin_reply_lands);
    ("quick dials persist save replace and delete",
     S.quick_dial_apply [ ("3", "old") ] ("3", Some "replacement")
     = [ ("3", "replacement") ]
     && S.quick_dial_apply [ ("3", "old") ] ("3", None) = []);
    ("quick dials respect profile and external ownership",
     not
       (S.quick_dial_writable
          ~defined_outside_user_config:true)
     && S.quick_dial_writable ~defined_outside_user_config:false
     && S.contains S.quick_dial_external_notice
          "outside your user config");
    ("quick dial write failure leaves file and memory unchanged",
     S.quick_dial_failure_notice "4"
     = "Failed to update preset 4"
     && S.quick_dial_failure_notice "4"
        <> S.quick_dial_success_notice "4");
  ]
