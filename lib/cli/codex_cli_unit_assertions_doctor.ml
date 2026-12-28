(* Cli upstream unit-test assertion semantics: doctor
   (cli/src/doctor.rs + cli/src/doctor/** checks, output, inventory; upstream 52baeae, 2026-12-24 completeness
   round).  144 cases, 378 assert macros.
   Row shape: codex_cli_unit_assertion_surface. *)

open Codex_cli_unit_assertion_surface

let doctor_assertion_cases =
  [
    (* cli/src/doctor/auth_tests.rs *)
    ua "cli/src/doctor/auth_tests.rs" "auth_check_reports_authenticated_workload_identity_without_stored_credentials" "async"
      "-" "fs-temp,snapshot,auth-fixture" "tempdir,auth_check,report_from_checks,render_human_report,path,to_value,redacted_json_report" 3
      ("snapshot(rendered); eq(check[\"status\"] = \"ok\"); eq(check[\"summary\"] = \"authenticated using workload identity\") ;; idioms: expect-okx3 ;; lit"
       ^ "erals: create Codex home | load doctor config | auth env vars present:  | auth file:  | auth file: /codex-home/auth.json | 1.2.3 | \010    Code"
       ^ "x Doctor v1.2.3\010\010    Configuration\010      \226\156\147 auth         auth\226\128\166 | serialize report");
    (* cli/src/doctor/background.rs *)
    ua "cli/src/doctor/background.rs" "not_running_background_server_stays_ok_without_version" "async"
      "-" "fs-temp,network/mock" "tempdir,test_config,background_server_check" 4
      ("eq(check.status = CheckStatus::Ok); eq(check.summary = \"background server is not running\"); holds(check.details.contains(&\"status: not runni"
       ^ "ng\".to_string())); holds(!check .details .iter() .any(|detail| detail.starts_with(\"app-server version:\"))) ;; idioms: expect-okx1 ;; literal"
       ^ "s: tempdir | background server is not running | status: not running | app-server version:");
    ua "cli/src/doctor/background.rs" "running_background_server_reports_app_server_version" "sync"
      "-" "network/mock" "-" 4
      ("eq(status.check_status() = CheckStatus::Ok); eq(status.summary() = \"background server is running\"); eq(status.detail_label() = \"running\"); e"
       ^ "q(status.app_server_version_detail() = Some(\"app-server version: 1.2.3\".to_string())) ;; literals: 1.2.3 | background server is running | ru"
       ^ "nning | app-server version: 1.2.3");
    ua "cli/src/doctor/background.rs" "failed_version_probe_reports_unavailable" "async"
      "-" "fs-temp,network/mock" "tempdir,test_config,create_socket_placeholder,background_server_check,unavailable" 4
      ("eq(check.status = CheckStatus::Warning); eq(check.summary = \"background server socket is stale or unreachable\"); holds(check .details .conta"
       ^ "ins(&\"status: stale or unreachable\".to_string())); holds(check .details .iter() .any(|detail| detail.starts_with(\"app-server version: unavai"
       ^ "lable (\"))) ;; idioms: expect-okx1 ;; literals: tempdir | background server socket is stale or unreachable | status: stale or unreachable | "
       ^ "app-server version: unavailable (");
    ua "cli/src/doctor/background.rs" "configured_updates_and_missing_updater_record_are_visible" "async"
      "-" "fs-temp,fs,network/mock,snapshot" "tempdir,create_dir,test_config,background_server_check" 1
      "snapshot(\"configured_updater\") ;; idioms: expect-okx3 ;; literals: tempdir | state dir | { | :{ | :false, | :90}} | settings | automatic updates:";
    ua "cli/src/doctor/background.rs" "invalid_settings_are_not_reported_as_effective" "sync"
      "-" "fs-temp,fs,snapshot" "tempdir,push_configured_updater" 1
      "snapshot(details.join(\"\\n\")) ;; idioms: expect-okx2 ;; literals: tempdir | { | :{ | : | }} | :0}} | settings | \\n";
    (* cli/src/doctor/desktop/macos_security_tests.rs *)
    ua "cli/src/doctor/desktop/macos_security_tests.rs" "only_matching_enforced_apple_security_events_are_failures" "sync"
      "-" "network/mock,auth-fixture" "for,classify_security_events" 1
      ("eq(classify_security_events(event) = expected) ;; literals: denied com.openai.codex | denied /Applications/Codex.app/Contents/MacOS/Codex | "
       ^ "malware detected ChatGPT.app | audit token blocked ChatGPT.app | audit token XP_MALWARE_DETECTED ChatGPT.app | XP_MALWARE_REMEDIATED ChatGPT"
       ^ ".app | denied .plugin-appserver | audit would block ChatGPT.app");
    ua "cli/src/doctor/desktop/macos_security_tests.rs" "gatekeeper_failures_require_actionable_security_evidence" "sync"
      "-" "pure" "for,from_raw,classify_gatekeeper" 1
      "eq(classify_gatekeeper(Some(&output)) = expected) ;; literals: ChatGPT.app: rejected | operation not permitted";
    ua "cli/src/doctor/desktop/macos_security_tests.rs" "exhaustion_and_unavailable_history_have_actionable_warnings" "sync"
      "-" "pure" "for,enforcement_check" 2
      ("eq(check.status = CheckStatus::Warning); holds(check .remediation .as_deref() .is_some_and(|value| value.contains(remedy))) ;; literals: res"
       ^ "tart | unified security logs");
    (* cli/src/doctor/desktop/windows_security_tests.rs *)
    ua "cli/src/doctor/desktop/windows_security_tests.rs" "an_unavailable_reader_is_not_reported_as_clean" "async"
      "cfg(not(target_os = \"windows\"))" "pure" "-" 1
      "eq(super::collect().await.status = CheckStatus::Warning)";
    ua "cli/src/doctor/desktop/windows_security_tests.rs" "every_source_distinguishes_audits_from_blocks" "sync"
      "-" "pure" "for,parse_events,fixture" 1
      "eq(events[0].0 = expected) ;; literals: codex.exe | misclassified event {id}";
    ua "cli/src/doctor/desktop/windows_security_tests.rs" "defender_distinguishes_detection_and_remediation" "sync"
      "-" "pure" "for,parse_events,fixture,classify" 1
      "eq(classify(&[Some(events)]).status = expected) ;; literals: Allow | Quarantine | Remove | codex.exe | Action Name";
    ua "cli/src/doctor/desktop/windows_security_tests.rs" "only_trusted_codex_executables_are_reported" "sync"
      "-" "pure" "for,parse_events,fixture" 1
      ("eq(!events.is_empty() = expected) ;; literals: codex.exe | OpenAI.Codex_2p2nqsd0c76g0\\ChatGPT.exe | evil-codex.exe | C:\\Other\\ChatGPT.exe | "
       ^ "OpenAI.CodexEvil_1\\ChatGPT.exe | misclassified {path}");
    ua "cli/src/doctor/desktop/windows_security_tests.rs" "evidence_is_bounded_redacted_and_correctly_classified" "sync"
      "-" "pure" "classify,fixture,parse_events" 6
      ("eq(classify(&[None]).status = CheckStatus::Warning); eq(classify(&[Some(Vec::new()), None]).status = CheckStatus::Ok); eq(check.id = \"deskto"
       ^ "p.security.enforcement\"); eq(check.status = CheckStatus::Fail); eq(check.details.len() = MAX_RENDERED_EVENTS); holds(!serde_json::to_string("
       ^ "&check).unwrap().contains(secret)) ;; idioms: unwrap-okx1 ;; literals: codex.exe | private-customer-secret | User | {audits}{block} | deskto"
       ^ "p.security.enforcement");
    (* cli/src/doctor/desktop_tests.rs *)
    ua "cli/src/doctor/desktop_tests.rs" "current_desktop_session_reports_the_latest_local_handshake" "sync"
      "-" "fs-temp,network/mock" "tempdir,write_log,let,inspect_desktop_session" 4
      ("holds(running); eq(check.id = \"desktop.app_server.handshake\"); eq(check.status = CheckStatus::Ok); eq(check.summary = \"the desktop app-serve"
       ^ "r initialized successfully\") ;; idioms: expect-okx1 ;; literals: temporary directory should be created | 2026-08-07T12:00:00.000Z error [App"
       ^ "ServerConnection] initialize_hands\226\128\166 | 2026-08-07T12:01:00.000Z info [AppServerConnection] Starting app-serv\226\128\166 | 2026-08-07T12:02:00.000Z info"
       ^ " [AppServerConnection] initialize_handsh\226\128\166 | 2026-08-07T12:03:00.000Z info [AppServerConnection] app_server_connec\226\128\166 | 2026-08-07T12:04:00.000"
       ^ "Z error [AppServerConnection] initialize_hands\226\128\166 | desktop.app_server.handshake | the desktop app-server initialized successfully");
    ua "cli/src/doctor/desktop_tests.rs" "failed_handshake_does_not_expose_sensitive_log_fields" "sync"
      "-" "fs-temp,network/mock" "tempdir,write_log,let,inspect_desktop_session" 4
      ("holds(running); eq(check.status = CheckStatus::Fail); eq(check.summary = \"the desktop app-server failed to initialize\"); holds(!serde_json::"
       ^ "to_string(&check) .unwrap() .contains(\"desktop-secret\")) ;; idioms: expect-okx1, unwrap-okx1 ;; literals: temporary directory should be crea"
       ^ "ted | 2026-08-07T12:00:00.000Z error [AppServerConnection] initialize_hands\226\128\166 | the desktop app-server failed to initialize | desktop-secret");
    ua "cli/src/doctor/desktop_tests.rs" "handshake_failure_in_the_middle_of_a_log_segment_is_detected" "sync"
      "-" "fs-temp,network/mock" "tempdir,write_log,let,inspect_desktop_session" 2
      ("holds(running); eq(check.status = CheckStatus::Fail) ;; idioms: expect-okx1 ;; literals: temporary directory should be created | x | {paddin"
       ^ "g}\\n2026-08-07T12:00:00.000Z error [AppServerConnection] initi\226\128\166");
    ua "cli/src/doctor/desktop_tests.rs" "stopped_desktop_does_not_report_a_failure" "sync"
      "-" "fs-temp,network/mock" "tempdir,write_log,let,inspect_desktop_session" 3
      ("holds(!running); eq(check.status = CheckStatus::Ok); eq(check.summary = \"the desktop application is not running\") ;; idioms: expect-okx1 ;; "
       ^ "literals: temporary directory should be created | 2026-08-07T12:00:00.000Z error [AppServerConnection] initialize_hands\226\128\166 | the desktop appli"
       ^ "cation is not running");
    (* cli/src/doctor/disk_tests.rs *)
    ua "cli/src/doctor/disk_tests.rs" "disk_capacity_is_reported_without_loaded_configuration" "sync"
      "-" "pure" "check" 1
      ("holds(check .details .iter() .any(|detail| detail.starts_with(label) && !detail.contains(\"unavailable\"))) ;; literals: . | CODEX_HOME availa"
       ^ "ble:  | worktree available:  | unavailable");
    ua "cli/src/doctor/disk_tests.rs" "disk_capacity_thresholds_produce_complete_diagnostics" "sync"
      "-" "pure" "for,space,check_with_paths,to_value" 1
      ("eq(serde_json::to_value(check).unwrap() = json!({ \"id\": \"system.disk\", \"category\": \"disk\", \"status\": status, \"summary\": summary, \"details\": "
       ^ "[ \"warning \226\128\166) ;; idioms: unwrap-okx1 ;; literals: fail | 0.0 MiB | critically low disk space (0.0 MiB) | 1024.0 MiB | critically low disk sp"
       ^ "ace (1024.0 MiB) | warning | 1.0 GiB | low disk space (1.0 GiB)");
    ua "cli/src/doctor/disk_tests.rs" "disk_measurement_errors_produce_complete_warning_diagnostics" "sync"
      "-" "pure" "check_with_paths,to_value,unavailable" 1
      ("eq(serde_json::to_value(check).unwrap() = json!({ \"id\": \"system.disk\", \"category\": \"disk\", \"status\": \"warning\", \"summary\": \"disk capacity co"
       ^ "uld not be \226\128\166) ;; idioms: unwrap-okx1 ;; literals: . | CODEX_HOME | worktree | severity | warning | cause | disk space for {label} could not "
       ^ "be checked | measured");
    ua "cli/src/doctor/disk_tests.rs" "nonexistent_relative_codex_home_uses_current_directory_capacity" "sync"
      "-" "pure" "check_with_paths,current_dir" 2
      ("eq(check.status = CheckStatus::Ok); eq(measured_paths.into_inner() = [std::env::current_dir().unwrap(), Path::new(\".\").into()]) ;; idioms: u"
       ^ "nwrap-okx1 ;; literals: doctor-nonexistent-relative-home/nested | .");
    (* cli/src/doctor/filesystem_paths_tests.rs *)
    ua "cli/src/doctor/filesystem_paths_tests.rs" "deduplicates_literal_paths_without_expanding_globs_or_special_paths" "sync"
      "-" "fs-temp" "tempdir,from_host_native_path,from_ref,literal_paths" 1
      ("eq(literal_paths(&policy, &context) = vec![( path, BTreeSet::from([FileSystemAccessMode::Read, FileSystemAccessMode::Write]) )]) ;; idioms: "
       ^ "unwrap-okx4 ;; literals: private-policy-path | {}/**/*.env | private-policy-path/child | secret.env");
    ua "cli/src/doctor/filesystem_paths_tests.rs" "attributes_paths_inherited_through_managed_profiles_to_their_config_layer" "async"
      "-" "fs-temp,fs,snapshot" "tempdir,without_managed_config_for_tests,from_host_native_path,source,user,policy,check" 5
      ("eq(source(&config, &path) = format!( \"permissions.base.filesystem.{}..git in user ({})\", configured.display(), config_file.display() )); eq("
       ^ "source(&config, &subtree) = format!( \"permissions.base.filesystem.{}.subtree/** in user ({})\", configured.display(), config_file.display(\226\128\166);"
       ^ " eq(source(&config, &overridden) = \"effective filesystem policy (entry provenance unavailable)\"); eq(source(&config, &base_path) = format!( "
       ^ "\"permissions.diagnostic.filesystem.{}.. in user ({})\", configured.display(), config_file.display() )); snapshot(\"doctor_read_restricted_file"
       ^ "system_paths\") ;; idioms: unwrap-okx8 ;; literals: unavailable | config.toml | \010default_permissions =  | \010[permissions.diagnostic]\010extends ="
       ^ "  | \010[permissions.diagnostic.filesystem.{base}]\010 |  =  | \010[permissions.base]\010extends =  | \010[permissions.base.filesystem.{base}]\010");
    ua "cli/src/doctor/filesystem_paths_tests.rs" "returns_when_a_probe_process_does_not_exit" "async"
      "-" "process,time" "current_exe,now,probe,from_millis,from_secs" 2
      ("eq(probe(&mut command, Duration::from_millis(/*millis*/ 150)).await = ProbeResult::TimedOut); holds(started.elapsed() < Duration::from_secs("
       ^ "/*secs*/ 5)) ;; idioms: unwrap-okx1 ;; literals: --ignored | --exact | doctor::filesystem_paths::tests::blocked_probe_fixture");
    ua "cli/src/doctor/filesystem_paths_tests.rs" "blocked_probe_fixture" "sync"
      "ignore = \"subprocess fixture for the bounded filesystem probe test\"" "time" "sleep,from_secs" 0
      "no assert macro; outcome pinned by call completion / returned Result";
    ua "cli/src/doctor/filesystem_paths_tests.rs" "attributes_home_relative_subtree_paths_to_their_config_layer" "async"
      "-" "fs-temp,fs" "tempdir,home_directory,from_host_native_path,source,user" 1
      ("eq(source(&config, &path) = format!( \"permissions.diagnostic.filesystem.~/doctor-provenance/** in user ({})\", config_file.display() )) ;; id"
       ^ "ioms: unwrap-okx5 ;; literals: config.toml | \010default_permissions =  | \010[permissions.diagnostic]\010extends =  | \010[permissions.diagnostic.files"
       ^ "ystem]\010 |  =  | \010 | doctor-provenance | permissions.diagnostic.filesystem.~/doctor-provenance/** in user ({})");
    ua "cli/src/doctor/filesystem_paths_tests.rs" "excludes_scoped_origins_replaced_by_a_scalar_grant" "async"
      "-" "fs-temp,fs" "tempdir,from_host_native_path,source" 1
      ("eq(source(&config, &path) = format!( \"permissions.diagnostic.filesystem.{} in session-flags\", configured.display() )) ;; idioms: unwrap-okx5"
       ^ " ;; literals: cache.v1 | config.toml | \010default_permissions =  | \010[permissions.diagnostic]\010extends =  | \010[permissions.diagnostic.filesystem."
       ^ "{base}]\010 |  =  | \010 | permissions.diagnostic.filesystem");
    (* cli/src/doctor/git.rs *)
    ua "cli/src/doctor/git.rs" "warns_when_git_repo_has_no_git_executable" "sync"
      "-" "pure" "git_check_from_inputs" 2
      ("eq(check.status = CheckStatus::Warning); eq(check.summary = \"Git repository detected but git executable was not found\") ;; literals: /repo |"
       ^ " Git repository detected but git executable was not found");
    ua "cli/src/doctor/git.rs" "reports_git_candidates_and_repo_metadata" "sync"
      "-" "snapshot" "git_check_from_inputs,render_human_report" 1
      ("snapshot(super::super::render_human_report( &report, super::super::H\226\128\166) ;; literals: /usr/bin/git | /opt/bin/git | /repo | directory | 2026-0"
       ^ "1-01T00:00:00Z | test");
    (* cli/src/doctor/network_tests.rs *)
    ua "cli/src/doctor/network_tests.rs" "provider_reachability_rejects_proxy_authentication_challenges" "async"
      "-" "network/mock,auth-fixture" "start,given,method,provider_reachability_plan_from_parts,provider_reachability_check,required" 2
      ("eq(check.status = CheckStatus::Fail); holds(check .details .join(\" \") .contains(\"proxy authentication required (HTTP 407)\")) ;; literals: HE"
       ^ "AD | openai | OpenAI | {}/backend-api/ |   | proxy authentication required (HTTP 407)");
    (* cli/src/doctor/output.rs *)
    ua "cli/src/doctor/output.rs" "render_human_report_includes_details_by_default_without_color" "sync"
      "-" "network/mock,auth-fixture" "render_human_report,sample_report,detailed_no_color_unicode_options" 1
      "eq(rendered = expected) ;; literals: ,\010            ";
    ua "cli/src/doctor/output.rs" "render_human_report_snapshot_covers_environment_rows" "sync"
      "-" "network/mock,snapshot,platform" "sample_report,space,endpoint_check,for,available,desktop_update_note,render_human_report" 2
      ("eq(desktop_update_note(update).unwrap().summary = expected); snapshot(\"doctor_human_report_environment_rows\") ;; idioms: expect-okx1, unwrap"
       ^ "-okx2 ;; literals: network.reachability | network | provider is unreachable | config.load | config | config loaded | configured TUI mode: fu"
       ^ "llscreen | system.disk");
    ua "cli/src/doctor/output.rs" "render_human_report_supports_summary_output_without_color" "sync"
      "-" "network/mock,auth-fixture" "render_human_report,sample_report,summary_no_color_unicode_options" 1
      "eq(rendered = expected) ;; literals: ,\010            ";
    ua "cli/src/doctor/output.rs" "render_human_report_includes_threads_row_in_environment" "sync"
      "-" "pure" "sample_report,render_human_report,summary_no_color_unicode_options" 1
      ("holds(threads_line.contains(\"rollout files and state DB thread inventory differ\")) ;; idioms: expect-okx1 ;; literals: state.rollout_db_pari"
       ^ "ty | threads | rollout files and state DB thread inventory differ | threads row should be rendered | {threads_line}");
    ua "cli/src/doctor/output.rs" "render_human_report_includes_memories_db_in_state_health_summary" "sync"
      "-" "platform,db" "render_human_report,detailed_no_color_unicode_options" 2
      ("holds(rendered.contains(\"\226\156\147 state databases healthy\")); holds(rendered.contains(\"memories DB /tmp/memories.sqlite \194\183 integrity ok\")) ;; litera"
       ^ "ls: 0s since unix epoch | 0.0.0 | state.paths | state | state paths inspectable | state DB: /tmp/state.sqlite | state DB integrity: ok | log"
       ^ " DB: /tmp/logs.sqlite");
    ua "cli/src/doctor/output.rs" "render_human_report_supports_ascii_output" "sync"
      "-" "network/mock,auth-fixture" "render_human_report,sample_report" 1
      "eq(rendered = expected) ;; literals: ,\010            ";
    ua "cli/src/doctor/output.rs" "render_human_report_includes_redacted_details" "sync"
      "-" "pure" "render_human_report,sample_report" 1
      "holds(rendered.contains(\" OPENAI_API_KEY present\")) ;; literals:       OPENAI_API_KEY           present";
    ua "cli/src/doctor/output.rs" "render_human_report_explains_terminal_warning_issue" "sync"
      "-" "platform" "wrap,render_human_report,detailed_no_color_unicode_options" 4
      ("holds(rendered.contains(\"\226\154\160 terminal width 79 cols - output may wrap (recommended >=80)\")); holds(rendered.contains(\"\226\150\184 terminal size 79x26 (e"
       ^ "xpected >= 80 columns)\")); holds(rendered.contains(\"\226\134\146 resize the window to at least 80 columns\")); holds(!rendered.contains(\"\226\154\160 terminal Ghos"
       ^ "tty 1.3.1\")) ;; literals: 0s since unix epoch | 0.0.0 | terminal.env | terminal | width 79 cols - output may wrap (recommended >=80) | termi"
       ^ "nal: Ghostty | terminal version: 1.3.1 | terminal size: 79x26");
    ua "cli/src/doctor/output.rs" "render_human_report_promotes_notes_without_changing_statuses" "sync"
      "-" "network/mock,platform,auth-fixture" "render_human_report,summary_no_color_unicode_options,available,running" 8
      ("holds(rendered.contains(\"Notes\\n \226\134\145 updates\")); holds(rendered.contains(\"0.130.0 available (current 0.0.0, dismissed 0.128.0)\")); holds(rende"
       ^ "red.contains(\"\226\154\160 rollouts\")); holds(rendered.contains(\"\226\154\160 sandbox\")); holds(rendered.contains(\"\226\154\160 mcp\")); holds(rendered.contains( \"\226\154\160 auth mixe"
       ^ "d auth signals: ChatGPT login plus API key env var; HTTP reachability uses API-key mode\" )); holds(rendered.contains(\"\226\151\139 app-server not runni"
       ^ "ng (ephemeral mode)\")); holds(rendered.contains(\"5 ok \194\183 1 idle \194\183 5 notes \194\183 1 warn \194\183 0 fail degraded\")) ;; literals: 0s since unix epoch | 0."
       ^ "0.0 | updates.status | updates | update configuration is locally consistent | latest version status: newer version is available | latest ver"
       ^ "sion: 0.130.0 | dismissed version: 0.128.0");
    ua "cli/src/doctor/output.rs" "render_human_report_expands_feature_flags_with_all" "sync"
      "-" "platform" "render_human_report,detailed_no_color_unicode_options,detailed_all_no_color_unicode_options,overridden" 3
      ("holds(!compact.contains(\"enabled flags\")); holds(compact.contains( \"feature flags 3 enabled \194\183 1 overridden (full list with --all)\" )); holds"
       ^ "(expanded.contains(\"enabled flags shell_tool, memories, goals\")) ;; literals: 0s since unix epoch | 0.0.0 | config.load | config | config lo"
       ^ "aded | model: gpt-5.5 | model provider: openai | feature flags enabled: 3");
    ua "cli/src/doctor/output.rs" "detail_value_colors_inline_statuses_and_low_signal_values" "sync"
      "-" "pure" "detail_value,detailed_color_unicode_options" 5
      ("holds(rendered.contains(\"npm: \\u{1b}[38;5;240mno\")); holds(rendered.contains(\"\\u{1b}[38;5;240munknown\")); holds(rendered.contains(\"\\u{1b}[38"
       ^ ";5;10mok\")); holds(rendered.contains(\"\\u{1b}[38;5;117m~/code/codex/target/debug/codex\")); holds(rendered.contains(\"\\u{1b}[38;5;244m\")) ;; li"
       ^ "terals: npm: no \194\183 commit unknown \194\183 integrity ok \194\183 ~/code/codex/target/debug/c\226\128\166 | npm: \\u{1b}[38;5;240mno | \\u{1b}[38;5;240munknown | \\u{1b}["
       ^ "38;5;10mok | \\u{1b}[38;5;117m~/code/codex/target/debug/codex | \\u{1b}[38;5;244m");
    ua "cli/src/doctor/output.rs" "update_note_emphasizes_available_version_and_dims_context" "sync"
      "-" "pure" "style_update_note_summary,available,detailed_color_unicode_options" 2
      ("holds(rendered.contains(\"\\u{1b}[38;5;220m0.130.0 available\")); holds(rendered.contains(\"\\u{1b}[2m(current 0.0.0, dismissed 0.128.0)\")) ;; li"
       ^ "terals: 0.130.0 available (current 0.0.0, dismissed 0.128.0) | \\u{1b}[38;5;220m0.130.0 available | \\u{1b}[2m(current 0.0.0, dismissed 0.128."
       ^ "0)");
    ua "cli/src/doctor/output.rs" "redact_detail_distinguishes_database_paths_from_field_labels" "sync"
      "-" "db" "-" 1
      ("eq(details.map(redact_detail) = [ \"<redacted>\", \"<redacted>\", \"<redacted>\", \"log database: <redacted>\", ] .map(str::to_string)) ;; literals:"
       ^ " C:\\doctor-secret-sqlite\\logs_2.sqlite database failed integrity check | C:/doctor-secret-sqlite/logs_2.sqlite database failed integrity che"
       ^ "ck | /tmp/doctor-secret-sqlite/logs_2.sqlite database failed integrity che\226\128\166 | log database: C:\\doctor-secret-sqlite\\logs_2.sqlite | <redacte"
       ^ "d> | log database: <redacted>");
    ua "cli/src/doctor/output.rs" "redact_detail_sanitizes_urls" "sync"
      "-" "network/mock" "redact_detail,frag,mcp" 1
      ("eq(redacted = \"reachability failed: https:) ;; literals: reachability failed: https://user:pass@example.com/mcp?x=abc#frag (co\226\128\166 | reachabili"
       ^ "ty failed: https://example.com/mcp (connect failed)");
    ua "cli/src/doctor/output.rs" "redact_detail_sanitizes_secret_url_path_segments" "sync"
      "-" "network/mock" "redact_detail" 1
      ("eq(redacted = \"reachability failed: https:) ;; literals: reachability failed: https://example.com/mcp/abc123xyz | reachability failed: https"
       ^ "://example.com/mcp/<redacted>");
    ua "cli/src/doctor/output.rs" "redact_detail_preserves_env_var_names" "sync"
      "-" "auth-fixture" "redact_detail" 1
      ("eq(redact_detail(\"auth env vars present: OPENAI_API_KEY, CODEX_API_KEY\") = \"auth env vars present: OPENAI_API_KEY, CODEX_API_KEY\") ;; litera"
       ^ "ls: auth env vars present: OPENAI_API_KEY, CODEX_API_KEY");
    ua "cli/src/doctor/output.rs" "redact_detail_preserves_missing_env_diagnostics" "sync"
      "-" "network/mock,auth-fixture" "for,redact_detail,found" 4
      ("eq(redact_detail(&format!(\"demo-server: {prefix} {variable} is not set\")) = format!(\"demo-server: {prefix} {expected} is not set\")); eq(reda"
       ^ "ct_detail( \"demo: command not found (helper --token SYNTHETIC_CREDENTIAL is not set)\"\226\128\166 = \"demo: <redacted>\"); eq(redact_detail(\"ghp_SYNTHETI"
       ^ "C_CREDENTIAL: env var DOCS_TOKEN is not set\") = \"<redacted>: env var DOCS_TOKEN is not set\"); eq(redact_detail(\"https: = \"https:) ;; literal"
       ^ "s: env var | bearer token env var | header env var | DOCS_TOKEN | docs_token | <redacted> | TOKEN: SYNTHETIC_CREDENTIAL | <fixture-secret>");
    ua "cli/src/doctor/output.rs" "missing_env_diagnostics_in_json_and_text" "sync"
      "-" "network/mock,snapshot,auth-fixture" "to_value,redacted_json_check,render_human_report,detailed_all_no_color_unicode_options" 2
      ("eq(json[\"details\"] = serde_json::json!({ \"demo\": \"bearer token env var DOCS_TOKEN is not set\", \"DEMO\": \"header env var DOCS_SECRET\226\128\166); snapsh"
       ^ "ot(\"missing_env_diagnostics\") ;; idioms: unwrap-okx1 ;; literals: mcp.config | mcp | missing inputs | demo: bearer token env var DOCS_TOKEN "
       ^ "is not set | DEMO: header env var DOCS_SECRET is not set | stdio: env var DOCS_TOKEN is not set | npm:@modelcontextprotocol/server-sequentia"
       ^ "l.thinking: env var DOCS_TO\226\128\166 | <fixture-secret>");
    ua "cli/src/doctor/output.rs" "redact_detail_preserves_secret_presence_booleans" "sync"
      "-" "auth-fixture" "redact_detail" 2
      ("eq(redact_detail(\"stored ChatGPT tokens: true\") = \"stored ChatGPT tokens: true\"); eq(redact_detail(\"stored ChatGPT tokens: false\") = \"stored"
       ^ " ChatGPT tokens: false\") ;; literals: stored ChatGPT tokens: true | stored ChatGPT tokens: false");
    ua "cli/src/doctor/output.rs" "render_human_report_can_emit_color" "sync"
      "-" "pure" "render_human_report,sample_report" 1
      "holds(rendered.contains(\"\\u{1b}[\")) ;; literals: \\u{1b}[";
    ua "cli/src/doctor/output.rs" "copyable_items_use_check_status" "sync"
      "-" "network/mock,snapshot,platform,db" "write_check_row,detailed_color_unicode_options,style_description,display_status,detailed_no_color_unicode_options,detail_value" 3
      ("eq(style_description( description, display_status(&check), detailed_no_color_unicode_options\226\128\166 = description); eq(detail_value( details, disp"
       ^ "lay_status(&check), detailed_no_color_unicode_options() ) = details); snapshot(snapshot_name) ;; literals: /tmp/logs_2.sqlite, ~/goals_1.sql"
       ^ "ite integrity check; try --summary o\226\128\166 | see ./logs, ../goals. C:\\logs, D:/goals. c:\\logs, \\\\server\\share\\logs\226\128\166 | state.paths | state | locat"
       ^ "ions: {details} | copyable_items_color_windows | copyable_items_color | <ESC>");
    (* cli/src/doctor/progress.rs *)
    ua "cli/src/doctor/progress.rs" "progress_is_quiet_for_json" "sync"
      "-" "pure" "should_show_progress" 1
      "holds(!should_show_progress( /*json*/ true, Some(\"xterm-256color\"), /*stderr_is_tty*/ true, )) ;; literals: xterm-256color";
    ua "cli/src/doctor/progress.rs" "progress_is_quiet_for_non_tty" "sync"
      "-" "pure" "should_show_progress" 1
      "holds(!should_show_progress( /*json*/ false, Some(\"xterm-256color\"), /*stderr_is_tty*/ false, )) ;; literals: xterm-256color";
    ua "cli/src/doctor/progress.rs" "progress_is_quiet_for_dumb_terminal" "sync"
      "-" "pure" "should_show_progress" 1
      "holds(!should_show_progress( /*json*/ false, Some(\"dumb\"), /*stderr_is_tty*/ true, )) ;; literals: dumb";
    ua "cli/src/doctor/progress.rs" "progress_is_shown_for_human_tty_output" "sync"
      "-" "pure" "should_show_progress" 1
      "holds(should_show_progress( /*json*/ false, Some(\"xterm-256color\"), /*stderr_is_tty*/ true, )) ;; literals: xterm-256color";
    (* cli/src/doctor/sandbox_tests.rs *)
    ua "cli/src/doctor/sandbox_tests.rs" "reports_missing_linux_sandbox_helper" "async"
      "-" "fs-temp,platform" "tempdir,sandbox_check" 2
      ("eq(check.status = CheckStatus::Warning); eq(check.summary = \"Linux sandbox helper path does not exist\") ;; idioms: expect-okx2 ;; literals: "
       ^ "create Codex home | load sandbox config | missing-linux-helper | Linux sandbox helper path does not exist");
    ua "cli/src/doctor/sandbox_tests.rs" "reports_refresh_failure_after_setup_completed" "async"
      "cfg(target_os = \"windows\")" "fs-temp,fs,platform" "tempdir,for,sandbox_setup_is_complete,write_setup_error_report,sandbox_check" 3
      ("holds(codex_windows_sandbox::sandbox_setup_is_complete( home.path() )); eq(check.status = CheckStatus::Fail); eq(check.issues[0].measured.as"
       ^ "_deref() = Some(\"helper_firewall_policy_ineffective\")) ;; idioms: expect-okx7 ;; literals: create Codex home | .sandbox/setup_marker.json | "
       ^ "version | offline_username | online_username | .sandbox-secrets/sandbox_users.json | offline | username");
    ua "cli/src/doctor/sandbox_tests.rs" "rejects_oversized_setup_failure_reports" "async"
      "cfg(target_os = \"windows\")" "fs-temp,fs,platform" "tempdir,write_setup_error_report,sandbox_check" 4
      ("eq(check.status = CheckStatus::Warning); holds(check .details .contains(&\"setup failure report: unreadable\".to_string())); eq(check.issues[0"
       ^ "].cause = \"Windows sandbox setup failure report could not be read\"); eq(check.issues[0].measured.as_deref() = Some(\"larger than 64 KiB\")) ;;"
       ^ " idioms: expect-okx4 ;; literals: create Codex home | x | write oversized setup failure | config.toml | [windows]\\nsandbox = \\\"elevated\\\"\\n "
       ^ "| write elevated sandbox config | load sandbox config | setup failure report: unreadable");
    ua "cli/src/doctor/sandbox_tests.rs" "reports_malformed_setup_failure_reports" "async"
      "cfg(target_os = \"windows\")" "fs-temp,fs,platform" "tempdir,setup_error_path,sandbox_check" 3
      ("eq(check.status = CheckStatus::Warning); eq(check.issues[0].cause = \"Windows sandbox setup failure report could not be read\"); holds(check.i"
       ^ "ssues[0].measured.is_some()) ;; idioms: expect-okx6 ;; literals: create Codex home | setup failure report parent | create sandbox directory "
       ^ "| { | write malformed setup failure report | config.toml | [windows]\\nsandbox = \\\"elevated\\\"\\n | write elevated sandbox config");
    (* cli/src/doctor/security_tests.rs *)
    ua "cli/src/doctor/security_tests.rs" "no_endpoint_products_require_no_remediation" "sync"
      "-" "pure" "endpoint_check" 3
      "eq(check.status = CheckStatus::Ok); eq(check.remediation = None); holds(check.issues.is_empty())";
    ua "cli/src/doctor/security_tests.rs" "unavailable_endpoint_inspection_does_not_require_remediation" "sync"
      "-" "pure" "endpoint_check" 5
      ("eq(check.status = CheckStatus::Warning); holds(check.summary.to_ascii_lowercase().contains(\"unavailable\")); eq(check.details = vec![\"endpoin"
       ^ "t products: unavailable\"]); eq(check.remediation = None); holds(check.issues.is_empty()) ;; literals: unavailable | endpoint products: unava"
       ^ "ilable");
    ua "cli/src/doctor/security_tests.rs" "each_endpoint_product_requires_vendor_specific_app_exclusions" "sync"
      "-" "pure" "for,endpoint_check,redacted_json_check" 21
      ("eq(check.status = CheckStatus::Warning); holds(check .details .iter() .any(|detail| detail.starts_with(\"exclusion targets: \"))); eq(remediat"
       ^ "ion = \"ask your security administrator to verify codex exclusions and required helper allowances\"); holds(!serde_json::to_string(&redacted_j"
       ^ "son_check(&check)) .expect(\"serialize endpoint check\") .to_ascii_lowercase() .contains(\"chatgpt\226\128\166); eq(check.issues.len() = 1); eq(issue.seve"
       ^ "rity = CheckStatus::Warning); holds(issue .cause .to_ascii_lowercase() .contains(&product.to_ascii_lowercase())); holds(issue.cause.contains"
       ^ "(\"Verify Codex exclusions.\")); holds(strategies.iter().any(|strategy| remedy.contains(strategy))); holds(!remedy.contains(\"administrator-app"
       ^ "roved\")); holds(!remedy.contains(';')); holds(sentence.split_whitespace().count() <= 20); holds(remedy.contains(\"rule\")); holds(remedy.conta"
       ^ "ins(\"blocking\")); holds(remedy.contains(\"do not grant administrator privileges\")); holds(remedy.contains(\"attack surface reduction\")); holds"
       ^ "(remedy.contains(\"controlled folder access\")); holds(remedy.contains(\"sensor visibility\")); holds(remedy.contains(\"descendant\")); holds(reme"
       ^ "dy.contains(\"exception\")); holds(remedy.contains(\"signing\")) ;; idioms: expect-okx3 ;; literals: CrowdStrike Falcon | certificate | ioa | Be"
       ^ "yondTrust Privilege Management | application | Microsoft Defender | executable | path");
    ua "cli/src/doctor/security_tests.rs" "multiple_endpoint_products_each_get_distinct_guidance" "sync"
      "-" "pure" "endpoint_check" 3
      ("eq(check.status = CheckStatus::Warning); eq(check.issues.len() = products.len()); eq(matching_issues = 1) ;; literals: CrowdStrike Falcon | "
       ^ "Microsoft Defender | {product}");
    ua "cli/src/doctor/security_tests.rs" "endpoint_product_guidance_preserves_structured_json_contract" "sync"
      "-" "pure" "endpoint_check,to_value,redacted_json_check" 7
      ("eq(json[\"id\"] = \"security.endpoint\"); eq(json[\"category\"] = \"security\"); eq(json[\"status\"] = \"warning\"); eq(json[\"details\"][\"endpoint produc"
       ^ "ts\"] = \"Microsoft Defender\"); holds(json[\"details\"][\"exclusion targets\"].is_string()); eq(json[\"issues\"].as_array().map(Vec::len) = Some(1))"
       ^ "; holds(json[\"issues\"][0][\"remedy\"].is_string()) ;; idioms: expect-okx1 ;; literals: Microsoft Defender | serialize endpoint check | id | se"
       ^ "curity.endpoint | category | security | status | warning");
    ua "cli/src/doctor/security_tests.rs" "detected_products_preserve_partial_inspection_visibility" "sync"
      "-" "pure" "endpoint_check" 3
      ("eq(check.status = CheckStatus::Warning); holds(check .details .contains(&\"additional endpoint products: unavailable\".to_string())); eq(check"
       ^ ".issues.len() = 1) ;; literals: Microsoft Defender | additional endpoint products: unavailable");
    (* cli/src/doctor/system.rs *)
    ua "cli/src/doctor/system.rs" "system_check_reports_os_language_locale_editor_and_pager_env" "sync"
      "-" "platform" "system_check_from_inputs" 2
      ("eq(check.summary = \"OS language en-US\"); eq(check.details = vec![ \"os: macOS 15.0\", \"os type: macos\", \"os version: 15.0\", \"os language: en-U"
       ^ "S\", \"LANG: en_US.UTF-8\", \"VIS\226\128\166) ;; literals: LANG | en_US.UTF-8 | EDITOR | vim | VISUAL | code --wait | GH_PAGER | less");
    ua "cli/src/doctor/system.rs" "system_check_handles_missing_os_language" "sync"
      "-" "platform" "system_check_from_inputs" 2
      ("eq(check.summary = \"OS language unavailable\"); eq(check.details = vec![ \"os: Linux\", \"os type: linux\", \"os version: unknown\", \"os language: "
       ^ "unavailable\", \"VISUAL: not set\", \"E\226\128\166) ;; literals: Linux | linux | unknown | EDITOR | not set | VISUAL | OS language unavailable | os: Linux");
    (* cli/src/doctor/thread_inventory.rs *)
    ua "cli/src/doctor/thread_inventory.rs" "thread_inventory_check_ok_when_rollouts_match_db" "async"
      "-" "db" "thread_inventory_check_for_roots,assert_detail" 2
      ("eq(check.status = CheckStatus::Ok); eq(check.category = CHECK_CATEGORY) ;; literals: 2025-01-02T10-00-00 | 00000000-0000-0000-0000-000000000"
       ^ "001 | 2025-01-02T11-00-00 | 00000000-0000-0000-0000-000000000002 | test-provider | rollout DB missing active rows | 0 | rollout DB missing a"
       ^ "rchived rows");
    ua "cli/src/doctor/thread_inventory.rs" "thread_inventory_check_warns_for_missing_stale_and_mismatched_rows" "async"
      "-" "db" "thread_inventory_check_for_roots,assert_detail" 5
      ("eq(check.status = CheckStatus::Warning); eq(check.issues.len() = 3); eq(check.remediation = None); holds(check.issues.iter().all(|issue| { !"
       ^ "issue .remedy .as_deref() .is_some_and(|remedy| remedy.starts_with(\"Restart Codex\")) })); eq(Path::new(missing_sample) = missing_path.as_pat"
       ^ "h()) ;; idioms: expect-okx1 ;; literals: 2025-01-02T10-00-00 | 00000000-0000-0000-0000-000000000001 | 2025-01-02T11-00-00 | 00000000-0000-00"
       ^ "00-0000-000000000002 | sessions/2025/01/02/rollout-2025-01-02T12-00-00-00000000-0000-0000-00\226\128\166 | 00000000-0000-0000-0000-000000000003 | test-"
       ^ "provider | rollout DB missing active rows");
    ua "cli/src/doctor/thread_inventory.rs" "thread_inventory_check_uses_metadata_id_when_filename_and_db_disagree" "async"
      "-" "fs,db" "from_string,read_to_string,parse_rollout_line,thread_inventory_check_for_roots,assert_detail" 1
      ("eq(check.status = CheckStatus::Warning) ;; idioms: expect-okx5 ;; literals: 00000000-0000-0000-0000-000000000001 | 00000000-0000-0000-0000-0"
       ^ "00000000002 | metadata thread id | 2025-01-02T10-00-00 | rollout file | rollout line | expected session metadata | not-a-timestamp");
    ua "cli/src/doctor/thread_inventory.rs" "thread_inventory_check_ignores_invalid_utf8_after_session_metadata" "async"
      "-" "fs,db" "thread_inventory_check_for_roots,assert_detail" 1
      ("eq(check.status = CheckStatus::Ok) ;; idioms: expect-okx2 ;; literals: 00000000-0000-0000-0000-000000000001 | 2025-01-02T10-00-00 | rollout "
       ^ "file | test-provider | rollout DB scan errors | 0 | rollout DB missing active rows");
    ua "cli/src/doctor/thread_inventory.rs" "thread_inventory_check_matches_compressed_rollouts_to_canonical_db_paths" "async"
      "-" "db" "compress_rollout,thread_inventory_check_for_roots,assert_detail" 1
      ("eq(check.status = CheckStatus::Ok) ;; literals: 00000000-0000-0000-0000-000000000001 | 00000000-0000-0000-0000-000000000002 | 2025-01-02T10-"
       ^ "00-00 | 2025-01-02T11-00-00 | test-provider | rollout DB active files | 1 | rollout DB archived files");
    ua "cli/src/doctor/thread_inventory.rs" "thread_inventory_check_prefers_plain_rollout_over_compressed_sibling" "async"
      "-" "db" "compress_rollout,thread_inventory_check_for_roots,assert_detail" 1
      ("eq(check.status = CheckStatus::Ok) ;; literals: 00000000-0000-0000-0000-000000000001 | 2025-01-02T10-00-00 | test-provider | rollout DB acti"
       ^ "ve files | 1 | rollout DB duplicate rollout thread ids | 0 | rollout DB stale rows");
    ua "cli/src/doctor/thread_inventory.rs" "thread_inventory_check_uses_compressed_metadata_id_and_legacy_filename_fallback" "async"
      "-" "fs,db" "from_string,read_to_string,parse_rollout_line,compress_rollout,thread_inventory_check_for_roots,assert_detail" 1
      ("eq(check.status = CheckStatus::Warning) ;; idioms: expect-okx6 ;; literals: 00000000-0000-0000-0000-000000000001 | 00000000-0000-0000-0000-0"
       ^ "00000000002 | metadata thread id | 2025-01-02T10-00-00 | rollout file | rollout line | expected session metadata | {contents}\\n");
    ua "cli/src/doctor/thread_inventory.rs" "thread_inventory_check_reports_corrupt_compressed_rollout_without_stale_row" "async"
      "-" "fs,db" "remove_file,thread_inventory_check_for_roots,assert_detail" 1
      ("eq(check.status = CheckStatus::Warning) ;; idioms: expect-okx3 ;; literals: 00000000-0000-0000-0000-000000000001 | 2025-01-02T10-00-00 | {}."
       ^ "zst | rollout file name | not zstd | corrupt compressed rollout | remove plain rollout | test-provider");
    ua "cli/src/doctor/thread_inventory.rs" "thread_inventory_check_ignores_compression_temp_files" "async"
      "-" "fs,db" "thread_inventory_check_for_roots,assert_detail" 1
      ("eq(check.status = CheckStatus::Ok) ;; idioms: expect-okx3 ;; literals: sessions/2025/01/02/rollout-2025-01-02T10-00-00-00000000-0000-0000-00"
       ^ "\226\128\166 | rollout temp parent | rollout temp dir | not a completed rollout | rollout temp file | test-provider | rollout DB active files | 0");
    ua "cli/src/doctor/thread_inventory.rs" "thread_id_from_rollout_falls_back_for_legacy_non_meta_record" "async"
      "-" "fs-temp,fs" "thread_id_from_rollout" 2
      ("holds(matches!( thread_id_from_rollout(&valid_path).await, RolloutThreadId::Id(id) if id == thread_id )); holds(matches!( thread_id_from_rol"
       ^ "lout(&malformed_path).await, RolloutThreadId::MalformedName )) ;; idioms: expect-okx3 ;; literals: temp dir | 00000000-0000-0000-0000-000000"
       ^ "000001 | rollout-2025-01-02T10-00-00-{thread_id}.jsonl | rollout-not-a-valid-name.jsonl | timestamp | 2025-01-02T10:00:00Z | type | compacte"
       ^ "d");
    ua "cli/src/doctor/thread_inventory.rs" "thread_id_from_rollout_uses_metadata_after_pre_header_record" "async"
      "-" "fs" "from_string,read_to_string,parse_rollout_line,thread_id_from_rollout" 1
      ("holds(matches!( thread_id_from_rollout(&path).await, RolloutThreadId::Id(id) if id == metadata_id.to_string() )) ;; idioms: expect-okx5 ;; l"
       ^ "iterals: 00000000-0000-0000-0000-000000000001 | 00000000-0000-0000-0000-000000000002 | metadata thread id | 2025-01-02T10-00-00 | rollout fi"
       ^ "le | rollout line | expected session metadata | timestamp");
    ua "cli/src/doctor/thread_inventory.rs" "thread_id_from_rollout_uses_metadata_at_header_line_limit" "async"
      "-" "fs" "from_string,read_to_string,parse_rollout_line,thread_id_from_rollout" 1
      ("holds(matches!( thread_id_from_rollout(&path).await, RolloutThreadId::Id(id) if id == metadata_id.to_string() )) ;; idioms: expect-okx5 ;; l"
       ^ "iterals: 00000000-0000-0000-0000-000000000001 | 00000000-0000-0000-0000-000000000002 | metadata thread id | 2025-01-02T10-00-00 | rollout fi"
       ^ "le | rollout line | expected session metadata | timestamp");
    ua "cli/src/doctor/thread_inventory.rs" "thread_id_from_rollout_stops_after_legacy_header_line_limit" "async"
      "-" "fs-temp,fs" "thread_id_from_rollout" 1
      ("holds(matches!( thread_id_from_rollout(&path).await, RolloutThreadId::Id(id) if id == thread_id )) ;; idioms: expect-okx2 ;; literals: temp "
       ^ "dir | 00000000-0000-0000-0000-000000000001 | rollout-2025-01-02T10-00-00-{thread_id}.jsonl | timestamp | 2025-01-02T10:00:00Z | type | compa"
       ^ "cted | payload");
    ua "cli/src/doctor/thread_inventory.rs" "thread_id_from_rollout_rejects_unusable_headers" "async"
      "-" "fs-temp,fs" "thread_id_from_rollout" 1
      ("holds(matches!( thread_id_from_rollout(path).await, RolloutThreadId::Unusable(_) )) ;; idioms: expect-okx5 ;; literals: temp dir | rollout-2"
       ^ "025-01-02T10-00-00-00000000-0000-0000-0000-000000000001.jsonl | rollout-2025-01-02T10-00-01-00000000-0000-0000-0000-000000000002.jsonl | rol"
       ^ "lout-2025-01-02T10-00-02-00000000-0000-0000-0000-000000000003.jsonl | rollout-2025-01-02T10-00-03-00000000-0000-0000-0000-000000000004.jsonl"
       ^ " | rollout-2025-01-02T10-00-04-00000000-0000-0000-0000-000000000005.jsonl |  \\n\\t\\n | empty rollout");
    ua "cli/src/doctor/thread_inventory.rs" "source_category_coarsens_structured_sources" "sync"
      "-" "process" "source_category" 3
      ("eq(source_category(\"cli\") = \"cli\"); eq(source_category(r#\"{\"subagent\":\"memory_consolidation\"}\"#) = \"subagent:memory_consolidation\"); eq(sour"
       ^ "ce_category( r#\"{\"subagent\":{\"thread_spawn\":{\"parent_thread_id\":\"00000000-0000-0000-0\226\128\166 = \"subagent:thread_spawn\") ;; literals: cli | { | : |"
       ^ " } | subagent:memory_consolidation | :{ | , | :2}}}");
    ua "cli/src/doctor/thread_inventory.rs" "count_summary_caps_distinct_values" "sync"
      "-" "pure" "count_summary" 1
      "eq(summary = \"a=1, b=1, c=1, d=1, e=1, f=1, g=1, h=1, other=1 across 1 categories\") ;; literals: a | b | c | d | e | f | g | h";
    (* cli/src/doctor/title.rs *)
    ua "cli/src/doctor/title.rs" "terminal_title_reports_default_items_and_git_project_name" "sync"
      "-" "pure" "terminal_title_check_from_inputs" 4
      ("eq(check.summary = \"terminal title default\"); holds(check .details .contains(&\"terminal title items: activity, project-name\".to_string())); "
       ^ "holds(check .details .contains(&\"terminal title project source: git repo root\".to_string())); holds(check .details .contains(&\"terminal titl"
       ^ "e project value: repo\".to_string())) ;; literals: /repo/subdir | git repo root | /repo | terminal title default | terminal title items: acti"
       ^ "vity, project-name | terminal title project source: git repo root | terminal title project value: repo");
    ua "cli/src/doctor/title.rs" "terminal_title_reports_disabled_configuration" "sync"
      "-" "pure" "terminal_title_check_from_inputs" 4
      ("eq(check.summary = \"terminal title disabled\"); holds(check .details .contains(&\"terminal title items: none\".to_string())); holds(check .deta"
       ^ "ils .contains(&\"terminal title activity: false\".to_string())); holds(!check .details .iter() .any(|detail| detail.starts_with(\"terminal titl"
       ^ "e project \"))) ;; literals: /workspace | terminal title disabled | terminal title items: none | terminal title activity: false | terminal ti"
       ^ "tle project ");
    ua "cli/src/doctor/title.rs" "terminal_title_reports_project_config_fallback" "sync"
      "-" "pure" "terminal_title_check_from_inputs" 3
      ("eq(check.summary = \"terminal title configured\"); holds(check .details .contains(&\"terminal title project source: project config\".to_string()"
       ^ ")); holds(check .details .contains(&\"terminal title project value: project\".to_string())) ;; literals: project | /workspace/project/subdir |"
       ^ " project config | /workspace/project | terminal title configured | terminal title project source: project config | terminal title project va"
       ^ "lue: project");
    ua "cli/src/doctor/title.rs" "terminal_title_accepts_configured_items" "sync"
      "-" "pure" "terminal_title_check_from_inputs" 4
      ("eq(check.status = CheckStatus::Ok); eq(check.summary = \"terminal title configured\"); holds(check.details.contains( &\"terminal title items: t"
       ^ "hread-credits, estimated-thread-cost, daybreak\".to_string() )); holds(check.issues.is_empty()) ;; literals: thread-credits | estimated-threa"
       ^ "d-cost | daybreak | /workspace/project | terminal title configured | terminal title items: thread-credits, estimated-thread-cost, daybreak");
    ua "cli/src/doctor/title.rs" "terminal_title_omits_project_when_project_item_is_not_selected" "sync"
      "-" "pure" "terminal_title_check_from_inputs" 2
      ("eq(check.summary = \"terminal title configured\"); holds(!check .details .iter() .any(|detail| detail.starts_with(\"terminal title project \")))"
       ^ " ;; literals: model | /workspace/project | project config | terminal title configured | terminal title project ");
    ua "cli/src/doctor/title.rs" "terminal_title_warns_for_invalid_configured_items" "sync"
      "-" "pure" "terminal_title_check_from_inputs" 5
      ("eq(check.status = CheckStatus::Warning); eq(check.summary = \"terminal title configured with invalid items\"); holds(check .details .contains("
       ^ "&\"terminal title items: project-name, activity\".to_string())); holds(check .details .contains(&r#\"terminal title invalid items: \"bogus\"\"#.to"
       ^ "_string())); eq(check.issues.len() = 1) ;; literals: project | bogus | activity | /workspace/project | project config | terminal title confi"
       ^ "gured with invalid items | terminal title items: project-name, activity | terminal title invalid items: ");
    ua "cli/src/doctor/title.rs" "terminal_title_warns_when_all_configured_items_are_invalid" "sync"
      "-" "pure" "terminal_title_check_from_inputs" 3
      ("eq(check.status = CheckStatus::Warning); holds(check .details .contains(&\"terminal title items: none\".to_string())); holds(check .details .c"
       ^ "ontains(&r#\"terminal title invalid items: \"bogus\"\"#.to_string())) ;; literals: bogus | /workspace/project | terminal title items: none | ter"
       ^ "minal title invalid items: ");
    ua "cli/src/doctor/title.rs" "terminal_title_project_value_uses_tui_truncation_shape" "sync"
      "-" "pure" "terminal_title_check_from_inputs" 1
      ("holds(check .details .contains(&\"terminal title project value: abcdefghijklmnopqrstu...\".to_string())) ;; literals: project | /workspace/abc"
       ^ "defghijklmnopqrstuvwxyz | project config | terminal title project value: abcdefghijklmnopqrstu...");
    (* cli/src/doctor/updates.rs *)
    ua "cli/src/doctor/updates.rs" "version_http_probe_decodes_json_and_rejects_invalid_responses" "async"
      "-" "network/mock,time,auth-fixture" "start,new_without_request_logging,for,from_secs,given,method,path" 4
      ("eq(result = Ok(serde_json::json!({\"version\": \"1.2.3\"}))); eq(result = Err(\"version request timed out\".to_string())); eq(result = Err(\"HTTP 4"
       ^ "07 Proxy Authentication Required\".to_string())); holds(result.is_err()) ;; idioms: is_errx1 ;; literals: valid | version | 1.2.3 | invalid |"
       ^ " not JSON | unavailable | proxy_auth_required | redirect");
    ua "cli/src/doctor/updates.rs" "macos_update_probe_uses_the_persisted_production_appcast_feed" "sync"
      "cfg(target_os = \"macos\")" "fs-temp,fs,platform" "tempdir,macos_desktop_update_url" 2
      ("eq(macos_desktop_update_url(home.path(), &application, \"26.6.0\") = DESKTOP_UPDATE_URL); eq(macos_desktop_update_url(home.path(), &applicatio"
       ^ "n, \"26.6.0\") = format!( \"{BACKEND_DESKTOP_UPDATE_URL}?installation_id=028e90f8-5f2a-47db-a05c-6a48f548d728&arch={arch}&app_v\226\128\166) ;; idioms: ex"
       ^ "pect-okx3 ;; literals: temporary home should be created | com.openai.codex | 26.623.10000 | 26.6.0 | Library/Application Support/com.openai."
       ^ "codex | production appcast state directory should be created | production-appcast-bootstrap.json | {");
    ua "cli/src/doctor/updates.rs" "macos_staged_updates_require_a_newer_matching_extracted_bundle" "async"
      "cfg(target_os = \"macos\")" "fs-temp,fs,platform" "tempdir,create_dir,for,write_macos_bundle,symlink,latest_macos_staged_build" 2
      ("eq(latest_macos_staged_build(root.path(), /*installed_build*/ 6139).await = Some(6268)); eq(latest_macos_staged_build(root.path(), /*install"
       ^ "ed_build*/ 6268).await = None) ;; idioms: expect-okx4 ;; literals: temporary Sparkle cache should be created | unrelated-{index} | unrelated"
       ^ " Sparkle cache directory should be created | newest | com.openai.codex | 6268 | newer | 6168");
    ua "cli/src/doctor/updates.rs" "windows_store_updates_compare_all_four_production_build_components" "sync"
      "-" "platform" "windows_store_update,to_vec" 3
      ("eq(windows_store_update(&serde_json::to_vec(&manifest).unwrap(), \"26.803.5235.0\") = Ok(Some(\"26.803.5235.1\".to_string()))); eq(windows_store"
       ^ "_update(&serde_json::to_vec(&manifest).unwrap(), \"26.803.5235.1\") = Ok(None)); holds(windows_store_update(&serde_json::to_vec(&manifest).unw"
       ^ "rap(), \"26.803.5235.0\").is_err()) ;; idioms: is_errx1, unwrap-okx3 ;; literals: schemaVersion | buildVersion | 26.803.5235.1 | storeProductI"
       ^ "d | 9PLM9XGG6VKS | packageIdentity | OpenAI.Codex | 26.803.5235.0");
    ua "cli/src/doctor/updates.rs" "is_newer_compares_plain_semver" "sync"
      "-" "pure" "is_newer" 3
      ("eq(is_newer(\"1.2.4\", \"1.2.3\") = Some(true)); eq(is_newer(\"1.2.3\", \"1.2.4\") = Some(false)); eq(is_newer(\"1.2.3-beta.1\", \"1.2.2\") = None) ;; l"
       ^ "iterals: 1.2.4 | 1.2.3 | 1.2.3-beta.1 | 1.2.2");
    ua "cli/src/doctor/updates.rs" "update_action_labels_install_contexts" "sync"
      "-" "pure" "update_action_label" 3
      ("eq(update_action_label(&InstallContext { method: InstallMethod::Npm, package_layout: None, e\226\128\166 = \"npm install -g @openai/codex\"); eq(update_a"
       ^ "ction_label(&InstallContext { method: InstallMethod::Pnpm, package_layout: None, \226\128\166 = \"pnpm add -g @openai/codex\"); eq(update_action_label(&I"
       ^ "nstallContext { method: InstallMethod::Other, package_layout: None,\226\128\166 = \"manual or unknown\") ;; literals: npm install -g @openai/codex | pnpm"
       ^ " add -g @openai/codex | manual or unknown");
    (* cli/src/doctor/windows_dev_drive_tests.rs *)
    ua "cli/src/doctor/windows_dev_drive_tests.rs" "the_windows_system_volume_is_not_a_dev_drive" "sync"
      "-" "env" "var_os,volume_flags" 1
      "eq(flags & DEV_VOLUME = 0) ;; idioms: expect-okx2 ;; literals: SystemRoot | Windows exposes its system directory | the system volume can be inspected";
    (* cli/src/doctor.rs *)
    ua "cli/src/doctor.rs" "overall_status_prefers_fail" "sync"
      "-" "auth-fixture" "overall_status" 1
      "eq(overall_status(&checks) = CheckStatus::Fail) ;; literals: a | config | warning | b | auth | fail";
    ua "cli/src/doctor.rs" "websocket_probe_human_output" "sync"
      "-" "network/mock,snapshot,platform" "render_human_report,report,close_reason_detail,websocket_probe_warning,websocket_error_detail" 3
      ("holds(!rendered.contains(\"private-close-reason\")); holds(!rendered.contains(\"private-stream-error\")); snapshot(\"websocket_probe_human_output"
       ^ "\") ;; literals: 0s since unix epoch | 0.0.0 | network.environment | network | network environment is readable | HTTPS proxy: not set | netwo"
       ^ "rk.provider_reachability | reachability");
    ua "cli/src/doctor.rs" "websocket_error_detail_preserves_categories_without_wire_values" "sync"
      "-" "network/mock,auth-fixture" "from_iter,from_static,message" 2
      ("holds(!details.join(\"\\n\").contains(secret)); eq(details = [ \"handshake transport error: http 403 Forbidden: [redacted]\", \"handshake transpor"
       ^ "t error: network error: [re\226\128\166) ;; literals: private-wire-value | https://example.com/?token={secret} | \\n | handshake transport error: http 4"
       ^ "03 Forbidden: [redacted] | handshake transport error: network error: [redacted] | handshake transport error: request build error: [redacted]"
       ^ " | handshake API error: 401 Unauthorized [redacted] | handshake stream error: [redacted]");
    ua "cli/src/doctor.rs" "run_sync_check_notifies_progress" "sync"
      "-" "pure" "run_sync_check" 2
      ("eq(check.status = CheckStatus::Ok); eq(progress_impl.events() = vec![\"begin test\".to_string(), \"finish test Ok\".to_string()]) ;; literals: t"
       ^ "est | ok | begin test | finish test Ok");
    ua "cli/src/doctor.rs" "run_async_check_notifies_progress" "async"
      "-" "pure" "run_async_check" 2
      ("eq(check.status = CheckStatus::Warning); eq(progress_impl.events() = vec![\"begin test\".to_string(), \"finish test Warning\".to_string()]) ;; l"
       ^ "iterals: test | warning | begin test | finish test Warning");
    ua "cli/src/doctor.rs" "startup_warning_counts_group_known_sources" "sync"
      "-" "network/mock" "skill,push_startup_warning_counts" 1
      ("eq(details = vec![ \"startup warnings: 4\", \"startup warning skills: 1\", \"startup warning hooks: 1\", \"startup warning plugin\226\128\166) ;; literals: Sk"
       ^ "ipped loading 2 skill(s) due to invalid SKILL.md files. | [features].codex_hooks is deprecated. Use [features].hooks instead. | plugin examp"
       ^ "le failed to load | MCP server example failed to start | startup warnings: 4 | startup warning skills: 1 | startup warning hooks: 1 | startu"
       ^ "p warning plugins: 1");
    ua "cli/src/doctor.rs" "config_overrides_from_interactive_preserves_global_options" "sync"
      "-" "platform" "parse_from,config_overrides_from_interactive" 9
      ("eq(overrides.model.as_deref() = Some(\"llama3.2\")); eq(overrides.model_provider.as_deref() = Some(\"ollama\")); eq(overrides.cwd.as_deref() = S"
       ^ "ome(Path::new(\"/tmp\"))); eq(overrides.approval_policy = Some(AskForApproval::Never)); eq(overrides.sandbox_mode = Some(SandboxMode::DangerFu"
       ^ "llAccess)); eq(overrides.show_raw_agent_reasoning = Some(true)); eq(overrides.additional_writable_roots = vec![PathBuf::from(\"/var/tmp\")]); "
       ^ "eq(overrides.codex_self_exe = arg0_paths.codex_self_exe); eq(overrides.codex_linux_sandbox_exe = arg0_paths.codex_linux_sandbox_exe) ;; lite"
       ^ "rals: codex | --oss | --local-provider | ollama | --model | llama3.2 | --cd | /tmp");
    ua "cli/src/doctor.rs" "redacted_json_report_structures_and_sanitizes_details" "sync"
      "-" "network/mock,platform" "abc,redacted_json_report,to_value" 20
      ("holds(!redacted.contains(\"user:pass\")); holds(!redacted.contains(\"x=abc\")); holds(!redacted.contains(\"<fixture-secret>\")); holds(!redacted.c"
       ^ "ontains(\"AKIAEXAMPLE\")); holds(!redacted.contains(\"pager-secret\")); holds(!redacted.contains(\"code --wait\")); holds(redacted.contains(\"https"
       ^ ":); eq(json[\"checks\"].is_object() = true); eq(json[\"checks\"][\"system.environment\"][\"details\"][\"VISUAL\"] = \"set\"); eq(json[\"checks\"][\"system."
       ^ "environment\"][\"details\"][\"EDITOR\"] = \"set\"); eq(json[\"checks\"][\"system.environment\"][\"details\"][\"PAGER\"] = \"set\"); eq(json[\"checks\"][\"system"
       ^ ".environment\"][\"details\"][\"GIT_PAGER\"] = \"set\"); eq(json[\"checks\"][\"system.environment\"][\"details\"][\"GH_PAGER\"] = \"set\"); eq(json[\"checks\"]["
       ^ "\"system.environment\"][\"details\"][\"LESS\"] = \"set\"); eq(json[\"checks\"][\"mcp.config\"][\"id\"] = \"mcp.config\"); eq(json[\"checks\"][\"mcp.config\"][\"d"
       ^ "etails\"][\"OPENAI_API_KEY\"] = \"<redacted>\"); eq(json[\"checks\"][\"mcp.config\"][\"details\"][\"duplicate\"] = serde_json::json!([\"one\", \"two\"])); eq"
       ^ "(json[\"checks\"][\"mcp.config\"][\"notes\"] = serde_json::json!([\"freeform note\"])); eq(json[\"checks\"][\"mcp.config\"][\"issues\"][0][\"measured\"] = \""
       ^ "https:); eq(json[\"checks\"][\"mcp.config\"][\"issues\"][0][\"remedy\"] = \"Check https:) ;; idioms: expect-okx2 ;; literals: 0s since unix epoch | 0"
       ^ ".0.0 | system.environment | system | OS language en-US | VISUAL: code --wait | EDITOR: env AWS_ACCESS_KEY_ID=AKIAEXAMPLE vim | PAGER: env P\226\128\166");
    ua "cli/src/doctor.rs" "mcp_check_ignores_disabled_servers" "async"
      "-" "network/mock,auth-fixture" "from_str,mcp_check_from_servers" 5
      ("eq(check.status = CheckStatus::Ok); eq(check.summary = \"MCP configuration is locally consistent\"); holds(check.details.contains(&\"disabled s"
       ^ "ervers: 1\".to_string())); holds(check .details .iter() .all(|detail| !detail.contains(\"CODEX_DOCTOR_DISABLED_MCP_TOKEN\"))); holds(check .det"
       ^ "ails .iter() .all(|detail| !detail.contains(\"reachability failed\"))) ;; idioms: expect-okx1 ;; literals: \010                url =  | \010        "
       ^ "        enabled = false\010                required = true\010    \226\128\166 | \010             | should deserialize disabled MCP config | disabled | MCP conf"
       ^ "iguration is locally consistent | disabled servers: 1 | CODEX_DOCTOR_DISABLED_MCP_TOKEN");
    ua "cli/src/doctor.rs" "mcp_check_warns_for_optional_http_reachability" "async"
      "-" "network/mock,snapshot" "from_str,mcp_check_from_servers" 4
      ("eq(check.status = CheckStatus::Warning); eq(check.summary = \"MCP configuration has optional issues\"); snapshot(check.remediation.unwrap()); "
       ^ "holds(check .details .iter() .any(|detail| detail.contains(\"optional reachability failed: optional:\"))) ;; idioms: expect-okx1, unwrap-okx1 "
       ^ ";; literals: \010                url =  | \010             | should deserialize optional MCP config | optional | MCP configuration has optional is"
       ^ "sues | Check that the MCP server is running and its URL is reachable. Altern\226\128\166 | optional reachability failed: optional:");
    ua "cli/src/doctor.rs" "mcp_check_reports_both_missing_token_and_unreachable_url" "async"
      "-" "network/mock,snapshot,auth-fixture" "from_str,mcp_check_from_servers" 2
      ("eq(check.status = CheckStatus::Fail); snapshot(check.remediation.unwrap()) ;; idioms: expect-okx1, unwrap-okx1 ;; literals: \010               "
       ^ " url =  | \010                bearer_token_env_var =  | \010                required = true\010             | required MCP config | required | Set th"
       ^ "e missing MCP env vars. Check that the MCP server is running an\226\128\166");
    ua "cli/src/doctor.rs" "mcp_check_fails_required_remote_stdio_env_var" "async"
      "-" "network/mock" "current_exe,from_str,mcp_check_from_servers" 2
      ("eq(check.status = CheckStatus::Fail); holds(check.details.iter().any(|detail| { detail.contains( \"required: env_vars entry `REMOTE_ONLY_TOKE"
       ^ "N` uses source `remote`, which re\226\128\166) ;; idioms: expect-okx2 ;; literals: current exe | \010                command = {command}\010                r"
       ^ "equired = true\010\226\128\166 | , source =  |  }}]\010             | should deserialize required MCP config | required | required: env_vars entry `REMOTE_ON"
       ^ "LY_TOKEN` uses source `remote`, wh\226\128\166");
    ua "cli/src/doctor.rs" "mcp_check_does_not_probe_environment_stdio_on_the_host" "async"
      "-" "network/mock" "from_str,mcp_check_from_servers" 2
      ("eq(check.status = CheckStatus::Ok); eq(check.summary = \"MCP configuration is locally consistent\") ;; idioms: expect-okx1 ;; literals: \010     "
       ^ "           command =  | \010                environment_id =  | \010                cwd =  | \010                required = true\010                env_"
       ^ "vars = [{ name =  | , source =  |  }]\010             | remote MCP config | remote");
    ua "cli/src/doctor.rs" "provider_specific_auth_allows_non_openai_provider_without_env_key" "sync"
      "-" "auth-fixture" "provider_specific_auth_check" 2
      ("eq(check.status = CheckStatus::Ok); eq(check.summary = \"OpenAI auth is not required for the active model provider\") ;; idioms: expect-okx1 ;"
       ^ "; literals: non-OpenAI provider should produce a provider-specific check | OpenAI auth is not required for the active model provider");
    ua "cli/src/doctor.rs" "provider_specific_auth_fails_when_provider_env_key_is_missing" "sync"
      "-" "auth-fixture" "provider_specific_auth_check" 3
      ("eq(check.status = CheckStatus::Fail); eq(check.summary = \"active model provider auth env var is missing\"); eq(check.remediation = Some(\"Set "
       ^ "PROVIDER_API_KEY before running Codex.\".to_string())) ;; idioms: expect-okx1 ;; literals: PROVIDER_API_KEY | Set PROVIDER_API_KEY before run"
       ^ "ning Codex. | non-OpenAI provider should produce a provider-specific check | active model provider auth env var is missing");
    ua "cli/src/doctor.rs" "stored_auth_validation_rejects_missing_api_key" "sync"
      "-" "auth-fixture" "stored_auth_issues" 2
      ("eq(stored_auth_issues(&auth, |_| false) = vec![\"API key auth is missing an API key\"]); holds(stored_auth_issues(&auth, |name| name == OPENAI"
       ^ "_API_KEY_ENV_VAR).is_empty()) ;; literals: API key auth is missing an API key");
    ua "cli/src/doctor.rs" "stored_auth_validation_rejects_missing_chatgpt_tokens" "sync"
      "-" "auth-fixture" "stored_auth_issues" 1
      ("eq(stored_auth_issues(&auth, |_| false) = vec![ \"ChatGPT auth is missing token data\", \"ChatGPT auth is missing refresh metadata\", ]) ;; lite"
       ^ "rals: ChatGPT auth is missing token data | ChatGPT auth is missing refresh metadata");
    ua "cli/src/doctor.rs" "stored_auth_validation_handles_personal_access_token" "sync"
      "-" "auth-fixture" "stored_auth_mode,stored_auth_issues" 3
      ("eq(stored_auth_mode(&auth) = \"personal_access_token\"); holds(stored_auth_issues(&auth, |_| false).is_empty()); eq(stored_auth_issues(&auth, "
       ^ "|_| false) = vec![\"personal access token auth is missing a personal access token\"]) ;; literals: at-test | personal_access_token | personal "
       ^ "access token auth is missing a personal access token");
    ua "cli/src/doctor.rs" "provider_reachability_mode_uses_api_key_auth" "sync"
      "-" "network/mock,auth-fixture" "provider_auth_reachability_mode_from_auth" 5
      ("eq(provider_auth_reachability_mode_from_auth( /*requires_openai_auth*/ true, /*provider_env_\226\128\166 = ProviderAuthReachabilityMode::ApiKey); eq(pr"
       ^ "ovider_auth_reachability_mode_from_auth( /*requires_openai_auth*/ true, /*provider_env_\226\128\166 = ProviderAuthReachabilityMode::ApiKey); eq(provide"
       ^ "r_auth_reachability_mode_from_auth( /*requires_openai_auth*/ true, /*provider_env_\226\128\166 = ProviderAuthReachabilityMode::Chatgpt); eq(provider_au"
       ^ "th_reachability_mode_from_auth( /*requires_openai_auth*/ true, Some(OPENAI_API\226\128\166 = ProviderAuthReachabilityMode::ApiKey); eq(provider_auth_re"
       ^ "achability_mode_from_auth( /*requires_openai_auth*/ true, /*provider_env_\226\128\166 = ProviderAuthReachabilityMode::ApiKey) ;; literals: sk-test | ht"
       ^ "tps://custom.example/v1");
    ua "cli/src/doctor.rs" "provider_reachability_uses_active_provider_endpoint" "sync"
      "-" "network/mock,auth-fixture" "provider_reachability_plan_from_parts" 1
      ("eq(provider_reachability_plan_from_parts( ProviderAuthReachabilityMode::NotRequired, \"azure\"\226\128\166 = ReachabilityPlan { description: \"provider au"
       ^ "th\".to_string(), endpoints: vec![ReachabilityEndpoint { label: \"a\226\128\166) ;; literals: azure | https://example.openai.azure.com/openai/v1 | https:"
       ^ "//chatgpt.com/backend-api/ | provider auth | azure API | https://example.openai.azure.com/openai/v1/responses");
    ua "cli/src/doctor.rs" "provider_reachability_adds_models_route_probe_for_openai_compatible_base_urls" "sync"
      "-" "network/mock,auth-fixture" "for,provider_reachability_plan_from_parts" 1
      ("eq(provider_reachability_plan_from_parts( mode, \"custom\", \"Custom\", Some(\"https: Some(&query\226\128\166 = ReachabilityPlan { description: description."
       ^ "to_string(), endpoints: vec![ReachabilityEndpoint { label: \"custo\226\128\166) ;; literals: api-version | 2026-01-01 | provider auth | ChatGPT auth | c"
       ^ "ustom | Custom | https://example.com/openai/v1/ | https://chatgpt.com/backend-api/");
    ua "cli/src/doctor.rs" "provider_reachability_skips_route_probe_for_bedrock" "sync"
      "-" "network/mock" "provider_reachability_plan_from_parts" 1
      ("eq(plan.endpoints[0].route_probe_url = None) ;; literals: amazon-bedrock | Amazon Bedrock | https://bedrock-runtime.us-east-1.amazonaws.com/"
       ^ "openai/v1 | https://chatgpt.com/backend-api/");
    ua "cli/src/doctor.rs" "provider_reachability_api_key_does_not_require_chatgpt" "sync"
      "-" "network/mock" "provider_reachability_plan_from_parts" 1
      ("eq(plan.endpoints = vec![ReachabilityEndpoint { label: \"openai API\".to_string(), url: \"https: required: true, route_probe_url: So\226\128\166) ;; liter"
       ^ "als: openai | OpenAI | https://chatgpt.com/backend-api/ | openai API | https://api.openai.com/v1/responses | https://api.openai.com/v1/model"
       ^ "s");
    ua "cli/src/doctor.rs" "provider_reachability_chatgpt_uses_inference_endpoint" "sync"
      "-" "network/mock" "default_reachability_plan" 1
      ("eq(default_reachability_plan().endpoints = vec![ReachabilityEndpoint { label: \"ChatGPT\".to_string(), url: \"https: required: true, route_prob"
       ^ "e_url: None,\226\128\166) ;; literals: ChatGPT | https://chatgpt.com/backend-api/codex/responses");
    ua "cli/src/doctor.rs" "provider_reachability_outcome_reports_required_failures" "sync"
      "-" "pure" "provider_reachability_outcome" 2
      ("eq(provider_reachability_outcome(/*required_failures*/ 0, /*warnings*/ 1,) = ( CheckStatus::Warning, \"provider endpoint checks returned warn"
       ^ "ings\", )); eq(provider_reachability_outcome(/*required_failures*/ 1, /*warnings*/ 0,) = ( CheckStatus::Fail, \"one or more required provider "
       ^ "endpoints are unreachable over HTTP\", )) ;; literals: provider endpoint checks returned warnings | one or more required provider endpoints a"
       ^ "re unreachable over HTTP");
    ua "cli/src/doctor.rs" "provider_reachability_route_404_fails_bad_base_url_path" "async"
      "-" "process,network/mock" "bind,spawn,respond_once,provider_reachability_plan_from_parts,provider_reachability_check" 4
      ("eq(check.status = CheckStatus::Fail); holds(check .details .iter() .any(|detail| detail.contains(\"route probe:\") && detail.contains(\"HTTP 40"
       ^ "4\"))); eq(check.issues.len() = 1); eq(check.issues[0].remedy.as_deref() = Some(\"Set base_url to the provider API root, for example https:) ;"
       ^ "; idioms: expect-okx3 ;; literals: 127.0.0.1:0 | bind test listener | listener address | HTTP/1.1 404 Not Found\\r\\nContent-Length: 0\\r\\nConn"
       ^ "ection: close\\r\\n\\\226\128\166 | openai | OpenAI | http://{addr}/xxxx | https://chatgpt.com/backend-api/");
    ua "cli/src/doctor.rs" "provider_reachability_route_401_keeps_reachability_ok" "async"
      "-" "process,network/mock,auth-fixture" "bind,spawn,respond_once,provider_reachability_plan_from_parts,provider_reachability_check,exists" 2
      ("eq(check.status = CheckStatus::Ok); holds(check .details .iter() .any(|detail| detail.contains(\"route exists (HTTP 401)\"))) ;; idioms: expec"
       ^ "t-okx3 ;; literals: 127.0.0.1:0 | bind test listener | listener address | HTTP/1.1 404 Not Found\\r\\nContent-Length: 0\\r\\nConnection: close\\r"
       ^ "\\n\\\226\128\166 | HTTP/1.1 401 Unauthorized\\r\\nContent-Length: 0\\r\\nConnection: close\\r\226\128\166 | openai | OpenAI | http://{addr}/v1");
    ua "cli/src/doctor.rs" "rollout_stats_details_count_plain_and_compressed_files" "sync"
      "-" "fs-temp,fs,snapshot" "tempdir,create_dir,rollout_stats_details" 1
      ("snapshot(details.join(\"\\n\")) ;; idioms: expect-okx10 ;; literals: create temp dir | sessions | 2026 | 05 | 13 | create nested rollout dir | "
       ^ "rollout-2026-05-13T00-00-00-test.jsonl | 12345");
    ua "cli/src/doctor.rs" "http_probe_treats_http_status_as_reachable" "async"
      "-" "process,network/mock,time" "bind,spawn,let,http_probe_url_with_timeout,from_secs" 1
      ("eq(status = Ok(\"HTTP 405\".to_string())) ;; idioms: expect-okx5 ;; literals: 127.0.0.1:0 | bind test listener | listener address | accept pro"
       ^ "be request | HTTP/1.1 405 Method Not Allowed\\r\\nContent-Length: 0\\r\\nConnection: c\226\128\166 | write response | http://{addr}/mcp | probe server thre"
       ^ "ad should finish");
    ua "cli/src/doctor.rs" "mcp_http_probe_falls_back_to_get_when_head_times_out" "paused"
      "-" "process,network/mock,time" "bind,let,channel,spawn_blocking,drop,mcp_http_probe_url_with_timeout,from_millis" 3
      ("eq(head_request = \"HEAD /mcp HTTP/1.1\\r\\n\"); eq(get_request = \"GET /mcp HTTP/1.1\\r\\n\"); eq(status = Ok(\"HTTP 405\".to_string())) ;; idioms: e"
       ^ "xpect-okx10 ;; literals: 127.0.0.1:0 | bind test listener | listener address | accept HEAD probe request | read HEAD request line | HEAD /mc"
       ^ "p HTTP/1.1\\r\\n | signal HEAD receipt | accept GET probe request");
    ua "cli/src/doctor.rs" "mcp_check_fails_required_missing_stdio_command" "async"
      "-" "network/mock,snapshot" "from_str,mcp_check_from_servers" 4
      ("eq(check.status = CheckStatus::Fail); eq(check.summary = \"MCP configuration has failing required inputs or reachability\"); snapshot(check.re"
       ^ "mediation.unwrap()); holds(check.details.iter().any(|detail| { detail.contains( \"required: stdio command \\\"definitely-missing-codex-doctor-m"
       ^ "cp\\\" is not reso\226\128\166) ;; idioms: expect-okx1, unwrap-okx1 ;; literals: \010                command =  | \010                required = true\010         "
       ^ "    | should deserialize required MCP config | required | MCP configuration has failing required inputs or reachability | Correct the listed"
       ^ " MCP server configuration errors. Alternatively, di\226\128\166 | required: stdio command \\\"definitely-missing-codex-doctor-mcp\\\" is no\226\128\166");
    ua "cli/src/doctor.rs" "mcp_check_skips_host_path_checks_for_remote_stdio" "async"
      "-" "network/mock,platform" "cfg,not,from_str,mcp_check_from_servers" 2
      ("eq(check.status = CheckStatus::Ok); eq(check.summary = \"MCP configuration is locally consistent\") ;; idioms: expect-okx1 ;; literals: C:\\Use"
       ^ "rs\\openai\\share | /home/openai/share | \010                command =  | \010                environment_id =  | \010                cwd = {cwd}\010     "
       ^ "           required = true\010        \226\128\166 | , source =  |  }}]\010             | should deserialize remote MCP config");
    ua "cli/src/doctor.rs" "mcp_check_validates_remote_stdio_cwd" "async"
      "-" "network/mock" "from_str,mcp_check_from_servers,absolute" 3
      ("eq(check.status = CheckStatus::Fail); holds(check .details .contains(&\"missing: remote stdio requires an explicit cwd\".to_string())); holds("
       ^ "check .details .contains(&\"relative: remote stdio cwd is not absolute (relative)\".to_string())) ;; idioms: expect-okx2 ;; literals: \010       "
       ^ "         command =  | \010                environment_id =  | \010                required = true\010             | should deserialize remote MCP con"
       ^ "fig without cwd | \010                cwd =  | should deserialize remote MCP config with relative cwd | missing | relative");
    ua "cli/src/doctor.rs" "read_probe_file_rejects_unreadable_file" "sync"
      "cfg(unix)" "fs,platform" "metadata,set_permissions,read_probe_file" 1
      ("holds(result.is_err()) ;; idioms: is_errx1, expect-okx6 ;; literals: create temp file | cert | write temp file | metadata | remove read perm"
       ^ "issions | restore read permissions");
    ua "cli/src/doctor.rs" "executable_path_exists_rejects_non_executable_file" "sync"
      "cfg(unix)" "fs,platform" "metadata,set_permissions,executable_path_exists" 2
      ("holds(result.is_err()); eq(executable_path_exists(file.path()) = Ok(())) ;; idioms: is_errx1, expect-okx6 ;; literals: create temp file | #!"
       ^ "/bin/sh\\n | write temp file | metadata | set non-executable mode | set executable mode");
    ua "cli/src/doctor.rs" "should_enable_color_respects_terminal_inputs" "sync"
      "-" "pure" "should_enable_color" 5
      ("holds(should_enable_color( /*no_color_flag*/ false, /*no_color_env*/ false, Some(\"xterm-256color\"), /*stdout_is_tty*/ true, /*stream_su\226\128\166); h"
       ^ "olds(!should_enable_color( /*no_color_flag*/ true, /*no_color_env*/ false, Some(\"xterm-256color\"), /*stdout_is_tty*/ true, /*stream_su\226\128\166); ho"
       ^ "lds(!should_enable_color( /*no_color_flag*/ false, /*no_color_env*/ true, Some(\"xterm-256color\"), /*stdout_is_tty*/ true, /*stream_su\226\128\166); hol"
       ^ "ds(!should_enable_color( /*no_color_flag*/ false, /*no_color_env*/ false, Some(\"dumb\"), /*stdout_is_tty*/ true, /*stream_supports_co\226\128\166); hold"
       ^ "s(!should_enable_color( /*no_color_flag*/ false, /*no_color_env*/ false, Some(\"xterm-256color\"), /*stdout_is_tty*/ false, /*stream_\226\128\166) ;; lit"
       ^ "erals: xterm-256color | dumb");
    ua "cli/src/doctor.rs" "terminal_check_dumb_requires_interactive_stream" "sync"
      "-" "snapshot,platform" "for,terminal_inputs,set_terminal_env,terminal_check_from_inputs,overall_status,from_ref,render_human_report" 5
      ("eq(check.status = expected); eq(check.issues.len() = 1); eq(check.issues[0].remedy.as_deref() = (expected == CheckStatus::Fail) .then_some(\""
       ^ "set TERM to a real value, for example xterm-256color\")); eq(check.issues[0].expected.as_deref() = (expected == CheckStatus::Fail) .then_some"
       ^ "(\"TERM=xterm-256color or another real terminal type\")); snapshot(\"doctor_dumb_non_interactive_human\") ;; literals: dumb | TERM | set TERM to"
       ^ " a real value, for example xterm-256color | TERM=xterm-256color or another real terminal type | 0s since unix epoch | 0.0.0 | doctor_dumb_no"
       ^ "n_interactive_human");
    ua "cli/src/doctor.rs" "terminal_check_warns_for_narrow_terminal" "sync"
      "-" "pure" "terminal_inputs,terminal_check_from_inputs,wrap" 4
      ("eq(check.status = CheckStatus::Warning); eq(check.summary = \"width 79 cols - output may wrap (recommended >=80)\"); eq(check.issues[0].expect"
       ^ "ed.as_deref() = Some(\">= 80 columns\")); eq(check.issues[0].remedy.as_deref() = Some(\"resize the window to at least 80 columns\")) ;; literals"
       ^ ": width 79 cols - output may wrap (recommended >=80) | >= 80 columns | resize the window to at least 80 columns");
    ua "cli/src/doctor.rs" "terminal_check_warns_for_declared_narrow_terminal" "sync"
      "-" "pure" "terminal_inputs,set_terminal_env,terminal_check_from_inputs,wrap" 4
      ("eq(check.status = CheckStatus::Warning); eq(check.summary = \"COLUMNS=60 - output may wrap (recommended >=80)\"); holds(check.details.contains"
       ^ "(&\"COLUMNS: 60\".to_string())); eq(check.issues[0].fields = vec![\"COLUMNS\".to_string()]) ;; literals: COLUMNS | 60 | COLUMNS=60 - output may "
       ^ "wrap (recommended >=80) | COLUMNS: 60");
    ua "cli/src/doctor.rs" "terminal_check_warns_for_non_utf8_locale" "sync"
      "-" "pure" "terminal_inputs,set_terminal_env,terminal_check_from_inputs" 4
      ("eq(check.status = CheckStatus::Warning); eq(check.summary = \"locale is not UTF-8 - unicode glyphs may render incorrectly\"); holds(check.deta"
       ^ "ils.contains(&\"effective locale: C\".to_string())); eq(check.issues[0].remedy.as_deref() = Some(\"export LANG=en_US.UTF-8 or another UTF-8 loc"
       ^ "ale\")) ;; literals: LANG | C | locale is not UTF-8 - unicode glyphs may render incorrectly | effective locale: C | export LANG=en_US.UTF-8 o"
       ^ "r another UTF-8 locale");
    ua "cli/src/doctor.rs" "terminal_check_prioritizes_unreadable_terminfo_over_warnings" "sync"
      "-" "fs-temp,snapshot,platform" "tempdir,terminal_inputs,set_terminal_env,terminal_check_from_inputs,render_human_report" 5
      ("eq(check.status = CheckStatus::Fail); eq(check.summary = \"TERMINFO unreadable - terminal capabilities are unknown\"); holds(check .details .i"
       ^ "ter() .any(|detail| detail.starts_with(\"TERMINFO: \") && detail.ends_with(\" (missing)\"))); eq(check.issues[0].remedy.as_deref() = Some(\"check"
       ^ " that $TERMINFO points to a readable directory\")); snapshot(render_human_report( &DoctorReport { schema_version: 1, gen\226\128\166) ;; idioms: expect-"
       ^ "okx1 ;; literals: create tempdir | missing-terminfo | TERM | dumb | LANG | C | TERMINFO | TERMINFO unreadable - terminal capabilities are un"
       ^ "known");
    ua "cli/src/doctor.rs" "terminal_check_reports_remote_indicators_as_present_only" "sync"
      "-" "pure" "terminal_inputs,set_terminal_env,terminal_check_from_inputs" 2
      ("holds(check .details .contains(&\"SSH_CONNECTION: present\".to_string())); holds(!check .details .iter() .any(|detail| detail.contains(\"10.0.0"
       ^ ".1\"))) ;; literals: SSH_CONNECTION | 10.0.0.1 1 10.0.0.2 22 | SSH_CONNECTION: present | 10.0.0.1");
    ua "cli/src/doctor.rs" "terminal_check_includes_windows_console_details" "sync"
      "-" "platform" "terminal_inputs,terminal_check_from_inputs" 1
      ("holds(check .details .contains(&\"stdout console mode: 0x00000004 (VT processing: true)\".to_string())) ;; literals: stdout console mode: 0x00"
       ^ "000004 (VT processing: true)");
    ua "cli/src/doctor.rs" "terminal_check_allows_missing_tmux_details" "sync"
      "-" "pure" "terminal_inputs,terminal_check_from_inputs" 2
      "eq(check.status = CheckStatus::Ok); eq(check.summary = \"terminal metadata was detected\") ;; literals: terminal metadata was detected";
    ua "cli/src/doctor.rs" "color_output_summary_reports_disabled_reasons" "sync"
      "-" "pure" "terminal_inputs,color_output_summary,disabled,set_terminal_env" 4
      ("eq(color_output_summary(&inputs) = \"disabled (--no-color)\"); eq(color_output_summary(&inputs) = \"disabled (NO_COLOR)\"); eq(color_output_summ"
       ^ "ary(&inputs) = \"disabled (TERM=dumb)\"); eq(color_output_summary(&inputs) = \"disabled (stdout is not a terminal)\") ;; literals: disabled (--n"
       ^ "o-color) | NO_COLOR | disabled (NO_COLOR) | dumb | TERM | disabled (TERM=dumb) | disabled (stdout is not a terminal)");
  ]

let doctor_assertion_case_count = List.length doctor_assertion_cases
let doctor_assertion_macro_count =
  List.fold_left (fun acc c -> acc + c.ua_assertions) 0 doctor_assertion_cases
