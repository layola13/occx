(* Cli completeness deepening round 22: live-test
   import (use declaration) surface (2026-12-25;
   upstream 52baeae).

   Remaining untranscribed cli surface was 0; rounds
   2 and 4-10, 14-16 and 20 pinned the 424 live
   cases (doctor 18 + integration 270 + exec 136)
   by outcome, failure channel, stimulus, expected
   output, exit status, filesystem fixture, JSON,
   process lifecycle, network, environment,
   configuration and fixture/helper definitions,
   but the dependency wiring every case and helper
   stands on -- the use declarations of all 67
   live-test .rs files (63 round-2 registry files
   + 4 support files) -- was never transcribed.
   This module transcribes it 1:1 in file/line
   order (string/comment/raw-string aware; an
   independent line-anchored grep census reconciles
   exactly, 967 declarations, no duplicates):
   967 use declarations in 64 files, 968 imported
   leaves -- the live suite imports almost strictly
   one leaf per declaration, fully spelled.

   - Roots: External_root 835, Std_root 130 (every
     one std; zero core/alloc), Super_root 2 (the
     pid_namespace_tests super::* glob and
     seatbelt's super::sandbox::
     spawn_command_under_sandbox); zero census
     crate::, self::, extern crate and pub use of
     any visibility -- no live-test file re-exports
     or reaches its own crate root.  45 distinct
     roots: std 130, wiremock 104,
     codex_app_server_protocol 84,
     core_test_support 77, anyhow 68, tokio 67,
     serde_json 53, pretty_assertions 46,
     codex_protocol 39, codex_exec 38,
     app_test_support 35, tempfile 34; the test-
     support crates (core/app/remote_exec) and
     wiremock together outweigh every production
     crate.  341 distinct spelled paths; heaviest
     pretty_assertions::assert_eq 45,
     anyhow::Result 34, tempfile::TempDir 33,
     serde_json::json 29, core_test_support::
     test_codex_exec::test_codex_exec 25.
   - Shapes: braced group exactly 1 (base64::
     {Engine, engine::general_purpose::STANDARD},
     fn-parented inside daemon_startup, the sole
     2-leaf declaration), glob 4 (predicates::
     prelude::* x2, assert_cmd::prelude::*,
     super glob), alias 24 of which 9 are trait
     imports aliased to _ (anyhow::Context as _ x5,
     std::io::{BufRead, Read, Write} as _,
     std::io::Write as _ in worktree) and 15 rename
     (Api*/Exec* protocol disambiguation in
     event_processor_with_json_output x11,
     StdBufReader, WebSocketError, JsonValue,
     BASE64).  Every declaration is single-line;
     path depth 2 segments x575, 3 x377, 4 x11,
     5 x4 (the braced path excluded).
   - Placement: top-level 881, fn-parented 86 in
     17 enclosing fns (integration 46, exec 40;
     doctor and support import only at top level);
     heaviest remote_session_commands_with_
     workload_identity_use_server_auth 19,
     exec_keeps_saved_approval_settings_for_local_
     and_remote and shutdown_flushes_completed_
     turn_and_file_diff 15 each -- fn-local imports
     cluster where a scenario needs a private
     vocabulary.  No mod/impl/trait-parented use.
   - Domains: integration 608 in 38 files, exec
     284 in 22, doctor 40 in 2, support 35 in 2;
     heaviest file exec/tests/event_processor_
     with_json_output.rs 85, then queue.rs 49 and
     exec_server.rs 47.  3 of the 67 files import
     nothing: cli/tests/arg0_dispatch.rs (the sole
     registry file with no use) and the support
     wiring files exec/tests/all.rs and
     exec/tests/suite/mod.rs.  Cfg-gated 21:
     cfg(unix) 11, cfg(target_os = "macos") 6,
     cfg(not(target_os = "windows")) 2,
     cfg(target_os = "linux") 1, cfg(not(unix)) 1.

   Detail is the spelled use tree with whitespace
   normalized; name is the root segment.  Flags:
   a = alias, b = braced group, g = glob (p = pub
   never occurs).  Goldens pin every aggregate,
   the 64 = 62 registry + 2 support file relation
   against the round-2 registry, root/detail
   heavies, parenting, cfg and shape/flag
   agreement.  Nothing here resolves an import;
   correctness replay of the 424 stays with the
   differential loop.

   Reuse: no ococ code carried verbatim and no
   ococ overlap found to register (ococ has no
   codex live-test surface); import data is
   upstream semantics copied 1:1, no link to
   ocaml_opencode_lib.  New-write share: 100%. *)

type import_kind =
  | External_root
  | Std_root
  | Crate_root
  | Super_root
  | Self_root
  | Extern_crate

type import_domain =
  | Doctor_import
  | Integration_import
  | Exec_import
  | Support_import

type live_import_item = {
  li_file : string;
  li_kind : import_kind;
  li_name : string; (* root segment *)
  li_parent : string;
      (* "" = top-level, else "fn:<enclosing fn>" *)
  li_line : int;
  li_end_line : int;
  li_cfg : string; (* cfg gate, "" = ungated *)
  li_flags : string; (* a alias, b braced, g glob *)
  li_detail : string; (* spelled use tree *)
  li_leaves : int;
}

let li file kind name parent line end_line cfg flags detail leaves =
  {
    li_file = file;
    li_kind = kind;
    li_name = name;
    li_parent = parent;
    li_line = line;
    li_end_line = end_line;
    li_cfg = cfg;
    li_flags = flags;
    li_detail = detail;
    li_leaves = leaves;
  }

let support_files =
  [
    "cli/tests/app_server_daemon/support.rs";
    "cli/tests/common/remote_exec.rs";
    "exec/tests/all.rs";
    "exec/tests/suite/mod.rs";
  ]

let domain_of_file file =
  if List.mem file support_files then Support_import
  else if
    file = "cli/tests/doctor_enterprise_network.rs"
    || file = "cli/tests/doctor_path_safety.rs"
  then Doctor_import
  else if String.length file >= 5 && String.sub file 0 5 = "exec/"
  then Exec_import
  else Integration_import

let live_import_items =
  [


    (* cli/tests/app_server.rs *)
    li "cli/tests/app_server.rs" Std_root "std" "" 1 1 "" "" "std::path::Path" 1;
    li "cli/tests/app_server.rs" External_root "anyhow" "" 3 3 "" "" "anyhow::Result" 1;
    li "cli/tests/app_server.rs" External_root "app_test_support" "" 4 4 "" "" "app_test_support::TestAppServer" 1;
    li "cli/tests/app_server.rs" External_root "app_test_support" "" 5 5 "" "" "app_test_support::app_server_json_shutdown_event" 1;
    li "cli/tests/app_server.rs" External_root "codex_app_server_protocol" "" 6 6 "" "" "codex_app_server_protocol::ClientRequest" 1;
    li "cli/tests/app_server.rs" External_root "codex_app_server_protocol" "" 7 7 "" "" "codex_app_server_protocol::ConfigReadParams" 1;
    li "cli/tests/app_server.rs" External_root "codex_app_server_protocol" "" 8 8 "" "" "codex_app_server_protocol::ConfigReadResponse" 1;
    li "cli/tests/app_server.rs" External_root "predicates" "" 9 9 "" "" "predicates::str::contains" 1;
    li "cli/tests/app_server.rs" External_root "pretty_assertions" "" 10 10 "" "" "pretty_assertions::assert_eq" 1;
    li "cli/tests/app_server.rs" External_root "serde_json" "" 11 11 "" "" "serde_json::json" 1;
    li "cli/tests/app_server.rs" External_root "tempfile" "" 12 12 "" "" "tempfile::TempDir" 1;
    li "cli/tests/app_server.rs" External_root "sqlx" "fn:print_startup_config_is_independent_of_a_locked_history_database" 583 583 "" "" "sqlx::Executor" 1;
    li "cli/tests/app_server.rs" Std_root "std" "fn:print_startup_config_is_independent_of_a_locked_history_database" 584 584 "" "" "std::time::Duration" 1;
    li "cli/tests/app_server.rs" External_root "tokio" "fn:print_startup_config_is_independent_of_a_locked_history_database" 585 585 "" "" "tokio::process::Command" 1;
    li "cli/tests/app_server.rs" External_root "tokio" "fn:print_startup_config_is_independent_of_a_locked_history_database" 586 586 "" "" "tokio::time::timeout" 1;

    (* cli/tests/app_server_daemon.rs *)
    li "cli/tests/app_server_daemon.rs" External_root "support" "" 7 7 "" "" "support::TestDaemon" 1;
    li "cli/tests/app_server_daemon.rs" External_root "support" "" 8 8 "" "" "support::signal" 1;
    li "cli/tests/app_server_daemon.rs" External_root "support" "" 9 9 "" "" "support::wait_for_exit" 1;
    li "cli/tests/app_server_daemon.rs" Std_root "std" "" 11 11 "" "" "std::process::Command" 1;
    li "cli/tests/app_server_daemon.rs" Std_root "std" "" 12 12 "" "" "std::process::Stdio" 1;
    li "cli/tests/app_server_daemon.rs" Std_root "std" "" 13 13 "" "" "std::time::Duration" 1;
    li "cli/tests/app_server_daemon.rs" Std_root "std" "" 14 14 "" "" "std::time::Instant" 1;
    li "cli/tests/app_server_daemon.rs" External_root "anyhow" "" 16 16 "" "" "anyhow::Context" 1;
    li "cli/tests/app_server_daemon.rs" External_root "anyhow" "" 17 17 "" "" "anyhow::Result" 1;
    li "cli/tests/app_server_daemon.rs" External_root "anyhow" "" 18 18 "" "" "anyhow::ensure" 1;
    li "cli/tests/app_server_daemon.rs" External_root "pretty_assertions" "" 19 19 "" "" "pretty_assertions::assert_eq" 1;
    li "cli/tests/app_server_daemon.rs" External_root "serde_json" "" 20 20 "" "" "serde_json::Value" 1;

    (* cli/tests/app_server_daemon/package.rs *)
    li "cli/tests/app_server_daemon/package.rs" External_root "anyhow" "" 7 7 "" "" "anyhow::Context" 1;
    li "cli/tests/app_server_daemon/package.rs" External_root "anyhow" "" 8 8 "" "" "anyhow::Result" 1;
    li "cli/tests/app_server_daemon/package.rs" External_root "anyhow" "" 9 9 "" "" "anyhow::ensure" 1;
    li "cli/tests/app_server_daemon/package.rs" External_root "pretty_assertions" "" 10 10 "" "" "pretty_assertions::assert_eq" 1;
    li "cli/tests/app_server_daemon/package.rs" External_root "serde_json" "" 11 11 "" "" "serde_json::Value" 1;
    li "cli/tests/app_server_daemon/package.rs" External_root "support" "" 12 12 "" "" "support::TestDaemon" 1;
    li "cli/tests/app_server_daemon/package.rs" External_root "support" "" 13 13 "" "" "support::wait_for_exit" 1;

    (* cli/tests/app_server_daemon/support.rs *)
    li "cli/tests/app_server_daemon/support.rs" Std_root "std" "" 4 4 "" "" "std::path::PathBuf" 1;
    li "cli/tests/app_server_daemon/support.rs" Std_root "std" "" 5 5 "" "" "std::process::Child" 1;
    li "cli/tests/app_server_daemon/support.rs" Std_root "std" "" 6 6 "" "" "std::process::Command" 1;
    li "cli/tests/app_server_daemon/support.rs" Std_root "std" "" 7 7 "" "" "std::time::Duration" 1;
    li "cli/tests/app_server_daemon/support.rs" Std_root "std" "" 8 8 "" "" "std::time::Instant" 1;
    li "cli/tests/app_server_daemon/support.rs" External_root "anyhow" "" 10 10 "" "" "anyhow::Context" 1;
    li "cli/tests/app_server_daemon/support.rs" External_root "anyhow" "" 11 11 "" "" "anyhow::Result" 1;
    li "cli/tests/app_server_daemon/support.rs" External_root "anyhow" "" 12 12 "" "" "anyhow::ensure" 1;
    li "cli/tests/app_server_daemon/support.rs" External_root "codex_utils_cargo_bin" "" 13 13 "" "" "codex_utils_cargo_bin::copy_executable" 1;
    li "cli/tests/app_server_daemon/support.rs" External_root "serde_json" "" 14 14 "" "" "serde_json::Value" 1;
    li "cli/tests/app_server_daemon/support.rs" External_root "tempfile" "" 15 15 "" "" "tempfile::TempDir" 1;

    (* cli/tests/app_server_daemon_windows.rs *)
    li "cli/tests/app_server_daemon_windows.rs" External_root "anyhow" "" 4 4 "" "" "anyhow::Result" 1;
    li "cli/tests/app_server_daemon_windows.rs" External_root "anyhow" "" 5 5 "" "" "anyhow::ensure" 1;
    li "cli/tests/app_server_daemon_windows.rs" External_root "codex_utils_cargo_bin" "" 6 6 "" "" "codex_utils_cargo_bin::copy_executable" 1;
    li "cli/tests/app_server_daemon_windows.rs" External_root "pretty_assertions" "" 7 7 "" "" "pretty_assertions::assert_eq" 1;
    li "cli/tests/app_server_daemon_windows.rs" External_root "serde_json" "" 8 8 "" "" "serde_json::Value" 1;
    li "cli/tests/app_server_daemon_windows.rs" External_root "sha2" "" 9 9 "" "" "sha2::Digest" 1;
    li "cli/tests/app_server_daemon_windows.rs" External_root "sha2" "" 10 10 "" "" "sha2::Sha256" 1;
    li "cli/tests/app_server_daemon_windows.rs" Std_root "std" "" 11 11 "" "" "std::process::Command" 1;

    (* cli/tests/app_server_proxy.rs *)
    li "cli/tests/app_server_proxy.rs" Std_root "std" "" 1 1 "" "" "std::io::ErrorKind" 1;
    li "cli/tests/app_server_proxy.rs" External_root "anyhow" "" 3 3 "" "" "anyhow::Context" 1;
    li "cli/tests/app_server_proxy.rs" External_root "codex_uds" "" 4 4 "" "" "codex_uds::UnixListener" 1;
    li "cli/tests/app_server_proxy.rs" External_root "pretty_assertions" "" 5 5 "" "" "pretty_assertions::assert_eq" 1;
    li "cli/tests/app_server_proxy.rs" External_root "tokio" "" 6 6 "" "" "tokio::io::AsyncReadExt" 1;
    li "cli/tests/app_server_proxy.rs" External_root "tokio" "" 7 7 "" "" "tokio::io::AsyncWriteExt" 1;
    li "cli/tests/app_server_proxy.rs" External_root "tokio" "" 8 8 "" "" "tokio::process::Command" 1;

    (* cli/tests/cloud_config.rs *)
    li "cli/tests/cloud_config.rs" Std_root "std" "" 1 1 "" "" "std::process::Output" 1;
    li "cli/tests/cloud_config.rs" Std_root "std" "" 2 2 "" "" "std::process::Stdio" 1;
    li "cli/tests/cloud_config.rs" Std_root "std" "" 3 3 "" "" "std::time::Duration" 1;
    li "cli/tests/cloud_config.rs" External_root "anyhow" "" 5 5 "" "" "anyhow::Context" 1;
    li "cli/tests/cloud_config.rs" External_root "anyhow" "" 6 6 "" "" "anyhow::Result" 1;
    li "cli/tests/cloud_config.rs" External_root "anyhow" "" 7 7 "" "" "anyhow::ensure" 1;
    li "cli/tests/cloud_config.rs" External_root "app_test_support" "" 8 8 "" "" "app_test_support::ChatGptAuthFixture" 1;
    li "cli/tests/cloud_config.rs" External_root "app_test_support" "" 9 9 "" "" "app_test_support::ChatGptIdTokenClaims" 1;
    li "cli/tests/cloud_config.rs" External_root "app_test_support" "" 10 10 "" "" "app_test_support::encode_id_token" 1;
    li "cli/tests/cloud_config.rs" External_root "app_test_support" "" 11 11 "" "" "app_test_support::write_chatgpt_auth" 1;
    li "cli/tests/cloud_config.rs" External_root "codex_cloud_config" "" 12 12 "" "" "codex_cloud_config::managed_config_bundle_loader_for_auth" 1;
    li "cli/tests/cloud_config.rs" External_root "codex_config" "" 13 13 "" "" "codex_config::ConfigLoadOptions" 1;
    li "cli/tests/cloud_config.rs" External_root "codex_config" "" 14 14 "" "" "codex_config::test_support::CloudConfigBundleFixture" 1;
    li "cli/tests/cloud_config.rs" External_root "codex_config" "" 15 15 "" "" "codex_config::types::AuthCredentialsStoreMode" 1;
    li "cli/tests/cloud_config.rs" External_root "codex_core" "" 16 16 "" "" "codex_core::config::ConfigBuilder" 1;
    li "cli/tests/cloud_config.rs" External_root "codex_core" "" 17 17 "" "" "codex_core::config::load_config_toml_with_layer_stack" 1;
    li "cli/tests/cloud_config.rs" External_root "codex_core" "" 18 18 "" "" "codex_core::config::load_global_mcp_servers" 1;
    li "cli/tests/cloud_config.rs" External_root "codex_core_plugins" "" 19 19 "" "" "codex_core_plugins::installed_marketplaces::marketplace_install_root" 1;
    li "cli/tests/cloud_config.rs" External_root "codex_login" "" 20 20 "" "" "codex_login::CodexAuth" 1;
    li "cli/tests/cloud_config.rs" External_root "codex_login" "" 21 21 "" "" "codex_login::test_support::transport_default_auth_route_config" 1;
    li "cli/tests/cloud_config.rs" External_root "codex_protocol" "" 22 22 "" "" "codex_protocol::account::PlanType" 1;
    li "cli/tests/cloud_config.rs" External_root "codex_utils_absolute_path" "" 23 23 "" "" "codex_utils_absolute_path::AbsolutePathBuf" 1;
    li "cli/tests/cloud_config.rs" External_root "core_test_support" "" 24 24 "" "" "core_test_support::runtime_auth::PROBE_SERVER" 1;
    li "cli/tests/cloud_config.rs" External_root "core_test_support" "" 25 25 "" "" "core_test_support::runtime_auth::run_harness_through_proxy" 1;
    li "cli/tests/cloud_config.rs" External_root "pretty_assertions" "" 26 26 "" "" "pretty_assertions::assert_eq" 1;
    li "cli/tests/cloud_config.rs" External_root "serde_json" "" 27 27 "" "" "serde_json::Value" 1;
    li "cli/tests/cloud_config.rs" External_root "serde_json" "" 28 28 "" "" "serde_json::json" 1;
    li "cli/tests/cloud_config.rs" External_root "tempfile" "" 29 29 "" "" "tempfile::TempDir" 1;
    li "cli/tests/cloud_config.rs" External_root "tokio" "" 30 30 "" "" "tokio::io::AsyncBufReadExt" 1;
    li "cli/tests/cloud_config.rs" External_root "tokio" "" 31 31 "" "" "tokio::io::AsyncWriteExt" 1;
    li "cli/tests/cloud_config.rs" External_root "tokio" "" 32 32 "" "" "tokio::io::BufReader" 1;
    li "cli/tests/cloud_config.rs" External_root "tokio" "" 33 33 "" "" "tokio::net::TcpStream" 1;
    li "cli/tests/cloud_config.rs" External_root "tokio" "" 34 34 "" "" "tokio::process::Command" 1;
    li "cli/tests/cloud_config.rs" External_root "tokio" "" 35 35 "" "" "tokio::time::timeout" 1;
    li "cli/tests/cloud_config.rs" External_root "url" "" 36 36 "" "" "url::Url" 1;
    li "cli/tests/cloud_config.rs" External_root "wiremock" "" 37 37 "" "" "wiremock::Mock" 1;
    li "cli/tests/cloud_config.rs" External_root "wiremock" "" 38 38 "" "" "wiremock::MockServer" 1;
    li "cli/tests/cloud_config.rs" External_root "wiremock" "" 39 39 "" "" "wiremock::ResponseTemplate" 1;
    li "cli/tests/cloud_config.rs" External_root "wiremock" "" 40 40 "" "" "wiremock::matchers::body_string_contains" 1;
    li "cli/tests/cloud_config.rs" External_root "wiremock" "" 41 41 "" "" "wiremock::matchers::header" 1;
    li "cli/tests/cloud_config.rs" External_root "wiremock" "" 42 42 "" "" "wiremock::matchers::method" 1;
    li "cli/tests/cloud_config.rs" External_root "wiremock" "" 43 43 "" "" "wiremock::matchers::path" 1;

    (* cli/tests/common/remote_exec.rs *)
    li "cli/tests/common/remote_exec.rs" External_root "anyhow" "" 3 3 "" "" "anyhow::Result" 1;
    li "cli/tests/common/remote_exec.rs" External_root "app_test_support" "" 4 4 "" "" "app_test_support::MockResponsesConfig" 1;
    li "cli/tests/common/remote_exec.rs" External_root "app_test_support" "" 5 5 "" "" "app_test_support::TestAppServer" 1;
    li "cli/tests/common/remote_exec.rs" External_root "app_test_support" "" 6 6 "" "" "app_test_support::create_final_assistant_message_sse_response" 1;
    li "cli/tests/common/remote_exec.rs" External_root "codex_app_server_client" "" 7 7 "" "" "codex_app_server_client::DEFAULT_IN_PROCESS_CHANNEL_CAPACITY" 1;
    li "cli/tests/common/remote_exec.rs" External_root "codex_app_server_client" "" 8 8 "" "" "codex_app_server_client::RemoteAppServerClient" 1;
    li "cli/tests/common/remote_exec.rs" External_root "codex_app_server_client" "" 9 9 "" "" "codex_app_server_client::RemoteAppServerConnectArgs" 1;
    li "cli/tests/common/remote_exec.rs" External_root "codex_app_server_client" "" 10 10 "" "" "codex_app_server_client::RemoteAppServerEndpoint" 1;
    li "cli/tests/common/remote_exec.rs" External_root "codex_app_server_protocol" "" 11 11 "" "" "codex_app_server_protocol::ClientRequest" 1;
    li "cli/tests/common/remote_exec.rs" External_root "codex_app_server_protocol" "" 12 12 "" "" "codex_app_server_protocol::RequestId" 1;
    li "cli/tests/common/remote_exec.rs" External_root "codex_app_server_protocol" "" 13 13 "" "" "codex_app_server_protocol::ThreadStartParams" 1;
    li "cli/tests/common/remote_exec.rs" External_root "codex_app_server_protocol" "" 14 14 "" "" "codex_app_server_protocol::ThreadStartResponse" 1;
    li "cli/tests/common/remote_exec.rs" External_root "core_test_support" "" 15 15 "" "" "core_test_support::responses" 1;
    li "cli/tests/common/remote_exec.rs" Std_root "std" "" 16 16 "" "" "std::path::Path" 1;
    li "cli/tests/common/remote_exec.rs" Std_root "std" "" 17 17 "" "" "std::path::PathBuf" 1;
    li "cli/tests/common/remote_exec.rs" Std_root "std" "" 18 18 "" "" "std::time::Duration" 1;
    li "cli/tests/common/remote_exec.rs" External_root "tempfile" "" 19 19 "" "" "tempfile::TempDir" 1;
    li "cli/tests/common/remote_exec.rs" External_root "tokio" "" 20 20 "" "" "tokio::process::Command" 1;
    li "cli/tests/common/remote_exec.rs" External_root "tokio" "" 21 21 "" "" "tokio::time::timeout" 1;
    li "cli/tests/common/remote_exec.rs" External_root "wiremock" "" 22 22 "" "" "wiremock::Mock" 1;
    li "cli/tests/common/remote_exec.rs" External_root "wiremock" "" 23 23 "" "" "wiremock::MockGuard" 1;
    li "cli/tests/common/remote_exec.rs" External_root "wiremock" "" 24 24 "" "" "wiremock::MockServer" 1;
    li "cli/tests/common/remote_exec.rs" External_root "wiremock" "" 25 25 "" "" "wiremock::matchers::method" 1;
    li "cli/tests/common/remote_exec.rs" External_root "wiremock" "" 26 26 "" "" "wiremock::matchers::path" 1;

    (* cli/tests/daemon_startup.rs *)
    li "cli/tests/daemon_startup.rs" External_root "anyhow" "" 3 3 "" "a" "anyhow::Context as _" 1;
    li "cli/tests/daemon_startup.rs" External_root "anyhow" "" 4 4 "" "" "anyhow::Result" 1;
    li "cli/tests/daemon_startup.rs" External_root "anyhow" "" 5 5 "" "" "anyhow::ensure" 1;
    li "cli/tests/daemon_startup.rs" External_root "codex_protocol" "" 6 6 "" "" "codex_protocol::config_types::WebSearchMode" 1;
    li "cli/tests/daemon_startup.rs" External_root "pretty_assertions" "" 7 7 "" "" "pretty_assertions::assert_eq" 1;
    li "cli/tests/daemon_startup.rs" Std_root "std" "" 8 8 "" "" "std::collections::VecDeque" 1;
    li "cli/tests/daemon_startup.rs" Std_root "std" "" 9 9 "" "" "std::fs" 1;
    li "cli/tests/daemon_startup.rs" Std_root "std" "" 10 10 "" "" "std::process::Command" 1;
    li "cli/tests/daemon_startup.rs" Std_root "std" "" 11 11 "" "" "std::time::Duration" 1;
    li "cli/tests/daemon_startup.rs" External_root "base64" "fn:daemon_startup" 827 827 "" "b" "base64::{Engine, engine::general_purpose::STANDARD}" 2;
    li "cli/tests/daemon_startup.rs" External_root "sha2" "fn:daemon_startup" 828 828 "" "" "sha2::Digest" 1;

    (* cli/tests/daemon_telemetry.rs *)
    li "cli/tests/daemon_telemetry.rs" External_root "anyhow" "" 3 3 "" "a" "anyhow::Context as _" 1;
    li "cli/tests/daemon_telemetry.rs" External_root "pretty_assertions" "" 4 4 "" "" "pretty_assertions::assert_eq" 1;
    li "cli/tests/daemon_telemetry.rs" External_root "serde_json" "" 5 5 "" "" "serde_json::Value" 1;
    li "cli/tests/daemon_telemetry.rs" External_root "wiremock" "" 6 6 "" "" "wiremock::Mock" 1;
    li "cli/tests/daemon_telemetry.rs" External_root "wiremock" "" 7 7 "" "" "wiremock::MockServer" 1;
    li "cli/tests/daemon_telemetry.rs" External_root "wiremock" "" 8 8 "" "" "wiremock::ResponseTemplate" 1;

    (* cli/tests/debug_clear_memories.rs *)
    li "cli/tests/debug_clear_memories.rs" Std_root "std" "" 1 1 "" "" "std::path::Path" 1;
    li "cli/tests/debug_clear_memories.rs" External_root "anyhow" "" 3 3 "" "" "anyhow::Result" 1;
    li "cli/tests/debug_clear_memories.rs" External_root "codex_state" "" 4 4 "" "" "codex_state::StateRuntime" 1;
    li "cli/tests/debug_clear_memories.rs" External_root "codex_utils_absolute_path" "" 5 5 "" "" "codex_utils_absolute_path::test_support::PathExt" 1;
    li "cli/tests/debug_clear_memories.rs" External_root "predicates" "" 6 6 "" "" "predicates::str::contains" 1;
    li "cli/tests/debug_clear_memories.rs" External_root "tempfile" "" 7 7 "" "" "tempfile::TempDir" 1;

    (* cli/tests/debug_models.rs *)
    li "cli/tests/debug_models.rs" Std_root "std" "" 1 1 "" "" "std::path::Path" 1;
    li "cli/tests/debug_models.rs" External_root "anyhow" "" 3 3 "" "" "anyhow::Result" 1;
    li "cli/tests/debug_models.rs" External_root "tempfile" "" 4 4 "" "" "tempfile::TempDir" 1;

    (* cli/tests/delete.rs *)
    li "cli/tests/delete.rs" External_root "predicates" "" 1 1 "" "g" "predicates::prelude::*" 1;

    (* cli/tests/doctor_enterprise_network.rs *)
    li "cli/tests/doctor_enterprise_network.rs" Std_root "std" "" 2 2 "cfg(target_os = \"macos\")" "" "std::path::Path" 1;
    li "cli/tests/doctor_enterprise_network.rs" Std_root "std" "" 3 3 "" "" "std::process::Command" 1;
    li "cli/tests/doctor_enterprise_network.rs" Std_root "std" "" 4 4 "" "" "std::process::Stdio" 1;
    li "cli/tests/doctor_enterprise_network.rs" External_root "anyhow" "" 6 6 "" "a" "anyhow::Context as _" 1;
    li "cli/tests/doctor_enterprise_network.rs" External_root "anyhow" "" 7 7 "" "" "anyhow::Result" 1;
    li "cli/tests/doctor_enterprise_network.rs" External_root "app_test_support" "" 8 8 "" "" "app_test_support::ChatGptAuthFixture" 1;
    li "cli/tests/doctor_enterprise_network.rs" External_root "app_test_support" "" 9 9 "" "" "app_test_support::write_chatgpt_auth" 1;
    li "cli/tests/doctor_enterprise_network.rs" External_root "codex_config" "" 10 10 "" "" "codex_config::types::AuthCredentialsStoreMode" 1;
    li "cli/tests/doctor_enterprise_network.rs" External_root "codex_state" "" 11 11 "" "" "codex_state::SqliteConfig" 1;
    li "cli/tests/doctor_enterprise_network.rs" External_root "codex_utils_absolute_path" "" 12 12 "" "" "codex_utils_absolute_path::AbsolutePathBuf" 1;
    li "cli/tests/doctor_enterprise_network.rs" External_root "pretty_assertions" "" 13 13 "" "" "pretty_assertions::assert_eq" 1;
    li "cli/tests/doctor_enterprise_network.rs" External_root "regex_lite" "" 14 14 "" "" "regex_lite::Regex" 1;
    li "cli/tests/doctor_enterprise_network.rs" External_root "serde_json" "" 15 15 "" "" "serde_json::Value" 1;
    li "cli/tests/doctor_enterprise_network.rs" External_root "serde_json" "" 16 16 "" "" "serde_json::json" 1;
    li "cli/tests/doctor_enterprise_network.rs" External_root "tempfile" "" 17 17 "" "" "tempfile::TempDir" 1;
    li "cli/tests/doctor_enterprise_network.rs" External_root "wiremock" "" 18 18 "" "" "wiremock::Mock" 1;
    li "cli/tests/doctor_enterprise_network.rs" External_root "wiremock" "" 19 19 "" "" "wiremock::MockServer" 1;
    li "cli/tests/doctor_enterprise_network.rs" External_root "wiremock" "" 20 20 "" "" "wiremock::ResponseTemplate" 1;
    li "cli/tests/doctor_enterprise_network.rs" External_root "wiremock" "" 21 21 "" "" "wiremock::matchers::method" 1;
    li "cli/tests/doctor_enterprise_network.rs" External_root "wiremock" "" 22 22 "" "" "wiremock::matchers::path" 1;

    (* cli/tests/doctor_path_safety.rs *)
    li "cli/tests/doctor_path_safety.rs" Std_root "std" "" 3 3 "" "" "std::ffi::OsString" 1;
    li "cli/tests/doctor_path_safety.rs" Std_root "std" "" 4 4 "" "" "std::path::PathBuf" 1;
    li "cli/tests/doctor_path_safety.rs" Std_root "std" "" 5 5 "" "" "std::time::Duration" 1;
    li "cli/tests/doctor_path_safety.rs" External_root "anyhow" "" 8 8 "cfg(unix)" "" "anyhow::Context" 1;
    li "cli/tests/doctor_path_safety.rs" External_root "anyhow" "" 9 9 "" "" "anyhow::Result" 1;
    li "cli/tests/doctor_path_safety.rs" External_root "app_test_support" "" 10 10 "" "" "app_test_support::TestAppServer" 1;
    li "cli/tests/doctor_path_safety.rs" External_root "codex_app_server_protocol" "" 11 11 "" "" "codex_app_server_protocol::RequestId" 1;
    li "cli/tests/doctor_path_safety.rs" External_root "codex_config" "" 12 12 "" "" "codex_config::loader::project_trust_key" 1;
    li "cli/tests/doctor_path_safety.rs" External_root "codex_state" "" 13 13 "" "" "codex_state::SqliteConfig" 1;
    li "cli/tests/doctor_path_safety.rs" External_root "codex_utils_absolute_path" "" 14 14 "" "" "codex_utils_absolute_path::AbsolutePathBuf" 1;
    li "cli/tests/doctor_path_safety.rs" External_root "codex_utils_cargo_bin" "" 15 15 "" "" "codex_utils_cargo_bin::copy_executable" 1;
    li "cli/tests/doctor_path_safety.rs" External_root "pretty_assertions" "" 16 16 "" "" "pretty_assertions::assert_eq" 1;
    li "cli/tests/doctor_path_safety.rs" External_root "serde_json" "" 17 17 "" "" "serde_json::Value" 1;
    li "cli/tests/doctor_path_safety.rs" External_root "serde_json" "" 18 18 "" "" "serde_json::json" 1;
    li "cli/tests/doctor_path_safety.rs" External_root "tempfile" "" 19 19 "" "" "tempfile::TempDir" 1;
    li "cli/tests/doctor_path_safety.rs" External_root "tokio" "" 20 20 "" "" "tokio::io::AsyncBufReadExt" 1;
    li "cli/tests/doctor_path_safety.rs" External_root "tokio" "" 21 21 "" "" "tokio::io::AsyncWriteExt" 1;
    li "cli/tests/doctor_path_safety.rs" External_root "tokio" "" 22 22 "" "" "tokio::io::BufReader" 1;
    li "cli/tests/doctor_path_safety.rs" External_root "tokio" "" 23 23 "" "" "tokio::net::TcpListener" 1;
    li "cli/tests/doctor_path_safety.rs" External_root "tokio" "" 24 24 "" "" "tokio::time::timeout" 1;

    (* cli/tests/exec_mcp_shutdown.rs *)
    li "cli/tests/exec_mcp_shutdown.rs" External_root "anyhow" "" 4 4 "" "" "anyhow::Context" 1;
    li "cli/tests/exec_mcp_shutdown.rs" External_root "app_test_support" "" 5 5 "" "" "app_test_support::MockResponsesConfig" 1;
    li "cli/tests/exec_mcp_shutdown.rs" External_root "codex_features" "" 6 6 "" "" "codex_features::Feature" 1;
    li "cli/tests/exec_mcp_shutdown.rs" External_root "core_test_support" "" 7 7 "" "" "core_test_support::responses" 1;
    li "cli/tests/exec_mcp_shutdown.rs" External_root "pretty_assertions" "" 8 8 "" "" "pretty_assertions::assert_eq" 1;
    li "cli/tests/exec_mcp_shutdown.rs" Std_root "std" "" 9 9 "" "" "std::time::Duration" 1;
    li "cli/tests/exec_mcp_shutdown.rs" External_root "tokio" "" 10 10 "" "" "tokio::io::AsyncReadExt" 1;
    li "cli/tests/exec_mcp_shutdown.rs" External_root "tokio" "" 11 11 "" "" "tokio::net::TcpListener" 1;
    li "cli/tests/exec_mcp_shutdown.rs" External_root "tokio" "" 12 12 "" "" "tokio::time::timeout" 1;

    (* cli/tests/exec_server.rs *)
    li "cli/tests/exec_server.rs" Std_root "std" "" 8 8 "" "" "std::collections::HashMap" 1;
    li "cli/tests/exec_server.rs" Std_root "std" "" 10 10 "cfg(unix)" "a" "std::io::BufRead as _" 1;
    li "cli/tests/exec_server.rs" Std_root "std" "" 12 12 "cfg(unix)" "a" "std::io::BufReader as StdBufReader" 1;
    li "cli/tests/exec_server.rs" Std_root "std" "" 14 14 "cfg(unix)" "a" "std::io::Read as _" 1;
    li "cli/tests/exec_server.rs" Std_root "std" "" 16 16 "cfg(unix)" "a" "std::io::Write as _" 1;
    li "cli/tests/exec_server.rs" Std_root "std" "" 18 18 "cfg(unix)" "" "std::net::TcpStream" 1;
    li "cli/tests/exec_server.rs" Std_root "std" "" 19 19 "" "" "std::path::Path" 1;
    li "cli/tests/exec_server.rs" Std_root "std" "" 20 20 "" "" "std::process::Stdio" 1;
    li "cli/tests/exec_server.rs" Std_root "std" "" 22 22 "cfg(unix)" "" "std::thread" 1;
    li "cli/tests/exec_server.rs" Std_root "std" "" 23 23 "" "" "std::time::Duration" 1;
    li "cli/tests/exec_server.rs" Std_root "std" "" 25 25 "cfg(unix)" "" "std::time::Instant" 1;
    li "cli/tests/exec_server.rs" External_root "anyhow" "" 27 27 "" "" "anyhow::Context" 1;
    li "cli/tests/exec_server.rs" External_root "anyhow" "" 28 28 "" "" "anyhow::Result" 1;
    li "cli/tests/exec_server.rs" External_root "codex_exec_server" "" 29 29 "" "" "codex_exec_server::EnvironmentInfo" 1;
    li "cli/tests/exec_server.rs" External_root "codex_exec_server" "" 30 30 "" "" "codex_exec_server::ExecParams" 1;
    li "cli/tests/exec_server.rs" External_root "codex_exec_server" "" 31 31 "" "" "codex_exec_server::ExecServerClient" 1;
    li "cli/tests/exec_server.rs" External_root "codex_exec_server" "" 32 32 "" "" "codex_exec_server::NoiseChannelIdentity" 1;
    li "cli/tests/exec_server.rs" External_root "codex_exec_server" "" 33 33 "" "" "codex_exec_server::NoiseChannelPublicKey" 1;
    li "cli/tests/exec_server.rs" External_root "codex_exec_server" "" 34 34 "" "" "codex_exec_server::NoiseRendezvousConnectArgs" 1;
    li "cli/tests/exec_server.rs" External_root "codex_exec_server" "" 35 35 "" "" "codex_exec_server::NoiseRendezvousConnectBundle" 1;
    li "cli/tests/exec_server.rs" External_root "codex_exec_server" "" 36 36 "" "" "codex_exec_server::ProcessId" 1;
    li "cli/tests/exec_server.rs" External_root "codex_http_client" "" 37 37 "" "" "codex_http_client::HttpClientFactory" 1;
    li "cli/tests/exec_server.rs" External_root "codex_http_client" "" 38 38 "" "" "codex_http_client::OutboundProxyPolicy" 1;
    li "cli/tests/exec_server.rs" External_root "codex_utils_cargo_bin" "" 39 39 "" "" "codex_utils_cargo_bin::copy_executable" 1;
    li "cli/tests/exec_server.rs" External_root "codex_utils_path_uri" "" 40 40 "" "" "codex_utils_path_uri::PathUri" 1;
    li "cli/tests/exec_server.rs" External_root "futures" "" 41 41 "" "" "futures::SinkExt" 1;
    li "cli/tests/exec_server.rs" External_root "futures" "" 42 42 "" "" "futures::StreamExt" 1;
    li "cli/tests/exec_server.rs" External_root "predicates" "" 43 43 "" "" "predicates::prelude::PredicateBooleanExt" 1;
    li "cli/tests/exec_server.rs" External_root "predicates" "" 44 44 "" "" "predicates::str::contains" 1;
    li "cli/tests/exec_server.rs" External_root "pretty_assertions" "" 45 45 "" "" "pretty_assertions::assert_eq" 1;
    li "cli/tests/exec_server.rs" External_root "tempfile" "" 46 46 "" "" "tempfile::TempDir" 1;
    li "cli/tests/exec_server.rs" External_root "tokio" "" 47 47 "" "" "tokio::io::AsyncBufReadExt" 1;
    li "cli/tests/exec_server.rs" External_root "tokio" "" 48 48 "" "" "tokio::io::AsyncReadExt" 1;
    li "cli/tests/exec_server.rs" External_root "tokio" "" 49 49 "" "" "tokio::io::AsyncWriteExt" 1;
    li "cli/tests/exec_server.rs" External_root "tokio" "" 50 50 "" "" "tokio::io::BufReader" 1;
    li "cli/tests/exec_server.rs" External_root "tokio" "" 51 51 "" "" "tokio::net::TcpListener" 1;
    li "cli/tests/exec_server.rs" External_root "tokio_tungstenite" "" 52 52 "" "" "tokio_tungstenite::WebSocketStream" 1;
    li "cli/tests/exec_server.rs" External_root "tokio_tungstenite" "" 53 53 "" "" "tokio_tungstenite::accept_async" 1;
    li "cli/tests/exec_server.rs" External_root "tokio_tungstenite" "" 54 54 "" "" "tokio_tungstenite::accept_hdr_async" 1;
    li "cli/tests/exec_server.rs" External_root "tokio_tungstenite" "" 55 55 "" "" "tokio_tungstenite::tungstenite::handshake::server::Request" 1;
    li "cli/tests/exec_server.rs" External_root "tokio_tungstenite" "" 56 56 "" "" "tokio_tungstenite::tungstenite::handshake::server::Response" 1;
    li "cli/tests/exec_server.rs" External_root "wiremock" "" 57 57 "" "" "wiremock::Mock" 1;
    li "cli/tests/exec_server.rs" External_root "wiremock" "" 58 58 "" "" "wiremock::MockServer" 1;
    li "cli/tests/exec_server.rs" External_root "wiremock" "" 59 59 "" "" "wiremock::ResponseTemplate" 1;
    li "cli/tests/exec_server.rs" External_root "wiremock" "" 60 60 "" "" "wiremock::matchers::header" 1;
    li "cli/tests/exec_server.rs" External_root "wiremock" "" 61 61 "" "" "wiremock::matchers::method" 1;
    li "cli/tests/exec_server.rs" External_root "wiremock" "" 62 62 "" "" "wiremock::matchers::path" 1;

    (* cli/tests/exec_server/auth_refresh_tests.rs *)
    li "cli/tests/exec_server/auth_refresh_tests.rs" Std_root "std" "" 3 3 "" "" "std::process::Stdio" 1;
    li "cli/tests/exec_server/auth_refresh_tests.rs" External_root "anyhow" "" 5 5 "" "" "anyhow::Result" 1;
    li "cli/tests/exec_server/auth_refresh_tests.rs" External_root "app_test_support" "" 6 6 "" "" "app_test_support::ChatGptAuthFixture" 1;
    li "cli/tests/exec_server/auth_refresh_tests.rs" External_root "app_test_support" "" 7 7 "" "" "app_test_support::write_chatgpt_auth" 1;
    li "cli/tests/exec_server/auth_refresh_tests.rs" External_root "codex_login" "" 8 8 "" "" "codex_login::AuthCredentialsStoreMode" 1;
    li "cli/tests/exec_server/auth_refresh_tests.rs" External_root "tempfile" "" 9 9 "" "" "tempfile::TempDir" 1;
    li "cli/tests/exec_server/auth_refresh_tests.rs" External_root "tokio" "" 10 10 "" "" "tokio::net::TcpListener" 1;
    li "cli/tests/exec_server/auth_refresh_tests.rs" External_root "tokio_tungstenite" "" 11 11 "" "" "tokio_tungstenite::accept_async" 1;
    li "cli/tests/exec_server/auth_refresh_tests.rs" External_root "tokio_tungstenite" "" 12 12 "" "" "tokio_tungstenite::accept_hdr_async" 1;
    li "cli/tests/exec_server/auth_refresh_tests.rs" External_root "wiremock" "" 13 13 "" "" "wiremock::Mock" 1;
    li "cli/tests/exec_server/auth_refresh_tests.rs" External_root "wiremock" "" 14 14 "" "" "wiremock::MockServer" 1;
    li "cli/tests/exec_server/auth_refresh_tests.rs" External_root "wiremock" "" 15 15 "" "" "wiremock::ResponseTemplate" 1;
    li "cli/tests/exec_server/auth_refresh_tests.rs" External_root "wiremock" "" 16 16 "" "" "wiremock::matchers::header" 1;
    li "cli/tests/exec_server/auth_refresh_tests.rs" External_root "wiremock" "" 17 17 "" "" "wiremock::matchers::path" 1;

    (* cli/tests/exec_server/pid_namespace_tests.rs *)
    li "cli/tests/exec_server/pid_namespace_tests.rs" Super_root "super" "" 3 3 "" "g" "super::*" 1;
    li "cli/tests/exec_server/pid_namespace_tests.rs" External_root "codex_exec_server" "" 4 4 "" "" "codex_exec_server::FileSystemSandboxContext" 1;
    li "cli/tests/exec_server/pid_namespace_tests.rs" External_root "codex_protocol" "" 5 5 "" "" "codex_protocol::models::PermissionProfile" 1;
    li "cli/tests/exec_server/pid_namespace_tests.rs" External_root "codex_protocol" "" 6 6 "" "" "codex_protocol::permissions::FileSystemAccessMode" 1;
    li "cli/tests/exec_server/pid_namespace_tests.rs" External_root "codex_protocol" "" 7 7 "" "" "codex_protocol::permissions::FileSystemPath" 1;
    li "cli/tests/exec_server/pid_namespace_tests.rs" External_root "codex_protocol" "" 8 8 "" "" "codex_protocol::permissions::FileSystemSandboxEntry" 1;
    li "cli/tests/exec_server/pid_namespace_tests.rs" External_root "codex_protocol" "" 9 9 "" "" "codex_protocol::permissions::FileSystemSandboxPolicy" 1;
    li "cli/tests/exec_server/pid_namespace_tests.rs" External_root "codex_protocol" "" 10 10 "" "" "codex_protocol::permissions::FileSystemSpecialPath" 1;
    li "cli/tests/exec_server/pid_namespace_tests.rs" External_root "codex_protocol" "" 11 11 "" "" "codex_protocol::permissions::NetworkSandboxPolicy" 1;
    li "cli/tests/exec_server/pid_namespace_tests.rs" External_root "codex_utils_absolute_path" "" 12 12 "" "" "codex_utils_absolute_path::AbsolutePathBuf" 1;
    li "cli/tests/exec_server/pid_namespace_tests.rs" External_root "pretty_assertions" "" 13 13 "" "" "pretty_assertions::assert_eq" 1;

    (* cli/tests/exec_server_websocket_auth.rs *)
    li "cli/tests/exec_server_websocket_auth.rs" External_root "anyhow" "" 3 3 "" "" "anyhow::Context" 1;
    li "cli/tests/exec_server_websocket_auth.rs" External_root "anyhow" "" 4 4 "" "" "anyhow::Result" 1;
    li "cli/tests/exec_server_websocket_auth.rs" External_root "futures" "" 5 5 "" "" "futures::SinkExt" 1;
    li "cli/tests/exec_server_websocket_auth.rs" External_root "futures" "" 6 6 "" "" "futures::StreamExt" 1;
    li "cli/tests/exec_server_websocket_auth.rs" External_root "pretty_assertions" "" 7 7 "" "" "pretty_assertions::assert_eq" 1;
    li "cli/tests/exec_server_websocket_auth.rs" External_root "serde_json" "" 8 8 "" "" "serde_json::json" 1;
    li "cli/tests/exec_server_websocket_auth.rs" External_root "sha2" "" 9 9 "" "" "sha2::Digest" 1;
    li "cli/tests/exec_server_websocket_auth.rs" External_root "sha2" "" 10 10 "" "" "sha2::Sha256" 1;
    li "cli/tests/exec_server_websocket_auth.rs" Std_root "std" "" 11 11 "" "" "std::process::Stdio" 1;
    li "cli/tests/exec_server_websocket_auth.rs" Std_root "std" "" 12 12 "" "" "std::time::Duration" 1;
    li "cli/tests/exec_server_websocket_auth.rs" Std_root "std" "" 13 13 "" "" "std::time::SystemTime" 1;
    li "cli/tests/exec_server_websocket_auth.rs" Std_root "std" "" 14 14 "" "" "std::time::UNIX_EPOCH" 1;
    li "cli/tests/exec_server_websocket_auth.rs" External_root "tempfile" "" 15 15 "" "" "tempfile::TempDir" 1;
    li "cli/tests/exec_server_websocket_auth.rs" External_root "tokio" "" 16 16 "" "" "tokio::io::AsyncBufReadExt" 1;
    li "cli/tests/exec_server_websocket_auth.rs" External_root "tokio" "" 17 17 "" "" "tokio::io::BufReader" 1;
    li "cli/tests/exec_server_websocket_auth.rs" External_root "tokio" "" 18 18 "" "" "tokio::process::Command" 1;
    li "cli/tests/exec_server_websocket_auth.rs" External_root "tokio_tungstenite" "" 19 19 "" "" "tokio_tungstenite::connect_async" 1;
    li "cli/tests/exec_server_websocket_auth.rs" External_root "tokio_tungstenite" "" 20 20 "" "a" "tokio_tungstenite::tungstenite::Error as WebSocketError" 1;
    li "cli/tests/exec_server_websocket_auth.rs" External_root "tokio_tungstenite" "" 21 21 "" "" "tokio_tungstenite::tungstenite::Message" 1;
    li "cli/tests/exec_server_websocket_auth.rs" External_root "tokio_tungstenite" "" 22 22 "" "" "tokio_tungstenite::tungstenite::client::IntoClientRequest" 1;
    li "cli/tests/exec_server_websocket_auth.rs" External_root "app_test_support" "fn:app_server_executor_auth_supports_tokens_and_legacy_configuration" 227 227 "" "" "app_test_support::TestAppServer" 1;
    li "cli/tests/exec_server_websocket_auth.rs" External_root "app_test_support" "fn:app_server_executor_auth_supports_tokens_and_legacy_configuration" 228 228 "" "" "app_test_support::to_response" 1;
    li "cli/tests/exec_server_websocket_auth.rs" External_root "codex_app_server_protocol" "fn:app_server_executor_auth_supports_tokens_and_legacy_configuration" 229 229 "" "" "codex_app_server_protocol::EnvironmentInfoResponse" 1;
    li "cli/tests/exec_server_websocket_auth.rs" External_root "codex_app_server_protocol" "fn:app_server_executor_auth_supports_tokens_and_legacy_configuration" 230 230 "" "" "codex_app_server_protocol::RequestId" 1;

    (* cli/tests/execpolicy.rs *)
    li "cli/tests/execpolicy.rs" Std_root "std" "" 1 1 "" "" "std::fs" 1;
    li "cli/tests/execpolicy.rs" External_root "assert_cmd" "" 3 3 "" "" "assert_cmd::Command" 1;
    li "cli/tests/execpolicy.rs" External_root "pretty_assertions" "" 4 4 "" "" "pretty_assertions::assert_eq" 1;
    li "cli/tests/execpolicy.rs" External_root "serde_json" "" 5 5 "" "" "serde_json::json" 1;
    li "cli/tests/execpolicy.rs" External_root "tempfile" "" 6 6 "" "" "tempfile::TempDir" 1;

    (* cli/tests/features.rs *)
    li "cli/tests/features.rs" Std_root "std" "" 1 1 "" "" "std::path::Path" 1;
    li "cli/tests/features.rs" External_root "anyhow" "" 3 3 "" "" "anyhow::Context" 1;
    li "cli/tests/features.rs" External_root "anyhow" "" 4 4 "" "" "anyhow::Result" 1;
    li "cli/tests/features.rs" External_root "app_test_support" "" 5 5 "" "" "app_test_support::ChatGptAuthFixture" 1;
    li "cli/tests/features.rs" External_root "app_test_support" "" 6 6 "" "" "app_test_support::write_chatgpt_auth" 1;
    li "cli/tests/features.rs" External_root "codex_config" "" 7 7 "" "" "codex_config::ConfigLoadOptions" 1;
    li "cli/tests/features.rs" External_root "codex_config" "" 8 8 "" "" "codex_config::types::AuthCredentialsStoreMode" 1;
    li "cli/tests/features.rs" External_root "codex_core" "" 9 9 "" "" "codex_core::config::load_config_toml_with_layer_stack" 1;
    li "cli/tests/features.rs" External_root "codex_utils_absolute_path" "" 10 10 "" "" "codex_utils_absolute_path::AbsolutePathBuf" 1;
    li "cli/tests/features.rs" External_root "predicates" "" 11 11 "" "" "predicates::str::contains" 1;
    li "cli/tests/features.rs" External_root "pretty_assertions" "" 12 12 "" "" "pretty_assertions::assert_eq" 1;
    li "cli/tests/features.rs" External_root "serde_json" "" 13 13 "" "" "serde_json::json" 1;
    li "cli/tests/features.rs" External_root "tempfile" "" 14 14 "" "" "tempfile::TempDir" 1;
    li "cli/tests/features.rs" External_root "wiremock" "" 15 15 "" "" "wiremock::Mock" 1;
    li "cli/tests/features.rs" External_root "wiremock" "" 16 16 "" "" "wiremock::MockServer" 1;
    li "cli/tests/features.rs" External_root "wiremock" "" 17 17 "" "" "wiremock::ResponseTemplate" 1;
    li "cli/tests/features.rs" External_root "wiremock" "" 18 18 "" "" "wiremock::matchers::header" 1;
    li "cli/tests/features.rs" External_root "wiremock" "" 19 19 "" "" "wiremock::matchers::method" 1;
    li "cli/tests/features.rs" External_root "wiremock" "" 20 20 "" "" "wiremock::matchers::path" 1;

    (* cli/tests/login.rs *)
    li "cli/tests/login.rs" Std_root "std" "" 1 1 "" "" "std::path::Path" 1;
    li "cli/tests/login.rs" Std_root "std" "" 2 2 "" "" "std::sync::Arc" 1;
    li "cli/tests/login.rs" Std_root "std" "" 3 3 "" "" "std::sync::atomic::AtomicUsize" 1;
    li "cli/tests/login.rs" Std_root "std" "" 4 4 "" "" "std::sync::atomic::Ordering" 1;
    li "cli/tests/login.rs" External_root "anyhow" "" 6 6 "" "" "anyhow::Context" 1;
    li "cli/tests/login.rs" External_root "anyhow" "" 7 7 "" "" "anyhow::Result" 1;
    li "cli/tests/login.rs" External_root "app_test_support" "" 8 8 "" "" "app_test_support::ChatGptAuthFixture" 1;
    li "cli/tests/login.rs" External_root "app_test_support" "" 9 9 "" "" "app_test_support::write_chatgpt_auth" 1;
    li "cli/tests/login.rs" External_root "codex_config" "" 10 10 "" "" "codex_config::types::AuthCredentialsStoreMode" 1;
    li "cli/tests/login.rs" External_root "codex_login" "" 11 11 "" "" "codex_login::AuthKeyringBackendKind" 1;
    li "cli/tests/login.rs" External_root "codex_login" "" 12 12 "" "" "codex_login::CLIENT_ID" 1;
    li "cli/tests/login.rs" External_root "codex_login" "" 13 13 "" "" "codex_login::CODEX_ACCESS_TOKEN_ENV_VAR" 1;
    li "cli/tests/login.rs" External_root "codex_login" "" 14 14 "" "" "codex_login::REVOKE_TOKEN_URL_OVERRIDE_ENV_VAR" 1;
    li "cli/tests/login.rs" External_root "codex_login" "" 15 15 "" "" "codex_login::login_with_bedrock_access_keys" 1;
    li "cli/tests/login.rs" External_root "codex_protocol" "" 16 16 "" "" "codex_protocol::shell_environment::OPENAI_FEDERATION_RULE_ID_ENV_VAR" 1;
    li "cli/tests/login.rs" External_root "codex_protocol" "" 17 17 "" "" "codex_protocol::shell_environment::OPENAI_IDENTITY_TOKEN_FILE_ENV_VAR" 1;
    li "cli/tests/login.rs" External_root "codex_protocol" "" 18 18 "" "" "codex_protocol::shell_environment::OPENAI_IDENTITY_TOKEN_SOURCE_ENV_VAR" 1;
    li "cli/tests/login.rs" External_root "codex_protocol" "" 19 19 "" "" "codex_protocol::shell_environment::OPENAI_SPIFFE_AUDIENCE_ENV_VAR" 1;
    li "cli/tests/login.rs" External_root "codex_protocol" "" 20 20 "" "" "codex_protocol::shell_environment::OPENAI_SPIFFE_ID_ENV_VAR" 1;
    li "cli/tests/login.rs" External_root "predicates" "" 21 21 "" "" "predicates::str::contains" 1;
    li "cli/tests/login.rs" External_root "pretty_assertions" "" 22 22 "" "" "pretty_assertions::assert_eq" 1;
    li "cli/tests/login.rs" External_root "serde_json" "" 23 23 "" "" "serde_json::Value" 1;
    li "cli/tests/login.rs" External_root "serde_json" "" 24 24 "" "" "serde_json::json" 1;
    li "cli/tests/login.rs" External_root "tempfile" "" 25 25 "" "" "tempfile::TempDir" 1;
    li "cli/tests/login.rs" External_root "wiremock" "" 26 26 "" "" "wiremock::Mock" 1;
    li "cli/tests/login.rs" External_root "wiremock" "" 27 27 "" "" "wiremock::MockServer" 1;
    li "cli/tests/login.rs" External_root "wiremock" "" 28 28 "" "" "wiremock::ResponseTemplate" 1;
    li "cli/tests/login.rs" External_root "wiremock" "" 29 29 "" "" "wiremock::matchers::header" 1;
    li "cli/tests/login.rs" External_root "wiremock" "" 30 30 "" "" "wiremock::matchers::method" 1;
    li "cli/tests/login.rs" External_root "wiremock" "" 31 31 "" "" "wiremock::matchers::path" 1;

    (* cli/tests/marketplace_add.rs *)
    li "cli/tests/marketplace_add.rs" External_root "anyhow" "" 1 1 "" "" "anyhow::Result" 1;
    li "cli/tests/marketplace_add.rs" External_root "codex_config" "" 2 2 "" "" "codex_config::CONFIG_TOML_FILE" 1;
    li "cli/tests/marketplace_add.rs" External_root "codex_core_plugins" "" 3 3 "" "" "codex_core_plugins::installed_marketplaces::marketplace_install_root" 1;
    li "cli/tests/marketplace_add.rs" External_root "codex_utils_absolute_path" "" 4 4 "" "" "codex_utils_absolute_path::AbsolutePathBuf" 1;
    li "cli/tests/marketplace_add.rs" External_root "predicates" "" 5 5 "" "" "predicates::str::contains" 1;
    li "cli/tests/marketplace_add.rs" External_root "pretty_assertions" "" 6 6 "" "" "pretty_assertions::assert_eq" 1;
    li "cli/tests/marketplace_add.rs" External_root "serde_json" "" 7 7 "" "" "serde_json::json" 1;
    li "cli/tests/marketplace_add.rs" Std_root "std" "" 8 8 "" "" "std::path::Path" 1;
    li "cli/tests/marketplace_add.rs" External_root "tempfile" "" 9 9 "" "" "tempfile::TempDir" 1;

    (* cli/tests/marketplace_remove.rs *)
    li "cli/tests/marketplace_remove.rs" External_root "anyhow" "" 1 1 "" "" "anyhow::Result" 1;
    li "cli/tests/marketplace_remove.rs" External_root "codex_config" "" 2 2 "" "" "codex_config::MarketplaceConfigUpdate" 1;
    li "cli/tests/marketplace_remove.rs" External_root "codex_config" "" 3 3 "" "" "codex_config::record_user_marketplace" 1;
    li "cli/tests/marketplace_remove.rs" External_root "codex_core_plugins" "" 4 4 "" "" "codex_core_plugins::installed_marketplaces::marketplace_install_root" 1;
    li "cli/tests/marketplace_remove.rs" External_root "codex_utils_absolute_path" "" 5 5 "" "" "codex_utils_absolute_path::canonicalize_existing_preserving_symlinks" 1;
    li "cli/tests/marketplace_remove.rs" External_root "predicates" "" 6 6 "" "" "predicates::str::contains" 1;
    li "cli/tests/marketplace_remove.rs" External_root "pretty_assertions" "" 7 7 "" "" "pretty_assertions::assert_eq" 1;
    li "cli/tests/marketplace_remove.rs" External_root "serde_json" "" 8 8 "" "" "serde_json::json" 1;
    li "cli/tests/marketplace_remove.rs" Std_root "std" "" 9 9 "" "" "std::path::Path" 1;
    li "cli/tests/marketplace_remove.rs" External_root "tempfile" "" 10 10 "" "" "tempfile::TempDir" 1;

    (* cli/tests/marketplace_upgrade.rs *)
    li "cli/tests/marketplace_upgrade.rs" External_root "anyhow" "" 1 1 "" "" "anyhow::Result" 1;
    li "cli/tests/marketplace_upgrade.rs" External_root "codex_core_plugins" "" 2 2 "" "" "codex_core_plugins::installed_marketplaces::marketplace_install_root" 1;
    li "cli/tests/marketplace_upgrade.rs" External_root "codex_utils_absolute_path" "" 3 3 "" "" "codex_utils_absolute_path::AbsolutePathBuf" 1;
    li "cli/tests/marketplace_upgrade.rs" External_root "predicates" "" 4 4 "" "" "predicates::str::contains" 1;
    li "cli/tests/marketplace_upgrade.rs" External_root "pretty_assertions" "" 5 5 "" "" "pretty_assertions::assert_eq" 1;
    li "cli/tests/marketplace_upgrade.rs" External_root "serde_json" "" 6 6 "" "" "serde_json::json" 1;
    li "cli/tests/marketplace_upgrade.rs" Std_root "std" "" 7 7 "" "" "std::path::Path" 1;
    li "cli/tests/marketplace_upgrade.rs" External_root "tempfile" "" 8 8 "" "" "tempfile::TempDir" 1;

    (* cli/tests/mcp_add_remove.rs *)
    li "cli/tests/mcp_add_remove.rs" Std_root "std" "" 1 1 "" "" "std::collections::BTreeMap" 1;
    li "cli/tests/mcp_add_remove.rs" Std_root "std" "" 2 2 "" "" "std::path::Path" 1;
    li "cli/tests/mcp_add_remove.rs" External_root "anyhow" "" 4 4 "" "" "anyhow::Result" 1;
    li "cli/tests/mcp_add_remove.rs" External_root "codex_config" "" 5 5 "" "" "codex_config::types::McpServerTransportConfig" 1;
    li "cli/tests/mcp_add_remove.rs" External_root "codex_core" "" 6 6 "" "" "codex_core::config::edit::ConfigEditsBuilder" 1;
    li "cli/tests/mcp_add_remove.rs" External_root "codex_core" "" 7 7 "" "" "codex_core::config::load_global_mcp_servers" 1;
    li "cli/tests/mcp_add_remove.rs" External_root "predicates" "" 8 8 "" "" "predicates::str::contains" 1;
    li "cli/tests/mcp_add_remove.rs" External_root "pretty_assertions" "" 9 9 "" "" "pretty_assertions::assert_eq" 1;
    li "cli/tests/mcp_add_remove.rs" External_root "tempfile" "" 10 10 "" "" "tempfile::TempDir" 1;
    li "cli/tests/mcp_add_remove.rs" External_root "wiremock" "" 11 11 "" "" "wiremock::Mock" 1;
    li "cli/tests/mcp_add_remove.rs" External_root "wiremock" "" 12 12 "" "" "wiremock::MockServer" 1;
    li "cli/tests/mcp_add_remove.rs" External_root "wiremock" "" 13 13 "" "" "wiremock::ResponseTemplate" 1;
    li "cli/tests/mcp_add_remove.rs" External_root "wiremock" "" 14 14 "" "" "wiremock::matchers::method" 1;
    li "cli/tests/mcp_add_remove.rs" External_root "wiremock" "" 15 15 "" "" "wiremock::matchers::path" 1;

    (* cli/tests/mcp_list.rs *)
    li "cli/tests/mcp_list.rs" Std_root "std" "" 1 1 "" "" "std::collections::BTreeMap" 1;
    li "cli/tests/mcp_list.rs" Std_root "std" "" 2 2 "" "" "std::io::Read" 1;
    li "cli/tests/mcp_list.rs" Std_root "std" "" 3 3 "" "" "std::io::Write" 1;
    li "cli/tests/mcp_list.rs" Std_root "std" "" 4 4 "" "" "std::net::TcpListener" 1;
    li "cli/tests/mcp_list.rs" Std_root "std" "" 5 5 "" "" "std::path::Path" 1;
    li "cli/tests/mcp_list.rs" Std_root "std" "" 6 6 "" "" "std::time::Duration" 1;
    li "cli/tests/mcp_list.rs" Std_root "std" "" 7 7 "" "" "std::time::Instant" 1;
    li "cli/tests/mcp_list.rs" External_root "anyhow" "" 9 9 "" "" "anyhow::Result" 1;
    li "cli/tests/mcp_list.rs" External_root "codex_config" "" 10 10 "" "" "codex_config::types::McpServerTransportConfig" 1;
    li "cli/tests/mcp_list.rs" External_root "codex_core" "" 11 11 "" "" "codex_core::config::edit::ConfigEditsBuilder" 1;
    li "cli/tests/mcp_list.rs" External_root "codex_core" "" 12 12 "" "" "codex_core::config::load_global_mcp_servers" 1;
    li "cli/tests/mcp_list.rs" External_root "codex_login" "" 13 13 "" "" "codex_login::CODEX_API_KEY_ENV_VAR" 1;
    li "cli/tests/mcp_list.rs" External_root "codex_utils_absolute_path" "" 14 14 "" "" "codex_utils_absolute_path::AbsolutePathBuf" 1;
    li "cli/tests/mcp_list.rs" External_root "predicates" "" 15 15 "" "" "predicates::prelude::PredicateBooleanExt" 1;
    li "cli/tests/mcp_list.rs" External_root "predicates" "" 16 16 "" "" "predicates::str::contains" 1;
    li "cli/tests/mcp_list.rs" External_root "pretty_assertions" "" 17 17 "" "" "pretty_assertions::assert_eq" 1;
    li "cli/tests/mcp_list.rs" External_root "serde_json" "" 18 18 "" "a" "serde_json::Value as JsonValue" 1;
    li "cli/tests/mcp_list.rs" External_root "serde_json" "" 19 19 "" "" "serde_json::json" 1;
    li "cli/tests/mcp_list.rs" External_root "tempfile" "" 20 20 "" "" "tempfile::TempDir" 1;
    li "cli/tests/mcp_list.rs" External_root "wiremock" "" 22 22 "cfg(target_os = \"macos\")" "" "wiremock::Mock" 1;
    li "cli/tests/mcp_list.rs" External_root "wiremock" "" 24 24 "cfg(target_os = \"macos\")" "" "wiremock::MockServer" 1;
    li "cli/tests/mcp_list.rs" External_root "wiremock" "" 26 26 "cfg(target_os = \"macos\")" "" "wiremock::ResponseTemplate" 1;
    li "cli/tests/mcp_list.rs" External_root "wiremock" "" 28 28 "cfg(target_os = \"macos\")" "" "wiremock::matchers::method" 1;
    li "cli/tests/mcp_list.rs" External_root "wiremock" "" 30 30 "cfg(target_os = \"macos\")" "" "wiremock::matchers::path" 1;

    (* cli/tests/mcp_login.rs *)
    li "cli/tests/mcp_login.rs" Std_root "std" "" 3 3 "" "" "std::collections::BTreeMap" 1;
    li "cli/tests/mcp_login.rs" Std_root "std" "" 4 4 "" "" "std::process::Output" 1;
    li "cli/tests/mcp_login.rs" Std_root "std" "" 5 5 "" "" "std::process::Stdio" 1;
    li "cli/tests/mcp_login.rs" Std_root "std" "" 6 6 "" "" "std::time::Duration" 1;
    li "cli/tests/mcp_login.rs" External_root "anyhow" "" 8 8 "" "" "anyhow::Context" 1;
    li "cli/tests/mcp_login.rs" External_root "anyhow" "" 9 9 "" "" "anyhow::Result" 1;
    li "cli/tests/mcp_login.rs" External_root "anyhow" "" 10 10 "" "" "anyhow::bail" 1;
    li "cli/tests/mcp_login.rs" External_root "codex_core" "" 11 11 "" "" "codex_core::config::load_global_mcp_servers" 1;
    li "cli/tests/mcp_login.rs" External_root "pretty_assertions" "" 12 12 "" "" "pretty_assertions::assert_eq" 1;
    li "cli/tests/mcp_login.rs" External_root "serde_json" "" 13 13 "" "" "serde_json::Value" 1;
    li "cli/tests/mcp_login.rs" External_root "serde_json" "" 14 14 "" "" "serde_json::json" 1;
    li "cli/tests/mcp_login.rs" External_root "tempfile" "" 15 15 "" "" "tempfile::TempDir" 1;
    li "cli/tests/mcp_login.rs" External_root "tokio" "" 16 16 "" "" "tokio::io::AsyncBufReadExt" 1;
    li "cli/tests/mcp_login.rs" External_root "tokio" "" 17 17 "" "" "tokio::io::AsyncReadExt" 1;
    li "cli/tests/mcp_login.rs" External_root "tokio" "" 18 18 "" "" "tokio::io::AsyncWriteExt" 1;
    li "cli/tests/mcp_login.rs" External_root "tokio" "" 19 19 "" "" "tokio::io::BufReader" 1;
    li "cli/tests/mcp_login.rs" External_root "tokio" "" 20 20 "" "" "tokio::net::TcpStream" 1;
    li "cli/tests/mcp_login.rs" External_root "tokio" "" 21 21 "" "" "tokio::process::Child" 1;
    li "cli/tests/mcp_login.rs" External_root "tokio" "" 22 22 "" "" "tokio::process::ChildStdout" 1;
    li "cli/tests/mcp_login.rs" External_root "tokio" "" 23 23 "" "" "tokio::process::Command" 1;
    li "cli/tests/mcp_login.rs" External_root "tokio" "" 24 24 "" "" "tokio::time::timeout" 1;
    li "cli/tests/mcp_login.rs" External_root "url" "" 25 25 "" "" "url::Url" 1;
    li "cli/tests/mcp_login.rs" External_root "wiremock" "" 26 26 "" "" "wiremock::Mock" 1;
    li "cli/tests/mcp_login.rs" External_root "wiremock" "" 27 27 "" "" "wiremock::MockServer" 1;
    li "cli/tests/mcp_login.rs" External_root "wiremock" "" 28 28 "" "" "wiremock::ResponseTemplate" 1;
    li "cli/tests/mcp_login.rs" External_root "wiremock" "" 29 29 "" "" "wiremock::matchers::method" 1;
    li "cli/tests/mcp_login.rs" External_root "wiremock" "" 30 30 "" "" "wiremock::matchers::path" 1;

    (* cli/tests/migrate_nfs_db.rs *)
    li "cli/tests/migrate_nfs_db.rs" External_root "anyhow" "" 5 5 "" "" "anyhow::Result" 1;
    li "cli/tests/migrate_nfs_db.rs" External_root "codex_state" "" 6 6 "" "" "codex_state::SqliteConfig" 1;
    li "cli/tests/migrate_nfs_db.rs" External_root "predicates" "" 7 7 "" "" "predicates::prelude::PredicateBooleanExt" 1;
    li "cli/tests/migrate_nfs_db.rs" External_root "predicates" "" 8 8 "" "" "predicates::str::contains" 1;
    li "cli/tests/migrate_nfs_db.rs" External_root "pretty_assertions" "" 9 9 "" "" "pretty_assertions::assert_eq" 1;
    li "cli/tests/migrate_nfs_db.rs" Std_root "std" "" 10 10 "" "" "std::os::unix::fs::PermissionsExt" 1;

    (* cli/tests/plugin_cli.rs *)
    li "cli/tests/plugin_cli.rs" External_root "anyhow" "" 1 1 "" "" "anyhow::Context" 1;
    li "cli/tests/plugin_cli.rs" External_root "anyhow" "" 2 2 "" "" "anyhow::Result" 1;
    li "cli/tests/plugin_cli.rs" External_root "anyhow" "" 3 3 "" "" "anyhow::ensure" 1;
    li "cli/tests/plugin_cli.rs" External_root "app_test_support" "" 4 4 "" "" "app_test_support::ChatGptAuthFixture" 1;
    li "cli/tests/plugin_cli.rs" External_root "app_test_support" "" 5 5 "" "" "app_test_support::write_chatgpt_auth" 1;
    li "cli/tests/plugin_cli.rs" External_root "codex_config" "" 6 6 "" "" "codex_config::CONFIG_TOML_FILE" 1;
    li "cli/tests/plugin_cli.rs" External_root "codex_config" "" 7 7 "" "" "codex_config::MarketplaceConfigUpdate" 1;
    li "cli/tests/plugin_cli.rs" External_root "codex_config" "" 8 8 "" "" "codex_config::record_user_marketplace" 1;
    li "cli/tests/plugin_cli.rs" External_root "codex_config" "" 9 9 "" "" "codex_config::types::AuthCredentialsStoreMode" 1;
    li "cli/tests/plugin_cli.rs" External_root "codex_utils_absolute_path" "" 10 10 "" "" "codex_utils_absolute_path::canonicalize_existing_preserving_symlinks" 1;
    li "cli/tests/plugin_cli.rs" External_root "flate2" "" 11 11 "" "" "flate2::Compression" 1;
    li "cli/tests/plugin_cli.rs" External_root "flate2" "" 12 12 "" "" "flate2::write::GzEncoder" 1;
    li "cli/tests/plugin_cli.rs" External_root "predicates" "" 13 13 "" "" "predicates::prelude::PredicateBooleanExt" 1;
    li "cli/tests/plugin_cli.rs" External_root "predicates" "" 14 14 "" "" "predicates::str::contains" 1;
    li "cli/tests/plugin_cli.rs" External_root "pretty_assertions" "" 15 15 "" "" "pretty_assertions::assert_eq" 1;
    li "cli/tests/plugin_cli.rs" External_root "serde_json" "" 16 16 "" "" "serde_json::Value" 1;
    li "cli/tests/plugin_cli.rs" External_root "serde_json" "" 17 17 "" "" "serde_json::json" 1;
    li "cli/tests/plugin_cli.rs" Std_root "std" "" 18 18 "" "" "std::path::Path" 1;
    li "cli/tests/plugin_cli.rs" Std_root "std" "" 19 19 "" "" "std::process::Output" 1;
    li "cli/tests/plugin_cli.rs" Std_root "std" "" 20 20 "" "" "std::process::Stdio" 1;
    li "cli/tests/plugin_cli.rs" Std_root "std" "" 21 21 "" "" "std::sync::Arc" 1;
    li "cli/tests/plugin_cli.rs" Std_root "std" "" 22 22 "" "" "std::sync::atomic::AtomicBool" 1;
    li "cli/tests/plugin_cli.rs" Std_root "std" "" 23 23 "" "" "std::sync::atomic::Ordering" 1;
    li "cli/tests/plugin_cli.rs" External_root "tempfile" "" 24 24 "" "" "tempfile::TempDir" 1;
    li "cli/tests/plugin_cli.rs" External_root "tokio" "" 25 25 "" "" "tokio::io::AsyncReadExt" 1;
    li "cli/tests/plugin_cli.rs" External_root "tokio" "" 26 26 "" "" "tokio::process::Command" 1;
    li "cli/tests/plugin_cli.rs" External_root "wiremock" "" 27 27 "" "" "wiremock::Mock" 1;
    li "cli/tests/plugin_cli.rs" External_root "wiremock" "" 28 28 "" "" "wiremock::MockServer" 1;
    li "cli/tests/plugin_cli.rs" External_root "wiremock" "" 29 29 "" "" "wiremock::ResponseTemplate" 1;
    li "cli/tests/plugin_cli.rs" External_root "wiremock" "" 30 30 "" "" "wiremock::matchers::header" 1;
    li "cli/tests/plugin_cli.rs" External_root "wiremock" "" 31 31 "" "" "wiremock::matchers::method" 1;
    li "cli/tests/plugin_cli.rs" External_root "wiremock" "" 32 32 "" "" "wiremock::matchers::path" 1;
    li "cli/tests/plugin_cli.rs" External_root "wiremock" "" 33 33 "" "" "wiremock::matchers::query_param" 1;

    (* cli/tests/queue.rs *)
    li "cli/tests/queue.rs" Std_root "std" "" 5 5 "" "" "std::path::Path" 1;
    li "cli/tests/queue.rs" Std_root "std" "" 6 6 "" "" "std::process::Output" 1;
    li "cli/tests/queue.rs" External_root "anyhow" "" 8 8 "" "" "anyhow::Context" 1;
    li "cli/tests/queue.rs" External_root "anyhow" "" 9 9 "" "" "anyhow::Result" 1;
    li "cli/tests/queue.rs" External_root "futures" "" 10 10 "" "" "futures::SinkExt" 1;
    li "cli/tests/queue.rs" External_root "futures" "" 11 11 "" "" "futures::StreamExt" 1;
    li "cli/tests/queue.rs" External_root "pretty_assertions" "" 12 12 "" "" "pretty_assertions::assert_eq" 1;
    li "cli/tests/queue.rs" External_root "serde_json" "" 13 13 "" "" "serde_json::Value" 1;
    li "cli/tests/queue.rs" External_root "serde_json" "" 14 14 "" "" "serde_json::json" 1;
    li "cli/tests/queue.rs" External_root "tempfile" "" 15 15 "" "" "tempfile::TempDir" 1;
    li "cli/tests/queue.rs" External_root "tokio" "" 16 16 "" "" "tokio::net::TcpListener" 1;
    li "cli/tests/queue.rs" External_root "tokio_tungstenite" "" 17 17 "" "" "tokio_tungstenite::accept_async" 1;
    li "cli/tests/queue.rs" External_root "tokio_tungstenite" "" 18 18 "" "" "tokio_tungstenite::tungstenite::Message" 1;
    li "cli/tests/queue.rs" Std_root "std" "fn:wait_for_socket" 274 274 "" "" "std::time::Duration" 1;
    li "cli/tests/queue.rs" External_root "tokio" "fn:wait_for_socket" 275 275 "" "" "tokio::time::timeout" 1;
    li "cli/tests/queue.rs" External_root "app_test_support" "fn:exec_keeps_saved_approval_settings_for_local_and_remote" 289 289 "" "" "app_test_support::MockResponsesConfig" 1;
    li "cli/tests/queue.rs" External_root "app_test_support" "fn:exec_keeps_saved_approval_settings_for_local_and_remote" 290 290 "" "" "app_test_support::TestAppServer" 1;
    li "cli/tests/queue.rs" External_root "app_test_support" "fn:exec_keeps_saved_approval_settings_for_local_and_remote" 291 291 "" "" "app_test_support::create_escalated_command_execution_sse_response" 1;
    li "cli/tests/queue.rs" External_root "app_test_support" "fn:exec_keeps_saved_approval_settings_for_local_and_remote" 292 292 "" "" "app_test_support::create_final_assistant_message_sse_response" 1;
    li "cli/tests/queue.rs" External_root "codex_app_server_protocol" "fn:exec_keeps_saved_approval_settings_for_local_and_remote" 293 293 "" "" "codex_app_server_protocol::ApprovalsReviewer::AutoReview" 1;
    li "cli/tests/queue.rs" External_root "codex_app_server_protocol" "fn:exec_keeps_saved_approval_settings_for_local_and_remote" 294 294 "" "" "codex_app_server_protocol::ApprovalsReviewer::User" 1;
    li "cli/tests/queue.rs" External_root "codex_app_server_protocol" "fn:exec_keeps_saved_approval_settings_for_local_and_remote" 295 295 "" "" "codex_app_server_protocol::AskForApproval::Never" 1;
    li "cli/tests/queue.rs" External_root "codex_app_server_protocol" "fn:exec_keeps_saved_approval_settings_for_local_and_remote" 296 296 "" "" "codex_app_server_protocol::AskForApproval::OnRequest" 1;
    li "cli/tests/queue.rs" External_root "codex_app_server_protocol" "fn:exec_keeps_saved_approval_settings_for_local_and_remote" 297 297 "" "" "codex_app_server_protocol::ThreadResumeParams" 1;
    li "cli/tests/queue.rs" External_root "codex_app_server_protocol" "fn:exec_keeps_saved_approval_settings_for_local_and_remote" 298 298 "" "" "codex_app_server_protocol::ThreadResumeResponse" 1;
    li "cli/tests/queue.rs" External_root "codex_app_server_protocol" "fn:exec_keeps_saved_approval_settings_for_local_and_remote" 299 299 "" "" "codex_app_server_protocol::ThreadStartParams" 1;
    li "cli/tests/queue.rs" External_root "codex_app_server_protocol" "fn:exec_keeps_saved_approval_settings_for_local_and_remote" 300 300 "" "" "codex_app_server_protocol::TurnStartParams" 1;
    li "cli/tests/queue.rs" External_root "codex_app_server_protocol" "fn:exec_keeps_saved_approval_settings_for_local_and_remote" 301 301 "" "" "codex_app_server_protocol::UserInput" 1;
    li "cli/tests/queue.rs" External_root "core_test_support" "fn:exec_keeps_saved_approval_settings_for_local_and_remote" 302 302 "" "" "core_test_support::responses" 1;
    li "cli/tests/queue.rs" External_root "tokio" "fn:exec_keeps_saved_approval_settings_for_local_and_remote" 303 303 "" "" "tokio::process::Command" 1;
    li "cli/tests/queue.rs" Std_root "std" "fn:remote_session_commands_with_workload_identity_use_server_auth" 508 508 "" "" "std::time::Duration" 1;
    li "cli/tests/queue.rs" External_root "codex_app_server_client" "fn:remote_session_commands_with_workload_identity_use_server_auth" 510 510 "" "" "codex_app_server_client::AppServerEvent" 1;
    li "cli/tests/queue.rs" External_root "codex_app_server_protocol" "fn:remote_session_commands_with_workload_identity_use_server_auth" 511 511 "" "" "codex_app_server_protocol::ClientRequest" 1;
    li "cli/tests/queue.rs" External_root "codex_app_server_protocol" "fn:remote_session_commands_with_workload_identity_use_server_auth" 512 512 "" "" "codex_app_server_protocol::RequestId" 1;
    li "cli/tests/queue.rs" External_root "codex_app_server_protocol" "fn:remote_session_commands_with_workload_identity_use_server_auth" 513 513 "" "" "codex_app_server_protocol::ServerNotification" 1;
    li "cli/tests/queue.rs" External_root "codex_app_server_protocol" "fn:remote_session_commands_with_workload_identity_use_server_auth" 514 514 "" "" "codex_app_server_protocol::ThreadListParams" 1;
    li "cli/tests/queue.rs" External_root "codex_app_server_protocol" "fn:remote_session_commands_with_workload_identity_use_server_auth" 515 515 "" "" "codex_app_server_protocol::ThreadListResponse" 1;
    li "cli/tests/queue.rs" External_root "codex_app_server_protocol" "fn:remote_session_commands_with_workload_identity_use_server_auth" 516 516 "" "" "codex_app_server_protocol::ThreadQueueListParams" 1;
    li "cli/tests/queue.rs" External_root "codex_app_server_protocol" "fn:remote_session_commands_with_workload_identity_use_server_auth" 517 517 "" "" "codex_app_server_protocol::ThreadQueueListResponse" 1;
    li "cli/tests/queue.rs" External_root "codex_app_server_protocol" "fn:remote_session_commands_with_workload_identity_use_server_auth" 518 518 "" "" "codex_app_server_protocol::ThreadReadParams" 1;
    li "cli/tests/queue.rs" External_root "codex_app_server_protocol" "fn:remote_session_commands_with_workload_identity_use_server_auth" 519 519 "" "" "codex_app_server_protocol::ThreadReadResponse" 1;
    li "cli/tests/queue.rs" External_root "codex_app_server_protocol" "fn:remote_session_commands_with_workload_identity_use_server_auth" 520 520 "" "" "codex_app_server_protocol::ThreadSetNameParams" 1;
    li "cli/tests/queue.rs" External_root "codex_app_server_protocol" "fn:remote_session_commands_with_workload_identity_use_server_auth" 521 521 "" "" "codex_app_server_protocol::ThreadSetNameResponse" 1;
    li "cli/tests/queue.rs" External_root "codex_app_server_protocol" "fn:remote_session_commands_with_workload_identity_use_server_auth" 522 522 "" "" "codex_app_server_protocol::ThreadStatus" 1;
    li "cli/tests/queue.rs" External_root "codex_app_server_protocol" "fn:remote_session_commands_with_workload_identity_use_server_auth" 523 523 "" "" "codex_app_server_protocol::TurnStatus" 1;
    li "cli/tests/queue.rs" External_root "codex_protocol" "fn:remote_session_commands_with_workload_identity_use_server_auth" 524 524 "" "" "codex_protocol::shell_environment::OPENAI_FEDERATION_RULE_ID_ENV_VAR" 1;
    li "cli/tests/queue.rs" External_root "codex_protocol" "fn:remote_session_commands_with_workload_identity_use_server_auth" 525 525 "" "" "codex_protocol::shell_environment::OPENAI_IDENTITY_TOKEN_FILE_ENV_VAR" 1;
    li "cli/tests/queue.rs" External_root "tokio" "fn:remote_session_commands_with_workload_identity_use_server_auth" 526 526 "" "" "tokio::process::Command" 1;
    li "cli/tests/queue.rs" External_root "tokio" "fn:remote_session_commands_with_workload_identity_use_server_auth" 527 527 "" "" "tokio::time::timeout" 1;

    (* cli/tests/remote_exec.rs *)
    li "cli/tests/remote_exec.rs" External_root "remote_exec_support" "" 7 7 "" "" "remote_exec_support::RemoteExecFixture" 1;
    li "cli/tests/remote_exec.rs" External_root "anyhow" "" 9 9 "" "" "anyhow::Context" 1;
    li "cli/tests/remote_exec.rs" External_root "anyhow" "" 10 10 "" "" "anyhow::Result" 1;
    li "cli/tests/remote_exec.rs" External_root "codex_app_server_client" "" 11 11 "" "" "codex_app_server_client::AppServerEvent" 1;
    li "cli/tests/remote_exec.rs" External_root "codex_app_server_protocol" "" 12 12 "" "" "codex_app_server_protocol::ClientRequest" 1;
    li "cli/tests/remote_exec.rs" External_root "codex_app_server_protocol" "" 13 13 "" "" "codex_app_server_protocol::RequestId" 1;
    li "cli/tests/remote_exec.rs" External_root "codex_app_server_protocol" "" 14 14 "" "" "codex_app_server_protocol::ServerNotification" 1;
    li "cli/tests/remote_exec.rs" External_root "codex_app_server_protocol" "" 15 15 "" "" "codex_app_server_protocol::ThreadReadParams" 1;
    li "cli/tests/remote_exec.rs" External_root "codex_app_server_protocol" "" 16 16 "" "" "codex_app_server_protocol::ThreadReadResponse" 1;
    li "cli/tests/remote_exec.rs" External_root "codex_app_server_protocol" "" 17 17 "" "" "codex_app_server_protocol::TurnStartParams" 1;
    li "cli/tests/remote_exec.rs" External_root "codex_app_server_protocol" "" 18 18 "" "" "codex_app_server_protocol::TurnStartResponse" 1;
    li "cli/tests/remote_exec.rs" External_root "codex_app_server_protocol" "" 19 19 "" "" "codex_app_server_protocol::UserInput" 1;
    li "cli/tests/remote_exec.rs" External_root "pretty_assertions" "" 20 20 "" "" "pretty_assertions::assert_eq" 1;
    li "cli/tests/remote_exec.rs" External_root "serde_json" "" 21 21 "" "" "serde_json::Value" 1;
    li "cli/tests/remote_exec.rs" External_root "serde_json" "" 22 22 "" "" "serde_json::json" 1;
    li "cli/tests/remote_exec.rs" Std_root "std" "" 23 23 "" "" "std::time::Duration" 1;
    li "cli/tests/remote_exec.rs" External_root "tempfile" "" 24 24 "" "" "tempfile::TempDir" 1;
    li "cli/tests/remote_exec.rs" External_root "tokio" "" 25 25 "" "" "tokio::time::timeout" 1;

    (* cli/tests/rollout_trace.rs *)
    li "cli/tests/rollout_trace.rs" External_root "anyhow" "" 3 3 "" "" "anyhow::Result" 1;
    li "cli/tests/rollout_trace.rs" External_root "app_test_support" "" 4 4 "" "" "app_test_support::MockResponsesConfig" 1;
    li "cli/tests/rollout_trace.rs" External_root "app_test_support" "" 5 5 "" "" "app_test_support::TestAppServer" 1;
    li "cli/tests/rollout_trace.rs" External_root "app_test_support" "" 6 6 "" "" "app_test_support::create_mock_responses_server_sequence" 1;
    li "cli/tests/rollout_trace.rs" External_root "codex_app_server_protocol" "" 7 7 "" "" "codex_app_server_protocol::AgentMessageDeltaNotification" 1;
    li "cli/tests/rollout_trace.rs" External_root "codex_app_server_protocol" "" 8 8 "" "" "codex_app_server_protocol::ClientRequest" 1;
    li "cli/tests/rollout_trace.rs" External_root "codex_app_server_protocol" "" 9 9 "" "" "codex_app_server_protocol::RequestId" 1;
    li "cli/tests/rollout_trace.rs" External_root "codex_app_server_protocol" "" 10 10 "" "" "codex_app_server_protocol::ThreadStartParams" 1;
    li "cli/tests/rollout_trace.rs" External_root "codex_app_server_protocol" "" 11 11 "" "" "codex_app_server_protocol::ThreadStartResponse" 1;
    li "cli/tests/rollout_trace.rs" External_root "codex_app_server_protocol" "" 12 12 "" "" "codex_app_server_protocol::TurnCompletedNotification" 1;
    li "cli/tests/rollout_trace.rs" External_root "codex_app_server_protocol" "" 13 13 "" "" "codex_app_server_protocol::TurnInterruptParams" 1;
    li "cli/tests/rollout_trace.rs" External_root "codex_app_server_protocol" "" 14 14 "" "" "codex_app_server_protocol::TurnInterruptResponse" 1;
    li "cli/tests/rollout_trace.rs" External_root "codex_app_server_protocol" "" 15 15 "" "" "codex_app_server_protocol::TurnStartParams" 1;
    li "cli/tests/rollout_trace.rs" External_root "codex_app_server_protocol" "" 16 16 "" "" "codex_app_server_protocol::TurnStartResponse" 1;
    li "cli/tests/rollout_trace.rs" External_root "codex_app_server_protocol" "" 17 17 "" "" "codex_app_server_protocol::TurnStatus" 1;
    li "cli/tests/rollout_trace.rs" External_root "codex_app_server_protocol" "" 18 18 "" "" "codex_app_server_protocol::UserInput" 1;
    li "cli/tests/rollout_trace.rs" External_root "codex_rollout_trace" "" 19 19 "" "" "codex_rollout_trace::ConversationRole" 1;
    li "cli/tests/rollout_trace.rs" External_root "codex_rollout_trace" "" 20 20 "" "" "codex_rollout_trace::ExecutionStatus" 1;
    li "cli/tests/rollout_trace.rs" External_root "codex_rollout_trace" "" 21 21 "" "" "codex_rollout_trace::ProducerRef" 1;
    li "cli/tests/rollout_trace.rs" External_root "codex_rollout_trace" "" 22 22 "" "" "codex_rollout_trace::RolloutTrace" 1;
    li "cli/tests/rollout_trace.rs" External_root "core_test_support" "" 23 23 "" "" "core_test_support::responses" 1;
    li "cli/tests/rollout_trace.rs" External_root "core_test_support" "" 24 24 "" "" "core_test_support::streaming_sse::StreamingSseChunk" 1;
    li "cli/tests/rollout_trace.rs" External_root "core_test_support" "" 25 25 "" "" "core_test_support::streaming_sse::start_streaming_sse_server" 1;
    li "cli/tests/rollout_trace.rs" External_root "pretty_assertions" "" 26 26 "" "" "pretty_assertions::assert_eq" 1;
    li "cli/tests/rollout_trace.rs" External_root "serde_json" "" 27 27 "" "" "serde_json::json" 1;
    li "cli/tests/rollout_trace.rs" Std_root "std" "" 28 28 "" "" "std::path::Path" 1;
    li "cli/tests/rollout_trace.rs" External_root "tempfile" "" 29 29 "" "" "tempfile::TempDir" 1;
    li "cli/tests/rollout_trace.rs" External_root "tokio" "" 30 30 "" "" "tokio::sync::oneshot" 1;

    (* cli/tests/sandbox_cloud_config.rs *)
    li "cli/tests/sandbox_cloud_config.rs" Std_root "std" "" 1 1 "" "" "std::path::Path" 1;
    li "cli/tests/sandbox_cloud_config.rs" Std_root "std" "" 2 2 "" "" "std::process::Command" 1;
    li "cli/tests/sandbox_cloud_config.rs" Std_root "std" "" 3 3 "" "" "std::process::Output" 1;
    li "cli/tests/sandbox_cloud_config.rs" External_root "anyhow" "" 5 5 "" "" "anyhow::Context" 1;
    li "cli/tests/sandbox_cloud_config.rs" External_root "anyhow" "" 6 6 "" "" "anyhow::Result" 1;
    li "cli/tests/sandbox_cloud_config.rs" External_root "app_test_support" "" 7 7 "" "" "app_test_support::ChatGptAuthFixture" 1;
    li "cli/tests/sandbox_cloud_config.rs" External_root "app_test_support" "" 8 8 "" "" "app_test_support::write_chatgpt_auth" 1;
    li "cli/tests/sandbox_cloud_config.rs" External_root "codex_config" "" 9 9 "" "" "codex_config::ConfigLoadOptions" 1;
    li "cli/tests/sandbox_cloud_config.rs" External_root "codex_config" "" 10 10 "" "" "codex_config::types::AuthCredentialsStoreMode" 1;
    li "cli/tests/sandbox_cloud_config.rs" External_root "codex_core" "" 11 11 "" "" "codex_core::config::load_config_toml_with_layer_stack" 1;
    li "cli/tests/sandbox_cloud_config.rs" External_root "codex_utils_absolute_path" "" 12 12 "" "" "codex_utils_absolute_path::AbsolutePathBuf" 1;
    li "cli/tests/sandbox_cloud_config.rs" External_root "codex_utils_cargo_bin" "" 13 13 "" "" "codex_utils_cargo_bin::cargo_bin" 1;
    li "cli/tests/sandbox_cloud_config.rs" External_root "pretty_assertions" "" 14 14 "" "" "pretty_assertions::assert_eq" 1;
    li "cli/tests/sandbox_cloud_config.rs" External_root "pretty_assertions" "" 16 16 "cfg(target_os = \"linux\")" "" "pretty_assertions::assert_ne" 1;
    li "cli/tests/sandbox_cloud_config.rs" External_root "serde_json" "" 17 17 "" "" "serde_json::Value" 1;
    li "cli/tests/sandbox_cloud_config.rs" External_root "serde_json" "" 18 18 "" "" "serde_json::json" 1;
    li "cli/tests/sandbox_cloud_config.rs" External_root "tempfile" "" 19 19 "" "" "tempfile::TempDir" 1;
    li "cli/tests/sandbox_cloud_config.rs" External_root "wiremock" "" 20 20 "" "" "wiremock::Mock" 1;
    li "cli/tests/sandbox_cloud_config.rs" External_root "wiremock" "" 21 21 "" "" "wiremock::MockServer" 1;
    li "cli/tests/sandbox_cloud_config.rs" External_root "wiremock" "" 22 22 "" "" "wiremock::ResponseTemplate" 1;
    li "cli/tests/sandbox_cloud_config.rs" External_root "wiremock" "" 23 23 "" "" "wiremock::matchers::header" 1;
    li "cli/tests/sandbox_cloud_config.rs" External_root "wiremock" "" 24 24 "" "" "wiremock::matchers::method" 1;
    li "cli/tests/sandbox_cloud_config.rs" External_root "wiremock" "" 25 25 "" "" "wiremock::matchers::path" 1;

    (* cli/tests/sandbox_network_proxy.rs *)
    li "cli/tests/sandbox_network_proxy.rs" Std_root "std" "" 3 3 "" "" "std::net::TcpListener" 1;
    li "cli/tests/sandbox_network_proxy.rs" External_root "anyhow" "" 5 5 "" "" "anyhow::Result" 1;
    li "cli/tests/sandbox_network_proxy.rs" External_root "tempfile" "" 6 6 "" "" "tempfile::TempDir" 1;
    li "cli/tests/sandbox_network_proxy.rs" External_root "wiremock" "" 7 7 "" "" "wiremock::Mock" 1;
    li "cli/tests/sandbox_network_proxy.rs" External_root "wiremock" "" 8 8 "" "" "wiremock::MockServer" 1;
    li "cli/tests/sandbox_network_proxy.rs" External_root "wiremock" "" 9 9 "" "" "wiremock::ResponseTemplate" 1;
    li "cli/tests/sandbox_network_proxy.rs" External_root "wiremock" "" 10 10 "" "" "wiremock::matchers::method" 1;
    li "cli/tests/sandbox_network_proxy.rs" External_root "wiremock" "" 11 11 "" "" "wiremock::matchers::path" 1;

    (* cli/tests/sandbox_tty.rs *)
    li "cli/tests/sandbox_tty.rs" Std_root "std" "" 5 5 "" "" "std::collections::HashMap" 1;
    li "cli/tests/sandbox_tty.rs" Std_root "std" "" 6 6 "" "" "std::path::Path" 1;
    li "cli/tests/sandbox_tty.rs" Std_root "std" "" 7 7 "" "" "std::process::Command" 1;
    li "cli/tests/sandbox_tty.rs" Std_root "std" "" 8 8 "" "" "std::time::Duration" 1;
    li "cli/tests/sandbox_tty.rs" External_root "anyhow" "" 10 10 "" "a" "anyhow::Context as _" 1;
    li "cli/tests/sandbox_tty.rs" External_root "codex_utils_pty" "" 11 11 "" "" "codex_utils_pty::SpawnedProcess" 1;
    li "cli/tests/sandbox_tty.rs" External_root "codex_utils_pty" "" 12 12 "" "" "codex_utils_pty::TerminalSize" 1;
    li "cli/tests/sandbox_tty.rs" External_root "codex_utils_pty" "" 13 13 "" "" "codex_utils_pty::spawn_pty_process" 1;
    li "cli/tests/sandbox_tty.rs" External_root "pretty_assertions" "" 14 14 "" "" "pretty_assertions::assert_eq" 1;
    li "cli/tests/sandbox_tty.rs" External_root "tempfile" "" 15 15 "" "" "tempfile::TempDir" 1;

    (* cli/tests/sandbox_uninstall.rs *)
    li "cli/tests/sandbox_uninstall.rs" External_root "anyhow" "" 3 3 "" "" "anyhow::Result" 1;
    li "cli/tests/sandbox_uninstall.rs" External_root "predicates" "" 4 4 "" "" "predicates::str::contains" 1;
    li "cli/tests/sandbox_uninstall.rs" External_root "pretty_assertions" "" 5 5 "" "" "pretty_assertions::assert_eq" 1;
    li "cli/tests/sandbox_uninstall.rs" External_root "tempfile" "" 6 6 "" "" "tempfile::TempDir" 1;

    (* cli/tests/shared_sandbox_launcher.rs *)
    li "cli/tests/shared_sandbox_launcher.rs" External_root "anyhow" "" 4 4 "" "" "anyhow::Context" 1;
    li "cli/tests/shared_sandbox_launcher.rs" External_root "anyhow" "" 5 5 "" "" "anyhow::Result" 1;
    li "cli/tests/shared_sandbox_launcher.rs" External_root "base64" "" 6 6 "" "" "base64::Engine" 1;
    li "cli/tests/shared_sandbox_launcher.rs" External_root "base64" "" 7 7 "" "a" "base64::engine::general_purpose::STANDARD as BASE64" 1;
    li "cli/tests/shared_sandbox_launcher.rs" External_root "pretty_assertions" "" 8 8 "" "" "pretty_assertions::assert_eq" 1;
    li "cli/tests/shared_sandbox_launcher.rs" External_root "serde_json" "" 9 9 "" "" "serde_json::Value" 1;
    li "cli/tests/shared_sandbox_launcher.rs" External_root "serde_json" "" 10 10 "" "" "serde_json::json" 1;
    li "cli/tests/shared_sandbox_launcher.rs" Std_root "std" "" 11 11 "" "" "std::process::Stdio" 1;
    li "cli/tests/shared_sandbox_launcher.rs" External_root "tempfile" "" 12 12 "" "" "tempfile::TempDir" 1;
    li "cli/tests/shared_sandbox_launcher.rs" External_root "tokio" "" 13 13 "" "" "tokio::io::AsyncBufReadExt" 1;
    li "cli/tests/shared_sandbox_launcher.rs" External_root "tokio" "" 14 14 "" "" "tokio::io::AsyncRead" 1;
    li "cli/tests/shared_sandbox_launcher.rs" External_root "tokio" "" 15 15 "" "" "tokio::io::AsyncWriteExt" 1;
    li "cli/tests/shared_sandbox_launcher.rs" External_root "tokio" "" 16 16 "" "" "tokio::io::BufReader" 1;
    li "cli/tests/shared_sandbox_launcher.rs" External_root "tokio" "" 17 17 "" "" "tokio::io::Lines" 1;
    li "cli/tests/shared_sandbox_launcher.rs" External_root "tokio" "" 18 18 "" "" "tokio::process::Child" 1;
    li "cli/tests/shared_sandbox_launcher.rs" External_root "tokio" "" 19 19 "" "" "tokio::process::ChildStdin" 1;
    li "cli/tests/shared_sandbox_launcher.rs" External_root "tokio" "" 20 20 "" "" "tokio::process::ChildStdout" 1;
    li "cli/tests/shared_sandbox_launcher.rs" External_root "tokio" "" 21 21 "" "" "tokio::process::Command" 1;
    li "cli/tests/shared_sandbox_launcher.rs" External_root "tokio" "" 22 22 "" "" "tokio::time::Duration" 1;
    li "cli/tests/shared_sandbox_launcher.rs" External_root "tokio" "" 23 23 "" "" "tokio::time::timeout" 1;

    (* cli/tests/statsig_startup.rs *)
    li "cli/tests/statsig_startup.rs" External_root "anyhow" "" 3 3 "" "" "anyhow::Result" 1;
    li "cli/tests/statsig_startup.rs" External_root "app_test_support" "" 4 4 "" "" "app_test_support::ChatGptAuthFixture" 1;
    li "cli/tests/statsig_startup.rs" External_root "app_test_support" "" 5 5 "" "" "app_test_support::mount_workspace_routing" 1;
    li "cli/tests/statsig_startup.rs" External_root "app_test_support" "" 6 6 "" "" "app_test_support::write_chatgpt_auth" 1;
    li "cli/tests/statsig_startup.rs" External_root "codex_config" "" 7 7 "" "" "codex_config::types::AuthCredentialsStoreMode" 1;
    li "cli/tests/statsig_startup.rs" External_root "codex_utils_cargo_bin" "" 8 8 "" "" "codex_utils_cargo_bin::cargo_bin" 1;
    li "cli/tests/statsig_startup.rs" External_root "codex_utils_pty" "" 9 9 "" "" "codex_utils_pty::ChildFds" 1;
    li "cli/tests/statsig_startup.rs" External_root "codex_utils_pty" "" 10 10 "" "" "codex_utils_pty::TerminalSize" 1;
    li "cli/tests/statsig_startup.rs" External_root "codex_utils_pty" "" 11 11 "" "" "codex_utils_pty::spawn_pipe_process" 1;
    li "cli/tests/statsig_startup.rs" External_root "codex_utils_pty" "" 12 12 "" "" "codex_utils_pty::spawn_pty_process" 1;
    li "cli/tests/statsig_startup.rs" External_root "core_test_support" "" 13 13 "" "" "core_test_support::runtime_auth::with_harness_proxy" 1;
    li "cli/tests/statsig_startup.rs" External_root "serde_json" "" 14 14 "" "" "serde_json::json" 1;
    li "cli/tests/statsig_startup.rs" Std_root "std" "" 15 15 "" "" "std::time::Duration" 1;
    li "cli/tests/statsig_startup.rs" External_root "wiremock" "" 16 16 "" "" "wiremock::Mock" 1;
    li "cli/tests/statsig_startup.rs" External_root "wiremock" "" 17 17 "" "" "wiremock::MockServer" 1;
    li "cli/tests/statsig_startup.rs" External_root "wiremock" "" 18 18 "" "" "wiremock::ResponseTemplate" 1;
    li "cli/tests/statsig_startup.rs" External_root "wiremock" "" 19 19 "" "" "wiremock::matchers::body_partial_json" 1;
    li "cli/tests/statsig_startup.rs" External_root "wiremock" "" 20 20 "" "" "wiremock::matchers::header" 1;
    li "cli/tests/statsig_startup.rs" External_root "wiremock" "" 21 21 "" "" "wiremock::matchers::header_regex" 1;
    li "cli/tests/statsig_startup.rs" External_root "wiremock" "" 22 22 "" "" "wiremock::matchers::method" 1;
    li "cli/tests/statsig_startup.rs" External_root "wiremock" "" 23 23 "" "" "wiremock::matchers::path" 1;

    (* cli/tests/update.rs *)
    li "cli/tests/update.rs" External_root "anyhow" "" 1 1 "" "" "anyhow::Result" 1;
    li "cli/tests/update.rs" External_root "predicates" "" 2 2 "" "" "predicates::str::contains" 1;
    li "cli/tests/update.rs" Std_root "std" "" 3 3 "" "" "std::path::Path" 1;
    li "cli/tests/update.rs" External_root "tempfile" "" 4 4 "" "" "tempfile::TempDir" 1;

    (* cli/tests/worktree.rs *)
    li "cli/tests/worktree.rs" External_root "anyhow" "" 3 3 "" "a" "anyhow::Context as _" 1;
    li "cli/tests/worktree.rs" External_root "codex_protocol" "" 4 4 "" "" "codex_protocol::config_types::WebSearchMode" 1;
    li "cli/tests/worktree.rs" External_root "pretty_assertions" "" 5 5 "" "" "pretty_assertions::assert_eq" 1;
    li "cli/tests/worktree.rs" External_root "serde_json" "" 6 6 "" "" "serde_json::Value" 1;
    li "cli/tests/worktree.rs" Std_root "std" "" 7 7 "" "" "std::collections::HashMap" 1;
    li "cli/tests/worktree.rs" Std_root "std" "" 8 8 "" "" "std::fs" 1;
    li "cli/tests/worktree.rs" Std_root "std" "" 9 9 "" "a" "std::io::Write as _" 1;
    li "cli/tests/worktree.rs" Std_root "std" "" 10 10 "" "" "std::path::Path" 1;
    li "cli/tests/worktree.rs" Std_root "std" "" 11 11 "" "" "std::process::Command" 1;
    li "cli/tests/worktree.rs" Std_root "std" "" 12 12 "" "" "std::time::Duration" 1;
    li "cli/tests/worktree.rs" Std_root "std" "" 13 13 "" "" "std::time::Instant" 1;
    li "cli/tests/worktree.rs" External_root "tempfile" "" 15 15 "cfg(not(unix))" "" "tempfile::TempDir" 1;
    li "cli/tests/worktree.rs" External_root "wiremock" "" 16 16 "" "" "wiremock::Mock" 1;
    li "cli/tests/worktree.rs" External_root "wiremock" "" 17 17 "" "" "wiremock::MockServer" 1;
    li "cli/tests/worktree.rs" External_root "wiremock" "" 18 18 "" "" "wiremock::ResponseTemplate" 1;

    (* exec/tests/event_processor_with_json_output.rs *)
    li "exec/tests/event_processor_with_json_output.rs" External_root "codex_app_server_protocol" "" 1 1 "" "a" "codex_app_server_protocol::CollabAgentState as ApiCollabAgentState" 1;
    li "exec/tests/event_processor_with_json_output.rs" External_root "codex_app_server_protocol" "" 2 2 "" "a" "codex_app_server_protocol::CollabAgentStatus as ApiCollabAgentStatus" 1;
    li "exec/tests/event_processor_with_json_output.rs" External_root "codex_app_server_protocol" "" 3 3 "" "" "codex_app_server_protocol::CollabAgentTool" 1;
    li "exec/tests/event_processor_with_json_output.rs" External_root "codex_app_server_protocol" "" 4 4 "" "a" "codex_app_server_protocol::CollabAgentToolCallStatus as ApiCollabAgentToolCallStatus" 1;
    li "exec/tests/event_processor_with_json_output.rs" External_root "codex_app_server_protocol" "" 5 5 "" "" "codex_app_server_protocol::CommandAction" 1;
    li "exec/tests/event_processor_with_json_output.rs" External_root "codex_app_server_protocol" "" 6 6 "" "" "codex_app_server_protocol::CommandExecutionSource" 1;
    li "exec/tests/event_processor_with_json_output.rs" External_root "codex_app_server_protocol" "" 7 7 "" "a" "codex_app_server_protocol::CommandExecutionStatus as ApiCommandExecutionStatus" 1;
    li "exec/tests/event_processor_with_json_output.rs" External_root "codex_app_server_protocol" "" 8 8 "" "" "codex_app_server_protocol::ErrorNotification" 1;
    li "exec/tests/event_processor_with_json_output.rs" External_root "codex_app_server_protocol" "" 9 9 "" "a" "codex_app_server_protocol::FileUpdateChange as ApiFileUpdateChange" 1;
    li "exec/tests/event_processor_with_json_output.rs" External_root "codex_app_server_protocol" "" 10 10 "" "" "codex_app_server_protocol::ItemCompletedNotification" 1;
    li "exec/tests/event_processor_with_json_output.rs" External_root "codex_app_server_protocol" "" 11 11 "" "" "codex_app_server_protocol::ItemStartedNotification" 1;
    li "exec/tests/event_processor_with_json_output.rs" External_root "codex_app_server_protocol" "" 12 12 "" "" "codex_app_server_protocol::McpToolCallError" 1;
    li "exec/tests/event_processor_with_json_output.rs" External_root "codex_app_server_protocol" "" 13 13 "" "" "codex_app_server_protocol::McpToolCallProgressNotification" 1;
    li "exec/tests/event_processor_with_json_output.rs" External_root "codex_app_server_protocol" "" 14 14 "" "" "codex_app_server_protocol::McpToolCallResult" 1;
    li "exec/tests/event_processor_with_json_output.rs" External_root "codex_app_server_protocol" "" 15 15 "" "a" "codex_app_server_protocol::McpToolCallStatus as ApiMcpToolCallStatus" 1;
    li "exec/tests/event_processor_with_json_output.rs" External_root "codex_app_server_protocol" "" 16 16 "" "a" "codex_app_server_protocol::PatchApplyStatus as ApiPatchApplyStatus" 1;
    li "exec/tests/event_processor_with_json_output.rs" External_root "codex_app_server_protocol" "" 17 17 "" "a" "codex_app_server_protocol::PatchChangeKind as ApiPatchChangeKind" 1;
    li "exec/tests/event_processor_with_json_output.rs" External_root "codex_app_server_protocol" "" 18 18 "" "" "codex_app_server_protocol::ServerNotification" 1;
    li "exec/tests/event_processor_with_json_output.rs" External_root "codex_app_server_protocol" "" 19 19 "" "" "codex_app_server_protocol::ThreadItem" 1;
    li "exec/tests/event_processor_with_json_output.rs" External_root "codex_app_server_protocol" "" 20 20 "" "" "codex_app_server_protocol::ThreadItemPayload" 1;
    li "exec/tests/event_processor_with_json_output.rs" External_root "codex_app_server_protocol" "" 21 21 "" "" "codex_app_server_protocol::ThreadTokenUsage" 1;
    li "exec/tests/event_processor_with_json_output.rs" External_root "codex_app_server_protocol" "" 22 22 "" "" "codex_app_server_protocol::TokenUsageBreakdown" 1;
    li "exec/tests/event_processor_with_json_output.rs" External_root "codex_app_server_protocol" "" 23 23 "" "" "codex_app_server_protocol::Turn" 1;
    li "exec/tests/event_processor_with_json_output.rs" External_root "codex_app_server_protocol" "" 24 24 "" "" "codex_app_server_protocol::TurnCompletedNotification" 1;
    li "exec/tests/event_processor_with_json_output.rs" External_root "codex_app_server_protocol" "" 25 25 "" "" "codex_app_server_protocol::TurnError" 1;
    li "exec/tests/event_processor_with_json_output.rs" External_root "codex_app_server_protocol" "" 26 26 "" "" "codex_app_server_protocol::TurnPlanStep" 1;
    li "exec/tests/event_processor_with_json_output.rs" External_root "codex_app_server_protocol" "" 27 27 "" "" "codex_app_server_protocol::TurnPlanStepStatus" 1;
    li "exec/tests/event_processor_with_json_output.rs" External_root "codex_app_server_protocol" "" 28 28 "" "" "codex_app_server_protocol::TurnPlanUpdatedNotification" 1;
    li "exec/tests/event_processor_with_json_output.rs" External_root "codex_app_server_protocol" "" 29 29 "" "" "codex_app_server_protocol::TurnStartedNotification" 1;
    li "exec/tests/event_processor_with_json_output.rs" External_root "codex_app_server_protocol" "" 30 30 "" "" "codex_app_server_protocol::TurnStatus" 1;
    li "exec/tests/event_processor_with_json_output.rs" External_root "codex_app_server_protocol" "" 31 31 "" "a" "codex_app_server_protocol::WebSearchAction as ApiWebSearchAction" 1;
    li "exec/tests/event_processor_with_json_output.rs" External_root "codex_app_server_protocol" "" 32 32 "" "a" "codex_app_server_protocol::WebSearchItem as ApiWebSearchItem" 1;
    li "exec/tests/event_processor_with_json_output.rs" External_root "codex_protocol" "" 33 33 "" "" "codex_protocol::SessionId" 1;
    li "exec/tests/event_processor_with_json_output.rs" External_root "codex_protocol" "" 34 34 "" "" "codex_protocol::ThreadId" 1;
    li "exec/tests/event_processor_with_json_output.rs" External_root "codex_protocol" "" 35 35 "" "" "codex_protocol::models::MessagePhase" 1;
    li "exec/tests/event_processor_with_json_output.rs" External_root "codex_protocol" "" 36 36 "" "" "codex_protocol::models::PermissionProfile" 1;
    li "exec/tests/event_processor_with_json_output.rs" External_root "codex_protocol" "" 37 37 "" "" "codex_protocol::models::WebSearchAction" 1;
    li "exec/tests/event_processor_with_json_output.rs" External_root "codex_protocol" "" 38 38 "" "" "codex_protocol::protocol::AskForApproval" 1;
    li "exec/tests/event_processor_with_json_output.rs" External_root "codex_protocol" "" 39 39 "" "" "codex_protocol::protocol::SessionConfiguredEvent" 1;
    li "exec/tests/event_processor_with_json_output.rs" External_root "codex_protocol" "" 40 40 "" "" "codex_protocol::protocol::TokenUsageInfo" 1;
    li "exec/tests/event_processor_with_json_output.rs" External_root "codex_utils_absolute_path" "" 41 41 "" "" "codex_utils_absolute_path::test_support::PathBufExt" 1;
    li "exec/tests/event_processor_with_json_output.rs" External_root "codex_utils_absolute_path" "" 42 42 "" "" "codex_utils_absolute_path::test_support::test_path_buf" 1;
    li "exec/tests/event_processor_with_json_output.rs" External_root "core_test_support" "" 43 43 "" "" "core_test_support::responses" 1;
    li "exec/tests/event_processor_with_json_output.rs" External_root "core_test_support" "" 44 44 "" "" "core_test_support::test_codex_exec::test_codex_exec" 1;
    li "exec/tests/event_processor_with_json_output.rs" External_root "pretty_assertions" "" 45 45 "" "" "pretty_assertions::assert_eq" 1;
    li "exec/tests/event_processor_with_json_output.rs" External_root "serde_json" "" 46 46 "" "" "serde_json::Value" 1;
    li "exec/tests/event_processor_with_json_output.rs" External_root "serde_json" "" 47 47 "" "" "serde_json::json" 1;
    li "exec/tests/event_processor_with_json_output.rs" External_root "codex_exec" "" 49 49 "" "" "codex_exec::AgentMessageItem" 1;
    li "exec/tests/event_processor_with_json_output.rs" External_root "codex_exec" "" 50 50 "" "" "codex_exec::CodexStatus" 1;
    li "exec/tests/event_processor_with_json_output.rs" External_root "codex_exec" "" 51 51 "" "" "codex_exec::CollabAgentState" 1;
    li "exec/tests/event_processor_with_json_output.rs" External_root "codex_exec" "" 52 52 "" "" "codex_exec::CollabAgentStatus" 1;
    li "exec/tests/event_processor_with_json_output.rs" External_root "codex_exec" "" 53 53 "" "" "codex_exec::CollabTool" 1;
    li "exec/tests/event_processor_with_json_output.rs" External_root "codex_exec" "" 54 54 "" "" "codex_exec::CollabToolCallItem" 1;
    li "exec/tests/event_processor_with_json_output.rs" External_root "codex_exec" "" 55 55 "" "" "codex_exec::CollabToolCallStatus" 1;
    li "exec/tests/event_processor_with_json_output.rs" External_root "codex_exec" "" 56 56 "" "" "codex_exec::CollectedThreadEvents" 1;
    li "exec/tests/event_processor_with_json_output.rs" External_root "codex_exec" "" 57 57 "" "" "codex_exec::CommandExecutionItem" 1;
    li "exec/tests/event_processor_with_json_output.rs" External_root "codex_exec" "" 58 58 "" "" "codex_exec::CommandExecutionStatus" 1;
    li "exec/tests/event_processor_with_json_output.rs" External_root "codex_exec" "" 59 59 "" "" "codex_exec::ErrorItem" 1;
    li "exec/tests/event_processor_with_json_output.rs" External_root "codex_exec" "" 60 60 "" "" "codex_exec::ErrorSeverity" 1;
    li "exec/tests/event_processor_with_json_output.rs" External_root "codex_exec" "" 61 61 "" "" "codex_exec::EventProcessorWithJsonOutput" 1;
    li "exec/tests/event_processor_with_json_output.rs" External_root "codex_exec" "" 62 62 "" "" "codex_exec::ExecThreadItem" 1;
    li "exec/tests/event_processor_with_json_output.rs" External_root "codex_exec" "" 63 63 "" "" "codex_exec::FileChangeItem" 1;
    li "exec/tests/event_processor_with_json_output.rs" External_root "codex_exec" "" 64 64 "" "a" "codex_exec::FileUpdateChange as ExecFileUpdateChange" 1;
    li "exec/tests/event_processor_with_json_output.rs" External_root "codex_exec" "" 65 65 "" "" "codex_exec::ItemCompletedEvent" 1;
    li "exec/tests/event_processor_with_json_output.rs" External_root "codex_exec" "" 66 66 "" "" "codex_exec::ItemStartedEvent" 1;
    li "exec/tests/event_processor_with_json_output.rs" External_root "codex_exec" "" 67 67 "" "" "codex_exec::ItemUpdatedEvent" 1;
    li "exec/tests/event_processor_with_json_output.rs" External_root "codex_exec" "" 68 68 "" "" "codex_exec::McpToolCallItem" 1;
    li "exec/tests/event_processor_with_json_output.rs" External_root "codex_exec" "" 69 69 "" "" "codex_exec::McpToolCallItemError" 1;
    li "exec/tests/event_processor_with_json_output.rs" External_root "codex_exec" "" 70 70 "" "" "codex_exec::McpToolCallItemResult" 1;
    li "exec/tests/event_processor_with_json_output.rs" External_root "codex_exec" "" 71 71 "" "" "codex_exec::McpToolCallStatus" 1;
    li "exec/tests/event_processor_with_json_output.rs" External_root "codex_exec" "" 72 72 "" "" "codex_exec::PatchApplyStatus" 1;
    li "exec/tests/event_processor_with_json_output.rs" External_root "codex_exec" "" 73 73 "" "" "codex_exec::PatchChangeKind" 1;
    li "exec/tests/event_processor_with_json_output.rs" External_root "codex_exec" "" 74 74 "" "" "codex_exec::ReasoningItem" 1;
    li "exec/tests/event_processor_with_json_output.rs" External_root "codex_exec" "" 75 75 "" "" "codex_exec::ThreadErrorEvent" 1;
    li "exec/tests/event_processor_with_json_output.rs" External_root "codex_exec" "" 76 76 "" "" "codex_exec::ThreadEvent" 1;
    li "exec/tests/event_processor_with_json_output.rs" External_root "codex_exec" "" 77 77 "" "" "codex_exec::ThreadItemDetails" 1;
    li "exec/tests/event_processor_with_json_output.rs" External_root "codex_exec" "" 78 78 "" "" "codex_exec::ThreadStartedEvent" 1;
    li "exec/tests/event_processor_with_json_output.rs" External_root "codex_exec" "" 79 79 "" "" "codex_exec::TodoItem" 1;
    li "exec/tests/event_processor_with_json_output.rs" External_root "codex_exec" "" 80 80 "" "" "codex_exec::TodoListItem" 1;
    li "exec/tests/event_processor_with_json_output.rs" External_root "codex_exec" "" 81 81 "" "" "codex_exec::TurnCompletedEvent" 1;
    li "exec/tests/event_processor_with_json_output.rs" External_root "codex_exec" "" 82 82 "" "" "codex_exec::TurnFailedEvent" 1;
    li "exec/tests/event_processor_with_json_output.rs" External_root "codex_exec" "" 83 83 "" "" "codex_exec::TurnStartedEvent" 1;
    li "exec/tests/event_processor_with_json_output.rs" External_root "codex_exec" "" 84 84 "" "" "codex_exec::Usage" 1;
    li "exec/tests/event_processor_with_json_output.rs" External_root "codex_exec" "" 85 85 "" "" "codex_exec::WebSearchItem" 1;
    li "exec/tests/event_processor_with_json_output.rs" External_root "codex_utils_path_uri" "" 86 86 "" "" "codex_utils_path_uri::EnvironmentPathUri" 1;

    (* exec/tests/suite/add_dir.rs *)
    li "exec/tests/suite/add_dir.rs" External_root "core_test_support" "" 4 4 "" "" "core_test_support::responses" 1;
    li "exec/tests/suite/add_dir.rs" External_root "core_test_support" "" 5 5 "" "" "core_test_support::test_codex_exec::test_codex_exec" 1;

    (* exec/tests/suite/agents_md.rs *)
    li "exec/tests/suite/agents_md.rs" External_root "core_test_support" "" 3 3 "" "" "core_test_support::responses" 1;
    li "exec/tests/suite/agents_md.rs" External_root "core_test_support" "" 4 4 "" "" "core_test_support::test_codex_exec::test_codex_exec" 1;

    (* exec/tests/suite/apply_patch.rs *)
    li "exec/tests/suite/apply_patch.rs" External_root "anyhow" "" 3 3 "" "" "anyhow::Context" 1;
    li "exec/tests/suite/apply_patch.rs" External_root "assert_cmd" "" 4 4 "" "g" "assert_cmd::prelude::*" 1;
    li "exec/tests/suite/apply_patch.rs" External_root "codex_apply_patch" "" 5 5 "" "" "codex_apply_patch::CODEX_CORE_APPLY_PATCH_ARG1" 1;
    li "exec/tests/suite/apply_patch.rs" External_root "core_test_support" "" 6 6 "" "" "core_test_support::responses::ev_apply_patch_custom_tool_call" 1;
    li "exec/tests/suite/apply_patch.rs" External_root "core_test_support" "" 7 7 "" "" "core_test_support::responses::ev_assistant_message" 1;
    li "exec/tests/suite/apply_patch.rs" External_root "core_test_support" "" 8 8 "" "" "core_test_support::responses::ev_completed" 1;
    li "exec/tests/suite/apply_patch.rs" External_root "core_test_support" "" 9 9 "" "" "core_test_support::responses::ev_exec_command_call_with_args" 1;
    li "exec/tests/suite/apply_patch.rs" External_root "core_test_support" "" 10 10 "" "" "core_test_support::responses::mount_sse_sequence" 1;
    li "exec/tests/suite/apply_patch.rs" External_root "core_test_support" "" 11 11 "" "" "core_test_support::responses::sse" 1;
    li "exec/tests/suite/apply_patch.rs" External_root "core_test_support" "" 12 12 "" "" "core_test_support::responses::start_mock_server" 1;
    li "exec/tests/suite/apply_patch.rs" External_root "pretty_assertions" "" 13 13 "" "" "pretty_assertions::assert_eq" 1;
    li "exec/tests/suite/apply_patch.rs" Std_root "std" "" 14 14 "" "" "std::fs" 1;
    li "exec/tests/suite/apply_patch.rs" Std_root "std" "" 15 15 "" "" "std::process::Command" 1;
    li "exec/tests/suite/apply_patch.rs" External_root "tempfile" "" 16 16 "" "" "tempfile::tempdir" 1;
    li "exec/tests/suite/apply_patch.rs" External_root "core_test_support" "fn:test_apply_patch_tool" 53 53 "" "" "core_test_support::skip_if_no_network" 1;
    li "exec/tests/suite/apply_patch.rs" External_root "core_test_support" "fn:test_apply_patch_tool" 54 54 "" "" "core_test_support::test_codex_exec::test_codex_exec" 1;
    li "exec/tests/suite/apply_patch.rs" External_root "core_test_support" "fn:human_output_prints_unchanged_turn_diff_once" 101 101 "" "" "core_test_support::skip_if_no_network" 1;
    li "exec/tests/suite/apply_patch.rs" External_root "core_test_support" "fn:human_output_prints_unchanged_turn_diff_once" 102 102 "" "" "core_test_support::test_codex_exec::test_codex_exec" 1;
    li "exec/tests/suite/apply_patch.rs" External_root "core_test_support" "fn:nested_apply_patch_alias_works_with_restricted_reads" 207 207 "" "" "core_test_support::skip_if_no_network" 1;
    li "exec/tests/suite/apply_patch.rs" External_root "core_test_support" "fn:nested_apply_patch_alias_works_with_restricted_reads" 208 208 "" "" "core_test_support::skip_if_sandbox" 1;
    li "exec/tests/suite/apply_patch.rs" External_root "core_test_support" "fn:nested_apply_patch_alias_works_with_restricted_reads" 209 209 "" "" "core_test_support::test_codex_exec::test_codex_exec" 1;
    li "exec/tests/suite/apply_patch.rs" External_root "core_test_support" "fn:test_apply_patch_freeform_tool" 302 302 "" "" "core_test_support::skip_if_no_network" 1;
    li "exec/tests/suite/apply_patch.rs" External_root "core_test_support" "fn:test_apply_patch_freeform_tool" 303 303 "" "" "core_test_support::test_codex_exec::test_codex_exec" 1;
    li "exec/tests/suite/apply_patch.rs" External_root "codex_login" "fn:shutdown_flushes_completed_turn_and_file_diff" 356 356 "" "" "codex_login::AuthDotJson" 1;
    li "exec/tests/suite/apply_patch.rs" External_root "codex_login" "fn:shutdown_flushes_completed_turn_and_file_diff" 357 357 "" "" "codex_login::AuthKeyringBackendKind" 1;
    li "exec/tests/suite/apply_patch.rs" External_root "codex_login" "fn:shutdown_flushes_completed_turn_and_file_diff" 358 358 "" "" "codex_login::TokenData" 1;
    li "exec/tests/suite/apply_patch.rs" External_root "codex_login" "fn:shutdown_flushes_completed_turn_and_file_diff" 359 359 "" "" "codex_login::save_auth" 1;
    li "exec/tests/suite/apply_patch.rs" External_root "codex_login" "fn:shutdown_flushes_completed_turn_and_file_diff" 360 360 "" "" "codex_login::token_data::IdTokenInfo" 1;
    li "exec/tests/suite/apply_patch.rs" External_root "codex_protocol" "fn:shutdown_flushes_completed_turn_and_file_diff" 361 361 "" "" "codex_protocol::auth::AuthMode" 1;
    li "exec/tests/suite/apply_patch.rs" External_root "core_test_support" "fn:shutdown_flushes_completed_turn_and_file_diff" 362 362 "" "" "core_test_support::skip_if_no_network" 1;
    li "exec/tests/suite/apply_patch.rs" External_root "core_test_support" "fn:shutdown_flushes_completed_turn_and_file_diff" 363 363 "" "" "core_test_support::test_codex_exec::test_codex_exec" 1;
    li "exec/tests/suite/apply_patch.rs" Std_root "std" "fn:shutdown_flushes_completed_turn_and_file_diff" 364 364 "" "" "std::sync::Arc" 1;
    li "exec/tests/suite/apply_patch.rs" Std_root "std" "fn:shutdown_flushes_completed_turn_and_file_diff" 365 365 "" "" "std::sync::atomic::AtomicUsize" 1;
    li "exec/tests/suite/apply_patch.rs" Std_root "std" "fn:shutdown_flushes_completed_turn_and_file_diff" 366 366 "" "" "std::sync::atomic::Ordering" 1;
    li "exec/tests/suite/apply_patch.rs" Std_root "std" "fn:shutdown_flushes_completed_turn_and_file_diff" 367 367 "" "" "std::time::Duration" 1;
    li "exec/tests/suite/apply_patch.rs" External_root "wiremock" "fn:shutdown_flushes_completed_turn_and_file_diff" 368 368 "" "" "wiremock::Mock" 1;
    li "exec/tests/suite/apply_patch.rs" External_root "wiremock" "fn:shutdown_flushes_completed_turn_and_file_diff" 369 369 "" "" "wiremock::ResponseTemplate" 1;
    li "exec/tests/suite/apply_patch.rs" External_root "wiremock" "fn:shutdown_flushes_completed_turn_and_file_diff" 370 370 "" "" "wiremock::matchers::method" 1;

    (* exec/tests/suite/approval_policy.rs *)
    li "exec/tests/suite/approval_policy.rs" External_root "core_test_support" "" 4 4 "" "" "core_test_support::responses" 1;
    li "exec/tests/suite/approval_policy.rs" External_root "core_test_support" "" 5 5 "" "" "core_test_support::test_codex_exec::test_codex_exec" 1;

    (* exec/tests/suite/auth_env.rs *)
    li "exec/tests/suite/auth_env.rs" External_root "core_test_support" "" 2 2 "" "" "core_test_support::responses::ev_completed" 1;
    li "exec/tests/suite/auth_env.rs" External_root "core_test_support" "" 3 3 "" "" "core_test_support::responses::mount_sse_once" 1;
    li "exec/tests/suite/auth_env.rs" External_root "core_test_support" "" 4 4 "" "" "core_test_support::responses::mount_sse_once_match" 1;
    li "exec/tests/suite/auth_env.rs" External_root "core_test_support" "" 5 5 "" "" "core_test_support::responses::sse" 1;
    li "exec/tests/suite/auth_env.rs" External_root "core_test_support" "" 6 6 "" "" "core_test_support::responses::start_mock_server" 1;
    li "exec/tests/suite/auth_env.rs" External_root "core_test_support" "" 7 7 "" "" "core_test_support::responses::start_sse_server" 1;
    li "exec/tests/suite/auth_env.rs" External_root "core_test_support" "" 8 8 "" "" "core_test_support::test_codex_exec::test_codex_exec" 1;
    li "exec/tests/suite/auth_env.rs" External_root "serde_json" "" 9 9 "" "" "serde_json::json" 1;
    li "exec/tests/suite/auth_env.rs" External_root "wiremock" "" 10 10 "" "" "wiremock::Mock" 1;
    li "exec/tests/suite/auth_env.rs" External_root "wiremock" "" 11 11 "" "" "wiremock::ResponseTemplate" 1;
    li "exec/tests/suite/auth_env.rs" External_root "wiremock" "" 12 12 "" "" "wiremock::matchers::header" 1;
    li "exec/tests/suite/auth_env.rs" External_root "wiremock" "" 13 13 "" "" "wiremock::matchers::method" 1;
    li "exec/tests/suite/auth_env.rs" External_root "wiremock" "" 14 14 "" "" "wiremock::matchers::path" 1;

    (* exec/tests/suite/completion_backfill_tests.rs *)
    li "exec/tests/suite/completion_backfill_tests.rs" External_root "codex_exec" "" 1 1 "" "" "codex_exec::ThreadEvent" 1;
    li "exec/tests/suite/completion_backfill_tests.rs" External_root "core_test_support" "" 2 2 "" "" "core_test_support::responses" 1;
    li "exec/tests/suite/completion_backfill_tests.rs" External_root "core_test_support" "" 3 3 "" "" "core_test_support::skip_if_no_network" 1;
    li "exec/tests/suite/completion_backfill_tests.rs" External_root "core_test_support" "" 4 4 "" "" "core_test_support::test_codex_exec::test_codex_exec" 1;
    li "exec/tests/suite/completion_backfill_tests.rs" External_root "pretty_assertions" "" 5 5 "" "" "pretty_assertions::assert_eq" 1;
    li "exec/tests/suite/completion_backfill_tests.rs" External_root "serde_json" "" 6 6 "" "" "serde_json::Value" 1;
    li "exec/tests/suite/completion_backfill_tests.rs" External_root "serde_json" "" 7 7 "" "" "serde_json::json" 1;

    (* exec/tests/suite/cyber_access_program_tests.rs *)
    li "exec/tests/suite/cyber_access_program_tests.rs" External_root "core_test_support" "" 3 3 "" "" "core_test_support::responses" 1;
    li "exec/tests/suite/cyber_access_program_tests.rs" External_root "core_test_support" "" 4 4 "" "" "core_test_support::skip_if_no_network" 1;
    li "exec/tests/suite/cyber_access_program_tests.rs" External_root "core_test_support" "" 5 5 "" "" "core_test_support::test_codex_exec::test_codex_exec" 1;
    li "exec/tests/suite/cyber_access_program_tests.rs" External_root "pretty_assertions" "" 6 6 "" "" "pretty_assertions::assert_eq" 1;
    li "exec/tests/suite/cyber_access_program_tests.rs" External_root "serde_json" "" 7 7 "" "" "serde_json::Value" 1;
    li "exec/tests/suite/cyber_access_program_tests.rs" External_root "serde_json" "" 8 8 "" "" "serde_json::json" 1;

    (* exec/tests/suite/daybreak.rs *)
    li "exec/tests/suite/daybreak.rs" External_root "anyhow" "" 1 1 "" "" "anyhow::Context" 1;
    li "exec/tests/suite/daybreak.rs" External_root "core_test_support" "" 2 2 "" "" "core_test_support::responses" 1;
    li "exec/tests/suite/daybreak.rs" External_root "core_test_support" "" 3 3 "" "" "core_test_support::test_codex_exec::TestCodexExecBuilder" 1;
    li "exec/tests/suite/daybreak.rs" External_root "core_test_support" "" 4 4 "" "" "core_test_support::test_codex_exec::test_codex_exec" 1;
    li "exec/tests/suite/daybreak.rs" External_root "predicates" "" 5 5 "" "g" "predicates::prelude::*" 1;
    li "exec/tests/suite/daybreak.rs" External_root "pretty_assertions" "" 6 6 "" "" "pretty_assertions::assert_eq" 1;
    li "exec/tests/suite/daybreak.rs" External_root "serde_json" "" 7 7 "" "" "serde_json::json" 1;

    (* exec/tests/suite/ephemeral.rs *)
    li "exec/tests/suite/ephemeral.rs" External_root "core_test_support" "" 4 4 "" "" "core_test_support::responses" 1;
    li "exec/tests/suite/ephemeral.rs" External_root "core_test_support" "" 5 5 "" "" "core_test_support::skip_if_no_network" 1;
    li "exec/tests/suite/ephemeral.rs" External_root "core_test_support" "" 6 6 "" "" "core_test_support::test_codex_exec::test_codex_exec" 1;
    li "exec/tests/suite/ephemeral.rs" External_root "walkdir" "" 7 7 "" "" "walkdir::WalkDir" 1;
    li "exec/tests/suite/ephemeral.rs" External_root "wiremock" "" 8 8 "" "" "wiremock::MockServer" 1;

    (* exec/tests/suite/hooks.rs *)
    li "exec/tests/suite/hooks.rs" External_root "core_test_support" "" 3 3 "" "" "core_test_support::responses" 1;
    li "exec/tests/suite/hooks.rs" External_root "core_test_support" "" 4 4 "" "" "core_test_support::test_codex_exec::test_codex_exec" 1;
    li "exec/tests/suite/hooks.rs" External_root "serde_json" "" 5 5 "" "" "serde_json::json" 1;

    (* exec/tests/suite/mcp_required_exit.rs *)
    li "exec/tests/suite/mcp_required_exit.rs" External_root "codex_core" "" 1 1 "" "" "codex_core::config::set_project_trust_level" 1;
    li "exec/tests/suite/mcp_required_exit.rs" External_root "codex_protocol" "" 2 2 "" "" "codex_protocol::config_types::TrustLevel" 1;
    li "exec/tests/suite/mcp_required_exit.rs" External_root "core_test_support" "" 3 3 "" "" "core_test_support::responses" 1;
    li "exec/tests/suite/mcp_required_exit.rs" External_root "core_test_support" "" 4 4 "" "" "core_test_support::test_codex_exec::test_codex_exec" 1;
    li "exec/tests/suite/mcp_required_exit.rs" External_root "predicates" "" 5 5 "" "" "predicates::str::contains" 1;
    li "exec/tests/suite/mcp_required_exit.rs" External_root "pretty_assertions" "" 6 6 "" "" "pretty_assertions::assert_eq" 1;
    li "exec/tests/suite/mcp_required_exit.rs" External_root "serde_json" "" 7 7 "" "" "serde_json::Value" 1;
    li "exec/tests/suite/mcp_required_exit.rs" External_root "serde_json" "" 8 8 "" "" "serde_json::json" 1;
    li "exec/tests/suite/mcp_required_exit.rs" Std_root "std" "" 9 9 "" "" "std::fs" 1;
    li "exec/tests/suite/mcp_required_exit.rs" Std_root "std" "" 10 10 "" "" "std::net::TcpListener" 1;
    li "exec/tests/suite/mcp_required_exit.rs" External_root "wiremock" "" 11 11 "" "" "wiremock::Mock" 1;
    li "exec/tests/suite/mcp_required_exit.rs" External_root "wiremock" "" 12 12 "" "" "wiremock::Request" 1;
    li "exec/tests/suite/mcp_required_exit.rs" External_root "wiremock" "" 13 13 "" "" "wiremock::ResponseTemplate" 1;
    li "exec/tests/suite/mcp_required_exit.rs" External_root "wiremock" "" 14 14 "" "" "wiremock::matchers::body_partial_json" 1;
    li "exec/tests/suite/mcp_required_exit.rs" External_root "wiremock" "" 15 15 "" "" "wiremock::matchers::method" 1;
    li "exec/tests/suite/mcp_required_exit.rs" External_root "wiremock" "" 16 16 "" "" "wiremock::matchers::path" 1;

    (* exec/tests/suite/memories.rs *)
    li "exec/tests/suite/memories.rs" External_root "core_test_support" "" 3 3 "" "" "core_test_support::responses" 1;
    li "exec/tests/suite/memories.rs" External_root "core_test_support" "" 4 4 "" "" "core_test_support::test_codex_exec::test_codex_exec" 1;

    (* exec/tests/suite/originator.rs *)
    li "exec/tests/suite/originator.rs" External_root "codex_login" "" 4 4 "" "" "codex_login::default_client::CODEX_INTERNAL_ORIGINATOR_OVERRIDE_ENV_VAR" 1;
    li "exec/tests/suite/originator.rs" External_root "core_test_support" "" 5 5 "" "" "core_test_support::responses" 1;
    li "exec/tests/suite/originator.rs" External_root "core_test_support" "" 6 6 "" "" "core_test_support::test_codex_exec::test_codex_exec" 1;
    li "exec/tests/suite/originator.rs" External_root "wiremock" "" 7 7 "" "" "wiremock::matchers::header" 1;

    (* exec/tests/suite/output_last_message.rs *)
    li "exec/tests/suite/output_last_message.rs" External_root "core_test_support" "" 5 5 "" "" "core_test_support::responses" 1;
    li "exec/tests/suite/output_last_message.rs" External_root "core_test_support" "" 6 6 "" "" "core_test_support::test_codex_exec::test_codex_exec" 1;
    li "exec/tests/suite/output_last_message.rs" External_root "pretty_assertions" "" 7 7 "" "" "pretty_assertions::assert_eq" 1;
    li "exec/tests/suite/output_last_message.rs" External_root "tokio" "fn:sigterm_interrupts_a_blocked_last_message_pipe" 114 114 "" "" "tokio::io::AsyncReadExt" 1;

    (* exec/tests/suite/output_schema.rs *)
    li "exec/tests/suite/output_schema.rs" External_root "core_test_support" "" 4 4 "cfg(not(target_os = \"windows\"))" "" "core_test_support::responses" 1;
    li "exec/tests/suite/output_schema.rs" External_root "core_test_support" "" 5 5 "" "" "core_test_support::test_codex_exec::test_codex_exec" 1;
    li "exec/tests/suite/output_schema.rs" External_root "serde_json" "" 7 7 "cfg(not(target_os = \"windows\"))" "" "serde_json::Value" 1;

    (* exec/tests/suite/prompt_stdin.rs *)
    li "exec/tests/suite/prompt_stdin.rs" External_root "core_test_support" "" 4 4 "" "" "core_test_support::responses" 1;
    li "exec/tests/suite/prompt_stdin.rs" External_root "core_test_support" "" 5 5 "" "" "core_test_support::test_codex_exec::test_codex_exec" 1;
    li "exec/tests/suite/prompt_stdin.rs" External_root "predicates" "" 6 6 "" "" "predicates::str::contains" 1;

    (* exec/tests/suite/resume.rs *)
    li "exec/tests/suite/resume.rs" External_root "anyhow" "" 2 2 "" "" "anyhow::Context" 1;
    li "exec/tests/suite/resume.rs" External_root "codex_core" "" 3 3 "" "" "codex_core::config::ConfigBuilder" 1;
    li "exec/tests/suite/resume.rs" External_root "codex_core" "" 4 4 "" "" "codex_core::init_state_db" 1;
    li "exec/tests/suite/resume.rs" External_root "codex_protocol" "" 5 5 "" "" "codex_protocol::ThreadId" 1;
    li "exec/tests/suite/resume.rs" External_root "core_test_support" "" 6 6 "" "" "core_test_support::responses" 1;
    li "exec/tests/suite/resume.rs" External_root "core_test_support" "" 7 7 "" "" "core_test_support::skip_if_no_network" 1;
    li "exec/tests/suite/resume.rs" External_root "core_test_support" "" 8 8 "" "" "core_test_support::test_codex_exec::test_codex_exec" 1;
    li "exec/tests/suite/resume.rs" External_root "pretty_assertions" "" 9 9 "" "" "pretty_assertions::assert_eq" 1;
    li "exec/tests/suite/resume.rs" External_root "serde_json" "" 10 10 "" "" "serde_json::Value" 1;
    li "exec/tests/suite/resume.rs" Std_root "std" "" 11 11 "" "" "std::process::Stdio" 1;
    li "exec/tests/suite/resume.rs" Std_root "std" "" 12 12 "" "" "std::string::ToString" 1;
    li "exec/tests/suite/resume.rs" External_root "tempfile" "" 13 13 "" "" "tempfile::TempDir" 1;
    li "exec/tests/suite/resume.rs" External_root "uuid" "" 14 14 "" "" "uuid::Uuid" 1;
    li "exec/tests/suite/resume.rs" External_root "walkdir" "" 15 15 "" "" "walkdir::WalkDir" 1;
    li "exec/tests/suite/resume.rs" External_root "wiremock" "" 16 16 "" "" "wiremock::MockServer" 1;
    li "exec/tests/suite/resume.rs" External_root "codex_protocol" "fn:exec_resume_preserves_explicit_legacy_workspace_settings" 1077 1077 "" "" "codex_protocol::permissions::FileSystemPath" 1;
    li "exec/tests/suite/resume.rs" External_root "codex_protocol" "fn:exec_resume_preserves_explicit_legacy_workspace_settings" 1078 1078 "" "" "codex_protocol::permissions::FileSystemSpecialPath" 1;

    (* exec/tests/suite/sandbox.rs *)
    li "exec/tests/suite/sandbox.rs" External_root "codex_core" "" 2 2 "" "" "codex_core::spawn::StdioPolicy" 1;
    li "exec/tests/suite/sandbox.rs" External_root "codex_protocol" "" 3 3 "" "" "codex_protocol::models::PermissionProfile" 1;
    li "exec/tests/suite/sandbox.rs" External_root "codex_protocol" "" 4 4 "" "" "codex_protocol::permissions::NetworkSandboxPolicy" 1;
    li "exec/tests/suite/sandbox.rs" External_root "codex_utils_absolute_path" "" 5 5 "" "" "codex_utils_absolute_path::AbsolutePathBuf" 1;
    li "exec/tests/suite/sandbox.rs" External_root "codex_utils_absolute_path" "" 6 6 "" "" "codex_utils_absolute_path::test_support::PathBufExt" 1;
    li "exec/tests/suite/sandbox.rs" External_root "codex_utils_path_uri" "" 7 7 "" "" "codex_utils_path_uri::PathUri" 1;
    li "exec/tests/suite/sandbox.rs" Std_root "std" "" 8 8 "" "" "std::collections::HashMap" 1;
    li "exec/tests/suite/sandbox.rs" Std_root "std" "" 9 9 "" "" "std::future::Future" 1;
    li "exec/tests/suite/sandbox.rs" Std_root "std" "" 10 10 "" "" "std::io" 1;
    li "exec/tests/suite/sandbox.rs" Std_root "std" "" 11 11 "" "" "std::process::ExitStatus" 1;
    li "exec/tests/suite/sandbox.rs" External_root "tokio" "" 12 12 "" "" "tokio::fs::create_dir_all" 1;
    li "exec/tests/suite/sandbox.rs" External_root "tokio" "" 13 13 "" "" "tokio::process::Child" 1;
    li "exec/tests/suite/sandbox.rs" External_root "codex_core" "fn:spawn_command_under_sandbox" 23 23 "" "" "codex_core::exec::ExecCapturePolicy" 1;
    li "exec/tests/suite/sandbox.rs" External_root "codex_core" "fn:spawn_command_under_sandbox" 24 24 "" "" "codex_core::exec::ExecParams" 1;
    li "exec/tests/suite/sandbox.rs" External_root "codex_core" "fn:spawn_command_under_sandbox" 25 25 "" "" "codex_core::exec::build_exec_request" 1;
    li "exec/tests/suite/sandbox.rs" External_root "codex_core" "fn:spawn_command_under_sandbox" 26 26 "" "" "codex_core::sandboxing::SandboxPermissions" 1;
    li "exec/tests/suite/sandbox.rs" External_root "codex_protocol" "fn:spawn_command_under_sandbox" 27 27 "" "" "codex_protocol::config_types::WindowsSandboxLevel" 1;
    li "exec/tests/suite/sandbox.rs" Std_root "std" "fn:spawn_command_under_sandbox" 28 28 "" "" "std::process::Stdio" 1;

    (* exec/tests/suite/seatbelt.rs *)
    li "exec/tests/suite/seatbelt.rs" Super_root "super" "" 1 1 "" "" "super::sandbox::spawn_command_under_sandbox" 1;
    li "exec/tests/suite/seatbelt.rs" External_root "codex_core" "" 2 2 "" "" "codex_core::spawn::StdioPolicy" 1;
    li "exec/tests/suite/seatbelt.rs" External_root "codex_protocol" "" 3 3 "" "" "codex_protocol::models::PermissionProfile" 1;
    li "exec/tests/suite/seatbelt.rs" External_root "codex_protocol" "" 4 4 "" "" "codex_protocol::permissions::FileSystemAccessMode" 1;
    li "exec/tests/suite/seatbelt.rs" External_root "codex_protocol" "" 5 5 "" "" "codex_protocol::permissions::FileSystemPath" 1;
    li "exec/tests/suite/seatbelt.rs" External_root "codex_protocol" "" 6 6 "" "" "codex_protocol::permissions::FileSystemSandboxEntry" 1;
    li "exec/tests/suite/seatbelt.rs" External_root "codex_protocol" "" 7 7 "" "" "codex_protocol::permissions::FileSystemSandboxPolicy" 1;
    li "exec/tests/suite/seatbelt.rs" External_root "codex_protocol" "" 8 8 "" "" "codex_protocol::permissions::NetworkSandboxPolicy" 1;
    li "exec/tests/suite/seatbelt.rs" External_root "codex_utils_absolute_path" "" 9 9 "" "" "codex_utils_absolute_path::AbsolutePathBuf" 1;
    li "exec/tests/suite/seatbelt.rs" External_root "pretty_assertions" "" 10 10 "" "" "pretty_assertions::assert_eq" 1;
    li "exec/tests/suite/seatbelt.rs" Std_root "std" "" 11 11 "" "" "std::collections::HashMap" 1;
    li "exec/tests/suite/seatbelt.rs" Std_root "std" "" 12 12 "" "" "std::fs" 1;
    li "exec/tests/suite/seatbelt.rs" Std_root "std" "" 13 13 "" "" "std::os::unix::fs::symlink" 1;
    li "exec/tests/suite/seatbelt.rs" Std_root "std" "" 14 14 "" "" "std::process::Output" 1;
    li "exec/tests/suite/seatbelt.rs" Std_root "std" "" 15 15 "" "" "std::time::Duration" 1;
    li "exec/tests/suite/seatbelt.rs" External_root "tempfile" "" 16 16 "" "" "tempfile::TempDir" 1;
    li "exec/tests/suite/seatbelt.rs" External_root "core_test_support" "fn:codex_home_symlink_opt_out_uses_loaded_user_config" 20 20 "" "" "core_test_support::responses" 1;
    li "exec/tests/suite/seatbelt.rs" External_root "core_test_support" "fn:codex_home_symlink_opt_out_uses_loaded_user_config" 21 21 "" "" "core_test_support::test_codex_exec::test_codex_exec" 1;
    li "exec/tests/suite/seatbelt.rs" External_root "serde_json" "fn:codex_home_symlink_opt_out_uses_loaded_user_config" 22 22 "" "" "serde_json::json" 1;

    (* exec/tests/suite/server_error_exit.rs *)
    li "exec/tests/suite/server_error_exit.rs" External_root "core_test_support" "" 4 4 "" "" "core_test_support::responses" 1;
    li "exec/tests/suite/server_error_exit.rs" External_root "core_test_support" "" 5 5 "" "" "core_test_support::test_codex_exec::test_codex_exec" 1;
    li "exec/tests/suite/server_error_exit.rs" External_root "pretty_assertions" "" 7 7 "cfg(unix)" "" "pretty_assertions::assert_eq" 1;
    li "exec/tests/suite/server_error_exit.rs" Std_root "std" "" 9 9 "cfg(unix)" "" "std::process::Stdio" 1;
    li "exec/tests/suite/server_error_exit.rs" External_root "tokio" "" 11 11 "cfg(unix)" "" "tokio::io::AsyncReadExt" 1;
    li "exec/tests/suite/server_error_exit.rs" Std_root "std" "fn:check_sigterm_cleanup" 103 103 "" "" "std::process::Command" 1;
    li "exec/tests/suite/server_error_exit.rs" External_root "tokio" "fn:check_sigterm_cleanup" 104 104 "" "" "tokio::time::timeout_at" 1;
    li "exec/tests/suite/server_error_exit.rs" External_root "pretty_assertions" "fn:gateway_spend_limit_sanitizes_only_human_output" 191 191 "" "" "pretty_assertions::assert_eq" 1;
    li "exec/tests/suite/server_error_exit.rs" External_root "serde_json" "fn:gateway_spend_limit_sanitizes_only_human_output" 192 192 "" "" "serde_json::json" 1;

    (* exec/tests/suite/worktree.rs *)
    li "exec/tests/suite/worktree.rs" External_root "anyhow" "" 4 4 "" "" "anyhow::Context" 1;
    li "exec/tests/suite/worktree.rs" External_root "codex_utils_absolute_path" "" 5 5 "" "" "codex_utils_absolute_path::AbsolutePathBuf" 1;
    li "exec/tests/suite/worktree.rs" External_root "codex_worktree" "" 6 6 "" "" "codex_worktree::CreateWorktree" 1;
    li "exec/tests/suite/worktree.rs" External_root "codex_worktree" "" 7 7 "" "" "codex_worktree::WorktreeManager" 1;
    li "exec/tests/suite/worktree.rs" External_root "codex_worktree" "" 8 8 "" "" "codex_worktree::WorktreeSettings" 1;
    li "exec/tests/suite/worktree.rs" External_root "core_test_support" "" 9 9 "" "" "core_test_support::responses" 1;
    li "exec/tests/suite/worktree.rs" External_root "core_test_support" "" 10 10 "" "" "core_test_support::test_codex_exec::test_codex_exec" 1;
    li "exec/tests/suite/worktree.rs" External_root "pretty_assertions" "" 11 11 "" "" "pretty_assertions::assert_eq" 1;
    li "exec/tests/suite/worktree.rs" External_root "serde_json" "" 12 12 "" "" "serde_json::Value" 1;
    li "exec/tests/suite/worktree.rs" Std_root "std" "" 13 13 "" "" "std::fs" 1;
    li "exec/tests/suite/worktree.rs" Std_root "std" "" 14 14 "" "" "std::path::Path" 1;
    li "exec/tests/suite/worktree.rs" Std_root "std" "" 15 15 "" "" "std::process::Command" 1;
    li "exec/tests/suite/worktree.rs" Std_root "std" "" 16 16 "" "" "std::process::Output" 1;
    li "exec/tests/suite/worktree.rs" Std_root "std" "" 17 17 "" "" "std::process::Stdio" 1;
    li "exec/tests/suite/worktree.rs" Std_root "std" "" 18 18 "" "" "std::sync::Arc" 1;
    li "exec/tests/suite/worktree.rs" Std_root "std" "" 19 19 "" "" "std::sync::Mutex" 1;
    li "exec/tests/suite/worktree.rs" External_root "tokio" "" 20 20 "" "" "tokio::io::AsyncBufReadExt" 1;
    li "exec/tests/suite/worktree.rs" External_root "tokio" "" 21 21 "" "" "tokio::io::AsyncWriteExt" 1;
    li "exec/tests/suite/worktree.rs" External_root "tokio" "" 22 22 "" "" "tokio::io::BufReader" 1;

  ]

let kind_count k =
  List.length
    (List.filter (fun i -> i.li_kind = k) live_import_items)

let domain_count d =
  List.length
    (List.filter
       (fun i -> domain_of_file i.li_file = d)
       live_import_items)

let has_flag ch i =
  String.fold_left (fun acc c -> acc || c = ch) false i.li_flags

let count_where p =
  List.length (List.filter p live_import_items)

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
    (List.map (fun i -> i.li_file) live_import_items)

let registry_files =
  Codex_cli_doctor_integration_exec_outcomes.distinct_files

let live_import_goldens_check () =
  [
    ("967 use declarations", List.length live_import_items = 967);
    ("835 external-root imports", kind_count External_root = 835);
    ("130 std-root imports", kind_count Std_root = 130);
    ("2 super-root imports", kind_count Super_root = 2);
    ("no crate-root imports", kind_count Crate_root = 0);
    ("no self-root imports", kind_count Self_root = 0);
    ("no extern crate decls", kind_count Extern_crate = 0);
    ( "608 integration imports",
      domain_count Integration_import = 608 );
    ("284 exec imports", domain_count Exec_import = 284);
    ("40 doctor imports", domain_count Doctor_import = 40);
    ("35 support imports", domain_count Support_import = 35);
    ( "881 top-level imports",
      count_where (fun i -> i.li_parent = "") = 881 );
    ( "86 fn-parented imports",
      count_where (fun i -> starts_with "fn:" i.li_parent) = 86 );
    ( "doctor and support import only at top level",
      List.for_all
        (fun i ->
          let d = domain_of_file i.li_file in
          (d <> Doctor_import && d <> Support_import)
          || i.li_parent = "")
        live_import_items );
    ( "17 enclosing fns",
      List.length
        (List.sort_uniq String.compare
           (List.filter_map
              (fun i ->
                if i.li_parent = "" then None
                else Some i.li_parent)
              live_import_items))
      = 17 );
    ( "19 imports in heaviest enclosing fn",
      count_where
        (fun i ->
          i.li_parent
          = "fn:remote_session_commands_with_workload_identity_use_server_auth")
      = 19 );
    ("24 aliased imports", count_where (has_flag 'a') = 24);
    ( "9 trait imports aliased to underscore",
      count_where (fun i -> ends_with " as _" i.li_detail) = 9 );
    ("4 glob imports", count_where (has_flag 'g') = 4);
    ("1 braced import", count_where (has_flag 'b') = 1);
    ("no pub imports", count_where (has_flag 'p') = 0);
    ( "968 imported leaves",
      List.fold_left (fun acc i -> acc + i.li_leaves) 0
        live_import_items
      = 968 );
    ( "sole 2-leaf import is the braced base64 group",
      count_where (fun i -> i.li_leaves = 2) = 1
      && count_where
           (fun i ->
             i.li_detail
             = "base64::{Engine, engine::general_purpose::STANDARD}")
         = 1 );
    ( "21 cfg-gated imports",
      count_where (fun i -> i.li_cfg <> "") = 21 );
    ( "11 cfg(unix) imports",
      count_where (fun i -> i.li_cfg = "cfg(unix)") = 11 );
    ( "6 macos-gated imports",
      count_where
        (fun i -> i.li_cfg = "cfg(target_os = \"macos\")")
      = 6 );
    ("64 files import", List.length distinct_item_files = 64);
    ( "item files are registry plus support",
      List.for_all
        (fun f ->
          List.mem f registry_files || List.mem f support_files)
        distinct_item_files );
    ( "62 registry files import",
      List.length
        (List.filter
           (fun f -> List.mem f registry_files)
           distinct_item_files)
      = 62 );
    ( "arg0_dispatch is the sole registry file importing nothing",
      List.length registry_files - 62 = 1
      && not
           (List.mem "cli/tests/arg0_dispatch.rs"
              distinct_item_files) );
    ( "support wiring files import nothing",
      (not (List.mem "exec/tests/all.rs" distinct_item_files))
      && not (List.mem "exec/tests/suite/mod.rs" distinct_item_files) );
    ( "45 distinct roots",
      List.length
        (List.sort_uniq String.compare
           (List.map (fun i -> i.li_name) live_import_items))
      = 45 );
    ( "341 distinct spelled paths",
      List.length
        (List.sort_uniq String.compare
           (List.map (fun i -> i.li_detail) live_import_items))
      = 341 );
    ( "130 std imports",
      count_where (fun i -> i.li_name = "std") = 130 );
    ( "104 wiremock imports",
      count_where (fun i -> i.li_name = "wiremock") = 104 );
    ( "84 app-server-protocol imports",
      count_where
        (fun i -> i.li_name = "codex_app_server_protocol")
      = 84 );
    ( "45 pretty_assertions::assert_eq imports",
      count_where
        (fun i -> i.li_detail = "pretty_assertions::assert_eq")
      = 45 );
    ( "34 anyhow::Result imports",
      count_where (fun i -> i.li_detail = "anyhow::Result") = 34 );
    ( "85 imports in heaviest file",
      count_where
        (fun i ->
          i.li_file
          = "exec/tests/event_processor_with_json_output.rs")
      = 85 );
    ( "every import is single-line",
      List.for_all
        (fun i -> i.li_line = i.li_end_line)
        live_import_items );
    ( "declaration lines unique per file",
      let keys =
        List.map
          (fun i -> i.li_file ^ "\x00" ^ string_of_int i.li_line)
          live_import_items
      in
      List.length (List.sort_uniq String.compare keys)
      = List.length keys );
    ( "detail starts with root segment",
      List.for_all
        (fun i -> starts_with (i.li_name ^ "::") i.li_detail)
        live_import_items );
    ( "alias flag matches detail",
      List.for_all
        (fun i -> has_flag 'a' i = contains " as " i.li_detail)
        live_import_items );
    ( "glob flag matches detail",
      List.for_all
        (fun i -> has_flag 'g' i = ends_with "::*" i.li_detail)
        live_import_items );
    ( "braced flag matches detail",
      List.for_all
        (fun i -> has_flag 'b' i = contains "{" i.li_detail)
        live_import_items );
  ]
