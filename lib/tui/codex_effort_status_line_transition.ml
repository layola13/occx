(* One-shot status-line transition shown when reasoning
   effort changes to Max or Ultra.  The previous status
   line slides right while picking up the tier accent and
   fading; tier letters appear with wider peripheral gaps,
   converge into a centered M A X / U L T R A, fade out,
   then the refreshed status line fades in.  The clock
   starts only when the passive footer row is rendered.
   Upstream: codex-rs/tui/src/bottom_pane/
   effort_status_line.rs at 52baeae, whole body (18
   residual declarations).  Durations/instants are
   milliseconds; lines are Codex_style lines with hyperlink
   column ranges.
   ococ overlap: lib/mini.ml status-line paint shape. *)

open Codex_style

let scroll_out_ms = 620
let label_assemble_ms = 700
let label_hold_ms = 360
let label_fade_out_ms = 340
let status_fade_in_ms = 480
let total_ms =
  scroll_out_ms + label_assemble_ms + label_hold_ms
  + label_fade_out_ms + status_fade_in_ms
let effort_status_line_frame_tick_ms = 33

type effort_tier = Max | Ultra

let tier_label = function Max -> "MAX" | Ultra -> "ULTRA"

let fallback_color = function Max -> Yellow | Ultra -> Magenta

(* effort_ignition.rs hues[0] *)
let accent_rgb tier on_light_bg =
  match (tier, on_light_bg) with
  | Max, false -> (255, 178, 66)
  | Max, true -> (176, 98, 0)
  | Ultra, false -> (186, 130, 255)
  | Ultra, true -> (124, 58, 217)

type hyperlink_line = {
  mutable line : line;
  mutable hyperlinks : (int * int) list;
  mutable source : string option;
}

let hyperlink_line_of_line line =
  { line; hyperlinks = []; source = None }

let line_width line =
  List.fold_left
    (fun acc span -> acc + Codex_text.display_width span.text)
    0 line

let truncate_line_to_width line width =
  let rec go remaining = function
    | [] -> []
    | span :: rest ->
        if remaining <= 0 then []
        else
          let w = Codex_text.display_width span.text in
          if w <= remaining then span :: go (remaining - w) rest
          else
            [ { span with
                text = Codex_text.truncate_to_width span.text remaining } ]
  in
  go width line

type transition_phase = Pending | Running of int | Finished

type effort_status_line_transition = {
  tier : effort_tier;
  previous : hyperlink_line;
  mutable phase : transition_phase;
  default_bg : rgb option;
  default_fg : rgb option;
  best_color : rgb -> color;
}

let transition_new tier previous ~default_bg ~default_fg
    ~best_color =
  { tier; previous; phase = Pending; default_bg; default_fg;
    best_color }

let is_finished transition = transition.phase = Finished

let clamp01 v = max 0.0 (min 1.0 v)

let ease_in_cubic progress =
  let progress = clamp01 progress in
  progress *. progress *. progress

let ease_out_cubic progress =
  let progress = clamp01 progress in
  let inverse = 1.0 -. progress in
  1.0 -. inverse *. inverse *. inverse

let apply_fade transition style tier opacity tint =
  let opacity = clamp01 opacity in
  let tint = clamp01 tint in
  let dim_if_needed style =
    if opacity < 0.7 then add Dim style else style
  in
  match style.fg with
  | Some color
    when (match color with Rgb _ -> false | _ -> true) ->
      dim_if_needed style
  | _ -> (
      match transition.default_bg with
      | None ->
          let style =
            if tint > 0.5 then fg (fallback_color tier) style
            else style
          in
          dim_if_needed style
      | Some background ->
          let foreground =
            match style.fg with
            | Some (Rgb rgb) -> rgb
            | _ -> (
                match transition.default_fg with
                | Some fg_rgb -> fg_rgb
                | None ->
                    if is_light background then (32, 32, 32)
                    else (224, 224, 224))
          in
          let accent = accent_rgb tier (is_light background) in
          let tinted = blend accent foreground tint in
          let faded = blend tinted background opacity in
          let color = transition.best_color faded in
          let style =
            fg
              (if color = Reset then fallback_color tier else color)
              style
          in
          dim_if_needed style)

let style_line transition line tier opacity tint =
  List.map
    (fun span ->
      { span with
        style = apply_fade transition span.style tier opacity tint })
    line

let clip_frame frame width =
  frame.line <- truncate_line_to_width frame.line width;
  let frame_width = line_width frame.line in
  frame.hyperlinks <-
    List.filter_map
      (fun (start, stop) ->
        if start >= frame_width then None
        else Some (start, min stop frame_width))
      frame.hyperlinks;
  frame.source <- None;
  frame

let tier_label_line transition tier width assemble opacity =
  let label = tier_label tier in
  let letters =
    List.init (String.length label) (fun i -> label.[i])
  in
  let letter_count = List.length letters in
  let gap_count = max 0 (letter_count - 1) in
  let compact_width = letter_count + gap_count in
  let max_extra = max 0 (width - compact_width) in
  let spread =
    int_of_float
      (Float.round
         (float_of_int max_extra *. (1.0 -. clamp01 assemble)))
  in
  let gap_weights =
    List.init gap_count (fun index ->
        let position = index * 2 + 1 in
        abs (position - gap_count) + 1)
  in
  let weight_total =
    max 1 (List.fold_left ( + ) 0 gap_weights)
  in
  let gaps =
    List.map
      (fun weight -> 1 + spread * weight / weight_total)
      gap_weights
  in
  let label_width =
    letter_count + List.fold_left ( + ) 0 gaps
  in
  let left_padding = max 0 (width - label_width) / 2 in
  let spans = ref [ span (String.make left_padding ' ') ] in
  List.iteri
    (fun index letter ->
      let style = bold default_style in
      let center = max 0 (letter_count - 1) in
      let edge =
        if center = 0 then 0.0
        else
          float_of_int (abs (index * 2 - center))
          /. float_of_int center
      in
      let stagger = 0.22 *. edge in
      let letter_opacity =
        clamp01 ((opacity -. stagger) /. (1.0 -. stagger))
      in
      let style =
        apply_fade transition style tier letter_opacity 1.0
      in
      spans := !spans @ [ span ~style (String.make 1 letter) ];
      match List.nth_opt gaps index with
      | Some gap -> spans := !spans @ [ span (String.make gap ' ') ]
      | None -> ())
    letters;
  truncate_line_to_width !spans width

let transition_line_at transition tier previous current elapsed_ms
    width =
  if width = 0 then None
  else if elapsed_ms < scroll_out_ms then
    let progress =
      float_of_int elapsed_ms /. float_of_int scroll_out_ms
    in
    let offset =
      int_of_float
        (Float.round
           (float_of_int width *. ease_in_cubic progress))
    in
    let frame =
      { line = previous.line; hyperlinks = previous.hyperlinks;
        source = previous.source }
    in
    let tint = 0.12 +. 0.88 *. progress in
    frame.line <-
      style_line transition frame.line tier
        (1.0 -. progress *. progress) tint;
    frame.line <- span (String.make offset ' ') :: frame.line;
    frame.hyperlinks <-
      List.map
        (fun (start, stop) -> (start + offset, stop + offset))
        frame.hyperlinks;
    Some (clip_frame frame width)
  else
    let after_scroll = elapsed_ms - scroll_out_ms in
    let label_duration =
      label_assemble_ms + label_hold_ms + label_fade_out_ms
    in
    if after_scroll < label_duration then
      let assemble, opacity =
        if after_scroll < label_assemble_ms then
          let progress =
            float_of_int after_scroll
            /. float_of_int label_assemble_ms
          in
          (ease_out_cubic progress, clamp01 (progress /. 0.55))
        else if after_scroll < label_assemble_ms + label_hold_ms
        then (1.0, 1.0)
        else
          let fade =
            after_scroll - (label_assemble_ms + label_hold_ms)
          in
          ( 1.0,
            1.0
            -. float_of_int fade /. float_of_int label_fade_out_ms )
      in
      Some
        (hyperlink_line_of_line
           (tier_label_line transition tier width assemble opacity))
    else
      let fade_elapsed = after_scroll - label_duration in
      let opacity =
        clamp01
          (float_of_int fade_elapsed
           /. float_of_int status_fade_in_ms)
      in
      match current with
      | None -> None
      | Some frame ->
          frame.line <-
            style_line transition frame.line tier opacity 0.0;
          Some (clip_frame frame width)

let render_line transition current width now_ms =
  let elapsed_ms =
    match transition.phase with
    | Pending ->
        transition.phase <- Running now_ms;
        0
    | Running started -> now_ms - started
    | Finished -> -1
  in
  if elapsed_ms < 0 then current
  else (
    (* Paint the last single-row frame before the next layout
       restores wrapping. *)
    if elapsed_ms >= total_ms then transition.phase <- Finished;
    transition_line_at transition transition.tier
      transition.previous current elapsed_ms width)
