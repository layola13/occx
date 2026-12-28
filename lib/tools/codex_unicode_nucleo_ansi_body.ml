(* Unicode/nucleo/ansi precision bodies.
   Fix round 8: fold/grapheme/nucleo exact-table based
   per consumer pin (Codex_unicode_tables_body UCD 15.1
   + Codex_unicode_delta_body overlays: regex-syntax
   Unicode 16 simple fold here, grapheme segmentation
   Unicode 15.1, nucleo normalize exact crate table in
   Codex_nucleo_normalize_body, nucleo matcher in
   Codex_file_search_watcher_body
   Config::DEFAULT.match_paths()); this module keeps
   the historical entry points plus the ansi_to_tui
   SGR machine below. *)

module Fs = Codex_file_search_watcher_body

let decode_utf8 = Fs.decode_utf8
let encode_utf8 = Fs.encode_utf8

let in_range cp lo hi = cp >= lo && cp <= hi

module Tables = Codex_unicode_tables_body
module Delta = Codex_unicode_delta_body

(* Simple case folding (CaseFolding C+S) as
   regex-syntax (?i) uses it: single codepoint,
   ß/ligatures do not expand (full folding is
   Tables.full_fold, used by execpolicy canonical_key).
   Unicode 15.1 table plus the Unicode 16 additions
   (regex-syntax 0.8.8 pin).  Nucleo's own fold stays
   at Unicode 15 in the watcher body. *)
let regex_simple_fold cp =
  let folded = Tables.simple_fold cp in
  if folded <> cp then folded
  else
    let table = Delta.regex_simple_fold_additions in
    let lo = ref 0 and hi = ref (Array.length table - 1) in
    let found = ref cp in
    while !lo <= !hi do
      let mid = (!lo + !hi) / 2 in
      let k, v = table.(mid) in
      if cp = k then begin
        found := v;
        lo := !hi + 1
      end
      else if cp < k then hi := mid - 1
      else lo := mid + 1
    done;
    !found

let fold_codepoint_wide cp = [ regex_simple_fold cp ]

let fold_equivalents cp =
  let base = Tables.fold_equivalents cp in
  let folded = regex_simple_fold cp in
  let equivalents = ref (folded :: base) in
  Array.iter
    (fun (k, v) ->
      if
        (v = folded || k = cp)
        && not (List.mem k !equivalents)
      then equivalents := k :: !equivalents;
      if k = cp && not (List.mem v !equivalents) then
        equivalents := v :: !equivalents)
    Delta.regex_simple_fold_additions;
  List.sort_uniq compare !equivalents

let fold_string_wide s =
  encode_utf8 (List.concat_map fold_codepoint_wide (decode_utf8 s))

let hangul_decompose cp = Tables.decompose_canonical cp

let decompose_codepoint cp = Tables.decompose_canonical cp

let decompose_full cp = Tables.decompose_canonical cp

let is_combining_mark cp =
  match Tables.category_of cp with
  | "Mn" | "Mc" | "Me" -> true
  | _ -> false

(* nucleo chars::normalize (single codepoint). *)
let strip_diacritic_wide cp = [ Fs.normalize_codepoint cp ]

let normalize_smart s =
  decode_utf8 s
  |> List.map (fun cp ->
         Tables.simple_fold (Fs.normalize_codepoint cp))
  |> encode_utf8

let needle_has_diacritic needle = Fs.needle_normalizes needle

(* Extended grapheme clusters (UAX #29, UCD 15.1
   GCB/InCB/Extended_Pictographic tables). *)
let grapheme_clusters_wide s =
  Tables.grapheme_clusters_codepoints (decode_utf8 s)

let grapheme_count s = List.length (grapheme_clusters_wide s)

(* Nucleo scoring: exact implementation lives in
   Codex_file_search_watcher_body (Config::DEFAULT
   .match_paths()); these are the same constants and
   entry points under the historical names. *)
let nucleo_score_match = Fs.score_match
let nucleo_score_gap_start = -Fs.penalty_gap_start
let nucleo_score_gap_extension = -Fs.penalty_gap_extension
let nucleo_bonus_boundary = Fs.bonus_boundary
let nucleo_bonus_boundary_delimiter = Fs.bonus_boundary_delimiter
let nucleo_bonus_boundary_white = Fs.bonus_boundary_white
let nucleo_bonus_camel_case = Fs.bonus_camel123
let nucleo_bonus_consecutive = Fs.bonus_consecutive
let nucleo_bonus_first_char_multiplier =
  Fs.bonus_first_char_multiplier

type char_class = Fs.char_class =
  | Cls_whitespace
  | Cls_delimiter
  | Cls_non_word
  | Cls_lower
  | Cls_upper
  | Cls_letter
  | Cls_number

let char_class_of = Fs.char_class_of

let nucleo_bonus_at orig i =
  let prev_class =
    if i = 0 then Fs.Cls_delimiter else Fs.char_class_of orig.(i - 1)
  in
  Fs.bonus_for prev_class (Fs.char_class_of orig.(i))

let nucleo_fuzzy_score ~needle ~haystack =
  let atom =
    {
      Fs.kind = Fs.Fuzzy;
      negative = false;
      needle = Fs.fold_string needle;
      needle_text = needle;
    }
  in
  Fs.score_atom atom haystack

let nucleo_atom_score atom haystack = Fs.score_atom atom haystack

let nucleo_pattern_score atoms haystack =
  Fs.score_pattern atoms haystack

(* ============================================================ *)
(* 5. ansi_to_tui SGR span machine                              *)
(* ============================================================ *)

type ansi_color =
  | Ansi_reset_color
  | Ansi_indexed of int
  | Ansi_rgb of int * int * int

type ansi_style = {
  fg : ansi_color;
  bg : ansi_color;
  bold : bool;
  dim : bool;
  italic : bool;
  underline : bool;
  (* ratatui Modifier underline style from 4:n subparams:
     0 none, 1 single, 2 double, 3 curly, 4 dotted,
     5 dashed; plain 4 is single *)
  underline_style : int;
  underline_color : ansi_color;
  blink : bool;
  reverse : bool;
  hidden : bool;
  crossed_out : bool;
}

let ansi_style_default =
  {
    fg = Ansi_reset_color;
    bg = Ansi_reset_color;
    bold = false;
    dim = false;
    italic = false;
    underline = false;
    underline_style = 0;
    underline_color = Ansi_reset_color;
    blink = false;
    reverse = false;
    hidden = false;
    crossed_out = false;
  }

type ansi_span = { span_text : string; span_style : ansi_style }

(* Apply one SGR parameter list.  Extended colors:
   38;5;n / 38;2;r;g;b (colon forms 38:5:n etc. are
   normalized to semicolons by the parser); 58 underline
   color; 4:n underline styles collapse to underline
   bool (ratatui UnderlineStyle kept as code list). *)
let ansi_apply_sgr style codes =
  let rec go style = function
    | [] -> style
    | 0 :: rest -> go ansi_style_default rest
    | 1 :: rest -> go { style with bold = true } rest
    | 2 :: rest -> go { style with dim = true } rest
    | 3 :: rest -> go { style with italic = true } rest
    | 4 :: rest ->
        go { style with underline = true; underline_style = 1 } rest
    | 5 :: rest -> go { style with blink = true } rest
    | 6 :: rest -> go { style with blink = true } rest
    | 7 :: rest -> go { style with reverse = true } rest
    | 8 :: rest -> go { style with hidden = true } rest
    | 9 :: rest -> go { style with crossed_out = true } rest
    | 21 :: rest -> go { style with bold = false } rest
    | 22 :: rest -> go { style with bold = false; dim = false } rest
    | 23 :: rest -> go { style with italic = false } rest
    | 24 :: rest ->
        go { style with underline = false; underline_style = 0 } rest
    | 25 :: rest -> go { style with blink = false } rest
    | 27 :: rest -> go { style with reverse = false } rest
    | 28 :: rest -> go { style with hidden = false } rest
    | 29 :: rest -> go { style with crossed_out = false } rest
    | 38 :: 5 :: n :: rest ->
        go { style with fg = Ansi_indexed n } rest
    | 38 :: 2 :: r :: g :: b :: rest ->
        go { style with fg = Ansi_rgb (r, g, b) } rest
    | 38 :: rest -> go style rest
    | 39 :: rest -> go { style with fg = Ansi_reset_color } rest
    | 48 :: 5 :: n :: rest ->
        go { style with bg = Ansi_indexed n } rest
    | 48 :: 2 :: r :: g :: b :: rest ->
        go { style with bg = Ansi_rgb (r, g, b) } rest
    | 48 :: rest -> go style rest
    | 49 :: rest -> go { style with bg = Ansi_reset_color } rest
    | 58 :: 5 :: n :: rest ->
        go { style with underline_color = Ansi_indexed n } rest
    | 58 :: 2 :: r :: g :: b :: rest ->
        go { style with underline_color = Ansi_rgb (r, g, b) } rest
    | 58 :: rest -> go style rest
    | 59 :: rest ->
        go { style with underline_color = Ansi_reset_color } rest
    | code :: rest when code >= 30 && code <= 37 ->
        go { style with fg = Ansi_indexed (code - 30) } rest
    | code :: rest when code >= 40 && code <= 47 ->
        go { style with bg = Ansi_indexed (code - 40) } rest
    | code :: rest when code >= 90 && code <= 97 ->
        go { style with fg = Ansi_indexed (code - 90 + 8) } rest
    | code :: rest when code >= 100 && code <= 107 ->
        go { style with bg = Ansi_indexed (code - 100 + 8) } rest
    | _ :: rest -> go style rest
  in
  go style codes

(* Parse into lines of spans.  CSI sequences other than
   SGR are dropped; OSC (incl. OSC 8 hyperlinks) dropped
   through BEL or ST; other ESC sequences dropped with
   their final byte; tabs already expanded upstream.
   Adjacent spans with equal style merge; empty spans
   never emitted; trailing newline yields final empty
   line; empty input yields no lines. *)
let ansi_parse_wide s =
  let len = String.length s in
  let lines = ref [] in
  let spans = ref [] in
  let buf = Buffer.create 64 in
  let style = ref ansi_style_default in
  let flush_span () =
    if Buffer.length buf > 0 then begin
      let text = Buffer.contents buf in
      Buffer.clear buf;
      match !spans with
      | prev :: rest when prev.span_style = !style ->
          spans :=
            { prev with span_text = prev.span_text ^ text } :: rest
      | _ ->
          spans := { span_text = text; span_style = !style } :: !spans
    end
  in
  let flush_line () =
    flush_span ();
    lines := List.rev !spans :: !lines;
    spans := []
  in
  let rec go i =
    if i >= len then ()
    else if s.[i] = '\x1b' && i + 1 < len && s.[i + 1] = '[' then begin
      let rec scan j =
        if j >= len then j
        else
          let c = s.[j] in
          if c >= '@' && c <= '~' then j else scan (j + 1)
      in
      let j = scan (i + 2) in
      if j < len && s.[j] = 'm' then begin
        flush_span ();
        let params = String.sub s (i + 2) (j - i - 2) in
        (* SGR params: ';' separates codes, ':' introduces
           subparams (4:3 curly underline, 38:2::r:g:b
           colon RGB with empty colorspace id, 38:5:n).
           Flatten colon groups to the semicolon code list,
           except 4:n which sets the underline style. *)
        let groups =
          if params = "" then [ [ 0 ] ]
          else
            List.map
              (fun part ->
                List.map
                  (fun sub ->
                    if sub = "" then 0
                    else
                      Option.value (int_of_string_opt sub)
                        ~default:0)
                  (String.split_on_char ':' part))
              (String.split_on_char ';' params)
        in
        List.iter
          (fun group ->
            match group with
            | [ 4; n ] ->
                style :=
                  {
                    !style with
                    underline = n <> 0;
                    underline_style = n;
                  }
            | [ (38 | 48 | 58) as code; 2; _cs; r; g; b ] ->
                style :=
                  ansi_apply_sgr !style [ code; 2; r; g; b ]
            | codes -> style := ansi_apply_sgr !style codes)
          groups
      end;
      go (min len (j + 1))
    end
    else if s.[i] = '\x1b' && i + 1 < len && s.[i + 1] = ']' then begin
      let rec scan j =
        if j >= len then len
        else if s.[j] = '\x07' then j + 1
        else if s.[j] = '\x1b' && j + 1 < len && s.[j + 1] = '\\'
        then j + 2
        else scan (j + 1)
      in
      go (scan (i + 2))
    end
    else if s.[i] = '\x1b' && i + 1 < len then
      (* Fe/Fs escape: drop ESC + intermediates + final *)
      let rec scan j =
        if j >= len then len
        else
          let c = s.[j] in
          if c >= ' ' && c <= '/' then scan (j + 1) else j + 1
      in
      go (scan (i + 1))
    else if s.[i] = '\n' then begin
      flush_line ();
      go (i + 1)
    end
    else if s.[i] = '\r' then
      (* CR alone is dropped by ansi_to_tui line split;
         CRLF collapses via the LF arm. *)
      go (i + 1)
    else begin
      Buffer.add_char buf s.[i];
      go (i + 1)
    end
  in
  go 0;
  flush_line ();
  if s = "" then [] else List.rev !lines
