(* Transcription residual registry: root declarations (update_versions..wrapping_reuse_tests).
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
  { source = "src/update_versions.rs:78"; kind = "fn"; name = "search_mcp_requires_a_compatible_daemon";
    detail = "fn search_mcp_requires_a_compatible_daemon()" };
  { source = "src/update_versions.rs:98"; kind = "fn"; name = "extracts_version_from_latest_tag";
    detail = "fn extracts_version_from_latest_tag()" };
  { source = "src/update_versions.rs:106"; kind = "fn"; name = "latest_tag_without_prefix_is_invalid";
    detail = "fn latest_tag_without_prefix_is_invalid()" };
  { source = "src/update_versions.rs:111"; kind = "fn"; name = "prerelease_version_is_not_considered_newer";
    detail = "fn prerelease_version_is_not_considered_newer()" };
  { source = "src/update_versions.rs:117"; kind = "fn"; name = "plain_semver_comparisons_work";
    detail = "fn plain_semver_comparisons_work()" };
  { source = "src/update_versions.rs:125"; kind = "fn"; name = "source_build_version_is_not_checked";
    detail = "fn source_build_version_is_not_checked()" };
  { source = "src/update_versions.rs:131"; kind = "fn"; name = "whitespace_is_ignored";
    detail = "fn whitespace_is_ignored()" };
  { source = "src/update_versions.rs:137"; kind = "fn"; name = "stable_clients_only_warn_for_older_releases";
    detail = "fn stable_clients_only_warn_for_older_releases()" };
  { source = "src/update_versions.rs:163"; kind = "fn"; name = "prerelease_clients_compare_within_the_same_release_line";
    detail = "fn prerelease_clients_compare_within_the_same_release_line()" };
  { source = "src/update_versions.rs:183"; kind = "fn"; name = "prerelease_clients_on_other_release_lines_and_local_clients_warn_for_mismatches";
    detail = "fn prerelease_clients_on_other_release_lines_and_local_clients_warn_for_mismatches()" };
  { source = "src/update_versions.rs:201"; kind = "fn"; name = "unknown_or_malformed_versions_do_not_produce_notices";
    detail = "fn unknown_or_malformed_versions_do_not_produce_notices()" };
  { source = "src/updates_cache_tests.rs:6"; kind = "fn"; name = "dismiss_version_creates_cache_file_when_missing";
    detail = "async fn dismiss_version_creates_cache_file_when_missing()" };
  { source = "src/user_prompt_tests.rs:5"; kind = "fn"; name = "extract_prompt_request_returns_text_after_last_delimiter";
    detail = "fn extract_prompt_request_returns_text_after_last_delimiter()" };
  { source = "src/width.rs:141"; kind = "fn"; name = "display_width_matches_ratatui_halfwidth_sound_marks_without_overflow";
    detail = "fn display_width_matches_ratatui_halfwidth_sound_marks_without_overflow()" };
  { source = "src/width.rs:152"; kind = "fn"; name = "ambiguous_width_counts_the_extra_cells_and_native_history_wrap_gaps";
    detail = "fn ambiguous_width_counts_the_extra_cells_and_native_history_wrap_gaps()" };
  { source = "src/width.rs:166"; kind = "fn"; name = "narrow_characters_in_a_cluster_can_straddle_the_right_edge";
    detail = "fn narrow_characters_in_a_cluster_can_straddle_the_right_edge()" };
  { source = "src/width.rs:177"; kind = "fn"; name = "usable_content_width_returns_none_when_reserved_exhausts_width";
    detail = "fn usable_content_width_returns_none_when_reserved_exhausts_width()" };
  { source = "src/width.rs:197"; kind = "fn"; name = "usable_content_width_u16_matches_usize_variant";
    detail = "fn usable_content_width_u16_matches_usize_variant()" };
  { source = "src/windows_sandbox_tests.rs:8"; kind = "fn"; name = "windows_sandbox_server_policy_controls_setup_choices";
    detail = "fn windows_sandbox_server_policy_controls_setup_choices()" };
  { source = "src/workspace_messages_tests.rs:6"; kind = "fn"; name = "workspace_headline_from_response_uses_first_non_empty_headline";
    detail = "fn workspace_headline_from_response_uses_first_non_empty_headline()" };
  { source = "src/workspace_messages_tests.rs:49"; kind = "fn"; name = "workspace_headline_from_response_reports_feature_disabled";
    detail = "fn workspace_headline_from_response_reports_feature_disabled()" };
  { source = "src/worktree_startup_tests.rs:7"; kind = "fn"; name = "recovery_message_names_checkout_and_safe_manual_action";
    detail = "fn recovery_message_names_checkout_and_safe_manual_action()" };
  { source = "src/worktree_startup_tests.rs:22"; kind = "fn"; name = "explicit_remote_worktree_rejection_is_snapshotted";
    detail = "async fn explicit_remote_worktree_rejection_is_snapshotted() -> anyhow::Result<()>" };
  { source = "src/worktree_startup_tests.rs:41"; kind = "fn"; name = "latest_directory_uses_turn_context_and_preserves_fallback";
    detail = "async fn latest_directory_uses_turn_context_and_preserves_fallback() -> anyhow::Result<()>" };
  { source = "src/worktree_startup_tests.rs:70"; kind = "fn"; name = "refreshed_bundle_rechecks_source_during_config_reload";
    detail = "async fn refreshed_bundle_rechecks_source_during_config_reload() -> anyhow::Result<()>" };
  { source = "src/wrapping.rs:1498"; kind = "mod"; name = "reuse_tests";
    detail = "mod reuse_tests; #[cfg(test)] mod tests { use super::*; use itertools::Itertools as _; use pretty_assertions::assert_eq; use ratatui::style::Color; use ratatui::style::Stylize;" };
  { source = "src/wrapping.rs:1509"; kind = "fn"; name = "concat_line";
    detail = "fn concat_line(line: &Line) -> String" };
  { source = "src/wrapping.rs:1517"; kind = "fn"; name = "trivial_unstyled_no_indents_wide_width";
    detail = "fn trivial_unstyled_no_indents_wide_width()" };
  { source = "src/wrapping.rs:1525"; kind = "fn"; name = "narrow_wrap_ranges_preserve_compound_graphemes";
    detail = "fn narrow_wrap_ranges_preserve_compound_graphemes()" };
  { source = "src/wrapping.rs:1547"; kind = "fn"; name = "simple_unstyled_wrap_narrow_width";
    detail = "fn simple_unstyled_wrap_narrow_width()" };
  { source = "src/wrapping.rs:1556"; kind = "fn"; name = "simple_styled_wrap_preserves_styles";
    detail = "fn simple_styled_wrap_preserves_styles()" };
  { source = "src/wrapping.rs:1571"; kind = "fn"; name = "with_initial_and_subsequent_indents";
    detail = "fn with_initial_and_subsequent_indents()" };
  { source = "src/wrapping.rs:1588"; kind = "fn"; name = "empty_initial_indent_subsequent_spaces";
    detail = "fn empty_initial_indent_subsequent_spaces()" };
  { source = "src/wrapping.rs:1601"; kind = "fn"; name = "empty_input_yields_single_empty_line";
    detail = "fn empty_input_yields_single_empty_line()" };
  { source = "src/wrapping.rs:1617"; kind = "fn"; name = "multiple_spaces_between_words_dont_start_next_line_with_spaces";
    detail = "fn multiple_spaces_between_words_dont_start_next_line_with_spaces()" };
  { source = "src/wrapping.rs:1626"; kind = "fn"; name = "break_words_false_allows_overflow_for_long_word";
    detail = "fn break_words_false_allows_overflow_for_long_word()" };
  { source = "src/wrapping.rs:1635"; kind = "fn"; name = "hyphen_splitter_breaks_at_hyphen";
    detail = "fn hyphen_splitter_breaks_at_hyphen()" };
  { source = "src/wrapping.rs:1644"; kind = "fn"; name = "indent_consumes_width_leaving_one_char_space";
    detail = "fn indent_consumes_width_leaving_one_char_space()" };
  { source = "src/wrapping.rs:1657"; kind = "fn"; name = "wide_unicode_wraps_by_display_width";
    detail = "fn wide_unicode_wraps_by_display_width()" };
  { source = "src/wrapping.rs:1666"; kind = "fn"; name = "styled_split_within_span_preserves_style";
    detail = "fn styled_split_within_span_preserves_style()" };
  { source = "src/wrapping.rs:1680"; kind = "fn"; name = "wrap_lines_applies_initial_indent_only_once";
    detail = "fn wrap_lines_applies_initial_indent_only_once()" };
  { source = "src/wrapping.rs:1698"; kind = "fn"; name = "wrap_lines_without_indents_is_concat_of_single_wraps";
    detail = "fn wrap_lines_without_indents_is_concat_of_single_wraps()" };
  { source = "src/wrapping.rs:1706"; kind = "fn"; name = "wrap_lines_accepts_borrowed_iterators";
    detail = "fn wrap_lines_accepts_borrowed_iterators()" };
  { source = "src/wrapping.rs:1714"; kind = "fn"; name = "wrap_lines_accepts_str_slices";
    detail = "fn wrap_lines_accepts_str_slices()" };
  { source = "src/wrapping.rs:1722"; kind = "fn"; name = "line_height_counts_double_width_emoji";
    detail = "fn line_height_counts_double_width_emoji()" };
  { source = "src/wrapping.rs:1730"; kind = "fn"; name = "word_wrap_does_not_split_words_simple_english";
    detail = "fn word_wrap_does_not_split_words_simple_english()" };
  { source = "src/wrapping.rs:1749"; kind = "fn"; name = "ascii_space_separator_with_no_hyphenation_keeps_url_intact";
    detail = "fn ascii_space_separator_with_no_hyphenation_keeps_url_intact()" };
  { source = "src/wrapping.rs:1768"; kind = "fn"; name = "text_contains_url_like_matches_expected_tokens";
    detail = "fn text_contains_url_like_matches_expected_tokens()" };
  { source = "src/wrapping.rs:1788"; kind = "fn"; name = "text_contains_url_like_rejects_non_urls";
    detail = "fn text_contains_url_like_rejects_non_urls()" };
  { source = "src/wrapping.rs:1806"; kind = "fn"; name = "line_contains_url_like_checks_across_spans";
    detail = "fn line_contains_url_like_checks_across_spans()" };
  { source = "src/wrapping.rs:1817"; kind = "fn"; name = "line_has_mixed_url_and_non_url_tokens_detects_prose_plus_url";
    detail = "fn line_has_mixed_url_and_non_url_tokens_detects_prose_plus_url()" };
  { source = "src/wrapping.rs:1823"; kind = "fn"; name = "line_has_mixed_url_and_non_url_tokens_ignores_pipe_prefix";
    detail = "fn line_has_mixed_url_and_non_url_tokens_ignores_pipe_prefix()" };
  { source = "src/wrapping.rs:1829"; kind = "fn"; name = "line_has_mixed_url_and_non_url_tokens_ignores_ordered_list_marker";
    detail = "fn line_has_mixed_url_and_non_url_tokens_ignores_ordered_list_marker()" };
  { source = "src/wrapping.rs:1835"; kind = "fn"; name = "text_contains_url_like_accepts_custom_scheme_with_separator";
    detail = "fn text_contains_url_like_accepts_custom_scheme_with_separator()" };
  { source = "src/wrapping.rs:1840"; kind = "fn"; name = "text_contains_url_like_rejects_invalid_ports";
    detail = "fn text_contains_url_like_rejects_invalid_ports()" };
  { source = "src/wrapping.rs:1846"; kind = "fn"; name = "adaptive_wrap_line_keeps_long_url_like_token_intact";
    detail = "fn adaptive_wrap_line_keeps_long_url_like_token_intact()" };
  { source = "src/wrapping.rs:1857"; kind = "fn"; name = "adaptive_wrap_line_preserves_default_behavior_for_non_url_tokens";
    detail = "fn adaptive_wrap_line_preserves_default_behavior_for_non_url_tokens()" };
  { source = "src/wrapping.rs:1867"; kind = "fn"; name = "adaptive_wrap_line_mixed_line_keeps_regular_words_intact";
    detail = "fn adaptive_wrap_line_mixed_line_keeps_regular_words_intact()" };
  { source = "src/wrapping.rs:1881"; kind = "fn"; name = "adaptive_wrap_line_keeps_url_split_across_styled_spans_intact";
    detail = "fn adaptive_wrap_line_keeps_url_split_across_styled_spans_intact()" };
  { source = "src/wrapping.rs:1901"; kind = "fn"; name = "adaptive_wrap_line_mixed_line_wraps_long_non_url_token";
    detail = "fn adaptive_wrap_line_mixed_line_wraps_long_non_url_token()" };
  { source = "src/wrapping.rs:1919"; kind = "fn"; name = "adaptive_wrap_line_mixed_line_counts_leading_spaces_before_first_word";
    detail = "fn adaptive_wrap_line_mixed_line_counts_leading_spaces_before_first_word()" };
  { source = "src/wrapping.rs:1934"; kind = "fn"; name = "adaptive_wrap_line_mixed_line_resplits_long_token_for_continuation_width";
    detail = "fn adaptive_wrap_line_mixed_line_resplits_long_token_for_continuation_width()" };
  { source = "src/wrapping.rs:1953"; kind = "fn"; name = "adaptive_wrap_line_mixed_url_counts_halfwidth_sound_marks";
    detail = "fn adaptive_wrap_line_mixed_url_counts_halfwidth_sound_marks()" };
  { source = "src/wrapping.rs:1962"; kind = "fn"; name = "adaptive_wrap_line_mixed_url_makes_progress_for_an_indivisible_grapheme";
    detail = "fn adaptive_wrap_line_mixed_url_makes_progress_for_an_indivisible_grapheme()" };
  { source = "src/wrapping.rs:1971"; kind = "fn"; name = "map_owned_wrapped_line_to_range_recovers_on_non_prefix_mismatch";
    detail = "fn map_owned_wrapped_line_to_range_recovers_on_non_prefix_mismatch()" };
  { source = "src/wrapping.rs:1979"; kind = "fn"; name = "borrowed_slice_range_rejects_slices_outside_source_text";
    detail = "fn borrowed_slice_range_rejects_slices_outside_source_text()" };
  { source = "src/wrapping.rs:1990"; kind = "fn"; name = "map_owned_wrapped_line_to_range_indent_coincides_with_source";
    detail = "fn map_owned_wrapped_line_to_range_indent_coincides_with_source()" };
  { source = "src/wrapping.rs:2008"; kind = "fn"; name = "wrap_ranges_indent_prefix_coincides_with_source_char";
    detail = "fn wrap_ranges_indent_prefix_coincides_with_source_char()" };
  { source = "src/wrapping.rs:2034"; kind = "fn"; name = "wrap_ranges_count_halfwidth_sound_marks_without_changing_byte_offsets";
    detail = "fn wrap_ranges_count_halfwidth_sound_marks_without_changing_byte_offsets()" };
  { source = "src/wrapping.rs:2081"; kind = "fn"; name = "wrap_ranges_preserve_crlf_source_boundaries_without_splitting_graphemes";
    detail = "fn wrap_ranges_preserve_crlf_source_boundaries_without_splitting_graphemes()" };
  { source = "src/wrapping.rs:2112"; kind = "fn"; name = "map_owned_wrapped_line_to_range_repro_overconsumes_repeated_prefix_patterns";
    detail = "fn map_owned_wrapped_line_to_range_repro_overconsumes_repeated_prefix_patterns()" };
  { source = "src/wrapping.rs:2138"; kind = "fn"; name = "wrap_ranges_recovers_with_non_space_indents";
    detail = "fn wrap_ranges_recovers_with_non_space_indents()" };
  { source = "src/wrapping.rs:2179"; kind = "fn"; name = "wrap_ranges_trim_handles_owned_lines_with_penalty_char";
    detail = "fn wrap_ranges_trim_handles_owned_lines_with_penalty_char()" };
  { source = "src/wrapping.rs:2180"; kind = "fn"; name = "split_every_char";
    detail = "fn split_every_char(word: &str) -> Vec<usize>" };
  { source = "src/wrapping_reuse_tests.rs:8"; kind = "fn"; name = "custom_word_separator_reprocesses_the_remainder";
    detail = "fn custom_word_separator_reprocesses_the_remainder()" };
  { source = "src/wrapping_reuse_tests.rs:32"; kind = "fn"; name = "first_fit_reuse_preserves_styled_rows_and_source_ranges";
    detail = "fn first_fit_reuse_preserves_styled_rows_and_source_ranges()" };
]

let entry_count = List.length entries
