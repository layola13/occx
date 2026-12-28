(* X9/L1 conventions + UCD-delta classification, round 10.
   Upstream: codex-rs/tui at 52baeae; unicode-bidi 0.3.18
   surface as consumed by terminal_hyperlinks/bidi.rs
   (ParagraphBidiInfo::new, Level, bidi_class),
   markdown_render.rs (get_base_direction) and
   text_formatting.rs (bidi_class).  Rounds 8-9 resolved
   UAX #9 levels (Codex_bidi_paragraph) and registered
   the conventions (Codex_ucd_delta); this module
   transcribes the convention semantics themselves as
   checkable functions: the BidiTest 'x' projection and
   comparison, what flipping each pinned choice would
   change (and proof-by-construction that visible levels
   cannot change), L1 decomposed into its three sub-rules
   with the scan-stop semantics, paragraph-vs-row L1 in
   the bidi.rs consumer, and UCD-delta observation
   classification over the crate consumer inventory.
   No crate data is invented: where unicode-bidi 0.3.18
   could differ from the pin, the alternative is modelled
   and the deciding golden named.
   ococ reuse: no bidi engine in ococ lib (mini/notty/
   permission paint/popup, tui_util grapheme engine
   under Codex_buffer_grapheme_diff); Codex_bidi_paragraph,
   Codex_unicode_context and Codex_ucd_delta reused, per
   CONTRACT section 6. *)

module UC = Codex_unicode_context
module BP = Codex_bidi_paragraph
module UD = Codex_ucd_delta

(* ---- X9: the 'x' projection ---- *)

(* UAX #9 X9 removes RLE/LRE/RLO/LRO/PDF/BN from all
   subsequent rules.  BidiTest.txt prints 'x' (no level)
   at those positions; the crate surface needs a level
   per byte, so the pin assigns one (Codex_ucd_delta
   x9_level_rule).  x_levels is the conformance view:
   None exactly at removed positions. *)
let x_levels (info : BP.paragraph_info) =
  Array.mapi
    (fun i level -> if info.BP.removed.(i) then None else Some level)
    info.BP.levels

let x_level_string info =
  String.concat " "
    (Array.to_list
       (Array.map
          (function None -> "x" | Some level -> string_of_int level)
          (x_levels info)))

(* Parse a BidiTest/BidiCharacterTest levels field:
   space-separated levels and 'x'. *)
let parse_x_levels field =
  String.split_on_char ' ' field
  |> List.filter (fun tok -> tok <> "")
  |> List.map (fun tok -> if tok = "x" then None else Some (int_of_string tok))
  |> Array.of_list

type level_mismatch =
  | Removed_position_only of int list
    (* differ only where X9 removed: convention delta *)
  | Visible_mismatch of int list
    (* differ at visible positions: real resolution delta *)
  | Length_mismatch

let compare_x_levels (info : BP.paragraph_info) expected =
  let actual = x_levels info in
  if Array.length actual <> Array.length expected then Length_mismatch
  else begin
    let removed_diffs = ref [] and visible_diffs = ref [] in
    Array.iteri
      (fun i exp ->
        if actual.(i) <> exp then
          if info.BP.removed.(i) then removed_diffs := i :: !removed_diffs
          else visible_diffs := i :: !visible_diffs)
      expected;
    match (List.rev !visible_diffs, List.rev !removed_diffs) with
    | [], [] -> Removed_position_only []
    | [], removed -> Removed_position_only removed
    | visible, _ -> Visible_mismatch visible
  end

(* The pinned byte-level convention restated per class
   (round 9 registry): initiators take the level before
   the push, PDF/PDI after the pop, BN the current
   embedding level, B the paragraph level.  The
   alternatives a crate golden could show are modelled
   as a flip function over removed positions only. *)
type x9_alternative =
  | Pinned
  | Initiators_at_pushed_level
  | Pdf_at_pre_pop_level
  | Bn_at_paragraph_level

(* Positions whose byte level a flip could change:
   exactly the removed positions of the relevant class.
   Visible positions are unreachable by construction --
   this is why the convention is safe to pin: L2 order
   of visible graphemes, projection and row levels of
   visible cells are identical under every alternative. *)
let flip_affected_positions alternative (info : BP.paragraph_info) =
  let affected cls =
    match alternative with
    | Pinned -> false
    | Initiators_at_pushed_level ->
        List.mem cls [ UC.Bidi_rle; UC.Bidi_lre; UC.Bidi_rlo; UC.Bidi_lro ]
    | Pdf_at_pre_pop_level -> cls = UC.Bidi_pdf
    | Bn_at_paragraph_level -> cls = UC.Bidi_bn
  in
  let acc = ref [] in
  Array.iteri
    (fun i cls -> if affected cls then acc := i :: !acc)
    info.BP.original_classes;
  List.rev !acc

let flip_preserves_visible alternative info =
  List.for_all
    (fun i -> info.BP.removed.(i))
    (flip_affected_positions alternative info)

(* Display treatment restated: removed code points are
   dropped in code-point projection, travel inside
   their grapheme cluster in grapheme projection
   (ZWJ/ZWNJ joiners), and explicit formatters are
   zero-width cells project() skips.  Initiators/PDI
   are not X9-removed and keep their level in both
   projections. *)
let removed_display = UD.removed_display

(* ---- L1 decomposed ---- *)

(* UAX #9 L1, three sub-rules over a range:
   (1) segment (S) and paragraph (B) separators reset
       to the paragraph level;
   (2) any sequence of whitespace (WS) preceding a
       separator resets;
   (3) trailing whitespace at the end of the
       line/paragraph resets.
   WS is Bidi_WS only -- S is a separator, not
   whitespace, for (2)/(3); NSM/BN/initiators are not
   WS and stop the (2)/(3) scan under the pinned
   contiguous-scan convention. *)
let l1_rule1_separators ~para_level classes levels first last =
  let levels = Array.copy levels in
  for i = first to last do
    match classes.(i) with
    | UC.Bidi_s | UC.Bidi_b -> levels.(i) <- para_level
    | _ -> ()
  done;
  levels

let l1_rule2_preceding_ws ?(skip_removed = false) ~para_level classes
    levels first last =
  let levels = Array.copy levels in
  for i = first to last do
    match classes.(i) with
    | UC.Bidi_s | UC.Bidi_b ->
        let k = ref (i - 1) in
        let scanning = ref true in
        while !scanning && !k >= first do
          if classes.(!k) = UC.Bidi_ws then begin
            levels.(!k) <- para_level;
            decr k
          end
          else if skip_removed && UD.is_x9_removed_class classes.(!k)
          then decr k
          else scanning := false
        done
    | _ -> ()
  done;
  levels

let l1_rule3_trailing_ws ?(skip_removed = false) ~para_level classes
    levels first last =
  let levels = Array.copy levels in
  let k = ref last in
  let scanning = ref true in
  while !scanning && !k >= first do
    if classes.(!k) = UC.Bidi_ws then begin
      levels.(!k) <- para_level;
      decr k
    end
    else if skip_removed && UD.is_x9_removed_class classes.(!k) then
      decr k
    else scanning := false
  done;
  levels

(* Composition in rule order equals the round-9
   UD.l1_reset (the sub-rules commute: all write the
   same paragraph level, none reads a written level). *)
let l1_composed ?skip_removed ~para_level classes levels first last =
  let lv = l1_rule1_separators ~para_level classes levels first last in
  let lv =
    l1_rule2_preceding_ws ?skip_removed ~para_level classes lv first last
  in
  l1_rule3_trailing_ws ?skip_removed ~para_level classes lv first last

let l1_composition_matches (info : BP.paragraph_info) =
  let n = Array.length info.BP.cps in
  n = 0
  || l1_composed ~para_level:info.BP.para_level
       info.BP.original_classes info.BP.levels 0 (n - 1)
     = UD.l1_reset ~para_level:info.BP.para_level
         info.BP.original_classes info.BP.levels 0 (n - 1)

(* Scan-stop delta: positions where the skip-removed
   alternative resets more whitespace than the pinned
   contiguous scan (BN/initiator between WS and the
   separator or range end). *)
let l1_scan_alternative_delta ~para_level classes levels first last =
  let pinned = UD.l1_reset ~para_level classes levels first last in
  let skipping =
    UD.l1_reset ~skip_removed:true ~para_level classes levels first last
  in
  let acc = ref [] in
  Array.iteri
    (fun i level -> if level <> pinned.(i) then acc := i :: !acc)
    skipping;
  List.rev !acc

(* Paragraph-vs-row L1 in the bidi.rs consumer:
   ParagraphBidiInfo::new applies L1 over the whole
   paragraph; bidi.rs stores byte levels and slices
   them per wrapped row (row_levels), never calling
   reorder_line, so a row's trailing spaces keep their
   paragraph-resolved level.  row_levels_slice is that
   slice; l1_line_delta (round 9) names where per-row
   L1 would have differed. *)
let row_levels_slice (info : BP.paragraph_info) first last =
  Array.sub info.BP.levels first (last - first + 1)

let row_uses_paragraph_l1 = true

(* ---- UCD delta: consumer inventory + classification ---- *)

(* Which upstream files consume which crate surface
   (grep at 52baeae; representative, the width/
   segmentation traits are used across dozens of
   render modules). *)
type crate_consumer = {
  crate_name : string;
  api : string;
  consumers : string;
  pinned_table : string;
}

let crate_consumers =
  [ { crate_name = "unicode-bidi 0.3.18";
      api = "ParagraphBidiInfo::new / Level / bidi_class";
      consumers = "terminal_hyperlinks/bidi.rs";
      pinned_table = "codex_unicode_context + codex_bidi_paragraph (15.1)" };
    { crate_name = "unicode-bidi 0.3.18";
      api = "get_base_direction / Direction";
      consumers = "markdown_render.rs";
      pinned_table = "codex_unicode_context (15.1)" };
    { crate_name = "unicode-bidi 0.3.18";
      api = "bidi_class";
      consumers = "text_formatting.rs";
      pinned_table = "codex_unicode_context (15.1)" };
    { crate_name = "emojis 0.9.1";
      api = "get / iter / skin_tones / name / shortcodes";
      consumers = "dot/reactions.rs";
      pinned_table = "codex_emoji_rgi (emoji 15.1) + codex_emoji_registry" };
    { crate_name = "emojis 0.9.1";
      api = "get validity gate";
      consumers = "dot/typing.rs";
      pinned_table = "codex_emoji_rgi (emoji 15.1)" };
    { crate_name = "unicode-width 0.2.1";
      api = "UnicodeWidthStr / UnicodeWidthChar";
      consumers = "width.rs and render modules across tui/src";
      pinned_table = "codex_unicode_width (15.0) + sequence rules" };
    { crate_name = "unicode-segmentation 1.12.0";
      api = "graphemes(true) / GraphemeCursor";
      consumers = "bottom_pane/textarea, wrapping, bidi project, render";
      pinned_table = "codex_buffer_grapheme_diff tui_util engine (15.1)" };
    { crate_name = "unicode-linebreak 0.1.5";
      api = "linebreaks / opportunities";
      consumers = "live_wrap / markdown line breaking";
      pinned_table = "wrapping modules (15.1 properties)" };
    { crate_name = "icu_properties 2.2.0";
      api = "BidiMirroringGlyph / EastAsianWidth";
      consumers = "terminal_hyperlinks/bidi.rs project, width.rs";
      pinned_table = "codex_unicode_context mirroring (15.1)" } ]

(* Classify an observed pinned-vs-crate difference.
   Equal answers are no delta; a difference on a
   surface whose data the pin cannot contain is the
   registered kind for that surface, never a bug in
   the evaluation code. *)
type observation = {
  surface : string;
  pinned_answer : string;
  crate_answer : string;
}

let classify_observation obs =
  if obs.pinned_answer = obs.crate_answer then None
  else
    List.find_opt
      (fun (entry : UD.delta_entry) -> entry.UD.surface = obs.surface)
      UD.delta_registry
    |> Option.map (fun (entry : UD.delta_entry) -> entry.UD.kind)

(* Upgrade diff classification: range/sequence diffs
   from Codex_ucd_delta become registry entries only
   through this gate -- every change classified, none
   silently absorbed. *)
let classify_range_changes changes =
  List.map
    (fun change ->
      match change with
      | UD.Range_added _ -> UD.New_codepoint_assigned
      | UD.Range_removed _ -> UD.Property_value_changed
      | UD.Range_value_changed _ -> UD.Property_value_changed)
    changes

let classify_sequence_diff (diff : UD.sequence_diff) =
  ( List.map (fun _ -> UD.New_rgi_sequence) diff.UD.added,
    List.map (fun _ -> UD.Sequence_requalified) diff.UD.removed )

(* The deciding goldens, restated from the round-9
   convention registry with the consumer that observes
   each: post-hard-rule oracle work, not transcription
   gaps. *)
let deciding_goldens = UD.conventions
