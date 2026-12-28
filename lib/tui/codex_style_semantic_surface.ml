(* Shared TUI colors and semantic styles, including the
   picker and transcript accent.  Informative accents meet
   minimum contrast on known backgrounds and supported
   palettes.
   Upstream: codex-rs/tui/src/style.rs at 52baeae, body
   (27 residual declarations; inline tests stay
   registered), plus style/contrast.rs foreground/
   selection_style dependency bodies.  Terminal palette
   facts are an explicit environment record.
   ococ overlap: lib/tui_theme.ml theme tables (opencode
   semantics, not carried); accent/status rules are codex. *)

open Codex_style

type palette_env = {
  default_bg : rgb option;
  default_fg : rgb option;
  level : color_level;
  stdout_level : color_level;
  (* render::highlight codex.accent foreground, if themed *)
  themed_accent : color option;
}

let min_text_contrast = 4.5

let xterm_color index =
  if index < 16 then (0, 0, 0)
  else if index < 232 then
    let i = index - 16 in
    let conv v = if v = 0 then 0 else 55 + 40 * v in
    (conv (i / 36), conv (i / 6 mod 6), conv (i mod 6))
  else
    let v = 8 + 10 * (index - 232) in
    (v, v, v)

let best_color_for_level rgb level =
  match level with
  | True_color -> Rgb rgb
  | Ansi256 -> Indexed (rgb_to_indexed rgb)
  | Ansi16 | Unknown_level -> Reset

let best_color env rgb = best_color_for_level rgb env.level
let rgb_color rgb = Rgb rgb
let indexed_color index = Indexed index

let luminance (r, g, b) =
  let channel v =
    let value = float_of_int v /. 255.0 in
    if value <= 0.04045 then value /. 12.92
    else ((value +. 0.055) /. 1.055) ** 2.4
  in
  0.2126 *. channel r +. 0.7152 *. channel g
  +. 0.0722 *. channel b

let ratio a b =
  let a = luminance a and b = luminance b in
  (max a b +. 0.05) /. (min a b +. 0.05)

(* contrast::foreground (Readable, no prose) *)
let contrast_foreground preferred background level =
  match (background, level) with
  | None, _ -> best_color_for_level preferred level
  | Some background, True_color ->
      if ratio preferred background >= min_text_contrast then
        rgb_color preferred
      else
        let black = (0, 0, 0) and white = (255, 255, 255) in
        let endpoint =
          if ratio black background >= ratio white background then
            black
          else white
        in
        (* Bounded search preserves as much of the requested
           hue as the surface allows. *)
        let rec search step =
          if step > 255 then rgb_color endpoint
          else
            let candidate =
              blend endpoint preferred (float_of_int step /. 255.0)
            in
            if ratio candidate background >= min_text_contrast then
              rgb_color candidate
            else search (step + 1)
        in
        search 1
  | Some background, Ansi256 ->
      let best = ref None in
      for index = 16 to 255 do
        let color = xterm_color index in
        if ratio color background >= min_text_contrast then
          let distance = perceptual_distance color preferred in
          match !best with
          | Some (_, best_distance) when best_distance <= distance ->
              ()
          | _ -> best := Some (index, distance)
      done;
      (match !best with
       | Some (index, _) -> indexed_color index
       | None -> Reset)
  | Some _, (Ansi16 | Unknown_level) -> Reset

let explicit_rgb = function
  | Rgb rgb -> Some rgb
  | Indexed index when index >= 16 -> Some (xterm_color index)
  | _ -> None

let background_rgb env = function
  | None | Some Reset -> env.default_bg
  | Some color -> explicit_rgb color

(* Keep theme-derived text readable on its painted surface,
   preserving terminal-owned ANSI colors. *)
let readable_color_on env preferred background =
  let preferred_rgb =
    match preferred with
    | Rgb rgb -> Some rgb
    | Indexed index when index >= 16 -> Some (xterm_color index)
    | Reset -> env.default_fg
    | _ -> None
  in
  match (preferred, preferred_rgb) with
  | (Rgb _ | Indexed _ | Reset), Some rgb ->
      contrast_foreground rgb (background_rgb env background)
        env.level
  | (Rgb _ | Indexed _ | Reset), None -> Reset
  | _ -> preferred

let shade_rgb surface terminal_bg =
  let top, alpha =
    if is_light terminal_bg then ((0, 0, 0), 0.04)
    else ((255, 255, 255), 0.12)
  in
  blend top surface alpha

let user_message_bg_rgb terminal_bg =
  shade_rgb terminal_bg terminal_bg

let user_message_bg env terminal_bg =
  best_color env (user_message_bg_rgb terminal_bg)

let proposed_plan_bg env terminal_bg =
  user_message_bg env terminal_bg

let user_message_style_for env terminal_bg =
  match terminal_bg with
  | Some bg_rgb -> bg (user_message_bg env bg_rgb) default_style
  | None -> default_style

let user_message_style env =
  user_message_style_for env env.default_bg

(* Pair known text with its fill even when the terminal
   silently changes its defaults. *)
let painted_prompt_style env background =
  let style = bg background default_style in
  if background <> Reset then
    match env.default_fg with
    | Some foreground ->
        fg
          (readable_color_on env (rgb_color foreground)
             (Some background))
          style
    | None -> style
  else style

let draft_prompt_style env =
  let style = user_message_style env in
  match style.bg with
  | Some background -> painted_prompt_style env background
  | None -> style

(* Blend the floating HUD slightly away from the terminal
   background in either theme. *)
let shortcut_hud_style env =
  match env.default_bg with
  | None -> default_style
  | Some bg_rgb ->
      let shade = if is_light bg_rgb then 0 else 255 in
      bg
        (best_color env
           (blend (shade, shade, shade) bg_rgb shortcut_hud_tint))
        default_style

(* Submitted prompts use a lighter fill than the editable
   composer in either theme. *)
let history_prompt_style env =
  match env.default_bg with
  | None -> history_prompt_fallback env.level
  | Some background ->
      let foreground, alpha =
        if is_light background then ((0, 0, 0), 0.02)
        else ((255, 255, 255), 0.16)
      in
      painted_prompt_style env
        (best_color env (blend foreground background alpha))

let proposed_plan_style_for env terminal_bg =
  match terminal_bg with
  | Some bg_rgb -> bg (proposed_plan_bg env bg_rgb) default_style
  | None -> default_style

let proposed_plan_style env =
  proposed_plan_style_for env env.default_bg

let table_separator_style_for env terminal_fg terminal_bg level =
  match (terminal_fg, terminal_bg) with
  | Some fg_rgb, Some bg_rgb ->
      let separator_rgb =
        blend fg_rgb bg_rgb table_separator_fg_alpha
      in
      (match level with
       | True_color -> fg (rgb_color separator_rgb) default_style
       | Ansi256 -> fg (best_color env separator_rgb) default_style
       | Ansi16 | Unknown_level -> dim default_style)
  | _ -> dim default_style

(* Low-contrast rule style for markdown table separators. *)
let table_separator_style env =
  table_separator_style_for env env.default_fg env.default_bg
    env.stdout_level

let accent_color_for env terminal_bg =
  let preferred =
    match terminal_bg with
    | Some bg_rgb when is_light bg_rgb -> light_bg_accent_rgb
    | _ -> ui_accent
  in
  contrast_foreground preferred terminal_bg env.level

let accent_style_for env terminal_bg =
  bold (fg (accent_color_for env terminal_bg) default_style)

(* Shared accent style for active or selected TUI controls. *)
let accent_style env =
  if
    (env.level = True_color || env.level = Ansi256)
    && env.themed_accent <> None
  then
    let color =
      match env.themed_accent with
      | Some (Rgb rgb) -> best_color env rgb
      | Some color -> color
      | None -> Reset
    in
    bold (fg color default_style)
  else accent_style_for env env.default_bg

(* Foreground accent without bold or dim modifiers. *)
let accent_color env = accent_color_for env env.default_bg

(* Resolve emphasis against the fill actually painted
   behind it. *)
let accent_color_on env background =
  accent_color_for env (background_rgb env background)

(* Use the terminal foreground when the control is already
   close to the hover accent. *)
let hover_foreground env foreground background =
  let accent = accent_color_on env (Some background) in
  if accent = Reset then None
  else
    let near_accent =
      match (explicit_rgb foreground, explicit_rgb accent) with
      | Some fg_rgb, Some accent_rgb ->
          perceptual_distance fg_rgb accent_rgb < 20.0
      | _ -> false
    in
    Some
      (if foreground = accent || near_accent then
         readable_color_on env Reset (Some background)
       else accent)

(* Secondary text uses a measured foreground instead of
   terminal-dependent dimming. *)
let secondary_text_style env =
  let preferred =
    match (env.default_fg, env.default_bg) with
    | Some fg_rgb, Some bg_rgb ->
        rgb_color (blend fg_rgb bg_rgb 0.6)
    | _ -> Reset
  in
  let style =
    fg (readable_color_on env preferred None) default_style
  in
  { style with
    modifiers =
      List.filter
        (fun m -> m <> Dim && m <> Bold)
        style.modifiers }

(* Bring a focusable surface closer to the terminal
   background while keeping its text readable. *)
let quiet_workspace_style env =
  let base =
    { default_style with
      modifiers =
        List.filter
          (fun m -> m <> Bold && m <> Reversed && m <> Underlined)
          default_style.modifiers }
  in
  match env.default_bg with
  | None -> dim (bg Reset (fg Reset base))
  | Some bg_rgb ->
      let fill =
        best_color env
          (blend (user_message_bg_rgb bg_rgb) bg_rgb 0.40)
      in
      let foreground =
        match env.default_fg with
        | Some fg_rgb -> best_color env (blend fg_rgb bg_rgb 0.66)
        | None -> Reset
      in
      fg (readable_color_on env foreground (Some fill))
        (bg fill base)

(* contrast::selection_style *)
let selection_style env =
  let fallback =
    add Reversed (bold (bg Reset (fg Reset default_style)))
  in
  match env.default_bg with
  | None -> fallback
  | Some background ->
      let preferred, alternate =
        if is_light background then (chatgpt_blue_100, chatgpt_blue_200)
        else (chatgpt_blue_200, chatgpt_blue_100)
      in
      let fill = best_color_for_level preferred env.level in
      (match explicit_rgb fill with
       | None -> fallback
       | Some fill_rgb ->
           (* A subtle fill must not disappear into a
              similarly blue canvas. *)
           let fill, fill_rgb =
             if ratio fill_rgb background < 1.25 then
               let alternate_fill =
                 best_color_for_level alternate env.level
               in
               let alternate_rgb =
                 match explicit_rgb alternate_fill with
                 | Some rgb -> rgb
                 | None -> alternate
               in
               if ratio alternate_rgb background
                  > ratio fill_rgb background
               then (alternate_fill, alternate_rgb)
               else (fill, fill_rgb)
             else (fill, fill_rgb)
           in
           let style =
             bold
               (bg fill
                  (fg
                     (contrast_foreground (0, 0, 46)
                        (Some fill_rgb) env.level)
                     default_style))
           in
           { style with
             modifiers =
               List.filter
                 (fun m -> m <> Dim && m <> Reversed)
                 style.modifiers })

(* Strengthen a control's fill using the terminal's surface
   tint and readable foreground. *)
let hover_style env style =
  match (env.default_bg, background_rgb env style.bg) with
  | Some terminal_bg, Some surface ->
      let fill =
        best_color env
          (shade_rgb (shade_rgb surface terminal_bg) terminal_bg)
      in
      if fill = Reset || Some fill = style.bg then
        add Underlined style
      else
        fg
          (readable_color_on env
             (match style.fg with Some c -> c | None -> Reset)
             (Some fill))
          (bg fill style)
  | _ -> add Underlined style

let user_message_accent_color_for _env background level =
  let preferred =
    match background with
    | Some bg_rgb when is_light bg_rgb -> light_bg_accent_rgb
    | _ -> ui_accent
  in
  let surface =
    match background with
    | Some bg_rgb -> (
        match
          best_color_for_level (user_message_bg_rgb bg_rgb) level
        with
        | Rgb rgb -> Some rgb
        | Indexed index -> Some (xterm_color index)
        | _ -> None)
    | None -> None
  in
  contrast_foreground preferred surface level

(* Resolve emphasis on the shaded prompt surface, including
   its quantized background. *)
let user_message_accent_color env =
  user_message_accent_color_for env env.default_bg env.level

let warning_notice_style_for _env background level =
  let preferred =
    match background with
    | Some bg_rgb when is_light bg_rgb -> (139, 98, 20)
    | _ -> (196, 167, 103)
  in
  let style =
    fg (contrast_foreground preferred background level) default_style
  in
  { style with
    modifiers = List.filter (fun m -> m <> Dim) style.modifiers }

(* Muted amber keeps the passive warning count visible
   without looking like an error. *)
let warning_notice_style env =
  warning_notice_style_for env env.default_bg env.level

let footer_hint_label_style env = secondary_text_style env
