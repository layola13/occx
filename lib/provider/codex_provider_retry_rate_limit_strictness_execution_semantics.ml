(* Completeness deepening round 66 (2026-12-26):
   retry / rate-limit strictness execution本体, semantic
   1:1 at 52baeae.  Upstream shapes: http-client
   retry_after.rs over the httpdate crate (fixed-width
   IMF-fixdate / RFC 850 / asctime, weekday must match the
   date), codex-client retry.rs (should_retry, backoff
   saturating_pow with the attempt-as-u32 truncation),
   codex-api rate_limits.rs (HeaderValue::to_str visible-
   ASCII gate, Rust f64/i64/bool header grammar, limit-id
   normalization, codex.rate_limits event serde), and the
   protocol RateLimitSnapshot serde shape.  Earlier rounds
   transcribed Codex_retry shaping; this module executes
   the strictness surface with negative probes.
   Deviations fixed this round: parse_http_date collapsed
   whitespace, ignored the weekday token entirely, and
   accepted signed/hex/underscore/single-digit fields and
   nonexistent days (Feb 29 on non-leap years, Apr 31)
   rolling into the next month; Retry-After delta seconds
   wrapped the deadline on overflow and failed open as an
   immediate retry, and its trim was ASCII-only instead of
   Rust Unicode White_Space; header f64/i64 accepted the
   hex/octal/binary forms OCaml parses but Rust rejects;
   rate-limit string headers accepted obs-text/control
   bytes HeaderValue::to_str rejects, and their trim was
   ASCII-only; the rate-limit event and snapshot decoders
   kept the last of a duplicated known field where serde
   derive errors; backoff with a negative base wrapped to
   a maximal delay, NaN jitter cast to Int64.min_int, and
   the attempt-as-u32 truncation was missing.
   Overlap registered only: shaping from Codex_retry and
   the retry copies in the http-client-builder / remote-
   control / sentry modules; nothing replaced.  DEMO
   web_search/default tool supply and the permissions
   bridge are untouched.  ococ overlap unchanged. *)

module R = Codex_retry
module J = Codex_json

let registry =
  [
    "imf rfc example";
    "imf epoch";
    "imf 2015 example";
    "imf leap day 2020";
    "imf leap day 2000";
    "imf max year 9999";
    "imf weekday mismatch rejected";
    "imf weekday invalid name rejected";
    "imf weekday lowercase rejected";
    "imf missing comma rejected";
    "imf double space rejected";
    "imf single digit day rejected";
    "imf hex day rejected";
    "imf underscore day rejected";
    "imf signed day rejected";
    "imf lowercase month rejected";
    "imf lowercase gmt rejected";
    "imf utc zone rejected";
    "imf trailing space rejected";
    "imf leading space rejected";
    "imf tab separator rejected";
    "imf year 1969 rejected";
    "imf five digit year rejected";
    "imf signed year rejected";
    "imf feb29 non-leap rejected";
    "imf feb29 century rejected";
    "imf apr31 rejected";
    "imf day zero rejected";
    "imf day 32 rejected";
    "imf hour 24 rejected";
    "imf minute 60 rejected";
    "imf leap second rolls";
    "imf second 61 rejected";
    "rfc850 rfc example";
    "rfc850 yy69 maps 2069";
    "rfc850 yy70 maps 1970";
    "rfc850 abbreviated weekday rejected";
    "rfc850 weekday mismatch rejected";
    "rfc850 single digit year rejected";
    "rfc850 slash date rejected";
    "rfc850 lowercase month rejected";
    "asctime space padded day";
    "asctime zero padded day";
    "asctime two digit day";
    "asctime single space day rejected";
    "asctime weekday mismatch rejected";
    "asctime year 1969 rejected";
    "asctime extra space rejected";
    "asctime gmt suffix rejected";
    "retry delta zero";
    "retry delta ten";
    "retry delta leading zeros";
    "retry delta plus rejected";
    "retry delta negative rejected";
    "retry delta fraction rejected";
    "retry empty rejected";
    "retry space trim";
    "retry tab trim";
    "retry nbsp trim";
    "retry vertical tab trim";
    "retry underscore rejected";
    "retry hex rejected";
    "retry u64 max rejected";
    "retry wrap overflow rejected";
    "retry boundary delta accepted";
    "retry boundary plus one rejected";
    "retry future date";
    "retry past date clamps zero";
    "retry invalid weekday date rejected";
    "retry headers name case";
    "retry headers non-ascii rejected";
    "retry headers duplicate first";
    "retry headers missing";
    "retry delay overflow none";
    "retry delay negative none";
    "retry remaining saturates";
    "retry remaining past zero";
    "backoff attempt zero base";
    "backoff attempt one jitter";
    "backoff attempt three";
    "backoff saturates attempt 100";
    "backoff u32 wrap attempt";
    "backoff u32 boundary saturates";
    "backoff negative base clamps";
    "backoff negative attempt base";
    "backoff nan jitter zero";
    "backoff inf jitter saturates";
    "backoff zero base";
    "backoff jitter truncates";
    "should retry 429";
    "should retry 429 disabled";
    "should retry 500 and 599";
    "should retry 600 rejected";
    "should retry 404 rejected";
    "should retry transport toggle";
    "should retry build never";
    "should retry attempt exhausted";
    "header f64 plain";
    "header f64 signed";
    "header f64 leading dot";
    "header f64 trailing dot";
    "header f64 dot exponent";
    "header f64 hex rejected";
    "header f64 underscore rejected";
    "header f64 space rejected";
    "header f64 inf rejected";
    "header f64 infinity rejected";
    "header f64 nan rejected";
    "header f64 overflow inf rejected";
    "header f64 underflow zero";
    "header f64 empty rejected";
    "header f64 dot alone rejected";
    "header f64 exponent alone rejected";
    "header f64 dangling exponent rejected";
    "header i64 plain";
    "header i64 signed";
    "header i64 negative zero";
    "header i64 hex rejected";
    "header i64 octal rejected";
    "header i64 binary rejected";
    "header i64 underscore rejected";
    "header i64 space rejected";
    "header i64 overflow rejected";
    "header i64 max";
    "header i64 min";
    "header bool true forms";
    "header bool false forms";
    "header bool yes rejected";
    "header bool space rejected";
    "header bool 01 rejected";
    "header str obs text balance none";
    "header str control promo none";
    "header str tab promo trims";
    "header str non-ascii limit name none";
    "header str nbsp promo none";
    "window zero percent no data";
    "window zero percent zero minutes no data";
    "window zero percent reset has data";
    "window zero percent minutes has data";
    "window negative percent kept";
    "window over hundred kept";
    "window invalid percent absent";
    "credits missing one bool absent";
    "credits balance trimmed";
    "credits balance empty none";
    "limit id normalize nbsp trim";
    "limit id normalize case hyphen";
    "for limit underscore prefix";
    "for limit empty defaults codex";
    "for limit nbsp defaults codex";
    "header name empty limit id";
    "header name missing x prefix";
    "header name suffix only";
    "parse all default always";
    "parse all sorted families";
    "parse all empty family filtered";
    "parse all underscore family filtered";
    "event valid window";
    "event wrong type rejected";
    "event duplicate type rejected";
    "event duplicate unknown ignored";
    "event duplicate window field rejected";
    "event used percent string rejected";
    "event window minutes float rejected";
    "event credits missing bool rejected";
    "event plan unknown spelling";
    "event plan number rejected";
    "event metered empty limit id";
    "event metered precedence";
    "event trailing garbage rejected";
    "event top array rejected";
    "event details array rejected";
    "event balance number rejected";
    "snapshot duplicate field rejected";
    "snapshot missing field rejected";
    "snapshot duplicate unknown ignored";
    "snapshot spend duplicate rejected";
    "snapshot reached unknown rejected";
    "snapshot plan unknown accepted";
  ]

let registry_count = List.length registry

let now_ms = 1704067200000L (* 2024-01-01T00:00:00Z *)

let hd = R.parse_http_date

let ra_remaining value =
  match R.parse_retry_after_header ~now_epoch_ms:now_ms value with
  | Some ra -> Some (R.retry_after_remaining_delay_ms ~now_epoch_ms:now_ms ra)
  | None -> None

let f64 value = R.parse_header_f64 [ ("x-test", value) ] "x-test"
let i64 value = R.parse_header_i64 [ ("x-test", value) ] "x-test"
let boolean value = R.parse_header_bool [ ("x-test", value) ] "x-test"

let primary_of headers =
  match R.parse_default_rate_limit headers with
  | Some s -> s.R.primary
  | None -> None

let credits_of headers =
  match R.parse_default_rate_limit headers with
  | Some s -> s.R.credits
  | None -> None

let policy retry_429 retry_5xx retry_transport =
  {
    R.max_attempts = 3L;
    base_delay_ms = 100L;
    retry_on = { R.retry_429; retry_5xx; retry_transport };
  }

let http status = R.Http { status; retry_after_ms = None }

let snapshot_json extra =
  "{\"limit_id\":\"codex\",\"limit_name\":null,\"primary\":null,"
  ^ "\"secondary\":null,\"credits\":null,\"individual_limit\":"
  ^ extra
  ^ ",\"spend_control_reached\":null,\"plan_type\":null,"
  ^ "\"rate_limit_reached_type\":null}"

let snapshot_of text =
  match J.of_string text with
  | Ok j -> R.rate_limit_snapshot_of_json j
  | Error _ -> None

let production_agrees () =
  (* IMF-fixdate *)
  hd "Sun, 06 Nov 1994 08:49:37 GMT" = Some 784111777L
  && hd "Thu, 01 Jan 1970 00:00:00 GMT" = Some 0L
  && hd "Wed, 21 Oct 2015 07:28:00 GMT" = Some 1445412480L
  && hd "Sat, 29 Feb 2020 00:00:00 GMT" = Some 1582934400L
  && hd "Tue, 29 Feb 2000 00:00:00 GMT" = Some 951782400L
  && hd "Fri, 31 Dec 9999 00:00:00 GMT" = Some 253402214400L
  && hd "Mon, 06 Nov 1994 08:49:37 GMT" = None
  && hd "Xxx, 06 Nov 1994 08:49:37 GMT" = None
  && hd "sun, 06 Nov 1994 08:49:37 GMT" = None
  && hd "Sun 06 Nov 1994 08:49:37 GMT" = None
  && hd "Sun,  06 Nov 1994 08:49:37 GMT" = None
  && hd "Sun, 6 Nov 1994 08:49:37 GMT" = None
  && hd "Sun, 0x6 Nov 1994 08:49:37 GMT" = None
  && hd "Sun, 0_6 Nov 1994 08:49:37 GMT" = None
  && hd "Sun, +6 Nov 1994 08:49:37 GMT" = None
  && hd "Sun, 06 nov 1994 08:49:37 GMT" = None
  && hd "Sun, 06 Nov 1994 08:49:37 gmt" = None
  && hd "Sun, 06 Nov 1994 08:49:37 UTC" = None
  && hd "Sun, 06 Nov 1994 08:49:37 GMT " = None
  && hd " Sun, 06 Nov 1994 08:49:37 GMT" = None
  && hd "Sun,\t06 Nov 1994 08:49:37 GMT" = None
  && hd "Wed, 31 Dec 1969 00:00:00 GMT" = None
  && hd "Sun, 06 Nov 19945 08:49:37 GMT" = None
  && hd "Sun, 06 Nov +1994 08:49:37 GMT" = None
  && hd "Fri, 29 Feb 2019 00:00:00 GMT" = None
  && hd "Mon, 29 Feb 2100 00:00:00 GMT" = None
  && hd "Wed, 31 Apr 2025 00:00:00 GMT" = None
  && hd "Sun, 00 Nov 1994 08:49:37 GMT" = None
  && hd "Sun, 32 Nov 1994 08:49:37 GMT" = None
  && hd "Sun, 06 Nov 1994 24:49:37 GMT" = None
  && hd "Sun, 06 Nov 1994 08:60:37 GMT" = None
  && hd "Sun, 06 Nov 1994 08:49:60 GMT" = Some 784111800L
  && hd "Sun, 06 Nov 1994 08:49:61 GMT" = None
  (* RFC 850 *)
  && hd "Sunday, 06-Nov-94 08:49:37 GMT" = Some 784111777L
  && hd "Wednesday, 06-Nov-69 00:00:00 GMT" = Some 3150921600L
  && hd "Friday, 06-Nov-70 00:00:00 GMT" = Some 26697600L
  && hd "Sun, 06-Nov-94 08:49:37 GMT" = None
  && hd "Monday, 06-Nov-94 08:49:37 GMT" = None
  && hd "Sunday, 06-Nov-9 08:49:37 GMT" = None
  && hd "Sunday, 06/Nov/94 08:49:37 GMT" = None
  && hd "Sunday, 06-nov-94 08:49:37 GMT" = None
  (* asctime *)
  && hd "Sun Nov  6 08:49:37 1994" = Some 784111777L
  && hd "Sun Nov 06 08:49:37 1994" = Some 784111777L
  && hd "Wed Oct 21 07:28:00 2015" = Some 1445412480L
  && hd "Sun Nov 6 08:49:37 1994" = None
  && hd "Mon Nov  6 08:49:37 1994" = None
  && hd "Wed Dec 31 00:00:00 1969" = None
  && hd "Sun Nov  6  08:49:37 1994" = None
  && hd "Sun Nov  6 08:49:37 1994 GMT" = None
  (* Retry-After *)
  && ra_remaining "0" = Some 0L
  && ra_remaining "10" = Some 10000L
  && ra_remaining "00010" = Some 10000L
  && ra_remaining "+1" = None
  && ra_remaining "-1" = None
  && ra_remaining "1.5" = None
  && ra_remaining "" = None
  && ra_remaining " 10 " = Some 10000L
  && ra_remaining "\t10\n" = Some 10000L
  && ra_remaining "\xc2\xa010\xc2\xa0" = Some 10000L
  && ra_remaining "\x0b10\x0b" = Some 10000L
  && ra_remaining "1_0" = None
  && ra_remaining "0x10" = None
  && ra_remaining "18446744073709551615" = None
  && ra_remaining "9223372036854775" = None
  && ra_remaining
       (Int64.to_string
          (Int64.div (Int64.sub Int64.max_int now_ms) 1000L))
     <> None
  && ra_remaining
       (Int64.to_string
          (Int64.add
             (Int64.div (Int64.sub Int64.max_int now_ms) 1000L)
             1L))
     = None
  && ra_remaining "Mon, 01 Jan 2024 00:01:00 GMT" = Some 60000L
  && ra_remaining "Thu, 01 Jan 1970 00:00:00 GMT" = Some 0L
  && ra_remaining "Tue, 01 Jan 2024 00:01:00 GMT" = None
  && (match
        R.retry_after_from_headers ~now_epoch_ms:now_ms
          [ ("Retry-After", "5") ]
      with
      | Some ra ->
          R.retry_after_remaining_delay_ms ~now_epoch_ms:now_ms ra = 5000L
      | None -> false)
  && R.retry_after_from_headers ~now_epoch_ms:now_ms
       [ ("retry-after", "\xc2\xa05") ]
     = None
  && (match
        R.retry_after_from_headers ~now_epoch_ms:now_ms
          [ ("retry-after", "5"); ("retry-after", "9") ]
      with
      | Some ra ->
          R.retry_after_remaining_delay_ms ~now_epoch_ms:now_ms ra = 5000L
      | None -> false)
  && R.retry_after_from_headers ~now_epoch_ms:now_ms [] = None
  && R.retry_after_of_delay_ms ~now_epoch_ms:Int64.max_int 1L = None
  && R.retry_after_of_delay_ms ~now_epoch_ms:now_ms (-1L) = None
  && R.retry_after_remaining_delay_ms ~now_epoch_ms:(-1000L)
       { R.deadline_epoch_ms = Int64.max_int }
     = Int64.max_int
  && R.retry_after_remaining_delay_ms ~now_epoch_ms:now_ms
       { R.deadline_epoch_ms = 0L }
     = 0L
  (* backoff / should_retry *)
  && R.backoff_with_jitter ~base_delay_ms:200L ~attempt:0L ~jitter:0.5
     = 200L
  && R.backoff_with_jitter ~base_delay_ms:200L ~attempt:1L ~jitter:1.0
     = 200L
  && R.backoff_with_jitter ~base_delay_ms:200L ~attempt:3L ~jitter:1.0
     = 800L
  && R.backoff_with_jitter ~base_delay_ms:1000L ~attempt:100L ~jitter:1.0
     = Int64.max_int
  && R.backoff_with_jitter ~base_delay_ms:100L ~attempt:4294967297L
       ~jitter:1.0
     = 100L
  && R.backoff_with_jitter ~base_delay_ms:100L ~attempt:4294967296L
       ~jitter:1.0
     = Int64.max_int
  && R.backoff_with_jitter ~base_delay_ms:(-100L) ~attempt:2L ~jitter:1.0
     = 0L
  && R.backoff_with_jitter ~base_delay_ms:100L ~attempt:(-1L) ~jitter:1.0
     = 100L
  && R.backoff_with_jitter ~base_delay_ms:100L ~attempt:2L ~jitter:Float.nan
     = 0L
  && R.backoff_with_jitter ~base_delay_ms:100L ~attempt:2L
       ~jitter:Float.infinity
     = Int64.max_int
  && R.backoff_with_jitter ~base_delay_ms:0L ~attempt:5L ~jitter:1.0 = 0L
  && R.backoff_with_jitter ~base_delay_ms:101L ~attempt:1L ~jitter:0.9
     = 90L
  && R.should_retry (policy true false false) (http 429) ~attempt:0L
  && not (R.should_retry (policy false true true) (http 429) ~attempt:0L)
  && R.should_retry (policy false true false) (http 500) ~attempt:0L
  && R.should_retry (policy false true false) (http 599) ~attempt:0L
  && not (R.should_retry (policy false true false) (http 600) ~attempt:0L)
  && not (R.should_retry (policy true true true) (http 404) ~attempt:0L)
  && R.should_retry (policy false false true) R.Timeout ~attempt:0L
  && not (R.should_retry (policy false false false) R.Timeout ~attempt:0L)
  && not (R.should_retry (policy true true true) (R.Build "x") ~attempt:0L)
  && not (R.should_retry (policy true true true) (http 429) ~attempt:3L)
  (* header number / bool / string grammar *)
  && f64 "12.5" = Some 12.5
  && f64 "+12.5" = Some 12.5
  && f64 ".5" = Some 0.5
  && f64 "5." = Some 5.0
  && f64 "5.e1" = Some 50.0
  && f64 "0x1p4" = None
  && f64 "1_0" = None
  && f64 " 12.5" = None
  && f64 "inf" = None
  && f64 "infinity" = None
  && f64 "NaN" = None
  && f64 "1e999" = None
  && f64 "1e-999" = Some 0.0
  && f64 "" = None
  && f64 "." = None
  && f64 "e5" = None
  && f64 "5e" = None
  && i64 "60" = Some 60L
  && i64 "+60" = Some 60L
  && i64 "-0" = Some 0L
  && i64 "0x10" = None
  && i64 "0o17" = None
  && i64 "0b101" = None
  && i64 "1_000" = None
  && i64 "60 " = None
  && i64 "9223372036854775808" = None
  && i64 "9223372036854775807" = Some Int64.max_int
  && i64 "-9223372036854775808" = Some Int64.min_int
  && boolean "true" = Some true && boolean "TRUE" = Some true
  && boolean "1" = Some true
  && boolean "false" = Some false && boolean "FALSE" = Some false
  && boolean "0" = Some false
  && boolean "yes" = None
  && boolean " true" = None
  && boolean "01" = None
  && (match
        credits_of
          [
            ("x-codex-credits-has-credits", "true");
            ("x-codex-credits-unlimited", "false");
            ("x-codex-credits-balance", "caf\xc3\xa9");
          ]
      with
      | Some c -> c.R.balance = None
      | None -> false)
  && R.parse_promo_message [ ("x-codex-promo-message", "a\x01b") ] = None
  && R.parse_promo_message [ ("x-codex-promo-message", "\thi\t") ]
     = Some "hi"
  && (match
        R.parse_rate_limit_for_limit
          [ ("x-codex-limit-name", "caf\xc3\xa9") ]
          None
      with
      | Some s -> s.R.limit_name = None
      | None -> false)
  && R.parse_promo_message
       [ ("x-codex-promo-message", "\xc2\xa0hi\xc2\xa0") ]
     = None
  (* rate-limit windows / credits / limit ids *)
  && primary_of [ ("x-codex-primary-used-percent", "0") ] = None
  && primary_of
       [
         ("x-codex-primary-used-percent", "0");
         ("x-codex-primary-window-minutes", "0");
       ]
     = None
  && primary_of
       [
         ("x-codex-primary-used-percent", "0");
         ("x-codex-primary-reset-at", "1704069000");
       ]
     <> None
  && primary_of
       [
         ("x-codex-primary-used-percent", "0");
         ("x-codex-primary-window-minutes", "60");
       ]
     <> None
  && (match primary_of [ ("x-codex-primary-used-percent", "-5") ] with
      | Some w -> w.R.used_percent = -5.0
      | None -> false)
  && (match primary_of [ ("x-codex-primary-used-percent", "150") ] with
      | Some w -> w.R.used_percent = 150.0
      | None -> false)
  && primary_of [ ("x-codex-primary-used-percent", "abc") ] = None
  && credits_of [ ("x-codex-credits-has-credits", "true") ] = None
  && (match
        credits_of
          [
            ("x-codex-credits-has-credits", "true");
            ("x-codex-credits-unlimited", "false");
            ("x-codex-credits-balance", " 12.5 ");
          ]
      with
      | Some c -> c.R.balance = Some "12.5"
      | None -> false)
  && (match
        credits_of
          [
            ("x-codex-credits-has-credits", "true");
            ("x-codex-credits-unlimited", "false");
            ("x-codex-credits-balance", "   ");
          ]
      with
      | Some c -> c.R.balance = None
      | None -> false)
  && R.normalize_limit_id "\xc2\xa0Codex-Other\xc2\xa0" = "codex_other"
  && R.normalize_limit_id " CODEX-OTHER " = "codex_other"
  && (match
        R.parse_rate_limit_for_limit
          [ ("x-codex-other-primary-used-percent", "80") ]
          (Some "codex_other")
      with
      | Some s -> s.R.limit_id = Some "codex_other" && s.R.primary <> None
      | None -> false)
  && (match R.parse_rate_limit_for_limit [] (Some "") with
      | Some s -> s.R.limit_id = Some "codex"
      | None -> false)
  && (match
        R.parse_rate_limit_for_limit [] (Some "\xc2\xa0\xc2\xa0")
      with
      | Some s -> s.R.limit_id = Some "codex"
      | None -> false)
  && R.header_name_to_limit_id "x--primary-used-percent" = Some ""
  && R.header_name_to_limit_id "codex-primary-used-percent" = None
  && R.header_name_to_limit_id "-primary-used-percent" = None
  && List.length (R.parse_all_rate_limits []) = 1
  && (match
        R.parse_all_rate_limits
          [
            ("x-codex-primary-used-percent", "12.5");
            ("x-zeta-primary-used-percent", "1");
            ("x-alpha-primary-used-percent", "2");
          ]
      with
      | [ a; b; c ] ->
          a.R.limit_id = Some "codex" && b.R.limit_id = Some "alpha"
          && c.R.limit_id = Some "zeta"
      | _ -> false)
  && List.length
       (R.parse_all_rate_limits [ ("x--primary-used-percent", "50") ])
     = 1
  && List.length
       (R.parse_all_rate_limits
          [ ("x-codex_other-primary-used-percent", "50") ])
     = 1
  (* codex.rate_limits event serde *)
  && (match
        R.parse_rate_limit_event
          "{\"type\":\"codex.rate_limits\",\"rate_limits\":           {\"primary\":{\"used_percent\":12.5,\"window_minutes\":60}}}"
      with
      | Some s -> (
          match s.R.primary with
          | Some w -> w.R.used_percent = 12.5 && w.R.window_minutes = Some 60L
          | None -> false)
      | None -> false)
  && R.parse_rate_limit_event "{\"type\":\"other\"}" = None
  && R.parse_rate_limit_event
       "{\"type\":\"codex.rate_limits\",\"type\":\"codex.rate_limits\"}"
     = None
  && R.parse_rate_limit_event
       "{\"type\":\"codex.rate_limits\",\"x\":1,\"x\":2}"
     <> None
  && R.parse_rate_limit_event
       "{\"type\":\"codex.rate_limits\",\"rate_limits\":        {\"primary\":{\"used_percent\":1,\"used_percent\":2}}}"
     = None
  && R.parse_rate_limit_event
       "{\"type\":\"codex.rate_limits\",\"rate_limits\":        {\"primary\":{\"used_percent\":\"12\"}}}"
     = None
  && R.parse_rate_limit_event
       "{\"type\":\"codex.rate_limits\",\"rate_limits\":        {\"primary\":{\"used_percent\":12,\"window_minutes\":60.0}}}"
     = None
  && R.parse_rate_limit_event
       "{\"type\":\"codex.rate_limits\",\"credits\":        {\"has_credits\":true}}"
     = None
  && (match
        R.parse_rate_limit_event
          "{\"type\":\"codex.rate_limits\",\"plan_type\":\"nope\"}"
      with
      | Some s -> s.R.plan_type = Some "unknown"
      | None -> false)
  && R.parse_rate_limit_event
       "{\"type\":\"codex.rate_limits\",\"plan_type\":3}"
     = None
  && (match
        R.parse_rate_limit_event
          "{\"type\":\"codex.rate_limits\",\"metered_limit_name\":\"\"}"
      with
      | Some s -> s.R.limit_id = Some ""
      | None -> false)
  && (match
        R.parse_rate_limit_event
          "{\"type\":\"codex.rate_limits\",           \"metered_limit_name\":\"Codex-Other\",           \"limit_name\":\"ignored\"}"
      with
      | Some s -> s.R.limit_id = Some "codex_other"
      | None -> false)
  && R.parse_rate_limit_event "{\"type\":\"codex.rate_limits\"} x" = None
  && R.parse_rate_limit_event "[]" = None
  && R.parse_rate_limit_event
       "{\"type\":\"codex.rate_limits\",\"rate_limits\":[]}"
     = None
  && R.parse_rate_limit_event
       "{\"type\":\"codex.rate_limits\",\"credits\":        {\"has_credits\":true,\"unlimited\":false,\"balance\":3}}"
     = None
  (* RateLimitSnapshot serde *)
  && snapshot_of
       "{\"limit_id\":\"a\",\"limit_id\":\"b\",\"limit_name\":null,        \"primary\":null,\"secondary\":null,\"credits\":null,        \"individual_limit\":null,\"spend_control_reached\":null,        \"plan_type\":null,\"rate_limit_reached_type\":null}"
     = None
  && snapshot_of "{\"limit_id\":\"codex\"}" = None
  && snapshot_of
       (String.sub (snapshot_json "null") 0
          (String.length (snapshot_json "null") - 1)
        ^ ",\"x\":1,\"x\":2}")
     <> None
  && snapshot_of
       (snapshot_json
          "{\"limit\":\"1\",\"limit\":\"2\",\"used\":\"0\",           \"remaining_percent\":50,\"resets_at\":1704069000}")
     = None
  && snapshot_of
       "{\"limit_id\":null,\"limit_name\":null,\"primary\":null,        \"secondary\":null,\"credits\":null,\"individual_limit\":null,        \"spend_control_reached\":null,\"plan_type\":null,        \"rate_limit_reached_type\":\"nope\"}"
     = None
  && (match
        snapshot_of
          "{\"limit_id\":null,\"limit_name\":null,\"primary\":null,           \"secondary\":null,\"credits\":null,           \"individual_limit\":null,\"spend_control_reached\":null,           \"plan_type\":\"nope\",\"rate_limit_reached_type\":null}"
      with
      | Some s -> s.R.plan_type = Some "unknown"
      | None -> false)
