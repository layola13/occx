(* Protocol precision round 12 (T2 protocol, 2026-12-23;
   transcription only, hard rule until 2026-12-24 07:36 CST:
   no network, no login/dialogue testing, no debugging, no
   compare/golden execution; minimal compile sanity only).

   This module is the LIVE INTERPRETER body for the surfaces
   earlier rounds registered as plans/tables/approximations:
   - ECMA-262 RegExp v-flag class-set string matching wired
     into a full pattern interpreter (alternation, groups,
     backreferences, lookaround, quantifiers over classes
     that match multi-code-point strings), with the seven
     property-of-strings escapes given generative contents
     (UTS #51 RGI emoji sequence grammar) instead of names.
   - pydantic v2 smart-union branch scoring at pydantic-core
     exactness tiers (exact / subclass-near / coercion / Any)
     incl. named-model discriminator and enum exactness, and
     strict grammars for the absent-type validators (URL,
     UUID, date/datetime/time with epoch arithmetic, Decimal
     exact tuple, complex, IPv4/IPv6, timedelta).
   - ts_number exact-number semantics on source text:
     arbitrary-precision decimal compare/normalize, integer
     range proofs, double-rounding exactness, per-site live
     decode/encode over the round-11 registry.
   - precomputed decompress-compare as an executable
     interpreter (collect tree from disk, JSON-semantic tree
     equality with upstream contexts, filter_ts/filter_json
     from export_user_verification.rs with export.rs
     ScanState/split helpers) -- transcribed, NOT run.
   - app-server-protocol crate goldens: every test in
     precomputed_exports_tests.rs, schema_fixtures_tests.rs
     and export_user_verification_tests.rs as a verdict
     function over maps/trees with upstream panic wording
     and unified-diff rendering -- transcribed, NOT run.
   - precision corners: serde_json Value equality, BTreeMap
     byte order, duplicate-key last-wins, Ryu-style float
     rendering shape, integer boundary table.
   Provider flag fixes land in Codex_zstd_entropy itself:
   sequences count 0x7F00 partition (2-byte form has no bias,
   3-byte form bias is exactly 0x7F00) and frame checksum
   (XXH64 lsr 11) land 0xFFFFFFFF, not the low 32 bits;
   section 1 registers the boundary semantics here.

   Reuse (iron rule): Codex_json.t (ococ lib/json.ml shape,
   source-text numbers), Codex_json_schema_validator_codecs utf8_decode/
   re_class_matches/codec plans/precomputed decode,
   Codex_pattern_ecma property tables + flags, round-11
   Codex_precomputed_export_pydantic_plans class-set/field-bounds/ts_number
   registry, Codex_record_codecs validate_type/catalog,
   Codex_precomputed_payload compare/normalize. ococ has no
   codex precomputed/pydantic/ECMA-v/golden semantics; no
   dune dependency on the ococ library. *)

module J = Codex_json
module Sem = Codex_json_schema_validator_codecs
module PP = Codex_precomputed_payload
module RC = Codex_record_codecs
module EC = Codex_pattern_ecma
module LT = Codex_precomputed_export_pydantic_plans
module ZE = Codex_zstd_entropy

(* ============================================================
   1. zstd sequences-count partition + checksum semantics
   (provider flag; fixes in Codex_zstd_entropy)

   RFC 8878 3.1.1.3.2.1.1 Number_of_Sequences:
   - byte0 = 0x00: count 0, 1 byte, NO symbol-compression-
     modes byte follows (the sequences section ends).
   - byte0 in 0x01..0x7F: count = byte0, 1 byte.
   - byte0 in 0x80..0xFE: count = ((byte0 - 0x80) lsl 8)
     + byte1, 2 bytes, NO additive bias. Canonical encoder
     range 128..0x7EFF; a decoder must also accept the
     non-canonical small counts this form can spell
     (byte0 = 0x80, byte1 < 128) because libzstd's decoder
     (ZSTD_getSeqHeaders) applies the formula blindly.
   - byte0 = 0xFF: count = byte1 + (byte2 lsl 8) + 0x7F00,
     3 bytes. Partition point 0x7F00 = 32512 is exactly one
     past the 2-byte maximum 0x7EFF, so the canonical forms
     tile [0, 0x17EFF] with no gap and no overlap.
   Earlier transcription added +0x7F00 to the 2-byte form
   and +0x7F00+0x100 to the 3-byte form; both corrected.

   Frame content checksum (RFC 8878 3.1.1, libzstd
   ZSTD_compressContinue / ZSTD_decompressBlock): the stored
   LE32 is (XXH64(content, seed 0) lsr 11) land 0xFFFFFFFF
   -- bits 11..42 -- not the low 32 bits. Earlier
   transcription took the low 32 bits; corrected in
   ZE.frame_checksum_of_hash. *)

let zstd_count_partition = ZE.sequences_count_partition
let zstd_count_max = ZE.sequences_count_max
let zstd_count_partitions = ZE.sequences_count_partitions
let zstd_encode_count = ZE.sequences_encode_count
let zstd_parse_header = ZE.sequences_parse_header
let zstd_frame_checksum = ZE.frame_checksum
let zstd_frame_checksum_of_hash = ZE.frame_checksum_of_hash
let zstd_frame_checksum_verify = ZE.frame_checksum_verify

(* Boundary witnesses as data (not executed): canonical
   encodings at every partition edge. *)
let zstd_count_boundaries =
  [ (0, "\x00"); (1, "\x01"); (127, "\x7f");
    (128, "\x80\x80"); (255, "\x80\xff"); (256, "\x81\x00");
    (0x7eff, "\xfe\xff"); (0x7f00, "\xff\x00\x00");
    (0x7f01, "\xff\x01\x00"); (0x17eff, "\xff\xff\xff") ]

let zstd_checksum_shift = 11
let zstd_checksum_mask = 0xFFFFFFFFL

(* ============================================================
   2. ECMA property-of-strings contents (UTS #51 RGI sets)

   The seven \p{...} property-of-strings names (ECMA-262
   Table: Binary Unicode properties of strings) denote sets
   of STRINGS, defined by the RGI (Recommended for General
   Interchange) emoji sequence sets:
   - RGI_Emoji_Basic_Emoji: single emoji code points with
     default emoji presentation, plus text-presentation
     bases followed by U+FE0F VARIATION SELECTOR-16.
   - RGI_Emoji_Modifier_Sequence: emoji modifier base +
     modifier U+1F3FB..U+1F3FF.
   - RGI_Emoji_Flag_Sequence: regional indicator pair
     U+1F1E6..U+1F1FF twice.
   - RGI_Emoji_Tag_Sequence: U+1F3F4 + tag chars
     U+E0020..U+E007E + U+E007F CANCEL TAG (the subdivision
     flags spell gbeng/gbsct/gbwls in tag letters).
   - RGI_Emoji_Keycap_Sequence: [#*0-9] + optional U+FE0F
     + U+20E3 COMBINING ENCLOSING KEYCAP.
   - RGI_Emoji_ZWJ_Sequence: RGI components joined by
     U+200D ZERO WIDTH JOINER (at least one joiner).
   - RGI_Emoji: union of all of the above.
   Matchers below return every end position (code-point
   index) at which a member string ends, longest first --
   the order a v-class tries string alternatives before
   falling back to single-code-point matching, with
   backtracking over the remaining lengths. The basic-emoji
   base ranges are the UTS #51 emoji-data ranges rounded to
   block granularity in the pictograph planes (noted in
   COVERAGE); sequence STRUCTURE is exact. *)

let emoji_modifier cp = cp >= 0x1F3FB && cp <= 0x1F3FF
let regional_indicator cp = cp >= 0x1F1E6 && cp <= 0x1F1FF
let tag_char cp = cp >= 0xE0020 && cp <= 0xE007E
let variation_selector_16 cp = cp = 0xFE0F
let zwj cp = cp = 0x200D

let in_ranges ranges cp =
  List.exists (fun (lo, hi) -> cp >= lo && cp <= hi) ranges

(* Default-emoji-presentation bases (emoji-data.txt
   Emoji_Presentation, block-rounded in pictograph planes;
   regional indicators and modifiers excluded: they are not
   basic emoji alone). *)
let emoji_presentation_ranges =
  [ (0x231A, 0x231B); (0x23E9, 0x23EC); (0x23F0, 0x23F0);
    (0x23F3, 0x23F3); (0x25FD, 0x25FE); (0x2614, 0x2615);
    (0x2648, 0x2653); (0x267F, 0x267F); (0x2693, 0x2693);
    (0x26A1, 0x26A1); (0x26AA, 0x26AB); (0x26BD, 0x26BE);
    (0x26C4, 0x26C5); (0x26CE, 0x26CE); (0x26D4, 0x26D4);
    (0x26EA, 0x26EA); (0x26F2, 0x26F3); (0x26F5, 0x26F5);
    (0x26FA, 0x26FA); (0x26FD, 0x26FD); (0x2705, 0x2705);
    (0x270A, 0x270B); (0x2728, 0x2728); (0x274C, 0x274C);
    (0x274E, 0x274E); (0x2753, 0x2755); (0x2757, 0x2757);
    (0x2795, 0x2797); (0x27B0, 0x27B0); (0x27BF, 0x27BF);
    (0x2B1B, 0x2B1C); (0x2B50, 0x2B50); (0x2B55, 0x2B55);
    (0x1F004, 0x1F004); (0x1F0CF, 0x1F0CF); (0x1F18E, 0x1F18E);
    (0x1F191, 0x1F19A); (0x1F200, 0x1F2FF);
    (0x1F300, 0x1F320); (0x1F32D, 0x1F335); (0x1F337, 0x1F37C);
    (0x1F37E, 0x1F393); (0x1F3A0, 0x1F3CA); (0x1F3CF, 0x1F3D3);
    (0x1F3E0, 0x1F3F0); (0x1F3F4, 0x1F3F4); (0x1F3F8, 0x1F43E);
    (0x1F440, 0x1F440); (0x1F442, 0x1F4FC); (0x1F4FF, 0x1F53D);
    (0x1F54B, 0x1F54E); (0x1F550, 0x1F567); (0x1F57A, 0x1F57A);
    (0x1F595, 0x1F596); (0x1F5A4, 0x1F5A4); (0x1F5FB, 0x1F64F);
    (0x1F680, 0x1F6C5); (0x1F6CC, 0x1F6CC); (0x1F6D0, 0x1F6D2);
    (0x1F6D5, 0x1F6D7); (0x1F6DC, 0x1F6DF); (0x1F6EB, 0x1F6EC);
    (0x1F6F4, 0x1F6FC); (0x1F7E0, 0x1F7EB); (0x1F7F0, 0x1F7F0);
    (0x1F90C, 0x1F93A); (0x1F93C, 0x1F945); (0x1F947, 0x1F9FF);
    (0x1FA70, 0x1FA74); (0x1FA78, 0x1FA7C); (0x1FA80, 0x1FA86);
    (0x1FA90, 0x1FAAC); (0x1FAB0, 0x1FABA); (0x1FAC0, 0x1FAC5);
    (0x1FAD0, 0x1FAD9); (0x1FAE0, 0x1FAE7); (0x1FAF0, 0x1FAF6) ]

(* Text-presentation emoji bases: basic emoji only with a
   following U+FE0F (emoji-data.txt Emoji minus
   Emoji_Presentation, principal ranges). *)
let emoji_text_presentation_ranges =
  [ (0x203C, 0x203C); (0x2049, 0x2049); (0x2122, 0x2122);
    (0x2139, 0x2139); (0x2194, 0x2199); (0x21A9, 0x21AA);
    (0x2328, 0x2328); (0x23CF, 0x23CF); (0x23ED, 0x23EF);
    (0x23F1, 0x23F2); (0x23F8, 0x23FA); (0x24C2, 0x24C2);
    (0x25AA, 0x25AB); (0x25B6, 0x25B6); (0x25C0, 0x25C0);
    (0x25FB, 0x25FC); (0x2600, 0x2604); (0x260E, 0x260E);
    (0x2611, 0x2611); (0x2618, 0x2618); (0x261D, 0x261D);
    (0x2620, 0x2620); (0x2622, 0x2623); (0x2626, 0x2626);
    (0x262A, 0x262A); (0x262E, 0x262F); (0x2638, 0x263A);
    (0x2640, 0x2640); (0x2642, 0x2642); (0x265F, 0x2660);
    (0x2663, 0x2663); (0x2665, 0x2666); (0x2668, 0x2668);
    (0x267B, 0x267B); (0x267E, 0x267E); (0x2692, 0x2692);
    (0x2694, 0x2697); (0x2699, 0x2699); (0x269B, 0x269C);
    (0x2702, 0x2702); (0x2708, 0x270D); (0x270F, 0x270F);
    (0x2712, 0x2712); (0x2714, 0x2714); (0x2716, 0x2716);
    (0x271D, 0x271D); (0x2721, 0x2721); (0x2733, 0x2734);
    (0x2744, 0x2744); (0x2747, 0x2747); (0x2763, 0x2764);
    (0x27A1, 0x27A1); (0x2934, 0x2935); (0x2B05, 0x2B07);
    (0x3030, 0x3030); (0x303D, 0x303D); (0x3297, 0x3297);
    (0x3299, 0x3299); (0x1F170, 0x1F171); (0x1F17E, 0x1F17F);
    (0x1F202, 0x1F202); (0x1F237, 0x1F237) ]

(* Emoji_Modifier_Base principal ranges (people/hand/body
   pictographs). *)
let emoji_modifier_base_ranges =
  [ (0x261D, 0x261D); (0x26F9, 0x26F9); (0x270A, 0x270D);
    (0x1F385, 0x1F385); (0x1F3C2, 0x1F3C4); (0x1F3C7, 0x1F3C7);
    (0x1F3CA, 0x1F3CB); (0x1F442, 0x1F443); (0x1F446, 0x1F450);
    (0x1F466, 0x1F478); (0x1F47C, 0x1F47C); (0x1F481, 0x1F483);
    (0x1F485, 0x1F487); (0x1F4AA, 0x1F4AA); (0x1F574, 0x1F575);
    (0x1F57A, 0x1F57A); (0x1F590, 0x1F590); (0x1F595, 0x1F596);
    (0x1F645, 0x1F64F); (0x1F6A3, 0x1F6A3); (0x1F6B4, 0x1F6B6);
    (0x1F6C0, 0x1F6C0); (0x1F918, 0x1F91F); (0x1F926, 0x1F926);
    (0x1F930, 0x1F939); (0x1F93C, 0x1F945); (0x1F94B, 0x1F94B);
    (0x1F970, 0x1F976); (0x1F977, 0x1F977); (0x1F9B5, 0x1F9BB);
    (0x1F9CD, 0x1F9CF); (0x1F9D1, 0x1F9DD); (0x1FAC3, 0x1FAC5);
    (0x1FAF1, 0x1FAF6) ]

type property_of_strings =
  | Pos_rgi_emoji
  | Pos_basic_emoji
  | Pos_modifier_sequence
  | Pos_flag_sequence
  | Pos_tag_sequence
  | Pos_keycap_sequence
  | Pos_zwj_sequence

let property_of_strings_of_name = function
  | "RGI_Emoji" -> Some Pos_rgi_emoji
  | "RGI_Emoji_Basic_Emoji" -> Some Pos_basic_emoji
  | "RGI_Emoji_Modifier_Sequence" -> Some Pos_modifier_sequence
  | "RGI_Emoji_Flag_Sequence" -> Some Pos_flag_sequence
  | "RGI_Emoji_Tag_Sequence" -> Some Pos_tag_sequence
  | "RGI_Emoji_Keycap_Sequence" -> Some Pos_keycap_sequence
  | "RGI_Emoji_ZWJ_Sequence" -> Some Pos_zwj_sequence
  | _ -> None

let property_of_strings_name = function
  | Pos_rgi_emoji -> "RGI_Emoji"
  | Pos_basic_emoji -> "RGI_Emoji_Basic_Emoji"
  | Pos_modifier_sequence -> "RGI_Emoji_Modifier_Sequence"
  | Pos_flag_sequence -> "RGI_Emoji_Flag_Sequence"
  | Pos_tag_sequence -> "RGI_Emoji_Tag_Sequence"
  | Pos_keycap_sequence -> "RGI_Emoji_Keycap_Sequence"
  | Pos_zwj_sequence -> "RGI_Emoji_ZWJ_Sequence"

(* End positions, longest first, deduplicated. *)
let sort_ends ends =
  List.sort_uniq (fun a b -> compare b a) ends

let basic_emoji_ends cps i =
  let n = Array.length cps in
  if i >= n then []
  else
    let cp = cps.(i) in
    let with_vs =
      if i + 1 < n && variation_selector_16 cps.(i + 1) then [ i + 2 ]
      else []
    in
    if in_ranges emoji_presentation_ranges cp then
      sort_ends (with_vs @ [ i + 1 ])
    else if in_ranges emoji_text_presentation_ranges cp then with_vs
    else []

let modifier_sequence_ends cps i =
  let n = Array.length cps in
  if i + 1 < n
     && in_ranges emoji_modifier_base_ranges cps.(i)
     && emoji_modifier cps.(i + 1)
  then [ i + 2 ]
  else []

let flag_sequence_ends cps i =
  let n = Array.length cps in
  if i + 1 < n
     && regional_indicator cps.(i)
     && regional_indicator cps.(i + 1)
  then [ i + 2 ]
  else []

let tag_sequence_ends cps i =
  let n = Array.length cps in
  if i < n && cps.(i) = 0x1F3F4 then
    let rec scan j =
      if j < n && tag_char cps.(j) then scan (j + 1) else j
    in
    let j = scan (i + 1) in
    (* at least one tag char, then CANCEL TAG *)
    if j > i + 1 && j < n && cps.(j) = 0xE007F then [ j + 1 ]
    else []
  else []

let keycap_sequence_ends cps i =
  let n = Array.length cps in
  if i < n
     && (cps.(i) = 0x23 || cps.(i) = 0x2A
         || (cps.(i) >= 0x30 && cps.(i) <= 0x39))
  then
    let after_vs =
      if i + 1 < n && variation_selector_16 cps.(i + 1) then i + 2
      else i + 1
    in
    if after_vs < n && cps.(after_vs) = 0x20E3 then [ after_vs + 1 ]
    else []
  else []

(* One ZWJ component: any non-ZWJ RGI member. *)
let rec rgi_component_ends cps i =
  sort_ends
    (basic_emoji_ends cps i @ modifier_sequence_ends cps i
     @ flag_sequence_ends cps i @ tag_sequence_ends cps i
     @ keycap_sequence_ends cps i)

and zwj_sequence_ends cps i =
  (* component (ZWJ component)+ ; every prefix ending after
     a complete component past the first joiner is a member
     end (longer members tried first). *)
  let n = Array.length cps in
  let rec extend ends_so_far positions joined =
    match positions with
    | [] -> ends_so_far
    | pos :: rest ->
        let ends_so_far =
          if joined then pos :: ends_so_far else ends_so_far
        in
        let next =
          if pos < n && zwj cps.(pos) then
            List.map
              (fun e -> (e, true))
              (rgi_component_ends cps (pos + 1))
          else []
        in
        let ends_so_far =
          List.fold_left
            (fun acc (e, _) -> e :: acc)
            ends_so_far next
        in
        extend ends_so_far
          (rest @ List.map fst next)
          true
  in
  sort_ends
    (extend [] (rgi_component_ends cps i) false
     |> List.filter (fun e -> e > i))

let property_of_strings_ends pos cps i =
  match pos with
  | Pos_basic_emoji -> basic_emoji_ends cps i
  | Pos_modifier_sequence -> modifier_sequence_ends cps i
  | Pos_flag_sequence -> flag_sequence_ends cps i
  | Pos_tag_sequence -> tag_sequence_ends cps i
  | Pos_keycap_sequence -> keycap_sequence_ends cps i
  | Pos_zwj_sequence -> zwj_sequence_ends cps i
  | Pos_rgi_emoji ->
      sort_ends
        (rgi_component_ends cps i @ zwj_sequence_ends cps i)

(* Whole-string membership: some member ends exactly at the
   end of the subject. *)
let property_of_strings_matches pos subject =
  let cps = Sem.utf8_decode subject in
  List.mem (Array.length cps) (property_of_strings_ends pos cps 0)

(* ============================================================
   3. v-flag class-set string matching + live pattern
   interpreter

   Round 11 parsed v classes and matched code points, with
   \q{...} alternatives extracted but property-of-strings
   operands empty. Here the class set denotes a set of
   strings: class_set_ends returns every end position whose
   substring is a member, so union/intersection/subtraction
   operate on strings (intersection = end positions common
   to both operands, subtraction = ends of the base whose
   substring is not a member of the removed set). Negated
   classes and \P{...} may not contain strings (ECMA-262
   early error: a negated CharacterClass whose ClassSet-
   Expression contains strings is a SyntaxError, as is
   \P with a property of strings). *)

type class_set =
  | Cs_empty
  | Cs_ranges of (int * int) list
  | Cs_strings of int list list (* \q alternatives, cps *)
  | Cs_property_strings of property_of_strings
  | Cs_property of (int * int) list * bool
  | Cs_kind of Sem.re_class_kind * bool
  | Cs_union of class_set list
  | Cs_intersect of class_set list
  | Cs_subtract of class_set * class_set
  | Cs_negate of class_set

exception Class_set_error of string

let rec class_set_contains_strings = function
  | Cs_strings alts -> List.exists (fun a -> List.length a <> 1) alts
  | Cs_property_strings _ -> true
  | Cs_union sets | Cs_intersect sets ->
      List.exists class_set_contains_strings sets
  | Cs_subtract (base, _) -> class_set_contains_strings base
  | Cs_negate _ | Cs_empty | Cs_ranges _ | Cs_property _
  | Cs_kind _ -> false

(* Membership of the exact substring cps[i..e). *)
let rec class_set_member set cps i e =
  match set with
  | Cs_empty -> false
  | Cs_ranges ranges ->
      e = i + 1 && in_ranges ranges cps.(i)
  | Cs_strings alts ->
      List.exists
        (fun alt ->
          List.length alt = e - i
          && List.for_all
               (fun (k, cp) -> cps.(i + k) = cp)
               (List.mapi (fun k cp -> (k, cp)) alt))
        alts
  | Cs_property_strings pos ->
      List.mem e (property_of_strings_ends pos cps i)
  | Cs_property (ranges, negated) ->
      e = i + 1 && (in_ranges ranges cps.(i) <> negated)
  | Cs_kind (kind, negated) ->
      e = i + 1 && (Sem.re_class_matches kind cps.(i) <> negated)
  | Cs_union sets ->
      List.exists (fun s -> class_set_member s cps i e) sets
  | Cs_intersect sets ->
      sets <> []
      && List.for_all (fun s -> class_set_member s cps i e) sets
  | Cs_subtract (base, removed) ->
      class_set_member base cps i e
      && not (class_set_member removed cps i e)
  | Cs_negate inner ->
      e = i + 1 && not (class_set_member inner cps i e)

(* Every member end position at [i], longest first. Single-
   code-point operands contribute i+1; string operands
   contribute their member ends; set algebra filters. *)
let rec class_set_ends set cps i =
  let n = Array.length cps in
  match set with
  | Cs_empty -> []
  | Cs_ranges _ | Cs_property _ | Cs_kind _ ->
      if i < n && class_set_member set cps i (i + 1) then [ i + 1 ]
      else []
  | Cs_strings alts ->
      sort_ends
        (List.filter_map
           (fun alt ->
             let e = i + List.length alt in
             if e <= n && class_set_member set cps i e then Some e
             else None)
           alts)
  | Cs_property_strings pos -> property_of_strings_ends pos cps i
  | Cs_union sets ->
      sort_ends (List.concat_map (fun s -> class_set_ends s cps i) sets)
  | Cs_intersect [] -> []
  | Cs_intersect (first :: rest) ->
      List.filter
        (fun e ->
          List.for_all (fun s -> class_set_member s cps i e) rest)
        (class_set_ends first cps i)
  | Cs_subtract (base, removed) ->
      List.filter
        (fun e -> not (class_set_member removed cps i e))
        (class_set_ends base cps i)
  | Cs_negate inner ->
      if i < n && not (class_set_member inner cps i (i + 1))
      then [ i + 1 ]
      else []

(* Parser: same grammar as round 11 (union juxtaposition,
   && intersection, -- subtraction, nested classes, reserved
   punctuators escaped, single-cp range endpoints) extended
   with \p{property-of-strings} operands, \q alternatives as
   code-point lists (escapes inside \q: \n \r \t \f \v \0
   \xHH \uHHHH \u{...} and syntax-char escapes), \x/\u
   escapes as range endpoints, and the negation early
   errors. Input is the class body without outer brackets;
   a leading ^ is handled by parse_v_class. *)
let parse_class_set body =
  let cps = Sem.utf8_decode body in
  let n = Array.length cps in
  let pos = ref 0 in
  let peek () = if !pos < n then Some cps.(!pos) else None in
  let peek_at k = if !pos + k < n then Some cps.(!pos + k) else None in
  let bump () = incr pos in
  let err msg = raise (Class_set_error msg) in
  let reserved =
    [ 0x28; 0x29; 0x5B; 0x5D; 0x7B; 0x7D; 0x2F; 0x2D; 0x5C; 0x7C ]
  in
  let hex_val cp =
    if cp >= 0x30 && cp <= 0x39 then cp - 0x30
    else if cp >= 0x41 && cp <= 0x46 then cp - 0x41 + 10
    else if cp >= 0x61 && cp <= 0x66 then cp - 0x61 + 10
    else -1
  in
  let read_hex count =
    let acc = ref 0 in
    for _ = 1 to count do
      match peek () with
      | Some cp when hex_val cp >= 0 ->
          acc := (!acc lsl 4) lor hex_val cp;
          bump ()
      | _ -> err "Invalid hexadecimal escape in character class"
    done;
    !acc
  in
  (* One escape after the backslash; returns the operand.
     [single] extracts a lone code point for range ends. *)
  let rec parse_escape () =
    bump ();
    match peek () with
    | None -> err "Trailing backslash in character class"
    | Some c ->
        bump ();
        (match c with
         | 0x64 -> Cs_kind (Sem.Re_digit, false)
         | 0x44 -> Cs_kind (Sem.Re_digit, true)
         | 0x77 -> Cs_kind (Sem.Re_word, false)
         | 0x57 -> Cs_kind (Sem.Re_word, true)
         | 0x73 -> Cs_kind (Sem.Re_space, false)
         | 0x53 -> Cs_kind (Sem.Re_space, true)
         | 0x71 -> parse_q ()
         | 0x70 | 0x50 -> parse_property (c = 0x50)
         | 0x6E -> Cs_ranges [ (0x0A, 0x0A) ]
         | 0x72 -> Cs_ranges [ (0x0D, 0x0D) ]
         | 0x74 -> Cs_ranges [ (0x09, 0x09) ]
         | 0x66 -> Cs_ranges [ (0x0C, 0x0C) ]
         | 0x76 -> Cs_ranges [ (0x0B, 0x0B) ]
         | 0x30 -> Cs_ranges [ (0, 0) ]
         | 0x78 -> let cp = read_hex 2 in Cs_ranges [ (cp, cp) ]
         | 0x75 ->
             let cp =
               if peek () = Some 0x7B then begin
                 bump ();
                 let acc = ref 0 in
                 let digits = ref 0 in
                 while
                   match peek () with
                   | Some cp -> hex_val cp >= 0
                   | None -> false
                 do
                   acc := (!acc lsl 4) lor hex_val cps.(!pos);
                   incr digits;
                   bump ()
                 done;
                 if !digits = 0 || peek () <> Some 0x7D then
                   err "Invalid Unicode escape in character class";
                 bump ();
                 if !acc > 0x10FFFF then
                   err "Unicode code point out of range";
                 !acc
               end
               else read_hex 4
             in
             Cs_ranges [ (cp, cp) ]
         | c
           when List.mem c reserved || c = 0x26 || c = 0x5E
                || c = 0x24 || c = 0x2E || c = 0x2A || c = 0x2B
                || c = 0x3F ->
             Cs_ranges [ (c, c) ]
         | _ -> err "Invalid escape in v mode character class")
  and parse_q () =
    match peek () with
    | Some 0x7B ->
        bump ();
        let alternatives = ref [] in
        let current = ref [] in
        let rec read () =
          match peek () with
          | None -> err "Unterminated \\q{...} in character class"
          | Some 0x7D ->
              bump ();
              alternatives := List.rev !current :: !alternatives
          | Some 0x7C ->
              bump ();
              alternatives := List.rev !current :: !alternatives;
              current := [];
              read ()
          | Some 0x5C ->
              (match parse_escape () with
               | Cs_ranges [ (lo, hi) ] when lo = hi ->
                   current := lo :: !current
               | _ ->
                   err
                     "Invalid escape in \\q{...}: single character \
                      required");
              read ()
          | Some cp ->
              bump ();
              current := cp :: !current;
              read ()
        in
        read ();
        Cs_strings (List.rev !alternatives)
    | _ -> err "Invalid escape: \\q must be followed by {...}"
  and parse_property negated =
    match peek () with
    | Some 0x7B ->
        bump ();
        let start = !pos in
        while
          match peek () with
          | Some cp -> cp <> 0x7D
          | None -> false
        do
          bump ()
        done;
        if peek () <> Some 0x7D then
          err "Unterminated Unicode property escape";
        let spec =
          let buf = Buffer.create (!pos - start) in
          for k = start to !pos - 1 do
            J.utf8_encode buf cps.(k)
          done;
          Buffer.contents buf
        in
        bump ();
        (match property_of_strings_of_name spec with
         | Some pos ->
             if negated then
               err
                 ("Invalid property name in \\P{...}: " ^ spec
                  ^ " is a property of strings")
             else Cs_property_strings pos
         | None -> (
             match EC.property_of_spec spec with
             | Some ranges -> Cs_property (ranges, negated)
             | None -> err ("Invalid Unicode property: " ^ spec)))
    | _ -> err "Invalid escape: \\p must be followed by {...}"
  in
  let single_cp = function
    | Cs_ranges [ (lo, hi) ] when lo = hi -> Some lo
    | _ -> None
  in
  let rec parse_expression () =
    let first = parse_operand () in
    let rec collect op acc =
      match (peek (), peek_at 1) with
      | Some 0x26, Some 0x26 ->
          if op = Some `Subtract then
            err "Invalid character class: cannot mix && and --";
          bump (); bump ();
          (match (peek (), peek_at 1) with
           | Some 0x26, Some 0x26 ->
               err "Invalid character class: &&&&"
           | _ -> ());
          collect (Some `Intersect) (parse_operand () :: acc)
      | Some 0x2D, Some 0x2D ->
          if op = Some `Intersect then
            err "Invalid character class: cannot mix && and --";
          bump (); bump ();
          (match (peek (), peek_at 1) with
           | Some 0x2D, Some 0x2D ->
               err "Invalid character class: ----"
           | _ -> ());
          collect (Some `Subtract) (parse_operand () :: acc)
      | _ -> (op, List.rev acc)
    in
    match collect None [ first ] with
    | None, [ single ] -> single
    | None, operands -> Cs_union operands
    | Some `Intersect, operands -> Cs_intersect operands
    | Some `Subtract, base :: rest ->
        List.fold_left
          (fun acc operand -> Cs_subtract (acc, operand))
          base rest
    | Some `Subtract, [] -> Cs_empty
  and parse_operand () =
    match peek () with
    | None -> Cs_empty
    | Some 0x5D -> Cs_empty
    | Some 0x5B ->
        bump ();
        let negated =
          if peek () = Some 0x5E then (bump (); true) else false
        in
        let inner = parse_union () in
        (match peek () with
         | Some 0x5D -> bump ()
         | _ -> err "Unterminated character class");
        if negated then begin
          if class_set_contains_strings inner then
            err
              "Invalid character class: negated class may not \
               contain strings";
          Cs_negate inner
        end
        else inner
    | Some 0x5C ->
        let operand = parse_escape () in
        (* range with escape as low endpoint: \x41-\x5A *)
        (match (single_cp operand, peek (), peek_at 1) with
         | Some lo, Some 0x2D, Some d
           when d <> 0x2D && d <> 0x5D && d <> 0x26 ->
             bump ();
             let hi = parse_range_hi () in
             if hi < lo then
               err "Range out of order in character class";
             Cs_ranges [ (lo, hi) ]
         | _ -> operand)
    | Some c when List.mem c reserved ->
        err
          "Invalid character class: reserved punctuator must be \
           escaped in v mode"
    | Some c ->
        bump ();
        (match (peek (), peek_at 1) with
         | Some 0x2D, Some d
           when d <> 0x2D && d <> 0x5D && d <> 0x26 ->
             bump ();
             let hi = parse_range_hi () in
             if hi < c then
               err "Range out of order in character class";
             Cs_ranges [ (c, hi) ]
         | _ -> Cs_ranges [ (c, c) ])
  and parse_range_hi () =
    match peek () with
    | Some 0x5C -> (
        match single_cp (parse_escape ()) with
        | Some cp -> cp
        | None ->
            err
              "Invalid character class range: endpoint must be a \
               single character")
    | Some cp when List.mem cp reserved ->
        err
          "Invalid character class: reserved punctuator must be \
           escaped in v mode"
    | Some cp -> bump (); cp
    | None -> err "Unterminated character class"
  and parse_union () =
    let first = parse_expression () in
    let rec more acc =
      match peek () with
      | None | Some 0x5D -> List.rev acc
      | Some _ -> more (parse_expression () :: acc)
    in
    match more [ first ] with
    | [ single ] -> single
    | operands -> Cs_union operands
  in
  let result = parse_union () in
  if !pos <> n then err "Invalid character class: trailing input";
  result

(* Full class including brackets and optional negation. *)
let parse_v_class text =
  let negated, body =
    if String.length text >= 2 && text.[0] = '[' && text.[1] = '^'
    then (true, String.sub text 2 (String.length text - 3))
    else if String.length text >= 2 && text.[0] = '[' then
      (false, String.sub text 1 (String.length text - 2))
    else (false, text)
  in
  let set = parse_class_set body in
  if negated then begin
    if class_set_contains_strings set then
      raise
        (Class_set_error
           "Invalid character class: negated class may not contain \
            strings");
    Cs_negate set
  end
  else set

(* Live pattern interpreter: ECMA grammar with v classes as
   string-matching atoms. Non-v patterns delegate to
   Codex_pattern_ecma; v patterns parse here (classes via
   parse_class_set, everything else the same node shapes as
   round 10: alternation, capturing/named/non-capturing
   groups, backreferences, lookahead/lookbehind, greedy and
   lazy quantifiers, anchors, word boundaries, dot, escapes
   incl. \p{...} property-of-strings outside classes --
   ECMA allows \p{RGI_Emoji} as an atom only with v). *)
type re_node =
  | Re_empty
  | Re_char of int
  | Re_any
  | Re_class of class_set
  | Re_anchor_start
  | Re_anchor_end
  | Re_word_boundary of bool
  | Re_seq of re_node list
  | Re_alt of re_node list
  | Re_repeat of re_node * int * int option * bool
  | Re_capture of int * re_node
  | Re_backref of int
  | Re_lookahead of bool * re_node
  | Re_lookbehind of bool * re_node

exception Re_error of string

let re_parse pattern =
  let cps = Sem.utf8_decode pattern in
  let n = Array.length cps in
  let pos = ref 0 in
  let group_count = ref 0 in
  let group_names = ref [] in
  let peek () = if !pos < n then Some cps.(!pos) else None in
  let peek_at k = if !pos + k < n then Some cps.(!pos + k) else None in
  let bump () = incr pos in
  let err msg = raise (Re_error msg) in
  let hex_val cp =
    if cp >= 0x30 && cp <= 0x39 then cp - 0x30
    else if cp >= 0x41 && cp <= 0x46 then cp - 0x41 + 10
    else if cp >= 0x61 && cp <= 0x66 then cp - 0x61 + 10
    else -1
  in
  let read_hex count =
    let acc = ref 0 in
    for _ = 1 to count do
      match peek () with
      | Some cp when hex_val cp >= 0 ->
          acc := (!acc lsl 4) lor hex_val cp; bump ()
      | _ -> err "Invalid hexadecimal escape"
    done;
    !acc
  in
  (* Extract a [...] class body honoring nested v classes and
     escapes; returns body text, advances past ']'. *)
  let extract_class_body () =
    (* pos is just past '[' *)
    let start = !pos in
    let depth = ref 1 in
    let i = ref !pos in
    while !i < n && !depth > 0 do
      match cps.(!i) with
      | 0x5C -> i := !i + 2
      | 0x5B -> incr depth; incr i
      | 0x5D -> decr depth; if !depth > 0 then incr i
      | _ -> incr i
    done;
    if !depth <> 0 then err "Unterminated character class";
    let buf = Buffer.create 16 in
    for k = start to !i - 1 do
      J.utf8_encode buf cps.(k)
    done;
    pos := !i + 1;
    Buffer.contents buf
  in
  let rec parse_alt () =
    let first = parse_seq () in
    let rec more acc =
      if peek () = Some 0x7C then begin
        bump ();
        more (parse_seq () :: acc)
      end
      else List.rev acc
    in
    match more [ first ] with
    | [ single ] -> single
    | branches -> Re_alt branches
  and parse_seq () =
    let rec go acc =
      match peek () with
      | None | Some 0x7C | Some 0x29 -> List.rev acc
      | Some _ -> go (parse_quantified () :: acc)
    in
    match go [] with
    | [] -> Re_empty
    | [ single ] -> single
    | nodes -> Re_seq nodes
  and parse_quantified () =
    let atom = parse_atom () in
    let quantified min max =
      let greedy =
        if peek () = Some 0x3F then (bump (); false) else true
      in
      Re_repeat (atom, min, max, greedy)
    in
    match peek () with
    | Some 0x2A -> bump (); quantified 0 None
    | Some 0x2B -> bump (); quantified 1 None
    | Some 0x3F -> bump (); quantified 0 (Some 1)
    | Some 0x7B -> (
        (* {n} {n,} {n,m}; malformed is a literal in annex B,
           an error with v/u -- treat as error here *)
        let save = !pos in
        bump ();
        let read_int () =
          let acc = ref None in
          while
            match peek () with
            | Some cp -> cp >= 0x30 && cp <= 0x39
            | None -> false
          do
            acc :=
              Some
                ((match !acc with None -> 0 | Some v -> v * 10)
                 + (cps.(!pos) - 0x30));
            bump ()
          done;
          !acc
        in
        match read_int () with
        | None -> pos := save; atom
        | Some min -> (
            let max =
              if peek () = Some 0x2C then begin
                bump ();
                read_int ()
              end
              else Some min
            in
            if peek () <> Some 0x7D then begin
              pos := save;
              atom
            end
            else begin
              bump ();
              (match max with
               | Some m when m < min ->
                   err "numbers out of order in {} quantifier"
               | _ -> ());
              quantified min max
            end))
    | _ -> atom
  and parse_atom () =
    match peek () with
    | None -> err "unexpected end of pattern"
    | Some 0x28 ->
        bump ();
        let capture =
          match (peek (), peek_at 1) with
          | Some 0x3F, Some 0x3A -> bump (); bump (); None
          | Some 0x3F, Some 0x3D ->
              bump (); bump (); Some (`Lookahead true)
          | Some 0x3F, Some 0x21 ->
              bump (); bump (); Some (`Lookahead false)
          | Some 0x3F, Some 0x3C -> (
              bump (); bump ();
              match peek () with
              | Some 0x3D -> bump (); Some (`Lookbehind true)
              | Some 0x21 -> bump (); Some (`Lookbehind false)
              | _ ->
                  (* named group (?<name>...) *)
                  let name_buf = Buffer.create 8 in
                  while
                    match peek () with
                    | Some cp -> cp <> 0x3E
                    | None -> false
                  do
                    J.utf8_encode name_buf cps.(!pos);
                    bump ()
                  done;
                  if peek () <> Some 0x3E then
                    err "unterminated group name";
                  bump ();
                  incr group_count;
                  group_names :=
                    (Buffer.contents name_buf, !group_count)
                    :: !group_names;
                  Some (`Capture !group_count))
          | _ ->
              incr group_count;
              Some (`Capture !group_count)
        in
        let inner = parse_alt () in
        if peek () <> Some 0x29 then err "unterminated group";
        bump ();
        (match capture with
         | None -> inner
         | Some (`Capture idx) -> Re_capture (idx, inner)
         | Some (`Lookahead positive) -> Re_lookahead (positive, inner)
         | Some (`Lookbehind positive) ->
             Re_lookbehind (positive, inner))
    | Some 0x5B ->
        bump ();
        let negated =
          if peek () = Some 0x5E then (bump (); true) else false
        in
        let body = extract_class_body () in
        let set =
          try parse_class_set body
          with Class_set_error msg -> err msg
        in
        if negated && class_set_contains_strings set then
          err
            "Invalid character class: negated class may not \
             contain strings";
        Re_class (if negated then Cs_negate set else set)
    | Some 0x2E -> bump (); Re_any
    | Some 0x5E -> bump (); Re_anchor_start
    | Some 0x24 -> bump (); Re_anchor_end
    | Some 0x5C -> parse_escape_atom ()
    | Some cp -> bump (); Re_char cp
  and parse_escape_atom () =
    bump ();
    match peek () with
    | None -> err "trailing backslash"
    | Some c ->
        bump ();
        (match c with
         | 0x64 -> Re_class (Cs_kind (Sem.Re_digit, false))
         | 0x44 -> Re_class (Cs_kind (Sem.Re_digit, true))
         | 0x77 -> Re_class (Cs_kind (Sem.Re_word, false))
         | 0x57 -> Re_class (Cs_kind (Sem.Re_word, true))
         | 0x73 -> Re_class (Cs_kind (Sem.Re_space, false))
         | 0x53 -> Re_class (Cs_kind (Sem.Re_space, true))
         | 0x62 -> Re_word_boundary true
         | 0x42 -> Re_word_boundary false
         | 0x70 | 0x50 ->
             (* \p{...} atom, incl. property of strings *)
             let negated = c = 0x50 in
             if peek () <> Some 0x7B then
               err "Invalid escape: \\p must be followed by {...}";
             bump ();
             let name_buf = Buffer.create 8 in
             while
               match peek () with
               | Some cp -> cp <> 0x7D
               | None -> false
             do
               J.utf8_encode name_buf cps.(!pos);
               bump ()
             done;
             if peek () <> Some 0x7D then
               err "unterminated Unicode property escape";
             bump ();
             let spec = Buffer.contents name_buf in
             (match property_of_strings_of_name spec with
              | Some pos ->
                  if negated then
                    err
                      ("Invalid property name in \\P{...}: " ^ spec)
                  else Re_class (Cs_property_strings pos)
              | None -> (
                  match EC.property_of_spec spec with
                  | Some ranges ->
                      Re_class (Cs_property (ranges, negated))
                  | None -> err ("Invalid Unicode property: " ^ spec)))
         | 0x6B ->
             (* \k<name> *)
             if peek () <> Some 0x3C then err "invalid \\k escape";
             bump ();
             let name_buf = Buffer.create 8 in
             while
               match peek () with
               | Some cp -> cp <> 0x3E
               | None -> false
             do
               J.utf8_encode name_buf cps.(!pos);
               bump ()
             done;
             if peek () <> Some 0x3E then err "unterminated \\k<name>";
             bump ();
             (match List.assoc_opt (Buffer.contents name_buf)
                      !group_names with
              | Some idx -> Re_backref idx
              | None -> err "invalid named capture referenced")
         | c when c >= 0x31 && c <= 0x39 -> Re_backref (c - 0x30)
         | 0x6E -> Re_char 0x0A
         | 0x72 -> Re_char 0x0D
         | 0x74 -> Re_char 0x09
         | 0x66 -> Re_char 0x0C
         | 0x76 -> Re_char 0x0B
         | 0x30 -> Re_char 0
         | 0x78 -> Re_char (read_hex 2)
         | 0x75 ->
             if peek () = Some 0x7B then begin
               bump ();
               let acc = ref 0 in
               let digits = ref 0 in
               while
                 match peek () with
                 | Some cp -> hex_val cp >= 0
                 | None -> false
               do
                 acc := (!acc lsl 4) lor hex_val cps.(!pos);
                 incr digits;
                 bump ()
               done;
               if !digits = 0 || peek () <> Some 0x7D then
                 err "invalid Unicode escape";
               bump ();
               if !acc > 0x10FFFF then
                 err "Unicode code point out of range";
               Re_char !acc
             end
             else Re_char (read_hex 4)
         | c
           when List.mem c
                  [ 0x5E; 0x24; 0x5C; 0x2E; 0x2A; 0x2B; 0x3F; 0x28;
                    0x29; 0x5B; 0x5D; 0x7B; 0x7D; 0x7C; 0x2F ] ->
             Re_char c
         | _ -> err "invalid escape in v mode pattern")
  in
  let node = parse_alt () in
  if !pos <> n then err "trailing characters in pattern";
  (node, !group_count, List.rev !group_names)

type re_match = {
  rm_start : int;
  rm_end : int;
  rm_captures : (int * int) option list;
  rm_group_names : (string * int) list;
}

(* Backtracking exec with CPS continuation; class atoms try
   every member end longest-first, so quantifiers over
   string classes and alternation preference follow ECMA
   leftmost-first semantics. Flags: i (simple fold via
   EC.fold_cp on chars; class ranges fold-checked at the
   single-cp level), m, s, y sticky, g/d accepted. *)
let re_exec ~flags_text ~start pattern subject =
  match LT.flags_v_of_string flags_text with
  | Error e -> Error e
  | Ok fv -> (
      let flags = fv.LT.fv_base in
      try
        let node, group_count, group_names = re_parse pattern in
        let cps = Sem.utf8_decode subject in
        let len = Array.length cps in
        let steps = ref 0 in
        let captures = Array.make (group_count + 1) None in
        let cp_eq a b =
          a = b || (flags.EC.fl_ignore_case && EC.fold_cp a = EC.fold_cp b)
        in
        let rec matches node i k =
          incr steps;
          if !steps > 2_000_000 then
            raise (Re_error "pattern step budget exceeded");
          match node with
          | Re_empty -> k i
          | Re_char cp -> i < len && cp_eq cps.(i) cp && k (i + 1)
          | Re_any ->
              i < len
              && (flags.EC.fl_dot_all
                  || not (EC.is_line_terminator cps.(i)))
              && k (i + 1)
          | Re_class set ->
              let ends = class_set_ends set cps i in
              let ends =
                if flags.EC.fl_ignore_case && ends = [] && i < len
                then
                  (* folded single-cp retry *)
                  let folded = EC.fold_cp cps.(i) in
                  if folded <> cps.(i)
                     && class_set_member set [| folded |] 0 1
                  then [ i + 1 ]
                  else []
                else ends
              in
              List.exists (fun e -> k e) ends
          | Re_anchor_start ->
              (i = 0
               || (flags.EC.fl_multiline && i > 0
                   && EC.is_line_terminator cps.(i - 1)))
              && k i
          | Re_anchor_end ->
              (i = len
               || (flags.EC.fl_multiline && i < len
                   && EC.is_line_terminator cps.(i)))
              && k i
          | Re_word_boundary positive ->
              let before = i > 0 && EC.is_word cps.(i - 1) in
              let after = i < len && EC.is_word cps.(i) in
              (before <> after) = positive && k i
          | Re_seq nodes ->
              let rec go nodes i =
                match nodes with
                | [] -> k i
                | x :: rest -> matches x i (fun i' -> go rest i')
              in
              go nodes i
          | Re_alt branches ->
              List.exists (fun b -> matches b i k) branches
          | Re_repeat (inner, min, max, greedy) ->
              let rec rep count i =
                let can_more =
                  match max with None -> true | Some m -> count < m
                in
                let try_more () =
                  can_more
                  && matches inner i (fun i' ->
                         if i' = i then count + 1 >= min && k i
                         else rep (count + 1) i')
                in
                let try_done () = count >= min && k i in
                if greedy then try_more () || try_done ()
                else try_done () || try_more ()
              in
              rep 0 i
          | Re_capture (idx, inner) ->
              let saved = captures.(idx) in
              let ok =
                matches inner i (fun i' ->
                    captures.(idx) <- Some (i, i');
                    if k i' then true
                    else (captures.(idx) <- saved; false))
              in
              if not ok then captures.(idx) <- saved;
              ok
          | Re_backref idx -> (
              match
                if idx <= group_count then captures.(idx) else None
              with
              | None -> k i
              | Some (s, e) ->
                  let width = e - s in
                  i + width <= len
                  && (let rec cmp j =
                        j >= width
                        || (cp_eq cps.(i + j) cps.(s + j) && cmp (j + 1))
                      in
                      cmp 0)
                  && k (i + width))
          | Re_lookahead (positive, inner) ->
              let saved = Array.copy captures in
              let hit = matches inner i (fun _ -> true) in
              if hit <> positive then
                Array.blit saved 0 captures 0 (Array.length captures);
              hit = positive && k i
          | Re_lookbehind (positive, inner) ->
              let saved = Array.copy captures in
              let rec try_start s =
                s <= i
                && (matches inner s (fun e -> e = i)
                    || try_start (s + 1))
              in
              let hit = try_start 0 in
              if hit <> positive then
                Array.blit saved 0 captures 0 (Array.length captures);
              hit = positive && k i
        in
        let attempt start =
          Array.fill captures 0 (Array.length captures) None;
          let end_pos = ref None in
          if matches node start (fun e -> end_pos := Some e; true)
          then
            match !end_pos with
            | Some e ->
                Some
                  { rm_start = start; rm_end = e;
                    rm_captures =
                      List.init group_count (fun j -> captures.(j + 1));
                    rm_group_names = group_names }
            | None -> None
          else None
        in
        if flags.EC.fl_sticky then Ok (attempt start)
        else
          let rec search s =
            if s > len then None
            else
              match attempt s with
              | Some _ as hit -> hit
              | None -> search (s + 1)
          in
          Ok (search start)
      with
      | Re_error msg -> Error msg
      | Class_set_error msg -> Error msg)

let re_matches ~flags_text pattern subject =
  match re_exec ~flags_text ~start:0 pattern subject with
  | Ok (Some _) -> Ok true
  | Ok None -> Ok false
  | Error e -> Error e

(* ============================================================
   4. pydantic smart-union exactness tiers

   pydantic-core union_mode='smart' (the v2 default) scores
   every branch: an EXACT type match beats a coercion match
   regardless of declaration order; among exact matches
   left-to-right wins; with no exact match the first
   coercion match wins. Round 11 scored exactness by JSON
   kind only (named models/enums were always "coerced").
   Tiers transcribed from pydantic-core validators:
   - Tier_exact: runtime kind is the declared kind --
     str/string, bool/boolean (bool is NOT exact for int:
     bool is an int subclass, so int|bool given true picks
     bool, and bool|int given 1 picks int), int given an
     integer-spelled JSON number, float given a number with
     fraction/exponent spelling (an integer-spelled number
     is exact for int and only near for float, so
     float|int given 1 picks int), None given null,
     Literal given an equal literal, list/dict containers,
     named enum given one of its wire values, named model
     given an object carrying every required field (and,
     when the model has a Literal discriminator field, the
     matching tag), RootModel given its root kind.
   - Tier_near: subclass/widening acceptance without string
     parsing -- bool for int, integer number for float,
     enum wire value for str (str-enum is a str subclass,
     so str|Enum given a member picks... the enum only if
     declared first among exacts; the str branch is near),
     model object missing only optional fields is exact,
     missing a required field is near (validation decides).
   - Tier_coerced: lax parsing -- numeric/bool strings,
     0/1 for bool, integral float for int is NOT accepted
     in JSON mode (int_from_float), etc.; validation via
     RC.validate_type decides membership.
   - Tier_any: Any/unknown matches everything, never exact.
   Failure: errors from every branch, each tagged with its
   branch index in loc (pydantic loc (field, branch_index)
   for union errors when no branch is a plain T|None). *)

type exactness_tier =
  | Tier_exact
  | Tier_near
  | Tier_coerced
  | Tier_any
  | Tier_no_match

let tier_rank = function
  | Tier_exact -> 0
  | Tier_near -> 1
  | Tier_coerced -> 2
  | Tier_any -> 3
  | Tier_no_match -> 4

let is_integer_spelling text = Sem.number_is_integer text

let is_float_spelling text =
  String.contains text '.' || String.contains text 'e'
  || String.contains text 'E'

(* Discriminator literal of a plan: a field whose type is
   Literal['tag'] / Literal["tag"] with a single option. *)
let plan_discriminator (plan : Sem.codec_plan) =
  List.find_map
    (fun (f : Sem.codec_field) ->
      match RC.strip_wrapper "Literal" (String.trim f.cf_type) with
      | Some inner -> (
          match RC.split_top "," inner with
          | [ single ] -> (
              match RC.unquote single with
              | Some tag -> Some (f.cf_wire, tag)
              | None -> None)
          | _ -> None)
      | None -> None)
    plan.cp_fields

let named_branch_tier name value =
  let plan =
    match Sem.python_codec_plan name with
    | Some _ as p -> p
    | None -> Sem.ts_codec_plan name
  in
  match (plan, value) with
  | None, _ -> Tier_coerced (* unknown named: validation decides *)
  | Some plan, J.String s
    when plan.cp_kind = "enum" || plan.cp_kind = "open_enum" ->
      (* enum wire values ride in cp_methods for open enums;
         closed-enum membership is decided by validation,
         a string is the exact kind either way *)
      ignore s;
      Tier_exact
  | Some plan, J.Object fields
    when plan.cp_kind = "base_model" || plan.cp_kind = "ts_type" ->
      let required_present =
        List.for_all
          (fun (f : Sem.codec_field) ->
            f.cf_optional || f.cf_default <> None
            || List.mem_assoc f.cf_wire fields
            || (match f.cf_python with
                | Some py -> List.mem_assoc py fields
                | None -> false))
          plan.cp_fields
      in
      let tag_ok =
        match plan_discriminator plan with
        | None -> true
        | Some (wire, tag) -> (
            match List.assoc_opt wire fields with
            | Some (J.String s) -> s = tag
            | _ -> false)
      in
      if required_present && tag_ok then Tier_exact
      else if tag_ok then Tier_near
      else Tier_no_match
  | Some plan, _ when plan.cp_kind = "root_model" -> Tier_coerced
  | Some _, _ -> Tier_no_match

let branch_tier branch value =
  let t = String.trim branch in
  let t =
    match RC.strip_wrapper "Annotated" t with
    | Some inner -> (
        match RC.split_top "," inner with
        | first :: _ -> String.trim first
        | [] -> t)
    | None -> t
  in
  match (t, value) with
  | ("Any" | "unknown" | "any" | "JsonValue"), _ -> Tier_any
  | ("None" | "null"), J.Null -> Tier_exact
  | ("None" | "null"), _ -> Tier_no_match
  | ("str" | "string"), J.String _ -> Tier_exact
  | ("str" | "string"), _ -> Tier_no_match
  | ("bool" | "boolean"), J.Bool _ -> Tier_exact
  | ("bool" | "boolean"), J.Number ("0" | "1") -> Tier_coerced
  | ("bool" | "boolean"), J.String _ -> Tier_coerced
  | ("bool" | "boolean"), _ -> Tier_no_match
  | ("int" | "bigint"), J.Number text ->
      if is_integer_spelling text then Tier_exact else Tier_no_match
  | ("int" | "bigint"), J.Bool _ -> Tier_near
  | ("int" | "bigint"), J.String _ -> Tier_coerced
  | ("int" | "bigint"), _ -> Tier_no_match
  | ("float" | "number"), J.Number text ->
      if is_float_spelling text then Tier_exact else Tier_near
  | ("float" | "number"), J.Bool _ -> Tier_near
  | ("float" | "number"), J.String _ -> Tier_coerced
  | ("float" | "number"), _ -> Tier_no_match
  | ("dict" | "object"), J.Object _ -> Tier_exact
  | ("dict" | "object"), _ -> Tier_no_match
  | "list", J.Array _ -> Tier_exact
  | "list", _ -> Tier_no_match
  | _ -> (
      match RC.strip_wrapper "Literal" t with
      | Some inner ->
          let options =
            List.map
              (fun o ->
                match RC.unquote o with Some s -> s | None -> String.trim o)
              (RC.split_top "," inner)
          in
          let hit =
            match value with
            | J.String s -> List.mem s options
            | J.Number text -> List.mem text options
            | J.Bool b -> List.mem (string_of_bool b) options
            | J.Null -> List.mem "None" options
            | _ -> false
          in
          if hit then Tier_exact else Tier_no_match
      | None -> (
          match
            ( RC.strip_wrapper "list" t, RC.strip_angle "Array" t,
              RC.strip_wrapper "set" t, RC.strip_wrapper "dict" t,
              RC.strip_angle "Record" t, RC.strip_wrapper "tuple" t )
          with
          | Some _, _, _, _, _, _ | _, Some _, _, _, _, _
          | _, _, Some _, _, _, _ | _, _, _, _, _, Some _ -> (
              match value with
              | J.Array _ -> Tier_exact
              | _ -> Tier_no_match)
          | _, _, _, Some _, _, _ | _, _, _, _, Some _, _ -> (
              match value with
              | J.Object _ -> Tier_exact
              | _ -> Tier_no_match)
          | None, None, None, None, None, None ->
              if String.length t >= 2
                 && String.sub t (String.length t - 2) 2 = "[]"
              then
                match value with
                | J.Array _ -> Tier_exact
                | _ -> Tier_no_match
              else if RC.unquote t <> None then
                (* quoted literal type "tag" *)
                match (RC.unquote t, value) with
                | Some tag, J.String s when s = tag -> Tier_exact
                | _ -> Tier_no_match
              else named_branch_tier t value))

type smart_choice = {
  sc_index : int; (* -1 when no branch validated *)
  sc_branch : string;
  sc_tier : exactness_tier;
  sc_value : J.t option; (* validated/coerced value *)
  sc_errors : RC.py_error list;
}

(* Smart choice: validate every branch, then pick the
   lowest (tier_rank, index) among validating branches.
   A branch scored Tier_no_match that nevertheless
   validates (validation is authoritative) competes at
   Tier_coerced. *)
let smart_union_choose2 ~depth ~loc branches value =
  let evaluated =
    List.mapi
      (fun i branch ->
        ( i, branch, branch_tier branch value,
          RC.validate_type ~depth:(depth + 1) ~loc branch value ))
      branches
  in
  let validating =
    List.filter_map
      (fun (i, branch, tier, result) ->
        match result with
        | Ok v ->
            let tier =
              if tier = Tier_no_match then Tier_coerced else tier
            in
            Some (tier_rank tier, i, branch, tier, v)
        | Error _ -> None)
      evaluated
  in
  match
    List.sort
      (fun (r1, i1, _, _, _) (r2, i2, _, _, _) ->
        match compare r1 r2 with 0 -> compare i1 i2 | c -> c)
      validating
  with
  | (_, i, branch, tier, v) :: _ ->
      { sc_index = i; sc_branch = branch; sc_tier = tier;
        sc_value = Some v; sc_errors = [] }
  | [] ->
      (* T | None collapse: report the single non-None
         branch's errors at the field loc, as pydantic does *)
      let non_none =
        List.filter
          (fun (_, b, _, _) ->
            let b = String.trim b in
            b <> "None" && b <> "null")
          evaluated
      in
      let errors =
        match non_none with
        | [ (_, _, _, Error es) ] -> es
        | _ ->
            List.concat_map
              (fun (i, _, _, result) ->
                match result with
                | Error es ->
                    List.map
                      (fun (e : RC.py_error) ->
                        { e with
                          RC.pe_loc =
                            loc @ [ string_of_int i ]
                            @ List.filter
                                (fun part ->
                                  not (List.mem part loc))
                                e.RC.pe_loc })
                      es
                | Ok _ -> [])
              evaluated
      in
      { sc_index = -1; sc_branch = ""; sc_tier = Tier_no_match;
        sc_value = None; sc_errors = errors }

let validate_type_smart2 ~depth ~loc type_expr value =
  let branches = RC.split_top "|" (String.trim type_expr) in
  if List.length branches <= 1 then
    RC.validate_type ~depth ~loc type_expr value
  else
    let choice = smart_union_choose2 ~depth ~loc branches value in
    match choice.sc_value with
    | Some v -> Ok v
    | None -> Error choice.sc_errors

(* ============================================================
   5. pydantic absent-type validators, strict grammars

   Round 11 accepted lax shapes. Below: the grammars
   pydantic-core actually applies (url crate, uuid crate,
   speedate, rust_decimal, std IpAddr) with normalized
   outputs, so a future schema introducing these types gets
   core-faithful acceptance AND the parsed value. Error
   wording still comes from the round-10 catalog. *)

let is_digit c = c >= '0' && c <= '9'
let is_alpha c = (c >= 'a' && c <= 'z') || (c >= 'A' && c <= 'Z')
let is_hex c = is_digit c || (c >= 'a' && c <= 'f') || (c >= 'A' && c <= 'F')

let all_chars pred s =
  let ok = ref true in
  String.iter (fun c -> if not (pred c) then ok := false) s;
  !ok

let starts_with prefix s =
  let pl = String.length prefix in
  String.length s >= pl && String.sub s 0 pl = prefix

let ends_with suffix s =
  let sl = String.length suffix and n = String.length s in
  n >= sl && String.sub s (n - sl) sl = suffix

(* ---- UUID: canonical hyphenated lowercase output, version
   and variant extraction; braces and urn:uuid: accepted,
   bare 32 hex accepted, mixed hyphenation rejected. ---- *)
type uuid_parts = {
  uuid_canonical : string;
  uuid_version : int;
  uuid_variant : string; (* ncs | rfc4122 | microsoft | future *)
}

let parse_uuid s =
  let lower = String.lowercase_ascii s in
  let body =
    if starts_with "urn:uuid:" lower then
      String.sub s 9 (String.length s - 9)
    else if String.length s >= 2 && s.[0] = '{'
            && s.[String.length s - 1] = '}'
    then String.sub s 1 (String.length s - 2)
    else s
  in
  let bare =
    if String.length body = 36
       && body.[8] = '-' && body.[13] = '-' && body.[18] = '-'
       && body.[23] = '-'
    then String.concat "" (String.split_on_char '-' body)
    else if String.length body = 32 then body
    else ""
  in
  if String.length bare = 32 && all_chars is_hex bare then
    let bare = String.lowercase_ascii bare in
    let canonical =
      String.concat "-"
        [ String.sub bare 0 8; String.sub bare 8 4;
          String.sub bare 12 4; String.sub bare 16 4;
          String.sub bare 20 12 ]
    in
    let version =
      let c = bare.[12] in
      if is_digit c then Char.code c - Char.code '0'
      else Char.code c - Char.code 'a' + 10
    in
    let variant =
      match bare.[16] with
      | '0' | '1' | '2' | '3' | '4' | '5' | '6' | '7' -> "ncs"
      | '8' | '9' | 'a' | 'b' -> "rfc4122"
      | 'c' | 'd' -> "microsoft"
      | _ -> "future"
    in
    Some { uuid_canonical = canonical; uuid_version = version;
           uuid_variant = variant }
  else None

(* ---- URL (url crate shape): scheme grammar, authority
   with userinfo/host/port, host = domain labels | IPv4 |
   [IPv6], port 0..65535, percent-encoding well-formed,
   no spaces/controls; http/https/ws/wss/ftp require a
   host; max length 2083 (pydantic AnyUrl). ---- *)
type url_parts = {
  url_scheme : string;
  url_username : string;
  url_password : string option;
  url_host : string option;
  url_port : int option;
  url_path : string;
  url_query : string option;
  url_fragment : string option;
}

let valid_percent_encoding s =
  let n = String.length s in
  let rec go i =
    if i >= n then true
    else if s.[i] = '%' then
      i + 2 < n && is_hex s.[i + 1] && is_hex s.[i + 2] && go (i + 3)
    else go (i + 1)
  in
  go 0

let valid_ipv4 s =
  match String.split_on_char '.' s with
  | [ a; b; c; d ] ->
      List.for_all
        (fun part ->
          part <> "" && all_chars is_digit part
          && (part = "0" || part.[0] <> '0')
          && int_of_string part <= 255)
        [ a; b; c; d ]
  | _ -> false

let valid_ipv6 s =
  (* groups of 1-4 hex, at most one :: compression, optional
     trailing IPv4; zone ids rejected (url crate). *)
  if String.contains s '%' then false
  else
    let has_double =
      let rec find i =
        i + 1 < String.length s
        && ((s.[i] = ':' && s.[i + 1] = ':') || find (i + 1))
      in
      find 0
    in
    let groups =
      String.split_on_char ':' s
      |> List.filter (fun g -> g <> "")
    in
    let group_ok g =
      if String.contains g '.' then valid_ipv4 g
      else String.length g <= 4 && all_chars is_hex g
    in
    List.for_all group_ok groups
    && (if has_double then List.length groups <= 7
        else List.length groups = 8
             || (List.length groups = 7
                 && List.exists (fun g -> String.contains g '.')
                      groups))

let valid_domain s =
  s <> "" && String.length s <= 253
  && List.for_all
       (fun label ->
         label <> "" && String.length label <= 63
         && label.[0] <> '-' && label.[String.length label - 1] <> '-'
         && all_chars
              (fun c -> is_alpha c || is_digit c || c = '-' || c = '_')
              label)
       (String.split_on_char '.' s)

let parse_url s =
  if String.length s > 2083 then Error "url_too_long"
  else if not (valid_percent_encoding s) then Error "url_parsing"
  else if String.exists (fun c -> c <= ' ' || c = '\x7f') s then
    Error "url_parsing"
  else
    match String.index_opt s ':' with
    | None -> Error "url_parsing"
    | Some colon ->
        let scheme =
          String.lowercase_ascii (String.sub s 0 colon)
        in
        let rest =
          String.sub s (colon + 1) (String.length s - colon - 1)
        in
        if scheme = "" || not (is_alpha scheme.[0])
           || not
                (all_chars
                   (fun c ->
                     is_alpha c || is_digit c || c = '+' || c = '-'
                     || c = '.')
                   scheme)
        then Error "url_parsing"
        else
          let host_required =
            List.mem scheme [ "http"; "https"; "ws"; "wss"; "ftp" ]
          in
          let fragment, rest =
            match String.index_opt rest '#' with
            | Some i ->
                ( Some
                    (String.sub rest (i + 1)
                       (String.length rest - i - 1)),
                  String.sub rest 0 i )
            | None -> (None, rest)
          in
          let query, rest =
            match String.index_opt rest '?' with
            | Some i ->
                ( Some
                    (String.sub rest (i + 1)
                       (String.length rest - i - 1)),
                  String.sub rest 0 i )
            | None -> (None, rest)
          in
          if starts_with "//" rest then
            let after = String.sub rest 2 (String.length rest - 2) in
            let authority, path =
              match String.index_opt after '/' with
              | Some i ->
                  ( String.sub after 0 i,
                    String.sub after i (String.length after - i) )
              | None -> (after, "")
            in
            let username, password, hostport =
              match String.rindex_opt authority '@' with
              | Some at ->
                  let userinfo = String.sub authority 0 at in
                  let hp =
                    String.sub authority (at + 1)
                      (String.length authority - at - 1)
                  in
                  (match String.index_opt userinfo ':' with
                   | Some c ->
                       ( String.sub userinfo 0 c,
                         Some
                           (String.sub userinfo (c + 1)
                              (String.length userinfo - c - 1)),
                         hp )
                   | None -> (userinfo, None, hp))
              | None -> ("", None, authority)
            in
            let host, port =
              if starts_with "[" hostport then
                match String.index_opt hostport ']' with
                | Some close ->
                    let h = String.sub hostport 1 (close - 1) in
                    let tail =
                      String.sub hostport (close + 1)
                        (String.length hostport - close - 1)
                    in
                    if tail = "" then (Some h, None)
                    else if starts_with ":" tail then
                      ( Some h,
                        Some
                          (String.sub tail 1
                             (String.length tail - 1)) )
                    else (None, None)
                | None -> (None, None)
              else
                match String.rindex_opt hostport ':' with
                | Some c ->
                    ( Some (String.sub hostport 0 c),
                      Some
                        (String.sub hostport (c + 1)
                           (String.length hostport - c - 1)) )
                | None -> (Some hostport, None)
            in
            let port_value =
              match port with
              | None -> Ok None
              | Some "" -> Ok None
              | Some p ->
                  if all_chars is_digit p then
                    let v = int_of_string p in
                    if v <= 65535 then Ok (Some v)
                    else Error "url_parsing"
                  else Error "url_parsing"
            in
            let host_ok =
              match host with
              | None -> false
              | Some "" -> not host_required
              | Some h ->
                  valid_ipv4 h || valid_ipv6 h || valid_domain h
            in
            (match port_value with
             | Error e -> Error e
             | Ok port ->
                 if host_ok then
                   Ok
                     { url_scheme = scheme; url_username = username;
                       url_password = password; url_host = host;
                       url_port = port;
                       url_path = (if path = "" then "/" else path);
                       url_query = query; url_fragment = fragment }
                 else Error "url_parsing")
          else if host_required then Error "url_parsing"
          else
            Ok
              { url_scheme = scheme; url_username = "";
                url_password = None; url_host = None; url_port = None;
                url_path = rest; url_query = query;
                url_fragment = fragment }

(* ---- date/datetime/time with epoch arithmetic (speedate
   grammars; civil-from-days algorithm). ---- *)
let days_from_civil y m d =
  let y = if m <= 2 then y - 1 else y in
  let era = if y >= 0 then y else y - 399 in
  let era = era / 400 in
  let yoe = y - era * 400 in
  let mp = if m > 2 then m - 3 else m + 9 in
  let doy = (153 * mp + 2) / 5 + d - 1 in
  let doe = yoe * 365 + yoe / 4 - yoe / 100 + doy in
  era * 146097 + doe - 719468

let civil_from_days z =
  let z = z + 719468 in
  let era = if z >= 0 then z else z - 146096 in
  let era = era / 146097 in
  let doe = z - era * 146097 in
  let yoe = (doe - doe / 1460 + doe / 36524 - doe / 146096) / 365 in
  let y = yoe + era * 400 in
  let doy = doe - (365 * yoe + yoe / 4 - yoe / 100) in
  let mp = (5 * doy + 2) / 153 in
  let d = doy - (153 * mp + 2) / 5 + 1 in
  let m = if mp < 10 then mp + 3 else mp - 9 in
  ((if m <= 2 then y + 1 else y), m, d)

let leap_year y = y mod 4 = 0 && (y mod 100 <> 0 || y mod 400 = 0)

let days_in_month y m =
  match m with
  | 2 -> if leap_year y then 29 else 28
  | 4 | 6 | 9 | 11 -> 30
  | _ -> 31

let parse_date_parts s =
  match String.split_on_char '-' s with
  | [ y; m; d ]
    when String.length y = 4 && String.length m = 2
         && String.length d = 2 && all_chars is_digit y
         && all_chars is_digit m && all_chars is_digit d ->
      let yi = int_of_string y and mi = int_of_string m in
      let di = int_of_string d in
      if yi >= 1 && mi >= 1 && mi <= 12 && di >= 1
         && di <= days_in_month yi mi
      then Some (yi, mi, di)
      else None
  | _ -> None

type time_parts = {
  tp_hour : int;
  tp_minute : int;
  tp_second : int;
  tp_micro : int;
  tp_offset_minutes : int option; (* None = naive *)
}

let parse_time_parts s =
  let offset, core =
    let n = String.length s in
    if n > 0 && (s.[n - 1] = 'Z' || s.[n - 1] = 'z') then
      (Some 0, String.sub s 0 (n - 1))
    else
      (* trailing +HH:MM / -HH:MM / +HHMM / +HH *)
      let sign_at =
        let rec find i =
          if i >= n then None
          else if s.[i] = '+' || s.[i] = '-' then Some i
          else find (i + 1)
        in
        find 0
      in
      match sign_at with
      | Some i when i > 0 ->
          let sign = if s.[i] = '-' then -1 else 1 in
          let off = String.sub s (i + 1) (n - i - 1) in
          let digits =
            String.concat "" (String.split_on_char ':' off)
          in
          if (String.length digits = 2 || String.length digits = 4)
             && all_chars is_digit digits
          then
            let hh = int_of_string (String.sub digits 0 2) in
            let mm =
              if String.length digits = 4 then
                int_of_string (String.sub digits 2 2)
              else 0
            in
            if hh <= 23 && mm <= 59 then
              (Some (sign * ((hh * 60) + mm)), String.sub s 0 i)
            else (None, s)
          else (None, s)
      | _ -> (None, s)
  in
  let core, micro =
    match String.index_opt core '.' with
    | Some i ->
        let frac =
          String.sub core (i + 1) (String.length core - i - 1)
        in
        if frac <> "" && all_chars is_digit frac then
          let padded =
            let f =
              if String.length frac > 6 then String.sub frac 0 6
              else frac
            in
            f ^ String.make (6 - String.length f) '0'
          in
          (String.sub core 0 i, int_of_string padded)
        else (core, -1)
    | None -> (core, 0)
  in
  if micro < 0 then None
  else
    match String.split_on_char ':' core with
    | [ h; m ] | [ h; m; _ ] as parts
      when List.for_all
             (fun p -> String.length p = 2 && all_chars is_digit p)
             parts ->
        let hh = int_of_string h and mm = int_of_string m in
        let ss =
          match parts with
          | [ _; _; sec ] -> int_of_string sec
          | _ -> 0
        in
        (* speedate rejects leap second 60 for time/datetime *)
        if hh <= 23 && mm <= 59 && ss <= 59 then
          Some
            { tp_hour = hh; tp_minute = mm; tp_second = ss;
              tp_micro = micro; tp_offset_minutes = offset }
        else None
    | _ -> None

type datetime_parts = {
  dt_date : int * int * int;
  dt_time : time_parts;
  dt_epoch_seconds : int64 option; (* Some when aware *)
}

let parse_datetime s =
  let sep =
    let rec find i =
      if i >= String.length s then None
      else if s.[i] = 'T' || s.[i] = 't' || s.[i] = ' '
              || s.[i] = '_'
      then Some i
      else find (i + 1)
    in
    find 0
  in
  match sep with
  | None -> None
  | Some i -> (
      let date_part = String.sub s 0 i in
      let time_part =
        String.sub s (i + 1) (String.length s - i - 1)
      in
      match (parse_date_parts date_part, parse_time_parts time_part) with
      | Some ((y, m, d) as date), Some time ->
          let epoch =
            match time.tp_offset_minutes with
            | None -> None
            | Some offset ->
                let days = days_from_civil y m d in
                Some
                  (Int64.sub
                     (Int64.add
                        (Int64.mul (Int64.of_int days) 86400L)
                        (Int64.of_int
                           ((time.tp_hour * 3600)
                            + (time.tp_minute * 60) + time.tp_second)))
                     (Int64.of_int (offset * 60)))
          in
          Some { dt_date = date; dt_time = time;
                 dt_epoch_seconds = epoch }
      | _ -> None)

(* ---- Decimal exact tuple (rust_decimal): sign, coefficient
   digits, scale; exponent notation folds into scale;
   max_digits / max_places / whole_digits checks. ---- *)
type decimal_parts = {
  dec_negative : bool;
  dec_digits : string; (* coefficient, no leading zeros *)
  dec_scale : int; (* digits after the point, may be < 0 *)
}

let parse_decimal s =
  let s = String.trim s in
  let negative, s =
    if starts_with "-" s then
      (true, String.sub s 1 (String.length s - 1))
    else if starts_with "+" s then
      (false, String.sub s 1 (String.length s - 1))
    else (false, s)
  in
  let mantissa, exponent =
    let rec find i =
      if i >= String.length s then None
      else if s.[i] = 'e' || s.[i] = 'E' then Some i
      else find (i + 1)
    in
    match find 0 with
    | Some i -> (
        let exp_text =
          String.sub s (i + 1) (String.length s - i - 1)
        in
        match int_of_string_opt exp_text with
        | Some e -> (String.sub s 0 i, e)
        | None -> (s, 0))
    | None -> (s, 0)
  in
  let int_part, frac_part =
    match String.split_on_char '.' mantissa with
    | [ i ] -> (i, "")
    | [ i; f ] -> (i, f)
    | _ -> ("", "")
  in
  if (int_part = "" && frac_part = "")
     || not (all_chars is_digit int_part)
     || not (all_chars is_digit frac_part)
  then None
  else
    let digits_raw = int_part ^ frac_part in
    let rec strip i =
      if i < String.length digits_raw - 1 && digits_raw.[i] = '0'
      then strip (i + 1)
      else i
    in
    let digits =
      String.sub digits_raw (strip 0)
        (String.length digits_raw - strip 0)
    in
    Some
      { dec_negative = negative && digits <> "0";
        dec_digits = digits;
        dec_scale = String.length frac_part - exponent }

let decimal_checks ?max_digits ?max_places ?whole_digits dec =
  let total = String.length dec.dec_digits in
  let places = max 0 dec.dec_scale in
  let whole = max 0 (total - dec.dec_scale) in
  let check limit value typ =
    match limit with
    | Some limit when value > limit -> Some typ
    | _ -> None
  in
  match check max_digits total "decimal_max_digits" with
  | Some _ as e -> e
  | None -> (
      match check max_places places "decimal_max_places" with
      | Some _ as e -> e
      | None -> check whole_digits whole "decimal_whole_digits")

(* ---- complex grammar: [real] (+|-) imag j, imag j, real;
   underscores between digits allowed (Python literal
   shape), inf/nan spellings accepted by float(). ---- *)
let parse_complex s =
  let s = String.trim s in
  let lower = String.lowercase_ascii s in
  let is_number_text t =
    let t = String.concat "" (String.split_on_char '_' t) in
    match float_of_string_opt t with Some _ -> true | None -> false
  in
  if ends_with "j" lower then
    let body = String.sub s 0 (String.length s - 1) in
    if body = "" || body = "+" || body = "-" then Some (0.0, 1.0)
    else
      (* split at the last + or - that is not an exponent sign *)
      let split =
        let rec find i =
          if i <= 0 then None
          else if (body.[i] = '+' || body.[i] = '-')
                  && body.[i - 1] <> 'e' && body.[i - 1] <> 'E'
          then Some i
          else find (i - 1)
        in
        find (String.length body - 1)
      in
      match split with
      | Some i ->
          let real = String.sub body 0 i in
          let imag =
            String.sub body i (String.length body - i)
          in
          let imag =
            if imag = "+" then "1" else if imag = "-" then "-1"
            else imag
          in
          if is_number_text real && is_number_text imag then
            Some (float_of_string real, float_of_string imag)
          else None
      | None ->
          if is_number_text body then
            Some (0.0, float_of_string body)
          else None
  else if is_number_text s then Some (float_of_string s, 0.0)
  else None

(* ---- timedelta ISO 8601 duration (speedate): P..DT..H..M..S
   and the HH:MM:SS fallback; total microseconds. ---- *)
let parse_timedelta_micros s =
  let s = String.trim s in
  let negative, s =
    if starts_with "-" s then
      (true, String.sub s 1 (String.length s - 1))
    else (false, s)
  in
  let total =
    if starts_with "P" s || starts_with "p" s then
      let body = String.sub s 1 (String.length s - 1) in
      let date_part, time_part =
        match String.index_opt body 'T' with
        | Some i ->
            ( String.sub body 0 i,
              String.sub body (i + 1) (String.length body - i - 1) )
        | None -> (body, "")
      in
      let scan part units =
        (* sequence of <number><unit> *)
        let rec go i acc =
          if i >= String.length part then Some acc
          else
            let j = ref i in
            while !j < String.length part && is_digit part.[!j] do
              incr j
            done;
            if !j = i || !j >= String.length part then None
            else
              let value =
                int_of_string (String.sub part i (!j - i))
              in
              match List.assoc_opt part.[!j] units with
              | Some factor -> go (!j + 1) (acc + (value * factor))
              | None -> None
        in
        go 0 0
      in
      match
        ( scan date_part
            [ ('W', 7 * 86400); ('D', 86400) ],
          scan time_part [ ('H', 3600); ('M', 60); ('S', 1) ] )
      with
      | Some d, Some t -> Some (Int64.of_int ((d + t) * 1_000_000))
      | _ -> None
    else
      match parse_time_parts s with
      | Some t when t.tp_offset_minutes = None ->
          Some
            (Int64.add
               (Int64.of_int
                  (((t.tp_hour * 3600) + (t.tp_minute * 60)
                    + t.tp_second)
                   * 1_000_000))
               (Int64.of_int t.tp_micro))
      | _ -> None
  in
  match total with
  | Some v -> Some (if negative then Int64.neg v else v)
  | None -> None

(* Validator entry: strict grammars above, catalog wording,
   normalized value returned (canonical uuid, epoch-aware
   datetime kept as source, decimal kept as source). *)
let validate_absent_type2 ~loc type_name value =
  let err typ ?ctx () =
    Error [ RC.make_error ~loc ~typ ~input:value ?ctx () ]
  in
  match (type_name, value) with
  | ("AnyUrl" | "HttpUrl" | "Url"), J.String s -> (
      match parse_url s with
      | Ok parts ->
          if (type_name = "HttpUrl"
              && not (List.mem parts.url_scheme [ "http"; "https" ]))
          then
            err "url_scheme"
              ~ctx:[ ("expected_schemes", "'http' or 'https'") ] ()
          else Ok value
      | Error "url_too_long" ->
          err "url_too_long" ~ctx:[ ("max_length", "2083") ] ()
      | Error _ ->
          err "url_parsing"
            ~ctx:[ ("error", "relative URL without a base") ] ())
  | ("AnyUrl" | "HttpUrl" | "Url"), _ -> err "url_type" ()
  | "UUID", J.String s -> (
      match parse_uuid s with
      | Some parts -> Ok (J.String parts.uuid_canonical)
      | None ->
          err "uuid_parsing"
            ~ctx:
              [ ( "error",
                  "invalid length: expected length 32 for simple \
                   format, found " ^ string_of_int (String.length s) )
              ]
            ())
  | "UUID", _ -> err "uuid_type" ()
  | "date", J.String s -> (
      match parse_date_parts s with
      | Some _ -> Ok value
      | None ->
          if parse_datetime s <> None then
            err "date_from_datetime_parsing" ()
          else err "date_parsing" ())
  | "date", _ -> err "date_type" ()
  | "datetime", J.String s -> (
      match parse_datetime s with
      | Some _ -> Ok value
      | None ->
          if parse_date_parts s <> None then
            err "datetime_from_date_parsing" ()
          else err "datetime_parsing" ())
  | "datetime", J.Number _ -> Ok value (* unix timestamp, lax *)
  | "datetime", _ -> err "datetime_type" ()
  | "time", J.String s -> (
      match parse_time_parts s with
      | Some _ -> Ok value
      | None -> err "time_parsing" ())
  | "time", _ -> err "time_type" ()
  | "Decimal", J.Number text -> (
      match parse_decimal text with
      | Some _ -> Ok value
      | None -> err "decimal_parsing" ())
  | "Decimal", J.String s -> (
      match parse_decimal s with
      | Some _ -> Ok value
      | None -> err "decimal_parsing" ())
  | "Decimal", _ -> err "decimal_type" ()
  | "complex", J.Number _ -> Ok value
  | "complex", J.String s -> (
      match parse_complex s with
      | Some _ -> Ok value
      | None -> err "complex_str_parsing" ())
  | "complex", _ -> err "complex_type" ()
  | "timedelta", J.String s -> (
      match parse_timedelta_micros s with
      | Some _ -> Ok value
      | None -> err "time_delta_parsing" ())
  | "timedelta", J.Number _ -> Ok value (* seconds, lax *)
  | "timedelta", _ -> err "time_delta_type" ()
  | "IPv4Address", J.String s ->
      if valid_ipv4 s then Ok value else err "value_error" ()
  | "IPv6Address", J.String s ->
      if valid_ipv6 s then Ok value else err "value_error" ()
  | ("IPv4Address" | "IPv6Address"), _ -> err "value_error" ()
  | "bytes", J.String _ -> Ok value
  | "bytes", _ -> err "bytes_type" ()
  | "Callable", _ -> err "callable_type" ()
  | _ -> LT.validate_absent_type ~loc type_name value

(* ============================================================
   6. ts_number exact-number semantics on source text

   The 11 round-8 ts_number (float) fields resolved in
   round 9 (5 exact integers, 3 double, 3 arbitrary) keep
   their OCaml float labels pending the integrator retype
   (contract), so the live semantics here operate on the
   JSON source text, which Codex_json preserves exactly:
   grammar validation, arbitrary-precision decimal compare
   and normalization, integer range proofs per precision,
   and double-rounding exactness (whether the float field
   can hold the wire value without loss). *)

type exact_number = {
  en_negative : bool;
  en_digits : string; (* coefficient, no leading/trailing zeros *)
  en_exponent : int;
    (* value = digits * 10^exponent, digits as integer text *)
}

(* Strict JSON number grammar (RFC 8259 section 6). *)
let parse_exact_number text =
  let n = String.length text in
  let i = ref 0 in
  let negative =
    if !i < n && text.[!i] = '-' then (incr i; true) else false
  in
  let int_start = !i in
  if !i < n && text.[!i] = '0' then incr i
  else
    while !i < n && is_digit text.[!i] do
      incr i
    done;
  let int_part = String.sub text int_start (!i - int_start) in
  let frac_part =
    if !i < n && text.[!i] = '.' then begin
      incr i;
      let start = !i in
      while !i < n && is_digit text.[!i] do
        incr i
      done;
      String.sub text start (!i - start)
    end
    else ""
  in
  let exponent =
    if !i < n && (text.[!i] = 'e' || text.[!i] = 'E') then begin
      incr i;
      let sign =
        if !i < n && text.[!i] = '-' then (incr i; -1)
        else if !i < n && text.[!i] = '+' then (incr i; 1)
        else 1
      in
      let start = !i in
      while !i < n && is_digit text.[!i] do
        incr i
      done;
      if !i = start then None
      else
        match
          int_of_string_opt (String.sub text start (!i - start))
        with
        | Some e -> Some (sign * e)
        | None -> None
    end
    else Some 0
  in
  match exponent with
  | None -> None
  | Some exponent ->
      if !i <> n || int_part = ""
         || (String.length int_part > 1 && int_part.[0] = '0')
         || (String.contains text '.' && frac_part = "")
      then None
      else
        let digits_raw = int_part ^ frac_part in
        let exponent = exponent - String.length frac_part in
        (* strip leading zeros *)
        let rec strip_lead k =
          if k < String.length digits_raw - 1
             && digits_raw.[k] = '0'
          then strip_lead (k + 1)
          else k
        in
        let lead = strip_lead 0 in
        let digits =
          String.sub digits_raw lead
            (String.length digits_raw - lead)
        in
        (* strip trailing zeros into the exponent *)
        let rec strip_trail k exp =
          if k > 1 && digits.[k - 1] = '0' then
            strip_trail (k - 1) (exp + 1)
          else (k, exp)
        in
        let keep, exponent =
          strip_trail (String.length digits) exponent
        in
        let digits = String.sub digits 0 keep in
        Some
          { en_negative = negative && digits <> "0";
            en_digits = digits; en_exponent = exponent }

let exact_number_is_zero en = en.en_digits = "0"
let exact_number_is_integer en =
  exact_number_is_zero en || en.en_exponent >= 0

(* Magnitude order: adjusted exponent (position of the most
   significant digit), then digit text padded. *)
let exact_number_compare a b =
  if exact_number_is_zero a && exact_number_is_zero b then 0
  else if a.en_negative <> b.en_negative then
    if a.en_negative then -1 else 1
  else
    let adj en =
      String.length en.en_digits + en.en_exponent
    in
    let mag =
      match compare (adj a) (adj b) with
      | 0 ->
          let la = String.length a.en_digits in
          let lb = String.length b.en_digits in
          let pad s len = s ^ String.make (len - String.length s) '0' in
          String.compare (pad a.en_digits (max la lb))
            (pad b.en_digits (max la lb))
      | c -> c
    in
    if a.en_negative then -mag else mag

let exact_number_equal a b = exact_number_compare a b = 0

(* Canonical rendering: plain decimal when the exponent is
   small, scientific otherwise (serde_json Number Display
   keeps the stored spelling; this is the normalized form
   for comparison, not a wire rewrite). *)
let exact_number_to_string en =
  if exact_number_is_zero en then "0"
  else
    let sign = if en.en_negative then "-" else "" in
    let digits = en.en_digits in
    let point = String.length digits + en.en_exponent in
    if en.en_exponent >= 0 && point <= 21 then
      sign ^ digits ^ String.make en.en_exponent '0'
    else if point > 0 && point <= 21 then
      sign
      ^ String.sub digits 0 point
      ^ "."
      ^ String.sub digits point (String.length digits - point)
    else if point <= 0 && point >= -6 then
      sign ^ "0." ^ String.make (-point) '0' ^ digits
    else
      let mantissa =
        if String.length digits = 1 then digits
        else
          String.sub digits 0 1 ^ "."
          ^ String.sub digits 1 (String.length digits - 1)
      in
      sign ^ mantissa ^ "e"
      ^ string_of_int (point - 1)

(* Integer range proof per resolved precision, on exact
   text: uint32 0..4294967295, int64 -2^63..2^63-1,
   uint64 0..2^64-1. Bounds as exact numbers. *)
let exact_of_int_text text =
  match parse_exact_number text with
  | Some en -> en
  | None -> { en_negative = false; en_digits = "0"; en_exponent = 0 }

let precision_bounds = function
  | "uint32" -> Some ("0", "4294967295")
  | "int64" -> Some ("-9223372036854775808", "9223372036854775807")
  | "uint64" -> Some ("0", "18446744073709551615")
  | _ -> None

let exact_number_in_precision precision en =
  match precision_bounds precision with
  | None -> true (* double / arbitrary: any JSON number *)
  | Some (lo, hi) ->
      exact_number_is_integer en
      && exact_number_compare en (exact_of_int_text lo) >= 0
      && exact_number_compare en (exact_of_int_text hi) <= 0

(* Double exactness: the float (ts_number) field holds the
   wire value exactly iff the value is an integer with
   |x| <= 2^53, or a dyadic rational whose coefficient fits
   53 bits after removing factors of 2 and 5 from the
   decimal exponent. Conservative exact check via the
   parsed double rendered back at 17 significant digits and
   compared as exact numbers after shortest-round-trip
   trimming: equal normalized forms iff exact. *)
let double_holds_exactly text =
  match parse_exact_number text with
  | None -> false
  | Some en ->
      if exact_number_is_zero en then true
      else
        match float_of_string_opt text with
        | None -> false
        | Some f ->
            if f = 0.0 then false (* underflow to zero *)
            else
              (* shortest repr that round-trips, %.15g..%.17g *)
              let rec try_precision p =
                if p > 17 then None
                else
                  let rendered =
                    Printf.sprintf "%.*g" p f
                  in
                  if float_of_string rendered = f then
                    Some rendered
                  else try_precision (p + 1)
              in
              (match try_precision 15 with
               | None -> false
               | Some rendered -> (
                   match parse_exact_number rendered with
                   | Some back -> exact_number_equal en back
                   | None -> false))

(* Per-site live decode/encode over the round-11 registry:
   decode validates the wire number against the resolved
   precision exactly (never via float) and reports whether
   the current float label would lose it; encode renders
   the retyped value back to wire text. *)
type ts_number_decode = {
  tnd_site : LT.ts_number_site;
  tnd_exact : exact_number;
  tnd_float_lossy : bool;
}

let ts_number_decode_site site value =
  match value with
  | J.Number text -> (
      match parse_exact_number text with
      | None -> Error ("invalid JSON number: " ^ text)
      | Some en ->
          if exact_number_in_precision site.LT.tns_precision en
          then
            Ok
              { tnd_site = site; tnd_exact = en;
                tnd_float_lossy = not (double_holds_exactly text) }
          else
            Error
              ("number out of range for " ^ site.LT.tns_precision
               ^ ": " ^ text))
  | _ -> Error "expected a JSON number"

let ts_number_encode_site site en =
  if exact_number_in_precision site.LT.tns_precision en then
    Ok (J.Number (exact_number_to_string en))
  else
    Error
      ("number out of range for " ^ site.LT.tns_precision)

let ts_number_sites_live = LT.ts_number_sites

(* ============================================================
   7. Precision corners (serde_json / BTreeMap / Ryu)

   - serde_json::Value equality is representation-sensitive
     for numbers: Number(1) (i64) <> Number(1.0) (f64),
     Number(-0.0) <> Number(0.0) is false (f64 equality),
     but 1e2 (f64 100.0) <> 100 (i64). Object equality is
     key-set based (preserve_order off: BTreeMap, so order
     irrelevant); duplicate keys on parse keep the LAST.
   - BTreeMap<String,_> iteration is byte-lexicographic
     (Rust String Ord = byte order = code-point order for
     UTF-8), which is OCaml String.compare on the same
     bytes.
   - f64 Display/serialization uses Ryu shortest
     round-trip with a trailing .0 for integral values in
     JSON (serde_json writes 1.0, not 1); exponent form
     below 1e-4 / at 1e16 in Ryu's JSON mode shape.
   - i64/u64 boundaries ride as source text in Codex_json,
     so 2^53+1 and u64 max survive; float conversion is
     the only lossy step (section 6). *)

let serde_number_equal a b =
  match (parse_exact_number a, parse_exact_number b) with
  | Some ea, Some eb ->
      (* same storage class: integer-spelled within i64/u64
         vs float-spelled; -0 == 0 only in float class *)
      let class_of text en =
        if is_float_spelling text then `Float
        else if en.en_negative then `I64
        else `U64
      in
      class_of a ea = class_of b eb
      && (exact_number_equal ea eb
          || (class_of a ea = `Float
              && exact_number_is_zero ea
              && exact_number_is_zero eb))
  | _ -> a = b

let rec serde_value_equal a b =
  match (a, b) with
  | J.Null, J.Null -> true
  | J.Bool x, J.Bool y -> x = y
  | J.Number x, J.Number y -> serde_number_equal x y
  | J.String x, J.String y -> x = y
  | J.Array xs, J.Array ys ->
      List.length xs = List.length ys
      && List.for_all2 serde_value_equal xs ys
  | J.Object xs, J.Object ys ->
      let normalize fields =
        (* last duplicate wins, then BTreeMap order *)
        let rec dedup acc = function
          | [] -> acc
          | (k, v) :: rest ->
              dedup ((k, v) :: List.remove_assoc k acc) rest
        in
        List.sort
          (fun (a, _) (b, _) -> String.compare a b)
          (dedup [] fields)
      in
      let xs = normalize xs and ys = normalize ys in
      List.length xs = List.length ys
      && List.for_all2
           (fun (kx, vx) (ky, vy) ->
             kx = ky && serde_value_equal vx vy)
           xs ys
  | _ -> false

(* Ryu JSON shape for f64: shortest round-trip digits,
   integral values keep .0, exponent for large/small. *)
let ryu_json_float f =
  if f <> f then "null" (* serde_json: NaN serializes as null *)
  else if f = infinity || f = neg_infinity then "null"
  else if f = 0.0 then if copysign 1.0 f < 0.0 then "-0.0" else "0.0"
  else
    let rec shortest p =
      let rendered = Printf.sprintf "%.*g" p f in
      if float_of_string rendered = f || p >= 17 then rendered
      else shortest (p + 1)
    in
    let rendered = shortest 15 in
    if String.contains rendered 'e' || String.contains rendered '.'
    then rendered
    else rendered ^ ".0"

let integer_boundaries =
  [ ("i64_min", "-9223372036854775808");
    ("i64_max", "9223372036854775807");
    ("u64_max", "18446744073709551615");
    ("u32_max", "4294967295");
    ("f64_exact_int_max", "9007199254740992");
    ("f64_exact_int_max_plus_1", "9007199254740993") ]

(* ============================================================
   8. Precomputed decompress-compare, live interpreter

   Executable form of the round-11 plan (NOT run this
   round): load_exports (zstd decode_all + serde_json
   from_slice, contexts verbatim) via
   Sem.load_precompressed_exports; collect_export_files_
   recursive over a real directory (files_recursive:
   symlink-following walk, sorted, relative paths joined
   with /, contents UTF-8 with CRLF->LF, context "read
   UTF-8 export {path}"); read_schema_fixture_subtree
   (read_file_bytes normalization, contexts verbatim);
   assert_json_export_trees_match (key sets equal, then
   per-path parsed-Value equality -- serde representation-
   sensitive, section 7 -- with parse contexts);
   write-side plans with validated_relative_path applied
   per key before any write. *)

let read_file_bytes path =
  try
    let ic = open_in_bin path in
    let len = in_channel_length ic in
    let bytes = really_input_string ic len in
    close_in ic;
    Ok bytes
  with _ -> Error ("failed to read " ^ path)

let collect_files_recursive root =
  let rec walk dir prefix acc =
    match Sys.readdir dir with
    | exception _ -> Error ("read schema fixture subtree " ^ root)
    | entries ->
        let entries = Array.to_list entries in
        let entries = List.sort String.compare entries in
        List.fold_left
          (fun acc name ->
            match acc with
            | Error _ as e -> e
            | Ok acc ->
                let path = dir ^ "/" ^ name in
                let rel =
                  if prefix = "" then name else prefix ^ "/" ^ name
                in
                if Sys.is_directory path then walk path rel (Ok acc)
                else Ok ((rel, path) :: acc))
          acc entries
  in
  match walk root "" (Ok []) with
  | Ok files -> Ok (List.sort (fun (a, _) (b, _) -> String.compare a b) files)
  | Error _ as e -> e

(* collect_export_files_recursive: BTreeMap<String,String>,
   CRLF->LF only (collect shape = archive shape). *)
let collect_export_files_recursive root =
  match collect_files_recursive root with
  | Error _ as e -> e
  | Ok files ->
      let rec go acc = function
        | [] -> Ok (List.rev acc)
        | (rel, path) :: rest -> (
            match read_file_bytes path with
            | Error _ -> Error ("read UTF-8 export " ^ path)
            | Ok contents ->
                go
                  ((rel, PP.normalize_export contents) :: acc)
                  rest)
      in
      go [] files

(* read_schema_fixture_subtree: read_file_bytes shape
   (.json canonicalized+pretty-compared as values here,
   .ts header-stripped CRLF/CR->LF). *)
let read_schema_fixture_subtree root label =
  let subtree = root ^ "/" ^ label in
  match collect_files_recursive subtree with
  | Error _ -> Error ("read schema fixture subtree " ^ subtree)
  | Ok files ->
      let rec go acc = function
        | [] -> Ok (List.rev acc)
        | (rel, path) :: rest -> (
            match read_file_bytes path with
            | Error _ as e -> e
            | Ok contents -> (
                match PP.normalize_fixture rel contents with
                | Ok normalized -> go ((rel, normalized) :: acc) rest
                | Error _ as e -> e))
      in
      go [] files

(* assert_json_export_trees_match: keys equal (BTreeMap
   order), then per-path Value equality. *)
let assert_json_export_trees_match expected actual =
  let keys map = List.map fst map in
  if keys expected <> keys actual then
    Error
      ("JSON export key sets differ: expected ["
       ^ String.concat ", " (keys expected)
       ^ "], actual ["
       ^ String.concat ", " (keys actual) ^ "]")
  else
    let rec go = function
      | [] -> Ok ()
      | (path, expected_text) :: rest -> (
          match
            ( J.of_string_result expected_text,
              J.of_string_result (List.assoc path actual) )
          with
          | Error _, _ ->
              Error ("parse precomputed JSON export " ^ path)
          | _, Error _ ->
              Error ("parse freshly generated JSON export " ^ path)
          | Ok e, Ok a ->
              if serde_value_equal e a then go rest
              else Error ("JSON export differs: " ^ path))
    in
    go expected

type precomputed_compare_verdict = {
  pcv_typescript : PP.compare_summary;
  pcv_json_schema : PP.compare_summary;
  pcv_internal : (unit, string) result;
  pcv_pass : bool;
}

let summary_pass (s : PP.compare_summary) =
  s.PP.cs_only_in_archive = [] && s.PP.cs_only_in_tree = []
  && s.PP.cs_content_differs = []

(* Full compare of a decoded archive against collected
   trees; internal map checked by shape (stable: exactly
   RolloutLine.json; experimental: empty) or, when an
   internal tree is supplied, by JSON-semantic equality. *)
let compare_precomputed_live ~experimental
    (exports : Sem.precomputed_exports) ~typescript_tree ~json_tree
    ~internal_tree =
  let typescript =
    PP.summarize
      (PP.compare_map PP.Export_exact exports.pe_typescript
         typescript_tree)
  in
  let json_schema =
    PP.summarize
      (PP.compare_map PP.Export_exact exports.pe_json_schema
         json_tree)
  in
  let internal =
    match internal_tree with
    | Some tree ->
        assert_json_export_trees_match
          exports.pe_internal_json_schema tree
    | None ->
        let keys = List.map fst exports.pe_internal_json_schema in
        (match
           LT.check_internal_shape ~experimental keys
         with
         | LT.Internal_shape_ok -> Ok ()
         | LT.Internal_unexpected_keys ks ->
             Error
               ("internal_json_schema unexpected keys: "
                ^ String.concat ", " ks)
         | LT.Internal_missing_keys ks ->
             Error
               ("internal_json_schema missing keys: "
                ^ String.concat ", " ks))
  in
  { pcv_typescript = typescript; pcv_json_schema = json_schema;
    pcv_internal = internal;
    pcv_pass =
      summary_pass typescript && summary_pass json_schema
      && internal = Ok () }

(* load + compare from compressed bytes and on-disk trees:
   the decompress-compare pipeline end to end. *)
let decompress_compare_live ~experimental compressed
    ~typescript_root ~json_root =
  match Sem.load_precompressed_exports compressed with
  | Error _ as e -> e
  | Ok exports -> (
      match
        ( collect_export_files_recursive typescript_root,
          collect_export_files_recursive json_root )
      with
      | Ok typescript_tree, Ok json_tree ->
          Ok
            (compare_precomputed_live ~experimental exports
               ~typescript_tree ~json_tree ~internal_tree:None)
      | Error e, _ | _, Error e -> Error e)

(* Write plan with path validation applied to every key
   before the first write (write_export validates inside
   the loop upstream; the plan form surfaces the first
   invalid path in BTreeMap order). *)
let validated_write_plan entries =
  let rec go acc = function
    | [] -> Ok (List.rev acc)
    | (path, contents) :: rest -> (
        match Sem.validated_relative_path path with
        | Ok _ -> go ((path, contents) :: acc) rest
        | Error _ as e -> e)
  in
  go [] entries

(* ---- export_user_verification.rs filter_ts / filter_json
   with export.rs helpers (split_type_alias, ScanState,
   split_top_level, extract_discriminator_from_arm,
   parse_property_name, parse_string_literal). ---- *)
let verification_mode = "openai/userVerification"

type scan_state = {
  mutable ss_brace : int;
  mutable ss_bracket : int;
  mutable ss_paren : int;
  mutable ss_angle : int;
  mutable ss_string : char option;
  mutable ss_escape : bool;
  mutable ss_block_comment : bool;
  mutable ss_line_comment : bool;
  mutable ss_previous : char option;
}

let scan_state_new () =
  { ss_brace = 0; ss_bracket = 0; ss_paren = 0; ss_angle = 0;
    ss_string = None; ss_escape = false; ss_block_comment = false;
    ss_line_comment = false; ss_previous = None }

let scan_in_ignored st =
  st.ss_string <> None || st.ss_block_comment || st.ss_line_comment

let scan_top_level st =
  st.ss_brace = 0 && st.ss_bracket = 0 && st.ss_paren = 0
  && st.ss_angle = 0

let scan_observe st ch =
  if st.ss_line_comment then begin
    if ch = '\n' then st.ss_line_comment <- false;
    st.ss_previous <- Some ch
  end
  else if st.ss_block_comment then begin
    if st.ss_previous = Some '*' && ch = '/' then begin
      st.ss_block_comment <- false;
      st.ss_previous <- None
    end
    else st.ss_previous <- Some ch
  end
  else
    match st.ss_string with
    | Some delim ->
        if st.ss_escape then st.ss_escape <- false
        else if ch = '\\' then st.ss_escape <- true
        else if ch = delim then st.ss_string <- None;
        st.ss_previous <- Some ch
    | None ->
        if st.ss_previous = Some '/' && ch = '/' then begin
          st.ss_line_comment <- true;
          st.ss_previous <- Some ch
        end
        else if st.ss_previous = Some '/' && ch = '*' then begin
          st.ss_block_comment <- true;
          st.ss_previous <- Some ch
        end
        else begin
          (match ch with
           | '"' | '\'' | '`' -> st.ss_string <- Some ch
           | '{' -> st.ss_brace <- st.ss_brace + 1
           | '}' -> st.ss_brace <- st.ss_brace - 1
           | '[' -> st.ss_bracket <- st.ss_bracket + 1
           | ']' -> st.ss_bracket <- st.ss_bracket - 1
           | '(' -> st.ss_paren <- st.ss_paren + 1
           | ')' -> st.ss_paren <- st.ss_paren - 1
           | '<' -> st.ss_angle <- st.ss_angle + 1
           | '>' -> st.ss_angle <- st.ss_angle - 1
           | _ -> ());
          st.ss_previous <- Some ch
        end

let split_top_level input delimiter =
  let st = scan_state_new () in
  let parts = ref [] in
  let start = ref 0 in
  let n = String.length input in
  for i = 0 to n - 1 do
    let ch = input.[i] in
    if (not (scan_in_ignored st)) && scan_top_level st
       && ch = delimiter
    then begin
      let part =
        String.trim (String.sub input !start (i - !start))
      in
      if part <> "" then parts := part :: !parts;
      start := i + 1
    end;
    scan_observe st ch
  done;
  let tail =
    String.trim (String.sub input !start (n - !start))
  in
  if tail <> "" then parts := tail :: !parts;
  List.rev !parts

let split_type_alias content =
  match (String.index_opt content '=', String.rindex_opt content ';') with
  | Some eq, Some semi when semi > eq ->
      Some
        ( String.sub content 0 (eq + 1),
          String.sub content (eq + 1) (semi - eq - 1),
          String.sub content semi (String.length content - semi) )
  | _ -> None

let parse_string_literal input =
  if input = "" then None
  else
    let quote = input.[0] in
    if quote <> '"' && quote <> '\'' then None
    else
      let n = String.length input in
      let rec go i escape =
        if i >= n then None
        else if escape then go (i + 1) false
        else if input.[i] = '\\' then go (i + 1) true
        else if input.[i] = quote then
          Some (String.sub input 1 (i - 1), i + 1)
        else go (i + 1) false
      in
      go 1 false

let find_top_level_brace_span input =
  let st = scan_state_new () in
  let open_index = ref None in
  let result = ref None in
  let n = String.length input in
  let i = ref 0 in
  while !i < n && !result = None do
    let ch = input.[!i] in
    if (not (scan_in_ignored st)) && ch = '{' && scan_top_level st
    then open_index := Some !i;
    scan_observe st ch;
    if (not (scan_in_ignored st)) && ch = '}' && scan_top_level st
    then
      (match !open_index with
       | Some open_at -> result := Some (open_at, !i)
       | None -> ());
    incr i
  done;
  !result

let extract_discriminator_from_arm arm discriminator =
  match find_top_level_brace_span arm with
  | None -> None
  | Some (open_at, close_at) ->
      let inner =
        String.sub arm (open_at + 1) (close_at - open_at - 1)
      in
      List.find_map
        (fun field ->
          let trimmed = String.trim field in
          (* parse_property: name, then first ':' *)
          let name =
            match parse_string_literal trimmed with
            | Some (literal, consumed) ->
                let rest =
                  String.trim
                    (String.sub trimmed consumed
                       (String.length trimmed - consumed))
                in
                if starts_with ":" rest then Some literal else None
            | None ->
                let rec scan i =
                  if i < String.length trimmed
                     && (is_alpha trimmed.[i] || is_digit trimmed.[i]
                         || trimmed.[i] = '_')
                  then scan (i + 1)
                  else i
                in
                let e = scan 0 in
                if e = 0 then None
                else
                  let rest =
                    String.trim
                      (String.sub trimmed e
                         (String.length trimmed - e))
                  in
                  if starts_with ":" rest then
                    Some (String.sub trimmed 0 e)
                  else None
          in
          match name with
          | Some name when name = discriminator -> (
              match String.index_opt field ':' with
              | Some colon ->
                  let value =
                    String.trim
                      (String.sub field (colon + 1)
                         (String.length field - colon - 1))
                  in
                  (match parse_string_literal value with
                   | Some (literal, _) -> Some literal
                   | None -> None)
              | None -> None)
          | _ -> None)
        (split_top_level inner ',')

let filter_ts content =
  match split_type_alias content with
  | None -> content
  | Some (prefix, body, suffix) ->
      let parts =
        List.map
          (fun part ->
            if starts_with "(" part && ends_with ")" part then
              let union =
                String.sub part 1 (String.length part - 2)
              in
              let arms =
                List.filter
                  (fun arm ->
                    extract_discriminator_from_arm arm "mode"
                    <> Some verification_mode)
                  (split_top_level union '|')
              in
              "(" ^ String.concat " | " arms ^ ")"
            else part)
          (split_top_level body '&')
      in
      prefix ^ " " ^ String.concat " & " parts ^ suffix

let rec filter_json value =
  match value with
  | J.Array items ->
      J.Array
        (List.filter_map
           (fun item ->
             let is_verification =
               match item with
               | J.Object fields -> (
                   match List.assoc_opt "properties" fields with
                   | Some (J.Object props) -> (
                       match List.assoc_opt "mode" props with
                       | Some (J.Object mode_fields) -> (
                           match List.assoc_opt "enum" mode_fields with
                           | Some (J.Array [ J.String m ]) ->
                               m = verification_mode
                           | _ -> false)
                       | _ -> false)
                   | _ -> false)
               | _ -> false
             in
             if is_verification then None
             else Some (filter_json item))
           items)
  | J.Object fields ->
      J.Object (List.map (fun (k, v) -> (k, filter_json v)) fields)
  | other -> other

(* ============================================================
   9. app-server-protocol crate goldens

   Every test in the crate's three test files as a verdict
   function (transcribed, NOT run): precomputed_exports_
   tests.rs (2), schema_fixtures_tests.rs (5 + 1 ignored
   writer), export_user_verification_tests.rs (2).
   assert_schema_trees_match panic wording and the
   similar::TextDiff unified-diff shape (header fixture/
   generated) included; the diff body is an LCS line diff
   with -/+/context prefixes. *)

type golden_test = {
  gt_file : string;
  gt_name : string;
  gt_ignored : string option;
  gt_assertions : string list;
}

let crate_goldens : golden_test list =
  [ { gt_file = "precomputed_exports_tests.rs";
      gt_name = "precomputed_exports_are_written_to_disk";
      gt_ignored = None;
      gt_assertions =
        [ "collect(typescript_dir) == exports.typescript";
          "collect(json_dir) == exports.json_schema";
          "collect(internal_json_dir) == exports.internal_json_schema" ] };
    { gt_file = "precomputed_exports_tests.rs";
      gt_name = "typescript_export_options_preserve_generator_behavior";
      gt_ignored = None;
      gt_assertions =
        [ "generate_indices=false: no index.ts key";
          "ensure_headers=false: no value starts with GENERATED_TS_HEADER" ] };
    { gt_file = "schema_fixtures_tests.rs";
      gt_name = "typescript_schema_fixtures_match_generated";
      gt_ignored = None;
      gt_assertions =
        [ "fixture tree == generated tree (paths, then bytes)";
          "v2/ConfigRequirements.ts imports ../PathUri only if PathUri.ts generated" ] };
    { gt_file = "schema_fixtures_tests.rs";
      gt_name = "json_schema_fixtures_match_generated";
      gt_ignored = None;
      gt_assertions =
        [ "json fixture tree == generated tree (paths, then bytes)" ] };
    { gt_file = "schema_fixtures_tests.rs";
      gt_name = "stable_precomputed_exports_match_schema_fixtures";
      gt_ignored = None;
      gt_assertions =
        [ "exports.typescript == collect(schema/typescript)";
          "exports.json_schema == collect(schema/json)";
          "internal: JSON-semantic tree equality vs generated" ] };
    { gt_file = "schema_fixtures_tests.rs";
      gt_name = "experimental_precomputed_exports_match_generated";
      gt_ignored = None;
      gt_assertions =
        [ "exports.typescript == collect(generated typescript)";
          "json: JSON-semantic tree equality";
          "exports.internal_json_schema == BTreeMap::new()" ] };
    { gt_file = "schema_fixtures_tests.rs";
      gt_name = "bundled_dynamic_tool_response_resolves_content_items_branch";
      gt_ignored = None;
      gt_assertions =
        [ "both archives: definitions.DynamicToolCallResponse.anyOf[0] \
           ($ref resolved) required == [contentItems, success]" ] };
    { gt_file = "schema_fixtures_tests.rs";
      gt_name = "write_schema_fixtures_from_env";
      gt_ignored = Some "invoked by `just write-app-server-schema`";
      gt_assertions =
        [ "CODEX_APP_SERVER_SCHEMA_ROOT must be set";
          "CODEX_APP_SERVER_SCHEMA_EXPERIMENTAL must be set, 0 or 1" ] };
    { gt_file = "export_user_verification_tests.rs";
      gt_name =
        "verification_mode_is_removed_from_flattened_typescript_only_for_stable_exports";
      gt_ignored = None;
      gt_assertions =
        [ "generated contains openai/userVerification";
          "filtered does not contain it; filter is idempotent";
          "modes form/openai/form/openaiForm/url survive";
          "threadId: string and requestedSchema: McpElicitationSchema survive" ] };
    { gt_file = "export_user_verification_tests.rs";
      gt_name =
        "verification_mode_is_removed_from_inline_json_without_changing_other_modes";
      gt_ignored = None;
      gt_assertions =
        [ "generated contains the mode; oneOf[0] is the verification arm";
          "filter_json == generated with oneOf[0] removed" ] } ]

let crate_golden_count = List.length crate_goldens

(* LCS line diff, unified shape with fixture/generated
   header (similar::TextDiff::from_lines unified_diff). *)
let unified_line_diff ~header_old ~header_new old_text new_text =
  let old_lines = String.split_on_char '\n' old_text in
  let new_lines = String.split_on_char '\n' new_text in
  let a = Array.of_list old_lines and b = Array.of_list new_lines in
  let na = Array.length a and nb = Array.length b in
  let dp = Array.make_matrix (na + 1) (nb + 1) 0 in
  for i = na - 1 downto 0 do
    for j = nb - 1 downto 0 do
      dp.(i).(j) <-
        if a.(i) = b.(j) then dp.(i + 1).(j + 1) + 1
        else max dp.(i + 1).(j) dp.(i).(j + 1)
    done
  done;
  let out = Buffer.create 256 in
  Buffer.add_string out ("--- " ^ header_old ^ "\n");
  Buffer.add_string out ("+++ " ^ header_new ^ "\n");
  let rec walk i j =
    if i < na && j < nb && a.(i) = b.(j) then begin
      Buffer.add_string out (" " ^ a.(i) ^ "\n");
      walk (i + 1) (j + 1)
    end
    else if j < nb && (i >= na || dp.(i).(j + 1) >= dp.(i + 1).(j))
    then begin
      Buffer.add_string out ("+" ^ b.(j) ^ "\n");
      walk i (j + 1)
    end
    else if i < na then begin
      Buffer.add_string out ("-" ^ a.(i) ^ "\n");
      walk (i + 1) j
    end
  in
  walk 0 0;
  Buffer.contents out

(* assert_schema_trees_match verdict with upstream panic
   wording (returned, not raised). *)
let assert_schema_trees_match ~label fixture_tree generated_tree =
  let fixture_paths = List.map fst fixture_tree in
  let generated_paths = List.map fst generated_tree in
  if fixture_paths <> generated_paths then
    Error
      ("Vendored " ^ label
       ^ " app-server schema fixture file set doesn't match freshly \
          generated output. Run `just write-app-server-schema` to \
          overwrite with your changes.\n\n"
       ^ unified_line_diff ~header_old:"fixture"
           ~header_new:"generated"
           (String.concat "\n" fixture_paths)
           (String.concat "\n" generated_paths))
  else
    let rec go = function
      | [] -> Ok ()
      | (path, expected) :: rest -> (
          match List.assoc_opt path generated_tree with
          | None -> Error ("missing generated file: " ^ path)
          | Some actual ->
              if expected = actual then go rest
              else
                Error
                  ("Vendored " ^ label
                   ^ " app-server schema fixture " ^ path
                   ^ " differs from generated output. Run `just \
                      write-app-server-schema` to overwrite with \
                      your changes.\n\n"
                   ^ unified_line_diff ~header_old:"fixture"
                       ~header_new:"generated" expected actual))
    in
    go fixture_tree

let golden_ts_options_verdict files =
  let has_index =
    List.exists
      (fun (path, _) ->
        let base =
          match String.rindex_opt path '/' with
          | Some i ->
              String.sub path (i + 1) (String.length path - i - 1)
          | None -> path
        in
        base = "index.ts")
      files
  in
  let has_header =
    List.exists
      (fun (_, contents) ->
        starts_with Sem.generated_ts_header contents)
      files
  in
  if has_index then Error "index.ts present despite generate_indices=false"
  else if has_header then
    Error "GENERATED_TS_HEADER present despite ensure_headers=false"
  else Ok ()

let golden_config_requirements_verdict generated_tree =
  match List.assoc_opt "v2/ConfigRequirements.ts" generated_tree with
  | None -> Error "generated ConfigRequirements.ts should exist"
  | Some contents ->
      let imports_path_uri =
        let needle = "../PathUri" in
        let rec find i =
          i + String.length needle <= String.length contents
          && (String.sub contents i (String.length needle) = needle
              || find (i + 1))
        in
        find 0
      in
      if (not imports_path_uri)
         || List.mem_assoc "PathUri.ts" generated_tree
      then Ok ()
      else
        Error
          "stable ConfigRequirements.ts imports PathUri but \
           PathUri.ts was not generated"

(* JSON pointer resolution (#/definitions/...) for the
   bundled-schema golden. *)
let json_pointer value pointer =
  let parts =
    String.split_on_char '/' pointer
    |> List.filter (fun p -> p <> "" && p <> "#")
    |> List.map (fun p ->
           let p =
             String.concat "/"
               (String.split_on_char '~' p
                |> List.map (fun seg ->
                       if starts_with "1" seg then
                         String.sub seg 1 (String.length seg - 1)
                       else seg))
           in
           p)
  in
  List.fold_left
    (fun acc part ->
      match acc with
      | Some (J.Object fields) -> List.assoc_opt part fields
      | Some (J.Array items) -> (
          match int_of_string_opt part with
          | Some i when i >= 0 && i < List.length items ->
              Some (List.nth items i)
          | _ -> None)
      | _ -> None)
    (Some value) parts

let golden_bundled_dynamic_tool_verdict bundle_text =
  match J.of_string_result bundle_text with
  | Error _ -> Error "read bundled schema"
  | Ok bundle -> (
      match
        json_pointer bundle
          "#/definitions/DynamicToolCallResponse/anyOf/0"
      with
      | None -> Error "resolve content-items schema"
      | Some branch ->
          let resolved =
            match branch with
            | J.Object fields -> (
                match List.assoc_opt "$ref" fields with
                | Some (J.String reference) ->
                    if starts_with "#" reference then
                      json_pointer bundle reference
                    else None
                | _ -> Some branch)
            | _ -> Some branch
          in
          (match resolved with
           | Some (J.Object fields) -> (
               match List.assoc_opt "required" fields with
               | Some
                   (J.Array
                      [ J.String "contentItems"; J.String "success" ]) ->
                   Ok ()
               | _ ->
                   Error
                     "content-items required != [contentItems, success]")
           | _ -> Error "resolve content-items schema"))

let golden_verification_ts_verdict generated =
  let contains needle haystack =
    let rec find i =
      i + String.length needle <= String.length haystack
      && (String.sub haystack i (String.length needle) = needle
          || find (i + 1))
    in
    find 0
  in
  let filtered = filter_ts generated in
  if not (contains verification_mode generated) then
    Error "generated does not contain verification mode"
  else if contains verification_mode filtered then
    Error "filtered still contains verification mode"
  else if filter_ts filtered <> filtered then
    Error "filter_ts is not idempotent"
  else if
    not
      (List.for_all
         (fun mode ->
           contains ("\"mode\": \"" ^ mode ^ "\"") filtered)
         [ "form"; "openai/form"; "openaiForm"; "url" ])
  then Error "a stable mode was removed"
  else if not (contains "threadId: string" filtered) then
    Error "threadId: string missing after filter"
  else if
    not (contains "requestedSchema: McpElicitationSchema" filtered)
  then Error "requestedSchema missing after filter"
  else Ok ()

let golden_verification_json_verdict generated =
  let contains_mode =
    String.length (J.to_string generated) > 0
    &&
    let text = J.to_string generated in
    let rec find i =
      i + String.length verification_mode <= String.length text
      && (String.sub text i (String.length verification_mode)
          = verification_mode
          || find (i + 1))
    in
    find 0
  in
  if not contains_mode then
    Error "generated JSON does not contain verification mode"
  else
    match generated with
    | J.Object fields -> (
        match List.assoc_opt "oneOf" fields with
        | Some (J.Array (first :: rest)) ->
            let first_is_verification =
              match first with
              | J.Object f -> (
                  match List.assoc_opt "properties" f with
                  | Some (J.Object props) -> (
                      match List.assoc_opt "mode" props with
                      | Some (J.Object mode_fields) -> (
                          match List.assoc_opt "enum" mode_fields with
                          | Some (J.Array [ J.String m ]) ->
                              m = verification_mode
                          | _ -> false)
                      | _ -> false)
                  | _ -> false)
              | _ -> false
            in
            if not first_is_verification then
              Error "oneOf[0] is not the verification arm"
            else
              let expected =
                J.Object
                  (List.map
                     (fun (k, v) ->
                       if k = "oneOf" then (k, J.Array rest)
                       else (k, v))
                     fields)
              in
              if serde_value_equal (filter_json generated) expected
              then Ok ()
              else Error "filter_json differs from oneOf[0] removal"
        | _ -> Error "flattened modes (oneOf) missing")
    | _ -> Error "generated JSON is not an object"

(* write_schema_fixtures_from_env env contract. *)
let golden_write_env_verdict ~root ~experimental =
  match (root, experimental) with
  | None, _ -> Error "CODEX_APP_SERVER_SCHEMA_ROOT must be set"
  | _, None -> Error "CODEX_APP_SERVER_SCHEMA_EXPERIMENTAL must be set"
  | _, Some "0" -> Ok false
  | _, Some "1" -> Ok true
  | _, Some value ->
      Error
        ("CODEX_APP_SERVER_SCHEMA_EXPERIMENTAL must be 0 or 1, got \""
         ^ value ^ "\"")
