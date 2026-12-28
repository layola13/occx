(* Completeness deepening round 62 (2026-12-26):
   utils/string execution本体, semantic 1:1 at 52baeae.
   Earlier rounds transcribed Codex_string_truncation as
   shaping; this module executes the crate the way callers
   drive it: char-boundary prefix takes, metric-tag
   sanitization, UUID scanning, markdown location suffixes,
   token/char/marker middle truncation with odd budgets and
   multibyte edges, and the serde_json::Value byte-count /
   ASCII / bounded serializers (serializer field order,
   i64/u64/f64 number storage).  Overlap
   registered only: shaping from Codex_string_truncation and
   Codex_json; nothing replaced.  DEMO web_search/default
   tool supply and the permissions bridge are untouched.
   ococ overlap unchanged. *)

module T = Codex_string_truncation
module J = Codex_json

let registry =
  [
    "floor char boundary inside two byte";
    "ceil char boundary inside two byte";
    "floor char boundary beyond length";
    "ceil char boundary negative index";
    "is char boundary continuation byte";
    "take bytes inside emoji budget";
    "take bytes zero and negative budget";
    "take bytes beyond length whole";
    "sanitize allowed punctuation kept";
    "sanitize space and bang replaced trimmed";
    "sanitize unicode one underscore per char";
    "sanitize empty unspecified";
    "sanitize punctuation only unspecified";
    "sanitize inner underscores kept";
    "sanitize 256 cap";
    "sanitize digits only kept";
    "sanitize tab newline replaced";
    "find uuids multiple";
    "find uuids invalid none";
    "find uuids non ascii prefix trailing hex";
    "find uuids uppercase";
    "find uuids adjacent pair";
    "find uuids leftmost after extra hex";
    "find uuids empty and short";
    "markdown single location";
    "markdown range location";
    "markdown missing hash none";
    "markdown missing l none";
    "markdown bare l colon";
    "markdown empty line with column";
    "markdown bad range end none";
    "markdown extra dash kept in end";
    "markdown extra column marker kept";
    "approx token count table";
    "approx bytes for tokens saturating";
    "approx tokens from byte count";
    "approx negative budgets clamp zero";
    "plan token truncation fits none";
    "plan token truncation exact fit none";
    "plan token truncation zero budget";
    "plan token truncation odd split";
    "plan token truncation multibyte edges";
    "text truncation apply assembles";
    "truncate middle chars fits";
    "truncate middle chars hello world";
    "truncate middle chars zero budget";
    "truncate middle chars multibyte removed count";
    "truncate middle chars negative budget";
    "truncate with marker fits";
    "truncate with marker longer than budget prefix";
    "truncate with marker exactly budget";
    "truncate with marker total length sweep";
    "truncate with marker multibyte suffix";
    "token budget fits none";
    "token budget truncates total reported";
    "token budget zero";
    "serialized json bytes unicode";
    "serialized json field order preserved";
    "serialized json nested field order";
    "serialized json float respelled";
    "serialized json negative zero integer";
    "serialized json u64 max verbatim";
    "serialized json beyond u64 float";
    "ascii json escapes and surrogate pair";
    "ascii json key escaped order kept";
    "bounded json exact fit";
    "bounded json exceeds and negative";
  ]

let registry_count = List.length registry

let ellipsis = "\xe2\x80\xa6"
let e_acute = "\xc3\xa9"
let crab = "\xf0\x9f\xa6\x80"

let production_agrees () =
  registry_count = 67
  && T.floor_char_boundary ("a" ^ e_acute ^ "b") 2 = 1
  && T.ceil_char_boundary ("a" ^ e_acute ^ "b") 2 = 3
  && T.floor_char_boundary "abc" 99 = 3
  && T.ceil_char_boundary "abc" (-5) = 0
  && not (T.is_char_boundary e_acute 1)
  && T.is_char_boundary e_acute 0 && T.is_char_boundary e_acute 2
  && T.take_bytes_at_char_boundary (crab ^ "abc") 3 = ""
  && T.take_bytes_at_char_boundary (crab ^ "abc") 4 = crab
  && T.take_bytes_at_char_boundary "abc" 0 = ""
  && T.take_bytes_at_char_boundary "abc" (-1) = ""
  && T.take_bytes_at_char_boundary "abc" 99 = "abc"
  && T.sanitize_metric_tag_value "a.b_c-d/e9" = "a.b_c-d/e9"
  && T.sanitize_metric_tag_value "bad value!" = "bad_value"
  && T.sanitize_metric_tag_value ("a" ^ e_acute ^ crab ^ "b") = "a__b"
  && T.sanitize_metric_tag_value "" = "unspecified"
  && T.sanitize_metric_tag_value "///" = "unspecified"
  && T.sanitize_metric_tag_value "..." = "unspecified"
  && T.sanitize_metric_tag_value "__a__b__" = "a__b"
  && T.sanitize_metric_tag_value (String.make 300 'a')
     = String.make 256 'a'
  && T.sanitize_metric_tag_value "0123" = "0123"
  && T.sanitize_metric_tag_value "a\tb\nc" = "a_b_c"
  && T.find_uuids
       "x 00112233-4455-6677-8899-aabbccddeeff-k y \
        12345678-90ab-cdef-0123-456789abcdef"
     = [
         "00112233-4455-6677-8899-aabbccddeeff";
         "12345678-90ab-cdef-0123-456789abcdef";
       ]
  && T.find_uuids "not-a-uuid-1234-5678-9abc-def0-123456789abc" = []
  && T.find_uuids
       ("\xf0\x9f\x99\x82 55e5d6f7-8a7f-4d2a-8d88-123456789012abc")
     = [ "55e5d6f7-8a7f-4d2a-8d88-123456789012" ]
  && T.find_uuids "00112233-4455-6677-8899-AABBCCDDEEFF"
     = [ "00112233-4455-6677-8899-AABBCCDDEEFF" ]
  && T.find_uuids
       "00112233-4455-6677-8899-aabbccddeeff12345678-90ab-cdef-0123-456789abcdef"
     = [
         "00112233-4455-6677-8899-aabbccddeeff";
         "12345678-90ab-cdef-0123-456789abcdef";
       ]
  && T.find_uuids "a00112233-4455-6677-8899-aabbccddeeff"
     = [ "00112233-4455-6677-8899-aabbccddeeff" ]
  && T.find_uuids "" = [] && T.find_uuids "00112233-4455" = []
  && T.normalize_markdown_hash_location_suffix "#L74C3" = Some ":74:3"
  && T.normalize_markdown_hash_location_suffix "#L74C3-L76C9"
     = Some ":74:3-76:9"
  && T.normalize_markdown_hash_location_suffix "L74" = None
  && T.normalize_markdown_hash_location_suffix "#74" = None
  && T.normalize_markdown_hash_location_suffix "#L" = Some ":"
  && T.normalize_markdown_hash_location_suffix "#LC3" = Some "::3"
  && T.normalize_markdown_hash_location_suffix "#L1-X2" = None
  && T.normalize_markdown_hash_location_suffix "#L1-L2-L3"
     = Some ":1-2-L3"
  && T.normalize_markdown_hash_location_suffix "#L1C2C3" = Some ":1:2C3"
  && List.map T.approx_token_count [ ""; "a"; "abcd"; "abcde"; "abcdefgh"; "abcdefghi" ]
     = [ 0; 1; 1; 2; 2; 3 ]
  && T.approx_bytes_for_tokens 3 = 12
  && T.approx_bytes_for_tokens (max_int / 4 + 1) = max_int
  && T.approx_tokens_from_byte_count 0 = 0L
  && T.approx_tokens_from_byte_count 5 = 2L
  && T.approx_tokens_from_byte_count (-9) = 0L
  && T.approx_bytes_for_tokens (-3) = 0
  && T.plan_token_truncation "abcd" 1 = None
  && T.plan_token_truncation "abcdefgh" 2 = None
  && (match T.plan_token_truncation "abcdef" 0 with
      | Some t ->
          t.T.removed_start = 0 && t.T.removed_end = 6
          && t.T.marker = ellipsis ^ "2 tokens truncated" ^ ellipsis
      | None -> false)
  && (match T.plan_token_truncation "0123456789" 1 with
      | Some t -> t.T.removed_start = 2 && t.T.removed_end = 8
      | None -> false)
  && (match
        T.plan_token_truncation (e_acute ^ e_acute ^ e_acute ^ e_acute) 1
      with
      | Some t -> t.T.removed_start = 2 && t.T.removed_end = 6
      | None -> false)
  && (match T.plan_token_truncation "0123456789" 1 with
      | Some t ->
          T.text_truncation_apply t "0123456789"
          = "01" ^ ellipsis ^ "2 tokens truncated" ^ ellipsis ^ "89"
      | None -> false)
  && T.truncate_middle_chars "abc" 3 = "abc"
  && T.truncate_middle_chars "hello world" 10
     = "hello" ^ ellipsis ^ "1 chars truncated" ^ ellipsis ^ "world"
  && T.truncate_middle_chars "abc" 0
     = ellipsis ^ "3 chars truncated" ^ ellipsis
  && T.truncate_middle_chars (crab ^ crab ^ crab) 8
     = crab ^ ellipsis ^ "1 chars truncated" ^ ellipsis ^ crab
  && T.truncate_middle_chars "abc" (-2)
     = ellipsis ^ "3 chars truncated" ^ ellipsis
  && T.truncate_middle_with_marker "abc" 3 "<x>" = "abc"
  && T.truncate_middle_with_marker (crab ^ "abc") 4 "marker" = crab
  && T.truncate_middle_with_marker "0123456789abcdef" 6 "marker"
     = "marker"
  && List.for_all
       (fun max_bytes ->
         String.length
           (T.truncate_middle_with_marker
              ("head" ^ String.make 100 'x' ^ "tail")
              max_bytes "<truncated>")
         <= max 0 max_bytes)
       [ -1; 0; 1; 5; 11; 12; 13; 32; 64; 107 ]
  && T.truncate_middle_with_marker
       (e_acute ^ e_acute ^ e_acute ^ e_acute) 7 "<>"
     = e_acute ^ "<>" ^ e_acute
  && T.truncate_middle_with_token_budget "abcd" 1 = ("abcd", None)
  && T.truncate_middle_with_token_budget "0123456789" 1
     = ("01" ^ ellipsis ^ "2 tokens truncated" ^ ellipsis ^ "89", Some 3L)
  && T.truncate_middle_with_token_budget "abcdef" 0
     = (ellipsis ^ "2 tokens truncated" ^ ellipsis, Some 2L)
  && T.serialized_json_bytes (J.str e_acute) = 4
  && T.to_json_string_bounded
       (J.obj [ ("b", J.int 1); ("a", J.int 2); ("b", J.int 3) ]) 64
     = Ok "{\"b\":1,\"a\":2,\"b\":3}"
  && T.to_json_string_bounded
       (J.obj [ ("z", J.obj [ ("y", J.int 1); ("x", J.int 2) ]) ]) 64
     = Ok "{\"z\":{\"y\":1,\"x\":2}}"
  && T.to_json_string_bounded (J.Num "1e2") 64 = Ok "100.0"
  && T.to_json_string_bounded (J.Num "1.50") 64 = Ok "1.5"
  && T.to_json_string_bounded (J.Num "-0") 64 = Ok "0"
  && T.to_json_string_bounded (J.Num "18446744073709551615") 64
     = Ok "18446744073709551615"
  && (match T.to_json_string_bounded (J.Num "18446744073709551616") 64 with
      | Ok text ->
          text <> "18446744073709551616"
          && float_of_string text = 18446744073709551616.0
      | Error _ -> false)
  && T.to_ascii_json_string (J.str (e_acute ^ "\xf0\x9f\x9a\x80"))
     = "\"\\u00e9\\ud83d\\ude80\""
  && T.to_ascii_json_string
       (J.obj [ ("b", J.int 1); (e_acute, J.int 2) ])
     = "{\"b\":1,\"\\u00e9\":2}"
  && T.to_json_string_bounded (J.str e_acute) 4 = Ok ("\"" ^ e_acute ^ "\"")
  && T.to_json_string_bounded (J.str e_acute) 3
     = Error T.json_byte_limit_error
  && T.to_json_string_bounded (J.obj []) (-1)
     = Error T.json_byte_limit_error
