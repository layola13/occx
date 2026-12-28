(* Split from codex_config_execution_backend.ml (5790 lines) to satisfy the
   <=2000-line source-file rule; code moved verbatim, semantics
   unchanged.  Upstream sources for the whole exec body are noted
   in the codex_config_execution_backend.ml facade header; this part covers:
   PAC host-object body (ECMA Date, RegExp host object,
   String/Array/Object/Number prototypes over the
   Codex_config_ecma_regexp_json_rendering/interp engines), precision corners
   (v-flag, \\q{...}, RGI_Emoji) and crate goldens r13.
   Parts form an include chain in original order, so every name
   stays in scope unqualified exactly as in the single file, and
   the facade re-exports the last part. *)

include Codex_config_schemars_generator

(* ---------- PAC host-object本体 (Date / RegExp / prototypes) ---------- *)

(* Round-12 residue: PAC regex literals, prototypes and the
   Date host object were loud errors outside the PAC subset.
   This is their本体 semantics, executable standalone and
   wireable into the interpreter: ECMA-262 Date time-value
   arithmetic, RegExp host object over the round-12 ECMA v2
   engine, and the String/Array/Object/Number prototype
   methods PAC scripts use.  Clock and timezone offset are
   injected facts; nothing reads the system clock. *)

type js_value =
  | Js_undefined
  | Js_null
  | Js_bool of bool
  | Js_number of float
  | Js_string of string
  | Js_array of js_value list
  | Js_object of (string * js_value) list

let js_typeof = function
  | Js_undefined -> "undefined"
  | Js_null -> "object"
  | Js_bool _ -> "boolean"
  | Js_number _ -> "number"
  | Js_string _ -> "string"
  | Js_array _ | Js_object _ -> "object"

let js_truthy = function
  | Js_undefined | Js_null -> false
  | Js_bool b -> b
  | Js_number n -> n <> 0.0 && n = n
  | Js_string s -> s <> ""
  | Js_array _ | Js_object _ -> true

let rec js_to_string = function
  | Js_undefined -> "undefined"
  | Js_null -> "null"
  | Js_bool b -> if b then "true" else "false"
  | Js_number n -> js_number_to_string n
  | Js_string s -> s
  | Js_array items ->
      String.concat ","
        (List.map
           (function
             | Js_undefined | Js_null -> ""
             | value -> js_to_string value)
           items)
  | Js_object _ -> "[object Object]"

and js_number_to_string n =
  if n <> n then "NaN"
  else if n = infinity then "Infinity"
  else if n = neg_infinity then "-Infinity"
  else if n = 0.0 then "0"
  else Eff.ryu_format n

let rec js_to_number = function
  | Js_undefined -> nan
  | Js_null -> 0.0
  | Js_bool b -> if b then 1.0 else 0.0
  | Js_number n -> n
  | Js_string s -> js_string_to_number s
  | Js_array items -> js_string_to_number (js_to_string (Js_array items))
  | Js_object _ -> nan

and js_string_to_number s =
  let s = trim s in
  if s = "" then 0.0
  else if s = "Infinity" || s = "+Infinity" then infinity
  else if s = "-Infinity" then neg_infinity
  else if starts_with s "0x" || starts_with s "0X" then
    (match int_of_string_opt s with
     | Some n -> float_of_int n
     | None -> nan)
  else
    match float_of_string_opt s with
    | Some n -> n
    | None -> nan

let js_to_integer_or_infinity value =
  let n = js_to_number value in
  if n <> n then 0.0
  else if n = infinity || n = neg_infinity then n
  else if n >= 0.0 then floor n
  else ceil n

(* --- Date --- *)

(* ECMA time value: ms since 1970-01-01T00:00:00Z, range
   ±8.64e15 (100,000,000 days); outside = Invalid Date (NaN). *)
let date_time_clip ms =
  if ms <> ms || abs_float ms > 8.64e15 then nan else float_of_int (int_of_float ms)

let days_from_civil year month day =
  let y = if month <= 2 then year - 1 else year in
  let era = (if y >= 0 then y else y - 399) / 400 in
  let yoe = y - (era * 400) in
  let mp = (month + 9) mod 12 in
  let doy = ((153 * mp) + 2) / 5 + day - 1 in
  let doe = (yoe * 365) + (yoe / 4) - (yoe / 100) + doy in
  (era * 146097) + doe - 719468

let civil_from_days days =
  let z = days + 719468 in
  let era = (if z >= 0 then z else z - 146096) / 146097 in
  let doe = z - (era * 146097) in
  let yoe = (doe - (doe / 1460) + (doe / 36524) - (doe / 146096)) / 365 in
  let y = yoe + (era * 400) in
  let doy = doe - ((365 * yoe) + (yoe / 4) - (yoe / 100)) in
  let mp = ((5 * doy) + 2) / 153 in
  let day = doy - ((153 * mp + 2) / 5) + 1 in
  let month = if mp < 10 then mp + 3 else mp - 9 in
  ((if month <= 2 then y + 1 else y), month, day)

let is_leap_year year =
  year mod 4 = 0 && (year mod 100 <> 0 || year mod 400 = 0)

let days_in_month year month =
  match month with
  | 1 | 3 | 5 | 7 | 8 | 10 | 12 -> 31
  | 4 | 6 | 9 | 11 -> 30
  | 2 -> if is_leap_year year then 29 else 28
  | _ -> 30

(* MakeDay: month/day overflow rolls over (month 12 = next
   January, day 0 = last day of previous month). *)
let date_make_day year month day =
  let total_months = (year * 12) + month in
  let year =
    if total_months >= 0 then total_months / 12
    else - ((-total_months + 11) / 12)
  in
  let month = total_months - (year * 12) in
  days_from_civil year (month + 1) 1 + (day - 1)

let date_make_time hour minute second ms =
  ((hour * 60 + minute) * 60 + second) * 1000 + ms

let date_utc year month day hour minute second ms =
  let year = if year >= 0 && year <= 99 then year + 1900 else year in
  let days = date_make_day year month day in
  date_time_clip
    (float_of_int ((days * 86400000) + date_make_time hour minute second ms))

type date_parts = {
  dp_year : int;
  dp_month : int; (* 0-based *)
  dp_day : int;
  dp_weekday : int; (* 0 = Sunday *)
  dp_hour : int;
  dp_minute : int;
  dp_second : int;
  dp_ms : int;
}

let date_parts_of_ms ms =
  if ms <> ms then None
  else
    let total_ms = int_of_float ms in
    let days = total_ms / 86400000 in
    let rem = total_ms - (days * 86400000) in
    let days, rem =
      if rem < 0 then (days - 1, rem + 86400000) else (days, rem)
    in
    let year, month, day = civil_from_days days in
    let weekday = ((days + 4) mod 7 + 7) mod 7 in
    Some
      { dp_year = year; dp_month = month - 1; dp_day = day;
        dp_weekday = weekday; dp_hour = rem / 3600000;
        dp_minute = (rem / 60000) mod 60; dp_second = (rem / 1000) mod 60;
        dp_ms = rem mod 1000 }

let date_to_iso_string ms =
  match date_parts_of_ms ms with
  | None -> Error "RangeError: Invalid time value"
  | Some p ->
      let year_text =
        if p.dp_year >= 0 && p.dp_year <= 9999 then
          Printf.sprintf "%04d" p.dp_year
        else Printf.sprintf "%+07d" p.dp_year
      in
      Ok
        (Printf.sprintf "%s-%02d-%02dT%02d:%02d:%02d.%03dZ" year_text
           (p.dp_month + 1) p.dp_day p.dp_hour p.dp_minute p.dp_second
           p.dp_ms)

let date_to_utc_string ms =
  match date_parts_of_ms ms with
  | None -> "Invalid Date"
  | Some p ->
      let weekdays = [| "Sun"; "Mon"; "Tue"; "Wed"; "Thu"; "Fri"; "Sat" |] in
      let months =
        [| "Jan"; "Feb"; "Mar"; "Apr"; "May"; "Jun"; "Jul"; "Aug"; "Sep";
           "Oct"; "Nov"; "Dec" |]
      in
      Printf.sprintf "%s, %02d %s %04d %02d:%02d:%02d GMT"
        weekdays.(p.dp_weekday) p.dp_day months.(p.dp_month) p.dp_year
        p.dp_hour p.dp_minute p.dp_second

(* Date.parse for the ECMA date-time string format (ISO subset)
   plus RFC 2822-ish GMT strings PAC scripts see; anything else
   is NaN (implementation-defined upstream, registered). *)
let date_parse text =
  let text = trim text in
  let parse_iso () =
    (* YYYY-MM-DD[THH:mm[:ss[.sss]][Z|±HH:mm]] *)
    let n = String.length text in
    let digits start len =
      if start + len > n then None
      else int_of_string_opt (String.sub text start len)
    in
    match (digits 0 4, digits 5 2, digits 8 2) with
    | Some year, Some month, Some day
      when n >= 10 && text.[4] = '-' && text.[7] = '-'
           && month >= 1 && month <= 12 && day >= 1
           && day <= days_in_month year month ->
        if n = 10 then
          Some (date_utc year (month - 1) day 0 0 0 0)
        else if text.[10] = 'T' || text.[10] = ' ' then
          match (digits 11 2, digits 14 2) with
          | Some hour, Some minute when n >= 16 && text.[13] = ':' ->
              let second, ms, pos =
                if n >= 19 && text.[16] = ':' then
                  match digits 17 2 with
                  | Some s ->
                      if n >= 21 && text.[19] = '.' then
                        let frac =
                          let rec take i acc =
                            if i < n && text.[i] >= '0' && text.[i] <= '9'
                               && String.length acc < 3
                            then take (i + 1) (acc ^ String.make 1 text.[i])
                            else (acc, i)
                          in
                          take 20 ""
                        in
                        let frac_text, after = frac in
                        let ms =
                          int_of_string (frac_text
                                         ^ String.make
                                             (3 - String.length frac_text)
                                             '0')
                        in
                        (s, ms, after)
                      else (s, 0, 19)
                  | None -> (0, 0, 16)
                else (0, 0, 16)
              in
              let offset_ms =
                if pos >= n then 0 (* local time: offset injected by caller *)
                else if text.[pos] = 'Z' then 0
                else if (text.[pos] = '+' || text.[pos] = '-')
                        && pos + 6 <= n && text.[pos + 3] = ':' then
                  match (digits (pos + 1) 2, digits (pos + 4) 2) with
                  | Some oh, Some om ->
                      let sign = if text.[pos] = '+' then 1 else -1 in
                      sign * ((oh * 60 + om) * 60000)
                  | _ -> 0
                else 0
              in
              Some
                (date_time_clip
                   (date_utc year (month - 1) day hour minute second ms
                    -. float_of_int offset_ms))
          | _ -> None
        else None
    | _ -> None
  in
  match parse_iso () with
  | Some ms -> ms
  | None -> (
      match cookie_parse_expires text with
      | Some seconds -> float_of_int (Int64.to_int seconds * 1000)
      | None -> nan)

(* Local-time getters/setters over an injected offset (minutes
   east of UTC); getTimezoneOffset is the negated offset. *)
let date_local_parts ~offset_minutes ms =
  date_parts_of_ms (ms +. float_of_int (offset_minutes * 60000))

let date_get_timezone_offset ~offset_minutes _ms = -offset_minutes

(* --- RegExp host object --- *)

type js_regexp = {
  jr_source : string;
  jr_flags : string;
  jr_compiled : Interp.ecma2_regex;
  mutable jr_last_index : int; (* UTF-16 units, as JS *)
}

let regexp_new source flags =
  match Interp.ecma2_compile_flags ~flag_text:flags source with
  | Ok compiled ->
      Ok
        { jr_source = (if source = "" then "(?:)" else source);
          jr_flags = flags; jr_compiled = compiled; jr_last_index = 0 }
  | Error e ->
      Error
        (Printf.sprintf "SyntaxError: Invalid regular expression: /%s/%s: %s"
           source flags e.Interp.e2_message)

type regexp_match = {
  rm_text : string;
  rm_index : int; (* UTF-16 units *)
  rm_captures : string option list;
  rm_named : (string * string option) list;
  rm_input : string;
}

(* RegExp.prototype.exec: global/sticky start at lastIndex
   (UTF-16), advance it past the match (empty match advances
   one code unit); failure resets lastIndex to 0. *)
let regexp_exec regexp input =
  let global_or_sticky =
    contains_sub regexp.jr_flags "g" || contains_sub regexp.jr_flags "y"
  in
  let start_cp =
    if global_or_sticky then
      Interp.ecma2_codepoint_index_of_utf16 input regexp.jr_last_index
    else 0
  in
  match Interp.ecma2_search ~last_index:start_cp regexp.jr_compiled input with
  | None ->
      if global_or_sticky then regexp.jr_last_index <- 0;
      None
  | Some m ->
      let end_utf16 = Interp.ecma2_utf16_index_of_codepoint input m.Interp.e2_end in
      if global_or_sticky then
        regexp.jr_last_index <-
          (if m.Interp.e2_end = m.Interp.e2_start then end_utf16 + 1
           else end_utf16);
      Some
        { rm_text =
            Option.value
              (Interp.ecma2_capture_text input
                 (Some (m.Interp.e2_start, m.Interp.e2_end)))
              ~default:"";
          rm_index = Interp.ecma2_utf16_index_of_codepoint input m.Interp.e2_start;
          rm_captures =
            List.map (Interp.ecma2_capture_text input) m.Interp.e2_captures;
          rm_named =
            List.map
              (fun (name, span) ->
                (name, Interp.ecma2_capture_text input span))
              m.Interp.e2_named;
          rm_input = input }

let regexp_test regexp input = regexp_exec regexp input <> None

(* String.prototype.match: global returns all match texts (or
   null), non-global returns the exec result. *)
let string_match regexp input =
  if contains_sub regexp.jr_flags "g" then begin
    regexp.jr_last_index <- 0;
    let rec go acc =
      match regexp_exec regexp input with
      | None -> List.rev acc
      | Some m -> go (m.rm_text :: acc)
    in
    match go [] with [] -> None | matches -> Some matches
  end
  else
    match regexp_exec regexp input with
    | None -> None
    | Some m -> Some [ m.rm_text ]

let string_search regexp input =
  let saved = regexp.jr_last_index in
  regexp.jr_last_index <- 0;
  let result =
    match regexp_exec regexp input with
    | None -> -1
    | Some m -> m.rm_index
  in
  regexp.jr_last_index <- saved;
  result

(* $-substitution in replace (GetSubstitution): $$, $&, $`,
   $', $n/$nn, $<name>. *)
let get_substitution replacement matched input index captures named =
  let buf = Buffer.create 64 in
  let n = String.length replacement in
  let rec go i =
    if i < n then
      if replacement.[i] = '$' && i + 1 < n then
        let next = replacement.[i + 1] in
        if next = '$' then begin
          Buffer.add_char buf '$';
          go (i + 2)
        end
        else if next = '&' then begin
          Buffer.add_string buf matched;
          go (i + 2)
        end
        else if next = '`' then begin
          Buffer.add_substring buf input 0
            (min index (String.length input));
          go (i + 2)
        end
        else if next = '\'' then begin
          let after = index + String.length matched in
          if after < String.length input then
            Buffer.add_substring buf input after
              (String.length input - after);
          go (i + 2)
        end
        else if next = '<' then
          match String.index_from_opt replacement (i + 2) '>' with
          | Some close ->
              let name = String.sub replacement (i + 2) (close - i - 2) in
              (match List.assoc_opt name named with
               | Some (Some text) -> Buffer.add_string buf text
               | _ -> ());
              go (close + 1)
          | None ->
              Buffer.add_char buf '$';
              go (i + 1)
        else if next >= '1' && next <= '9' then begin
          let two_digit =
            if i + 2 < n && replacement.[i + 2] >= '0'
               && replacement.[i + 2] <= '9'
            then
              int_of_string_opt (String.sub replacement (i + 1) 2)
            else None
          in
          let group, consumed =
            match two_digit with
            | Some g when g >= 1 && g <= List.length captures -> (g, 3)
            | _ -> (Char.code next - Char.code '0', 2)
          in
          if group >= 1 && group <= List.length captures then begin
            (match List.nth captures (group - 1) with
             | Some text -> Buffer.add_string buf text
             | None -> ());
            go (i + consumed)
          end
          else begin
            Buffer.add_char buf '$';
            go (i + 1)
          end
        end
        else begin
          Buffer.add_char buf '$';
          go (i + 1)
        end
      else begin
        Buffer.add_char buf replacement.[i];
        go (i + 1)
      end
  in
  go 0;
  Buffer.contents buf

(* String.prototype.replace with a RegExp: global replaces
   all, otherwise first; replacement is a $-string here (the
   function form is the interpreter's callback shape). *)
let string_replace_regexp regexp input replacement =
  let global = contains_sub regexp.jr_flags "g" in
  if global then regexp.jr_last_index <- 0;
  let buf = Buffer.create (String.length input) in
  let last_end_cp = ref 0 in
  let text_cps = Interp.utf8_decode input in
  let slice_cp start stop =
    Interp.utf8_encode
      (Array.to_list (Array.sub text_cps start (stop - start)))
  in
  let rec go () =
    match regexp_exec regexp input with
    | None -> ()
    | Some m ->
        let start_cp =
          Interp.ecma2_codepoint_index_of_utf16 input m.rm_index
        in
        let end_cp = start_cp + Array.length (Interp.utf8_decode m.rm_text) in
        Buffer.add_string buf (slice_cp !last_end_cp start_cp);
        Buffer.add_string buf
          (get_substitution replacement m.rm_text input
             (String.length (slice_cp 0 start_cp))
             m.rm_captures m.rm_named);
        last_end_cp := end_cp;
        if global then go ()
  in
  go ();
  Buffer.add_string buf
    (slice_cp !last_end_cp (Array.length text_cps));
  Buffer.contents buf

(* String.prototype.split with a RegExp separator: captures are
   spliced into the result, limit honoured. *)
let string_split_regexp regexp input limit =
  let flags =
    if contains_sub regexp.jr_flags "y" then regexp.jr_flags
    else regexp.jr_flags ^ "y"
  in
  match regexp_new regexp.jr_source flags with
  | Error _ -> [ input ]
  | Ok sticky ->
      let text_cps = Interp.utf8_decode input in
      let total = Array.length text_cps in
      let slice_cp start stop =
        Interp.utf8_encode
          (Array.to_list (Array.sub text_cps start (stop - start)))
      in
      let results = ref [] in
      let last_end = ref 0 in
      let pos = ref 0 in
      let full () =
        match limit with Some l -> List.length !results >= l | None -> false
      in
      while !pos <= total && not (full ()) do
        sticky.jr_last_index <-
          Interp.ecma2_utf16_index_of_codepoint input !pos;
        match regexp_exec sticky input with
        | Some m when m.rm_text <> "" || !pos > 0 ->
            let end_cp =
              Interp.ecma2_codepoint_index_of_utf16 input
                (m.rm_index + Interp.ecma2_utf16_length m.rm_text)
            in
            if end_cp = !last_end && m.rm_text = "" then
              pos := !pos + 1
            else begin
              results := slice_cp !last_end !pos :: !results;
              List.iter
                (fun capture ->
                  if not (full ()) then
                    results :=
                      Option.value capture ~default:"" :: !results)
                m.rm_captures;
              last_end := end_cp;
              pos := end_cp
            end
        | _ -> pos := !pos + 1
      done;
      if not (full ()) then
        results := slice_cp !last_end total :: !results;
      List.rev !results

(* --- String / Array / Object / Number prototypes --- *)

let utf16_units text = utf16_encode text

let js_string_length text = List.length (utf16_units text)

let js_string_char_at text index =
  let units = utf16_units text in
  if index < 0 || index >= List.length units then ""
  else utf16_decode_lossy [ List.nth units index ]

let js_string_char_code_at text index =
  let units = utf16_units text in
  if index < 0 || index >= List.length units then nan
  else float_of_int (List.nth units index)

let js_string_slice text start stop =
  let units = utf16_units text in
  let len = List.length units in
  let clamp i =
    if i < 0 then max 0 (len + i) else min len i
  in
  let start = clamp start in
  let stop = match stop with None -> len | Some s -> clamp s in
  if stop <= start then ""
  else
    utf16_decode_lossy
      (List.filteri (fun i _ -> i >= start && i < stop) units)

let js_string_substring text start stop =
  let len = js_string_length text in
  let clamp i = max 0 (min len i) in
  let start = clamp start in
  let stop = match stop with None -> len | Some s -> clamp s in
  let lo, hi = if start <= stop then (start, stop) else (stop, start) in
  js_string_slice text lo (Some hi)

let js_string_index_of text search from =
  let n = String.length text and m = String.length search in
  let rec go i =
    if i + m > n then -1
    else if String.sub text i m = search then
      Interp.ecma2_utf16_length (String.sub text 0 i)
    else go (i + 1)
  in
  go (max 0 from)

let js_string_repeat text count =
  if count < 0 then Error "RangeError: Invalid count value"
  else
    let buf = Buffer.create (String.length text * count) in
    for _ = 1 to count do
      Buffer.add_string buf text
    done;
    Ok (Buffer.contents buf)

let js_string_pad_start text target pad =
  let len = js_string_length text in
  if len >= target then text
  else
    let pad = if pad = "" then " " else pad in
    let needed = target - len in
    let buf = Buffer.create needed in
    while Buffer.length buf < needed do
      Buffer.add_string buf pad
    done;
    String.sub (Buffer.contents buf) 0 needed ^ text

let js_string_trim text = trim text
let js_string_to_lower text = lower text
let js_string_to_upper text = String.uppercase_ascii text

let js_array_join items separator =
  String.concat separator
    (List.map
       (function
         | Js_undefined | Js_null -> ""
         | value -> js_to_string value)
       items)

let js_array_slice items start stop =
  let len = List.length items in
  let clamp i = if i < 0 then max 0 (len + i) else min len i in
  let start = clamp start in
  let stop = match stop with None -> len | Some s -> clamp s in
  List.filteri (fun i _ -> i >= start && i < stop) items

let js_array_index_of items target =
  let rec go i = function
    | [] -> -1
    | item :: rest -> if item = target then i else go (i + 1) rest
  in
  go 0 items

let js_array_includes items target =
  (* SameValueZero: NaN matches NaN *)
  List.exists
    (fun item ->
      item = target
      || (match (item, target) with
          | Js_number a, Js_number b -> a <> a && b <> b
          | _ -> false))
    items

let js_object_keys object_ = List.map fst object_
let js_object_values object_ = List.map snd object_
let js_object_entries object_ = object_

let js_object_assign target sources =
  List.fold_left
    (fun acc source ->
      List.fold_left
        (fun acc (key, value) ->
          if List.mem_assoc key acc then
            List.map
              (fun (k, v) -> if k = key then (k, value) else (k, v))
              acc
          else acc @ [ (key, value) ])
        acc source)
    target sources

(* Number.prototype.toString(radix) + toFixed. *)
let js_number_to_string_radix n radix =
  if radix < 2 || radix > 36 then
    Error "RangeError: toString() radix argument must be between 2 and 36"
  else if n <> n then Ok "NaN"
  else if n = infinity then Ok "Infinity"
  else if n = neg_infinity then Ok "-Infinity"
  else if radix = 10 then Ok (js_number_to_string n)
  else
    let sign = if n < 0.0 then "-" else "" in
    let n = abs_float n in
    let int_part = int_of_float (floor n) in
    let digits = "0123456789abcdefghijklmnopqrstuvwxyz" in
    let rec int_digits value acc =
      if value = 0 then if acc = "" then "0" else acc
      else
        int_digits (value / radix)
          (String.make 1 digits.[value mod radix] ^ acc)
    in
    let frac = n -. floor n in
    let frac_text =
      if frac = 0.0 then ""
      else
        let buf = Buffer.create 16 in
        Buffer.add_char buf '.';
        let remaining = ref frac in
        let guard = ref 0 in
        while !remaining > 0.0 && !guard < 32 do
          remaining := !remaining *. float_of_int radix;
          let digit = int_of_float (floor !remaining) in
          Buffer.add_char buf digits.[digit];
          remaining := !remaining -. float_of_int digit;
          incr guard
        done;
        Buffer.contents buf
    in
    Ok (sign ^ int_digits int_part "" ^ frac_text)

let js_number_to_fixed n digits =
  if digits < 0 || digits > 100 then
    Error "RangeError: toFixed() digits argument must be between 0 and 100"
  else if n <> n then Ok "NaN"
  else if n = infinity then Ok "Infinity"
  else if n = neg_infinity then Ok "-Infinity"
  else Ok (Printf.sprintf "%.*f" digits n)

(* parseInt / parseFloat precision (ECMA: longest valid prefix,
   radix inference, 0x only for radix 0/16). *)
let js_parse_int text radix =
  let text = trim text in
  let sign, text =
    if starts_with text "-" then (-1.0, String.sub text 1 (String.length text - 1))
    else if starts_with text "+" then
      (1.0, String.sub text 1 (String.length text - 1))
    else (1.0, text)
  in
  let radix, text =
    if (radix = 0 || radix = 16)
       && (starts_with text "0x" || starts_with text "0X")
    then (16, String.sub text 2 (String.length text - 2))
    else if radix = 0 then (10, text)
    else (radix, text)
  in
  if radix < 2 || radix > 36 then nan
  else
    let digit_value c =
      if c >= '0' && c <= '9' then Char.code c - Char.code '0'
      else if c >= 'a' && c <= 'z' then Char.code c - Char.code 'a' + 10
      else if c >= 'A' && c <= 'Z' then Char.code c - Char.code 'A' + 10
      else 99
    in
    let value = ref 0.0 in
    let any = ref false in
    let i = ref 0 in
    while
      !i < String.length text && digit_value text.[!i] < radix
    do
      value := (!value *. float_of_int radix) +. float_of_int (digit_value text.[!i]);
      any := true;
      incr i
    done;
    if !any then sign *. !value else nan

let js_parse_float text =
  let text = trim text in
  if starts_with text "Infinity" || starts_with text "+Infinity" then infinity
  else if starts_with text "-Infinity" then neg_infinity
  else
    let n = String.length text in
    let rec scan i seen_digit seen_dot seen_exp =
      if i >= n then i
      else
        let c = text.[i] in
        if c >= '0' && c <= '9' then scan (i + 1) true seen_dot seen_exp
        else if c = '.' && not seen_dot && not seen_exp then
          scan (i + 1) seen_digit true seen_exp
        else if (c = 'e' || c = 'E') && seen_digit && not seen_exp then
          let j =
            if i + 1 < n && (text.[i + 1] = '+' || text.[i + 1] = '-')
            then i + 2
            else i + 1
          in
          if j < n && text.[j] >= '0' && text.[j] <= '9' then
            scan j true seen_dot true
          else i
        else if (c = '+' || c = '-') && i = 0 then
          scan (i + 1) seen_digit seen_dot seen_exp
        else i
    in
    let stop = scan 0 false false false in
    if stop = 0 then nan
    else
      match float_of_string_opt (String.sub text 0 stop) with
      | Some value -> value
      | None -> nan

(* ---------- precision corners: v-flag / \q / RGI_Emoji ---------- *)

(* \q{...} string literals in a v-mode class: alternatives are
   tried longest-first (ECMA CharacterClassStringDisjunction
   sorts by length descending so a longer string wins over its
   prefix); equal lengths keep source order. *)
let q_alternatives_order alternatives =
  List.stable_sort
    (fun a b -> compare (String.length b) (String.length a))
    alternatives

(* Negated string class complement: [^\q{ab}c] matches a single
   code point that is not c AND does not begin the string "ab"
   at this position... precisely, ECMA complement of a string
   set matches any string not in the set, consumed as ONE code
   point when the set contains multi-code-point strings: the
   matcher succeeds consuming 1 cp iff that cp alone is not a
   member and no member string is a prefix... the registered
   semantics here: consume 1 cp unless the input at pos starts
   with a member string (then no match at this pos) or the cp
   is a single-cp member. *)
let negated_string_class_match members text pos =
  let cps = Interp.utf8_decode text in
  if pos >= Array.length cps then None
  else
    let starts_with_member =
      List.exists
        (fun member ->
          let member_cps = Interp.utf8_decode member in
          let m = Array.length member_cps in
          m > 0 && pos + m <= Array.length cps
          && (let rec go i =
                i >= m || (cps.(pos + i) = member_cps.(i) && go (i + 1))
              in
              go 0))
        members
    in
    if starts_with_member then None else Some (pos + 1)

(* RGI_Emoji sequence recognizer (UTS #51): keycap, flag
   (regional pair), modifier (base + skin tone), tag sequence
   (base + tag chars + cancel tag), ZWJ chains of emoji with
   optional presentation/modifier, basic emoji with optional
   U+FE0F.  Membership of the base set uses the round-12 emoji
   code-point predicate; exact RGI list membership remains a
   pending golden. *)
let is_regional_indicator cp = cp >= 0x1f1e6 && cp <= 0x1f1ff
let is_skin_tone cp = cp >= 0x1f3fb && cp <= 0x1f3ff
let is_tag_char cp = cp >= 0xe0020 && cp <= 0xe007e
let cancel_tag = 0xe007f
let variation_selector_16 = 0xfe0f
let combining_enclosing_keycap = 0x20e3
let zwj = 0x200d

let rgi_emoji_match_at text pos =
  let cps = Interp.utf8_decode text in
  let n = Array.length cps in
  let at i = if i < n then Some cps.(i) else None in
  (* one emoji unit: base [FE0F] [skin-tone] | flag | keycap |
     tag sequence *)
  let unit_end i =
    match at i with
    | None -> None
    | Some cp when is_regional_indicator cp -> (
        match at (i + 1) with
        | Some cp2 when is_regional_indicator cp2 -> Some (i + 2)
        | _ -> None)
    | Some cp
      when (cp >= 0x30 && cp <= 0x39) || cp = 0x23 || cp = 0x2a -> (
        (* keycap: [#*0-9] FE0F? 20E3 *)
        let j = if at (i + 1) = Some variation_selector_16 then i + 2 else i + 1 in
        if at j = Some combining_enclosing_keycap then Some (j + 1)
        else None)
    | Some cp when Interp.ecma2_is_emoji_cp cp ->
        let j = ref (i + 1) in
        if at !j = Some variation_selector_16 then incr j;
        if
          match at !j with
          | Some tone -> is_skin_tone tone
          | None -> false
        then incr j;
        (* tag sequence *)
        if
          match at !j with
          | Some tag -> is_tag_char tag
          | None -> false
        then begin
          while
            match at !j with
            | Some tag -> is_tag_char tag
            | None -> false
          do
            incr j
          done;
          if at !j = Some cancel_tag then Some (!j + 1) else None
        end
        else Some !j
    | _ -> None
  in
  match unit_end pos with
  | None -> None
  | Some first_end ->
      (* ZWJ chain *)
      let rec chain end_pos =
        if at end_pos = Some zwj then
          match unit_end (end_pos + 1) with
          | Some next_end -> chain next_end
          | None -> end_pos
        else end_pos
      in
      Some (chain first_end)

let rgi_emoji_is_match text =
  match rgi_emoji_match_at text 0 with
  | Some end_pos -> end_pos = Array.length (Interp.utf8_decode text)
  | None -> false

(* Additional ryu/zmij boundary goldens (computed): the
   fixed/scientific switch and shortest-digit spellings the
   differential pass compares byte-exact. *)
let ryu_golden_spellings =
  [ (0.0, "0.0"); (-0.0, "-0.0"); (1.0, "1.0"); (0.1, "0.1");
    (1e15, "1000000000000000.0"); (1e16, "1e16"); (1e21, "1e21");
    (0.0001, "0.0001"); (0.00001, "1e-5"); (123456789.123456789, "123456789.12345679") ]

let ryu_goldens_verify () =
  List.filter
    (fun (value, expected) -> Eff.ryu_format value <> expected)
    ryu_golden_spellings

(* ---------- crate goldens r13 + remaining registry ---------- *)

(* Computed goldens over this module's bodies, in the round-12
   precomputed registry shape; pending entries name the real
   crate/platform and never pass. *)
let precomputed_goldens_r13 =
  let entry id kind input expected source =
    { Interp.pe_id = id; Interp.pe_kind = kind; Interp.pe_input = input;
      Interp.pe_expected = expected; Interp.pe_source = source }
  in
  [ entry "r13-zstd-empty-frame" Interp.Pre_generic_text "encode \"\""
      "28b52ffd24000100001d3bea66" "RFC 8878 frame + xxHash64 checksum";
    entry "r13-zstd-roundtrip" Interp.Pre_generic_text
      "decode_all (encode s)" "hello hello hello" "zstd frame codec";
    entry "r13-xxh64-empty" Interp.Pre_generic_text "xxh64 \"\""
      "ef46db3751d8e999" "xxHash64 reference value";
    entry "r13-openai-classify" Interp.Pre_generic_text
      "classify api.openai.com / :8443 / example.test"
      "supported/unsupported/other" "openai_endpoints.rs";
    entry "r13-date-iso" Interp.Pre_generic_text "Date.UTC(2026,11,23)"
      "2026-12-23T00:00:00.000Z" "ECMA-262 Date";
    entry "r13-replace-substitution" Interp.Pre_generic_text
      "\"ab\".replace(/(a)(b)/, \"$2-$1\")" "b-a"
      "ECMA-262 GetSubstitution";
    entry "r13-schema-rename" Interp.Pre_generic_text
      "rename_all kebab-case" "kebab-case-name" "serde rename rules";
    entry "r13-request-id-summary" Interp.Pre_generic_text "empty header map"
      "none" "header_map.rs RequestIdSummary Display";
    entry "r13-zstd-level3-bytes" Interp.Pre_generic_text
      "encode_all level 3 byte output"
      "<pending:zstd 0.13/libzstd level-3 encoder byte output>"
      "real crate, online pass";
    entry "r13-cfnetwork-platform" Interp.Pre_generic_text
      "CFNetwork FindProxyForURL"
      "<pending:CFNetwork platform behaviour>" "macOS platform, online pass";
    entry "r13-winhttp-platform" Interp.Pre_generic_text
      "WinHTTP GetProxyForUrl"
      "<pending:WinHTTP platform behaviour>" "Windows platform, online pass";
    entry "r13-icu-unicode-version" Interp.Pre_icu_probe
      "icu_properties_data Unicode version"
      "<pending:icu_properties_data 2.2.0 source>"
      "crate-source evidence, online pass" ]

let precomputed_actual_r13 entry =
  match entry.Interp.pe_id with
  | "r13-zstd-empty-frame" -> hex_of_string (zstd_encode "")
  | "r13-zstd-roundtrip" -> (
      match zstd_decode_all (zstd_encode "hello hello hello") with
      | Ok text -> text
      | Error e -> "error: " ^ e)
  | "r13-xxh64-empty" -> Printf.sprintf "%016Lx" (xxh64 "")
  | "r13-openai-classify" ->
      let name = function
        | Dest_supported -> "supported"
        | Dest_unsupported -> "unsupported"
        | Dest_other -> "other"
      in
      name (classify_openai_api_url "https://api.openai.com/v1")
      ^ "/"
      ^ name (classify_openai_api_url "https://api.openai.com:8443/v1")
      ^ "/"
      ^ name (classify_openai_api_url "https://example.test/v1")
  | "r13-date-iso" -> (
      match date_to_iso_string (date_utc 2026 11 23 0 0 0 0) with
      | Ok text -> text
      | Error e -> e)
  | "r13-replace-substitution" -> (
      match regexp_new "(a)(b)" "" with
      | Ok regexp -> string_replace_regexp regexp "ab" "$2-$1"
      | Error e -> e)
  | "r13-schema-rename" ->
      apply_rename_rule Rename_kebab_case "kebab_case_name"
  | "r13-request-id-summary" -> request_id_summary_display hm_empty
  | _ -> ""

let precomputed_verify_r13 () =
  Interp.precomputed_run precomputed_goldens_r13 precomputed_actual_r13

let exec_remaining_long_tail =
  [ "real socket/TLS handshake crypto, CFNetwork and WinHTTP syscalls \
     (provider/http tracks, online pass; bodies here, platform call \
     is not)";
    "libzstd level-3 encoder byte output vs spec-valid raw/RLE frames \
     (pending golden r13-zstd-level3-bytes)";
    "exact RGI_Emoji membership list vs sequence grammar recognizer";
    "Date.parse implementation-defined formats beyond ISO/RFC2822";
    "upstream ICU Unicode version + post-15.1 goldens (pending)";
    "ryu/zmij + regex_lite span byte-verification vs real crates \
     (pending goldens from round 12)" ]
