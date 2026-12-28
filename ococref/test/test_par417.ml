(* par417: sidebar/diff/mini/form rescan vs opencode v2.6.6
   (read as text only: tui util/form.ts formValidateValue uri
   arm + util/diff.ts + diff-viewer file-tree/image/menu,
   routes/session/sidebar.tsx + feature-plugins/sidebar/*,
   mini/form.shared.ts + footer.form.tsx, cli-rs ui/form.rs
   validate + api-types js.rs parse_url / parity A10).

   Gap fixed: the form uri check (shared by the session form,
   connect/auth and mini) accepted hosts both WHATWG parsers
   reject. A domain ending in a number is parsed as IPv4, so
   999.1.1.1, example.123, 1.2.65536, 4294967296,
   0x100000000, 1..2.3 and a percent-encoded 999 reject; a
   bracketed host must be an IPv6 literal ([foo], [1::2::3],
   [::ffff:999.1.1.1] reject); a port is its numeric value, so
   :00000000000000000080 is port 80 and stays; file:// takes
   the same host (empty allowed) but no port; a non-special
   scheme with // takes an opaque host, so a forbidden code
   point or a bad bracket/port rejects while an empty host
   (zed://@, per A10) stays. Sidebar width/drag (fixed 42 in
   the TS client, cli-rs handle already ported in par397),
   diff tree/image/menu and mini form state rescanned without
   a further change; mini submitting still needs the async
   reply plumbing and stays a known leftover. *)

open Ocaml_opencode_lib

let check name cond = if not cond then failwith ("par417: " ^ name)

let () =
  let ok value = Auth_login.form_url_error value = None in
  let bad value = Auth_login.form_url_error value = Some "Expected a URL" in
  (* --- IPv4-shaped domains (util/form.ts new URL) --- *)
  check "ipv4" (ok "https://127.0.0.1/a");
  check "ipv4 hex" (ok "https://0x7f.1/a");
  check "ipv4 octal" (ok "https://0177.0.0.1/a");
  check "ipv4 trailing dot" (ok "https://127.0.0.1./a");
  check "ipv4 max" (ok "https://4294967295/a");
  check "ipv4 two parts" (ok "https://127.65535/a");
  check "domain not number" (ok "https://example.com/a");
  check "domain hex-ish" (ok "https://0xg.example/a");
  check "ipv4 part too large" (bad "https://999.1.1.1/a");
  check "ipv4 last too large" (bad "https://1.2.3.256/a");
  check "domain ends in number" (bad "https://example.123/a");
  check "ipv4 three parts overflow" (bad "https://1.2.65536/a");
  check "ipv4 single overflow" (bad "https://4294967296/a");
  check "ipv4 hex overflow" (bad "https://0x100000000/a");
  check "ipv4 empty part" (bad "https://1..2.3/a");
  check "ipv4 five parts" (bad "https://1.2.3.4.5/a");
  check "ipv4 bad octal" (bad "https://08.1/a");
  check "ipv4 percent-encoded" (bad "https://%39%39%39.1.1.1/a");
  check "ipv4 percent dot" (ok "https://127%2e0.0.1/a");
  check "host bracket char" (bad "https://a[b.example/a");
  (* --- bracketed IPv6 --- *)
  check "ipv6 loopback" (ok "https://[::1]:8080/a");
  check "ipv6 full" (ok "https://[1:2:3:4:5:6:7:8]/a");
  check "ipv6 compressed" (ok "https://[2001:db8::1]/a");
  check "ipv6 quad tail" (ok "https://[::ffff:127.0.0.1]/a");
  check "ipv6 not literal" (bad "https://[foo]/a");
  check "ipv6 empty" (bad "https://[]/a");
  check "ipv6 double compress" (bad "https://[1::2::3]/a");
  check "ipv6 too many groups" (bad "https://[1:2:3:4:5:6:7:8:9]/a");
  check "ipv6 too few groups" (bad "https://[1:2:3]/a");
  check "ipv6 group too long" (bad "https://[12345::]/a");
  check "ipv6 bad quad tail" (bad "https://[::ffff:999.1.1.1]/a");
  check "ipv6 short quad tail" (bad "https://[::ffff:127.1]/a");
  check "ipv6 zone" (bad "https://[fe80::1%25eth0]/a");
  check "ipv6 trailing colon" (bad "https://[1:2:3:4:5:6:7:]/a");
  (* --- port value, not spelling --- *)
  check "port leading zeros" (ok "https://example.com:00000000000000000080/a");
  check "port zero" (ok "https://example.com:0000/a");
  check "port max" (ok "https://example.com:65535/a");
  check "port over with zeros" (bad "https://example.com:00065536/a");
  (* --- file:// host, no port --- *)
  check "file local" (ok "file:///tmp/x");
  check "file host" (ok "file://example.com/share");
  check "file ipv6 host" (ok "file://[::1]/share");
  check "file port" (bad "file://example.com:80/share");
  check "file empty port" (bad "file://example.com:/share");
  check "file ipv4-shaped" (bad "file://999.1.1.1/share");
  check "file bad bracket" (bad "file://[foo]/share");
  check "file path" (ok "file:relative/path");
  (* --- non-special // opaque host --- *)
  check "opaque host" (ok "custom://example.com/path");
  check "opaque empty host" (ok "zed://@");
  check "opaque ipv4-shaped stays" (ok "custom://999.1.1.1/path");
  check "opaque ipv6" (ok "custom://[::1]:90/path");
  check "opaque forbidden bar" (bad "custom://a|b/path");
  check "opaque forbidden space" (bad "custom://a b/path");
  check "opaque forbidden backslash" (bad "custom://a\\b/path");
  check "opaque bad bracket" (bad "custom://[foo]/path");
  check "opaque bad port" (bad "custom://example.com:99999/path");
  check "opaque rest stays" (ok "custom:some thing");
  (* the mini/session surfaces share the verdict *)
  let uri =
    Mini_service.form_field ~key:"u" ~format:"uri" Mini_service.F_string
  in
  check "mini uri ipv4-shaped"
    (Mini_service.form_validate_value uri
       (Some (Mini_service.Str "https://999.1.1.1/"))
     = Some "Expected a URL")
