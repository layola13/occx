(* Grapheme/width precision corners, round 5.
   Upstream: tui/src/width.rs (AmbiguousWidth::widens/
   line_width/measure, display_width, physical_row_count,
   usable_content_width[_u16]), line_truncation.rs
   (span_width/line_width per-grapheme cell width,
   truncate_line_to_width, truncate_line_with_ellipsis
   [_if_overflow], document_label/filename_label/
   middle_label), live_wrap.rs (Row/RowBuilder/
   take_prefix_by_width).
   ococ reuse: grapheme segmentation + emoji/ZWJ width
   engine is Codex_buffer_grapheme_diff (which carries ococ
   lib/tui_util.ml UAX #29 engine verbatim, CONTRACT
   section 6 no dune dep); per-codepoint table is
   Codex_unicode_width. New here only because codex
   width.rs promotion/straddle rules, ratatui
   per-grapheme span measurement (Arabic lam-alef: a
   whole string can be narrower than the sum of its
   graphemes, Paragraph paints graphemes separately),
   and label middle-truncation are codex surface. *)

type ambiguous = Codex_unicode_width.ambiguous_width

let graphemes = Codex_buffer_grapheme_diff.graphemes
let display_width = Codex_buffer_grapheme_diff.display_width

(* ratatui CellWidth for one grapheme cluster: sequence
   width (ZWJ/RI/keycap/VS16/VS15/skin-tone/tag) plus
   the width.rs FF9E/FF9F halfwidth sound-mark bump,
   which display_width already applies per cluster. *)
let cell_width g = display_width g

let first_cp s =
  match Codex_fuzzy_match.codepoints s with [] -> None | cp :: _ -> Some cp

(* width.rs AmbiguousWidth::widens: only promote an
   otherwise single-cell grapheme; first char decides;
   ASCII never; U+2500..U+259F box/block stays narrow
   even in Wide mode (Windows Terminal rule); the
   grapheme's own display_width must be exactly 1, so
   a combining cluster that already measures 0 or 2
   is not promoted, and a lone ambiguous char inside
   a wider cluster does not widen the cluster. *)
let widens (mode : ambiguous) symbol =
  match first_cp symbol with
  | None -> false
  | Some cp ->
      mode = Codex_unicode_width.Wide
      && cp >= 0x80
      && not (cp >= 0x2500 && cp <= 0x259F)
      && Codex_unicode_width.is_ambiguous cp
      && display_width symbol = 1

(* width.rs AmbiguousWidth::line_width / measure:
   Narrow (or all-ASCII text in measure) is plain
   display_width; Wide sums per grapheme, promoted
   graphemes counting 2 instead of their cell width. *)
let measure (mode : ambiguous) text =
  let ascii =
    let rec go i =
      i >= String.length text || (Char.code text.[i] < 0x80 && go (i + 1))
    in
    go 0
  in
  if mode = Codex_unicode_width.Narrow || ascii then display_width text
  else
    List.fold_left
      (fun acc g -> acc + if widens mode g then 2 else display_width g)
      0 (graphemes text)

let line_width_of_spans (mode : ambiguous) spans =
  List.fold_left
    (fun acc text ->
      acc
      + List.fold_left
          (fun a g -> a + if widens mode g then 2 else cell_width g)
          0 (graphemes text))
    0 spans

(* width.rs physical_row_count, exact: cells accumulate
   over graphemes; a grapheme wider than 1 that would
   straddle the right edge (cells mod wrap = wrap-1,
   wrap > 1) first burns one gap cell -- but only when
   promoted by ambiguous-Wide or its first char is
   itself width 2. A narrow-first-char cluster wider
   than 1 in total (halfwidth ｶﾞ, Indic क्ष) can
   straddle with no gap. Result max(1,cells) ceil-div
   wrap. Upstream contract: wrap_width nonzero. *)
let physical_row_count (mode : ambiguous) text wrap_width =
  if wrap_width <= 0 then 1
  else begin
    let cells = ref 0 in
    List.iter
      (fun g ->
        let promoted = widens mode g in
        let width = if promoted then 2 else cell_width g in
        let first_is_wide =
          match first_cp g with
          | Some cp -> Codex_unicode_width.char_width cp = Some 2
          | None -> false
        in
        if
          width > 1 && wrap_width > 1
          && !cells mod wrap_width = wrap_width - 1
          && (promoted || first_is_wide)
        then incr cells;
        cells := !cells + width)
      (graphemes text);
    let cells = max 1 !cells in
    (cells + wrap_width - 1) / wrap_width
  end

(* width.rs usable_content_width: strict-positive
   contract; None when reserved columns exhaust the
   width (callers render prefix-only, never wrap at 0). *)
let usable_content_width total reserved =
  if total < reserved then None
  else
    let remaining = total - reserved in
    if remaining > 0 then Some remaining else None

let usable_content_width_u16 total reserved =
  usable_content_width (total land 0xFFFF) (reserved land 0xFFFF)

(* --- line_truncation.rs over (text, style) spans --- *)

type span = { text : string; style : string }

(* span_width: sum of per-grapheme cell widths, NOT
   whole-string width (lam-alef corner above). *)
let span_width s =
  List.fold_left (fun acc g -> acc + cell_width g) 0 (graphemes s.text)

let line_width spans = List.fold_left (fun acc s -> acc + span_width s) 0 spans

(* truncate_line_to_width: max_width 0 -> empty line.
   Zero-width spans are always kept (even past the
   budget, until a later nonzero span breaks the loop);
   a span that fits whole is kept; the first span that
   overflows is cut at a grapheme boundary (a grapheme
   that would pass max_width ends the prefix, so a
   wide grapheme at the edge is dropped whole, leaving
   a short line) and truncation stops. An empty prefix
   contributes no span. *)
let truncate_line_to_width spans max_width =
  if max_width = 0 then []
  else begin
    let used = ref 0 in
    let out = ref [] in
    let stop = ref false in
    List.iter
      (fun s ->
        if not !stop then begin
          let w = span_width s in
          if w = 0 then out := s :: !out
          else if !used >= max_width then stop := true
          else if !used + w <= max_width then begin
            used := !used + w;
            out := s :: !out
          end
          else begin
            let buf = Buffer.create (String.length s.text) in
            let rec go = function
              | [] -> ()
              | g :: rest ->
                  let gw = cell_width g in
                  if !used + gw > max_width then ()
                  else begin
                    Buffer.add_string buf g;
                    used := !used + gw;
                    go rest
                  end
            in
            go (graphemes s.text);
            let prefix = Buffer.contents buf in
            if prefix <> "" then out := { s with text = prefix } :: !out;
            stop := true
          end
        end)
      spans;
    List.rev !out
  end

let ellipsis = "\xe2\x80\xa6" (* … *)

(* truncate_line_with_ellipsis: caller guarantees the
   line overflows and max_width > 0; body gets
   max_width-1 cells, ellipsis inherits the style of
   the last surviving span (default "" when none). *)
let truncate_line_with_ellipsis spans max_width =
  let truncated = truncate_line_to_width spans (max 0 (max_width - 1)) in
  let style =
    match List.rev truncated with last :: _ -> last.style | [] -> ""
  in
  truncated @ [ { text = ellipsis; style } ]

let truncate_line_with_ellipsis_if_overflow spans max_width =
  if max_width = 0 then []
  else if line_width spans <= max_width then spans
  else truncate_line_with_ellipsis spans max_width

(* --- live_wrap.rs --- *)

(* take_prefix_by_width: grapheme prefix of at most
   max_cols cells; stops as soon as cols = max_cols
   (trailing zero-width graphemes after an exact fit
   stay in the suffix); a first grapheme wider than
   max_cols yields ("", text, 0). *)
let take_prefix_by_width text max_cols =
  if max_cols = 0 || text = "" then ("", text, 0)
  else begin
    let cols = ref 0 in
    let taken_bytes = ref 0 in
    let rec go = function
      | [] -> ()
      | g :: rest ->
          let gw = display_width g in
          if !cols + gw > max_cols then ()
          else begin
            cols := !cols + gw;
            taken_bytes := !taken_bytes + String.length g;
            if !cols < max_cols then go rest
          end
    in
    go (graphemes text);
    ( String.sub text 0 !taken_bytes,
      String.sub text !taken_bytes (String.length text - !taken_bytes),
      !cols )
  end

type row = { text : string; explicit_break : bool }

let row_width r = display_width r.text

(* RowBuilder: incremental hard wrap. target_width is
   clamped to >= 1. A logical line that fits stays
   buffered (not emitted) so fragments can append;
   wrap emits only full prefixes. An indivisible
   grapheme wider than the target is emitted whole as
   its own row (no infinite loop). flush on '\n':
   leftover becomes an explicit row; if the line ended
   exactly on a width boundary (buffer empty after
   wrapping) an empty explicit row is emitted instead,
   which is what makes fragmentation invariance hold.
   Note upstream: an entirely empty logical line also
   yields that empty explicit row. *)
type row_builder = {
  mutable target_width : int;
  mutable current_line : string;
  mutable rows : row list; (* in order *)
}

let row_builder_new target_width =
  { target_width = max 1 target_width; current_line = ""; rows = [] }

let wrap_current_line b =
  let rec loop () =
    if b.current_line <> "" then begin
      let prefix, suffix, taken =
        take_prefix_by_width b.current_line b.target_width
      in
      if taken = 0 then begin
        match graphemes b.current_line with
        | g :: _ ->
            b.rows <- b.rows @ [ { text = g; explicit_break = false } ];
            b.current_line <-
              String.sub b.current_line (String.length g)
                (String.length b.current_line - String.length g);
            loop ()
        | [] -> ()
      end
      else if suffix = "" then () (* fits: keep buffered *)
      else begin
        b.rows <- b.rows @ [ { text = prefix; explicit_break = false } ];
        b.current_line <- suffix;
        loop ()
      end
    end
  in
  loop ()

let flush_current_line b explicit_break =
  wrap_current_line b;
  if explicit_break then begin
    if b.current_line = "" then
      b.rows <- b.rows @ [ { text = ""; explicit_break = true } ]
    else begin
      b.rows <- b.rows @ [ { text = b.current_line; explicit_break = true } ];
      b.current_line <- ""
    end
  end;
  b.current_line <- ""

let push_fragment b fragment =
  if fragment <> "" then begin
    let start = ref 0 in
    String.iteri
      (fun i ch ->
        if ch = '\n' then begin
          if !start < i then
            b.current_line <-
              b.current_line ^ String.sub fragment !start (i - !start);
          flush_current_line b true;
          start := i + 1
        end)
      fragment;
    if !start < String.length fragment then begin
      b.current_line <-
        b.current_line
        ^ String.sub fragment !start (String.length fragment - !start);
      wrap_current_line b
    end
  end

(* set_width rewraps everything: rows are rejoined
   (explicit rows regain their '\n') plus the buffered
   partial line, then re-pushed at the new width. *)
let set_width b width =
  b.target_width <- max 1 width;
  let buf = Buffer.create 64 in
  List.iter
    (fun r ->
      Buffer.add_string buf r.text;
      if r.explicit_break then Buffer.add_char buf '\n')
    b.rows;
  Buffer.add_string buf b.current_line;
  b.rows <- [];
  b.current_line <- "";
  push_fragment b (Buffer.contents buf)

let display_rows b =
  if b.current_line = "" then b.rows
  else b.rows @ [ { text = b.current_line; explicit_break = false } ]

(* drain_commit_ready: commit oldest rows beyond
   max_keep display rows (partial line counts as one
   display row but is never itself drained). *)
let drain_commit_ready b max_keep =
  let display_count =
    List.length b.rows + if b.current_line = "" then 0 else 1
  in
  if display_count <= max_keep then []
  else begin
    let commit = min (display_count - max_keep) (List.length b.rows) in
    let rec take n = function
      | [] -> ([], [])
      | x :: xs ->
          if n = 0 then ([], x :: xs)
          else
            let taken, rest = take (n - 1) xs in
            (x :: taken, rest)
    in
    let drained, rest = take commit b.rows in
    b.rows <- rest;
    drained
  end

(* --- line_truncation.rs labels --- *)

(* middle_label_with_suffix: keep both ends, one cell
   for '…'. Prefix budget (width-1)/2, further capped
   so the reserved suffix (extension) survives when it
   fits in width-1. Suffix is taken grapheme by
   grapheme from the end of the *rest* (after the
   prefix), stopping at the first grapheme that does
   not fit -- it does not skip a wide grapheme to
   reach narrower ones behind it. *)
let middle_label_with_suffix text width suffix_width =
  if width = 0 then ""
  else if display_width text <= width then text
  else begin
    let prefix_budget = (width - 1) / 2 in
    let prefix_budget =
      if suffix_width < width - 1 then
        min prefix_budget (width - 1 - suffix_width)
      else prefix_budget
    in
    let label, rest, prefix_width = take_prefix_by_width text prefix_budget in
    let remaining = ref (width - prefix_width - 1) in
    let gs = graphemes rest in
    let suffix_gs = ref [] in
    let rec go = function
      | [] -> ()
      | g :: rest_rev ->
          let cells = display_width g in
          if cells > !remaining then ()
          else begin
            remaining := !remaining - cells;
            suffix_gs := g :: !suffix_gs;
            go rest_rev
          end
    in
    go (List.rev gs);
    label ^ ellipsis ^ String.concat "" !suffix_gs
  end

let middle_label text width = middle_label_with_suffix text width 0

(* filename_label: extension (after last '.', only when
   it contains no '/' or '\\') reserves its width + 1
   for the dot; a trailing dot reserves 1. *)
let filename_label name width =
  let extension_width =
    match String.rindex_opt name '.' with
    | None -> 0
    | Some i ->
        let ext =
          String.sub name (i + 1) (String.length name - i - 1)
        in
        if String.contains ext '/' || String.contains ext '\\' then 0
        else display_width ext + 1
  in
  middle_label_with_suffix name width extension_width

(* document_label: parts are filename-first toward
   root. Full path is the reverse join. When too wide
   and there are >= 2 parts and width >= 4, the
   immediate directory gets min(width/2, its width)
   cells via middle_label, filename gets the rest
   minus the '/' separator; otherwise filename_label
   over the whole joined name. *)
let document_label parts width =
  let name = String.concat "/" (List.rev parts) in
  if display_width name <= width then name
  else
    match parts with
    | _ :: _ :: _ when width >= 4 ->
        let directory = List.nth parts (List.length parts - 1) in
        let budget = min (width / 2) (display_width directory) in
        let directory = middle_label directory budget in
        let filename =
          filename_label (List.hd parts)
            (max 0 (width - (display_width directory + 1)))
        in
        directory ^ "/" ^ filename
    | _ -> filename_label name width
