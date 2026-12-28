(* Unit-test surface, occx close-out line A census
   (2026-12-28).  The name-level unregistered pool
   after support round 11 integration was 29: the
   ui_tree_tests.rs tail 17 (lines 2133-2429, left by
   round 11 lines D/E/G) plus table_detect.rs 12.
   The two halves differ in the arithmetic ledger and
   must not be conflated: the table_detect 12 were
   already counted in earlier verdicts arithmetic
   (their executable pins exist as body transcription
   in codex_markdown_table_fence_checks, but the names
   were never unit-registered), while the ui_tree 17
   were counted in neither ledger.  This census
   name-registers all 29, taking name-level
   unregistered 29 -> 0; the arithmetic ledger only
   gains the 17 (see codex_unit_test_verdicts bridge).
   Lion four-way: Pure_semantic = A 21 (ui_tree
   rejection/color/surface/layout-bound 9 + table
   segment/delimiter/header 12), Mock_io = B 0,
   Snapshot_golden = D 8 (painted list/icon rows
   frozen, state/wording pinned, never auto-accepted),
   Platform_blocked = C 0.  Dual caliber, never mixed:
   A+B semantic pins 21 versus D snapshot entries 8;
   21 + 8 = 29.  Census alone does not reduce any
   residual; executable pins live in
   codex_unit_test_ui_tree_list_icon_table_checks. *)

type classification =
  | Pure_semantic
  | Mock_io
  | Snapshot_golden
  | Platform_blocked

let files =
  [ "src/ui_tree_tests.rs"; "src/table_detect.rs" ]

let entries =
  [
    (0, 2133, "list_rejects_unknown_markers_and_counts_nested_items", Pure_semantic);
    (0, 2140, "list_item_fills_the_remaining_width_with_one_indent_per_line", Snapshot_golden);
    (0, 2150, "lists_reserve_space_for_indivisible_labels_beside_wrapping_siblings", Snapshot_golden);
    (0, 2168, "descendant_items_use_the_nearest_lists_marker_lane_and_counter", Snapshot_golden);
    (0, 2184, "list_color_resets_to_prose_and_accepts_local_overrides", Pure_semantic);
    (0, 2205, "nested_list_markers_use_the_free_space_before_each_label", Snapshot_golden);
    (0, 2237, "list_in_code_uses_prose_on_the_surrounding_surface", Pure_semantic);
    (0, 2250, "clipped_list_keeps_a_lone_badge_after_its_marker", Snapshot_golden);
    (0, 2260, "list_markers_preserve_the_surface_under_each_cell", Snapshot_golden);
    (0, 2287, "icon_and_badge_compositions_wrap_as_units", Snapshot_golden);
    (0, 2317, "icons_require_a_supported_name_and_empty_children", Pure_semantic);
    (0, 2336, "ellipsis_never_splits_a_multi_cell_icon", Snapshot_golden);
    (0, 2351, "element_props_reject_positional_arrays", Pure_semantic);
    (0, 2369, "elements_reject_positional_arrays_at_every_depth", Pure_semantic);
    (0, 2382, "object_decoding_preserves_duplicate_field_errors", Pure_semantic);
    (0, 2392, "nested_spacer_rows_share_intrinsic_height_measurements", Pure_semantic);
    (0, 2415, "cold_layout_of_nested_clamps_has_bounded_work_at_every_supported_depth", Pure_semantic);
    (1, 258, "parse_table_segments_basic", Pure_semantic);
    (1, 266, "parse_table_segments_no_outer_pipes", Pure_semantic);
    (1, 271, "parse_table_segments_no_leading_pipe", Pure_semantic);
    (1, 279, "parse_table_segments_no_trailing_pipe", Pure_semantic);
    (1, 287, "parse_table_segments_single_segment_is_allowed", Pure_semantic);
    (1, 303, "parse_table_segments_escaped_pipe", Pure_semantic);
    (1, 312, "is_table_delimiter_segment_valid", Pure_semantic);
    (1, 321, "is_table_delimiter_segment_invalid", Pure_semantic);
    (1, 329, "is_table_delimiter_line_valid", Pure_semantic);
    (1, 336, "is_table_delimiter_line_invalid", Pure_semantic);
    (1, 342, "is_table_header_line_valid", Pure_semantic);
    (1, 348, "is_table_header_line_all_empty_segments", Pure_semantic);
  ]

let count c =
  List.length (List.filter (fun (_, _, _, k) -> k = c) entries)

let ui_tree_entries =
  List.length (List.filter (fun (f, _, _, _) -> f = 0) entries)

let table_entries =
  List.length (List.filter (fun (f, _, _, _) -> f = 1) entries)

let census_pin =
  List.length entries = 29
  && List.length files = 2
  && ui_tree_entries = 17
  && table_entries = 12
  && count Pure_semantic = 21
  && count Mock_io = 0
  && count Snapshot_golden = 8
  && count Platform_blocked = 0
