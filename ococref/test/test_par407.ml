(* par407: dialogs/palette/connect/model rescan vs opencode
   v2.6.6 (core plugin/provider/opencode.ts normalizeServer and
   the device verification URL, both `new URL(...)` WHATWG
   parsing, read as text only; par403 and earlier lines not
   repeated).

   Gaps fixed, all in Connect.normalize_server /
   console_verification_url:
   - port: WHATWG accumulates digits, so leading zeros of any
     length are fine and only the value is capped at 65535.
     The replica rejected a port spelled with more than five
     digits, "000443" included.
   - host percent-decoding and forbidden domain code points:
     the host is percent-decoded before the check, so
     "%65xample.com" is example.com and a decoded "%", space,
     "/" or ":" (or a bare "%" that decodes to itself) fails.
     The replica kept the spelling and accepted "%" hosts.
   - IPv4 hosts: an ends-in-a-number host is an IPv4 address,
     shorthand/octal/hex pieces serialize dotted-decimal
     (127.1, 0177.0.0.1, 0x7f.1, 2130706433, a trailing dot
     drops), and a malformed one fails (256.1, 1.2.3.4.5, 09).
     The replica kept every spelling as a domain.
   - IPv6 hosts: a bracketed host must parse as IPv6 (an
     embedded dotted quad included) and serializes with the
     first longest zero run longer than one piece compressed.
     The replica accepted "[hello]" and kept "[0:0:0:0:0:0:0:1]"
     uncompressed.
   - verification query/fragment encode sets: the special-query
     set encodes the single quote and leaves the backtick, the
     fragment set the other way round. The replica used the
     fragment set for both. *)

open Ocaml_opencode_lib

let check name cond = if not cond then failwith ("par407: " ^ name)

let () =
  let norm input =
    match Connect.normalize_server input with
    | Ok value -> value
    | Error message -> "ERROR: " ^ message
  in
  let invalid = "ERROR: Invalid OpenCode server URL: Invalid URL" in
  (* port leading zeros *)
  check "port 000443 is the https default"
    (norm "https://example.com:000443/console"
     = "https://example.com/console");
  check "port many leading zeros, non-default kept"
    (norm "http://example.com:0000008080" = "http://example.com:8080");
  check "port 00065536 still too large"
    (norm "https://example.com:00065536" = invalid);
  check "port 65535 kept"
    (norm "https://example.com:65535" = "https://example.com:65535");
  (* host percent-decoding / forbidden domain code points *)
  check "host percent-decoded"
    (norm "https://%65xample.com/console" = "https://example.com/console");
  check "host percent-decoded uppercase folds"
    (norm "https://%45XAMPLE.com" = "https://example.com");
  check "host decoded dot splits labels"
    (norm "https://example%2ecom" = "https://example.com");
  check "host bare percent fails" (norm "https://%/console" = invalid);
  check "host percent not hex fails"
    (norm "https://%zz.com/console" = invalid);
  check "host decoded percent fails"
    (norm "https://exam%25ple.com" = invalid);
  check "host decoded space fails"
    (norm "https://exam%20ple.com" = invalid);
  check "host decoded slash fails"
    (norm "https://exam%2fple.com" = invalid);
  check "host decoded colon fails"
    (norm "https://exam%3aple.com" = invalid);
  check "host underscore stands"
    (norm "https://exam_ple.com" = "https://exam_ple.com");
  check "domain trailing dot stands"
    (norm "https://example.com./console"
     = "https://example.com./console");
  (* IPv4 hosts *)
  check "ipv4 shorthand" (norm "http://127.1/console" = "http://127.0.0.1/console");
  check "ipv4 octal" (norm "http://0177.0.0.1" = "http://127.0.0.1");
  check "ipv4 hex piece" (norm "http://0x7f.1" = "http://127.0.0.1");
  check "ipv4 single number" (norm "http://2130706433" = "http://127.0.0.1");
  check "ipv4 hex single number" (norm "http://0x7f000001" = "http://127.0.0.1");
  check "ipv4 trailing dot drops" (norm "http://127.1." = "http://127.0.0.1");
  check "ipv4 percent-decoded dots"
    (norm "http://127%2e1" = "http://127.0.0.1");
  check "ipv4 piece too large fails" (norm "http://256.1" = invalid);
  check "ipv4 five pieces fails" (norm "http://1.2.3.4.5" = invalid);
  check "ipv4 bad octal fails" (norm "http://09" = invalid);
  check "ipv4 empty piece fails" (norm "http://1..2" = invalid);
  check "hex-looking domain stands"
    (norm "https://0xzz.example.com" = "https://0xzz.example.com");
  (* IPv6 hosts *)
  check "ipv6 loopback compressed"
    (norm "http://[0:0:0:0:0:0:0:1]:8080/console"
     = "http://[::1]:8080/console");
  check "ipv6 all zero" (norm "http://[::]" = "http://[::]");
  check "ipv6 longest run wins, first on a tie"
    (norm "http://[0:f:0:0:f:f:0:0]" = "http://[0:f::f:f:0:0]");
  check "ipv6 single zero piece not compressed"
    (norm "http://[1:0:2:3:4:5:6:7]" = "http://[1:0:2:3:4:5:6:7]");
  check "ipv6 embedded ipv4 serializes hex"
    (norm "http://[::ffff:127.0.0.1]" = "http://[::ffff:7f00:1]");
  check "ipv6 uppercase folds, leading zeros drop"
    (norm "http://[2001:0DB8:0000:0000:0000:ff00:0042:8329]"
     = "http://[2001:db8::ff00:42:8329]");
  check "ipv6 garbage fails" (norm "http://[hello]" = invalid);
  check "ipv6 double compression fails"
    (norm "http://[1::2::3]" = invalid);
  check "ipv6 too few pieces fails" (norm "http://[1:2:3]" = invalid);
  check "ipv6 too many pieces fails"
    (norm "http://[1:2:3:4:5:6:7:8:9]" = invalid);
  check "ipv6 embedded ipv4 leading zero fails"
    (norm "http://[::ffff:127.0.0.01]" = invalid);
  check "ipv6 zone id fails" (norm "http://[::1%25eth0]" = invalid);
  (* verification query/fragment encode sets *)
  let verify server reference =
    match Connect.console_verification_url ~server reference with
    | Ok value -> value
    | Error message -> "ERROR: " ^ message
  in
  check "query single quote encodes, backtick stands"
    (verify "https://opencode.ai/console" "device?code=a'b`c"
     = "https://opencode.ai/console/device?code=a%27b`c");
  check "fragment backtick encodes, single quote stands"
    (verify "https://opencode.ai/console" "device#a'b`c"
     = "https://opencode.ai/console/device#a'b%60c");
  check "verification ipv4 shorthand host"
    (verify "https://opencode.ai/console" "http://127.1/device"
     = "http://127.0.0.1/device");
  print_endline "par407 ok"
