(* Shallow-pin deepening round 7 (2026-12-24), protocol line:
   executable semantic 1:1 pins for all 55 upstream unit tests
   of the protocol-owned utils crates the completeness round
   only registered as Registered_semantics:
   utils/output-truncation truncate_tests.rs 25,
   utils/string (json.rs 2, lib.rs 7, truncate/tests.rs 15),
   utils/json-equality tests.rs 6. Each check is named by its
   upstream test fn and transcribes that test's assertion
   semantics against the production bodies in
   Codex_output_truncation_utils. Borrowed/owned Cow and
   allocation-identity assertions pin their observable
   counterparts here: physical identity for the borrowed MCP
   result (production returns the input value itself) and
   value/boundary equality for owned-vs-borrowed formatters.
   Deviations found by these pins are fixed in the production
   bodies, not in the pins (see COVERAGE.md round 7).
   ococ overlap (registered only, per standing rule):
   lib/tui_util.ml et al. carry opencode truncation helpers;
   no codex-semantics equivalent, nothing reused. *)

module U = Codex_output_truncation_utils
module M = Codex_models
module P = Codex_event_payloads
module J = Codex_json

open U

let contains hay needle =
  let lh = String.length hay and ln = String.length needle in
  let rec go i =
    i + ln <= lh && (String.sub hay i ln = needle || go (i + 1))
  in
  ln = 0 || go 0

let repeat s n =
  let buf = Buffer.create (String.length s * n) in
  for _ = 1 to n do
    Buffer.add_string buf s
  done;
  Buffer.contents buf

let text s = M.Fco_input_text { text = s }

let inline_image url =
  M.Fco_input_image
    { image = M.Image_inline url; detail = Some M.default_image_detail }

let inline_audio url =
  M.Fco_input_audio { audio = M.Audio_inline url }

let boundaries positions =
  Array.of_list
    (List.map
       (fun (i, o) -> { ob_item_index = i; ob_text_offset = o })
       positions)

let positions bs =
  Array.to_list
    (Array.map (fun b -> (b.ob_item_index, b.ob_text_offset)) bs)

let is_char_boundary s i =
  i = 0 || i = String.length s
  || (i > 0 && i < String.length s
      && (Char.code s.[i] < 0x80 || Char.code s.[i] >= 0xC0))

(* ---- utils/output-truncation (25) ---- *)

let checks_output_truncation =
  [
    ( "truncate_mcp_tool_result_borrows_small_result",
      let result : P.call_tool_result =
        { ctr_content =
            [ J.Object
                [ ("type", J.String "text");
                  ("text", J.String "hello") ] ];
          ctr_structured_content =
            Some (J.Object [ ("x", J.Number "1") ]);
          ctr_is_error = Some false;
          ctr_meta = Some (J.Object [ ("k", J.String "v") ]) }
      in
      let truncated = truncate_mcp_tool_result result 1024 in
      truncated == result && truncated = result );
    ( "truncate_mcp_tool_result_compacts_large_result",
      let max_bytes = 1024 in
      let result : P.call_tool_result =
        { ctr_content =
            [ J.Object
                [ ("type", J.String "text");
                  ( "text",
                    J.String
                      ("head\n" ^ repeat "\"\\\n" 5000 ^ "\ntail") )
                ] ];
          ctr_structured_content =
            Some
              (J.Object [ ("x", J.String (repeat "y" 5000)) ]);
          ctr_is_error = Some true;
          ctr_meta =
            Some
              (J.Object
                 [ ( "extra",
                     J.String
                       ("meta-head" ^ repeat "z" 5000
                      ^ "meta-tail") );
                   ( "mcp/www_authenticate",
                     J.Array [ J.String "Bearer <redacted>" ] ) ])
        }
      in
      let truncated = truncate_mcp_tool_result result max_bytes in
      match truncated.ctr_content with
      | [ J.Object fields ] -> (
          match List.assoc_opt "text" fields with
          | Some (J.String preview) ->
              truncated
              = { P.ctr_content =
                    [ J.Object
                        [ ("type", J.String "text");
                          ("text", J.String preview) ] ];
                  ctr_structured_content = None;
                  ctr_is_error = Some true;
                  ctr_meta = None }
              && String.length
                   (J.to_string
                      (P.call_tool_result_to_json truncated))
                 <= max_bytes
              && contains preview "head"
              && contains preview "chars truncated"
              && contains preview "meta-tail"
              && not (contains preview "private-challenge")
              &&
              let again =
                truncate_mcp_tool_result truncated max_bytes
              in
              again == truncated && again = truncated
          | _ -> false)
      | _ -> false );
    ( "truncate_bytes_less_than_placeholder_returns_placeholder",
      formatted_truncate_text "example output"
        (Truncation_bytes 1)
      = "Warning: truncated output (original token count: 4)\n\
         Total output lines: 1\n\n\
         \226\128\16613 chars truncated\226\128\166t" );
    ( "truncate_tokens_less_than_placeholder_returns_placeholder",
      formatted_truncate_text "example output"
        (Truncation_tokens 1)
      = "Warning: truncated output (original token count: 4)\n\
         Total output lines: 1\n\n\
         ex\226\128\1663 tokens truncated\226\128\166ut" );
    ( "truncate_tokens_under_limit_returns_original",
      formatted_truncate_text "example output"
        (Truncation_tokens 10)
      = "example output" );
    ( "truncate_bytes_under_limit_returns_original",
      formatted_truncate_text "example output"
        (Truncation_bytes 20)
      = "example output" );
    ( "truncate_tokens_over_limit_returns_truncated",
      formatted_truncate_text
        "this is an example of a long output that should be \
         truncated"
        (Truncation_tokens 5)
      = "Warning: truncated output (original token count: 15)\n\
         Total output lines: 1\n\n\
         this is an\226\128\16610 tokens \
         truncated\226\128\166 truncated" );
    ( "truncate_bytes_over_limit_returns_truncated",
      formatted_truncate_text
        "this is an example of a long output that should be \
         truncated"
        (Truncation_bytes 30)
      = "Warning: truncated output (original token count: 15)\n\
         Total output lines: 1\n\n\
         this is an exam\226\128\16630 chars \
         truncated\226\128\166ld be truncated" );
    ( "truncate_bytes_reports_original_line_count_when_truncated",
      formatted_truncate_text
        "this is an example of a long output that should be \
         truncated\nalso some other line"
        (Truncation_bytes 30)
      = "Warning: truncated output (original token count: 21)\n\
         Total output lines: 2\n\n\
         this is an exam\226\128\16651 chars \
         truncated\226\128\166some other line" );
    ( "truncate_tokens_reports_original_line_count_when_truncated",
      formatted_truncate_text
        "this is an example of a long output that should be \
         truncated\nalso some other line"
        (Truncation_tokens 10)
      = "Warning: truncated output (original token count: 21)\n\
         Total output lines: 2\n\n\
         this is an example o\226\128\16611 tokens \
         truncated\226\128\166also some other line" );
    ( "truncate_middle_bytes_handles_utf8_content",
      truncate_text
        "\240\159\152\128\240\159\152\128\240\159\152\128\
         \240\159\152\128\240\159\152\128\240\159\152\128\
         \240\159\152\128\240\159\152\128\240\159\152\128\
         \240\159\152\128\nsecond line with text\n"
        (Truncation_bytes 20)
      = "\240\159\152\128\240\159\152\128\226\128\16621 chars \
         truncated\226\128\166with text\n" );
    ( "truncates_across_multiple_under_limit_texts_and_reports_omitted",
      let chunk =
        "alpha beta gamma delta epsilon zeta eta theta iota \
         kappa lambda mu nu xi omicron pi rho sigma tau \
         upsilon phi chi psi omega.\n"
      in
      let chunk_tokens = approx_token_count chunk in
      let limit = chunk_tokens * 3 in
      let items =
        [ text chunk; text chunk; inline_image "img:mid";
          text (repeat chunk 10); text chunk; text chunk ]
      in
      let output =
        truncate_function_output_items_with_policy items
          (Truncation_tokens limit) (fun _ -> 0)
      in
      chunk_tokens > 0 && List.length output = 5
      && List.nth output 0 = text chunk
      && List.nth output 1 = text chunk
      && List.nth output 2 = inline_image "img:mid"
      &&
      (match List.nth output 3 with
       | M.Fco_input_text { text = t } ->
           contains t "tokens truncated"
       | _ -> false)
      &&
      match List.nth output 4 with
      | M.Fco_input_text { text = t } ->
          contains t "omitted 2 text items"
      | _ -> false );
    ( "truncate_function_output_items_with_policy_discards_empty_text",
      let empties = List.init 16384 (fun _ -> text "") in
      List.for_all
        (fun policy ->
          truncate_function_output_items_with_policy empties
            policy (fun _ -> 0)
          = [])
        [ Truncation_bytes 0; Truncation_tokens 1 ]
      &&
      let content =
        [ text "caption"; inline_image "img:one";
          M.Fco_input_image
            { image = M.Image_file "file_123";
              detail = Some M.default_image_detail };
          inline_audio "audio:one";
          M.Fco_encrypted_content
            { encrypted_content = "enc_opaque" } ]
      in
      let items = empties @ content in
      List.for_all
        (fun policy ->
          truncate_function_output_items_with_policy items policy
            (fun _ -> 1)
          = content)
        [ Truncation_bytes 16; Truncation_tokens 4 ] );
    ( "formatted_text_output_reuses_owned_items_under_limit",
      let items = [ text "alpha"; text ""; text "beta" ] in
      let policy = Truncation_bytes 32 in
      let borrowed =
        formatted_truncate_function_output_items_with_policy
          items policy (fun _ -> 0)
      in
      let owned =
        formatted_truncate_function_output_items_with_policy
          items policy (fun _ -> 0)
      in
      borrowed = items && owned = borrowed );
    ( "formatted_text_output_preserves_empty_leading_text_behavior",
      formatted_truncate_function_output_items_with_policy
        [ text ""; text "abc" ] (Truncation_bytes 0)
        (fun _ -> 0)
      = [ text
            "Warning: truncated output (original token count: \
             1)\nTotal output lines: 1\n\n\
             \226\128\1663 chars truncated\226\128\166" ] );
    ( "formatted_mixed_output_budgets_text_and_audio_in_order",
      let audio = inline_audio "audio:one" in
      let file_image =
        M.Fco_input_image
          { image = M.Image_file "file_123";
            detail = Some M.default_image_detail }
      in
      let items =
        [ text "abcd"; inline_image "img:one"; text "efgh";
          audio; file_image; text "ijkl";
          inline_image "img:two" ]
      in
      formatted_truncate_function_output_items_with_policy items
        (Truncation_bytes 12) (fun _ -> 1)
      = [ text "abcd"; inline_image "img:one"; text "efgh";
          audio; file_image; inline_image "img:two";
          text "[omitted 1 text items ...]" ] );
    ( "formatted_mixed_output_preserves_encrypted_content",
      let encrypted =
        M.Fco_encrypted_content
          { encrypted_content = "enc_opaque" }
      in
      formatted_truncate_function_output_items_with_policy
        [ text "abcdefgh"; encrypted ] (Truncation_bytes 2)
        (fun _ -> 0)
      = [ text "a\226\128\1666 chars truncated\226\128\166h";
          encrypted ] );
    ( "truncate_function_output_items_with_policy_omits_audio_over_budget",
      let items =
        [ text "abcdefgh";
          M.Fco_encrypted_content
            { encrypted_content = "enc_opaque" };
          inline_audio "audio:one" ]
      in
      truncate_function_output_items_with_policy items
        (Truncation_bytes 2) (fun _ -> 1)
      = [ text "a\226\128\1666 chars truncated\226\128\166h";
          M.Fco_encrypted_content
            { encrypted_content = "enc_opaque" };
          text "[omitted 1 audio items ...]" ] );
    ( "repeated_file_audio_and_text_share_one_output_budget",
      let audio =
        M.Fco_input_audio { audio = M.Audio_file "clip" }
      in
      let items = [ text "abcd"; audio; audio ] in
      List.for_all
        (fun policy ->
          truncate_function_output_items_with_policy items
            policy (fun _ -> 2)
          = [ text "abcd"; audio;
              text "[omitted 1 audio items ...]" ])
        [ Truncation_tokens 4; Truncation_bytes 16 ] );
    ( "truncate_function_output_items_with_policy_charges_audio_against_byte_budget",
      let audio = inline_audio "audio:one" in
      truncate_function_output_items_with_policy
        [ audio; text "abcdefgh" ] (Truncation_bytes 5)
        (fun _ -> 1)
      = [ audio;
          text
            (truncate_text "abcdefgh" (Truncation_bytes 1)) ] );
    ( "formatted_text_output_merges_all_text_for_token_budget",
      formatted_truncate_function_output_items_with_policy
        [ text "abcdefgh"; text "ijklmnop" ]
        (Truncation_tokens 2) (fun _ -> 0)
      = [ text
            "Warning: truncated output (original token count: \
             5)\nTotal output lines: 2\n\n\
             abcd\226\128\1663 tokens \
             truncated\226\128\166mnop" ] );
    ( "byte_count_conversion_clamps_non_positive_values",
      approx_tokens_from_byte_count_i64 (-1L) = 0L
      && approx_tokens_from_byte_count_i64 0L = 0L
      && approx_tokens_from_byte_count_i64 5L = 2L );
    ( "boundary_formatters_normalize_input_and_remap_truncated_text",
      let audio_cost _ = 1 in
      let items = [ text "left-head"; text "right-tail" ] in
      let boundary =
        boundaries [ (0, 0); (0, 2); (1, 0); (1, 8); (2, 0) ]
      in
      let output =
        formatted_output_at_token_boundaries items 2 audio_cost
          boundary
      in
      (match output with
       | [ M.Fco_input_text { text = rendered } ] ->
           let head =
             let rec find i =
               if String.sub rendered i 4 = "left" then i
               else find (i + 1)
             in
             find 0
           in
           let tail = String.length rendered - 4 in
           String.sub rendered tail 4 = "tail"
           && positions boundary
              = [ (0, 0); (0, head + 2); (0, tail);
                  (0, tail + 2); (0, String.length rendered) ]
       | _ -> false)
      && List.for_all
           (fun (middle, middle_end) ->
             let items =
               [ text "\240\159\153\130\195\169 boundary";
                 middle; text "last" ]
             in
             List.for_all
               (fun formatter ->
                 List.for_all
                   (fun tokens ->
                     let b =
                       boundaries
                         [ (0, 1); (1, max_int); (0, 8);
                           (max_int, max_int) ]
                     in
                     let output =
                       formatter items tokens audio_cost b
                     in
                     let result = positions b in
                     output
                     = formatter items tokens audio_cost [||]
                     && result = List.sort compare result
                     && List.for_all
                          (fun (index, offset) ->
                            match List.nth_opt output index with
                            | Some
                                (M.Fco_input_text { text = t })
                              ->
                                is_char_boundary t offset
                            | _ ->
                                index <= List.length output
                                && offset = 0)
                          result
                     && (tokens <> 256
                         || result
                            = [ (0, 0); (1, middle_end);
                                (1, middle_end); (3, 0) ]))
                   [ 0; 1; 2; 256 ])
               [ formatted_output_at_token_boundaries;
                 mixed_output_at_token_boundaries ])
           [ (text "after", 5); (inline_image "img:one", 0) ] );
    ( "owned_mixed_output_moves_a_preserved_image_across_text_truncation",
      let image_url =
        "data:image/png;base64," ^ repeat "a" 4096
      in
      let items =
        [ text "long prefix"; inline_image image_url;
          text "omitted" ]
      in
      let borrowed = boundaries [ (0, 5); (2, 3) ] in
      let owned = boundaries [ (0, 5); (2, 3) ] in
      let expected =
        formatted_output_at_token_boundaries items 1
          (fun _ -> 0) borrowed
      in
      let actual =
        formatted_output_at_token_boundaries items 1
          (fun _ -> 0) owned
      in
      actual = expected && positions owned = positions borrowed
      &&
      match positions owned with
      | [ (index, offset); omitted ] -> (
          omitted = (2, 0) && index = 0
          &&
          match actual with
          | [ M.Fco_input_text { text = snippet };
              M.Fco_input_image
                { image = M.Image_inline url; _ };
              M.Fco_input_text
                { text = "[omitted 1 text items ...]" } ] ->
              String.sub snippet offset
                (String.length snippet - offset)
              = "ix" && url = image_url
          | _ -> false)
      | _ -> false );
    ( "measured_tool_output_keeps_charges_paired_with_retained_clips",
      let clip = inline_audio "clip" in
      let keep = text "keep" in
      let omitted = text "[omitted 1 audio items ...]" in
      truncate_measured_tool_output
        [ (clip, 9); (keep, 0); (clip, 2); (clip, 1) ]
        (Truncation_tokens 4)
      = [ (keep, 0); (clip, 2); (clip, 1); (omitted, 0) ] );
  ]

(* ---- utils/string (24) ---- *)

let checks_string =
  [
    ( "to_ascii_json_string_escapes_non_ascii_strings",
      let value =
        J.Object
          [ ( "workspaces",
              J.Object
                [ ( "/tmp/\230\157\177\228\186\172",
                    J.Object
                      [ ( "label",
                          J.String "Agentlar\196\177m" );
                        ( "emoji",
                          J.String "\240\159\154\128" ) ] ) ] )
          ]
      in
      let serialized = to_ascii_json_string value in
      serialized
      = "{\"workspaces\":{\"/tmp/\\u6771\\u4eac\":{\"label\":\
         \"Agentlar\\u0131m\",\"emoji\":\"\\ud83d\\ude80\"}}}"
      && String.for_all (fun c -> Char.code c < 0x80) serialized
      && not (contains serialized "\230\157\177\228\186\172")
      && not (contains serialized "Agentlar\196\177m")
      && not (contains serialized "\240\159\154\128")
      && J.of_string serialized = value );
    ( "bounded_json_counts_utf8_output_bytes",
      to_json_string_bounded (J.String "\195\169") 4
      = Ok "\"\195\169\""
      && Result.is_error
           (to_json_string_bounded (J.String "\195\169") 3)
      && Result.is_error
           (to_json_string_bounded
              (J.String (repeat "a" 100000)) (16 * 1024)) );
    ( "find_uuids_finds_multiple",
      find_uuids
        "x 00112233-4455-6677-8899-aabbccddeeff-k y \
         12345678-90ab-cdef-0123-456789abcdef"
      = [ "00112233-4455-6677-8899-aabbccddeeff";
          "12345678-90ab-cdef-0123-456789abcdef" ] );
    ( "find_uuids_ignores_invalid",
      find_uuids "not-a-uuid-1234-5678-9abc-def0-123456789abc"
      = [] );
    ( "find_uuids_handles_non_ascii_without_overlap",
      find_uuids
        "\240\159\153\130 \
         55e5d6f7-8a7f-4d2a-8d88-123456789012abc"
      = [ "55e5d6f7-8a7f-4d2a-8d88-123456789012" ] );
    ( "sanitize_metric_tag_value_trims_and_fills_unspecified",
      sanitize_metric_tag_value "///" = "unspecified" );
    ( "sanitize_metric_tag_value_replaces_invalid_chars",
      sanitize_metric_tag_value "bad value!" = "bad_value" );
    ( "normalize_markdown_hash_location_suffix_converts_single_location",
      normalize_markdown_hash_location_suffix "#L74C3"
      = Some ":74:3" );
    ( "normalize_markdown_hash_location_suffix_converts_ranges",
      normalize_markdown_hash_location_suffix "#L74C3-L76C9"
      = Some ":74:3-76:9" );
    ( "split_string_works",
      split_string "hello world" 5 5 = (1, "hello", "world")
      && split_string "abc" 0 0 = (3, "", "") );
    ( "split_string_handles_empty_string",
      split_string "" 4 4 = (0, "", "") );
    ( "split_string_only_keeps_prefix_when_tail_budget_is_zero",
      split_string "abcdef" 3 0 = (3, "abc", "") );
    ( "split_string_only_keeps_suffix_when_prefix_budget_is_zero",
      split_string "abcdef" 0 3 = (3, "", "def") );
    ( "split_string_handles_overlapping_budgets_without_removal",
      split_string "abcdef" 4 4 = (0, "abcd", "ef") );
    ( "split_string_respects_utf8_boundaries",
      let e = "\240\159\152\128" in
      split_string (e ^ "abc" ^ e) 5 5 = (1, e ^ "a", "c" ^ e)
      && split_string (repeat e 5) 1 1 = (5, "", "")
      && split_string (repeat e 5) 7 7 = (3, e, e)
      && split_string (repeat e 5) 8 8 = (1, e ^ e, e ^ e) );
    ( "truncate_with_token_budget_returns_original_when_under_limit",
      truncate_middle_with_token_budget "short output" 100
      = ("short output", None) );
    ( "truncate_with_token_budget_reports_truncation_at_zero_limit",
      truncate_middle_with_token_budget "abcdef" 0
      = ( "\226\128\1662 tokens truncated\226\128\166",
          Some 2L ) );
    ( "truncate_middle_tokens_handles_utf8_content",
      let e = "\240\159\152\128" in
      truncate_middle_with_token_budget
        (repeat e 10 ^ "\nsecond line with text\n") 8
      = ( repeat e 4
          ^ "\226\128\1668 tokens truncated\226\128\166 line \
             with text\n",
          Some 16L ) );
    ( "truncate_middle_tokens_keeps_partial_characters_out_of_both_ends",
      List.for_all
        (fun (input, expected) ->
          truncate_middle_with_token_budget input 1
          = (expected, Some 3L))
        [ ( "a\240\159\152\128b\240\159\152\128c",
            "a\226\128\1662 tokens truncated\226\128\166c" );
          ( "\195\169\228\184\173\240\159\152\128\195\169",
            "\195\169\226\128\1662 tokens \
             truncated\226\128\166\195\169" );
          ( repeat "\240\159\152\128" 3,
            "\226\128\1662 tokens truncated\226\128\166" ) ] );
    ( "truncate_middle_bytes_handles_utf8_content",
      let e = "\240\159\152\128" in
      truncate_middle_chars
        (repeat e 10 ^ "\nsecond line with text\n") 20
      = e ^ e
        ^ "\226\128\16621 chars truncated\226\128\166with \
           text\n" );
    ( "truncate_middle_with_marker_enforces_the_total_byte_limit",
      truncate_middle_with_marker
        ("head" ^ repeat "x" 100 ^ "tail") 32 "<truncated>"
      = "headxxxxxx<truncated>xxxxxxxtail" );
    ( "truncate_middle_with_marker_preserves_utf8_boundaries",
      truncate_middle_with_marker
        "head\240\159\166\128\240\159\166\128\240\159\166\128\
         \240\159\166\128\240\159\166\128tail" 18 "..."
      = "head...\240\159\166\128tail" );
    ( "truncate_middle_with_marker_returns_input_that_fits",
      truncate_middle_with_marker "short" 5 "..." = "short" );
    ( "truncate_middle_with_marker_keeps_a_prefix_when_the_marker_does_not_fit",
      truncate_middle_with_marker "\240\159\166\128abc" 4
        "marker"
      = "\240\159\166\128" );
  ]

(* ---- utils/json-equality (6) ---- *)

let equivalent left right =
  let matched = json_equivalent left right in
  matched = json_equivalent right left && matched

let not_equivalent left right =
  let matched = json_equivalent left right in
  matched = json_equivalent right left && not matched

let checks_json_equality =
  [
    ( "reordered_fields_can_skip_over_nested_or_flat_values_after_a_common_prefix",
      equivalent
        "{\"id\":1,\"a\":[{\"s\":\"\\\\\\\"],{\",\"t\":[[]]},{}],\
         \"b\":{\"\\u006b\":\"x\"},\"c\":null}"
        "{ \"id\":1.0,\"c\":null,\"b\":{\"k\":\"\\u0078\"},\
         \"\\u0061\":[{\"t\":[ [] ],\"s\":\"\\\\\\\"],{\"},{}] }" );
    ( "deeply_nested_objects_can_reorder_around_a_large_value_at_every_level",
      let leaf = "[" ^ repeat "1," 32768 ^ "0]" in
      let left =
        repeat "{\"first\":true,\"v\":" 60 ^ leaf
        ^ repeat "}" 60
      in
      let right =
        repeat "{\"v\": " 60 ^ leaf
        ^ repeat ",\"first\":true}" 60
      in
      equivalent left right );
    ( "requires_identical_subtrees_at_the_recursion_limit",
      let deep =
        repeat "[" 1000 ^ "0" ^ repeat "]" 1000
      in
      equivalent ("[" ^ deep ^ "]") ("[ " ^ deep ^ "]")
      && not_equivalent deep
           (repeat "[" 1000 ^ "0.0" ^ repeat "]" 1000) );
    ( "different_values_and_repeated_keys_do_not_disappear",
      List.for_all
        (fun (l, r) -> not_equivalent l r)
        [ ("9007199254740993", "9007199254740992");
          ("[1.00000000000000001]", "[1]");
          ("1.25000000000000001", "1.25");
          ("1e-500", "0"); ("-0", "0"); ("-0.0", "0");
          ("[-0e3]", "[0]");
          ("10e9223372036854775807", "1"); ("-1.0", "1");
          ("\"1.0\"", "1"); ("[2,1]", "[1,2]");
          ("[1]", "[1,2]"); ("\"a b\"", "\"ab\"");
          ("{\"a\":2,\"a\":1}", "{\"a\":1}");
          ( "{\"a\":1,\"b\":0}",
            "{\"b\":0,\"\\u0061\":2,\"a\":1}" );
          ("{\"a\":1,\"b\":0}", "{\"b\":0,\"c\":1}");
          ("{\"a\":[],\"b\":{}}", "{\"b\":[],\"a\":{}}") ] );
    ( "large_arrays_can_contain_reordered_objects_and_equivalent_decimals",
      equivalent
        ("[" ^ repeat "{\"a\":1,\"b\":2}," 20000 ^ "1]")
        ("[" ^ repeat "{\"b\":2,\"a\":1}," 20000 ^ "1.0]") );
    ( "wide_objects_can_match_with_reordered_fields",
      let fields =
        List.init 1000 (fun i ->
            Printf.sprintf "\"k%d\":%d" i i)
      in
      equivalent
        ("{" ^ String.concat "," fields ^ "}")
        ("{" ^ String.concat ", " (List.rev fields) ^ "}") );
  ]

let checks =
  checks_output_truncation @ checks_string
  @ checks_json_equality

let check_count = List.length checks
