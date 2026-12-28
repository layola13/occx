(* Unit-test surface, tui support round F pins
   (protocol line supporting tui, 2026-12-27).
   Semantic 1:1 pins for the net-new top-level text
   cluster: wrapping 37 + mention_codec 21 +
   table_detect 18 + text_formatting 18 = 94 mapped,
   form not copied; assertions not weakened.  Dual
   caliber: A+B semantic pins 94 and D snapshot entries
   0 reported separately, never mixed; no snapshot
   entries in this cluster.  Fail-open first: malformed
   mention links rejected, saved links in code stay
   literal, @-tokens never steal a later tool binding,
   invalid URL ports rejected, borrowed slices from
   another allocation rejected, mismatched/nested fence
   markers never close a fence, invalid JSON -> None.
   Mention and table pins call the already-transcribed
   upstream test bodies by name; wrapping pins run over
   Codex_wrapping_url_surface plus
   Codex_top_level_text_state for slice identity and
   custom split points; text formatting pins run over
   Codex_precision_table_text. *)

module W = Codex_wrapping_url_surface
module S = Codex_top_level_text_state
module M = Codex_mention_history_codec
module T = Codex_markdown_table_fence_checks
module P = Codex_precision_table_text

let line spans : W.line =
  { W.spans =
      List.map (fun (text, style) -> { W.text; W.style }) spans;
    W.line_style = "" }

let text_line text = W.line_of_text text

let texts lines = List.map W.line_text lines

let span_pairs lines =
  List.map
    (fun (l : W.line) ->
      List.map (fun (s : W.span) -> (s.W.text, s.W.style)) l.W.spans)
    lines

let opts width = W.options_new width

let mention_pin name =
  match List.assoc_opt name M.upstream_tests with
  | Some f -> f ()
  | None -> false

let table_pin name =
  match List.assoc_opt name T.upstream_tests with
  | Some f -> f ()
  | None -> false

let rebuilt text ranges =
  let buf = Buffer.create (String.length text) in
  let cursor = ref 0 in
  List.iter
    (fun (start, stop) ->
      let start = max start !cursor |> min (String.length text) in
      let stop = min stop (String.length text) in
      if start < stop then
        Buffer.add_string buf (String.sub text start (stop - start));
      cursor := max !cursor stop)
    ranges;
  Buffer.contents buf

let all_pins =
  [
    (* ---- wrapping.rs remaining 37 ---- *)
    ( "narrow wrap ranges preserve compound graphemes",
      S.wrap_ranges_trim
        "\xf0\x9f\x91\xa9\xe2\x80\x8d\xf0\x9f\x92\xbbe\xcc\x81x"
        (opts 2)
      = [ (0, 11); (11, 15) ]
      && List.for_all
           (fun text ->
             S.wrap_ranges_trim text (opts 2)
             = [ (0, String.length text) ])
           [ "\xcc\x81\xcc\x82"; " \xcc\x81\xcc\x82" ]
      && S.wrap_ranges "\xcc\x81\xcc\x82" (opts 2) W.Narrow
         = [ (0, 5) ] );
    ( "simple styled wrap preserves styles",
      let out =
        W.word_wrap_line
          (line [ ("hello ", "red"); ("world", "") ])
          (opts 6)
      in
      texts out = [ "hello"; "world" ]
      && span_pairs out
         = [ [ ("hello", "red") ]; [ ("world", "") ] ] );
    ( "empty initial indent subsequent spaces",
      let o =
        W.with_subsequent_indent
          (W.with_initial_indent (opts 8) (text_line ""))
          (text_line "    ")
      in
      let out = W.word_wrap_line (text_line "hello world foobar") o in
      match texts out with
      | first :: rest ->
          String.length first >= 5
          && String.sub first 0 5 = "hello"
          && List.for_all
               (fun l ->
                 String.length l >= 4 && String.sub l 0 4 = "    ")
               rest
      | [] -> false );
    ( "styled split within span preserves style",
      let out =
        W.word_wrap_line (line [ ("abcd", "red") ]) (opts 2)
      in
      span_pairs out
      = [ [ ("ab", "red") ]; [ ("cd", "red") ] ] );
    ( "wrap lines applies initial indent only once",
      let o =
        W.with_subsequent_indent
          (W.with_initial_indent (opts 8) (text_line "- "))
          (text_line "  ")
      in
      let rendered =
        texts
          (W.word_wrap_lines
             [ W.Borrowed (text_line "hello world");
               W.Borrowed (text_line "foo bar baz") ]
             o)
      in
      match rendered with
      | first :: rest ->
          String.sub first 0 2 = "- "
          && List.for_all (fun l -> String.sub l 0 2 = "  ") rest
      | [] -> false );
    ( "wrap lines without indents is concat of single wraps",
      texts
        (W.word_wrap_lines
           [ W.Borrowed (text_line "hello");
             W.Borrowed (text_line "world!") ]
           (opts 10))
      = [ "hello"; "world!" ] );
    ( "wrap lines accepts borrowed iterators",
      texts
        (W.word_wrap_lines
           [ W.Borrowed (text_line "hello world");
             W.Borrowed (text_line "foo bar baz") ]
           (opts 10))
      = [ "hello"; "world"; "foo bar"; "baz" ] );
    ( "wrap lines accepts str slices",
      texts
        (W.word_wrap_lines
           [ W.into_line_input_of_string "hello world";
             W.into_line_input_of_string "goodnight moon" ]
           (opts 12))
      = [ "hello world"; "goodnight"; "moon" ] );
    ( "line height counts double width emoji",
      let e = "\xf0\x9f\x98\x80" in
      let l = text_line (e ^ e ^ e) in
      List.length (W.word_wrap_line l (opts 4)) = 2
      && List.length (W.word_wrap_line l (opts 2)) = 3
      && List.length (W.word_wrap_line l (opts 6)) = 1 );
    ( "word wrap does not split words simple english",
      let sample =
        "Years passed, and Willowmere thrived in peace and \
         friendship. Mira\xe2\x80\x99s herb garden flourished \
         with both ordinary and enchanted plants, and travelers \
         spoke of the kindness of the woman who tended them."
      in
      String.concat "\n"
        (texts
           (W.word_wrap_lines
              [ W.Borrowed (text_line sample) ] (opts 40)))
      = "Years passed, and Willowmere thrived in\n\
         peace and friendship. Mira\xe2\x80\x99s herb garden\n\
         flourished with both ordinary and\n\
         enchanted plants, and travelers spoke of\n\
         the kindness of the woman who tended\n\
         them." );
    ( "ascii space separator with no hyphenation keeps url intact",
      let url =
        "http://example.com/long-url-with-dashes-wider-than-terminal-window/blah-blah-blah-text/more-gibberish-text"
      in
      let o =
        W.with_break_words
          (W.word_splitter
             (W.word_separator (opts 24) W.Ascii_space)
             W.No_hyphenation)
          false
      in
      texts (W.word_wrap_line (text_line url) o) = [ url ] );
    ( "text contains url like matches expected tokens",
      List.for_all W.text_contains_url_like
        [ "https://example.com/a/b"; "ftp://host/path";
          "www.example.com/path?x=1"; "example.test/path#frag";
          "localhost:3000/api"; "127.0.0.1:8080/health";
          "(https://example.com/wrapped-in-parens)" ] );
    ( "text contains url like rejects non urls",
      List.for_all
        (fun t -> not (W.text_contains_url_like t))
        [ "src/main.rs"; "foo/bar"; "key:value";
          "just-some-text-with-dashes"; "hello.world" ] );
    ( "line contains url like checks across spans",
      W.line_contains_url_like
        (line
           [ ("see ", "");
             ("https://example.com/a/very/long/path", "cyan");
             (" for details", "") ]) );
    ( "line has mixed url and non url tokens detects prose plus url",
      W.line_has_mixed_url_and_non_url_tokens
        (text_line "see https://example.com/path for details") );
    ( "line has mixed url and non url tokens ignores pipe prefix",
      not
        (W.line_has_mixed_url_and_non_url_tokens
           (line
              [ ("  \xe2\x94\x82 ", "");
                ("https://example.com/path", "") ])) );
    ( "line has mixed url and non url tokens ignores ordered list marker",
      not
        (W.line_has_mixed_url_and_non_url_tokens
           (text_line "1. https://example.com/path")) );
    ( "text contains url like accepts custom scheme with separator",
      W.text_contains_url_like "myapp://open/some/path" );
    ( "text contains url like rejects invalid ports",
      not (W.text_contains_url_like "localhost:99999/path")
      && not (W.text_contains_url_like "example.com:abc/path") );
    ( "adaptive wrap line keeps long url like token intact",
      let url =
        "example.test/a-very-long-path-with-many-segments-and-query?x=1&y=2"
      in
      texts (W.adaptive_wrap_line (text_line url) (opts 20))
      = [ url ] );
    ( "adaptive wrap line preserves default behavior for non url tokens",
      List.length
        (W.adaptive_wrap_line
           (text_line "a_very_long_token_without_spaces_to_force_wrapping")
           (opts 20))
      > 1 );
    ( "adaptive wrap line mixed line keeps regular words intact",
      texts
        (S.adaptive_wrap_line
           (text_line
              "see https://example.com/path and keep strikethrough \
               intact while wrapping prose")
           (opts 36))
      = [ "see https://example.com/path and";
          "keep strikethrough intact while"; "wrapping prose" ] );
    ( "adaptive wrap line keeps url split across styled spans intact",
      span_pairs
        (S.adaptive_wrap_line
           (line
              [ ("see ", "red"); ("https://exa", "cyan");
                ("mple.com/path", "magenta"); (" now", "green") ])
           (opts 10))
      = [ [ ("see", "red") ];
          [ ("https://exa", "cyan"); ("mple.com/path", "magenta") ];
          [ ("now", "green") ] ] );
    ( "adaptive wrap line mixed line wraps long non url token",
      let long = "a_very_long_token_without_spaces_to_force_wrapping" in
      let out =
        texts
          (S.adaptive_wrap_line
             (text_line ("see https://ex.com " ^ long))
             (opts 24))
      in
      List.exists
        (fun l ->
          let n = String.length "https://ex.com" in
          let rec go i =
            i + n <= String.length l
            && (String.sub l i n = "https://ex.com" || go (i + 1))
          in
          go 0)
        out
      && not (List.exists (fun l -> l = long) out)
      && not
           (List.exists
              (fun l ->
                String.length l >= String.length long
                && (let n = String.length long in
                    let rec go i =
                      i + n <= String.length l
                      && (String.sub l i n = long || go (i + 1))
                    in
                    go 0))
              out) );
    ( "adaptive wrap line mixed line counts leading spaces before first word",
      let o =
        W.with_subsequent_indent (opts 10) (text_line "      ")
      in
      match
        texts
          (S.adaptive_wrap_line
             (text_line "      abcdefgh https://x.co") o)
      with
      | a :: b :: _ -> a = "      abcd" && b = "      efgh"
      | _ -> false );
    ( "adaptive wrap line mixed line resplits long token for continuation width",
      let o =
        W.with_subsequent_indent (opts 10) (text_line "    ")
      in
      match
        texts
          (S.adaptive_wrap_line
             (text_line "abcdefghijklmnopqrst https://x.co") o)
      with
      | a :: b :: c :: _ ->
          a = "abcdefghij" && b = "    klmnop" && c = "    qrst"
      | _ -> false );
    ( "adaptive wrap line mixed url counts halfwidth sound marks",
      texts
        (S.adaptive_wrap_line
           (text_line
              "\xef\xbd\xb6\xef\xbe\x9e\xef\xbe\x8a\xef\xbe\x9ftail \
               https://x.co")
           (opts 4))
      = [ "\xef\xbd\xb6\xef\xbe\x9e\xef\xbe\x8a\xef\xbe\x9f";
          "tail"; "https://x.co" ] );
    ( "adaptive wrap line mixed url makes progress for an indivisible grapheme",
      texts
        (S.adaptive_wrap_line
           (text_line "\xef\xbd\xb6\xef\xbe\x9e https://x.co")
           (opts 1))
      = [ "\xef\xbd\xb6\xef\xbe\x9e"; "https://x.co" ] );
    ( "map owned wrapped line to range recovers on non prefix mismatch",
      W.map_owned_wrapped_line_to_range "hello world" 0 "helloX" ""
      = (0, 5) );
    ( "borrowed slice range rejects slices outside source text",
      let text = "test message" in
      S.borrowed_slice_range ~source_id:1 text
        (S.external_slice "test")
      = None
      && S.borrowed_slice_range ~source_id:1 text
           (S.borrow_slice ~source_id:1 text 0 4)
         = Some (0, 4)
      && W.map_owned_wrapped_line_to_range text 0 "test" ""
         = (0, 4) );
    ( "map owned wrapped line to range indent coincides with source",
      W.map_owned_wrapped_line_to_range
        "- item one and some more words" 0 "- - item one" "- "
      = (0, 10) );
    ( "wrap ranges indent prefix coincides with source char",
      let text = "- first item is long enough to wrap around" in
      let o =
        W.with_subsequent_indent
          (W.with_initial_indent (opts 16) (text_line "- "))
          (text_line "- ")
      in
      let ranges = S.wrap_ranges text o W.Narrow in
      ranges <> [] && rebuilt text ranges = text );
    ( "wrap ranges count halfwidth sound marks without changing byte offsets",
      let ka = "\xef\xbd\xb6" in
      let dakuten = "\xef\xbe\x9e" in
      let handakuten = "\xef\xbe\x9f" in
      let kai = "\xe7\x95\x8c" in
      let cases =
        [ ("ab" ^ ka ^ dakuten ^ "c", 4,
           [ "ab" ^ ka ^ dakuten; "c" ]);
          ("ab" ^ ka ^ dakuten ^ "c", 3,
           [ "ab"; ka ^ dakuten ^ "c" ]);
          (dakuten ^ "ab", 2, [ dakuten ^ "a"; "b" ]);
          ("a " ^ dakuten ^ "b", 2, [ "a"; dakuten ^ "b" ]);
          ("a " ^ handakuten ^ "b", 2, [ "a"; handakuten ^ "b" ]);
          (ka ^ dakuten ^ dakuten ^ "x", 3,
           [ ka ^ dakuten ^ dakuten; "x" ]);
          (kai ^ dakuten ^ "x", 3, [ kai ^ dakuten; "x" ]);
          (ka ^ dakuten ^ dakuten ^ "ab", 2,
           [ ka ^ dakuten ^ dakuten; "ab" ]);
          (kai ^ dakuten ^ "ab", 2, [ kai ^ dakuten; "ab" ]);
          ("ab" ^ ka ^ dakuten ^ dakuten ^ "cd", 2,
           [ "ab"; ka ^ dakuten ^ dakuten; "cd" ]);
          ("ab" ^ kai ^ dakuten ^ "cd", 2,
           [ "ab"; kai ^ dakuten; "cd" ]) ]
      in
      List.for_all
        (fun (text, width, expected) ->
          List.map
            (fun (a, b) -> String.sub text a (b - a))
            (S.wrap_ranges_trim text (opts width))
          = expected)
        cases
      && List.for_all
           (fun (text, emoji, mark) ->
             List.for_all
               (fun o ->
                 List.map
                   (fun (a, b) -> String.sub text a (b - a))
                   (S.wrap_ranges_trim text o)
                 = [ "a"; emoji; mark ])
               [ opts 2;
                 W.word_separator (opts 2) W.Ascii_space ])
           [ ( "a\xf0\x9f\x91\xa8\xe2\x80\x8d\xf0\x9f\x91\xa9 "
               ^ dakuten,
               "\xf0\x9f\x91\xa8\xe2\x80\x8d\xf0\x9f\x91\xa9",
               dakuten );
             ( "a\xf0\x9f\x91\x8d\xf0\x9f\x8f\xbb " ^ handakuten,
               "\xf0\x9f\x91\x8d\xf0\x9f\x8f\xbb", handakuten ) ]
      && List.for_all
           (fun grapheme ->
             List.for_all
               (fun width ->
                 S.wrap_ranges grapheme (opts width) W.Narrow
                 = [ (0, String.length grapheme + 1) ])
               [ 1; 2 ])
           [ ka ^ dakuten ^ dakuten; kai ^ dakuten ] );
    ( "wrap ranges preserve crlf source boundaries without splitting graphemes",
      List.for_all
        (fun prefix ->
          let text = prefix ^ "\r\nnext" in
          List.for_all
            (fun separator ->
              List.for_all
                (fun line_ending ->
                  let o =
                    { (W.word_separator (opts 4) separator) with
                      W.line_ending }
                  in
                  let first_end =
                    String.length prefix
                    + if line_ending = "\n" then 1 else 0
                  in
                  let second_start = String.length prefix + 2 in
                  let ranges = S.wrap_ranges text o W.Narrow in
                  ranges
                  = [ (0, first_end + 1);
                      (second_start, String.length text + 1) ]
                  && List.for_all
                       (fun (a, b) ->
                         a >= 0 && b - 1 <= String.length text
                         && a <= b - 1)
                       ranges
                  && S.wrap_ranges_trim text o
                     = [ (0, first_end);
                         (second_start, String.length text) ])
                [ "\n"; "\r\n" ])
            [ W.Unicode_break_properties; W.Ascii_space ])
        [ "\xef\xbd\xb6\xef\xbe\x9e"; "\xef\xbe\x8a\xef\xbe\x9f" ] );
    ( "map owned wrapped line to range repro overconsumes repeated prefix patterns",
      let text = "- - foo" in
      let o =
        W.with_break_words
          (W.word_separator
             (W.with_subsequent_indent
                (W.with_initial_indent (opts 3) (text_line "- "))
                (text_line "- "))
             W.Ascii_space)
          false
      in
      match texts (W.word_wrap_line (text_line text) o) with
      | [] -> false
      | first :: _ ->
          let mapped =
            W.map_owned_wrapped_line_to_range text 0 first "- "
          in
          let expected_len =
            if
              String.length first >= 2
              && String.sub first 0 2 = "- "
            then String.length first - 2
            else String.length first
          in
          snd mapped - fst mapped <= expected_len );
    ( "wrap ranges recovers with non space indents",
      let text = "The quick brown fox jumps over the lazy dog" in
      let o =
        W.with_subsequent_indent
          (W.with_initial_indent (opts 12) (text_line "* "))
          (text_line "  ")
      in
      let ranges = S.wrap_ranges text o W.Narrow in
      ranges <> [] && rebuilt text ranges = text );
    ( "wrap ranges trim handles owned lines with penalty char",
      let text = "a_very_long_token_without_spaces" in
      let split_every_char word =
        List.init (String.length word - 1) (fun i -> i + 1)
      in
      let ranges =
        S.wrap_ranges_trim_custom_splitter text 8 split_every_char
      in
      String.concat ""
        (List.map (fun (a, b) -> String.sub text a (b - a)) ranges)
      = text
      && List.length ranges > 1 );
    (* ---- mention_codec.rs 21 ---- *)
    ( "parse linked mentions preserves byte offsets and trims paths",
      mention_pin
        "parse_linked_mentions_preserves_byte_offsets_and_trims_paths" );
    ( "parse linked mentions rejects malformed links",
      mention_pin "parse_linked_mentions_rejects_malformed_links" );
    ( "decode history mentions restores visible tokens",
      mention_pin "decode_history_mentions_restores_visible_tokens" );
    ( "decode history mentions restores plugin links with at sigil",
      mention_pin
        "decode_history_mentions_restores_plugin_links_with_at_sigil" );
    ( "decode history mentions without at mentions uses legacy plugin fallback",
      mention_pin
        "decode_history_mentions_without_at_mentions_uses_legacy_plugin_fallback" );
    ( "cloud history keeps selected range next to text",
      mention_pin "cloud_history_keeps_selected_range_next_to_text" );
    ( "recalled question links stay literal and do not take the answers binding",
      mention_pin
        "recalled_question_links_stay_literal_and_do_not_take_the_answers_binding" );
    ( "saved account links in code remain literal",
      mention_pin "saved_account_links_in_code_remain_literal" );
    ( "plugin labels matching environment variables survive saved history",
      mention_pin
        "plugin_labels_matching_environment_variables_survive_saved_history" );
    ( "decode history mentions without at mentions ignores at non plugin paths",
      mention_pin
        "decode_history_mentions_without_at_mentions_ignores_at_non_plugin_paths" );
    ( "decode history mentions restores at sigil for tool paths",
      mention_pin
        "decode_history_mentions_restores_at_sigil_for_tool_paths" );
    ( "encode history mentions links bound mentions in order",
      mention_pin
        "encode_history_mentions_links_bound_mentions_in_order" );
    ( "encode history mentions links dollar mentions after punctuation",
      mention_pin
        "encode_history_mentions_links_dollar_mentions_after_punctuation" );
    ( "encode history mentions links dollar mentions with path like suffixes",
      mention_pin
        "encode_history_mentions_links_dollar_mentions_with_path_like_suffixes" );
    ( "encode history mentions preserves at sigils",
      mention_pin "encode_history_mentions_preserves_at_sigils" );
    ( "encode history mentions links both sigils for same name",
      mention_pin
        "encode_history_mentions_links_both_sigils_for_same_name" );
    ( "encode history mentions does not let at token steal later tool binding",
      mention_pin
        "encode_history_mentions_does_not_let_at_token_steal_later_tool_binding" );
    ( "encode history mentions links at mentions after unicode whitespace",
      mention_pin
        "encode_history_mentions_links_at_mentions_after_unicode_whitespace" );
    ( "encode history mentions links sentence ending at mentions",
      mention_pin
        "encode_history_mentions_links_sentence_ending_at_mentions" );
    ( "encode history mentions links parenthesized at mentions",
      mention_pin
        "encode_history_mentions_links_parenthesized_at_mentions" );
    ( "encode history mentions skips embedded at substrings",
      mention_pin "encode_history_mentions_skips_embedded_at_substrings" );
    (* ---- table_detect.rs remaining 18 ---- *)
    ( "parse table segments without pipe returns none",
      table_pin "parse_table_segments_without_pipe_returns_none" );
    ( "parse table segments empty returns none",
      table_pin "parse_table_segments_empty_returns_none" );
    ( "fence tracker outside by default",
      table_pin "fence_tracker_outside_by_default" );
    ( "fence tracker opens and closes backtick fence",
      table_pin "fence_tracker_opens_and_closes_backtick_fence" );
    ( "fence tracker opens and closes tilde fence",
      table_pin "fence_tracker_opens_and_closes_tilde_fence" );
    ( "fence tracker markdown fence",
      table_pin "fence_tracker_markdown_fence" );
    ( "fence tracker markdown case insensitive",
      table_pin "fence_tracker_markdown_case_insensitive" );
    ( "fence tracker nested shorter marker does not close",
      table_pin "fence_tracker_nested_shorter_marker_does_not_close" );
    ( "fence tracker mismatched char does not close",
      table_pin "fence_tracker_mismatched_char_does_not_close" );
    ( "fence tracker indented 4 spaces ignored",
      table_pin "fence_tracker_indented_4_spaces_ignored" );
    ( "fence tracker blockquote prefix stripped",
      table_pin "fence_tracker_blockquote_prefix_stripped" );
    ( "fence tracker close with trailing content does not close",
      table_pin
        "fence_tracker_close_with_trailing_content_does_not_close" );
    ( "parse fence marker backtick",
      table_pin "parse_fence_marker_backtick" );
    ( "parse fence marker tilde", table_pin "parse_fence_marker_tilde" );
    ( "parse fence marker too short",
      table_pin "parse_fence_marker_too_short" );
    ( "parse fence marker not fence",
      table_pin "parse_fence_marker_not_fence" );
    ( "is markdown fence info basic",
      table_pin "is_markdown_fence_info_basic" );
    ( "strip blockquote prefix basic",
      table_pin "strip_blockquote_prefix_basic" );
    (* ---- text_formatting.rs 18 ---- *)
    ( "truncate text respects the grapheme limit and leaves room for ellipsis",
      List.for_all
        (fun (text, limit, expected) ->
          P.truncate_text text limit = expected)
        [ ("", 5, ""); ("Hello", 0, ""); ("Hello", 1, "H");
          ("Hello", 2, "He"); ("Hello", 3, "...");
          ("Hello", 5, "Hello"); ("Hi", 10, "Hi");
          ("Hello, world!", 8, "Hello...") ] );
    ( "test truncate emoji",
      let text =
        "\xf0\x9f\x91\x8b\xf0\x9f\x8c\x8d\xf0\x9f\x9a\x80\
         \xe2\x9c\xa8\xf0\x9f\x92\xab"
      in
      P.truncate_text text 3 = "..."
      && P.truncate_text text 4 = "\xf0\x9f\x91\x8b..." );
    ( "test truncate unicode combining characters",
      let text = "\xc3\xa9\xcc\x81\xc3\xb1\xcc\x83" in
      P.truncate_text text 2 = text );
    ( "test truncate very long text",
      let truncated = P.truncate_text (String.make 1000 'a') 10 in
      truncated = "aaaaaaa..." && String.length truncated = 10 );
    ( "test format json compact simple object",
      P.format_json_compact "{ \"name\": \"John\", \"age\": 30 }"
      = Some "{\"name\": \"John\", \"age\": 30}" );
    ( "test format json compact nested object",
      P.format_json_compact
        "{ \"user\": { \"name\": \"John\", \"details\": \
         { \"age\": 30, \"city\": \"NYC\" } } }"
      = Some
          "{\"user\": {\"name\": \"John\", \"details\": \
           {\"age\": 30, \"city\": \"NYC\"}}}" );
    ( "test center truncate doesnt truncate short path",
      P.center_truncate_path "/Users/codex/Public" 40
      = "/Users/codex/Public" );
    ( "test center truncate truncates long path",
      P.center_truncate_path "~/hello/the/fox/is/very/fast" 24
      = "~/hello/the/\xe2\x80\xa6/very/fast" );
    ( "test center truncate truncates long windows path",
      P.center_truncate_path
        "C:/Users/codex/Projects/super/long/windows/path/file.txt" 36
      = "C:/Users/codex/\xe2\x80\xa6/path/file.txt" );
    ( "test center truncate handles long segment",
      P.center_truncate_path "~/supercalifragilisticexpialidocious" 18
      = "~/\xe2\x80\xa6cexpialidocious" );
    ( "test format json compact array",
      P.format_json_compact "[ 1, 2, { \"key\": \"value\" }, \"string\" ]"
      = Some "[1, 2, {\"key\": \"value\"}, \"string\"]" );
    ( "test format json compact already compact",
      P.format_json_compact "{\"compact\":true}"
      = Some "{\"compact\": true}" );
    ( "test format json compact with whitespace",
      P.format_json_compact
        "\n        {\n            \"name\": \"John\",\n            \
         \"hobbies\": [\n                \"reading\",\n                \
         \"coding\"\n            ]\n        }\n        "
      = Some "{\"name\": \"John\", \"hobbies\": [\"reading\", \"coding\"]}" );
    ( "test format json compact invalid json",
      P.format_json_compact "{\"invalid\": json syntax}" = None );
    ( "test format json compact empty object",
      P.format_json_compact "{}" = Some "{}" );
    ( "test format json compact empty array",
      P.format_json_compact "[]" = Some "[]" );
    ( "test format json compact primitive values",
      P.format_json_compact "42" = Some "42"
      && P.format_json_compact "true" = Some "true"
      && P.format_json_compact "false" = Some "false"
      && P.format_json_compact "null" = Some "null"
      && P.format_json_compact "\"string\"" = Some "\"string\"" );
    ( "test proper join",
      P.proper_join [] = ""
      && P.proper_join [ "apple" ] = "apple"
      && P.proper_join [ "apple"; "banana" ] = "apple and banana"
      && P.proper_join [ "apple"; "banana"; "cherry" ]
         = "apple, banana and cherry"
      && P.proper_join [ "apple"; "banana"; "cherry"; "date" ]
         = "apple, banana, cherry and date" );
  ]
