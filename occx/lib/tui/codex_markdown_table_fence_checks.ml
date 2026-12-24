(* Markdown table/fence checks: body transcription.
   Upstream: codex-rs/tui/src/table_detect.rs inline tests
   at 52baeae (30 tests) as executable bool functions over
   the table_detect body already transcribed in
   codex_markdown_table_diff_render (parse_table_segments,
   split_unescaped_pipe, is_table_header_line,
   is_table_delimiter_segment/line, Fence/FenceTracker,
   parse_fence_marker, is_markdown_fence_info,
   strip_blockquote_prefix). *)

module T = Codex_markdown_table_diff_render

let parse_table_segments_basic () =
  T.parse_table_segments "| A | B | C |" = Some [ "A"; "B"; "C" ]

let parse_table_segments_no_outer_pipes () =
  T.parse_table_segments "A | B | C" = Some [ "A"; "B"; "C" ]

let parse_table_segments_no_leading_pipe () =
  T.parse_table_segments "A | B | C |" = Some [ "A"; "B"; "C" ]

let parse_table_segments_no_trailing_pipe () =
  T.parse_table_segments "| A | B | C" = Some [ "A"; "B"; "C" ]

let parse_table_segments_single_segment_is_allowed () =
  T.parse_table_segments "| only |" = Some [ "only" ]

let parse_table_segments_without_pipe_returns_none () =
  T.parse_table_segments "just text" = None

let parse_table_segments_empty_returns_none () =
  T.parse_table_segments "" = None && T.parse_table_segments "   " = None

let parse_table_segments_escaped_pipe () =
  T.parse_table_segments "| A \\| B | C |" = Some [ "A \\| B"; "C" ]

let is_table_delimiter_segment_valid () =
  List.for_all T.is_table_delimiter_segment
    [ "---"; ":---"; "---:"; ":---:"; ":-------:" ]

let is_table_delimiter_segment_invalid () =
  List.for_all
    (fun s -> not (T.is_table_delimiter_segment s))
    [ ""; "--"; "abc"; ":--" ]

let is_table_delimiter_line_valid () =
  T.is_table_delimiter_line "| --- | --- |"
  && T.is_table_delimiter_line "|:---:|---:|"
  && T.is_table_delimiter_line "--- | --- | ---"

let is_table_delimiter_line_invalid () =
  not (T.is_table_delimiter_line "| A | B |")
  && not (T.is_table_delimiter_line "| -- | -- |")

let is_table_header_line_valid () =
  T.is_table_header_line "| A | B |"
  && T.is_table_header_line "Name | Value"

let is_table_header_line_all_empty_segments () =
  not (T.is_table_header_line "| | |")

let fence_tracker_outside_by_default () =
  T.fence_tracker_kind (T.fence_tracker_new ()) = T.Outside

let fence_tracker_opens_and_closes_backtick_fence () =
  let tracker = T.fence_tracker_new () in
  T.fence_tracker_advance tracker "```rust";
  let a = T.fence_tracker_kind tracker = T.Other in
  T.fence_tracker_advance tracker "let x = 1;";
  let b = T.fence_tracker_kind tracker = T.Other in
  T.fence_tracker_advance tracker "```";
  a && b && T.fence_tracker_kind tracker = T.Outside

let fence_tracker_opens_and_closes_tilde_fence () =
  let tracker = T.fence_tracker_new () in
  T.fence_tracker_advance tracker "~~~python";
  let a = T.fence_tracker_kind tracker = T.Other in
  T.fence_tracker_advance tracker "~~~";
  a && T.fence_tracker_kind tracker = T.Outside

let fence_tracker_markdown_fence () =
  let tracker = T.fence_tracker_new () in
  T.fence_tracker_advance tracker "```md";
  let a = T.fence_tracker_kind tracker = T.Markdown in
  T.fence_tracker_advance tracker "| A | B |";
  let b = T.fence_tracker_kind tracker = T.Markdown in
  T.fence_tracker_advance tracker "```";
  a && b && T.fence_tracker_kind tracker = T.Outside

let fence_tracker_markdown_case_insensitive () =
  let tracker = T.fence_tracker_new () in
  T.fence_tracker_advance tracker "```Markdown";
  let a = T.fence_tracker_kind tracker = T.Markdown in
  T.fence_tracker_advance tracker "```";
  a && T.fence_tracker_kind tracker = T.Outside

let fence_tracker_nested_shorter_marker_does_not_close () =
  let tracker = T.fence_tracker_new () in
  T.fence_tracker_advance tracker "````sh";
  let a = T.fence_tracker_kind tracker = T.Other in
  T.fence_tracker_advance tracker "```";
  let b = T.fence_tracker_kind tracker = T.Other in
  T.fence_tracker_advance tracker "````";
  a && b && T.fence_tracker_kind tracker = T.Outside

let fence_tracker_mismatched_char_does_not_close () =
  let tracker = T.fence_tracker_new () in
  T.fence_tracker_advance tracker "```sh";
  let a = T.fence_tracker_kind tracker = T.Other in
  T.fence_tracker_advance tracker "~~~";
  let b = T.fence_tracker_kind tracker = T.Other in
  T.fence_tracker_advance tracker "```";
  a && b && T.fence_tracker_kind tracker = T.Outside

let fence_tracker_indented_4_spaces_ignored () =
  let tracker = T.fence_tracker_new () in
  T.fence_tracker_advance tracker "    ```sh";
  T.fence_tracker_kind tracker = T.Outside

let fence_tracker_blockquote_prefix_stripped () =
  let tracker = T.fence_tracker_new () in
  T.fence_tracker_advance tracker "> ```sh";
  let a = T.fence_tracker_kind tracker = T.Other in
  T.fence_tracker_advance tracker "```";
  let b = T.fence_tracker_kind tracker = T.Other in
  T.fence_tracker_advance tracker "> ```";
  a && b && T.fence_tracker_kind tracker = T.Outside

let fence_tracker_close_with_trailing_content_does_not_close () =
  let tracker = T.fence_tracker_new () in
  T.fence_tracker_advance tracker "```sh";
  let a = T.fence_tracker_kind tracker = T.Other in
  T.fence_tracker_advance tracker "``` extra";
  let b = T.fence_tracker_kind tracker = T.Other in
  T.fence_tracker_advance tracker "```";
  a && b && T.fence_tracker_kind tracker = T.Outside

let parse_fence_marker_backtick () =
  T.parse_fence_marker "```rust" = Some ('`', 3)
  && T.parse_fence_marker "````" = Some ('`', 4)

let parse_fence_marker_tilde () =
  T.parse_fence_marker "~~~python" = Some ('~', 3)

let parse_fence_marker_too_short () =
  T.parse_fence_marker "``" = None && T.parse_fence_marker "~~" = None

let parse_fence_marker_not_fence () =
  T.parse_fence_marker "hello" = None && T.parse_fence_marker "" = None

let is_markdown_fence_info_basic () =
  T.is_markdown_fence_info "```md" 3
  && T.is_markdown_fence_info "```markdown" 3
  && T.is_markdown_fence_info "```MD" 3
  && not (T.is_markdown_fence_info "```rust" 3)
  && not (T.is_markdown_fence_info "```" 3)

let strip_blockquote_prefix_basic () =
  T.strip_blockquote_prefix "> hello" = "hello"
  && T.strip_blockquote_prefix "> > nested" = "nested"
  && T.strip_blockquote_prefix "no prefix" = "no prefix"

let upstream_tests =
  [ ("parse_table_segments_basic", parse_table_segments_basic);
    ("parse_table_segments_no_outer_pipes",
     parse_table_segments_no_outer_pipes);
    ("parse_table_segments_no_leading_pipe",
     parse_table_segments_no_leading_pipe);
    ("parse_table_segments_no_trailing_pipe",
     parse_table_segments_no_trailing_pipe);
    ("parse_table_segments_single_segment_is_allowed",
     parse_table_segments_single_segment_is_allowed);
    ("parse_table_segments_without_pipe_returns_none",
     parse_table_segments_without_pipe_returns_none);
    ("parse_table_segments_empty_returns_none",
     parse_table_segments_empty_returns_none);
    ("parse_table_segments_escaped_pipe", parse_table_segments_escaped_pipe);
    ("is_table_delimiter_segment_valid", is_table_delimiter_segment_valid);
    ("is_table_delimiter_segment_invalid",
     is_table_delimiter_segment_invalid);
    ("is_table_delimiter_line_valid", is_table_delimiter_line_valid);
    ("is_table_delimiter_line_invalid", is_table_delimiter_line_invalid);
    ("is_table_header_line_valid", is_table_header_line_valid);
    ("is_table_header_line_all_empty_segments",
     is_table_header_line_all_empty_segments);
    ("fence_tracker_outside_by_default", fence_tracker_outside_by_default);
    ("fence_tracker_opens_and_closes_backtick_fence",
     fence_tracker_opens_and_closes_backtick_fence);
    ("fence_tracker_opens_and_closes_tilde_fence",
     fence_tracker_opens_and_closes_tilde_fence);
    ("fence_tracker_markdown_fence", fence_tracker_markdown_fence);
    ("fence_tracker_markdown_case_insensitive",
     fence_tracker_markdown_case_insensitive);
    ("fence_tracker_nested_shorter_marker_does_not_close",
     fence_tracker_nested_shorter_marker_does_not_close);
    ("fence_tracker_mismatched_char_does_not_close",
     fence_tracker_mismatched_char_does_not_close);
    ("fence_tracker_indented_4_spaces_ignored",
     fence_tracker_indented_4_spaces_ignored);
    ("fence_tracker_blockquote_prefix_stripped",
     fence_tracker_blockquote_prefix_stripped);
    ("fence_tracker_close_with_trailing_content_does_not_close",
     fence_tracker_close_with_trailing_content_does_not_close);
    ("parse_fence_marker_backtick", parse_fence_marker_backtick);
    ("parse_fence_marker_tilde", parse_fence_marker_tilde);
    ("parse_fence_marker_too_short", parse_fence_marker_too_short);
    ("parse_fence_marker_not_fence", parse_fence_marker_not_fence);
    ("is_markdown_fence_info_basic", is_markdown_fence_info_basic);
    ("strip_blockquote_prefix_basic", strip_blockquote_prefix_basic) ]
