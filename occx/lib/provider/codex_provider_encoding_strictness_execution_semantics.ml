(* Completeness deepening round 65 (2026-12-26):
   encoding utilities execution本体, semantic 1:1 at
   52baeae.  Upstream shapes: base64 crate URL_SAFE_NO_PAD
   (login token_data JWT payload, oauth pkce), url crate
   form_urlencoded serializer/parser and Url::parse
   normalization (oauth diagnostics sanitize/redact),
   chrono RFC 3339 (auth last_refresh, models fetched_at),
   uuid crate parse_str/new_v5/now_v7, http crate StatusCode
   Display, and Rust str::trim/replace/from_utf8_lossy.
   Earlier rounds transcribed Codex_encoding_utilities
   shaping; this module executes the strictness surface with
   negative probes.  Deviations fixed this round: base64url
   decode tolerated '=' padding and non-zero trailing bits;
   percent_decode accepted int_of_string underscores
   ("%1_" decoded to 0x01); decode_query returned raw bytes
   instead of form_urlencoded's lossy UTF-8; replace_all
   with an empty needle inserted between bytes, splitting
   multibyte chars; trim only removed ASCII whitespace
   instead of Unicode White_Space; uuid_parse_bytes stripped
   hyphens anywhere and rejected braced/urn forms;
   utf8_take_chars raised on a negative count;
   rfc3339_of_epoch printed unsigned years outside
   0..=9999; sanitize_url_for_logging rejected tab/newline
   and surrounding space the url crate strips, kept
   non-numeric/over-range/leading-zero/empty ports, accepted
   an empty special-scheme host, and did not resolve
   dot-segments (including %2e spellings), backslash
   separators, special-scheme slash runs, file: paths,
   WHATWG IPv4 hosts, percent-decoded domains, or path
   percent-encoding.  Registered residuals: IDNA/punycode
   and IPv6 canonical compression in sanitize, chrono
   offset-without-colon leniency.
   Overlap registered only: shaping from
   Codex_encoding_utilities; nothing replaced.  DEMO
   web_search/default tool supply and the permissions
   bridge are untouched.  ococ overlap unchanged. *)

module U = Codex_encoding_utilities

let registry =
  [
    "base64url encode empty and short";
    "base64url encode rfc4648 vectors";
    "base64url encode url alphabet";
    "base64url encode binary range";
    "base64url decode canonical";
    "base64url decode roundtrip lengths";
    "base64url decode padding rejected";
    "base64url decode excess padding rejected";
    "base64url decode standard alphabet rejected";
    "base64url decode whitespace rejected";
    "base64url decode length mod4 one rejected";
    "base64url decode trailing bits two rejected";
    "base64url decode trailing bits three rejected";
    "base64url decode invalid byte rejected";
    "sha256 empty and abc length";
    "sha256 padding boundary 55 56";
    "sha256 block boundary 63 64 65";
    "sha256 two block boundary 119 120";
    "sha256 long input";
    "sha1 empty and one";
    "sha1 padding boundary 55 56";
    "sha1 block boundary 64";
    "sha1 long input";
    "percent encode unreserved kept";
    "percent encode space plus";
    "percent encode reserved";
    "percent encode tilde and bang";
    "percent encode utf8 bytes";
    "percent encode control and del";
    "percent decode hex both cases";
    "percent decode plus and encoded plus";
    "percent decode invalid hex literal";
    "percent decode truncated literal";
    "percent decode underscore literal";
    "percent decode nul byte";
    "percent decode raw bytes preserved";
    "encode query pairs";
    "decode query basic";
    "decode query missing value and key";
    "decode query empty pieces skipped";
    "decode query first equals splits";
    "decode query plus spaces";
    "decode query lossy utf8";
    "decode query semicolon not separator";
    "rfc3339 epoch zero and known";
    "rfc3339 leap day valid";
    "rfc3339 nonleap feb29 rejected";
    "rfc3339 century leap rules";
    "rfc3339 field ranges rejected";
    "rfc3339 fraction exact";
    "rfc3339 fraction needs digits";
    "rfc3339 offset shifts";
    "rfc3339 offset range rejected";
    "rfc3339 lowercase t z";
    "rfc3339 trailing junk rejected";
    "rfc3339 missing offset rejected";
    "rfc3339 format epoch and negative";
    "rfc3339 format fractional floor";
    "rfc3339 format year bounds";
    "rfc3339 format signed years";
    "civil days epoch roundtrip";
    "civil days negative roundtrip";
    "trim ascii whitespace";
    "trim unicode whitespace";
    "trim zero width kept";
    "trim interior kept";
    "starts ends contains";
    "contains empty needle";
    "trim end matches";
    "replace all basic overlapping";
    "replace all empty needle ascii";
    "replace all empty needle multibyte";
    "replace all absent and empty text";
    "http status reasons known";
    "http status display unknown";
    "utf8 lossy valid preserved";
    "utf8 lossy invalid byte";
    "utf8 lossy truncated sequences";
    "utf8 lossy surrogate bytes";
    "utf8 lossy overlong";
    "utf8 lossy past max scalar";
    "utf8 is valid checks";
    "utf8 take chars multibyte";
    "utf8 take chars zero negative";
    "utf8 char count";
    "uuid v5 oid vector";
    "uuid parse hyphenated simple";
    "uuid parse braced urn";
    "uuid parse uppercase hex";
    "uuid parse misplaced hyphen rejected";
    "uuid parse underscore rejected";
    "uuid parse wrong length rejected";
    "uuid parse nonhex rejected";
    "uuid v7 shape";
    "random bytes length";
    "sanitize upstream oauth case";
    "sanitize userinfo last at";
    "sanitize default ports dropped";
    "sanitize leading zero port";
    "sanitize empty port dropped";
    "sanitize bad port invalid";
    "sanitize host lowercased";
    "sanitize percent host decoded";
    "sanitize dot segments";
    "sanitize percent dot segments";
    "sanitize special slash runs";
    "sanitize backslash separators";
    "sanitize tab newline stripped";
    "sanitize surrounding space trimmed";
    "sanitize path space encoded";
    "sanitize path utf8 encoded";
    "sanitize ipv4 short forms";
    "sanitize ipv4 hex octal";
    "sanitize ipv4 invalid";
    "sanitize file paths";
    "sanitize file localhost";
    "sanitize empty path slash";
    "sanitize query redaction case";
    "sanitize empty query dropped";
    "sanitize fragment dropped";
    "sanitize invalid inputs";
    "sanitize opaque scheme";
    "sanitize ipv6 authority";
    "redact secrets plain";
    "redact secrets form encoded";
    "redact secrets json escaped";
    "redact secrets empty ignored";
    "redact secrets overlapping order";
    "redact secrets newline forms";
    "redact secrets unicode";
    "redact secrets replacement literal";
  ]

let registry_count = List.length registry

let hex s =
  let buf = Buffer.create (2 * String.length s) in
  String.iter
    (fun c -> Buffer.add_string buf (Printf.sprintf "%02x" (Char.code c)))
    s;
  Buffer.contents buf

let is_error = function Error _ -> true | Ok _ -> false

let invalid_url = "<invalid-url>"

let production_agrees () =
  registry_count = 131
  (* base64url *)
  && U.base64url_encode "" = ""
  && U.base64url_encode "f" = "Zg"
  && U.base64url_encode "fo" = "Zm8"
  && U.base64url_encode "foo" = "Zm9v"
  && U.base64url_encode "foob" = "Zm9vYg"
  && U.base64url_encode "fooba" = "Zm9vYmE"
  && U.base64url_encode "foobar" = "Zm9vYmFy"
  && U.base64url_encode "\xfb\xff\xfe" = "-__-"
  && U.base64url_encode
       (String.init 32 Char.chr)
     = "AAECAwQFBgcICQoLDA0ODxAREhMUFRYXGBkaGxwdHh8"
  && U.base64url_decode "Zm9vYmFy" = Ok "foobar"
  && U.base64url_decode "" = Ok ""
  && List.for_all
       (fun n ->
         let data = String.init n (fun i -> Char.chr ((i * 37 + 11) land 255)) in
         U.base64url_decode (U.base64url_encode data) = Ok data)
       [ 0; 1; 2; 3; 4; 5; 31; 32; 33; 100 ]
  && is_error (U.base64url_decode "Zg==")
  && is_error (U.base64url_decode "Zm8=")
  && is_error (U.base64url_decode "Zm9vYg==")
  && is_error (U.base64url_decode "====")
  && is_error (U.base64url_decode "+/+")
  && is_error (U.base64url_decode "Zm9v Yg")
  && is_error (U.base64url_decode "Zm9v\nYg")
  && is_error (U.base64url_decode "Z")
  && is_error (U.base64url_decode "Zm9vY")
  (* InvalidLastSymbol: unused trailing bits must be zero *)
  && is_error (U.base64url_decode "Zh")
  && U.base64url_decode "Zg" = Ok "f"
  && is_error (U.base64url_decode "Zm9")
  && U.base64url_decode "Zm8" = Ok "fo"
  && is_error (U.base64url_decode "Zm$v")
  (* SHA-256 / SHA-1 padding and block boundaries *)
  && hex (U.sha256 "")
     = "e3b0c44298fc1c149afbf4c8996fb92427ae41e4649b934ca495991b7852b855"
  && hex (U.sha256 (String.make 55 'a'))
     = "9f4390f8d30c2dd92ec9f095b65e2b9ae9b0a925a5258e241c9f1e910f734318"
  && hex (U.sha256 (String.make 56 'a'))
     = "b35439a4ac6f0948b6d6f9e3c6af0f5f590ce20f1bde7090ef7970686ec6738a"
  && hex (U.sha256 (String.make 63 'a'))
     = "7d3e74a05d7db15bce4ad9ec0658ea98e3f06eeecf16b4c6fff2da457ddc2f34"
  && hex (U.sha256 (String.make 64 'a'))
     = "ffe054fe7ae0cb6dc65c3af9b61d5209f439851db43d0ba5997337df154668eb"
  && hex (U.sha256 (String.make 65 'a'))
     = "635361c48bb9eab14198e76ea8ab7f1a41685d6ad62aa9146d301d4f17eb0ae0"
  && hex (U.sha256 (String.make 119 'a'))
     = "31eba51c313a5c08226adf18d4a359cfdfd8d2e816b13f4af952f7ea6584dcfb"
  && hex (U.sha256 (String.make 120 'a'))
     = "2f3d335432c70b580af0e8e1b3674a7c020d683aa5f73aaaedfdc55af904c21c"
  && hex (U.sha256 (String.make 1000 'a'))
     = "41edece42d63e8d9bf515a9ba6932e1c20cbc9f5a5d134645adb5db1b9737ea3"
  && hex (U.sha1 "") = "da39a3ee5e6b4b0d3255bfef95601890afd80709"
  && hex (U.sha1 "a") = "86f7e437faa5a7fce15d1ddcb9eaeaea377667b8"
  && hex (U.sha1 (String.make 55 'a'))
     = "c1c8bbdc22796e28c0e15163d20899b65621d65a"
  && hex (U.sha1 (String.make 56 'a'))
     = "c2db330f6083854c99d4b5bfb6e8f29f201be699"
  && hex (U.sha1 (String.make 64 'a'))
     = "0098ba824b5c16427bd7a1122a5a442a25ec644d"
  && hex (U.sha1 (String.make 1000 'a'))
     = "291e9a6c66994949b57ba5e650361e98fc36b1ba"
  (* form percent-encoding *)
  && U.percent_encode "Az09*-._" = "Az09*-._"
  && U.percent_encode "a b" = "a+b"
  && U.percent_encode "/?&=+%" = "%2F%3F%26%3D%2B%25"
  && U.percent_encode "~!'()" = "%7E%21%27%28%29"
  && U.percent_encode "caf\xc3\xa9" = "caf%C3%A9"
  && U.percent_encode "\x00\x1f\x7f" = "%00%1F%7F"
  && U.percent_decode "%2f%2F%41" = "//A"
  && U.percent_decode "a+b%2Bc" = "a b+c"
  && U.percent_decode "%zz%2G" = "%zz%2G"
  && U.percent_decode "100%" = "100%"
  && U.percent_decode "%4" = "%4"
  && U.percent_decode "%1_" = "%1_"
  && U.percent_decode "%_1" = "%_1"
  && U.percent_decode "a%00b" = "a\x00b"
  && U.percent_decode "%ff" = "\xff"
  && U.encode_query [ ("a b", "c&d"); ("x", "") ] = "a+b=c%26d&x="
  && U.decode_query "a=1&b=2" = [ ("a", "1"); ("b", "2") ]
  && U.decode_query "a&=v&b=" = [ ("a", ""); ("", "v"); ("b", "") ]
  && U.decode_query "a=1&&b=2" = [ ("a", "1"); ("b", "2") ]
  && U.decode_query "" = []
  && U.decode_query "&&" = []
  && U.decode_query "a=b=c" = [ ("a", "b=c") ]
  && U.decode_query "a+b=c+d" = [ ("a b", "c d") ]
  && U.decode_query "%ff=%c3%a9" = [ ("\xef\xbf\xbd", "\xc3\xa9") ]
  && U.decode_query "a=1;b=2" = [ ("a", "1;b=2") ]
  (* RFC 3339 *)
  && U.epoch_of_rfc3339 "1970-01-01T00:00:00Z" = Some 0.0
  && U.epoch_of_rfc3339 "2026-12-26T03:54:09Z" = Some 1798257249.0
  && U.epoch_of_rfc3339 "2000-02-29T12:00:00Z" = Some 951825600.0
  && U.epoch_of_rfc3339 "1900-02-29T00:00:00Z" = None
  && U.epoch_of_rfc3339 "2023-02-29T00:00:00Z" = None
  && U.epoch_of_rfc3339 "1900-03-01T00:00:00Z" = Some (-2203891200.0)
  && U.epoch_of_rfc3339 "2026-13-01T00:00:00Z" = None
  && U.epoch_of_rfc3339 "2026-00-10T00:00:00Z" = None
  && U.epoch_of_rfc3339 "2026-01-00T00:00:00Z" = None
  && U.epoch_of_rfc3339 "2026-04-31T00:00:00Z" = None
  && U.epoch_of_rfc3339 "2026-01-01T24:00:00Z" = None
  && U.epoch_of_rfc3339 "2026-01-01T00:60:00Z" = None
  && U.epoch_of_rfc3339 "2026-01-01T00:00:61Z" = None
  && U.epoch_of_rfc3339 "1970-01-01T00:00:00.5Z" = Some 0.5
  && U.epoch_of_rfc3339 "1970-01-01T00:00:00.25Z" = Some 0.25
  && U.epoch_of_rfc3339 "1970-01-01T00:00:00.Z" = None
  && U.epoch_of_rfc3339 "1970-01-01T05:30:00+05:30" = Some 0.0
  && U.epoch_of_rfc3339 "1969-12-31T19:00:00-05:00" = Some 0.0
  && U.epoch_of_rfc3339 "1970-01-01T00:00:00+24:00" = None
  && U.epoch_of_rfc3339 "1970-01-01T00:00:00+00:60" = None
  && U.epoch_of_rfc3339 "1970-01-01t00:00:00z" = Some 0.0
  && U.epoch_of_rfc3339 "1970-01-01T00:00:00Zjunk" = None
  && U.epoch_of_rfc3339 "1970-01-01T00:00:00" = None
  && U.epoch_of_rfc3339 "1970/01/01T00:00:00Z" = None
  && U.rfc3339_of_epoch 0.0 = "1970-01-01T00:00:00Z"
  && U.rfc3339_of_epoch (-1.0) = "1969-12-31T23:59:59Z"
  && U.rfc3339_of_epoch 1798257249.0 = "2026-12-26T03:54:09Z"
  && U.rfc3339_of_epoch (-0.5) = "1969-12-31T23:59:59.500Z"
  && U.rfc3339_of_epoch 253402300799.0 = "9999-12-31T23:59:59Z"
  && U.rfc3339_of_epoch 253402300800.0 = "+10000-01-01T00:00:00Z"
  && U.rfc3339_of_epoch (-62167219200.0) = "0000-01-01T00:00:00Z"
  && U.rfc3339_of_epoch (-62167219200.0 -. 86400.0)
     = "-0001-12-31T00:00:00Z"
  && U.days_from_civil 1970 1 1 = 0
  && U.civil_from_days 0 = (1970, 1, 1)
  && List.for_all
       (fun (y, m, d) ->
         U.civil_from_days (U.days_from_civil y m d) = (y, m, d))
       [ (2000, 2, 29); (1900, 3, 1); (1, 1, 1); (0, 2, 29);
         (-400, 2, 29); (9999, 12, 31) ]
  (* Rust str helpers *)
  && U.trim " \t\n\r\x0b\x0cx \t" = "x"
  && U.trim "\xc2\xa0x\xc2\xa0" = "x"
  && U.trim "\xe3\x80\x80x\xe2\x80\x83" = "x"
  && U.trim "\xc2\x85x" = "x"
  && U.trim "\xe2\x80\x8bx\xe2\x80\x8b" = "\xe2\x80\x8bx\xe2\x80\x8b"
  && U.trim " a b " = "a b"
  && U.trim "" = ""
  && U.starts_with ~prefix:"ab" "abc"
  && not (U.starts_with ~prefix:"abcd" "abc")
  && U.ends_with ~suffix:"bc" "abc"
  && U.contains_substring "abcabc" "cab"
  && U.contains_substring "abc" ""
  && not (U.contains_substring "" "a")
  && U.trim_end_matches '/' "a/b///" = "a/b"
  && U.trim_end_matches '/' "///" = ""
  && U.replace_all "aaaa" "aa" "b" = "bb"
  && U.replace_all "aaa" "aa" "b" = "ba"
  && U.replace_all "abc" "" "-" = "-a-b-c-"
  && U.replace_all "a\xc3\xa9b" "" "-" = "-a-\xc3\xa9-b-"
  && U.replace_all "abc" "x" "y" = "abc"
  && U.replace_all "" "x" "y" = ""
  && U.replace_all "" "" "-" = "-"
  (* http StatusCode Display *)
  && U.http_status_display 100 = "100 Continue"
  && U.http_status_display 103 = "103 Early Hints"
  && U.http_status_display 226 = "226 IM Used"
  && U.http_status_display 308 = "308 Permanent Redirect"
  && U.http_status_display 418 = "418 I'm a teapot"
  && U.http_status_display 425 = "425 Too Early"
  && U.http_status_display 431 = "431 Request Header Fields Too Large"
  && U.http_status_display 451 = "451 Unavailable For Legal Reasons"
  && U.http_status_display 511 = "511 Network Authentication Required"
  && U.http_status_display 306 = "306 <unknown status code>"
  && U.http_status_display 419 = "419 <unknown status code>"
  && U.http_status_display 599 = "599 <unknown status code>"
  (* UTF-8 lossy / chars *)
  && U.utf8_lossy "caf\xc3\xa9 \xf0\x9f\xa6\xa1" = "caf\xc3\xa9 \xf0\x9f\xa6\xa1"
  && U.utf8_lossy "\xff" = "\xef\xbf\xbd"
  && U.utf8_lossy "\xc3(" = "\xef\xbf\xbd("
  && U.utf8_lossy "\xe2\x82" = "\xef\xbf\xbd"
  && U.utf8_lossy "\xf0\x9f\xa6" = "\xef\xbf\xbd"
  && U.utf8_lossy "\xed\xa0\x80"
     = "\xef\xbf\xbd\xef\xbf\xbd\xef\xbf\xbd"
  && U.utf8_lossy "\xc0\xaf" = "\xef\xbf\xbd\xef\xbf\xbd"
  && U.utf8_lossy "\xe0\x80\x80"
     = "\xef\xbf\xbd\xef\xbf\xbd\xef\xbf\xbd"
  && U.utf8_lossy "\xf4\x90\x80\x80"
     = "\xef\xbf\xbd\xef\xbf\xbd\xef\xbf\xbd\xef\xbf\xbd"
  && U.utf8_is_valid "caf\xc3\xa9"
  && not (U.utf8_is_valid "\xc3")
  && not (U.utf8_is_valid "\xed\xa0\x80")
  && U.utf8_take_chars 2 "a\xc3\xa9b" = "a\xc3\xa9"
  && U.utf8_take_chars 10 "ab" = "ab"
  && U.utf8_take_chars 0 "ab" = ""
  && U.utf8_take_chars (-3) "ab" = ""
  && U.utf8_char_count "a\xc3\xa9\xf0\x9f\xa6\xa1" = 3
  && U.utf8_char_count "" = 0
  (* UUID *)
  && U.uuid_v5 ~namespace:U.uuid_namespace_oid "python.org"
     = "cd5d0bff-2444-5d26-ab53-4f7db1cb733d"
  && (match
        U.uuid_parse_bytes "cd5d0bff-2444-5d26-ab53-4f7db1cb733d"
      with
      | Some bytes ->
          U.uuid_of_bytes bytes
          = "cd5d0bff-2444-5d26-ab53-4f7db1cb733d"
      | None -> false)
  && U.uuid_parse_bytes "cd5d0bff24445d26ab537f7db1cb733d"
     = U.uuid_parse_bytes "cd5d0bff-2444-5d26-ab53-7f7db1cb733d"
  && U.uuid_parse_bytes "{cd5d0bff-2444-5d26-ab53-7f7db1cb733d}"
     = U.uuid_parse_bytes "cd5d0bff-2444-5d26-ab53-7f7db1cb733d"
  && U.uuid_parse_bytes "urn:uuid:cd5d0bff-2444-5d26-ab53-7f7db1cb733d"
     = U.uuid_parse_bytes "cd5d0bff-2444-5d26-ab53-7f7db1cb733d"
  && U.uuid_parse_bytes "CD5D0BFF-2444-5D26-AB53-7F7DB1CB733D"
     = U.uuid_parse_bytes "cd5d0bff-2444-5d26-ab53-7f7db1cb733d"
  && U.uuid_parse_bytes "cd5d0bf-f244-45d2-6ab5-37f7db1cb733d" = None
  && U.uuid_parse_bytes "cd5d0bff_2444_5d26_ab53_7f7db1cb733d" = None
  && U.uuid_parse_bytes "cd5d0bff-2444-5d26-ab53-7f7db1cb733" = None
  && U.uuid_parse_bytes "cd5d0bff-2444-5d26-ab53-7f7db1cb733dd" = None
  && U.uuid_parse_bytes "zd5d0bff-2444-5d26-ab53-7f7db1cb733d" = None
  && U.uuid_parse_bytes "cd5d0bff24445d26ab537f7db1cb73_3" = None
  && (let v7 = U.uuid_v7 () in
      String.length v7 = 36 && v7.[14] = '7'
      && String.contains "89ab" v7.[19]
      && (match U.uuid_parse_bytes v7 with
          | Some bytes -> String.length bytes = 16
          | None -> false))
  && String.length (U.random_bytes 32) = 32
  && U.random_bytes 0 = ""
  (* sanitize_url_for_logging (url crate) *)
  && U.sanitize_url_for_logging
       "https://user:pass@example.com/oauth/token?code=abc&redirect_uri=http%3A%2F%2Flocalhost%2Fcallback#secret"
     = "https://example.com/oauth/token?code=%3Credacted%3E&redirect_uri=http%3A%2F%2Flocalhost%2Fcallback"
  && U.sanitize_url_for_logging "https://a@b@example.com/"
     = "https://example.com/"
  && U.sanitize_url_for_logging "http://example.com:80/"
     = "http://example.com/"
  && U.sanitize_url_for_logging "https://example.com:443/a"
     = "https://example.com/a"
  && U.sanitize_url_for_logging "https://example.com:8443/a"
     = "https://example.com:8443/a"
  && U.sanitize_url_for_logging "http://example.com:080/"
     = "http://example.com/"
  && U.sanitize_url_for_logging "https://example.com:0443/a"
     = "https://example.com/a"
  && U.sanitize_url_for_logging "https://example.com:/a"
     = "https://example.com/a"
  && U.sanitize_url_for_logging "https://example.com:99999/"
     = invalid_url
  && U.sanitize_url_for_logging "https://example.com:abc/"
     = invalid_url
  && U.sanitize_url_for_logging "https://EXAMPLE.COM/Path"
     = "https://example.com/Path"
  && U.sanitize_url_for_logging "https://exam%70le.com/"
     = "https://example.com/"
  && U.sanitize_url_for_logging "https://example.com/a/../b"
     = "https://example.com/b"
  && U.sanitize_url_for_logging "https://example.com/a/./b"
     = "https://example.com/a/b"
  && U.sanitize_url_for_logging "https://example.com/a/b/.."
     = "https://example.com/a/"
  && U.sanitize_url_for_logging "https://example.com/%2e%2e/b"
     = "https://example.com/b"
  && U.sanitize_url_for_logging "https://example.com/a/%2E/b"
     = "https://example.com/a/b"
  && U.sanitize_url_for_logging "https:example.com/path"
     = "https://example.com/path"
  && U.sanitize_url_for_logging "https:///path"
     = "https://path/"
  && U.sanitize_url_for_logging "https:\\\\example.com\\a\\b"
     = "https://example.com/a/b"
  && U.sanitize_url_for_logging "https://exa\tmple.com/"
     = "https://example.com/"
  && U.sanitize_url_for_logging "  https://example.com/a  "
     = "https://example.com/a"
  && U.sanitize_url_for_logging "https://example.com/a b"
     = "https://example.com/a%20b"
  && U.sanitize_url_for_logging "https://example.com/caf\xc3\xa9"
     = "https://example.com/caf%C3%A9"
  && U.sanitize_url_for_logging "https://127.1/"
     = "https://127.0.0.1/"
  && U.sanitize_url_for_logging "https://1.2.3/"
     = "https://1.2.0.3/"
  && U.sanitize_url_for_logging "https://0x7f000001/"
     = "https://127.0.0.1/"
  && U.sanitize_url_for_logging "https://0300.0250.0.1/"
     = "https://192.168.0.1/"
  && U.sanitize_url_for_logging "https://256.0.0.1/" = invalid_url
  && U.sanitize_url_for_logging "https://1.2.3.4.5/" = invalid_url
  && U.sanitize_url_for_logging "file:///etc/passwd"
     = "file:///etc/passwd"
  && U.sanitize_url_for_logging "file:/etc/passwd"
     = "file:///etc/passwd"
  && U.sanitize_url_for_logging "file://localhost/etc"
     = "file:///etc"
  && U.sanitize_url_for_logging "https://example.com"
     = "https://example.com/"
  && U.sanitize_url_for_logging "https://example.com?TOKEN=x&env=prod"
     = "https://example.com/?TOKEN=%3Credacted%3E&env=prod"
  && U.sanitize_url_for_logging "https://example.com/?"
     = "https://example.com/"
  && U.sanitize_url_for_logging "https://example.com/a#frag"
     = "https://example.com/a"
  && U.sanitize_url_for_logging "not a URL" = invalid_url
  && U.sanitize_url_for_logging "://example.com" = invalid_url
  && U.sanitize_url_for_logging "1http://example.com" = invalid_url
  && U.sanitize_url_for_logging "https://exa mple.com/" = invalid_url
  && U.sanitize_url_for_logging "https://:443/" = invalid_url
  && U.sanitize_url_for_logging "mailto:user@example.com?subject=hi"
     = "mailto:user@example.com?subject=hi"
  && U.sanitize_url_for_logging "custom://host" = "custom://host/"
  && U.sanitize_url_for_logging "https://[::1]:8443/a"
     = "https://[::1]:8443/a"
  (* redact_request_secrets *)
  && U.redact_request_secrets "token is abc123 ok" [ "abc123" ]
     = "token is [REDACTED] ok"
  && U.redact_request_secrets "q=a+b%26c" [ "a b&c" ]
     = "q=[REDACTED]"
  && U.redact_request_secrets "json a\\\"b end" [ "a\"b" ]
     = "json [REDACTED] end"
  && U.redact_request_secrets "unchanged" [ "" ] = "unchanged"
  && U.redact_request_secrets "ab" [ "ab"; "a" ] = "[REDACTED]"
  && U.redact_request_secrets "ab" [ "a"; "ab" ] = "[REDACTED]b"
  && U.redact_request_secrets "form a%0Ab json a\\nb" [ "a\nb" ]
     = "form [REDACTED] json [REDACTED]"
  && U.redact_request_secrets "caf\xc3\xa9 secret" [ "\xc3\xa9" ]
     = "caf[REDACTED] secret"
  && U.redact_request_secrets "already [REDACTED]" [ "[REDACTED]" ]
     = "already [REDACTED]"
