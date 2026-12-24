(* Transcription residual registry: bottom_pane declarations (unified_exec_footer..warnings_view_tests).
   Upstream codex-rs/tui at 52baeae.  Completeness pass:
   every upstream declaration whose name was absent from
   occx/lib/tui text is registered here with kind, source
   location and semantic detail (fn signature / const or
   type body / struct fields / enum variants / trait
   members, whitespace-collapsed).  Registry transcription
   only; bodies are not claimed implemented.  Generated
   by declaration scan; regenerate on baseline bumps.
   ococ overlap: registry only, no replacement. *)

type entry = {
  source : string; kind : string; name : string;
  detail : string;
}

let entries = [
  { source = "src/bottom_pane/unified_exec_footer.rs:17"; kind = "struct"; name = "UnifiedExecFooter";
    detail = "pub(crate) struct UnifiedExecFooter { processes }" };
  { source = "src/bottom_pane/unified_exec_footer.rs:28"; kind = "fn"; name = "set_processes";
    detail = "pub(crate) fn set_processes(&mut self, processes: Vec<String>) -> bool" };
  { source = "src/bottom_pane/unified_exec_footer.rs:91"; kind = "fn"; name = "desired_height_empty";
    detail = "fn desired_height_empty()" };
  { source = "src/bottom_pane/unified_exec_footer.rs:97"; kind = "fn"; name = "render_more_sessions";
    detail = "fn render_more_sessions()" };
  { source = "src/bottom_pane/unified_exec_footer.rs:108"; kind = "fn"; name = "render_many_sessions";
    detail = "fn render_many_sessions()" };
  { source = "src/bottom_pane/user_verification.rs:44"; kind = "enum"; name = "UserVerificationDecision";
    detail = "pub(crate) enum UserVerificationDecision { Verify, Cancel }" };
  { source = "src/bottom_pane/user_verification.rs:50"; kind = "struct"; name = "UserVerificationOption";
    detail = "struct UserVerificationOption { label, decision, shortcuts }" };
  { source = "src/bottom_pane/user_verification.rs:57"; kind = "enum"; name = "UserVerificationState";
    detail = "enum UserVerificationState { Prompt, Waiting, Complete }" };
  { source = "src/bottom_pane/user_verification.rs:121"; kind = "fn"; name = "apply_selection";
    detail = "fn apply_selection(&mut self, actual_idx: usize)" };
  { source = "src/bottom_pane/user_verification.rs:132"; kind = "fn"; name = "start_verification";
    detail = "fn start_verification(&mut self)" };
  { source = "src/bottom_pane/user_verification.rs:145"; kind = "fn"; name = "try_handle_shortcut";
    detail = "fn try_handle_shortcut(&mut self, key_event: &KeyEvent) -> bool" };
  { source = "src/bottom_pane/user_verification.rs:205"; kind = "fn"; name = "matches_app_server_request";
    detail = "fn matches_app_server_request(&self, request: &ResolvedAppServerRequest) -> bool" };
  { source = "src/bottom_pane/user_verification.rs:254"; kind = "fn"; name = "user_verification_options";
    detail = "fn user_verification_options(keymap: &ApprovalKeymap) -> Vec<UserVerificationOption>" };
  { source = "src/bottom_pane/user_verification.rs:279"; kind = "fn"; name = "request_details";
    detail = "fn request_details(request: &UserVerificationRequest) -> Box<dyn Renderable>" };
  { source = "src/bottom_pane/user_verification.rs:303"; kind = "fn"; name = "waiting_view";
    detail = "fn waiting_view(request: &UserVerificationRequest, keymap: &ListKeymap) -> Box<dyn Renderable>" };
  { source = "src/bottom_pane/user_verification_tests.rs:8"; kind = "fn"; name = "render_view_lines";
    detail = "fn render_view_lines(view: &UserVerificationView, width: u16, height: u16) -> String" };
  { source = "src/bottom_pane/user_verification_tests.rs:23"; kind = "fn"; name = "make_view";
    detail = "fn make_view() -> ( UserVerificationView, tokio::sync::mpsc::UnboundedReceiver<UserVerificationDecision>, )" };
  { source = "src/bottom_pane/user_verification_tests.rs:37"; kind = "fn"; name = "make_view_for_request";
    detail = "fn make_view_for_request( request: UserVerificationRequest, ) -> ( UserVerificationView, tokio::sync::mpsc::UnboundedReceiver<UserVerificationDecision>, )" };
  { source = "src/bottom_pane/user_verification_tests.rs:59"; kind = "fn"; name = "prompt_snapshot";
    detail = "fn prompt_snapshot()" };
  { source = "src/bottom_pane/user_verification_tests.rs:68"; kind = "fn"; name = "clipped_prompt_exposes_fullscreen_hint";
    detail = "fn clipped_prompt_exposes_fullscreen_hint()" };
  { source = "src/bottom_pane/user_verification_tests.rs:77"; kind = "fn"; name = "waiting_snapshot_and_duplicate_approval_suppression";
    detail = "fn waiting_snapshot_and_duplicate_approval_suppression()" };
  { source = "src/bottom_pane/user_verification_tests.rs:94"; kind = "fn"; name = "cancellation_is_available_before_and_during_verification";
    detail = "fn cancellation_is_available_before_and_during_verification()" };
  { source = "src/bottom_pane/user_verification_tests.rs:117"; kind = "fn"; name = "resolved_request_dismisses_the_matching_waiting_view";
    detail = "fn resolved_request_dismisses_the_matching_waiting_view()" };
  { source = "src/bottom_pane/user_verification_tests.rs:136"; kind = "fn"; name = "full_screen_request_is_available_before_and_during_verification";
    detail = "fn full_screen_request_is_available_before_and_during_verification()" };
  { source = "src/bottom_pane/user_verification_tests.rs:160"; kind = "fn"; name = "long_url_tokens_remain_visible_in_a_narrow_verification_prompt";
    detail = "fn long_url_tokens_remain_visible_in_a_narrow_verification_prompt()" };
  { source = "src/bottom_pane/user_verification_tests.rs:208"; kind = "fn"; name = "full_screen_pager_reaches_the_end_of_a_long_request";
    detail = "async fn full_screen_pager_reaches_the_end_of_a_long_request() -> std::io::Result<()>" };
  { source = "src/bottom_pane/view_stack.rs:15"; kind = "struct"; name = "ViewStack";
    detail = "pub(super) struct ViewStack<'a>(pub(super) &'a [Box<dyn BottomPaneView>]); fn dialog_area(view: &dyn BottomPaneView, are { Rect, width, height }" };
  { source = "src/bottom_pane/view_stack.rs:17"; kind = "fn"; name = "dialog_area";
    detail = "fn dialog_area(view: &dyn BottomPaneView, area: Rect) -> Rect" };
  { source = "src/bottom_pane/view_stack.rs:73"; kind = "struct"; name = "CenteredView";
    detail = "pub(crate) struct CenteredView<'a>(pub(crate) &'a dyn BottomPaneView); impl CenteredView<'_> { area, dialog_area }" };
  { source = "src/bottom_pane/view_stack.rs:109"; kind = "struct"; name = "DialogOverlay";
    detail = "pub(crate) struct DialogOverlay<'a> { backdrop, dialog }" };
  { source = "src/bottom_pane/view_stack_tests.rs:8"; kind = "struct"; name = "TestPane";
    detail = "struct TestPane { presentation }" };
  { source = "src/bottom_pane/view_stack_tests.rs:45"; kind = "fn"; name = "centered_dialog_retains_backdrop_and_routes_cursor";
    detail = "fn centered_dialog_retains_backdrop_and_routes_cursor()" };
  { source = "src/bottom_pane/voice_strip_tests.rs:8"; kind = "fn"; name = "active_strip";
    detail = "fn active_strip() -> VoiceStrip" };
  { source = "src/bottom_pane/voice_strip_tests.rs:49"; kind = "fn"; name = "active_dashboard_preserves_live_colors_controls_and_width";
    detail = "fn active_dashboard_preserves_live_colors_controls_and_width()" };
  { source = "src/bottom_pane/voice_strip_tests.rs:84"; kind = "fn"; name = "connecting_and_muted_indicators_follow_actual_capture";
    detail = "fn connecting_and_muted_indicators_follow_actual_capture()" };
  { source = "src/bottom_pane/voice_strip_tests.rs:127"; kind = "fn"; name = "waveform_preserves_real_sample_order_width_and_channel_colors";
    detail = "fn waveform_preserves_real_sample_order_width_and_channel_colors()" };
  { source = "src/bottom_pane/voice_strip_tests.rs:141"; kind = "fn"; name = "voice_controls_follow_configured_mute_binding_and_unbinding";
    detail = "fn voice_controls_follow_configured_mute_binding_and_unbinding()" };
  { source = "src/bottom_pane/warnings.rs:8"; kind = "fn"; name = "show_warnings";
    detail = "pub(crate) fn show_warnings( &mut self, entries: Vec<WarningEntry>, transcript: Arc<()>, daemon_restart_hint_at: Option<usize>, )" };
  { source = "src/bottom_pane/warnings.rs:26"; kind = "fn"; name = "active_warning";
    detail = "pub(crate) fn active_warning(&self) -> Option<&warnings_view::WarningsView>" };
  { source = "src/bottom_pane/warnings.rs:32"; kind = "fn"; name = "warnings_active";
    detail = "pub(crate) fn warnings_active(&self) -> bool" };
  { source = "src/bottom_pane/warnings_view.rs:68"; kind = "fn"; name = "set_keymap";
    detail = "pub(super) fn set_keymap(&mut self, keymap: &RuntimeKeymap)" };
  { source = "src/bottom_pane/warnings_view.rs:95"; kind = "fn"; name = "scroll_mouse";
    detail = "pub(crate) fn scroll_mouse(&self, event: MouseEvent) -> bool" };
  { source = "src/bottom_pane/warnings_view_render.rs:17"; kind = "const"; name = "WARNING_PANEL_CONTENT_ROWS";
    detail = "const WARNING_PANEL_CONTENT_ROWS: u16 = 10" };
  { source = "src/bottom_pane/warnings_view_tests.rs:53"; kind = "fn"; name = "warning_pages_copy_only_the_current_diagnostic";
    detail = "fn warning_pages_copy_only_the_current_diagnostic()" };
  { source = "src/bottom_pane/warnings_view_tests.rs:76"; kind = "fn"; name = "warning_pages_wrap_and_scroll_long_diagnostics";
    detail = "fn warning_pages_wrap_and_scroll_long_diagnostics()" };
  { source = "src/bottom_pane/warnings_view_tests.rs:101"; kind = "fn"; name = "scroll_hint_tracks_wheel_and_keys_across_wrapped_rows";
    detail = "fn scroll_hint_tracks_wheel_and_keys_across_wrapped_rows()" };
  { source = "src/bottom_pane/warnings_view_tests.rs:133"; kind = "fn"; name = "warnings_dismiss_only_drawn_pages_after_navigation_skips_a_frame";
    detail = "fn warnings_dismiss_only_drawn_pages_after_navigation_skips_a_frame()" };
  { source = "src/bottom_pane/warnings_view_tests.rs:171"; kind = "fn"; name = "warnings_keep_current_and_next_without_dismissing_unvisited_pages";
    detail = "fn warnings_keep_current_and_next_without_dismissing_unvisited_pages()" };
  { source = "src/bottom_pane/warnings_view_tests.rs:207"; kind = "fn"; name = "warning_links_preserve_destinations_when_wrapped_and_scrolled";
    detail = "fn warning_links_preserve_destinations_when_wrapped_and_scrolled()" };
]

let entry_count = List.length entries
