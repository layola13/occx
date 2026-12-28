(* Cli completeness deepening round 23: unit-test
   import (use declaration) surface (2026-12-25;
   upstream 52baeae).

   Remaining untranscribed cli surface was 0; rounds
   17-19 and 21 pinned the 447 unit cases (cli/src
   357 + exec/src 76 + arg0/src 14, 49 files) by
   environment/configuration, network, async/time
   and fixture/helper definitions, and round 22
   transcribed the live-test imports -- but the unit
   analogue was missing: the use declarations every
   unit case and helper stands on were never
   transcribed.  Scope is the test scope of the 49
   registry files (the whole file for the 28
   *_tests.rs files, the #[cfg(test)] mod tests body
   for the 21 inline files; production imports in
   the same files are other rounds' surface).  This
   module transcribes it 1:1 in file/line order
   (string/comment/raw-string aware; the extracted
   scope reconciles exactly with round 21 -- 501 fn
   definitions = 447 cases + 54 helpers, 447 test
   attributes -- and an independent line-anchored
   census reconciles the declarations: 226 in the
   *_tests.rs files + 111 inline = 337): 337 use
   declarations in all 49 files, 337 imported
   leaves -- one leaf per declaration, fully
   spelled, every declaration single-line, no
   braced group anywhere (the live suite had
   exactly one).

   - Roots: Super_root 103, External_root 180,
     Std_root 51 (every one std; zero core/alloc),
     Crate_root 3 (crate::Subcommand,
     crate::mcp_cmd::McpSubcommand,
     crate::event_processor::EventProcessor); zero
     census self::, extern crate and pub use of any
     visibility -- no unit test re-exports.  The
     super root dominates where live had none: unit
     tests reach their own module first (the super glob
     glob 25, super::CheckStatus 6), then std 51
     and pretty_assertions 43; 34 distinct roots,
     193 distinct spelled paths, heaviest
     pretty_assertions::assert_eq 43, the super glob 25,
     codex_core::config::ConfigBuilder 7.
   - Shapes: glob 25 (every one the super glob), alias 3
     (std::io::BufRead as _ and
     opentelemetry::trace::TracerProvider as _ trait
     imports, ThreadItemPayload as
     AppServerThreadItemPayload the sole rename),
     braced 0, pub 0.  Path depth 2 segments x231,
     3 x98, 5 x8 (std::os::windows::... and
     super::super::... shapes), none at depth 4.
   - Placement: test-scope top-level 325,
     fn-parented 12 in 5 enclosing fns (7 inside
     version_http_probe_decodes_json_and_rejects_
     invalid_responses, 2 in
     direct_db_preserves_non_utf8_path, 3 singletons
     in doctor.rs cases); no mod/impl/trait-parented
     use beyond the container mod tests itself.
   - Areas: cli 246 in 41 files, exec 66 in 6,
     arg0 25 in 2; *_tests.rs files carry 226,
     inline mod tests 111; heaviest file
     exec/src/event_processor_with_human_output_
     tests.rs 32, then cloud_config_tests.rs 23 and
     exec/src/lib_tests.rs 21.  Every registry file
     imports.  Cfg-gated exactly 2, both
     cfg(windows) std::os::windows extension traits
     in arg0.

   Detail is the spelled use tree with whitespace
   normalized; name is the root segment.  Flags:
   a = alias, b = braced group, g = glob (b and
   p = pub never occur).  Goldens pin every
   aggregate, the 49-file relation against the
   round-19 registry, root/detail heavies,
   parenting, cfg and shape/flag agreement.
   Nothing here resolves an import; correctness
   replay of the 447 stays with the differential
   loop.

   Reuse: no ococ code carried verbatim and no
   ococ overlap found to register (ococ has no
   codex unit-test surface); import data is
   upstream semantics copied 1:1, no link to
   ocaml_opencode_lib.  New-write share: 100%. *)

type import_kind =
  | External_root
  | Std_root
  | Crate_root
  | Super_root
  | Self_root
  | Extern_crate

type import_area = Cli_import | Exec_import | Arg0_import

type unit_import_item = {
  ui_file : string;
  ui_kind : import_kind;
  ui_name : string; (* root segment *)
  ui_parent : string;
      (* "" = test-scope top-level, else "fn:<enclosing fn>" *)
  ui_line : int;
  ui_end_line : int;
  ui_cfg : string; (* cfg gate, "" = ungated *)
  ui_flags : string; (* a alias, b braced, g glob *)
  ui_detail : string; (* spelled use tree *)
  ui_leaves : int;
}

let ui file kind name parent line end_line cfg flags detail leaves =
  {
    ui_file = file;
    ui_kind = kind;
    ui_name = name;
    ui_parent = parent;
    ui_line = line;
    ui_end_line = end_line;
    ui_cfg = cfg;
    ui_flags = flags;
    ui_detail = detail;
    ui_leaves = leaves;
  }

let area_of_file file =
  if String.length file >= 5 && String.sub file 0 5 = "exec/"
  then Exec_import
  else if
    String.length file >= 5 && String.sub file 0 5 = "arg0/"
  then Arg0_import
  else Cli_import

let unit_import_items =
  [

    (* arg0/src/janitor_tests.rs *)
    ui "arg0/src/janitor_tests.rs" Super_root "super" "" 5 5 "" "" "super::LOCK_FILENAME" 1;
    ui "arg0/src/janitor_tests.rs" Super_root "super" "" 6 6 "" "" "super::janitor_cleanup" 1;
    ui "arg0/src/janitor_tests.rs" External_root "pretty_assertions" "" 7 7 "" "" "pretty_assertions::assert_eq" 1;
    ui "arg0/src/janitor_tests.rs" Std_root "std" "" 8 8 "" "" "std::fs" 1;
    ui "arg0/src/janitor_tests.rs" Std_root "std" "" 9 9 "" "" "std::io" 1;
    ui "arg0/src/janitor_tests.rs" Std_root "std" "" 11 11 "cfg(windows)" "" "std::os::windows::fs::OpenOptionsExt" 1;
    ui "arg0/src/janitor_tests.rs" Std_root "std" "" 12 12 "" "" "std::path::PathBuf" 1;

    (* arg0/src/lib.rs *)
    ui "arg0/src/lib.rs" Super_root "super" "" 597 597 "" "" "super::Arg0DispatchPaths" 1;
    ui "arg0/src/lib.rs" Super_root "super" "" 598 598 "" "" "super::Arg0PathEntryGuard" 1;
    ui "arg0/src/lib.rs" Super_root "super" "" 599 599 "" "" "super::LOCK_FILENAME" 1;
    ui "arg0/src/lib.rs" Super_root "super" "" 600 600 "" "" "super::janitor_cleanup" 1;
    ui "arg0/src/lib.rs" Super_root "super" "" 601 601 "" "" "super::linux_sandbox_exe_path" 1;
    ui "arg0/src/lib.rs" Super_root "super" "" 602 602 "" "" "super::run_main_with_arg0_guard" 1;
    ui "arg0/src/lib.rs" External_root "anyhow" "" 603 603 "" "" "anyhow::ensure" 1;
    ui "arg0/src/lib.rs" External_root "codex_install_context" "" 604 604 "" "" "codex_install_context::CodexPackageLayout" 1;
    ui "arg0/src/lib.rs" External_root "codex_install_context" "" 605 605 "" "" "codex_install_context::InstallContext" 1;
    ui "arg0/src/lib.rs" External_root "codex_install_context" "" 606 606 "" "" "codex_install_context::InstallMethod" 1;
    ui "arg0/src/lib.rs" External_root "codex_utils_absolute_path" "" 607 607 "" "" "codex_utils_absolute_path::AbsolutePathBuf" 1;
    ui "arg0/src/lib.rs" External_root "pretty_assertions" "" 608 608 "" "" "pretty_assertions::assert_eq" 1;
    ui "arg0/src/lib.rs" Std_root "std" "" 609 609 "" "" "std::fs" 1;
    ui "arg0/src/lib.rs" Std_root "std" "" 610 610 "" "" "std::fs::File" 1;
    ui "arg0/src/lib.rs" Std_root "std" "" 612 612 "cfg(windows)" "" "std::os::windows::process::CommandExt" 1;
    ui "arg0/src/lib.rs" Std_root "std" "" 613 613 "" "" "std::path::Path" 1;
    ui "arg0/src/lib.rs" Std_root "std" "" 614 614 "" "" "std::path::PathBuf" 1;
    ui "arg0/src/lib.rs" External_root "tempfile" "" 615 615 "" "" "tempfile::TempDir" 1;

    (* cli/src/bin/logs_client.rs *)
    ui "cli/src/bin/logs_client.rs" Super_root "super" "" 383 383 "" "g" "super::*" 1;
    ui "cli/src/bin/logs_client.rs" External_root "pretty_assertions" "" 384 384 "" "" "pretty_assertions::assert_eq" 1;
    ui "cli/src/bin/logs_client.rs" Std_root "std" "" 385 385 "" "" "std::ffi::OsString" 1;
    ui "cli/src/bin/logs_client.rs" Std_root "std" "fn:direct_db_preserves_non_utf8_path" 448 448 "" "" "std::os::unix::ffi::OsStrExt" 1;
    ui "cli/src/bin/logs_client.rs" Std_root "std" "fn:direct_db_preserves_non_utf8_path" 449 449 "" "" "std::os::unix::ffi::OsStringExt" 1;

    (* cli/src/config_override_args_tests.rs *)
    ui "cli/src/config_override_args_tests.rs" Super_root "super" "" 3 3 "" "" "super::try_parse_from" 1;
    ui "cli/src/config_override_args_tests.rs" Crate_root "crate" "" 4 4 "" "" "crate::Subcommand" 1;
    ui "cli/src/config_override_args_tests.rs" Crate_root "crate" "" 5 5 "" "" "crate::mcp_cmd::McpSubcommand" 1;
    ui "cli/src/config_override_args_tests.rs" External_root "codex_config" "" 6 6 "" "" "codex_config::LoaderOverrides" 1;
    ui "cli/src/config_override_args_tests.rs" External_root "codex_core" "" 7 7 "" "" "codex_core::config::ConfigBuilder" 1;
    ui "cli/src/config_override_args_tests.rs" External_root "codex_protocol" "" 8 8 "" "" "codex_protocol::config_types::ForcedLoginMethod" 1;
    ui "cli/src/config_override_args_tests.rs" External_root "pretty_assertions" "" 9 9 "" "" "pretty_assertions::assert_eq" 1;

    (* cli/src/daemon_install_tests.rs *)
    ui "cli/src/daemon_install_tests.rs" Super_root "super" "" 1 1 "" "g" "super::*" 1;

    (* cli/src/daemon_update_tests.rs *)
    ui "cli/src/daemon_update_tests.rs" Super_root "super" "" 3 3 "" "g" "super::*" 1;
    ui "cli/src/daemon_update_tests.rs" External_root "codex_exec_server" "" 4 4 "" "" "codex_exec_server::CODEX_EXEC_SERVER_URL_ENV_VAR" 1;
    ui "cli/src/daemon_update_tests.rs" External_root "codex_login" "" 5 5 "" "" "codex_login::CODEX_ACCESS_TOKEN_ENV_VAR" 1;
    ui "cli/src/daemon_update_tests.rs" External_root "codex_protocol" "" 6 6 "" "" "codex_protocol::shell_environment::OPENAI_FEDERATION_RULE_ID_ENV_VAR" 1;
    ui "cli/src/daemon_update_tests.rs" External_root "codex_tui" "" 7 7 "" "" "codex_tui::DaemonUpdateSource" 1;
    ui "cli/src/daemon_update_tests.rs" External_root "predicates" "" 8 8 "" "" "predicates::str::contains" 1;
    ui "cli/src/daemon_update_tests.rs" External_root "pretty_assertions" "" 9 9 "" "" "pretty_assertions::assert_eq" 1;
    ui "cli/src/daemon_update_tests.rs" Std_root "std" "" 10 10 "" "" "std::os::unix::fs::PermissionsExt" 1;

    (* cli/src/debug_sandbox.rs *)
    ui "cli/src/debug_sandbox.rs" Super_root "super" "" 892 892 "" "g" "super::*" 1;
    ui "cli/src/debug_sandbox.rs" External_root "codex_config" "" 893 893 "" "" "codex_config::ConfigRequirementsToml" 1;
    ui "cli/src/debug_sandbox.rs" External_root "codex_config" "" 894 894 "" "" "codex_config::test_support::CloudConfigBundleFixture" 1;
    ui "cli/src/debug_sandbox.rs" External_root "pretty_assertions" "" 895 895 "" "" "pretty_assertions::assert_eq" 1;
    ui "cli/src/debug_sandbox.rs" External_root "tempfile" "" 896 896 "" "" "tempfile::TempDir" 1;

    (* cli/src/debug_sandbox/cloud_config_tests.rs *)
    ui "cli/src/debug_sandbox/cloud_config_tests.rs" External_root "anyhow" "" 1 1 "" "" "anyhow::Context" 1;
    ui "cli/src/debug_sandbox/cloud_config_tests.rs" External_root "anyhow" "" 2 2 "" "" "anyhow::Result" 1;
    ui "cli/src/debug_sandbox/cloud_config_tests.rs" External_root "app_test_support" "" 3 3 "" "" "app_test_support::ChatGptAuthFixture" 1;
    ui "cli/src/debug_sandbox/cloud_config_tests.rs" External_root "app_test_support" "" 4 4 "" "" "app_test_support::write_chatgpt_auth" 1;
    ui "cli/src/debug_sandbox/cloud_config_tests.rs" External_root "codex_config" "" 5 5 "" "" "codex_config::ConfigRequirementsToml" 1;
    ui "cli/src/debug_sandbox/cloud_config_tests.rs" External_root "codex_config" "" 6 6 "" "" "codex_config::LoaderOverrides" 1;
    ui "cli/src/debug_sandbox/cloud_config_tests.rs" External_root "codex_config" "" 7 7 "" "" "codex_config::types::AuthCredentialsStoreMode" 1;
    ui "cli/src/debug_sandbox/cloud_config_tests.rs" External_root "codex_protocol" "" 8 8 "" "" "codex_protocol::permissions::NetworkSandboxPolicy" 1;
    ui "cli/src/debug_sandbox/cloud_config_tests.rs" External_root "codex_utils_absolute_path" "" 9 9 "" "" "codex_utils_absolute_path::AbsolutePathBuf" 1;
    ui "cli/src/debug_sandbox/cloud_config_tests.rs" External_root "pretty_assertions" "" 10 10 "" "" "pretty_assertions::assert_eq" 1;
    ui "cli/src/debug_sandbox/cloud_config_tests.rs" External_root "serde_json" "" 11 11 "" "" "serde_json::Value" 1;
    ui "cli/src/debug_sandbox/cloud_config_tests.rs" External_root "serde_json" "" 12 12 "" "" "serde_json::json" 1;
    ui "cli/src/debug_sandbox/cloud_config_tests.rs" External_root "tempfile" "" 13 13 "" "" "tempfile::TempDir" 1;
    ui "cli/src/debug_sandbox/cloud_config_tests.rs" External_root "wiremock" "" 14 14 "" "" "wiremock::Mock" 1;
    ui "cli/src/debug_sandbox/cloud_config_tests.rs" External_root "wiremock" "" 15 15 "" "" "wiremock::MockServer" 1;
    ui "cli/src/debug_sandbox/cloud_config_tests.rs" External_root "wiremock" "" 16 16 "" "" "wiremock::ResponseTemplate" 1;
    ui "cli/src/debug_sandbox/cloud_config_tests.rs" External_root "wiremock" "" 17 17 "" "" "wiremock::matchers::header" 1;
    ui "cli/src/debug_sandbox/cloud_config_tests.rs" External_root "wiremock" "" 18 18 "" "" "wiremock::matchers::method" 1;
    ui "cli/src/debug_sandbox/cloud_config_tests.rs" External_root "wiremock" "" 19 19 "" "" "wiremock::matchers::path" 1;
    ui "cli/src/debug_sandbox/cloud_config_tests.rs" Super_root "super" "" 21 21 "" "" "super::super::DebugSandboxConfigOptions" 1;
    ui "cli/src/debug_sandbox/cloud_config_tests.rs" Super_root "super" "" 22 22 "" "" "super::super::ManagedRequirementsMode" 1;
    ui "cli/src/debug_sandbox/cloud_config_tests.rs" Super_root "super" "" 23 23 "" "" "super::super::load_debug_sandbox_config_with_codex_home" 1;
    ui "cli/src/debug_sandbox/cloud_config_tests.rs" Super_root "super" "" 24 24 "" "" "super::bootstrap_cloud_config_bundle" 1;

    (* cli/src/debug_sandbox/pid_tracker.rs *)
    ui "cli/src/debug_sandbox/pid_tracker.rs" Super_root "super" "" 279 279 "" "g" "super::*" 1;
    ui "cli/src/debug_sandbox/pid_tracker.rs" Std_root "std" "" 280 280 "" "" "std::process::Command" 1;
    ui "cli/src/debug_sandbox/pid_tracker.rs" Std_root "std" "" 281 281 "" "" "std::process::Stdio" 1;
    ui "cli/src/debug_sandbox/pid_tracker.rs" Std_root "std" "" 282 282 "" "" "std::time::Duration" 1;

    (* cli/src/desktop_app/mac.rs *)
    ui "cli/src/desktop_app/mac.rs" Super_root "super" "" 354 354 "" "" "super::codex_new_thread_url" 1;
    ui "cli/src/desktop_app/mac.rs" Super_root "super" "" 355 355 "" "" "super::find_existing_codex_app_path" 1;
    ui "cli/src/desktop_app/mac.rs" Super_root "super" "" 356 356 "" "" "super::open_codex_app" 1;
    ui "cli/src/desktop_app/mac.rs" Super_root "super" "" 357 357 "" "" "super::parse_hdiutil_attach_mount_point" 1;
    ui "cli/src/desktop_app/mac.rs" Super_root "super" "" 358 358 "" "" "super::verify_codex_app_bundle" 1;
    ui "cli/src/desktop_app/mac.rs" External_root "pretty_assertions" "" 359 359 "" "" "pretty_assertions::assert_eq" 1;
    ui "cli/src/desktop_app/mac.rs" Std_root "std" "" 360 360 "" "" "std::fs" 1;
    ui "cli/src/desktop_app/mac.rs" Std_root "std" "" 361 361 "" "" "std::path::Path" 1;

    (* cli/src/desktop_app/windows.rs *)
    ui "cli/src/desktop_app/windows.rs" Super_root "super" "" 89 89 "" "" "super::codex_new_thread_url" 1;
    ui "cli/src/desktop_app/windows.rs" Super_root "super" "" 90 90 "" "" "super::display_workspace_path" 1;
    ui "cli/src/desktop_app/windows.rs" External_root "pretty_assertions" "" 91 91 "" "" "pretty_assertions::assert_eq" 1;
    ui "cli/src/desktop_app/windows.rs" Std_root "std" "" 92 92 "" "" "std::path::Path" 1;

    (* cli/src/doctor.rs *)
    ui "cli/src/doctor.rs" Std_root "std" "" 3211 3211 "" "" "std::io::Read" 1;
    ui "cli/src/doctor.rs" Std_root "std" "" 3212 3212 "" "" "std::io::Write" 1;
    ui "cli/src/doctor.rs" Std_root "std" "" 3213 3213 "" "" "std::net::TcpListener" 1;
    ui "cli/src/doctor.rs" Std_root "std" "" 3214 3214 "" "" "std::sync::Mutex" 1;
    ui "cli/src/doctor.rs" External_root "clap" "" 3216 3216 "" "" "clap::Parser" 1;
    ui "cli/src/doctor.rs" External_root "codex_protocol" "" 3217 3217 "" "" "codex_protocol::config_types::SandboxMode" 1;
    ui "cli/src/doctor.rs" External_root "pretty_assertions" "" 3218 3218 "" "" "pretty_assertions::assert_eq" 1;
    ui "cli/src/doctor.rs" Super_root "super" "" 3220 3220 "" "g" "super::*" 1;
    ui "cli/src/doctor.rs" Std_root "std" "fn:mcp_http_probe_falls_back_to_get_when_head_times_out" 4244 4244 "" "a" "std::io::BufRead as _" 1;
    ui "cli/src/doctor.rs" Std_root "std" "fn:read_probe_file_rejects_unreadable_file" 4384 4384 "" "" "std::os::unix::fs::PermissionsExt" 1;
    ui "cli/src/doctor.rs" Std_root "std" "fn:executable_path_exists_rejects_non_executable_file" 4407 4407 "" "" "std::os::unix::fs::PermissionsExt" 1;

    (* cli/src/doctor/auth_tests.rs *)
    ui "cli/src/doctor/auth_tests.rs" External_root "codex_core" "" 3 3 "" "" "codex_core::config::ConfigBuilder" 1;
    ui "cli/src/doctor/auth_tests.rs" External_root "pretty_assertions" "" 4 4 "" "" "pretty_assertions::assert_eq" 1;
    ui "cli/src/doctor/auth_tests.rs" Super_root "super" "" 6 6 "" "" "super::HumanOutputOptions" 1;
    ui "cli/src/doctor/auth_tests.rs" Super_root "super" "" 7 7 "" "" "super::auth_check" 1;
    ui "cli/src/doctor/auth_tests.rs" Super_root "super" "" 8 8 "" "" "super::redacted_json_report" 1;
    ui "cli/src/doctor/auth_tests.rs" Super_root "super" "" 9 9 "" "" "super::render_human_report" 1;
    ui "cli/src/doctor/auth_tests.rs" Super_root "super" "" 10 10 "" "" "super::report_from_checks" 1;

    (* cli/src/doctor/background.rs *)
    ui "cli/src/doctor/background.rs" Std_root "std" "" 235 235 "" "" "std::path::PathBuf" 1;
    ui "cli/src/doctor/background.rs" External_root "codex_core" "" 237 237 "" "" "codex_core::config::ConfigBuilder" 1;
    ui "cli/src/doctor/background.rs" External_root "pretty_assertions" "" 238 238 "" "" "pretty_assertions::assert_eq" 1;
    ui "cli/src/doctor/background.rs" Super_root "super" "" 240 240 "" "g" "super::*" 1;

    (* cli/src/doctor/desktop/macos_security_tests.rs *)
    ui "cli/src/doctor/desktop/macos_security_tests.rs" Super_root "super" "" 1 1 "" "" "super::CheckStatus" 1;
    ui "cli/src/doctor/desktop/macos_security_tests.rs" Super_root "super" "" 2 2 "" "" "super::Evidence" 1;
    ui "cli/src/doctor/desktop/macos_security_tests.rs" Super_root "super" "" 3 3 "" "" "super::classify_gatekeeper" 1;
    ui "cli/src/doctor/desktop/macos_security_tests.rs" Super_root "super" "" 4 4 "" "" "super::classify_security_events" 1;
    ui "cli/src/doctor/desktop/macos_security_tests.rs" Super_root "super" "" 5 5 "" "" "super::enforcement_check" 1;
    ui "cli/src/doctor/desktop/macos_security_tests.rs" External_root "pretty_assertions" "" 6 6 "" "" "pretty_assertions::assert_eq" 1;
    ui "cli/src/doctor/desktop/macos_security_tests.rs" Std_root "std" "" 7 7 "" "" "std::os::unix::process::ExitStatusExt" 1;
    ui "cli/src/doctor/desktop/macos_security_tests.rs" Std_root "std" "" 8 8 "" "" "std::process::ExitStatus" 1;
    ui "cli/src/doctor/desktop/macos_security_tests.rs" Std_root "std" "" 9 9 "" "" "std::process::Output" 1;

    (* cli/src/doctor/desktop/windows_security_tests.rs *)
    ui "cli/src/doctor/desktop/windows_security_tests.rs" External_root "pretty_assertions" "" 1 1 "" "" "pretty_assertions::assert_eq" 1;
    ui "cli/src/doctor/desktop/windows_security_tests.rs" Super_root "super" "" 3 3 "" "" "super::CHANNELS" 1;
    ui "cli/src/doctor/desktop/windows_security_tests.rs" Super_root "super" "" 4 4 "" "" "super::CheckStatus" 1;
    ui "cli/src/doctor/desktop/windows_security_tests.rs" Super_root "super" "" 5 5 "" "" "super::MAX_RENDERED_EVENTS" 1;
    ui "cli/src/doctor/desktop/windows_security_tests.rs" Super_root "super" "" 6 6 "" "" "super::classify" 1;
    ui "cli/src/doctor/desktop/windows_security_tests.rs" Super_root "super" "" 7 7 "" "" "super::parse_events" 1;

    (* cli/src/doctor/desktop_tests.rs *)
    ui "cli/src/doctor/desktop_tests.rs" Std_root "std" "" 1 1 "" "" "std::fs" 1;
    ui "cli/src/doctor/desktop_tests.rs" Std_root "std" "" 2 2 "" "" "std::path::Path" 1;
    ui "cli/src/doctor/desktop_tests.rs" External_root "pretty_assertions" "" 4 4 "" "" "pretty_assertions::assert_eq" 1;
    ui "cli/src/doctor/desktop_tests.rs" Super_root "super" "" 6 6 "" "" "super::CheckStatus" 1;
    ui "cli/src/doctor/desktop_tests.rs" Super_root "super" "" 7 7 "" "" "super::desktop::inspect_desktop_session" 1;

    (* cli/src/doctor/disk_tests.rs *)
    ui "cli/src/doctor/disk_tests.rs" Std_root "std" "" 1 1 "" "" "std::cell::RefCell" 1;
    ui "cli/src/doctor/disk_tests.rs" Std_root "std" "" 2 2 "" "" "std::io" 1;
    ui "cli/src/doctor/disk_tests.rs" Std_root "std" "" 3 3 "" "" "std::path::Path" 1;
    ui "cli/src/doctor/disk_tests.rs" External_root "pretty_assertions" "" 5 5 "" "" "pretty_assertions::assert_eq" 1;
    ui "cli/src/doctor/disk_tests.rs" External_root "serde_json" "" 6 6 "" "" "serde_json::json" 1;
    ui "cli/src/doctor/disk_tests.rs" Super_root "super" "" 8 8 "" "" "super::CheckStatus" 1;
    ui "cli/src/doctor/disk_tests.rs" Super_root "super" "" 9 9 "" "" "super::FAIL_THRESHOLD" 1;
    ui "cli/src/doctor/disk_tests.rs" Super_root "super" "" 10 10 "" "" "super::GIB" 1;
    ui "cli/src/doctor/disk_tests.rs" Super_root "super" "" 11 11 "" "" "super::WARNING_THRESHOLD" 1;
    ui "cli/src/doctor/disk_tests.rs" Super_root "super" "" 12 12 "" "" "super::check" 1;
    ui "cli/src/doctor/disk_tests.rs" Super_root "super" "" 13 13 "" "" "super::check_with_paths" 1;

    (* cli/src/doctor/filesystem_paths_tests.rs *)
    ui "cli/src/doctor/filesystem_paths_tests.rs" Std_root "std" "" 1 1 "" "" "std::collections::BTreeSet" 1;
    ui "cli/src/doctor/filesystem_paths_tests.rs" Std_root "std" "" 2 2 "" "" "std::time::Duration" 1;
    ui "cli/src/doctor/filesystem_paths_tests.rs" Std_root "std" "" 3 3 "" "" "std::time::Instant" 1;
    ui "cli/src/doctor/filesystem_paths_tests.rs" External_root "codex_config" "" 5 5 "" "" "codex_config::LoaderOverrides" 1;
    ui "cli/src/doctor/filesystem_paths_tests.rs" External_root "codex_core" "" 6 6 "" "" "codex_core::config::ConfigBuilder" 1;
    ui "cli/src/doctor/filesystem_paths_tests.rs" External_root "codex_protocol" "" 7 7 "" "" "codex_protocol::permissions::FileSystemAccessMode" 1;
    ui "cli/src/doctor/filesystem_paths_tests.rs" External_root "codex_protocol" "" 8 8 "" "" "codex_protocol::permissions::FileSystemPath" 1;
    ui "cli/src/doctor/filesystem_paths_tests.rs" External_root "codex_protocol" "" 9 9 "" "" "codex_protocol::permissions::FileSystemSandboxEntry" 1;
    ui "cli/src/doctor/filesystem_paths_tests.rs" External_root "codex_protocol" "" 10 10 "" "" "codex_protocol::permissions::FileSystemSandboxPolicy" 1;
    ui "cli/src/doctor/filesystem_paths_tests.rs" External_root "codex_protocol" "" 11 11 "" "" "codex_protocol::permissions::FileSystemSandboxPolicyContext" 1;
    ui "cli/src/doctor/filesystem_paths_tests.rs" External_root "codex_protocol" "" 12 12 "" "" "codex_protocol::permissions::FileSystemSpecialPath" 1;
    ui "cli/src/doctor/filesystem_paths_tests.rs" External_root "codex_utils_path_uri" "" 13 13 "" "" "codex_utils_path_uri::PathUri" 1;
    ui "cli/src/doctor/filesystem_paths_tests.rs" External_root "pretty_assertions" "" 14 14 "" "" "pretty_assertions::assert_eq" 1;
    ui "cli/src/doctor/filesystem_paths_tests.rs" External_root "tokio" "" 15 15 "" "" "tokio::process::Command" 1;
    ui "cli/src/doctor/filesystem_paths_tests.rs" Super_root "super" "" 17 17 "" "" "super::ProbeResult" 1;
    ui "cli/src/doctor/filesystem_paths_tests.rs" Super_root "super" "" 18 18 "" "" "super::literal_paths" 1;
    ui "cli/src/doctor/filesystem_paths_tests.rs" Super_root "super" "" 19 19 "" "" "super::probe" 1;
    ui "cli/src/doctor/filesystem_paths_tests.rs" Super_root "super" "" 20 20 "" "" "super::source" 1;

    (* cli/src/doctor/git.rs *)
    ui "cli/src/doctor/git.rs" External_root "pretty_assertions" "" 116 116 "" "" "pretty_assertions::assert_eq" 1;
    ui "cli/src/doctor/git.rs" Super_root "super" "" 118 118 "" "g" "super::*" 1;

    (* cli/src/doctor/network_tests.rs *)
    ui "cli/src/doctor/network_tests.rs" External_root "pretty_assertions" "" 1 1 "" "" "pretty_assertions::assert_eq" 1;
    ui "cli/src/doctor/network_tests.rs" External_root "wiremock" "" 2 2 "" "" "wiremock::Mock" 1;
    ui "cli/src/doctor/network_tests.rs" External_root "wiremock" "" 3 3 "" "" "wiremock::MockServer" 1;
    ui "cli/src/doctor/network_tests.rs" External_root "wiremock" "" 4 4 "" "" "wiremock::ResponseTemplate" 1;
    ui "cli/src/doctor/network_tests.rs" External_root "wiremock" "" 5 5 "" "" "wiremock::matchers::method" 1;
    ui "cli/src/doctor/network_tests.rs" Super_root "super" "" 7 7 "" "" "super::super::CheckStatus" 1;
    ui "cli/src/doctor/network_tests.rs" Super_root "super" "" 8 8 "" "" "super::super::ProviderAuthReachabilityMode" 1;
    ui "cli/src/doctor/network_tests.rs" Super_root "super" "" 9 9 "" "" "super::super::provider_reachability_check" 1;
    ui "cli/src/doctor/network_tests.rs" Super_root "super" "" 10 10 "" "" "super::super::provider_reachability_plan_from_parts" 1;

    (* cli/src/doctor/output.rs *)
    ui "cli/src/doctor/output.rs" External_root "pretty_assertions" "" 1200 1200 "" "" "pretty_assertions::assert_eq" 1;
    ui "cli/src/doctor/output.rs" Super_root "super" "" 1202 1202 "" "g" "super::*" 1;

    (* cli/src/doctor/progress.rs *)
    ui "cli/src/doctor/progress.rs" Super_root "super" "" 102 102 "" "g" "super::*" 1;

    (* cli/src/doctor/sandbox_tests.rs *)
    ui "cli/src/doctor/sandbox_tests.rs" External_root "codex_arg0" "" 1 1 "" "" "codex_arg0::Arg0DispatchPaths" 1;
    ui "cli/src/doctor/sandbox_tests.rs" External_root "codex_core" "" 2 2 "" "" "codex_core::config::ConfigBuilder" 1;
    ui "cli/src/doctor/sandbox_tests.rs" External_root "pretty_assertions" "" 3 3 "" "" "pretty_assertions::assert_eq" 1;
    ui "cli/src/doctor/sandbox_tests.rs" Super_root "super" "" 5 5 "" "" "super::CheckStatus" 1;
    ui "cli/src/doctor/sandbox_tests.rs" Super_root "super" "" 6 6 "" "" "super::sandbox_check" 1;

    (* cli/src/doctor/security_tests.rs *)
    ui "cli/src/doctor/security_tests.rs" External_root "pretty_assertions" "" 1 1 "" "" "pretty_assertions::assert_eq" 1;
    ui "cli/src/doctor/security_tests.rs" Super_root "super" "" 3 3 "" "" "super::super::redacted_json_check" 1;
    ui "cli/src/doctor/security_tests.rs" Super_root "super" "" 4 4 "" "" "super::CheckStatus" 1;
    ui "cli/src/doctor/security_tests.rs" Super_root "super" "" 5 5 "" "" "super::EndpointInspection" 1;
    ui "cli/src/doctor/security_tests.rs" Super_root "super" "" 6 6 "" "" "super::endpoint_check" 1;

    (* cli/src/doctor/system.rs *)
    ui "cli/src/doctor/system.rs" External_root "pretty_assertions" "" 107 107 "" "" "pretty_assertions::assert_eq" 1;
    ui "cli/src/doctor/system.rs" Super_root "super" "" 109 109 "" "g" "super::*" 1;

    (* cli/src/doctor/thread_inventory.rs *)
    ui "cli/src/doctor/thread_inventory.rs" Super_root "super" "" 746 746 "" "g" "super::*" 1;
    ui "cli/src/doctor/thread_inventory.rs" External_root "codex_history" "" 747 747 "" "" "codex_history::RolloutLine" 1;
    ui "cli/src/doctor/thread_inventory.rs" External_root "codex_protocol" "" 748 748 "" "" "codex_protocol::ThreadId" 1;
    ui "cli/src/doctor/thread_inventory.rs" External_root "codex_utils_absolute_path" "" 749 749 "" "" "codex_utils_absolute_path::test_support::PathExt" 1;
    ui "cli/src/doctor/thread_inventory.rs" External_root "pretty_assertions" "" 750 750 "" "" "pretty_assertions::assert_eq" 1;
    ui "cli/src/doctor/thread_inventory.rs" External_root "tempfile" "" 751 751 "" "" "tempfile::TempDir" 1;

    (* cli/src/doctor/title.rs *)
    ui "cli/src/doctor/title.rs" External_root "pretty_assertions" "" 228 228 "" "" "pretty_assertions::assert_eq" 1;
    ui "cli/src/doctor/title.rs" Super_root "super" "" 230 230 "" "g" "super::*" 1;

    (* cli/src/doctor/updates.rs *)
    ui "cli/src/doctor/updates.rs" Super_root "super" "" 499 499 "" "g" "super::*" 1;
    ui "cli/src/doctor/updates.rs" External_root "pretty_assertions" "" 500 500 "" "" "pretty_assertions::assert_eq" 1;
    ui "cli/src/doctor/updates.rs" External_root "codex_http_client" "fn:version_http_probe_decodes_json_and_rejects_invalid_responses" 504 504 "" "" "codex_http_client::HttpClientFactory" 1;
    ui "cli/src/doctor/updates.rs" External_root "codex_http_client" "fn:version_http_probe_decodes_json_and_rejects_invalid_responses" 505 505 "" "" "codex_http_client::OutboundProxyPolicy" 1;
    ui "cli/src/doctor/updates.rs" External_root "wiremock" "fn:version_http_probe_decodes_json_and_rejects_invalid_responses" 506 506 "" "" "wiremock::Mock" 1;
    ui "cli/src/doctor/updates.rs" External_root "wiremock" "fn:version_http_probe_decodes_json_and_rejects_invalid_responses" 507 507 "" "" "wiremock::MockServer" 1;
    ui "cli/src/doctor/updates.rs" External_root "wiremock" "fn:version_http_probe_decodes_json_and_rejects_invalid_responses" 508 508 "" "" "wiremock::ResponseTemplate" 1;
    ui "cli/src/doctor/updates.rs" External_root "wiremock" "fn:version_http_probe_decodes_json_and_rejects_invalid_responses" 509 509 "" "" "wiremock::matchers::method" 1;
    ui "cli/src/doctor/updates.rs" External_root "wiremock" "fn:version_http_probe_decodes_json_and_rejects_invalid_responses" 510 510 "" "" "wiremock::matchers::path" 1;

    (* cli/src/doctor/windows_dev_drive_tests.rs *)
    ui "cli/src/doctor/windows_dev_drive_tests.rs" Std_root "std" "" 1 1 "" "" "std::path::PathBuf" 1;
    ui "cli/src/doctor/windows_dev_drive_tests.rs" External_root "pretty_assertions" "" 3 3 "" "" "pretty_assertions::assert_eq" 1;
    ui "cli/src/doctor/windows_dev_drive_tests.rs" Super_root "super" "" 5 5 "" "" "super::DEV_VOLUME" 1;
    ui "cli/src/doctor/windows_dev_drive_tests.rs" Super_root "super" "" 6 6 "" "" "super::volume_flags" 1;

    (* cli/src/exec_args_tests.rs *)
    ui "cli/src/exec_args_tests.rs" Super_root "super" "" 3 3 "" "" "super::MultitoolCli" 1;
    ui "cli/src/exec_args_tests.rs" External_root "clap" "" 4 4 "" "" "clap::CommandFactory" 1;
    ui "cli/src/exec_args_tests.rs" External_root "pretty_assertions" "" 5 5 "" "" "pretty_assertions::assert_eq" 1;

    (* cli/src/exec_server_args_tests.rs *)
    ui "cli/src/exec_server_args_tests.rs" Super_root "super" "" 3 3 "" "g" "super::*" 1;
    ui "cli/src/exec_server_args_tests.rs" External_root "clap" "" 4 4 "" "" "clap::error::ErrorKind" 1;
    ui "cli/src/exec_server_args_tests.rs" External_root "pretty_assertions" "" 5 5 "" "" "pretty_assertions::assert_eq" 1;

    (* cli/src/login.rs *)
    ui "cli/src/login.rs" External_root "codex_config" "" 808 808 "" "" "codex_config::LoaderOverrides" 1;
    ui "cli/src/login.rs" External_root "codex_config" "" 809 809 "" "" "codex_config::types::AuthCredentialsStoreMode" 1;
    ui "cli/src/login.rs" External_root "codex_core" "" 810 810 "" "" "codex_core::config::ConfigBuilder" 1;
    ui "cli/src/login.rs" External_root "codex_login" "" 811 811 "" "" "codex_login::AuthKeyringBackendKind" 1;
    ui "cli/src/login.rs" External_root "codex_login" "" 812 812 "" "" "codex_login::OAuthDeviceCodePrompt" 1;
    ui "cli/src/login.rs" External_root "codex_login" "" 813 813 "" "" "codex_login::load_auth_dot_json" 1;
    ui "cli/src/login.rs" External_root "codex_login" "" 814 814 "" "" "codex_login::login_with_api_key" 1;
    ui "cli/src/login.rs" External_root "pretty_assertions" "" 815 815 "" "" "pretty_assertions::assert_eq" 1;
    ui "cli/src/login.rs" Std_root "std" "" 816 816 "" "" "std::io::ErrorKind" 1;
    ui "cli/src/login.rs" Std_root "std" "" 817 817 "" "" "std::net::TcpListener" 1;
    ui "cli/src/login.rs" External_root "tempfile" "" 818 818 "" "" "tempfile::tempdir" 1;
    ui "cli/src/login.rs" Super_root "super" "" 820 820 "" "" "super::clear_existing_auth_before_login" 1;
    ui "cli/src/login.rs" Super_root "super" "" 821 821 "" "" "super::config_server_device_code_message" 1;
    ui "cli/src/login.rs" Super_root "super" "" 822 822 "" "" "super::logout_config_server" 1;
    ui "cli/src/login.rs" Super_root "super" "" 823 823 "" "" "super::safe_format_key" 1;

    (* cli/src/login_status_tests.rs *)
    ui "cli/src/login_status_tests.rs" External_root "codex_login" "" 3 3 "" "" "codex_login::WorkloadIdentityAccount" 1;
    ui "cli/src/login_status_tests.rs" Super_root "super" "" 5 5 "" "" "super::workload_identity_status" 1;

    (* cli/src/login_storage_tests.rs *)
    ui "cli/src/login_storage_tests.rs" Super_root "super" "" 3 3 "" "" "super::DEFAULT_LOGIN_LOG_FILTER" 1;
    ui "cli/src/login_storage_tests.rs" External_root "codex_config" "" 4 4 "" "" "codex_config::types::AuthCredentialsStoreMode" 1;
    ui "cli/src/login_storage_tests.rs" External_root "codex_login" "" 5 5 "" "" "codex_login::AuthKeyringBackendKind" 1;
    ui "cli/src/login_storage_tests.rs" External_root "codex_login" "" 6 6 "" "" "codex_login::login_with_api_key" 1;
    ui "cli/src/login_storage_tests.rs" External_root "pretty_assertions" "" 7 7 "" "" "pretty_assertions::assert_eq" 1;
    ui "cli/src/login_storage_tests.rs" External_root "tempfile" "" 8 8 "" "" "tempfile::tempdir" 1;
    ui "cli/src/login_storage_tests.rs" External_root "tracing_subscriber" "" 9 9 "" "" "tracing_subscriber::EnvFilter" 1;

    (* cli/src/main.rs *)
    ui "cli/src/main.rs" Super_root "super" "" 2884 2884 "" "g" "super::*" 1;
    ui "cli/src/main.rs" External_root "assert_matches" "" 2885 2885 "" "" "assert_matches::assert_matches" 1;
    ui "cli/src/main.rs" External_root "codex_protocol" "" 2886 2886 "" "" "codex_protocol::ThreadId" 1;
    ui "cli/src/main.rs" External_root "codex_tui" "" 2887 2887 "" "" "codex_tui::TokenUsage" 1;
    ui "cli/src/main.rs" External_root "pretty_assertions" "" 2888 2888 "" "" "pretty_assertions::assert_eq" 1;

    (* cli/src/marketplace_cmd.rs *)
    ui "cli/src/marketplace_cmd.rs" Super_root "super" "" 541 541 "" "g" "super::*" 1;
    ui "cli/src/marketplace_cmd.rs" External_root "pretty_assertions" "" 542 542 "" "" "pretty_assertions::assert_eq" 1;

    (* cli/src/mcp_cmd_tests.rs *)
    ui "cli/src/mcp_cmd_tests.rs" External_root "clap" "" 3 3 "" "" "clap::Parser" 1;
    ui "cli/src/mcp_cmd_tests.rs" External_root "codex_http_client" "" 4 4 "" "" "codex_http_client::ClientRouteClass" 1;
    ui "cli/src/mcp_cmd_tests.rs" External_root "codex_http_client" "" 5 5 "" "" "codex_http_client::HttpError" 1;
    ui "cli/src/mcp_cmd_tests.rs" External_root "codex_http_client" "" 6 6 "" "" "codex_http_client::NetworkPolicyDenied" 1;
    ui "cli/src/mcp_cmd_tests.rs" External_root "pretty_assertions" "" 7 7 "" "" "pretty_assertions::assert_eq" 1;
    ui "cli/src/mcp_cmd_tests.rs" Std_root "std" "" 8 8 "" "" "std::path::PathBuf" 1;
    ui "cli/src/mcp_cmd_tests.rs" Std_root "std" "" 9 9 "" "" "std::time::Duration" 1;
    ui "cli/src/mcp_cmd_tests.rs" External_root "tokio" "" 10 10 "" "" "tokio::process::Command" 1;
    ui "cli/src/mcp_cmd_tests.rs" External_root "tokio" "" 11 11 "" "" "tokio::time::timeout" 1;
    ui "cli/src/mcp_cmd_tests.rs" Super_root "super" "" 13 13 "" "" "super::McpCli" 1;
    ui "cli/src/mcp_cmd_tests.rs" Super_root "super" "" 14 14 "" "" "super::McpSubcommand" 1;

    (* cli/src/mcp_login_tests.rs *)
    ui "cli/src/mcp_login_tests.rs" Super_root "super" "" 3 3 "" "" "super::MAX_CALLBACK_BYTES" 1;
    ui "cli/src/mcp_login_tests.rs" Super_root "super" "" 4 4 "" "" "super::read_callback_line" 1;
    ui "cli/src/mcp_login_tests.rs" External_root "pretty_assertions" "" 5 5 "" "" "pretty_assertions::assert_eq" 1;
    ui "cli/src/mcp_login_tests.rs" Std_root "std" "" 6 6 "" "" "std::io::Cursor" 1;

    (* cli/src/plugin_cmd_tests.rs *)
    ui "cli/src/plugin_cmd_tests.rs" Super_root "super" "" 3 3 "" "" "super::ListPluginsArgs" 1;
    ui "cli/src/plugin_cmd_tests.rs" Super_root "super" "" 4 4 "" "" "super::write_plugin_list" 1;
    ui "cli/src/plugin_cmd_tests.rs" External_root "pretty_assertions" "" 5 5 "" "" "pretty_assertions::assert_eq" 1;
    ui "cli/src/plugin_cmd_tests.rs" Std_root "std" "" 6 6 "" "" "std::io" 1;
    ui "cli/src/plugin_cmd_tests.rs" Std_root "std" "" 7 7 "" "" "std::io::Write" 1;

    (* cli/src/remote_control_cmd.rs *)
    ui "cli/src/remote_control_cmd.rs" External_root "pretty_assertions" "" 584 584 "" "" "pretty_assertions::assert_eq" 1;
    ui "cli/src/remote_control_cmd.rs" External_root "serde_json" "" 585 585 "" "" "serde_json::json" 1;
    ui "cli/src/remote_control_cmd.rs" Std_root "std" "" 586 586 "" "" "std::path::PathBuf" 1;
    ui "cli/src/remote_control_cmd.rs" Super_root "super" "" 588 588 "" "g" "super::*" 1;

    (* cli/src/sandbox_setup.rs *)
    ui "cli/src/sandbox_setup.rs" Super_root "super" "" 167 167 "" "g" "super::*" 1;

    (* cli/src/wsl_paths.rs *)
    ui "cli/src/wsl_paths.rs" Super_root "super" "" 40 40 "" "g" "super::*" 1;

    (* exec/src/cli_tests.rs *)
    ui "exec/src/cli_tests.rs" Super_root "super" "" 1 1 "" "g" "super::*" 1;
    ui "exec/src/cli_tests.rs" External_root "pretty_assertions" "" 2 2 "" "" "pretty_assertions::assert_eq" 1;

    (* exec/src/event_processor_with_human_output_tests.rs *)
    ui "exec/src/event_processor_with_human_output_tests.rs" External_root "codex_app_server_protocol" "" 1 1 "" "" "codex_app_server_protocol::ItemStartedNotification" 1;
    ui "exec/src/event_processor_with_human_output_tests.rs" External_root "codex_app_server_protocol" "" 2 2 "" "" "codex_app_server_protocol::McpToolCallProgressNotification" 1;
    ui "exec/src/event_processor_with_human_output_tests.rs" External_root "codex_app_server_protocol" "" 3 3 "" "" "codex_app_server_protocol::McpToolCallStatus" 1;
    ui "exec/src/event_processor_with_human_output_tests.rs" External_root "codex_app_server_protocol" "" 4 4 "" "" "codex_app_server_protocol::ServerNotification" 1;
    ui "exec/src/event_processor_with_human_output_tests.rs" External_root "codex_app_server_protocol" "" 5 5 "" "" "codex_app_server_protocol::ThreadItem" 1;
    ui "exec/src/event_processor_with_human_output_tests.rs" External_root "codex_app_server_protocol" "" 6 6 "" "" "codex_app_server_protocol::ThreadItemPayload" 1;
    ui "exec/src/event_processor_with_human_output_tests.rs" External_root "codex_app_server_protocol" "" 7 7 "" "" "codex_app_server_protocol::Turn" 1;
    ui "exec/src/event_processor_with_human_output_tests.rs" External_root "codex_app_server_protocol" "" 8 8 "" "" "codex_app_server_protocol::TurnStatus" 1;
    ui "exec/src/event_processor_with_human_output_tests.rs" External_root "codex_core" "" 9 9 "" "" "codex_core::config::ConfigBuilder" 1;
    ui "exec/src/event_processor_with_human_output_tests.rs" External_root "codex_protocol" "" 10 10 "" "" "codex_protocol::SessionId" 1;
    ui "exec/src/event_processor_with_human_output_tests.rs" External_root "codex_protocol" "" 11 11 "" "" "codex_protocol::ThreadId" 1;
    ui "exec/src/event_processor_with_human_output_tests.rs" External_root "codex_protocol" "" 12 12 "" "" "codex_protocol::models::PermissionProfile" 1;
    ui "exec/src/event_processor_with_human_output_tests.rs" External_root "codex_protocol" "" 13 13 "" "" "codex_protocol::permissions::FileSystemAccessMode" 1;
    ui "exec/src/event_processor_with_human_output_tests.rs" External_root "codex_protocol" "" 14 14 "" "" "codex_protocol::permissions::FileSystemPath" 1;
    ui "exec/src/event_processor_with_human_output_tests.rs" External_root "codex_protocol" "" 15 15 "" "" "codex_protocol::permissions::FileSystemSandboxEntry" 1;
    ui "exec/src/event_processor_with_human_output_tests.rs" External_root "codex_protocol" "" 16 16 "" "" "codex_protocol::permissions::FileSystemSandboxPolicy" 1;
    ui "exec/src/event_processor_with_human_output_tests.rs" External_root "codex_protocol" "" 17 17 "" "" "codex_protocol::permissions::NetworkSandboxPolicy" 1;
    ui "exec/src/event_processor_with_human_output_tests.rs" External_root "codex_protocol" "" 18 18 "" "" "codex_protocol::protocol::AskForApproval" 1;
    ui "exec/src/event_processor_with_human_output_tests.rs" External_root "codex_protocol" "" 19 19 "" "" "codex_protocol::protocol::SessionConfiguredEvent" 1;
    ui "exec/src/event_processor_with_human_output_tests.rs" External_root "codex_utils_absolute_path" "" 20 20 "" "" "codex_utils_absolute_path::test_support::PathBufExt" 1;
    ui "exec/src/event_processor_with_human_output_tests.rs" External_root "codex_utils_absolute_path" "" 21 21 "" "" "codex_utils_absolute_path::test_support::test_path_buf" 1;
    ui "exec/src/event_processor_with_human_output_tests.rs" External_root "codex_utils_path_uri" "" 22 22 "" "" "codex_utils_path_uri::PathUri" 1;
    ui "exec/src/event_processor_with_human_output_tests.rs" External_root "codex_utils_sandbox_summary" "" 23 23 "" "" "codex_utils_sandbox_summary::summarize_permission_profile" 1;
    ui "exec/src/event_processor_with_human_output_tests.rs" External_root "owo_colors" "" 24 24 "" "" "owo_colors::Style" 1;
    ui "exec/src/event_processor_with_human_output_tests.rs" External_root "pretty_assertions" "" 25 25 "" "" "pretty_assertions::assert_eq" 1;
    ui "exec/src/event_processor_with_human_output_tests.rs" Super_root "super" "" 27 27 "" "" "super::EventProcessorWithHumanOutput" 1;
    ui "exec/src/event_processor_with_human_output_tests.rs" Super_root "super" "" 28 28 "" "" "super::config_summary_entries" 1;
    ui "exec/src/event_processor_with_human_output_tests.rs" Super_root "super" "" 29 29 "" "" "super::final_message_from_turn_items" 1;
    ui "exec/src/event_processor_with_human_output_tests.rs" Super_root "super" "" 30 30 "" "" "super::reasoning_text" 1;
    ui "exec/src/event_processor_with_human_output_tests.rs" Super_root "super" "" 31 31 "" "" "super::should_print_final_message_to_stdout" 1;
    ui "exec/src/event_processor_with_human_output_tests.rs" Super_root "super" "" 32 32 "" "" "super::should_print_final_message_to_tty" 1;
    ui "exec/src/event_processor_with_human_output_tests.rs" Crate_root "crate" "" 33 33 "" "" "crate::event_processor::EventProcessor" 1;

    (* exec/src/event_processor_with_jsonl_output_tests.rs *)
    ui "exec/src/event_processor_with_jsonl_output_tests.rs" Super_root "super" "" 1 1 "" "g" "super::*" 1;
    ui "exec/src/event_processor_with_jsonl_output_tests.rs" External_root "pretty_assertions" "" 2 2 "" "" "pretty_assertions::assert_eq" 1;
    ui "exec/src/event_processor_with_jsonl_output_tests.rs" External_root "serde_json" "" 3 3 "" "" "serde_json::json" 1;
    ui "exec/src/event_processor_with_jsonl_output_tests.rs" External_root "tempfile" "" 4 4 "" "" "tempfile::tempdir" 1;

    (* exec/src/lib_tests.rs *)
    ui "exec/src/lib_tests.rs" Super_root "super" "" 1 1 "" "g" "super::*" 1;
    ui "exec/src/lib_tests.rs" External_root "codex_app_server_protocol" "" 2 2 "" "" "codex_app_server_protocol::AuthRecoveryNotification" 1;
    ui "exec/src/lib_tests.rs" External_root "codex_app_server_protocol" "" 3 3 "" "" "codex_app_server_protocol::ThreadItem" 1;
    ui "exec/src/lib_tests.rs" External_root "codex_app_server_protocol" "" 4 4 "" "a" "codex_app_server_protocol::ThreadItemPayload as AppServerThreadItemPayload" 1;
    ui "exec/src/lib_tests.rs" External_root "codex_otel" "" 5 5 "" "" "codex_otel::set_parent_from_w3c_trace_context" 1;
    ui "exec/src/lib_tests.rs" External_root "codex_protocol" "" 6 6 "" "" "codex_protocol::config_types::ApprovalsReviewer" 1;
    ui "exec/src/lib_tests.rs" External_root "codex_protocol" "" 7 7 "" "" "codex_protocol::models::ActivePermissionProfile" 1;
    ui "exec/src/lib_tests.rs" External_root "codex_protocol" "" 8 8 "" "" "codex_protocol::models::BUILT_IN_PERMISSION_PROFILE_WORKSPACE" 1;
    ui "exec/src/lib_tests.rs" External_root "codex_utils_absolute_path" "" 9 9 "" "" "codex_utils_absolute_path::test_support::PathBufExt" 1;
    ui "exec/src/lib_tests.rs" External_root "codex_utils_absolute_path" "" 10 10 "" "" "codex_utils_absolute_path::test_support::test_path_buf" 1;
    ui "exec/src/lib_tests.rs" External_root "opentelemetry" "" 11 11 "" "" "opentelemetry::trace::TraceContextExt" 1;
    ui "exec/src/lib_tests.rs" External_root "opentelemetry" "" 12 12 "" "" "opentelemetry::trace::TraceId" 1;
    ui "exec/src/lib_tests.rs" External_root "opentelemetry" "" 13 13 "" "a" "opentelemetry::trace::TracerProvider as _" 1;
    ui "exec/src/lib_tests.rs" External_root "opentelemetry_sdk" "" 14 14 "" "" "opentelemetry_sdk::trace::SdkTracerProvider" 1;
    ui "exec/src/lib_tests.rs" External_root "pretty_assertions" "" 15 15 "" "" "pretty_assertions::assert_eq" 1;
    ui "exec/src/lib_tests.rs" Std_root "std" "" 16 16 "" "" "std::io" 1;
    ui "exec/src/lib_tests.rs" Std_root "std" "" 17 17 "" "" "std::io::Write" 1;
    ui "exec/src/lib_tests.rs" Std_root "std" "" 18 18 "" "" "std::sync::Arc" 1;
    ui "exec/src/lib_tests.rs" Std_root "std" "" 19 19 "" "" "std::sync::Mutex" 1;
    ui "exec/src/lib_tests.rs" External_root "tempfile" "" 20 20 "" "" "tempfile::tempdir" 1;
    ui "exec/src/lib_tests.rs" External_root "tracing_opentelemetry" "" 21 21 "" "" "tracing_opentelemetry::OpenTelemetrySpanExt" 1;

    (* exec/src/main_tests.rs *)
    ui "exec/src/main_tests.rs" Super_root "super" "" 1 1 "" "g" "super::*" 1;
    ui "exec/src/main_tests.rs" External_root "pretty_assertions" "" 2 2 "" "" "pretty_assertions::assert_eq" 1;

    (* exec/src/remote_tests.rs *)
    ui "exec/src/remote_tests.rs" Super_root "super" "" 3 3 "" "g" "super::*" 1;
    ui "exec/src/remote_tests.rs" External_root "codex_app_server_client" "" 4 4 "" "" "codex_app_server_client::CloudClient" 1;
    ui "exec/src/remote_tests.rs" External_root "codex_app_server_client" "" 5 5 "" "" "codex_app_server_client::CloudOperation" 1;
    ui "exec/src/remote_tests.rs" External_root "pretty_assertions" "" 6 6 "" "" "pretty_assertions::assert_eq" 1;
    ui "exec/src/remote_tests.rs" External_root "serde_json" "" 7 7 "" "" "serde_json::json" 1;
  ]

let kind_count k =
  List.length
    (List.filter (fun i -> i.ui_kind = k) unit_import_items)

let area_count a =
  List.length
    (List.filter
       (fun i -> area_of_file i.ui_file = a)
       unit_import_items)

let has_flag ch i =
  String.fold_left (fun acc c -> acc || c = ch) false i.ui_flags

let count_where p =
  List.length (List.filter p unit_import_items)

let starts_with prefix s =
  String.length s >= String.length prefix
  && String.sub s 0 (String.length prefix) = prefix

let ends_with suffix s =
  String.length s >= String.length suffix
  && String.sub s
       (String.length s - String.length suffix)
       (String.length suffix)
     = suffix

let contains needle s =
  let n = String.length needle and m = String.length s in
  let rec go k =
    k + n <= m && (String.sub s k n = needle || go (k + 1))
  in
  n = 0 || go 0

let distinct_item_files =
  List.sort_uniq String.compare
    (List.map (fun i -> i.ui_file) unit_import_items)

let registry_files =
  List.map
    (fun f -> f.Codex_cli_src_unit_tests.utf_path)
    Codex_cli_src_unit_tests.unit_test_files

let unit_import_goldens_check () =
  [
    ("337 use declarations", List.length unit_import_items = 337);
    ("180 external-root imports", kind_count External_root = 180);
    ("103 super-root imports", kind_count Super_root = 103);
    ("51 std-root imports", kind_count Std_root = 51);
    ("3 crate-root imports", kind_count Crate_root = 3);
    ("no self-root imports", kind_count Self_root = 0);
    ("no extern crate decls", kind_count Extern_crate = 0);
    ("246 cli imports", area_count Cli_import = 246);
    ("66 exec imports", area_count Exec_import = 66);
    ("25 arg0 imports", area_count Arg0_import = 25);
    ( "226 imports in *_tests.rs files",
      count_where (fun i -> ends_with "_tests.rs" i.ui_file)
      = 226 );
    ( "111 imports in inline mod tests",
      count_where
        (fun i -> not (ends_with "_tests.rs" i.ui_file))
      = 111 );
    ( "325 test-scope top-level imports",
      count_where (fun i -> i.ui_parent = "") = 325 );
    ( "12 fn-parented imports",
      count_where (fun i -> starts_with "fn:" i.ui_parent) = 12 );
    ( "5 enclosing fns",
      List.length
        (List.sort_uniq String.compare
           (List.filter_map
              (fun i ->
                if i.ui_parent = "" then None
                else Some (i.ui_file ^ "\x00" ^ i.ui_parent))
              unit_import_items))
      = 5 );
    ( "7 imports in heaviest enclosing fn",
      count_where
        (fun i ->
          i.ui_parent
          = "fn:version_http_probe_decodes_json_and_rejects_invalid_responses")
      = 7 );
    ("3 aliased imports", count_where (has_flag 'a') = 3);
    ( "2 trait imports aliased to underscore",
      count_where (fun i -> ends_with " as _" i.ui_detail) = 2 );
    ("25 glob imports", count_where (has_flag 'g') = 25);
    ( "every glob is super::*",
      List.for_all
        (fun i -> not (has_flag 'g' i) || i.ui_detail = "super::*")
        unit_import_items );
    ("no braced imports", count_where (has_flag 'b') = 0);
    ("no pub imports", count_where (has_flag 'p') = 0);
    ( "337 imported leaves, one per declaration",
      List.fold_left (fun acc i -> acc + i.ui_leaves) 0
        unit_import_items
      = 337
      && List.for_all (fun i -> i.ui_leaves = 1) unit_import_items );
    ( "2 cfg-gated imports, both cfg(windows)",
      count_where (fun i -> i.ui_cfg <> "") = 2
      && count_where (fun i -> i.ui_cfg = "cfg(windows)") = 2 );
    ( "both cfg(windows) imports are arg0 std windows traits",
      List.for_all
        (fun i ->
          i.ui_cfg = ""
          || (area_of_file i.ui_file = Arg0_import
              && starts_with "std::os::windows::" i.ui_detail))
        unit_import_items );
    ("49 files import", List.length distinct_item_files = 49);
    ( "item files equal the round-19 registry exactly",
      distinct_item_files
      = List.sort_uniq String.compare registry_files );
    ( "34 distinct roots",
      List.length
        (List.sort_uniq String.compare
           (List.map (fun i -> i.ui_name) unit_import_items))
      = 34 );
    ( "193 distinct spelled paths",
      List.length
        (List.sort_uniq String.compare
           (List.map (fun i -> i.ui_detail) unit_import_items))
      = 193 );
    ( "103 super imports",
      count_where (fun i -> i.ui_name = "super") = 103 );
    ( "51 std imports",
      count_where (fun i -> i.ui_name = "std") = 51 );
    ( "43 pretty_assertions imports",
      count_where (fun i -> i.ui_name = "pretty_assertions") = 43 );
    ( "43 pretty_assertions::assert_eq imports",
      count_where
        (fun i -> i.ui_detail = "pretty_assertions::assert_eq")
      = 43 );
    ( "25 super::* imports",
      count_where (fun i -> i.ui_detail = "super::*") = 25 );
    ( "6 super::CheckStatus imports",
      count_where (fun i -> i.ui_detail = "super::CheckStatus")
      = 6 );
    ( "32 imports in heaviest file",
      count_where
        (fun i ->
          i.ui_file
          = "exec/src/event_processor_with_human_output_tests.rs")
      = 32 );
    ( "every import is single-line",
      List.for_all
        (fun i -> i.ui_line = i.ui_end_line)
        unit_import_items );
    ( "declaration lines unique per file",
      let keys =
        List.map
          (fun i -> i.ui_file ^ "\x00" ^ string_of_int i.ui_line)
          unit_import_items
      in
      List.length (List.sort_uniq String.compare keys)
      = List.length keys );
    ( "detail starts with root segment",
      List.for_all
        (fun i -> starts_with (i.ui_name ^ "::") i.ui_detail)
        unit_import_items );
    ( "alias flag matches detail",
      List.for_all
        (fun i -> has_flag 'a' i = contains " as " i.ui_detail)
        unit_import_items );
    ( "glob flag matches detail",
      List.for_all
        (fun i -> has_flag 'g' i = ends_with "::*" i.ui_detail)
        unit_import_items );
    ( "braced flag matches detail",
      List.for_all
        (fun i -> has_flag 'b' i = contains "{" i.ui_detail)
        unit_import_items );
    ( "kind matches root segment",
      List.for_all
        (fun i ->
          match i.ui_kind with
          | Super_root -> i.ui_name = "super"
          | Crate_root -> i.ui_name = "crate"
          | Std_root -> i.ui_name = "std"
          | External_root ->
              i.ui_name <> "super" && i.ui_name <> "crate"
              && i.ui_name <> "std" && i.ui_name <> "self"
          | Self_root | Extern_crate -> false)
        unit_import_items );
  ]
