(* Round 19 T1 config: toml crate Datetime exact body,
   closing the round-18 remaining long tail item
   "toml Datetime Display normalization spellings and
   fingerprint byte identity (cfg-51/cfg-52)" on the
   semantic side.  Round 18 (Codex_config_fingerprint_precision)
   transcribed version_for_toml precisely except that the
   Datetime value inside the private-key map was the
   original occx token verbatim, with
   datetime_display_needs_normalization flagging the
   spellings upstream rewrites.  Upstream fingerprint.rs
   (72 lines at 52baeae) serializes toml::Value through
   serde_json::to_value; the toml crate's Datetime
   Serialize emits the private single-key map whose value
   is the Datetime Display string, i.e. the parsed
   date/time/offset re-rendered canonically, not the
   source token.  This module transcribes that parse +
   Display pair (toml_datetime crate semantics as pinned
   by the 52baeae Cargo.lock) and re-issues the canonical
   JSON / version_for_toml bodies over it, so a layer
   written with a lowercase t/z, a space separator or
   fractional trailing zeros fingerprints identically to
   the same layer written canonically, as upstream.

   Datetime grammar (RFC 3339 profile used by TOML):
   - offset date-time: full-date (T|t|space) partial-time
     time-offset, where time-offset is Z|z or
     sign time-hour ":" time-minute;
   - local date-time: full-date (T|t|space) partial-time;
   - local date: full-date alone;
   - local time: partial-time alone;
   full-date is 4DIGIT "-" 2DIGIT "-" 2DIGIT with a real
   calendar day (leap years by the Gregorian rule);
   partial-time is 2DIGIT ":" 2DIGIT ":" 2DIGIT with an
   optional "." 1*DIGIT fractional second.  Seconds are
   mandatory in TOML (no HH:MM form), leap second 60 is
   rejected, hour is 00-23, minute/second 00-59, offset
   hour 00-23 and offset minute 00-59.  The fractional
   part is stored as nanoseconds: digits past the ninth
   are truncated (not rounded), missing digits are
   zero-padded on the right.

   Display (toml_datetime Datetime Display): date as
   %04d-%02d-%02d, time as %02d:%02d:%02d, joined by an
   uppercase T when both are present; the fractional
   second is omitted when nanoseconds are zero, else
   printed as "." followed by the 9-digit nanosecond
   value with trailing zeros trimmed; the offset is "Z"
   for the Z form, else sign + %02d:%02d of the offset
   magnitude.  A zero numeric offset (+00:00 / -00:00)
   stays numeric: only the Z form renders as Z, because
   the crate stores Offset::Z separately from
   Offset::Custom(minutes).  Whether the pinned crate
   trims fractional trailing zeros in one step or in
   millisecond/microsecond groups is registered pending
   (cfg-73 / r19-datetime-fraction-groups); the trim-all
   reading here matches the round-18 flag predicate.

   No network, no debugging (hard instruction to
   2026-12-24 07:36 CST).  Registration only for the
   differential items; nothing here runs a comparison.

   Reuse (iron rule, copy-style; config links only
   unix/str, never ocaml_opencode_lib): canonical JSON
   escape/sort/dedup and the private datetime key from
   Codex_config_fingerprint_precision, SHA-256 from
   Codex_config_layer_stack_state (carried sqrequest lineage),
   ryu/zmij digits from Codex_config_ecma_regexp_json_rendering (ococ
   lib/json.ml lineage).  ococ has no toml Datetime
   parse/Display body; that body is new, transcribed
   from the toml crate semantics upstream depends on. *)

module T = Codex_toml
module State = Codex_config_layer_stack_state
module Effects = Codex_config_ecma_regexp_json_rendering
module FingerprintPrecision = Codex_config_fingerprint_precision

let datetime19_coverage =
  [ ("toml Datetime parse",
     "offset/local datetime, local date, local time");
    ("toml Datetime Display",
     "canonical T/Z, fractional trim, numeric zero offset");
    ("calendar validation",
     "Gregorian leap rule, month lengths, field ranges");
    ("fractional seconds",
     "nanosecond store, truncate past 9 digits");
    ("canonical JSON v19",
     "private-key map over Display, not source token");
    ("version_for_toml v19",
     "sha256 over v19 canonical bytes");
    ("divergence vs round 18",
     "token-verbatim vs Display-normalized classifier");
    ("epoch conversion",
     "days-from-civil, offset shift, weekday") ]

(* ---------- types (toml_datetime shapes) ---------- *)

type toml_date = { td_year : int; td_month : int; td_day : int }

type toml_time = {
  tt_hour : int;
  tt_minute : int;
  tt_second : int;
  tt_nanosecond : int;
}

(* Offset::Z is distinct from Offset::Custom(0): the
   former Displays as Z, the latter as +00:00. *)
type toml_offset = Offset_z | Offset_custom of int (* minutes *)

type toml_datetime = {
  tdt_date : toml_date option;
  tdt_time : toml_time option;
  tdt_offset : toml_offset option;
}

type datetime_kind19 =
  | Kind_offset_datetime
  | Kind_local_datetime
  | Kind_local_date
  | Kind_local_time

let datetime_kind19 dt =
  match (dt.tdt_date, dt.tdt_time, dt.tdt_offset) with
  | Some _, Some _, Some _ -> Kind_offset_datetime
  | Some _, Some _, None -> Kind_local_datetime
  | Some _, None, None -> Kind_local_date
  | None, Some _, None -> Kind_local_time
  | _ -> Kind_local_datetime (* unreachable by construction *)

let datetime_kind19_to_string = function
  | Kind_offset_datetime -> "offset date-time"
  | Kind_local_datetime -> "local date-time"
  | Kind_local_date -> "local date"
  | Kind_local_time -> "local time"

(* ---------- calendar facts ---------- *)

let is_leap_year year =
  year mod 4 = 0 && (year mod 100 <> 0 || year mod 400 = 0)

let days_in_month ~year ~month =
  match month with
  | 1 | 3 | 5 | 7 | 8 | 10 | 12 -> 31
  | 4 | 6 | 9 | 11 -> 30
  | 2 -> if is_leap_year year then 29 else 28
  | _ -> 0

let valid_date date =
  date.td_year >= 0 && date.td_year <= 9999
  && date.td_month >= 1 && date.td_month <= 12
  && date.td_day >= 1
  && date.td_day
     <= days_in_month ~year:date.td_year ~month:date.td_month

let valid_time time =
  time.tt_hour >= 0 && time.tt_hour <= 23
  && time.tt_minute >= 0 && time.tt_minute <= 59
  && time.tt_second >= 0 && time.tt_second <= 59
  && time.tt_nanosecond >= 0 && time.tt_nanosecond <= 999_999_999

(* Offset minutes come from sign HH:MM with HH 00-23 and
   MM 00-59, so the stored magnitude caps at 23*60+59. *)
let valid_offset = function
  | Offset_z -> true
  | Offset_custom minutes -> minutes >= -1439 && minutes <= 1439

let valid_datetime dt =
  (match dt.tdt_date with None -> true | Some d -> valid_date d)
  && (match dt.tdt_time with
      | None -> true
      | Some t -> valid_time t)
  && (match dt.tdt_offset with
      | None -> true
      | Some o -> valid_offset o)
  &&
  match (dt.tdt_date, dt.tdt_time, dt.tdt_offset) with
  | Some _, Some _, _ -> true
  | Some _, None, None -> true
  | None, Some _, None -> true
  | _ -> false

(* ---------- parse ---------- *)

type datetime_parse_error =
  | Parse_empty
  | Parse_bad_date of string
  | Parse_bad_time of string
  | Parse_bad_offset of string
  | Parse_bad_separator of char
  | Parse_trailing of string
  | Parse_invalid_date of toml_date
  | Parse_invalid_time of toml_time
  | Parse_invalid_offset of int * int

let datetime_parse_error_to_string = function
  | Parse_empty -> "empty datetime"
  | Parse_bad_date s -> "invalid date: " ^ s
  | Parse_bad_time s -> "invalid time: " ^ s
  | Parse_bad_offset s -> "invalid offset: " ^ s
  | Parse_bad_separator c ->
      Printf.sprintf "invalid date-time separator: %c" c
  | Parse_trailing s -> "trailing characters: " ^ s
  | Parse_invalid_date d ->
      Printf.sprintf "date out of range: %04d-%02d-%02d" d.td_year
        d.td_month d.td_day
  | Parse_invalid_time t ->
      Printf.sprintf "time out of range: %02d:%02d:%02d" t.tt_hour
        t.tt_minute t.tt_second
  | Parse_invalid_offset (h, m) ->
      Printf.sprintf "offset out of range: %02d:%02d" h m

let is_digit c = c >= '0' && c <= '9'

(* Fixed-width digit run: exactly [width] digits at [pos],
   returning the value and the next position. *)
let digits_at s pos width =
  let n = String.length s in
  if pos + width > n then None
  else
    let rec loop i acc =
      if i = width then Some acc
      else
        let c = s.[pos + i] in
        if is_digit c then
          loop (i + 1) ((acc * 10) + (Char.code c - Char.code '0'))
        else None
    in
    loop 0 0

let char_at s pos expected =
  pos < String.length s && s.[pos] = expected

(* full-date at [pos]: YYYY-MM-DD, 10 chars. *)
let parse_date_at s pos =
  match
    ( digits_at s pos 4,
      digits_at s (pos + 5) 2,
      digits_at s (pos + 8) 2 )
  with
  | Some year, Some month, Some day
    when char_at s (pos + 4) '-' && char_at s (pos + 7) '-' ->
      let date = { td_year = year; td_month = month; td_day = day } in
      if valid_date date then Ok (date, pos + 10)
      else Error (Parse_invalid_date date)
  | _ -> Error (Parse_bad_date s)

(* Fractional second digits -> nanoseconds: right-pad to
   9 digits, truncate past 9 (toml_datetime stores u32
   nanoseconds; extra precision is dropped, not rounded).
   Returns nanoseconds, digit count and next position. *)
let parse_fraction_at s pos =
  let n = String.length s in
  let stop = ref pos in
  while !stop < n && is_digit s.[!stop] do
    incr stop
  done;
  let count = !stop - pos in
  if count = 0 then None
  else
    let kept = min count 9 in
    let value = ref 0 in
    for i = 0 to kept - 1 do
      value :=
        (!value * 10) + (Char.code s.[pos + i] - Char.code '0')
    done;
    for _ = kept to 8 do
      value := !value * 10
    done;
    Some (!value, count, !stop)

(* partial-time at [pos]: HH:MM:SS[.fraction]. *)
let parse_time_at s pos =
  match
    ( digits_at s pos 2,
      digits_at s (pos + 3) 2,
      digits_at s (pos + 6) 2 )
  with
  | Some hour, Some minute, Some second
    when char_at s (pos + 2) ':' && char_at s (pos + 5) ':' ->
      let base =
        { tt_hour = hour; tt_minute = minute; tt_second = second;
          tt_nanosecond = 0 }
      in
      if not (valid_time base) then Error (Parse_invalid_time base)
      else if char_at s (pos + 8) '.' then
        match parse_fraction_at s (pos + 9) with
        | Some (nanosecond, _, next) ->
            Ok ({ base with tt_nanosecond = nanosecond }, next)
        | None -> Error (Parse_bad_time s)
      else Ok (base, pos + 8)
  | _ -> Error (Parse_bad_time s)

(* time-offset at [pos]: Z|z|sign HH:MM. *)
let parse_offset_at s pos =
  let n = String.length s in
  if pos >= n then Error (Parse_bad_offset s)
  else
    match s.[pos] with
    | 'Z' | 'z' -> Ok (Offset_z, pos + 1)
    | ('+' | '-') as sign -> (
        match (digits_at s (pos + 1) 2, digits_at s (pos + 4) 2) with
        | Some hour, Some minute when char_at s (pos + 3) ':' ->
            if hour > 23 || minute > 59 then
              Error (Parse_invalid_offset (hour, minute))
            else
              let magnitude = (hour * 60) + minute in
              let minutes =
                if sign = '-' then -magnitude else magnitude
              in
              Ok (Offset_custom minutes, pos + 6)
        | _ -> Error (Parse_bad_offset s))
    | _ -> Error (Parse_bad_offset s)

(* Whole-token parse.  Shape dispatch mirrors the crate:
   a token with '-' in the date position parses as a date
   first; a token with ':' in the time position parses as
   a local time.  The date-time separator is T, t or a
   single space (TOML allows the space form); anything
   else after a bare date is trailing input. *)
let parse_datetime token =
  let n = String.length token in
  if n = 0 then Error Parse_empty
  else if n >= 3 && token.[2] = ':' then
    (* local time *)
    match parse_time_at token 0 with
    | Error e -> Error e
    | Ok (time, next) ->
        if next <> n then
          Error (Parse_trailing (String.sub token next (n - next)))
        else
          Ok
            { tdt_date = None; tdt_time = Some time;
              tdt_offset = None }
  else
    match parse_date_at token 0 with
    | Error e -> Error e
    | Ok (date, next) ->
        if next = n then
          Ok
            { tdt_date = Some date; tdt_time = None;
              tdt_offset = None }
        else
          let separator = token.[next] in
          if separator <> 'T' && separator <> 't' && separator <> ' '
          then Error (Parse_bad_separator separator)
          else
            match parse_time_at token (next + 1) with
            | Error e -> Error e
            | Ok (time, after_time) ->
                if after_time = n then
                  Ok
                    { tdt_date = Some date; tdt_time = Some time;
                      tdt_offset = None }
                else
                  match parse_offset_at token after_time with
                  | Error e -> Error e
                  | Ok (offset, after_offset) ->
                      if after_offset <> n then
                        Error
                          (Parse_trailing
                             (String.sub token after_offset
                                (n - after_offset)))
                      else
                        Ok
                          { tdt_date = Some date;
                            tdt_time = Some time;
                            tdt_offset = Some offset }

let parse_datetime_opt token =
  match parse_datetime token with Ok dt -> Some dt | Error _ -> None

(* ---------- Display ---------- *)

let date_to_string date =
  Printf.sprintf "%04d-%02d-%02d" date.td_year date.td_month
    date.td_day

(* Fractional Display: omitted at zero, else "." plus the
   9-digit nanosecond value with trailing zeros trimmed.
   .120000000 -> .12, .100000000 -> .1, .000000001 stays
   nine digits. *)
let fraction_to_string nanosecond =
  if nanosecond = 0 then ""
  else
    let digits = Printf.sprintf "%09d" nanosecond in
    let stop = ref 9 in
    while !stop > 1 && digits.[!stop - 1] = '0' do
      decr stop
    done;
    "." ^ String.sub digits 0 !stop

let time_to_string time =
  Printf.sprintf "%02d:%02d:%02d%s" time.tt_hour time.tt_minute
    time.tt_second
    (fraction_to_string time.tt_nanosecond)

let offset_to_string = function
  | Offset_z -> "Z"
  | Offset_custom minutes ->
      let sign = if minutes < 0 then '-' else '+' in
      let magnitude = abs minutes in
      Printf.sprintf "%c%02d:%02d" sign (magnitude / 60)
        (magnitude mod 60)

let datetime_to_string dt =
  let date_part =
    match dt.tdt_date with None -> "" | Some d -> date_to_string d
  in
  let time_part =
    match dt.tdt_time with None -> "" | Some t -> time_to_string t
  in
  let joined =
    match (dt.tdt_date, dt.tdt_time) with
    | Some _, Some _ -> date_part ^ "T" ^ time_part
    | _ -> date_part ^ time_part
  in
  match dt.tdt_offset with
  | None -> joined
  | Some offset -> joined ^ offset_to_string offset

(* Normalization verdict for one source token: the exact
   Display string, and whether it differs from the token
   (the round-18 predicate was a heuristic flag; this is
   the computed answer).  Unparseable tokens return the
   parse error: upstream would never hold such a value in
   a toml::Value, so fingerprinting one is a caller bug
   surfaced, not guessed. *)
type normalization =
  | Already_canonical of string
  | Normalized_to of string
  | Unparseable of datetime_parse_error

let normalize_token token =
  match parse_datetime token with
  | Error e -> Unparseable e
  | Ok dt ->
      let display = datetime_to_string dt in
      if display = token then Already_canonical display
      else Normalized_to display

let token_needs_normalization token =
  match normalize_token token with
  | Normalized_to _ -> true
  | Already_canonical _ | Unparseable _ -> false

(* Cross-check against the round-18 heuristic flag: every
   token the heuristic flagged must normalize here, and
   tokens it passed must already be canonical, for the
   spellings both cover (t/z/space/fraction zeros). *)
let agrees_with_r18_flag token =
  FingerprintPrecision.datetime_display_needs_normalization token
  = token_needs_normalization token

(* ---------- ordering / equality ---------- *)

(* toml_datetime Ord: date, then time, then offset, with
   None sorting before Some at each position (derived
   struct order).  Offset Z vs Custom compares by variant
   order in the crate (Z first); registered pending if
   the pinned crate orders by minutes instead
   (r19-datetime-offset-ord). *)
let compare_opt compare a b =
  match (a, b) with
  | None, None -> 0
  | None, Some _ -> -1
  | Some _, None -> 1
  | Some x, Some y -> compare x y

let compare_date a b =
  match compare a.td_year b.td_year with
  | 0 -> (
      match compare a.td_month b.td_month with
      | 0 -> compare a.td_day b.td_day
      | c -> c)
  | c -> c

let compare_time a b =
  match compare a.tt_hour b.tt_hour with
  | 0 -> (
      match compare a.tt_minute b.tt_minute with
      | 0 -> (
          match compare a.tt_second b.tt_second with
          | 0 -> compare a.tt_nanosecond b.tt_nanosecond
          | c -> c)
      | c -> c)
  | c -> c

let compare_offset a b =
  match (a, b) with
  | Offset_z, Offset_z -> 0
  | Offset_z, Offset_custom _ -> -1
  | Offset_custom _, Offset_z -> 1
  | Offset_custom x, Offset_custom y -> compare x y

let compare_datetime a b =
  match compare_opt compare_date a.tdt_date b.tdt_date with
  | 0 -> (
      match compare_opt compare_time a.tdt_time b.tdt_time with
      | 0 -> compare_opt compare_offset a.tdt_offset b.tdt_offset
      | c -> c)
  | c -> c

let equal_datetime a b = compare_datetime a b = 0

(* Semantic equality of two source tokens: same parsed
   value even when spellings differ (lowercase z vs Z,
   .120 vs .12).  Z vs +00:00 are NOT equal, matching
   the crate's derived PartialEq over Offset. *)
let tokens_semantically_equal a b =
  match (parse_datetime a, parse_datetime b) with
  | Ok x, Ok y -> equal_datetime x y
  | _ -> false

(* ---------- epoch conversion ---------- *)

(* Days from civil (Howard Hinnant's algorithm, as used
   by the date libraries upstream transitively relies
   on): days since 1970-01-01 for a Gregorian date.
   Era arithmetic floors for negative years even though
   TOML years are 0000-9999. *)
let days_from_civil date =
  let y =
    if date.td_month <= 2 then date.td_year - 1 else date.td_year
  in
  let era = if y >= 0 then y else y - 399 in
  let era = era / 400 in
  let yoe = y - (era * 400) in
  let mp =
    if date.td_month > 2 then date.td_month - 3
    else date.td_month + 9
  in
  let doy = ((153 * mp) + 2) / 5 + date.td_day - 1 in
  let doe = (yoe * 365) + (yoe / 4) - (yoe / 100) + doy in
  (era * 146097) + doe - 719468

let civil_from_days days =
  let z = days + 719468 in
  let era = if z >= 0 then z else z - 146096 in
  let era = era / 146097 in
  let doe = z - (era * 146097) in
  let yoe =
    (doe - (doe / 1460) + (doe / 36524) - (doe / 146096)) / 365
  in
  let y = yoe + (era * 400) in
  let doy = doe - ((365 * yoe) + (yoe / 4) - (yoe / 100)) in
  let mp = ((5 * doy) + 2) / 153 in
  let day = doy - (((153 * mp) + 2) / 5) + 1 in
  let month = if mp < 10 then mp + 3 else mp - 9 in
  let year = if month <= 2 then y + 1 else y in
  { td_year = year; td_month = month; td_day = day }

(* 1970-01-01 was a Thursday; weekday 0 = Sunday. *)
let weekday_of_date date =
  let days = days_from_civil date in
  let w = (days + 4) mod 7 in
  if w < 0 then w + 7 else w

let weekday_name = function
  | 0 -> "Sunday"
  | 1 -> "Monday"
  | 2 -> "Tuesday"
  | 3 -> "Wednesday"
  | 4 -> "Thursday"
  | 5 -> "Friday"
  | _ -> "Saturday"

(* Offset date-time -> Unix seconds + nanoseconds.  The
   offset shifts local wall time back to UTC; Z is zero.
   Local forms have no epoch reading (None), matching
   upstream having no conversion for them. *)
let unix_seconds dt =
  match (dt.tdt_date, dt.tdt_time, dt.tdt_offset) with
  | Some date, Some time, Some offset ->
      let offset_minutes =
        match offset with Offset_z -> 0 | Offset_custom m -> m
      in
      let days = Int64.of_int (days_from_civil date) in
      let local =
        Int64.add
          (Int64.mul days 86400L)
          (Int64.of_int
             ((time.tt_hour * 3600) + (time.tt_minute * 60)
            + time.tt_second))
      in
      Some
        ( Int64.sub local (Int64.of_int (offset_minutes * 60)),
          time.tt_nanosecond )
  | _ -> None

(* Instant equality across offsets: 12:00+02:00 and
   10:00Z are the same instant but different Datetime
   values; both readings are kept distinct above. *)
let same_instant a b =
  match (unix_seconds a, unix_seconds b) with
  | Some x, Some y -> x = y
  | _ -> false

(* ---------- canonical JSON / fingerprint v19 ---------- *)

(* Round-18 canonical body with the one correction this
   round exists for: the private-key map value is the
   Datetime Display string.  An unparseable token (which
   upstream cannot hold) falls back to the token verbatim
   so the fingerprint stays total, and is counted by
   canonical_divergences19 below. *)
let canonical_json19 value =
  let buf = Buffer.create 256 in
  let rec emit = function
    | T.String s -> FingerprintPrecision.serde_json_escape_into buf s
    | T.Integer i -> Buffer.add_string buf (Int64.to_string i)
    | T.Float f -> (
        match Effects.ryu_format_finite f with
        | Some text -> Buffer.add_string buf text
        | None -> Buffer.add_string buf "null")
    | T.Boolean b ->
        Buffer.add_string buf (if b then "true" else "false")
    | T.Datetime (token, _) ->
        let display =
          match normalize_token token with
          | Already_canonical d | Normalized_to d -> d
          | Unparseable _ -> token
        in
        Buffer.add_char buf '{';
        FingerprintPrecision.serde_json_escape_into buf
          FingerprintPrecision.toml_private_datetime_key;
        Buffer.add_char buf ':';
        FingerprintPrecision.serde_json_escape_into buf display;
        Buffer.add_char buf '}'
    | T.Array xs ->
        Buffer.add_char buf '[';
        List.iteri
          (fun i x ->
            if i > 0 then Buffer.add_char buf ',';
            emit x)
          xs;
        Buffer.add_char buf ']'
    | T.Table entries ->
        let entries =
          FingerprintPrecision.sort_entries (FingerprintPrecision.dedup_last_wins entries)
        in
        Buffer.add_char buf '{';
        List.iteri
          (fun i (key, v) ->
            if i > 0 then Buffer.add_char buf ',';
            FingerprintPrecision.serde_json_escape_into buf key;
            Buffer.add_char buf ':';
            emit v)
          entries;
        Buffer.add_char buf '}'
  in
  emit value;
  Buffer.contents buf

let version_for_toml19 value =
  "sha256:" ^ State.sha256_hex (canonical_json19 value)

(* Where v19 bytes differ from the round-18 token-verbatim
   bytes, classified per datetime leaf for the scan
   registry: normalized spelling, unparseable token, or
   no divergence. *)
type divergence19 =
  | Div19_normalized of string * string (* token, display *)
  | Div19_unparseable of string
  | Div19_none

let divergences19 value =
  let found = ref [] in
  let rec walk = function
    | T.Datetime (token, _) -> (
        match normalize_token token with
        | Normalized_to display ->
            found := Div19_normalized (token, display) :: !found
        | Unparseable _ -> found := Div19_unparseable token :: !found
        | Already_canonical _ -> ())
    | T.Array xs -> List.iter walk xs
    | T.Table entries -> List.iter (fun (_, v) -> walk v) entries
    | T.String _ | T.Integer _ | T.Float _ | T.Boolean _ -> ()
  in
  walk value;
  match !found with [] -> [ Div19_none ] | ds -> List.rev ds

let fingerprint_matches_r18 value =
  canonical_json19 value = FingerprintPrecision.canonical_json_precise value

(* Spelling-invariance property upstream has and the
   token-verbatim body lacked: two layers differing only
   in datetime spelling fingerprint identically. *)
let spelling_invariant a b =
  version_for_toml19 a = version_for_toml19 b

let datetime19_remaining_long_tail =
  [ "fractional Display grouping (trim-all vs ms/us \
     groups) at the pinned toml crate: crate golden, \
     cfg-73";
    "Offset Ord (variant order vs minutes) at the pinned \
     crate: crate golden, cfg-74";
    "integrator swap of Codex_config_fingerprint_precision \
     canonical call sites to canonical_json19 / \
     version_for_toml19";
    "fingerprint byte identity against oracle state \
     compare: cfg-52, registration only this round" ]
