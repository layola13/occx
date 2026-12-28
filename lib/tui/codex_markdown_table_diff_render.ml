(* Markdown/diff rendering corners, round 5.
   Upstream: tui/src/table_detect.rs (pipe-table
   structure + FenceTracker), markdown_text_merge.rs
   (DecodedTextMerge), markdown_render/task_lists.rs,
   markdown_render/list_spacing.rs (UniformList),
   markdown_render/web_links.rs hide_destination rule,
   diff_render.rs (compact_change_label,
   display_path_for, calculate_add_remove_from_diff,
   line_number_width, RichDiffColorLevel,
   resolve_diff_backgrounds_for/fallback).
   ococ reuse: lib/tui_message.ml markdown/diff kernel
   is the wiring engine; Codex_markdown/Codex_diff
   already carry block/inline/gutter rendering. New
   here because table/fence *detection* on raw source,
   task-marker rewriting, uniform-list separator
   removal, and diff background resolution are codex
   presentation policy with no opencode counterpart. *)

let starts_with s p =
  String.length s >= String.length p
  && String.sub s 0 (String.length p) = p

let ends_with s p =
  String.length s >= String.length p
  && String.sub s (String.length s - String.length p) (String.length p) = p

let strip_prefix s p =
  if starts_with s p then
    Some (String.sub s (String.length p) (String.length s - String.length p))
  else None

let strip_suffix s p =
  if ends_with s p then
    Some (String.sub s 0 (String.length s - String.length p))
  else None

let trim_start s =
  let i = ref 0 in
  while
    !i < String.length s
    && (s.[!i] = ' ' || s.[!i] = '\t' || s.[!i] = '\r' || s.[!i] = '\n')
  do
    incr i
  done;
  String.sub s !i (String.length s - !i)

(* --- table_detect.rs --- *)

(* split_unescaped_pipe: a backslash skips the next
   byte entirely (so "\\|" is one escaped pipe, and a
   trailing backslash just runs off the end); the
   backslash stays in the segment. *)
let split_unescaped_pipe content =
  let n = String.length content in
  let segments = ref [] in
  let start = ref 0 in
  let i = ref 0 in
  while !i < n do
    if content.[!i] = '\\' then i := !i + 2
    else if content.[!i] = '|' then begin
      segments := String.sub content !start (!i - !start) :: !segments;
      start := !i + 1;
      incr i
    end
    else incr i
  done;
  segments := String.sub content !start (n - !start) :: !segments;
  List.rev !segments

(* parse_table_segments: None for empty line, and for
   a line with no outer pipe and <= 1 segment (a lone
   "|" has outer pipes, strips to one empty segment,
   and is Some [""]). Only one leading and one
   trailing pipe are stripped. Segments are trimmed. *)
let parse_table_segments line =
  let trimmed = String.trim line in
  if trimmed = "" then None
  else begin
    let has_outer = starts_with trimmed "|" || ends_with trimmed "|" in
    let content =
      match strip_prefix trimmed "|" with Some s -> s | None -> trimmed
    in
    let content =
      match strip_suffix content "|" with Some s -> s | None -> content
    in
    let raw = split_unescaped_pipe content in
    if (not has_outer) && List.length raw <= 1 then None
    else
      let segments = List.map String.trim raw in
      if segments = [] then None else Some segments
  end

let is_table_header_line line =
  match parse_table_segments line with
  | Some segments -> List.exists (fun s -> s <> "") segments
  | None -> false

(* Delimiter segment: optional single leading and
   trailing ':', then >= 3 dashes and nothing else.
   "::---" and "---::" fail (second colon remains). *)
let is_table_delimiter_segment segment =
  let trimmed = String.trim segment in
  if trimmed = "" then false
  else begin
    let s =
      match strip_prefix trimmed ":" with Some x -> x | None -> trimmed
    in
    let s = match strip_suffix s ":" with Some x -> x | None -> s in
    String.length s >= 3
    && (let rec all i = i >= String.length s || (s.[i] = '-' && all (i + 1)) in
        all 0)
  end

let is_table_delimiter_line line =
  match parse_table_segments line with
  | Some segments -> List.for_all is_table_delimiter_segment segments
  | None -> false

type fence_kind = Outside | Markdown | Other

type fence = { marker : char; len : int; is_blockquoted : bool; kind : fence_kind }

(* strip_line_indent: up to 3 leading spaces; 4+ spaces
   or a leading tab after the spaces is indented code,
   not a fence. *)
let strip_line_indent line =
  let i = ref 0 in
  while !i < String.length line && line.[!i] = ' ' do
    incr i
  done;
  let trimmed = String.sub line !i (String.length line - !i) in
  if !i < 4 && not (starts_with trimmed "\t") then Some trimmed else None

(* strip_blockquote_prefix: peel every leading '>',
   each optionally followed by one space, with
   trim_start between markers. *)
let strip_blockquote_prefix line =
  let rec go rest =
    let rest = trim_start rest in
    match strip_prefix rest ">" with
    | None -> rest
    | Some stripped ->
        let stripped =
          match strip_prefix stripped " " with
          | Some s -> s
          | None -> stripped
        in
        go stripped
  in
  go line

let parse_fence_marker line =
  if line = "" then None
  else begin
    let first = line.[0] in
    if first <> '`' && first <> '~' then None
    else begin
      let len = ref 0 in
      while !len < String.length line && line.[!len] = first do
        incr len
      done;
      if !len < 3 then None else Some (first, !len)
    end
  end

(* is_markdown_fence_info: first whitespace-separated
   word after the marker, case-insensitive md/markdown. *)
let is_markdown_fence_info line marker_len =
  let rest =
    if marker_len >= String.length line then ""
    else String.sub line marker_len (String.length line - marker_len)
  in
  let words =
    String.split_on_char ' ' (String.map (fun c -> if c = '\t' then ' ' else c) rest)
    |> List.filter (fun w -> w <> "")
  in
  match words with
  | [] -> false
  | info :: _ ->
      let info = String.lowercase_ascii info in
      info = "md" || info = "markdown"

let fence_open line =
  match strip_line_indent line with
  | None -> None
  | Some indented ->
      let text = strip_blockquote_prefix indented in
      (match parse_fence_marker text with
       | None -> None
       | Some (marker, len) ->
           Some
             { marker;
               len;
               is_blockquoted = starts_with (trim_start indented) ">";
               kind = (if is_markdown_fence_info text len then Markdown else Other)
             })

(* Fence::closes: same marker char, run >= opening
   len, and nothing but whitespace after the run.
   A blockquoted fence only closes on a blockquoted
   line; a plain fence's close line is not
   blockquote-stripped, so "> ```" does not close it. *)
let fence_closes fence line =
  match strip_line_indent line with
  | None -> false
  | Some indented ->
      let text_opt =
        if fence.is_blockquoted then
          if starts_with (trim_start indented) ">" then
            Some (strip_blockquote_prefix indented)
          else None
        else Some indented
      in
      (match text_opt with
       | None -> false
       | Some text ->
           (match parse_fence_marker text with
            | Some (marker, len) ->
                marker = fence.marker && len >= fence.len
                && String.trim
                     (String.sub text len (String.length text - len))
                   = ""
            | None -> false))

(* FenceTracker: query kind() before advance() past
   each line; advance opens when outside, closes when
   the line closes the open fence, else no change
   (nested shorter/mismatched markers are content). *)
type fence_tracker = { mutable state : fence option }

let fence_tracker_new () = { state = None }

let fence_tracker_kind t =
  match t.state with None -> Outside | Some f -> f.kind

let fence_tracker_advance t raw_line =
  match t.state with
  | None -> t.state <- fence_open raw_line
  | Some f -> if fence_closes f raw_line then t.state <- None

(* --- markdown_text_merge.rs DecodedTextMerge ---
   Adjacent Text events merge into one, contents
   concatenated as decoded (never rebuilt from
   source), range extended to the last merged end.
   A non-Text event passes through and breaks runs. *)
type md_event =
  | Text of string
  | Other_event of string (* tag name, payload opaque *)

(* range = (first.start, last.end); single Text keeps
   its own range untouched. *)
let merge_decoded_text events =
  let rec go acc = function
    | [] -> List.rev acc
    | (Text text, (start, first_end)) :: rest ->
        let rec collect merged last_end = function
          | (Text t, (_, e)) :: tl -> collect (merged ^ t) e tl
          | tl -> (merged, last_end, tl)
        in
        let merged, last_end, rest = collect text first_end rest in
        go ((Text merged, (start, last_end)) :: acc) rest
    | ev :: rest -> go (ev :: acc) rest
  in
  go [] events

(* --- markdown_render/task_lists.rs ---
   The checkbox replaces the unordered bullet in the
   last marker span: strip a trailing "• " if present
   (ordered markers keep their number, e.g. "1. "
   becomes "1. ☑ "), append ☑/☐ + space. Hanging
   indent becomes spaces of the marker's display
   width; copy marker gains "[x] "/"[ ] ". *)
let task_list_marker ~checked ~marker_last_span ~marker_width =
  let bullet = "\xe2\x80\xa2 " in
  let prefix =
    match strip_suffix marker_last_span bullet with
    | Some p -> p
    | None -> marker_last_span
  in
  let checkbox = if checked then "\xe2\x98\x91" else "\xe2\x98\x90" in
  let span = prefix ^ checkbox ^ " " in
  let hanging = String.make marker_width ' ' in
  let copy = if checked then "[x] " else "[ ] " in
  (span, hanging, copy)

(* --- markdown_render/list_spacing.rs ---
   Uniform: provisional separators between siblings
   are removed at finish unless some item rendered
   multiline (then every sibling stays separated).
   Only this list's recorded separator indices are
   removed; other lines keep order/metadata. *)
type list_spacing = After_multiline | Compact | Uniform

let uniform_list_finish ~multiline ~separators lines =
  if multiline then lines
  else
    match separators with
    | [] -> lines
    | start :: _ ->
        let rec split n = function
          | [] -> ([], [])
          | x :: xs ->
              if n = 0 then ([], x :: xs)
              else
                let a, b = split (n - 1) xs in
                (x :: a, b)
        in
        let head, tail = split start lines in
        let seps = ref separators in
        let kept =
          List.filter_map
            (fun (offset, line) ->
              match !seps with
              | s :: rest when s = start + offset ->
                  seps := rest;
                  None
              | _ -> Some line)
            (List.mapi (fun i l -> (i, l)) tail)
        in
        head @ kept

(* --- markdown_render/web_links.rs ---
   Destination is hidden only in LabelOnly display
   mode AND when the destination is a recognized web
   destination; unknown terminals/multiplexers keep
   the destination visible. *)
type web_link_display = Label_only | Show_destination

let hide_destination display ~is_web_destination _destination =
  display = Label_only && is_web_destination

(* --- diff_render.rs corners --- *)

let line_number_width max_line_number =
  if max_line_number = 0 then 1
  else String.length (string_of_int max_line_number)

(* floor/ceil char boundary over UTF-8 bytes. *)
let is_continuation_byte s i =
  i < String.length s && Char.code s.[i] land 0xC0 = 0x80

let floor_char_boundary s i =
  let i = ref (min i (String.length s)) in
  while !i > 0 && is_continuation_byte s !i do
    decr i
  done;
  !i

let ceil_char_boundary s i =
  let i = ref (max 0 i) in
  while !i < String.length s && is_continuation_byte s !i do
    incr i
  done;
  !i

(* compact_change_label: byte budget, not cells.
   Single path keeps a 160-byte tail, rename pairs
   40 bytes each; a path longer than 72 + len("…") +
   tail has bytes [floor(72) .. ceil(len-tail))
   replaced by "…", keeping head and filename end.
   Paths join with " → " (5 bytes). *)
let compact_change_label paths =
  let tail = if List.length paths = 1 then 160 else 40 in
  let ellipsis = "\xe2\x80\xa6" in
  let shrink path =
    if String.length path > 72 + String.length ellipsis + tail then begin
      let end_ = ceil_char_boundary path (String.length path - tail) in
      let start = floor_char_boundary path 72 in
      String.sub path 0 start ^ ellipsis
      ^ String.sub path end_ (String.length path - end_)
    end
    else path
  in
  String.concat " \xe2\x86\x92 " (List.map shrink paths)

(* display_path_for: relative path as-is; absolute
   under cwd stripped; same git repo -> pathdiff
   relative (../ segments); otherwise ~-relativized
   when under home, else absolute unchanged. Repo
   roots/home are inputs (probing is app layer). *)
let split_path p =
  String.split_on_char '/' p |> List.filter (fun c -> c <> "" && c <> ".")

let strip_path_prefix ~prefix path =
  let pre = split_path prefix and parts = split_path path in
  let rec go a b =
    match (a, b) with
    | [], rest -> Some rest
    | x :: xs, y :: ys when x = y -> go xs ys
    | _ -> None
  in
  go pre parts

let pathdiff ~from_dir path =
  let from_parts = split_path from_dir and parts = split_path path in
  let rec common a b n =
    match (a, b) with
    | x :: xs, y :: ys when x = y -> common xs ys (n + 1)
    | _ -> n
  in
  let n = common from_parts parts 0 in
  let ups = List.length from_parts - n in
  let rest =
    let rec drop k = function
      | [] -> []
      | _ :: tl when k > 0 -> drop (k - 1) tl
      | l -> l
    in
    drop n parts
  in
  String.concat "/" (List.init ups (fun _ -> "..") @ rest)

let display_path_for ~path ~cwd ~cwd_repo ~path_repo ~home =
  if not (starts_with path "/") then path
  else
    match strip_path_prefix ~prefix:cwd path with
    | Some rest -> String.concat "/" rest
    | None ->
        let same_repo =
          match (cwd_repo, path_repo) with
          | Some a, Some b -> a = b
          | _ -> false
        in
        if same_repo then pathdiff ~from_dir:cwd path
        else
          match home with
          | Some home -> (
              match strip_path_prefix ~prefix:home path with
              | Some rest -> "~/" ^ String.concat "/" rest
              | None -> path)
          | None -> path

(* calculate_add_remove_from_diff: diffy parse; an
   unparsable diff counts (0,0), never a best-effort
   line scan. Parse validity here: every hunk header
   must be well-formed @@ -a[,b] +c[,d] @@ and body
   lines inside a hunk start with ' ', '+', '-' or
   '\\'; file headers (---/+++/diff/index) outside
   hunks are skipped. Counts are hunk Insert/Delete
   lines only (---/+++ headers never counted). *)
let calculate_add_remove_from_diff diff =
  let lines = String.split_on_char '\n' diff in
  let is_hunk_header l =
    starts_with l "@@ -" && String.contains l '+'
    && ends_with (String.trim l) "@@"
    || (starts_with l "@@ -"
        && (try
              let _ = String.index_from l 4 '+' in
              true
            with Not_found -> false)
        && String.length l > 6
        && String.sub l (String.length l - 2) 2 = "@@")
  in
  let rec go in_hunk added removed valid = function
    | [] -> (added, removed, valid)
    | l :: rest ->
        if is_hunk_header l then go true added removed valid rest
        else if starts_with l "@@" then go in_hunk added removed false rest
        else if not in_hunk then go false added removed valid rest
        else if l = "" then go true added removed valid rest
        else
          (match l.[0] with
           | '+' -> go true (added + 1) removed valid rest
           | '-' -> go true added (removed + 1) valid rest
           | ' ' | '\\' -> go true added removed valid rest
           | _ -> go true added removed false rest)
  in
  let added, removed, valid = go false 0 0 true lines in
  if valid then (added, removed) else (0, 0)

(* RichDiffColorLevel: ANSI-16 has no tinted
   backgrounds at all (foreground-only styling);
   fallback palette is the baseline, a theme scope
   RGB overrides it (quantized at Ansi256), an
   explicit terminal-default scope disables the fill
   for that side only, missing scope keeps fallback. *)
type diff_color_level = True_color | Ansi256 | Ansi16
type diff_theme = Dark | Light

type scope_background = Rgb of (int * int * int) | Terminal_default

type resolved_backgrounds = {
  add : (int * int * int) option;
  del : (int * int * int) option;
}

let fallback_backgrounds theme level =
  match level with
  | Ansi16 -> { add = None; del = None }
  | True_color | Ansi256 ->
      (match theme with
       | Dark -> { add = Some (33, 58, 43); del = Some (74, 34, 29) }
       | Light ->
           { add = Some (218, 251, 225); del = Some (255, 235, 233) })

let resolve_backgrounds theme level ~inserted ~deleted =
  let resolved = fallback_backgrounds theme level in
  match level with
  | Ansi16 -> resolved
  | True_color | Ansi256 ->
      let apply current = function
        | Some (Rgb rgb) -> Some rgb
        | Some Terminal_default -> None
        | None -> current
      in
      { add = apply resolved.add inserted;
        del = apply resolved.del deleted }

(* diff_theme_for_bg: light background -> Light,
   anything else (dark or unknown) -> Dark. is_light
   is Codex_style's perceptual check at wiring; the
   decision shape is transcribed here. *)
let diff_theme_for_bg ~is_light bg =
  match bg with Some rgb when is_light rgb -> Light | _ -> Dark
