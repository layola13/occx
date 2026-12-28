(* Precision corners II + crate-golden extension, round 13.

   Bidi/width/emoji edges where a 1:1 transcription can be
   off by a table boundary, a presentation selector, or a
   level parity -- each stated as a checkable predicate over
   the transcribed tables (Codex_unicode_width,
   Codex_emoji_rgi, Codex_grapheme_emoji_sequence,
   Codex_bidi_paragraph), plus the deciding-golden cases
   that would settle the remaining crate-data questions for
   these surfaces and for round 13's new presentation
   modules.  No capture is run: hard rule until
   2026-12-24 07:36 CST.  Cases are data for the round-12
   interpreter/comparison machinery.

   ococ reuse (header-named, no dune dep per CONTRACT
   section 6): lib/tui_util.ml is the grapheme/width engine
   under Codex_buffer_grapheme_diff at wiring.  Estimate: 0 lines
   moved. *)

module W = Codex_unicode_width
module E = Codex_emoji_rgi
module G = Codex_grapheme_emoji_sequence
module BP = Codex_bidi_paragraph
module UC = Codex_unicode_context

let s_of_cps cps =
  let buf = Buffer.create 16 in
  List.iter (Codex_fuzzy_match.encode_cp buf) cps;
  Buffer.contents buf

(* ---- width corners ---- *)

(* Control range: char_width is None below 0x20 and for
   0x7F..0x9F; display_width counts None as 0 (never -1,
   never 1).  DEL and C1 controls are the boundary. *)
let width_control_none =
  W.char_width 0x00 = None && W.char_width 0x1f = None
  && W.char_width 0x20 = Some 1 && W.char_width 0x7e = Some 1
  && W.char_width 0x7f = None && W.char_width 0x9f = None
  && W.char_width 0xa0 <> None

(* FF9E/FF9F (halfwidth voiced marks): zero-width in the
   crate table but display_width adds 1 each -- the one
   place display width exceeds the sum of char widths. *)
let width_ff9e_bonus =
  W.display_width (s_of_cps [ 0xff9e ]) = 1
  && W.display_width (s_of_cps [ 0xff9f ]) = 1
  && W.display_width (s_of_cps [ 0x30ab; 0xff9e ]) = 2

(* Ambiguous widening: only in Wide mode, only cp >= 0x80,
   never box/block elements 0x2500..0x259F (frame drawing
   stays narrow so borders align), only when the narrow
   width is exactly 1.  Narrow mode is identity. *)
let width_ambiguous_guards =
  (not (W.widens W.Narrow 0x00a1))
  && W.measure W.Narrow (s_of_cps [ 0x00a1 ]) = W.display_width (s_of_cps [ 0x00a1 ])
  && List.for_all
       (fun cp -> not (W.widens W.Wide cp))
       [ 0x2500; 0x2502; 0x2550; 0x259f ]

let width_ambiguous_widens_somewhere =
  (* at least one ambiguous cp outside the box range widens *)
  let rec go cp =
    cp <= 0x2fff && (W.widens W.Wide cp || go (cp + 1))
  in
  go 0x80

(* Wide boundary: East Asian Wide/Fullwidth = 2, combining
   marks = 0, ZWJ = 0, VS16 = 0 in char_width (emoji
   presentation width is a sequence property, not char). *)
let width_sequence_atoms =
  W.char_width 0x4e2d = Some 2 (* CJK *)
  && W.char_width 0xff21 = Some 2 (* fullwidth A *)
  && W.char_width 0x0301 = Some 0 (* combining acute *)
  && W.char_width 0x200d = Some 0 (* ZWJ *)
  && W.char_width 0xfe0f = Some 0 (* VS16 *)

(* physical_row_count: width <= 0 is 1 row (never div-by-
   zero, never 0); a wide char that would straddle wraps
   leaving the last column unused; exactly-full stays on
   the row until the next printable. *)
let width_physical_rows =
  W.physical_row_count "abc" 0 = 1
  && W.physical_row_count "abc" (-1) = 1
  && W.physical_row_count "" 10 = 1
  && W.physical_row_count (s_of_cps [ 0x61; 0x4e2d ]) 2 = 2
  && W.physical_row_count (s_of_cps [ 0x4e2d; 0x4e2d ]) 4 = 1
  && W.physical_row_count (s_of_cps [ 0x4e2d; 0x61 ]) 2 = 2

(* Width sums never wrap u16 in the model: a 40k-column line
   measures 40000, and buffer coordinates saturate at the
   u16 boundary only at the ratatui Rect surface (round 12). *)
let width_sum_no_wrap =
  W.display_width (String.make 40_000 'a') = 40_000

(* ---- emoji corners ---- *)

(* RGI sequence width is exactly 2 regardless of component
   count: flags (2 RI), keycaps (base+VS16+U+20E3), skin
   tones, ZWJ families.  Component table entries are also 2
   in isolation. *)
let emoji_rgi_width_two =
  List.for_all
    (fun s -> E.rgi_width s = 2)
    [ s_of_cps [ 0x1f1fa; 0x1f1f8 ] (* flag US *);
      s_of_cps [ 0x31; 0xfe0f; 0x20e3 ] (* keycap 1 *);
      s_of_cps [ 0x1f44d; 0x1f3fd ] (* thumbs up + tone *);
      s_of_cps [ 0x2764; 0xfe0f ] (* heart + VS16 *) ]

(* Qualification ladder: fully-qualified RGI vs minimally-
   qualified vs unqualified forms of the same emoji are
   distinct strings with distinct registry answers; qualify
   maps upward only where the table licenses it. *)
let emoji_qualification_distinct =
  E.is_rgi (s_of_cps [ 0x2764; 0xfe0f ])
  && not (E.is_rgi (s_of_cps [ 0x2764 ]))

(* Skin-tone variants: base + 5 tones, tones are exactly
   U+1F3FB..U+1F3FF in order; without_skin_tones strips
   only tone code points. *)
let emoji_skin_tones =
  E.skin_tones = [ 0x1f3fb; 0x1f3fc; 0x1f3fd; 0x1f3fe; 0x1f3ff ]
  && G.is_skin_tone 0x1f3fb && G.is_skin_tone 0x1f3ff
  && not (G.is_skin_tone 0x1f3fa)
  && not (G.is_skin_tone 0x1f400)

(* RI parity: flags pair RI code points; a lone RI and a
   triple are not flag sequences.  Tag sequences end in
   U+E007F cancel tag; tag chars are U+E0020..U+E007F. *)
let emoji_ri_tag =
  G.is_ri 0x1f1e6 && G.is_ri 0x1f1ff && not (G.is_ri 0x1f200)
  && G.is_tag 0xe0020 && G.is_tag 0xe007f && G.is_cancel_tag 0xe007f
  && not (G.is_tag 0xe0080)
  && E.is_rgi_flag_sequence (s_of_cps [ 0x1f1fa; 0x1f1f8 ])
  && not (E.is_rgi_flag_sequence (s_of_cps [ 0x1f1fa ]))

(* VS15/VS16: text vs emoji presentation selectors are
   distinct code points; only VS16 appears in RGI
   sequences.  Keycap mark U+20E3 bases are # * 0-9. *)
let emoji_selectors =
  G.is_vs15 0xfe0e && G.is_vs16 0xfe0f && G.is_keycap_mark 0x20e3
  && G.is_keycap_base 0x23 && G.is_keycap_base 0x2a
  && G.is_keycap_base 0x30 && G.is_keycap_base 0x39
  && not (G.is_keycap_base 0x61)

(* Emoji property tables are nested as UTS #51 requires:
   presentation subset of emoji, modifier subset of
   component.  Checked at sample points, registered as a
   full-table deciding case below. *)
let emoji_property_nesting_samples =
  List.for_all
    (fun cp -> (not (G.is_emoji_presentation cp)) || G.is_emoji cp)
    [ 0x1f600; 0x2764; 0x2615; 0x61; 0x4e2d ]
  && List.for_all
       (fun cp -> (not (G.is_emoji_modifier cp)) || G.is_emoji_component cp)
       E.skin_tones

(* Longest-prefix scan: a ZWJ sequence wins over its first
   component at the same position; scan_rgi never splits a
   sequence. *)
let emoji_longest_prefix =
  match E.longest_rgi_prefix_at (s_of_cps [ 0x1f44d; 0x1f3fd; 0x61 ]) 0 with
  | Some s -> s = s_of_cps [ 0x1f44d; 0x1f3fd ]
  | None -> false

(* ---- bidi corners ---- *)

let levels_of cps =
  let info = BP.paragraph_bidi_info_cps (Array.of_list cps) in
  (info.BP.para_level, Array.to_list info.BP.levels,
   Array.to_list info.BP.removed)

(* Paragraph level: first strong L -> 0, first strong R/AL
   -> 1, no strong -> 0 (P2/P3 default LTR). *)
let bidi_para_level =
  let l, _, _ = levels_of [ 0x61; 0x05d0 ] in
  let r, _, _ = levels_of [ 0x05d0; 0x61 ] in
  let n, _, _ = levels_of [ 0x31; 0x20; 0x32 ] in
  l = 0 && r = 1 && n = 0

(* EN in RTL paragraph takes level 2 (I1/I2: EN at odd
   level raises by 1... AN/EN rules), EN in LTR with AL
   context becomes AN behaviour.  Pinned from the engine. *)
let bidi_number_levels =
  let _, lv, _ = levels_of [ 0x05d0; 0x31 ] in
  List.length lv = 2 && List.nth lv 1 >= 2

(* X9 removed set is exactly RLE/LRE/RLO/LRO/PDF/BN;
   isolate initiators and PDI are NOT removed. *)
let bidi_x9_removed_set =
  let _, _, removed =
    levels_of
      [ 0x61; 0x202b; 0x202a; 0x202e; 0x202d; 0x202c; 0x200d; 0x2067;
        0x2066; 0x2068; 0x2069; 0x62 ]
  in
  removed
  = [ false; true; true; true; true; true; true; false; false; false;
      false; false ]

(* Level cap: explicit embedding depth caps at 125; least
   odd/even greater at the cap overflows (round 12) rather
   than wrapping to a low level. *)
let bidi_level_cap =
  BP.least_odd_greater 124 = 125 && BP.least_even_greater 123 = 124
  && BP.least_odd_greater 125 = 127 (* overflow territory, capped by X1 *)

(* Byte levels: per-UTF-8-byte expansion, each byte of a
   multi-byte cp carries the cp level (crate shape). *)
let bidi_byte_levels =
  let info = BP.paragraph_bidi_info (s_of_cps [ 0x61; 0x05d0 ]) in
  Array.length info.BP.byte_levels = 3 (* 1 + 2 bytes *)

(* P1: B separator belongs to the paragraph it ends; a
   trailing B creates no extra empty paragraph; empty text
   is one empty paragraph. *)
let bidi_p1_paragraphs =
  let info = BP.bidi_info (s_of_cps [ 0x61; 0x000a; 0x62 ]) in
  let trailing = BP.bidi_info (s_of_cps [ 0x61; 0x000a ]) in
  let empty = BP.bidi_info "" in
  List.length info.BP.paragraphs = 2
  && List.length trailing.BP.paragraphs = 1
  && List.length empty.BP.paragraphs = 1

(* Mirroring pairs: bracket equivalence classes pair open/
   close; bracket_info distinguishes them. *)
let bidi_bracket_pairs =
  match (BP.bracket_info 0x28, BP.bracket_info 0x29) with
  | Some (_, open1), Some (_, open2) -> open1 <> open2
  | _ -> false

let all_corners =
  [ ("width_control_none", width_control_none);
    ("width_ff9e_bonus", width_ff9e_bonus);
    ("width_ambiguous_guards", width_ambiguous_guards);
    ("width_ambiguous_widens_somewhere", width_ambiguous_widens_somewhere);
    ("width_sequence_atoms", width_sequence_atoms);
    ("width_physical_rows", width_physical_rows);
    ("width_sum_no_wrap", width_sum_no_wrap);
    ("emoji_rgi_width_two", emoji_rgi_width_two);
    ("emoji_qualification_distinct", emoji_qualification_distinct);
    ("emoji_skin_tones", emoji_skin_tones);
    ("emoji_ri_tag", emoji_ri_tag);
    ("emoji_selectors", emoji_selectors);
    ("emoji_property_nesting_samples", emoji_property_nesting_samples);
    ("emoji_longest_prefix", emoji_longest_prefix);
    ("bidi_para_level", bidi_para_level);
    ("bidi_number_levels", bidi_number_levels);
    ("bidi_x9_removed_set", bidi_x9_removed_set);
    ("bidi_level_cap", bidi_level_cap);
    ("bidi_byte_levels", bidi_byte_levels);
    ("bidi_p1_paragraphs", bidi_p1_paragraphs);
    ("bidi_bracket_pairs", bidi_bracket_pairs) ]

let corners_all_hold = List.for_all snd all_corners

(* ---- crate-golden deciding cases (extension) ---- *)

(* Each case: id, surface, capture source that may decide it,
   probe description, pinned expectation from the transcribed
   tables/engine, alternative that a capture would prove.
   Sources follow round-11 taxonomy; nothing here is decided
   before the hard-rule deadline. *)
type deciding_case = {
  case_id : string;
  surface : string;
  source : [ `Crate_data | `Oracle_pty | `Upstream_snapshot | `Own_pty ];
  probe : string;
  pinned : string;
  alternative : string;
}

let case case_id surface source probe pinned alternative =
  { case_id; surface; source; probe; pinned; alternative }

let width_cases =
  [ case "width-ambiguous-box" "unicode-width/width.rs" `Crate_data
      "measure Wide over U+2500..U+259F"
      "box/block stay width 1 in Wide mode"
      "crate ambiguous table widens some box cp (width.rs guard is load-bearing)";
    case "width-ff9e" "unicode-width" `Crate_data
      "width(U+FF9E), width(U+FF9F)"
      "crate 0, display_width 1 via bonus"
      "crate already 1 (bonus double-counts)";
    case "width-control" "unicode-width" `Crate_data
      "width(U+007F), width(U+0085), width(U+00A0)"
      "None, None, Some"
      "C1 width Some(1) in newer crate";
    case "width-zwj-vs16" "unicode-width" `Crate_data
      "width(U+200D), width(U+FE0F), width(U+FE0E)"
      "all Some(0); sequence width carries presentation"
      "VS15 width 1 (text presentation atom)" ]

let emoji_cases =
  [ case "emoji-rgi-count" "emojis crate" `Crate_data
      "iter() length and first/last CLDR order"
      "rgi_count from transcribed table, CLDR order"
      "newer RGI additions (intake via round-11 registry)";
    case "emoji-shortcodes" "emojis crate" `Crate_data
      "get_by_shortcode over full alias list"
      "only thumbsup/+1 registered from in-tree evidence"
      "full GitHub alias list intake (never invented)";
    case "emoji-presentation-nesting" "UCD emoji-data" `Crate_data
      "Emoji_Presentation subset of Emoji, full table"
      "nesting holds at samples"
      "table delta at a boundary cp";
    case "emoji-zwj-width" "emojis/width" `Oracle_pty
      "paint non-RGI ZWJ combination, measure cells"
      "component widths sum (structural-only)"
      "terminal collapses to 2 (presentation, not registry)" ]

let bidi_cases =
  [ case "bidi-isolate-levels" "unicode-bidi" `Crate_data
      "levels for LRI/RLI/FSI..PDI probes"
      "isolates not X9-removed, levels from engine"
      "crate assigns removed-style levels to initiators";
    case "bidi-bracket-n0" "unicode-bidi" `Crate_data
      "N0 bracket pairs in RTL with EN inside"
      "engine resolution"
      "BD16 pairing delta at nesting cap";
    case "bidi-byte-levels" "unicode-bidi" `Crate_data
      "byte_levels for 2/3/4-byte cps"
      "every byte carries cp level"
      "continuation bytes carry paragraph level" ]

(* Round-13 presentation surfaces: upstream insta snapshots
   are the deciding goldens for menu/banner wording; pty
   frames decide custom_terminal_paint byte order.  Snapshot names are
   copied from the upstream tree. *)
let presentation_cases =
  [ case "daemon-menu-snap" "app/daemon_menu" `Upstream_snapshot
      "codex_tui__app__daemon_menu__tests__daemon_menu"
      "header/items/disabled as transcribed"
      "snapshot drift vs 52baeae source reading";
    case "daemon-menu-unmanaged" "app/daemon_menu" `Upstream_snapshot
      "codex_tui__app__daemon_menu__tests__daemon_unmanaged"
      "restart disabled + unverified reason"
      "reason placement (item vs header) differs";
    case "daemon-menu-remote" "app/daemon_menu" `Upstream_snapshot
      "codex_tui__app__daemon_menu__tests__daemon_remote_guidance"
      "remote guidance, update items disabled"
      "update items hidden instead of disabled";
    case "daemon-confirmations" "app/daemon_menu" `Upstream_snapshot
      "daemon_cli_confirmation / daemon_stable_confirmation / \
       daemon_restart_confirmation"
      "Cancel first, explicit confirmation on action"
      "focus starts on action item";
    case "daemon-updates-disabled" "app/daemon_menu" `Upstream_snapshot
      "codex_tui__app__daemon_menu__tests__daemon_updates_disabled"
      "policy error removes update items, restart remains"
      "update items disabled rather than removed";
    case "rc-menu-snap" "app/remote_control" `Upstream_snapshot
      "codex_tui__app__remote_control__tests__rc_menu"
      "toggle + Add device, scope subtitle"
      "retry-disable label/subtitle variant";
    case "paint-cursor-repair" "custom_terminal/cursor" `Oracle_pty
      "style change on JediTerm-class terminal, anchor glyph"
      "hide, move, DECSCUSR, repaint anchor, restore pos"
      "no anchor repaint (newer JediTerm) or different anchor";
    case "paint-image-retention" "custom_terminal" `Oracle_pty
      "kitty image across text-only redraw, then move"
      "retained id, redraw only on text touch, move w/o resend"
      "id reassigned per frame";
    case "banner-bounds" "backend_banners" `Upstream_snapshot
      "parse_rejects_more_actions_than_the_inline_banner_can_display"
      ">8 CTAs rejected at parse"
      "CTAs truncated to 8 instead" ]

let all_deciding_cases =
  width_cases @ emoji_cases @ bidi_cases @ presentation_cases

let case_ids_unique =
  let ids = List.map (fun c -> c.case_id) all_deciding_cases in
  List.length ids = List.length (List.sort_uniq compare ids)

(* Coverage: every round-13 module has at least one deciding
   case; every precision surface (bidi/width/emoji) too. *)
let surfaces_covered =
  List.sort_uniq compare (List.map (fun c -> c.surface) all_deciding_cases)
