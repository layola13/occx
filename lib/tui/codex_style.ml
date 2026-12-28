(* Semantic styles, colors, span/line model.
   Upstream: codex-rs/tui/src/style.rs (StatusTone,
   status_style, accent, CHATGPT_BLUE_100/200, UI_ACCENT,
   TABLE_SEPARATOR_FG_ALPHA, SHORTCUT_HUD_TINT,
   history_prompt_style fallback grays), color.rs
   (is_light/blend/perceptual_distance CIE76 verbatim),
   ui_consts.rs (LIVE_PREFIX_COLS=2), terminal_palette.rs
   (StdoutColorLevel), render/mod.rs + ratatui Style/Span/Line
   shapes reduced to plain records.
   ococ reuse: lib/tui_theme.ml + lib/tui_themes.ml own the
   opencode theme tables (opencode names/semantics, so per
   lion criterion not carried); lib/tui_notty.ml is the
   wiring-time painter. This module is new because codex
   accent/status semantics differ; ANSI SGR emission here is
   the generic engine part mini/tui_notty also implement. *)

type rgb = int * int * int

type color =
  | Reset
  | Black | Red | Green | Yellow | Blue | Magenta | Cyan | Gray
  | Dark_gray | Light_red | Light_green | Light_yellow
  | Light_blue | Light_magenta | Light_cyan | White
  | Indexed of int
  | Rgb of rgb

type modifier = Bold | Dim | Italic | Underlined | Reversed | Crossed_out

type style = {
  fg : color option;
  bg : color option;
  modifiers : modifier list;
}

let default_style = { fg = None; bg = None; modifiers = [] }
let fg c s = { s with fg = Some c }
let bg c s = { s with bg = Some c }
let add m s =
  if List.mem m s.modifiers then s else { s with modifiers = m :: s.modifiers }
let bold s = add Bold s
let dim s = add Dim s
let italic s = add Italic s

type span = {
  text : string;
  style : style;
  link : string option; (* OSC 8 hyperlink target *)
}
type line = span list

let span ?(style = default_style) ?link text =
  { text; style; link }
let plain_line text = [ span text ]
let line_text l = String.concat "" (List.map (fun s -> s.text) l)
let lines_text ls = List.map line_text ls

(* ui_consts.rs *)
let live_prefix_cols = 2
let footer_indent_cols = live_prefix_cols

(* style.rs constants verbatim *)
let light_bg_accent_rgb : rgb = (28, 100, 200)
let chatgpt_blue_100 : rgb = (164, 205, 251) (* #A4CDFB *)
let chatgpt_blue_200 : rgb = (99, 168, 248) (* #63A8F8 *)
let ui_accent : rgb = chatgpt_blue_200
let table_separator_fg_alpha = 0.20
let shortcut_hud_tint = 0.052

(* color.rs, transcribed formula-for-formula. *)
let is_light ((r, g, b) : rgb) =
  let y = 0.299 *. float_of_int r +. 0.587 *. float_of_int g
          +. 0.114 *. float_of_int b in
  y > 128.0

let blend ((fr, fg_, fb) : rgb) ((br, bg_, bb) : rgb) alpha : rgb =
  let mix f b =
    int_of_float (float_of_int f *. alpha +. float_of_int b *. (1.0 -. alpha))
  in
  (mix fr br, mix fg_ bg_, mix fb bb)

let perceptual_distance (a : rgb) (b : rgb) =
  let srgb_to_linear c =
    let c = float_of_int c /. 255.0 in
    if c <= 0.04045 then c /. 12.92
    else ((c +. 0.055) /. 1.055) ** 2.4
  in
  let rgb_to_xyz (r, g, b) =
    let r = srgb_to_linear r and g = srgb_to_linear g and b = srgb_to_linear b in
    ( r *. 0.4124 +. g *. 0.3576 +. b *. 0.1805,
      r *. 0.2126 +. g *. 0.7152 +. b *. 0.0722,
      r *. 0.0193 +. g *. 0.1192 +. b *. 0.9505 )
  in
  let xyz_to_lab (x, y, z) =
    let xr = x /. 0.95047 and yr = y /. 1.0 and zr = z /. 1.08883 in
    let f t =
      if t > 0.008856 then t ** (1.0 /. 3.0)
      else 7.787 *. t +. 16.0 /. 116.0
    in
    let fx = f xr and fy = f yr and fz = f zr in
    (116.0 *. fy -. 16.0, 500.0 *. (fx -. fy), 200.0 *. (fy -. fz))
  in
  let l1, a1, b1 = xyz_to_lab (rgb_to_xyz a) in
  let l2, a2, b2 = xyz_to_lab (rgb_to_xyz b) in
  let dl = l1 -. l2 and da = a1 -. a2 and db = b1 -. b2 in
  sqrt (dl *. dl +. da *. da +. db *. db)

(* terminal_palette.rs StdoutColorLevel *)
type color_level = Ansi16 | Ansi256 | True_color | Unknown_level

(* style.rs status_style_for: Unknown -> Reset; Success Green;
   Failure Red; Attention Yellow only on known dark bg, else
   Reset. Always bold. *)
type status_tone = Success | Attention | Failure

let status_style_for tone ~terminal_bg ~color_level =
  let light = match terminal_bg with Some c -> is_light c | None -> false in
  let color =
    match (tone, color_level) with
    | _, Unknown_level -> Reset
    | Success, _ -> Green
    | Failure, _ -> Red
    | Attention, _ when light || terminal_bg = None -> Reset
    | Attention, _ -> Yellow
  in
  default_style |> fg color |> bold

(* style.rs history_prompt_fallback grays (8.4:1, xterm palette) *)
let history_prompt_fallback = function
  | True_color ->
      default_style |> fg (Rgb (238, 238, 238)) |> bg (Rgb (68, 68, 68))
  | Ansi256 -> default_style |> fg (Indexed 255) |> bg (Indexed 238)
  | Ansi16 | Unknown_level -> default_style

(* style.rs task_marker symbols/colors *)
let task_marker ~unread =
  if unread then ("\xe2\x97\x8f", (0x3b, 0x82, 0xf6), Blue) (* ● *)
  else ("\xe2\x97\x8b", (128, 128, 128), Dark_gray) (* ○ *)

(* Accent: light bg uses LIGHT_BG_ACCENT_RGB, dark UI_ACCENT;
   unknown bg falls back to terminal default (Reset) upstream
   accent_color_for — reduced here to the RGB choice. *)
let accent_rgb ~terminal_bg =
  match terminal_bg with
  | Some c when is_light c -> Some light_bg_accent_rgb
  | Some _ -> Some ui_accent
  | None -> None

let accent_style ~terminal_bg =
  match accent_rgb ~terminal_bg with
  | Some c -> default_style |> fg (Rgb c) |> bold
  | None -> default_style |> bold

(* --- ANSI SGR emission (engine; ococ tui_notty/mini do the
   same at wiring time, kept pure here for goldens) --- *)
let sgr_params s =
  let mods =
    List.map
      (function
        | Bold -> "1" | Dim -> "2" | Italic -> "3"
        | Underlined -> "4" | Reversed -> "7" | Crossed_out -> "9")
      s.modifiers
  in
  let fg_params = function
    | Reset -> [ "39" ] | Black -> [ "30" ] | Red -> [ "31" ]
    | Green -> [ "32" ] | Yellow -> [ "33" ] | Blue -> [ "34" ]
    | Magenta -> [ "35" ] | Cyan -> [ "36" ] | Gray -> [ "37" ]
    | Dark_gray -> [ "90" ] | Light_red -> [ "91" ]
    | Light_green -> [ "92" ] | Light_yellow -> [ "93" ]
    | Light_blue -> [ "94" ] | Light_magenta -> [ "95" ]
    | Light_cyan -> [ "96" ] | White -> [ "97" ]
    | Indexed i -> [ "38"; "5"; string_of_int i ]
    | Rgb (r, g, b) ->
        [ "38"; "2"; string_of_int r; string_of_int g; string_of_int b ]
  in
  let bg_params c =
    match fg_params c with
    | [ "39" ] -> [ "49" ]
    | ("38" :: rest) -> "48" :: rest
    | [ p ] -> [ string_of_int (int_of_string p + 10) ]
    | ps -> ps
  in
  mods
  @ (match s.fg with None -> [] | Some c -> fg_params c)
  @ (match s.bg with None -> [] | Some c -> bg_params c)

let render_span_ansi s =
  let body =
    match sgr_params s.style with
    | [] -> s.text
    | ps ->
        "\x1b[" ^ String.concat ";" ps ^ "m" ^ s.text
        ^ "\x1b[0m"
  in
  match s.link with
  | None -> body
  | Some url -> (
      (* Live wiring (close round C): the pinned
         history/transcript render state owns the OSC 8
         destination policy — a destination carrying
         controls or whitespace is dropped to plain text,
         never emitted to the terminal. *)
      match
        Codex_history_markdown_transcript_render_state
        .safe_destination url
      with
      | None -> body
      | Some url ->
          "\x1b]8;;" ^ url ^ "\x1b\\" ^ body ^ "\x1b]8;;\x1b\\")

let render_line_ansi l = String.concat "" (List.map render_span_ansi l)
let render_lines_ansi ls = List.map render_line_ansi ls

(* Downgrade a color to the terminal's level (terminal_palette
   best_color reduced: truecolor->indexed via 6x6x6 cube,
   ->ansi16 via nearest of the 16 by perceptual distance). *)
let rgb_to_indexed (r, g, b) =
  let q v = if v < 48 then 0 else if v < 115 then 1 else (v - 35) / 40 in
  16 + 36 * q r + 6 * q g + q b

let ansi16_rgb =
  [ (Black, (0, 0, 0)); (Red, (205, 0, 0)); (Green, (0, 205, 0));
    (Yellow, (205, 205, 0)); (Blue, (0, 0, 238));
    (Magenta, (205, 0, 205)); (Cyan, (0, 205, 205));
    (Gray, (229, 229, 229)); (Dark_gray, (127, 127, 127));
    (Light_red, (255, 0, 0)); (Light_green, (0, 255, 0));
    (Light_yellow, (255, 255, 0)); (Light_blue, (92, 92, 255));
    (Light_magenta, (255, 0, 255)); (Light_cyan, (0, 255, 255));
    (White, (255, 255, 255)) ]

let rec downgrade level = function
  | Rgb c -> (
      match level with
      | True_color | Unknown_level -> Rgb c
      | Ansi256 -> Indexed (rgb_to_indexed c)
      | Ansi16 ->
          fst
            (List.fold_left
               (fun ((_, bd) as best) (name, rgb) ->
                 let d = perceptual_distance c rgb in
                 if d < bd then (name, d) else best)
               (Reset, infinity) ansi16_rgb))
  | Indexed i -> (
      match level with
      | Ansi16 when i >= 16 ->
          (* cube index back to rgb, then nearest ansi16 *)
          let i = i - 16 in
          let conv v = if v = 0 then 0 else 55 + 40 * v in
          downgrade level
            (Rgb (conv (i / 36), conv (i / 6 mod 6), conv (i mod 6)))
      | _ -> Indexed i)
  | c -> c
