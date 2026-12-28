(* Crate goldens, round 16: deciding cases for the
   round-16 live bodies (reflow, insert history, selection,
   motion/shimmer, screen-reader/system-motion, thread
   colour, statusline metrics, terminal palette).

   No capture is run this round (hard rule to 2026-12-24
   07:36 CST): inputs, pinned expectations computed by
   the transcribed engines, alternatives and classifiers
   are registered so the post-hard-rule oracle round
   consumes them without re-derivation.  Capture routes
   follow Codex_golden_registry: crate source data,
   oracle pty (0.164.0-alpha.9), upstream insta snapshot,
   own-binary pty, platform oracle -- never
   interchangeable, provenance required.

   Tree counts at 52baeae (counting method stated):
   1,670 .snap files under codex-rs/tui (1,665 under
   src/), 2,002 insta assert sites in src/*.rs
   (assert_snapshot family + insta::), insert_history.rs
   carries 33 #[test] fns, transcript_reflow.rs 13,
   motion.rs 2, terminal_palette.rs 2.

   ococ reuse (header-named, no dune dep per CONTRACT
   section 6): mini/mini_live + tui_notty are the pty
   capture engine at wiring.  Estimate: 0 lines moved. *)

module LB = Codex_transcript_reflow_motion
module P = Codex_precision_palette_motion
module GR = Codex_golden_registry

let snap_files_tui = 1670
let snap_files_src = 1665
let insta_assert_sites = 2002

type route =
  | Crate_data of string
  | Oracle_pty
  | Upstream_snapshot of string
  | Platform_oracle of string
  | Host_library of string

type deciding_case = {
  id : string;
  route : route;
  probe : string;
  pinned : string;
  alternative : string;
}

let cases =
  [ { id = "r16-reflow-debounce-75";
      route = Oracle_pty;
      probe = "drag-resize width 80->100, frames at +74/+75ms";
      pinned = "no rebuild at +74, one rebuild at +75";
      alternative = "immediate rebuild per resize event" };
    { id = "r16-reflow-stream-finish";
      route = Oracle_pty;
      probe = "resize during stream, then consolidation";
      pinned = "exactly one source-backed reflow after finish";
      alternative = "zero (transient wrapping kept) or two" };
    { id = "r16-insert-standard-scroll-region";
      route = Oracle_pty;
      probe = "history insert, viewport above screen bottom";
      pinned =
        "ESC[top+1;H r, ESC M x scroll, ESC[r, ESC[1;top r, \
         CRLF per row, ESC[r, cursor restore";
      alternative = "full-screen clear + raw write" };
    { id = "r16-insert-fullscreen-zellij";
      route = Upstream_snapshot
          "vt100_zellij_raw_insert_keeps_soft_wrapped_tail_above_viewport";
      probe = "FullScreen insert of soft-wrapped tail";
      pinned = "clear viewport, CRLF-joined rows, height \
                empty CRLF+clear rows, cursor restore";
      alternative = "scroll-region standard path" };
    { id = "r16-insert-url-intact";
      route = Upstream_snapshot
          "native_history_respects_width_cap_on_a_wider_terminal";
      probe = "URL-only line, PreWrap vs PreWrapAtWidth(80)";
      pinned = "uncapped intact; capped wraps, every row \
                <=80, concatenation = source";
      alternative = "cap ignored for URL lines" };
    { id = "r16-insert-wrapped-lines-cast";
      route = Crate_data "u16 cast in insert_history";
      probe = "65536 physical rows";
      pinned = "note_history_rows not called (cast wraps to 0)";
      alternative = "saturating cast notes 65535" };
    { id = "r16-selection-word-boundaries";
      route = Crate_data "unicode-segmentation split_word_bound_indices";
      probe = "double-click inside \"don't\" / CJK run / emoji";
      pinned = "UAX #29 WB segment containing the offset";
      alternative = "alphanumeric-run approximation (round-16 \
                     model; delta registered, not hidden)" };
    { id = "r16-selection-multi-click";
      route = Oracle_pty;
      probe = "clicks at 0/399/798/1197ms same cell";
      pinned = "units Character/Word/Line/Character";
      alternative = "<=400ms interval or no cycle wrap" };
    { id = "r16-rendered-selection-click-replay";
      route = Oracle_pty;
      probe = "stationary press+release on registered region";
      pinned = "Click(pressed) replayed after end_selection";
      alternative = "click swallowed by selection capture" };
    { id = "r16-motion-reduced";
      route = Oracle_pty;
      probe = "animations off, loading + shimmer text";
      pinned = "glyph U+25CC, plain span, no frame scheduled";
      alternative = "spinner frames continue" };
    { id = "r16-shimmer-band";
      route = Oracle_pty;
      probe = "true-colour shimmer at sweep position 10";
      pinned = "centre t=1 blend 0.9 BOLD; dist>5 t=0";
      alternative = "linear falloff instead of cosine" };
    { id = "r16-summary-handoff";
      route = Oracle_pty;
      probe = "heading handoff, t=0/0.05/0.1/0.74s";
      pinned = "fade alpha .5/.25, reveal sweep, full at .74";
      alternative = "instant heading swap" };
    { id = "r16-screen-reader-marker";
      route = Platform_oracle "AT-SPI / VoiceOver / Narrator";
      probe = "marker false present, reader running";
      pinned = "no probe, animations unchanged, Animated default";
      alternative = "marker value honoured as detection result" };
    { id = "r16-screen-reader-persist-race";
      route = Platform_oracle "config write during 450ms probe";
      probe = "animations set by hand while probe runs";
      pinned = "hand-set value preserved, marker still written";
      alternative = "probe overwrites with animations=false" };
    { id = "r16-system-motion-portal";
      route = Platform_oracle "xdg-desktop-portal reduced-motion";
      probe = "portal values 0/1/2/absent, slow bus";
      pinned = "only 1 is Reduced; 250ms cap then Animated";
      alternative = "nonzero is Reduced / unbounded wait" };
    { id = "r16-thread-color-fnv";
      route = Crate_data "FNV-1a 64 constants in thread_color.rs";
      probe = "thread ids \"a\"/\"foobar\" into 10-colour palette";
      pinned = "hash af63dc4c8601ec8c / 85944171f73967e8, \
                index hash%10";
      alternative = "Rust DefaultHasher (process-random)" };
    { id = "r16-statusline-statsig-gate";
      route = Crate_data "statusline_metrics eligibility";
      probe = "Statsig + OTEL_RESOURCE_ATTRIBUTES non-empty";
      pinned = "collector dropped, no counter emitted";
      alternative = "counter emitted with custom attributes" };
    { id = "r16-palette-ansi256";
      route = Host_library "terminal_palette XTERM_COLORS";
      probe = "best_color (12,34,56) at Ansi256/Ansi16/True";
      pinned = "nearest index >=16 / Reset / Rgb identity";
      alternative = "system colours 0..15 eligible" };
    { id = "r16-palette-cache-latch";
      route = Oracle_pty;
      probe = "OSC10/11 query unanswered, second render";
      pinned = "no second query; None latched as attempted";
      alternative = "retry query every frame" } ]

let case_ids_unique =
  let ids = List.map (fun c -> c.id) cases in
  List.length ids = List.length (List.sort_uniq compare ids)

(* Classifier: a capture matching the pinned expectation
   confirms the transcription; matching the alternative
   is a registered convention delta; anything else is a
   resolution delta.  Incomplete provenance is
   inconclusive, never a diff (round-11 gate). *)
type verdict =
  | Confirms_pin
  | Convention_delta
  | Resolution_delta
  | Inconclusive_no_provenance

let classify case ~provenance_complete observed =
  if not provenance_complete then Inconclusive_no_provenance
  else if observed = case.pinned then Confirms_pin
  else if observed = case.alternative then Convention_delta
  else Resolution_delta

(* Upstream test inventories transcribed as deciding
   inputs (names verbatim). *)
let insert_history_upstream_tests =
  [ "measured_history_preserves_word_boundaries";
    "measured_prompt_rewrap_keeps_the_gutter_and_right_margin";
    "mirrored_wide_symbol_reserves_the_painted_history_rows";
    "native_history_keeps_words_intact_at_the_terminal_width";
    "capped_history_measures_ambiguous_cells_before_splitting";
    "capped_history_preserves_style_and_links_across_wide_rows";
    "native_history_respects_width_cap_on_a_wider_terminal";
    "capped_history_keeps_a_fitting_hyphenated_url_intact";
    "capped_history_writes_full_targets_on_every_styled_url_fragment";
    "long_history_batches_newlines_and_restores_the_cursor";
    "writes_bold_then_regular_spans";
    "writes_semantic_web_link_without_emitting_untrusted_controls";
    "markdown_link_label_survives_history_wrapping";
    "vt100_blockquote_line_emits_green_fg";
    "vt100_blockquote_wrap_preserves_color_on_all_wrapped_lines";
    "vt100_colored_prefix_then_plain_text_resets_color";
    "vt100_deep_nested_mixed_list_third_level_marker_is_colored";
    "vt100_prefixed_url_keeps_prefix_and_url_on_same_row";
    "vt100_prefixed_url_like_without_scheme_keeps_prefix_and_token_on_same_row";
    "vt100_spoken_prompt_keeps_its_marker_color_without_a_terminal_palette";
    "vt100_preserves_bold_at_the_start_of_a_typed_prompt";
    "vt100_prompt_keeps_text_element_accent_with_known_or_missing_palette";
    "vt100_async_reply_keeps_inline_code_color_with_known_or_missing_palette";
    "rtl_transcript_stream_matches_finalized_scrollback";
    "vt100_user_message_url_wrap_preserves_gutter_and_background";
    "vt100_prefixed_mixed_url_line_wraps_suffix_words_together";
    "vt100_prefixed_mixed_url_line_preserves_prefix_on_wrapped_rows";
    "vt100_prefixed_non_url_line_preserves_prefix_on_wrapped_rows";
    "vt100_terminal_wrap_policy_does_not_pre_wrap_long_paragraph";
    "vt100_zellij_raw_insert_keeps_soft_wrapped_tail_above_viewport";
    "vt100_zellij_raw_replay_keeps_overflowing_soft_wrapped_tail_above_viewport";
    "vt100_unwrapped_url_like_clears_continuation_rows";
    "vt100_long_unwrapped_url_preserves_adjacent_history" ]

let upstream_test_counts =
  [ ("insert_history.rs", 33); ("transcript_reflow.rs", 13);
    ("motion.rs", 2); ("terminal_palette.rs", 2) ]

(* Pinned expectations recomputed by the transcribed
   engines, so a future capture diff is mechanical. *)
let pinned_reflow_deadline =
  fst
    (LB.reflow_schedule_debounced LB.reflow_default ~now_ms:0
       (Some 80))
let pinned_fnv_a = LB.fnv1a64 "a"
let pinned_best_ansi256 = P.best_color_for_level (12, 34, 56) P.Ansi256
let pinned_corners_hold = P.corners_all_hold

let registry_ready =
  case_ids_unique && pinned_corners_hold
  && List.length insert_history_upstream_tests = 33
  && List.length LB.reflow_upstream_tests = 13

(* Route census for the integrator's capture plan. *)
let route_census =
  let count pred = List.length (List.filter pred cases) in
  [ ("crate_data",
     count (function { route = Crate_data _; _ } -> true | _ -> false));
    ("oracle_pty",
     count (function { route = Oracle_pty; _ } -> true | _ -> false));
    ("upstream_snapshot",
     count
       (function
         | { route = Upstream_snapshot _; _ } -> true | _ -> false));
    ("platform_oracle",
     count
       (function
         | { route = Platform_oracle _; _ } -> true | _ -> false));
    ("host_library",
     count
       (function
         | { route = Host_library _; _ } -> true | _ -> false)) ]

let capture_gate = GR.hard_rule_deadline
