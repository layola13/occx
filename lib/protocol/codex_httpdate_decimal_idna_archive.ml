(* Protocol round 14, part 3: precision corners (T2 protocol,
   2026-12-23; transcription only, hard rule).

   Registered long-tail items closed here, each against the
   upstream dependency the codex tree pins:
   - Retry-After HTTP dates: http-client/src/retry_after.rs
     parses via the httpdate crate, which accepts IMF-fixdate,
     RFC 850, and asctime. Round 5 transcribed IMF-fixdate
     only (via local-time mktime correction); this module is
     the strict three-format parser with civil-date epoch
     arithmetic (no timezone database), weekday/month tables,
     two-digit-year rule, and leap-second handling.
   - Decimal context rounding: pydantic Decimal validation
     (round 12 exact tuple) plus Python decimal context
     semantics (quantize, apply-context precision, the eight
     rounding modes) and rust_decimal scale rounding, which
     round 12 registered as not modelled.
   - IDNA UTS46: the url crate's domain-to-ASCII (round 5
     case-fold + punycode only). Mapping (deviation
     characters, fullwidth, ideographic full stops, ignored
     default-ignorables), label validity (LDH, hyphen rules,
     xn-- round-trip), and punycode decode join the existing
     punycode encoder.
   - tar pax sparse 0.0/0.1 and xattr keys, gzip FEXTRA
     subfields: round 7 registered gaps in the archive codec
     surface (feedback/plugin-bundle call sites).
   - SQLite _sqlx_migrations execution_time: round 5 stored
     0; the sqlx semantics (elapsed nanoseconds of the
     migration statement) are recorded as a typed value the
     integrator can stamp.
   - Op CodexResult typed wording: round 5 registered that
     codex_protocol_types carries the error as a string while
     the typed CodexErr lives in Codex_protocol_error_state_decisions;
     the typed wrapper and both conversions live here so the
     integrator rewire is mechanical.

   Reuse (iron rule): punycode encode and UTF-8 decoding from
   Codex_protocol_error_state_decisions, decimal tuple shape from
   Codex_regexp_pydantic_interpreter, tar/gzip record shapes from
   Codex_archive_codec, CodexErr from
   Codex_protocol_error_state_decisions. ococ has no httpdate/decimal/
   IDNA code with codex semantics; no dune dependency on the
   ococ library. *)

module Sem = Codex_protocol_error_state_decisions
module Regexp_pydantic = Codex_regexp_pydantic_interpreter

let ( >>= ) r f = match r with Ok v -> f v | Error e -> Error e
let ( >>| ) r f = match r with Ok v -> Ok (f v) | Error e -> Error e

(* ============ HTTP dates (httpdate crate) ====================
   Three formats, all GMT:
   IMF-fixdate:  Sun, 06 Nov 1994 08:49:37 GMT
   RFC 850:      Sunday, 06-Nov-94 08:49:37 GMT
   asctime:      Sun Nov  6 08:49:37 1994
   The httpdate parser is strict about field widths and the
   GMT suffix (asctime has none), validates day-of-month
   against the month/year (leap years included), and maps
   two-digit years 70..99 to 1970..1999 and 00..69 to
   2000..2069. Weekday names must be valid spellings; the
   weekday is not cross-checked against the date (httpdate
   ignores it). Seconds 60 (leap second) clamp to 59 in
   epoch conversion, matching httpdate's saturating
   arithmetic. *)

let weekday_short = [ "Mon"; "Tue"; "Wed"; "Thu"; "Fri"; "Sat"; "Sun" ]

let weekday_long =
  [
    "Monday"; "Tuesday"; "Wednesday"; "Thursday"; "Friday"; "Saturday";
    "Sunday";
  ]

let month_short =
  [
    "Jan"; "Feb"; "Mar"; "Apr"; "May"; "Jun"; "Jul"; "Aug"; "Sep"; "Oct";
    "Nov"; "Dec";
  ]

let is_leap_year year =
  year mod 4 = 0 && (year mod 100 <> 0 || year mod 400 = 0)

let days_in_month year month =
  match month with
  | 1 | 3 | 5 | 7 | 8 | 10 | 12 -> 31
  | 4 | 6 | 9 | 11 -> 30
  | 2 -> if is_leap_year year then 29 else 28
  | _ -> 0

(* Days since 1970-01-01 for a proleptic Gregorian date
   (Howard Hinnant's days_from_civil). *)
let days_from_civil year month day =
  let y = if month <= 2 then year - 1 else year in
  let era = if y >= 0 then y / 400 else (y - 399) / 400 in
  let yoe = y - (era * 400) in
  let mp = (month + 9) mod 12 in
  let doy = ((153 * mp) + 2) / 5 + day - 1 in
  let doe = (yoe * 365) + (yoe / 4) - (yoe / 100) + doy in
  (era * 146097) + doe - 719468

let civil_from_days days =
  let z = days + 719468 in
  let era = if z >= 0 then z / 146097 else (z - 146096) / 146097 in
  let doe = z - (era * 146097) in
  let yoe =
    (doe - (doe / 1460) + (doe / 36524) - (doe / 146096)) / 365
  in
  let y = yoe + (era * 400) in
  let doy = doe - ((365 * yoe) + (yoe / 4) - (yoe / 100)) in
  let mp = ((5 * doy) + 2) / 153 in
  let day = doy - (((153 * mp) + 2) / 5) + 1 in
  let month = if mp < 10 then mp + 3 else mp - 9 in
  ((if month <= 2 then y + 1 else y), month, day)

type http_date = {
  hd_year : int;
  hd_month : int; (* 1..12 *)
  hd_day : int;
  hd_hour : int;
  hd_minute : int;
  hd_second : int;
}

let http_date_to_epoch date =
  let second = min date.hd_second 59 in
  Int64.of_int
    ((days_from_civil date.hd_year date.hd_month date.hd_day * 86400)
    + (date.hd_hour * 3600) + (date.hd_minute * 60) + second)

let http_date_of_epoch epoch =
  let days = Int64.to_int (Int64.div epoch 86400L) in
  let secs = Int64.to_int (Int64.rem epoch 86400L) in
  let days, secs =
    if secs < 0 then (days - 1, secs + 86400) else (days, secs)
  in
  let year, month, day = civil_from_days days in
  {
    hd_year = year;
    hd_month = month;
    hd_day = day;
    hd_hour = secs / 3600;
    hd_minute = secs mod 3600 / 60;
    hd_second = secs mod 60;
  }

(* Weekday of an epoch day: 1970-01-01 was a Thursday. *)
let weekday_index_of_days days =
  (* 0 = Mon .. 6 = Sun; day 0 (Thu) -> 3 *)
  let r = (days + 3) mod 7 in
  if r < 0 then r + 7 else r

let format_imf_fixdate epoch =
  let date = http_date_of_epoch epoch in
  let days = days_from_civil date.hd_year date.hd_month date.hd_day in
  Printf.sprintf "%s, %02d %s %04d %02d:%02d:%02d GMT"
    (List.nth weekday_short (weekday_index_of_days days))
    date.hd_day
    (List.nth month_short (date.hd_month - 1))
    date.hd_year date.hd_hour date.hd_minute date.hd_second

let digits_at s pos len =
  if pos + len > String.length s then None
  else
    let rec go i acc =
      if i = len then Some acc
      else
        let c = s.[pos + i] in
        if c < '0' || c > '9' then None
        else go (i + 1) ((acc * 10) + Char.code c - Char.code '0')
    in
    go 0 0

let valid_time hour minute second =
  hour >= 0 && hour <= 23 && minute >= 0 && minute <= 59 && second >= 0
  && second <= 60

let valid_date year month day =
  month >= 1 && month <= 12 && day >= 1 && day <= days_in_month year month

let month_of_name name =
  let rec go i = function
    | [] -> None
    | m :: rest -> if m = name then Some (i + 1) else go (i + 1) rest
  in
  go 0 month_short

let parse_time_at s pos =
  match
    ( digits_at s pos 2,
      digits_at s (pos + 3) 2,
      digits_at s (pos + 6) 2 )
  with
  | Some h, Some m, Some sec
    when pos + 8 <= String.length s && s.[pos + 2] = ':' && s.[pos + 5] = ':'
         && valid_time h m sec ->
      Some (h, m, sec)
  | _ -> None

let parse_imf_fixdate s =
  (* "Sun, 06 Nov 1994 08:49:37 GMT" = 29 bytes *)
  if String.length s <> 29 then None
  else if not (List.mem (String.sub s 0 3) weekday_short) then None
  else if String.sub s 3 2 <> ", " || s.[7] <> ' ' || s.[11] <> ' '
          || s.[16] <> ' ' || String.sub s 25 4 <> " GMT"
  then None
  else
    match
      ( digits_at s 5 2,
        month_of_name (String.sub s 8 3),
        digits_at s 12 4,
        parse_time_at s 17 )
    with
    | Some day, Some month, Some year, Some (h, m, sec)
      when valid_date year month day ->
        Some
          {
            hd_year = year;
            hd_month = month;
            hd_day = day;
            hd_hour = h;
            hd_minute = m;
            hd_second = sec;
          }
    | _ -> None

let parse_rfc850_date s =
  (* "Sunday, 06-Nov-94 08:49:37 GMT" *)
  match String.index_opt s ',' with
  | None -> None
  | Some comma ->
      let weekday = String.sub s 0 comma in
      if not (List.mem weekday weekday_long) then None
      else
        let rest =
          String.sub s (comma + 1) (String.length s - comma - 1)
        in
        (* " 06-Nov-94 08:49:37 GMT" = 23 bytes *)
        if String.length rest <> 23 || rest.[0] <> ' ' || rest.[3] <> '-'
           || rest.[7] <> '-' || rest.[10] <> ' '
           || String.sub rest 19 4 <> " GMT"
        then None
        else
          match
            ( digits_at rest 1 2,
              month_of_name (String.sub rest 4 3),
              digits_at rest 8 2,
              parse_time_at rest 11 )
          with
          | Some day, Some month, Some year2, Some (h, m, sec) ->
              let year =
                if year2 >= 70 then 1900 + year2 else 2000 + year2
              in
              if valid_date year month day then
                Some
                  {
                    hd_year = year;
                    hd_month = month;
                    hd_day = day;
                    hd_hour = h;
                    hd_minute = m;
                    hd_second = sec;
                  }
              else None
          | _ -> None

let parse_asctime_date s =
  (* "Sun Nov  6 08:49:37 1994" = 24 bytes; day is space-padded *)
  if String.length s <> 24 then None
  else if not (List.mem (String.sub s 0 3) weekday_short) then None
  else if s.[3] <> ' ' || s.[7] <> ' ' || s.[10] <> ' ' || s.[19] <> ' '
  then None
  else
    let day =
      if s.[8] = ' ' then digits_at s 9 1 else digits_at s 8 2
    in
    match
      ( month_of_name (String.sub s 4 3),
        day,
        parse_time_at s 11,
        digits_at s 20 4 )
    with
    | Some month, Some day, Some (h, m, sec), Some year
      when valid_date year month day ->
        Some
          {
            hd_year = year;
            hd_month = month;
            hd_day = day;
            hd_hour = h;
            hd_minute = m;
            hd_second = sec;
          }
    | _ -> None

type http_date_format = Fmt_imf_fixdate | Fmt_rfc850 | Fmt_asctime

let parse_http_date s =
  match parse_imf_fixdate s with
  | Some date -> Some (Fmt_imf_fixdate, date)
  | None -> (
      match parse_rfc850_date s with
      | Some date -> Some (Fmt_rfc850, date)
      | None -> (
          match parse_asctime_date s with
          | Some date -> Some (Fmt_asctime, date)
          | None -> None))

(* Retry-After with all three date forms; delay-seconds form
   unchanged from round 5 (nonnegative integer, overflow is
   rejection). Past dates clamp to zero delay, expired advice
   stays present. *)
let retry_after_from_header_strict ~now value =
  let value = String.trim value in
  let all_digits =
    value <> "" && String.for_all (fun c -> c >= '0' && c <= '9') value
  in
  if all_digits then
    match Int64.of_string_opt value with
    | Some secs ->
        Sem.retry_after_from_delay ~now (Int64.to_float secs)
    | None -> None
  else
    match parse_http_date value with
    | Some (_, date) ->
        let epoch = Int64.to_float (http_date_to_epoch date) in
        Sem.retry_after_from_delay ~now (max 0.0 (epoch -. now))
    | None -> None

(* ============ Decimal context rounding =======================
   Representation: sign, coefficient digit string (no leading
   zeros except the single zero), exponent such that
   value = coefficient * 10^exponent. This is Python
   decimal's tuple and rust_decimal's (mantissa, scale) with
   scale = -exponent when exponent <= 0. *)

type decimal = {
  dec_negative : bool;
  dec_coefficient : string;
  dec_exponent : int;
}

type rounding_mode =
  | Round_half_even (* Python ROUND_HALF_EVEN, rust MidpointNearestEven *)
  | Round_half_up (* ROUND_HALF_UP, MidpointAwayFromZero *)
  | Round_half_down (* ROUND_HALF_DOWN, MidpointTowardZero *)
  | Round_up (* ROUND_UP: away from zero *)
  | Round_down (* ROUND_DOWN: toward zero *)
  | Round_ceiling (* ROUND_CEILING: toward +inf *)
  | Round_floor (* ROUND_FLOOR: toward -inf *)
  | Round_05up (* ROUND_05UP: away from zero if last kept digit 0/5 *)

let decimal_of_parts (parts : Regexp_pydantic.decimal_parts) =
  (* Regexp_pydantic tuple: sign, digits, exponent as parsed *)
  {
    dec_negative = parts.dec_negative;
    dec_coefficient =
      (let digits = parts.dec_digits in
       let rec strip i =
         if i + 1 < String.length digits && digits.[i] = '0' then
           strip (i + 1)
         else String.sub digits i (String.length digits - i)
       in
       if digits = "" then "0" else strip 0);
    dec_exponent = -parts.dec_scale;
  }

let decimal_is_zero dec =
  String.for_all (fun c -> c = '0') dec.dec_coefficient

(* Increment a digit string by one, growing on overflow. *)
let digits_increment digits =
  let buf = Bytes.of_string digits in
  let rec go i =
    if i < 0 then "1" ^ Bytes.to_string buf
    else if Bytes.get buf i = '9' then begin
      Bytes.set buf i '0';
      go (i - 1)
    end
    else begin
      Bytes.set buf i (Char.chr (Char.code (Bytes.get buf i) + 1));
      Bytes.to_string buf
    end
  in
  go (Bytes.length buf - 1)

(* Decide whether dropping [dropped] (the digit string being
   removed, at least one digit) rounds the kept part up in
   magnitude, under [mode]. [kept_last] is the last kept digit
   (0 when nothing is kept), [negative] the sign. *)
let rounding_rounds_up mode ~negative ~kept_last dropped =
  let first = dropped.[0] in
  let rest_nonzero =
    let rec go i =
      i < String.length dropped && (dropped.[i] <> '0' || go (i + 1))
    in
    go 1
  in
  let any_nonzero = first <> '0' || rest_nonzero in
  let exactly_half = first = '5' && not rest_nonzero in
  let above_half = first > '5' || (first = '5' && rest_nonzero) in
  match mode with
  | Round_down -> false
  | Round_up -> any_nonzero
  | Round_ceiling -> (not negative) && any_nonzero
  | Round_floor -> negative && any_nonzero
  | Round_half_up -> above_half || exactly_half
  | Round_half_down -> above_half
  | Round_half_even ->
      above_half || (exactly_half && (kept_last - Char.code '0') mod 2 = 1)
  | Round_05up ->
      any_nonzero && (kept_last = Char.code '0' || kept_last = Char.code '5')

(* Round to [target_exponent]: the result exponent equals the
   target (quantize semantics); coefficient grows/shrinks
   accordingly. Python decimal quantize raises InvalidOperation
   when the result coefficient exceeds context precision;
   here [prec] is checked when supplied. *)
let decimal_quantize ?prec mode dec target_exponent =
  let shift = dec.dec_exponent - target_exponent in
  if shift = 0 then Ok dec
  else if shift > 0 then
    (* append zeros: exact *)
    let coefficient = dec.dec_coefficient ^ String.make shift '0' in
    match prec with
    | Some p when String.length coefficient > p ->
        Error "decimal_quantize_precision"
    | _ ->
        Ok
          {
            dec with
            dec_coefficient = coefficient;
            dec_exponent = target_exponent;
          }
  else
    let drop = -shift in
    let len = String.length dec.dec_coefficient in
    let kept, dropped =
      if drop >= len then
        ("", String.make (drop - len) '0' ^ dec.dec_coefficient)
      else
        ( String.sub dec.dec_coefficient 0 (len - drop),
          String.sub dec.dec_coefficient (len - drop) drop )
    in
    let kept_last =
      if kept = "" then Char.code '0' else Char.code kept.[String.length kept - 1]
    in
    let coefficient =
      if
        rounding_rounds_up mode ~negative:dec.dec_negative ~kept_last
          dropped
      then digits_increment (if kept = "" then "0" else kept)
      else if kept = "" then "0"
      else kept
    in
    match prec with
    | Some p when String.length coefficient > p ->
        Error "decimal_quantize_precision"
    | _ ->
        Ok
          {
            dec_negative = dec.dec_negative;
            dec_coefficient = coefficient;
            dec_exponent = target_exponent;
          }

(* Apply context precision: round the coefficient to at most
   [prec] significant digits (Python decimal Context.apply /
   unary plus). *)
let decimal_apply_context ~prec mode dec =
  let len = String.length dec.dec_coefficient in
  if len <= prec then dec
  else
    let target_exponent = dec.dec_exponent + (len - prec) in
    match decimal_quantize mode dec target_exponent with
    | Ok rounded -> rounded
    | Error _ -> dec

(* rust_decimal round_dp / round_dp_with_strategy: scale is
   -exponent clamped at 0; rounding to fewer decimal places
   than the scale, exact zero-fill to more. *)
let decimal_round_dp mode dec places =
  decimal_quantize mode dec (-places)

let decimal_normalize dec =
  (* strip trailing coefficient zeros, raising the exponent;
     zero normalizes to exponent 0, sign kept (Python) *)
  if decimal_is_zero dec then { dec with dec_coefficient = "0"; dec_exponent = 0 }
  else
    let len = String.length dec.dec_coefficient in
    let rec trailing i =
      if i > 0 && dec.dec_coefficient.[i - 1] = '0' then trailing (i - 1)
      else i
    in
    let keep = trailing len in
    {
      dec with
      dec_coefficient = String.sub dec.dec_coefficient 0 keep;
      dec_exponent = dec.dec_exponent + (len - keep);
    }

let decimal_to_string dec =
  let sign = if dec.dec_negative then "-" else "" in
  let coeff = dec.dec_coefficient in
  let len = String.length coeff in
  if dec.dec_exponent >= 0 then
    sign ^ coeff ^ String.make dec.dec_exponent '0'
  else
    let point = len + dec.dec_exponent in
    if point > 0 then
      sign ^ String.sub coeff 0 point ^ "."
      ^ String.sub coeff point (len - point)
    else sign ^ "0." ^ String.make (-point) '0' ^ coeff

(* ============ IDNA UTS46 =====================================
   Mapping step (UTS #46 section 4, nontransitional as the
   url crate uses via idna_adapter): deviation characters
   keep their mapped forms only in transitional processing;
   nontransitional keeps ß and ς as valid (punycode-encoded),
   ZWJ/ZWNJ are valid with context rules. Ignored
   default-ignorables are removed; fullwidth forms map to
   ASCII; ideographic/fullwidth full stops are label
   separators; case folds. The table below is the deviation
   + common mapping surface; full IdnaMappingTable ranges
   beyond these stay registered. *)

let utf8_codepoints s =
  let rec go i acc =
    if i >= String.length s then List.rev acc
    else
      match Sem.utf8_decode_at s i with
      | Some (cp, len) -> go (i + len) (cp :: acc)
      | None -> List.rev acc
  in
  go 0 []

let utf8_of_codepoint cp =
  let buf = Buffer.create 4 in
  if cp < 0x80 then Buffer.add_char buf (Char.chr cp)
  else if cp < 0x800 then begin
    Buffer.add_char buf (Char.chr (0xc0 lor (cp lsr 6)));
    Buffer.add_char buf (Char.chr (0x80 lor (cp land 0x3f)))
  end
  else if cp < 0x10000 then begin
    Buffer.add_char buf (Char.chr (0xe0 lor (cp lsr 12)));
    Buffer.add_char buf (Char.chr (0x80 lor ((cp lsr 6) land 0x3f)));
    Buffer.add_char buf (Char.chr (0x80 lor (cp land 0x3f)))
  end
  else begin
    Buffer.add_char buf (Char.chr (0xf0 lor (cp lsr 18)));
    Buffer.add_char buf (Char.chr (0x80 lor ((cp lsr 12) land 0x3f)));
    Buffer.add_char buf (Char.chr (0x80 lor ((cp lsr 6) land 0x3f)));
    Buffer.add_char buf (Char.chr (0x80 lor (cp land 0x3f)))
  end;
  Buffer.contents buf

let utf8_of_codepoints cps =
  String.concat "" (List.map utf8_of_codepoint cps)

type uts46_mapping =
  | Map_valid
  | Map_ignored
  | Map_to of int list
  | Map_disallowed
  | Map_separator

let uts46_map_codepoint ~transitional cp =
  match cp with
  | 0x00df (* ß *) -> if transitional then Map_to [ 0x73; 0x73 ] else Map_valid
  | 0x03c2 (* ς *) -> if transitional then Map_to [ 0x03c3 ] else Map_valid
  | 0x200c (* ZWNJ *) | 0x200d (* ZWJ *) ->
      if transitional then Map_ignored else Map_valid
  | 0x3002 | 0xff0e | 0xff61 -> Map_separator
  | 0x00ad | 0x1806 | 0x180b | 0x180c | 0x180d | 0x180e | 0x200b
  | 0x2060 | 0xfeff ->
      Map_ignored
  | _ when cp >= 0xff01 && cp <= 0xff5e -> Map_to [ cp - 0xfee0 ]
  | _ when cp >= 0x41 && cp <= 0x5a -> Map_to [ cp + 32 ]
  | _ when cp >= 0xc0 && cp <= 0xde && cp <> 0xd7 -> Map_to [ cp + 32 ]
  | 0x130 -> Map_to [ 0x69; 0x307 ] (* İ -> i̇ *)
  | 0x212a -> Map_to [ 0x6b ] (* Kelvin -> k *)
  | 0x212b -> Map_to [ 0xe5 ] (* Angstrom -> å *)
  | _ when cp < 0x20 || (cp >= 0x7f && cp <= 0x9f) -> Map_disallowed
  | _ -> Map_valid

(* Punycode decode (RFC 3492), inverse of the round-5
   encoder in Codex_protocol_error_state_decisions. Input is the label
   after the xn-- prefix. *)
let punycode_decode_label encoded =
  let base = 36 and tmin = 1 and tmax = 26 and skew = 38 in
  let damp = 700 and initial_bias = 72 and initial_n = 128 in
  let digit_value c =
    if c >= 'a' && c <= 'z' then Char.code c - Char.code 'a'
    else if c >= 'A' && c <= 'Z' then Char.code c - Char.code 'A'
    else if c >= '0' && c <= '9' then Char.code c - Char.code '0' + 26
    else -1
  in
  let adapt delta num_points first =
    let delta = if first then delta / damp else delta / 2 in
    let delta = delta + (delta / num_points) in
    let rec go k delta =
      if delta > ((base - tmin) * tmax) / 2 then
        go (k + base) (delta / (base - tmin))
      else k + (((base - tmin + 1) * delta) / (delta + skew))
    in
    go 0 delta
  in
  let basic, rest =
    match String.rindex_opt encoded '-' with
    | Some i ->
        ( String.sub encoded 0 i,
          String.sub encoded (i + 1) (String.length encoded - i - 1) )
    | None -> ("", encoded)
  in
  if String.exists (fun c -> Char.code c >= 0x80) basic then None
  else
    let output =
      ref (List.init (String.length basic) (fun i -> Char.code basic.[i]))
    in
    let n = ref initial_n and i = ref 0 and bias = ref initial_bias in
    let pos = ref 0 and ok = ref true in
    while !pos < String.length rest && !ok do
      let oldi = !i in
      let w = ref 1 in
      let k = ref base in
      let continue = ref true in
      while !continue && !ok do
        if !pos >= String.length rest then ok := false
        else begin
          let digit = digit_value rest.[!pos] in
          incr pos;
          if digit < 0 then ok := false
          else begin
            i := !i + (digit * !w);
            let t =
              if !k <= !bias then tmin
              else if !k >= !bias + tmax then tmax
              else !k - !bias
            in
            if digit < t then continue := false
            else begin
              w := !w * (base - t);
              k := !k + base
            end
          end
        end
      done;
      if !ok then begin
        let out_len = List.length !output + 1 in
        bias := adapt (!i - oldi) out_len (oldi = 0);
        if !i / out_len > 0x10ffff - !n then ok := false
        else begin
          n := !n + (!i / out_len);
          i := !i mod out_len;
          let rec insert idx = function
            | [] -> [ !n ]
            | x :: xs ->
                if idx = 0 then !n :: x :: xs else x :: insert (idx - 1) xs
          in
          output := insert !i !output;
          incr i
        end
      end
    done;
    if !ok then Some (utf8_of_codepoints !output) else None

(* Label validity after mapping (UTS46 section 4.1 + STD3
   rules as the url crate applies with beStrict=false for
   file hosts, true for special-scheme hosts): 1..63 bytes
   after punycode, no leading/trailing hyphen, no hyphen in
   positions 3-4 unless xn--, LDH or valid non-ASCII, xn--
   labels must round-trip. *)
let idna_label_to_ascii ~transitional label =
  let cps = utf8_codepoints label in
  let mapped =
    List.fold_left
      (fun acc cp ->
        match (acc, uts46_map_codepoint ~transitional cp) with
        | None, _ -> None
        | Some _, Map_disallowed -> None
        | Some _, Map_separator -> None
        | Some acc, Map_valid -> Some (acc @ [ cp ])
        | Some acc, Map_ignored -> Some acc
        | Some acc, Map_to cps -> Some (acc @ cps))
      (Some []) cps
  in
  match mapped with
  | None -> Error "invalid domain character"
  | Some [] -> Error "empty label"
  | Some mapped_cps ->
      let mapped_label = utf8_of_codepoints mapped_cps in
      let is_ascii = List.for_all (fun cp -> cp < 0x80) mapped_cps in
      if is_ascii then
        let len = String.length mapped_label in
        if len > 63 then Error "label too long"
        else if mapped_label.[0] = '-' || mapped_label.[len - 1] = '-' then
          Error "label starts or ends with hyphen"
        else if
          len >= 4 && mapped_label.[2] = '-' && mapped_label.[3] = '-'
          && String.sub mapped_label 0 4 <> "xn--"
        then Error "hyphen in third and fourth position"
        else if String.length mapped_label >= 4
                && String.sub mapped_label 0 4 = "xn--"
        then
          (* xn-- must decode and re-encode identically *)
          match
            punycode_decode_label
              (String.sub mapped_label 4 (len - 4))
          with
          | None -> Error "invalid punycode label"
          | Some decoded ->
              if Sem.punycode_encode_label decoded = mapped_label then
                Ok mapped_label
              else Error "punycode label does not round-trip"
        else if
          String.for_all
            (fun c ->
              (c >= 'a' && c <= 'z')
              || (c >= '0' && c <= '9')
              || c = '-' || c = '_')
            mapped_label
        then Ok mapped_label
        else Error "invalid domain character"
      else
        let encoded = Sem.punycode_encode_label mapped_label in
        if String.length encoded > 63 then Error "label too long"
        else Ok encoded

let domain_to_ascii ~transitional domain =
  (* separators: . and the mapped full stops *)
  let normalized =
    utf8_codepoints domain
    |> List.map (fun cp ->
           match uts46_map_codepoint ~transitional cp with
           | Map_separator -> 0x2e
           | _ -> cp)
    |> utf8_of_codepoints
  in
  let labels = String.split_on_char '.' normalized in
  let labels, trailing_dot =
    match List.rev labels with
    | "" :: rest when List.length labels > 1 -> (List.rev rest, true)
    | _ -> (labels, false)
  in
  let rec go acc = function
    | [] -> Ok (List.rev acc)
    | label :: rest -> (
        match idna_label_to_ascii ~transitional label with
        | Ok ascii -> go (ascii :: acc) rest
        | Error e -> Error e)
  in
  go [] labels >>= fun ascii_labels ->
  let joined = String.concat "." ascii_labels in
  if String.length joined > 253 then Error "domain too long"
  else Ok (joined ^ if trailing_dot then "." else "")

(* ============ tar pax sparse / xattr, gzip FEXTRA ============
   GNU sparse pax forms (tar crate Entry::pax_extensions):
   - major 0, minor 0: GNU.sparse.offset / GNU.sparse.numbytes
     key pairs, one segment per pair, in order.
   - major 0, minor 1: GNU.sparse.major=0, GNU.sparse.minor=1,
     GNU.sparse.name, GNU.sparse.realsize, and the segment map
     as text lines "offset,numbytes" in the pax data body
     before the file data (the crate exposes it through the
     header's sparse map after reading).
   - major 1 (round 7): GNU.sparse.major=1 with the map in
     the data area.
   SCHILY.xattr.<name> keys carry extended attributes;
   Solaris 'A'/'a' entry types are ACL/xattr records the
   crate parses as Other and unpack ignores. *)

type pax_sparse_form =
  | Pax_sparse_0_0 of (int64 * int64) list
  | Pax_sparse_0_1 of {
      ps01_name : string option;
      ps01_real_size : int64 option;
      ps01_segments : (int64 * int64) list;
    }
  | Pax_sparse_1_0
  | Pax_sparse_none

let pax_get records key = List.assoc_opt key records

let pax_sparse_form records body_map_text =
  match pax_get records "GNU.sparse.major" with
  | Some "1" -> Pax_sparse_1_0
  | Some "0" -> (
      match pax_get records "GNU.sparse.minor" with
      | Some "1" ->
          let segments =
            match body_map_text with
            | None -> []
            | Some text ->
                String.split_on_char '\n' text
                |> List.filter_map (fun line ->
                       match String.split_on_char ',' (String.trim line) with
                       | [ offset; numbytes ] -> (
                           match
                             ( Int64.of_string_opt (String.trim offset),
                               Int64.of_string_opt (String.trim numbytes) )
                           with
                           | Some o, Some n -> Some (o, n)
                           | _ -> None)
                       | _ -> None)
          in
          Pax_sparse_0_1
            {
              ps01_name = pax_get records "GNU.sparse.name";
              ps01_real_size =
                Option.bind (pax_get records "GNU.sparse.realsize")
                  Int64.of_string_opt;
              ps01_segments = segments;
            }
      | _ -> Pax_sparse_none)
  | _ ->
      (* 0.0: repeated offset/numbytes pairs; the record list
         preserves order and duplicates *)
      let rec collect acc = function
        | ("GNU.sparse.offset", offset)
          :: ("GNU.sparse.numbytes", numbytes) :: rest -> (
            match (Int64.of_string_opt offset, Int64.of_string_opt numbytes) with
            | Some o, Some n -> collect ((o, n) :: acc) rest
            | _ -> collect acc rest)
        | _ :: rest -> collect acc rest
        | [] -> List.rev acc
      in
      (match collect [] records with
       | [] -> Pax_sparse_none
       | segments -> Pax_sparse_0_0 segments)

let pax_xattrs records =
  List.filter_map
    (fun (key, value) ->
      let prefix = "SCHILY.xattr." in
      if
        String.length key > String.length prefix
        && String.sub key 0 (String.length prefix) = prefix
      then
        Some
          ( String.sub key (String.length prefix)
              (String.length key - String.length prefix),
            value )
      else None)
    records

let pax_acl_records records =
  List.filter
    (fun (key, _) ->
      key = "SCHILY.acl.access" || key = "SCHILY.acl.default"
      || key = "SUN.holes")
    records

(* gzip FEXTRA subfields (RFC 1952): sequence of SI1 SI2
   LEN(2 LE) data. flate2 exposes the raw extra bytes; the
   subfield walk is the caller's. BGZF blocks carry the BC
   subfield with the total block size. *)
type gzip_extra_subfield = {
  ges_si1 : char;
  ges_si2 : char;
  ges_data : string;
}

let gzip_extra_subfields extra =
  let len = String.length extra in
  let rec go pos acc =
    if pos = len then Ok (List.rev acc)
    else if pos + 4 > len then Error "truncated gzip extra subfield"
    else
      let sub_len =
        Char.code extra.[pos + 2] lor (Char.code extra.[pos + 3] lsl 8)
      in
      if pos + 4 + sub_len > len then
        Error "truncated gzip extra subfield"
      else
        go
          (pos + 4 + sub_len)
          ({
             ges_si1 = extra.[pos];
             ges_si2 = extra.[pos + 1];
             ges_data = String.sub extra (pos + 4) sub_len;
           }
           :: acc)
  in
  go 0 []

let gzip_bgzf_block_size extra =
  match gzip_extra_subfields extra with
  | Error _ -> None
  | Ok subfields -> (
      match
        List.find_opt
          (fun sf -> sf.ges_si1 = 'B' && sf.ges_si2 = 'C')
          subfields
      with
      | Some sf when String.length sf.ges_data = 2 ->
          Some
            (Char.code sf.ges_data.[0]
            lor (Char.code sf.ges_data.[1] lsl 8)
            |> fun bsize -> bsize + 1)
      | _ -> None)

(* ============ SQLite execution_time ==========================
   sqlx writes _sqlx_migrations.execution_time as the elapsed
   nanoseconds of the migration run (i64). Round 5 stored 0;
   the typed stamp below is what the integrator writes when
   a monotonic clock reading brackets the migration script. *)

type migration_execution_time = { met_nanoseconds : int64 }

let migration_execution_time_of_elapsed ~started_ns ~finished_ns =
  let elapsed = Int64.sub finished_ns started_ns in
  { met_nanoseconds = (if elapsed < 0L then 0L else elapsed) }

let migration_execution_time_sql met =
  Printf.sprintf "%Ld" met.met_nanoseconds

(* ============ Op CodexResult typed ===========================
   protocol.rs: type CodexResult<T> = Result<T, CodexErr>.
   codex_protocol_types carries the string form; the typed
   form and conversions to/from the string wording (Display)
   are here for the integrator rewire. *)

type 'a codex_result = ('a, Sem.codex_err) result

let codex_result_map f = function Ok v -> Ok (f v) | Error e -> Error e

let codex_result_to_string_result ~now = function
  | Ok v -> Ok v
  | Error e -> Error (Sem.codex_err_to_string ~now e)

let codex_result_of_string_result = function
  | Ok v -> Ok v
  | Error message ->
      Error
        (Sem.codex_err_new (Sem.Details_fatal message))

(* Registry of the round-14 precision closure. *)
let precision_r14_registry =
  [
    ("Retry-After RFC850/asctime", "parse_http_date three formats");
    ("Decimal context rounding", "quantize/apply-context/round_dp");
    ("IDNA UTS46 mapping/validity", "domain_to_ascii + punycode decode");
    ("tar pax sparse 0.0/0.1 + xattr", "pax_sparse_form/pax_xattrs");
    ("gzip FEXTRA subfields", "gzip_extra_subfields + BGZF BC");
    ("SQLite execution_time", "typed nanosecond stamp");
    ("Op CodexResult typed", "codex_result + conversions");
    ( "full IdnaMappingTable ranges",
      "deviation/common surface transcribed; remaining ranges \
       registered" );
  ]
