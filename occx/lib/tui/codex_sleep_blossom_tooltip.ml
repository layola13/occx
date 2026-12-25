(* Live terminal state machines, round 18: system_sleep
   platform bodies, empty-state blossom animation, tooltips.

   Upstream (52baeae): system_sleep.rs (125) +
   system_sleep/{linux 298, macos 174, windows 61}.rs,
   empty_state_animation.rs (327) + empty_state_animation/
   {geometry 192, lighting 65, paths 10, policy 29,
   renderer 213, sequence 18}.rs, tooltips.rs (688) +
   assets/tooltips.txt (60 lines, 57 tips).  Round 17
   modelled sleep as injected observation and registered
   empty-state/tooltips at surface level; the platform
   bodies, animation clock/geometry/lighting, tooltip
   pool/announcement selection are transcribed here.

   Effects (D-Bus, IOKit/notify, Win32 power, RNG, HTTP
   prewarm, buffer paint) are injected inputs / returned
   plans.  No tty, network, login or dialogue exercised.

   ococ reuse (header-named, no dune dep per CONTRACT
   section 6): mini/mini_live loop+footer+scrollback is
   the animation/tooltip consumer, tui_notty paint/events
   the Braille cell writer + mouse source, tui_input
   editor the composer-state source, tui_dialog picker
   the tooltip surface shape, permission.ml hybrid
   Once/Always/Reject popup (voice-session owner shape),
   tui_util width/grapheme engine under
   Codex_unicode_width.  ococ has no logind inhibitor,
   powerd observation, blossom renderer or announcement
   tips; new-written codex surface.  0 lines moved. *)

(* ================= system_sleep.rs ================= *)

type sleep_mailbox = {
  mutable sender_id : int;
  mutable first_observed_ms : int option;
  mutable started_ms : int option; (* macOS only upstream *)
  mutable wakeups_sent : int;
}

let sleep_mailbox_new sender_id =
  { sender_id; first_observed_ms = None; started_ms = None;
    wakeups_sent = 0 }

(* replace: reconnect discards old mailbox, possibly with a
   wakeup still queued; re-send iff an observation exists. *)
let sleep_replace m sender_id =
  m.sender_id <- sender_id;
  if m.first_observed_ms <> None then begin
    m.wakeups_sent <- m.wakeups_sent + 1;
    true
  end else false

(* begin_active_session: clears first, stamps started
   (macOS), returns start.  A delayed wakeup from a
   previous call is thereby ignored. *)
let sleep_begin m now_ms =
  m.first_observed_ms <- None;
  m.started_ms <- Some now_ms;
  now_ms

(* publish (linux/windows/test): first-wins timestamp,
   wakeup sent unconditionally. *)
let sleep_publish m now_ms =
  (match m.first_observed_ms with
   | None -> m.first_observed_ms <- Some now_ms
   | Some _ -> ());
  m.wakeups_sent <- m.wakeups_sent + 1

type sleep_platform =
  | Linux_logind | Macos_powerd | Windows_power
  | Fallback_noop (* not linux/macos, and test-or-not-windows *)

let sleep_platform_of ~os ~test =
  match os with
  | "linux" -> Linux_logind
  | "macos" -> Macos_powerd
  | "windows" when not test -> Windows_power
  | _ -> Fallback_noop

(* ---- system_sleep/linux.rs: logind delay inhibitor ---- *)

let linux_cleanup_timeout_s = 1
let linux_initial_retry_s = 1
let linux_max_retry_s = 30
let linux_bus_call_timeout_s = 3
let linux_job_control_wait_ms = 250
let linux_bus_timeout_message = "logind request timed out"
let linux_inhibit_args =
  ("sleep", "Codex",
   "Record active voice sessions before system sleep", "delay")
let linux_login1_destination = "org.freedesktop.login1"
let linux_login1_path = "/org/freedesktop/login1"
let linux_login1_interface = "org.freedesktop.login1.Manager"
let linux_prepare_for_sleep_signal = "PrepareForSleep"

type linux_sleep_state = {
  mutable voice : bool;
  mutable suspended : bool;
  mutable generation : int; (* u64 wrapping upstream *)
  mutable acquiring : bool;
  mutable held_fd : int option;
  mutable changed_notifications : int;
  mutable idle_notifications : int;
}

let linux_state_new () =
  { voice = false; suspended = false; generation = 0;
    acquiring = false; held_fd = None;
    changed_notifications = 0; idle_notifications = 0 }

(* Control::update: every change bumps generation (even a
   rapid stop/start or Ctrl-Z/fg invalidates a pending
   D-Bus reply), drops the held fd, notifies one waiter. *)
let linux_update st change =
  change st;
  st.generation <- st.generation + 1;
  st.held_fd <- None;
  st.changed_notifications <- st.changed_notifications + 1

let linux_start_voice st =
  linux_update st (fun s -> s.voice <- true);
  `Voice_session (* Drop sets voice=false via update *)

let linux_drop_voice_session st =
  linux_update st (fun s -> s.voice <- false)

let linux_drop_monitor st =
  linux_update st (fun s -> s.voice <- false)

(* prepare_for_job_control_suspend: suspended=true, then
   wait <=250ms while acquiring; a stalled bus must never
   prevent Ctrl-Z.  Returns the wait budget plan. *)
let linux_prepare_job_control st =
  linux_update st (fun s -> s.suspended <- true);
  if st.acquiring then linux_job_control_wait_ms else 0

let linux_resume_job_control st =
  linux_update st (fun s -> s.suspended <- false)

(* denied: FDO AccessDenied/AuthFailed/
   InteractiveAuthorizationRequired, or MethodError with
   those names or PolicyKit NotAuthorized.  Denied stops
   acquiring but keeps listening for sleep. *)
let linux_denied_names =
  [ "org.freedesktop.DBus.Error.AccessDenied";
    "org.freedesktop.DBus.Error.AuthFailed";
    "org.freedesktop.DBus.Error.InteractiveAuthorizationRequired";
    "org.freedesktop.PolicyKit1.Error.NotAuthorized" ]

let linux_denied ~fdo_kind ~method_error_name =
  match fdo_kind with
  | Some ("AccessDenied" | "AuthFailed"
         | "InteractiveAuthorizationRequired") -> true
  | _ ->
      (match method_error_name with
       | Some n -> List.mem n linux_denied_names
       | None -> false)

let linux_backoff delay_s =
  min linux_max_retry_s (delay_s * 2)

type linux_acquire_outcome =
  | Acquire_held of int (* fd, generation still current *)
  | Acquire_stale_dropped (* reply arrived, generation moved *)
  | Acquire_denied_listen_only
  | Acquire_retry_after of int (* seconds, doubled, capped *)
  | Acquire_generation_mismatch_return

let linux_acquire_step st ~generation ~result ~delay_s =
  if st.generation <> generation then
    Acquire_generation_mismatch_return
  else
    match result with
    | `Ok fd ->
        if st.generation = generation then begin
          st.held_fd <- Some fd; Acquire_held fd
        end else Acquire_stale_dropped
    | `Denied -> Acquire_denied_listen_only
    | `Other_error -> Acquire_retry_after (linux_backoff delay_s)

(* Acquisition Drop: acquiring=false, idle notify_all. *)
let linux_acquisition_drop st =
  st.acquiring <- false;
  st.idle_notifications <- st.idle_notifications + 1

(* listen loop: biased select; a PrepareForSleep signal
   equal to current sleeping state is ignored; pending
   acquire/cleanup completion only flips running=false.
   On transition: generation rechecked, then publish on
   true, drop held fd on false (cancelled suspend). *)
type linux_listen_step =
  | Listen_ignore_same_state
  | Listen_publish_then_cleanup (* sleep: 1s then drop fd *)
  | Listen_cancelled_drop_held
  | Listen_generation_mismatch_return
  | Listen_stream_ended_return
  | Listen_signal_error_propagate

let linux_listen_transition st ~generation ~sleeping ~preparing =
  if preparing = sleeping then Listen_ignore_same_state
  else if st.generation <> generation then
    Listen_generation_mismatch_return
  else if preparing then Listen_publish_then_cleanup
  else begin
    st.held_fd <- None; Listen_cancelled_drop_held
  end

(* monitor loop: active iff voice && !suspended; changed
   notification resets retry delay; ended stream / failed
   subscription both require a new bus connection, drop
   held fd, backoff.  Owner-changed also ends observe. *)
let linux_monitor_active st =
  if st.voice && not st.suspended then Some st.generation
  else None

(* ---- system_sleep/macos.rs: passive powerd ---- *)

let macos_notify_name = "com.apple.powermanagement.systempowerstate"
let macos_power_capabilities_key = "State:/IOKit/SystemPowerCapabilities"
let macos_sleep_sysctl = "kern.sleep_abs_time"

(* last_sleep: sysctl ticks==0 / wrong size / error ->
   None; timebase denom 0 -> None; Instant read before
   mach_absolute_time so preemption cannot move an old
   sleep into a new call; checked_sub both steps;
   nanos = elapsed * numer / denom in u128. *)
let macos_last_sleep ~sysctl_ok ~size_ok ~ticks ~denom
    ~numer ~now_ms ~mach_ticks =
  if (not sysctl_ok) || (not size_ok) || ticks = 0 || denom = 0
  then None
  else
    let elapsed = mach_ticks - ticks in
    if elapsed < 0 then None
    else
      let nanos = elapsed * numer / denom in
      let sleep_ms = now_ms - (nanos / 1_000_000) in
      Some sleep_ms

(* power_change: capabilities == Some 0 means about to
   sleep (received instant); any other/absent value falls
   back to kernel last_sleep.  Wake posts same notice. *)
let macos_power_change ~received_ms ~capabilities ~last_sleep =
  match capabilities with
  | Some 0 -> Some received_ms
  | _ -> last_sleep

(* observe: only first observation, only at/after session
   start; returns whether it recorded. *)
let macos_observe m sleep_ms =
  match (m.first_observed_ms, m.started_ms, sleep_ms) with
  | None, Some start, Some sleep when sleep >= start ->
      m.first_observed_ms <- Some sleep; true
  | _ -> false

(* observed_at (macOS) re-observes from kernel first. *)
let sleep_observed_at_macos m kernel_sleep =
  ignore (macos_observe m kernel_sleep);
  m.first_observed_ms

(* start: notify_register_file_descriptor failure ->
   debug log + None; pipe is a duplicate fd so cancel
   cannot close a reused fd; registration stays through
   Ctrl-Z; listen reads u32 tokens, never interprets a
   wake as sleep, sends only when observe records. *)
let macos_start_plan ~register_status ~pipe_ok =
  if register_status <> 0 then
    `Unavailable "power notification registration unavailable"
  else if not pipe_ok then
    `Unavailable "power notification pipe unavailable"
  else `Listening

(* ---- system_sleep/windows.rs ---- *)

let windows_pbt_apm_suspend = 0x0004 (* PBT_APMSUSPEND *)
let windows_error_success = 0

(* callback: publish only on PBT_APMSUSPEND, always
   ERROR_SUCCESS; boxed sender owned by registration;
   Drop unregisters iff registration <> 0; register
   failure only debug-logs, monitor still returned. *)
let windows_callback m ~event_type ~now_ms =
  if event_type = windows_pbt_apm_suspend then
    sleep_publish m now_ms;
  windows_error_success

let windows_drop_plan registration =
  if registration <> 0 then `Unregister else `Noop

(* ================= empty_state_animation ================= *)

let frame_interval_ms = 50
let settled_blossom = 0.5 (* 10.8s / 7.2s preview pose *)
let static_fade_ms = 400
let static_opacity = 0.18
let loop_seconds = 7.2 (* two rotations per loop *)
let spin_duration_ms = 10_800
let max_columns = 60
let max_rows = 24
let stage_rows = 21
let min_stage_rows = 14

let smootherstep t =
  let t = min 1.0 t in
  t *. t *. t *. (t *. (t *. 6.0 -. 15.0) +. 10.0)

let sequence_progress ~elapsed_ms ~duration_ms =
  smootherstep
    (float_of_int elapsed_ms /. float_of_int duration_ms)

let sequence_static_opacity ~elapsed_ms ~from =
  static_opacity
  +. (from -. static_opacity)
     *. (1.0 -. sequence_progress ~elapsed_ms
                  ~duration_ms:static_fade_ms)

type presentation = Hidden | Animated | Faded
type composer_state = Empty | Draft

(* policy::is_startup_cell: startup metadata allowlist;
   unknown history types are activity even if invisible;
   Warning counts only when server_version_notice. *)
let startup_cell_kinds =
  [ "SessionHeaderHistoryCell"; "ClearScreenHeader";
    "SessionInfoCell"; "StartupWarningsCell";
    "DeprecationNoticeCell"; "UpdateAvailableHistoryCell";
    "SessionNoticeCell" ]

let is_startup_cell ~kind ~warning_server_version_notice =
  List.mem kind startup_cell_kinds
  || (kind = "WarningHistoryCell"
      && warning_server_version_notice)

type rect = { x : int; y : int; w : int; h : int }

let rect_empty r = r.w = 0 || r.h = 0
let rect_bottom r = r.y + r.h
let rect_contains r ~col ~row =
  col >= r.x && col < r.x + r.w && row >= r.y && row < r.y + r.h
let rect_intersection a b =
  let x = max a.x b.x and y = max a.y b.y in
  let right = min (a.x + a.w) (b.x + b.w) in
  let bottom = min (rect_bottom a) (rect_bottom b) in
  { x; y; w = max 0 (right - x); h = max 0 (bottom - y) }

type animation = {
  mutable eligible : bool;
  mutable spin_elapsed_ms : int;
  mutable last_frame_ms : int option;
  mutable fade_elapsed_ms : int;
  mutable static_mark : bool option;
  mutable opacity : float;
  mutable fade_from : float;
  mutable painted : (int * int * string) list;
  mutable measured_screen : int * int;
  mutable stage : rect option;
  mutable drafting : bool;
  mutable replaying : bool;
}

let animation_new () =
  { eligible = false; spin_elapsed_ms = 0; last_frame_ms = None;
    fade_elapsed_ms = 0; static_mark = None; opacity = 0.0;
    fade_from = 0.0; painted = []; measured_screen = (0, 0);
    stage = None; drafting = false; replaying = false }

let pause_clock a = a.last_frame_ms <- None
let invalidate_window_size a = a.measured_screen <- (0, 0)

let cancel_replay a =
  a.stage <- None;
  let was = a.replaying in
  a.replaying <- false;
  pause_clock a;
  was

let start_fresh a =
  ignore (cancel_replay a);
  invalidate_window_size a;
  a.eligible <- true;
  a.spin_elapsed_ms <- 0;
  a.last_frame_ms <- None;
  a.fade_elapsed_ms <- 0;
  a.static_mark <- None;
  a.opacity <- 1.0

(* continue_from: take source; ineligible source is
   start_fresh'd first (provisional pose kept otherwise). *)
let continue_from dst src =
  if not src.eligible then start_fresh src;
  dst.eligible <- src.eligible;
  dst.spin_elapsed_ms <- src.spin_elapsed_ms;
  dst.last_frame_ms <- src.last_frame_ms;
  dst.fade_elapsed_ms <- src.fade_elapsed_ms;
  dst.static_mark <- src.static_mark;
  dst.opacity <- src.opacity;
  dst.fade_from <- src.fade_from;
  dst.painted <- src.painted;
  dst.measured_screen <- src.measured_screen;
  dst.stage <- src.stage;
  dst.drafting <- src.drafting;
  dst.replaying <- src.replaying

let dismiss a =
  a.painted <- [];
  a.eligible <- false;
  ignore (cancel_replay a)

(* handle_mouse: replay only on drawn blossom, left Down,
   no modifiers, not drafting; unrelated gestures keep
   their normal owner (false). *)
let handle_mouse a ~col ~row ~left_down ~modifiers_empty =
  let inside =
    (match a.stage with
     | Some s -> rect_contains s ~col ~row
     | None -> false)
    && not a.drafting && modifiers_empty
  in
  if left_down && inside then begin
    start_fresh a;
    a.spin_elapsed_ms <-
      int_of_float (settled_blossom *. loop_seconds *. 1000.0);
    a.opacity <- static_opacity;
    a.static_mark <- Some true;
    a.replaying <- true;
    true
  end else false

(* paint_dots: retain only blossom ink for handoff. *)
let paint_dots a area =
  List.map
    (fun (i, dots, ink) ->
      (area.x + i mod area.w, area.y + i / area.w, dots, ink))
    a.painted

(* render_in_at decision core: returns (phase, opacity,
   next_frame_ms option) or None when hidden/ineligible/
   empty/oversized/not fully inside buffer (clock paused).
   Visible time pauses while hidden: elapsed counts only
   between painted frames of the same static_mark. *)
let render_in_decision a ~area ~buffer_area ~presentation ~now_ms =
  if (not a.eligible) || presentation = Hidden
     || rect_empty area || area.w > max_columns
     || area.h > max_rows
     || rect_intersection area buffer_area <> area
  then begin
    pause_clock a; None
  end else begin
    let static = presentation = Faded in
    let previous = a.last_frame_ms in
    a.last_frame_ms <- Some now_ms;
    (match a.static_mark with
     | Some s when s = static ->
         (match previous with
          | Some prev ->
              let elapsed = max 0 (now_ms - prev) in
              a.fade_elapsed_ms <- a.fade_elapsed_ms + elapsed;
              if not static then
                a.spin_elapsed_ms <- a.spin_elapsed_ms + elapsed
          | None -> ())
     | _ ->
         a.fade_elapsed_ms <-
           (if a.static_mark = None then static_fade_ms else 0);
         a.fade_from <- a.opacity);
    a.static_mark <- Some static;
    let finished = a.spin_elapsed_ms >= spin_duration_ms in
    let phase =
      float_of_int (min a.spin_elapsed_ms spin_duration_ms)
      /. 1000.0 /. loop_seconds
    in
    let settling =
      (not finished) && static
      && a.fade_elapsed_ms < static_fade_ms
    in
    a.opacity <-
      (if finished && a.replaying then
         sequence_static_opacity
           ~elapsed_ms:(a.spin_elapsed_ms - spin_duration_ms)
           ~from:1.0
       else if finished then 1.0
       else if static then
         sequence_static_opacity ~elapsed_ms:a.fade_elapsed_ms
           ~from:a.fade_from
       else 1.0);
    if (not static) && not finished then
      a.opacity <-
        a.fade_from
        +. (a.opacity -. a.fade_from)
           *. sequence_progress ~elapsed_ms:a.fade_elapsed_ms
                ~duration_ms:static_fade_ms;
    let next =
      if ((not finished) && ((not static) || settling))
         || (a.replaying
             && a.spin_elapsed_ms
                < spin_duration_ms + static_fade_ms)
      then Some frame_interval_ms else None
    in
    Some (phase, a.opacity, next)
  end

(* render_first_screen geometry: width = min(screen-4,60),
   height = width*21/60; reduced motion / no composer /
   height<14 / height>screen cancels replay.  Stage
   centred; one-row footer overflow shifts up one when
   possible; stage must fit available.  Replaying renders
   Animated, else settled pose at static opacity, no
   redraw.  Drafting disables new replays, lets a running
   blossom finish. *)
let first_screen_stage ~screen ~available ~composer ~reduced =
  let width = min (max 0 (screen.w - 4)) max_columns in
  let height = width * stage_rows / max_columns in
  if reduced || composer = None || height < min_stage_rows
     || height > screen.h
  then None
  else
    let stage =
      { x = screen.x + (screen.w - width) / 2;
        y = screen.y + (screen.h - height) / 2;
        w = width; h = height }
    in
    let stage =
      if rect_bottom stage - rect_bottom available = 1
         && stage.y > available.y
      then { stage with y = stage.y - 1 } else stage
    in
    if rect_intersection stage available <> stage then None
    else Some stage

(* paint_frame colour plan: defaults bg (15,20,37),
   fg (210,221,235); colour level Unknown unless both
   palette colours known; Ansi256 quantises to 4 bits/
   channel with 4096-entry cache keyed r*256+g*16+b,
   sampled at r*16+8; opacity<0.5 on Ansi16/Unknown adds
   dim; Braille char U+2800+dots; painted retained only
   when a stage is set. *)
let default_bg = (15, 20, 37)
let default_fg = (210, 221, 235)
let braille_base = 0x2800
let ansi256_cache_index (r, g, b) =
  (r lsr 4) * 256 + (g lsr 4) * 16 + (b lsr 4)
let ansi256_sample v = (v lsr 4) * 16 + 8
let dim_when ~opacity ~level =
  opacity < 0.5 && (level = "ansi16" || level = "unknown")

(* ---- lighting.rs ---- *)

type lighting = {
  bg : float array; key : float array; shadow : float array;
  fill : float array; rim : float array; highlight : float array;
}

let clamp lo hi v = max lo (min hi v)

(* is_light(bg) upstream color.rs; threshold carried as
   injected verdict to avoid inventing its formula here. *)
let lighting_terminal ~fg ~bg ~bg_is_light =
  let (br, bgc, bb) = bg and (fr, fgc, fb) = fg in
  let background =
    [| float_of_int br; float_of_int bgc; float_of_int bb |]
  in
  if bg_is_light then
    let key =
      [| float_of_int fr; float_of_int fgc; float_of_int fb |]
    in
    { bg = background; key;
      shadow =
        Array.init 3 (fun i ->
            background.(i) *. 0.65 +. key.(i) *. 0.35);
      fill = key; rim = key; highlight = key }
  else
    { bg = background;
      key = [| 210.0; 221.0; 235.0 |];
      shadow = [| 52.0; 71.0; 105.0 |];
      fill = [| 76.0; 118.0; 159.0 |];
      rim = [| 91.0; 196.0; 216.0 |];
      highlight = [| 255.0; 244.0; 218.0 |] }

let lighting_shade l (nx, ny, nz) ~depth ~grain =
  let diffuse =
    clamp 0.0 1.0
      (nx *. -0.410 +. ny *. -0.564 +. nz *. 0.718 +. grain)
  in
  let bounce =
    clamp 0.0 1.0 (nx *. 0.55 +. ny *. 0.2 -. nz *. 0.35)
    *. (1.0 -. diffuse) *. 0.38
  in
  let edge =
    ((1.0 -. abs_float (clamp (-1.0) 1.0 nz)) ** 2.4)
    *. clamp 0.0 1.0 (nx *. 0.85 -. ny *. 0.38) *. 0.82
  in
  let gloss =
    (clamp 0.0 1.0 (nx *. -0.220 +. ny *. -0.302 +. nz *. 0.928)
     ** 18.0) *. 0.96
  in
  let base = (1.0 -. bounce) *. (1.0 -. edge) *. (1.0 -. gloss) in
  let gain = clamp 0.68 1.0 (0.90 +. depth *. 0.18) in
  Array.init 3 (fun i ->
      let value =
        l.shadow.(i) *. (1.0 -. diffuse) *. base
        +. l.key.(i) *. diffuse *. base
        +. l.fill.(i) *. bounce *. (1.0 -. edge) *. (1.0 -. gloss)
        +. l.rim.(i) *. edge *. (1.0 -. gloss)
        +. l.highlight.(i) *. gloss
      in
      int_of_float
        (Float.round (l.bg.(i) +. (value -. l.bg.(i)) *. gain)))

(* ---- geometry.rs / renderer.rs constants + frame plan ---- *)

let geometry_grid = 160
let geometry_extent = 1.08
let geometry_step =
  geometry_extent *. 2.0 /. float_of_int (geometry_grid - 1)
let dot_bits = [| 1; 8; 2; 16; 4; 32; 64; 128 |]
(* First three mulberry32 samples, reference seed 3371. *)
let half_depth = 0.1642880353482906
let wobble = 0.11242630996974184
let grain_phase = 3.8990964158506114
let codex_path_bounds = (2.08496, 2.08496, 17.915, 17.915)
let openai_path_bounds = (2.07751, 1.84094, 18.726, 18.3409)
(* Full SVG path strings live in paths.rs upstream; their
   byte lengths + bounds are pinned here, verbatim path
   capture is a registered golden (goldens_sleep_tooltip). *)
let renderer_samples = max_columns * max_rows * 8

type frame_plan = {
  phase : float; second : float; spin : float; morph : float;
  rotation : float; blend : float; bevel : float;
  dot_columns : int; dot_rows : int;
  scale_x : float; scale_y : float; pose_cached : bool;
}

(* frame(): phase rem_euclid 1; second half morphs back;
   spin smooth((phase*2-second)/0.82), morph
   smooth((spin-2/3)*3), rotation (second+spin)*TAU,
   bevel 0.075+blend*0.012; canvas 800x550, scale 206
   uniform-fit when pixel size known and > grid; pose
   cache returns cells unchanged; depth z-buffer f32,
   shape f32 blend of two fields; projection constants
   2.2/0.7/2.8/0.4 warp, perspective 4.4/(4.4-z2),
   centre (400,275); side layers when |d|<STEP*0.8;
   cell rgb = rounded mean of finite dots. *)
let frame_plan ~columns ~rows ~phase ~window ~pose_same =
  let tau = 2.0 *. Float.pi in
  let phase = phase -. Float.floor phase in
  let second = if phase >= 0.5 then 1.0 else 0.0 in
  let spin = smootherstep ((phase *. 2.0 -. second) /. 0.82) in
  let morph = smootherstep ((spin -. 2.0 /. 3.0) *. 3.0) in
  let blend = if second = 1.0 then 1.0 -. morph else morph in
  let (scale_x, scale_y) =
    match window with
    | Some (wc, wr, ww, wh)
      when wc > 0 && wr > 0 && ww > wc && wh > wr ->
        let width = float_of_int ww /. float_of_int wc in
        let height = float_of_int wh /. float_of_int wr in
        let ppx = float_of_int columns *. width /. 800.0 in
        let ppy = float_of_int rows *. height /. 550.0 in
        let fit = min ppx ppy in
        (206.0 *. fit /. ppx, 206.0 *. fit /. ppy)
    | _ -> (206.0, 206.0)
  in
  { phase; second; spin; morph;
    rotation = (second +. spin) *. tau; blend;
    bevel = 0.075 +. blend *. 0.012;
    dot_columns = columns * 2; dot_rows = rows * 4;
    scale_x; scale_y; pose_cached = pose_same }

(* ================= tooltips.rs ================= *)

let announcement_tip_url =
  "https://raw.githubusercontent.com/openai/codex/main/announcement_tip.toml"
let windows_app_tooltip =
  "Use the **desktop app**. Install it from https://chatgpt.com/codex?app-landing-page=true and run `codex app`."
let macos_app_tooltip =
  "Use the **desktop app**. Run `codex app` to open it. It installs automatically if needed."
let linux_app_tooltip_text =
  "Use the **desktop app**. Install it from https://learn.chatgpt.com/docs/linux/linux-app and run `chatgpt`."

(* assets/tooltips.txt verbatim tips (comments/blank
   filtered, trimmed; app tooltip chained after, feature
   experimental announcements after that). *)
let raw_tips =
  [ "Start a fresh idea with `/new`. Your existing session will be saved.";
    "Use `/feedback` to collect and (optionally) send logs to OpenAI when something looks off.";
    "Switch models or reasoning efforts with `/model`.";
    "Use `/permissions` to control when Codex asks for confirmation.";
    "Run `/review` to get a code review of your current changes.";
    "Use `/skills` to list available skills or ask Codex to use one.";
    "Type `$` to mention a skill inline.";
    "Type `@` to mention a skill, plugin, or other artifact inline.";
    "Use `/status` to see the current model, approvals, token usage, and more.";
    "Use `/statusline` to configure which items appear in the area below the composer.";
    "Use `/fork` to branch the current chat into a new one.";
    "Use `/side` to start a side conversation in a fork without polluting the main thread.";
    "Use `/btw` as an alternative to `/side`.";
    "Use `/init` to create an `AGENTS.md` with project-specific guidance.";
    "Use `/mcp` to list configured Model Context Protocol tools.";
    "Use `/rename <name>` to rename your thread for easy finding later.";
    "Use `/rename` with no arguments to get a suggested name for the current thread.";
    "Run `codex mcp add openaiDeveloperDocs --url https://developers.openai.com/mcp` to enable the OpenAI documentation MCP in Codex.";
    "Visit the [OpenAI Developer Community](https://community.openai.com/c/codex/37) to share ideas with other Codex users.";
    "In a local conversation, you can run shell commands by starting your turn with `!` (e.g. `!ls`).";
    "Start a message with `/` to autocomplete slash commands.";
    "In the main chat, press `Esc Esc` from an empty, idle composer to browse and edit your past turns.";
    "Codex supports key chords. When you see a keybind with a space like `a b`, it means press and release `a`, then press and release `b`.";
    "The leader key is {key:global.leader}. Press it to begin common key chords.";
    "You can submit a turn while Codex is working to steer its behavior.";
    "Press {key:composer.queue} to queue a message while Codex is working. It will be sent when Codex finishes its turn.";
    "Use `/keymap` to configure keyboard shortcuts.";
    "Paste an image with `ctrl+v` to attach it to your message.";
    "You can get straight to your list of agents from a shell with `codex agents`.";
    "Press {key:global.copy} to copy the latest agent response as Markdown.";
    "Use `/copy` to copy a recent turn, blockquote, or code block to your clipboard.";
    "Use `/vim` to toggle Vim editing.";
    "Moving from another tool? Use `/import` to bring over your setup, project, and recent chats.";
    "Use `/hooks` to view and manage lifecycle hooks.";
    "Use `/archive` to archive the current session.";
    "When worktree support is available, use `/worktree` to start or continue a conversation in a separate Git worktree.";
    "Use `codex --worktree` to start a thread in a worktree directly from the shell.";
    "Coming back to a conversation? Use `/recap` to summarize it.";
    "When voice is available, use `/voice` to start or stop a voice conversation.";
    "When voice is available, use `/voice settings` to choose which voice Codex uses in voice mode.";
    "When goals are enabled, use `/goal` to set or inspect the objective for a long-running task.";
    "Use `/agents` to open the agent command center.";
    "Use {key:global.open_agents} to open the agent command center.";
    "In the agent command center, use {key:agents.archive} to archive the selected thread.";
    "Want more room for your chat? Turn on **Auto-close Command Center** in `/config` under **Sessions**.";
    "Use `/subagents` to navigate between this session's subagents.";
    "Use `/export` to save your conversation as Markdown.";
    "When signed in with ChatGPT, use `/usage` to check your account usage and access available usage limit resets.";
    "Use `/title` to choose what appears in your terminal's title.";
    "Use `/theme` to choose a syntax highlighting theme.";
    "When plugins are enabled, use `/plugins` to browse plugins.";
    "Press {key:global.open_transcript} to open the full transcript.";
    "Press {key:global.find_transcript} to search this conversation.";
    "Press {key:global.open_external_editor} to edit your current draft in an external editor.";
    "Press {key:composer.history_search_previous} to search previously entered prompts.";
    "Press {key:chat.increase_reasoning_effort} to increase reasoning effort or {key:chat.decrease_reasoning_effort} to decrease it.";
    "Use {key:chat.open_presets} to open presets." ]

(* tooltips.rs TOOLTIPS maps str::trim (Unicode
   White_Space), not OCaml String.trim (ASCII only). *)
let parse_raw_tips text =
  String.split_on_char '\n' text
  |> List.map Codex_markdown_table_render.trim_whitespace
  |> List.filter (fun l -> l <> "" && l.[0] <> '#')

(* Linux app tip requires graphical native session:
   DISPLAY or WAYLAND_DISPLAY non-empty, not WSL. *)
let linux_app_tooltip ~has_display ~is_wsl =
  if has_display && not is_wsl then Some linux_app_tooltip_text
  else None

let app_tooltip ~os ~has_display ~is_wsl =
  match os with
  | "macos" -> Some macos_app_tooltip
  | "windows" -> Some windows_app_tooltip
  | _ -> linux_app_tooltip ~has_display ~is_wsl

(* preferred_tooltip: announcement first; else 8/10
   chance app tooltip; else None -> pick_tooltip.
   get_tooltip = preferred or pick. *)
let preferred_tooltip ~announcement ~ratio_8_of_10 ~app =
  match announcement with
  | Some _ as a -> a
  | None -> if ratio_8_of_10 then app else None

(* render_tooltip: substitute {key:context.action} with
   primary shortcut in padded code span `` label ``
   (label may contain backticks); invalid placeholder,
   missing keymap, unknown action or unbound -> skip tip.
   global.leader reads chords.leader.first. *)
let find_sub s sub start =
  let n = String.length s and m = String.length sub in
  let rec go i =
    if i + m > n then None
    else if String.sub s i m = sub then Some i
    else go (i + 1)
  in
  go start

let render_tooltip template ~label_of =
  let buf = Buffer.create 64 in
  let rec go pos =
    match find_sub template "{key:" pos with
    | None ->
        Buffer.add_substring buf template pos
          (String.length template - pos);
        Some (Buffer.contents buf)
    | Some i ->
        Buffer.add_substring buf template pos (i - pos);
        (match String.index_from_opt template (i + 5) '}' with
         | None -> None
         | Some j ->
             let action =
               String.sub template (i + 5) (j - i - 5)
             in
             (match String.index_opt action '.' with
              | None -> None
              | Some d ->
                  let context = String.sub action 0 d in
                  let name =
                    String.sub action (d + 1)
                      (String.length action - d - 1)
                  in
                  (match label_of context name with
                   | None -> None
                   | Some label ->
                       Buffer.add_string buf "`` ";
                       Buffer.add_string buf label;
                       Buffer.add_string buf " ``";
                       go (j + 1))))
  in
  go 0

let resolved_tooltips tips ~label_of =
  List.filter_map (fun t -> render_tooltip t ~label_of) tips

(* render_tooltip_lines: "**Tip:** {tip}" streaming
   markdown, hide_web_link_destination, AfterMultiline. *)
let tooltip_markdown tip = "**Tip:** " ^ tip

(* ---- announcement submodule ---- *)

let announcement_fetch_timeout_ms = 2000

type target_os = Os_linux | Os_macos | Os_windows | Os_unknown

let target_os_current os =
  match os with
  | "macos" -> Os_macos
  | "windows" -> Os_windows
  | _ -> Os_linux (* published CLI builds only *)

type announcement_tip = {
  content : string;
  from_date : string option; (* YYYY-MM-DD *)
  to_date : string option;
  version_matches : bool; (* regex verdict injected *)
  target_app : string;
  target_plan_types : string list option;
  target_oses : target_os list option;
}

(* from_raw rejection: empty trimmed content, bad date,
   bad regex, Unknown in plan types or OSes (all injected
   as verdicts); target_app default "cli", lowercased. *)
let announcement_from_raw ~content ~dates_ok ~regex_ok
    ~plans_have_unknown ~oses_have_unknown ~target_app
    ~from_date ~to_date ~version_matches ~target_plan_types
    ~target_oses =
  (* AnnouncementTip::from_raw trims with Rust str::trim
     (Unicode White_Space), not OCaml String.trim. *)
  let content =
    Codex_markdown_table_render.trim_whitespace content
  in
  if content = "" || not dates_ok || not regex_ok
     || plans_have_unknown || oses_have_unknown
  then None
  else
    Some
      { content; from_date; to_date; version_matches;
        target_app =
          String.lowercase_ascii
            (Option.value target_app ~default:"cli");
        target_plan_types; target_oses }

(* date_matches: from inclusive, to exclusive. *)
let announcement_date_matches tip ~today =
  (match tip.from_date with
   | Some from -> today >= from | None -> true)
  && (match tip.to_date with
      | Some upto -> today < upto | None -> true)

(* select: reverse order, last matching wins; plan must
   be present and listed when targeted; OS likewise;
   version + date + target_app="cli".  Parse accepts
   {announcements=[...]} document or bare array. *)
let announcement_select tips ~plan ~current_os ~today =
  tips |> List.rev
  |> List.find_opt (fun tip ->
         let plan_matches =
           match tip.target_plan_types with
           | None -> true
           | Some plans ->
               (match plan with
                | Some p -> List.mem p plans | None -> false)
         in
         let os_matches =
           match tip.target_oses with
           | None -> true
           | Some oses -> List.mem current_os oses
         in
         tip.version_matches
         && announcement_date_matches tip ~today
         && tip.target_app = "cli" && plan_matches && os_matches)
  |> Option.map (fun tip -> tip.content)

(* prewarm: OnceLock; second call no-op; fetch failure /
   non-2xx / parse failure caches None.  fetch reads only
   the prewarmed cache, never blocks. *)
type announcement_cache =
  | Cache_empty | Cache_pending | Cache_ready of string option

let announcement_prewarm_plan = function
  | Cache_empty -> `Spawn_fetch
  | Cache_pending | Cache_ready _ -> `Noop
