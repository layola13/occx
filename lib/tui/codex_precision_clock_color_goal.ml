(* Precision corners III + crate goldens, round 14.

   clock_format.rs (locale detection precedence, strftime
   and native pattern parsers), color.rs (luma threshold,
   blend truncation, CIE76 perceptual distance),
   goal_display.rs (elapsed formatting, status labels,
   usage summary), token_usage.rs (baseline percent,
   blended totals, Display) and status/helpers.rs
   format_tokens_compact (promotion thresholds, decimal
   tiers, trailing-zero stripping) -- each as executable
   functions plus boundary predicates, with deciding
   goldens for the locale/crate surfaces that cannot be
   settled locally under the hard rule.

   ococ reuse (header-named, no dune dep per CONTRACT
   section 6): ococ tui_util/status rendering are wiring
   targets; none of these exact thresholds exist in ococ.
   Estimate: 0 lines moved. *)

(* ---- clock format ---- *)

type clock_format = Twelve_hour | Twenty_four_hour

let date_time_format = function
  | Twelve_hour -> "%b %-d %-I:%M %p"
  | Twenty_four_hour -> "%b %-d %H:%M"

let time_format = function
  | Twelve_hour -> "%-I:%M %p"
  | Twenty_four_hour -> "%H:%M"

(* system(): detected once (OnceLock), unknown preserves
   12-hour, detection never changes process locale, views
   capture the preference. *)
let system_format detected =
  match detected with Some f -> f | None -> Twelve_hour

(* Linux locale source: first non-empty of LC_ALL,
   LC_TIME, LANG.  Empty values are skipped, not treated
   as the C locale. *)
let time_locale ~lc_all ~lc_time ~lang =
  let pick = function Some v when v <> "" -> Some v | _ -> None in
  match pick lc_all with
  | Some _ as v -> v
  | None -> ( match pick lc_time with Some _ as v -> v | None -> pick lang)

(* C/POSIX spellings are 24-hour outright; other locales
   go through newlocale+nl_langinfo(T_FMT) on glibc, and
   are unknown (None) on musl/bionic rather than trusting
   a C-pattern fallback.  Non-UTF8 locale is unknown. *)
let detect_time_locale_c locale =
  match locale with
  | "C" | "POSIX" | "C.UTF-8" | "C.utf8" -> Some Twenty_four_hour
  | _ -> None

(* parse_strftime: scan %-directives; flags _ - 0 ^ # and
   digits, then one E/O modifier, are skipped.  I/l/r mark
   twelve, H/k/R/T mark twenty-four, % M S p P Z z n t are
   neutral, ANY other directive (incl. %X/%c, never
   recursed) or a trailing bare % makes the whole pattern
   unknown.  Both marks, or neither, is unknown. *)
let parse_strftime pattern =
  let n = String.length pattern in
  let rec loop i twelve twenty_four =
    if i >= n then
      match (twelve, twenty_four) with
      | true, false -> Some Twelve_hour
      | false, true -> Some Twenty_four_hour
      | _ -> None
    else if pattern.[i] <> '%' then loop (i + 1) twelve twenty_four
    else
      let rec flags j =
        if j < n
           && (match pattern.[j] with
               | '_' | '-' | '0' | '^' | '#' -> true
               | c -> c >= '0' && c <= '9')
        then flags (j + 1)
        else j
      in
      let j = flags (i + 1) in
      let j =
        if j < n && (pattern.[j] = 'E' || pattern.[j] = 'O') then j + 1 else j
      in
      if j >= n then None
      else
        match pattern.[j] with
        | 'I' | 'l' | 'r' -> loop (j + 1) true twenty_four
        | 'H' | 'k' | 'R' | 'T' -> loop (j + 1) twelve true
        | '%' | 'M' | 'S' | 'p' | 'P' | 'Z' | 'z' | 'n' | 't' ->
            loop (j + 1) twelve twenty_four
        | _ -> None
  in
  loop 0 false false

(* parse_native_pattern (macOS template "j" symbols hHKk,
   windows LOCALE_SSHORTTIME symbols hH): apostrophe
   toggles quoting (doubled apostrophe = literal, state
   restored), quoted hour letters do not count, ';' stops
   the scan (windows lists the preferred pattern first),
   h/K twelve, H/k twenty-four.  Ending still quoted, or
   both/neither marks, is unknown.  An hour symbol
   outside the caller's set is ignored, not an error. *)
let parse_native_pattern pattern hour_symbols =
  let n = String.length pattern in
  let rec loop i quoted twelve twenty_four =
    if i >= n then
      match (quoted, twelve, twenty_four) with
      | false, true, false -> Some Twelve_hour
      | false, false, true -> Some Twenty_four_hour
      | _ -> None
    else
      let c = pattern.[i] in
      if c = '\'' then loop (i + 1) (not quoted) twelve twenty_four
      else if quoted then loop (i + 1) quoted twelve twenty_four
      else if c = ';' then loop n quoted twelve twenty_four
      else if String.contains hour_symbols c then
        match c with
        | 'h' | 'K' -> loop (i + 1) quoted true twenty_four
        | 'H' | 'k' -> loop (i + 1) quoted twelve true
        | _ -> None
      else loop (i + 1) quoted twelve twenty_four
  in
  loop 0 false false false

let macos_hour_symbols = "hHKk"
let windows_hour_symbols = "hH"

(* ---- color ---- *)

type rgb = int * int * int

(* is_light: Rec.601 luma, strictly greater than 128.
   Pure 128-grey is dark; the boundary is not >=. *)
let luma (r, g, b) =
  0.299 *. float_of_int r +. 0.587 *. float_of_int g
  +. 0.114 *. float_of_int b

let is_light bg = luma bg > 128.0

(* blend: per-channel fg*alpha + bg*(1-alpha), truncated
   toward zero by the as-u8 cast (never rounded).  Alpha
   outside [0,1] is not clamped upstream; the cast
   saturates in Rust, modelled here by clamping the
   truncated value into 0..255. *)
let blend_channel fg bg alpha =
  let v =
    int_of_float (float_of_int fg *. alpha +. float_of_int bg *. (1.0 -. alpha))
  in
  max 0 (min 255 v)

let blend (fr, fg, fb) (br, bg, bb) alpha =
  ( blend_channel fr br alpha,
    blend_channel fg bg alpha,
    blend_channel fb bb alpha )

(* perceptual_distance: CIE76 in Lab space.  sRGB
   linearization threshold 0.04045 (<= takes the linear
   segment), XYZ matrix rows as upstream, D65 white
   (0.95047, 1, 1.08883), Lab f(t) cube-root above
   0.008856 else 7.787t + 16/116.  f32 upstream; f64
   here, deciding golden registered for bit-exactness. *)
let srgb_to_linear c =
  let c = float_of_int c /. 255.0 in
  if c <= 0.04045 then c /. 12.92 else ((c +. 0.055) /. 1.055) ** 2.4

let rgb_to_xyz (r, g, b) =
  let r = srgb_to_linear r and g = srgb_to_linear g and b = srgb_to_linear b in
  ( r *. 0.4124 +. g *. 0.3576 +. b *. 0.1805,
    r *. 0.2126 +. g *. 0.7152 +. b *. 0.0722,
    r *. 0.0193 +. g *. 0.1192 +. b *. 0.9505 )

let xyz_to_lab (x, y, z) =
  let f t = if t > 0.008856 then t ** (1.0 /. 3.0) else 7.787 *. t +. 16.0 /. 116.0 in
  let fx = f (x /. 0.95047) and fy = f (y /. 1.0) and fz = f (z /. 1.08883) in
  (116.0 *. fy -. 16.0, 500.0 *. (fx -. fy), 200.0 *. (fy -. fz))

let perceptual_distance a b =
  let l1, a1, b1 = xyz_to_lab (rgb_to_xyz a) in
  let l2, a2, b2 = xyz_to_lab (rgb_to_xyz b) in
  let dl = l1 -. l2 and da = a1 -. a2 and db = b1 -. b2 in
  sqrt (dl *. dl +. da *. da +. db *. db)

(* ---- goal display ---- *)

let goal_usage = "Usage: /goal [<objective>|clear|edit|pause|resume]"

(* format_goal_elapsed_seconds: negative clamps to 0;
   <60s seconds, <60m whole minutes (seconds dropped),
   hours with remaining minutes (omitted when zero),
   >=24h always "Dd Hh Mm" even when H/M are zero. *)
let format_goal_elapsed_seconds seconds =
  let seconds = max 0 seconds in
  if seconds < 60 then Printf.sprintf "%ds" seconds
  else
    let minutes = seconds / 60 in
    if minutes < 60 then Printf.sprintf "%dm" minutes
    else
      let hours = minutes / 60 and rem = minutes mod 60 in
      if hours >= 24 then
        Printf.sprintf "%dd %dh %dm" (hours / 24) (hours mod 24) rem
      else if rem = 0 then Printf.sprintf "%dh" hours
      else Printf.sprintf "%dh %dm" hours rem

type goal_status =
  | Active
  | Paused
  | Blocked
  | Usage_limited
  | Budget_limited
  | Complete

let goal_status_label = function
  | Active -> "active"
  | Paused -> "paused"
  | Blocked -> "stalled"
  | Usage_limited -> "usage limited"
  | Budget_limited -> "limited by budget"
  | Complete -> "complete"

(* ---- compact token format ---- *)

(* format_tokens_compact: negatives clamp to 0, 0 is "0",
   <1000 verbatim.  Promotion thresholds sit 500 below
   each power (999_500 -> M, not 1000K): a value that
   would round to 1000 in the smaller unit promotes.
   Decimals by scaled magnitude: <10 two, <100 one, else
   zero.  Trailing zeros then a bare dot are stripped,
   so 50_000 is "50K" and 63_876 is "63.9K".  Rounding
   is format!'s round-half-to-even on the exact binary
   value; Printf %.*f matches for these magnitudes. *)
let format_tokens_compact value =
  let value = max 0 value in
  if value < 1000 then string_of_int value
  else
    let vf = float_of_int value in
    let scaled, suffix =
      if value >= 999_500_000_000 then (vf /. 1_000_000_000_000.0, "T")
      else if value >= 999_500_000 then (vf /. 1_000_000_000.0, "B")
      else if value >= 999_500 then (vf /. 1_000_000.0, "M")
      else (vf /. 1_000.0, "K")
    in
    let decimals = if scaled < 10.0 then 2 else if scaled < 100.0 then 1 else 0 in
    let formatted = Printf.sprintf "%.*f" decimals scaled in
    let formatted =
      if String.contains formatted '.' then
        let rec strip s =
          let n = String.length s in
          if n > 0 && s.[n - 1] = '0' then strip (String.sub s 0 (n - 1))
          else s
        in
        let s = strip formatted in
        let n = String.length s in
        if n > 0 && s.[n - 1] = '.' then String.sub s 0 (n - 1) else s
      else formatted
    in
    formatted ^ suffix

(* goal_usage_summary: Objective always; Time only when
   time_used_seconds > 0; Tokens only with a budget;
   parts joined by single spaces, Time/Tokens end in '.'. *)
let goal_usage_summary ~objective ~time_used_seconds ~token_budget ~tokens_used =
  let parts = [ "Objective: " ^ objective ] in
  let parts =
    if time_used_seconds > 0 then
      parts @ [ "Time: " ^ format_goal_elapsed_seconds time_used_seconds ^ "." ]
    else parts
  in
  let parts =
    match token_budget with
    | Some budget ->
        parts
        @ [ Printf.sprintf "Tokens: %s/%s." (format_tokens_compact tokens_used)
              (format_tokens_compact budget) ]
    | None -> parts
  in
  String.concat " " parts

(* ---- token usage ---- *)

let baseline_tokens = 12_000

type token_usage = {
  input_tokens : int;
  cached_input_tokens : int;
  cache_write_input_tokens : int;
  output_tokens : int;
  reasoning_output_tokens : int;
  total_tokens : int;
}

let token_usage_zero =
  { input_tokens = 0; cached_input_tokens = 0; cache_write_input_tokens = 0;
    output_tokens = 0; reasoning_output_tokens = 0; total_tokens = 0 }

(* is_zero looks at total only.  cached clamps at 0,
   non-cached is input minus clamped cached clamped at
   0, blended is non-cached + clamped output (cache-write
   tokens never enter any of these). *)
let is_zero u = u.total_tokens = 0
let cached_input u = max 0 u.cached_input_tokens
let non_cached_input u = max 0 (u.input_tokens - cached_input u)
let blended_total u = max 0 (non_cached_input u + max 0 u.output_tokens)
let tokens_in_context_window u = u.total_tokens

(* percent_of_context_window_remaining: window at or
   below the 12_000 baseline is 0 (not 100); used is
   total minus baseline clamped at 0, remaining is
   effective minus used clamped at 0, percent rounds
   (half away from zero via f64::round) and clamps
   0..100. *)
let percent_remaining u context_window =
  if context_window <= baseline_tokens then 0
  else
    let effective = context_window - baseline_tokens in
    let used = max 0 (tokens_in_context_window u - baseline_tokens) in
    let remaining = max 0 (effective - used) in
    let pct = float_of_int remaining /. float_of_int effective *. 100.0 in
    let rounded = int_of_float (floor (pct +. 0.5)) in
    max 0 (min 100 rounded)

(* format_with_separators (protocol num_format): comma
   grouping, sign preserved. *)
let format_with_separators value =
  let sign = if value < 0 then "-" else "" in
  let digits = string_of_int (abs value) in
  let n = String.length digits in
  let buf = Buffer.create (n + n / 3 + 1) in
  Buffer.add_string buf sign;
  for i = 0 to n - 1 do
    if i > 0 && (n - i) mod 3 = 0 then Buffer.add_char buf ',';
    Buffer.add_char buf digits.[i]
  done;
  Buffer.contents buf

(* Display: total is the BLENDED total, input is
   non-cached, cached suffix only when cached > 0,
   output is the raw output_tokens (unclamped), reasoning
   suffix only when > 0. *)
let token_usage_display u =
  Printf.sprintf "Token usage: total=%s input=%s%s output=%s%s"
    (format_with_separators (blended_total u))
    (format_with_separators (non_cached_input u))
    (if cached_input u > 0 then
       Printf.sprintf " (+ %s cached)" (format_with_separators (cached_input u))
     else "")
    (format_with_separators u.output_tokens)
    (if u.reasoning_output_tokens > 0 then
       Printf.sprintf " (reasoning %s)"
         (format_with_separators u.reasoning_output_tokens)
     else "")

(* ---- boundary predicates ---- *)

let corner_clock_strftime =
  parse_strftime "%H:%M:%S" = Some Twenty_four_hour
  && parse_strftime "%-I:%M %p" = Some Twelve_hour
  && parse_strftime "%r" = Some Twelve_hour
  && parse_strftime "%T" = Some Twenty_four_hour
  && parse_strftime "%X" = None
  && parse_strftime "%H %I" = None
  && parse_strftime "%M:%S" = None
  && parse_strftime "%" = None
  && parse_strftime "%%H" = None (* %% neutral, H literal *)
  && parse_strftime "%OH" = Some Twenty_four_hour
  && parse_strftime "%_5k" = Some Twenty_four_hour

let corner_clock_native =
  parse_native_pattern "h:mm a" macos_hour_symbols = Some Twelve_hour
  && parse_native_pattern "HH:mm" windows_hour_symbols = Some Twenty_four_hour
  && parse_native_pattern "'h' HH" windows_hour_symbols = Some Twenty_four_hour
  && parse_native_pattern "h:mm;HH:mm" windows_hour_symbols = Some Twelve_hour
  && parse_native_pattern "h:mm" windows_hour_symbols = Some Twelve_hour
  && parse_native_pattern "'h:mm" windows_hour_symbols = None
  && parse_native_pattern "mm:ss" windows_hour_symbols = None
  && parse_native_pattern "K:mm" windows_hour_symbols = None
    (* K outside the windows symbol set: ignored, neither mark *)

let corner_color =
  (not (is_light (128, 128, 128)))
  && is_light (129, 129, 129)
  && blend (255, 255, 255) (0, 0, 0) 0.5 = (127, 127, 127)
    (* 127.5 truncates, never rounds to 128 *)
  && blend (10, 20, 30) (200, 210, 220) 1.0 = (10, 20, 30)
  && blend (10, 20, 30) (200, 210, 220) 0.0 = (200, 210, 220)
  && perceptual_distance (0, 0, 0) (0, 0, 0) = 0.0
  && perceptual_distance (255, 255, 255) (0, 0, 0) > 99.0
  && perceptual_distance (255, 0, 0) (0, 255, 0)
     = perceptual_distance (0, 255, 0) (255, 0, 0)

let corner_goal_elapsed =
  format_goal_elapsed_seconds (-5) = "0s"
  && format_goal_elapsed_seconds 59 = "59s"
  && format_goal_elapsed_seconds 60 = "1m"
  && format_goal_elapsed_seconds 3599 = "59m"
  && format_goal_elapsed_seconds 3600 = "1h"
  && format_goal_elapsed_seconds (90 * 60) = "1h 30m"
  && format_goal_elapsed_seconds (24 * 3600 - 1) = "23h 59m"
  && format_goal_elapsed_seconds (24 * 3600) = "1d 0h 0m"

let corner_tokens_compact =
  format_tokens_compact 0 = "0"
  && format_tokens_compact (-100) = "0"
  && format_tokens_compact 999 = "999"
  && format_tokens_compact 1000 = "1K"
  && format_tokens_compact 50_000 = "50K"
  && format_tokens_compact 63_876 = "63.9K"
  && format_tokens_compact 999_499 = "999K"
  && format_tokens_compact 999_500 = "1M"
  && format_tokens_compact 1_500_000 = "1.5M"

let corner_percent_remaining =
  let u total = { token_usage_zero with total_tokens = total } in
  percent_remaining (u 0) baseline_tokens = 0
  && percent_remaining (u 0) (baseline_tokens + 100) = 100
  && percent_remaining (u baseline_tokens) 112_000 = 100
  && percent_remaining (u 112_000) 112_000 = 0
  && percent_remaining (u 200_000) 112_000 = 0
  && percent_remaining (u 62_000) 112_000 = 50

(* ---- deciding goldens (registered, not run) ---- *)

type golden_case = {
  id : string;
  source : string;
  probe : string;
  pinned : string;
  alternative : string;
}

let golden_cases =
  [ { id = "clock-glibc-tfmt";
      source = "crate/host data (glibc nl_langinfo)";
      probe = "en_US.UTF-8 and de_DE.UTF-8 T_FMT patterns";
      pinned = "en_US twelve, de_DE twenty-four via parse_strftime";
      alternative = "pattern contains %X or both marks -> unknown -> 12h" };
    { id = "clock-musl-unknown";
      source = "oracle on musl build";
      probe = "de_DE locale on musl";
      pinned = "unknown, 12-hour output";
      alternative = "C-pattern fallback read as 24-hour" };
    { id = "color-perceptual-f32";
      source = "upstream unit test / oracle";
      probe = "perceptual_distance over theme palette pairs";
      pinned = "f64 transcription within f32 rounding of upstream";
      alternative = "threshold ordering flips for near-equal pairs" };
    { id = "tokens-compact-half-even";
      source = "upstream snapshot";
      probe = "scaled values landing on exact .x5 boundaries";
      pinned = "round-half-to-even on binary value";
      alternative = "round-half-away-from-zero" };
    { id = "percent-remaining-half";
      source = "upstream unit test";
      probe = "remaining/effective = 0.5 percent exactly";
      pinned = "f64::round half away from zero -> 1";
      alternative = "banker's rounding -> 0" } ]

let golden_ids_unique =
  let ids = List.map (fun c -> c.id) golden_cases in
  List.length ids = List.length (List.sort_uniq compare ids)
