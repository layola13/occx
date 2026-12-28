(* Precision corners (round 12).

   The numeric edges where a 1:1 transcription can be
   off by one, by a rounding mode, or by an integer
   width -- collected from the surfaces rounds 1-11
   transcribed, each stated as a checkable predicate
   over the transcribed constants.  Upstream anchors:
   tui/frame_rate_limiter.rs MIN_FRAME_INTERVAL,
   terminal_hyperlinks.rs 8 KiB destination cap, url
   crate port/host limits, UAX #9 max explicit level,
   ratatui buffer coordinates (u16), token/context
   formatting in status surfaces, heartbeat lifetimes
   in typing.rs, percent-encoding and punycode label
   limits in the WHATWG/UTS #46 pipeline.

   Rule throughout: no float where upstream uses
   integers, no rounding where upstream truncates, and
   boundaries are tested at the boundary value itself
   (cap, cap-1, cap+1), never near it.

   ococ reuse (header-named, no dune dep per CONTRACT
   section 6): mini_live frame scheduling, tui_notty
   winsize, tui_util width engine.  Reused in code:
   Codex_terminal limiter/alphabet, Codex_url_whatwg
   caps, Codex_unicode_context max level,
   Codex_frame_sync markers. *)

module T = Codex_terminal
module UW = Codex_url_whatwg
module UC = Codex_unicode_context
module FS = Codex_frame_sync

(* ---- frame limiter: 8_333_334 ns, not 8 ms ---- *)

(* 1/120 s = 8_333_333.33 ns; upstream rounds up to
   8_333_334 so the limiter never exceeds 120 fps.
   The ms model in Codex_terminal rounds to 8 ms,
   which is 333_334 ns early -- a frame may paint up
   to 4% early under the ms model.  Both facts are
   pinned so the wiring chooses knowingly. *)
let min_frame_interval_ns = T.min_frame_interval_ns
let ns_per_second = 1_000_000_000
let max_fps = ns_per_second / min_frame_interval_ns
let limiter_never_exceeds_120fps =
  min_frame_interval_ns * 120 >= ns_per_second
  && (min_frame_interval_ns - 1) * 120 < ns_per_second

let ms_model_early_by_ns = min_frame_interval_ns - 8_000_000

(* Due predicate in ns, exact: due iff elapsed >=
   interval; the first frame is always due. *)
let frame_due_ns ~last_draw_ns ~now_ns =
  match last_draw_ns with
  | None -> true
  | Some last -> now_ns - last >= min_frame_interval_ns

let frame_due_boundary =
  frame_due_ns ~last_draw_ns:(Some 0)
    ~now_ns:min_frame_interval_ns
  && not
       (frame_due_ns ~last_draw_ns:(Some 0)
          ~now_ns:(min_frame_interval_ns - 1))

(* Clock going backwards (suspend/resume, NTP step):
   elapsed is negative, not due, and must not be
   treated as a huge unsigned elapsed. *)
let frame_not_due_on_clock_step_back =
  not (frame_due_ns ~last_draw_ns:(Some 1_000_000) ~now_ns:0)

(* ---- hyperlink destination cap: 8 * 1024 bytes ---- *)

let destination_cap = UW.max_hyperlink_destination_bytes

let destination_cap_boundary =
  let at_cap = String.make destination_cap 'a' in
  let over_cap = String.make (destination_cap + 1) 'a' in
  UW.sanitized_destination at_cap <> None
  && UW.sanitized_destination over_cap = None

(* The cap counts bytes before Cc stripping: a
   destination over the cap that would strip under it
   is still rejected, because sanitized_destination
   checks length first (round 10). *)
let cap_counts_pre_strip_bytes =
  let s =
    String.make destination_cap 'a' ^ "\x01\x02"
  in
  UW.sanitized_destination s = None

(* ---- port range: 0..65535, default elided ---- *)

let port_boundary =
  (match UW.parse "http://example.com:65535/" with
   | Ok url -> url.UW.port = Some 65535
   | Error _ -> false)
  && (match UW.parse "http://example.com:65536/" with
      | Error UW.Invalid_port -> true
      | _ -> false)
  && (match UW.parse "http://example.com:80/" with
      | Ok url -> url.UW.port = None
      | Error _ -> false)
  && (match UW.parse "http://example.com:0/" with
      | Ok url -> url.UW.port = Some 0
      | Error _ -> false)

(* Leading zeros in a port are decimal, not octal:
   :080 is port 80 and elides as the http default. *)
let port_leading_zeros_decimal =
  match UW.parse "http://example.com:080/" with
  | Ok url -> url.UW.port = None
  | Error _ -> false

(* ---- IPv4 part overflow ---- *)

(* Ends-in-a-number IPv4: parts are decimal/octal/hex
   with per-part range checks; 256 in the last part of
   a 4-part address fails, while the same value as a
   single-part address is a valid 32-bit number. *)
let ipv4_boundaries =
  (match UW.parse "http://256.0.0.1/" with
   | Error UW.Invalid_ipv4_address -> true
   | _ -> false)
  && (match UW.parse "http://4294967295/" with
      | Ok url -> UW.host_str url = Some "255.255.255.255"
      | Error _ -> false)
  && (match UW.parse "http://4294967296/" with
      | Error UW.Invalid_ipv4_address -> true
      | _ -> false)

(* ---- bidi level cap: 125 ---- *)

let max_bidi_level = UC.max_bidi_level

let level_cap_is_125 = max_bidi_level = 125

(* Least odd/even greater at the cap: raising past 125
   is overflow, handled by overflow counters in the
   paragraph algorithm, never by wrapping to a small
   level (which would flip direction silently). *)
let least_odd_greater_capped level =
  let raised = Codex_bidi_paragraph.least_odd_greater level in
  if raised > max_bidi_level then None else Some raised

let least_even_greater_capped level =
  let raised = Codex_bidi_paragraph.least_even_greater level in
  if raised > max_bidi_level then None else Some raised

let level_raise_at_cap =
  least_odd_greater_capped 124 = Some 125
  && least_odd_greater_capped 125 = None
  && least_even_greater_capped 124 = None
  && least_even_greater_capped 123 = Some 124

(* ---- terminal coordinates: u16 ---- *)

(* ratatui Rect/Buffer coordinates are u16; a terminal
   wider than 65535 columns saturates upstream rather
   than wrapping.  The tui-side model keeps ints and
   clamps at the boundary so paint plans never carry
   a wrapped coordinate. *)
let max_coordinate = 65535
let clamp_coordinate n = max 0 (min max_coordinate n)
let coordinate_saturates =
  clamp_coordinate 70000 = 65535
  && clamp_coordinate (-1) = 0
  && clamp_coordinate 80 = 80

(* Cell index arithmetic: width * height for the
   largest u16 rect overflows 32-bit int; on 64-bit
   OCaml int it fits, and the check records that the
   model assumes 64-bit (Linux x64 first, CONTRACT). *)
let max_cells_fits_int =
  max_coordinate * max_coordinate < max_int

(* ---- token / context formatting ---- *)

(* Status surfaces format counts with truncation, not
   rounding: 1_999 tokens is "1.9k", never "2.0k",
   because the display must not claim more context
   than was used.  Integer arithmetic only. *)
let format_count_truncated n =
  if n < 1000 then string_of_int n
  else if n < 1_000_000 then
    Printf.sprintf "%d.%dk" (n / 1000) (n mod 1000 / 100)
  else
    Printf.sprintf "%d.%dM" (n / 1_000_000)
      (n mod 1_000_000 / 100_000)

let count_formatting_truncates =
  format_count_truncated 999 = "999"
  && format_count_truncated 1000 = "1.0k"
  && format_count_truncated 1999 = "1.9k"
  && format_count_truncated 1_999_999 = "1.9M"

(* Percent of context used: integer division truncates
   toward zero; 199/200 is 99%, not 100%, until the
   window is actually full. *)
let percent_used ~used ~total =
  if total <= 0 then 0 else used * 100 / total

let percent_truncates =
  percent_used ~used:199 ~total:200 = 99
  && percent_used ~used:200 ~total:200 = 100
  && percent_used ~used:1 ~total:0 = 0

(* ---- heartbeat / typing lifetimes ---- *)

(* typing.rs lifetimes (round 10): 6 s typing, 30 s
   heartbeat, 8 s grace -- seconds, compared with >=
   so an event exactly at the lifetime has expired. *)
let typing_lifetime_s = 6
let heartbeat_lifetime_s = 30
let grace_s = 8
let expired ~age_s ~lifetime_s = age_s >= lifetime_s
let lifetime_boundary =
  expired ~age_s:6 ~lifetime_s:typing_lifetime_s
  && not (expired ~age_s:5 ~lifetime_s:typing_lifetime_s)

(* ---- sync marker search ---- *)

(* Marker search must find a Begin/End split across
   write chunks when the capture is reassembled, and
   must not match a marker that overlaps itself
   partially.  last_marker_is_end over the joined
   bytes is the predicate; chunk boundaries are not
   visible to it, which is why captures are joined
   before comparison (Codex_precomputed_compare). *)
let marker_split_across_chunks =
  let joined = FS.begin_bytes ^ "frame" ^ FS.end_bytes in
  FS.last_marker_is_end joined
  && not (FS.last_marker_is_end (FS.begin_bytes ^ "frame"))

(* ---- label / domain length limits ---- *)

(* UTS #46 / DNS: label <= 63 bytes after punycode,
   domain <= 253 bytes without the root dot.  The
   subset enforces these in domain_to_ascii; the
   boundary probes are ASCII so subset and full
   agree, making them wiring-invariant. *)
let label_length_boundary =
  let label n = String.make n 'a' ^ ".example" in
  (match UW.parse ("http://" ^ label 63 ^ "/") with
   | Ok _ -> true
   | Error _ -> false)
  && (match UW.parse ("http://" ^ label 64 ^ "/") with
      | Error UW.Idna_error -> true
      | _ -> false)

(* ---- width sums ---- *)

(* Display width is a sum of per-cluster widths; the
   sum for a full scrollback line must not be computed
   in u16.  Model: int sum, clamp only at paint. *)
let width_sum_no_u16_wrap =
  let widths = List.init 70000 (fun _ -> 1) in
  List.fold_left ( + ) 0 widths = 70000

(* ---- registry of corners ---- *)

type corner = { name : string; holds : bool; note : string }

let corners =
  [ { name = "limiter-never-exceeds-120fps";
      holds = limiter_never_exceeds_120fps;
      note = "8_333_334 ns rounds up from 1/120 s" };
    { name = "frame-due-boundary"; holds = frame_due_boundary;
      note = "due at exactly the interval, not 1 ns before" };
    { name = "clock-step-back-not-due";
      holds = frame_not_due_on_clock_step_back;
      note = "negative elapsed is not a huge unsigned" };
    { name = "destination-cap-boundary";
      holds = destination_cap_boundary;
      note = "8 KiB accepted, 8 KiB + 1 rejected" };
    { name = "cap-counts-pre-strip-bytes";
      holds = cap_counts_pre_strip_bytes;
      note = "length checked before Cc stripping" };
    { name = "port-boundary"; holds = port_boundary;
      note = "65535 ok, 65536 invalid, default elided, 0 kept" };
    { name = "port-leading-zeros-decimal";
      holds = port_leading_zeros_decimal;
      note = ":080 is decimal 80" };
    { name = "ipv4-boundaries"; holds = ipv4_boundaries;
      note = "256.x invalid; 2^32-1 ok; 2^32 invalid" };
    { name = "level-cap-125"; holds = level_cap_is_125;
      note = "UAX #9 max explicit level" };
    { name = "level-raise-at-cap"; holds = level_raise_at_cap;
      note = "overflow counters, never wrap" };
    { name = "coordinate-saturates";
      holds = coordinate_saturates;
      note = "u16 coordinates clamp, not wrap" };
    { name = "max-cells-fits-int"; holds = max_cells_fits_int;
      note = "64-bit int assumption, Linux x64 first" };
    { name = "count-formatting-truncates";
      holds = count_formatting_truncates;
      note = "1_999 is 1.9k, never 2.0k" };
    { name = "percent-truncates"; holds = percent_truncates;
      note = "199/200 is 99%" };
    { name = "lifetime-boundary"; holds = lifetime_boundary;
      note = "expired at exactly the lifetime" };
    { name = "marker-split-across-chunks";
      holds = marker_split_across_chunks;
      note = "captures joined before marker predicate" };
    { name = "label-length-boundary";
      holds = label_length_boundary;
      note = "63-byte label ok, 64 rejected" };
    { name = "width-sum-no-u16-wrap";
      holds = width_sum_no_u16_wrap;
      note = "width sums in int, clamp at paint" } ]

let all_corners_hold = List.for_all (fun c -> c.holds) corners
