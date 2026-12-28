(* Differential-loop scan registry expansion,
   round 21 (tools side).  Registration only: no
   comparison is executed here (hard rule to
   2026-12-24 07:36 CST).  Extends rounds 17-20
   (174 entries) with the crypto / unicode-nucleo-ansi /
   similar-regex-gix surfaces transcribed this round.
   Each entry is concrete: command or harness call,
   exact input, expected surface byte-for-byte
   post-hard-rule.  Classification per CONTRACT 7.

   ococ reuse (copy-style): Codex_differential_scan
   _body entry type and Codex_differential_scan_diagnostics_policy_body
   detailed_entry + combined count reused unchanged. *)

module Scan = Codex_differential_scan_body
module Scan_diagnostics_policy = Codex_differential_scan_diagnostics_policy_body

let detailed = Scan_diagnostics_policy.detailed

let crypto_text_scan_entries =
  [
    detailed "blake3 empty and abc vectors"
      "blake3 1.8.2 hash"
      "codex_crypto_hash_uuid_body" Scan.Wire_bytes "none-known"
      "harness: blake3::hash(input) vs blake3_hash"
      "empty; abc; 1023/1024/1025-byte inputs"
      "af1349b9... / 6437b3ac... digests; chunk-boundary tree merges identical";
    detailed "blake3 xof long output"
      "blake3 finalize_xof"
      "codex_crypto_hash_uuid_body" Scan.Wire_bytes "none-known"
      "harness: finalize_xof fill 200 bytes"
      "input abc, out len 200"
      "root counter blocks 0..3 concatenated, prefix = 32-byte hash";
    detailed "blake3 keyed hash"
      "blake3 keyed_hash"
      "codex_crypto_hash_uuid_body" Scan.Wire_bytes "key-presence-only"
      "harness: keyed_hash(key, input)"
      "fixed 32-byte test key, inputs empty/abc/2048B"
      "digest equality; wrong key length rejected";
    detailed "blake3 derive key"
      "blake3 derive_key"
      "codex_crypto_hash_uuid_body" Scan.Wire_bytes "none-known"
      "harness: derive_key(context, material)"
      "context string + material bytes"
      "context-key then material flags order identical";
    detailed "blake3 incremental update splits"
      "blake3 Hasher update"
      "codex_crypto_hash_uuid_body" Scan.State_compare "none-known"
      "harness: update in 1/63/64/65/1024-byte splits"
      "5000-byte patterned input"
      "all split schedules finalize to one-shot digest";
    detailed "model facing id derived seed"
      "utils/model-facing-id starting_at"
      "codex_crypto_hash_uuid_body" Scan.State_compare "none-known"
      "harness: Generator::new(seed, salt) fetch_next x20"
      "seed 0/42, salt environment"
      "derived seed + permuted values + padded display identical";
    detailed "model facing id pool boundaries"
      "utils/model-facing-id permute"
      "codex_crypto_hash_uuid_body" Scan.State_compare "none-known"
      "harness: starting_at ordinals 999/1000/999999"
      "seed fixed, salt x"
      "pool index encoding 17+ceil(half/8) truncation; values in pool, permutation bijective per pool";
    detailed "uuid v5 namespace derivation"
      "thread-context-ids request_ids"
      "codex_crypto_hash_uuid_body" Scan.Wire_bytes "namespace-constant-check"
      "harness: request_ids(thread).id_by_content"
      "fixed thread id, kind message, content hello"
      "namespace uuid bytes + suffix id; verify NAMESPACE_OID constant vs round-20 transcription";
    detailed "uuid parse forms and errors"
      "uuid Uuid::parse_str"
      "codex_crypto_hash_uuid_body" Scan.Error_wording "none-known"
      "harness: parse_str each form"
      "hyphenated/simple/braced/urn/upper; bad group/char/length"
      "accepted forms equal bytes; error kinds match";
    detailed "uuid v7 layout"
      "uuid Uuid::now_v7"
      "codex_crypto_hash_uuid_body" Scan.Wire_bytes "clock-random-host"
      "harness: v7 from fixed ms+rand"
      "unix_ms fixed, rand_a/b fixed"
      "48-bit ts, ver 7, variant 10, rand fields placement";
    detailed "build id wired sha256"
      "build-info build_id"
      "codex_crypto_hash_uuid_body" Scan.Render_bytes "none-known"
      "harness: build_id(commit, target)"
      "40-hex commit mixed case, target triple; bad commit"
      "sha256:<hex of git:<lower>:<target>>; None arms";
    detailed "case folding wide table"
      "char::to_lowercase / CaseFolding"
      "codex_unicode_nucleo_ansi_body" Scan.Render_bytes "table-precision"
      "harness: fold each codepoint range sample"
      "sharp-s, ligatures, Greek ypogegrammeni, Cherokee, Deseret, fullwidth"
      "folded sequences identical incl expansions";
    detailed "canonical decomposition strip"
      "unicode normalization Smart"
      "codex_unicode_nucleo_ansi_body" Scan.Render_bytes "table-precision"
      "harness: normalize_smart sample strings"
      "Latin Extended, Greek tonos, Cyrillic, Hangul syllables, ae/oe/thorn"
      "base letters only; Hangul jamo decomposition";
    detailed "grapheme cluster segmentation"
      "unicode-segmentation graphemes"
      "codex_unicode_nucleo_ansi_body" Scan.State_compare "table-precision"
      "harness: graphemes(true) collect"
      "ZWJ family, RI flags x3, keycap, Indic conjunct, Hangul jamo, CRLF, prepend"
      "cluster boundaries identical";
    detailed "nucleo fuzzy dp score"
      "nucleo-matcher 0.3.1 fuzzy"
      "codex_unicode_nucleo_ansi_body" Scan.Score_order "score-table-verify"
      "harness: Pattern fuzzy score+indices"
      "queries fb/foo/bar over path corpus incl camelCase/delimiters"
      "scores and indices identical; ordering identical";
    detailed "nucleo atom kinds score"
      "nucleo-matcher exact/prefix/suffix/equal"
      "codex_unicode_nucleo_ansi_body" Scan.Score_order "score-table-verify"
      "harness: atoms 'x ^x x$ ^x$ !x"
      "path corpus, diacritic needle vs plain"
      "match sets, scores, negative veto identical";
    detailed "nucleo smart normalization"
      "nucleo Normalization::Smart"
      "codex_unicode_nucleo_ansi_body" Scan.Score_order "none-known"
      "harness: fuzzy cafe vs accented paths"
      "plain needle, accented needle, sharp-s path"
      "plain strips, accented preserves; index map to original scalars";
    detailed "ansi sgr span splitting"
      "ansi_to_tui into_text"
      "codex_unicode_nucleo_ansi_body" Scan.Render_bytes "none-known"
      "harness: ansi_escape styled samples"
      "256/RGB fg-bg, bold-dim reset 22, underline color 58, OSC8, CRLF"
      "span text+style sequences identical; adjacent merge";
    detailed "similar myers ops"
      "similar 2.7.0 TextDiff ops"
      "codex_diff_regex_quote_body" Scan.State_compare "none-known"
      "harness: from_lines ops"
      "line corpora: replace blocks, moves, empty, no trailing NL"
      "op tags+ranges identical";
    detailed "similar unified diff context1"
      "apply-patch unified_diff context 1"
      "codex_diff_regex_quote_body" Scan.Render_bytes "none-known"
      "harness: unified_diff().context_radius(1)"
      "multi-hunk edits, len-1/len-0 ranges, missing final NL"
      "hunk headers and body bytes identical incl no-newline marker";
    detailed "similar grouped ops splitting"
      "similar grouped_ops"
      "codex_diff_regex_quote_body" Scan.State_compare "none-known"
      "harness: grouped_ops(3)"
      "edits separated by 5/6/7 equal lines"
      "group split threshold 2*context identical";
    detailed "similar ratio"
      "similar TextDiff ratio"
      "codex_diff_regex_quote_body" Scan.Score_order "none-known"
      "harness: ratio()"
      "empty/identical/half-overlap line sets"
      "f32 ratio within exact rational equality";
    detailed "regex captures lazy greedy"
      "regex crate captures"
      "codex_diff_regex_quote_body" Scan.State_compare "none-known"
      "harness: Regex captures"
      "(.+?) vs (.+) over apply lines, alternation order"
      "leftmost-first capture spans identical";
    detailed "regex classes anchors boundary"
      "regex crate classes"
      "codex_diff_regex_quote_body" Scan.State_compare "none-known"
      "harness: is_match/captures"
      "\\d \\s \\w negated classes, ^$ multiline, \\b index"
      "match spans identical";
    detailed "regex case insensitive fold"
      "regex (?i)"
      "codex_diff_regex_quote_body" Scan.State_compare "fold-table"
      "harness: (?i) patterns"
      "ASCII, accented, sharp-s, Kelvin sign inputs"
      "match/no-match identical";
    detailed "git apply patterns path capture"
      "git-utils apply.rs regex_ci x22"
      "codex_diff_regex_quote_body" Scan.State_compare "none-known"
      "harness: each pattern captures path"
      "upstream test lines per pattern incl quoted paths"
      "path capture or None identical per pattern";
    detailed "gix ansi-c undo"
      "gix quote::ansi_c::undo"
      "codex_diff_regex_quote_body" Scan.Wire_bytes "none-known"
      "harness: undo quoted paths"
      "escapes, octal utf8, unclosed, unknown escape, trailing junk"
      "bytes+consumed or error kind identical";
    detailed "gix ansi-c quote"
      "gix quote::ansi_c::do"
      "codex_diff_regex_quote_body" Scan.Wire_bytes "none-known"
      "harness: quote paths quote_non_ascii on/off"
      "control, quote, backslash, non-ascii paths"
      "quoted bytes or borrowed-None identical";
    detailed "decode git path wired"
      "git-utils operations decode_git_path"
      "codex_diff_regex_quote_body" Scan.State_compare "unquoted-passthrough-check"
      "harness: decode_git_path lines"
      "quoted, unquoted, invalid utf8 octal, partial consume"
      "Some path / None identical";
    detailed "blake3 parent cv stack order"
      "blake3 tree merging"
      "codex_crypto_hash_uuid_body" Scan.Wire_bytes "none-known"
      "harness: hash 3/5/8/9 chunks"
      "chunk-count boundary inputs"
      "CV stack merge order digest identical";
    detailed "uuid v4 bits"
      "uuid Uuid::new_v4"
      "codex_crypto_hash_uuid_body" Scan.Wire_bytes "random-host"
      "harness: v4 from fixed random"
      "16 fixed bytes all-ones"
      "version nibble 4, variant 10, other bits preserved";
    detailed "constant time eq shape"
      "subtle ConstantTimeEq"
      "codex_crypto_hash_uuid_body" Scan.State_compare "none-known"
      "harness: ct_eq samples"
      "equal, differ first/last, length mismatch"
      "boolean results identical";
    detailed "nucleo bonus char classes"
      "nucleo-matcher bonus table"
      "codex_unicode_nucleo_ansi_body" Scan.Score_order "score-table-verify"
      "harness: single-char fuzzy at boundaries"
      "after space/delimiter/non-word, camel, letter-digit transitions"
      "bonus values per class identical";
    detailed "grapheme indic gb9c"
      "unicode-segmentation GB9c"
      "codex_unicode_nucleo_ansi_body" Scan.State_compare "table-precision"
      "harness: graphemes Indic samples"
      "consonant+virama+consonant, with ZWJ/extend between"
      "no break inside conjunct";
    detailed "ansi underline styles colon"
      "ansi_to_tui SGR 4:n 58:2"
      "codex_unicode_nucleo_ansi_body" Scan.Render_bytes "underline-style-collapse"
      "harness: ansi_escape colon SGR"
      "4:3 curly, 58:2::r:g:b, 59 reset"
      "span styles; underline style detail registered";
    detailed "similar words chars split"
      "similar from_words/from_chars"
      "codex_diff_regex_quote_body" Scan.State_compare "none-known"
      "harness: split + ops"
      "words with trailing space runs, unicode chars"
      "token boundaries identical";
    detailed "regex repeat bounds"
      "regex {m,n} lazy"
      "codex_diff_regex_quote_body" Scan.State_compare "none-known"
      "harness: captures a{2,4}? etc"
      "rejects counts, dot bounds"
      "capture spans identical";
    detailed "regex group name forms"
      "regex (?P<n>) (?<n>)"
      "codex_diff_regex_quote_body" Scan.State_compare "none-known"
      "harness: captures name lookup"
      "both name syntaxes, duplicate names"
      "name->span identical; duplicate handling registered";
    detailed "model id wrap exhaustion"
      "model-facing-id fetch_next wrap"
      "codex_crypto_hash_uuid_body" Scan.State_compare "none-known"
      "harness: starting_at u64::MAX ordinal"
      "seed fixed salt x"
      "value in final pool; next ordinal wraps 0 with error log";
    detailed "file search ranking with dp scores"
      "file-search snapshot ranking"
      "codex_unicode_nucleo_ansi_body" Scan.Score_order "score-table-verify"
      "harness: rank_names corpus"
      "basename exact, folder exact, fuzzy paths"
      "3x/2x/1x name-bonus order with DP scores identical";
  ]

let crypto_text_scan_entry_count = List.length crypto_text_scan_entries

let crypto_text_scan_method_counts =
  let count method_ =
    List.length
      (List.filter
         (fun e -> e.Scan_diagnostics_policy.base.Scan.method_ = method_)
         crypto_text_scan_entries)
  in
  [ (Scan.Tool_round_bytes, count Scan.Tool_round_bytes);
    (Scan.State_compare, count Scan.State_compare);
    (Scan.Golden_snapshot, count Scan.Golden_snapshot);
    (Scan.Wire_bytes, count Scan.Wire_bytes);
    (Scan.Render_bytes, count Scan.Render_bytes);
    (Scan.Score_order, count Scan.Score_order);
    (Scan.Error_wording, count Scan.Error_wording) ]

let combined_scan_entry_count =
  Scan_diagnostics_policy.combined_scan_entry_count + crypto_text_scan_entry_count

let crypto_text_scan_surfaces_unique =
  let names =
    List.map (fun e -> e.Scan_diagnostics_policy.base.Scan.surface) crypto_text_scan_entries
  in
  List.length names
  = List.length (List.sort_uniq String.compare names)

let crypto_text_scan_all_detailed =
  List.for_all
    (fun e ->
      e.Scan_diagnostics_policy.command <> "" && e.Scan_diagnostics_policy.input <> ""
      && e.Scan_diagnostics_policy.expected <> "")
    crypto_text_scan_entries
