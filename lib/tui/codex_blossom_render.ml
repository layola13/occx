(* Empty-state blossom renderer: deterministic surface
   projection + Braille rasterization of the logo morph.
   Upstream: empty_state_animation/renderer.rs +
   empty_state_animation.rs render_first_screen /
   paint_frame (settled pose phase 0.5, static opacity
   0.18, stage 60x21 max, min stage rows 14) at 52baeae,
   over Codex_blossom_geometry fields/lighting.
   Oracle PTY (80x40): settled braille pose, dim only
   (unknown color level, opacity < 0.5).
   ococ reuse (copy-style, no dune dep): tui_notty
   Braille cell writer shape; ococ has no logo morph
   renderer, new-written codex surface. *)

let max_columns = 60
let max_rows = 24
let dot_bits = [| 1; 8; 2; 16; 4; 32; 64; 128 |]
let half_depth = 0.1642880353482906
let wobble = 0.11242630996974184
let grain_phase = 3.8990964158506114
let settled_phase = 0.5
let static_opacity = 0.18
let loop_seconds = 7.2
let spin_duration_s = 10.8
let static_fade_s = 0.4
let frame_interval_ms = 50

(* sequence.rs progress/static_opacity: smootherstep
   fade between the static pose and full opacity. *)
let progress elapsed duration =
  let t = min 1.0 (elapsed /. duration) in
  t *. t *. t *. (t *. (t *. 6.0 -. 15.0) +. 10.0)

let fade_opacity ~elapsed ~from =
  static_opacity
  +. ((from -. static_opacity)
      *. (1.0 -. progress elapsed static_fade_s))

(* Replay clock (empty_state_animation.rs handle_mouse +
   render_in): a click restarts at the settled pose
   (spin_elapsed 3.6s, opacity static), fades in over
   400ms, spins at full opacity until spin_elapsed
   reaches 10.8s (7.2s after the click), then fades
   back to the static opacity over 400ms. Oracle PTY
   tui10 blossom10: settled/click/fade-end ink dim,
   mid-replay ink plain (opacity >= 0.5, unknown
   colour level). *)
let replay_spin_s = spin_duration_s -. (settled_phase *. loop_seconds)
let replay_total_s = replay_spin_s +. static_fade_s

let replay_phase elapsed =
  (settled_phase *. loop_seconds +. min elapsed replay_spin_s)
  /. loop_seconds

let replay_opacity elapsed =
  if elapsed < static_fade_s then
    static_opacity
    +. ((1.0 -. static_opacity)
        *. progress elapsed static_fade_s)
  else if elapsed < replay_spin_s then 1.0
  else if elapsed < replay_total_s then
    fade_opacity ~elapsed:(elapsed -. replay_spin_s) ~from:1.0
  else static_opacity

let replay_active elapsed = elapsed < replay_total_s

let smooth v =
  let t = max 0.0 (min 1.0 v) in
  t *. t *. t *. (t *. (t *. 6.0 -. 15.0) +. 10.0)

type cell = { dots : int; rgb : int * int * int }

let empty_cell = { dots = 0; rgb = (0, 0, 0) }

(* Renderer::frame without window pixel size (tmux /
   unknown): scale stays 206 on both axes. *)
let frame ~columns ~rows ~phase =
  let columns = max 0 (min max_columns columns) in
  let rows = max 0 (min max_rows rows) in
  if columns = 0 || rows = 0 then [||]
  else
    let tau = 2.0 *. Float.pi in
    let phase = phase -. floor phase in
    let second = if phase >= 0.5 then 1.0 else 0.0 in
    let spin = smooth ((phase *. 2.0 -. second) /. 0.82) in
    let morph = smooth ((spin -. (2.0 /. 3.0)) *. 3.0) in
    let rotation = (second +. spin) *. tau in
    let blend = if second = 1.0 then 1.0 -. morph else morph in
    let sx = sin (sin rotation *. wobble) in
    let cx = cos (sin rotation *. wobble) in
    let sy = sin rotation and cy = cos rotation in
    let sz = sin (sin (phase *. tau) *. 0.045) in
    let cz = cos (sin (phase *. tau) *. 0.045) in
    let bevel = 0.075 +. (blend *. 0.012) in
    let dot_columns = columns * 2 in
    let dot_rows = rows * 4 in
    let dot_width = 800.0 /. float_of_int dot_columns in
    let dot_height = 550.0 /. float_of_int dot_rows in
    let scale = 206.0 in
    let grid = Codex_blossom_geometry.grid in
    let step = Codex_blossom_geometry.step in
    let extent = Codex_blossom_geometry.extent in
    let fields = Lazy.force Codex_blossom_geometry.fields in
    let shape =
      Array.init (grid * grid) (fun i ->
          Codex_blossom_geometry.f32
            ((fields.(0).(i) *. (1.0 -. blend))
             +. (fields.(1).(i) *. blend)))
    in
    let light =
      Codex_blossom_geometry.lighting_terminal
        ~is_light:Codex_style.is_light (210, 221, 235)
        (15, 20, 37)
    in
    let depth = Array.make (dot_columns * dot_rows) neg_infinity in
    let colors = Array.make (dot_columns * dot_rows) 0 in
    let project (x, y, z) (nx, ny, nz) =
      let u = (x *. 2.2) +. (y *. 0.7) in
      let v = (y *. 2.8) -. (x *. 0.4) in
      let z = z +. (sin u *. 0.075) +. (sin v *. 0.04) in
      let nx = nx -. (nz *. ((cos u *. 0.165) -. (cos v *. 0.016))) in
      let ny = ny -. (nz *. ((cos u *. 0.0525) +. (cos v *. 0.112))) in
      let length = sqrt ((nx *. nx) +. (ny *. ny) +. (nz *. nz)) in
      let length = if length = 0.0 then 1.0 else length in
      let nx = nx /. length and ny = ny /. length in
      let nz = nz /. length in
      let x1 = (x *. cy) +. (z *. sy) in
      let z1 = (-.x *. sy) +. (z *. cy) in
      let y2 = (y *. cx) -. (z1 *. sx) in
      let z2 = (y *. sx) +. (z1 *. cx) in
      let x3 = (x1 *. cz) -. (y2 *. sz) in
      let y3 = (x1 *. sz) +. (y2 *. cz) in
      let perspective = 4.4 /. (4.4 -. z2) in
      let column =
        int_of_float
          (floor ((400.0 +. (x3 *. scale *. perspective)) /. dot_width))
      in
      let row =
        int_of_float
          (floor ((275.0 +. (y3 *. scale *. perspective)) /. dot_height))
      in
      if
        column >= 0 && column < dot_columns && row >= 0
        && row < dot_rows
      then
        let i = (row * dot_columns) + column in
        if z2 > depth.(i) then (
          let nx1 = (nx *. cy) +. (nz *. sy) in
          let nz1 = (-.nx *. sy) +. (nz *. cy) in
          let ny2 = (ny *. cx) -. (nz1 *. sx) in
          let nz2 = (ny *. sx) +. (nz1 *. cx) in
          depth.(i) <- Codex_blossom_geometry.f32 z2;
          colors.(i) <-
            Codex_blossom_geometry.lighting_shade light
              ( (nx1 *. cz) -. (ny2 *. sz),
                (nx1 *. sz) +. (ny2 *. cz),
                nz2 )
              z2
              (sin ((x *. 23.0) +. (y *. 19.0) +. grain_phase)
               *. 0.01))
    in
    for row = 1 to grid - 2 do
      for column = 1 to grid - 2 do
        let i = (row * grid) + column in
        let d = shape.(i) in
        if d >= -.step then (
          let x = (float_of_int column *. step) -. extent in
          let y = (float_of_int row *. step) -. extent in
          let dx = shape.(i + 1) -. shape.(i - 1) in
          let dy = shape.(i + grid) -. shape.(i - grid) in
          let length = sqrt ((dx *. dx) +. (dy *. dy)) in
          let length = if length = 0.0 then 1.0 else length in
          let gx = dx /. length and gy = dy /. length in
          if d > 0.0 then (
            let edge =
              max 0.0 (min 1.0 (1.0 -. (d /. bevel)))
            in
            let nz = sqrt (1.0 -. (edge *. edge)) in
            let z = half_depth -. bevel +. (bevel *. nz) in
            project (x, y, z) (-.gx *. edge, -.gy *. edge, nz);
            project (x, y, -.z) (-.gx *. edge, -.gy *. edge, -.nz));
          if abs_float d < step *. 0.8 then (
            let side_depth = half_depth -. bevel in
            let layers =
              int_of_float (ceil (side_depth *. 2.0 /. step))
            in
            for layer = 0 to layers do
              project
                ( x -. (gx *. d),
                  y -. (gy *. d),
                  -.side_depth
                  +. (float_of_int layer /. float_of_int layers
                      *. side_depth *. 2.0) )
                (-.gx, -.gy, 0.0)
            done))
      done
    done;
    Array.init (rows * columns) (fun idx ->
        let row = idx / columns and column = idx mod columns in
        let dots = ref 0 and count = ref 0 in
        let rgb = Array.make 3 0 in
        for point = 0 to 7 do
          let i =
            (((row * 4) + (point / 2)) * dot_columns)
            + (column * 2) + (point mod 2)
          in
          if depth.(i) <> neg_infinity then (
            dots := !dots lor dot_bits.(point);
            let packed = colors.(i) in
            rgb.(0) <- rgb.(0) + ((packed lsr 16) land 0xff);
            rgb.(1) <- rgb.(1) + ((packed lsr 8) land 0xff);
            rgb.(2) <- rgb.(2) + (packed land 0xff);
            incr count)
        done;
        if !count = 0 then empty_cell
        else
          let avg v = (v + (!count / 2)) / !count in
          { dots = !dots;
            rgb = (avg rgb.(0), avg rgb.(1), avg rgb.(2)) })

let braille_of_dots dots =
  (* U+2800 + dots, UTF-8 encoded *)
  let cp = 0x2800 + dots in
  let buf = Buffer.create 3 in
  Buffer.add_char buf (Char.chr (0xe0 lor (cp lsr 12)));
  Buffer.add_char buf (Char.chr (0x80 lor ((cp lsr 6) land 0x3f)));
  Buffer.add_char buf (Char.chr (0x80 lor (cp land 0x3f)));
  Buffer.contents buf

(* render_first_screen stage geometry: returns
   (x, y, width, height) when the stage fits the
   available area above the composer, else None.
   [available_bottom] is the first row not available
   (composer top). *)
let stage ~screen_width ~screen_height ~available_bottom =
  let width = min (max 0 (screen_width - 4)) max_columns in
  let height = width * 21 / max_columns in
  if height < 14 || height > screen_height then None
  else
    let x = (screen_width - width) / 2 in
    let y = (screen_height - height) / 2 in
    let y =
      if y + height - available_bottom = 1 && y > 0 then y - 1
      else y
    in
    if y < 0 || y + height > available_bottom then None
    else Some (x, y, width, height)

(* Settled/replay pose as styled lines for the stage
   rows: dim braille ink (unknown color level +
   opacity < 0.5 upstream), spaces elsewhere. Lines
   are trimmed of trailing spaces. *)
let stage_lines ~columns ~rows ~phase =
  let cells = frame ~columns ~rows ~phase in
  List.init rows (fun row ->
      let buf = Buffer.create (columns * 3) in
      let last_ink = ref (-1) in
      for column = 0 to columns - 1 do
        if cells.((row * columns) + column).dots <> 0 then
          last_ink := column
      done;
      for column = 0 to !last_ink do
        let cell = cells.((row * columns) + column) in
        if cell.dots = 0 then Buffer.add_char buf ' '
        else Buffer.add_string buf (braille_of_dots cell.dots)
      done;
      Buffer.contents buf)
