(* Upstream unit-test assertion-semantics pins for
   utils/string (24 fns: lib.rs 7, truncate/tests.rs 15,
   json.rs 2) and utils/template (14 fns), whose bodies
   live in this partition in
   Codex_config_string_truncation_template: 38 cases, a
   separate series beside the 640-case registry and the
   features / home-keyring-secrets / path-crates / utils
   series, same convention.  This closes the round-4
   long-tail note that utils/string and utils/template
   were not yet transcribed as a series (individual inputs
   were already pinned inside codex_config_test; the
   per-fn registry was not).  Input -> output/error
   semantics only; no upstream test code is transcribed.

   Lion four-class split of the 38:
   - pure semantic (A): uuid finding, metric-tag
     sanitizing, hash-location normalization, split /
     middle truncation budgets and UTF-8 boundaries,
     template parse/render and error precedence;
   - mock IO (B): the two json.rs cases run over the
     serialized-text boundary the production module
     documents (serde Serialize itself is the injected
     boundary; the ascii formatter and bounded writer
     arms are asserted exactly, including WriteZero
     wording and the 100k upstream scale);
   - blocked (C): 0;
   - implementation detail (D): serde parse-back of the
     ascii output is serializer-side, pinned here by the
     exact escaped text plus an ascii-only check;
     floor/ceil char-boundary clamping outside the
     upstream index contract (Rust panics) is not pinned
     as upstream semantics.

   Negative probes ride inside the checks: short or
   underscore-separated uuid groups never match, an
   all-punctuation tag stays unspecified and the 256 cap
   can re-expose a trailing underscore, lowercase or
   dangling hash locations decline, exact-fit budgets do
   not truncate, a marker longer than the limit still
   returns a fitting input untouched, bounded JSON fails
   one byte over, template missing beats extra and
   duplicate beats both, escapes adjacent to a literal
   name stay literal. *)

module ST = Codex_config.Codex_config_string_truncation_template

let results : (string, bool) Hashtbl.t = Hashtbl.create 64

let check name ok =
  Hashtbl.replace results name ok;
  if not ok then Printf.printf "FAIL %s\n%!" name

let emoji = "\xf0\x9f\x98\x80" (* U+1F600 *)
let crab = "\xf0\x9f\xa6\x80" (* U+1F980 *)
let ellipsis = "\xe2\x80\xa6"

(* ---------- utils/string lib.rs (7) ---------- *)

let () =
  check "find_uuids_finds_multiple"
    (ST.find_uuids
       "x 00112233-4455-6677-8899-aabbccddeeff-k y \
        12345678-90ab-cdef-0123-456789abcdef"
     = [ "00112233-4455-6677-8899-aabbccddeeff";
         "12345678-90ab-cdef-0123-456789abcdef" ]);
  check "find_uuids_ignores_invalid"
    (ST.find_uuids "not-a-uuid-1234-5678-9abc-def0-123456789abc"
     = []
     && ST.find_uuids "0011223-4455-6677-8899-aabbccddeeff" = []
     && ST.find_uuids "00112233_4455-6677-8899-aabbccddeeff" = []
     && ST.find_uuids "00112233-4455-6677-8899-aabbccddeef" = []);
  check "find_uuids_handles_non_ascii_without_overlap"
    (ST.find_uuids
       ("\xf0\x9f\x99\x82 \
         55e5d6f7-8a7f-4d2a-8d88-123456789012abc")
     = [ "55e5d6f7-8a7f-4d2a-8d88-123456789012" ]);
  check "sanitize_metric_tag_value_trims_and_fills_unspecified"
    (ST.sanitize_metric_tag_value "///" = "unspecified"
     && ST.sanitize_metric_tag_value "" = "unspecified"
     && ST.sanitize_metric_tag_value "---" = "unspecified"
     && ST.sanitize_metric_tag_value "\xc3\xa9\xc3\xa9"
        = "unspecified");
  check "sanitize_metric_tag_value_replaces_invalid_chars"
    (ST.sanitize_metric_tag_value "bad value!" = "bad_value"
     && ST.sanitize_metric_tag_value "__a/b.c-d_e__" = "a/b.c-d_e"
     && ST.sanitize_metric_tag_value
          (String.make 255 'a' ^ "_" ^ String.make 10 'b')
        = String.make 255 'a' ^ "_");
  check "normalize_markdown_hash_location_suffix_converts_single_location"
    (ST.normalize_markdown_hash_location_suffix "#L74C3"
     = Some ":74:3"
     && ST.normalize_markdown_hash_location_suffix "#l74" = None
     && ST.normalize_markdown_hash_location_suffix "L74" = None);
  check "normalize_markdown_hash_location_suffix_converts_ranges"
    (ST.normalize_markdown_hash_location_suffix "#L74C3-L76C9"
     = Some ":74:3-76:9"
     && ST.normalize_markdown_hash_location_suffix "#L74-" = None
     && ST.normalize_markdown_hash_location_suffix "#L74-X" = None)

(* ---------- utils/string truncate/tests.rs (15) ---------- *)

let () =
  check "split_string_works"
    (ST.split_string "hello world" 5 5 = (1, "hello", "world")
     && ST.split_string "abc" 0 0 = (3, "", "")
     && ST.split_string "abc" 10 10 = (0, "abc", ""));
  check "split_string_handles_empty_string"
    (ST.split_string "" 4 4 = (0, "", ""));
  check "split_string_only_keeps_prefix_when_tail_budget_is_zero"
    (ST.split_string "abcdef" 3 0 = (3, "abc", ""));
  check "split_string_only_keeps_suffix_when_prefix_budget_is_zero"
    (ST.split_string "abcdef" 0 3 = (3, "", "def"));
  check "split_string_handles_overlapping_budgets_without_removal"
    (ST.split_string "abcdef" 4 4 = (0, "abcd", "ef"));
  check "split_string_respects_utf8_boundaries"
    (ST.split_string (emoji ^ "abc" ^ emoji) 5 5
     = (1, emoji ^ "a", "c" ^ emoji)
     && ST.split_string
          (emoji ^ emoji ^ emoji ^ emoji ^ emoji) 1 1
        = (5, "", "")
     && ST.split_string
          (emoji ^ emoji ^ emoji ^ emoji ^ emoji) 7 7
        = (3, emoji, emoji)
     && ST.split_string
          (emoji ^ emoji ^ emoji ^ emoji ^ emoji) 8 8
        = (1, emoji ^ emoji, emoji ^ emoji));
  check "truncate_with_token_budget_returns_original_when_under_limit"
    (ST.truncate_middle_with_token_budget "short output" 100
     = ("short output", None)
     && ST.truncate_middle_with_token_budget "abcd" 1
        = ("abcd", None));
  check "truncate_with_token_budget_reports_truncation_at_zero_limit"
    (ST.truncate_middle_with_token_budget "abcdef" 0
     = (ellipsis ^ "2 tokens truncated" ^ ellipsis, Some 2L));
  check "truncate_middle_tokens_handles_utf8_content"
    (let s =
       emoji ^ emoji ^ emoji ^ emoji ^ emoji ^ emoji ^ emoji
       ^ emoji ^ emoji ^ emoji ^ "\nsecond line with text\n"
     in
     ST.truncate_middle_with_token_budget s 8
     = ( emoji ^ emoji ^ emoji ^ emoji ^ ellipsis
         ^ "8 tokens truncated" ^ ellipsis ^ " line with text\n",
         Some 16L ));
  check "truncate_middle_tokens_keeps_partial_characters_out_of_both_ends"
    (ST.truncate_middle_with_token_budget
       ("a" ^ emoji ^ "b" ^ emoji ^ "c") 1
     = ("a" ^ ellipsis ^ "2 tokens truncated" ^ ellipsis ^ "c",
        Some 3L)
     && ST.truncate_middle_with_token_budget
          "\xc3\xa9\xe4\xb8\xad\xf0\x9f\x98\x80\xc3\xa9" 1
        = ("\xc3\xa9" ^ ellipsis ^ "2 tokens truncated" ^ ellipsis
           ^ "\xc3\xa9",
           Some 3L)
     && ST.truncate_middle_with_token_budget
          (emoji ^ emoji ^ emoji) 1
        = (ellipsis ^ "2 tokens truncated" ^ ellipsis, Some 3L));
  check "truncate_middle_bytes_handles_utf8_content"
    (let s =
       emoji ^ emoji ^ emoji ^ emoji ^ emoji ^ emoji ^ emoji
       ^ emoji ^ emoji ^ emoji ^ "\nsecond line with text\n"
     in
     ST.truncate_middle_chars s 20
     = emoji ^ emoji ^ ellipsis ^ "21 chars truncated" ^ ellipsis
       ^ "with text\n"
     && ST.truncate_middle_chars "abc" 3 = "abc");
  check "truncate_middle_with_marker_enforces_the_total_byte_limit"
    (let input = "head" ^ String.make 100 'x' ^ "tail" in
     let out = ST.truncate_middle_with_marker input 32 "<truncated>" in
     out = "headxxxxxx<truncated>xxxxxxxtail"
     && String.length out <= 32);
  check "truncate_middle_with_marker_preserves_utf8_boundaries"
    (ST.truncate_middle_with_marker
       ("head" ^ crab ^ crab ^ crab ^ crab ^ crab ^ "tail") 18 "..."
     = "head..." ^ crab ^ "tail");
  check "truncate_middle_with_marker_returns_input_that_fits"
    (ST.truncate_middle_with_marker "short" 5 "..." = "short"
     && ST.truncate_middle_with_marker "ab" 5 "longmarker" = "ab");
  check "truncate_middle_with_marker_keeps_a_prefix_when_the_marker_does_not_fit"
    (ST.truncate_middle_with_marker (crab ^ "abc") 4 "marker" = crab
     && ST.truncate_middle_with_marker (crab ^ "abc") 2 "marker" = "")

(* ---------- utils/string json.rs (2) ---------- *)

let () =
  check "to_ascii_json_string_escapes_non_ascii_strings"
    (let serialized =
       "{\"workspaces\":{\"/tmp/\xe6\x9d\xb1\xe4\xba\xac\":\
        {\"label\":\"Agentlar\xc4\xb1m\",\"emoji\":\"\
        \xf0\x9f\x9a\x80\"}}}"
     in
     let out = ST.to_ascii_json_string serialized in
     out
     = "{\"workspaces\":{\"/tmp/\\u6771\\u4eac\":\
        {\"label\":\"Agentlar\\u0131m\",\"emoji\":\
        \"\\ud83d\\ude80\"}}}"
     && String.for_all (fun c -> Char.code c < 0x80) out);
  check "bounded_json_counts_utf8_output_bytes"
    (ST.to_json_string_bounded "\"\xc3\xa9\"" 4
     = Ok "\"\xc3\xa9\""
     && ST.to_json_string_bounded "\"\xc3\xa9\"" 3
        = Error ("WriteZero", "JSON byte limit exceeded")
     && (match
           ST.to_json_string_bounded
             ("\"" ^ String.make 100_000 'a' ^ "\"")
             (16 * 1024)
         with
         | Error _ -> true
         | Ok _ -> false))

(* ---------- utils/template lib.rs (14) ---------- *)

let () =
  check "render_replaces_placeholders_with_and_without_whitespace"
    (ST.render_template
       "Hello, {{ name }}. You are in {{place}}. \
        {{ name }} is repeated."
       [ ("name", "Codex"); ("place", "codex-rs") ]
     = Ok "Hello, Codex. You are in codex-rs. Codex is repeated.");
  check "parsed_templates_can_be_reused"
    (match ST.template_parse "{{greeting}}, {{ name }}!" with
     | Ok t ->
         ST.template_render t
           [ ("greeting", "Hello"); ("name", "Codex") ]
         = Ok "Hello, Codex!"
         && ST.template_render t
              [ ("greeting", "Hi"); ("name", "builder") ]
            = Ok "Hi, builder!"
     | Error _ -> false);
  check "placeholders_are_sorted_and_unique"
    (match ST.template_parse "{{ b }} {{ a }} {{ b }}" with
     | Ok t -> ST.template_placeholders t = [ "a"; "b" ]
     | Error _ -> false);
  check "render_supports_multiline_templates_and_adjacent_placeholders"
    (ST.render_template
       "Line 1: {{first}}{{second}}\nLine 2: {{ third }}"
       [ ("first", "A"); ("second", "B"); ("third", "C") ]
     = Ok "Line 1: AB\nLine 2: C");
  check "render_supports_literal_delimiter_escapes"
    (ST.render_template
       "literal open: {{{{, literal close: }}}}, value: {{ name }}"
       [ ("name", "Codex") ]
     = Ok "literal open: {{, literal close: }}, value: Codex"
     && ST.render_template "{{{{name}}}}" [] = Ok "{{name}}");
  check "parse_errors_when_placeholder_is_empty"
    (ST.template_parse "Hello, {{   }}."
     = Error (ST.Empty_placeholder 7));
  check "parse_errors_when_placeholder_is_unterminated"
    (ST.template_parse "Hello, {{ name."
     = Error (ST.Unterminated_placeholder 7));
  check "parse_errors_when_placeholder_is_nested"
    (ST.template_parse "Hello, {{ outer {{ inner }} }}."
     = Error (ST.Nested_placeholder 7));
  check "parse_errors_when_closing_delimiter_is_unmatched"
    (ST.template_parse "Hello, }} world."
     = Error (ST.Unmatched_closing_delimiter 7));
  check "render_errors_when_placeholder_is_missing"
    (ST.render_template "Hello, {{ name }}." []
     = Error (ST.Template_render (ST.Missing_value "name"))
     && ST.render_template "{{b}}{{a}}" [ ("z", "1") ]
        = Error (ST.Template_render (ST.Missing_value "a")));
  check "render_errors_when_extra_value_is_provided"
    (ST.render_template "Hello, {{ name }}."
       [ ("name", "Codex"); ("unused", "extra") ]
     = Error (ST.Template_render (ST.Extra_value "unused"))
     && ST.render_template "{{a}}"
          [ ("a", "1"); ("z", "1"); ("m", "1") ]
        = Error (ST.Template_render (ST.Extra_value "m")));
  check "render_errors_when_duplicate_value_is_provided"
    (ST.render_template "Hello, {{ name }}."
       [ ("name", "Codex"); ("name", "other") ]
     = Error (ST.Template_render (ST.Duplicate_value "name"))
     && ST.render_template "{{a}}" [ ("x", "1"); ("x", "2") ]
        = Error (ST.Template_render (ST.Duplicate_value "x")));
  check "render_function_wraps_parse_errors"
    (ST.render_template "Hello, }} world." [ ("name", "Codex") ]
     = Error
         (ST.Template_parse (ST.Unmatched_closing_delimiter 7)));
  check "render_function_wraps_render_errors"
    (ST.render_template "Hello, {{ name }}." [ ("extra", "Codex") ]
     = Error (ST.Template_render (ST.Missing_value "name"))
     && ST.render_template "{{ a}b }}" [ ("a}b", "x") ] = Ok "x")

let registry =
  [ "find_uuids_finds_multiple";
    "find_uuids_ignores_invalid";
    "find_uuids_handles_non_ascii_without_overlap";
    "sanitize_metric_tag_value_trims_and_fills_unspecified";
    "sanitize_metric_tag_value_replaces_invalid_chars";
    "normalize_markdown_hash_location_suffix_converts_single_location";
    "normalize_markdown_hash_location_suffix_converts_ranges";
    "split_string_works";
    "split_string_handles_empty_string";
    "split_string_only_keeps_prefix_when_tail_budget_is_zero";
    "split_string_only_keeps_suffix_when_prefix_budget_is_zero";
    "split_string_handles_overlapping_budgets_without_removal";
    "split_string_respects_utf8_boundaries";
    "truncate_with_token_budget_returns_original_when_under_limit";
    "truncate_with_token_budget_reports_truncation_at_zero_limit";
    "truncate_middle_tokens_handles_utf8_content";
    "truncate_middle_tokens_keeps_partial_characters_out_of_both_ends";
    "truncate_middle_bytes_handles_utf8_content";
    "truncate_middle_with_marker_enforces_the_total_byte_limit";
    "truncate_middle_with_marker_preserves_utf8_boundaries";
    "truncate_middle_with_marker_returns_input_that_fits";
    "truncate_middle_with_marker_keeps_a_prefix_when_the_marker_does_not_fit";
    "to_ascii_json_string_escapes_non_ascii_strings";
    "bounded_json_counts_utf8_output_bytes";
    "render_replaces_placeholders_with_and_without_whitespace";
    "parsed_templates_can_be_reused";
    "placeholders_are_sorted_and_unique";
    "render_supports_multiline_templates_and_adjacent_placeholders";
    "render_supports_literal_delimiter_escapes";
    "parse_errors_when_placeholder_is_empty";
    "parse_errors_when_placeholder_is_unterminated";
    "parse_errors_when_placeholder_is_nested";
    "parse_errors_when_closing_delimiter_is_unmatched";
    "render_errors_when_placeholder_is_missing";
    "render_errors_when_extra_value_is_provided";
    "render_errors_when_duplicate_value_is_provided";
    "render_function_wraps_parse_errors";
    "render_function_wraps_render_errors" ]

let () =
  let failures =
    List.filter
      (fun name -> Hashtbl.find_opt results name <> Some true)
      registry
  in
  Printf.printf
    "%d string/template unit cases registered; %d checks \
     executed, %d failures\n%!"
    (List.length registry) (Hashtbl.length results)
    (List.length failures);
  List.iter
    (fun name -> Printf.printf "REGISTRY FAIL %s\n%!" name)
    failures;
  if failures <> [] then exit 1
