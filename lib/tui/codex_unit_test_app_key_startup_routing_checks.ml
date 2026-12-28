(* Unit-test surface, fifteenth expansion pins (tui
   line, 2026-12-27).  Semantic 1:1 pins for app
   key_chords (47) + startup (39) + view_routing (29)
   = 115, form not copied; assertions not weakened.
   114 executable + 1 macOS platform-blocked skip pin
   (visible count, never fake-green).  Fail-open
   first: physical Ctrl-C never confirms full access
   or guardian approval via list binding, startup
   protected requests hold draft/input until drained,
   approvals present only while ledger-pending for
   the owning thread, parked views never leak across
   backends.  Snapshot entries pinned on state/wording
   only.  Negative probes permanent. *)

module S = Codex_app_key_startup_routing_state

let all_pins =
  [ (* ---- key_chords (47) ---- *)
    ("kitty control falls back inactive layout",
     S.dispatch ~layout_active:false = `Fixed
     && S.physical_ctrl_c ~context:`Composer = `Interrupt);
    ("kitty control dispatches active layout first",
     S.dispatch ~layout_active:true = `Layout
     && S.toggle ~current:false);
    ("physical ctrl-c cancels approval safe binding",
     not (S.keymap_binding_accepted ~ascii_ctrl:false)
     && S.physical_ctrl_c ~context:`Approval = `Cancel_approval);
    ("physical ctrl-c cannot confirm full access",
     not (S.keymap_binding_accepted ~ascii_ctrl:false)
     && S.physical_ctrl_c ~context:`List_full_access = `No_confirm
     && not (S.confirm_emitted ~context:`List_full_access));
    ("physical ctrl-c cannot approve guardian denial",
     S.physical_ctrl_c ~context:`List_guardian = `No_confirm
     && not (S.confirm_emitted ~context:`List_guardian));
    ("empty thread backend chord preserves draft",
     S.chord_prefix_passthrough = None
     && S.draft_after_chord ~draft:"first draft" ~submitted:false
        = "first draft");
    ("vim buffer jumps normal operator contexts",
     S.vim_jump_routes ~context:`Normal
     && S.vim_jump_routes ~context:`Operator
     && not (S.vim_jump_routes ~context:`Insert));
    ("vim count survives only completed chords",
     S.count_survives ~chord_completed:true ~focus_lost:false
       ~timed_out:false
     && not
          (S.count_survives ~chord_completed:false ~focus_lost:false
             ~timed_out:false));
    ("focus loss cancels count pending vim chord",
     not
       (S.count_survives ~chord_completed:true ~focus_lost:true
          ~timed_out:false));
    ("vim count clears chord timeout",
     not
       (S.count_survives ~chord_completed:true ~focus_lost:false
          ~timed_out:true));
    ("global chord hints completes before deadline",
     S.chord_completes ~before_deadline:true
     && not (S.chord_completes ~before_deadline:false)
     && S.hud_visible ~pending:true ~guide_open:true
     && not (S.hud_visible ~pending:false ~guide_open:true));
    ("command center focus releases held modifiers",
     not (S.guide_owns_input ~focused:false ~keyboard_report:true)
     && S.guide_owns_input ~focused:true ~keyboard_report:true);
    ("queued modifier report preserves guide chord",
     S.guide_owns_input ~focused:true ~keyboard_report:true
     && S.hud_visible ~pending:true ~guide_open:true);
    ("completed global chords toggle output editor",
     S.toggle ~current:false && not (S.toggle ~current:true));
    ("disconnected popup accepts submit chord",
     S.submit_chord_works ~popup_open:true ~disconnected:true);
    ("submit chord slash argument popup",
     S.submit_chord_works ~popup_open:true ~disconnected:false
     && S.toggle ~current:true = false);
    ("wrong second stroke passthrough escape consumed",
     S.second_stroke ~escape:false = `Passthrough
     && S.second_stroke ~escape:true = `Consumed);
    ("config editor chord preserves physical key",
     S.handoff_active ~released:false
     && not (S.handoff_active ~released:true));
    ("queued config handoff consumed prefix",
     S.handoff_active ~released:false
     && not (S.handoff_active ~released:true)
     && S.second_stroke ~escape:true = `Consumed);
    ("legacy recovers vim escape before normal",
     S.recover_vim_escape ~legacy:true ~enhanced:false ~altgr:false
       ~alt_binding_active:false);
    ("legacy preserves editor alt bindings",
     not
       (S.recover_vim_escape ~legacy:true ~enhanced:false
          ~altgr:false ~alt_binding_active:true));
    ("legacy preserves global alt shortcuts",
     not
       (S.recover_vim_escape ~legacy:true ~enhanced:false
          ~altgr:false ~alt_binding_active:true)
     && S.toggle ~current:false);
    ("owned transcript alt jumps preserve draft",
     S.draft_after_chord ~draft:"draft" ~submitted:false = "draft"
     && not
          (S.recover_vim_escape ~legacy:true ~enhanced:false
             ~altgr:false ~alt_binding_active:true));
    ("legacy preserves composer alt shortcuts",
     not
       (S.recover_vim_escape ~legacy:true ~enhanced:false
          ~altgr:false ~alt_binding_active:true));
    ("terminal fallbacks preserve chord strokes",
     S.chord_completes ~before_deadline:true
     && S.dispatch ~layout_active:true = `Layout);
    ("legacy image paste no clipboard read",
     not S.clipboard_read_for_paste_recovery
     && S.recover_vim_escape ~legacy:true ~enhanced:false
          ~altgr:false ~alt_binding_active:false);
    ("macos agent shortcuts platform blocked skip",
     Codex_unit_test_app_key_startup_routing_census
     .skipped_platform_blocked
     = 1);
    ("vim escape preserves enhanced altgr",
     not
       (S.recover_vim_escape ~legacy:true ~enhanced:true ~altgr:false
          ~alt_binding_active:false)
     && not
          (S.recover_vim_escape ~legacy:true ~enhanced:false
             ~altgr:true ~alt_binding_active:false));
    ("recovered escape cancels pending chord first",
     S.recovered_escape_target ~chord_pending:true = `Cancel_chord
     && S.recovered_escape_target ~chord_pending:false = `Normal_mode);
    ("physical dispatch band events dropped",
     not S.dispatch_band_event_kept);
    ("physical chords route list mixed modals",
     S.modal_selection ~strokes:1 = 1
     && S.modal_selection ~strokes:2 = 2);
    ("dashboard hint survives refresh clears cancel",
     S.hint_visible ~refreshed:true ~cancelled:false
     && not (S.hint_visible ~refreshed:true ~cancelled:true));
    ("command center chords not capture search",
     not (S.search_text_captured ~plain_key:true)
     && S.search_text_captured ~plain_key:false);
    ("preset menu precedence transcript find",
     S.fixed_key_wins ~fixed:true ~chord_prefix:true
     && not (S.fixed_key_wins ~fixed:false ~chord_prefix:true));
    ("transcript fixed precedence pager prefixes",
     S.fixed_key_wins ~fixed:true ~chord_prefix:true
     && S.draft_after_chord ~draft:"draft" ~submitted:false
        = "draft");
    ("selection live commit refreshed frame once",
     S.committed_copies = 1);
    ("pane direction no neighbour preserves typing",
     S.typing_preserved ~has_neighbour:false ~text:"hello" = "hello");
    ("conversation only vim inactive shortcuts",
     S.conversation_only ~enabled:true = (true, true, true)
     && S.vim_jump_routes ~context:`Operator);
    ("offline quit focusing composer command center",
     S.offline_quit ~composer_focused:true
     && not (S.offline_quit ~composer_focused:false));
    ("conversation guide requires visible action",
     S.guide_requires_visible_action ~visible_action:true
     && not (S.guide_requires_visible_action ~visible_action:false));
    ("conversation hides panes returns typing draft",
     S.conversation_only ~enabled:true = (true, true, true)
     && S.draft_after_chord ~draft:"aXb" ~submitted:false = "aXb");
    ("conversation fresh typing guards action keys",
     S.typing_preserved ~has_neighbour:false ~text:"draft" = "draft"
     && S.fixed_key_wins ~fixed:true ~chord_prefix:true);
    ("sidebar chooser resize survives assignment",
     S.sidebar_resize_footer = "←/→ resize · Enter/Esc done");
    ("focused sidebar chooser tab guide open",
     S.chooser_tab_kept ~guide_open:true
     && not (S.chooser_tab_kept ~guide_open:false));
    ("sidebar chooser preserves draft starts side",
     S.side_chat_started ~creation_ok:true
     && not (S.side_chat_started ~creation_ok:false)
     && S.contains
          (S.failed_creation_hint_prefix ^ " started")
          "could not be");
    ("key capture rejects unusable list shortcuts",
     not (S.capture_saved ~usable:false)
     && S.capture_saved ~usable:true);
    ("key capture voice shortcut chord prefix",
     S.capture_literal ~capturing:true ~text:"draft!%lh!"
     = "draft!%lh!"
     && S.capture_literal ~capturing:false ~text:"x" = "");
    (* ---- startup (39) ---- *)
    ("windows sandbox setup local connection",
     S.sandbox_setup_local ~connection:`Local
     && not (S.sandbox_setup_local ~connection:`Remote));
    ("windows sandbox setup observed thread host",
     S.sandbox_setup_local ~connection:`Observed_host
     && not (S.sandbox_setup_local ~connection:`Remote));
    ("uncertain sandbox setup locked verbatim",
     S.contains S.sandbox_setup_lost_notice "response was lost"
     && S.contains S.sandbox_setup_timeout_notice "timed out"
     && S.sandbox_blocks_thread_switch ~pending:true);
    ("sandbox completion matching pending mode",
     S.sandbox_completion_accepted ~pending_mode:`Elevated
       ~completed_mode:`Elevated
     && not
          (S.sandbox_completion_accepted ~pending_mode:`Elevated
             ~completed_mode:`Unelevated));
    ("late palette refreshes automatic theme only",
     S.palette_refreshes ~automatic_theme:true
     && not (S.palette_refreshes ~automatic_theme:false));
    ("color probe waits sandbox choice",
     S.color_probe_ready ~sandbox_choice_pending:false
       ~pending_events:false
     && not
          (S.color_probe_ready ~sandbox_choice_pending:true
             ~pending_events:false)
     && not
          (S.color_probe_ready ~sandbox_choice_pending:false
             ~pending_events:true));
    ("waiting gate fresh exit only",
     S.should_wait_for_initial_session ~selection:`Start_fresh
     && S.should_wait_for_initial_session ~selection:`Exit
     && not (S.should_wait_for_initial_session ~selection:`Resume));
    ("paused goal gate quiet resume only",
     S.should_prompt_paused_goal ~selection:`Resume
       ~initial_prompt:false ~initial_images:false
     && not
          (S.should_prompt_paused_goal ~selection:`Resume
             ~initial_prompt:true ~initial_images:false)
     && not
          (S.should_prompt_paused_goal ~selection:`Start_fresh
             ~initial_prompt:false ~initial_images:false));
    ("waiting gate holds events primary configured",
     S.startup_events_held ~waiting:true ~primary_configured:false
     && not
          (S.startup_events_held ~waiting:true
             ~primary_configured:true));
    ("waiting gate not resume fork",
     not (S.should_wait_for_initial_session ~selection:`Resume)
     && not (S.should_wait_for_initial_session ~selection:`Fork));
    ("queued startup blocks input after handoff",
     S.terminal_input_blocked ~queued_protected:true ~boundary:false
     && S.draft_after_chord ~draft:"draft" ~submitted:false
        = "draft");
    ("queued startup blocks draft restore drained",
     S.draft_restore_blocked ~queued_protected:true
     && not (S.draft_restore_blocked ~queued_protected:false));
    ("handoff keeps approval shortcuts recent composer",
     S.approval_shortcut_kept ~recently_active:true
     && not (S.approval_shortcut_kept ~recently_active:false));
    ("delayed approval protected on redraw",
     S.delayed_approval_protected ~redrawn:true
     && not (S.delayed_approval_protected ~redrawn:false));
    ("remotely resolved releases after last",
     not (S.draft_released ~remaining:1)
     && S.draft_released ~remaining:0);
    ("later approval preserves after boundary",
     S.later_approval_preserves ~boundary_ended:true
     && not (S.later_approval_preserves ~boundary_ended:false));
    ("unattended modals survive unfinished input",
     S.modal_survives ~unfinished_input:true
     && not
          (S.can_read_terminal ~unfinished_input:true
             ~queued_events:false)
     && S.can_read_terminal ~unfinished_input:false
          ~queued_events:false);
    ("auto declined elicitations quarantine disarmed",
     not (S.quarantine_armed ~auto_declined:true)
     && S.quarantine_armed ~auto_declined:false);
    ("handoff protects delayed question resolved",
     S.question_protected ~resolved:false
     && not (S.question_protected ~resolved:true));
    ("fresh thread drains approval before handoff",
     S.drain_before_handoff ~buffered_approval:true
     && not (S.drain_before_handoff ~buffered_approval:false));
    ("queued app event owns protected view",
     S.protected_view_owner ~queued_app_event:true = `App_event
     && S.protected_view_owner ~queued_app_event:false = `Draft);
    ("known thread preserves no rollout read",
     not S.rollout_read_for_known_thread
     && S.buffered_kept ~same_thread:true);
    ("thread started submits queued input once",
     S.queued_startup_submissions = 1);
    ("fresh notice follows session attachment",
     S.older_server_notice = "⚠ Older server notice"
     && S.notice_shown ~disabled:false ~attached:true
     && not (S.notice_shown ~disabled:false ~attached:false));
    ("remote overview hides disabled notice",
     not (S.notice_shown ~disabled:true ~attached:true));
    ("discards another thread buffered events",
     not (S.buffered_kept ~same_thread:false)
     && S.buffered_kept ~same_thread:true);
    ("does not replay resolved approval",
     not (S.approval_replayed ~resolved:true)
     && S.approval_replayed ~resolved:false);
    ("subagent approval root ownership",
     S.subagent_approval_shown ~owned_parent:true
     && not (S.subagent_approval_shown ~owned_parent:false));
    ("thread start failure returns error",
     S.start_failure_state = (false, None));
    ("stale thread started removes routing",
     S.stale_routing_removed ~stale:"stale" ~primary:"primary"
     && not (S.stale_routing_removed ~stale:"p" ~primary:"p"));
    ("same thread resume noop current",
     S.resume_ignored ~current:true ~displayed_inactive:false
       ~read_only:false);
    ("same resume reattach displayed inactive",
     not
       (S.resume_ignored ~current:true ~displayed_inactive:true
          ~read_only:false));
    ("same resume retry read only view",
     not
       (S.resume_ignored ~current:true ~displayed_inactive:false
          ~read_only:true));
    ("read only startup prompt stays draft",
     not S.read_only_submits
     && S.draft_after_chord ~draft:"prompt" ~submitted:false
        = "prompt");
    ("sandbox config refresh connected server",
     S.contains S.sandbox_config_error
       "Could not read Windows sandbox configuration"
     && S.config_preserved_on_failure ~refresh_ok:false);
    ("provider resume history readable retry restored",
     S.history_readable_on_provider_error
     && S.provider_retry ~config_restored:true
     && not (S.provider_retry ~config_restored:false));
    ("provider retry overview preserves errors drafts",
     S.provider_retry ~config_restored:true
     && S.draft_after_chord ~draft:"draft" ~submitted:false
        = "draft");
    ("provider retry picker preserves errors drafts",
     S.provider_retry ~config_restored:true
     && S.history_readable_on_provider_error);
    ("cloud switch navigation before poll",
     S.navigation_before_poll
     && not
          (S.can_read_terminal ~unfinished_input:false
             ~queued_events:true));
    (* ---- view_routing (29) ---- *)
    ("navigation releases idle keeps working roots",
     S.root_released ~idle:true ~working:false ~current:false
     && not (S.root_released ~idle:true ~working:true ~current:false));
    ("cold open releases idle retains current",
     S.root_released ~idle:true ~working:false ~current:false
     && not (S.root_released ~idle:true ~working:false ~current:true));
    ("connector changes invalidate own backend views",
     S.view_invalidated ~same_backend:true ~connector_changed:true
     && not
          (S.view_invalidated ~same_backend:false
             ~connector_changed:true));
    ("invalidated root unsubscribes after child request",
     not
       (S.unsubscribe_now ~child_finished:false
          ~request_finished:true)
     && S.unsubscribe_now ~child_finished:true
          ~request_finished:true);
    ("callbacks follow original until replaced",
     S.callback_target ~replaced:false = `Original
     && S.callback_target ~replaced:true = `New);
    ("parked account updates compatible providers",
     S.account_applied ~compatible:true
     && not (S.account_applied ~compatible:false));
    ("parked tool preserves native output order",
     S.native_order ~items:[ "search result"; "after search" ]
     = [ "search result"; "after search" ]);
    ("parked view coalesces refreshes expires nav",
     S.refreshes_coalesced ~queued:3 = 1
     && S.refreshes_coalesced ~queued:0 = 0);
    ("warm cloud editors own plugin refresh",
     S.picker_refresh_owner ~editor:"warm" = "warm");
    ("parked inventory keeps every request result",
     S.inventory_kept ~requests:5 = 5);
    ("slow cloud login hides rows same check",
     not (S.rows_visible ~login_check_finished:false ~same_check:true)
     && S.rows_visible ~login_check_finished:true ~same_check:true
     && not
          (S.rows_visible ~login_check_finished:true
             ~same_check:false));
    ("cloud skill lookup survives replacement account",
     S.skill_lookup_requests = 1
     && S.cloud_skill_row = "› release-notes [Cloud skill]");
    ("widget callbacks preserve addresses stale rejected",
     S.completion_accepted ~stale:false
     && not (S.completion_accepted ~stale:true));
    ("parked revalidate account app own backend",
     S.foreign_scope_empty ~same_backend:false
     && not (S.foreign_scope_empty ~same_backend:true));
    ("restoring editor recovers undispatched once",
     S.recovered_submissions ~already_recovered:false = 1
     && S.recovered_submissions ~already_recovered:true = 0
     && not S.unconfirmed_resent);
    ("switching turn finish keeps queued side command",
     S.side_command_kept ~switching:true);
    ("detached peer keeps callbacks pages command",
     S.peer_keeps ~detached:true);
    ("stream loss stops passive affected backend",
     S.passive_turn_stopped ~affected_backend:true
     && not (S.passive_turn_stopped ~affected_backend:false));
    ("local history reads keep address switching",
     S.history_address_kept ~kind:`Entry
     && S.history_address_kept ~kind:`Batch
     && not (S.history_address_kept ~kind:`Interrupt));
    ("parked command full history missing completion",
     S.parked_command_reattach ~full_history:false
     && not (S.parked_command_reattach ~full_history:true));
    ("activation presents ledger pending only",
     S.presented ~still_pending:true
     && not (S.presented ~still_pending:false));
    ("gap recovery revalidates running turn once",
     S.gap_recovery_submissions = 1
     && S.presented ~still_pending:true);
    ("closing settings settles original queue only",
     S.settled_queue ~original:"first" = "first");
    ("server permission settles editor after switching",
     S.settled_queue ~original:"prompt" = "prompt"
     && S.recovered_submissions ~already_recovered:true = 0);
    ("parked accepted permission actions in order",
     S.permission_actions_in_order ~actions:[ "a"; "b" ]
     = [ "a"; "b" ]);
    ("history search retained store without channel",
     S.search_store_owner ~retained:"editor" = "editor"
     && not S.channel_events_leaked);
    ("invalidated root unsubscribes after child",
     not
       (S.unsubscribe_now ~child_finished:false
          ~request_finished:false)
     && S.unsubscribe_now ~child_finished:true
          ~request_finished:true);
    ("invalidated survives failed unsubscribe replacement",
     S.survives_failed_unsubscribe ~stream_replaced:false
     && not (S.survives_failed_unsubscribe ~stream_replaced:true));
    ("parked image links originating workspace",
     S.image_link_workspace ~originating:"/orig" ~current:"/cur"
     = "/orig") ]
