(* Top-level text state (tui support round F,
   2026-12-27).  Production semantics for the two
   wrapping.rs behaviours the reused
   Codex_wrapping_url_surface cannot express:
   borrowed-slice identity (upstream borrowed_slice_range
   compares pointers, so a verbatim copy allocated
   elsewhere is rejected and the caller falls back to
   content mapping; the reused surface searches by
   content and would wrongly accept the copy) and
   textwrap WordSplitter::Custom split points (the
   reused options type only models hyphen / no
   hyphenation).  Everything else in the cluster reuses
   Codex_wrapping_url_surface, Codex_mention_history_codec,
   Codex_markdown_table_fence_checks and
   Codex_precision_table_text bodies as-is.
   ococ overlap registered only; no replacement. *)

module W = Codex_wrapping_url_surface

(* A borrowed slice carries the identity of the source
   allocation it was cut from.  [external_slice] models
   an owned String with equal content but a different
   allocation: upstream returns None for it. *)
type borrowed_slice = {
  source_id : int;
  slice_start : int;
  slice_end : int;
  slice_text : string;
}

let borrow_slice ~source_id text start stop =
  { source_id; slice_start = start; slice_end = stop;
    slice_text = String.sub text start (stop - start) }

let external_slice text =
  { source_id = -1; slice_start = 0;
    slice_end = String.length text; slice_text = text }

let borrowed_slice_range ~source_id text slice =
  if slice.source_id <> source_id then None
  else if
    slice.slice_start < 0
    || slice.slice_end > String.length text
    || slice.slice_end < slice.slice_start
  then None
  else Some (slice.slice_start, slice.slice_end)

(* textwrap custom word splitter: the splitter returns
   byte offsets inside a word where a break is allowed
   (split_every_char in the upstream test).  With
   AsciiSpace separation and break_words=false the
   fragments are packed first-fit at [width]; a fragment
   wider than the line stays whole on its own line.
   Ranges are source byte ranges, trimmed of the
   separating spaces, matching wrap_ranges_trim. *)
let wrap_ranges_trim_custom_splitter text width split_word =
  let width = max 1 width in
  let fragments = ref [] in
  let len = String.length text in
  let idx = ref 0 in
  while !idx < len do
    if text.[!idx] = ' ' then incr idx
    else
      let start = !idx in
      while !idx < len && text.[!idx] <> ' ' do
        incr idx
      done;
      let word = String.sub text start (!idx - start) in
      let points =
        List.filter
          (fun p -> p > 0 && p < String.length word)
          (split_word word)
      in
      let bounds = 0 :: points @ [ String.length word ] in
      let rec emit = function
        | a :: (b :: _ as rest) ->
            fragments := (start + a, start + b) :: !fragments;
            emit rest
        | _ -> ()
      in
      emit bounds
  done;
  let fragments = List.rev !fragments in
  let lines = ref [] in
  let line_start = ref None in
  let line_end = ref 0 in
  let line_width = ref 0 in
  let flush () =
    match !line_start with
    | Some start -> lines := (start, !line_end) :: !lines
    | None -> ()
  in
  List.iter
    (fun (start, stop) ->
      let fragment_width =
        W.display_width (String.sub text start (stop - start))
      in
      let gap =
        match !line_start with
        | Some _ -> start - !line_end
        | None -> 0
      in
      if
        !line_start <> None
        && !line_width + gap + fragment_width > width
      then (
        flush ();
        line_start := Some start;
        line_end := stop;
        line_width := fragment_width)
      else (
        (match !line_start with
         | None -> line_start := Some start
         | Some _ -> ());
        line_width := !line_width + gap + fragment_width;
        line_end := stop))
    fragments;
  flush ();
  List.rev !lines

(* -- Grapheme-correct wrapping --
   True differences caught by the pins in reused
   Codex_wrapping_url_surface: compound graphemes
   (ZWJ chains, skin tones, halfwidth sound marks) were
   split, CRLF line-ending mode was ignored, and
   adaptive mixed URL/non-URL packing did not terminate
   when a non-URL word needed splitting or leading
   spaces were present.  The implementations below
   follow upstream wrapping.rs semantics: extended
   graphemes are indivisible, sound marks join the
   previous grapheme at width 1 each, ZWJ chains and
   skin-tone modifiers add no width, URL tokens stay
   intact while regular words wrap or split. *)

let is_skin_tone code = code >= 0x1F3FB && code <= 0x1F3FF

let is_sound_mark code = code = 0xFF9E || code = 0xFF9F

let graphemes text =
  let points = W.decode_utf8 text in
  let rec go acc current prev_code = function
    | [] ->
        List.rev
          (match current with
           | Some (start, stop) ->
               (start, String.sub text start (stop - start)) :: acc
           | None -> acc)
    | (idx, size, code) :: rest ->
        let joins =
          match current with
          | None -> false
          | Some _ ->
              W.is_combining code || is_skin_tone code
              || is_sound_mark code || prev_code = 0x200D
        in
        if joins then
          let start =
            match current with Some (start, _) -> start | None -> idx
          in
          go acc (Some (start, idx + size)) code rest
        else
          let acc =
            match current with
            | Some (start, stop) ->
                (start, String.sub text start (stop - start)) :: acc
            | None -> acc
          in
          go acc (Some (idx, idx + size)) code rest
  in
  go [] None 0 points

let grapheme_width grapheme =
  let rec go after_zwj acc = function
    | [] -> acc
    | (_, _, code) :: rest ->
        let w =
          if after_zwj || is_skin_tone code then 0
          else W.codepoint_width W.Narrow code
        in
        go (code = 0x200D) (acc + w) rest
  in
  go false 0 (W.decode_utf8 grapheme)

let text_width text =
  List.fold_left
    (fun acc (_, g) -> acc + grapheme_width g)
    0 (graphemes text)

type pack_word = {
  word_start : int;
  word_end : int;
  word_width : int;
  word_url : bool;
}

(* Greedy first-fit packing of words into line ranges.
   [initial_avail]/[subsequent_avail] are content widths
   after indents; [leading_width] counts on the first
   line only.  URL words are indivisible; other words
   split at grapheme boundaries, always making progress
   with at least one grapheme per chunk. *)
let pack_words text words initial_avail subsequent_avail
    leading_width first_start =
  let lines = ref [] in
  let avail = ref (max 1 initial_avail) in
  let cur_start = ref None in
  let cur_end = ref 0 in
  let cur_width = ref 0 in
  let flush () =
    (match !cur_start with
     | Some start -> lines := (start, !cur_end) :: !lines
     | None -> ());
    cur_start := None;
    cur_width := 0;
    avail := max 1 subsequent_avail
  in
  let place start stop width =
    (match !cur_start with
     | None ->
         cur_start :=
           Some
             (if !lines = [] && leading_width > 0 then first_start
              else start);
         cur_width :=
           (if !lines = [] then leading_width else 0) + width
     | Some _ ->
         cur_width := !cur_width + (start - !cur_end) + width);
    cur_end := stop
  in
  let split_word word =
    (* Split [word] across lines, filling the current
       line first when it has room for a grapheme. *)
    let segment =
      String.sub text word.word_start
        (word.word_end - word.word_start)
    in
    let chunks = ref [] in
    let chunk_start = ref word.word_start in
    let chunk_width = ref 0 in
    let room =
      match !cur_start with
      | None -> !avail - if !lines = [] then leading_width else 0
      | Some _ -> !avail - !cur_width - 1
    in
    let room = ref (max 1 room) in
    List.iter
      (fun (offset, grapheme) ->
        let gw = grapheme_width grapheme in
        if !chunk_width > 0 && !chunk_width + gw > !room then (
          chunks :=
            (!chunk_start, word.word_start + offset) :: !chunks;
          chunk_start := word.word_start + offset;
          chunk_width := 0;
          room := max 1 subsequent_avail);
        chunk_width := !chunk_width + gw)
      (graphemes segment);
    chunks := (!chunk_start, word.word_end) :: !chunks;
    List.rev !chunks
  in
  List.iter
    (fun word ->
      let gap =
        match !cur_start with
        | None -> 0
        | Some _ -> word.word_start - !cur_end
      in
      let fits =
        match !cur_start with
        | None ->
            (if !lines = [] then leading_width else 0)
            + word.word_width
            <= !avail
        | Some _ -> !cur_width + gap + word.word_width <= !avail
      in
      if fits || word.word_url && !cur_start = None then
        place word.word_start word.word_end word.word_width
      else if word.word_url then (
        flush ();
        place word.word_start word.word_end word.word_width)
      else if
        !cur_start <> None && word.word_width <= subsequent_avail
      then (
        flush ();
        place word.word_start word.word_end word.word_width)
      else
        List.iteri
          (fun i (start, stop) ->
            if i > 0 then flush ();
            place start stop
              (text_width (String.sub text start (stop - start))))
          (split_word word))
    words;
  flush ();
  List.rev !lines

let words_of_segment text seg_start seg_end url_aware =
  let words = ref [] in
  let idx = ref seg_start in
  while !idx < seg_end do
    if text.[!idx] = ' ' then incr idx
    else
      let start = !idx in
      while !idx < seg_end && text.[!idx] <> ' ' do
        incr idx
      done;
      let word_text = String.sub text start (!idx - start) in
      words :=
        { word_start = start; word_end = !idx;
          word_width = text_width word_text;
          word_url = url_aware && W.is_url_like_token word_text }
        :: !words
  done;
  List.rev !words

let leading_spaces text seg_start seg_end =
  let idx = ref seg_start in
  while !idx < seg_end && text.[!idx] = ' ' do
    incr idx
  done;
  !idx - seg_start

let wrap_ranges_trim text (opts : W.options) =
  let initial_avail =
    opts.W.width - W.line_width_of opts opts.W.initial_indent
  in
  let subsequent_avail =
    opts.W.width - W.line_width_of opts opts.W.subsequent_indent
  in
  let len = String.length text in
  let segments = ref [] in
  let seg_start = ref 0 in
  for i = 0 to len - 1 do
    if text.[i] = '\n' then (
      segments := (!seg_start, i) :: !segments;
      seg_start := i + 1)
  done;
  segments := (!seg_start, len) :: !segments;
  List.concat_map
    (fun (seg_start, seg_end) ->
      let content_end =
        if
          opts.W.line_ending = "\r\n" && seg_end > seg_start
          && text.[seg_end - 1] = '\r'
        then seg_end - 1
        else seg_end
      in
      let words = words_of_segment text seg_start content_end false in
      if words = [] then [ (seg_start, content_end) ]
      else
        pack_words text words initial_avail subsequent_avail
          (leading_spaces text seg_start content_end)
          seg_start)
    (List.rev !segments)

let wrap_ranges text (opts : W.options) _mode =
  List.map
    (fun (start, stop) ->
      (start, stop + W.trailing_spaces text stop + 1))
    (wrap_ranges_trim text opts)

let adaptive_wrap_line line (opts : W.options) =
  let flat, span_bounds = W.flatten_line line in
  if not (W.text_has_mixed_url_and_non_url_tokens flat) then
    W.adaptive_wrap_line line opts
  else
    let initial_avail =
      opts.W.width - W.line_width_of opts opts.W.initial_indent
    in
    let subsequent_avail =
      opts.W.width - W.line_width_of opts opts.W.subsequent_indent
    in
    let words =
      words_of_segment flat 0 (String.length flat) true
    in
    let ranges =
      pack_words flat words initial_avail subsequent_avail
        (leading_spaces flat 0 (String.length flat))
        0
    in
    List.mapi
      (fun idx range ->
        let indent =
          if idx = 0 then opts.W.initial_indent
          else opts.W.subsequent_indent
        in
        { W.spans =
            indent.W.spans
            @ (W.slice_line_spans line span_bounds range).W.spans;
          W.line_style = line.W.line_style })
      ranges
