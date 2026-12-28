(* Shallow-pin deepening round 6 (2026-12-24), protocol line:
   executable semantic 1:1 pins for all 98 upstream unit tests
   of utils/path-uri the completeness round only registered as
   Registered_semantics (tests.rs 67, api_path_string_tests.rs
   18, config_path_tests.rs 4, environment_path_uri_tests.rs 6,
   platform_tests.rs 3). Each check is named by its upstream
   test fn and transcribes that test's assertion semantics
   against the production bodies (Codex_path_uri, plus the
   config-path / native-bytes edges in
   Codex_protocol_error_state_decisions). Platform cfg arms
   (Windows namespace/non-Unicode fallbacks, host-native
   round-trips) pin the same production semantics through
   their convention-parameterized entries on Linux.
   Deviations found by these pins were fixed in the production
   bodies, not in the pins (see COVERAGE.md round 6). *)

module U = Codex_path_uri
module E = Codex_protocol_error_state_decisions
module J = Codex_json

open U

let parse = path_uri_parse
let str = path_uri_to_string

(* A failed parse yields a sentinel URI so the pin reports
   false instead of raising out of the selfcheck. *)
let must s =
  match parse s with
  | Ok u -> u
  | Error _ -> { pu_host = None; pu_path = "/__parse_failed__" }

let eq a b = path_uri_equal a b
let parse_eq a b = match (parse a, parse b) with Ok x, Ok y -> eq x y | _ -> false
let parse_str s = match parse s with Ok u -> Some (str u) | Error _ -> None
let is_err = function Error _ -> true | Ok _ -> false

let join_eq base path expected =
  match (join (must base) path, parse expected) with
  | Ok a, Ok b -> eq a b
  | _ -> false

let join_descendant_eq base path expected =
  match (join_descendant (must base) path, parse expected) with
  | Ok a, Ok b -> eq a b
  | _ -> false

let laps s = legacy_app_path_string_from_string s
let laps_value = legacy_app_path_string_as_str

let laps_render uri convention =
  Result.map laps_value (legacy_app_path_string_from_path_uri uri convention)

let laps_to_uri_eq raw convention expected =
  match (legacy_app_path_string_to_path_uri (laps raw) convention, parse expected) with
  | Ok a, Ok b -> eq a b
  | _ -> false

let contains hay needle =
  let lh = String.length hay and ln = String.length needle in
  let rec go i =
    if i + ln > lh then false
    else if String.sub hay i ln = needle then true
    else go (i + 1)
  in
  ln = 0 || go 0

let json_string s = J.to_string (J.String s)

let json_unstring json =
  match J.of_string_result json with Ok (J.String s) -> Some s | _ -> None

let replacement = "\xEF\xBF\xBD"

(* ---------- tests.rs: construction / inference / equality ---------- *)

let checks_construction =
  [
    ( "native_parent_segments_are_not_stable_file_urls",
      (* Url::from_file_path keeps the parent segment in the
         URL path; TryFrom<Url> validation then rejects it.
         path_uri_of_parts is that TryFrom body. *)
      List.for_all
        (fun s -> is_err (path_uri_of_parts None s))
        [ "/C|/link/../x"; "/../C|/x" ] );
    ( "native_byte_joins_preserve_foreign_posix_filenames",
      let base = must "file:///root/%FE/admin" in
      List.for_all
        (fun (path, expected) ->
          match E.join_native_bytes base path with
          | Ok u -> str u = expected
          | Error _ -> false)
        [ ("../\xFF/%2e?#\\", "file:///root/%FE/%FF/%252e%3F%23%5C");
          ("//other/./x/../\xFF/.git", "file:///other/%FF/.git");
          ("../../../../\xFF", "file:///%FF");
          ("../plain", "file:///root/%FE/plain") ]
      && is_err (E.join_native_bytes base "bad\x00\xFF")
      && is_err (E.join_native_bytes (must "file:///C:/repo") "\xFF") );
    ( "join_native_no_dotdot_checks_components_using_the_base_convention",
      List.for_all
        (fun (base, path) ->
          E.join_native_no_dotdot (must base) path
          = Error (Parent_component (utf8_lossy path)))
        [ ("file:///repo", "../clip.wav");
          ("file:///repo", "/repo/link/../\xFF");
          ("file:///C:/repo", "link\\../clip.wav");
          ("file:///C:/repo", "C:..\\clip.wav") ]
      && List.for_all
           (fun (base, path) ->
             match
               ( E.join_native_no_dotdot (must base) path,
                 E.join_native_bytes (must base) path )
             with
             | Ok a, Ok b -> eq a b
             | _ -> false)
           [ ("file:///repo", "link\\..\\clip.wav");
             ("file:///repo", "./\xFF..wav");
             ("file:///C:/repo", "C:\\clips\\name..wav") ] );
    ( "file_uri_round_trips_an_absolute_path",
      let path = Sys.getcwd () ^ "/a path/file.rs" in
      let uri = from_abs_path path in
      let uri_string = str uri in
      starts_with ~prefix:"file:" uri_string
      && ends_with ~suffix:"/a%20path/file.rs" uri_string
      && parse_eq uri_string uri_string
      && (match parse uri_string with Ok u -> eq u uri | Error _ -> false)
      && to_abs_path uri = Ok path );
    ( "non_native_uri_io_conversion_is_invalid_input",
      List.for_all
        (fun s ->
          let uri = must s in
          match to_abs_path uri with
          | Error e ->
              parse_error_to_string e
              = Printf.sprintf "'%s' is invalid on 'linux'" (str uri)
          | Ok _ -> false)
        [ "file://server/share/file.txt"; "file:///C:/workspace" ] );
    ( "windows_uri_native_conversion_rejects_encoded_separators",
      List.for_all
        (fun s ->
          let uri = must s in
          infer_path_convention uri = Some Windows
          && containment_path_segments uri Windows = None)
        [ "file:///C%3A/plugins/demo/..%5Coutside.json";
          "file:///C%3a/plugins/demo/..%5coutside.json";
          "file:///C:/plugins/demo/..%2Foutside.json";
          "file://server/share/plugins/demo/..%5Coutside.json" ] );
    ( "file_uri_parses_a_windows_path_on_any_host",
      let uri = must "file:///C:/Users/Alice%20Smith/src/main.rs" in
      encoded_path uri = "/C:/Users/Alice%20Smith/src/main.rs"
      && basename uri = Some "main.rs"
      && str uri = "file:///C:/Users/Alice%20Smith/src/main.rs" );
    ( "file_uri_normalizes_windows_drive_letter_case",
      let lowercase = must "file:///c:/Users/Alice%20Smith/src/main.rs" in
      eq lowercase (must "file:///C:/Users/Alice%20Smith/src/main.rs")
      && str lowercase = "file:///C:/Users/Alice%20Smith/src/main.rs" );
    ( "path_uri_equality_and_hashing_follow_path_convention",
      List.for_all
        (fun (left, right, expected) ->
          let left = must left and right = must right in
          eq left right = expected
          && (path_uri_hash_key left = path_uri_hash_key right) = expected)
        [ ("file:///C:/Users/Alice", "file:///c:/users/ALICE", true);
          ("file://SERVER/SHARE/Project", "file://server/share/project", true);
          ("file:///home/Alice", "file:///home/alice", false);
          ( "file:///C:/plugins/\xC7\x88",
            "file:///C:/plugins/\xC7\x87",
            false );
          ("file:///C:/plugins/%41", "file:///C:/plugins/a", true);
          ("file:///C:/plugins/a%2Fb", "file:///C:/plugins/a/b", false);
          ("file:///%00/bad/path/YQ", "file:///%00/bad/path/yQ", false) ] );
    ( "infers_path_conventions_from_uri_shape",
      List.for_all
        (fun (uri, expected) -> infer_path_convention (must uri) = expected)
        [ ("file:///", Some Posix);
          ("file:///home/alice/src", Some Posix);
          ("file:///C:/Users/Alice/src", Some Windows);
          ("file:///d:", Some Windows);
          ("file:///c%3A/Users/Alice/src", Some Windows);
          ("file:///D%3a/Users/Alice/src", Some Windows);
          ("file://server/share/src", Some Windows);
          ("file:///%00/bad/path/L3RtcC9udWxsLQAt_y1ieXRl", Some Posix);
          ("file:///%00/bad/path/XABcAC4AXABDAE8ATQAxAFwA", Some Windows);
          ("file:///%00/bad/path/YQ", None) ] );
    ( "path_convention_splits_absolute_relative_and_bare_path_text",
      List.for_all
        (fun (convention, path, expected) ->
          path_segments convention path = expected)
        [ (Posix, "/usr/local/bin/bash", [ ""; "usr"; "local"; "bin"; "bash" ]);
          (Posix, "tools\\pwsh.exe", [ "tools\\pwsh.exe" ]);
          ( Windows,
            "C:\\Program Files\\PowerShell\\7\\pwsh.exe",
            [ "C:"; "Program Files"; "PowerShell"; "7"; "pwsh.exe" ] );
          (Windows, "tools/pwsh.exe", [ "tools"; "pwsh.exe" ]);
          (Windows, "cmd.exe", [ "cmd.exe" ]) ] );
    ( "drive_shaped_posix_uri_is_intentionally_inferred_as_windows",
      infer_path_convention (must "file:///C:/actually/a/posix/path")
      = Some Windows );
    ( "inferred_native_path_string_uses_the_inferred_convention",
      List.for_all
        (fun (uri, expected) ->
          let path = must uri in
          inferred_native_path_string path = expected
          && laps_value (legacy_app_path_string_of_path_uri path) = expected)
        [ ("file:///home/alice/a%20file.rs", "/home/alice/a file.rs");
          ( "file:///C:/Users/Alice%20Smith/main.rs",
            "C:\\Users\\Alice Smith\\main.rs" );
          ( "file:///c%3A/Users/Alice/src/main.rs",
            "C:\\Users\\Alice\\src\\main.rs" );
          ("file://server/share/main.rs", "\\\\server\\share\\main.rs");
          ("file://server/", "file://server/");
          ("file:///%00/bad/path/YQ", "file:///%00/bad/path/YQ") ] );
    ( "relative_path_from_is_host_independent",
      List.for_all
        (fun (path, base, expected) ->
          relative_path_from (must path) (must base) = expected)
        [ ( "file:///home/alice/project/src/a%20file.rs",
            "file:///home/alice/project",
            Some "src/a file.rs" );
          ( "file:///c:/Users/Alice/project/src/main.rs",
            "file:///C:/Users/Alice/project",
            Some "src\\main.rs" );
          ( "file:///C:/USERS/%C3%84/PROJECT/src/main.rs",
            "file:///c:/users/%C3%A4/project",
            None );
          ( "file://server/share/project/src/main.rs",
            "file://server/share/project",
            Some "src\\main.rs" );
          ( "file://SERVER/SHARE/PROJECT/src/main.rs",
            "file://server/share/project",
            Some "src\\main.rs" );
          ("file:///home/alice/project", "file:///home/alice/project/", Some "");
          ( "file:///home/alice/project-two/main.rs",
            "file:///home/alice/project",
            None );
          ("file:///HOME/alice/project", "file:///home", None);
          ( "file://other/share/project/main.rs",
            "file://server/share/project",
            None );
          ( "file:///home/alice/project/src%2Fmain.rs",
            "file:///home/alice/project",
            None );
          ("file:///C:/project/src%5Cmain.rs", "file:///C:/project", None);
          ("file:///C:/project/main.rs", "file:///", None) ] );
    ( "relative_path_from_treats_fallback_uris_as_opaque",
      let path = must "file:///%00/bad/path/YQ" in
      relative_path_from path path = Some ""
      && relative_path_from path (must "file:///%00/bad/path/Yg") = None
      && relative_path_from path (must "file:///") = None );
  ]

(* ---------- tests.rs: opaque fallbacks / parsing / serde ---------- *)

let windows_fallback_uri native = Some (str (from_abs_path_windows native))

let checks_fallback_parse =
  [
    ( "file_uri_falls_back_for_windows_prefixes_without_a_uri_representation",
      List.for_all
        (fun (native, expected_uri, rendered) ->
          windows_fallback_uri native = Some expected_uri
          && laps_render (must expected_uri) Windows = Ok rendered)
        [ ( "\\\\.\\COM1",
            "file:///%00/bad/path/XABcAC4AXABDAE8ATQAxAFwA",
            "\\\\.\\COM1\\" );
          ( "\\\\?\\Volume{00000000-0000-0000-0000-000000000000}\\file.rs",
            "file:///%00/bad/path/XABcAD8AXABWAG8AbAB1AG0AZQB7ADAAMAAwADAAMAAwADAAMAAtADAAMAAwADAALQAwADAAMAAwAC0AMAAwADAAMAAtADAAMAAwADAAMAAwADAAMAAwADAAMAAwAH0AXABmAGkAbABlAC4AcgBzAA",
            "\\\\?\\Volume{00000000-0000-0000-0000-000000000000}\\file.rs" ) ] );
    ( "file_uri_fallback_round_trips_non_unicode_windows_paths",
      (* UTF-16LE of C:\bad\ followed by a lone high surrogate. *)
      let bytes = "C\x00:\x00\\\x00b\x00a\x00d\x00\\\x00\x00\xD8" in
      let uri = from_opaque_path_bytes bytes in
      starts_with ~prefix:bad_path_uri_prefix (str uri)
      && opaque_fallback_bytes (must (str uri)) = Some bytes
      && laps_render uri Windows = Ok ("C:\\bad\\" ^ replacement) );
    ( "file_uri_falls_back_for_posix_paths_with_null_bytes",
      let path = "/tmp/null-\x00-\xFF-byte" in
      let uri = from_abs_path path in
      eq uri (must "file:///%00/bad/path/L3RtcC9udWxsLQAt_y1ieXRl")
      && json_string (str uri)
         = "\"file:///%00/bad/path/L3RtcC9udWxsLQAt_y1ieXRl\""
      && (match json_unstring (json_string (str uri)) with
          | Some s -> parse_eq s (str uri)
          | None -> false)
      && to_abs_path uri = Ok path );
    ( "ordinary_bad_path_uri_is_not_decoded_as_a_fallback",
      let path = "/bad/path/L3RtcC9udWxsLQAt_y1ieXRl" in
      let uri = from_abs_path path in
      str uri = "file:///bad/path/L3RtcC9udWxsLQAt_y1ieXRl"
      && to_abs_path uri = Ok path );
    ( "malformed_bad_path_uris_are_rejected",
      List.for_all
        (fun uri -> parse uri = Error (Invalid_file_uri_path uri))
        [ "file:///%00/bad/path/";
          "file:///%00/bad/path/not*base64";
          "file:///%00/bad/path/YQ==";
          "file:///%00/bad/path/YR";
          "file:///%00/bad/path/YQ/extra";
          "file:///%00/other/YQ" ] );
    ( "structurally_valid_bad_path_uri_with_invalid_native_payload_fails_conversion",
      is_err (to_abs_path (must "file:///%00/bad/path/YQ")) );
    ( "bad_path_uris_are_opaque_to_lexical_operations",
      let uri = must "file:///%00/bad/path/YQ" in
      let other = must "file:///%00/bad/path/Yg" in
      let root = must "file:///" in
      basename uri = None && parent uri = None
      && starts_with_uri uri uri
      && not (starts_with_uri uri root)
      && not (starts_with_uri uri other)
      && not (starts_with_uri other uri)
      && (match join uri "" with Ok u -> eq u uri | Error _ -> false)
      && join uri "child"
         = Error (Invalid_file_uri_path (str uri)) );
    ( "file_uri_parses_a_posix_path_on_any_host",
      let uri = must "file:///home/alice/src/main.rs" in
      encoded_path uri = "/home/alice/src/main.rs"
      && basename uri = Some "main.rs"
      && str uri = "file:///home/alice/src/main.rs" );
    ( "file_uri_preserves_paths_that_resemble_windows_paths",
      List.for_all
        (fun (input, expected_path) ->
          let uri = must input in
          encoded_path uri = expected_path && parse_eq (str uri) input)
        [ ("file:///C:/Project", "/C:/Project"); ("file:///C:", "/C:") ] );
    ( "file_uri_accepts_non_utf8_posix_paths",
      let path = "/tmp/non-utf8-\xFF" in
      let uri = from_abs_path path in
      to_abs_path uri = Ok path && parse_eq (str uri) (str uri)
      && (match parse (str uri) with Ok u -> eq u uri | Error _ -> false) );
    ( "file_uri_round_trips_literal_percent_characters",
      let uri = must "file:///tmp/100%25/file" in
      str uri = "file:///tmp/100%25/file"
      && encoded_path uri = "/tmp/100%25/file"
      && basename uri = Some "file" );
    ( "host_windows_paths_round_trip_through_file_uris",
      List.for_all
        (fun native ->
          match from_absolute_native_path native Windows with
          | None -> false
          | Some uri -> (
              match parse (str uri) with
              | Error _ -> false
              | Ok restored ->
                  infer_path_convention restored = Some Windows
                  && eq restored uri
                  && laps_to_uri_eq
                       (match laps_render restored Windows with
                        | Ok s -> s
                        | Error _ -> "")
                       Windows (str uri)))
        [ "C:\\temp\\test-file.txt";
          "C:/temp/test-file.txt";
          "C:\\temp/test-file.txt";
          "\\\\127.0.0.1\\c$\\temp\\test-file.txt";
          "//127.0.0.1/c$/temp/test-file.txt";
          "\\\\LOCALHOST\\c$\\temp\\test-file.txt";
          "//LOCALHOST/c$/temp/test-file.txt";
          "\\\\.\\C:\\temp\\test-file.txt";
          "\\\\?\\C:\\temp\\test-file.txt";
          "\\\\.\\UNC\\LOCALHOST\\c$\\temp\\test-file.txt";
          "\\\\?\\UNC\\server\\share\\temp\\test-file.txt";
          "\\\\.\\COM1";
          "\\\\?\\Volume{00000000-0000-0000-0000-000000000000}\\file.txt" ] );
    ( "file_uri_round_trips_windows_unc_paths",
      let uri =
        match from_absolute_native_path "\\\\server\\share\\src\\main.rs" Windows with
        | Some u -> u
        | None -> must "file:///"
      in
      encoded_path uri = "/share/src/main.rs"
      && laps_render uri Windows = Ok "\\\\server\\share\\src\\main.rs"
      &&
      let localhost =
        from_absolute_native_path "\\\\localhost\\share\\src" Windows
      in
      match localhost with
      | Some u ->
          starts_with ~prefix:bad_path_uri_prefix (str u)
          && laps_render u Windows = Ok "\\\\localhost\\share\\src"
      | None -> false );
    ( "file_uri_retains_unc_authority",
      let uri = must "file://server/share/src/main.rs" in
      encoded_path uri = "/share/src/main.rs"
      && str uri = "file://server/share/src/main.rs" );
    ( "file_uri_spelling_aliases_have_one_canonical_form",
      List.for_all
        (fun input -> parse_str input = Some "file:///workspace/src")
        [ "FILE:///workspace/src";
          "file:/workspace/src";
          "file://localhost/workspace/src";
          "file://LOCALHOST/workspace/src" ] );
    ( "unsupported_schemes_are_rejected_at_construction",
      List.for_all
        (fun (input, scheme) -> parse input = Error (Unsupported_scheme scheme))
        [ ("codex-env:///devbox/workspace", "codex-env");
          ("artifact://store/object-1", "artifact");
          ("http://example.com/file", "http");
          ("https://example.com/file", "https");
          ("ssh://host/workspace", "ssh");
          ("vscode-remote://ssh-remote+host/workspace", "vscode-remote");
          ("untitled:Untitled-1", "untitled") ] );
    ( "path_uri_serializes_as_a_string",
      let uri = must "file:///workspace/src/lib.rs" in
      json_string (str uri) = "\"file:///workspace/src/lib.rs\""
      && (match json_unstring (json_string (str uri)) with
          | Some s -> parse_eq s (str uri)
          | None -> false) );
    ( "path_uri_rejects_native_absolute_paths_during_deserialization",
      let path = Sys.getcwd () ^ "/workspace/src" in
      match json_unstring (json_string path) with
      | Some s -> is_err (parse s)
      | None -> false );
    ( "path_uri_rejects_relative_native_paths",
      is_err (from_host_native_path "src/lib.rs") );
    ( "path_uri_rejects_relative_strings_during_deserialization",
      match json_unstring "\"src/lib.rs\"" with
      | Some s -> (
          match parse s with
          | Error e -> contains (parse_error_to_string e) "relative URL without a base"
          | Ok _ -> false)
      | None -> false );
    ( "unsupported_scheme_is_rejected_during_deserialization",
      match json_unstring "\"artifact://store/object-1\"" with
      | Some s -> (
          match parse s with
          | Error e ->
              contains (parse_error_to_string e)
                "unsupported path URI scheme `artifact`"
          | Ok _ -> false)
      | None -> false );
    ( "known_path_uris_reject_queries_and_fragments",
      parse "file:///tmp/file.rs?version=1" = Error Query_not_allowed
      && parse "file:///tmp/file.rs#L1" = Error Fragment_not_allowed );
    ( "path_uris_reject_encoded_null_bytes",
      is_err (parse "file:///tmp/%00") );
    ( "encoded_filename_characters_round_trip_without_becoming_uri_metadata",
      let uri = must "file:///tmp/a%3Fb%23c%25d" in
      str uri = "file:///tmp/a%3Fb%23c%25d"
      && encoded_path uri = "/tmp/a%3Fb%23c%25d"
      && basename uri = Some "a?b#c%d" );
    ( "double_encoded_separator_remains_filename_text",
      let uri = must "file:///tmp/a%252Fb" in
      str uri = "file:///tmp/a%252Fb"
      && encoded_path uri = "/tmp/a%252Fb"
      && basename uri = Some "a%2Fb" );
    ( "basename_uses_decoded_uri_segments",
      List.for_all
        (fun (input, expected) -> basename (must input) = expected)
        [ ("file:///", None);
          ("file:///workspace/src/lib.rs", Some "lib.rs");
          ("file:///workspace/a%20file.rs", Some "a file.rs");
          ("file:///C:/", Some "C:");
          ("file://server/share", Some "share") ] );
    ( "path_buf_uses_the_inferred_native_spelling",
      to_path_buf_string (must "file:///C:/Program%20Files/pwsh.exe")
      = "C:\\Program Files\\pwsh.exe"
      && to_path_buf_string (must "file:///usr/local/bin/bash")
         = "/usr/local/bin/bash" );
    ( "parent_stops_at_posix_drive_and_unc_roots",
      List.for_all
        (fun (input, expected) ->
          match (parent (must input), expected) with
          | None, None -> true
          | Some p, Some e -> eq p (must e)
          | _ -> false)
        [ ("file:///workspace/src/lib.rs", Some "file:///workspace/src");
          ("file:///workspace", Some "file:///");
          ("file:///", None);
          ("file:///C:/Users", Some "file:///C:");
          ("file:///C:/", None);
          ("file:///C:", None);
          ( "file://server/share/src/main.rs",
            Some "file://server/share/src" );
          ("file://server/share", None) ] );
    ( "ancestors_include_self_and_stop_at_native_path_roots",
      List.for_all
        (fun (input, expected) ->
          List.map str (ancestors (must input)) = expected)
        [ ( "file:///workspace/src",
            [ "file:///workspace/src"; "file:///workspace"; "file:///" ] );
          ( "file:///C:/workspace/src",
            [ "file:///C:/workspace/src";
              "file:///C:/workspace";
              "file:///C:" ] );
          ( "file://server/share/project",
            [ "file://server/share/project"; "file://server/share" ] ) ] );
  ]

(* ---------- tests.rs: join / containment ---------- *)

let checks_join =
  [
    ( "join_normalizes_relative_uri_segments",
      List.for_all
        (fun (base, relative, expected) -> join_eq base relative expected)
        [ ( "file:///workspace/src",
            "../tests/test.rs",
            "file:///workspace/tests/test.rs" );
          ("file:///", "../../etc", "file:///etc");
          ("file:///C:/Users", "../Windows", "file:///C:/Windows");
          ("file://server/share/src", "../tests", "file://server/share/tests");
          ( "file:///workspace",
            "a?b#c%d",
            "file:///workspace/a%3Fb%23c%25d" );
          ("file:///workspace/", "", "file:///workspace/") ] );
    ( "join_descendant_uses_the_base_path_convention",
      List.for_all
        (fun (base, relative, expected) ->
          join_descendant_eq base relative expected)
        [ ("file:///workspace", "docs/../public", "file:///workspace/public");
          ( "file:///C:/workspace",
            "docs\\..\\public",
            "file:///C:/workspace/public" );
          ( "file://server/share/workspace",
            "docs\\..\\public",
            "file://server/share/workspace/public" ) ] );
    ( "join_descendant_rejects_non_descendant_paths",
      List.for_all
        (fun (base, path) ->
          join_descendant (must base) path
          = Error (Join_path_must_be_descendant path))
        [ ("file:///workspace", "/workspace/docs");
          ("file:///workspace", "../outside");
          ("file:///C:/workspace", "\\workspace\\docs");
          ("file:///C:/workspace", "C:\\workspace\\docs");
          ("file:///C:/workspace", "C:docs");
          ("file:///C:/workspace", "docs\\file:stream");
          ("file://server/share/workspace", "..\\outside") ] );
    ( "join_replaces_posix_absolute_path",
      join_eq "file:///workspace" "/src" "file:///src" );
    ( "join_keeps_canonicalized_posix_double_slash_paths_hierarchical",
      let base = must "file:///workspace" in
      match join base "//server/share/project" with
      | Error _ -> false
      | Ok cwd ->
          eq cwd (must "file:///server/share/project")
          && (match parent cwd with
              | Some p -> eq p (must "file:///server/share")
              | None -> false)
          && (match join cwd "AGENTS.md" with
              | Ok u -> eq u (must "file:///server/share/project/AGENTS.md")
              | Error _ -> false)
          && to_abs_path cwd = Ok "/server/share/project" );
    ( "join_normalizes_absolute_parent_segments",
      List.for_all
        (fun (base, path, expected) ->
          join_eq base path expected
          && (normalize_windows_device_path path = None
              || laps_to_uri_eq path Windows expected))
        [ ("file:///workspace", "/tmp/a/../b", "file:///tmp/b");
          ("file:///C:/workspace", "D:\\tmp\\a\\..\\b", "file:///D:/tmp/b");
          ( "file:///C:/workspace",
            "\\\\server\\share\\a\\..\\b",
            "file://server/share/b" );
          ( "file:///C:/workspace",
            "\\\\?\\D:\\reports\\report.pdf",
            "file:///D:/reports/report.pdf" );
          ( "file:///C:/workspace",
            "\\\\.\\D:\\reports\\report.pdf",
            "file:///D:/reports/report.pdf" );
          ( "file:///C:/workspace",
            "\\\\?\\UNC\\server\\share\\reports\\report.pdf",
            "file://server/share/reports/report.pdf" );
          ( "file:///C:/workspace",
            "\\\\.\\UNC\\server\\share\\reports\\report.pdf",
            "file://server/share/reports/report.pdf" );
          ("file:///workspace", "/tmp//a/../b", "file:///tmp/b");
          ("file:///workspace", "/tmp/a/..//b", "file:///tmp/b");
          ("file:///workspace", "/tmp/a///../b", "file:///tmp/b");
          ( "file:///C:/workspace",
            "D:\\tmp\\a\\\\\\..\\b",
            "file:///D:/tmp/b" );
          ( "file:///C:/workspace",
            "\\\\server\\share\\a\\\\\\..\\b",
            "file://server/share/b" );
          ("file:///workspace", "/tmp/a///b/../..", "file:///tmp");
          ( "file:///C:/workspace",
            "D:\\tmp\\a\\\\\\b\\..\\..",
            "file:///D:/tmp" );
          ( "file:///C:/workspace",
            "\\\\server\\share\\a\\\\\\b\\..\\..",
            "file://server/share" ) ] );
    ( "absolute_windows_paths_round_trip",
      List.for_all
        (fun (native, expected) ->
          match legacy_app_path_string_to_path_uri (laps native) Windows with
          | Error _ -> false
          | Ok uri -> (
              match json_unstring (json_string (str uri)) with
              | None -> false
              | Some serialized -> (
                  match parse serialized with
                  | Error _ -> false
                  | Ok restored ->
                      infer_path_convention restored = Some Windows
                      && inferred_native_path_string restored = expected
                      && (match join (must "file:///D:/workspace") native with
                          | Ok joined -> eq joined restored
                          | Error _ -> false))))
        [ ("c:\\temp\\test-file.txt", "C:\\temp\\test-file.txt");
          ("C:/temp/test-file.txt", "C:\\temp\\test-file.txt");
          ("C:\\temp/test-file.txt", "C:\\temp\\test-file.txt");
          ( "\\\\127.0.0.1\\c$\\temp\\test-file.txt",
            "\\\\127.0.0.1\\c$\\temp\\test-file.txt" );
          ( "//127.0.0.1/c$/temp/test-file.txt",
            "\\\\127.0.0.1\\c$\\temp\\test-file.txt" );
          ( "\\\\server/share\\temp/test-file.txt",
            "\\\\server\\share\\temp\\test-file.txt" );
          ( "\\\\LOCALHOST\\c$\\temp\\test-file.txt",
            "\\\\LOCALHOST\\c$\\temp\\test-file.txt" );
          ( "//LOCALHOST/c$/temp/test-file.txt",
            "//LOCALHOST/c$/temp/test-file.txt" );
          ( "/\\LOCALHOST/c$/temp/test-file.txt",
            "/\\LOCALHOST/c$/temp/test-file.txt" );
          ( "\\/LOCALHOST/c$/temp/test-file.txt",
            "\\/LOCALHOST/c$/temp/test-file.txt" );
          ("\\\\.\\c:\\temp\\test-file.txt", "C:\\temp\\test-file.txt");
          ("\\\\?\\c:\\temp\\test-file.txt", "C:\\temp\\test-file.txt");
          ( "\\\\.\\UNC\\server\\c$\\temp\\test-file.txt",
            "\\\\server\\c$\\temp\\test-file.txt" );
          ( "\\\\?\\UNC\\server\\c$\\temp\\test-file.txt",
            "\\\\server\\c$\\temp\\test-file.txt" );
          ( "\\\\.\\UNC\\LOCALHOST\\c$\\temp\\test-file.txt",
            "\\\\.\\UNC\\LOCALHOST\\c$\\temp\\test-file.txt" );
          ("\\\\.\\COM1", "\\\\.\\COM1");
          ( "\\\\?\\Volume{00000000-0000-0000-0000-000000000000}\\file.txt",
            "\\\\?\\Volume{00000000-0000-0000-0000-000000000000}\\file.txt" );
          ("//./COM1", "//./COM1");
          ("//./C:/temp/test-file.txt", "//./C:/temp/test-file.txt");
          ("//?/C:/temp/test-file.txt", "//?/C:/temp/test-file.txt");
          ( "//./UNC/server/share/file.txt",
            "//./UNC/server/share/file.txt" );
          ( "//?/UNC/server/share/file.txt",
            "//?/UNC/server/share/file.txt" );
          ( "C:/a b/\xE6\x97\xA5\xE6\x9C\xAC\xE8\xAA\x9E/100%#file.txt:stream",
            "C:\\a b\\\xE6\x97\xA5\xE6\x9C\xAC\xE8\xAA\x9E\\100%#file.txt:stream" ) ] );
    ( "windows_namespace_normalization_preserves_opaque_paths",
      let base = must "file:///C:/workspace" in
      List.for_all
        (fun path ->
          let expected = windows_opaque_path_uri path in
          (match from_absolute_native_path path Windows with
           | Some u -> eq u expected
           | None -> false)
          && (match legacy_app_path_string_to_path_uri (laps path) Windows with
              | Ok u -> eq u expected
              | Error _ -> false)
          && (match join base path with
              | Ok u -> eq u expected
              | Error _ -> false))
        [ "\\\\?\\UNC\\server";
          "\\\\.\\UNC\\server";
          "\\\\?\\UNC\\localhost\\share\\report.pdf";
          "\\\\.\\UNC\\LOCALHOST\\share\\report.pdf";
          "\\\\?\\UNC\\.\\share\\report.pdf";
          "\\\\.\\UNC\\..\\share\\report.pdf";
          "\\\\?\\UNC\\server\\.\\report.pdf";
          "\\\\.\\UNC\\server\\..\\report.pdf";
          "\\\\?\\UNC\\?\\UNC\\?\\C:\\report.pdf";
          "\\\\.\\UNC\\?\\UNC\\?\\C:\\report.pdf";
          "\\\\.\\COM1";
          "\\\\?\\Volume{00000000-0000-0000-0000-000000000000}\\report.pdf" ] );
    ( "join_absolute_parent_segments_stop_at_native_path_roots",
      List.for_all
        (fun (base, path, expected) -> join_eq base path expected)
        [ ("file:///workspace", "/a/..", "file:///");
          ("file:///C:/workspace", "D:\\a\\..", "file:///D:/");
          ( "file:///C:/workspace",
            "\\\\server\\share\\a\\..",
            "file://server/share" );
          ("file:///workspace", "/../../b", "file:///b");
          ("file:///C:/workspace", "D:\\..\\..\\b", "file:///D:/b");
          ( "file:///C:/workspace",
            "\\\\server\\share\\..\\..\\b",
            "file://server/share/b" );
          ( "file:///C:/workspace",
            "\\\\server\\share\\\\\\..\\b",
            "file://server/share/b" ) ] );
    ( "join_collapses_redundant_absolute_separators",
      List.for_all
        (fun (base, path, expected) -> join_eq base path expected)
        [ ("file:///repo/a//b", "../../out", "file:///repo/out");
          ("file:///tmp", "../C|/a", "file:///C%7C/a");
          ("file:///workspace", "/tmp///", "file:///tmp/");
          ("file:///workspace", "///", "file:///");
          ("file:///workspace", "///server/share///", "file:///server/share/");
          ("file:///C:/workspace", "D:\\tmp\\\\\\", "file:///D:/tmp/");
          ("file:///C:/workspace", "D:\\\\\\", "file:///D:/");
          ( "file:///C:/workspace",
            "\\\\server\\share\\tmp\\\\\\",
            "file://server/share/tmp/" );
          ( "file:///C:/workspace",
            "\\\\server\\share\\\\\\",
            "file://server/share/" ) ] );
    ( "join_replaces_windows_absolute_path",
      join_eq "file:///C:/workspace/src" "D:\\tmp\\test.rs"
        "file:///D:/tmp/test.rs" );
    ( "windows_relative_paths_accept_both_separators",
      let base = "file:///C:/workspace/src" in
      List.for_all
        (fun (native, expected) -> join_eq base native expected)
        [ ("..\\tests/file.rs", "file:///C:/workspace/tests/file.rs");
          ("../tests\\file.rs", "file:///C:/workspace/tests/file.rs");
          ("/temp/file.rs", "file:///C:/temp/file.rs");
          ("\\temp/file.rs", "file:///C:/temp/file.rs");
          ("c:tests/file.rs", "file:///C:/workspace/src/tests/file.rs") ]
      && is_err (join (must base) "D:tests/file.rs") );
    ( "join_windows_root_relative_path_preserves_drive_or_share",
      List.for_all
        (fun (base, path, expected) -> join_eq base path expected)
        [ ("file:///C:/base/dir", "\\Windows", "file:///C:/Windows");
          ( "file://server/share/base/dir",
            "\\Windows",
            "file://server/share/Windows" ) ] );
    ( "join_resolves_windows_same_drive_relative_path",
      List.for_all
        (fun (base, path, expected) -> join_eq base path expected)
        [ ("file:///C:/base", "C:tmp", "file:///C:/base/tmp");
          ("file:///C:/base", "c:tmp", "file:///C:/base/tmp");
          ("file:///C%3A/base", "C:tmp", "file:///C%3A/base/tmp");
          ("file:///C%3a/base", "c:tmp", "file:///C%3a/base/tmp");
          ("file:///C:/base/dir", "C:..\\tmp", "file:///C:/base/tmp");
          ("file:///C:/base", "C:", "file:///C:/base") ] );
    ( "join_rejects_windows_other_drive_relative_path",
      join (must "file:///C:/base") "D:tmp"
      = Error (Invalid_file_uri_path "D:tmp") );
    ( "join_parent_segments_preserve_windows_drive_or_share_anchor",
      (match join (must "file://server/") "share\\..\\Windows" with
       | Ok u -> str u = "file://server/share/Windows"
       | Error _ -> false)
      && List.for_all
           (fun (base, expected) ->
             join_eq base "..\\..\\..\\Windows" expected)
           [ ("file:///C:/base/dir", "file:///C:/Windows");
             ( "file://server/share/base/dir",
               "file://server/share/Windows" ) ] );
    ( "join_rejects_null_paths",
      join (must "file:///workspace") "src\x00file"
      = Error (Invalid_file_uri_path "src\x00file") );
    ( "join_uses_the_base_uri_path_convention",
      List.for_all
        (fun (base, path, expected) -> join_eq base path expected)
        [ ( "file:///workspace/src",
            "../tests/test.rs",
            "file:///workspace/tests/test.rs" );
          ( "file:///C:/workspace/src",
            "..\\tests\\test.rs",
            "file:///C:/workspace/tests/test.rs" ) ] );
    ( "starts_with_uses_uri_segment_boundaries",
      List.for_all
        (fun (path, base, expected) ->
          starts_with_uri (must path) (must base) = expected)
        [ ("file:///workspace/plugin", "file:///", true);
          ("file:///workspace", "file:///workspace/plugin", false);
          ("file:///workspace//plugin/assets", "file:///workspace/plugin/", true);
          ("file:///workspace/plugin", "file:///workspace/plugin", true);
          ( "file:///workspace/plugin/assets/icon.svg",
            "file:///workspace/plugin",
            true );
          ( "file:///workspace/plugin-other/icon.svg",
            "file:///workspace/plugin",
            false );
          ( "file:///C:/plugins/foo/assets/icon.svg",
            "file:///C:/plugins/foo",
            true );
          ("file:///C:/project/secret", "file:///%63%3A/project", false);
          ( "file:///C:/PLUGINS/%C3%84/assets/icon.svg",
            "file:///c:/plugins/%C3%A4",
            false );
          ( "file:///C:/plugins/\xC7\x88/assets/icon.svg",
            "file:///C:/plugins/\xC7\x87",
            false );
          ( "file:///C:/plugins/foo2/assets/icon.svg",
            "file:///C:/plugins/foo",
            false );
          ( "file://server/share/plugins/foo/icon.svg",
            "file://server/share/plugins/foo",
            true );
          ( "file://SERVER/SHARE/PLUGINS/FOO/icon.svg",
            "file://server/share/plugins/foo",
            true );
          ("file:///WORKSPACE/plugin", "file:///workspace", false);
          ( "file://other/share/plugins/foo/icon.svg",
            "file://server/share/plugins/foo",
            false );
          ( "file:///workspace/plugin/%2F..%2Foutside",
            "file:///workspace/plugin",
            false );
          ( "file:///workspace/pri%76ate/file",
            "file:///workspace/%70rivate",
            true );
          ("file:///workspace/%ff/file", "file:///workspace/%FF", true);
          ( "file:///workspace/plugin/%5C..%5Coutside",
            "file:///workspace/plugin",
            true );
          ( "file:///C:/plugins/foo/%5C..%5Coutside",
            "file:///C:/plugins/foo",
            false ) ] );
    ( "overlaps_uses_lexical_containment",
      List.for_all
        (fun (left, right, expected) ->
          overlaps (must left) (must right) = expected
          && overlaps (must right) (must left) = expected)
        [ ("file:///workspace", "file:///workspace/src", Some true);
          ("file:///C:/WORKSPACE", "file:///c:/workspace/src", Some true);
          ("file:///workspace/src", "file:///workspace/tests", Some false);
          ("file:///WORKSPACE", "file:///workspace/src", Some false) ]
      &&
      let opaque = from_opaque_path_bytes "/workspace/private" in
      let lexical = must "file:///workspace" in
      overlaps opaque opaque = Some true
      && overlaps opaque lexical = None
      && overlaps lexical opaque = None );
    ( "lexical_depth_counts_validated_nonempty_segments",
      List.for_all
        (fun (path, expected) -> lexical_depth (must path) = expected)
        [ ("file:///", Some 0);
          ("file:///workspace////", Some 1);
          ("file:///workspace/%70rivate", Some 2);
          ("file:///workspace/private%2Fsecret", None) ]
      && lexical_depth (from_opaque_path_bytes "/workspace") = None );
    ( "to_url_returns_the_validated_url",
      (* to_url is the wrapped Url; occx's canonical string is
         that Url's serialization. *)
      str (must "file://localhost/workspace/a%20file.rs")
      = "file:///workspace/a%20file.rs" );
    ( "relative_and_absolute_paths_preserve_the_same_filename",
      let base = must "file:///tmp/%FE" in
      List.for_all
        (fun name ->
          match join base name with
          | Ok joined -> basename joined = Some name
          | Error _ -> false)
        [ "report "; ".. "; "a\x1F" ]
      &&
      let name = "a\tb\rc\nd%20\\e?#" in
      (match join base name with
       | Ok u -> str u = "file:///tmp/%FE/a%09b%0Dc%0Ad%2520%5Ce%3F%23"
       | Error _ -> false)
      &&
      (match
         ( from_absolute_native_path ("/C|/" ^ name) Posix,
           join base ("../../C|/" ^ name) )
       with
       | Some absolute, Ok joined -> eq joined absolute
       | _ -> false)
      &&
      (match (join base "../../c:/a", join base "/c:/a") with
       | Ok a, Ok b -> eq a b
       | _ -> false) );
  ]

(* ---------- api_path_string_tests.rs ---------- *)

type render_expectation =
  | Round_trip of string
  | Render_only of string
  | Reject_opaque
  | Reject_incompatible

let render_cases =
  [ ("file:///", Posix, Round_trip "/");
    ("file:///home/alice/src/main.rs", Posix, Round_trip "/home/alice/src/main.rs");
    ("file:///home/alice/a%20file.rs", Posix, Round_trip "/home/alice/a file.rs");
    ("file:///workspace/src/lib.rs", Posix, Round_trip "/workspace/src/lib.rs");
    ("file:///workspace/tests/test.rs", Posix, Round_trip "/workspace/tests/test.rs");
    ("file:///etc", Posix, Round_trip "/etc");
    ("file:///tmp/", Posix, Round_trip "/tmp/");
    ("file:///C:/Project", Posix, Render_only "/C:/Project");
    ("file:///C:", Posix, Render_only "/C:");
    ("file:///tmp/%E2%98%83", Posix, Round_trip "/tmp/\xE2\x98\x83");
    ("file:///tmp/a%5Cb", Posix, Round_trip "/tmp/a\\b");
    ("file:///tmp/100%25/file", Posix, Round_trip "/tmp/100%/file");
    ("file:///tmp/a%3Fb%23c%25d", Posix, Round_trip "/tmp/a?b#c%d");
    ("file:///tmp/a%252Fb", Posix, Round_trip "/tmp/a%2Fb");
    ( "file:///bad/path/L3RtcC9udWxsLQAt_y1ieXRl",
      Posix,
      Round_trip "/bad/path/L3RtcC9udWxsLQAt_y1ieXRl" );
    ("FILE:///workspace/src", Posix, Round_trip "/workspace/src");
    ("file:/workspace/src", Posix, Round_trip "/workspace/src");
    ("file://localhost/workspace/src", Posix, Round_trip "/workspace/src");
    ("file://LOCALHOST/workspace/src", Posix, Round_trip "/workspace/src");
    ( "file:///C:/Users/Alice%20Smith/src/main.rs",
      Windows,
      Round_trip "C:\\Users\\Alice Smith\\src\\main.rs" );
    ("file:///C:/", Windows, Round_trip "C:\\");
    ("file:///C:", Windows, Render_only "C:\\");
    ("file:///C:/Users", Windows, Round_trip "C:\\Users");
    ("file:///C:/Windows", Windows, Round_trip "C:\\Windows");
    ( "file:///d:/snowman/%E2%98%83",
      Windows,
      Round_trip "D:\\snowman\\\xE2\x98\x83" );
    ("file:///C:/tmp/", Windows, Round_trip "C:\\tmp\\");
    ( "file:///C:/test%20with%20%25/path",
      Windows,
      Round_trip "C:\\test with %\\path" );
    ( "file:///C:/test%20with%20%2525/c%23code",
      Windows,
      Round_trip "C:\\test with %25\\c#code" );
    ( "file:///C:/Source/Z%C3%BCrich%20or%20Zurich%20(%CB%88zj%CA%8A%C9%99r%C9%AAk,/Code/resources/app/plugins/c%23/plugin.json",
      Windows,
      Round_trip
        "C:\\Source\\Z\xC3\xBCrich or Zurich (\xCB\x88zj\xCA\x8A\xC9\x99r\xC9\xAAk,\\Code\\resources\\app\\plugins\\c#\\plugin.json" );
    ( "file:///C:/project/owner's_file/database.sqlite",
      Windows,
      Round_trip "C:\\project\\owner's_file\\database.sqlite" );
    ("file:///C:/project/%25A0.txt", Windows, Round_trip "C:\\project\\%A0.txt");
    ("file:///C:/project/%252e.txt", Windows, Round_trip "C:\\project\\%2e.txt");
    ( "file://server/share/src/main.rs",
      Windows,
      Round_trip "\\\\server\\share\\src\\main.rs" );
    ("file://server/share", Windows, Round_trip "\\\\server\\share");
    ("file://server/share/", Windows, Round_trip "\\\\server\\share\\");
    ( "file://shares/files/c%23/p.cs",
      Windows,
      Round_trip "\\\\shares\\files\\c#\\p.cs" );
    ( "file://monacotools1/certificates/SSL/",
      Windows,
      Round_trip "\\\\monacotools1\\certificates\\SSL\\" );
    ( "file:///%00/bad/path/L3RtcC9udWxsLQAt_y1ieXRl",
      Posix,
      Render_only ("/tmp/null-\x00-" ^ replacement ^ "-byte") );
    ( "file:///%00/bad/path/XABcAC4AXABDAE8ATQAxAFwA",
      Windows,
      Round_trip "\\\\.\\COM1\\" );
    ( "file:///%00/bad/path/XABcAD8AXABWAG8AbAB1AG0AZQB7ADAAMAAwADAAMAAwADAAMAAtADAAMAAwADAALQAwADAAMAAwAC0AMAAwADAAMAAtADAAMAAwADAAMAAwADAAMAAwADAAMAAwAH0AXABmAGkAbABlAC4AcgBzAA",
      Windows,
      Round_trip "\\\\?\\Volume{00000000-0000-0000-0000-000000000000}\\file.rs" );
    ("file:///C:/a%3Fb", Windows, Round_trip "C:\\a?b");
    ("file:///C:/a*b", Windows, Round_trip "C:\\a*b");
    ("file:///C:/trailing.", Windows, Round_trip "C:\\trailing.");
    ("file:///C:/trailing%20", Windows, Round_trip "C:\\trailing ");
    ("file:///C:/control-%01", Windows, Round_trip "C:\\control-\x01");
    ("file:///C:/file.txt:stream", Windows, Round_trip "C:\\file.txt:stream");
    ( "file://server/sh%3Fare/file.rs",
      Windows,
      Round_trip "\\\\server\\sh?are\\file.rs" );
    ( "file:///tmp/non-utf8-%FF",
      Posix,
      Render_only ("/tmp/non-utf8-" ^ replacement) );
    ( "file:///tmp/non-utf8-%A0",
      Posix,
      Render_only ("/tmp/non-utf8-" ^ replacement) );
    ("file:///tmp/a%2Fb", Posix, Render_only "/tmp/a/b");
    ("file:///C:/a%2Fb", Windows, Render_only "C:\\a/b");
    ("file:///C:/a%5Cb", Windows, Render_only "C:\\a\\b");
    ("file://server/share/file.txt", Posix, Reject_incompatible);
    ("file://server/share/file.rs", Posix, Reject_incompatible);
    ("file:///usr/local/file.txt", Windows, Reject_incompatible);
    ("file:///home/alice/file.rs", Windows, Reject_incompatible);
    ("file://server/", Windows, Reject_incompatible);
    ("file:///_:/path", Windows, Reject_incompatible);
    ("file:///%00/bad/path/YQ", Posix, Reject_opaque);
    ( "file:///%00/bad/path/L3RtcC9udWxsLQAt_y1ieXRl",
      Windows,
      Reject_opaque ) ]

let checks_api =
  [
    ( "renders_native_paths_from_shared_cases",
      List.for_all
        (fun (uri, convention, expected) ->
          let path = must uri in
          let actual = legacy_app_path_string_from_path_uri path convention in
          let matches =
            match (actual, expected) with
            | Ok rendered, (Round_trip s | Render_only s) ->
                laps_value rendered = s
                && legacy_app_path_string_infer_absolute_path_convention rendered
                   = Some convention
            | Error (Laps_opaque_fallback { path = p }), Reject_opaque ->
                p = str path
            | Error
                (Laps_incompatible_convention
                   { path = p; convention = c }),
              Reject_incompatible ->
                p = str path && c = convention
            | _ -> false
          in
          matches
          &&
          match expected with
          | Round_trip rendered -> (
              match json_unstring (json_string rendered) with
              | None -> false
              | Some raw -> (
                  match
                    legacy_app_path_string_to_path_uri (laps raw) convention
                  with
                  | Error _ -> false
                  | Ok reparsed ->
                      eq reparsed path
                      && laps_render reparsed convention = Ok rendered))
          | _ -> true)
        render_cases );
    ( "relative_api_path_serializes_and_deserializes_unchanged",
      List.for_all
        (fun raw ->
          match json_unstring (json_string raw) with
          | Some s -> laps_value (laps s) = raw && json_string s = json_string raw
          | None -> false)
        [ "."; "subdir"; "subdir/file.rs" ] );
    ( "relative_api_path_is_invalid_when_converted_to_a_path_uri",
      let path = laps "subdir" in
      legacy_app_path_string_infer_absolute_path_convention path = None
      && legacy_app_path_string_to_path_uri path Posix
         = Error
             (Laps_invalid_native_path
                { path = "subdir"; convention = Some Posix })
      (* TryFrom to PathUri / AbsolutePathBuf share the
         inferred-convention entry, which is None here. *)
      && legacy_app_path_string_to_inferred_path_uri path = None );
    ( "other_non_absolute_api_paths_cannot_be_converted_to_path_uris",
      List.for_all
        (fun (raw, convention) ->
          let path = laps raw in
          legacy_app_path_string_infer_absolute_path_convention path = None
          && legacy_app_path_string_to_path_uri path convention
             = Error
                 (Laps_invalid_native_path
                    { path = raw; convention = Some convention }))
        [ ("workspace\\file.rs", Windows); ("C:file.rs", Windows) ] );
    ( "infers_absolute_path_conventions_from_api_text",
      List.for_all
        (fun (raw, expected) ->
          legacy_app_path_string_infer_absolute_path_convention (laps raw)
          = expected)
        [ ("C:\\workspace\\file.rs", Some Windows);
          ("c:/workspace/file.rs", Some Windows);
          ("\\\\server\\share\\file.rs", Some Windows);
          ("\\\\?\\C:\\workspace\\file.rs", Some Windows);
          ("\\\\.\\COM1", Some Windows);
          ("/workspace/file.rs", Some Posix);
          ("/C:/workspace/file.rs", Some Posix);
          ("//server/share/file.rs", Some Windows);
          ("", None);
          (".", None);
          ("subdir/file.rs", None);
          ("subdir\\file.rs", None);
          ("C:file.rs", None);
          ("\\rooted-without-drive", None) ] );
    ( "converts_absolute_api_paths_using_the_inferred_convention",
      List.for_all
        (fun (raw, convention, expected_uri) ->
          let path = laps raw in
          (match legacy_app_path_string_to_inferred_path_uri path with
           | Some u -> eq u (must expected_uri)
           | None -> false)
          && legacy_app_path_string_render_for_ui path = raw
          &&
          match
            ( legacy_app_path_string_to_inferred_path_uri path,
              legacy_app_path_string_to_path_uri path convention )
          with
          | Some a, Ok b -> eq a b
          | _ -> false)
        [ ("C:\\workspace\\file.rs", Windows, "file:///C:/workspace/file.rs");
          ("/workspace/file.rs", Posix, "file:///workspace/file.rs");
          ( "/workspace/.\t./logo\r\n%09.png",
            Posix,
            "file:///workspace/.%09./logo%0D%0A%2509.png" ) ] );
    ( "resolves_legacy_paths_against_executor_context",
      List.for_all
        (fun (cwd, path, home, expected) ->
          match
            legacy_app_path_string_resolve_against (laps path) (must cwd)
              (Option.map must home)
          with
          | Ok u -> eq u (must expected)
          | Error _ -> false)
        [ ( "file:///workspace",
            "relative.txt",
            None,
            "file:///workspace/relative.txt" );
          ("file:///C:/workspace", "/Windows", None, "file:///C:/Windows");
          ( "file:///C:/workspace",
            "//server/share/file.txt",
            None,
            "file://server/share/file.txt" );
          ( "file:///workspace",
            "~//notes",
            Some "file:///home/executor",
            "file:///home/executor/notes" );
          ( "file:///C:/workspace",
            "~\\\\notes",
            Some "file:///C:/Users/executor",
            "file:///C:/Users/executor/notes" ) ] );
    ( "rejects_legacy_paths_without_executor_context",
      let cwd = must "file:///workspace" in
      legacy_app_path_string_resolve_against (laps "C:\\\\tmp") cwd None
      = Error
          (Laps_mismatched_convention
             { path = "C:\\\\tmp";
               path_convention = Windows;
               cwd = str cwd;
               convention = Posix })
      && legacy_app_path_string_resolve_against (laps "~/secret") cwd None
         = Error (Laps_missing_home_directory { path = "~/secret" }) );
    ( "ambiguous_absolute_api_paths_preserve_their_inferred_convention",
      List.for_all
        (fun (raw, convention) ->
          let path = laps raw in
          match legacy_app_path_string_to_inferred_path_uri path with
          | None -> false
          | Some uri ->
              infer_path_convention uri = Some convention
              && laps_value (legacy_app_path_string_of_path_uri uri) = raw)
        [ ("/C:/secret", Posix); ("\\\\localhost\\share", Windows) ] );
    ( "converts_native_api_path_to_inferred_absolute_path",
      let raw = "/workspace/file.rs" in
      (match legacy_app_path_string_to_inferred_path_uri (laps raw) with
       | Some uri -> to_abs_path uri = Ok raw
       | None -> false)
      && laps_to_uri_eq raw Posix "file:///workspace/file.rs" );
    ( "foreign_absolute_syntax_deserializes_without_host_interpretation",
      List.for_all
        (fun (raw, convention) ->
          match json_unstring (json_string raw) with
          | None -> false
          | Some s ->
              laps_value (laps s) = raw
              && legacy_app_path_string_infer_absolute_path_convention (laps s)
                 = Some convention)
        [ ("C:\\workspace\\file.rs", Windows); ("/workspace/file.rs", Posix) ] );
    ( "from_path_preserves_foreign_absolute_path_for_uri_conversion",
      (* from_path on this POSIX host keeps the foreign text. *)
      match
        legacy_app_path_string_to_inferred_path_uri (laps "C:\\Users\\openai\\share")
      with
      | Some uri -> eq uri (must "file:///C:/Users/openai/share")
      | None -> false );
    ( "renders_an_absolute_path_using_the_host_convention",
      let native = "/workspace/a file.rs" in
      laps_value (legacy_app_path_string_of_path_uri (from_abs_path native))
      = native );
    ( "renders_native_non_unicode_windows_fallback_lossily",
      let bytes = "C\x00:\x00\\\x00b\x00a\x00d\x00\\\x00\x00\xD8" in
      let path = from_opaque_path_bytes bytes in
      laps_render path Windows = Ok ("C:\\bad\\" ^ replacement)
      && legacy_app_path_string_from_path_uri path Posix
         = Error (Laps_opaque_fallback { path = str path }) );
    ( "serializes_and_deserializes_as_a_string",
      let path = must "file:///workspace/src/lib.rs" in
      match laps_render path Posix with
      | Error _ -> false
      | Ok rendered ->
          json_string rendered = "\"/workspace/src/lib.rs\""
          && json_unstring (json_string rendered) = Some rendered );
    ( "inferred_unc_paths_accept_forward_and_mixed_slashes_on_every_host",
      List.for_all
        (fun raw ->
          let path = laps raw in
          match
            ( legacy_app_path_string_to_path_uri path Windows,
              legacy_app_path_string_to_inferred_path_uri path )
          with
          | Ok expected, Some inferred ->
              eq inferred expected
              && infer_path_convention inferred = Some Windows
              && parse_eq (str inferred) (str inferred)
          | _ -> false)
        [ "//server/share/project";
          "//server/share\\project";
          "/\\server/share/project";
          "\\/server/share/project";
          "\\\\server\\share\\project";
          "//wsl.localhost/Ubuntu/home/user/project";
          "//127.0.0.1/c$/project";
          "//LOCALHOST/c$/project";
          "//?/C:/project" ]
      &&
      match
        legacy_app_path_string_to_inferred_path_uri
          (laps "//server/share/project")
      with
      | Some slash -> eq slash (must "file://server/share/project")
      | None -> false );
    ( "double_slash_posix_paths_require_an_explicit_convention",
      let path = laps "//server/share/project" in
      laps_to_uri_eq "//server/share/project" Posix
        "file:///server/share/project"
      && (match
            legacy_app_path_string_resolve_against path
              (must "file:///workspace") None
          with
          | Error (Laps_mismatched_convention _) -> true
          | _ -> false)
      && List.for_all
           (fun raw ->
             legacy_app_path_string_to_inferred_path_uri (laps raw) = None)
           [ "//"; "//server"; "//server/"; "///server/share" ] );
    ( "exact_native_text_preserves_file_identity",
      List.for_all
        (fun (raw, expected) ->
          let path = must raw in
          match infer_path_convention path with
          | None -> false
          | Some convention ->
              Option.map laps_value
                (legacy_app_path_string_from_path_uri_exact path convention)
              = expected)
        [ ("file:///work/%28report%29", Some "/work/(report)");
          ("file:///work/%EF%BF%BD", Some ("/work/" ^ replacement));
          ("file:///work/%FE", None);
          ("file:///work/a%2Fb", None);
          ("file://server/share/a%20b", Some "\\\\server\\share\\a b") ] );
  ]

(* ---------- config_path_tests.rs ---------- *)

let resolve_config input convention base home =
  E.resolve_config_path input convention base home

let checks_config =
  [
    ( "configuration_paths_resolve_with_the_supplied_platform_and_home",
      List.for_all
        (fun (convention, base, home, input, expected, expected_uri) ->
          let base = must base and home = must home in
          (match
             E.resolve_config_path_uri input convention (Some base) (Some home)
           with
           | Ok u -> eq u (must expected_uri)
           | Error _ -> false)
          && resolve_config input convention (Some base) (Some home)
             = Ok expected
          && ((String.length input > 0
               && (input.[0] = '.' || input.[0] = '\\')
               && not (starts_with ~prefix:"\\\\" input))
              || resolve_config input convention None (Some home)
                 = Ok expected))
        [ ( Posix,
            "file:///work/project",
            "file:///home/user",
            "~/a b/\xE9\x9B\xAA%/",
            "/home/user/a b/\xE9\x9B\xAA%",
            "file:///home/user/a%20b/%E9%9B%AA%25" );
          (Posix, "file:///work/project", "file:///home/user", "/", "/", "file:///");
          ( Windows,
            "file:///C:/work/project",
            "file:///C:/Users/user",
            "..\\private\\",
            "C:\\work\\private",
            "file:///C:/work/private" );
          ( Windows,
            "file:///C:/work/project",
            "file:///C:/Users/user",
            "d:\\private\\*.env\\",
            "D:\\private\\*.env",
            "file:///D:/private/*.env" );
          ( Windows,
            "file:///C:/work/project",
            "file:///C:/Users/user",
            "D:\\",
            "D:\\",
            "file:///D:" );
          ( Windows,
            "file:///C:/work/project",
            "file:///C:/Users/user",
            "~\\a b\\\xE9\x9B\xAA%\\",
            "C:\\Users\\user\\a b\\\xE9\x9B\xAA%",
            "file:///C:/Users/user/a%20b/%E9%9B%AA%25" );
          ( Windows,
            "file:///C:/work",
            "file:///C:/Users/user",
            "\\\\SERVER\\Share\\private\\*.env\\",
            "\\\\server\\Share\\private\\*.env",
            "file://server/Share/private/*.env" );
          ( Windows,
            "file:///C:/work",
            "file:///C:/Users/user",
            "\\\\server\\share",
            "\\\\server\\share\\",
            "file://server/share" ) ] );
    ( "configuration_paths_reject_ambiguous_or_lossy_denials",
      List.for_all
        (fun (convention, base) ->
          is_err (E.validate_config_path (must base) convention))
        [ (Posix, "file:///base/%FF");
          (Posix, "file:///base/encoded%2Fname");
          (Posix, "file:///C:/base");
          (Windows, "file:///base");
          (Windows, "file:///C:/encoded%5Cname");
          (Windows, "file:///C:/%FF");
          (Windows, "file:///C:/base/a:b") ]
      &&
      let base = must "file:///base" in
      let opaque = from_opaque_path_bytes "/base" in
      List.for_all
        (fun input -> is_err (resolve_config input Posix (Some base) None))
        [ "nul\x00"; "nul\x00/../private"; "/nul\x00"; "~/private" ]
      && is_err (resolve_config "child" Posix (Some opaque) None)
      && List.for_all
           (fun input -> is_err (resolve_config input Windows None None))
           [ "\\\\server\\.\\private";
             "\\\\server\\..\\private";
             "\\\\.\\COM1";
             "C:\\private\\file:stream";
             "C:\\base\\a:b\\..\\private" ]
      &&
      let home = must "file:///C:/Users/user" in
      List.for_all
        (fun input ->
          is_err (resolve_config input Windows (Some home) (Some home)))
        [ "C:";
          "~/\\private";
          "~\\/private";
          "\\\\0x7f000001\\share\\private";
          "\\\\b\xC3\xBCcher\\share\\private" ]
      && resolve_config "/private" Posix (Some opaque) (Some opaque)
         = Ok "/private" );
    ( "glob_resolution_rejects_metacharacters_in_used_directory_facts",
      List.for_all
        (fun (convention, prefix, separator) ->
          let clean =
            match
              legacy_app_path_string_to_path_uri (laps (prefix ^ "sam"))
                convention
            with
            | Ok u -> u
            | Error _ -> must "file:///"
          in
          List.for_all
            (fun name ->
              let directory =
                match
                  legacy_app_path_string_to_path_uri
                    (laps (prefix ^ name)) convention
                with
                | Ok u -> u
                | Error _ -> must "file:///"
              in
              let absolute = prefix ^ "ordinary" ^ separator ^ "*.key" in
              let literal =
                prefix ^ name ^ separator ^ "private" ^ separator ^ "key"
              in
              List.for_all
                (fun (input, base, home, expected) ->
                  Result.to_option
                    (resolve_config input convention (Some base) home)
                  = expected)
                [ ("private/*.key", directory, None, None);
                  ("~/private/*.key", clean, Some directory, None);
                  ("private/key", directory, None, Some literal);
                  (absolute, directory, Some directory, Some absolute) ])
            [ "sam[1]"; "sam{1,2}" ]
          && resolve_config "~/private/*.key" convention (Some clean)
               (Some clean)
             = Ok (prefix ^ "sam" ^ separator ^ "private" ^ separator ^ "*.key"))
        [ (Posix, "/home/", "/"); (Windows, "C:\\Users\\", "\\") ] );
    ( "glob_directory_validation_rejects_posix_escape_characters",
      match
        legacy_app_path_string_to_path_uri (laps "/home/sam\\name") Posix
      with
      | Error _ -> false
      | Ok directory -> is_err (E.validate_glob_directory directory Posix) );
  ]

(* ---------- environment_path_uri_tests.rs / platform_tests.rs ---------- *)

let env_of_string = environment_path_uri_of_string

let checks_environment_platform =
  [
    ( "registered_files_round_trip_without_using_the_readers_platform",
      (* The JsonSchema is a plain string schema; serialization
         is the env:// reference string. *)
      List.for_all
        (fun (file, suffix) ->
          match env_of_string ("ENV://BUILD" ^ suffix) with
          | Error _ -> false
          | Ok reference ->
              environment_path_uri_environment_id reference = "build"
              && str (environment_path_uri_path reference) = file
              && json_string (environment_path_uri_to_string reference)
                 = json_string ("env://build" ^ suffix)
              &&
              match
                json_unstring
                  (json_string (environment_path_uri_to_string reference))
              with
              | Some s -> (
                  match env_of_string s with
                  | Ok again ->
                      environment_path_uri_to_string again
                      = environment_path_uri_to_string reference
                  | Error _ -> false)
              | None -> false)
        [ ("file:///", "/");
          ("file:///work/a%23%25", "/work/a%23%25");
          ("file:///D:/a%20b", "/D:/a%20b");
          ("file:///C%7C/work", "/C%7C/work");
          ("file:///C:/work/NUL.txt", "/C:/work/NUL.txt");
          ("file:///C:/log:notes", "/C:/log:notes");
          ("file://server/pipe/a", "//server/pipe/a");
          ("file://server/share/pipe/a", "//server/share/pipe/a");
          ("file:///work/%FF", "/work/%FF") ] );
    ( "registrations_and_chat_names_are_distinct",
      let path = must "file:///a" in
      List.for_all
        (fun id -> is_err (environment_path_uri_new id path))
        [ "Build"; "env731"; "env0001"; "r"; "a/b"; "-x"; "x.y"; "" ]
      && is_err (env_of_string "env://env731/a")
      && (match parse_environment_path "env://ENV731/a" with
          | Ok (Owner_alias _, _) -> true
          | _ -> false)
      && is_err (parse_environment_path "env://env0731/a") );
    ( "file_readers_check_the_target_not_the_routing_host",
      let cwd = registered_path_new "build" (must "file:///C:/work") in
      registered_path_resolve_uri cwd "log:notes" = None
      && List.for_all
           (fun suffix ->
             let link = "env://local" ^ suffix in
             match env_of_string link with
             | Error _ -> false
             | Ok saved ->
                 is_err (check_file_link_target (environment_path_uri_path saved))
                 && is_err (parse_environment_path link)
                 && is_err (parse_environment_path ("env://env731" ^ suffix)))
           [ "/C:/%4EUL.txt";
             "/C:/log%3Anotes";
             "//server/PiPe/a";
             "//server/IPC$/a" ]
      && List.for_all
           (fun suffix ->
             let link = "env://build" ^ suffix in
             match (env_of_string link, parse_environment_path link) with
             | Ok saved, Ok (_, path) ->
                 eq (environment_path_uri_path saved) path
             | _ -> false)
           [ "/work/log:notes"; "/C:/NUL/report"; "//server/share/NUL.txt" ] );
    ( "reject_ambiguous_or_malformed_references_before_url_normalization",
      List.for_all
        (fun suffix -> is_err (env_of_string ("env://build" ^ suffix)))
        [ "/%2e./x";
          "/a%2Fb";
          "/a%zz";
          "/C|/a";
          "//1/share";
          "//server//file";
          "//server/";
          "/C:/a%5Cb";
          "/file/" ] );
    ( "windows_roots_have_one_spelling",
      match env_of_string "env://build/C:" with
      | Error _ -> false
      | Ok root ->
          environment_path_uri_to_string root = "env://build/C:/"
          && (match environment_path_uri_new "build" (must "file:///C:") with
              | Ok u ->
                  environment_path_uri_to_string u
                  = environment_path_uri_to_string root
              | Error _ -> false)
          &&
          (match env_of_string "env://build//server/share" with
           | Ok share ->
               environment_path_uri_to_string share
               = "env://build//server/share/"
           | Error _ -> false) );
    ( "equivalent_paths_have_one_file_key",
      (match
         ( environment_path_uri_new "build" (must "file:///work/a%FF"),
           env_of_string "env://build/work//%61%ff" )
       with
       | Ok key, Ok link ->
           environment_path_uri_to_string link
           = environment_path_uri_to_string key
           && environment_path_uri_to_string link = "env://build/work/a%FF"
       | _ -> false)
      &&
      match
        environment_path_uri_new "build" (must "file:///work/100%")
      with
      | Ok link -> environment_path_uri_to_string link = "env://build/work/100%25"
      | Error _ -> false );
    ( "platform_metadata_preserves_missing_and_unrecognized_values",
      List.for_all
        (fun (metadata, expected) ->
          platform_of_platform_os metadata = expected)
        [ (Some "linux", Platform_linux);
          (Some "macos", Platform_macos);
          (Some "windows", Platform_windows);
          (None, Platform_unknown);
          (Some "freebsd", Platform_unknown);
          (Some "Windows", Platform_unknown);
          (Some "", Platform_unknown) ] );
    ( "path_convention_is_derived_from_platform",
      List.for_all
        (fun (platform, expected) ->
          platform_path_convention platform = expected)
        [ (Platform_linux, Some Posix);
          (Platform_macos, Some Posix);
          (Platform_windows, Some Windows);
          (Platform_unknown, None) ] );
    ( "native_platform_matches_current_process_metadata",
      platform_native = platform_of_platform_os (Some "linux") );
  ]

let checks =
  checks_construction @ checks_fallback_parse @ checks_join @ checks_api
  @ checks_config @ checks_environment_platform

let check_count = List.length checks
