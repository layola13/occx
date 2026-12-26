(* Cases 15-28 of shell_snapshot_tests.rs plus resident
   negative probes; see harness. *)
open Codex_shell_snapshot_unit_test_harness

let () =
  case
    "upstream shell_snapshot \
     brokered_sh_snapshots_inspect_the_captured_shell_dialect"
    (fun () ->
      let real = "password$abcdefghijklmno" in
      let bearer = "Bearer password\\$abcdefghijklmno" in
      let script =
        match Body.snapshot_capture_script sh capture_non_interactive with
        | Some s -> s
        | None -> failwith "no script"
      in
      List.iter
        (fun (shell, bash_backed) ->
          if exists shell then
            List.iter
              (fun (setup, contains_credential) ->
                let capture =
                  run ~arg0:"sh" shell
                    [ "-c"; setup ^ "\n" ^ script ]
                    (Clear [ ("PATH", "/usr/bin:/bin") ])
                in
                assert_true
                  ("capture failed: " ^ capture.stderr)
                  (capture.code = Some 0);
                let original = capture.stdout in
                assert_true "bash-backed header mismatch"
                  (Body.starts_with
                     ~prefix:Body.bash_sh_snapshot_header original
                  = bash_backed);
                let snapshot = ref original in
                let result =
                  rewrite sh snapshot
                    (empty_credentials (fun _ -> true))
                    (replace_virtualize [ (real, "dummy") ])
                in
                assert_true
                  (shell ^ ": " ^ setup)
                  ((result <> None)
                  = ((not bash_backed) || not contains_credential));
                assert_eq_str "snapshot mismatch"
                  (if result <> None then captured_script sh original
                   else original)
                  !snapshot;
                if result <> None then begin
                  let replay =
                    run ~arg0:"sh" shell
                      [ "-c";
                        !snapshot ^ "\nprintf '%s' \"${TEMPLATE-}\"" ]
                      (Clear [])
                  in
                  let control =
                    run ~arg0:"sh" shell
                      [ "-c";
                        setup ^ "\nprintf '%s' \"${TEMPLATE-}\"" ]
                      (Clear [])
                  in
                  assert_true "replay failed" (replay.code = Some 0);
                  assert_true "control failed" (control.code = Some 0);
                  assert_eq_str "replay vs control" control.stdout
                    replay.stdout
                end)
              [ ( "helper() { local -a headers; local \
                   headers='([0]=\"" ^ bearer ^ "\")'; }",
                  true );
                ( "helper() { time -p builtin alias \
                   captured='printf \"%s\" \
                   \"password\\$abcdefghijklmno\"'; }",
                  true );
                ( "helper() { local name=captured; alias \
                   \"$name\"='printf \"%s\" \
                   \"password\\$abcdefghijklmno\"'; }",
                  true );
                ( "export TEMPLATE='([0]=\"" ^ bearer ^ "\")'", true );
                ("export TEMPLATE=\"(\\$'incomplete)\"", false);
                ( "helper() { local -a headers; local \
                   headers='([0]=\"ordinary\\$value\")'; }; export \
                   TEMPLATE=ordinary",
                  false ) ])
        [ ("/bin/bash", true); ("/bin/dash", false) ])

let () =
  case "upstream shell_snapshot brokered_snapshots_check_native_quoting"
    (fun () ->
      List.iter
        (fun (shell, shell_type, aliases) ->
          if exists shell then begin
            let expressions =
              [ "\"`printf '%s' 'password\\$abcdefghijklmno'`\"";
                "`printf '%s' 'password\\$abcdefghijklmno'`";
                "\"`printf '%s' \\`printf '%s' \
                 'password\\\\\\$abcdefghijklmno'\\``\"";
                "\"${EMPTY-`printf '%s' \
                 'password\\\"abcdefghijklmno'`}\"";
                "$\"token_ab'cdefghijklmnopqrstuvwx\"";
                "prefix$\"token_ab'cdefghijklmnopqrstuvwx\"";
                "$\"token_ab'cdefghijklmnopqrstuvwx\"\"${EMPTY-}\"";
                "$'token_\\c\\\\abcdefghijklmnopqrstuvwx'";
                "\"$(printf '%s' \
                 $'token_\\c\\\\abcdefghijklmnopqrstuvwx')\"";
                "$'token_\\C-Aabcdefghijklmnopqrstuvwx'";
                "$'token_\\C-\\x41abcdefghijklmnopqrstuvwx'";
                "$'token_\\C-\\101abcdefghijklmnopqrstuvwx'";
                "$'token_\\C-\\u0041abcdefghijklmnopqrstuvwx'";
                "$'token_\\C\\101abcdefghijklmnopqrstuvwx'" ]
              @ (if shell_type = bash then
                   [ "\"$(array_value() { local -a headers; local \
                      headers='([0]=\"password\\$abcdefghijklmno\")'; \
                      printf '%s' \"${headers[0]}\"; }; \
                      array_value)\"";
                     "\"$(declare -a headers; builtin declare \
                      headers='([0]=\"password\\$abcdefghijklmno\")'; \
                      printf '%s' \"${headers[0]}\")\"";
                     "\"$(declare -a headers; command -p typeset \
                      headers='([0]=\"password\\$abcdefghijklmno\")'; \
                      printf '%s' \"${headers[0]}\")\"";
                     "\"$(array_value() { local name=headers; local \
                      -a headers; local \
                      \"${name}\"='([0]=\"password\\$abcdefghijklmno\")'; \
                      printf '%s' \"${headers[0]}\"; }; \
                      array_value)\"";
                     "\"$(array_value() { local -a headers; local \
                      headers='([0]=\"password\\$abcdefghijklmno\" \
                      [1]=\"'\"$OTHER\"'\")'; printf '%s' \
                      \"${headers[0]}\"; }; array_value)\"";
                     "\"$(array_value() { local -a headers; local \
                      headers=$PREFIX'([0]=\"password\\$abcdefghijklmno\")'$SUFFIX; \
                      printf '%s' \"${headers[0]}\"; }; \
                      array_value)\"" ]
                   @ List.map
                       (fun escape ->
                         let array_initializer =
                           quote
                             ("([0]=$'" ^ escape
                            ^ "' [1]=\"password\\$abcdefghijklmno\")")
                         in
                         "\"$(declare -a headers; declare headers="
                         ^ array_initializer
                         ^ "; printf '%s' \"${headers[1]}\")\"")
                       [ "\\xZZ"; "\\uD800"; "\\UFFFFFFFF"; "\\c" ]
                 else
                   [ "password_a$'\\xc3'$'\\xa9'bcdefghijklmno\"${EMPTY-}\"";
                     "password_a$'\\M-C'$'\\M-)'bcdefghijklmno\"${EMPTY-}\"";
                     "password_a$'\\xc3'\\\n$'\\xa9'bcdefghijklmno\"${EMPTY-}\"";
                     "password\\\n\\$abcdefghijklmno";
                     "pass\\\nword\\\n\\\n\\$abcdefghijklmno";
                     "'password'\\\n'$abcdefghijklmno'";
                     "\"password\"\\\n'$abcdefghijklmno'";
                     "$'pass'\"word\"\\\n'$abcdefghijklmno'" ])
            in
            List.iter
              (fun expression ->
                let body = "printf '%s' " ^ expression in
                let native = run shell [ "-fc"; body ] (Clear []) in
                assert_true
                  (shell ^ ", " ^ expression ^ ": " ^ native.stderr)
                  (native.code = Some 0);
                let real = native.stdout in
                assert_true
                  (shell ^ ", " ^ expression ^ ": short real")
                  (String.length real >= 16);
                let captures =
                  [ "helper() { " ^ body ^ "; }\ntypeset -f helper";
                    "alias helper=\"$ALIAS_VALUE\"\n" ^ aliases ]
                  @ (if shell_type = zsh then
                       [ "alias -g helper=\"$ALIAS_VALUE\"\n" ^ aliases;
                         (let script =
                            match
                              Body.snapshot_capture_script zsh
                                capture_non_interactive
                            with
                            | Some s -> s
                            | None -> failwith "zsh supports snapshots"
                          in
                          "quoted() { cat <<'EOF'\n\" \
                           ${(@f)EMPTY:-password\\$abcdefghijklmno}\n\
                           EOF\n}\nhelper() { " ^ body ^ "; }\n"
                          ^ script) ]
                     else [])
                in
                List.iter
                  (fun capture ->
                    let output =
                      run shell [ "-fc"; capture ]
                        (Clear [ ("ALIAS_VALUE", body) ])
                    in
                    assert_true
                      (shell ^ " capture failed: " ^ output.stderr)
                      (output.code = Some 0);
                    let captured = output.stdout in
                    let original =
                      if contains captured "\000" then
                        match parse shell_type captured with
                        | Some c -> c.state ^ c.aliases
                        | None -> failwith "parse failed"
                      else captured
                    in
                    List.iter
                      (fun contains_credential ->
                        let snapshot = ref original in
                        let result =
                          rewrite shell_type snapshot
                            (empty_credentials (fun _ -> false))
                            (fun text ->
                              if contains_credential then
                                text :=
                                  replace_all !text real "dummy";
                              true)
                        in
                        assert_true
                          (shell ^ ", " ^ expression ^ ": "
                          ^ !snapshot)
                          ((result <> None)
                          = not contains_credential);
                        assert_eq_str "snapshot changed" original
                          !snapshot;
                        if not contains_credential then begin
                          let setup =
                            if shell_type = bash then
                              "shopt -s expand_aliases\n"
                            else ""
                          in
                          let replay =
                            run shell
                              [ "-fc";
                                setup ^ !snapshot ^ "\neval helper" ]
                              (Clear [])
                          in
                          assert_true
                            (shell ^ ", " ^ expression ^ ": "
                            ^ replay.stderr)
                            (replay.code = Some 0);
                          assert_eq_str "replay output" real
                            replay.stdout
                        end)
                      [ false; true ])
                  captures)
              expressions
          end)
        [ ("/bin/bash", bash, "alias -p"); ("/bin/zsh", zsh, "alias -L") ])

let () =
  case
    "upstream shell_snapshot \
     zsh_snapshot_checks_functions_before_restoring_quote_options"
    (fun () ->
      if exists "/bin/zsh" then begin
        let real = "token_abcdefghijklmnopqrstuvwx" in
        let original = [ ("GH_TOKEN", real) ] in
        let allowed = [ ("GH_TOKEN", "dummy-github-token") ] in
        let keys = [ "GH_TOKEN" ] in
        let script =
          match
            Body.snapshot_capture_script zsh capture_non_interactive
          with
          | Some s -> s
          | None -> failwith "zsh supports snapshots"
        in
        List.iter
          (fun option ->
            List.iter
              (fun (value, accepted) ->
                let half = String.length value / 2 in
                let first = String.sub value 0 half in
                let second =
                  String.sub value half (String.length value - half)
                in
                let startup = Filename.concat temp_dir "startup.sh" in
                write_file startup
                  (Printf.sprintf
                     "helper() { printf '%%s' '%s''%s'; }\n%s\n" first
                     second option);
                let output =
                  run "/bin/zsh"
                    [ "-fc"; ". \"$1\"\n" ^ script; "snapshot"; startup ]
                    (Clear (original @ [ ("HOME", temp_dir) ]))
                in
                assert_true
                  ("capture failed: " ^ output.stderr)
                  (output.code = Some 0);
                let snapshot = ref output.stdout in
                let rewritten =
                  rewrite zsh snapshot
                    { original; restored = original; configured = [];
                      discovered = allowed; allowed;
                      is_allowed_unset = (fun _ -> false);
                      brokered_keys = keys; brokered_alias_keys = [];
                      allowed_brokered_keys = keys }
                    (replace_virtualize
                       [ (real, List.assoc "GH_TOKEN" allowed) ])
                in
                assert_true
                  (option ^ ": " ^ !snapshot)
                  ((rewritten <> None) = accepted);
                if accepted then begin
                  let path = Filename.concat temp_dir "snapshot.sh" in
                  write_file path !snapshot;
                  let replay =
                    run "/bin/zsh"
                      [ "-fc"; ". \"$1\"; helper"; "snapshot"; path ]
                      (Clear allowed)
                  in
                  assert_true "replay failed" (replay.code = Some 0);
                  assert_eq_str "replay output" value replay.stdout
                end)
              [ (real, false); ("ordinaryvalue", true) ])
          [ "setopt rcquotes"; "unsetopt rcquotes" ]
      end)

let () =
  case "upstream shell_snapshot zsh_snapshot_checks_deferred_quote_modes"
    (fun () ->
      if exists "/bin/zsh" then begin
        let script =
          match
            Body.snapshot_capture_script zsh capture_non_interactive
          with
          | Some s -> s
          | None -> failwith "zsh supports snapshots"
        in
        List.iter
          (fun (real, startup) ->
            let startup_path = Filename.concat temp_dir "startup.sh" in
            write_file startup_path startup;
            let output =
              run "/bin/zsh"
                [ "-fc"; ". \"$1\"\n" ^ script; "snapshot"; startup_path ]
                (Clear [ ("HOME", temp_dir) ])
            in
            assert_true
              ("capture failed: " ^ output.stderr)
              (output.code = Some 0);
            let snapshot = captured_script zsh output.stdout in
            let path = Filename.concat temp_dir "snapshot.sh" in
            write_file path snapshot;
            let replay =
              run "/bin/zsh"
                [ "-fc"; ". \"$1\"; eval helper"; "snapshot"; path ]
                (Clear [])
            in
            assert_true "replay failed" (replay.code = Some 0);
            assert_eq_str "replay output" real replay.stdout;
            let words =
              match Literals.literal_words_direct snapshot zsh with
              | Some w -> w
              | None -> failwith "valid snapshot"
            in
            assert_true
              ("runtime literal was not checked: " ^ snapshot)
              (List.mem real words))
          [ ( "token_ab'cdefghijklmnopqrstuvwx",
              "helper() { printf '%s' \"$(printf '%s' \
               'token_ab''cdefghijklmnopqrstuvwx')\"; }\nsetopt \
               rcquotes\n" );
            ( "token_abcdefghijklmnopqrstuvwxyz0123456789",
              "alias helper=\"setopt rcquotes; printf '%s' \
               'token_abcdefghijklmno''pqrstuvwxyz0123456789'\"\n" );
            ( "token_abcdefghijklmnopqrstuvwxyz0123456789",
              "alias helper=\"printf '%s' 'token_abcdefghijkl'\\\\\n\
               'mnopqrstuvwxyz0123456789'\"\nsetopt rcquotes\n" ) ]
      end)

let () =
  case
    "upstream shell_snapshot \
     zsh_snapshot_checks_rcquotes_without_changing_alias_behavior"
    (fun () ->
      if exists "/bin/zsh" then begin
        let real = "token_ab'cdefghijklmnopqrstuvwx" in
        let original = [ ("VENDOR_PASSWORD", real) ] in
        let allowed =
          [ ("VENDOR_PASSWORD", "token_dummy_abcdefghijklmnopqr") ]
        in
        let brokered_keys = [ "VENDOR_PASSWORD" ] in
        let script =
          match
            Body.snapshot_capture_script zsh capture_non_interactive
          with
          | Some s -> s
          | None -> failwith "zsh supports snapshots"
        in
        List.iter
          (fun (option, option_value) ->
            List.iter
              (fun (value, accepted) ->
                List.iter
                  (fun alias ->
                    let output =
                      run "/bin/zsh"
                        [ "-fc";
                          option ^ "\n" ^ alias
                          ^ "\nunset ALIAS_VALUE\n" ^ script ]
                        (Clear
                           (original
                           @ [ ("HOME", temp_dir);
                               ("ALIAS_VALUE", value) ]))
                    in
                    assert_true
                      ("capture failed: " ^ output.stderr)
                      (output.code = Some 0);
                    let snapshot = ref output.stdout in
                    let rewritten =
                      rewrite zsh snapshot
                        { original; restored = original; configured = [];
                          discovered = allowed; allowed;
                          is_allowed_unset = (fun _ -> false);
                          brokered_keys; brokered_alias_keys = [];
                          allowed_brokered_keys = brokered_keys }
                        (replace_virtualize
                           [ ( real,
                               List.assoc "VENDOR_PASSWORD" allowed ) ])
                    in
                    assert_true
                      (option ^ ", " ^ alias ^ ": " ^ !snapshot)
                      ((rewritten <> None) = accepted);
                    if accepted then begin
                      let path =
                        Filename.concat temp_dir "snapshot.sh"
                      in
                      write_file path !snapshot;
                      let replay =
                        run "/bin/zsh"
                          [ "-fc";
                            ". \"$1\"; eval helper; printf '\\n%s\\n' \
                             $options[rcquotes]";
                            "snapshot"; path ]
                          (Clear allowed)
                      in
                      assert_true "replay failed"
                        (replay.code = Some 0);
                      assert_eq_str "replay output"
                        (value ^ "\n" ^ option_value ^ "\n")
                        replay.stdout
                    end)
                  [ "alias helper=\"printf '%s' \\\"$ALIAS_VALUE\\\"\"";
                    "alias helper=\"printf '%s' ${(qq)ALIAS_VALUE}\"";
                    "alias helper=\"printf '%s' \
                     ${(qq)ALIAS_VALUE}\\\"\\${EMPTY-}\\\"\"" ])
              [ (real, false); ("ordinary'quoted", true) ])
          [ ("setopt rcquotes", "on"); ("unsetopt rcquotes", "off") ]
      end)

let () =
  case
    "upstream shell_snapshot \
     brokered_snapshots_check_static_fragments_next_to_expansions"
    (fun () ->
      let real = "password$abcdefghijklmno" in
      let invocation = Filename.concat temp_dir "invoke.sh" in
      write_file invocation "helper\n";
      let inner_invocation =
        Filename.concat temp_dir "inner-invoke.sh"
      in
      write_file inner_invocation "inner\n";
      List.iter
        (fun (shell, shell_type, aliases) ->
          if exists shell then begin
            let bodies =
              [ ("printf '%s' \"${USER}:password\\$abcdefghijklmno\"",
                 false);
                ("printf '%s' \"${USER}:pass\"'word$abcdefghijklmno'",
                 false);
                ("printf '%s' \"password\\$abcdefghijklmno:${USER}\"",
                 false);
                ( "printf '%s' \
                   \"${USER}:\"$'password\\x24abcdefghijklmno'",
                  false );
                ("printf '%s' \"${USER}:$VENDOR_PASSWORD\"", true);
                ("printf '%s' \"${USER}:ordinary\\$value\"", true);
                ( "cat <<EOF\nAuthorization: \
                   password\\$abcdefghijklmno\nEOF\n",
                  false );
                ( "cat <<EOF\nAuthorization: \
                   pass\\\nword\\$abcdefghijklmno\nEOF\n",
                  false );
                ( "cat <<EOF\n${USER}:password\\$abcdefghijklmno\nEOF\n",
                  false );
                ("cat <<-EOF\n\tpassword\\$abcdefghijklmno\n\tEOF\n",
                 false);
                ( "cat <<'EOF'\npassword\\$abcdefghijklmno\nEOF\n",
                  true );
                ("cat <<EOF\n${USER}:$VENDOR_PASSWORD\nEOF\n", true);
                ("cat <<EOF\nordinary\\$value\nEOF\n", true) ]
              @ (if shell = "/bin/zsh" then
                   [ ( "export \
                        GH_COPY=password\\\n\\$abcdefghijklmno; \
                        printf '%s' \"$GH_COPY\"",
                       false );
                     ( "GH_COPY=password\\\n\\$abcdefghijklmno; printf \
                        '%s' \"$GH_COPY\"",
                       false );
                     ( "password=ordinaryvalue\n'$abcdefghijklmno'; \
                        printf '%s' \"$password\"",
                       true );
                     ( "ali\\\nas inner='printf \"%s\" \
                        \"password\\$abcdefghijklmno\"'",
                       false );
                     ( "builtin ali\\\nas inner='printf \"%s\" \
                        \"password\\$abcdefghijklmno\"'",
                       false );
                     ( "alias inner='printf \"%s\" \
                        \"password'\\\n'\\$abcdefghijklmno\"'",
                       false );
                     ( "alias inner='printf \"%s\" \
                        \"password'\\\n'\\$abcdefghijklmno\"'\"${EMPTY}\"",
                       false );
                     ( "alias \
                        inner=\"${EMPTY}\"'printf \"%s\" \
                        \"password'\\\n'\\$abcdefghijklmno\"'",
                       false );
                     ( "alias inner='printf \"%s\" \
                        \"password'\"${EMPTY}\"\\\n'\\$abcdefghijklmno\"'",
                       true );
                     ( "alias inner='printf \"%s\" \
                        \"ordinary'\\\n'value\"'\"${EMPTY}\"",
                       true );
                     ( "printf '%s' \
                        '${USER}:pass'\\\n'word$abcdefghijklmno'",
                       false );
                     ( "printf '%s' \
                        \"${USER}:pass\"\\\n'word$abcdefghijklmno'",
                       false );
                     ( "printf '%s' \
                        'password'\\\n\"${USER}\\$abcdefghijklmno\"",
                       true );
                     ("printf '%s' 'password\\n$abcdefghijklmno'",
                      true);
                     ("printf '%s' 'password\\\\n$abcdefghijklmno'",
                      true);
                     ( "printf '%s' \
                        \"password\\n\\$abcdefghijklmno\"",
                       true );
                     ( "printf '%s' \
                        password\\\\\\\\\\\n\\$abcdefghijklmno",
                       true );
                     ("printf '%s ' password \\\n\\$abcdefghijklmno",
                      true);
                     ("printf '%s ' password\\\n \\$abcdefghijklmno",
                      true) ]
                 else [])
            in
            List.iter
              (fun (body, accepted) ->
                List.iter
                  (fun script ->
                    let output =
                      run shell [ "-c"; script ]
                        (Clear [ ("ALIAS_VALUE", body) ])
                    in
                    assert_true
                      (shell ^ " capture failed: " ^ output.stderr)
                      (output.code = Some 0);
                    let snapshot = ref output.stdout in
                    let original = !snapshot in
                    let result =
                      rewrite shell_type snapshot
                        (empty_credentials (fun _ -> false))
                        (replace_virtualize [ (real, "dummy") ])
                    in
                    assert_true
                      (shell ^ ": " ^ original)
                      ((result <> None) = accepted);
                    assert_eq_str "snapshot changed" original !snapshot;
                    let invokes_inner = contains body "inner=" in
                    if shell = "/bin/zsh" && (accepted || invokes_inner)
                    then begin
                      let path =
                        Filename.concat temp_dir "snapshot.sh"
                      in
                      write_file path !snapshot;
                      let replay_command =
                        if invokes_inner then ". \"$1\"; . \"$2\"; . \"$3\""
                        else ". \"$1\"; . \"$2\""
                      in
                      let replay =
                        run shell
                          ([ "-c"; replay_command; "snapshot"; path;
                             invocation ]
                          @ if invokes_inner then [ inner_invocation ]
                            else [])
                          (Clear [])
                      in
                      let native_command =
                        if invokes_inner then body ^ "\n. \"$1\""
                        else body
                      in
                      let native =
                        run shell
                          [ "-c"; native_command; "native";
                            inner_invocation ]
                          (Clear [])
                      in
                      assert_true
                        ("replay failed: " ^ replay.stderr)
                        (replay.code = Some 0);
                      assert_true
                        ("native failed: " ^ native.stderr)
                        (native.code = Some 0);
                      assert_eq_str (shell ^ ": " ^ body) native.stdout
                        replay.stdout;
                      if (not accepted) && invokes_inner then
                        assert_eq_str body real native.stdout
                    end)
                  [ "helper() {\n" ^ body ^ "\n}; typeset -f helper";
                    "alias helper=\"$ALIAS_VALUE\"; " ^ aliases ])
              bodies
          end)
        [ ("/bin/bash", bash, "alias -p"); ("/bin/zsh", zsh, "alias -L") ])

let () =
  case
    "upstream shell_snapshot \
     brokered_bash_snapshot_does_not_rewrite_function_syntax"
    (fun () ->
      let startup = Filename.concat temp_dir "startup.sh" in
      let real = "token_abcdefghijklmnopqrstuvwx" in
      let dummy = "token_dummy_abcdefghijklmnopqr" in
      let credential_shaped_function =
        "token_zyxwvutsrqponmlkjihgfedc"
      in
      write_file startup
        (Printf.sprintf
           "helper() {\n  cat <<'EOF'\nexport \
            LEGACY_SETTING=production\nAuthorization: %s\nEOF\n}\n%s() \
            { printf UNEXPECTED_EXECUTION; }\nexport -f helper\nexport \
            GH_TOKEN=%s\n"
           real credential_shaped_function real);
      let output =
        run "/bin/bash"
          [ "-c";
            (match snapshot_script bash with
            | Some s -> s
            | None -> failwith "bash supports snapshots") ]
          (Clear
             [ ("HOME", temp_dir); ("PATH", "/usr/bin:/bin");
               ("BASH_ENV", startup) ])
      in
      assert_true "capture failed" (output.code = Some 0);
      let snapshot = ref output.stdout in
      let original = [ ("GH_TOKEN", real) ] in
      let discovered = [ ("GH_TOKEN", dummy) ] in
      let brokered_keys = [ "GH_TOKEN" ] in
      let snapshot_is_safe =
        rewrite bash snapshot
          { original; restored = original; configured = []; discovered;
            allowed = discovered; is_allowed_unset = (fun _ -> false);
            brokered_keys; brokered_alias_keys = [];
            allowed_brokered_keys = brokered_keys }
          (fun text ->
            if contains !text credential_shaped_function then begin
              text :=
                replace_all !text credential_shaped_function "";
              false
            end
            else begin
              text := replace_all !text real dummy;
              true
            end)
      in
      assert_true "unsafe snapshot accepted" (snapshot_is_safe = None);
      assert_true "real credential missing" (contains !snapshot real);
      assert_true "function name missing"
        (contains !snapshot credential_shaped_function))

let () =
  case
    "upstream shell_snapshot \
     brokered_zsh_tied_alias_respects_policy_override"
    (fun () ->
      if exists "/bin/zsh" then begin
        let real = "token_abcdefghijklmnopqrstuvwx" in
        let dummy = "token_dummy_abcdefghijklmnopqr" in
        let keys = [ "GH_TOKEN" ] in
        let script =
          match
            Body.snapshot_capture_script zsh capture_non_interactive
          with
          | Some s -> s
          | None -> failwith "no script"
        in
        List.iter
          (fun replacement ->
            List.iter
              (fun (source_present, source_allowed) ->
                let unset_source =
                  if source_present then "" else "unset GH_TOKEN"
                in
                let output =
                  run "/bin/zsh"
                    [ "-fc";
                      Printf.sprintf
                        "export -UT AUTH_HEADER auth_header=('Bearer \
                         %s' plain) '|'\n%s\n%s"
                        real unset_source script ]
                    (Clear [ ("GH_TOKEN", real) ])
                in
                assert_true
                  ("capture failed: " ^ output.stderr)
                  (output.code = Some 0);
                let snapshot = ref output.stdout in
                let original =
                  [ ("GH_TOKEN", real);
                    ("AUTH_HEADER", "Bearer " ^ real ^ "|plain") ]
                in
                let original, brokered_keys =
                  if source_present then (original, keys)
                  else (List.remove_assoc "GH_TOKEN" original, [])
                in
                let discovered =
                  List.map
                    (fun (k, v) -> (k, replace_all v real dummy))
                    original
                in
                let configured = [ ("AUTH_HEADER", replacement) ] in
                let allowed =
                  List.remove_assoc "AUTH_HEADER" discovered @ configured
                in
                let allowed, allowed_keys =
                  if source_allowed then (allowed, keys)
                  else (List.remove_assoc "GH_TOKEN" allowed, [])
                in
                let prepared =
                  match
                    rewrite zsh snapshot
                      { original; restored = original; configured;
                        discovered; allowed;
                        is_allowed_unset = (fun _ -> true); brokered_keys;
                        brokered_alias_keys = [];
                        allowed_brokered_keys = allowed_keys }
                      (fun value ->
                        if
                          (not source_allowed)
                          && (contains !value real
                             || contains !value dummy)
                        then false
                        else begin
                          value := replace_all !value real dummy;
                          true
                        end)
                  with
                  | Some p -> p
                  | None ->
                      failwith "policy override keeps the tied alias usable"
                in
                assert_true "aliases differ"
                  (sort_env prepared.aliases
                  = if source_present then configured else []);
                assert_true "real retained"
                  (not (contains !snapshot real));
                let inspect =
                  "printf '%s\\0' \"$AUTH_HEADER\" \
                   \"${auth_header[@]}\"; \
                   AUTH_HEADER='updated|plain'; printf '%s\\0' \
                   \"$AUTH_HEADER\" \"${auth_header[@]}\""
                in
                let outputs =
                  List.map
                    (fun setup ->
                      let output =
                        run "/bin/zsh"
                          [ "-fc"; "set -e; " ^ setup ^ "\n" ^ inspect ]
                          (Clear [ ("AUTH_HEADER", replacement) ])
                      in
                      assert_true
                        ("inspect failed: " ^ output.stderr)
                        (output.code = Some 0);
                      output.stdout)
                    [ !snapshot;
                      "export -UT AUTH_HEADER auth_header '|'" ]
                in
                assert_true "outputs differ"
                  (List.nth outputs 0 = List.nth outputs 1))
              [ (true, true); (true, false); (false, false) ])
          [ ""; "replacement|plain|replacement" ]
      end)

let () =
  case
    "upstream shell_snapshot \
     brokered_snapshot_alias_values_follow_allowed_credential_overrides"
    (fun () ->
      let real = "token_abcdefghijklmnopqrstuvwx" in
      let discovered_dummy = "token_discovered_abcdefghijklm" in
      let configured_dummy = "token_configured_abcdefghijklm" in
      let original =
        [ ("GH_TOKEN", real); ("AUTH_HEADER", "Bearer " ^ real) ]
      in
      let discovered = [ ("GH_TOKEN", discovered_dummy) ] in
      let brokered_keys = [ "GH_TOKEN" ] in
      List.iter
        (fun (source_allowed, alias, expected) ->
          let allowed =
            [ ("GH_TOKEN", configured_dummy); ("AUTH_HEADER", alias) ]
          in
          let allowed, allowed_brokered_keys =
            if source_allowed then (allowed, brokered_keys)
            else (List.remove_assoc "GH_TOKEN" allowed, [])
          in
          let snapshot =
            ref
              (Printf.sprintf
                 "# Snapshot file\n\000\000AUTH_HEADER\000export \
                  AUTH_HEADER='Bearer %s'\n\000\000"
                 real)
          in
          let prepared =
            rewrite bash snapshot
              { original; restored = original; configured = [];
                discovered; allowed; is_allowed_unset = (fun _ -> false);
                brokered_keys; brokered_alias_keys = [];
                allowed_brokered_keys }
              (replace_virtualize [ (real, discovered_dummy) ])
          in
          let expected =
            match expected with
            | Some (value, assignment) ->
                ( "# Snapshot file\n# exports (native declarations)\n"
                  ^ assignment ^ "\n",
                  [ ("AUTH_HEADER", value) ], [] )
            | None -> ("# Snapshot file\n", [], [ "AUTH_HEADER" ])
          in
          let actual =
            match prepared with
            | Some p ->
                Some
                  (p.script, sort_env p.aliases, p.rejected_alias_keys)
            | None -> None
          in
          assert_true "prepared differs" (actual = Some expected))
        [ ( true, "Bearer " ^ discovered_dummy,
            Some
              ( "Bearer " ^ configured_dummy,
                "export AUTH_HEADER='Bearer '\"${GH_TOKEN-}\"" ) );
          (true, "", Some ("", "export AUTH_HEADER=''"));
          (false, "Bearer " ^ discovered_dummy, None) ])

let () =
  case "upstream shell_snapshot brokered_short_alias_respects_policy_override"
    (fun () ->
      let real = "pin_abcdefgh" in
      let dummy = "pin_qrstuvwx" in
      let keys = [ "VENDOR_PASSWORD" ] in
      List.iter
        (fun captured ->
          let original =
            [ ("VENDOR_PASSWORD", captured);
              ("AUTH_HEADER", "Bearer " ^ captured) ]
          in
          let restored =
            [ ("VENDOR_PASSWORD", real);
              ("AUTH_HEADER", "Bearer " ^ real) ]
          in
          let discovered =
            [ ("VENDOR_PASSWORD", dummy);
              ("AUTH_HEADER", "Bearer " ^ dummy) ]
          in
          List.iter
            (fun replacement ->
              let configured = [ ("AUTH_HEADER", replacement) ] in
              let allowed =
                List.remove_assoc "AUTH_HEADER" discovered @ configured
              in
              let snapshot =
                ref
                  (Printf.sprintf
                     "# Snapshot file\n\000\000AUTH_HEADER\000export \
                      AUTH_HEADER='Bearer %s'\n\000\000"
                     captured)
              in
              let prepared =
                match
                  rewrite bash snapshot
                    { original; restored; configured; discovered;
                      allowed; is_allowed_unset = (fun _ -> false);
                      brokered_keys = keys; brokered_alias_keys = [];
                      allowed_brokered_keys = keys }
                    (replace_virtualize
                       [ (real, dummy); (captured, dummy) ])
                with
                | Some p -> p
                | None ->
                    failwith "policy override keeps short aliases usable"
              in
              assert_true "aliases differ"
                (sort_env prepared.aliases = configured);
              assert_true "real retained"
                (not (contains !snapshot real));
              assert_true "captured retained"
                (not (contains !snapshot captured));
              let output =
                run "/bin/bash"
                  [ "-c";
                    !snapshot ^ "\nprintf '%s' \"$AUTH_HEADER\"" ]
                  (Clear [])
              in
              assert_true "replay failed" (output.code = Some 0);
              assert_eq_str "replay output" replacement output.stdout)
            [ ""; "replacement" ])
        [ real; "pin_ijklmnop" ])

let () =
  case "upstream shell_snapshot brokered_snapshot_aliases_follow_captured_dummies"
    (fun () ->
      List.iter
        (fun (real, captured, dummy) ->
          let original =
            [ ("VENDOR_PASSWORD", captured);
              ("AUTH_HEADER", "Bearer " ^ captured);
              ("READONLY_HEADER", "Bearer " ^ captured) ]
          in
          let restored =
            ("VENDOR_PASSWORD", real)
            :: List.remove_assoc "VENDOR_PASSWORD" original
          in
          let allowed =
            [ ("VENDOR_PASSWORD", dummy);
              ("AUTH_HEADER", "Bearer " ^ dummy);
              ("READONLY_HEADER", "Bearer " ^ dummy) ]
          in
          let keys = [ "VENDOR_PASSWORD" ] in
          let snapshot =
            ref
              (Printf.sprintf
                 "# Snapshot file\n\000\000AUTH_HEADER\000export \
                  AUTH_HEADER='Bearer %s'\n\000READONLY_HEADER\000declare \
                  -rx READONLY_HEADER='Bearer %s'\n\000\000"
                 captured captured)
          in
          let rewrite_result =
            match
              rewrite bash snapshot
                { original; restored; configured = [];
                  discovered = allowed; allowed;
                  is_allowed_unset = (fun _ -> false);
                  brokered_keys = keys; brokered_alias_keys = [];
                  allowed_brokered_keys = keys }
                (replace_virtualize
                   [ ("Bearer " ^ real, "Bearer " ^ dummy);
                     ("Bearer " ^ captured, "Bearer " ^ dummy) ])
            with
            | Some p -> p
            | None -> failwith "captured dummy aliases should be rewritten"
          in
          assert_true "aliases differ"
            (sort_env rewrite_result.aliases
            = [ ("AUTH_HEADER", "Bearer " ^ dummy);
                ("READONLY_HEADER", "Bearer " ^ dummy) ]);
          let replay =
            run "/bin/bash"
              [ "-c";
                !snapshot
                ^ "\nprintf '%s\\n%s' \"$AUTH_HEADER\" \
                   \"$READONLY_HEADER\"" ]
              (Clear [ ("VENDOR_PASSWORD", real) ])
          in
          assert_true "replay failed" (replay.code = Some 0);
          assert_eq_str "replay output"
            ("Bearer " ^ real ^ "\nBearer " ^ real)
            replay.stdout;
          if exists "/bin/zsh" then begin
            let script =
              match
                Body.snapshot_capture_script zsh capture_non_interactive
              with
              | Some s -> s
              | None -> failwith "no script"
            in
            let capture_output =
              run "/bin/zsh"
                [ "-fc"; "readonly READONLY_HEADER\n" ^ script ]
                (Clear (original @ [ ("PATH", "/usr/bin:/bin") ]))
            in
            assert_true "capture failed"
              (capture_output.code = Some 0);
            let snapshot = ref capture_output.stdout in
            let rewritten =
              match
                rewrite zsh snapshot
                  { original; restored; configured = [];
                    discovered = allowed; allowed;
                    is_allowed_unset = (fun _ -> false);
                    brokered_keys = keys; brokered_alias_keys = [];
                    allowed_brokered_keys = keys }
                  (replace_virtualize
                     [ (real, dummy); (captured, dummy) ])
              with
              | Some p -> p
              | None ->
                  failwith
                    "omitted readonly exports retain their alias metadata"
            in
            assert_true "zsh aliases differ"
              (sort_env rewritten.aliases
              = sort_env rewrite_result.aliases);
            let replay =
              run "/bin/zsh"
                [ "-fc";
                  "readonly READONLY_HEADER\n" ^ !snapshot
                  ^ "\n[[ $parameters[READONLY_HEADER] == *readonly* ]] \
                     || exit 1\nprintf '%s' \"$READONLY_HEADER\"" ]
                (Clear
                   [ ("VENDOR_PASSWORD", real);
                     ("READONLY_HEADER", "Bearer " ^ real) ])
            in
            assert_true "zsh replay failed" (replay.code = Some 0);
            assert_eq_str "zsh replay output" ("Bearer " ^ real)
              replay.stdout
          end)
        [ ( "token_abcdefghijklmnopqrstuvwx",
            "token_captured_abcdefghijklmnop",
            "token_dummy_abcdefghijklmnopqr" );
          ("pin_abcdefgh", "pin_ijklmnop", "pin_ijklmnop");
          ("pin_abcdefgh", "pin_ijklmnop", "pin_qrstuvwx") ])

let () =
  case
    "upstream shell_snapshot brokered_snapshot_rejects_shell_escaped_credentials"
    (fun () ->
      let real = "token_ab'cdefgh" in
      let dummy = "token_xy'zabcde" in
      let escaped = replace_all real "'" "'\\''" in
      let snapshot =
        ref
          (Printf.sprintf
             "# Snapshot file\n# aliases 1\nalias helper='tool %s'\n# \
              exports 0\n"
             escaped)
      in
      let original = !snapshot in
      let snapshot_is_safe =
        rewrite bash snapshot (empty_credentials (fun _ -> false))
          (replace_virtualize [ (real, dummy) ])
      in
      assert_true "escaped credential accepted"
        (snapshot_is_safe = None);
      assert_eq_str "snapshot changed" original !snapshot)

let () =
  case "upstream shell_snapshot zsh_snapshot_restores_tied_path"
    (fun () ->
      if exists "/bin/zsh" then begin
        let path_with_spaces =
          Filename.concat
            (Filename.concat temp_dir "path with spaces")
            "bin"
        in
        let plain_path =
          Filename.concat (Filename.concat temp_dir "plain-path") "bin"
        in
        let expected_path =
          path_with_spaces ^ ":" ^ plain_path ^ ":/usr/bin:/bin"
        in
        write_file (Filename.concat temp_dir ".zshrc")
          (Printf.sprintf
             "export -UT PATH path=('%s' '%s' '%s' /usr/bin /bin)\n"
             path_with_spaces plain_path plain_path);
        let script =
          match snapshot_script zsh with
          | Some s -> s
          | None -> failwith "zsh supports snapshots"
        in
        let snapshot_output =
          run "/bin/zsh" [ "-f"; "-c"; script ]
            (Clear
               [ ("PATH", "/usr/bin:/bin"); ("ZDOTDIR", temp_dir) ])
        in
        assert_true "capture failed" (snapshot_output.code = Some 0);
        let snapshot_path = Filename.concat temp_dir "snapshot.sh" in
        let snapshot = captured_script zsh snapshot_output.stdout in
        write_file snapshot_path snapshot;
        let restored =
          run "/bin/zsh"
            [ "-f"; "-c"; "set -e; . \"$1\"; print -r -- \"$PATH\"";
              "zsh"; snapshot_path ]
            (Clear [ ("PATH", "/usr/bin:/bin") ])
        in
        assert_true "restore failed" (restored.code = Some 0);
        assert_eq_str "restored PATH" expected_path
          (Body.trim restored.stdout);
        assert_true "snapshot should capture the tied PATH export"
          (String.split_on_char '\n' snapshot
          |> List.exists (fun line ->
                 Body.starts_with ~prefix:"export -UT PATH path=" line));
        write_file (Filename.concat temp_dir ".zshrc")
          "readonly PATH\n";
        let readonly_output =
          run "/bin/zsh" [ "-f"; "-c"; script ]
            (Clear
               [ ("PATH", "/usr/bin:/bin"); ("ZDOTDIR", temp_dir) ])
        in
        assert_true "readonly capture failed"
          (readonly_output.code = Some 0);
        let readonly_snapshot =
          captured_script zsh readonly_output.stdout
        in
        write_file snapshot_path readonly_snapshot;
        let readonly_restored =
          run "/bin/zsh"
            [ "-f"; "-c";
              "set -e; . \"$1\"; export PATH='/codex-path':\"$PATH\"; \
               print -r -- \"$PATH\"";
              "zsh"; snapshot_path ]
            (Clear [ ("PATH", "/usr/bin:/bin") ])
        in
        assert_true "readonly restore failed"
          (readonly_restored.code = Some 0);
        assert_eq_str "readonly restored PATH"
          "/codex-path:/usr/bin:/bin"
          (Body.trim readonly_restored.stdout);
        assert_true
          "snapshot should not capture the readonly tied PATH export"
          (not
             (String.split_on_char '\n' readonly_snapshot
             |> List.exists (fun line ->
                    Body.starts_with ~prefix:"export -rT PATH path="
                      line)))
      end)

let () =
  case
    "upstream shell_snapshot \
     streamed_snapshot_preserves_alias_and_option_parse_order"
    (fun () ->
      List.iter
        (fun (shell, shell_type, options, expected) ->
          if exists shell then begin
            let setup =
              options
              ^ "\nhelper() { printf helper; }\nfunction : () { exit \
                 41; }\nalias snapshot_alias=\"printf 'one''two'\"\n"
            in
            let results = ref [] in
            List.iter
              (fun (source_capture, source_replay) ->
                let capture =
                  match
                    if source_capture then
                      Body.snapshot_source_capture_script shell_type
                        capture_non_interactive
                    else
                      Body.snapshot_capture_script shell_type
                        capture_non_interactive
                  with
                  | Some s -> s
                  | None -> failwith "no capture script"
                in
                let shadow =
                  if source_capture && shell_type = zsh then
                    "alias alias=false\n"
                  else ""
                in
                let output =
                  run shell [ "-c"; setup ^ shadow ^ capture ]
                    (Inherit ([], []))
                in
                assert_true
                  (shell ^ " capture failed: " ^ output.stderr)
                  (output.code = Some 0);
                let captured =
                  match parse shell_type output.stdout with
                  | Some c -> c
                  | None -> failwith "parse failed"
                in
                let path = Filename.concat temp_dir "state" in
                write_file path (Body.render_state captured);
                let restore =
                  if source_replay then ". \"$1\""
                  else "eval \"$(cat \"$1\")\""
                in
                let command =
                  restore
                  ^ "\n\\alias snapshot_alias\neval \
                     snapshot_alias\nhelper\n"
                in
                let output =
                  run shell
                    [ "-c"; command; "snapshot-test"; path ]
                    (Inherit ([], []))
                in
                assert_true
                  (shell ^ " replay failed: " ^ output.stderr)
                  (output.code = Some 0);
                assert_true "alias missing"
                  (contains output.stdout "snapshot_alias=");
                assert_true "expected suffix missing"
                  (Body.ends_with ~suffix:expected output.stdout);
                results := (output.stdout, output.stderr) :: !results)
              [ (false, true); (true, true); (true, false) ];
            let results = List.rev !results in
            assert_true (shell ^ ": results differ")
              (List.nth results 0 = List.nth results 1
              && List.nth results 0 = List.nth results 2)
          end)
        [ ("/bin/bash", bash, "shopt -s expand_aliases", "onetwohelper");
          ( "/bin/zsh", zsh, "module_path=()\nsetopt RC_QUOTES",
            "one'twohelper" );
          ( "/bin/zsh", zsh, "module_path=()\nsetopt NO_RC_QUOTES",
            "onetwohelper" ) ])

(* ---- resident negative probes (fail-open shapes) ---- *)

let () =
  let real = "password$abcdefghijklmno" in
  let rejects name shell_type snapshot =
    let snapshot = ref snapshot in
    let before = !snapshot in
    check name
      (rewrite shell_type snapshot (empty_credentials (fun _ -> false))
         (replace_virtualize [ (real, "dummy") ])
      = None
      && !snapshot = before)
  in
  rejects "probe credential in case pattern rejected" bash
    "case x in password\\$abcdefghijklmno) :;; esac\n";
  rejects "probe credential in test command rejected" bash
    "[[ x == password\\$abcdefghijklmno ]]\n";
  rejects "probe credential in arithmetic rejected" bash
    "x=$((password$abcdefghijklmno))\n";
  rejects "probe credential in process substitution rejected" bash
    "cat <(printf '%s' 'password$abcdefghijklmno')\n";
  rejects "probe credential in redirect destination rejected" bash
    "printf x > 'password$abcdefghijklmno'\n";
  rejects "probe credential in for list rejected" bash
    "for i in 'password$abcdefghijklmno'; do :; done\n";
  rejects "probe credential in expansion default rejected" bash
    "printf '%s' \"${EMPTY:-password\\$abcdefghijklmno}\"\n";
  rejects "probe unterminated quote fragment still rejected" bash
    "printf '%s' 'password$abcdefghijklmno\n";
  check "probe ordinary snapshot accepted"
    (let snapshot =
       ref "helper() { printf '%s' ordinary; }\nalias h='printf x'\n"
     in
     rewrite bash snapshot (empty_credentials (fun _ -> false))
       (replace_virtualize [ (real, "dummy") ])
     <> None);
  check "probe literal sweep sees heredoc segment"
    (match
       Literals.literal_words_direct
         "cat <<EOF\nAuthorization: password\\$abcdefghijklmno\nEOF\n"
         bash
     with
    | Some words ->
        List.exists (fun w -> contains w real) words
    | None -> false)


let total = total
