(* UAX #9 paragraph-level bidi resolution, round 8.
   Upstream: codex-rs/tui at 52baeae consumes unicode-bidi
   0.3.18 (Cargo.lock) in terminal_hyperlinks/bidi.rs
   (ParagraphBidiInfo::new(text, base) levels per byte,
   ParagraphBidiInfo::reorder_visual, Level::ltr/rtl/raise),
   markdown_render.rs (get_base_direction) and
   text_formatting.rs (bidi_class,
   contains_rtl_or_arabic_number).  Round 7
   (codex_unicode_context) transcribed the classes,
   mirroring pairs, base-direction scan, L2 reorder and
   the resolve guards, with levels as an input; this
   module transcribes the missing level resolution
   itself: UAX #9 (Unicode 15.1) rules P1-P3, X1-X10
   (explicit embeddings/overrides/isolates, BD13
   isolating run sequences), W1-W7, N0 (BD16 bracket
   pairs) / N1 / N2, I1-I2, L1, and the L2/L4 display
   projection over the resolved levels.  That is exactly
   the ParagraphBidiInfo::new / BidiInfo::new surface of
   the crate; crate-internal choices where UAX #9 leaves
   X9-removed characters level-less (BidiTest.txt prints
   'x' for them) are pinned in the notes at each rule and
   listed as oracle-round long tail in COVERAGE.md.
   Unicode data: Bidi_Class + BidiMirroring from
   Codex_unicode_context (UCD 15.1.0 local); the bracket
   table below is generated mechanically from local
   /usr/share/unicode/BidiBrackets.txt (15.1.0).
   ococ reuse: no bidi engine exists in ococ lib
   (tui_util/tui_input/mini/tui_notty carry grapheme,
   editor and paint only; grep for bidi finds no engine),
   so the algorithm is new-written; it reuses
   Codex_unicode_context.bidi_class / mirroring_glyph /
   reorder_visual / level helpers (which carry the ococ
   tui_util grapheme engine underneath) and
   Codex_fuzzy_match.codepoints/encode_cp, per CONTRACT
   section 6 (no dune dependency on ococ main library). *)

module UC = Codex_unicode_context

type bidi_class = UC.bidi_class

(* ---- generated: BidiBrackets.txt 15.1.0 ----
   (code point, paired bracket, is_open).  BD16 pairs are
   identified on characters whose resolved class is ON
   and which appear here. *)
let bracket_table : (int * int * bool) array = [|
  (0x28, 0x29, true);
  (0x29, 0x28, false);
  (0x5B, 0x5D, true);
  (0x5D, 0x5B, false);
  (0x7B, 0x7D, true);
  (0x7D, 0x7B, false);
  (0xF3A, 0xF3B, true);
  (0xF3B, 0xF3A, false);
  (0xF3C, 0xF3D, true);
  (0xF3D, 0xF3C, false);
  (0x169B, 0x169C, true);
  (0x169C, 0x169B, false);
  (0x2045, 0x2046, true);
  (0x2046, 0x2045, false);
  (0x207D, 0x207E, true);
  (0x207E, 0x207D, false);
  (0x208D, 0x208E, true);
  (0x208E, 0x208D, false);
  (0x2308, 0x2309, true);
  (0x2309, 0x2308, false);
  (0x230A, 0x230B, true);
  (0x230B, 0x230A, false);
  (0x2329, 0x232A, true);
  (0x232A, 0x2329, false);
  (0x2768, 0x2769, true);
  (0x2769, 0x2768, false);
  (0x276A, 0x276B, true);
  (0x276B, 0x276A, false);
  (0x276C, 0x276D, true);
  (0x276D, 0x276C, false);
  (0x276E, 0x276F, true);
  (0x276F, 0x276E, false);
  (0x2770, 0x2771, true);
  (0x2771, 0x2770, false);
  (0x2772, 0x2773, true);
  (0x2773, 0x2772, false);
  (0x2774, 0x2775, true);
  (0x2775, 0x2774, false);
  (0x27C5, 0x27C6, true);
  (0x27C6, 0x27C5, false);
  (0x27E6, 0x27E7, true);
  (0x27E7, 0x27E6, false);
  (0x27E8, 0x27E9, true);
  (0x27E9, 0x27E8, false);
  (0x27EA, 0x27EB, true);
  (0x27EB, 0x27EA, false);
  (0x27EC, 0x27ED, true);
  (0x27ED, 0x27EC, false);
  (0x27EE, 0x27EF, true);
  (0x27EF, 0x27EE, false);
  (0x2983, 0x2984, true);
  (0x2984, 0x2983, false);
  (0x2985, 0x2986, true);
  (0x2986, 0x2985, false);
  (0x2987, 0x2988, true);
  (0x2988, 0x2987, false);
  (0x2989, 0x298A, true);
  (0x298A, 0x2989, false);
  (0x298B, 0x298C, true);
  (0x298C, 0x298B, false);
  (0x298D, 0x2990, true);
  (0x298E, 0x298F, false);
  (0x298F, 0x298E, true);
  (0x2990, 0x298D, false);
  (0x2991, 0x2992, true);
  (0x2992, 0x2991, false);
  (0x2993, 0x2994, true);
  (0x2994, 0x2993, false);
  (0x2995, 0x2996, true);
  (0x2996, 0x2995, false);
  (0x2997, 0x2998, true);
  (0x2998, 0x2997, false);
  (0x29D8, 0x29D9, true);
  (0x29D9, 0x29D8, false);
  (0x29DA, 0x29DB, true);
  (0x29DB, 0x29DA, false);
  (0x29FC, 0x29FD, true);
  (0x29FD, 0x29FC, false);
  (0x2E22, 0x2E23, true);
  (0x2E23, 0x2E22, false);
  (0x2E24, 0x2E25, true);
  (0x2E25, 0x2E24, false);
  (0x2E26, 0x2E27, true);
  (0x2E27, 0x2E26, false);
  (0x2E28, 0x2E29, true);
  (0x2E29, 0x2E28, false);
  (0x2E55, 0x2E56, true);
  (0x2E56, 0x2E55, false);
  (0x2E57, 0x2E58, true);
  (0x2E58, 0x2E57, false);
  (0x2E59, 0x2E5A, true);
  (0x2E5A, 0x2E59, false);
  (0x2E5B, 0x2E5C, true);
  (0x2E5C, 0x2E5B, false);
  (0x3008, 0x3009, true);
  (0x3009, 0x3008, false);
  (0x300A, 0x300B, true);
  (0x300B, 0x300A, false);
  (0x300C, 0x300D, true);
  (0x300D, 0x300C, false);
  (0x300E, 0x300F, true);
  (0x300F, 0x300E, false);
  (0x3010, 0x3011, true);
  (0x3011, 0x3010, false);
  (0x3014, 0x3015, true);
  (0x3015, 0x3014, false);
  (0x3016, 0x3017, true);
  (0x3017, 0x3016, false);
  (0x3018, 0x3019, true);
  (0x3019, 0x3018, false);
  (0x301A, 0x301B, true);
  (0x301B, 0x301A, false);
  (0xFE59, 0xFE5A, true);
  (0xFE5A, 0xFE59, false);
  (0xFE5B, 0xFE5C, true);
  (0xFE5C, 0xFE5B, false);
  (0xFE5D, 0xFE5E, true);
  (0xFE5E, 0xFE5D, false);
  (0xFF08, 0xFF09, true);
  (0xFF09, 0xFF08, false);
  (0xFF3B, 0xFF3D, true);
  (0xFF3D, 0xFF3B, false);
  (0xFF5B, 0xFF5D, true);
  (0xFF5D, 0xFF5B, false);
  (0xFF5F, 0xFF60, true);
  (0xFF60, 0xFF5F, false);
  (0xFF62, 0xFF63, true);
  (0xFF63, 0xFF62, false);
|]

let bracket_info cp =
  let lo = ref 0 and hi = ref (Array.length bracket_table - 1) in
  let found = ref None in
  while !found = None && !lo <= !hi do
    let mid = (!lo + !hi) / 2 in
    let c, paired, is_open = bracket_table.(mid) in
    if cp < c then hi := mid - 1
    else if cp > c then lo := mid + 1
    else found := Some (paired, is_open)
  done;
  !found

(* BD16 canonical-equivalence note: U+2329/U+3008 and
   U+232A/U+3009 are treated as equivalent brackets. *)
let bracket_equiv cp =
  match cp with 0x2329 -> 0x3008 | 0x232A -> 0x3009 | _ -> cp

(* ---- P2/P3: paragraph embedding level ---- *)

(* P2: first strong character (L, R or AL), skipping the
   contents of isolate sequences (LRI/RLI/FSI .. PDI).
   This is NOT get_base_direction (round 7): that crate
   helper reports Mixed when both kinds occur anywhere;
   P2 stops at the first strong outside isolates.
   Returns Some level, or None for P3 to default. *)
let first_strong_level_cps cps =
  let depth = ref 0 in
  let result = ref None in
  List.iter
    (fun cp ->
      if !result = None then
        match UC.bidi_class cp with
        | UC.Bidi_lri | UC.Bidi_rli | UC.Bidi_fsi -> incr depth
        | UC.Bidi_pdi -> if !depth > 0 then decr depth
        | UC.Bidi_l -> if !depth = 0 then result := Some 0
        | UC.Bidi_r | UC.Bidi_al -> if !depth = 0 then result := Some 1
        | _ -> ())
    cps;
  !result

let paragraph_level_cps cps =
  match first_strong_level_cps cps with Some l -> l | None -> 0

(* X5c FSI direction: P2/P3 applied to the isolate
   contents following the FSI, up to its matching PDI
   (nested isolates skipped by the same scan); RLI if
   the first strong is R/AL, else LRI.  [cps] is the
   whole paragraph, [i] the FSI index. *)
let fsi_is_rtl cps i =
  let n = Array.length cps in
  let depth = ref 0 in
  let result = ref None in
  let j = ref (i + 1) in
  while !result = None && !j < n do
    (match UC.bidi_class cps.(!j) with
     | UC.Bidi_lri | UC.Bidi_rli | UC.Bidi_fsi -> incr depth
     | UC.Bidi_pdi ->
         if !depth = 0 then result := Some false (* matching PDI: P3 *)
         else decr depth
     | UC.Bidi_l -> if !depth = 0 then result := Some false
     | UC.Bidi_r | UC.Bidi_al -> if !depth = 0 then result := Some true
     | _ -> ());
    incr j
  done;
  match !result with Some b -> b | None -> false

(* ---- resolved paragraph ---- *)

type paragraph_info = {
  para_level : int;
  cps : int array;
  original_classes : bidi_class array;
  (* classes after X6 override, W, N rules (per code point) *)
  resolved_classes : bidi_class array;
  levels : int array; (* per code point *)
  byte_levels : int array; (* per UTF-8 byte, crate shape *)
  removed : bool array; (* X9: RLE/LRE/RLO/LRO/PDF/BN *)
}

let least_odd_greater level = if level mod 2 = 0 then level + 1 else level + 2
let least_even_greater level = if level mod 2 = 1 then level + 1 else level + 2

type override = Override_neutral | Override_l | Override_r

(* X1 directional status stack entry *)
type stack_entry = {
  entry_level : int;
  entry_override : override;
  entry_isolate : bool;
}

let is_isolate_initiator = function
  | UC.Bidi_lri | UC.Bidi_rli | UC.Bidi_fsi -> true
  | _ -> false

let is_x9_removed = function
  | UC.Bidi_rle | UC.Bidi_lre | UC.Bidi_rlo | UC.Bidi_lro | UC.Bidi_pdf
  | UC.Bidi_bn ->
      true
  | _ -> false

(* ParagraphBidiInfo::new(text, base_level): one
   paragraph.  [base_level] is the crate's Option<Level>:
   None runs P2/P3; Some l forces the paragraph level
   (bidi.rs passes Level::ltr when the text contains '&',
   and fills heading bytes with Level::ltr afterwards).
   A B inside the text is X8 (level = paragraph level,
   stack reset); splitting on B is BidiInfo::new below. *)
let paragraph_bidi_info_cps ?base_level cps =
  let n = Array.length cps in
  let para_level =
    match base_level with
    | Some l -> l
    | None -> paragraph_level_cps (Array.to_list cps)
  in
  let original = Array.map UC.bidi_class cps in
  let resolved = Array.copy original in
  let levels = Array.make n para_level in
  let removed = Array.map is_x9_removed original in
  (* matching PDI for each isolate initiator / initiator
     for each PDI, by index, recorded during X rules for
     BD13 sequence construction; -1 = unmatched. *)
  let matching_pdi = Array.make n (-1) in
  let matching_initiator = Array.make n (-1) in
  (* X1: initialize stack, counters *)
  let stack =
    ref [ { entry_level = para_level; entry_override = Override_neutral;
            entry_isolate = false } ]
  in
  let overflow_isolate = ref 0 in
  let overflow_embedding = ref 0 in
  let valid_isolate = ref 0 in
  (* initiator index parallel to stack entries (-1 bottom) *)
  let stack_initiators = ref [ -1 ] in
  let top () = List.hd !stack in
  let current_level () = (top ()).entry_level in
  let push entry initiator =
    stack := entry :: !stack;
    stack_initiators := initiator :: !stack_initiators
  in
  let pop () =
    stack := List.tl !stack;
    stack_initiators := List.tl !stack_initiators
  in
  (* X2-X5: explicit embedding / override initiators.
     The initiator's own level: UAX #9 assigns none (X9
     removes it); the crate surface needs a byte level,
     taken as the embedding level in effect before the
     push (same convention X5a/X5b mandate for isolates). *)
  let explicit_embedding i new_level override =
    levels.(i) <- current_level ();
    if
      new_level <= UC.max_bidi_level && !overflow_isolate = 0
      && !overflow_embedding = 0
    then
      push
        { entry_level = new_level; entry_override = override;
          entry_isolate = false }
        (-1)
    else if !overflow_isolate = 0 then incr overflow_embedding
  in
  (* X5a/X5b/X5c: isolate initiators *)
  let isolate_initiator i new_level =
    levels.(i) <- current_level ();
    if !overflow_isolate > 0 || new_level > UC.max_bidi_level then
      incr overflow_isolate
    else begin
      incr valid_isolate;
      push
        { entry_level = new_level; entry_override = Override_neutral;
          entry_isolate = true }
        i
    end
  in
  for i = 0 to n - 1 do
    match original.(i) with
    | UC.Bidi_rle -> explicit_embedding i (least_odd_greater (current_level ())) Override_neutral
    | UC.Bidi_lre -> explicit_embedding i (least_even_greater (current_level ())) Override_neutral
    | UC.Bidi_rlo -> explicit_embedding i (least_odd_greater (current_level ())) Override_r
    | UC.Bidi_lro -> explicit_embedding i (least_even_greater (current_level ())) Override_l
    | UC.Bidi_rli -> isolate_initiator i (least_odd_greater (current_level ()))
    | UC.Bidi_lri -> isolate_initiator i (least_even_greater (current_level ()))
    | UC.Bidi_fsi ->
        let new_level =
          if fsi_is_rtl cps i then least_odd_greater (current_level ())
          else least_even_greater (current_level ())
        in
        isolate_initiator i new_level
    | UC.Bidi_pdi ->
        (* X6a *)
        if !overflow_isolate > 0 then begin
          decr overflow_isolate;
          levels.(i) <- current_level ()
        end
        else if !valid_isolate = 0 then levels.(i) <- current_level ()
        else begin
          overflow_embedding := 0;
          while not (top ()).entry_isolate do
            pop ()
          done;
          let initiator = List.hd !stack_initiators in
          pop ();
          decr valid_isolate;
          if initiator >= 0 then begin
            matching_pdi.(initiator) <- i;
            matching_initiator.(i) <- initiator
          end;
          (* PDI level: embedding level outside the isolate *)
          levels.(i) <- current_level ()
        end
    | UC.Bidi_pdf ->
        (* X7; own level after the pop (X9-removed, see
           note at explicit_embedding) *)
        if !overflow_isolate > 0 then ()
        else if !overflow_embedding > 0 then decr overflow_embedding
        else if List.length !stack >= 2 && not (top ()).entry_isolate then
          pop ();
        levels.(i) <- current_level ()
    | UC.Bidi_b ->
        (* X8: paragraph separator *)
        levels.(i) <- para_level;
        stack :=
          [ { entry_level = para_level;
              entry_override = Override_neutral; entry_isolate = false } ];
        stack_initiators := [ -1 ];
        overflow_isolate := 0;
        overflow_embedding := 0;
        valid_isolate := 0
    | UC.Bidi_bn ->
        (* X6 excludes BN; level is the current embedding
           level, class unchanged, X9-removed below *)
        levels.(i) <- current_level ()
    | _ ->
        (* X6: all other types *)
        levels.(i) <- current_level ();
        (match (top ()).entry_override with
         | Override_l -> resolved.(i) <- UC.Bidi_l
         | Override_r -> resolved.(i) <- UC.Bidi_r
         | Override_neutral -> ())
  done;
  (* X9: RLE/LRE/RLO/LRO/PDF/BN are removed for all
     subsequent rules (levels above stand). *)
  (* X10 / BD13: isolating run sequences over the
     non-removed characters.  A level run is a maximal
     contiguous (ignoring removed) sequence at one level.
     A sequence starts at a run that does not begin with
     a PDI having a matching initiator, and extends
     while its last run ends with an isolate initiator
     whose matching PDI begins another run. *)
  let visible =
    let acc = ref [] in
    for i = n - 1 downto 0 do
      if not removed.(i) then acc := i :: !acc
    done;
    Array.of_list !acc
  in
  let nv = Array.length visible in
  (* run id per visible position; runs as visible ranges *)
  let run_of_pos = Array.make nv (-1) in
  let runs = ref [] in
  let pos = ref 0 in
  while !pos < nv do
    let start = !pos in
    let lvl = levels.(visible.(start)) in
    while !pos < nv && levels.(visible.(!pos)) = lvl do
      run_of_pos.(!pos) <- List.length !runs;
      incr pos
    done;
    runs := (start, !pos - 1) :: !runs
  done;
  let runs = Array.of_list (List.rev !runs) in
  let nruns = Array.length runs in
  (* visible position of each character index, -1 removed *)
  let pos_of_index = Array.make n (-1) in
  Array.iteri (fun p i -> pos_of_index.(i) <- p) visible;
  let run_starts_with_matched_pdi r =
    let s, _ = runs.(r) in
    let i = visible.(s) in
    original.(i) = UC.Bidi_pdi && matching_initiator.(i) >= 0
  in
  let sequences = ref [] in
  let in_sequence = Array.make nruns false in
  for r = 0 to nruns - 1 do
    if (not in_sequence.(r)) && not (run_starts_with_matched_pdi r) then begin
      let seq = ref [ r ] in
      in_sequence.(r) <- true;
      let extending = ref true in
      while !extending do
        let _, e = runs.(List.hd !seq) in
        let last = visible.(e) in
        if is_isolate_initiator original.(last) && matching_pdi.(last) >= 0
        then begin
          let pdi_pos = pos_of_index.(matching_pdi.(last)) in
          let next_run = run_of_pos.(pdi_pos) in
          if in_sequence.(next_run) then extending := false
          else begin
            in_sequence.(next_run) <- true;
            seq := next_run :: !seq
          end
        end
        else extending := false
      done;
      sequences := List.rev !seq :: !sequences
    end
  done;
  (* Any run still unclaimed (can only be a matched-PDI
     run whose initiator run was itself claimed through a
     different path) forms its own sequence. *)
  for r = 0 to nruns - 1 do
    if not in_sequence.(r) then sequences := [ r ] :: !sequences
  done;
  let sequences = List.rev !sequences in
  (* per-sequence W/N/I resolution *)
  let resolve_sequence seq_runs =
    let idxs =
      List.concat_map
        (fun r ->
          let s, e = runs.(r) in
          List.init (e - s + 1) (fun k -> visible.(s + k)))
        seq_runs
      |> Array.of_list
    in
    let m = Array.length idxs in
    if m = 0 then ()
    else begin
      let seq_level = levels.(idxs.(0)) in
      let embedding_dir = if seq_level mod 2 = 0 then UC.Bidi_l else UC.Bidi_r in
      (* X10 sos/eos: higher of the sequence edge level
         and the neighbouring character's level in the
         paragraph (paragraph level at the edges, and for
         eos when the sequence ends in an unmatched
         isolate initiator); even -> L, odd -> R. *)
      let first_pos = pos_of_index.(idxs.(0)) in
      let last_pos = pos_of_index.(idxs.(m - 1)) in
      let sos_level =
        if first_pos = 0 then max seq_level para_level
        else max seq_level levels.(visible.(first_pos - 1))
      in
      let last_idx = idxs.(m - 1) in
      let eos_level =
        if
          is_isolate_initiator original.(last_idx)
          && matching_pdi.(last_idx) < 0
        then max seq_level para_level
        else if last_pos = nv - 1 then max seq_level para_level
        else max seq_level levels.(visible.(last_pos + 1))
      in
      let sos = if sos_level mod 2 = 0 then UC.Bidi_l else UC.Bidi_r in
      let eos = if eos_level mod 2 = 0 then UC.Bidi_l else UC.Bidi_r in
      let cls k = resolved.(idxs.(k)) in
      let set k c = resolved.(idxs.(k)) <- c in
      (* W1: NSM takes the previous type; sos at start *)
      for k = 0 to m - 1 do
        if cls k = UC.Bidi_nsm then set k (if k = 0 then sos else cls (k - 1))
      done;
      (* W2: EN -> AN when the first preceding strong
         (searching back to sos) is AL *)
      for k = 0 to m - 1 do
        if cls k = UC.Bidi_en then begin
          let strong = ref sos in
          let j = ref (k - 1) in
          let searching = ref true in
          while !searching && !j >= 0 do
            (match cls !j with
             | UC.Bidi_l | UC.Bidi_r | UC.Bidi_al ->
                 strong := cls !j;
                 searching := false
             | _ -> ());
            decr j
          done;
          if !strong = UC.Bidi_al then set k UC.Bidi_an
        end
      done;
      (* W3: AL -> R *)
      for k = 0 to m - 1 do
        if cls k = UC.Bidi_al then set k UC.Bidi_r
      done;
      (* W4: single ES between ENs; single CS between
         numbers of the same type *)
      for k = 1 to m - 2 do
        match cls k with
        | UC.Bidi_es ->
            if cls (k - 1) = UC.Bidi_en && cls (k + 1) = UC.Bidi_en then
              set k UC.Bidi_en
        | UC.Bidi_cs ->
            if
              (cls (k - 1) = UC.Bidi_en && cls (k + 1) = UC.Bidi_en)
              || (cls (k - 1) = UC.Bidi_an && cls (k + 1) = UC.Bidi_an)
            then set k (cls (k - 1))
        | _ -> ()
      done;
      (* W5: ET sequences adjacent to EN become EN *)
      let k = ref 0 in
      while !k < m do
        if cls !k = UC.Bidi_et then begin
          let s = !k in
          while !k < m && cls !k = UC.Bidi_et do
            incr k
          done;
          let e = !k - 1 in
          if
            (s > 0 && cls (s - 1) = UC.Bidi_en)
            || (e + 1 < m && cls (e + 1) = UC.Bidi_en)
          then
            for t = s to e do
              set t UC.Bidi_en
            done
        end
        else incr k
      done;
      (* W6: remaining ET/ES/CS -> ON *)
      for k = 0 to m - 1 do
        match cls k with
        | UC.Bidi_et | UC.Bidi_es | UC.Bidi_cs -> set k UC.Bidi_on
        | _ -> ()
      done;
      (* W7: EN -> L when the first preceding strong
         (searching back to sos) is L *)
      for k = 0 to m - 1 do
        if cls k = UC.Bidi_en then begin
          let strong = ref sos in
          let j = ref (k - 1) in
          let searching = ref true in
          while !searching && !j >= 0 do
            (match cls !j with
             | UC.Bidi_l | UC.Bidi_r ->
                 strong := cls !j;
                 searching := false
             | _ -> ());
            decr j
          done;
          if !strong = UC.Bidi_l then set k UC.Bidi_l
        end
      done;
      (* N0 / BD16: bracket pairs.  Identify pairs with a
         stack of at most 63 openers; on a closer, search
         the stack top-down for the matching opener
         (canonical equivalents identified); openers above
         the match are discarded unpaired.  Pairs are
         then processed in order of the opening bracket. *)
      let bracket_pairs = ref [] in
      let opener_stack = ref [] in
      for k = 0 to m - 1 do
        if cls k = UC.Bidi_on then
          match bracket_info cps.(idxs.(k)) with
          | Some (_, true) ->
              if List.length !opener_stack < 63 then
                opener_stack := k :: !opener_stack
          | Some (paired, false) ->
              let want = bracket_equiv paired in
              let rec search depth = function
                | [] -> None
                | o :: rest ->
                    if bracket_equiv cps.(idxs.(o)) = want then
                      Some (depth, o, rest)
                    else search (depth + 1) rest
              in
              (match search 0 !opener_stack with
               | Some (_, o, rest) ->
                   bracket_pairs := (o, k) :: !bracket_pairs;
                   opener_stack := rest
               | None -> ())
          | None -> ()
      done;
      let bracket_pairs =
        List.sort (fun (a, _) (b, _) -> compare a b) !bracket_pairs
      in
      (* strong direction for N0: EN/AN count as R *)
      let strong_dir = function
        | UC.Bidi_l -> Some UC.Bidi_l
        | UC.Bidi_r | UC.Bidi_en | UC.Bidi_an -> Some UC.Bidi_r
        | _ -> None
      in
      List.iter
        (fun (o, c) ->
          let enclosed = ref [] in
          for k = o + 1 to c - 1 do
            match strong_dir (cls k) with
            | Some d -> enclosed := d :: !enclosed
            | None -> ()
          done;
          let opposite =
            if embedding_dir = UC.Bidi_l then UC.Bidi_r else UC.Bidi_l
          in
          let new_type =
            if List.mem embedding_dir !enclosed then Some embedding_dir
            else if List.mem opposite !enclosed then begin
              (* N0c: preceding strong context (to sos) *)
              let context = ref sos in
              let j = ref (o - 1) in
              let searching = ref true in
              while !searching && !j >= 0 do
                (match strong_dir (cls !j) with
                 | Some d ->
                     context := d;
                     searching := false
                 | None -> ());
                decr j
              done;
              if !context = opposite then Some opposite
              else Some embedding_dir
            end
            else None
          in
          match new_type with
          | None -> ()
          | Some t ->
              set o t;
              set c t;
              (* NSMs following either bracket of a changed
                 pair take the bracket's type.  Their W1
                 class was ON (from the bracket), so test
                 the original class. *)
              let follow k =
                let j = ref (k + 1) in
                while
                  !j < m && original.(idxs.(!j)) = UC.Bidi_nsm
                do
                  set !j t;
                  incr j
                done
              in
              follow o;
              follow c)
        bracket_pairs;
      (* N1/N2: neutrals are ON, WS, S, B and the isolate
         initiators / PDI (their levels are already fixed
         by X5/X6a and I1/I2 skip them below). *)
      let is_neutral = function
        | UC.Bidi_on | UC.Bidi_ws | UC.Bidi_s | UC.Bidi_b | UC.Bidi_lri
        | UC.Bidi_rli | UC.Bidi_fsi | UC.Bidi_pdi ->
            true
        | _ -> false
      in
      let k = ref 0 in
      while !k < m do
        if is_neutral (cls !k) then begin
          let s = !k in
          while !k < m && is_neutral (cls !k) do
            incr k
          done;
          let e = !k - 1 in
          let before = if s = 0 then sos else cls (s - 1) in
          let after = if e = m - 1 then eos else cls (e + 1) in
          let dir_of = function
            | UC.Bidi_l -> UC.Bidi_l
            | UC.Bidi_r | UC.Bidi_en | UC.Bidi_an -> UC.Bidi_r
            | c -> c
          in
          let t =
            if dir_of before = dir_of after then dir_of before
            else embedding_dir
          in
          for t2 = s to e do
            (* keep initiator/PDI classes; only true
               neutrals change type *)
            match cls t2 with
            | UC.Bidi_on | UC.Bidi_ws | UC.Bidi_s | UC.Bidi_b -> set t2 t
            | _ -> ()
          done
        end
        else incr k
      done;
      (* I1/I2: implicit levels.  Isolate initiators and
         PDI keep their X-rule levels. *)
      for k = 0 to m - 1 do
        let i = idxs.(k) in
        if not (is_isolate_initiator original.(i) || original.(i) = UC.Bidi_pdi)
        then begin
          let lvl = levels.(i) in
          levels.(i) <-
            (if lvl mod 2 = 0 then
               (* I1 *)
               match cls k with
               | UC.Bidi_r -> lvl + 1
               | UC.Bidi_an | UC.Bidi_en -> lvl + 2
               | _ -> lvl
             else
               (* I2 *)
               match cls k with
               | UC.Bidi_l | UC.Bidi_en | UC.Bidi_an -> lvl + 1
               | _ -> lvl)
        end
      done
    end
  in
  List.iter resolve_sequence sequences;
  (* L1: reset segment/paragraph separators and any
     whitespace sequence preceding them or ending the
     paragraph to the paragraph level.  (Per-line L1 for
     wrapped lines is reorder_line below.) *)
  let reset_l1_range first last =
    (* [first, last] inclusive code-point indices *)
    let k = ref last in
    while !k >= first do
      match original.(!k) with
      | UC.Bidi_s | UC.Bidi_b ->
          levels.(!k) <- para_level;
          decr k;
          while !k >= first && original.(!k) = UC.Bidi_ws do
            levels.(!k) <- para_level;
            decr k
          done
      | _ -> decr k
    done;
    let k = ref last in
    while !k >= first && original.(!k) = UC.Bidi_ws do
      levels.(!k) <- para_level;
      decr k
    done
  in
  if n > 0 then reset_l1_range 0 (n - 1);
  let byte_levels =
    let acc = ref [] in
    for i = n - 1 downto 0 do
      for _ = 1 to UC.utf8_len cps.(i) do
        acc := levels.(i) :: !acc
      done
    done;
    Array.of_list !acc
  in
  { para_level; cps; original_classes = original;
    resolved_classes = resolved; levels; byte_levels; removed }

let paragraph_bidi_info ?base_level text =
  paragraph_bidi_info_cps ?base_level
    (Array.of_list (Codex_fuzzy_match.codepoints text))

(* ---- P1 / BidiInfo::new: split into paragraphs ---- *)

type bidi_info = {
  paragraphs : (int * int * int) list;
  (* (byte start, byte end exclusive, paragraph level);
     the B separator belongs to the paragraph it ends *)
  info_byte_levels : int array;
  info_original_classes : bidi_class array; (* per byte *)
}

(* P1: split at B; each paragraph resolved separately
   (base_level, when given, applies to every paragraph,
   as in the crate).  A trailing B does not create an
   extra empty paragraph; empty text is one empty
   paragraph at the base/default level. *)
let bidi_info ?base_level text =
  let cps = Array.of_list (Codex_fuzzy_match.codepoints text) in
  let n = Array.length cps in
  let byte_offset = Array.make (n + 1) 0 in
  for i = 0 to n - 1 do
    byte_offset.(i + 1) <- byte_offset.(i) + UC.utf8_len cps.(i)
  done;
  let ranges = ref [] in
  let start = ref 0 in
  for i = 0 to n - 1 do
    if UC.bidi_class cps.(i) = UC.Bidi_b then begin
      ranges := (!start, i + 1) :: !ranges;
      start := i + 1
    end
  done;
  if !start < n || n = 0 then ranges := (!start, n) :: !ranges;
  let ranges = List.rev !ranges in
  let paragraphs = ref [] in
  let byte_levels = ref [] in
  let byte_classes = ref [] in
  List.iter
    (fun (s, e) ->
      let sub = Array.sub cps s (e - s) in
      let info = paragraph_bidi_info_cps ?base_level sub in
      paragraphs :=
        (byte_offset.(s), byte_offset.(e), info.para_level) :: !paragraphs;
      byte_levels := Array.to_list info.byte_levels :: !byte_levels;
      let classes = ref [] in
      Array.iteri
        (fun i cp ->
          for _ = 1 to UC.utf8_len cp do
            classes := info.original_classes.(i) :: !classes
          done)
        sub;
      byte_classes := List.rev !classes :: !byte_classes)
    ranges;
  { paragraphs = List.rev !paragraphs;
    info_byte_levels = Array.of_list (List.concat (List.rev !byte_levels));
    info_original_classes =
      Array.of_list (List.concat (List.rev !byte_classes)) }

(* ---- L1/L2 per line, L4 mirroring, display ---- *)

(* BidiInfo::reorder_line shape: apply L1 within the
   line's code-point range of a resolved paragraph, then
   L2 (Codex_unicode_context.reorder_visual).  Returns
   visual order as paragraph code-point indices. *)
let reorder_line info first last =
  let levels = Array.copy info.levels in
  let k = ref last in
  while !k >= first do
    match info.original_classes.(!k) with
    | UC.Bidi_s | UC.Bidi_b ->
        levels.(!k) <- info.para_level;
        decr k;
        while !k >= first && info.original_classes.(!k) = UC.Bidi_ws do
          levels.(!k) <- info.para_level;
          decr k
        done
    | _ -> decr k
  done;
  let k = ref last in
  while !k >= first && info.original_classes.(!k) = UC.Bidi_ws do
    levels.(!k) <- info.para_level;
    decr k
  done;
  let line_levels = Array.sub levels first (last - first + 1) in
  List.map (fun i -> i + first) (UC.reorder_visual line_levels)

(* L2 visual order of the whole paragraph. *)
let visual_order info = UC.reorder_visual info.levels

(* Display projection: L2 order, L4 mirroring at odd
   levels (BidiMirroring glyph of the code point), X9
   removed characters dropped when [drop_removed]
   (default true: explicit formatting and BN are not
   displayed; ZWJ/ZWNJ are BN, so callers projecting
   graphemes should use the round-7 grapheme projection
   with these levels instead -- bidi.rs does exactly
   that, keeping joiners inside their cluster).  L3
   (combining marks reorder with their base) is the
   grapheme-cluster projection's job, same reason. *)
let visual_text ?(drop_removed = true) info =
  let buf = Buffer.create 64 in
  List.iter
    (fun i ->
      if not (drop_removed && info.removed.(i)) then begin
        let cp = info.cps.(i) in
        let cp =
          if UC.is_rtl_level info.levels.(i) then
            match UC.mirroring_glyph cp with Some m -> m | None -> cp
          else cp
        in
        Codex_fuzzy_match.encode_cp buf cp
      end)
    (visual_order info);
  Buffer.contents buf

(* Convenience matching bidi.rs resolve_paragraphs: the
   byte levels it stores on the source, with an optional
   forced LTR base (the '&' rule) and heading prefix
   filled with Level::ltr.  URL/literal masking and the
   colour-prose guards stay in the caller (round 7). *)
let resolve_byte_levels ?(force_ltr = false) ?(heading = 0) text =
  let base_level = if force_ltr then Some UC.level_ltr else None in
  let info = paragraph_bidi_info ?base_level text in
  let levels = Array.copy info.byte_levels in
  for i = 0 to min heading (Array.length levels) - 1 do
    levels.(i) <- UC.level_ltr
  done;
  levels
