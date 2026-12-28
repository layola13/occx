(* Unified diff rendering with line numbers, gutter signs
   and optional syntax highlighting.
   Upstream: diff_render.rs lines 1-1258 (51 residual
   declarations) at 52baeae.  Spans/lines reuse the
   highlight module shapes; terminal probing, readable-
   color correction, git-root and home relativization are
   host hooks, while palette constants, background
   resolution order, summary wording, hunk walking,
   preview truncation and hard wrapping follow upstream.
   ococ overlap: tui_message diff kernel shapes; palette
   and gutter geometry are codex. *)

module Highlight = Codex_highlight_theme_surface

type color = Highlight.color
type span = { text : string; span_style : diff_style }
and diff_style = {
  fg : color option;
  bg : color option;
  bold : bool;
  dim : bool;
}
type line = span list

let style_default = { fg = None; bg = None; bold = false; dim = false }
let span text span_style = { text; span_style }
let span_plain text = span text style_default

let tab_replacement = "    "
let tab_width = String.length tab_replacement

let dark_tc_add_line_bg_rgb = (33, 58, 43)
let dark_tc_del_line_bg_rgb = (74, 34, 29)
let light_tc_add_line_bg_rgb = (218, 251, 225)
let light_tc_del_line_bg_rgb = (255, 235, 233)
let light_tc_add_num_bg_rgb = (172, 238, 187)
let light_tc_del_num_bg_rgb = (255, 206, 203)
let light_tc_gutter_fg_rgb = (31, 35, 40)

let dark_256_add_line_bg_idx = 22
let dark_256_del_line_bg_idx = 52
let light_256_add_line_bg_idx = 194
let light_256_del_line_bg_idx = 224
let light_256_add_num_bg_idx = 157
let light_256_del_num_bg_idx = 217
let light_256_gutter_fg_idx = 236

type diff_line_type = Insert | Delete | Context
type diff_theme = Dark | Light
type diff_color_level = True_color | Ansi256 | Ansi16
type rich_diff_color_level = Rich_true_color | Rich_ansi256

let from_diff_color_level = function
  | True_color -> Some Rich_true_color
  | Ansi256 -> Some Rich_ansi256
  | Ansi16 -> None

type resolved_diff_backgrounds = {
  add : color option;
  del : color option;
}

type diff_render_style_context = {
  theme : diff_theme;
  color_level : diff_color_level;
  diff_backgrounds : resolved_diff_backgrounds;
}

(* Host probes: terminal background, color level, readable
   foreground correction, git roots, home relativization. *)
let terminal_default_bg : (int * int * int) option ref = ref None
let terminal_color_level : diff_color_level ref = ref Ansi16

let readable_color_on :
    (color option -> color option -> color option) ref =
  ref (fun fg _bg -> fg)

let git_repo_root : (string -> string option) ref =
  ref (fun _path -> None)

let relativize_to_home : (string -> string option) ref =
  ref (fun _path -> None)

let is_light (r, g, b) =
  (* Relative luminance threshold matching crate::color. *)
  (0.2126 *. float_of_int r)
  +. (0.7152 *. float_of_int g)
  +. (0.0722 *. float_of_int b)
  > 127.5

let diff_theme_for_bg = function
  | Some rgb when is_light rgb -> Light
  | _ -> Dark

let diff_theme () = diff_theme_for_bg !terminal_default_bg

let rgb_color (r, g, b) = Highlight.Rgb (r, g, b)
let indexed_color index = Highlight.Indexed index

let xterm_colors =
  let levels = [| 0; 95; 135; 175; 215; 255 |] in
  let cube =
    List.init 216 (fun i ->
        ( levels.(i / 36),
          levels.(i / 6 mod 6),
          levels.(i mod 6) ))
  in
  let grays =
    List.init 24 (fun i ->
        let v = 8 + (10 * i) in
        (v, v, v))
  in
  (* First 16 system colors are skipped by quantization. *)
  List.init 16 (fun _ -> (0, 0, 0)) @ cube @ grays

let perceptual_distance (r1, g1, b1) (r2, g2, b2) =
  let dr = float_of_int (r1 - r2) in
  let dg = float_of_int (g1 - g2) in
  let db = float_of_int (b1 - b2) in
  (0.30 *. dr *. dr) +. (0.59 *. dg *. dg) +. (0.11 *. db *. db)

let quantize_rgb_to_ansi256 target =
  let best =
    List.fold_left
      (fun best (index, rgb) ->
        if index < 16 then best
        else
          let distance = perceptual_distance rgb target in
          match best with
          | Some (_, best_distance) when best_distance <= distance ->
              best
          | _ -> Some (index, distance))
      None
      (List.mapi (fun index rgb -> (index, rgb)) xterm_colors)
  in
  match best with
  | Some (index, _) -> indexed_color index
  | None -> indexed_color dark_256_add_line_bg_idx

let color_from_rgb_for_level rgb = function
  | Rich_true_color -> rgb_color rgb
  | Rich_ansi256 -> quantize_rgb_to_ansi256 rgb

let add_line_bg theme level =
  match (theme, level) with
  | Dark, Rich_true_color -> rgb_color dark_tc_add_line_bg_rgb
  | Dark, Rich_ansi256 -> indexed_color dark_256_add_line_bg_idx
  | Light, Rich_true_color -> rgb_color light_tc_add_line_bg_rgb
  | Light, Rich_ansi256 -> indexed_color light_256_add_line_bg_idx

let del_line_bg theme level =
  match (theme, level) with
  | Dark, Rich_true_color -> rgb_color dark_tc_del_line_bg_rgb
  | Dark, Rich_ansi256 -> indexed_color dark_256_del_line_bg_idx
  | Light, Rich_true_color -> rgb_color light_tc_del_line_bg_rgb
  | Light, Rich_ansi256 -> indexed_color light_256_del_line_bg_idx

let light_gutter_fg = function
  | True_color -> rgb_color light_tc_gutter_fg_rgb
  | Ansi256 -> indexed_color light_256_gutter_fg_idx
  | Ansi16 -> Highlight.Black

let light_add_num_bg = function
  | Rich_true_color -> rgb_color light_tc_add_num_bg_rgb
  | Rich_ansi256 -> indexed_color light_256_add_num_bg_idx

let light_del_num_bg = function
  | Rich_true_color -> rgb_color light_tc_del_num_bg_rgb
  | Rich_ansi256 -> indexed_color light_256_del_num_bg_idx

let fallback_diff_backgrounds theme color_level =
  match from_diff_color_level color_level with
  | Some level ->
      { add = Some (add_line_bg theme level);
        del = Some (del_line_bg theme level) }
  | None -> { add = None; del = None }

let resolve_diff_backgrounds_for theme color_level scope_backgrounds =
  let resolved = fallback_diff_backgrounds theme color_level in
  match from_diff_color_level color_level with
  | None -> resolved
  | Some level ->
      let apply current = function
        | Some (Highlight.Rgb_background (r, g, b)) ->
            Some (color_from_rgb_for_level (r, g, b) level)
        | Some Highlight.Terminal_default -> None
        | None -> current
      in
      { add = apply resolved.add scope_backgrounds.Highlight.inserted;
        del = apply resolved.del scope_backgrounds.Highlight.deleted }

let resolve_diff_backgrounds theme color_level =
  resolve_diff_backgrounds_for theme color_level
    (Highlight.diff_scope_backgrounds ())

let current_diff_render_style_context () =
  let theme = diff_theme () in
  let color_level = !terminal_color_level in
  { theme;
    color_level;
    diff_backgrounds = resolve_diff_backgrounds theme color_level }

(* -- Style helpers -- *)

let style_line_bg_for kind diff_backgrounds =
  match kind with
  | Insert -> { style_default with bg = diff_backgrounds.add }
  | Delete -> { style_default with bg = diff_backgrounds.del }
  | Context -> style_default

let style_context () = style_default
let style_gutter_dim () = { style_default with dim = true }

let style_gutter_for kind theme color_level =
  match (theme, kind, from_diff_color_level color_level) with
  | Light, Insert, None ->
      { style_default with fg = Some (light_gutter_fg color_level) }
  | Light, Delete, None ->
      { style_default with fg = Some (light_gutter_fg color_level) }
  | Light, Insert, Some level ->
      { style_default with
        fg = Some (light_gutter_fg color_level);
        bg = Some (light_add_num_bg level) }
  | Light, Delete, Some level ->
      { style_default with
        fg = Some (light_gutter_fg color_level);
        bg = Some (light_del_num_bg level) }
  | _ -> style_gutter_dim ()

let style_add theme color_level diff_backgrounds =
  match (theme, color_level, diff_backgrounds.add) with
  | _, Ansi16, _ ->
      { style_default with fg = Some Highlight.Green }
  | Light, _, Some bg -> { style_default with bg = Some bg }
  | Dark, _, Some bg ->
      { style_default with fg = Some Highlight.Green; bg = Some bg }
  | Light, _, None -> style_default
  | Dark, _, None ->
      { style_default with fg = Some Highlight.Green }

let style_del theme color_level diff_backgrounds =
  match (theme, color_level, diff_backgrounds.del) with
  | _, Ansi16, _ -> { style_default with fg = Some Highlight.Red }
  | Light, _, Some bg -> { style_default with bg = Some bg }
  | Dark, _, Some bg ->
      { style_default with fg = Some Highlight.Red; bg = Some bg }
  | Light, _, None -> style_default
  | Dark, _, None -> { style_default with fg = Some Highlight.Red }

let style_sign_add theme color_level diff_backgrounds =
  match theme with
  | Light -> { style_default with fg = Some Highlight.Green }
  | Dark -> style_add theme color_level diff_backgrounds

let style_sign_del theme color_level diff_backgrounds =
  match theme with
  | Light -> { style_default with fg = Some Highlight.Red }
  | Dark -> style_del theme color_level diff_backgrounds

let line_number_width max_line_number =
  if max_line_number = 0 then 1
  else String.length (string_of_int max_line_number)

(* -- Changes -- *)

type patch_change_kind = Add | Delete_change | Update

type file_update_change = {
  path : string;
  move_path : string option;
  kind : patch_change_kind;
  diff : string;
  display_label : string option -> string;
  display_paths : string option -> string list;
}

let diff_body change = change.diff

let split_lines text = Highlight.split_lines text

type hunk_line = Hunk_insert of string | Hunk_delete of string
  | Hunk_context of string

type hunk = {
  old_start : int;
  new_start : int;
  hunk_lines : hunk_line list;
}

let parse_hunk_header text =
  (* @@ -old[,count] +new[,count] @@ *)
  try
    let parts = String.split_on_char ' ' text in
    let old_part = List.nth parts 1 in
    let new_part = List.nth parts 2 in
    let start_of part =
      let body = String.sub part 1 (String.length part - 1) in
      let body =
        match String.index_opt body ',' with
        | Some idx -> String.sub body 0 idx
        | None -> body
      in
      int_of_string body
    in
    if String.length text >= 2 && String.sub text 0 2 = "@@" then
      Some (start_of old_part, start_of new_part)
    else None
  with _ -> None

let parse_patch diff =
  let lines = String.split_on_char '\n' diff in
  let hunks = ref [] in
  let current = ref None in
  let flush () =
    match !current with
    | Some hunk ->
        hunks := { hunk with hunk_lines = List.rev hunk.hunk_lines }
          :: !hunks;
        current := None
    | None -> ()
  in
  let starts_with prefix text =
    String.length text >= String.length prefix
    && String.sub text 0 (String.length prefix) = prefix
  in
  List.iter
    (fun text ->
      match parse_hunk_header text with
      | Some (old_start, new_start) ->
          flush ();
          current :=
            Some { old_start; new_start; hunk_lines = [] }
      | None -> (
          match !current with
          | None -> ()
          | Some hunk ->
              if starts_with "\\" text then ()
              else if starts_with "+" text then
                current :=
                  Some
                    { hunk with
                      hunk_lines =
                        Hunk_insert
                          (String.sub text 1
                             (String.length text - 1) ^ "\n")
                        :: hunk.hunk_lines }
              else if starts_with "-" text then
                current :=
                  Some
                    { hunk with
                      hunk_lines =
                        Hunk_delete
                          (String.sub text 1
                             (String.length text - 1) ^ "\n")
                        :: hunk.hunk_lines }
              else if starts_with " " text then
                current :=
                  Some
                    { hunk with
                      hunk_lines =
                        Hunk_context
                          (String.sub text 1
                             (String.length text - 1) ^ "\n")
                        :: hunk.hunk_lines }
              else if text = "" then
                current :=
                  Some
                    { hunk with
                      hunk_lines =
                        Hunk_context "\n" :: hunk.hunk_lines }
              else ()))
    lines;
  flush ();
  List.rev !hunks

let patch_parses diff =
  List.exists
    (fun text -> parse_hunk_header text <> None)
    (String.split_on_char '\n' diff)

let calculate_add_remove_from_diff diff =
  if not (patch_parses diff) then (0, 0)
  else
    List.fold_left
      (fun (added, removed) hunk ->
        List.fold_left
          (fun (added, removed) -> function
            | Hunk_insert _ -> (added + 1, removed)
            | Hunk_delete _ -> (added, removed + 1)
            | Hunk_context _ -> (added, removed))
          (added, removed) hunk.hunk_lines)
      (0, 0) (parse_patch diff)

let line_counts change =
  match change.kind with
  | Add -> (List.length (split_lines change.diff), 0)
  | Delete_change -> (0, List.length (split_lines change.diff))
  | Update -> calculate_add_remove_from_diff (diff_body change)

type row = {
  row_added : int;
  row_removed : int;
  row_change : file_update_change;
}

let collect_rows changes =
  List.map
    (fun change ->
      let added, removed = line_counts change in
      { row_added = added; row_removed = removed; row_change = change })
    changes

let render_line_count_summary added removed =
  [ span_plain "(";
    span
      (Printf.sprintf "+%d" added)
      { style_default with fg = Some Highlight.Green };
    span_plain " ";
    span
      (Printf.sprintf "-%d" removed)
      { style_default with fg = Some Highlight.Red };
    span_plain ")" ]

let compact_change_label change cwd =
  let paths = change.display_paths (Some cwd) in
  let tail = if List.length paths = 1 then 160 else 40 in
  let ellipsis = "\xe2\x80\xa6" in
  let compact path =
    if String.length path > 72 + String.length ellipsis + tail then
      String.sub path 0 72
      ^ ellipsis
      ^ String.sub path (String.length path - tail) tail
    else path
  in
  String.concat " \xe2\x86\x92 " (List.map compact paths)

(* Path::extension semantics: trailing slashes are
   ignored, only the final component counts, a leading-dot
   file name (".rs") has no extension, ".." / "." have
   none, and a trailing dot yields Some "". *)
let detect_lang_for_path path =
  let n = ref (String.length path) in
  while !n > 0 && path.[!n - 1] = '/' do
    decr n
  done;
  let base =
    match String.rindex_from_opt path (!n - 1) '/' with
    | Some idx -> String.sub path (idx + 1) (!n - idx - 1)
    | None -> String.sub path 0 !n
  in
  if base = "" || base = "." || base = ".." then None
  else
    match String.rindex_opt base '.' with
    | Some 0 -> None
    | Some idx ->
        Some
          (String.sub base (idx + 1)
             (String.length base - idx - 1))
    | None -> None

let display_path_for path cwd =
  if path = "" || path.[0] <> '/' then path
  else
    let prefix = cwd ^ "/" in
    if
      String.length path > String.length prefix
      && String.sub path 0 (String.length prefix) = prefix
    then
      String.sub path (String.length prefix)
        (String.length path - String.length prefix)
    else
      let same_repo =
        match (!git_repo_root cwd, !git_repo_root path) with
        | Some a, Some b -> a = b
        | _ -> false
      in
      if same_repo then
        (* pathdiff between absolute paths. *)
        let split p =
          List.filter (fun part -> part <> "")
            (String.split_on_char '/' p)
        in
        let rec common a b =
          match (a, b) with
          | x :: xs, y :: ys when x = y -> common xs ys
          | _ -> (a, b)
        in
        let cwd_rest, path_rest = common (split cwd) (split path) in
        String.concat "/"
          (List.map (fun _ -> "..") cwd_rest @ path_rest)
      else
        match !relativize_to_home path with
        | Some relative -> "~/" ^ relative
        | None -> path

(* -- Wrapped diff lines -- *)

let display_width text =
  (* Unicode display width (wide chars count 2, combining
     marks 0); tabs are handled by the caller. *)
  Codex_unicode_width.display_width text

(* Decode one UTF-8 codepoint at [i]: (byte length, cp).
   Invalid lead bytes consume one byte as U+FFFD, matching
   Codex_fuzzy_match.codepoints. *)
let decode_codepoint text i =
  let n = String.length text in
  let c = Char.code text.[i] in
  if c < 0x80 then (1, c)
  else if c < 0xE0 && i + 1 < n then
    (2, ((c land 0x1F) lsl 6) lor (Char.code text.[i + 1] land 0x3F))
  else if c < 0xF0 && i + 2 < n then
    ( 3,
      ((c land 0x0F) lsl 12)
      lor ((Char.code text.[i + 1] land 0x3F) lsl 6)
      lor (Char.code text.[i + 2] land 0x3F) )
  else if i + 3 < n then
    ( 4,
      ((c land 0x07) lsl 18)
      lor ((Char.code text.[i + 1] land 0x3F) lsl 12)
      lor ((Char.code text.[i + 2] land 0x3F) lsl 6)
      lor (Char.code text.[i + 3] land 0x3F) )
  else (1, 0xFFFD)

let replace_tabs text =
  String.concat tab_replacement (String.split_on_char '\t' text)

let wrap_styled_spans spans max_cols =
  let result = ref [] in
  let current = ref [] in
  let col = ref 0 in
  let flush () =
    result := List.rev !current :: !result;
    current := []
  in
  List.iter
    (fun span ->
      let remaining = ref span.text in
      while !remaining <> "" do
        let text = !remaining in
        let byte_end = ref 0 in
        let chars_col = ref 0 in
        let idx = ref 0 in
        while !idx < String.length text do
          let len, cp = decode_codepoint text !idx in
          let w =
            if cp = 0x09 then tab_width
            else
              match Codex_unicode_width.char_width cp with
              | Some w -> w
              | None -> 0
          in
          if !col + !chars_col + w > max_cols then
            idx := String.length text
          else (
            byte_end := !byte_end + len;
            chars_col := !chars_col + w;
            idx := !idx + len)
        done;
        if !byte_end = 0 then (
          if !current <> [] then flush ();
          let len, cp = decode_codepoint text 0 in
          let grapheme = String.sub text 0 len in
          current :=
            { text = replace_tabs grapheme;
              span_style = span.span_style }
            :: !current;
          col :=
            (if cp = 0x09 then tab_width
             else max 1 (display_width grapheme));
          remaining :=
            String.sub text len (String.length text - len))
        else (
          let chunk = String.sub text 0 !byte_end in
          current :=
            { text = replace_tabs chunk;
              span_style = span.span_style }
            :: !current;
          col := !col + !chars_col;
          remaining :=
            String.sub text !byte_end
              (String.length text - !byte_end);
          if !col >= max_cols then (
            flush ();
            col := 0))
      done)
    spans;
  if !current <> [] || !result = [] then flush ();
  List.rev !result

let render_wrapped_diff_line line_number kind text width
    line_number_width_value syntax_spans style =
  let gutter_width = max 1 line_number_width_value in
  let sign, sign_style, content_style =
    match kind with
    | Insert ->
        ( "+",
          style_sign_add style.theme style.color_level
            style.diff_backgrounds,
          style_add style.theme style.color_level
            style.diff_backgrounds )
    | Delete ->
        ( "-",
          style_sign_del style.theme style.color_level
            style.diff_backgrounds,
          style_del style.theme style.color_level
            style.diff_backgrounds )
    | Context -> (" ", style_context (), style_context ())
  in
  let line_style = style_line_bg_for kind style.diff_backgrounds in
  let styled =
    match syntax_spans with
    | Some spans ->
        List.map
          (fun (s : Highlight.span) ->
            { text = s.Highlight.text;
              span_style =
                { fg =
                    !readable_color_on s.Highlight.span_style.fg
                      line_style.bg;
                  bg = line_style.bg;
                  bold = s.Highlight.span_style.bold;
                  dim = false } })
          spans
    | None ->
        [ { text;
            span_style =
              { content_style with
                fg =
                  !readable_color_on content_style.fg line_style.bg }
          } ]
  in
  let gutter_style =
    let gutter =
      style_gutter_for kind style.theme style.color_level
    in
    if line_style.bg = None then { gutter with bg = None }
    else gutter
  in
  let continuation =
    [ span (String.make gutter_width ' ' ^ "  ") gutter_style ]
  in
  let available = max 1 (width - gutter_width - 2) in
  let chunks = wrap_styled_spans styled available in
  List.mapi
    (fun index chunk ->
      let prefix =
        if index = 0 then
          let number = string_of_int line_number in
          let padding =
            String.make
              (max 0 (gutter_width - String.length number))
              ' '
          in
          [ span (padding ^ number ^ " ") gutter_style ]
        else continuation
      in
      prefix
      @ (if index = 0 then [ span sign sign_style ] else [])
      @ chunk)
    chunks

let push_wrapped_diff_line_with_style_context line_number kind text
    width line_number_width_value style_context_value =
  render_wrapped_diff_line line_number kind text width
    line_number_width_value None style_context_value

let push_wrapped_diff_line_with_syntax_and_style_context line_number
    kind text width line_number_width_value syntax_spans
    style_context_value =
  render_wrapped_diff_line line_number kind text width
    line_number_width_value (Some syntax_spans) style_context_value

(* -- Change rendering -- *)

let trim_end_newline text =
  let len = String.length text in
  if len > 0 && text.[len - 1] = '\n' then
    String.sub text 0 (len - 1)
  else text

let render_change_with_preview change out width lang preview_lines =
  let style = current_diff_render_style_context () in
  let at_limit () =
    match preview_lines with
    | Some limit -> List.length !out >= limit
    | None -> false
  in
  match change.kind with
  | Add | Delete_change ->
      let content = change.diff in
      let kind =
        if change.kind = Add then Insert else Delete
      in
      let lines = split_lines content in
      let line_count = List.length lines in
      let syntax_lines =
        match lang with
        | Some language ->
            Highlight.highlight_code_prefix content language
              (match preview_lines with
               | Some limit -> limit
               | None -> line_count)
        | None -> None
      in
      let width_of_number = line_number_width line_count in
      List.iteri
        (fun i raw ->
          if not (at_limit ()) then
            let syn =
              match syntax_lines with
              | Some all -> List.nth_opt all i
              | None -> None
            in
            out :=
              !out
              @ render_wrapped_diff_line (i + 1) kind raw width
                  width_of_number syn style)
        lines
  | Update ->
      let unified_diff = diff_body change in
      if patch_parses unified_diff then
        let hunks = parse_patch unified_diff in
        let max_line_number = ref 0 in
        let total_bytes = ref 0 in
        let total_lines = ref 0 in
        List.iter
          (fun hunk ->
            let old_ln = ref hunk.old_start in
            let new_ln = ref hunk.new_start in
            List.iter
              (fun line ->
                let text =
                  match line with
                  | Hunk_insert t | Hunk_delete t | Hunk_context t ->
                      t
                in
                total_bytes := !total_bytes + String.length text;
                incr total_lines;
                match line with
                | Hunk_insert _ ->
                    max_line_number :=
                      max !max_line_number !new_ln;
                    incr new_ln
                | Hunk_delete _ ->
                    max_line_number :=
                      max !max_line_number !old_ln;
                    incr old_ln
                | Hunk_context _ ->
                    max_line_number :=
                      max !max_line_number !new_ln;
                    incr old_ln;
                    incr new_ln)
              hunk.hunk_lines)
          hunks;
        let diff_lang =
          if
            Highlight.exceeds_highlight_limits !total_bytes
              !total_lines
          then None
          else lang
        in
        let width_of_number = line_number_width !max_line_number in
        let is_first_hunk = ref true in
        List.iter
          (fun hunk ->
            if not (at_limit ()) then (
              if not !is_first_hunk then
                let spacer =
                  String.make (max 1 width_of_number) ' ' ^ " "
                in
                out :=
                  !out
                  @ [ [ span spacer
                          (style_gutter_for Context style.theme
                             style.color_level);
                        span "\xe2\x8b\xae"
                          { style_default with dim = true } ] ];
              is_first_hunk := false;
              let hunk_syntax_lines =
                match diff_lang with
                | None -> None
                | Some language ->
                    let hunk_text =
                      String.concat ""
                        (List.map
                           (function
                             | Hunk_insert t | Hunk_delete t
                             | Hunk_context t -> t)
                           hunk.hunk_lines)
                    in
                    if
                      List.length (split_lines hunk_text)
                      <> List.length hunk.hunk_lines
                    then None
                    else
                      let max_lines =
                        match preview_lines with
                        | None -> List.length hunk.hunk_lines
                        | Some limit ->
                            let budget =
                              max 0 (limit - List.length !out)
                            in
                            let non_context =
                              List.filteri
                                (fun _ line ->
                                  match line with
                                  | Hunk_context _ -> false
                                  | _ -> true)
                                hunk.hunk_lines
                            in
                            let taken =
                              List.filteri
                                (fun idx _ -> idx < budget)
                                non_context
                            in
                            (match List.rev taken with
                             | [] -> 0
                             | last :: _ ->
                                 let rec index_of idx = function
                                   | [] -> 0
                                   | x :: _ when x = last -> idx + 1
                                   | _ :: rest ->
                                       index_of (idx + 1) rest
                                 in
                                 index_of 0 hunk.hunk_lines)
                      in
                      Highlight.highlight_code_prefix hunk_text
                        language max_lines
              in
              let old_ln = ref hunk.old_start in
              let new_ln = ref hunk.new_start in
              List.iteri
                (fun line_idx line ->
                  if not (at_limit ()) then
                    let syntax_spans =
                      match hunk_syntax_lines with
                      | Some all -> List.nth_opt all line_idx
                      | None -> None
                    in
                    match line with
                    | Hunk_insert text ->
                        out :=
                          !out
                          @ render_wrapped_diff_line !new_ln Insert
                              (trim_end_newline text) width
                              width_of_number syntax_spans style;
                        incr new_ln
                    | Hunk_delete text ->
                        out :=
                          !out
                          @ render_wrapped_diff_line !old_ln Delete
                              (trim_end_newline text) width
                              width_of_number syntax_spans style;
                        incr old_ln
                    | Hunk_context text ->
                        if preview_lines <> None then (
                          incr old_ln;
                          incr new_ln)
                        else (
                          out :=
                            !out
                            @ render_wrapped_diff_line !new_ln
                                Context (trim_end_newline text)
                                width width_of_number syntax_spans
                                style;
                          incr old_ln;
                          incr new_ln))
                hunk.hunk_lines))
          hunks

let render_change change out width lang =
  render_change_with_preview change out width lang None

let render_changes_block rows wrap_cols cwd preview_lines =
  let out = ref [] in
  let total_added =
    List.fold_left (fun acc r -> acc + r.row_added) 0 rows
  in
  let total_removed =
    List.fold_left (fun acc r -> acc + r.row_removed) 0 rows
  in
  let file_count = List.length rows in
  let noun = if file_count = 1 then "file" else "files" in
  let header =
    [ span "\xe2\x80\xa2 " { style_default with dim = true } ]
    @
    match rows with
    | [ row ] ->
        let verb =
          match row.row_change.kind with
          | Add -> "Added"
          | Delete_change -> "Deleted"
          | Update -> "Edited"
        in
        [ span verb { style_default with bold = true };
          span_plain " ";
          span_plain (row.row_change.display_label (Some cwd));
          span_plain " " ]
        @ render_line_count_summary row.row_added row.row_removed
    | _ ->
        [ span "Edited" { style_default with bold = true };
          span_plain
            (Printf.sprintf " %d %s " file_count noun) ]
        @ render_line_count_summary total_added total_removed
  in
  out := [ header ];
  List.iteri
    (fun idx row ->
      if idx > 0 then out := !out @ [ [] ];
      if file_count <> 1 then
        out :=
          !out
          @ [ [ span "  \xe2\x94\x94 "
                  { style_default with dim = true };
                span_plain
                  (row.row_change.display_label (Some cwd));
                span_plain " " ]
              @ render_line_count_summary row.row_added
                  row.row_removed ];
      let lang_path =
        match row.row_change.move_path with
        | Some path -> path
        | None -> row.row_change.path
      in
      let lang = detect_lang_for_path lang_path in
      let lines = ref [] in
      let prefix = "    " in
      let content_width = max 0 (wrap_cols - String.length prefix) in
      render_change_with_preview row.row_change lines content_width
        lang preview_lines;
      let lines =
        match preview_lines with
        | Some limit ->
            List.filteri (fun i _ -> i < limit) !lines
        | None -> !lines
      in
      out :=
        !out
        @ List.map
            (fun line -> span_plain prefix :: line)
            lines)
    rows;
  !out

let create_diff_summary_with_links changes cwd wrap_cols =
  render_changes_block (collect_rows changes) wrap_cols cwd None

let create_diff_preview_with_links changes cwd wrap_cols preview_lines =
  render_changes_block (collect_rows changes) wrap_cols cwd
    (Some preview_lines)

let create_diff_summary changes cwd wrap_cols =
  create_diff_summary_with_links changes cwd wrap_cols

type diff_summary = {
  summary_changes : file_update_change list;
  summary_cwd : string option;
}

let diff_summary_new changes cwd =
  { summary_changes = changes; summary_cwd = cwd }

let diff_summary_lines summary =
  let rows = ref [] in
  List.iteri
    (fun i change ->
      if i > 0 then rows := !rows @ [ [] ];
      let added, removed = line_counts change in
      rows :=
        !rows
        @ [ [ span_plain
                (change.display_label summary.summary_cwd);
              span_plain " " ]
            @ render_line_count_summary added removed;
            [] ];
      let lines = ref [] in
      render_change change lines 0 None;
      rows :=
        !rows
        @ List.map (fun line -> span_plain "  " :: line) !lines)
    summary.summary_changes;
  !rows
