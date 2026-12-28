(* Live body, round 19: empty-state blossom geometry
   depth -- closes round 18 remainder "blossom SVG path
   strings + geometry field raster".  Upstream:
   empty_state_animation/{paths,geometry,lighting,
   sequence,policy}.rs at 52baeae.  Transcription only
   (hard rule until 2026-12-24 07:36 CST: no network,
   no login/dialogue testing, no debugging, no PTY).

   ococ reuse (header-named, no dune dep per CONTRACT
   section 6): mini/mini_live frame scheduling +
   scrollback/footer owner, tui_notty Braille/colour
   paint + mouse events, tui_input (unused here),
   tui_dialog (unused), permission.ml (unused; hybrid
   gate elsewhere), tui_util width.  ococ has no vector
   logo morph / signed-distance field / studio
   lighting; new-written codex surface.  0 lines moved.

   Registered approximations: f32 field storage is
   modelled with OCaml float (f64) plus an explicit
   f32-rounding helper at the same points upstream
   casts; LazyLock FIELDS becomes lazy val; is_light
   (color.rs) injected as predicate. *)

(* paths.rs CODEX: verbatim SVG path (copied 1:1,
   masking later per user rule) + bounds. *)
let codex_path =
  "M16.585 10C16.585 6.3632 13.6368 3.41504 10 3.41504C6.3632 3.415"
  ^ "04 3.41504 6.3632 3.41504 10C3.41504 13.6368 6.3632 16.585 10 16"
  ^ ".585C13.6368 16.585 16.585 13.6368 16.585 10ZM13.333 11.418L13.4"
  ^ "678 11.4316C13.7705 11.4938 13.9979 11.7619 13.998 12.083C13.998"
  ^ " 12.4042 13.7706 12.6722 13.4678 12.7344L13.333 12.748H10.833C10"
  ^ ".4659 12.7479 10.168 12.4502 10.168 12.083C10.1681 11.716 10.466"
  ^ " 11.4181 10.833 11.418H13.333ZM7.65332 12.4258C7.46427 12.7404 7"
  ^ ".05603 12.8422 6.74121 12.6533C6.42642 12.4644 6.32391 12.0561 6"
  ^ ".5127 11.7412L7.65332 12.4258ZM8.90332 9.6582C9.02956 9.86872 9."
  ^ "02956 10.1313 8.90332 10.3418L7.65332 12.4258L7.08301 12.083L6.5"
  ^ "127 11.7412L7.55664 10L6.5127 8.25879L7.08301 7.91699L7.65332 7."
  ^ "57422L8.90332 9.6582ZM6.74121 7.34668C7.05603 7.15779 7.46427 7."
  ^ "25955 7.65332 7.57422L6.5127 8.25879C6.32391 7.94392 6.42642 7.5"
  ^ "3563 6.74121 7.34668ZM17.915 10C17.915 14.3713 14.3713 17.915 10"
  ^ " 17.915C5.62867 17.915 2.08496 14.3713 2.08496 10C2.08496 5.6286"
  ^ "7 5.62867 2.08496 10 2.08496C14.3713 2.08496 17.915 5.62867 17.9"
  ^ "15 10Z"
let codex_bounds = [| 2.08496; 2.08496; 17.915; 17.915 |]
let codex = (codex_path, codex_bounds)

(* paths.rs OPENAI: verbatim SVG path (copied 1:1,
   masking later per user rule) + bounds. *)
let openai_path =
  "M11.6475 18.3409C11.0975 18.3409 10.575 18.2364 10.08 18.0274C9."
  ^ "58502 17.8184 9.14502 17.5269 8.76002 17.1529C8.34202 17.2959 7."
  ^ "90751 17.3674 7.45651 17.3674C6.71951 17.3674 6.03751 17.1859 5."
  ^ "41051 16.8229C4.78351 16.4599 4.27751 15.9649 3.89251 15.3379C3."
  ^ "51851 14.7109 3.33151 14.0124 3.33151 13.2424C3.33151 12.9234 3."
  ^ "37551 12.5769 3.46351 12.2029C3.02351 11.7959 2.68251 11.3284 2."
  ^ "44051 10.8004C2.19851 10.2614 2.07751 9.70044 2.07751 9.11744C2."
  ^ "07751 8.52344 2.20401 7.95144 2.45701 7.40144C2.71001 6.85144 3."
  ^ "06201 6.37844 3.51301 5.98244C3.97501 5.57544 4.50851 5.29494 5."
  ^ "11351 5.14094C5.23451 4.51394 5.48751 3.95294 5.87251 3.45794C6."
  ^ "26851 2.95194 6.75252 2.55594 7.32452 2.26994C7.89652 1.98394 8."
  ^ "50702 1.84094 9.15602 1.84094C9.70602 1.84094 10.2285 1.94544 10"
  ^ ".7235 2.15444C11.2185 2.36344 11.6585 2.65494 12.0435 3.02894C12"
  ^ ".4615 2.88594 12.896 2.81444 13.347 2.81444C14.084 2.81444 14.76"
  ^ "6 2.99594 15.393 3.35894C16.02 3.72194 16.5205 4.21694 16.8945 4"
  ^ ".84394C17.2795 5.47094 17.472 6.16944 17.472 6.93944C17.472 7.25"
  ^ "844 17.428 7.60494 17.34 7.97894C17.78 8.38594 18.121 8.85894 18"
  ^ ".363 9.39794C18.605 9.92594 18.726 10.4814 18.726 11.0644C18.726"
  ^ " 11.6584 18.5995 12.2304 18.3465 12.7804C18.0935 13.3304 17.736 "
  ^ "13.8089 17.274 14.2159C16.823 14.6119 16.295 14.8869 15.69 15.04"
  ^ "09C15.569 15.6679 15.3105 16.2289 14.9145 16.7239C14.5295 17.229"
  ^ "9 14.051 17.6259 13.479 17.9119C12.907 18.1979 12.2965 18.3409 1"
  ^ "1.6475 18.3409ZM7.57201 16.2784C8.12201 16.2784 8.60051 16.1629 "
  ^ "9.00751 15.9319L12.1095 14.1499C12.2195 14.0729 12.2745 13.9684 "
  ^ "12.2745 13.8364V12.4174L8.28152 14.7109C8.03952 14.8539 7.79751 "
  ^ "14.8539 7.55552 14.7109L4.43701 12.9124C4.43701 12.9454 4.43151 "
  ^ "12.9839 4.42051 13.0279C4.42051 13.0719 4.42051 13.1379 4.42051 "
  ^ "13.2259C4.42051 13.7869 4.55252 14.3039 4.81651 14.7769C5.09152 "
  ^ "15.2389 5.47101 15.6019 5.95501 15.8659C6.43901 16.1409 6.97801 "
  ^ "16.2784 7.57201 16.2784ZM7.73701 13.5889C7.80301 13.6219 7.86351"
  ^ " 13.6384 7.91851 13.6384C7.97351 13.6384 8.02852 13.6219 8.08352"
  ^ " 13.5889L9.32101 12.8794L5.34451 10.5694C5.10251 10.4264 4.98151"
  ^ " 10.2119 4.98151 9.92594V6.34544C4.43151 6.58744 3.99151 6.96144"
  ^ " 3.66151 7.46744C3.33151 7.96244 3.16651 8.51244 3.16651 9.11744"
  ^ "C3.16651 9.65644 3.30401 10.1734 3.57901 10.6684C3.85401 11.1634"
  ^ " 4.21151 11.5374 4.65151 11.7904L7.73701 13.5889ZM11.6475 17.251"
  ^ "9C12.2305 17.2519 12.7585 17.1199 13.2315 16.8559C13.7045 16.591"
  ^ "9 14.0785 16.2289 14.3535 15.7669C14.6285 15.3049 14.766 14.7879"
  ^ " 14.766 14.2159V10.6519C14.766 10.5199 14.711 10.4209 14.601 10."
  ^ "3549L13.347 9.62894V14.2324C13.347 14.5184 13.226 14.7329 12.984"
  ^ " 14.8759L9.86551 16.6744C10.4045 17.0594 10.9985 17.2519 11.6475"
  ^ " 17.2519ZM12.2745 11.2129V8.96894L10.41 7.91294L8.52902 8.96894V"
  ^ "11.2129L10.41 12.2689L12.2745 11.2129ZM7.45651 5.94944C7.45651 5"
  ^ ".66344 7.57752 5.44894 7.81952 5.30594L10.938 3.50744C10.399 3.1"
  ^ "2244 9.80502 2.92994 9.15602 2.92994C8.57302 2.92994 8.04501 3.0"
  ^ "6194 7.57201 3.32594C7.09902 3.58994 6.72502 3.95294 6.45002 4.4"
  ^ "1494C6.18602 4.87694 6.05401 5.39394 6.05401 5.96594V9.51344C6.0"
  ^ "5401 9.64544 6.10901 9.74994 6.21902 9.82694L7.45651 10.5529V5.9"
  ^ "4944ZM15.8385 13.8364C16.3885 13.5944 16.823 13.2204 17.142 12.7"
  ^ "144C17.472 12.2084 17.637 11.6584 17.637 11.0644C17.637 10.5254 "
  ^ "17.4995 10.0084 17.2245 9.51344C16.9495 9.01844 16.592 8.64444 1"
  ^ "6.152 8.39144L13.0665 6.60944C13.0005 6.56544 12.94 6.54894 12.8"
  ^ "85 6.55994C12.83 6.55994 12.775 6.57644 12.72 6.60944L11.4825 7."
  ^ "30244L15.4755 9.62894C15.5965 9.69494 15.6845 9.78294 15.7395 9."
  ^ "89294C15.8055 9.99194 15.8385 10.1129 15.8385 10.2559V13.8364ZM1"
  ^ "2.522 5.45444C12.764 5.30044 13.006 5.30044 13.248 5.45444L16.38"
  ^ "3 7.28594C16.383 7.20894 16.383 7.10994 16.383 6.98894C16.383 6."
  ^ "46094 16.251 5.96044 15.987 5.48744C15.734 5.00344 15.3655 4.618"
  ^ "44 14.8815 4.33244C14.4085 4.04644 13.8585 3.90344 13.2315 3.903"
  ^ "44C12.6815 3.90344 12.203 4.01894 11.796 4.24994L8.69402 6.03194"
  ^ "C8.58402 6.10894 8.52902 6.21344 8.52902 6.34544V7.76444L12.522 "
  ^ "5.45444Z"
let openai_bounds = [| 2.07751; 1.84094; 18.726; 18.3409 |]
let openai = (openai_path, openai_bounds)

(* ---- geometry.rs ---- *)

let grid = 160
let extent = 1.08
let step = extent *. 2.0 /. float_of_int (grid - 1)

(* f32 cast points in upstream: field entries, coverage
   mask accumulation, static opacity. *)
let f32 x = Int32.float_of_bits (Int32.bits_of_float x)

type path_cursor = { mutable remaining : string }

(* Path::number: trim_start, then scan from byte 1 for
   the first char that is not ascii digit and not '.';
   parse the split prefix.  Embedded paths only, so the
   expect becomes invalid_arg with upstream wording. *)
let path_number (p : path_cursor) : float =
  let s = p.remaining in
  let n = String.length s in
  let start = ref 0 in
  while
    !start < n
    && (s.[!start] = ' ' || s.[!start] = '\t'
       || s.[!start] = '\n' || s.[!start] = '\r')
  do
    incr start
  done;
  let s = String.sub s !start (n - !start) in
  let len = String.length s in
  let stop = ref len in
  let i = ref 1 in
  while !i < len && !stop = len do
    let c = s.[!i] in
    if not ((c >= '0' && c <= '9') || c = '.') then
      stop := !i;
    incr i
  done;
  let number = String.sub s 0 !stop in
  p.remaining <- String.sub s !stop (len - !stop);
  match float_of_string_opt number with
  | Some v -> v
  | None -> invalid_arg "embedded logo coordinate"

let path_point p =
  let x = path_number p in
  let y = path_number p in
  [| x; y |]

type segment = float array * float array

(* segments(): M moves (start := point, no segment),
   L/H/V/Z emit one segment, C emits [steps] cubic
   Bezier sub-segments (t = step/steps, u = 1-t,
   u^3, 3u^2t, 3ut^2, t^3).  Any other command is
   unreachable upstream.  Afterwards every point is
   normalised: scale = max(w,h)/2 over bounds,
   (coord - centre) / scale per axis. *)
let segments (path, bounds) steps : segment list =
  let cursor = { remaining = path } in
  let point = ref [| 0.0; 0.0 |] in
  let start = ref !point in
  let acc = ref [] in
  let push a b = acc := (a, b) :: !acc in
  while String.length cursor.remaining > 0 do
    let command = cursor.remaining.[0] in
    cursor.remaining <-
      String.sub cursor.remaining 1
        (String.length cursor.remaining - 1);
    match command with
    | 'M' ->
        point := path_point cursor;
        start := !point
    | 'L' ->
        let next = path_point cursor in
        push !point next;
        point := next
    | 'H' ->
        let next = [| path_number cursor; !point.(1) |] in
        push !point next;
        point := next
    | 'V' ->
        let next = [| !point.(0); path_number cursor |] in
        push !point next;
        point := next
    | 'Z' ->
        push !point !start;
        point := !start
    | 'C' ->
        let origin = !point in
        let a = path_point cursor in
        let b = path_point cursor in
        let e = path_point cursor in
        for s = 1 to steps do
          let t = float_of_int s /. float_of_int steps in
          let u = 1.0 -. t in
          let next =
            Array.init 2 (fun i ->
                (u *. u *. u *. origin.(i))
                +. (3.0 *. u *. u *. t *. a.(i))
                +. (3.0 *. u *. t *. t *. b.(i))
                +. (t *. t *. t *. e.(i)))
          in
          push !point next;
          point := next
        done
    | _ ->
        invalid_arg
          "embedded paths contain only M/L/H/V/C/Z"
  done;
  let scale =
    max (bounds.(2) -. bounds.(0))
      (bounds.(3) -. bounds.(1))
    /. 2.0
  in
  List.rev_map
    (fun (a, b) ->
      let norm p =
        Array.init 2 (fun axis ->
            let center =
              (bounds.(axis) +. bounds.(axis + 2)) /. 2.0
            in
            (p.(axis) -. center) /. scale)
      in
      (norm a, norm b))
    !acc

(* crossings(): segments straddling y under the
   half-open rule (a.y <= y < b.y) or (b.y <= y < a.y),
   x interpolated, delta +1 when b.y > a.y else -1,
   sorted by x (total_cmp upstream). *)
let crossings (segs : segment list) y =
  segs
  |> List.filter (fun (a, b) ->
         (a.(1) <= y && b.(1) > y)
         || (b.(1) <= y && a.(1) > y))
  |> List.map (fun (a, b) ->
         ( a.(0)
           +. ((y -. a.(1)) /. (b.(1) -. a.(1))
              *. (b.(0) -. a.(0))),
           if b.(1) > a.(1) then 1 else -1 ))
  |> List.sort (fun (x1, _) (x2, _) -> compare x1 x2)

let fract x = x -. floor x

(* blossom_coverage(x, y): average ink over each output
   pixel; ranges in output pixels, may start between
   pixels.  SAMPLES = 8 sub-rows; shape is OPENAI at
   64 Bezier steps; winding-number fill between
   crossing pairs; overlap / SAMPLES accumulated as
   f32 into the mask. *)
let blossom_samples = 8

let blossom_coverage (x0, x1) (y0, y1) =
  let shape = segments openai 64 in
  let width = int_of_float (ceil x1 -. floor x0) in
  let height = int_of_float (ceil y1 -. floor y0) in
  let mask = Array.make (width * height) 0.0 in
  let scale = (x1 -. x0) /. (2.0 *. extent) in
  let to_pixel u = fract x0 +. ((u +. extent) *. scale) in
  for row = 0 to (height * blossom_samples) - 1 do
    let v =
      ((float_of_int row +. 0.5)
       /. float_of_int blossom_samples
      -. fract y0)
      /. (y1 -. y0)
    in
    let winding = ref 0 in
    let left = ref 0.0 in
    List.iter
      (fun (u, delta) ->
        if !winding = 0 then left := to_pixel u;
        winding := !winding + delta;
        if !winding = 0 then begin
          let right = to_pixel u in
          let lo = int_of_float (floor !left) in
          let hi =
            min width (int_of_float (ceil right))
          in
          for col = lo to hi - 1 do
            let overlap =
              min right (float_of_int col +. 1.0)
              -. max !left (float_of_int col)
            in
            let idx = (row / blossom_samples * width) + col in
            mask.(idx) <-
              f32
                (mask.(idx)
                +. f32
                     (overlap
                     /. float_of_int blossom_samples))
          done
        end)
      (crossings shape ((2.0 *. v -. 1.0) *. extent))
  done;
  mask

(* field(): signed distance on the GRID x GRID lattice.
   Inside test by winding crossings at 12 Bezier steps;
   boundary cells (any 4-neighbour differs) seed 0.5,
   others GRID; two chamfer passes (forward then
   reverse) with weights 1,1,sqrt2,sqrt2; final value
   distance * STEP, negated outside, stored f32. *)
let field logo =
  let segs = segments logo 12 in
  let inside = Array.make (grid * grid) false in
  for row = 0 to grid - 1 do
    let y = (float_of_int row *. step) -. extent in
    let cross = Array.of_list (crossings segs y) in
    let cursor = ref 0 in
    let winding = ref 0 in
    for column = 0 to grid - 1 do
      let x = (float_of_int column *. step) -. extent in
      while
        !cursor < Array.length cross
        && fst cross.(!cursor) <= x
      do
        winding := !winding + snd cross.(!cursor);
        incr cursor
      done;
      inside.((row * grid) + column) <- !winding <> 0
    done
  done;
  let distance =
    Array.make (grid * grid) (float_of_int grid)
  in
  for row = 1 to grid - 2 do
    for column = 1 to grid - 2 do
      let i = (row * grid) + column in
      if
        List.exists
          (fun j -> inside.(i) <> inside.(j))
          [ i - 1; i + 1; i - grid; i + grid ]
      then distance.(i) <- 0.5
    done
  done;
  List.iter
    (fun reverse ->
      for row = 1 to grid - 2 do
        for column = 1 to grid - 2 do
          let i =
            if reverse then
              ((grid - 1 - row) * grid) + grid - 1 - column
            else (row * grid) + column
          in
          let neighbors =
            if reverse then
              [ i + 1; i + grid; i + grid - 1; i + grid + 1 ]
            else
              [ i - 1; i - grid; i - grid - 1; i - grid + 1 ]
          in
          let weights =
            [ 1.0; 1.0; sqrt 2.0; sqrt 2.0 ]
          in
          let value =
            List.fold_left2
              (fun d j w -> min d (distance.(j) +. w))
              distance.(i) neighbors weights
          in
          distance.(i) <- f32 value
        done
      done)
    [ false; true ];
  Array.mapi
    (fun i d ->
      f32 (d *. step *. if inside.(i) then 1.0 else -1.0))
    distance

(* FIELDS: LazyLock [field CODEX; field OPENAI]. *)
let fields = lazy [| field codex; field openai |]
let codex_field () = (Lazy.force fields).(0)
let openai_field () = (Lazy.force fields).(1)

(* Sample a field at normalised (x, y) in [-EXTENT,
   EXTENT]^2 by nearest lattice cell (renderer-side
   bilinear stays in codex_sleep_blossom_tooltip plan). *)
let field_at f x y =
  let clamp_index v =
    let i =
      int_of_float
        (Float.round ((v +. extent) /. step))
    in
    max 0 (min (grid - 1) i)
  in
  f.((clamp_index y * grid) + clamp_index x)

(* ---- lighting.rs ---- *)

type lighting = {
  background : float array;
  key : float array;
  shadow : float array;
  fill : float array;
  rim : float array;
  highlight : float array;
}

(* Lighting::terminal(fg, bg): light background uses fg
   as key/fill/rim/highlight and shadow = 0.65 bg +
   0.35 key; dark background uses the fixed studio
   palette (copied 1:1).  is_light from color.rs is
   injected (transcribed in codex_precision_palette_motion). *)
let lighting_terminal ~is_light (fg : int * int * int)
    (bg : int * int * int) =
  let rgb (r, g, b) =
    [| float_of_int r; float_of_int g; float_of_int b |]
  in
  let background = rgb bg in
  if is_light bg then
    let key = rgb fg in
    { background;
      key;
      shadow =
        Array.init 3 (fun i ->
            (background.(i) *. 0.65) +. (key.(i) *. 0.35));
      fill = key;
      rim = key;
      highlight = key }
  else
    { background;
      key = [| 210.0; 221.0; 235.0 |];
      shadow = [| 52.0; 71.0; 105.0 |];
      fill = [| 76.0; 118.0; 159.0 |];
      rim = [| 91.0; 196.0; 216.0 |];
      highlight = [| 255.0; 244.0; 218.0 |] }

let clamp lo hi x = max lo (min hi x)

(* shade(normal, depth, grain) -> packed 0x00RRGGBB.
   diffuse/bounce/edge/gloss terms and coefficients
   copied 1:1; final channel rounds (Rust round =
   half away from zero; values are non-negative here)
   and casts to u8 (saturating upstream). *)
let lighting_shade l (nx, ny, nz) depth grain =
  let diffuse =
    clamp 0.0 1.0
      ((nx *. -0.410) +. (ny *. -0.564) +. (nz *. 0.718)
      +. grain)
  in
  let bounce =
    clamp 0.0 1.0 ((nx *. 0.55) +. (ny *. 0.2) -. (nz *. 0.35))
    *. (1.0 -. diffuse) *. 0.38
  in
  let edge =
    ((1.0 -. abs_float (clamp (-1.0) 1.0 nz)) ** 2.4)
    *. clamp 0.0 1.0 ((nx *. 0.85) -. (ny *. 0.38))
    *. 0.82
  in
  let gloss =
    (clamp 0.0 1.0
       ((nx *. -0.220) +. (ny *. -0.302) +. (nz *. 0.928))
     ** 18.0)
    *. 0.96
  in
  let base = (1.0 -. bounce) *. (1.0 -. edge) *. (1.0 -. gloss) in
  let gain = clamp 0.68 1.0 (0.90 +. (depth *. 0.18)) in
  let channel i =
    let value =
      (l.shadow.(i) *. (1.0 -. diffuse) *. base)
      +. (l.key.(i) *. diffuse *. base)
      +. (l.fill.(i) *. bounce *. (1.0 -. edge)
         *. (1.0 -. gloss))
      +. (l.rim.(i) *. edge *. (1.0 -. gloss))
      +. (l.highlight.(i) *. gloss)
    in
    let v =
      l.background.(i)
      +. ((value -. l.background.(i)) *. gain)
    in
    let r = int_of_float (Float.round v) in
    max 0 (min 255 r)
  in
  (channel 0 lsl 16) lor (channel 1 lsl 8) lor channel 2

(* ---- sequence.rs ---- *)

let static_fade_ms = 400
let static_opacity_value = 0.18
(* The renderer performs two complete rotations per loop. *)
let loop_seconds = 7.2
let spin_duration_ms = 10_800

(* progress(elapsed, duration): smootherstep
   t^3 (t (6t - 15) + 10), t clamped above at 1. *)
let sequence_progress elapsed_s duration_s =
  let t = min 1.0 (elapsed_s /. duration_s) in
  t *. t *. t *. ((t *. ((t *. 6.0) -. 15.0)) +. 10.0)

let static_opacity elapsed_s from =
  f32
    (static_opacity_value
    +. ((from -. static_opacity_value)
       *. (1.0
          -. sequence_progress elapsed_s
               (float_of_int static_fade_ms /. 1000.0))))

(* ---- policy.rs ---- *)

type presentation = Hidden | Animated | Faded

(* is_startup_cell: startup metadata is the entire
   allowlist; new content types opt out by default.
   WarningHistoryCell only when server_version_notice. *)
type startup_cell_kind =
  | Session_header
  | Clear_screen_header
  | Session_info
  | Startup_warnings
  | Deprecation_notice
  | Update_available
  | Session_notice
  | Warning of { server_version_notice : bool }
  | Other_cell

let is_startup_cell = function
  | Session_header | Clear_screen_header | Session_info
  | Startup_warnings | Deprecation_notice
  | Update_available | Session_notice ->
      true
  | Warning { server_version_notice } ->
      server_version_notice
  | Other_cell -> false

let presentation_name = function
  | Hidden -> "hidden"
  | Animated -> "animated"
  | Faded -> "faded"

(* Deciding pins recomputed from the transcribed
   engines (registered, not executed as tests). *)
let geometry_pins =
  [ ("grid", grid = 160);
    ("extent", extent = 1.08);
    ("step", abs_float (step -. (2.16 /. 159.0)) < 1e-12);
    ("codex path nonempty", String.length codex_path > 1000);
    ( "openai path nonempty",
      String.length openai_path > 3000 );
    ("codex bounds square",
     codex_bounds.(2) -. codex_bounds.(0)
     = codex_bounds.(3) -. codex_bounds.(1));
    ("loop two rotations", loop_seconds = 7.2);
    ("spin 10.8s", spin_duration_ms = 10_800);
    ("static opacity", static_opacity_value = 0.18);
    ( "progress ends",
      sequence_progress 0.0 0.4 = 0.0
      && sequence_progress 0.4 0.4 = 1.0 );
    ( "progress midpoint smootherstep",
      abs_float (sequence_progress 0.2 0.4 -. 0.5) < 1e-12 )
  ]

let geometry_pins_hold =
  List.for_all snd geometry_pins
