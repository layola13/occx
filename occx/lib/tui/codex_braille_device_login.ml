(* Live terminal body, round 20: empty-state Braille
   rasterizer (empty_state_animation/renderer.rs) and
   device_login.rs decision/event semantics.
   Transcription only (hard rule until 2026-12-24
   07:36 CST: no network/login/dialogue/debug/pty).
   ococ reuse (header-named, no dune dep per CONTRACT
   section 6): mini/mini_live loop+footer+scrollback,
   tui_notty paint/events/OSC/mouse (Braille cells are
   painted through that surface), tui_input editor,
   tui_dialog picker, permission.ml hybrid popup,
   tui_util width/grapheme.  ococ has no vector-logo
   Braille renderer and no gateway device login;
   new-written codex surface.  Estimate: 0 lines moved.
   Registered approximations: f32 storage via explicit
   rounding (Codex_blossom_geometry.f32), Lighting/fields
   reused from codex_blossom_geometry, app-server request
   transport injected as outcomes (other tracks). *)
module L19 = Codex_blossom_geometry

(* ---- renderer.rs ---- *)

let max_columns = 60
let max_rows = 24
let dot_bits = [| 1; 8; 2; 16; 4; 32; 64; 128 |]

(* First three mulberry32 samples, seed 3371 (1:1). *)
let half_depth = 0.1642880353482906
let wobble = 0.11242630996974184
let grain_phase = 3.8990964158506114

let smooth value =
  let t = max 0.0 (min 1.0 value) in
  t *. t *. t *. ((t *. ((t *. 6.0) -. 15.0)) +. 10.0)

type cell = { dots : int; rgb : int }

let empty_cell = { dots = 0; rgb = 0 }

(* crossterm WindowSize: columns/rows + pixel width/
   height. *)
type window_size = {
  ws_columns : int;
  ws_rows : int;
  ws_width : int;
  ws_height : int;
}

type renderer = {
  mutable window_size : window_size option;
  shape : float array;
  depth : float array;
  colors : int array;
  cells : cell array;
  mutable pose :
    (int * int * float * float * float * L19.lighting)
    option;
}

let renderer_default () =
  let samples = max_columns * max_rows * 8 in
  { window_size = None;
    shape = Array.make (L19.grid * L19.grid) 0.0;
    depth = Array.make samples neg_infinity;
    colors = Array.make samples 0;
    cells = Array.make (samples / 8) empty_cell;
    pose = None }

(* frame(columns, rows, phase, light): deterministic
   surface projection.  Asserts columns<=60, rows<=24
   upstream; same assert here.  Returns the first
   rows*columns cells (row-major). *)
let renderer_frame r columns rows phase light =
  assert (columns <= max_columns && rows <= max_rows);
  let tau = 2.0 *. Float.pi in
  let phase = phase -. floor phase in
  let second = if phase >= 0.5 then 1.0 else 0.0 in
  let spin = smooth (((phase *. 2.0) -. second) /. 0.82) in
  let morph = smooth ((spin -. (2.0 /. 3.0)) *. 3.0) in
  let rotation = (second +. spin) *. tau in
  let blend = if second = 1.0 then 1.0 -. morph else morph in
  let sx = sin (sin rotation *. wobble) in
  let cx = cos (sin rotation *. wobble) in
  let sy = sin rotation in
  let cy = cos rotation in
  let sz = sin (sin (phase *. tau) *. 0.045) in
  let cz = cos (sin (phase *. tau) *. 0.045) in
  let bevel = 0.075 +. (blend *. 0.012) in
  let dot_columns = columns * 2 in
  let dot_rows = rows * 4 in
  let dot_width = 800.0 /. float_of_int dot_columns in
  let dot_height = 550.0 /. float_of_int dot_rows in
  (* Fit the 800x550 reference canvas uniformly in
     pixels, centre fixed; without pixel dimensions
     keep the original full-dot-grid mapping. *)
  let scale_x = ref 206.0 in
  let scale_y = ref 206.0 in
  (match r.window_size with
   | Some size
     when size.ws_columns > 0 && size.ws_rows > 0
          && size.ws_width > size.ws_columns
          && size.ws_height > size.ws_rows ->
       let width =
         float_of_int size.ws_width
         /. float_of_int size.ws_columns
       in
       let height =
         float_of_int size.ws_height
         /. float_of_int size.ws_rows
       in
       let pixels_per_x =
         float_of_int columns *. width /. 800.0
       in
       let pixels_per_y =
         float_of_int rows *. height /. 550.0
       in
       let fit = min pixels_per_x pixels_per_y in
       scale_x := !scale_x *. fit /. pixels_per_x;
       scale_y := !scale_y *. fit /. pixels_per_y
   | _ -> ());
  let pose =
    (columns, rows, !scale_x, !scale_y, phase, light)
  in
  match r.pose with
  | Some p when p = pose ->
      Array.sub r.cells 0 (rows * columns)
  | _ ->
      Array.fill r.depth 0 (Array.length r.depth)
        neg_infinity;
      let fields = Lazy.force L19.fields in
      for i = 0 to Array.length r.shape - 1 do
        r.shape.(i) <-
          L19.f32
            ((fields.(0).(i) *. (1.0 -. blend))
            +. (fields.(1).(i) *. blend))
      done;
      let project (x, y, z0) (nx0, ny0, nz0) =
        let u = (x *. 2.2) +. (y *. 0.7) in
        let v = (y *. 2.8) -. (x *. 0.4) in
        let z = z0 +. (sin u *. 0.075) +. (sin v *. 0.04) in
        let nx =
          nx0 -. (nz0 *. ((cos u *. 0.165) -. (cos v *. 0.016)))
        in
        let ny =
          ny0 -. (nz0 *. ((cos u *. 0.0525) +. (cos v *. 0.112)))
        in
        let nz = nz0 in
        let length =
          let l =
            Float.hypot (Float.hypot nx ny) nz
          in
          if l = 0.0 then 1.0 else l
        in
        let nx = nx /. length in
        let ny = ny /. length in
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
            (floor
               ((400.0 +. (x3 *. !scale_x *. perspective))
               /. dot_width))
        in
        let row =
          int_of_float
            (floor
               ((275.0 +. (y3 *. !scale_y *. perspective))
               /. dot_height))
        in
        if
          column >= 0 && column < dot_columns && row >= 0
          && row < dot_rows
        then begin
          let i = (row * dot_columns) + column in
          if z2 > r.depth.(i) then begin
            let nx1 = (nx *. cy) +. (nz *. sy) in
            let nz1 = (-.nx *. sy) +. (nz *. cy) in
            let ny2 = (ny *. cx) -. (nz1 *. sx) in
            let nz2 = (ny *. sx) +. (nz1 *. cx) in
            r.depth.(i) <- L19.f32 z2;
            r.colors.(i) <-
              L19.lighting_shade light
                ( (nx1 *. cz) -. (ny2 *. sz),
                  (nx1 *. sz) +. (ny2 *. cz),
                  nz2 )
                z2
                (sin ((x *. 23.0) +. (y *. 19.0) +. grain_phase)
                *. 0.01)
          end
        end
      in
      for row = 1 to L19.grid - 2 do
        for column = 1 to L19.grid - 2 do
          let i = (row * L19.grid) + column in
          let d = r.shape.(i) in
          if d >= -.L19.step then begin
            let x =
              (float_of_int column *. L19.step) -. L19.extent
            in
            let y =
              (float_of_int row *. L19.step) -. L19.extent
            in
            let dx = r.shape.(i + 1) -. r.shape.(i - 1) in
            let dy =
              r.shape.(i + L19.grid) -. r.shape.(i - L19.grid)
            in
            let length =
              let l = Float.hypot dx dy in
              if l = 0.0 then 1.0 else l
            in
            let gx = dx /. length in
            let gy = dy /. length in
            if d > 0.0 then begin
              let edge =
                max 0.0 (min 1.0 (1.0 -. (d /. bevel)))
              in
              let nz = sqrt (1.0 -. (edge *. edge)) in
              let z = half_depth -. bevel +. (bevel *. nz) in
              project (x, y, z) (-.gx *. edge, -.gy *. edge, nz);
              project (x, y, -.z)
                (-.gx *. edge, -.gy *. edge, -.nz)
            end;
            if abs_float d < L19.step *. 0.8 then begin
              let side_depth = half_depth -. bevel in
              let layers =
                int_of_float
                  (ceil (side_depth *. 2.0 /. L19.step))
              in
              for layer = 0 to layers do
                project
                  ( x -. (gx *. d),
                    y -. (gy *. d),
                    -.side_depth
                    +. (float_of_int layer
                       /. float_of_int layers
                       *. side_depth *. 2.0) )
                  (-.gx, -.gy, 0.0)
              done
            end
          end
        done
      done;
      Array.fill r.cells 0 (Array.length r.cells) empty_cell;
      for row = 0 to rows - 1 do
        for column = 0 to columns - 1 do
          let dots = ref 0 in
          let count = ref 0 in
          let rgb = Array.make 3 0 in
          for point = 0 to 7 do
            let i =
              (((row * 4) + (point / 2)) * dot_columns)
              + (column * 2) + (point mod 2)
            in
            if Float.is_finite r.depth.(i) then begin
              dots := !dots lor dot_bits.(point);
              let packed = r.colors.(i) in
              rgb.(0) <- rgb.(0) + ((packed lsr 16) land 0xff);
              rgb.(1) <- rgb.(1) + ((packed lsr 8) land 0xff);
              rgb.(2) <- rgb.(2) + (packed land 0xff);
              incr count
            end
          done;
          let rgb =
            if !count = 0 then 0
            else
              let ch v = (v + (!count / 2)) / !count in
              (ch rgb.(0) lsl 16) lor (ch rgb.(1) lsl 8)
              lor ch rgb.(2)
          in
          r.cells.((row * columns) + column) <-
            { dots = !dots; rgb }
        done
      done;
      r.pose <- Some pose;
      Array.sub r.cells 0 (rows * columns)

(* Braille codepoint for a dot mask: U+2800 + dots. *)
let braille_char dots = 0x2800 + dots

let renderer_pins =
  [ ("max 60x24", max_columns = 60 && max_rows = 24);
    ("dot bits",
     dot_bits = [| 1; 8; 2; 16; 4; 32; 64; 128 |]);
    ("smooth ends", smooth 0.0 = 0.0 && smooth 1.0 = 1.0);
    ("smooth mid", smooth 0.5 = 0.5);
    ("braille blank", braille_char 0 = 0x2800) ]

(* ---- device_login.rs ---- *)

(* GatewayOAuthStatus (app-server protocol). *)
type gateway_status =
  | Not_ready
  | Started
  | Succeeded
  | Failed

type gateway_read = {
  required : bool;
  status : gateway_status option;
  supports_device_auth : bool;
  provider_id : string;
}

(* should_use_device_auth: supports && prefer_device
   (prefer_device_login from codex_login, injected). *)
let should_use_device_auth supports prefer_device =
  supports && prefer_device

(* needs_device_login: required && status in
   {NotReady, Failed} && should_use_device_auth. *)
let needs_device_login state prefer_device =
  state.required
  && (match state.status with
      | Some (Not_ready | Failed) -> true
      | _ -> false)
  && should_use_device_auth state.supports_device_auth
       prefer_device

type config_login_method =
  | Browser
  | Device_code (* browser_fallback + present callbacks *)

let config_server_login_method supports prefer_device =
  if should_use_device_auth supports prefer_device then
    Device_code
  else Browser

(* start_if_needed provider selection: explicit provider
   first; resuming a thread replaces it unless an
   explicit provider is set AND the thread is NotLoaded
   (in-memory resume reattaches with current provider). *)
type thread_status = Not_loaded | Loaded_other

let selected_provider ~explicit ~resume =
  match resume with
  | None -> explicit
  | Some (thread_provider, status) ->
      if explicit = None || status <> Not_loaded then
        Some thread_provider
      else explicit

(* GatewayOAuthRead outcome handling.  Method-not-found
   -> continue without prompt.  Invalid-request (-32600
   family constant injected) with a named provider and
   no data -> probe unnamed; an object reply carrying
   providerId but no supportsDeviceAuth marks an older
   server -> continue.  Provider mismatch or no device
   login needed -> continue.  Otherwise start login
   with device_auth=true, target=None, provider =
   state.provider_id; the prompt may still be None
   (saved credential refreshed). *)
type read_outcome =
  | Read_ok of gateway_read
  | Read_method_not_found
  | Read_invalid_request_no_data
  | Read_error of string

type start_decision =
  | Continue_without_prompt
  | Probe_unnamed
  | Start_device_login of string (* provider_id *)
  | Start_error of string

let decide_after_read ~selected outcome ~prefer_device =
  match outcome with
  | Read_method_not_found -> Continue_without_prompt
  | Read_error msg -> Start_error msg
  | Read_invalid_request_no_data ->
      if selected <> None then Probe_unnamed
      else Start_error "invalid request"
  | Read_ok state ->
      if
        (match selected with
         | Some id -> id <> state.provider_id
         | None -> false)
        || not (needs_device_login state prefer_device)
      then Continue_without_prompt
      else Start_device_login state.provider_id

let decide_after_probe ~has_provider_id
    ~has_supports_device_auth =
  if has_provider_id && not has_supports_device_auth then
    Continue_without_prompt
  else Start_error "gateway oauth read failed"

(* cancel: GatewayOAuthCancel under a 1s timeout,
   result ignored. *)
let cancel_timeout_s = 1.0

(* handle_event_during_device_login. *)
type login_event =
  | Changed of {
      login_id : string option;
      status : gateway_status;
      error : string option;
    }
  | Disconnected of string
  | Lagged
  | Server_request of string (* request id *)
  | Other_notification

type login_event_outcome =
  | Login_succeeded
  | Keep_waiting
  | Reject_request of {
      id : string;
      code : int;
      message : string;
    }
  | Login_error of string

let setup_connection_lost_wrap = "setup connection lost"

let handle_event ~prompt_login_id event =
  match event with
  | Changed { login_id = Some id; status; error }
    when id = prompt_login_id -> (
      match status with
      | Succeeded -> Login_succeeded
      | Failed | Not_ready ->
          Login_error
            (Option.value error
               ~default:"Gateway sign-in failed")
      | Started -> Keep_waiting)
  | Disconnected message ->
      (* ConnectionAborted, wrapped in
         onboarding::SETUP_CONNECTION_LOST (wording in
         codex_onboarding_auth_trust). *)
      Login_error message
  | Lagged ->
      Login_error
        "Lost the gateway sign-in result. Restart Codex \
         to check the connection."
  | Server_request id ->
      Reject_request
        { id;
          code = -32000;
          message =
            "Codex cannot handle this request during \
             gateway sign-in" }
  | Changed _ | Other_notification -> Keep_waiting

let device_login_pins =
  [ ("needs failed",
     needs_device_login
       { required = true;
         status = Some Failed;
         supports_device_auth = true;
         provider_id = "p" }
       true);
    ("started no login",
     not
       (needs_device_login
          { required = true;
            status = Some Started;
            supports_device_auth = true;
            provider_id = "p" }
          true));
    ("explicit+notloaded keeps explicit",
     selected_provider ~explicit:(Some "a")
       ~resume:(Some ("b", Not_loaded))
     = Some "a");
    ("loaded replaces",
     selected_provider ~explicit:(Some "a")
       ~resume:(Some ("b", Loaded_other))
     = Some "b");
    ("cancel 1s", cancel_timeout_s = 1.0) ]

let braille_device_login_pins_hold =
  List.for_all snd renderer_pins
  && List.for_all snd device_login_pins
