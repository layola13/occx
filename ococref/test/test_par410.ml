(* par410: composer/home parity vs opencode v2.6.6
   (prompt/history.tsx promptServer, prompt/reference-completion.ts
   serverFileURL + component/prompt/local-attachment.ts
   pathToFileURL, component/media/model.ts mediaKind/mediaMime/
   isPlayableVideo, component/dialog-stash.tsx getStashPreview/
   getRelativeTime; read as text only).

   - promptServer is URL.parse(url)?.origin: scheme/host lower,
     credentials and path dropped, a default port omitted, an
     opaque scheme (file:, custom:) reads "null", and an
     unparseable url is "". Slicing up to the first "/" kept the
     case, the credentials and the default port, and read a
     file: url as "file://".
   - serverFileURL/pathToFileURL use the URL path percent-encode
     set, caret included (pipe stays), and url.hostname
     lowercases a UNC host.
   - mediaKind/mediaMime/isPlayableVideo lowercase with JS
     toLowerCase (full Unicode): a quicktime mime spelled with
     U+212A (Kelvin) is playable.
   - The stash preview trims with JS trim (U+FEFF goes, U+0085
     stays), and its relative time compares JS numbers: an
     infinite/NaN timestamp falls through to the datetime, not
     "just now" via a saturated int_of_float. *)

open Ocaml_opencode_lib

let check name cond = if not cond then failwith ("par410: " ^ name)

let () =
  (* --- promptServer --- *)
  let server url = Prompt_attach.prompt_server (Some url) in
  check "absent" (Prompt_attach.prompt_server None = "");
  check "empty" (server "" = "");
  check "plain" (server "http://127.0.0.1:4096" = "http://127.0.0.1:4096");
  check "case path default port"
    (server "HTTP://EXAMPLE.com:80/opencode?x=1" = "http://example.com");
  check "https default port zeros"
    (server "https://Example.COM:0443/" = "https://example.com");
  check "non-default port kept"
    (server "https://example.com:8443/app" = "https://example.com:8443");
  check "empty port dropped"
    (server "http://example.com:/app" = "http://example.com");
  check "credentials dropped"
    (server "http://user:pass@example.com:8080/" = "http://example.com:8080");
  check "ws/wss/ftp defaults"
    (server "ws://example.com:80/" = "ws://example.com"
     && server "wss://example.com:443/" = "wss://example.com"
     && server "ftp://example.com:21/" = "ftp://example.com"
     && server "ftp://example.com:2121/" = "ftp://example.com:2121");
  check "opaque origins"
    (server "file:///tmp/x" = "null"
     && server "custom://example.com/x" = "null"
     && server "mailto:a@example.com" = "null");
  check "unparseable"
    (server "example.com/path" = ""
     && server "http://exa mple.com/" = ""
     && server "http://example.com:99999/" = ""
     && server "http://example.com:8o/" = ""
     && server "http://" = "");
  check "tab newline removed, edges trimmed"
    (server "  http://exa\tmple.com/\n" = "http://example.com");
  check "special scheme slashes optional, backslash separates"
    (server "http:example.com:8080/app" = "http://example.com:8080"
     && server "http:\\\\example.com\\app" = "http://example.com"
     && server "http:///example.com/app" = "http://example.com");
  check "percent host decoded"
    (server "http://%65xample.com/" = "http://example.com");
  check "ipv6 host lower, port kept"
    (server "http://[2001:DB8::1]:8080/" = "http://[2001:db8::1]:8080");
  (* --- serverFileURL / pathToFileURL encode set + UNC host --- *)
  check "caret encoded, pipe literal"
    (Prompt_attach.file_url_of_path "/p/a^b|c.ts"
     = "file:///p/a%5Eb|c.ts");
  check "unc host lowercased"
    (Prompt_attach.file_url_of_path "\\\\SRV\\Share\\a.ts"
     = "file://srv/Share/a.ts"
     && Prompt_attach.file_url_of_path "//SRV/Share/a^b.ts"
        = "file://srv/Share/a%5Eb.ts"
     && Prompt_attach.file_url_of_path "\\\\SRV"
        = "file://srv/");
  (* --- media lowercase --- *)
  let kelvin = "\u{212a}" in
  let item =
    Tui_screens.media_make ~id:"x" ~kind:Tui_screens.Media_video
      ~mime:("video/quic" ^ kelvin ^ "time") "data:video/x;base64,"
  in
  check "kelvin quicktime playable" (Tui_screens.media_is_playable item);
  check "media kind case"
    (Tui_screens.media_kind_of ~mime:"IMAGE/PNG" ()
     = Tui_screens.Media_image
     && Tui_screens.media_kind_of ~mime:"application/octet-stream"
          ~name:"clip.MOV" ()
        = Tui_screens.Media_video);
  check "media mime ext case"
    (Tui_screens.media_mime_of_name "clip.MP4" = Some "video/mp4");
  (* --- stash preview trim + relative time --- *)
  check "preview feff trimmed"
    (Tui_screens.stash_preview "\u{feff}hello\u{feff}\nworld" = "hello");
  check "preview nel kept"
    (Tui_screens.stash_preview "\u{0085}hello\u{0085}"
     = "\u{0085}hello\u{0085}");
  let rel ts =
    Tui_screens.stash_relative_time ~now_ms:1_700_000_000_000.
      ~datetime:(fun _ -> "DATETIME") ts
  in
  check "relative ordinary"
    (rel 1_700_000_000_000. = "just now"
     && rel (1_700_000_000_000. -. 5. *. 60_000.) = "5m ago"
     && rel (1_700_000_000_000. -. 3. *. 3_600_000.) = "3h ago"
     && rel (1_700_000_000_000. -. 2. *. 86_400_000.) = "2d ago"
     && rel (1_700_000_000_000. -. 30. *. 86_400_000.) = "DATETIME");
  check "relative future is just now"
    (rel (1_700_000_000_000. +. 86_400_000.) = "just now");
  check "relative infinite past falls to datetime"
    (rel Float.neg_infinity = "DATETIME"
     && rel (-1e300) = "DATETIME"
     && rel Float.nan = "DATETIME");
  print_endline "par410 ok"
