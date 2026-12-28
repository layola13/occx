(* Unit-test transcription round 16 (appserver line):
   thread/list pagination cursor value arms, semantic 1:1
   from upstream thread-store/src/local/list_threads.rs
   (list_threads: cursor parsed by rollout parse_cursor,
   failure is InvalidRequest "invalid cursor: {cursor}";
   list_section_threads: section-position sorting requires
   a section filter, cursor is "{position_millis}|{thread_id}"
   with position.parse::<i64>() + DateTime::from_timestamp_
   millis + ThreadId::from_string, same invalid-cursor
   wording), rollout/src/list.rs (parse_cursor: rsplit_once
   '|' with a ThreadId tie-breaker, then OffsetDateTime
   Rfc3339, falling back to the legacy filename format
   [year]-[month]-[day]T[hour]-[minute]-[second] assumed
   UTC; Cursor Serialize is "{rfc3339}|{id}" or "{rfc3339}"),
   rollout/src/state_db_tests.rs
   (cursor_to_anchor_normalizes_timestamp_format legacy arm,
   cursor_to_anchor_preserves_recency_tie_breaker) and
   thread-store list_threads_rejects_invalid_cursor
   ("not-a-cursor" rejects).  The app-server arm
   (thread_processor.rs thread_list_response_inner) passes
   the cursor to the store after the relation/originator/
   project/cwd/includeAttached guards; a store
   InvalidRequest surfaces as invalid_request (-32600).

   Fail-open cluster this round closes: the occx arm
   pre-checked the cursor by shape only (any RFC3339-looking
   prefix, any all-digit string, any "{digits}|{anything}"),
   then re-parsed with int_of_string_opt / epoch_of_rfc3339
   and treated a parse failure as no anchor, so a malformed
   cursor (bad month/day/time, bare epoch millis, hex,
   overflow digits, "{millis}|not-a-uuid", an RFC3339
   timestamp with a non-uuid tie-breaker) silently returned
   the first page instead of rejecting, and the minted
   nextCursor was the section-position "{millis}|{id}" shape
   on every sort key.  Section-position sorting without a
   section filter also listed instead of rejecting.

   Lion four-class: pure semantic = the cursor parse/encode
   decisions below (RFC3339 + legacy timestamp, uuid
   tie-breaker normalized, section millis|uuid, section
   filter requirement, wording); mock IO = in-process
   dispatch probes in codex_selftest.ml (malformed cursors
   reject on thread/list with no page returned, valid
   RFC3339/legacy/offset cursors page, minted nextCursor
   round-trips, section arm keeps millis|uuid); blocked =
   live state-DB/rollout listing behind a passing cursor
   (anchor row resolution in SQLite, scan caps) and the 14
   native census arms (13 windows / 1 macOS, cfg
   re-audited this round, none fake-converted);
   implementation detail = the anchor is carried as epoch
   millis (sub-millisecond cursor fractions truncate toward
   the millisecond, matching the occx second-granular sort
   keys) and chrono's from_timestamp_millis range is
   approximated by a millis bound.  ococ overlap: none (no
   app-server thread/list surface); registered only. *)

let blocked_count = 14
let blocked_windows_count = 13
let blocked_macos_count = 1
let blocked_converted_this_round = 0

let transcribed_modules =
  [
    "thread-store/src/local/list_threads.rs";
    "rollout/src/list.rs";
    "rollout/src/state_db_tests.rs";
    "app-server/src/request_processors/thread_processor.rs";
  ]

let invalid_request_error_code = -32600

let section_filter_required_error =
  "section-position sorting requires a section filter"

let invalid_cursor_error cursor =
  Printf.sprintf "invalid cursor: %s" cursor

(* An accepted cursor: epoch-millis anchor plus the optional
   normalized thread-id tie-breaker. *)
type anchor = { anchor_ms : int; anchor_id : string option }

let is_digit c = c >= '0' && c <= '9'

let int_at text start len =
  let part = String.sub text start len in
  if String.for_all is_digit part then int_of_string_opt part
  else None

let days_in_month year month =
  match month with
  | 1 | 3 | 5 | 7 | 8 | 10 | 12 -> 31
  | 4 | 6 | 9 | 11 -> 30
  | 2 ->
      if year mod 4 = 0 && (year mod 100 <> 0 || year mod 400 = 0)
      then 29
      else 28
  | _ -> 0

(* Days since 1970-01-01 (Howard Hinnant's algorithm), the
   inverse of the civil conversion in codex_thread_store. *)
let days_of_civil year month day =
  let year = if month <= 2 then year - 1 else year in
  let era = (if year >= 0 then year else year - 399) / 400 in
  let yoe = year - (era * 400) in
  let mp = if month > 2 then month - 3 else month + 9 in
  let doy = ((153 * mp + 2) / 5) + day - 1 in
  let doe = (yoe * 365) + (yoe / 4) - (yoe / 100) + doy in
  (era * 146097) + doe - 719468

let civil_of_epoch epoch =
  let days = epoch / 86400 and secs = epoch mod 86400 in
  let secs = if secs < 0 then secs + 86400 else secs in
  let days =
    if epoch < 0 && epoch mod 86400 <> 0 then days - 1 else days
  in
  let z = days + 719468 in
  let era = (if z >= 0 then z else z - 146096) / 146097 in
  let doe = z - (era * 146097) in
  let yoe = (doe - (doe / 1460) + (doe / 36524) - (doe / 146096)) / 365 in
  let y = yoe + (era * 400) in
  let doy = doe - ((365 * yoe) + (yoe / 4) - (yoe / 100)) in
  let mp = (5 * doy + 2) / 153 in
  let d = doy - ((153 * mp + 2) / 5) + 1 in
  let m = if mp < 10 then mp + 3 else mp - 9 in
  let y = if m <= 2 then y + 1 else y in
  (y, m, d, secs / 3600, secs mod 3600 / 60, secs mod 60)

(* "YYYY-MM-DDThh" prefix shared by both timestamp shapes;
   returns (epoch_seconds_at_midnight_utc, hour) with the
   date and hour validated (month/day incl. leap years). *)
let date_hour_prefix text =
  if
    String.length text < 13
    || text.[4] <> '-' || text.[7] <> '-' || text.[10] <> 'T'
  then None
  else
    match
      ( int_at text 0 4, int_at text 5 2, int_at text 8 2,
        int_at text 11 2 )
    with
    | Some year, Some month, Some day, Some hour
      when month >= 1 && month <= 12 && day >= 1
           && day <= days_in_month year month && hour <= 23 ->
        Some ((days_of_civil year month day * 86400), hour)
    | _ -> None

let minute_second text sep =
  if
    String.length text < 19 || text.[13] <> sep || text.[16] <> sep
  then None
  else
    match (int_at text 14 2, int_at text 17 2) with
    | Some minute, Some second when minute <= 59 && second <= 59 ->
        Some (minute, second)
    | _ -> None

(* OffsetDateTime::parse(_, &Rfc3339) at millis precision:
   YYYY-MM-DDThh:mm:ss[.fraction](Z|+hh:mm|-hh:mm), the
   whole string consumed. *)
let rfc3339_anchor_ms text =
  match (date_hour_prefix text, minute_second text ':') with
  | Some (midnight, hour), Some (minute, second) ->
      let len = String.length text in
      let fraction_ms, rest =
        if len > 19 && text.[19] = '.' then
          let rec scan i =
            if i < len && is_digit text.[i] then scan (i + 1)
            else i
          in
          let stop = scan 20 in
          if stop = 20 then (None, "")
          else
            let digits = String.sub text 20 (stop - 20) in
            let millis =
              int_of_string
                (String.sub (digits ^ "000") 0 3)
            in
            ( Some millis,
              String.sub text stop (len - stop) )
        else if len >= 19 then
          (Some 0, String.sub text 19 (len - 19))
        else (None, "")
      in
      let offset_seconds =
        match fraction_ms with
        | None -> None
        | Some _ -> (
            if rest = "Z" then Some 0
            else if
              String.length rest = 6
              && (rest.[0] = '+' || rest.[0] = '-')
              && rest.[3] = ':'
            then
              match (int_at rest 1 2, int_at rest 4 2) with
              | Some oh, Some om when oh <= 23 && om <= 59 ->
                  let magnitude = (oh * 3600) + (om * 60) in
                  Some
                    (if rest.[0] = '-' then -magnitude
                     else magnitude)
              | _ -> None
            else None)
      in
      (match (fraction_ms, offset_seconds) with
       | Some fraction_ms, Some offset_seconds ->
           Some
             (((midnight + (hour * 3600) + (minute * 60) + second
                - offset_seconds)
               * 1000)
              + fraction_ms)
       | _ -> None)
  | _ -> None

(* Legacy filename timestamp
   [year]-[month]-[day]T[hour]-[minute]-[second], assumed
   UTC, exactly 19 chars. *)
let legacy_anchor_ms text =
  if String.length text <> 19 then None
  else
    match (date_hour_prefix text, minute_second text '-') with
    | Some (midnight, hour), Some (minute, second) ->
        Some
          ((midnight + (hour * 3600) + (minute * 60) + second)
           * 1000)
    | _ -> None

let timestamp_anchor_ms text =
  match rfc3339_anchor_ms text with
  | Some _ as parsed -> parsed
  | None -> legacy_anchor_ms text

(* rollout parse_cursor: rsplit_once '|' -- the suffix must
   be a ThreadId (uuid forms, normalized), the prefix an
   RFC3339 or legacy timestamp. *)
let parse_cursor cursor =
  let timestamp, anchor_id =
    match String.rindex_opt cursor '|' with
    | Some bar ->
        ( String.sub cursor 0 bar,
          Some
            (String.sub cursor (bar + 1)
               (String.length cursor - bar - 1)) )
    | None -> (cursor, None)
  in
  let anchor_id =
    match anchor_id with
    | None -> Ok None
    | Some raw -> (
        match
          Codex_appserver_unit_thread_id_parse_normalize_semantics
          .normalized raw
        with
        | Some normalized -> Ok (Some normalized)
        | None -> Error ())
  in
  match (timestamp_anchor_ms timestamp, anchor_id) with
  | Some anchor_ms, Ok anchor_id -> Ok { anchor_ms; anchor_id }
  | _ -> Error (invalid_cursor_error cursor)

(* Cursor Serialize: RFC3339 (fraction only when nonzero)
   plus "|{id}" when a tie-breaker is present. *)
let encode_cursor ~anchor_ms ~anchor_id =
  let epoch = anchor_ms / 1000 in
  let millis = anchor_ms mod 1000 in
  let epoch, millis =
    if millis < 0 then (epoch - 1, millis + 1000)
    else (epoch, millis)
  in
  let y, mo, d, hh, mm, ss = civil_of_epoch epoch in
  let base =
    if millis = 0 then
      Printf.sprintf "%04d-%02d-%02dT%02d:%02d:%02dZ" y mo d hh
        mm ss
    else
      Printf.sprintf "%04d-%02d-%02dT%02d:%02d:%02d.%03dZ" y mo
        d hh mm ss millis
  in
  match anchor_id with
  | Some id -> base ^ "|" ^ id
  | None -> base

(* Section-position cursor (list_section_threads):
   split_once '|' on "{position_millis}|{thread_id}",
   position.parse::<i64>() (optional sign, digits only)
   inside chrono's from_timestamp_millis range. *)
let parse_i64_millis text =
  let body =
    if
      String.length text > 0
      && (text.[0] = '-' || text.[0] = '+')
    then String.sub text 1 (String.length text - 1)
    else text
  in
  if body = "" || not (String.for_all is_digit body) then None
  else
    match Int64.of_string_opt text with
    | Some value
      when value >= -8334632851200000L
           && value <= 8334601228800000L ->
        Some (Int64.to_int value)
    | _ -> None

let parse_section_cursor cursor =
  match String.index_opt cursor '|' with
  | None -> Error (invalid_cursor_error cursor)
  | Some bar -> (
      let position = String.sub cursor 0 bar in
      let raw_id =
        String.sub cursor (bar + 1)
          (String.length cursor - bar - 1)
      in
      match
        ( parse_i64_millis position,
          Codex_appserver_unit_thread_id_parse_normalize_semantics
          .normalized raw_id )
      with
      | Some anchor_ms, Some anchor_id ->
          Ok { anchor_ms; anchor_id = Some anchor_id }
      | _ -> Error (invalid_cursor_error cursor))

let encode_section_cursor ~anchor_ms ~anchor_id =
  Printf.sprintf "%d|%s" anchor_ms anchor_id

(* The store arm a sort key dispatches to: section-position
   needs a concrete section filter before its cursor is
   even parsed; every other key uses parse_cursor. *)
let parse_list_cursor ~sort_key ~section_id cursor =
  match cursor with
  | None -> Ok None
  | Some cursor ->
      if sort_key = "section_position" then
        match section_id with
        | Some (Some _) -> (
            match parse_section_cursor cursor with
            | Ok anchor -> Ok (Some anchor)
            | Error _ as error -> error)
        | _ -> Error section_filter_required_error
      else
        match parse_cursor cursor with
        | Ok anchor -> Ok (Some anchor)
        | Error _ as error -> error

let section_sort_gate ~sort_key ~section_id =
  if sort_key = "section_position" then
    match section_id with
    | Some (Some _) -> Ok ()
    | _ -> Error section_filter_required_error
  else Ok ()
