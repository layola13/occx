(* Cli unit-test surface, ninth executable-pinning round
   (2026-12-26; upstream 52baeae).  Cluster: desktop_app mac.rs
   8/8 + windows.rs 5/5, doctor/desktop macos_security_tests
   3/3 + windows_security_tests 5/5 -- the platform-gated
   residual whose semantics are pure classification / parsing
   plus classified process outcomes at the codesign / spctl /
   wevtutil seams (production transcription in
   Codex_cli_desktop_platform_security).

   Registry (cli line only, no cross-track sum):
   - Denominator 447; pinned before: 366; remaining was 81.
   - This round: +21 pinned executably.  Cumulative pinned:
     387 of 447.  Remaining: 60.
   - Blocked, not fake-pinned, in cluster: doctor
     windows_dev_drive 1 (real DeviceIoControl volume flags on a
     Windows host, platform), pid_tracker list/tracker 3 (macOS
     kqueue), arg0 windows 4, main windows-update 1 (platform).
   - Lion classes: A pure semantics (deep-link encoding, verbatim
     display path, hdiutil mount parse, gatekeeper/XProtect/
     Defender/AppLocker/CodeIntegrity classification, trusted
     executable targeting, bounded redacted evidence), B mock-IO
     at the codesign/open/wevtutil process seams with real
     filesystem app-bundle fixtures for bundle discovery.
   - Fail-open sweep: unsigned and wrong-team apps are refused
     and never reach the open runner; classic ChatGPT bundle is
     ignored; unavailable security readers warn instead of
     reporting clean; untrusted ChatGPT.exe paths are not
     reported; raw event fields never reach rendered evidence.
   - Parameter differentials pinned alongside: ChatGPT-before-
     Codex and classic-then-Codex discovery order, codesign
     success vs unsigned vs ad-hoc vs spawn failure, gatekeeper
     accepted vs rejected vs unavailable vs truncated, audit vs
     block per channel, defender allow vs quarantine vs remove,
     trusted package vs evil lookalike paths, incomplete vs
     complete channel coverage.

   Assertions are upstream input -> output/status/error
   semantics 1:1, never loosened. *)

open Codex_cli_parse

module P = Desktop_platform_security
module Doc = Doctor

let contains hay needle =
  let n = String.length needle and h = String.length hay in
  let rec go i = i + n <= h && (String.sub hay i n = needle || go (i + 1)) in
  n = 0 || go 0

let temp_dir () =
  let base = Filename.get_temp_dir_name () in
  let rec go attempt =
    let path =
      Printf.sprintf "%s/occx-ut9-cli-%d-%d" base (Unix.getpid ()) attempt
    in
    try
      Unix.mkdir path 0o700;
      path
    with Unix.Unix_error (Unix.EEXIST, _, _) -> go (attempt + 1)
  in
  go 0

let rec remove_tree path =
  if Sys.file_exists path then
    if Sys.is_directory path then (
      Array.iter
        (fun entry -> remove_tree (Filename.concat path entry))
        (Sys.readdir path);
      Unix.rmdir path)
    else Sys.remove path

let mkdir_all path =
  let rec go p =
    if p = "" || p = "/" || Sys.file_exists p then ()
    else (
      go (Filename.dirname p);
      try Unix.mkdir p 0o777 with Unix.Unix_error (Unix.EEXIST, _, _) -> ())
  in
  go path

let write_app_bundle app_path bundle_identifier =
  let contents = Filename.concat app_path "Contents" in
  mkdir_all contents;
  let oc = open_out_bin (Filename.concat contents "Info.plist") in
  output_string oc
    (Printf.sprintf
       "<?xml version=\"1.0\"?><plist version=\"1.0\"><dict><key>CFBundleIdentifier</key><string>%s</string></dict></plist>"
       bundle_identifier);
  close_out oc

let output ~success ~stdout ~stderr : P.process_output =
  {
    P.status_success = success;
    status_display = (if success then "exit status: 0" else "exit status: 1");
    stdout;
    stderr;
  }

let probes () =
  let results = ref [] in
  let add name ok = results := (name, ok) :: !results in

  (* ---- desktop_app/mac.rs bundle discovery (real fixtures) ---- *)

  add "finds_chatgpt_app_with_codex_bundle_identifier"
    (let dir = temp_dir () in
     let app = Filename.concat dir "ChatGPT.app" in
     write_app_bundle app "com.openai.codex";
     let found = P.find_existing_codex_app_path [ dir ] in
     (* differential: no bundle at all finds nothing *)
     let empty = temp_dir () in
     let none_found = P.find_existing_codex_app_path [ empty ] in
     remove_tree dir;
     remove_tree empty;
     found = Some app && none_found = None);

  add "ignores_classic_chatgpt_app"
    (let dir = temp_dir () in
     write_app_bundle (Filename.concat dir "ChatGPT.app") "com.openai.chat";
     let codex_app = Filename.concat dir "Codex.app" in
     write_app_bundle codex_app "com.openai.codex";
     let found = P.find_existing_codex_app_path [ dir ] in
     (* differential: classic bundle alone is not a Codex app *)
     let dir2 = temp_dir () in
     write_app_bundle (Filename.concat dir2 "ChatGPT.app") "com.openai.chat";
     write_app_bundle (Filename.concat dir2 "Codex.app") "com.example.other";
     let none_found = P.find_existing_codex_app_path [ dir2 ] in
     remove_tree dir;
     remove_tree dir2;
     found = Some codex_app && none_found = None);

  (* ---- desktop_app/mac.rs signature verification (codesign seam) ---- *)

  add "rejects_unsigned_app_with_codex_bundle_identifier"
    (let unsigned =
       P.verify_codex_app_bundle_of_output "/Applications/Codex.app"
         (Some
            (output ~success:false ~stdout:""
               ~stderr:"/Applications/Codex.app: code object is not signed at all"))
     in
     (* differential: a satisfying signature verifies, and a spawn
        failure is the context error, never a silent pass *)
     let signed =
       P.verify_codex_app_bundle_of_output "/Applications/Codex.app"
         (Some (output ~success:true ~stdout:"" ~stderr:""))
     in
     let spawn_failed =
       P.verify_codex_app_bundle_of_output "/Applications/Codex.app" None
     in
     (match unsigned with
      | Error msg -> contains msg "failed OpenAI signature verification"
      | Ok () -> false)
     && signed = Ok ()
     && spawn_failed = Error "failed to verify Desktop app signature"
     && P.codesign_argv "/Applications/Codex.app"
        = [
            "/usr/bin/codesign";
            "--verify";
            "--deep";
            "--strict";
            "-R=identifier \"com.openai.codex\" and anchor apple generic \
             and certificate leaf[subject.OU] = \"2DC432GLL2\"";
            "/Applications/Codex.app";
          ]);

  add "rejects_valid_signature_without_openai_signing_identity"
    (let adhoc =
       P.verify_codex_app_bundle_of_output "/Applications/Codex.app"
         (Some
            (output ~success:false ~stdout:""
               ~stderr:
                 "/Applications/Codex.app: does not satisfy its designated Requirement"))
     in
     match adhoc with
     | Error msg ->
         contains msg "failed OpenAI signature verification"
         && contains msg "team 2DC432GLL2"
         && contains msg "bundle com.openai.codex"
     | Ok () -> false);

  add "refuses_to_launch_unsigned_existing_codex_app"
    (let opened = ref false in
     let emitted = ref [] in
     let result =
       P.open_codex_app_with
         ~verify:(fun app ->
           P.verify_codex_app_bundle_of_output app
             (Some
                (output ~success:false ~stdout:""
                   ~stderr:"code object is not signed at all")))
         ~open_runner:(fun _ _ ->
           opened := true;
           Some (output ~success:true ~stdout:"" ~stderr:""))
         ~emit:(fun line -> emitted := line :: !emitted)
         "/Applications/Codex.app" "/tmp/workspace"
     in
     (* differential: verified app launches with the deep link, and
        an open failure propagates its exact wording *)
     let launched_url = ref "" in
     let launched =
       P.open_codex_app_with ~verify:(fun _ -> Ok ())
         ~open_runner:(fun _ url ->
           launched_url := url;
           Some (output ~success:true ~stdout:"" ~stderr:""))
         ~emit:(fun _ -> ()) "/Applications/Codex.app" "/tmp/workspace"
     in
     let open_failed =
       P.open_codex_app_with ~verify:(fun _ -> Ok ())
         ~open_runner:(fun _ _ ->
           Some (output ~success:false ~stdout:"" ~stderr:""))
         ~emit:(fun _ -> ()) "/Applications/Codex.app" "/tmp/workspace"
     in
     (match result with
      | Error msg -> contains msg "failed OpenAI signature verification"
      | Ok () -> false)
     && not !opened
     && !emitted = []
     && launched = Ok ()
     && !launched_url = "codex://threads/new?path=%2Ftmp%2Fworkspace"
     && (match open_failed with
         | Error msg ->
             msg
             = "`open -a /Applications/Codex.app \
                codex://threads/new?path=%2Ftmp%2Fworkspace` exited with \
                exit status: 1"
         | Ok () -> false));

  add "parses_mount_point_from_tab_separated_hdiutil_output"
    (P.parse_hdiutil_attach_mount_point
       "/dev/disk2s1\tApple_HFS\tCodex\t/Volumes/Codex\n"
     = Some "/Volumes/Codex"
     (* differentials: no volume line, and the whitespace form *)
     && P.parse_hdiutil_attach_mount_point "/dev/disk2s1\tApple_HFS\tCodex\n"
        = None
     && P.parse_hdiutil_attach_mount_point
          "/dev/disk2s1 Apple_HFS /Volumes/Codex\n"
        = Some "/Volumes/Codex");

  add "parses_mount_point_with_spaces"
    (P.parse_hdiutil_attach_mount_point
       "/dev/disk2s1\tApple_HFS\tCodex Installer\t/Volumes/Codex Installer\n"
     = Some "/Volumes/Codex Installer");

  add "codex_new_thread_url_encodes_workspace_path"
    (P.codex_new_thread_url "/tmp/codex workspace/#1"
     = "codex://threads/new?path=%2Ftmp%2Fcodex+workspace%2F%231"
     (* form_urlencoded differentials: unreserved set passes,
        '~' and '+' are percent-encoded, space is '+' *)
     && P.form_urlencode "a*b-c.d_e f~g+h" = "a*b-c.d_e+f%7Eg%2Bh");

  (* ---- desktop_app/windows.rs ---- *)

  add "display_workspace_path_removes_windows_extended_prefix"
    (P.display_workspace_path "\\\\?\\C:\\Users\\fcoury\\code\\codex"
     = "C:\\Users\\fcoury\\code\\codex");

  add "display_workspace_path_preserves_unc_prefix"
    (P.display_workspace_path "\\\\?\\UNC\\server\\share\\codex"
     = "\\\\server\\share\\codex"
     (* differential: a plain UNC path is left alone *)
     && P.display_workspace_path "\\\\server\\share\\codex"
        = "\\\\server\\share\\codex");

  add "display_workspace_path_leaves_regular_paths_unchanged"
    (P.display_workspace_path "C:\\Users\\fcoury\\code\\codex"
     = "C:\\Users\\fcoury\\code\\codex");

  add "codex_new_thread_url_encodes_windows_workspace_path"
    (P.codex_new_thread_url "C:\\Users\\akuma\\repos\\koba"
     = "codex://threads/new?path=C%3A%5CUsers%5Cakuma%5Crepos%5Ckoba");

  add "codex_new_thread_url_preserves_verbatim_workspace_path"
    (P.codex_new_thread_url "\\\\?\\C:\\Users\\akuma\\repos\\koba"
     = "codex://threads/new?path=%5C%5C%3F%5CC%3A%5CUsers%5Cakuma%5Crepos%5Ckoba"
     (* install-detection differentials at the powershell seam:
        spawn failure errors, failed query is not-installed,
        empty AppID is not-installed *)
     && P.windows_app_installed_of_output None
        = Error "failed to invoke `powershell.exe`"
     && P.windows_app_installed_of_output
          (Some (output ~success:false ~stdout:"OpenAI.Codex_x!App" ~stderr:""))
        = Ok false
     && P.windows_app_installed_of_output
          (Some (output ~success:true ~stdout:"  \n" ~stderr:""))
        = Ok false
     && P.windows_app_installed_of_output
          (Some (output ~success:true ~stdout:"OpenAI.Codex_x!App\n" ~stderr:""))
        = Ok true);

  (* ---- doctor/desktop/macos_security_tests.rs ---- *)

  add "only_matching_enforced_apple_security_events_are_failures"
    (let cases =
       [
         ("denied com.openai.codex", P.Mac_blocked);
         ( "denied /Applications/Codex.app/Contents/MacOS/Codex",
           P.Mac_blocked );
         ("malware detected ChatGPT.app", P.Mac_malware);
         ("audit token blocked ChatGPT.app", P.Mac_blocked);
         ("audit token XP_MALWARE_DETECTED ChatGPT.app", P.Mac_malware);
         ("XP_MALWARE_REMEDIATED ChatGPT.app", P.Mac_malware);
         ("denied .plugin-appserver", P.Mac_blocked);
         ("audit would block ChatGPT.app", P.Mac_audit);
         ("OSStatus 100024 ChatGPT.app", P.Mac_exhausted);
         ("not blocked ChatGPT.app", P.Mac_clear);
         ("denied EMFILE com.example.other", P.Mac_clear);
         ("EMFILE\nmalware detected ChatGPT.app", P.Mac_malware);
       ]
     in
     List.for_all
       (fun (event, expected) -> P.classify_security_events event = expected)
       cases
     (* differentials: not-denied skip, audit-only line, no event *)
     && P.classify_security_events "not denied ChatGPT.app" = P.Mac_clear
     && P.classify_security_events "audit ChatGPT.app" = P.Mac_audit
     && P.classify_security_events "" = P.Mac_clear);

  add "gatekeeper_failures_require_actionable_security_evidence"
    (let classify message =
       P.classify_gatekeeper
         (Some (output ~success:false ~stdout:"" ~stderr:message))
     in
     classify "ChatGPT.app: rejected" = P.Mac_blocked
     && classify "operation not permitted" = P.Mac_unavailable
     (* differentials: accepted is Clear, missing/truncated output
        is Unavailable even when it would otherwise classify *)
     && P.classify_gatekeeper
          (Some (output ~success:true ~stdout:"accepted" ~stderr:""))
        = P.Mac_clear
     && P.classify_gatekeeper None = P.Mac_unavailable
     && P.classify_gatekeeper
          (Some
             (output ~success:false
                ~stdout:(String.make (P.macos_max_output_bytes + 1) 'x')
                ~stderr:"rejected"))
        = P.Mac_unavailable
     && classify "no usable signature" = P.Mac_blocked);

  add "exhaustion_and_unavailable_history_have_actionable_warnings"
    (let check_for events = P.macos_enforcement_check P.Mac_clear events in
     let exhausted = check_for P.Mac_exhausted in
     let unavailable = check_for P.Mac_unavailable in
     exhausted.Doc.status = Doc.Warning
     && (match exhausted.Doc.remediation with
         | Some remedy -> contains remedy "restart"
         | None -> false)
     && unavailable.Doc.status = Doc.Warning
     && (match unavailable.Doc.remediation with
         | Some remedy -> contains remedy "unified security logs"
         | None -> false)
     (* differentials: malware/gatekeeper/event blocks fail, audit
        warns, all-clear is Ok with the gatekeeper detail *)
     && (P.macos_enforcement_check P.Mac_clear P.Mac_malware).Doc.status
        = Doc.Fail
     && (P.macos_enforcement_check P.Mac_blocked P.Mac_clear).Doc.status
        = Doc.Fail
     && (P.macos_enforcement_check P.Mac_clear P.Mac_blocked).Doc.status
        = Doc.Fail
     && (P.macos_enforcement_check P.Mac_clear P.Mac_audit).Doc.status
        = Doc.Warning
     && (P.macos_enforcement_check P.Mac_unavailable P.Mac_clear).Doc.status
        = Doc.Warning
     && (let ok = P.macos_enforcement_check P.Mac_clear P.Mac_clear in
         ok.Doc.status = Doc.Ok_status
         && ok.Doc.details = [ "gatekeeper: accepted" ]
         && ok.Doc.id = "desktop.security.enforcement"
         && ok.Doc.category = "desktop"));

  (* ---- doctor/desktop/windows_security_tests.rs ---- *)

  let fixture id path fields =
    let data =
      fields
      |> List.map (fun (name, value) ->
             Printf.sprintf "<Data Name=\"%s\">%s</Data>" name value)
      |> String.concat ""
    in
    Printf.sprintf
      "<Event><System><EventID>%d</EventID><TimeCreated SystemTime=\"2026-01-01T00:00:00Z\"/></System><EventData><Data Name=\"Path\">%s</Data>%s</EventData></Event>"
      id path data
  in
  let channel i = List.nth P.windows_channels i in

  add "an_unavailable_reader_is_not_reported_as_clean"
    ((P.windows_collect_with ~system_root:None
        ~query_channel:(fun ~wevtutil:_ _ -> Some []))
       .Doc.status
     = Doc.Warning
     (* differential: a present reader with every channel failing
        is still Warning; visible empty channels are Ok *)
     && (P.windows_collect_with ~system_root:(Some "C:\\Windows")
           ~query_channel:(fun ~wevtutil:_ _ -> None))
          .Doc.status
        = Doc.Warning
     && (P.windows_classify [ Some []; Some [] ]).Doc.status = Doc.Ok_status);

  add "every_source_distinguishes_audits_from_blocks"
    (let cases =
       [
         (0, 1122, 1121);
         (0, 1125, 1126);
         (1, 8003, 8004);
         (2, 8021, 8022);
         (3, 8006, 8007);
         (4, 3076, 3077);
       ]
     in
     List.for_all
       (fun (ch, audit, block) ->
         let status_of id =
           match P.windows_parse_events (fixture id "codex.exe" []) (channel ch) with
           | [ (status, _) ] -> Some status
           | _ -> None
         in
         status_of audit = Some Doc.Warning
         && status_of block = Some Doc.Fail)
       cases
     (* differential: an id outside the channel set is dropped *)
     && P.windows_parse_events (fixture 1121 "codex.exe" []) (channel 1) = []);

  add "defender_distinguishes_detection_and_remediation"
    (let cases =
       [
         (1116, "", Doc.Warning);
         (1117, "Allow", Doc.Ok_status);
         (1117, "Quarantine", Doc.Fail);
         (1117, "Remove", Doc.Fail);
       ]
     in
     List.for_all
       (fun (id, action, expected) ->
         let events =
           P.windows_parse_events
             (fixture id "codex.exe" [ ("Action Name", action) ])
             (channel 0)
         in
         (P.windows_classify [ Some events ]).Doc.status = expected)
       cases
     (* differentials: numeric action ids and unknown action *)
     && (let events =
           P.windows_parse_events
             (fixture 1117 "codex.exe" [ ("Action ID", "2") ])
             (channel 0)
         in
         (P.windows_classify [ Some events ]).Doc.status = Doc.Fail)
     && (let events =
           P.windows_parse_events
             (fixture 1117 "codex.exe" [ ("Action Name", "Explode") ])
             (channel 0)
         in
         (P.windows_classify [ Some events ]).Doc.status = Doc.Warning));

  add "only_trusted_codex_executables_are_reported"
    (let cases =
       [
         ("codex.exe", true);
         ("OpenAI.Codex_2p2nqsd0c76g0\\ChatGPT.exe", true);
         ("evil-codex.exe", false);
         ("C:\\Other\\ChatGPT.exe", false);
         ("OpenAI.CodexEvil_1\\ChatGPT.exe", false);
       ]
     in
     List.for_all
       (fun (path, expected) ->
         let events =
           P.windows_parse_events (fixture 1121 path []) (channel 0)
         in
         (events <> []) = expected)
       cases
     (* differentials: openai\\codex pair trusts ChatGPT/rg, other
        package files report as the package target *)
     && P.windows_event_target "C:\\Users\\x\\OpenAI\\Codex\\ChatGPT.exe"
        = Some "codex_desktop"
     && P.windows_event_target "C:\\Users\\x\\OpenAI\\Codex\\rg.exe"
        = Some "ripgrep"
     && P.windows_event_target "C:\\Other\\rg.exe" = None
     && P.windows_event_target "OpenAI.Codex_abc\\resources\\helper.dll"
        = Some "codex_desktop_package"
     && P.windows_event_target "codex-windows-sandbox-setup.exe"
        = Some "sandbox_setup");

  add "evidence_is_bounded_redacted_and_correctly_classified"
    (let audits =
       String.concat ""
         (List.init P.windows_max_rendered_events (fun _ ->
              fixture 1122 "codex.exe" []))
     in
     let secret = "private-customer-secret" in
     let block = fixture 1121 "codex.exe" [ ("User", secret) ] in
     let events = P.windows_parse_events (audits ^ block) (channel 0) in
     let check = P.windows_classify [ Some events ] in
     (P.windows_classify [ None ]).Doc.status = Doc.Warning
     && (P.windows_classify [ Some []; None ]).Doc.status = Doc.Ok_status
     && (P.windows_classify [ Some []; None ]).Doc.summary
        = "security event coverage is incomplete"
     && check.Doc.id = "desktop.security.enforcement"
     && check.Doc.status = Doc.Fail
     && List.length check.Doc.details = P.windows_max_rendered_events
     && not (List.exists (fun detail -> contains detail secret) check.Doc.details)
     && not (contains check.Doc.summary secret)
     (* rendered detail shape differential *)
     && (match
           P.windows_parse_events (fixture 1121 "codex.exe" []) (channel 0)
         with
         | [ (Doc.Fail, detail) ] ->
             detail
             = "source: microsoft_defender; event: 1121; target: codex; \
                action: blocked; time: 2026-01-01T00:00:00Z"
         | _ -> false));

  List.rev !results
