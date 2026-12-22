(* Automations dialog + working-directory menu, 1:1 with
   opencode v2.6.6 cli-rs (read as plain text only):
   - crates/tui/src/dialogs/automations/mod.rs: the list (search
     in title, columns, footer actions new/toggle/run/delete,
     armed delete, refused row, running gutter), the open
     automation in the same frame (last run, schedule + next,
     action body, last output, f/v/o + row actions, esc back),
     empty/loading/error texts, dialog size Large / XLarge from
     120 columns.
   - crates/tui/src/dialogs/automations/format.rs: schedule in
     words (at/every/cron/event/unknown), relative last/next,
     order (failed, active by next, paused, done), offered
     actions, run session, fix prompt, expiry, output trimming.
   - crates/tui/src/dialogs/working_directory.rs +
     packages/tui/src/ui/working-directory-actions.tsx: the
     "Working directory" path menu (Copy path / Reveal folder /
     Workspaces, renderFilter off).
   - crates/util/src/time.rs: civil date conversion, short_time,
     month_day, RFC3339 and wall-clock parsing.
   Pure: rows arrive as Automation.Info JSON (the server's
   /api/experimental/automation payload), now/zone are inputs. *)

(* ---------- time (util/time.rs) ---------- *)

type zone = Local | Fixed of int (* seconds east of UTC *)

let months =
  [| "Jan"; "Feb"; "Mar"; "Apr"; "May"; "Jun"; "Jul"; "Aug"; "Sep";
     "Oct"; "Nov"; "Dec" |]

let weekdays = [| "Sun"; "Mon"; "Tue"; "Wed"; "Thu"; "Fri"; "Sat" |]

let day_names =
  [| "Sunday"; "Monday"; "Tuesday"; "Wednesday"; "Thursday"; "Friday";
     "Saturday" |]

type datetime = {
  year : int;
  month : int; (* 1..12 *)
  day : int;
  hour : int;
  minute : int;
  second : int;
}

(* Howard Hinnant's algorithms, as time.rs Date::from_days/days. *)
let date_from_days days =
  let days = days + 719_468 in
  let era = if days >= 0 then days / 146_097 else (days - 146_096) / 146_097 in
  let day_of_era = days - (era * 146_097) in
  let year_of_era =
    (day_of_era - (day_of_era / 1460) + (day_of_era / 36_524)
     - (day_of_era / 146_096))
    / 365
  in
  let day_of_year =
    day_of_era - ((365 * year_of_era) + (year_of_era / 4) - (year_of_era / 100))
  in
  let shifted = ((5 * day_of_year) + 2) / 153 in
  let month = if shifted < 10 then shifted + 3 else shifted - 9 in
  ( (year_of_era + (era * 400) + if month <= 2 then 1 else 0),
    month,
    day_of_year - (((153 * shifted) + 2) / 5) + 1 )

let days_of_date year month day =
  let year = year - if month <= 2 then 1 else 0 in
  let era = if year >= 0 then year / 400 else (year - 399) / 400 in
  let year_of_era = year - (era * 400) in
  let day_of_year =
    (((153 * (if month > 2 then month - 3 else month + 9)) + 2) / 5)
    + day - 1
  in
  let day_of_era =
    (year_of_era * 365) + (year_of_era / 4) - (year_of_era / 100)
    + day_of_year
  in
  (era * 146_097) + day_of_era - 719_468

let valid_date year month day =
  let leap = year mod 4 = 0 && (year mod 100 <> 0 || year mod 400 = 0) in
  let last =
    match month with
    | 2 -> if leap then 29 else 28
    | 4 | 6 | 9 | 11 -> 30
    | 1 | 3 | 5 | 7 | 8 | 10 | 12 -> 31
    | _ -> 0
  in
  day >= 1 && day <= last

let datetime_of_ms ms =
  let day_ms = 86_400_000. in
  let days = int_of_float (Float.floor (ms /. day_ms)) in
  let time = int_of_float (ms -. (float_of_int days *. day_ms)) in
  let year, month, day = date_from_days days in
  {
    year;
    month;
    day;
    hour = time / 3_600_000;
    minute = time / 60_000 mod 60;
    second = time / 1000 mod 60;
  }

(* Local offset in seconds east of UTC at [ms], from the C library
   reading (time.rs local_offset via localtime_r, which answers 0
   when localtime_r fails, as it does for a year the C library
   cannot read). *)
let local_offset_s ms =
  let seconds = ms /. 1000. in
  match Unix.localtime seconds with
  | exception Unix.Unix_error _ -> 0
  | tm ->
      let as_utc =
        (float_of_int
           (days_of_date (tm.Unix.tm_year + 1900) (tm.tm_mon + 1) tm.tm_mday)
         *. 86_400.)
        +. float_of_int ((tm.tm_hour * 3600) + (tm.tm_min * 60) + tm.tm_sec)
      in
      int_of_float (as_utc -. Float.floor seconds)

let zone_offset zone ms =
  match zone with Fixed offset -> offset | Local -> local_offset_s ms

let at zone ms =
  datetime_of_ms (ms +. (float_of_int (zone_offset zone ms) *. 1000.))

(* util/time.rs Zone::at(at as i64): the float truncates toward
   zero, NaN reads as the epoch, a value past the i64 range
   saturates, and an instant whose UTC year is outside the years
   chrono represents (-262143..262142) has no reading at all.
   The dialogs fall back on that None -- a far relative date
   reads "", an expiry is absent, a one-off schedule falls
   through to its wall clock and then its last run -- where
   reading the float straight through wrapped it to the epoch. *)
let at_opt zone ms =
  let ms =
    if Float.is_nan ms then 0L
    else if ms >= 9223372036854775808. then Int64.max_int
    else if ms <= -9223372036854775809. then Int64.min_int
    else Int64.of_float ms
  in
  if Tui_dialog.ms_in_chrono_range ms then
    Some (at zone (Int64.to_float ms))
  else None

let short_time (when_ : datetime) =
  let hour12 = ((when_.hour + 11) mod 12) + 1 in
  Printf.sprintf "%d:%02d %s" hour12 when_.minute
    (if when_.hour < 12 then "AM" else "PM")

let month_day (when_ : datetime) =
  Printf.sprintf "%s %d" months.(when_.month - 1) when_.day

let date_time when_ = month_day when_ ^ ", " ^ short_time when_

let weekday_index (when_ : datetime) =
  (* 1970-01-01 was a Thursday; index 0 = Sunday. *)
  let days = days_of_date when_.year when_.month when_.day in
  ((days + 4) mod 7 + 7) mod 7

let digits text start len =
  if start + len > String.length text then None
  else
    let rec go i acc =
      if i = start + len then Some acc
      else
        let c = text.[i] in
        if c >= '0' && c <= '9' then
          go (i + 1) ((acc * 10) + Char.code c - Char.code '0')
        else None
    in
    go start 0

(* time.rs parse_rfc3339: YYYY-MM-DD[Tt ]HH:MM:SS, optional
   fraction, then Z/z or ±HH:MM; a leap second counts on. *)
let parse_rfc3339 text =
  let len = String.length text in
  if len < 19 then None
  else if not (List.mem text.[10] [ 'T'; 't'; ' ' ]) then None
  else if
    not
      (text.[4] = '-' && text.[7] = '-' && text.[13] = ':' && text.[16] = ':')
  then None
  else
    match
      ( digits text 0 4,
        digits text 5 2,
        digits text 8 2,
        digits text 11 2,
        digits text 14 2,
        digits text 17 2 )
    with
    | Some year, Some month, Some day, Some hour, Some minute, Some second
      when valid_date year month day && hour <= 23 && minute <= 59
           && second <= 60 -> (
        let rest, frac_ms =
          if len > 19 && text.[19] = '.' then
            let rec scan i =
              if i < len && text.[i] >= '0' && text.[i] <= '9' then
                scan (i + 1)
              else i
            in
            let stop = scan 20 in
            if stop = 20 then (None, 0)
            else
              let frac = String.sub text 20 (stop - 20) in
              let padded =
                if String.length frac >= 3 then String.sub frac 0 3
                else frac ^ String.make (3 - String.length frac) '0'
              in
              ( Some (String.sub text stop (len - stop)),
                int_of_string padded )
          else (Some (String.sub text 19 (len - 19)), 0)
        in
        match rest with
        | None -> None
        | Some ("Z" | "z") ->
            let leap = if second = 60 then 1 else 0 in
            let seconds =
              (days_of_date year month day * 86_400)
              + (hour * 3600) + (minute * 60) + second - leap
            in
            Some
              ((float_of_int seconds *. 1000.)
              +. float_of_int ((leap * 1000) + frac_ms))
        | Some rest
          when String.length rest = 6
               && (rest.[0] = '+' || rest.[0] = '-')
               && rest.[3] = ':' -> (
            match (digits rest 1 2, digits rest 4 2) with
            | Some oh, Some om when oh <= 23 && om <= 59 ->
                let offset =
                  (oh * 3600) + (om * 60)
                  |> fun v -> if rest.[0] = '-' then -v else v
                in
                let leap = if second = 60 then 1 else 0 in
                let seconds =
                  (days_of_date year month day * 86_400)
                  + (hour * 3600) + (minute * 60) + second - leap - offset
                in
                Some
                  ((float_of_int seconds *. 1000.)
                  +. float_of_int ((leap * 1000) + frac_ms))
            | _ -> None)
        | Some _ -> None)
    | _ -> None

(* time::parse(text, "%Y-%m-%dT%H:%M"): a wall clock reading. *)
let parse_wall_clock text =
  if String.length text <> 16 then None
  else if
    not
      (text.[4] = '-' && text.[7] = '-' && text.[10] = 'T' && text.[13] = ':')
  then None
  else
    match
      ( digits text 0 4,
        digits text 5 2,
        digits text 8 2,
        digits text 11 2,
        digits text 14 2 )
    with
    | Some year, Some month, Some day, Some hour, Some minute
      when valid_date year month day && hour <= 23 && minute <= 59 ->
        Some { year; month; day; hour; minute; second = 0 }
    | _ -> None

(* ---------- rows (Automation.Info) ---------- *)

type trigger =
  | At of string
  | Every of string
  | Cron of string
  | Event of { server : string; event : string }
  | Unknown_trigger of string (* the type tag, "" when absent *)

type target = Session_target of string | Subagent_target of string | Unknown_target

type action =
  | Prompt of { prompt : string; target : target }
  | Code of { code : string; args : Json.t option }
  | Shell of string
  | Unknown_action of string

type status = Active | Paused | Done | Unknown_status

type outcome =
  | Fired
  | Late
  | Skipped
  | Disabled_outcome
  | Failed
  | Expired
  | Unknown_outcome

type row = {
  id : string;
  name : string;
  directory : string;
  trigger : trigger;
  action : action;
  status : status;
  next_due_at : float option;
  run_count : int;
  last_run_at : float option;
  last_outcome : outcome option;
  last_output : string option;
  expires : float option;
  running : bool;
}

let string_field json name =
  Option.bind (Json.find name json) Json.as_string

let float_field json name = Option.bind (Json.find name json) Json.as_float

let row_of_json json =
  let trigger =
    match Json.find "trigger" json with
    | Some trigger -> (
        match string_field trigger "type" with
        | Some "at" -> At (Option.value (string_field trigger "at") ~default:"")
        | Some "every" ->
            Every (Option.value (string_field trigger "every") ~default:"")
        | Some "cron" ->
            Cron (Option.value (string_field trigger "cron") ~default:"")
        | Some "event" ->
            Event
              {
                server =
                  Option.value (string_field trigger "server") ~default:"";
                event = Option.value (string_field trigger "event") ~default:"";
              }
        | Some tag -> Unknown_trigger tag
        | None -> Unknown_trigger "")
    | None -> Unknown_trigger ""
  in
  let action =
    match Json.find "action" json with
    | Some action -> (
        match string_field action "type" with
        | Some "prompt" ->
            let target =
              match Json.find "to" action with
              | Some target -> (
                  match string_field target "session" with
                  | Some session -> Session_target session
                  | None -> (
                      match string_field target "subagent" with
                      | Some subagent -> Subagent_target subagent
                      | None -> Unknown_target))
              | None -> Unknown_target
            in
            Prompt
              {
                prompt =
                  Option.value (string_field action "prompt") ~default:"";
                target;
              }
        | Some "code" ->
            Code
              {
                code = Option.value (string_field action "code") ~default:"";
                args = Json.find "args" action;
              }
        | Some "shell" ->
            Shell (Option.value (string_field action "command") ~default:"")
        | Some tag -> Unknown_action tag
        | None -> Unknown_action "")
    | None -> Unknown_action ""
  in
  {
    id = Option.value (string_field json "id") ~default:"";
    name = Option.value (string_field json "name") ~default:"";
    directory = Option.value (string_field json "directory") ~default:"";
    trigger;
    action;
    status =
      (match string_field json "status" with
       | Some "active" -> Active
       | Some "paused" -> Paused
       | Some "done" -> Done
       | _ -> Unknown_status);
    next_due_at = float_field json "nextDueAt";
    run_count =
      Option.value
        (Option.bind (Json.find "runCount" json) Json.as_int)
        ~default:0;
    last_run_at = float_field json "lastRunAt";
    last_outcome =
      Option.map
        (function
          | "fired" -> Fired
          | "late" -> Late
          | "skipped" -> Skipped
          | "disabled" -> Disabled_outcome
          | "failed" -> Failed
          | "expired" -> Expired
          | _ -> Unknown_outcome)
        (string_field json "lastOutcome");
    last_output = string_field json "lastOutput";
    expires = float_field json "expires";
    running = Json.find "running" json = Some (Json.Bool true);
  }

(* ---------- format.rs ---------- *)

let minute_ms = 60_000.
let hour_ms = 60. *. minute_ms
let day_ms = 24. *. hour_ms

(* format.rs/mod.rs trim and split_whitespace are Rust's: the
   Unicode White_Space set, so a no-break space or a vertical
   tab separates cron fields and trims an at/cron/output text,
   where String.trim and a space/tab split left them in. *)
let trim = Fuzzy.trim_rust

let split_words = Fuzzy.split_rust_whitespace

(* "Every 15 minutes", "Every hour"; a duration it cannot read
   shows as written. *)
let interval every =
  let every = trim every in
  match split_words every with
  | [ count; unit ] -> (
      let unit = String.lowercase_ascii unit in
      (* trim_end_matches('s') takes every trailing s, so
         "hourss" still reads as hours *)
      let unit =
        let stop = ref (String.length unit) in
        while !stop > 0 && unit.[!stop - 1] = 's' do
          decr stop
        done;
        String.sub unit 0 !stop
      in
      let unit =
        match unit with
        | "nano" | "nanosecond" -> Some "nanosecond"
        | "micro" | "microsecond" -> Some "microsecond"
        | "milli" | "millisecond" -> Some "millisecond"
        | "second" -> Some "second"
        | "minute" -> Some "minute"
        | "hour" -> Some "hour"
        | "day" -> Some "day"
        | "week" -> Some "week"
        | _ -> None
      in
      (* count.parse::<f64>() is the Rust grammar (no hex, no
         underscores) and {count} is Rust f64 Display: never an
         exponent, however small or large the count *)
      match (unit, Connect.parse_form_f64 count) with
      | Some unit, Some 1. -> "Every " ^ unit
      | Some unit, Some count when Float.is_finite count && count > 0. ->
          Printf.sprintf "Every %s %ss" (Connect.form_number_text count) unit
      | _ -> "Every " ^ every)
  | _ -> "Every " ^ every

let ordinal day =
  let suffix =
    match (day mod 10, day mod 100) with
    | _, (11 | 12 | 13) -> "th"
    | 1, _ -> "st"
    | 2, _ -> "nd"
    | 3, _ -> "rd"
    | _ -> "th"
  in
  string_of_int day ^ suffix

(* Rust u32 parse: an optional leading + and digits, capped at
   u32::MAX -- "+5" reads, "0x5" and "1_0" do not, and a step
   past the cap refuses the field instead of marking one value *)
let parse_u32 text =
  let digits =
    if String.length text > 0 && text.[0] = '+' then
      String.sub text 1 (String.length text - 1)
    else text
  in
  if
    digits = ""
    || not (String.for_all (fun c -> c >= '0' && c <= '9') digits)
  then None
  else
    let rec go i acc =
      if i >= String.length digits then Some acc
      else
        let acc = (acc * 10) + Char.code digits.[i] - Char.code '0' in
        if acc > 4_294_967_295 then None else go (i + 1) acc
    in
    go 0 0

(* The values a cron field takes from 0 to [max]. *)
let cron_values field max =
  let set = Array.make (max + 1) false in
  let parse_int = parse_u32 in
  let rec parts = function
    | [] -> Some ()
    | part :: rest -> (
        let range, every =
          match String.split_on_char '/' part with
          | [ range ] -> (range, Some 1)
          | [ range; step ] ->
              ( range,
                Option.bind (parse_int step) (fun step ->
                    if step > 0 then Some step else None) )
          | _ -> (part, None)
        in
        match every with
        | None -> None
        | Some every -> (
            let bounds =
              match range with
              | "*" -> Some (0, max)
              | _ -> (
                  match String.split_on_char '-' range with
                  | [ single ] ->
                      Option.map (fun v -> (v, v)) (parse_int single)
                  | [ from; upto ] -> (
                      match (parse_int from, parse_int upto) with
                      | Some from, Some upto -> Some (from, upto)
                      | _ -> None)
                  | _ -> None)
            in
            match bounds with
            | Some (from, upto) when from <= upto && upto <= max ->
                let rec mark value =
                  if value <= upto then begin
                    set.(value) <- true;
                    mark (value + every)
                  end
                in
                mark from;
                parts rest
            | _ -> None))
  in
  match parts (String.split_on_char ',' field) with
  | None -> None
  | Some () ->
      Some
        (List.filteri (fun value _ -> set.(value)) (List.init (max + 1) Fun.id))

(* The step of [values] when they run evenly from 0 to [max]. *)
let cron_step values max =
  match values with
  | 0 :: next :: _ ->
      let rec expected value =
        if value > max then [] else value :: expected (value + next)
      in
      if expected 0 = values then Some next else None
  | [ 0 ] when max = 0 -> Some 1
  | _ -> None

(* The days of a cron weekday field in words. *)
let cron_days field =
  let number text =
    if text <> "" && String.for_all (fun c -> c >= '0' && c <= '9') text
    then int_of_string_opt text
    else None
  in
  let value text =
    let named =
      let rec find index =
        if index >= 7 then None
        else if
          String.lowercase_ascii weekdays.(index)
          = String.lowercase_ascii text
        then Some index
        else find (index + 1)
      in
      find 0
    in
    match (match named with Some _ as v -> v | None -> number text) with
    | Some value when value <= 7 -> Some value
    | _ -> None
  in
  let set = Array.make 7 false in
  let rec parts = function
    | [] -> Some ()
    | part :: rest -> (
        let range, step =
          match String.split_on_char '/' part with
          | [ range ] -> (range, Some None)
          | [ range; step ] ->
              ( range,
                Option.map
                  (fun step -> Some step)
                  (Option.bind (number step) (fun step ->
                       if step >= 1 && step <= 7 then Some step else None)) )
          | _ -> (part, None)
        in
        match step with
        | None -> None
        | Some step -> (
            let bounds =
              match range with
              | "*" -> Some (0, 7)
              | _ -> (
                  match String.split_on_char '-' range with
                  | [ single ] ->
                      Option.map
                        (fun v -> (v, if step <> None then 7 else v))
                        (value single)
                  | [ from; upto ] -> (
                      match (value from, value upto) with
                      | Some from, Some upto -> Some (from, upto)
                      | _ -> None)
                  | _ -> None)
            in
            match bounds with
            | Some (from, upto) when from <= upto ->
                let step = Option.value step ~default:1 in
                let rec mark day =
                  if day <= upto then begin
                    set.(day mod 7) <- true;
                    mark (day + step)
                  end
                in
                mark from;
                parts rest
            | _ -> None))
  in
  match parts (String.split_on_char ',' field) with
  | None -> None
  | Some () ->
      let chosen = List.filteri (fun index _ -> set.(index)) (List.init 7 Fun.id) in
      Some
        (match chosen with
         | [ 1; 2; 3; 4; 5 ] -> "Weekdays"
         | [ 0; 6 ] -> "Weekends"
         | [ 0; 1; 2; 3; 4; 5; 6 ] -> "Every day"
         | [ one ] -> day_names.(one) ^ "s"
         | _ -> String.concat ", " (List.map (fun i -> weekdays.(i)) chosen))

(* A five-field cron expression in words, phrases fullest first. *)
let cron_words cron =
  match split_words cron with
  | [ minute; hour; day; month; weekday ] -> (
      let months =
        match month with
        | "*" -> Some None
        | _ -> (
            if
              String.length month > 2
              && String.sub month 0 2 = "*/"
            then
              match
                parse_u32 (String.sub month 2 (String.length month - 2))
              with
              | Some every when every >= 2 && every < 12 -> Some (Some every)
              | _ -> None
            else None)
      in
      match (months, cron_values minute 59, cron_values hour 23) with
      | Some months, Some minutes, Some hours -> (
          let day =
            match day with
            | "*" -> Some None
            | _ -> (
                match parse_u32 day with
                | Some day when day >= 1 && day <= 31 -> Some (Some day)
                | _ -> None)
          in
          let days =
            match weekday with
            | "*" -> Some None
            | field ->
                Option.map
                  (fun days -> if days = "Every day" then None else Some days)
                  (cron_days field)
          in
          match (day, days) with
          | Some day, Some days ->
              let time hour minute =
                short_time
                  { year = 1970; month = 1; day = 1; hour; minute; second = 0 }
              in
              let clock hour minute =
                let text = time hour minute in
                (* "5 AM" for "5:00 AM" *)
                match String.split_on_char ':' text with
                | [ hour; rest ] when String.length rest >= 2 && String.sub rest 0 2 = "00" ->
                    hour ^ String.sub rest 2 (String.length rest - 2)
                | _ -> text
              in
              (match (minutes, hours) with
               | [ minute ], [ hour ] -> (
                   let at = time hour minute and short = clock hour minute in
                   match (day, days) with
                   | Some _, Some _ -> None
                   | Some day, None -> (
                       match months with
                       | Some every ->
                           Some
                             [
                               Printf.sprintf "Every %d months on day %d at %s"
                                 every day at;
                               Printf.sprintf "Every %d months, %s at %s" every
                                 (ordinal day) short;
                               Printf.sprintf "Every %d months" every;
                             ]
                       | None ->
                           Some
                             [
                               Printf.sprintf "Monthly on day %d at %s" day at;
                               Printf.sprintf "Monthly, %s at %s" (ordinal day)
                                 short;
                             ])
                   | None, Some days ->
                       Some
                         [
                           Printf.sprintf "%s at %s" days at;
                           Printf.sprintf "%s at %s" days short;
                         ]
                   | None, None ->
                       Some [ Printf.sprintf "Every day at %s" at ])
               | _ ->
                   if day <> None || months <> None then None
                   else
                     let first = List.hd hours in
                     let last = List.nth hours (List.length hours - 1) in
                     let range =
                       List.length hours > 1 && List.length hours < 24
                       && last - first + 1 = List.length hours
                     in
                     let phrases =
                       match
                         (minutes, cron_step minutes 59, cron_step hours 23)
                       with
                       | _, Some 1, Some 1 -> Some [ "Every minute" ]
                       | _, Some every, Some 1 ->
                           Some
                             [
                               Printf.sprintf "Every %d minutes" every;
                               Printf.sprintf "Every %d min" every;
                             ]
                       | [ minute ], _, Some 1 ->
                           Some
                             [
                               Printf.sprintf "Every hour at :%02d" minute;
                               "Hourly";
                             ]
                       | [ minute ], _, Some every ->
                           Some
                             [
                               Printf.sprintf "Every %d hours at :%02d" every
                                 minute;
                               Printf.sprintf "Every %d hours" every;
                             ]
                       | [ minute ], _, _ when range ->
                           Some
                             [
                               Printf.sprintf
                                 "Every hour at :%02d from %s to %s" minute
                                 (time first minute) (time last minute);
                               Printf.sprintf "Hourly, %s\xe2\x80\x93%s"
                                 (clock first minute) (clock last minute);
                               "Hourly";
                             ]
                       | [ minute ], _, _ when List.length hours <= 6 ->
                           let times =
                             List.map (fun hour -> time hour minute) hours
                           in
                           let head, tail =
                             let rec split acc = function
                               | [ last ] -> (List.rev acc, last)
                               | head :: rest -> split (head :: acc) rest
                               | [] -> (List.rev acc, "")
                             in
                             split [] times
                           in
                           let gaps =
                             let rec go = function
                               | a :: (b :: _ as rest) -> (b - a) :: go rest
                               | _ -> []
                             in
                             go hours
                           in
                           let phrases =
                             [
                               Printf.sprintf "Every day at %s and %s"
                                 (String.concat ", " head) tail;
                             ]
                           in
                           let phrases =
                             match gaps with
                             | gap :: rest
                               when List.for_all (fun g -> g = gap) rest ->
                                 phrases
                                 @ [
                                     Printf.sprintf "Every %d hours from %s"
                                       gap (clock first minute);
                                   ]
                             | _ -> phrases
                           in
                           Some
                             (phrases
                             @ [
                                 Printf.sprintf "%d times a day"
                                   (List.length hours);
                               ])
                       | _, Some every, _ when range ->
                           let end_minute =
                             List.nth minutes (List.length minutes - 1)
                           in
                           Some
                             [
                               Printf.sprintf "Every %d minutes from %s to %s"
                                 every (time first 0) (time last end_minute);
                               Printf.sprintf "Every %d min, %s\xe2\x80\x93%s"
                                 every (clock first 0)
                                 (clock last end_minute);
                               Printf.sprintf "Every %d min" every;
                             ]
                       | _ -> None
                     in
                     Option.map
                       (fun phrases ->
                         match days with
                         | None -> phrases
                         | Some days ->
                             let named =
                               match days with
                               | "Weekdays" | "Weekends" ->
                                   String.lowercase_ascii days
                               | _ -> days
                             in
                             let all =
                               List.map
                                 (fun phrase -> phrase ^ " on " ^ named)
                                 phrases
                               @ List.map
                                   (fun phrase -> phrase ^ ", " ^ named)
                                   phrases
                             in
                             List.sort
                               (fun a b ->
                                 compare
                                   (List.length (Fuzzy.codepoints b))
                                   (List.length (Fuzzy.codepoints a)))
                               all)
                       phrases)
          | _ -> None)
      | _ -> None)
  | _ -> None

let schedule row zone =
  match row.trigger with
  | At at_text ->
      let instant =
        match row.next_due_at with
        | Some _ as due -> due
        | None -> parse_rfc3339 (trim at_text)
      in
      let when_ =
        (* format.rs schedule: instant.and_then(zone.at) falls
           through to the wall clock, then the last run, when the
           instant has no reading *)
        match Option.bind instant (at_opt zone) with
        | Some _ as reading -> reading
        | None -> (
            match parse_wall_clock (trim at_text) with
            | Some _ as wall -> wall
            | None -> Option.bind row.last_run_at (at_opt zone))
      in
      (match (when_, trim at_text) with
       | Some when_, _ -> "Once, " ^ date_time when_
       | None, "" -> "Once"
       | None, text -> "Once, " ^ text)
  | Every every -> interval every
  | Cron cron -> (
      match cron_words cron with
      | Some (phrase :: _) -> phrase
      | _ -> "Cron " ^ trim cron)
  | Event { server; event } -> event ^ " from " ^ server
  | Unknown_trigger "" -> "Unknown schedule"
  | Unknown_trigger tag -> "On " ^ tag

let schedule_in row zone width =
  match row.trigger with
  | Cron cron -> (
      match cron_words cron with
      | Some phrases ->
          let fits =
            List.find_opt
              (fun phrase -> List.length (Fuzzy.codepoints phrase) <= width)
              phrases
          in
          (match fits with
           | Some phrase -> phrase
           | None -> List.nth phrases (List.length phrases - 1))
      | None -> schedule row zone)
  | _ -> schedule row zone

let relative at_ms now zone =
  let delta = at_ms -. now in
  (* format.rs relative: a far date with no reading reads "" *)
  let far () =
    match at_opt zone at_ms with
    | Some when_ -> month_day when_
    | None -> ""
  in
  if delta > 0. then
    if delta < hour_ms then
      Printf.sprintf "in %dm" (int_of_float (Float.ceil (delta /. minute_ms)))
    else if delta < day_ms then
      Printf.sprintf "in %dh" (int_of_float (Float.floor (delta /. hour_ms)))
    else if delta < 7. *. day_ms then
      Printf.sprintf "in %dd" (int_of_float (Float.floor (delta /. day_ms)))
    else far ()
  else
    let ago = -.delta in
    if ago < minute_ms then "just now"
    else if ago < hour_ms then
      Printf.sprintf "%dm ago" (int_of_float (Float.floor (ago /. minute_ms)))
    else if ago < day_ms then
      Printf.sprintf "%dh ago" (int_of_float (Float.floor (ago /. hour_ms)))
    else if ago < 7. *. day_ms then
      Printf.sprintf "%dd ago" (int_of_float (Float.floor (ago /. day_ms)))
    else far ()

type tone = Plain | Warning | Error

let last_run row now zone =
  match row.last_run_at with
  | None -> None
  | Some at_ms ->
      let ago = relative at_ms now zone in
      (match row.last_outcome with
       | Some Expired -> None
       | Some Failed -> Some ("failed " ^ ago, Error)
       | Some Skipped -> Some ("skipped " ^ ago, Warning)
       | Some Disabled_outcome -> Some ("disabled " ^ ago, Warning)
       | _ -> Some (ago, Plain))

let when_next at_ms now zone full =
  if at_ms <= now then "due now"
  else
    (* format.rs when: either reading missing (an instant past
       the chrono years) leaves the relative wording *)
    match (at_opt zone at_ms, at_opt zone now) with
    | None, _ | _, None -> relative at_ms now zone
    | Some then_, Some today ->
    if at_ms -. now < hour_ms then
      let ago = relative at_ms now zone in
      if full then ago ^ ", at " ^ short_time then_ else ago
    else
      let diff =
        days_of_date then_.year then_.month then_.day
        - days_of_date today.year today.month today.day
      in
      if diff = 0 then short_time then_
      else if diff >= 1 && diff <= 6 then
        weekdays.(weekday_index then_) ^ " " ^ short_time then_
      else if full then date_time then_
      else month_day then_

let next_run row now zone =
  match row.status with
  | Paused -> "paused"
  | Done when row.last_outcome = Some Expired -> "expired"
  | Done -> "done"
  | Unknown_status -> ""
  | Active ->
      Option.fold ~none:""
        ~some:(fun at_ms -> when_next at_ms now zone false)
        row.next_due_at

let last_line row now zone =
  match last_run row now zone with
  | None ->
      let never = row.run_count = 0 && row.status = Done in
      ((if never then "Never ran" else "Not run yet"), Plain)
  | Some (text, tone) ->
      let text = if tone = Plain then "ran " ^ text else text in
      let text =
        if text = "" then text
        else
          String.make 1 (Char.uppercase_ascii text.[0])
          ^ String.sub text 1 (String.length text - 1)
      in
      if row.run_count = 0 then (text, tone)
      else (Printf.sprintf "%s, on run %d" text row.run_count, tone)

let schedule_line row now zone =
  let schedule = schedule row zone in
  let next =
    match (row.status, row.next_due_at) with
    | Active, Some at_ms -> "next " ^ when_next at_ms now zone true
    | _ -> next_run row now zone
  in
  if next = "" then schedule else schedule ^ " \xc2\xb7 " ^ next

(* Rows' order: failed (still runnable), active by next run,
   paused, done, unknown; by name, then id, inside each. *)
let order_compare a b =
  let rank row =
    match row.status with
    | Done -> 3
    | _ when row.last_outcome = Some Failed -> 0
    | Active -> 1
    | Paused -> 2
    | Unknown_status -> 4
  in
  let next row =
    match row.status with
    | Active -> Option.value row.next_due_at ~default:Float.infinity
    | _ -> Float.infinity
  in
  let by_rank = compare (rank a) (rank b) in
  if by_rank <> 0 then by_rank
  else
    let by_next = Float.compare (next a) (next b) in
    if by_next <> 0 then by_next
    else
      (* format.rs order: locale_compare on the name, so
         punctuation ranks in ICU order ("a_b" before "a-b"),
         not byte order *)
      let by_name = Fuzzy.locale_compare a.name b.name in
      if by_name <> 0 then by_name else String.compare a.id b.id

type offered = { pause : bool; resume : bool; run : bool; delete : bool }

let offered row =
  let active = row.status = Active in
  {
    pause = active;
    resume = row.status = Paused;
    run =
      active
      && (match row.trigger with Event _ -> false | _ -> true);
    delete = true;
  }

(* Rust str::lines().next(): a \r\n terminator loses its \r, a
   lone trailing \r stays *)
let first_line text =
  match String.index_opt text '\n' with
  | Some index ->
      let line = String.sub text 0 index in
      if
        String.length line > 0
        && line.[String.length line - 1] = '\r'
      then String.sub line 0 (String.length line - 1)
      else line
  | None -> text

(* char::is_whitespace over the whole id, not just space/tab *)
let has_rust_whitespace text =
  List.exists Fuzzy.is_rust_whitespace (Fuzzy.codepoints text)

let strip_prefix prefix text =
  if
    String.length text >= String.length prefix
    && String.sub text 0 (String.length prefix) = prefix
  then
    Some
      (String.sub text (String.length prefix)
         (String.length text - String.length prefix))
  else None

let run_session row =
  let first =
    Option.fold ~none:"" ~some:first_line row.last_output
  in
  let summary =
    match strip_prefix "Prompted " first with
    | Some _ as value -> value
    | None -> strip_prefix "Started subagent " first
  in
  match summary with
  | Some id
    when String.length id >= 4
         && String.sub id 0 4 = "ses_"
         && not (has_rust_whitespace id) ->
      Some id
  | _ -> (
      match row.action with
      | Prompt { target; _ } ->
          if row.run_count = 0 then None
          else
            (match target with
             | Session_target session -> Some session
             | Subagent_target _ ->
                 Some (Printf.sprintf "ses_%s_%d" row.id row.run_count)
             | Unknown_target -> None)
      | _ -> None)

let fix_prompt row =
  let head =
    Printf.sprintf "Fix the failing automation \xe2\x80\x9c%s\xe2\x80\x9d (%s)."
      row.name row.id
  in
  match
    Option.bind row.last_output (fun output ->
        let trimmed = trim output in
        if trimmed = "" then None else Some trimmed)
  with
  | None -> head
  | Some output ->
      let cps = Fuzzy.codepoints output in
      let skip = max 0 (List.length cps - 2000) in
      let kept =
        List.filteri (fun index _ -> index >= skip) cps
      in
      let buf = Buffer.create (String.length output) in
      List.iter (Fuzzy.encode_cp buf) kept;
      head ^ "\n\nError:\n" ^ Buffer.contents buf

let expires_text row zone =
  (* format.rs expires: zone.at, so an expiry past the chrono
     years is no expiry at all *)
  Option.bind row.expires (fun at_ms ->
      Option.map date_time (at_opt zone at_ms))

(* The last output without the server's delivery line. *)
let output_text row =
  match row.last_output with
  | None -> None
  | Some output ->
      (* trim_end() is Rust whitespace, a trailing no-break
         space or vertical tab included *)
      let output =
        let rec drop = function
          | cp :: rest when Fuzzy.is_rust_whitespace cp -> drop rest
          | rest -> rest
        in
        let kept =
          Fuzzy.codepoints output |> List.rev |> drop |> List.rev
        in
        let buf = Buffer.create (String.length output) in
        List.iter (Fuzzy.encode_cp buf) kept;
        Buffer.contents buf
      in
      let first = first_line output in
      let delivered =
        match strip_prefix "Prompted ses_" first with
        | Some _ as value -> value
        | None -> strip_prefix "Started subagent ses_" first
      in
      let rest =
        match delivered with
        | Some id when not (has_rust_whitespace id) -> (
            match String.index_opt output '\n' with
            | Some index ->
                String.sub output (index + 1)
                  (String.length output - index - 1)
            | None -> "")
        | _ -> output
      in
      if trim rest = "" then None else Some rest

let disabled_error error =
  let needle = "Automations are disabled" in
  let rec go i =
    i + String.length needle <= String.length error
    && (String.sub error i (String.length needle) = needle || go (i + 1))
  in
  go 0

(* ---------- list dialog (automations/mod.rs) ---------- *)

let schedule_width = 26
let last_width = 15
let next_width = 12

let char_count text = List.length (Fuzzy.codepoints text)

(* mod.rs cut: truncate to width chars, ellipsis with no space
   before it -- kept.trim_end() is Rust whitespace, so a
   no-break space or NEL before the ellipsis goes too, and a
   text that already ends in an ellipsis is trimmed the same
   way even when nothing was cut *)
let cut text width =
  let truncated = Tui_dialog.truncate_chars width text in
  if
    String.length truncated >= 3
    && String.sub truncated (String.length truncated - 3) 3 = "\xe2\x80\xa6"
  then
    let kept = String.sub truncated 0 (String.length truncated - 3) in
    let rec drop = function
      | cp :: rest when Fuzzy.is_rust_whitespace cp -> drop rest
      | rest -> rest
    in
    let kept =
      Fuzzy.codepoints kept |> List.rev |> drop |> List.rev
    in
    let buffer = Buffer.create (String.length text) in
    List.iter (Fuzzy.encode_cp buffer) kept;
    Buffer.contents buffer ^ "\xe2\x80\xa6"
  else truncated

let pad_right width text =
  text ^ String.make (max 0 (width - char_count text)) ' '

let pad_left width text =
  String.make (max 0 (width - char_count text)) ' ' ^ text

type cells = {
  name : string;
  middle : (string * tone) list;
  right : (string * tone) option;
}

(* mod.rs cells: name column, schedule (from 76 cells) and last
   run columns, next run at the right; below 43 cells one right
   cell where a failure/skip wins over the next run. *)
let cells row text now zone =
  let last = last_run row now zone in
  let next = next_run row now zone in
  let wide = text >= 76 in
  let middle = (not wide) && text >= 43 in
  let name_width =
    if wide then text - 56
    else if middle then text - 29
    else max 0 (text - (last_width + 1))
  in
  let padded text width = pad_right width (cut text (max 0 (width - 2))) in
  let name = padded row.name name_width in
  if (not wide) && not middle then
    let cell, tone =
      match last with
      | Some (text, tone) when tone <> Plain -> (text, tone)
      | _ -> (next, Plain)
    in
    let right =
      if cell = "" then None
      else Some (pad_left last_width (cut cell last_width), tone)
    in
    { name; middle = []; right }
  else
    let last_text, tone =
      Option.value last ~default:("", Plain)
    in
    let columns =
      (if wide then
         [
           ( padded
               (schedule_in row zone (schedule_width - 2))
               schedule_width,
             Plain );
         ]
       else [])
      @ [ (pad_left last_width (cut last_text last_width), tone) ]
    in
    let right =
      if next = "" then None else Some (pad_left next_width next, Plain)
    in
    { name; middle = columns; right }

type list_state = {
  rows : (row list, string) result option; (* None = loading *)
  order : string list;
  creatable : bool;
  busy : string list;
  running_ids : string list;
  armed : string option;
  refused : (string * string) option;
}

let empty_list_state =
  {
    rows = None;
    order = [];
    creatable = false;
    busy = [];
    running_ids = [];
    armed = None;
    refused = None;
  }

(* arrived(): keep the order since the dialog opened; unseen rows
   go after, in sorted order. *)
let arrived state result =
  match result with
  | Result.Error _ -> { state with rows = Some result }
  | Result.Ok rows ->
      let sorted = List.sort order_compare rows in
      let order =
        List.filter
          (fun id -> List.exists (fun row -> row.id = id) rows)
          state.order
      in
      let order =
        List.fold_left
          (fun order row ->
            if List.mem row.id order then order else order @ [ row.id ])
          order sorted
      in
      { state with rows = Some result; order }

let ordered_rows state =
  match state.rows with
  | Some (Result.Ok rows) ->
      List.filter_map
        (fun id -> List.find_opt (fun row -> row.id = id) rows)
        state.order
  | _ -> []

let row_by_id state id =
  match state.rows with
  | Some (Result.Ok rows) -> List.find_opt (fun row -> row.id = id) rows
  | _ -> None

let creatable state =
  state.creatable
  &&
  match state.rows with
  | Some (Result.Error error) -> not (disabled_error error)
  | _ -> true

(* empty(): what an empty list says, and whether it is an error. *)
let empty_text state matching =
  match state.rows with
  | None -> ("Loading automations\xe2\x80\xa6", false)
  | Some (Result.Ok rows) when matching && rows <> [] ->
      ("No automation matches", false)
  | Some (Result.Ok _) -> ("No automations in this project yet", false)
  | Some (Result.Error error) when disabled_error error ->
      ("Automations are turned off on the server", false)
  | Some (Result.Error error) ->
      ("Could not load automations: " ^ first_line error, true)

let dialog_size terminal_width =
  if terminal_width >= 120 then Tui_dialog.Xlarge else Tui_dialog.Large

let tone_color theme = function
  | Plain -> None
  | Warning -> Some theme.Tui_theme.text_feedback_warning.base
  | Error -> Some theme.Tui_theme.text_feedback_error.base

(* The list dialog. [selected] is the focused row id (footer
   actions follow it); [focus] preselects a row on open (back
   from the open automation). *)
let list_dialog ~theme ~color_enabled ~terminal_width ~now ~zone ~directory
    ~selected ~focus state =
  let size = dialog_size terminal_width in
  let width =
    min (Tui_dialog.dialog_width size) (max 0 (terminal_width - 2))
  in
  let text = max 0 (width - (2 * Tui_dialog.dialog_list_inset)) in
  let options =
    ordered_rows state
    |> List.map (fun row ->
           let cells = cells row text now zone in
           let description_spans =
             match cells.middle with
             | [] -> None
             | middle ->
                 Some
                   (List.map
                      (fun (cell, tone) -> (cell, tone_color theme tone))
                      middle)
           in
           (* dialogs/automations options(): the right cell's tone
              is footer_fg, kept on the highlighted row *)
           let footer, footer_fg =
             match cells.right with
             | None -> (None, None)
             | Some (cell, tone) -> (Some cell, tone_color theme tone)
           in
           let item =
             Tui_dialog.make_item ~value:row.id ~title:cells.name
               ?description:
                 (Option.map
                    (fun spans ->
                      String.concat " " (List.map fst spans))
                    description_spans)
               ?description_spans ?footer ?footer_fg
               ~search_text:(row.name ^ " " ^ schedule row zone)
               ~no_truncate:true
               ?gutter:
                 (if List.mem row.id state.running_ids || row.running
                  then Some "\xe2\x97\x90"
                  else None)
               ()
           in
           let item =
             if state.armed = Some row.id then
               {
                 item with
                 Tui_dialog.title = "Press ctrl+d again to confirm";
                 description = None;
                 description_spans = None;
                 row_bg =
                   Some theme.Tui_theme.background_action_destructive.focused;
                 row_fg =
                   Some theme.Tui_theme.text_action_destructive.focused;
               }
             else item
           in
           match state.refused with
           | Some (id, refused) when id = row.id ->
               {
                 item with
                 Tui_dialog.description = Some refused;
                 description_spans =
                   Some
                     [
                       ( refused,
                         Some theme.Tui_theme.text_feedback_error.base );
                     ];
                 footer = None;
               }
           | _ -> item)
  in
  let selected_row =
    Option.bind selected (row_by_id state)
  in
  let searching_actions =
    (* actions(): new is secondary (dialog run), the row actions
       primary; hidden when the row does not offer them. The
       caller rebuilds on selection/search change, so hidden
       here is final for this frame. *)
    let offered =
      Option.map offered selected_row
    in
    let show condition =
      match offered with Some offered -> condition offered | None -> false
    in
    (if creatable state then [ ("new", "ctrl+a") ] else [])
    @ (if show (fun o -> o.pause || o.resume) then
         [
           ( (if show (fun o -> o.resume) then "resume" else "pause"),
             "space" );
         ]
       else [])
    @ (if show (fun o -> o.run) then [ ("run now", "ctrl+r") ] else [])
    @ (if show (fun o -> o.delete) then [ ("delete", "ctrl+d") ] else [])
  in
  let secondary = if creatable state then 1 else 0 in
  let empty, empty_error = empty_text state false in
  let no_match, _ = empty_text state true in
  let placeholder =
    match Tui_screens.basename directory with
    | "" -> "Search automations"
    | name -> "Search automations in " ^ name
  in
  Tui_dialog.create ~theme ~color_enabled ~kind:Tui_dialog.Commands
    ~title:"Automations" ~title_placeholder:placeholder
    ~search_in_title:true ~flat:true ~size
    ~footer_actions:searching_actions ~footer_secondary:secondary
    ~empty_view:empty ~no_match_view:no_match ~empty_error
    ~preserve_selection:true ?focus_target:focus options

(* ---------- working directory menu ---------- *)

(* working_directory.rs options / usePathActions: copy path,
   reveal folder, workspaces. *)
let working_directory_dialog ~theme ~color_enabled ~directory
    ?exists:_ () =
  (* dialogs/working_directory.rs show(): the folder is always
     Some(directory), so Reveal folder lists even when the
     directory no longer exists *)
  Tui_dialog.create ~theme ~color_enabled ~kind:Tui_dialog.Commands
    ~title:"Working directory" ~title_placeholder:"Search"
    ~render_filter:false ~flat:true
    ([ Tui_dialog.make_item ~value:"location.copy" ~title:"Copy path"
         ~description:directory ();
       Tui_dialog.make_item ~value:"location.open"
         ~title:"Reveal folder"
         ~description:"in system file manager" () ]
     @ [
         Tui_dialog.make_item ~value:"session.move" ~title:"Workspaces"
           ~description:"to another working directory" ();
       ])

(* ---------- open automation (mod.rs opened) ---------- *)

type detail = {
  title : string;
  title_prefix : string;
  (* rich lines: (text, fg) segments per line *)
  lines : (string * Tui_theme.color option) list list;
  footer_actions : (string * string) list;
  footer_secondary : int;
  (* whole-view (execute dialog) payload when a body was cut *)
  whole :
    (string * string option * string * string option * bool) option;
    (* label, filetype, body, output, failed *)
  session : string option;
  failed : bool;
}

let tilde ~home directory =
  if home <> "" && directory = home then "~"
  else if
    home <> ""
    && String.length directory > String.length home
    && String.sub directory 0 (String.length home) = home
    && directory.[String.length home] = '/'
  then
    "~"
    ^ String.sub directory (String.length home)
        (String.length directory - String.length home)
  else directory

(* opened(): facts, action body preview and output preview, each
   shortened to fit one screen; footer keys f/v/o (secondary)
   then ctrl+r/space/ctrl+d (primary). [session_title] resolves
   a prompt target's session title when known. *)
let detail ?(spinner = "\xe2\x8b\xaf") ~theme ~terminal_width ~terminal_height ~now ~zone ~directory
    ~home ~running ~armed ~refused ~session_title row =
  let size = dialog_size terminal_width in
  let width =
    min (Tui_dialog.dialog_width size) (max 0 (terminal_width - 2))
  in
  let room = max 0 (width - (2 * Tui_dialog.dialog_inset)) in
  let muted = Some theme.Tui_theme.text_muted in
  let base = Some theme.Tui_theme.text_base in
  let error_fg = Some theme.Tui_theme.text_feedback_error.base in
  let status_line =
    if running then [ (spinner ^ " Running\xe2\x80\xa6", base) ]
    else
      let text, tone = last_line row now zone in
      [ (text, Option.fold ~none:base ~some:(fun c -> Some c) (tone_color theme tone)) ]
  in
  let schedule_line =
    let line = schedule_line row now zone in
    (* the next run on its own line where both do not fit *)
    let marker = " \xc2\xb7 " in
    let rec find i =
      if i + String.length marker > String.length line then None
      else if String.sub line i (String.length marker) = marker then Some i
      else find (i + 1)
    in
    match find 0 with
    | Some index when char_count line > room ->
        [
          String.sub line 0 index;
          String.sub line (index + String.length marker)
            (String.length line - index - String.length marker);
        ]
    | _ -> [ line ]
  in
  let more =
    (if row.directory <> directory then [ tilde ~home row.directory ]
     else [])
    @ (match expires_text row zone with
       | Some expires when row.status <> Done -> [ "stops " ^ expires ]
       | _ -> [])
  in
  let facts =
    [ status_line ]
    @ List.map (fun line -> [ (line, base) ]) schedule_line
    @ (if more = [] then []
       else [ [ (String.concat " \xc2\xb7 " more, muted) ] ])
    @ (match refused with
       | Some refused -> [ [ (refused, error_fg) ] ]
       | None -> [])
  in
  let facts_rows = List.length facts in
  let output = output_text row in
  let quiet =
    output = None && row.run_count > 0 && run_session row = None
  in
  let blocks = 1 + if output <> None || quiet then 1 else 0 in
  let most = max 3 (terminal_height - (terminal_height / 4) - 10) in
  let lines_budget =
    let value = ((max 0 (most - facts_rows)) / blocks) - 2 in
    max 1 (min 6 value)
  in
  let body_width = max 20 room in
  let heading label total shown =
    if total > shown then
      Printf.sprintf "%s \xc2\xb7 %d lines" label total
    else label
  in
  let cut = ref false in
  let label, filetype, body, action_lines =
    match row.action with
    | Prompt { prompt; target } ->
        let to_label =
          match target with
          | Session_target session -> (
              match session_title session with
              | Some title ->
                  Printf.sprintf "Prompt to \xe2\x80\x9c%s\xe2\x80\x9d" title
              | None -> "Prompt to its session")
          | Subagent_target subagent ->
              Printf.sprintf "Prompt to a new %s subagent each run" subagent
          | Unknown_target -> "Prompt"
        in
        let dense =
          String.split_on_char '\n' prompt
          |> List.filter (fun line -> trim line <> "")
          |> String.concat "\n"
        in
        let preview, over, _ =
          Tui_util.collapse_shell_command dense lines_budget body_width
        in
        if over then cut := true;
        let total = List.length (String.split_on_char '\n' prompt) in
        ( "Prompt",
          None,
          prompt,
          [ [ (heading to_label total (if over then 0 else total), muted) ] ]
          @ List.map
              (fun line -> [ (line, base) ])
              (String.split_on_char '\n' preview) )
    | Code { code; args } ->
        let source = String.split_on_char '\n' code in
        let args_text =
          match args with
          | Some args when lines_budget > 1 -> Some (Json.to_string args)
          | _ -> None
        in
        let shown =
          min
            (if args_text <> None then max 1 (lines_budget - 1)
             else lines_budget)
            (List.length source)
        in
        let digits = String.length (string_of_int (max 1 shown)) in
        let code_room = max 1 (body_width - digits - 1) in
        let preview =
          List.filteri (fun i _ -> i < shown) source
          |> List.map (fun line -> Tui_dialog.truncate_chars code_room line)
        in
        let preview =
          if List.length source > shown && preview <> [] then
            List.mapi
              (fun i line ->
                if i = List.length preview - 1 then
                  let trimmed =
                    Tui_dialog.truncate_chars
                      (max 0 (code_room - 1)) line
                  in
                  let trimmed =
                    if
                      String.length trimmed >= 3
                      && String.sub trimmed
                           (String.length trimmed - 3) 3
                         = "\xe2\x80\xa6"
                    then String.sub trimmed 0 (String.length trimmed - 3)
                    else trimmed
                  in
                  trimmed ^ "\xe2\x80\xa6"
                else line)
              preview
          else preview
        in
        if List.length source > shown then cut := true;
        let numbered =
          List.mapi
            (fun i line ->
              [
                ( pad_left digits (string_of_int (i + 1)) ^ " ",
                  muted );
                (line, base);
              ])
            preview
        in
        let args_lines =
          match args_text with
          | None -> []
          | Some args ->
              let line = "args " ^ args in
              if char_count line > body_width then cut := true;
              [ [ (Tui_dialog.truncate_chars body_width line, muted) ] ]
        in
        let body =
          match args with
          | Some args ->
              let rec strip_end i =
                if
                  i > 0
                  && (code.[i - 1] = '\n' || code.[i - 1] = ' '
                      || code.[i - 1] = '\t' || code.[i - 1] = '\r')
                then strip_end (i - 1)
                else i
              in
              String.sub code 0 (strip_end (String.length code))
              ^ "\n\n// args: " ^ Json.to_string args
          | None -> code
        in
        ( "Code",
          Some "typescript",
          body,
          [ [ (heading "Code" (List.length source) shown, muted) ] ]
          @ numbered @ args_lines )
    | Shell command ->
        let preview, over, _ =
          Tui_util.collapse_shell_command ("$ " ^ command) 2 body_width
        in
        if over then cut := true;
        ( "Command",
          Some "bash",
          command,
          [ [ ("Shell", muted) ] ]
          @ List.map
              (fun line -> [ (line, base) ])
              (String.split_on_char '\n' preview) )
    | Unknown_action tag ->
        ( "Action",
          None,
          "",
          [ [ (Printf.sprintf "A %s action" tag, muted) ] ] )
  in
  let failed = row.last_outcome = Some Failed in
  let output_lines =
    match output with
    | Some output ->
        let shell =
          match row.action with Shell _ -> true | _ -> false
        in
        let total = List.length (String.split_on_char '\n' output) in
        let preview =
          match (shell, lines_budget) with
          | true, 1 ->
              String.split_on_char '\n' output
              |> List.rev
              |> List.find_opt (fun line -> trim line <> "")
              |> Option.value ~default:""
          | true, _ ->
              Tui_util.collapse_tail output lines_budget
                (lines_budget * body_width)
          | false, _ ->
              fst
                (Tui_util.collapse_tool_output output lines_budget
                   (lines_budget * body_width))
        in
        let preview =
          String.split_on_char '\n' preview
          |> List.map (fun line ->
                 Tui_dialog.truncate_chars body_width line)
        in
        let over = total > lines_budget in
        if over then cut := true;
        [ [
            ( heading "Output" total
                (if over && not (shell && lines_budget > 1) then 0
                 else total),
              muted );
          ] ]
        @ List.map
            (fun line ->
              [ (line, if failed then error_fg else base) ])
            preview
    | None ->
        if quiet then
          [ [ ("Output", muted) ]; [ ("No output", muted) ] ]
        else []
  in
  let whole =
    if !cut then Some (label, filetype, body, output, failed) else None
  in
  let session = run_session row in
  let narrow = terminal_width < 80 in
  let title_of long short = if narrow then short else long in
  let secondary =
    (if failed then [ (title_of "fix in session" "fix", "f") ] else [])
    @ (if whole <> None then [ (title_of "show all" "all", "v") ] else [])
    @ (if session <> None then
         [ (title_of "open session" "open", "o") ]
       else [])
  in
  let offered = offered row in
  let primary =
    (if offered.run && not running then
       [ (title_of "run now" "run", "ctrl+r") ]
     else [])
    @ (if offered.pause || offered.resume then
         [ ((if offered.resume then "resume" else "pause"), "space") ]
       else [])
    @ [
        ( (if armed then
             title_of "press ctrl+d again to delete" "confirm"
           else "delete"),
          "ctrl+d" );
      ]
  in
  {
    title = row.name;
    title_prefix = "Automations \xe2\x80\xba ";
    lines =
      facts @ [ [] ] @ action_lines
      @ (if output_lines = [] then [] else [ [] ] @ output_lines);
    footer_actions = secondary @ primary;
    footer_secondary = List.length secondary;
    whole;
    session;
    failed;
  }
