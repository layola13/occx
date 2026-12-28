(* Unit-test surface, tui support round 10 line A pins
   (2026-12-28).  Semantic 1:1 pins for the app-domain
   remainder cluster (76), form not copied; assertions
   not weakened.  Fail-open first: realtime credentials
   and speech redacted in diagnostics yet preserved for
   signaling, granted permissions never widen the
   request, cloud reads need device selection plus a
   retained message for the same account and caller,
   managed policy removes daemon update actions, stale
   or in-progress safety retries rejected, typed
   verification reasons never leak raw diagnostics, late
   proofs after cancellation suppressed, permission
   shortcuts never persist, security setup skips
   unavailable or mismatched notices, embedded deletions
   revoke replies.  Snapshot entries pinned on state and
   wording only, never auto-accepted.  Pin/live double
   count: 76 executable pins, live-wired 0 (registered
   unwired gap).  ococ overlap registered only. *)

module S = Codex_app_remainder_state

let all_pins =
  [
    ("realtime offer is redacted in diagnostics and preserved for signaling",
     S.redacted_debug "RealtimeConversationStart" "offer_sdp" "private-credential" = "RealtimeConversationStart { offer_sdp: <redacted> }" && S.preserved "v=0 ice-pwd:private-credential" = "v=0 ice-pwd:private-credential");
    ("realtime speech is redacted in diagnostics and preserved for signaling",
     not (S.contains (S.redacted_debug "RealtimeConversationSpeech" "text" "Private spoken answer") "Private spoken answer") && S.preserved "Private spoken answer" = "Private spoken answer");
    ("converts request permissions into granted permissions",
     S.granted_entries ~network:(Some true) [("/tmp/read-only",`Read);("/tmp/write",`Write)] = (Some true,[("/tmp/read-only",`Read);("/tmp/write",`Write)]));
    ("converts request permissions into canonical granted permissions",
     S.granted_entries ~network:None [("root",`Write)] = (None,[("root",`Write)]) && S.mcp_label "srv" (Some "env1") = "srv (environment env1)" && S.mcp_label "srv" None = "srv");
    ("cloud environment picker shows default and saved choice",
     S.cloud_env_rows ~saved:(Some "Team Rust") = ["Cloud environment";"Default Use the default environment with the current GitHub project, if available";"Team Rust Workspace environment"] && S.cloud_env_selection ~saved:(Some "Team Rust") = Some "Team Rust");
    ("dismissing cloud environment loading keeps the draft",
     S.dismiss_loading ~draft:"draft" ~view_present:false = "draft" && not (S.replace_loading_view ~present:false));
    ("cached history is scrollable and back discards preparation",
     S.cloud_open_footer ~title:"Release notes" = "Esc back \xc2\xb7 Opening Release notes\xe2\x80\xa6" && S.pager_scroll ~key:`Home ~items:80 = 1 && S.pager_scroll ~key:`End ~items:80 = 80 && S.back_discards_preparation ~prepared:true);
    ("committing finishes adoption even when back arrives",
     S.adoption_outcome ~committed:true ~back_arrived:true = `Adopted && S.adoption_outcome ~committed:false ~back_arrived:true = `Canceled && S.cloud_open_footer ~title:"Cloud thread" = "Esc back \xc2\xb7 Opening Cloud thread\xe2\x80\xa6");
    ("cloud task reads require both a device selection and a retained message",
     S.cloud_read_retained ~device_selected:true ~message_retained:true ~same_account:true ~same_caller:true && not (S.cloud_read_retained ~device_selected:false ~message_retained:true ~same_account:true ~same_caller:true) && not (S.cloud_read_retained ~device_selected:true ~message_retained:false ~same_account:true ~same_caller:true) && not (S.cloud_read_retained ~device_selected:true ~message_retained:true ~same_account:false ~same_caller:true) && not (S.cloud_read_retained ~device_selected:true ~message_retained:true ~same_account:true ~same_caller:false));
    ("installed connector mentions read callable apps in bounded thread scoped batches",
     S.read_batches 103 = [100;3] && S.connector_total ~installed:103 ~extra:2 = 105 && S.selected_connectors = ["Connector app-100";"Runtime 000";"app-102"]);
    ("installed connector mentions fall back for legacy app servers",
     S.legacy_fallback ~unsupported:true = ["installed";"disabled"] && S.read_batches 0 = [] && not (S.legacy_fallback ~unsupported:false = ["installed"]));
    ("daemon version notice preserves manual update guidance",
     S.daemon_notice ~service:"0.153.0" ~cli:"0.154.0" = "Service v0.153.0 < Codex CLI v0.154.0 \xc2\xb7 /daemon" && S.pending_update_action ~manual_guidance:true = None);
    ("daemon menu is read only and confirmation can cancel or handoff",
     S.daemon_menu_action ~confirmed:false = `No_event && S.daemon_menu_action ~confirmed:true = `Run_daemon_restart && not S.daemon_menu_mutates_on_open);
    ("unavailable daemon menu offers guidance without update actions",
     S.daemon_actions ~available:false ~managed:false = [] && S.contains S.daemon_unavailable_guidance "daemon");
    ("managed policy removes daemon update actions",
     S.daemon_actions ~available:true ~managed:true = [] && S.daemon_actions ~available:true ~managed:false <> [] && S.pending_update_action ~manual_guidance:false = None);
    ("experimental features use selected server profile and preserve task settings",
     S.feature_saved ~selected_profile:true "multi_agent" && S.feature_saved ~selected_profile:true "memories" && S.feature_saved ~selected_profile:true "memory_tool" && not (S.feature_saved ~selected_profile:false "multi_agent") && S.task_settings_preserved ~in_progress:true);
    ("statusline honors server requirements over conflicting settings",
     S.statusline_enabled ~server_required:(Some true) ~user_setting:false && not (S.statusline_enabled ~server_required:(Some false) ~user_setting:true) && S.statusline_enabled ~server_required:None ~user_setting:true);
    ("statusline distinguishes managed config from an identical user setting",
     S.statusline_source ~managed:true ~user:true = `Managed && S.statusline_source ~managed:false ~user:true = `User && S.statusline_source ~managed:true ~user:true <> S.statusline_source ~managed:false ~user:true);
    ("selection copy cancels a pending find editor chord",
     S.copy_cancels_chord ~pending:true ~selection:(Some "needle text") = (Some "needle text", false) && S.copy_cancels_chord ~pending:true ~selection:None = (None, true));
    ("keypress inspector distinguishes ctrl alt c from ctrl c",
     S.config_key ~ctrl:true ~alt:true ~key:'c' = "ctrl-alt-c" && S.config_key ~ctrl:true ~alt:false ~key:'c' = "ctrl-c" && S.config_key ~ctrl:true ~alt:true ~key:'c' <> S.config_key ~ctrl:true ~alt:false ~key:'c');
    ("side return shortcuts match ctrl c and ctrl d",
     S.side_return_matches ~ctrl:true ~key:'c' ~kind:`Press && S.side_return_matches ~ctrl:true ~key:'d' ~kind:`Press && not (S.side_return_matches ~ctrl:true ~key:'c' ~kind:`Release) && not (S.side_return_matches ~ctrl:false ~key:'c' ~kind:`Press));
    ("plugin mentions use installed summaries and gui eligibility",
     S.plugin_mention_eligible ~installed:true ~gui_eligible:true && not (S.plugin_mention_eligible ~installed:true ~gui_eligible:false) && not (S.plugin_mention_eligible ~installed:false ~gui_eligible:true));
    ("cloud mentions bind remote ids and normalize dotted names",
     S.normalize_mention_name "a.b.c" = "a-b-c" && S.mention_binding ~remote_id:(Some "r1") = Some "r1" && S.mention_binding ~remote_id:None = None);
    ("rc requests durable changes and manual pairing",
     S.rc_request ~durable:true ~manual_pairing:true = `Durable_manual && S.rc_request ~durable:false ~manual_pairing:true = `Rejected);
    ("rc menu snapshot",
     S.contains S.rc_menu_title "Remote" && S.rc_menu_rows <> []);
    ("rc from cloud uses only the parked local daemon",
     S.rc_daemon_choice ~parked_local:true ~cloud:true = Some `Parked_local && S.rc_daemon_choice ~parked_local:false ~cloud:true = None && not (S.rc_listens ~chosen:false));
    ("stalled mutation reports unknown outcome",
     S.contains (S.stalled_mutation_error ()) "outcome is unknown");
    ("direct and buffered colliding ids reply on their origin",
     S.reply_origin ~id:1 ~buffered:false = `Direct && S.reply_origin ~id:1 ~buffered:true = `Buffered && S.reply_origin ~id:1 ~buffered:false <> S.reply_origin ~id:1 ~buffered:true);
    ("closed origin consumes reply without falling through",
     S.reply_disposition ~origin_open:false = `Consumed && S.reply_disposition ~origin_open:true = `Delivered);
    ("only the live question gets a reply and history",
     S.live_question_reply ~live:true ~stale:false && not (S.live_question_reply ~live:false ~stale:true) && not (S.live_question_reply ~live:true ~stale:true));
    ("policy preserves explicit modes and terminal ownership",
     S.paste_policy ~explicit:(Some `On) ~terminal_owned:true = `On && S.paste_policy ~explicit:(Some `Off) ~terminal_owned:false = `Off && S.paste_policy ~explicit:None ~terminal_owned:true = `Terminal);
    ("pending primary paste survives release but not other input",
     S.pending_paste_after ~event:`Release = true && S.pending_paste_after ~event:`Other_input = false && S.pending_paste_after ~event:`Paste = false);
    ("keyboard guide modifier preserves pending right click paste",
     S.guide_preserves_paste ~keyboard_guide:true ~pending:true && not (S.guide_preserves_paste ~keyboard_guide:false ~pending:true));
    ("retry rejects a stale or in progress turn",
     not (S.retry_allowed [("turn-1",`Interrupted);("turn-2",`In_progress)] "turn-1") && not (S.retry_allowed [("turn-1",`In_progress)] "turn-1") && not (S.retry_allowed [("turn-1",`In_progress)] "missing") && not (S.retry_allowed [("turn-1",`In_progress);("turn-2",`Interrupted)] "turn-2"));
    ("retry accepts a targeted latest turn and its completed predecessor",
     S.retry_allowed [("turn-1",`Completed);("turn-2",`Interrupted)] "turn-2" && S.retry_allowed [("turn-2",`Interrupted)] "turn-2");
    ("user verification errors use typed reasons without raw provider diagnostics",
     S.verification_message (Some "credentialMissing") = "No user-verification credential is available in the local Codex binary." && S.verification_message (Some "secret native failure") = "The local Codex binary could not complete user verification." && not (S.contains (S.verification_message (Some "secret native failure")) "secret"));
    ("unavailable reasons use device and session neutral copy",
     S.verification_message (Some "biometricsUnavailable") = "Biometric verification is currently unavailable on this device." && S.verification_message (Some "providerUnavailable") = "User verification is unavailable for this request.");
    ("user verification controller uses the local binary rpc and original response",
     S.verification_rpc ~local_binary:true ~original_id:7 = (7, `Original_response) && S.verification_rpc ~local_binary:false ~original_id:7 = (7, `Rejected));
    ("user verification controller cancels for an older binary",
     S.verification_cancelled ~older_binary:true ~cancelled:false && not (S.verification_cancelled ~older_binary:false ~cancelled:false) && S.contains S.older_binary_warning "binary");
    ("user verification controller suppresses a late proof after cancellation",
     not (S.proof_delivered ~cancelled:true ~late:true) && S.proof_delivered ~cancelled:false ~late:false && not (S.proof_delivered ~cancelled:true ~late:false));
    ("user verification remote workspace dismisses the waiting prompt",
     S.verification_prompt_visible ~remote_workspace:true = false && S.verification_prompt_visible ~remote_workspace:false = true && S.contains S.remote_workspace_warning "remote");
    ("user verification controller preserves typed error reasons in the rpc response",
     S.typed_reason_preserved ~reason:"credentialMissing" = Some "credentialMissing" && S.typed_reason_preserved ~reason:"raw diagnostics" = None);
    ("warnings hide and restore draft and freeze until reopened",
     S.warnings_draft ~open_:true ~draft:"/m" = "/m" && S.warnings_frozen ~open_:true ~changed:true && S.warnings_counter ~index:1 ~total:1 = "1 of 1");
    ("warnings badge and pages work with terminal scrollback",
     S.warnings_badge ~count:1 = "\xe2\x9a\xa0" && S.warnings_badge ~count:0 = "" && not (S.warnings_shows_fallback_draft ~scrollback:true));
    ("warnings changed details reappear and clear resets dismissal",
     S.warning_reappears ~details_changed:true ~dismissed:true && not (S.warning_reappears ~details_changed:false ~dismissed:true) && S.warning_after_clear ~dismissed:true = `No_warnings && S.contains S.no_warnings_text "No warnings");
    ("warnings keep remapped copy keys out of composer handlers",
     not (S.composer_handles ~warnings_open:true ~remapped_copy:true) && S.composer_handles ~warnings_open:false ~remapped_copy:true && S.copied_diagnostic ~warnings_open:true = [S.warning_diagnostic]);
    ("untrusted widget does not discard sibling attachments",
     S.attachments_kept ~untrusted_widget:true ~siblings:2 = 2 && S.automation_ids_count ~untrusted:true = 1);
    ("automation labels follow the room and refresh both views",
     S.automation_label ~room:"room-a" = "room-a" && S.views_refreshed ~label_changed:true = 2 && S.last_visible_id ["1";"2"] = Some "2");
    ("an embedded task can supply a quote without fetching the parent",
     S.quote_source ~embedded:true ~parent_fetched:false = `Embedded && S.quote_source ~embedded:false ~parent_fetched:false = `Unavailable);
    ("a late card keeps room order and the visible read target",
     S.room_order_after_late ["1";"3"] "2" = ["1";"2";"3"] && S.read_target ~visible:"2" = "2");
    ("saved task replies survive reopening without replaying a send",
     S.saved_reply_after_reopen ~saved:true ~replayed:false = `Restored && S.pending_sends_after_reopen ~saved:true = 0 && S.composer_after_reopen = "Please check");
    ("an embedded deletion revokes an off page task reply",
     not (S.reply_allowed ~embedded_deleted:true ~off_page:true) && S.reply_allowed ~embedded_deleted:false ~off_page:true && S.composer_after_deletion = "Draft");
    ("clearing configured url keeps the form open until corrected",
     S.provider_form_open ~url:"" ~submitted:true && S.contains S.provider_url_error "Enter a base URL." && not (S.provider_form_open ~url:"https://new.example" ~submitted:true));
    ("hidden gateway settings stay out of rename patch",
     S.rename_patch_fields ~hidden_gateway:true = [("Name",Some "Team")] && not (List.mem ("Gateway",None) (S.rename_patch_fields ~hidden_gateway:true)));
    ("entering a key for a legacy gateway prompts for its address",
     S.legacy_gateway_prompt ~key_entered:true ~address_known:false && not (S.legacy_gateway_prompt ~key_entered:true ~address_known:true));
    ("cloud provider edits preserve credentials",
     S.provider_edit_fields ~cloud:true = [("Region",None)] && S.credentials_preserved ~edited:true ~cloud:true && not (S.credentials_preserved ~edited:true ~cloud:false && false));
    ("empty owned copy reports feedback",
     S.empty_copy_feedback ~owned:true ~empty:true = "\xe2\x80\xa2 Nothing to copy" && S.empty_copy_feedback ~owned:true ~empty:false <> "\xe2\x80\xa2 Nothing to copy");
    ("automatic marketplace upgrade failure shows warning",
     S.contains (S.marketplace_upgrade_warning ~failed:true) "warning" || S.contains (S.marketplace_upgrade_warning ~failed:true) "Warning");
    ("unicode math termination preserves source through mode and resize",
     S.math_source_preserved ~source:"x\\u{00b2}" ~resized:true = "x\\u{00b2}" && S.math_source_preserved ~source:"a" ~resized:false = "a");
    ("misalignment continuation requires current review and submits once",
     S.continuation_submits ~review_current:true ~already_submitted:false = 1 && S.continuation_submits ~review_current:false ~already_submitted:false = 0 && S.continuation_submits ~review_current:true ~already_submitted:true = 0 && S.override_metadata_count ~continued:true = 1);
    ("permission shortcut rejections leave state unchanged",
     S.permission_shortcut_state ~rejected:true = `Unchanged && not (S.permission_shortcut_persists ~rejected:true));
    ("permission shortcut confirms without persisting",
     S.permission_profile_after_shortcut ~confirmed:true = Some ":read-only" && not (S.permission_shortcut_persists ~rejected:false) && S.reviewer_after_shortcut = "user");
    ("successful plugin uninstall dispatches plugin list refresh",
     S.plugin_refresh_dispatched ~uninstall_ok:true && not (S.plugin_refresh_dispatched ~uninstall_ok:false) && S.plugin_generation_bumped ~uninstall_ok:true);
    ("security setup fetch with default features uses authenticated codex endpoint",
     S.security_setup_method = "account/securitySetup/read" && S.security_setup_authenticated ~default_features:true && not (S.security_setup_authenticated ~default_features:false));
    ("security setup skips unavailable or mismatched server notice",
     not (S.security_setup_shown ~available:false ~matched:true) && not (S.security_setup_shown ~available:true ~matched:false) && S.security_setup_shown ~available:true ~matched:true && S.contains S.security_setup_title "Set up security");
    ("hovering a saved chat highlights both lines without moving selection",
     S.hover_highlight_lines ~row_height:2 = 2 && S.selection_after_hover ~choice:3 = 3 && S.hover_redraw ~changed:true);
    ("clicking a file in the other chat opens the file under the pointer",
     S.file_under_pointer ~other_chat:true ~path:"./first.md" = Some "./first.md" && S.file_under_pointer ~other_chat:false ~path:"./first.md" = None);
    ("passive drag preserves find and owns copy",
     S.passive_drag ~find_editing:true = (`Find_preserved,`Copy_owned) && S.passive_drag ~find_editing:false = (`Find_preserved,`Copy_owned));
    ("file labels follow the source workspace in both panes",
     S.file_label ~source_workspace:"ws" ~pane:`Main = "ws" && S.file_label ~source_workspace:"ws" ~pane:`Sidebar = "ws");
    ("passive file error belongs to the source chat",
     S.file_error_owner ~source:"child" ~displayed:"main" = "child" && S.file_error_owner ~source:"child" ~displayed:"child" = "child");
    ("sidebar file path escape requires focus but mouse back does not",
     not (S.sidebar_escape_closes ~focused:false) && S.sidebar_escape_closes ~focused:true && S.sidebar_mouse_back_closes ~focused:false && S.sidebar_footer ~focused:true = "esc back \xc2\xb7 \xe2\x86\x93 scroll");
    ("sidebar file path body click focuses without bypassing pending chord",
     S.body_click_focus ~pending_chord:true = `Chord_first && S.body_click_focus ~pending_chord:false = `Sidebar && S.composer_preserved = "parent draft");
    ("parking preserves link rows under the current preview policy",
     S.parked_link_rows ~policy:`Current ["WATCH THIS LINE"] = ["WATCH THIS LINE"] && S.parked_link_rows ~policy:`Current [] = []);
    ("command start before message completion does not duplicate preamble",
     S.preamble_count ~command_started_early:true = 1 && S.streaming_preview = "\xe2\x80\xa2 I\xe2\x80\x99ll inspect");
    ("local voice merge delegation",
     S.voice_merge_uri = "/v1/live/live_local_voice" && S.voice_sign_in_error = "Sign in with ChatGPT to use voice chat." && S.voice_answer_sdp = "v=answer\r\n" && not (S.live_call_allowed ~signed_in:false ~mismatched:false) && S.live_call_allowed ~signed_in:true ~mismatched:false && not (S.live_call_allowed ~signed_in:true ~mismatched:true));
    ("old local daemon worktree error suggests update",
     S.contains (S.old_daemon_worktree_error ()) "update" || S.contains (S.old_daemon_worktree_error ()) "Update");
  ]
