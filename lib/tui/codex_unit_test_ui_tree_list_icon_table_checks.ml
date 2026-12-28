(* Unit-test pins, ui-tree list/icon tail + table_detect
   segment names (occx close-out line A, 2026-12-28).
   29 name-registered, 0 platform-blocked.  Dual
   caliber: A+B semantic pins 21 and D snapshot entries
   8 reported separately, never mixed; snapshot entries
   pinned on painted rows/state only, golden format
   frozen, never auto-accepted.  Pin/live dual count:
   29 executable pins, live-wired 0 (the ui-tree state
   module has no live caller yet, wiring debt 17 new;
   the table pins run the existing transcribed
   Codex_markdown_table_diff_render body, whose wiring
   debt pre-dates this round and is not re-counted).
   Fail-open first: unknown markers, unsupported icon
   names, non-empty icon children, positional props
   and element arrays, and duplicate fields all truly
   reject; node-cap overflows reject at 257. *)

module S = Codex_ui_tree_list_icon_table_state
module L = Codex_ui_tree_layout_badge_state
module T = Codex_markdown_table_diff_render

let all_pins =
  [
    (* ui_tree A: rejection / color / surface / bounds *)
    ( "list_rejects_unknown_markers_and_counts_nested_items",
      Result.is_error (S.parse_marker "check")
      && S.parse_marker "bullet" = Ok S.Bullet
      && S.parse_marker "number" = Ok S.Number
      && S.parse_marker "none" = Ok S.No_marker
      && S.default_marker = S.Bullet
      (* 128 nested items = 257 nodes: rejects *)
      && not (S.list_items_ok 128)
      && S.list_items_ok 127 );
    ( "list_color_resets_to_prose_and_accepts_local_overrides",
      (* cells (0,0) ambient red text, (0,1)/(3,1) list
         marker+label reset, (0,2) reset, (3,2) local
         red override inside the item *)
      [ S.Red; S.list_marker_fg;
        S.list_item_fg ~local:None; S.list_marker_fg;
        S.list_item_fg ~local:(Some S.Red) ]
      = [ S.Red; S.Reset; S.Reset; S.Reset; S.Red ] );
    ( "list_in_code_uses_prose_on_the_surrounding_surface",
      let surrounding = { S.fg = S.Primary; bg = S.Reset } in
      let style = S.code_list_style ~surrounding in
      (* marker cell (0,1) and label cell (3,1) both
         equal the surrounding code cell (0,0) style *)
      style = surrounding && style.S.fg = S.Primary );
    ( "icons_require_a_supported_name_and_empty_children",
      List.for_all
        (fun (props, name, children) ->
          not (S.valid_icon ~props ~name ~children))
        [
          (* positional props ["check", false] *)
          (S.Array_props, Some "check", 0);
          (S.Object_props, Some "terminal", 0);
          (S.Object_props, Some "spinner", 0);
          (S.Object_props, Some "x-circle", 0);
          (* non-empty children *)
          (S.Object_props, Some "check", 1);
          (* non-string name {"check": null} *)
          (S.Object_props, None, 0);
        ]
      && S.valid_icon ~props:S.Object_props
           ~name:(Some "check") ~children:0
      (* badge(icon, "ok") x85 = 256 nodes parses,
         x86 exceeds the cap *)
      && S.badge_text_ok 85
      && not (S.badge_text_ok 86) );
    ( "element_props_reject_positional_arrays",
      List.for_all
        (fun kind ->
          not
            (S.valid_element_props ~kind ~props:S.Array_props)
          && S.valid_element_props ~kind
               ~props:S.Object_props)
        [ "text"; "link"; "row"; "col"; "box"; "list";
          "badge" ] );
    ( "elements_reject_positional_arrays_at_every_depth",
      let icon =
        S.Array_node
          [ S.Bare_string "icon";
            S.Object_node ("props", []);
            S.Array_node [] ]
      in
      List.for_all
        (fun node -> not (S.valid_node node))
        [
          S.Array_node
            [ S.Bare_string "bold";
              S.Array_node [ S.Bare_string "ready" ] ];
          S.Object_node
            ( "text",
              [ S.Array_node
                  [ S.Bare_string "italic";
                    S.Array_node [ S.Bare_string "ready" ] ] ]
            );
          S.Object_node
            ("badge", [ icon; S.Bare_string "ready" ]);
          icon;
        ]
      && S.valid_node
           (S.Object_node
              ( "text",
                [ S.Object_node
                    ("bold", [ S.Bare_string "ready" ]) ] )) );
    ( "object_decoding_preserves_duplicate_field_errors",
      not
        (S.object_decoding_ok
           "{\"type\":\"row\",\"props\":{\"gap\":0,\"gap\":1},\"children\":[]}")
      && not
           (S.object_decoding_ok
              "{\"type\":\"bold\",\"children\":[],\"children\":[]}")
      && S.object_decoding_ok
           "{\"type\":\"row\",\"props\":{\"gap\":0},\"children\":[]}" );
    ( "nested_spacer_rows_share_intrinsic_height_measurements",
      List.for_all
        (fun depth ->
          let height, visits = S.spacer_layout depth in
          height = 2 && visits <= (6 * depth) + 4)
        (List.init 16 (fun i -> i + 1)) );
    ( "cold_layout_of_nested_clamps_has_bounded_work_at_every_supported_depth",
      List.for_all
        (fun depth ->
          let height, visits = S.clamp_layout depth in
          height = 1 && visits <= (depth * 4) + 2)
        (List.init 16 (fun i -> i + 1)) );
    (* ui_tree D: painted rows frozen *)
    ( "list_item_fills_the_remaining_width_with_one_indent_per_line",
      S.list_item_between_rows ~width:9 S.Bullet [ "a"; "b" ]
        [ "c"; "d" ]
      = [ " • a    c"; "   b    d" ] );
    ( "lists_reserve_space_for_indivisible_labels_beside_wrapping_siblings",
      S.reserve_indivisible_rows ~width:10 ~text:"abc d"
        ~indivisible:
          (S.marker_lane S.Bullet 0 ^ L.badge_label "ok")
      = [ "abc •  ok"; "d" ]
      && S.reserve_indivisible_rows ~width:7 ~text:"abc d"
           ~indivisible:
             (S.marker_lane S.No_marker 0 ^ L.badge_label "ok")
         = [ "abc ok"; "d" ]
      && S.list_beside_fixed_rows ~width:8 ~fixed:"abc"
           S.Bullet "abcd"
         = [ "abc • ab"; "      cd" ] );
    ( "descendant_items_use_the_nearest_lists_marker_lane_and_counter",
      S.descendant_rows S.Number
        [
          S.Item
            [
              S.Text "A";
              S.Styled [ S.Item [ S.Text "B" ] ];
              S.Nested_list
                (S.No_marker, [ S.Item [ S.Text "C" ] ]);
              S.Item [ S.Text "D" ];
            ];
          S.Text "E";
        ]
      = [ "1. A"; "2. B"; "   C"; "3. D"; "4. E" ] );
    ( "nested_list_markers_use_the_free_space_before_each_label",
      S.nested_item_row ~marker:S.Number ~gap:3 ~start:1
        [ "B"; "C" ]
      = "2. B3. C"
      && S.nested_item_row ~marker:S.Bullet ~gap:2 ~start:1
           [ "B"; "C" ]
         = " • B• C"
      && S.spacer_item_row ~indent:3 ~before:"L"
           ~marker:S.Number ~index:1 ~label:"R"
         = "   L2. R"
      (* outer counter: A=1, nested B/C or R, then D *)
      && S.marker_lane S.Number 0 = "1. "
      && S.marker_lane S.Number 3 = "4. "
      && S.marker_lane S.Number 2 = "3. " );
    ( "clipped_list_keeps_a_lone_badge_after_its_marker",
      S.clipped_list_badge_row ~width:7 S.Number ~index:0
        ~badge:"ok" ~hidden:true
      = "1.  ok…" );
    ( "list_markers_preserve_the_surface_under_each_cell",
      (* both the plain row and the flex-wrapped row
         paint the same rows and per-cell backgrounds *)
      List.for_all
        (fun _variant ->
          S.nested_item_row ~marker:S.Number ~gap:3 ~start:1
            [ "B"; "C" ]
          = "2. B3. C"
          && S.marker_surface_cells ~width:8 ~surface_start:3
               ~surface:S.Red
             = [ S.Reset; S.Reset; S.Reset; S.Red; S.Red;
                 S.Red; S.Red; S.Red ])
        [ `Row; `Flex_item ]
      && S.marker_lane S.Number 0 ^ "A" = "1. A" );
    ( "icon_and_badge_compositions_wrap_as_units",
      let glyph name =
        match S.icon_glyph name with
        | Some g -> g
        | None -> ""
      in
      S.wrap_units ~width:7
        (List.map glyph
           [ "circle"; "empty-circle"; "circle-dashed";
             "arrow-up"; "arrow-down"; "arrow-left";
             "arrow-right" ])
      = [ "●○◌↑↓←→" ]
      && S.wrap_units ~width:4 [ "AB"; glyph "code" ]
         = [ "AB"; "</>" ]
      && S.wrap_units ~width:3 [ "AB"; glyph "arrow-right" ]
         = [ "AB→" ]
      && S.badge_composition [ S.Glyph "→" ] = " →"
      && S.badge_composition
           [ S.Glyph "→"; S.Label "  ok " ]
         = " → ok"
      && S.badge_composition
           [ S.Label "ok"; S.Glyph "→" ]
         = " ok →" );
    ( "ellipsis_never_splits_a_multi_cell_icon",
      List.for_all
        (fun _props ->
          S.clamp_units ~width:4 [ "A"; "</>"; "B" ] = "A…"
          && S.clamp_units ~width:5 [ "A"; "</>"; "B" ]
             = "A</>B")
        [ `Max_lines_1; `No_props ]
      && S.clamp_units ~width:3 [ "</>"; "B" ] = "…"
      && S.clamp_badge_units ~width:5 [ "A "; "</>" ]
         = " A …"
      && S.clamp_badge_units ~width:6 [ "A "; "</>" ]
         = " A </>" );
    (* table_detect A: exact upstream assertions over
       the transcribed body *)
    ( "parse_table_segments_basic",
      T.parse_table_segments "| A | B | C |"
      = Some [ "A"; "B"; "C" ] );
    ( "parse_table_segments_no_outer_pipes",
      T.parse_table_segments "A | B | C"
      = Some [ "A"; "B"; "C" ] );
    ( "parse_table_segments_no_leading_pipe",
      T.parse_table_segments "A | B | C |"
      = Some [ "A"; "B"; "C" ] );
    ( "parse_table_segments_no_trailing_pipe",
      T.parse_table_segments "| A | B | C"
      = Some [ "A"; "B"; "C" ] );
    ( "parse_table_segments_single_segment_is_allowed",
      T.parse_table_segments "| only |" = Some [ "only" ] );
    ( "parse_table_segments_escaped_pipe",
      T.parse_table_segments "| A \\| B | C |"
      = Some [ "A \\| B"; "C" ] );
    ( "is_table_delimiter_segment_valid",
      List.for_all T.is_table_delimiter_segment
        [ "---"; ":---"; "---:"; ":---:"; ":-------:" ] );
    ( "is_table_delimiter_segment_invalid",
      List.for_all
        (fun s -> not (T.is_table_delimiter_segment s))
        [ ""; "--"; "abc"; ":--" ] );
    ( "is_table_delimiter_line_valid",
      T.is_table_delimiter_line "| --- | --- |"
      && T.is_table_delimiter_line "|:---:|---:|"
      && T.is_table_delimiter_line "--- | --- | ---" );
    ( "is_table_delimiter_line_invalid",
      not (T.is_table_delimiter_line "| A | B |")
      && not (T.is_table_delimiter_line "| -- | -- |") );
    ( "is_table_header_line_valid",
      T.is_table_header_line "| A | B |"
      && T.is_table_header_line "Name | Value" );
    ( "is_table_header_line_all_empty_segments",
      not (T.is_table_header_line "| | |") );
  ]
