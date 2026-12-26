(* Cli unit-test surface, second executable-pinning round
   (2026-12-26; upstream 52baeae).  Lion four-class split:
   pure semantics run against production functions below;
   mock-IO cases run the decision layer with classified
   outcomes (no spawned binary, no socket); blocked cases
   are registered, not fake-pinned; implementation-detail
   assertions (insta snapshots, Debug spellings) stay with
   the registries.

   Registry (cli line only, no cross-track sum):
   - Denominator: 447 upstream unit tests (cli/src 357,
     exec/src 76, arg0/src 14; 49 files), assertion
     semantics transcribed for all 447 earlier.
   - Executably pinned before this round: 69 of 447
     (34 fix-round-16 subset + 24 exec/config-override
     transcription + 11 doctor/output).
   - This round: +37 pinned executably --
     remote_control_cmd 11/11 (8 pure + 3 mock-IO tokio
     foreground-wait races), doctor/title 8/8,
     doctor/security 6/6, doctor/progress 4/4,
     sandbox_setup 5/5, logs_client 3/5.
     Cumulative pinned: 106 of 447.  Remaining: 341.
   - Blocked, not fake-pinned: logs_client
     direct_db_skips_codex_home_config and
     direct_db_preserves_non_utf8_path need
     resolve_sqlite_config (state-DB wiring, protocol
     track) plus non-UTF8 OsString argv; the cli half
     (--db overrides --codex-home in the spec) is already
     resident in the selftest.
   - Deviation found by pinning (fail-open first): the
     foreground app-server exit errors appended the cause
     to the anyhow context; upstream Display is the
     outermost context only (the unit test asserts the
     exact context string for a task that failed with a
     cause).  Fixed in codex_cli_remote_control_foreground
     (exited-before-ready and wait-foreground arms).
     Also added the missing daemon lifecycle JSON builder
     (rc_daemon_lifecycle_json) so the daemon start JSON
     case runs production field/skip semantics instead of
     a test-side object.
   - ococ overlap: none (no codex remote-control / doctor
     title / endpoint-security surface in ococ).

   Assertions are upstream input -> output/error semantics
   1:1, never loosened to pass; each case also pins a
   neighbouring negative form where one exists. *)

open Codex_cli_parse

let contains hay needle =
  let n = String.length needle and h = String.length hay in
  let rec go i = i + n <= h && (String.sub hay i n = needle || go (i + 1)) in
  n = 0 || go 0

let lower = String.lowercase_ascii

(* ---- remote_control_cmd.rs (11) ---- *)

module Rc = Effect_decisions
module Fg = Remote_control_foreground

let rc_status status : Rc.rc_ready_status =
  {
    status;
    server_name = "owen-mbp";
    environment_id = Some "env_test";
    timed_out = (status = Rc.Rc_connecting);
  }

let rc_daemon_json =
  Rc.rc_daemon_lifecycle_json
    {
      Rc.daemon_status = "started";
      daemon_backend = None;
      daemon_pid = Some 42;
      daemon_managed_codex_path = "/opt/codex/bin/codex";
      daemon_managed_codex_version = Some "1.0.0";
      daemon_socket_path = "/tmp/app-server-control.sock";
      daemon_cli_version = Some "1.0.0";
      daemon_app_server_version = Some "2.0.0";
    }

let pairing manual : Rc.rc_pairing_response =
  {
    pairing_code = "pairing-code";
    manual_pairing_code = manual;
    environment_id = "env_test";
    expires_at = 1_700_000_000;
  }

let remote_control_probes =
  [
    ( "remote_control_human_start_messages_use_server_name",
      Rc.rc_start_human_lines ~mode:`Daemon (rc_status Rc.Rc_connected)
      = Ok [ "This machine is available for remote control as owen-mbp." ]
      && Rc.rc_start_human_lines ~mode:`Daemon (rc_status Rc.Rc_connecting)
         = Ok
             [ "Remote control is enabled on owen-mbp and still connecting." ]
      && Rc.rc_ensure_startable (rc_status Rc.Rc_errored)
         = Error
             "Remote control is enabled on owen-mbp but the connection is \
              errored."
      && Rc.rc_ensure_startable (rc_status Rc.Rc_disabled)
         = Error "Remote control is disabled on owen-mbp."
      (* negative: connected/connecting are startable *)
      && Rc.rc_ensure_startable (rc_status Rc.Rc_connected) = Ok ()
      && Rc.rc_ensure_startable (rc_status Rc.Rc_connecting) = Ok () );
    ( "remote_control_human_lines_include_foreground_stop_hint_only",
      Rc.rc_start_human_lines ~mode:`Foreground (rc_status Rc.Rc_connected)
      = Ok
          [
            "This machine is available for remote control as owen-mbp.";
            "Press Ctrl-C to stop.";
          ]
      && Rc.rc_start_human_lines ~mode:`Daemon (rc_status Rc.Rc_connected)
         = Ok [ "This machine is available for remote control as owen-mbp." ]
      (* negative: errored foreground gets no stop hint, it fails *)
      && (match
            Rc.rc_start_human_lines ~mode:`Foreground (rc_status Rc.Rc_errored)
          with
         | Error _ -> true
         | Ok _ -> false) );
    ( "daemon_app_server_human_lines_include_path_and_version",
      Rc.rc_daemon_human_lines ~managed_codex_path:"/opt/codex/bin/codex"
        ~managed_codex_version:(Some "1.0.0")
      = [
          "Daemon used app-server:";
          "  path: /opt/codex/bin/codex";
          "  version: 1.0.0";
        ]
      (* negative neighbour: missing version is unknown, not blank *)
      && Rc.rc_daemon_human_lines ~managed_codex_path:"/opt/codex/bin/codex"
           ~managed_codex_version:None
         = [
             "Daemon used app-server:";
             "  path: /opt/codex/bin/codex";
             "  version: unknown";
           ] );
    ( "remote_control_json_output_marks_foreground_or_daemon",
      Rc.json_to_string
        (Rc.rc_start_json_foreground (rc_status Rc.Rc_connected))
      = "{\"mode\":\"foreground\",\"status\":\"connected\",\"serverName\":\
         \"owen-mbp\",\"environmentId\":\"env_test\",\"timedOut\":false}"
      && Rc.json_to_string
           (Rc.rc_start_json_daemon ~daemon_json:rc_daemon_json
              (rc_status Rc.Rc_connected))
         = "{\"mode\":\"daemon\",\"status\":\"connected\",\"serverName\":\
            \"owen-mbp\",\"environmentId\":\"env_test\",\"timedOut\":false,\
            \"daemon\":{\"status\":\"started\",\"pid\":42,\
            \"managedCodexPath\":\"/opt/codex/bin/codex\",\
            \"managedCodexVersion\":\"1.0.0\",\"socketPath\":\
            \"/tmp/app-server-control.sock\",\"cliVersion\":\"1.0.0\",\
            \"appServerVersion\":\"2.0.0\"}}"
      (* negative: backend None is skipped, never null *)
      && not (contains (Rc.json_to_string rc_daemon_json) "backend") );
    ( "remote_control_daemon_json_rejects_unstartable_status",
      (* print_remote_control_start_output checks startability
         before either rendering, JSON included *)
      Fg.start_output_check_point = Fg.Check_before_render
      && Rc.rc_ensure_startable (rc_status Rc.Rc_errored)
         = Error
             "Remote control is enabled on owen-mbp but the connection is \
              errored."
      (* negative: connected daemon JSON is not rejected *)
      && Rc.rc_ensure_startable (rc_status Rc.Rc_connected) = Ok () );
    ( "remote_control_pairing_human_output_labels_the_manual_code",
      Rc.rc_pairing_human (pairing (Some "ABCD-EFGH"))
      = Ok "Pairing code: ABCD-EFGH"
      (* negative: the opaque pairing code is not the human label *)
      && Rc.rc_pairing_human (pairing (Some "ABCD-EFGH"))
         <> Ok "Pairing code: pairing-code" );
    ( "remote_control_pairing_json_output_preserves_pairing_artifacts",
      Rc.json_to_string (Rc.rc_pairing_json (pairing (Some "ABCD-EFGH")))
      = "{\"pairingCode\":\"pairing-code\",\"manualPairingCode\":\
         \"ABCD-EFGH\",\"environmentId\":\"env_test\",\"expiresAt\":1700000000}"
      (* negative neighbour: absent manual code serializes null *)
      && contains
           (Rc.json_to_string (Rc.rc_pairing_json (pairing None)))
           "\"manualPairingCode\":null" );
    ( "remote_control_pairing_human_output_requires_manual_code",
      Rc.rc_pairing_human (pairing None)
      = Error
          "remote-control pairing response did not include a manual pairing \
           code" );
    (* mock-IO: classified race outcomes, no spawned task *)
    ( "foreground_wait_aborts_app_server_on_stop_signal",
      Fg.foreground_wait_outcome Fg.Wait_stop_signal = Ok ()
      && Fg.startup_followup Fg.Startup_stopped = Fg.Abort_and_return_ok
      (* negative: an app-server error exit is not a clean stop *)
      && (match
            Fg.foreground_wait_outcome
              (Fg.Wait_app_server_exited (Fg.Joined_error "boom"))
          with
         | Error _ -> true
         | Ok _ -> false) );
    ( "foreground_start_wait_stops_before_ready",
      Fg.startup_race_outcome Fg.Race_stop_signal = Fg.Startup_stopped
      && Fg.wait_for_stop_signal ~already_stopped:true = `Return_now
      (* negative: ready arm is a different outcome *)
      && Fg.startup_race_outcome (Fg.Race_ready (Ok ())) = Fg.Startup_ready );
    ( "foreground_start_wait_reports_app_server_exit_before_ready",
      Fg.startup_race_outcome
        (Fg.Race_app_server_exited
           (Fg.Joined_error "startup failed before socket bind"))
      = Fg.Startup_app_server_exited
          "foreground app-server exited before remote control became ready"
      (* negative: cause text must not leak into the Display string *)
      && not
           (contains
              (Fg.foreground_app_server_exited_before_ready
                 (Fg.Joined_error "startup failed before socket bind"))
              "startup failed") );
  ]

(* ---- doctor/title.rs (8) ---- *)

let title_check ~configured_items ~cwd ~project_root =
  Doctor.terminal_title_check_from_inputs ~configured_items ~cwd ~project_root

let has_detail check detail = List.mem detail check.Doctor.details

let has_project_detail check =
  List.exists
    (fun d ->
      String.length d >= 21 && String.sub d 0 21 = "terminal title projec")
    check.Doctor.details

let title_probes =
  [
    ( "terminal_title_reports_default_items_and_git_project_name",
      let c =
        title_check ~configured_items:None ~cwd:"/repo/subdir"
          ~project_root:(Some ("git repo root", "/repo"))
      in
      c.Doctor.summary = "terminal title default"
      && has_detail c "terminal title items: activity, project-name"
      && has_detail c "terminal title project source: git repo root"
      && has_detail c "terminal title project value: repo" );
    ( "terminal_title_reports_disabled_configuration",
      let c =
        title_check ~configured_items:(Some []) ~cwd:"/workspace"
          ~project_root:None
      in
      c.Doctor.summary = "terminal title disabled"
      && has_detail c "terminal title items: none"
      && has_detail c "terminal title activity: false"
      && not (has_project_detail c) );
    ( "terminal_title_reports_project_config_fallback",
      let c =
        title_check ~configured_items:(Some [ "project" ])
          ~cwd:"/workspace/project/subdir"
          ~project_root:(Some ("project config", "/workspace/project"))
      in
      c.Doctor.summary = "terminal title configured"
      && has_detail c "terminal title project source: project config"
      && has_detail c "terminal title project value: project" );
    ( "terminal_title_accepts_configured_items",
      let c =
        title_check
          ~configured_items:
            (Some [ "thread-credits"; "estimated-thread-cost"; "daybreak" ])
          ~cwd:"/workspace/project" ~project_root:None
      in
      c.Doctor.status = Doctor.Ok_status
      && c.Doctor.summary = "terminal title configured"
      && has_detail c
           "terminal title items: thread-credits, estimated-thread-cost, \
            daybreak"
      && c.Doctor.issues = [] );
    ( "terminal_title_omits_project_when_project_item_is_not_selected",
      let c =
        title_check ~configured_items:(Some [ "model" ])
          ~cwd:"/workspace/project"
          ~project_root:(Some ("project config", "/workspace/project"))
      in
      c.Doctor.summary = "terminal title configured"
      && not (has_project_detail c) );
    ( "terminal_title_warns_for_invalid_configured_items",
      let c =
        title_check
          ~configured_items:(Some [ "project"; "bogus"; "activity"; "bogus" ])
          ~cwd:"/workspace/project"
          ~project_root:(Some ("project config", "/workspace/project"))
      in
      c.Doctor.status = Doctor.Warning
      && c.Doctor.summary = "terminal title configured with invalid items"
      && has_detail c "terminal title items: project-name, activity"
      && has_detail c "terminal title invalid items: \"bogus\""
      && List.length c.Doctor.issues = 1 );
    ( "terminal_title_warns_when_all_configured_items_are_invalid",
      let c =
        title_check ~configured_items:(Some [ "bogus" ])
          ~cwd:"/workspace/project" ~project_root:None
      in
      c.Doctor.status = Doctor.Warning
      && has_detail c "terminal title items: none"
      && has_detail c "terminal title invalid items: \"bogus\""
      (* negative: all-invalid is not the disabled summary *)
      && c.Doctor.summary <> "terminal title disabled" );
    ( "terminal_title_project_value_uses_tui_truncation_shape",
      let c =
        title_check ~configured_items:(Some [ "project" ])
          ~cwd:"/workspace/abcdefghijklmnopqrstuvwxyz"
          ~project_root:
            (Some ("project config", "/workspace/abcdefghijklmnopqrstuvwxyz"))
      in
      has_detail c "terminal title project value: abcdefghijklmnopqrstu..."
      (* negative neighbour: exactly 24 chars is not truncated *)
      && Doctor.truncate_title_part "abcdefghijklmnopqrstuvwx"
         = "abcdefghijklmnopqrstuvwx" );
  ]

(* ---- doctor/security_tests.rs (6) ---- *)

let endpoint inspection =
  Doctor.endpoint_check_from_inspection ~os:"linux" inspection

let security_probes =
  [
    ( "no_endpoint_products_require_no_remediation",
      let c = endpoint (Doctor.Endpoint_complete []) in
      c.Doctor.status = Doctor.Ok_status
      && c.Doctor.remediation = None
      && c.Doctor.issues = [] );
    ( "unavailable_endpoint_inspection_does_not_require_remediation",
      let c = endpoint Doctor.Endpoint_unavailable in
      c.Doctor.status = Doctor.Warning
      && contains (lower c.Doctor.summary) "unavailable"
      && c.Doctor.details = [ "endpoint products: unavailable" ]
      && c.Doctor.remediation = None
      && c.Doctor.issues = [] );
    ( "each_endpoint_product_requires_vendor_specific_app_exclusions",
      let cases =
        [
          ("CrowdStrike Falcon", [ "certificate"; "ioa" ]);
          ("BeyondTrust Privilege Management", [ "application" ]);
          ("Microsoft Defender", [ "executable"; "path"; "certificate" ]);
          ("SentinelOne", [ "signer"; "hash"; "path" ]);
          ("Jamf Protect", [ "threat prevention" ]);
        ]
      in
      List.for_all
        (fun (product, strategies) ->
          let c = endpoint (Doctor.Endpoint_complete [ product ]) in
          let remediation =
            lower (Option.value c.Doctor.remediation ~default:"")
          in
          let json = lower (Doctor.check_to_json c) in
          match c.Doctor.issues with
          | [ issue ] ->
              let remedy = lower (Option.value issue.Doctor.remedy ~default:"") in
              c.Doctor.status = Doctor.Warning
              && List.exists
                   (fun d ->
                     String.length d >= 19
                     && String.sub d 0 19 = "exclusion targets: ")
                   c.Doctor.details
              && remediation
                 = "ask your security administrator to verify codex \
                    exclusions and required helper allowances"
              && not (contains json "chatgpt")
              && issue.Doctor.severity = Doctor.Warning
              && contains (lower issue.Doctor.cause) (lower product)
              && contains issue.Doctor.cause "Verify Codex exclusions."
              && List.exists (contains remedy) strategies
              && not (contains remedy "administrator-approved")
              && not (contains remedy ";")
              && List.for_all
                   (fun sentence ->
                     List.length
                       (List.filter
                          (fun w -> w <> "")
                          (String.split_on_char ' ' sentence))
                     <= 20)
                   (String.split_on_char '.' remedy)
              && (product <> "BeyondTrust Privilege Management"
                  || (contains remedy "rule" && contains remedy "blocking"
                      && contains remedy
                           "do not grant administrator privileges"))
              && (product <> "Microsoft Defender"
                  || (contains remedy "attack surface reduction"
                      && contains remedy "controlled folder access"))
              && (product <> "CrowdStrike Falcon"
                  || (contains remedy "sensor visibility"
                      && contains remedy "descendant"))
              && (product <> "Jamf Protect"
                  || (contains remedy "exception"
                      && contains remedy "signing"))
          | _ -> false)
        cases );
    ( "multiple_endpoint_products_each_get_distinct_guidance",
      let products = [ "CrowdStrike Falcon"; "Microsoft Defender" ] in
      let c = endpoint (Doctor.Endpoint_complete products) in
      c.Doctor.status = Doctor.Warning
      && List.length c.Doctor.issues = List.length products
      && List.for_all
           (fun product ->
             List.length
               (List.filter
                  (fun issue ->
                    contains (lower issue.Doctor.cause) (lower product))
                  c.Doctor.issues)
             = 1)
           products );
    ( "endpoint_product_guidance_preserves_structured_json_contract",
      let c = endpoint (Doctor.Endpoint_complete [ "Microsoft Defender" ]) in
      let json = Doctor.check_to_json c in
      contains json "\"id\": \"security.endpoint\""
      && contains json "\"category\": \"security\""
      && contains json "\"status\": \"warning\""
      && contains json "\"endpoint products\": \"Microsoft Defender\""
      && contains json "\"exclusion targets\": \""
      && List.length c.Doctor.issues = 1
      && (match c.Doctor.issues with
         | [ issue ] -> issue.Doctor.remedy <> None
         | _ -> false) );
    ( "detected_products_preserve_partial_inspection_visibility",
      let c = endpoint (Doctor.Endpoint_partial [ "Microsoft Defender" ]) in
      c.Doctor.status = Doctor.Warning
      && has_detail c "additional endpoint products: unavailable"
      && List.length c.Doctor.issues = 1
      (* negative: complete inspection carries no such detail *)
      && not
           (has_detail
              (endpoint (Doctor.Endpoint_complete [ "Microsoft Defender" ]))
              "additional endpoint products: unavailable") );
  ]

(* ---- doctor/progress.rs (4) ---- *)

let progress_probes =
  [
    ( "progress_is_quiet_for_json",
      not
        (Doctor.should_show_progress ~json:true ~term:(Some "xterm-256color")
           ~stderr_is_tty:true) );
    ( "progress_is_quiet_for_non_tty",
      not
        (Doctor.should_show_progress ~json:false ~term:(Some "xterm-256color")
           ~stderr_is_tty:false) );
    ( "progress_is_quiet_for_dumb_terminal",
      not
        (Doctor.should_show_progress ~json:false ~term:(Some "dumb")
           ~stderr_is_tty:true)
      (* negative neighbour: unset TERM still shows on a tty *)
      && Doctor.should_show_progress ~json:false ~term:None ~stderr_is_tty:true );
    ( "progress_is_shown_for_human_tty_output",
      Doctor.should_show_progress ~json:false ~term:(Some "xterm-256color")
        ~stderr_is_tty:true );
  ]

(* ---- sandbox_setup.rs (5) ---- *)

let parse_setup args : (Clap.matches option, string) result =
  match args with
  | "setup" :: rest -> (
      match Clap.parse Spec.sandbox_setup_command rest with
      | Parsed m -> Ok (Some m)
      | Error msg -> Error msg
      | Help _ | Version -> Error "help/version")
  | _ -> Ok None

let missing_required : (Clap.matches option, string) result -> bool = function
  | Error msg -> contains msg "the following required arguments were not provided"
  | Ok _ -> false

let sandbox_setup_probes =
  [
    ( "parses_managed_user_identity",
      match
        parse_setup
          [
            "setup"; "--elevated"; "--user"; "DOMAIN\\alice"; "--codex-home";
            "C:\\Users\\alice\\.codex";
          ]
      with
      | Ok (Some m) ->
          Clap.get_flag m "elevated_sandbox_level"
          && Clap.get_one m "user" = Some "DOMAIN\\alice"
          && not (Clap.get_flag m "current_user")
          && Clap.get_one m "codex_home" = Some "C:\\Users\\alice\\.codex"
      | _ -> false );
    ( "requires_explicit_user_identity",
      missing_required (parse_setup [ "setup"; "--elevated" ])
      (* negative: --current-user satisfies the identity group *)
      && (match parse_setup [ "setup"; "--elevated"; "--current-user" ] with
         | Ok (Some _) -> true
         | _ -> false) );
    ( "requires_codex_home_for_managed_user",
      missing_required
        (parse_setup [ "setup"; "--elevated"; "--user"; "DOMAIN\\alice" ]) );
    ( "parses_setup_from_sandbox_command_args",
      match
        parse_setup
          [
            "setup"; "--elevated"; "--user"; "DOMAIN\\alice"; "--codex-home";
            "C:\\Users\\alice\\.codex";
          ]
      with
      | Ok (Some m) -> Clap.get_one m "user" = Some "DOMAIN\\alice"
      | _ -> false );
    ( "ignores_non_setup_sandbox_command_args",
      parse_setup [ "echo"; "hello" ] = Ok None
      && not (Subcommand_logic.is_sandbox_setup_command [ "echo"; "hello" ])
      (* negative: setup as a later token is not the setup command *)
      && parse_setup [ "echo"; "setup" ] = Ok None );
  ]

(* ---- bin/logs_client.rs (3 of 5; direct-db pair blocked) ---- *)

let logs_probes =
  [
    ( "log_level_threshold_includes_more_severe_levels",
      Subcommand_logic.log_levels_upper Subcommand_logic.Warn
      = [ "WARN"; "ERROR" ]
      && Subcommand_logic.log_levels_upper Subcommand_logic.Trace
         = [ "TRACE"; "DEBUG"; "INFO"; "WARN"; "ERROR" ]
      (* negative neighbour: error threshold is itself only *)
      && Subcommand_logic.log_levels_upper Subcommand_logic.Error_level
         = [ "ERROR" ] );
    ( "log_level_rejects_aliases_and_unknown_values",
      List.for_all
        (fun level ->
          match
            Clap.parse Spec.logs_client_command [ "--level"; level ]
          with
          | Error _ -> true
          | Parsed _ | Help _ | Version -> false)
        [ "warning"; "err"; "warn,error" ]
      && Subcommand_logic.log_level_threshold_of_string "warning" = None );
    ( "log_level_accepts_canonical_values_case_insensitively",
      (match Clap.parse Spec.logs_client_command [ "--level"; "WARN" ] with
       | Parsed m -> Clap.get_one m "level" = Some "warn"
       | _ -> false)
      && Subcommand_logic.log_level_threshold_of_string "WARN"
         = Some Subcommand_logic.Warn );
  ]

let probes () =
  remote_control_probes @ title_probes @ security_probes @ progress_probes
  @ sandbox_setup_probes @ logs_probes
