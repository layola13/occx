(* Display width, wrapping, truncation, number/duration
   formatting.
   Upstream: codex-rs/tui/src/width.rs (unicode width),
   wrapping.rs (RtOptions: width/initial_indent/
   subsequent_indent/break_words, adaptive_wrap_line,
   url-preserving wrap), line_truncation.rs, live_wrap.rs,
   text_formatting.rs, clock_format.rs, token_usage.rs
   (BASELINE_TOKENS=12000, percent_of_context_window_remaining).
   ococ reuse: lib/tui_util.ml + lib/tui_input.ml already do
   grapheme/width for the opencode surface (engine layer,
   wiring should delegate); this module transcribes codex
   wrapping/truncation semantics as pure functions so goldens
   can pin them before wiring. Width table below is the
   common East-Asian Wide/Fullwidth + combining ranges, not
   the full unicode-width table: codex_unicode_width.ml —
   upstream width.rs (unicode_width crate). *)

(* --- UTF-8 codepoints --- *)
let codepoints s =
  let n = String.length s in
  let rec go i acc =
    if i >= n then List.rev acc
    else
      let c = Char.code s.[i] in
      let len, cp =
        if c < 0x80 then (1, c)
        else if c < 0xE0 && i + 1 < n then
          (2, ((c land 0x1F) lsl 6) lor (Char.code s.[i + 1] land 0x3F))
        else if c < 0xF0 && i + 2 < n then
          ( 3,
            ((c land 0x0F) lsl 12)
            lor ((Char.code s.[i + 1] land 0x3F) lsl 6)
            lor (Char.code s.[i + 2] land 0x3F) )
        else if i + 3 < n then
          ( 4,
            ((c land 0x07) lsl 18)
            lor ((Char.code s.[i + 1] land 0x3F) lsl 12)
            lor ((Char.code s.[i + 2] land 0x3F) lsl 6)
            lor (Char.code s.[i + 3] land 0x3F) )
        else (1, 0xFFFD)
      in
      go (i + len) ((cp, String.sub s i len) :: acc)
  in
  go 0 []

let char_count s = List.length (codepoints s)

let codepoint_width cp =
  if cp = 0 then 0
  else if cp < 32 || (cp >= 0x7f && cp < 0xa0) then 0
  else if
    (* combining marks, ZWJ/ZWNJ, variation selectors *)
    (cp >= 0x300 && cp <= 0x36f) || cp = 0x200b || cp = 0x200c
    || cp = 0x200d || cp = 0xfeff || (cp >= 0xfe00 && cp <= 0xfe0f)
    || (cp >= 0x1ab0 && cp <= 0x1aff) || (cp >= 0x1dc0 && cp <= 0x1dff)
    || (cp >= 0x20d0 && cp <= 0x20ff)
  then 0
  else if
    (* East Asian Wide / Fullwidth (common ranges) *)
    (cp >= 0x1100 && cp <= 0x115f) (* Hangul Jamo *)
    || (cp >= 0x2e80 && cp <= 0xa4cf) (* CJK radicals..Yi *)
    || (cp >= 0xac00 && cp <= 0xd7a3) (* Hangul syllables *)
    || (cp >= 0xf900 && cp <= 0xfaff) (* CJK compat ideographs *)
    || (cp >= 0xfe30 && cp <= 0xfe4f) (* CJK compat forms *)
    || (cp >= 0xff00 && cp <= 0xff60) (* Fullwidth forms *)
    || (cp >= 0xffe0 && cp <= 0xffe6)
    || (cp >= 0x1f300 && cp <= 0x1f64f) (* emoji *)
    || (cp >= 0x1f900 && cp <= 0x1f9ff)
    || (cp >= 0x20000 && cp <= 0x3fffd) (* CJK ext B+ *)
  then 2
  else 1

let display_width s =
  List.fold_left (fun acc (cp, _) -> acc + codepoint_width cp) 0
    (codepoints s)

let pad_to_width s w =
  let d = display_width s in
  if d >= w then s else s ^ String.make (w - d) ' '

(* line_truncation.rs: truncate to width with ellipsis "…"
   (1 col) when it does not fit. *)
let truncate_to_width s w =
  if w <= 0 then ""
  else if display_width s <= w then s
  else
    let budget = w - 1 in
    let rec go acc used = function
      | [] -> String.concat "" (List.rev acc)
      | (cp, g) :: rest ->
          let cw = codepoint_width cp in
          if used + cw > budget then String.concat "" (List.rev acc)
          else go (g :: acc) (used + cw) rest
    in
    go [] 0 (codepoints s) ^ "\xe2\x80\xa6"

let truncate_middle s w =
  if display_width s <= w then s
  else if w < 3 then truncate_to_width s w
  else
    let head = (w - 1) / 2 and tail = w - 1 - (w - 1) / 2 in
    let cps = codepoints s in
    let take_width budget lst =
      let rec go acc used = function
        | [] -> String.concat "" (List.rev acc)
        | (cp, g) :: rest ->
            let cw = codepoint_width cp in
            if used + cw > budget then String.concat "" (List.rev acc)
            else go (g :: acc) (used + cw) rest
      in
      go [] 0 lst
    in
    let take_tail budget lst =
      let rec go acc used = function
        | [] -> String.concat "" acc
        | (cp, g) :: rest ->
            let cw = codepoint_width cp in
            if used + cw > budget then String.concat "" acc
            else go (g :: acc) (used + cw) rest
      in
      go [] 0 (List.rev lst)
    in
    take_width head cps ^ "\xe2\x80\xa6" ^ take_tail tail cps

(* wrapping.rs RtOptions *)
type wrap_options = {
  width : int;
  initial_indent : string;
  subsequent_indent : string;
  break_words : bool;
}

let wrap_options width =
  { width; initial_indent = ""; subsequent_indent = ""; break_words = true }

let split_long_word word width =
  (* break a word wider than width into width-sized chunks *)
  let rec go acc cur cur_w = function
    | [] -> List.rev (String.concat "" (List.rev cur) :: acc)
    | (cp, g) :: rest ->
        let cw = codepoint_width cp in
        if cur_w + cw > width && cur <> [] then
          go (String.concat "" (List.rev cur) :: acc) [ g ] cw rest
        else go acc (g :: cur) (cur_w + cw) rest
  in
  go [] [] 0 (codepoints word)

(* Word wrap one logical line. Preserves runs of spaces as
   separators collapsed at wrap points (textwrap default). *)
let wrap_line opts text =
  if opts.width <= 0 then [ text ]
  else
    (* textwrap break opportunities after '/': "/analytics."
       may wrap as "/" + "analytics." (oracle experimental
       picker frame); oracle narrow link frame also breaks
       URLs after '/' ("https://" / "auto.example/x") *)
    let fragments word =
        let n = String.length word in
        let rec go i acc =
          if i >= n then List.rev acc
          else
            let next_break =
              [ String.index_from_opt word i '/';
                String.index_from_opt word i '-' ]
              |> List.filter_map (fun x -> x)
              |> List.filter (fun j -> j + 1 < n)
              |> List.sort compare
              |> (function [] -> None | j :: _ -> Some j)
            in
            match next_break with
            | Some j ->
                go (j + 1)
                  (String.sub word i (j + 1 - i) :: acc)
            | None -> List.rev (String.sub word i (n - i) :: acc)
        in
        go 0 []
    in
    (* wrapping.rs leading_spaces_preserved_on_first_line:
       the leading run is a first fragment glued to the
       first word (no extra separator). *)
    let leading =
      let rec go i =
        if i < String.length text && text.[i] = ' ' then go (i + 1)
        else i
      in
      go 0
    in
    let words =
      String.split_on_char ' ' text
      |> List.filter (fun w -> w <> "")
      |> List.concat_map (fun w ->
             fragments w
             |> List.mapi (fun i f -> (f, i = 0)))
    in
    let words =
      if leading = 0 || words = [] then words
      else
        (String.make leading ' ', false)
        :: (match words with
            | (w, _) :: rest -> (w, false) :: rest
            | [] -> [])
    in
    match words with
    | [] -> [ opts.initial_indent ]
    | _ ->
        let indent first =
          if first then opts.initial_indent else opts.subsequent_indent
        in
        let avail first = max 1 (opts.width - display_width (indent first)) in
        let rec go lines cur first = function
          | [] -> List.rev ((indent first ^ cur) :: lines)
          | (word, space_before) :: rest ->
              let ww = display_width word in
              let sep = if space_before then 1 else 0 in
              if cur = "" then
                if ww <= avail first then go lines word first rest
                else if opts.break_words then
                  (* split only the first chunk at this line's
                     available width; the remainder re-wraps
                     at the subsequent indent width
                     (indent_consumes_width_leaving_one_char) *)
                  match split_long_word word (avail first) with
                  | [] -> go lines cur first rest
                  | [ only ] -> go lines only first rest
                  | chunk :: more ->
                      go
                        ((indent first ^ chunk) :: lines)
                        "" false
                        ((String.concat "" more, false) :: rest)
                else go lines word first rest
              else if display_width cur + sep + ww <= avail first then
                go lines
                  (cur ^ (if space_before then " " else "") ^ word)
                  first rest
              else
                go ((indent first ^ cur) :: lines) "" false
                  ((word, true) :: rest)
        in
        go [] "" true words

let wrap_text opts text =
  String.split_on_char '\n' text
  |> List.concat_map (fun l ->
         wrap_line
           { opts with
             initial_indent = opts.initial_indent;
             subsequent_indent = opts.subsequent_indent }
           l)

(* wrapping.rs url detection (line_contains_url_like) *)
let contains_url_like s =
  let has sub =
    let n = String.length s and m = String.length sub in
    let rec go i = i + m <= n && (String.sub s i m = sub || go (i + 1)) in
    m = 0 || go 0
  in
  has "http://" || has "https://" || has "www."

(* --- text_formatting / clock_format / token_usage --- *)

(* Compact token counts as shown in status/footer: 950, 12.3k,
   1.2M. Upstream format_tokens_compact shape. *)
let format_tokens_compact n =
  let f = float_of_int n in
  if n < 1000 then string_of_int n
  else if n < 1_000_000 then
    let v = f /. 1000.0 in
    if v >= 100.0 then Printf.sprintf "%.0fk" v
    else Printf.sprintf "%.1fk" v
  else
    let v = f /. 1_000_000.0 in
    if v >= 100.0 then Printf.sprintf "%.0fM" v
    else Printf.sprintf "%.1fM" v

let format_with_commas n =
  let s = string_of_int (abs n) in
  let len = String.length s in
  let buf = Buffer.create (len + len / 3) in
  if n < 0 then Buffer.add_char buf '-';
  String.iteri
    (fun i c ->
      if i > 0 && (len - i) mod 3 = 0 then Buffer.add_char buf ',';
      Buffer.add_char buf c)
    s;
  Buffer.contents buf

(* Elapsed durations in status indicator: 45s, 2m 05s, 1h 03m *)
let format_elapsed secs =
  if secs < 60 then Printf.sprintf "%ds" secs
  else if secs < 3600 then Printf.sprintf "%dm %02ds" (secs / 60) (secs mod 60)
  else Printf.sprintf "%dh %02dm" (secs / 3600) (secs mod 3600 / 60)

(* token_usage.rs *)
let baseline_tokens = 12000

type token_usage = {
  input_tokens : int;
  cached_input_tokens : int;
  output_tokens : int;
  reasoning_output_tokens : int;
  total_tokens : int;
}

let zero_usage =
  { input_tokens = 0; cached_input_tokens = 0; output_tokens = 0;
    reasoning_output_tokens = 0; total_tokens = 0 }

let is_zero u = u.total_tokens = 0
let cached_input u = u.cached_input_tokens
let non_cached_input u = max 0 (u.input_tokens - u.cached_input_tokens)
let blended_total u = u.total_tokens

(* percent_of_context_window_remaining: baseline-subtracted,
   clamped 0..100; context_window<=baseline -> 100 if unused. *)
let percent_context_remaining u ~context_window =
  let used = max 0 (u.total_tokens - baseline_tokens) in
  let capacity = context_window - baseline_tokens in
  if capacity <= 0 then if used = 0 then 100 else 0
  else
    let pct = 100 - used * 100 / capacity in
    max 0 (min 100 pct)

let percent_context_used u ~context_window =
  100 - percent_context_remaining u ~context_window

(* center_truncate_path: drop middle path segments to a
   single ellipsis, keeping balanced head/tail segments
   (oracle narrow header: "~/\xe2\x80\xa6/workdir" at 20 cols,
   "~/workspace/\xe2\x80\xa6/tui/workdir" at 40). *)
let center_truncate_path path max_width =
  if max_width <= 0 then ""
  else if display_width path <= max_width then path
  else
    let segs = String.split_on_char '/' path in
    let n = List.length segs in
    let join parts = String.concat "/" parts in
    let candidate head tail =
      let head_parts = List.filteri (fun i _ -> i < head) segs in
      let tail_parts =
        List.filteri (fun i _ -> i >= n - tail) segs
      in
      join (head_parts @ [ "\xe2\x80\xa6" ] @ tail_parts)
    in
    let rec search kept =
      if kept < 2 then
        truncate_middle path max_width
      else
        let head = (kept + 1) / 2 and tail = kept / 2 in
        let c = candidate head tail in
        if display_width c <= max_width then c
        else search (kept - 1)
    in
    search (n - 1)

(* hard clip without ellipsis (composer placeholder at
   narrow width: oracle "Ask Codex to do a", no \xe2\x80\xa6) *)
let clip_to_width s w =
  if display_width s <= w then s
  else
    let rec go acc used = function
      | [] -> String.concat "" (List.rev acc)
      | (cp, g) :: rest ->
          let cw = codepoint_width cp in
          if used + cw > w then String.concat "" (List.rev acc)
          else go (g :: acc) (used + cw) rest
    in
    go [] 0 (codepoints s)
