(* par426: composer/home scan vs opencode v2.6.6 (read as text
   only).

   - prompt/history.tsx promptServer is URL.parse(url)?.origin,
     so the WHATWG host parser canonicalizes it: an IPv4 host in
     short/octal/hex/single-number spelling serializes dotted
     (127.1, 0x7f.1, 0177.0.0.1, 2130706433 are 127.0.0.1), a
     host ending in a number that is not a valid IPv4
     (256.0.0.1, example.123, 1.2.3.08, 1.2.3.4.5) is no URL,
     and a bracketed IPv6 literal reserializes compressed with
     an IPv4 tail as hex pieces while a bad literal ([12345::],
     [:::], [%3a%3a1]) is no URL. A port spelled with many
     leading zeros is still its numeric value. Keeping the
     typed spelling recorded a server identity in history/stash
     that the original never writes, so kept attachments from
     the other terminal did not match.
   - component/prompt/local-attachment.ts decodeFileURL goes
     through new URL, whose host parser percent-decodes first:
     file://%6cocalhost/... is a local path, while
     file://localhost./... stays foreign.
   - prompt/reference-completion.ts serverPathFlavor tests
     /^[a-z]:[\\/]/i; the case fold also matches U+212A
     (Kelvin) and U+017F (long s), so those drive spellings are
     win32-flavored in serverFileURL, not relative paths under
     the cwd. *)

open Ocaml_opencode_lib

let check name cond = if not cond then failwith ("par426: " ^ name)

let () =
  let server url = Prompt_attach.prompt_server (Some url) in
  (* --- promptServer IPv4 canonicalization --- *)
  check "ipv4 short forms"
    (server "http://127.1:4096" = "http://127.0.0.1:4096"
     && server "http://127.0.1/" = "http://127.0.0.1"
     && server "http://1.2.3/" = "http://1.2.0.3"
     && server "http://1.2.3./" = "http://1.2.0.3");
  check "ipv4 radix forms"
    (server "http://0x7f.1/" = "http://127.0.0.1"
     && server "http://0177.0.0.1/" = "http://127.0.0.1"
     && server "http://2130706433/" = "http://127.0.0.1"
     && server "http://0x7f000001/" = "http://127.0.0.1"
     && server "http://0/" = "http://0.0.0.0"
     && server "http://0x/" = "http://0.0.0.0"
     && server "http://256/" = "http://0.0.1.0"
     && server "http://4294967295/" = "http://255.255.255.255");
  check "ipv4 percent-decoded first"
    (server "http://%31%32%37.1/" = "http://127.0.0.1");
  check "invalid numeric hosts are no url"
    (server "http://256.0.0.1/" = ""
     && server "http://example.123/" = ""
     && server "http://1.2.3.08/" = ""
     && server "http://1.2.3.4.5/" = ""
     && server "http://4294967296/" = ""
     && server "http://1..2/" = ""
     && server "http://./" = "");
  check "numeric-looking domains stay domains"
    (server "http://123.example/" = "http://123.example"
     && server "http://0x1g/" = "http://0x1g"
     && server "http://example.com./" = "http://example.com.");
  check "decoded percent in domain is no url"
    (server "http://exa%25mple.com/" = "");
  (* --- promptServer IPv6 canonicalization --- *)
  check "ipv6 compressed"
    (server "http://[0:0:0:0:0:0:0:1]:4096/" = "http://[::1]:4096"
     && server "http://[2001:0DB8:0000:0000:0000:ff00:0042:8329]/"
        = "http://[2001:db8::ff00:42:8329]"
     && server "http://[::]/" = "http://[::]"
     && server "http://[1:2:0:0]/" = ""
     && server "http://[1:0:0:2:0:0:0:3]/" = "http://[1:0:0:2::3]"
     && server "http://[1:2:3:4:5:6:7::]/" = "http://[1:2:3:4:5:6:7:0]"
     && server "http://[1:2:0:0:3:4:5:6]/" = "http://[1:2::3:4:5:6]");
  check "ipv6 ipv4 tail becomes hex"
    (server "http://[::ffff:127.0.0.1]/" = "http://[::ffff:7f00:1]"
     && server "http://[0:0:0:0:0:ffff:127.0.0.1]/"
        = "http://[::ffff:7f00:1]");
  check "invalid ipv6 literals are no url"
    (server "http://[12345::]/" = ""
     && server "http://[:::]/" = ""
     && server "http://[%3a%3a1]/" = ""
     && server "http://[::ffff:127.0.0.256]/" = ""
     && server "http://[::ffff:0127.0.0.1]/" = ""
     && server "http://[1:2:3:4:5:6:7:8::]/" = ""
     && server "http://[fe80::1%25eth0]/" = "");
  check "port leading zeros"
    (server "http://example.com:00000000000000000080/"
     = "http://example.com"
     && server "http://example.com:00000000000000004096/"
        = "http://example.com:4096"
     && server "http://example.com:00065536/" = ""
     && server "http://example.com:000/" = "http://example.com:0");
  (* --- decodeFileURL percent localhost --- *)
  check "percent localhost is local"
    (Prompt_attach.normalize_filepath "file://%6cocalhost/p/a.png"
     = "/p/a.png"
     && Prompt_attach.normalize_filepath "file://local%68ost/p/a.png"
        = "/p/a.png"
     && Prompt_attach.normalize_filepath "file://%6Cocalhost"
        = "/");
  check "localhost dot stays foreign"
    (Prompt_attach.normalize_filepath "file://localhost./p/a.png"
     = "file://localhost./p/a.png"
     && Prompt_attach.normalize_filepath "file://%6cocalhost./p/a.png"
        = "file://%6cocalhost./p/a.png");
  (* --- serverFileURL drive flavor fold --- *)
  check "kelvin and long-s drives are win32 flavor"
    (Prompt_attach.file_url_of_path "\u{212a}:/p/x/../a.ts"
     = "file:///%E2%84%AA:/p/a.ts"
     && Prompt_attach.file_url_of_path "\u{017f}:\\p\\a.ts"
        = "file:///%C5%BF:/p/a.ts");
  print_endline "par426 ok"
