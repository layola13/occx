(* Effort ignition animation + paint styles.
   Upstream: bottom_pane/effort_ignition.rs (14 residual
   declarations) and effort_ignition_styles.rs (13) non-test
   bodies at 52baeae.  Buffer painting is a tint/glyph plan;
   hues, durations, band tables, crest/ease/envelope math and
   alpha clamps follow upstream.
   ococ overlap: mini paint shape registered only. *)

let prompt_accent_alpha = 0.86
let charge_ms = 150
let ignition_frame_tick_ms = 33

type color_level = Level_truecolor | Level_ansi256 | Level_ansi16
                 | Level_unknown

let effort_animation_enabled animations_enabled color_level =
  animations_enabled
  && (color_level = Level_truecolor || color_level = Level_ansi256)

type effort_tier = Tier_max | Tier_ultra
type ignition_style = Style_wave | Style_ribbon | Style_pulse

let ignition_style_all = [ Style_wave; Style_ribbon; Style_pulse ]

(* random without repeating previous (host rng index). *)
let random_style previous ~next_index =
  let rec go () =
    let style = List.nth ignition_style_all (next_index () mod 3) in
    if Some style = previous then go () else style
  in
  go ()

let total_duration_ms style tier =
  let max_ms, ultra_ms =
    match style with
    | Style_wave -> (1000, 1300)
    | Style_ribbon -> (1300, 1600)
    | Style_pulse -> (900, 1250)
  in
  match tier with Tier_max -> max_ms | Tier_ultra -> ultra_ms

let from_effort = function
  | Some "max" -> Some Tier_max
  | Some "ultra" -> Some Tier_ultra
  | _ -> None

let prompt_glyph = function
  | Tier_max -> "\xe2\x80\xba" (* › *)
  | Tier_ultra -> "\xc2\xbb" (* » *)

type rgb = int * int * int

let hues tier on_light_bg : rgb list =
  match (tier, on_light_bg) with
  | Tier_max, false -> [ (255, 178, 66); (255, 214, 120); (255, 120, 60) ]
  | Tier_max, true -> [ (176, 98, 0); (150, 110, 0); (200, 70, 20) ]
  | Tier_ultra, false ->
      [ (186, 130, 255); (255, 120, 220); (120, 170, 255) ]
  | Tier_ultra, true -> [ (124, 58, 217); (190, 40, 150); (30, 100, 220) ]

let accent_rgb tier on_light_bg = List.hd (hues tier on_light_bg)

let accent_fallback = function
  | Tier_max -> "yellow"
  | Tier_ultra -> "magenta"

let clamp lo hi v = max lo (min hi v)

let blend (r1, g1, b1) (r2, g2, b2) alpha =
  let mix a b = int_of_float (float_of_int a *. alpha
                              +. float_of_int b *. (1.0 -. alpha)) in
  (mix r1 r2, mix g1 g2, mix b1 b2)

let is_light (r, g, b) =
  (* Host luminance threshold shape. *)
  (0.2126 *. float_of_int r +. 0.7152 *. float_of_int g
   +. 0.0722 *. float_of_int b)
  > 127.5

(* accent_color_for *)
let accent_color_for tier charge terminal_fg terminal_bg color_level =
  let on_light_bg =
    match terminal_bg with Some bg -> is_light bg | None -> false
  in
  let accent = accent_rgb tier on_light_bg in
  let target =
    match terminal_fg with
    | Some fg -> blend accent fg (clamp 0.0 1.0 charge *. prompt_accent_alpha)
    | None -> accent
  in
  match color_level with
  | Level_truecolor | Level_ansi256 -> Some (`Rgb target)
  | Level_ansi16 -> Some (`Named (accent_fallback tier))
  | Level_unknown -> None

(* prompt_for: bold glyph span. *)
let prompt_for tier charge terminal_fg terminal_bg color_level =
  ( prompt_glyph tier, true,
    accent_color_for tier charge terminal_fg terminal_bg color_level )

let prompt tier charge ~terminal_fg ~terminal_bg ~color_level =
  prompt_for tier charge terminal_fg terminal_bg color_level

(* EffortIgnition *)
type effort_ignition = {
  tier : effort_tier;
  style : ignition_style;
  started_at_ms : int option;
  cancelled : bool;
}

let ignition_new tier style =
  { tier; style; started_at_ms = None; cancelled = false }

let elapsed_ms ignition now_ms =
  Option.map (fun started -> now_ms - started) ignition.started_at_ms

let is_finished ignition now_ms =
  ignition.cancelled
  || (match elapsed_ms ignition now_ms with
      | Some e -> e >= total_duration_ms ignition.style ignition.tier
      | None -> false)

let charge_alpha ignition now_ms =
  match elapsed_ms ignition now_ms with
  | Some e -> clamp 0.0 1.0 (float_of_int e /. float_of_int charge_ms)
  | None -> 0.0

(* ---- effort_ignition_styles.rs ---- *)

let wave_half_width = 9.0
let pulse_half_width = 4.5
let spark_start_ms = 900
let spark_frame_ms = 100
let spark_glyphs = [ "\xc2\xb7"; "\xe2\x9c\xa6"; "\xe2\x9c\xa7" ]

type band = float * float * float

let bands style tier : band list =
  match (style, tier) with
  | Style_wave, Tier_max -> [ (0.10, 0.75, 1.0) ]
  | Style_wave, Tier_ultra -> [ (0.10, 0.70, 1.0); (0.35, 0.55, 1.0) ]
  | Style_ribbon, Tier_max -> [ (0.35, 0.15, 0.0); (-0.50, 0.60, 1.0) ]
  | Style_ribbon, Tier_ultra ->
      [ (0.35, 0.15, 0.0); (-0.50, 0.60, 1.0); (0.75, 0.35, 2.0) ]
  | Style_pulse, Tier_max -> [ (0.10, 0.60, 1.0) ]
  | Style_pulse, Tier_ultra -> [ (0.10, 0.55, 0.8); (0.45, 0.55, 1.1) ]

type rect = { x : int; y : int; width : int; height : int }

(* Canvas paint plan *)
type canvas = {
  area : rect;
  protected : rect;
  band_rgb : rgb;
  color_level : color_level;
  cell_symbol : int -> int -> string;
}

type paint_op =
  | Tint of int * int * rgb * float
  | Glyph of int * int * string * rgb * float

let tint canvas x y hue alpha =
  if alpha < 0.02 || x >= canvas.area.width || y >= canvas.area.height
  then []
  else
    [ Tint
        ( canvas.area.x + x, canvas.area.y + y,
          blend hue canvas.band_rgb (clamp 0.0 0.6 alpha), alpha ) ]

let tint_column canvas x hue alpha =
  List.concat_map (fun y -> tint canvas x y hue alpha)
    (List.init canvas.area.height (fun y -> y))

let glyph canvas x y glyph hue strength =
  if x >= canvas.area.width || y >= canvas.area.height then []
  else begin
    let ax = canvas.area.x + x and ay = canvas.area.y + y in
    let in_protected =
      ax >= canvas.protected.x
      && ax < canvas.protected.x + canvas.protected.width
      && ay >= canvas.protected.y
      && ay < canvas.protected.y + canvas.protected.height
    in
    if in_protected || canvas.cell_symbol ax ay <> " " then []
    else
      [ Glyph
          ( ax, ay, glyph,
            blend hue canvas.band_rgb (clamp 0.25 1.0 strength),
            strength ) ]
  end

let crest distance =
  if distance >= 1.0 then 0.0
  else 0.5 *. (1.0 +. cos (Float.pi *. distance))

let ease_in_out progress =
  let progress = clamp 0.0 1.0 progress in
  if progress < 0.5 then 4.0 *. progress *. progress *. progress
  else begin
    let inverse = -2.0 *. progress +. 2.0 in
    1.0 -. inverse *. inverse *. inverse /. 2.0
  end

let envelope elapsed total fade_in fade_out =
  if elapsed <= 0.0 || elapsed >= total then 0.0
  else
    clamp 0.0 1.0
      (min (elapsed /. max fade_in Float.epsilon)
         ((total -. elapsed) /. max fade_out Float.epsilon))

let band_sample style (first, second, third) elapsed column width =
  let column = float_of_int column and width = float_of_int width in
  match style with
  | Style_wave ->
      let progress = (elapsed -. first) /. second in
      if progress < 0.0 || progress > 1.0 then (0, 0.0)
      else begin
        let center =
          ease_in_out progress *. (width +. 2.0 *. wave_half_width)
          -. wave_half_width
        in
        (0, crest (abs_float (column -. center) /. wave_half_width))
      end
  | Style_ribbon ->
      let center =
        (0.5 +. 0.38 *. sin (2.0 *. Float.pi *. (first *. elapsed +. second)))
        *. width
      in
      let half_width = max (width *. 0.22) 4.0 in
      ( int_of_float third,
        crest (abs_float (column -. center) /. half_width) )
  | Style_pulse ->
      let progress = (elapsed -. first) /. second in
      if progress < 0.0 || progress > 1.0 then (0, 0.0)
      else begin
        let inverse = 1.0 -. progress in
        let radius =
          (1.0 -. inverse *. inverse *. inverse)
          *. (width /. 2.0 +. 2.0 *. pulse_half_width)
        in
        let distance = abs_float (column -. width /. 2.0) in
        ( 0,
          crest (abs_float (distance -. radius) /. pulse_half_width)
          *. third *. (1.0 -. 0.6 *. progress) )
      end

let spark_frame elapsed_ms start_ms =
  if elapsed_ms < start_ms then None
  else
    List.nth_opt spark_glyphs ((elapsed_ms - start_ms) / spark_frame_ms)

let paint_bands tier style elapsed_ms hues canvas =
  let elapsed = float_of_int elapsed_ms /. 1000.0 in
  let total = float_of_int (total_duration_ms style tier) /. 1000.0 in
  let fade =
    if style = Style_ribbon then envelope elapsed total 0.25 0.40 else 1.0
  in
  List.concat_map
    (fun column ->
      let weights = Array.make 3 0.0 in
      List.iter
        (fun band ->
          let hue, strength =
            band_sample style band elapsed column canvas.area.width
          in
          weights.(hue) <-
            if style = Style_ribbon then weights.(hue) +. strength
            else max weights.(hue) strength)
        (bands style tier);
      let weight = weights.(0) +. weights.(1) +. weights.(2) in
      if weight <= 0.01 then []
      else begin
        let rgb_sum =
          List.fold_left2
            (fun (r, g, b) w (hr, hg, hb) ->
              ( r +. w *. float_of_int hr,
                g +. w *. float_of_int hg,
                b +. w *. float_of_int hb ))
            (0.0, 0.0, 0.0)
            [ weights.(0); weights.(1); weights.(2) ] hues
        in
        let hue =
          let r, g, b = rgb_sum in
          ( int_of_float (r /. weight), int_of_float (g /. weight),
            int_of_float (b /. weight) )
        in
        let alpha =
          if style = Style_ribbon then min (weight *. 0.40) 0.50 *. fade
          else weight *. 0.55
        in
        tint_column canvas column hue alpha
      end)
    (List.init canvas.area.width (fun c -> c))

let paint_style tier style elapsed_ms hues canvas =
  let ops = paint_bands tier style elapsed_ms hues canvas in
  if style = Style_wave && tier = Tier_ultra then
    match spark_frame elapsed_ms spark_start_ms with
    | Some glyph_text ->
        ops
        @ glyph canvas (max 0 (canvas.area.width - 2)) 0 glyph_text
            (List.hd hues) 1.0
    | None -> ops
  else ops

(* EffortIgnition::render *)
let ignition_render ignition area protected ~now_ms ~color_level
    ~terminal_bg ~band_rgb ~cell_symbol =
  if area.width = 0 || area.height = 0 then (ignition, false, [])
  else if not (effort_animation_enabled true color_level) then
    ({ ignition with cancelled = true }, false, [])
  else
    match terminal_bg with
    | None -> ({ ignition with cancelled = true }, false, [])
    | Some term_bg ->
        let ignition, elapsed =
          match ignition.started_at_ms with
          | Some started -> (ignition, now_ms - started)
          | None -> ({ ignition with started_at_ms = Some now_ms }, 0)
        in
        let canvas =
          { area; protected; band_rgb; color_level; cell_symbol }
        in
        let ops =
          paint_style ignition.tier ignition.style elapsed
            (hues ignition.tier (is_light term_bg)) canvas
        in
        (ignition, true, ops)
