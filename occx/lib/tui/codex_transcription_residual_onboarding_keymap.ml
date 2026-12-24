(* Transcription residual registry: onboarding, keymap, keymap_setup, config_panel, clipboard_copy, clipboard_paste, app_backtrack declarations.
   Upstream codex-rs/tui at 52baeae.  Completeness pass:
   every upstream declaration whose name was absent from
   occx/lib/tui text is registered here with kind, source
   location and semantic detail (fn signature / const or
   type body / struct fields / enum variants / trait
   members, whitespace-collapsed).  Registry transcription
   only; bodies are not claimed implemented.  Generated
   by declaration scan; regenerate on baseline bumps.
   ococ overlap: registry only, no replacement.
   Body round twenty-nine (completeness deepening round
   twenty-eight): first 91 entries (clipboard_copy..
   keymap_setup capture helpers) moved to body modules;
   70 remain. *)

type entry = {
  source : string; kind : string; name : string;
  detail : string;
}

let entries = [
  { source = "src/keymap_setup/capture_tests.rs:64"; kind = "fn"; name = "chord_capture_instruction_snapshots";
    detail = "fn chord_capture_instruction_snapshots()" };
  { source = "src/keymap_setup/capture_tests.rs:85"; kind = "fn"; name = "chord_capture_instructions_wrap_to_narrow_panes";
    detail = "fn chord_capture_instructions_wrap_to_narrow_panes()" };
  { source = "src/keymap_setup/capture_tests.rs:120"; kind = "fn"; name = "captures_repeated_strokes_but_ignores_auto_repeat";
    detail = "fn captures_repeated_strokes_but_ignores_auto_repeat()" };
  { source = "src/keymap_setup/capture_tests.rs:155"; kind = "fn"; name = "modified_escape_is_captured_as_a_chord_stroke";
    detail = "fn modified_escape_is_captured_as_a_chord_stroke()" };
  { source = "src/keymap_setup/capture_tests.rs:193"; kind = "fn"; name = "replacing_one_list_binding_with_chord_preserves_other_alternatives";
    detail = "fn replacing_one_list_binding_with_chord_preserves_other_alternatives()" };
  { source = "src/keymap_setup/capture_tests.rs:260"; kind = "fn"; name = "physical_cancel_capture_warns_and_allows_another_list_key";
    detail = "fn physical_cancel_capture_warns_and_allows_another_list_key()" };
  { source = "src/keymap_setup/capture_tests.rs:317"; kind = "fn"; name = "capture_preserves_unicode_keys_without_a_list_cancellation_conflict";
    detail = "fn capture_preserves_unicode_keys_without_a_list_cancellation_conflict()" };
  { source = "src/keymap_setup/capture_tests.rs:362"; kind = "fn"; name = "formatting_character_capture_keeps_the_view_open";
    detail = "fn formatting_character_capture_keeps_the_view_open()" };
  { source = "src/keymap_setup/debug.rs:137"; kind = "fn"; name = "show_delayed_hint_for_test";
    detail = "pub(crate) fn show_delayed_hint_for_test(&mut self)" };
  { source = "src/keymap_setup/menu_tests.rs:13"; kind = "fn"; name = "child_menus";
    detail = "fn child_menus(runtime: &RuntimeKeymap) -> [(&'static str, SelectionViewParams); 3]" };
  { source = "src/keymap_setup/menu_tests.rs:50"; kind = "fn"; name = "render_menu";
    detail = "fn render_menu(view: &ListSelectionView) -> Vec<String>" };
  { source = "src/keymap_setup/menu_tests.rs:68"; kind = "fn"; name = "child_menu_hints_and_actions_follow_configured_list_bindings";
    detail = "fn child_menu_hints_and_actions_follow_configured_list_bindings()" };
  { source = "src/keymap_setup/menu_tests.rs:101"; kind = "fn"; name = "disabled_reason_wraps_in_the_description_column";
    detail = "fn disabled_reason_wraps_in_the_description_column()" };
  { source = "src/keymap_setup/picker_tests.rs:15"; kind = "fn"; name = "tabs_and_search_keep_production_picker_geometry_stable";
    detail = "fn tabs_and_search_keep_production_picker_geometry_stable()" };
  { source = "src/onboarding/auth.rs:1349"; kind = "const"; name = "PRODUCTION_LENGTH_AUTH_URL";
    detail = "const PRODUCTION_LENGTH_AUTH_URL: &str = concat!( \"https://auth.openai.com/oauth/authorize?\", \"response_type=code&\", \"client_id=app_EMoamEEZ73f0CkXaXp7hrann&\", \"redirect_uri=http%3A%2F%2Flocalhost%3A1455%2Fauth%2Fcallbac" };
  { source = "src/onboarding/auth.rs:1365"; kind = "fn"; name = "opens_login_browser_for_local_app_servers";
    detail = "fn opens_login_browser_for_local_app_servers() -> color_eyre::Result<()>" };
  { source = "src/onboarding/auth.rs:1408"; kind = "fn"; name = "login_can_complete_while_browser_is_opening";
    detail = "async fn login_can_complete_while_browser_is_opening()" };
  { source = "src/onboarding/auth.rs:1436"; kind = "fn"; name = "widget_forced_chatgpt";
    detail = "pub(super) async fn widget_forced_chatgpt() -> (AuthModeWidget, TempDir)" };
  { source = "src/onboarding/auth.rs:1502"; kind = "fn"; name = "api_key_entry_snapshots";
    detail = "async fn api_key_entry_snapshots()" };
  { source = "src/onboarding/auth.rs:1525"; kind = "fn"; name = "api_key_flow_disabled_when_chatgpt_forced";
    detail = "async fn api_key_flow_disabled_when_chatgpt_forced()" };
  { source = "src/onboarding/auth.rs:1541"; kind = "fn"; name = "bedrock_option_requires_feature_and_api_login_permission";
    detail = "async fn bedrock_option_requires_feature_and_api_login_permission()" };
  { source = "src/onboarding/auth.rs:1616"; kind = "fn"; name = "saving_api_key_is_blocked_when_chatgpt_forced";
    detail = "async fn saving_api_key_is_blocked_when_chatgpt_forced()" };
  { source = "src/onboarding/auth.rs:1633"; kind = "fn"; name = "existing_non_oauth_chatgpt_login_counts_as_signed_in";
    detail = "async fn existing_non_oauth_chatgpt_login_counts_as_signed_in()" };
  { source = "src/onboarding/auth.rs:1649"; kind = "fn"; name = "cancel_active_attempt_resets_browser_login_state";
    detail = "async fn cancel_active_attempt_resets_browser_login_state()" };
  { source = "src/onboarding/auth.rs:1668"; kind = "fn"; name = "cancel_active_attempt_notifies_device_code_login";
    detail = "async fn cancel_active_attempt_notifies_device_code_login()" };
  { source = "src/onboarding/auth.rs:1690"; kind = "fn"; name = "collect_osc8_chars";
    detail = "fn collect_osc8_chars(buf: &Buffer, area: Rect, url: &str) -> String" };
  { source = "src/onboarding/auth.rs:1708"; kind = "fn"; name = "continue_in_browser_preserves_long_link_and_footer_at_narrow_width";
    detail = "fn continue_in_browser_preserves_long_link_and_footer_at_narrow_width()" };
  { source = "src/onboarding/auth.rs:1747"; kind = "fn"; name = "chatgpt_success_message_renders_osc8_hyperlinks";
    detail = "fn chatgpt_success_message_renders_osc8_hyperlinks()" };
  { source = "src/onboarding/auth.rs:1809"; kind = "fn"; name = "auth_widget_suppresses_animations_when_device_code_is_visible";
    detail = "fn auth_widget_suppresses_animations_when_device_code_is_visible()" };
  { source = "src/onboarding/auth.rs:1824"; kind = "fn"; name = "auth_widget_suppresses_animations_while_requesting_device_code";
    detail = "fn auth_widget_suppresses_animations_while_requesting_device_code()" };
  { source = "src/onboarding/auth.rs:1835"; kind = "fn"; name = "device_code_login_completion_advances_to_success_message";
    detail = "async fn device_code_login_completion_advances_to_success_message()" };
  { source = "src/onboarding/auth.rs:1859"; kind = "fn"; name = "mark_url_hyperlink_wraps_cyan_underlined_cells";
    detail = "fn mark_url_hyperlink_wraps_cyan_underlined_cells()" };
  { source = "src/onboarding/auth.rs:1885"; kind = "fn"; name = "mark_url_hyperlink_sanitizes_control_chars";
    detail = "fn mark_url_hyperlink_sanitizes_control_chars()" };
  { source = "src/onboarding/auth/activation_key_tests.rs:9"; kind = "fn"; name = "held_enter_requires_a_fresh_confirmation_to_save_a_prefilled_api_key";
    detail = "async fn held_enter_requires_a_fresh_confirmation_to_save_a_prefilled_api_key()" };
  { source = "src/onboarding/auth/headless_chatgpt_login.rs:221"; kind = "fn"; name = "pending_device_code_state";
    detail = "fn pending_device_code_state(request_id: &str) -> Arc<RwLock<SignInState>>" };
  { source = "src/onboarding/auth/headless_chatgpt_login.rs:228"; kind = "fn"; name = "device_code_attempt_matches_only_for_matching_request_id";
    detail = "fn device_code_attempt_matches_only_for_matching_request_id()" };
  { source = "src/onboarding/auth/headless_chatgpt_login.rs:242"; kind = "fn"; name = "set_device_code_state_for_active_attempt_updates_only_when_active";
    detail = "fn set_device_code_state_for_active_attempt_updates_only_when_active()" };
  { source = "src/onboarding/auth/headless_chatgpt_login.rs:287"; kind = "fn"; name = "set_device_code_error_for_active_attempt_updates_only_when_active";
    detail = "fn set_device_code_error_for_active_attempt_updates_only_when_active()" };
  { source = "src/onboarding/bedrock_tests.rs:6"; kind = "fn"; name = "gov_cloud_guidance_requires_acknowledgement";
    detail = "fn gov_cloud_guidance_requires_acknowledgement()" };
  { source = "src/onboarding/bedrock_tests.rs:28"; kind = "fn"; name = "gov_cloud_guidance_scrolls_in_short_panes";
    detail = "fn gov_cloud_guidance_scrolls_in_short_panes()" };
  { source = "src/onboarding/bedrock_tests.rs:62"; kind = "fn"; name = "render_visible";
    detail = "fn render_visible(state: &BedrockState) -> String" };
  { source = "src/onboarding/bedrock_tests.rs:66"; kind = "fn"; name = "render_visible_at";
    detail = "fn render_visible_at(state: &BedrockState, area: Rect) -> String" };
  { source = "src/onboarding/bedrock_tests.rs:87"; kind = "fn"; name = "discovery_prioritizes_profiles_and_groups_other_sign_in_methods";
    detail = "fn discovery_prioritizes_profiles_and_groups_other_sign_in_methods()" };
  { source = "src/onboarding/bedrock_tests.rs:385"; kind = "fn"; name = "credential_entries_share_region_and_keep_aws_secrets_hidden";
    detail = "fn credential_entries_share_region_and_keep_aws_secrets_hidden()" };
  { source = "src/onboarding/gateway_tests.rs:33"; kind = "fn"; name = "select_a_saved_gateway_during_sign_in";
    detail = "async fn select_a_saved_gateway_during_sign_in() -> color_eyre::Result<()>" };
  { source = "src/onboarding/gateway_tests.rs:79"; kind = "fn"; name = "create_highlights_the_saved_gateway_until_explicitly_selected";
    detail = "async fn create_highlights_the_saved_gateway_until_explicitly_selected() -> color_eyre::Result<()>" };
  { source = "src/onboarding/gateway_tests.rs:184"; kind = "fn"; name = "gateway_oauth_displays_the_browser_link_and_retry_action";
    detail = "async fn gateway_oauth_displays_the_browser_link_and_retry_action()" };
  { source = "src/onboarding/gcp_tests.rs:17"; kind = "fn"; name = "gcp_menu_gating_and_setup_flow";
    detail = "async fn gcp_menu_gating_and_setup_flow()" };
  { source = "src/onboarding/onboarding_screen.rs:1070"; kind = "fn"; name = "folder_disconnect_wins_over_queued_enter";
    detail = "async fn folder_disconnect_wins_over_queued_enter()" };
  { source = "src/onboarding/onboarding_screen.rs:1078"; kind = "fn"; name = "suppresses_printable_quit_key_during_api_key_entry";
    detail = "fn suppresses_printable_quit_key_during_api_key_entry()" };
  { source = "src/onboarding/onboarding_screen.rs:1090"; kind = "fn"; name = "does_not_suppress_printable_quit_key_when_api_key_input_is_empty";
    detail = "fn does_not_suppress_printable_quit_key_when_api_key_input_is_empty()" };
  { source = "src/onboarding/onboarding_screen.rs:1102"; kind = "fn"; name = "does_not_suppress_control_quit_key_during_api_key_entry";
    detail = "fn does_not_suppress_control_quit_key_during_api_key_entry()" };
  { source = "src/onboarding/onboarding_screen.rs:1114"; kind = "fn"; name = "does_not_suppress_when_not_in_api_key_entry";
    detail = "fn does_not_suppress_when_not_in_api_key_entry()" };
  { source = "src/onboarding/onboarding_screen.rs:1126"; kind = "fn"; name = "buffered_enter_is_discarded_when_trust_step_becomes_active";
    detail = "fn buffered_enter_is_discarded_when_trust_step_becomes_active()" };
  { source = "src/onboarding/onboarding_screen.rs:1192"; kind = "fn"; name = "restricted_acceptance_and_cancellation_do_not_persist_trust";
    detail = "async fn restricted_acceptance_and_cancellation_do_not_persist_trust()" };
  { source = "src/onboarding/onboarding_screen.rs:1224"; kind = "fn"; name = "trust_persistence_failure_keeps_trust_step_in_progress";
    detail = "async fn trust_persistence_failure_keeps_trust_step_in_progress()" };
  { source = "src/onboarding/trust_directory.rs:308"; kind = "fn"; name = "release_event_does_not_change_selection";
    detail = "fn release_event_does_not_change_selection()" };
  { source = "src/onboarding/trust_directory.rs:340"; kind = "fn"; name = "fragmented_terminal_response_cannot_grant_directory_trust";
    detail = "fn fragmented_terminal_response_cannot_grant_directory_trust()" };
  { source = "src/onboarding/trust_directory.rs:358"; kind = "fn"; name = "renders_snapshot_for_git_repo";
    detail = "fn renders_snapshot_for_git_repo()" };
  { source = "src/onboarding/trust_directory.rs:375"; kind = "fn"; name = "distinct_trust_targets_remain_visible";
    detail = "fn distinct_trust_targets_remain_visible()" };
  { source = "src/onboarding/trust_directory.rs:394"; kind = "fn"; name = "directory_change_consent_can_keep_current_directory";
    detail = "fn directory_change_consent_can_keep_current_directory()" };
  { source = "src/onboarding/trust_directory.rs:408"; kind = "fn"; name = "renders_snapshot_for_remote_git_subdirectory";
    detail = "fn renders_snapshot_for_remote_git_subdirectory()" };
  { source = "src/onboarding/trust_directory.rs:436"; kind = "fn"; name = "renders_restricted_folder";
    detail = "fn renders_restricted_folder()" };
  { source = "src/onboarding/trust_directory.rs:458"; kind = "fn"; name = "renders_snapshot_for_trust_error";
    detail = "fn renders_snapshot_for_trust_error()" };
  { source = "src/onboarding/trust_directory.rs:474"; kind = "fn"; name = "picker_wraps_paths_and_restricted_actions";
    detail = "fn picker_wraps_paths_and_restricted_actions()" };
  { source = "src/onboarding/trust_directory.rs:490"; kind = "fn"; name = "long_paths_keep_disclosure_and_choices_visible";
    detail = "fn long_paths_keep_disclosure_and_choices_visible()" };
  { source = "src/onboarding/welcome.rs:162"; kind = "fn"; name = "row_containing";
    detail = "fn row_containing(buf: &Buffer, needle: &str) -> Option<u16>" };
  { source = "src/onboarding/welcome.rs:173"; kind = "fn"; name = "welcome_renders_animation_on_first_draw";
    detail = "fn welcome_renders_animation_on_first_draw()" };
  { source = "src/onboarding/welcome.rs:191"; kind = "fn"; name = "welcome_skips_animation_below_height_breakpoint";
    detail = "fn welcome_skips_animation_below_height_breakpoint()" };
  { source = "src/onboarding/welcome.rs:206"; kind = "fn"; name = "welcome_logo_layout";
    detail = "fn welcome_logo_layout()" };
]

let entry_count = List.length entries
