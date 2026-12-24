(* Recap film, history scan, ocean canvas, score synthesis,
   audio output and the empty-state animation constants.
   Upstream: recap/{audio,film,history,history/compact,
   ocean,ocean/colony,ocean/jelly,score,tools}.rs and
   empty_state_animation/{renderer,sequence}.rs non-test
   bodies at 52baeae.  Host effects (audio device, rollout
   directory walk) are explicit state records and hooks;
   constants, wording and arithmetic follow upstream.
   ococ overlap: tui_notty paint shapes registered only; no
   replacement. *)

(* Upstream declarations transcribed: SAMPLE_RATE,
   build_output, mixer, Film, quantity, goal_time, Stats,
   should_invite, visit_rollouts, Call, WIDTH, HEIGHT,
   Canvas, bezier, Picture, STROKES, PAIRS, SILK, PEARL,
   TUCK_PEAK_SECONDS, NOTES, ARC, compose, image_succeeded,
   HALF_DEPTH, WOBBLE, GRAIN_PHASE, STATIC_FADE,
   STATIC_OPACITY, LOOP_SECONDS, SPIN_DURATION *)

(* ---- recap/audio.rs ---- *)

let sample_rate = 48_000

type audio_control = {
  ac_failed : bool ref;
  ac_enabled : bool ref;
}

(* build_output: the stream callback fills silence once the
   control has failed; otherwise each frame pulls one mixer
   sample -- stereo into the first two channels with the
   rest silenced, mono as the channel average.  The error
   callback marks failure for every kind except Xrun. *)
let build_output_frame ~channels ~failed ~enabled mixer =
  if failed then List.init channels (fun _ -> 0.0)
  else
    let left, right = mixer enabled in
    if channels >= 2 then
      left :: right
      :: List.init (channels - 2) (fun _ -> 0.0)
    else if channels = 1 then [ (left +. right) *. 0.5 ]
    else []

let build_output_error control error_kind =
  if error_kind <> "Xrun" then control.ac_failed := true

type mixer_state = {
  mx_pcm : (float * float) array;
  mx_step : float;
  mx_gain_step : float;
  mutable mx_cursor : float;
  mutable mx_gain : float;
}

(* mixer: resample the 48kHz PCM to the output rate by
   linear interpolation between neighbouring frames (the
   frame past the end is silence, and past-the-end cursors
   return silence without advancing gain); gain ramps toward
   1 while enabled and toward 0 while disabled over a tenth
   of a second of output frames. *)
let mixer pcm output_rate =
  { mx_pcm = pcm;
    mx_step = float_of_int sample_rate /. float_of_int output_rate;
    mx_gain_step =
      1.0 /. float_of_int (max 1 (output_rate / 10));
    mx_cursor = 0.0;
    mx_gain = 0.0 }

let mixer_next state enabled =
  let frame = int_of_float state.mx_cursor in
  if frame < 0 || frame >= Array.length state.mx_pcm then
    (0.0, 0.0)
  else
    let left, right = state.mx_pcm.(frame) in
    let next_left, next_right =
      if frame + 1 < Array.length state.mx_pcm then
        state.mx_pcm.(frame + 1)
      else (0.0, 0.0)
    in
    let fraction =
      state.mx_cursor -. float_of_int frame
    in
    state.mx_cursor <- state.mx_cursor +. state.mx_step;
    state.mx_gain <-
      (if enabled then
         min 1.0 (state.mx_gain +. state.mx_gain_step)
       else max 0.0 (state.mx_gain -. state.mx_gain_step));
    ( (left +. (next_left -. left) *. fraction) *. state.mx_gain,
      (right +. (next_right -. right) *. fraction)
      *. state.mx_gain )

(* ---- recap/film.rs ---- *)

type card = { card_title : string; card_lines : string list }

(* Film *)
type film = {
  film_cards : card list;
  film_seconds : float;
  film_cues : float array; (* 5 scene boundaries *)
}

(* quantity: thousands-separated count with the unit
   pluralised unless the count is exactly one. *)
let quantity count unit_name =
  let digits = string_of_int count in
  let len = String.length digits in
  let buf = Buffer.create (len + len / 3) in
  String.iteri
    (fun index ch ->
      if index > 0 && (len - index) mod 3 = 0 then
        Buffer.add_char buf ',';
      Buffer.add_char buf ch)
    digits;
  Printf.sprintf "%s %s%s" (Buffer.contents buf) unit_name
    (if count = 1 then "" else "s")

(* goal_time: under a minute, whole minutes, then the two
   largest units (days+hours, hours+minutes), dropping a
   zero second unit. *)
let goal_time seconds =
  let minutes = seconds / 60 in
  let hours = minutes / 60 in
  if hours >= 24 then
    let days = quantity (hours / 24) "day" in
    if hours mod 24 = 0 then days
    else days ^ " and " ^ quantity (hours mod 24) "hour"
  else if hours > 0 then
    let whole = quantity hours "hour" in
    if minutes mod 60 = 0 then whole
    else whole ^ " and " ^ quantity (minutes mod 60) "minute"
  else if minutes > 0 then quantity minutes "minute"
  else "under a minute"

(* ---- recap/history.rs ---- *)

(* Stats *)
type stats = {
  st_prompts : int;
  st_conversations : int;
  st_days : string list; (* BTreeSet<NaiveDate>, ISO dates *)
  st_longest_thread : int * int;
  st_models : (string * (string * int)) list;
  st_weekdays : int array; (* 7 *)
  st_goals : int;
  st_longest_goal : int;
  st_images : int;
  st_tools : int;
  st_agents : int;
  st_tokens : int;
}

let recap_year = 2026
let sessions_subdir = "sessions"
let archived_sessions_subdir = "archived_sessions"

type rollout_entry =
  | Entry_dir of string
  | Entry_file of string

(* visit_rollouts: depth-first over archived_sessions and
   sessions (sessions popped first), unreadable directories
   skipped, cancellation checked per directory and per
   entry; files whose path carries a thread id are visited
   and a break stops the walk with true. *)
let visit_rollouts ~home ~cancelled ~read_dir
    ~thread_id_of_path visit =
  let pending =
    ref
      [ home ^ "/" ^ archived_sessions_subdir;
        home ^ "/" ^ sessions_subdir ]
  in
  let result = ref false in
  let stop = ref false in
  while (not !stop) && !pending <> [] do
    let directory = List.hd !pending in
    pending := List.tl !pending;
    if cancelled () then stop := true
    else
      match read_dir directory with
      | None -> ()
      | Some entries ->
          List.iter
            (fun entry ->
              if not !stop then
                if cancelled () then stop := true
                else
                  match entry with
                  | Entry_dir path -> pending := path :: !pending
                  | Entry_file path ->
                      (match thread_id_of_path path with
                       | Some id ->
                           if visit path id = `Break then begin
                             result := true;
                             stop := true
                           end
                       | None -> ()))
            entries
  done;
  !result

(* should_invite: at least 10 distinct conversations on at
   least 5 distinct days of the recap year; a revert's new
   rollout for an existing conversation counts once, and the
   filename date/id must agree with the visited id. *)
let should_invite ~cancelled ~read_dir ~thread_id_of_path
    ~date_parts_of_path ~rollout_id_of_path ~home =
  let threads = Hashtbl.create 16 in
  let days = Hashtbl.create 16 in
  let year = string_of_int recap_year in
  visit_rollouts ~home ~cancelled ~read_dir ~thread_id_of_path
    (fun path id ->
      (match date_parts_of_path path with
       | Some (y, month, day)
         when y = year && rollout_id_of_path path = Some id
              && not (Hashtbl.mem threads id) ->
           Hashtbl.add threads id ();
           Hashtbl.replace days (month, day) ()
       | _ -> ());
      if Hashtbl.length threads >= 10
         && Hashtbl.length days >= 5
      then `Break
      else `Continue)

(* ---- recap/history/compact.rs ---- *)

(* Call *)
type call = { call_id : string }

(* ---- recap/ocean.rs ---- *)

let width = 320
let height = 144

(* Canvas: WIDTH*HEIGHT RGBA bytes. *)
type canvas = bytes

let canvas_create () = Bytes.make (width * height * 4) '\000'

(* bezier: cubic segments through handles in groups of four
   (stepping three), ten samples per segment after the
   shared start point. *)
let bezier handles =
  match handles with
  | [] -> []
  | first :: _ ->
      let path = ref [ first ] in
      let arr = Array.of_list handles in
      let segment = ref 0 in
      while !segment + 3 < Array.length arr do
        let p0 = arr.(!segment) in
        let p1 = arr.(!segment + 1) in
        let p2 = arr.(!segment + 2) in
        let p3 = arr.(!segment + 3) in
        for i = 1 to 10 do
          let t = float_of_int i /. 10.0 in
          let u = 1.0 -. t in
          let w0 = u *. u *. u in
          let w1 = 3.0 *. u *. u *. t in
          let w2 = 3.0 *. u *. t *. t in
          let w3 = t *. t *. t in
          path :=
            !path
            @ [ ( fst p0 *. w0 +. fst p1 *. w1 +. fst p2 *. w2
                  +. fst p3 *. w3,
                  snd p0 *. w0 +. snd p1 *. w1 +. snd p2 *. w2
                  +. snd p3 *. w3 ) ]
        done;
        segment := !segment + 3
      done;
      !path

(* ---- recap/ocean/colony.rs ---- *)

(* Picture: a borrowed pixel slice. *)
type picture = bytes

let strokes =
  [ (0.55, 0.48, -1.0); (1.37, 0.96, 0.15); (2.18, 0.79, 0.2);
    (3.01, 0.45, 1.0); (4.87, 0.54, 1.0); (5.72, 1.0, -0.12);
    (6.63, 0.84, -0.35); (7.57, 0.45, -0.7) ]

let pairs =
  [ (0.0, -2.0, 0.61); (7.0, 3.0, 0.71); (17.0, 11.8, 0.82);
    (29.0, 22.8, 0.94); (44.5, 36.2, 1.01); (64.0, 54.0, 1.07) ]

(* ---- recap/ocean/jelly.rs ---- *)

let silk = (255, 228, 181)
let pearl = (192, 225, 207)
let tuck_peak_seconds = 314.0 /. 100.0

(* ---- recap/tools.rs ---- *)

type generated_image =
  | Image_inline of string (* result payload *)
  | Image_other

(* image_succeeded: completed always counts; still
   generating counts only with a saved path and a non-empty
   inline result. *)
let image_succeeded ~status ~image ~saved_path =
  status = "completed"
  || (status = "generating" && saved_path <> None
      &&
      match image with
      | Image_inline result -> result <> ""
      | Image_other -> false)

(* ---- empty_state_animation/{renderer,sequence}.rs ---- *)

(* First three mulberry32 samples with the reference's seed
   3371. *)
let half_depth = 0.1642880353482906
let wobble = 0.11242630996974184
let grain_phase = 3.8990964158506114

let static_fade_ms = 400
let static_opacity = 0.18
(* The renderer performs two complete rotations per loop. *)
let loop_seconds = 7.2
let spin_duration_ms = 10_800

(* ---- recap/score.rs ---- *)

type voice = Floor | Wash | Silk | Mallet

(* Voice, MIDI pitch, gain, start and end in the original
   40-second score. *)
let notes =
  [ (Floor, 38, 0.67, 0.22, 10.4); (* D2 *)
    (Wash, 45, 0.58, 0.39, 11.1); (* A2 *)
    (Silk, 50, 0.6, 0.82, 10.9); (* D3 *)
    (Silk, 54, 0.46, 1.65, 9.2); (* F#3 *)
    (Silk, 57, 0.42, 2.1, 10.7); (* A3 *)
    (Silk, 64, 0.43, 2.8, 10.7); (* E4 *)
    (Mallet, 69, 0.72, 1.46, 2.9); (* A4 *)
    (Mallet, 74, 0.66, 3.53, 4.8); (* D5 *)
    (Mallet, 76, 0.49, 5.2, 6.2); (* E5 *)
    (Mallet, 78, 0.59, 7.05, 9.05); (* F#5 *)
    (Mallet, 69, 0.49, 9.62, 11.2); (* A4 *)
    (Floor, 43, 0.59, 10.1, 20.3); (* G2 *)
    (Wash, 50, 0.56, 10.3, 20.6); (* D3 *)
    (Silk, 59, 0.71, 11.2, 19.9); (* B3 *)
    (Silk, 66, 0.45, 11.7, 19.7); (* F#4 *)
    (Silk, 69, 0.36, 13.1, 19.4); (* A4 *)
    (Mallet, 71, 0.65, 12.64, 14.2); (* B4 *)
    (Mallet, 74, 0.61, 14.61, 15.97); (* D5 *)
    (Mallet, 69, 0.57, 16.64, 18.2); (* A4 *)
    (Mallet, 66, 0.48, 18.36, 20.1); (* F#4 *)
    (Floor, 45, 0.63, 19.45, 29.1); (* A2 *)
    (Wash, 52, 0.56, 19.9, 29.2); (* E3 *)
    (Silk, 54, 0.56, 20.8, 28.6); (* F#3 *)
    (Silk, 61, 0.65, 21.95, 28.45); (* C#4 *)
    (Silk, 71, 0.34, 23.6, 27.45); (* B4 *)
    (Mallet, 76, 0.67, 22.26, 24.1); (* E5 *)
    (Mallet, 81, 0.59, 24.3, 25.68); (* A5 *)
    (Mallet, 78, 0.53, 25.84, 27.43); (* F#5 *)
    (Mallet, 76, 0.49, 27.41, 28.91); (* E5 *)
    (Floor, 38, 0.54, 28.8, 37.3); (* D2 *)
    (Wash, 50, 0.61, 29.1, 37.8); (* D3 *)
    (Silk, 57, 0.51, 29.5, 37.3); (* A3 *)
    (Silk, 66, 0.51, 30.1, 37.5); (* F#4 *)
    (Silk, 64, 0.38, 32.37, 38.4); (* E4 *)
    (Mallet, 74, 0.62, 30.41, 32.36); (* D5 *)
    (Mallet, 71, 0.56, 32.71, 34.14); (* B4 *)
    (Mallet, 69, 0.48, 34.47, 36.1); (* A4 *)
    (Mallet, 66, 0.47, 36.6, 38.4) (* F#4 *) ]

let arc =
  [ (0.0, 0.0); (2.9, 0.78); (11.5, 0.89); (17.1, 0.95);
    (20.8, 0.86); (25.2, 1.17); (29.5, 0.97); (33.4, 0.83);
    (38.1, 0.52); (40.0, 0.0) ]

let score_ease t =
  let x = max 0.0 (min 1.0 t) in
  x *. x *. (3.0 -. 2.0 *. x)

let score_at seconds =
  int_of_float
    (Float.round (seconds *. float_of_int sample_rate))

(* compose: "Light Through Water" -- the original 40-second
   score retimed piecewise-linearly onto the five scene cues
   (original boundaries 0/12.6/24.3/32.7/40).  Each note is
   a drifting harmonic stack with a smoothstep attack/release
   envelope (Mallet also decays exponentially), constant-
   power panned (Floor centred), sent to a room bus that
   returns as ten cross-channel echoes; the ARC loudness
   curve and +2.3dB master gain finish the mix. *)
let compose cues =
  let original = [| 0.0; 12.6; 24.3; 32.7; 40.0 |] in
  let retime t =
    let i = ref 0 in
    while !i < 4 && original.(!i + 1) < t do incr i done;
    cues.(!i)
    +. (cues.(!i + 1) -. cues.(!i))
       *. (t -. original.(!i))
       /. (original.(!i + 1) -. original.(!i))
  in
  let frames = score_at cues.(4) in
  let mix = Array.make frames (0.0, 0.0) in
  let room = Array.make frames (0.0, 0.0) in
  let tau = 2.0 *. Float.pi in
  List.iteri
    (fun index (voice, pitch, gain, on, off) ->
      let attack, release, level, tone, send, upper =
        match voice with
        | Floor -> (2.4, 3.1, 0.061, 0.17, 0.15, 0.0)
        | Wash -> (2.25, 2.8, 0.03, 0.12, 0.42, 0.0)
        | Silk -> (1.9, 3.5, 0.027, 0.28, 0.44, 0.14)
        | Mallet -> (0.16, 2.3, 0.035, 0.34, 0.38, 0.18)
      in
      let start = retime on in
      let held = retime off -. start in
      let pan =
        if voice = Floor then 0.0
        else 0.55 *. sin (float_of_int index *. 2.4 +. 0.3)
      in
      let omega =
        tau *. 440.0
        *. (2.0 ** ((float_of_int pitch -. 69.0) /. 12.0))
      in
      let angle = (pan +. 1.0) *. tau /. 8.0 in
      let gain_l = cos angle in
      let gain_r = sin angle in
      let first = score_at start in
      let count =
        min (score_at (held +. release)) (frames - first)
      in
      for i = 0 to count - 1 do
        let t = float_of_int i /. float_of_int sample_rate in
        let drift =
          0.17 *. sin (tau *. 0.16 *. t +. float_of_int index)
          +. 0.26 *. sin (tau *. 0.047 *. t +. start)
        in
        let phase = omega *. t +. drift in
        let body =
          0.8 *. sin phase
          +. tone *. sin (2.0 *. phase +. 0.4)
          +. 0.18 *. sin (phase +. omega *. 0.0017 *. t +. 0.7)
          +. upper *. sin (3.0 *. phase -. 0.23)
        in
        let envelope =
          score_ease (t /. min attack (held *. 0.64))
          *. (1.0 -. score_ease ((t -. held) /. release))
        in
        let decay =
          if voice = Mallet then exp (-.t /. 2.6) else 1.0
        in
        let sample = body *. envelope *. decay *. gain *. level in
        let ml, mr = mix.(first + i) in
        mix.(first + i) <-
          (ml +. gain_l *. sample, mr +. gain_r *. sample);
        let rl, rr = room.(first + i) in
        room.(first + i) <-
          ( rl +. send *. gain_l *. sample,
            rr +. send *. gain_r *. sample )
      done)
    notes;
  for echo = 1 to 10 do
    let gain = 0.39 *. (0.75 ** float_of_int (echo - 1)) in
    let delays =
      [ 0.089 *. float_of_int echo;
        0.101 *. float_of_int echo +. 0.013 ]
    in
    List.iteri
      (fun channel delay ->
        let skip = score_at delay in
        for dst = skip to frames - 1 do
          let src = room.(dst - skip) in
          let source =
            if (channel + echo) mod 2 = 0 then fst src else snd src
          in
          let ml, mr = mix.(dst) in
          mix.(dst) <-
            (if channel = 0 then (ml +. gain *. source, mr)
             else (ml, mr +. gain *. source))
        done)
      delays
  done;
  let master = 10.0 ** (2.3 /. 20.0) in
  let rec apply_arc = function
    | (t0, g0) :: ((t1, g1) :: _ as rest) ->
        let start = score_at (retime t0) in
        let stop = score_at (retime t1) in
        for i = start to min stop frames - 1 do
          let t =
            score_ease
              (float_of_int (i - start)
               /. float_of_int (stop - start))
          in
          let gain = master *. (g0 +. (g1 -. g0) *. t) in
          let ml, mr = mix.(i) in
          mix.(i) <- (ml *. gain, mr *. gain)
        done;
        apply_arc rest
    | _ -> ()
  in
  apply_arc arc;
  mix
