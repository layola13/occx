(* UCD version-delta registry + X9/L1 conventions +
   newer-emoji surface, round 9.
   Upstream: codex-rs/tui at 52baeae; dependency pins
   from codex-rs/Cargo.toml + Cargo.lock (unicode-bidi
   0.3.18, emojis 0.9.1, unicode-width 0.2.1 + 0.1.14,
   unicode-segmentation 1.12.0, unicode-linebreak 0.1.5,
   icu_properties 2.2.0, ratatui 0.30.2).  Rounds 3-8
   pinned every generated table to the local UCD 15.1.0
   (/usr/share/unicode) because the hard rule bans
   network access; the crates above carry newer Unicode
   data.  This module transcribes the delta semantics:
   what is pinned where, which observable behaviours a
   newer table changes, how an upgrade is performed and
   validated, and -- honestly, without inventing data --
   what cannot be known locally (newer RGI sequences,
   GitHub shortcodes).  It also formalises the two
   conventions rounds 7-8 pinned in code: X9-removed
   byte levels and L1-in-paragraph, as checkable
   functions with their alternatives named.
   ococ reuse: grapheme/width engine is ococ
   lib/tui_util.ml carried in Codex_buffer_grapheme_diff;
   mini/notty/permission are paint/popup at wiring and
   carry no Unicode tables.  Reused: Codex_unicode_
   context (classes, missing defaults, levels),
   Codex_bidi_paragraph (removed flags, paragraph info),
   Codex_emoji_rgi (counts, get/iter), Codex_grapheme_
   emoji_corners properties, Codex_fuzzy_match
   codepoints, per CONTRACT section 6.  New-written:
   registry, diff machinery, convention checks. *)

module UC = Codex_unicode_context
module BP = Codex_bidi_paragraph
module ER = Codex_emoji_rgi

(* ---- pins ---- *)

let pinned_ucd = "15.1.0"
let pinned_emoji = "15.1"

type crate_pin = {
  crate_name : string;
  crate_version : string;
  (* Unicode data version the crate carries: None when
     it cannot be established from local sources (the
     crate source is not vendored and network is
     banned); never guessed. *)
  crate_unicode : string option;
  consumers : string;
}

let crate_pins =
  [ { crate_name = "unicode-bidi"; crate_version = "0.3.18";
      crate_unicode = None;
      consumers =
        "terminal_hyperlinks/bidi.rs ParagraphBidiInfo/Level, \
         markdown_render get_base_direction, text_formatting \
         bidi_class/contains_rtl_or_arabic_number" };
    { crate_name = "emojis"; crate_version = "0.9.1";
      crate_unicode = None;
      consumers =
        "dot/reactions.rs get/iter/skin_tones/name/shortcodes, \
         dot/typing.rs get validity gate" };
    { crate_name = "unicode-width"; crate_version = "0.2.1";
      crate_unicode = None;
      consumers = "width.rs display_width, bidi.rs char width gate" };
    { crate_name = "unicode-width"; crate_version = "0.1.14";
      crate_unicode = None;
      consumers = "transitive (ratatui 0.30.2 cell width)" };
    { crate_name = "unicode-segmentation"; crate_version = "1.12.0";
      crate_unicode = None;
      consumers = "grapheme_indices(true) in bidi.rs project, wrapping" };
    { crate_name = "unicode-linebreak"; crate_version = "0.1.5";
      crate_unicode = None;
      consumers = "live_wrap / markdown line breaking" };
    { crate_name = "icu_properties"; crate_version = "2.2.0";
      crate_unicode = None;
      consumers =
        "BidiMirroringGlyph in bidi.rs project, EastAsianWidth in width.rs" };
    { crate_name = "ratatui"; crate_version = "0.30.2";
      crate_unicode = None;
      consumers = "Buffer/Cell/Paragraph painting (Codex_paint_exec)" } ]

type table_pin = {
  module_name : string;
  source_files : string;
  data_version : string;
  observable : string;
}

(* Every generated table in lib/tui and its local source.
   An upgrade regenerates exactly these from the newer
   UCD drop; hand-written evaluation does not change. *)
let table_pins =
  [ { module_name = "codex_unicode_width";
      source_files = "EastAsianWidth + general category (Python unicodedata)";
      data_version = "15.0.0";
      observable = "per-codepoint width, ambiguous set" };
    { module_name = "codex_buffer_grapheme_diff";
      source_files = "GraphemeBreakProperty (ococ tui_util carried)";
      data_version = pinned_ucd;
      observable = "grapheme clusters, sequence width" };
    { module_name = "codex_unicode_context";
      source_files =
        "ArabicShaping Joining_Type, DerivedBidiClass, BidiMirroring, \
         Scripts, UnicodeData ccc";
      data_version = pinned_ucd;
      observable = "joining forms, bidi classes, mirroring, CONTEXTJ/O" };
    { module_name = "codex_grapheme_emoji_sequence";
      source_files =
        "GraphemeBreakProperty, Indic_Conjunct_Break, emoji-data, \
         StandardizedVariants";
      data_version = pinned_ucd;
      observable = "GB1-GB13 breaks, emoji properties, sequence width" };
    { module_name = "codex_bidi_paragraph";
      source_files = "BidiBrackets";
      data_version = pinned_ucd;
      observable = "BD16 bracket pairs for N0" };
    { module_name = "codex_emoji_rgi";
      source_files = "emoji-test, emoji-sequences, emoji-zwj-sequences";
      data_version = pinned_emoji;
      observable = "RGI set, qualification, skin-tone variants, iter order" };
    { module_name = "codex_bidi_masking";
      source_files = "DerivedCoreProperties Alphabetic, UnicodeData Nd/Nl/No";
      data_version = pinned_ucd;
      observable = "colour-prose alphabetic/alphanumeric checks" };
    { module_name = "codex_nucleo_fold";
      source_files = "CaseFolding (nucleo fold surface)";
      data_version = pinned_ucd;
      observable = "fuzzy-match case folding" } ]

(* ---- delta classification ---- *)

type delta_kind =
  | New_codepoint_assigned
    (* unassigned in 15.1, assigned newer: pinned tables
       answer with @missing defaults, crate answers with
       the real property *)
  | Property_value_changed
    (* assigned in both, property revised (rare; bidi
       class / width / break changes are stability-
       constrained but not frozen) *)
  | New_rgi_sequence
    (* emoji sequence recommended after 15.1: pinned get
       returns None, crate get succeeds *)
  | New_shortcode
    (* GitHub shortcode data has no UCD source at any
       version; absent locally by construction *)
  | Sequence_requalified
    (* qualification status of an existing sequence
       changed between emoji versions *)
  | Width_rule_changed
    (* unicode-width sequence rules (ZWJ/emoji) revised
       independently of UCD *)

type delta_entry = {
  kind : delta_kind;
  surface : string;
  pinned_behaviour : string;
  crate_behaviour : string;
  (* true when the difference is decidable from local
     data alone; false entries must stay registered,
     never filled with invented values. *)
  locally_decidable : bool;
}

let delta_registry =
  [ { kind = New_codepoint_assigned; surface = "bidi_class";
      pinned_behaviour =
        "@missing default by block (R/AL/ET/L via bidi_missing_default)";
      crate_behaviour = "assigned class from newer DerivedBidiClass";
      locally_decidable = false };
    { kind = New_codepoint_assigned; surface = "grapheme break";
      pinned_behaviour = "default break behaviour (no property ranges hit)";
      crate_behaviour = "Extend/SpacingMark/Prepend/etc. as assigned";
      locally_decidable = false };
    { kind = New_codepoint_assigned; surface = "char width";
      pinned_behaviour = "width 1 (unassigned, not wide/zero tables)";
      crate_behaviour = "0/1/2 per newer EastAsianWidth + emoji data";
      locally_decidable = false };
    { kind = New_codepoint_assigned; surface = "joining type / script";
      pinned_behaviour = "Non_Joining / no script";
      crate_behaviour = "assigned joining/script (CONTEXTJ/O inputs)";
      locally_decidable = false };
    { kind = Property_value_changed; surface = "bidi mirroring pairs";
      pinned_behaviour = "15.1 BidiMirroring pairs (428)";
      crate_behaviour = "icu_properties 2.2 BidiMirroringGlyph data";
      locally_decidable = false };
    { kind = New_rgi_sequence; surface = "emojis::get / iter";
      pinned_behaviour =
        "absent: get=None, not in iter, typing gate rejects, picker omits";
      crate_behaviour = "present with CLDR name, group, skin tones";
      locally_decidable = false };
    { kind = New_shortcode; surface = "Emoji::shortcodes";
      pinned_behaviour = "no shortcodes at all (empty list for every emoji)";
      crate_behaviour = "GitHub aliases, e.g. search token :alias:";
      locally_decidable = false };
    { kind = Sequence_requalified; surface = "qualification";
      pinned_behaviour = "15.1 fully/minimally/unqualified/component";
      crate_behaviour = "newer emoji-test qualification";
      locally_decidable = false };
    { kind = Width_rule_changed; surface = "display_width sequences";
      pinned_behaviour = "per-grapheme width over 15.1 properties";
      crate_behaviour = "unicode-width 0.2.1 str-width sequence rules";
      locally_decidable = false } ]

(* What pinned tables answer for a code point that is
   unassigned in 15.1: the @missing/default semantics an
   upgrade replaces.  [assigned_15_1] is supplied by the
   caller (DerivedAge is the local source; the check
   itself is data, not guessed here). *)
type default_answer = {
  bidi : UC.bidi_class;
  joining : UC.joining_type;
  width : int option;
}

let default_answer cp =
  { bidi = UC.bidi_missing_default cp;
    joining = UC.Join_non;
    width = Codex_unicode_width.char_width cp }

(* ---- newer RGI / shortcode surface (honest absence) ---- *)

(* Lookup outcome that refuses to distinguish "not an
   emoji" from "emoji newer than the pin": locally both
   are the same observation.  Callers that must match
   crate behaviour treat Absent_at_pin as the registered
   delta, not as proof of invalidity. *)
type emoji_lookup =
  | Found_at_pin of ER.emoji_info
  | Absent_at_pin (* not RGI in 15.1; may be newer RGI *)

let emoji_lookup s =
  match ER.get s with
  | Some info -> Found_at_pin info
  | None -> Absent_at_pin

(* dot/typing.rs gate at the pin: payload emoji valid
   iff get succeeds.  A newer RGI payload is rejected
   here and accepted upstream -- registered, not fixed
   by invention. *)
let typing_gate_accepts s = ER.get s <> None

(* dot/reactions.rs picker search value:
   "{emoji} {name} {aliases}" + " " + CLDR name +
   " :{alias}:" per shortcode.  At the pin the shortcode
   tail is always empty, so :alias: search never matches
   locally; the construction is transcribed so an
   upgrade only supplies the alias lists. *)
let picker_search_value ~emoji ~name ~aliases ~shortcodes =
  let base = Printf.sprintf "%s %s %s" emoji name aliases in
  let with_cldr =
    match ER.get emoji with
    | Some info -> base ^ " " ^ info.ER.name
    | None -> base
  in
  List.fold_left
    (fun acc alias -> acc ^ Printf.sprintf " :%s:" alias)
    with_cldr shortcodes

let shortcodes_at_pin _emoji = ([] : string list)

let get_by_shortcode_at_pin _alias = (None : ER.emoji_info option)

(* iter() at the pin: CLDR order over the 15.1 RGI set.
   Newer sequences would interleave by CLDR order, not
   append; picker ordering is therefore part of the
   delta, not just membership. *)
let iter_count_at_pin = ER.rgi_count

(* ---- upgrade path ---- *)

type upgrade_step = {
  step : string;
  detail : string;
  gate : string;
}

let upgrade_path =
  [ { step = "obtain newer UCD + emoji data";
      detail =
        "same file set as table_pins source_files, one version for all \
         tables; shortcodes additionally need the emojis crate data \
         (GitHub aliases have no UCD source)";
      gate = "versions recorded in each module header before regeneration" };
    { step = "regenerate tables mechanically";
      detail =
        "range merging and sequence extraction exactly as rounds 7-8; \
         no hand edits inside generated tables";
      gate = "generator consistency checks (RGI = union of sequence types \
              minus components; range tables sorted and disjoint)" };
    { step = "diff old vs new tables";
      detail =
        "range_diff / sequence_set_diff below; every change classified \
         by delta_kind and entered in COVERAGE.md";
      gate = "no unclassified change; counts (RGI, brackets, ranges) \
              reported old -> new" };
    { step = "re-pin crate versions";
      detail =
        "Cargo.lock pins re-read; crate_unicode filled only from crate \
         metadata actually obtained, never inferred from version number";
      gate = "delta_registry entries re-evaluated; closed entries removed \
              with the closing version named" };
    { step = "oracle validation (post-hard-rule)";
      detail =
        "BidiTest/BidiCharacterTest levels incl. x positions, emoji-test \
         qualification, width goldens vs unicode-width, grapheme breaks \
         vs unicode-segmentation";
      gate = "goldens pass or remaining diffs registered with examples" } ]

(* ---- generic table diff machinery ---- *)

type range_change =
  | Range_added of int * int
  | Range_removed of int * int
  | Range_value_changed of int * int (* overlap span *)

(* Diff two sorted disjoint (lo, hi) range tables. *)
let range_diff old_table new_table =
  let old_list = Array.to_list old_table in
  let new_list = Array.to_list new_table in
  let rec go acc olds news =
    match (olds, news) with
    | [], [] -> List.rev acc
    | [], (a, b) :: rest -> go (Range_added (a, b) :: acc) [] rest
    | (a, b) :: rest, [] -> go (Range_removed (a, b) :: acc) rest []
    | (oa, ob) :: orest, (na, nb) :: nrest ->
        if ob < na then go (Range_removed (oa, ob) :: acc) orest news
        else if nb < oa then go (Range_added (na, nb) :: acc) olds nrest
        else if oa = na && ob = nb then go acc orest nrest
        else begin
          (* overlap with different extents: report the
             symmetric-difference pieces *)
          let acc =
            if oa < na then Range_removed (oa, na - 1) :: acc
            else if na < oa then Range_added (na, oa - 1) :: acc
            else acc
          in
          if ob < nb then
            go acc orest ((ob + 1, nb) :: nrest)
          else if nb < ob then
            go acc ((nb + 1, ob) :: orest) nrest
          else go acc orest nrest
        end
  in
  go [] old_list new_list

type sequence_diff = { added : string list; removed : string list }

(* Diff two sorted sequence sets (RGI set upgrade). *)
let sequence_set_diff old_sorted new_sorted =
  let rec go added removed olds news =
    match (olds, news) with
    | [], [] -> { added = List.rev added; removed = List.rev removed }
    | [], n :: rest -> go (n :: added) removed [] rest
    | o :: rest, [] -> go added (o :: removed) rest []
    | o :: orest, n :: nrest ->
        if o = n then go added removed orest nrest
        else if o < n then go added (o :: removed) orest news
        else go (n :: added) removed olds nrest
  in
  go [] [] old_sorted new_sorted

(* ---- X9-removed convention ---- *)

(* UAX #9 X9 removes RLE/LRE/RLO/LRO/PDF/BN for all
   subsequent rules; BidiTest.txt prints 'x' (no level)
   for them.  The crate surface (ParagraphBidiInfo.levels
   per byte, bidi.rs storing Arc<[Level]> indexed by
   logical byte) nevertheless needs a level at every
   byte.  Pinned convention (round 8, formalised here):
   - embedding/override initiators (RLE/LRE/RLO/LRO):
     embedding level in effect BEFORE the push (the X5a/
     X5b isolate-initiator rule, extended);
   - isolate initiators (LRI/RLI/FSI, not X9-removed):
     level before the push, per X5a/X5b proper;
   - PDF: level AFTER the pop (or unchanged level when
     overflow/unmatched);
   - PDI (not X9-removed): level outside the isolate,
     after the X6a pop;
   - BN (incl. ZWJ/ZWNJ): current embedding level,
     class unchanged, no override application (X6
     excludes BN);
   - B: paragraph level (X8), stack reset.
   Alternatives a crate golden could show: initiators at
   the pushed level, PDF at the pre-pop level, BN at
   paragraph level.  Each alternative changes only the
   removed/initiator bytes themselves; visible-character
   levels, L2 order of visible graphemes and projection
   are unaffected because project() skips zero-width
   cells and reorder runs over graphemes.  That is why
   the convention is safe to pin and cheap to flip. *)
type x9_level_rule =
  | Level_before_push
  | Level_after_pop
  | Current_embedding_level
  | Paragraph_level
  | Not_removed

let x9_level_rule = function
  | UC.Bidi_rle | UC.Bidi_lre | UC.Bidi_rlo | UC.Bidi_lro ->
      Level_before_push
  | UC.Bidi_pdf -> Level_after_pop
  | UC.Bidi_bn -> Current_embedding_level
  | UC.Bidi_b -> Paragraph_level
  | UC.Bidi_lri | UC.Bidi_rli | UC.Bidi_fsi -> Level_before_push
  | UC.Bidi_pdi -> Level_after_pop
  | _ -> Not_removed

let is_x9_removed_class = BP.is_x9_removed

(* Positions (code-point indices) X9 removes. *)
let x9_removed_positions classes =
  let acc = ref [] in
  Array.iteri
    (fun i cls -> if is_x9_removed_class cls then acc := i :: !acc)
    classes;
  List.rev !acc

(* Byte expansion invariant: byte_levels length equals
   the UTF-8 byte length, every byte of a code point
   carries that code point's level (removed included),
   levels within 0..125.  This is the shape bidi.rs
   slices by source.range; a violation is a bug in
   resolution, not a convention difference. *)
let check_byte_levels text (info : BP.paragraph_info) =
  let byte_len = String.length text in
  Array.length info.BP.byte_levels = byte_len
  && Array.for_all
       (fun level -> level >= 0 && level <= UC.max_bidi_level)
       info.BP.byte_levels
  &&
  let pos = ref 0 and ok = ref true in
  Array.iteri
    (fun i cp ->
      let len = UC.utf8_len cp in
      for k = 0 to len - 1 do
        if info.BP.byte_levels.(!pos + k) <> info.BP.levels.(i) then
          ok := false
      done;
      pos := !pos + len)
    info.BP.cps;
  !ok && !pos = byte_len

(* Display treatment of removed characters: dropped in
   code-point projection (visual_text drop_removed),
   kept inside their grapheme cluster in grapheme
   projection (ZWJ/ZWNJ joiners travel with their base;
   explicit formatters are zero-width cells project()
   skips). *)
type removed_display = Drop_codepoint | Keep_in_cluster | Skip_zero_width_cell

let removed_display ~grapheme_projection cls =
  if not (is_x9_removed_class cls) then Keep_in_cluster
  else if grapheme_projection then Skip_zero_width_cell
  else Drop_codepoint

(* ---- L1-in-paragraph convention ---- *)

(* UAX #9 L1: reset to paragraph level (1) segment and
   paragraph separators, (2) any sequence of whitespace
   preceding a separator, (3) any trailing whitespace
   at the end of the line/paragraph.  Pinned semantics
   (round 8): ParagraphBidiInfo::new applies L1 once
   over the whole paragraph (trailing = paragraph end);
   reorder_line re-applies L1 inside a wrapped line's
   range before L2.  bidi.rs itself never calls
   reorder_line: it stores paragraph byte levels and
   projects wrapped rows by slicing them, so a wrapped
   row's trailing spaces keep their paragraph-resolved
   level, NOT a per-line L1 reset.  That asymmetry is
   the convention: L1-in-paragraph yes, L1-per-row no.
   Scan details pinned: the whitespace scan walks
   original classes contiguously -- a BN or initiator
   between WS and S/B breaks the "preceding" sequence
   (alternative: skip X9-removed while scanning;
   modelled by [skip_removed] below for golden
   comparison).  Initiators/PDI and removed characters
   are never themselves reset by L1. *)
let l1_reset ?(skip_removed = false) ~para_level classes levels first last =
  let levels = Array.copy levels in
  let n = Array.length classes in
  let first = max 0 first and last = min (n - 1) last in
  if first <= last then begin
    let is_ws i = classes.(i) = UC.Bidi_ws in
    let skippable i = skip_removed && is_x9_removed_class classes.(i) in
    (* (1)+(2): separators and preceding whitespace *)
    let k = ref last in
    while !k >= first do
      match classes.(!k) with
      | UC.Bidi_s | UC.Bidi_b ->
          levels.(!k) <- para_level;
          decr k;
          let scanning = ref true in
          while !scanning && !k >= first do
            if is_ws !k then begin
              levels.(!k) <- para_level;
              decr k
            end
            else if skippable !k then decr k
            else scanning := false
          done
      | _ -> decr k
    done;
    (* (3): trailing whitespace *)
    let k = ref last in
    let scanning = ref true in
    while !scanning && !k >= first do
      if is_ws !k then begin
        levels.(!k) <- para_level;
        decr k
      end
      else if skippable !k then decr k
      else scanning := false
    done
  end;
  levels

(* Positions L1 changes, for golden diffing. *)
let l1_affected ?skip_removed ~para_level classes levels first last =
  let reset = l1_reset ?skip_removed ~para_level classes levels first last in
  let acc = ref [] in
  Array.iteri
    (fun i level -> if level <> levels.(i) then acc := i :: !acc)
    reset;
  List.rev !acc

(* Paragraph L1 is already inside paragraph_bidi_info;
   this exposes the pre-L1 vs post-L1 distinction as a
   check: applying l1_reset again over the whole
   paragraph is idempotent. *)
let l1_idempotent (info : BP.paragraph_info) =
  let n = Array.length info.BP.cps in
  n = 0
  || l1_reset ~para_level:info.BP.para_level info.BP.original_classes
       info.BP.levels 0 (n - 1)
     = info.BP.levels

(* Per-line L1 (reorder_line shape) vs paragraph levels:
   the positions where a wrapped row would reorder
   differently if L1 were re-applied per row.  bidi.rs
   does not re-apply; non-empty here is expected and is
   not a bug. *)
let l1_line_delta (info : BP.paragraph_info) first last =
  l1_affected ~para_level:info.BP.para_level info.BP.original_classes
    info.BP.levels first last

(* Convention registry: each pinned choice, its
   alternative, and what golden would decide it. *)
type convention = {
  name : string;
  pinned : string;
  alternative : string;
  decided_by : string;
}

let conventions =
  [ { name = "X9 initiator byte level";
      pinned = "embedding level before push";
      alternative = "pushed embedding level";
      decided_by = "unicode-bidi 0.3.18 levels golden on RLE/LRE text" };
    { name = "X9 PDF byte level";
      pinned = "level after pop";
      alternative = "level before pop";
      decided_by = "unicode-bidi levels golden on PDF text" };
    { name = "BN byte level";
      pinned = "current embedding level";
      alternative = "paragraph level";
      decided_by = "levels golden on ZWJ/ZWNJ inside RTL embedding" };
    { name = "L1 scope in bidi.rs";
      pinned = "paragraph only; wrapped rows slice paragraph levels";
      alternative = "per-row L1 before projection";
      decided_by = "upstream source (no reorder_line call in bidi.rs)" };
    { name = "L1 whitespace scan";
      pinned = "contiguous original WS; BN/initiator breaks the run";
      alternative = "skip X9-removed while scanning";
      decided_by = "BidiCharacterTest cases with BN before separator" };
    { name = "UCD pin";
      pinned = "15.1.0 local tables for every generated table";
      alternative = "crate data versions (newer, unobtained)";
      decided_by = "upgrade_path gates; network banned until hard rule ends" } ]
