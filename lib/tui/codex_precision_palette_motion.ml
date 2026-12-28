(* Precision corners, round 16: terminal palette
   quantisation, motion/selection/reflow timing
   boundaries, insert-history u16 arithmetic, FNV-1a
   thread-colour vectors.

   Upstream (52baeae): terminal_palette.rs (520),
   motion.rs, shimmer.rs, summary_shimmer.rs,
   text_selection.rs, transcript_reflow.rs,
   insert_history.rs, thread_color.rs, ui_consts.rs.
   XTERM_COLORS below is copied 1:1 from
   terminal_palette.rs (derived upstream from
   ss64.com/bash/syntax-colors.html; first 16 are
   theme-variable SYSTEM colours, excluded from
   quantisation by xterm_fixed_colors skip(16)).

   ococ reuse (header-named, no dune dep per CONTRACT
   section 6): tui_notty paint/OSC, tui_util width
   engine under Codex_buffer_grapheme_diff, mini/mini_live
   scrollback.  Colour quantisation and these exact
   thresholds have no ococ counterpart; new-written.
   Estimate: 0 lines moved. *)

module LB = Codex_transcript_reflow_motion

type rgb = int * int * int

(* ---- terminal_palette.rs ---- *)

type color_level = True_color | Ansi256 | Ansi16 | Unknown_level

type display_color =
  | Rgb_color of rgb
  | Indexed_color of int
  | Reset_color

let default_color_query = "\x1b]10;?\x1b\\\x1b]11;?\x1b\\"

(* ColorReplies: slot 10 = fg, 11 = bg, others ignored;
   a usable background alone suffices (fg optional). *)
type color_replies = { fg : rgb option; bg : rgb option }
let replies_empty = { fg = None; bg = None }
let replies_record r slot rgb =
  match slot with
  | 10 -> { r with fg = Some rgb }
  | 11 -> { r with bg = Some rgb }
  | _ -> r

let replies_colors r =
  match r.bg with
  | None -> None
  | Some bg -> Some (r.fg, bg)

(* Cache semantics: attempted flag latches even a None
   result (query failure is not retried); set_default_
   colors returns whether the value changed and also
   latches attempted; unsupported platforms always None
   and set returns false. *)
type palette_cache = { attempted : bool; value : (rgb option * rgb) option }
let cache_empty = { attempted = false; value = None }
let cache_get_or_init cache query =
  if cache.attempted then (cache, cache.value)
  else
    let value = query () in
    ({ attempted = true; value }, value)

let cache_set cache colors =
  ({ attempted = true; value = colors }, cache.value <> colors)

(* XTERM_COLORS, copied 1:1 (256 entries). *)
let xterm_colors : rgb array =
  [|
    (0,0,0);
    (128,0,0);
    (0,128,0);
    (128,128,0);
    (0,0,128);
    (128,0,128);
    (0,128,128);
    (192,192,192);
    (128,128,128);
    (255,0,0);
    (0,255,0);
    (255,255,0);
    (0,0,255);
    (255,0,255);
    (0,255,255);
    (255,255,255);
    (0,0,0);
    (0,0,95);
    (0,0,135);
    (0,0,175);
    (0,0,215);
    (0,0,255);
    (0,95,0);
    (0,95,95);
    (0,95,135);
    (0,95,175);
    (0,95,215);
    (0,95,255);
    (0,135,0);
    (0,135,95);
    (0,135,135);
    (0,135,175);
    (0,135,215);
    (0,135,255);
    (0,175,0);
    (0,175,95);
    (0,175,135);
    (0,175,175);
    (0,175,215);
    (0,175,255);
    (0,215,0);
    (0,215,95);
    (0,215,135);
    (0,215,175);
    (0,215,215);
    (0,215,255);
    (0,255,0);
    (0,255,95);
    (0,255,135);
    (0,255,175);
    (0,255,215);
    (0,255,255);
    (95,0,0);
    (95,0,95);
    (95,0,135);
    (95,0,175);
    (95,0,215);
    (95,0,255);
    (95,95,0);
    (95,95,95);
    (95,95,135);
    (95,95,175);
    (95,95,215);
    (95,95,255);
    (95,135,0);
    (95,135,95);
    (95,135,135);
    (95,135,175);
    (95,135,215);
    (95,135,255);
    (95,175,0);
    (95,175,95);
    (95,175,135);
    (95,175,175);
    (95,175,215);
    (95,175,255);
    (95,215,0);
    (95,215,95);
    (95,215,135);
    (95,215,175);
    (95,215,215);
    (95,215,255);
    (95,255,0);
    (95,255,95);
    (95,255,135);
    (95,255,175);
    (95,255,215);
    (95,255,255);
    (135,0,0);
    (135,0,95);
    (135,0,135);
    (135,0,175);
    (135,0,215);
    (135,0,255);
    (135,95,0);
    (135,95,95);
    (135,95,135);
    (135,95,175);
    (135,95,215);
    (135,95,255);
    (135,135,0);
    (135,135,95);
    (135,135,135);
    (135,135,175);
    (135,135,215);
    (135,135,255);
    (135,175,0);
    (135,175,95);
    (135,175,135);
    (135,175,175);
    (135,175,215);
    (135,175,255);
    (135,215,0);
    (135,215,95);
    (135,215,135);
    (135,215,175);
    (135,215,215);
    (135,215,255);
    (135,255,0);
    (135,255,95);
    (135,255,135);
    (135,255,175);
    (135,255,215);
    (135,255,255);
    (175,0,0);
    (175,0,95);
    (175,0,135);
    (175,0,175);
    (175,0,215);
    (175,0,255);
    (175,95,0);
    (175,95,95);
    (175,95,135);
    (175,95,175);
    (175,95,215);
    (175,95,255);
    (175,135,0);
    (175,135,95);
    (175,135,135);
    (175,135,175);
    (175,135,215);
    (175,135,255);
    (175,175,0);
    (175,175,95);
    (175,175,135);
    (175,175,175);
    (175,175,215);
    (175,175,255);
    (175,215,0);
    (175,215,95);
    (175,215,135);
    (175,215,175);
    (175,215,215);
    (175,215,255);
    (175,255,0);
    (175,255,95);
    (175,255,135);
    (175,255,175);
    (175,255,215);
    (175,255,255);
    (215,0,0);
    (215,0,95);
    (215,0,135);
    (215,0,175);
    (215,0,215);
    (215,0,255);
    (215,95,0);
    (215,95,95);
    (215,95,135);
    (215,95,175);
    (215,95,215);
    (215,95,255);
    (215,135,0);
    (215,135,95);
    (215,135,135);
    (215,135,175);
    (215,135,215);
    (215,135,255);
    (215,175,0);
    (215,175,95);
    (215,175,135);
    (215,175,175);
    (215,175,215);
    (215,175,255);
    (215,215,0);
    (215,215,95);
    (215,215,135);
    (215,215,175);
    (215,215,215);
    (215,215,255);
    (215,255,0);
    (215,255,95);
    (215,255,135);
    (215,255,175);
    (215,255,215);
    (215,255,255);
    (255,0,0);
    (255,0,95);
    (255,0,135);
    (255,0,175);
    (255,0,215);
    (255,0,255);
    (255,95,0);
    (255,95,95);
    (255,95,135);
    (255,95,175);
    (255,95,215);
    (255,95,255);
    (255,135,0);
    (255,135,95);
    (255,135,135);
    (255,135,175);
    (255,135,215);
    (255,135,255);
    (255,175,0);
    (255,175,95);
    (255,175,135);
    (255,175,175);
    (255,175,215);
    (255,175,255);
    (255,215,0);
    (255,215,95);
    (255,215,135);
    (255,215,175);
    (255,215,215);
    (255,215,255);
    (255,255,0);
    (255,255,95);
    (255,255,135);
    (255,255,175);
    (255,255,215);
    (255,255,255);
    (8,8,8);
    (18,18,18);
    (28,28,28);
    (38,38,38);
    (48,48,48);
    (58,58,58);
    (68,68,68);
    (78,78,78);
    (88,88,88);
    (98,98,98);
    (108,108,108);
    (118,118,118);
    (128,128,128);
    (138,138,138);
    (148,148,148);
    (158,158,158);
    (168,168,168);
    (178,178,178);
    (188,188,188);
    (198,198,198);
    (208,208,208);
    (218,218,218);
    (228,228,228);
    (238,238,238);  |]

let xterm_color_count = Array.length xterm_colors
(* xterm_fixed_colors: skip(16), indices 16..=255 only *)
let xterm_fixed_indices = List.init 240 (fun i -> i + 16)

(* color.rs blend: truncating f32 mix, alpha weights fg *)
let blend (fr, fg, fb) (br, bg, bb) alpha =
  let mix f b =
    int_of_float (float_of_int f *. alpha
                  +. float_of_int b *. (1.0 -. alpha))
  in
  (mix fr br, mix fg bg, mix fb bb)

(* color.rs perceptual_distance: CIE76 Lab, D65,
   f32 upstream; f64 here, ordering is the contract *)
let srgb_to_linear c =
  let c = float_of_int c /. 255.0 in
  if c <= 0.04045 then c /. 12.92
  else ((c +. 0.055) /. 1.055) ** 2.4

let rgb_to_lab (r, g, b) =
  let r = srgb_to_linear r and g = srgb_to_linear g
  and b = srgb_to_linear b in
  let x = r *. 0.4124 +. g *. 0.3576 +. b *. 0.1805 in
  let y = r *. 0.2126 +. g *. 0.7152 +. b *. 0.0722 in
  let z = r *. 0.0193 +. g *. 0.1192 +. b *. 0.9505 in
  let f t =
    if t > 0.008856 then t ** (1.0 /. 3.0)
    else 7.787 *. t +. 16.0 /. 116.0
  in
  let fx = f (x /. 0.95047) and fy = f y
  and fz = f (z /. 1.08883) in
  (116.0 *. fy -. 16.0, 500.0 *. (fx -. fy),
   200.0 *. (fy -. fz))

let perceptual_distance a b =
  let (l1, a1, b1) = rgb_to_lab a in
  let (l2, a2, b2) = rgb_to_lab b in
  let dl = l1 -. l2 and da = a1 -. a2 and db = b1 -. b2 in
  sqrt (dl *. dl +. da *. da +. db *. db)

(* best_color_for_color_level: TrueColor identity,
   Ansi256 nearest fixed colour by perceptual distance
   (min_by keeps the first on ties; NaN compares Equal),
   Ansi16/Unknown Reset *)
let best_color_for_level target = function
  | True_color -> Rgb_color target
  | Ansi16 | Unknown_level -> Reset_color
  | Ansi256 ->
      let best = ref None in
      List.iter
        (fun i ->
          let d = perceptual_distance xterm_colors.(i) target in
          match !best with
          | Some (_, bd) when d >= bd -> ()
          | _ -> best := Some (i, d))
        xterm_fixed_indices;
      (match !best with
       | Some (i, _) -> Indexed_color i
       | None -> Reset_color)

(* ---- timing boundaries (checkable predicates) ---- *)

(* debounce: due exactly at now+75, not at +74 *)
let corner_debounce_boundary =
  let (st, immediate) =
    LB.reflow_schedule_debounced LB.reflow_default ~now_ms:1000
      (Some 80)
  in
  (not immediate)
  && not (LB.reflow_pending_is_due st ~now_ms:1074)
  && LB.reflow_pending_is_due st ~now_ms:1075

(* reschedule pushes deadline and replaces width target;
   height-only keeps the target *)
let corner_debounce_reschedule =
  let (st, _) =
    LB.reflow_schedule_debounced LB.reflow_default ~now_ms:0
      (Some 80)
  in
  let (st, _) =
    LB.reflow_schedule_debounced st ~now_ms:50 None
  in
  st.pending_until_ms = Some 125
  && st.pending_reflow_width = Some 80
  && LB.reflow_needed_for_width st 90
  && not (LB.reflow_needed_for_width st 80)

(* multi-click: strict <400, cycle 1-2-3-1, cell exact *)
let corner_multi_click =
  let (s1, c1) = LB.click_count None ~now_ms:0 5 5 in
  let (s2, c2) = LB.click_count s1 ~now_ms:399 5 5 in
  let (s3, c3) = LB.click_count s2 ~now_ms:798 5 5 in
  let (_, c4) = LB.click_count s3 ~now_ms:1197 5 5 in
  let (_, c5) = LB.click_count s1 ~now_ms:400 5 5 in
  let (_, c6) = LB.click_count s1 ~now_ms:10 6 5 in
  (c1, c2, c3, c4, c5, c6) = (1, 2, 3, 1, 1, 1)

(* loading glyph: delay boundary, frame index includes
   delay, wraps at 10 frames / 1000ms *)
let corner_loading_glyph =
  LB.loading_glyph ~elapsed_ms:99 ~delay_ms:100 LB.Animated
    = ("", Some 1)
  && LB.loading_glyph ~elapsed_ms:100 ~delay_ms:100 LB.Animated
       = ("⠙", Some 100)
  && LB.loading_glyph ~elapsed_ms:1000 ~delay_ms:0 LB.Animated
       = ("⠋", Some 100)
  && LB.loading_glyph ~elapsed_ms:0 ~delay_ms:0 LB.Reduced
       = ("◌", None)

(* activity blink: 600ms half-period, on at [0,600) *)
let corner_activity_blink =
  let at ms =
    LB.activity_indicator ~elapsed_ms:ms ~true_color:false
      LB.Animated LB.Hidden
  in
  at 0 = Some LB.Plain_bullet && at 599 = Some LB.Plain_bullet
  && at 600 = Some LB.Dim_bullet && at 1199 = Some LB.Dim_bullet
  && at 1200 = Some LB.Plain_bullet

(* shimmer levels: strict thresholds 0.2 / 0.6 *)
let corner_shimmer_levels =
  LB.shimmer_color_level 0.199 = LB.Level_dim
  && LB.shimmer_color_level 0.2 = LB.Level_plain
  && LB.shimmer_color_level 0.599 = LB.Level_plain
  && LB.shimmer_color_level 0.6 = LB.Level_bold
  && LB.shimmer_intensity ~index:0 ~pos:10 > 0.99
  && LB.shimmer_intensity ~index:0 ~pos:16 = 0.0

(* summary shimmer: fade alpha 0.5->0 over 0.1s, reveal
   reaches 1 at 0.74s (1.08*0.74/0.74-0.08 = 1.0), sweep
   clamped to 1s of each 4s interval *)
let corner_summary =
  (match
     LB.summary_phase ~text:"x" ~elapsed_seconds:0.0
       LB.Animated ~has_palette:true ~has_outgoing:true
   with
   | LB.Summary_fade_outgoing a -> a = 0.5
   | _ -> false)
  && (match
        LB.summary_phase ~text:"x" ~elapsed_seconds:0.74
          LB.Animated ~has_palette:true ~has_outgoing:true
      with
      | LB.Summary_sweep s -> s.reveal = 1.0
      | _ -> false)

(* screen-reader timeout 450 / portal 250 are distinct
   budgets; marker presence beats probe result *)
let corner_detection_budgets =
  LB.screen_reader_detection_timeout_ms = 450
  && LB.system_motion_linux_timeout_ms = 250
  && LB.portal_reduced_motion 1 = LB.Reduced
  && LB.portal_reduced_motion 0 = LB.Animated
  && LB.portal_reduced_motion 2 = LB.Animated

(* ---- insert-history arithmetic corners ---- *)

(* cap strictly below wrap width *)
let corner_history_cap =
  LB.history_cap (LB.Pre_wrap_at_width 79) 80 = Some 79
  && LB.history_cap (LB.Pre_wrap_at_width 80) 80 = None
  && LB.history_cap (LB.Pre_wrap_at_width 81) 80 = None
  && LB.history_cap LB.Pre_wrap 80 = None
  && LB.history_cap LB.Terminal_wrap 80 = None

(* wrapped_lines cast to u16 wraps (not saturates):
   65536 rows note 0, 65537 note 1 *)
let corner_wrapped_lines_cast =
  let plan n =
    LB.insert_history_plan ~mode:LB.Standard
      ~area:{ LB.x = 0; y = 10; width = 80; height = 5 }
      ~screen_height:24 ~wrapped_count:1 ~wrapped_lines:n
      ~last_cursor:(0, 10)
  in
  (plan 65536).note_history_rows = 0
  && (plan 65537).note_history_rows = 1
  && (plan 0).note_history_rows = 0

(* standard mode at screen bottom: no pre-scroll, region
   1..top, cursor_top = top-1 saturating at 0 *)
let corner_standard_bottom =
  let plan =
    LB.insert_history_plan ~mode:LB.Standard
      ~area:{ LB.x = 0; y = 19; width = 80; height = 5 }
      ~screen_height:24 ~wrapped_count:2 ~wrapped_lines:2
      ~last_cursor:(3, 20)
  in
  plan.new_viewport_y = None
  && List.mem (LB.Set_scroll_region (1, 19)) plan.steps
  && List.mem (LB.Move_to (0, 18)) plan.steps

(* full-screen viewport_top clamps to screen-height-area *)
let corner_fullscreen_clamp =
  let plan =
    LB.insert_history_plan ~mode:LB.Full_screen
      ~area:{ LB.x = 0; y = 18; width = 80; height = 5 }
      ~screen_height:24 ~wrapped_count:1 ~wrapped_lines:10
      ~last_cursor:(0, 18)
  in
  plan.new_viewport_y = Some 19

(* ---- FNV-1a / thread colour vectors ---- *)

(* Empty string hashes to the offset basis; "a" is the
   canonical FNV-1a 64 test vector *)
let corner_fnv_vectors =
  LB.fnv1a64 "" = 0xcbf29ce484222325L
  && LB.fnv1a64 "a" = 0xaf63dc4c8601ec8cL
  && LB.fnv1a64 "foobar" = 0x85944171f73967e8L

let corner_thread_color =
  LB.thread_color_index "anything" 0 = None
  && (match LB.thread_color_index "a" 10 with
      | Some i -> i >= 0 && i < 10
      | None -> false)

(* palette: exact fixed colour quantises to itself;
   system colours 0..15 never chosen *)
let corner_best_color =
  best_color_for_level (12, 34, 56) True_color
    = Rgb_color (12, 34, 56)
  && best_color_for_level (12, 34, 56) Ansi16 = Reset_color
  && best_color_for_level (12, 34, 56) Unknown_level
       = Reset_color
  && (match best_color_for_level xterm_colors.(196) Ansi256 with
      | Indexed_color i -> i >= 16
      | _ -> false)
  && xterm_color_count = 256

let all_corners =
  [ ("debounce_boundary", corner_debounce_boundary);
    ("debounce_reschedule", corner_debounce_reschedule);
    ("multi_click", corner_multi_click);
    ("loading_glyph", corner_loading_glyph);
    ("activity_blink", corner_activity_blink);
    ("shimmer_levels", corner_shimmer_levels);
    ("summary", corner_summary);
    ("detection_budgets", corner_detection_budgets);
    ("history_cap", corner_history_cap);
    ("wrapped_lines_cast", corner_wrapped_lines_cast);
    ("standard_bottom", corner_standard_bottom);
    ("fullscreen_clamp", corner_fullscreen_clamp);
    ("fnv_vectors", corner_fnv_vectors);
    ("thread_color", corner_thread_color);
    ("best_color", corner_best_color) ]

let corners_all_hold = List.for_all snd all_corners
