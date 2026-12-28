(* Cases 1-14 of shell_snapshot_tests.rs; see harness. *)
open Codex_shell_snapshot_unit_test_harness

let () =
  case
    "upstream shell_snapshot \
     snapshot_capture_requires_marker_and_complete_records"
    (fun () ->
      List.iter
        (fun captured ->
          assert_true "incomplete capture accepted"
            (parse bash captured = None))
        [ "missing header\000\000\000";
          "# Snapshot file\n\000";
          "# Snapshot file\n\000\000NAME\000export NAME=value\n" ])

let () =
  case
    "upstream shell_snapshot \
     snapshot_capture_selects_declarations_and_environment"
    (fun () ->
      List.iter
        (fun (shell, shell_type) ->
          if exists shell then
            List.iter
              (fun (declarations, environment) ->
                let script =
                  match
                    Body.snapshot_capture_script shell_type
                      { startup = Body.Startup_non_interactive;
                        declarations; environment }
                  with
                  | Some s -> s
                  | None -> failwith "no capture script"
                in
                let output =
                  run shell
                    [ "-c"; "readonly CODEX_THREAD_ID; " ^ script ]
                    (Clear
                       [ ("HOME", temp_dir); ("PATH", "/usr/bin:/bin");
                         ("CODEX_THREAD_ID", "capture-thread");
                         ("CODEX_TOOL_CALL_ID", "profile-call");
                         ("APP_SETTING", "value") ])
                in
                assert_true
                  (shell ^ " capture failed: " ^ output.stderr)
                  (output.code = Some 0);
                let captured =
                  match parse shell_type output.stdout with
                  | Some c -> c
                  | None -> failwith (shell ^ ": parse failed")
                in
                let has_export =
                  List.exists
                    (fun e -> e.Body.key = "APP_SETTING")
                    captured.exports
                in
                let has_env =
                  String.split_on_char '\000' captured.environment
                  |> List.mem "APP_SETTING=value"
                in
                assert_true
                  (Printf.sprintf "%s declarations=%b environment=%b"
                     shell declarations environment)
                  ((has_export, has_env) = (declarations, environment));
                if declarations && environment then begin
                  let replay_environment =
                    [ ("CODEX_THREAD_ID", "capture-thread");
                      ("CODEX_TOOL_CALL_ID", "profile-call");
                      ("APP_SETTING", "value") ]
                  in
                  let brokered =
                    match
                      Replay.prepare_snapshot_credentials_direct captured
                        { (empty_credentials (fun _ -> true)) with
                          original = replay_environment;
                          restored = replay_environment;
                          allowed = replay_environment }
                        (fun _ -> true)
                    with
                    | Some p -> p
                    | None -> failwith "metadata is not a credential"
                  in
                  List.iter
                    (fun snapshot ->
                      assert_true "thread id retained"
                        (not (contains snapshot "CODEX_THREAD_ID"));
                      assert_true "tool call id retained"
                        (not (contains snapshot "CODEX_TOOL_CALL_ID"));
                      let path =
                        Filename.concat temp_dir "snapshot.sh"
                      in
                      write_file path snapshot;
                      let replay =
                        run shell
                          [ "-c";
                            "set -e; . \"$1\"; printf '%s|%s|%s' \
                             \"$CODEX_THREAD_ID\" \
                             \"$CODEX_TOOL_CALL_ID\" \"$APP_SETTING\"";
                            "replay"; path ]
                          (Clear
                             [ ("PATH", "/usr/bin:/bin");
                               ("CODEX_THREAD_ID", "current-thread");
                               ("CODEX_TOOL_CALL_ID", "current-call") ])
                      in
                      assert_true
                        (shell ^ " replay failed: " ^ replay.stderr)
                        (replay.code = Some 0);
                      assert_eq_str shell
                        "current-thread|current-call|value" replay.stdout)
                    [ render_default captured; brokered.script ]
                end)
              [ (true, false); (false, true); (true, true);
                (false, false) ])
        [ ("/bin/bash", bash); ("/bin/sh", sh); ("/bin/zsh", zsh) ])

let () =
  case "upstream shell_snapshot bash_snapshot_filters_invalid_exports"
    (fun () ->
      let script =
        match snapshot_script bash with
        | Some s -> s
        | None -> failwith "bash supports snapshots"
      in
      let output =
        run "/bin/bash" [ "-c"; script ]
          (Inherit
             ( [ ("BASH_ENV", "/dev/null"); ("VALID_NAME", "ok");
                 ("PWD", "/tmp/stale");
                 ("NEXTEST_BIN_EXE_codex-write-config-schema",
                  "/path/to/bin");
                 ("BAD-NAME", "broken") ],
               [] ))
      in
      assert_true "capture failed" (output.code = Some 0);
      let stdout = captured_script bash output.stdout in
      assert_true "VALID_NAME missing" (contains stdout "VALID_NAME");
      assert_true "stale PWD retained"
        (not (contains stdout "PWD=/tmp/stale"));
      assert_true "invalid name retained"
        (not
           (contains stdout "NEXTEST_BIN_EXE_codex-write-config-schema"));
      assert_true "BAD-NAME retained"
        (not (contains stdout "BAD-NAME")))

let () =
  case "upstream shell_snapshot bash_snapshot_preserves_multiline_exports"
    (fun () ->
      let multiline_cert =
        "-----BEGIN CERTIFICATE-----\nabc\n-----END CERTIFICATE-----"
      in
      let script =
        match snapshot_script bash with
        | Some s -> s
        | None -> failwith "bash supports snapshots"
      in
      let output =
        run "/bin/bash" [ "-c"; script ]
          (Inherit
             ( [ ("BASH_ENV", "/dev/null");
                 ("MULTILINE_CERT", multiline_cert) ],
               [] ))
      in
      assert_true "capture failed" (output.code = Some 0);
      let stdout = captured_script bash output.stdout in
      assert_true "multiline export missing"
        (contains stdout "MULTILINE_CERT="
        || contains stdout "MULTILINE_CERT");
      let path = Filename.concat temp_dir "snapshot.sh" in
      write_file path stdout;
      let validate =
        run "/bin/bash" [ "-c"; "set -e; . \"$1\""; "bash"; path ]
          (Inherit ([ ("BASH_ENV", "/dev/null") ], []))
      in
      assert_true
        ("snapshot validation failed: " ^ validate.stderr)
        (validate.code = Some 0))

let () =
  case
    "upstream shell_snapshot \
     snapshot_environment_preserves_native_path_exports_and_shell_level"
    (fun () ->
      List.iter
        (fun (shell, shell_type, setup) ->
          if exists shell then begin
            let run_script script =
              run shell
                [ "-c"; setup ^ "\n" ^ script ^ "\n:" ]
                (Clear
                   [ ("HOME", temp_dir); ("PATH", "/usr/bin:/bin");
                     ("SHLVL", "3") ])
            in
            let native = run_script "/usr/bin/env -0" in
            let script =
              match
                Body.snapshot_capture_script shell_type
                  capture_non_interactive
              with
              | Some s -> s
              | None -> failwith "no capture script"
            in
            let output = run_script script in
            assert_true "capture failed"
              (native.code = Some 0 && output.code = Some 0);
            let captured =
              match parse shell_type output.stdout with
              | Some c -> c
              | None -> failwith "parse failed"
            in
            let metadata environment =
              String.split_on_char '\000' environment
              |> List.filter (fun entry ->
                     Body.starts_with ~prefix:"PATH=" entry
                     || Body.starts_with ~prefix:"SHLVL=" entry)
            in
            assert_true
              (shell ^ " PATH/SHLVL metadata differs")
              (metadata captured.environment = metadata native.stdout)
          end)
        [ ("/bin/bash", bash, "export -n PATH");
          ("/bin/zsh", zsh, "typeset +x PATH") ])

let () =
  case "upstream shell_snapshot sh_declarations_preserve_path_export_state"
    (fun () ->
      let path = Filename.concat temp_dir "snapshot.sh" in
      let script =
        match Body.snapshot_capture_script sh capture_non_interactive with
        | Some s -> s
        | None -> failwith "sh supports snapshots"
      in
      List.iter
        (fun shell ->
          if exists shell then
            List.iter
              (fun (setup, expected) ->
                let captured =
                  run shell [ "-uc"; setup ^ "\n" ^ script ] (Clear [])
                in
                assert_true
                  ("capture failed: " ^ captured.stderr)
                  (captured.code = Some 0);
                write_file path (captured_script sh captured.stdout);
                let restored =
                  run shell
                    [ "-c";
                      "unset PATH; . \"$1\"; printf '%s:%s' \
                       \"${PATH+x}\" \"${PATH-}\"";
                      "snapshot"; path ]
                    (Clear [])
                in
                assert_true
                  ("replay failed: " ^ restored.stderr)
                  (restored.code = Some 0);
                assert_eq_str setup expected restored.stdout)
              [ ("PATH=/enterprise/bin; export PATH",
                 "x:/enterprise/bin");
                ("PATH=; export PATH", "x:");
                ("unset PATH; export PATH", ":");
                ("unset PATH; PATH=/enterprise/bin", ":") ])
        [ "/bin/sh" ])

let () =
  case
    "upstream shell_snapshot \
     posix_startup_path_expansion_preserves_supported_forms"
    (fun () ->
      let script =
        Body.posix_env_path_expansion_function
        ^ "\n__codex_snapshot_expand_env \"$ENV\""
      in
      let output =
        run "/bin/sh" [ "-uc"; script ]
          (Inherit ([ ("ENV", "$MISSING") ], [ "MISSING" ]))
      in
      assert_true "snapshot failed" (output.code = Some 0);
      assert_eq_str "missing" "$MISSING" output.stdout;
      let startup = Filename.concat temp_dir "startup.sh" in
      List.iter
        (fun (env_value, expansion_env) ->
          let output =
            run "/bin/sh" [ "-uc"; script ]
              (Inherit (("ENV", env_value) :: expansion_env, []))
          in
          assert_true "snapshot failed" (output.code = Some 0);
          assert_eq_str ("ENV=" ^ env_value) startup output.stdout)
        [ (startup, []);
          ("$STARTUP_FILE", [ ("STARTUP_FILE", startup) ]);
          ("${STARTUP_FILE}", [ ("STARTUP_FILE", startup) ]);
          ("${STARTUP_DIR}/startup.sh", [ ("STARTUP_DIR", temp_dir) ]);
          ( "${PATH%%:*}/startup.sh",
            [ ("PATH", temp_dir ^ ":/usr/bin:/bin") ] );
          ("$PATH/startup.sh", [ ("PATH", temp_dir) ]);
          ("${PATH}/startup.sh", [ ("PATH", temp_dir) ]);
          ("$PATH" ^ startup, [ ("PATH", "") ]);
          ("${PATH}" ^ startup, [ ("PATH", "") ]);
          ("~/startup.sh", [ ("HOME", temp_dir) ]) ];
      let default_startup_dir = Filename.concat temp_dir ".config" in
      List.iter
        (fun xdg ->
          let env =
            match xdg with
            | None ->
                Inherit
                  ( [ ("HOME", temp_dir);
                      ( "ENV",
                        "${XDG_CONFIG_HOME:-$HOME/.config}/startup.sh" ) ],
                    [ "XDG_CONFIG_HOME" ] )
            | Some value ->
                Inherit
                  ( [ ("HOME", temp_dir);
                      ( "ENV",
                        "${XDG_CONFIG_HOME:-$HOME/.config}/startup.sh" );
                      ("XDG_CONFIG_HOME", value) ],
                    [] )
          in
          let output = run "/bin/sh" [ "-uc"; script ] env in
          assert_true "snapshot failed" (output.code = Some 0);
          assert_eq_str "xdg default"
            (Filename.concat default_startup_dir "startup.sh")
            output.stdout)
        [ None; Some ""; Some default_startup_dir ];
      let injected_marker = Filename.concat temp_dir "env-injected" in
      let injected_env =
        "\"; touch '" ^ injected_marker ^ "'; __codex_env_file=\""
      in
      let output =
        run "/bin/sh" [ "-uc"; script ]
          (Inherit ([ ("ENV", injected_env) ], []))
      in
      assert_true "snapshot failed" (output.code = Some 0);
      assert_true "snapshot interpreted ENV as shell source"
        (not (exists injected_marker)))

let () =
  case
    "upstream shell_snapshot \
     brokered_snapshots_filter_complete_multiline_exports"
    (fun () ->
      List.iter
        (fun (shell, shell_type) ->
          if exists shell then
            List.iter
              (fun value ->
                let original =
                  [ ("APP_SCRIPT", value); ("EXCLUDED_SCRIPT", value);
                    ("ZZZ_AFTER", "kept"); ("name", "original name");
                    ("value", "original value");
                    ("escaped", "original escaped") ]
                in
                let allowed =
                  List.remove_assoc "EXCLUDED_SCRIPT" original
                in
                let function_value =
                  "before\n# exports 1\nexport \
                   NOT_A_REAL_VARIABLE=value\nafter"
                in
                let capture_script =
                  match
                    Body.snapshot_capture_script shell_type
                      capture_non_interactive
                  with
                  | Some s -> s
                  | None -> failwith "shell supports snapshots"
                in
                let capture =
                  if shell_type = sh then capture_script
                  else
                    "emit_source() { cat <<'EOF'\n" ^ function_value
                    ^ "\nEOF\n}\n" ^ capture_script
                in
                let capture =
                  if shell_type = sh || shell_type = zsh then
                    "export APP_SETTING EXCLUDED_SETTING\n" ^ capture
                  else capture
                in
                let captured =
                  run shell [ "-c"; capture ]
                    (Clear (original @ [ ("PATH", "/usr/bin:/bin") ]))
                in
                assert_true
                  (shell ^ " capture failed: " ^ captured.stderr)
                  (captured.code = Some 0);
                let snapshot = ref captured.stdout in
                let records =
                  match parse shell_type !snapshot with
                  | Some c -> c
                  | None -> failwith "parse failed"
                in
                assert_true
                  (shell ^ ": duplicate export record")
                  (List.length
                     (List.filter
                        (fun e -> e.Body.key = "name")
                        records.exports)
                  = 1);
                if shell_type = sh then begin
                  let raw_path =
                    Filename.concat temp_dir "raw-snapshot.sh"
                  in
                  write_file raw_path
                    (captured_script shell_type !snapshot);
                  let replayed =
                    run shell
                      [ "-c";
                        ". \"$1\"; printf '%s\\n' \
                         \"${APP_SETTING-unset}\"; \
                         APP_SETTING=production; \
                         /usr/bin/printenv APP_SETTING; \
                         NOT_A_REAL_VARIABLE=unexpected; \
                         /usr/bin/printenv NOT_A_REAL_VARIABLE";
                        "snapshot"; raw_path ]
                      (Clear [])
                  in
                  assert_eq_str shell "unset\nproduction\n"
                    replayed.stdout;
                  assert_true "expected exit 1" (replayed.code = Some 1)
                end;
                (match
                   rewrite shell_type snapshot
                     { original; restored = original; configured = [];
                       discovered = allowed; allowed;
                       is_allowed_unset = (fun key -> key = "APP_SETTING");
                       brokered_keys = []; brokered_alias_keys = [];
                       allowed_brokered_keys = [] }
                     (fun _ -> true)
                 with
                | Some _ -> ()
                | None ->
                    failwith
                      (shell ^ ": snapshot rejected multiline export"));
                let path = Filename.concat temp_dir "snapshot.sh" in
                write_file path !snapshot;
                let replayed =
                  run shell
                    [ "-c";
                      ". \"$1\"; printf '%s\\0%s\\0%s\\0%s\\0%s\\0%s' \
                       \"$APP_SCRIPT\" \"${EXCLUDED_SCRIPT-unset}\" \
                       \"$ZZZ_AFTER\" \"$name\" \"$value\" \"$escaped\"; \
                       if command -v emit_source >/dev/null; then \
                       emit_source; fi; APP_SETTING=production; \
                       EXCLUDED_SETTING=denied; \
                       /usr/bin/printenv APP_SETTING; \
                       /usr/bin/printenv EXCLUDED_SETTING || :";
                      "snapshot"; path ]
                    (Clear [])
                in
                assert_true
                  (shell ^ " replay failed: " ^ replayed.stderr)
                  (replayed.code = Some 0);
                let function_value =
                  if shell_type = sh then "" else function_value ^ "\n"
                in
                let exported_setting =
                  if shell_type = sh || shell_type = zsh then
                    "production\n"
                  else ""
                in
                assert_eq_str
                  (shell ^ " replay stderr: " ^ replayed.stderr)
                  (value ^ "\000unset\000kept\000original name\000original \
                            value\000original escaped" ^ function_value
                  ^ exported_setting)
                  replayed.stdout)
              [ "before\nexport NOT_A_REAL_VARIABLE=value\nafter";
                "before'\ndeclare -x \
                 NOT_A_REAL_VARIABLE=\"quoted\"\ntypeset \
                 OTHER=value\nafter\\";
                "before\t\n# exports 99\nexport \
                 NOT_A_REAL_VARIABLE=value\nafter";
                "certificate\nwith trailing newlines\n\n";
                "before\nexport NOT_A_REAL_VARIABLE\nafter";
                "before\nexport name=not_the_actual_value\nafter" ])
        [ ("/bin/bash", bash); ("/bin/sh", sh); ("/bin/dash", sh);
          ("/bin/zsh", zsh) ])

let () =
  case
    "upstream shell_snapshot \
     brokered_zsh_snapshot_preserves_tied_credential_aliases"
    (fun () ->
      if exists "/bin/zsh" then begin
        let real = "password$abcdefghijklmno" in
        let dummy = "dummy-0123456789abcdef" in
        let last = "ordinary'quote\nnext" in
        let brokered_keys = [ "VENDOR_PASSWORD" ] in
        List.iter
          (fun separator ->
            let appended = "ordinary" ^ separator ^ "other" in
            List.iter
              (fun (rcquotes, captured_credential) ->
                let script =
                  match
                    Body.snapshot_capture_script zsh
                      capture_non_interactive
                  with
                  | Some s -> s
                  | None -> failwith "no script"
                in
                let setup =
                  Printf.sprintf
                    "%s\nexport -UT SERVICE_URLS service_urls=( \
                     \"https://user:$VENDOR_PASSWORD@example.invalid/path\" \
                     '' %s ) %s\nservice_urls+=(%s)\n%s"
                    (if rcquotes then "setopt rcquotes rcexpandparam"
                     else ":")
                    (quote last) (quote separator) (quote appended)
                    script
                in
                let original =
                  [ ("VENDOR_PASSWORD", captured_credential);
                    ( "SERVICE_URLS",
                      String.concat separator
                        [ "https://user:" ^ captured_credential
                          ^ "@example.invalid/path";
                          ""; last; appended ] ) ]
                in
                let captured =
                  run "/bin/zsh" [ "-fc"; setup ]
                    (Clear
                       [ ("VENDOR_PASSWORD", captured_credential);
                         ("PATH", "/usr/bin:/bin") ])
                in
                assert_true
                  ("capture failed: " ^ captured.stderr)
                  (captured.code = Some 0);
                let snapshot = ref captured.stdout in
                let allowed =
                  List.map
                    (fun (k, v) ->
                      (k, replace_all v captured_credential dummy))
                    original
                in
                let restored =
                  List.map
                    (fun (k, v) ->
                      (k, replace_all v captured_credential real))
                    original
                in
                let rewritten =
                  match
                    rewrite zsh snapshot
                      { original; restored; configured = [];
                        discovered = allowed; allowed;
                        is_allowed_unset = (fun _ -> true);
                        brokered_keys; brokered_alias_keys = [];
                        allowed_brokered_keys = brokered_keys }
                      (replace_virtualize
                         [ (real, dummy); (captured_credential, dummy) ])
                  with
                  | Some p -> p
                  | None -> failwith "tied export can be brokered"
                in
                assert_true "aliases differ"
                  (sort_env rewritten.aliases
                  = [ ("SERVICE_URLS", List.assoc "SERVICE_URLS" allowed) ]);
                assert_true "real credential retained"
                  (not (contains !snapshot real));
                let path = Filename.concat temp_dir "snapshot.sh" in
                write_file path !snapshot;
                List.iter
                  (fun live ->
                    let replayed =
                      run "/bin/zsh"
                        [ "-fc";
                          "set -e; . \"$1\"; printf '%s\\0' \
                           \"$SERVICE_URLS\" \"${service_urls[@]}\" \
                           \"$options[rcquotes]\"";
                          "snapshot"; path ]
                        (Clear [ ("VENDOR_PASSWORD", live) ])
                    in
                    assert_true
                      ("replay failed: " ^ replayed.stderr)
                      (replayed.code = Some 0);
                    let scalar =
                      replace_all
                        (List.assoc "SERVICE_URLS" original)
                        captured_credential live
                    in
                    let array =
                      [ "https://user:" ^ live
                        ^ "@example.invalid/path";
                        ""; last; appended ]
                    in
                    assert_eq_str "tied replay"
                      (scalar ^ "\000" ^ String.concat "\000" array
                      ^ "\000"
                      ^ (if rcquotes then "on" else "off")
                      ^ "\000")
                      replayed.stdout)
                  [ dummy; real ])
              [ (false, real); (true, real);
                (false, "captured$0123456789abcdef");
                (true, "pin_ab$cd") ])
          [ ":"; "|"; "'"; "\t"; "$"; "_"; "x" ];
        List.iter
          (fun unique ->
            List.iter
              (fun separator ->
                let flags = if unique then "-UT" else "-T" in
                let separator_q = quote separator in
                let binding =
                  Printf.sprintf "export %s SERVICE_URLS service_urls %s"
                    flags separator_q
                in
                let script =
                  match
                    Body.snapshot_capture_script zsh
                      capture_non_interactive
                  with
                  | Some s -> s
                  | None -> failwith "no script"
                in
                let captured =
                  run "/bin/zsh"
                    [ "-fc";
                      Printf.sprintf
                        "export %s SERVICE_URLS service_urls=( '' \
                         \"$VENDOR_PASSWORD\" '' plain plain '' ) %s\n\
                         unset VENDOR_PASSWORD\n%s"
                        flags separator_q script ]
                    (Clear
                       [ ("VENDOR_PASSWORD", real);
                         ("PATH", "/usr/bin:/bin") ])
                in
                assert_true
                  ("capture failed: " ^ captured.stderr)
                  (captured.code = Some 0);
                let snapshot = ref captured.stdout in
                let original =
                  match parse zsh !snapshot with
                  | Some c ->
                      String.split_on_char '\000' c.environment
                      |> List.filter_map (fun entry ->
                             match String.index_opt entry '=' with
                             | Some i ->
                                 Some
                                   ( String.sub entry 0 i,
                                     String.sub entry (i + 1)
                                       (String.length entry - i - 1) )
                             | None -> None)
                  | None -> failwith "parse failed"
                in
                assert_true "source retained in environment"
                  (not (List.mem_assoc "VENDOR_PASSWORD" original));
                let allowed =
                  List.map
                    (fun (k, v) -> (k, replace_all v real dummy))
                    original
                in
                let rewritten =
                  match
                    rewrite zsh snapshot
                      { original; restored = original; configured = [];
                        discovered = allowed; allowed;
                        is_allowed_unset = (fun _ -> true);
                        brokered_keys = [];
                        brokered_alias_keys = [ "SERVICE_URLS" ];
                        allowed_brokered_keys = [] }
                      (replace_virtualize [ (real, dummy) ])
                  with
                  | Some p -> p
                  | None -> failwith "source-less tied alias can be brokered"
                in
                assert_true "aliases not empty" (rewritten.aliases = []);
                assert_true "real retained"
                  (not (contains !snapshot real));
                assert_true "dummy retained"
                  (not (contains !snapshot dummy));
                let path =
                  Filename.concat temp_dir "source-less-snapshot.sh"
                in
                write_file path !snapshot;
                let inspect =
                  "printf '%s\\0' \"${SERVICE_URLS-unset}\" \
                   \"${service_urls[@]}\" \"${(t)service_urls}\" \
                   \"${VENDOR_PASSWORD-unset}\"; if [ -n \
                   \"${SERVICE_URLS+x}\" ]; then \
                   SERVICE_URLS=$UPDATE; printf '%s\\0' \
                   \"$SERVICE_URLS\" \"${service_urls[@]}\"; unset \
                   SERVICE_URLS; fi; printf '%s:%s' \
                   \"${+SERVICE_URLS}\" \"${+service_urls}\""
                in
                List.iter
                  (fun live ->
                    List.iter
                      (fun source ->
                        let outputs =
                          List.map
                            (fun script ->
                              let env =
                                [ ( "UPDATE",
                                    replace_all
                                      (List.assoc "SERVICE_URLS" allowed)
                                      dummy "new-live-dummy" ) ]
                                @ (match live with
                                  | Some v -> [ ("SERVICE_URLS", v) ]
                                  | None -> [])
                                @ (match source with
                                  | Some v -> [ ("VENDOR_PASSWORD", v) ]
                                  | None -> [])
                              in
                              let output =
                                run "/bin/zsh"
                                  [ "-fc"; script; "snapshot"; path ]
                                  (Clear env)
                              in
                              assert_true
                                (script ^ ": " ^ output.stderr)
                                (output.code = Some 0);
                              output.stdout)
                            [ "set -e; . \"$1\"; " ^ inspect;
                              "set -e; if [ -n \"${SERVICE_URLS+x}\" ]; \
                               then " ^ binding ^ "; fi; " ^ inspect ]
                        in
                        assert_true "source-less outputs differ"
                          (List.nth outputs 0 = List.nth outputs 1))
                      [ None; Some "different-live-source" ])
                  [ Some (List.assoc "SERVICE_URLS" allowed); Some "";
                    None ])
              [ ":"; "|"; "'"; "\t" ])
          [ false; true ]
      end)

let () =
  case
    "upstream shell_snapshot \
     brokered_snapshot_rejects_credentials_crossing_array_elements"
    (fun () ->
      let real = "password$abcdefghijklmno" in
      let dummy = "dummy-0123456789abcdef" in
      let keys = [ "VENDOR_PASSWORD" ] in
      let restored = [ ("VENDOR_PASSWORD", real) ] in
      List.iter
        (fun (captured_value, allowed_value) ->
          let original =
            [ ("VENDOR_PASSWORD", captured_value);
              ("AUTH_HEADER", captured_value) ]
          in
          let allowed =
            [ ("VENDOR_PASSWORD", allowed_value);
              ("AUTH_HEADER", allowed_value) ]
          in
          let first = String.sub captured_value 0 10 in
          let last =
            String.sub captured_value 10
              (String.length captured_value - 10)
          in
          let data =
            Printf.sprintf
              "# Snapshot file\n\000\000AUTH_HEADER\000typeset -xT \
               AUTH_HEADER header=( '%s' '%s' ) ''\n\000\000"
              first last
          in
          let capture =
            match parse zsh data with
            | Some c -> c
            | None -> failwith "parse failed"
          in
          let prepared =
            Replay.prepare_snapshot_credentials_direct capture
              { original; restored; configured = [];
                discovered = allowed; allowed;
                is_allowed_unset = (fun _ -> true); brokered_keys = keys;
                brokered_alias_keys = []; allowed_brokered_keys = keys }
              (replace_virtualize [ (real, allowed_value) ])
          in
          assert_true "crossing credential accepted" (prepared = None))
        [ (real, dummy); (real, real); (dummy, dummy) ])

let () =
  case "upstream shell_snapshot zsh_literal_bytes_match_native_modifiers"
    (fun () ->
      if exists "/bin/zsh" then
        List.iter
          (fun word ->
            let script = "printf '%s' " ^ word in
            let native = run "/bin/zsh" [ "-fc"; script ] (Clear []) in
            assert_true
              (word ^ ": " ^ native.stderr)
              (native.code = Some 0);
            let root =
              match Cst.parse_shell_direct script with
              | Some r -> r
              | None -> failwith "parse failed"
            in
            let node =
              match
                Codex_tools.Codex_tree_sitter.named_child root 0
              with
              | Some n -> n
              | None -> failwith "no command node"
            in
            let arguments =
              List.filter
                (fun c ->
                  c.Codex_tools.Codex_tree_sitter.field_name
                  = Some "argument")
                node.children
            in
            let argument =
              match List.rev arguments with
              | a :: _ -> a
              | [] -> failwith "no argument"
            in
            let decoded =
              match
                Literals.literal_word_bytes argument script zsh
                  Literals.Quoting_posix
              with
              | Some d -> d
              | None -> failwith ("decode failed: " ^ word)
            in
            assert_eq_str word native.stdout decoded)
          [ "$'\\M-C\\M-)'"; "$'\\xC3'$'\\M-)'"; "$'\\M-\\C-?'";
            "$'\\C-\\M-?'"; "$'\\C-\\xC3'"; "$'\\M\\x41'";
            "$'\\M-\\u0041X'"; "$'\\M-\\q'" ])

let () =
  case
    "upstream shell_snapshot \
     brokered_snapshots_check_complete_alias_literals"
    (fun () ->
      let real = "token_ab'cdefghijklmnopqrstuvwx" in
      let original = [ ("VENDOR_PASSWORD", real) ] in
      let allowed =
        [ ("VENDOR_PASSWORD", "token_dummy_abcdefghijklmnopqr") ]
      in
      let brokered_keys = [ "VENDOR_PASSWORD" ] in
      let controls =
        let buf = Buffer.create 40 in
        for i = 1 to 31 do
          Buffer.add_char buf (Char.chr i)
        done;
        Buffer.add_char buf '\127';
        Buffer.add_string buf "\195\169";
        Buffer.contents buf
      in
      List.iter
        (fun (shell, shell_type, aliases) ->
          if exists shell then
            List.iter
              (fun (value, accepted) ->
                let output =
                  run shell
                    [ "-c";
                      "alias helper=\"$ALIAS_VALUE\"; " ^ aliases ]
                    (Clear [ ("ALIAS_VALUE", value) ])
                in
                assert_true
                  (shell ^ " alias capture failed: " ^ output.stderr)
                  (output.code = Some 0);
                let snapshot =
                  ref
                    ("# aliases\n" ^ output.stdout ^ "\n# exports 0\n")
                in
                let before = !snapshot in
                let rewritten =
                  rewrite shell_type snapshot
                    { original; restored = original; configured = [];
                      discovered = allowed; allowed;
                      is_allowed_unset = (fun _ -> false); brokered_keys;
                      brokered_alias_keys = [];
                      allowed_brokered_keys = brokered_keys }
                    (replace_virtualize
                       [ (real, List.assoc "VENDOR_PASSWORD" allowed) ])
                in
                assert_true
                  (shell ^ ": " ^ before)
                  ((rewritten <> None) = accepted);
                if accepted then begin
                  assert_eq_str "snapshot changed" before !snapshot;
                  let expected =
                    if shell_type = zsh then begin
                      let replay =
                        run shell
                          [ "-fc";
                            !snapshot ^ "\nprint -rn -- $aliases[helper]" ]
                          (Clear [])
                      in
                      assert_true "replay failed"
                        (replay.code = Some 0);
                      replay.stdout
                    end
                    else value
                  in
                  let words =
                    match Literals.literal_words_direct !snapshot shell_type with
                    | Some w -> w
                    | None -> failwith "literal_words failed"
                  in
                  assert_true
                    (shell ^ ": helper literal not checked")
                    (List.mem ("helper=" ^ expected) words)
                end)
              [ (Printf.sprintf "printf '%%s' \"%s\"" real, false);
                (Printf.sprintf "printf '%%s' \"%s\"\n:" real, false);
                ("printf %s token_ab\\'cdefghijklmnopqrstuvwx\n:",
                 false);
                ( "printf %s 'token_ab'\\''cdefghijklmnopqrstuvwx'\n:",
                  false );
                ( "printf '%s' \"ordinary'quoted\"\n# tab\tbell\007escape\027backslash\\\n:",
                  true );
                (Printf.sprintf "printf '%%s' \"%s\"" controls, true) ])
        [ ("/bin/bash", bash, "alias -p"); ("/bin/zsh", zsh, "alias -L") ])

let () =
  case
    "upstream shell_snapshot \
     brokered_snapshots_check_prefixed_alias_declarations"
    (fun () ->
      let real = "token_ab'cd\"efghijklmnopqrstuvwx" in
      let body = "printf '%s' " ^ quote real in
      List.iter
        (fun (shell, shell_type, setup) ->
          if exists shell then begin
            let prefixes =
              [ ("alias", true); ("builtin alias", true);
                ("builtin builtin alias", true);
                ("time builtin alias", true); ("command alias", true);
                ("command -p -- alias", true);
                ("command -pp alias", true);
                ("command builtin alias", true);
                ("builtin command -p alias", true);
                ("command -v alias", false);
                ("command -pV alias", false) ]
              @ (if shell_type = bash then
                   [ ("builtin -- alias", true);
                     ("time -p builtin alias", true) ]
                 else
                   [ ("noglob builtin alias", true);
                     ("builtin - alias", true);
                     ("- builtin alias", true) ])
            in
            List.iter
              (fun (prefix, creates_alias) ->
                List.iter
                  (fun name ->
                    let capture =
                      Printf.sprintf
                        "helper() { local name=captured; %s %s=%s; }\n\
                         typeset -f helper"
                        prefix name (quote body)
                    in
                    let output =
                      run shell [ "-fc"; capture ] (Clear [])
                    in
                    assert_true
                      (shell ^ " capture failed: " ^ output.stderr)
                      (output.code = Some 0);
                    let original = output.stdout in
                    assert_true "credential in plain text"
                      (not (contains original real));
                    List.iter
                      (fun contains_credential ->
                        let snapshot = ref original in
                        let result =
                          rewrite shell_type snapshot
                            (empty_credentials (fun _ -> false))
                            (fun text ->
                              if contains_credential then
                                text := replace_all !text real "dummy";
                              true)
                        in
                        assert_true
                          (Printf.sprintf "%s, %s: %s" shell prefix
                             !snapshot)
                          ((result <> None)
                          = ((not contains_credential)
                            || not creates_alias));
                        assert_eq_str "snapshot changed" original
                          !snapshot;
                        if (not contains_credential) && creates_alias
                        then begin
                          let replay =
                            run shell
                              [ "-fc";
                                setup ^ "\n" ^ !snapshot
                                ^ "\nhelper\neval captured" ]
                              (Clear [])
                          in
                          assert_true
                            (shell ^ ", " ^ prefix ^ ": "
                            ^ replay.stderr)
                            (replay.code = Some 0);
                          assert_eq_str "replay output" real
                            replay.stdout
                        end)
                      [ false; true ])
                  [ "captured"; "\"$name\"" ])
              prefixes
          end)
        [ ("/bin/bash", bash, "shopt -s expand_aliases");
          ("/bin/zsh", zsh, "setopt posixbuiltins") ])

let () =
  case
    "upstream shell_snapshot \
     brokered_snapshots_check_array_initializers_and_binary_literals"
    (fun () ->
      let real = "password$abcdefghijklmno" in
      let bearer = "Bearer password\\$abcdefghijklmno" in
      let cases =
        List.map
          (fun (shell_type, original) -> (shell_type, original, true))
          [ ( bash,
              "declare -ax API_HEADERS='([0]=\"" ^ bearer ^ "\")'" );
            ( bash,
              "builtin declare -ax API_HEADERS='([0]=\"" ^ bearer
              ^ "\")'" );
            ( bash,
              "command -p typeset -ax API_HEADERS='([0]=\"" ^ bearer
              ^ "\")'" );
            ( bash,
              "declare -Ax API_HEADERS=([auth]=\"" ^ bearer ^ "\")" );
            ( bash,
              "helper() { local -a headers; local headers='([0]=\""
              ^ bearer ^ "\")'; }" );
            ( bash,
              "declare -a headers; builtin declare headers='([0]=\""
              ^ bearer ^ "\")'" );
            ( bash,
              "declare -a headers; command -p typeset \
               headers='([0]=\"" ^ bearer ^ "\")'" );
            ( bash,
              "declare SCALAR_TEMPLATE='([0]=\"" ^ bearer ^ "\")'" );
            ( bash,
              "helper() { local name=headers; local -a headers; \
               local \"${name}\"='([0]=\"" ^ bearer ^ "\")'; }" );
            ( bash,
              "helper() { local -a headers; local headers='([0]=\""
              ^ bearer ^ "\" [1]=\"'\"$OTHER\"'\")'; }" );
            ( bash,
              "helper() { local -a headers; local \
               headers=$PREFIX'([0]=\"" ^ bearer
              ^ "\")'$SUFFIX; }" );
            ( zsh,
              "helper() { printf '%s' \
               $'\\x89password\\x24abcdefghijklmno\\xff'; }" ) ]
        @ List.map
            (fun original -> (bash, original, false))
            [ "local TEMPLATE=\"(\\$'\\\\xZZ')\"";
              "local TEMPLATE=\"(\\$'\\\\uD800')\"";
              "local TEMPLATE=\"(\\$'\\\\UFFFFFFFF')\"";
              "local TEMPLATE=\"(\\$'\\\\c')\"";
              "local TEMPLATE=\"(\\$'\\\\')\"";
              "local TEMPLATE=\"(\\\\$'\\\\\\\\c\195\169')\"";
              "local TEMPLATE=\"(\\$'incomplete)\"";
              "local -a headers; local headers='([0]=\"Bearer \
               '$CREDENTIAL'\")'" ]
      in
      List.iter
        (fun (shell_type, original, has_credential) ->
          List.iter
            (fun contains_credential ->
              let snapshot = ref original in
              let result =
                rewrite shell_type snapshot
                  (empty_credentials (fun _ -> true))
                  (fun text ->
                    if contains_credential then
                      text := replace_all !text real "dummy";
                    true)
              in
              assert_true original
                ((result <> None)
                = ((not contains_credential) || not has_credential));
              assert_eq_str "snapshot changed" original !snapshot)
            [ false; true ])
        cases)


let total = total
