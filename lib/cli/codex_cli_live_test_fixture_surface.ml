(* Cli completeness deepening round 20: live-test
   fixture / helper definition surface
   (2026-12-25; upstream 52baeae).

   Remaining untranscribed cli surface was 0; rounds
   2 and 4-10 and 14-16 pinned the 424 live cases
   (doctor 18 + integration 270 + exec 136) by
   outcome, failure channel, stimulus, expected
   output, exit status, filesystem fixture, JSON,
   process lifecycle, network, environment and
   configuration -- but every one of those rounds
   extracted case bodies only, so the fixture and
   helper definitions the cases drive were never
   transcribed: the scenario helpers, fixture
   structs and their impls, shared constants, and
   the module wiring, including the 4 support
   files that hold no case at all
   (cli/tests/common/remote_exec.rs,
   cli/tests/app_server_daemon/support.rs,
   exec/tests/all.rs, exec/tests/suite/mod.rs).
   This module transcribes that definition surface
   1:1 over all 67 live-test .rs files (the 63
   round-2 registry files + the 4 support files),
   string/comment/raw-string aware: 240 non-test
   items in 46 files (the other 21 registry files
   define nothing outside their cases), reconciling
   exactly with the fn census -- 565 line-anchored
   fn definitions = 424 cases + 141 helpers.

   - Kinds: Helper_fn 141 (async 55: integration
     39, exec 14, doctor 1, support 1; free 123,
     &self 13, &mut self 4, mut self 1; params
     0 x31, 1 x57, 2 x31, 3 x7, 4 x10, 5 x3, 6 x2;
     top returns Result<()> 24,
     Result<assert_cmd::Command> 16, () 14,
     Result<Value> 7, Result<Self> 5,
     Result<(TempDir, TempDir)> 5,
     anyhow::Result<String> 5 -- the command-builder
     and fixture-constructor shapes dominate),
     Fixture_const 40 (&str 36, Duration 3 all
     from_secs(30), &[u8] 1; values never copied,
     only the type, plus the Duration magnitude),
     Module_decl 29 (file 22, #[path] 7: common/
     remote_exec.rs x2, app_server_daemon/
     support.rs, exec_server/{pid_namespace,
     auth_refresh}_tests.rs, completion_backfill_
     tests.rs, cyber_access_program_tests.rs; no
     inline mod anywhere), Impl_block 12
     (Fixture x2, Drop for StopDaemon x2, TestDaemon
     + Drop for TestDaemon, CloudManagedConfig-
     Fixture, RemoteExecFixture, Login, Remote-
     MarketplaceFixture, TerminalQueries,
     BlockedPipe), Fixture_struct 10 (7 named-field
     fixtures -- TestDaemon, CloudManagedConfig-
     Fixture, RemoteExecFixture, doctor Fixture,
     mcp_login Fixture + Login, RemoteMarketplace-
     Fixture -- and 3 tuple:1: StopDaemon x2,
     TerminalQueries), Fixture_enum 7 (InitialDaemon,
     PatCredentialChange, AuthMode, Source,
     QueueResponse, CatalogCache, BlockedPipe),
     Type_alias 1 (shared_sandbox_launcher Output
     = Lines<BufReader<ChildStdout>>).  Zero census:
     trait, union and static definitions.
   - Domains: integration 156, exec 40, support 37
     (mod 23, fn 9, impl 3, struct 2), doctor 7.
     Pub 13 (the support-file surface plus
     RemoteExecFixture::start/caller_command).
     Cfg-gated 17 (unix 7, target_os = "linux" 6,
     "macos" 4; LOOPBACK and
     sandbox_available each defined twice under
     complementary macos/linux gates).
   - Parenting: top-level 193, inside an impl 29
     (the fixture methods), inside a fn 18 (15 in
     cases -- StopDaemon + its Drop impl, the
     exec_server credential/timeout const blocks,
     Source, CatalogCache, CLIENT_SECRET,
     MISSING_TOKEN, REQUEST, CHILD -- and 3 in
     scenario helpers: StopDaemon + Drop in
     worktree_start_and_fork, MODEL_LABEL in
     daemon_startup).
     Longest helpers are parametrized scenario
     bodies: worktree_start_and_fork 918 lines,
     daemon_startup 736, assert_pat_registry_
     reload 204, packaged_daemon_launch 184; the
     240 items span 5,915 lines in total.
   - Same-file identifier uses (definition
     excluded; impl/mod rows carry 0 by
     construction): 1,331 total.  Heaviest:
     RemoteMarketplaceFixture::new 73 and ::success
     60, CloudManagedConfigFixture::output 44,
     plugin_cli codex_command 40, PatCredential-
     Change 30, find_session_file_containing_
     marker 28.  7 named items have zero same-file
     uses, each explained: drop x3 (trait-invoked),
     support wait_for_exit / RemoteExecFixture::
     start / caller_command (called cross-file),
     LAUNCHER (referenced only inside a format
     string).  The sole on-disk fixture data file,
     exec/tests/fixtures/apply_patch_freeform_
     final.txt (4 lines), is include_str!-ed once
     from suite/apply_patch.rs; its content is
     expected-output surface, already pinned by
     round 6, and is not copied here.

   Detail encoding: Helper_fn is "[pub] async|sync
   <self-kind> params:<n> -> <return type>";
   Fixture_struct "fields:<names>" or "tuple:<n>";
   Fixture_enum "variants:<names>"; Impl_block the
   impl header; Fixture_const "type:<type>" (plus
   "value:<expr>" for the Duration consts);
   Module_decl "path:<target>", "file" or "inline";
   Type_alias "target:<type>".  Flags: a = async,
   p = pub.  Spans are definition line to closing
   line at 52baeae.  Goldens pin every aggregate,
   the 565 = 424 + 141 reconciliation against the
   round-2 registry, the file-set relation (46
   files with items = 42 registry + 4 support, 21
   registry files defining nothing), parenting,
   cfg and detail shapes.  Nothing here runs a
   fixture; live replay stays with the
   differential loop.

   Reuse: ococ has no codex live-test surface;
   nothing carried verbatim per lion criterion,
   no link to ocaml_opencode_lib.  New-write
   share: 100% (fixture/helper definition data is
   upstream semantics copied 1:1; constant values
   and fixture payloads deliberately not copied). *)

type fixture_kind =
  | Helper_fn
  | Fixture_struct
  | Fixture_enum
  | Impl_block
  | Fixture_const
  | Module_decl
  | Type_alias

type fixture_domain =
  | Doctor_fixture
  | Integration_fixture
  | Exec_fixture
  | Support_fixture

type live_fixture_item = {
  lf_file : string;
  lf_kind : fixture_kind;
  lf_name : string;
  lf_parent : string;
      (* "" = top-level, else "impl:<header>" or
         "fn:<enclosing helper/case>" *)
  lf_line : int;
  lf_end_line : int;
  lf_cfg : string; (* cfg gate, "" = ungated *)
  lf_flags : string; (* a = async, p = pub *)
  lf_detail : string;
  lf_uses : int;
      (* same-file identifier uses, definition
         excluded; 0 for impl/mod by construction *)
}

let lf file kind name parent line end_line cfg flags detail uses =
  {
    lf_file = file;
    lf_kind = kind;
    lf_name = name;
    lf_parent = parent;
    lf_line = line;
    lf_end_line = end_line;
    lf_cfg = cfg;
    lf_flags = flags;
    lf_detail = detail;
    lf_uses = uses;
  }

let support_files =
  [
    "cli/tests/app_server_daemon/support.rs";
    "cli/tests/common/remote_exec.rs";
    "exec/tests/all.rs";
    "exec/tests/suite/mod.rs";
  ]

let domain_of_file file =
  if List.mem file support_files then Support_fixture
  else if
    file = "cli/tests/doctor_enterprise_network.rs"
    || file = "cli/tests/doctor_path_safety.rs"
  then Doctor_fixture
  else if String.length file >= 5 && String.sub file 0 5 = "exec/"
  then Exec_fixture
  else Integration_fixture

let live_fixture_items =
  [

    (* cli/tests/app_server.rs *)
    lf "cli/tests/app_server.rs" Helper_fn "codex_command"
      "" 14 24 "" ""
      "sync free params:1 -> Result<assert_cmd::Command>" 20;

    (* cli/tests/app_server_daemon.rs *)
    lf "cli/tests/app_server_daemon.rs" Module_decl "support"
      "" 5 5 "" ""
      "path:app_server_daemon/support.rs" 0;

    (* cli/tests/app_server_daemon/package.rs *)
    lf "cli/tests/app_server_daemon/package.rs" Module_decl "support"
      "" 5 5 "" ""
      "file" 0;
    lf "cli/tests/app_server_daemon/package.rs" Fixture_enum "InitialDaemon"
      "" 16 19 "" ""
      "variants:Missing,Legacy" 16;
    lf "cli/tests/app_server_daemon/package.rs" Helper_fn "packaged_daemon_launch"
      "" 21 204 "" ""
      "sync free params:2 -> Result<()>" 4;

    (* cli/tests/app_server_daemon/support.rs *)
    lf "cli/tests/app_server_daemon/support.rs" Fixture_struct "TestDaemon"
      "" 17 21 "" "p"
      "fields:home,codex,unmanaged" 2;
    lf "cli/tests/app_server_daemon/support.rs" Impl_block "TestDaemon"
      "" 23 101 "" ""
      "TestDaemon" 0;
    lf "cli/tests/app_server_daemon/support.rs" Helper_fn "new"
      "impl:TestDaemon" 24 73 "" "p"
      "pub sync free params:1 -> Result<Self>" 4;
    lf "cli/tests/app_server_daemon/support.rs" Helper_fn "command"
      "impl:TestDaemon" 75 79 "" "p"
      "pub sync free params:1 -> Command" 4;
    lf "cli/tests/app_server_daemon/support.rs" Helper_fn "lifecycle"
      "impl:TestDaemon" 81 92 "" "p"
      "pub sync free params:2 -> Result<Value>" 1;
    lf "cli/tests/app_server_daemon/support.rs" Helper_fn "pid"
      "impl:TestDaemon" 94 100 "" "p"
      "pub sync free params:2 -> Result<u32>" 7;
    lf "cli/tests/app_server_daemon/support.rs" Impl_block "Drop for TestDaemon"
      "" 103 114 "" ""
      "Drop for TestDaemon" 0;
    lf "cli/tests/app_server_daemon/support.rs" Helper_fn "drop"
      "impl:Drop for TestDaemon" 104 113 "" ""
      "sync &mutself params:0 -> ()" 0;
    lf "cli/tests/app_server_daemon/support.rs" Helper_fn "signal"
      "" 116 124 "" "p"
      "pub sync free params:2 -> Result<()>" 3;
    lf "cli/tests/app_server_daemon/support.rs" Helper_fn "wait_for_exit"
      "" 126 140 "" "p"
      "pub sync free params:1 -> Result<()>" 0;

    (* cli/tests/app_server_daemon_windows.rs *)
    lf "cli/tests/app_server_daemon_windows.rs" Fixture_struct "StopDaemon"
      "fn:winget_package_starts_and_reselects_daemon" 54 54 "" ""
      "tuple:1" 2;
    lf "cli/tests/app_server_daemon_windows.rs" Impl_block "Drop for StopDaemon"
      "fn:winget_package_starts_and_reselects_daemon" 55 59 "" ""
      "Drop for StopDaemon" 0;
    lf "cli/tests/app_server_daemon_windows.rs" Helper_fn "drop"
      "impl:Drop for StopDaemon" 56 58 "" ""
      "sync &mutself params:0 -> ()" 0;

    (* cli/tests/app_server_proxy.rs *)
    lf "cli/tests/app_server_proxy.rs" Fixture_const "REQUEST"
      "fn:pipes_stdin_and_stdout_through_socket" 12 12 "" ""
      "type:&[u8]" 3;

    (* cli/tests/cloud_config.rs *)
    lf "cli/tests/cloud_config.rs" Fixture_const "MANAGED_SERVER_NAME"
      "" 45 45 "" ""
      "type:&str" 12;
    lf "cli/tests/cloud_config.rs" Fixture_const "MANAGED_CLIENT_ID"
      "" 46 46 "" ""
      "type:&str" 2;
    lf "cli/tests/cloud_config.rs" Fixture_const "MANAGED_SCOPE"
      "" 47 47 "" ""
      "type:&str" 4;
    lf "cli/tests/cloud_config.rs" Fixture_const "MOCK_ACCESS_TOKEN"
      "" 48 48 "" ""
      "type:&str" 2;
    lf "cli/tests/cloud_config.rs" Fixture_const "MOCK_REFRESH_TOKEN"
      "" 49 49 "" ""
      "type:&str" 2;
    lf "cli/tests/cloud_config.rs" Fixture_struct "CloudManagedConfigFixture"
      "" 51 56 "" ""
      "fields:server,codex_home,user_config,mcp_url" 8;
    lf "cli/tests/cloud_config.rs" Impl_block "CloudManagedConfigFixture"
      "" 58 180 "" ""
      "CloudManagedConfigFixture" 0;
    lf "cli/tests/cloud_config.rs" Helper_fn "for_backend"
      "impl:CloudManagedConfigFixture" 59 103 "" "a"
      "async free params:0 -> Result<Option<Self>>" 3;
    lf "cli/tests/cloud_config.rs" Helper_fn "new"
      "impl:CloudManagedConfigFixture" 105 140 "" "a"
      "async free params:0 -> Result<Option<Self>>" 25;
    lf "cli/tests/cloud_config.rs" Helper_fn "command"
      "impl:CloudManagedConfigFixture" 142 158 "" ""
      "sync &self params:1 -> Result<Command>" 20;
    lf "cli/tests/cloud_config.rs" Helper_fn "output"
      "impl:CloudManagedConfigFixture" 160 171 "" "a"
      "async &self params:1 -> Result<Output>" 44;
    lf "cli/tests/cloud_config.rs" Helper_fn "assert_user_config_unchanged"
      "impl:CloudManagedConfigFixture" 173 179 "" ""
      "sync &self params:0 -> Result<()>" 4;
    lf "cli/tests/cloud_config.rs" Helper_fn "mock_startup_bundle"
      "" 475 491 "" "a"
      "async free params:4 -> ()" 4;
    lf "cli/tests/cloud_config.rs" Helper_fn "successful_json"
      "" 535 539 "" "a"
      "async free params:1 -> Result<Value>" 2;
    lf "cli/tests/cloud_config.rs" Fixture_const "BUNDLE"
      "" 652 652 "" ""
      "type:&str" 3;
    lf "cli/tests/cloud_config.rs" Fixture_const "REGISTER"
      "" 653 653 "" ""
      "type:&str" 3;
    lf "cli/tests/cloud_config.rs" Fixture_const "REGISTRATION_REACHED"
      "" 654 654 "" ""
      "type:&str" 3;
    lf "cli/tests/cloud_config.rs" Helper_fn "check_registration"
      "" 764 809 "" "a"
      "async free params:5 -> Result<()>" 3;

    (* cli/tests/common/remote_exec.rs *)
    lf "cli/tests/common/remote_exec.rs" Fixture_struct "RemoteExecFixture"
      "" 28 35 "" "p"
      "fields:endpoint,caller_home,requests,codex,_server,_model" 1;
    lf "cli/tests/common/remote_exec.rs" Impl_block "RemoteExecFixture"
      "" 37 117 "" ""
      "RemoteExecFixture" 0;
    lf "cli/tests/common/remote_exec.rs" Helper_fn "start"
      "impl:RemoteExecFixture" 38 107 "" "ap"
      "pub async free params:5 -> Result<(Self, RemoteAppServerClient, String)>" 0;
    lf "cli/tests/common/remote_exec.rs" Helper_fn "caller_command"
      "impl:RemoteExecFixture" 109 116 "" "p"
      "pub sync &self params:0 -> Command" 0;

    (* cli/tests/daemon_startup.rs *)
    lf "cli/tests/daemon_startup.rs" Fixture_const "LEGACY_RESUME_TOKEN"
      "" 13 13 "" ""
      "type:&str" 2;
    lf "cli/tests/daemon_startup.rs" Helper_fn "check_terminal_resume_procfs"
      "" 16 45 "cfg(target_os = \"linux\")" ""
      "sync free params:4 -> Result<()>" 1;
    lf "cli/tests/daemon_startup.rs" Fixture_const "CHILD"
      "fn:restrictive_launcher_uses_embedded_if_daemon_cannot_start" 206 206 "" ""
      "type:&str" 1;
    lf "cli/tests/daemon_startup.rs" Helper_fn "daemon_startup"
      "" 241 976 "" "a"
      "async free params:1 -> Result<()>" 25;
    lf "cli/tests/daemon_startup.rs" Fixture_const "MODEL_LABEL"
      "fn:daemon_startup" 243 243 "" ""
      "type:&str" 9;

    (* cli/tests/debug_clear_memories.rs *)
    lf "cli/tests/debug_clear_memories.rs" Helper_fn "codex_command"
      "" 9 13 "" ""
      "sync free params:1 -> Result<assert_cmd::Command>" 2;

    (* cli/tests/debug_models.rs *)
    lf "cli/tests/debug_models.rs" Helper_fn "codex_command"
      "" 6 10 "" ""
      "sync free params:1 -> Result<assert_cmd::Command>" 2;

    (* cli/tests/doctor_enterprise_network.rs *)
    lf "cli/tests/doctor_enterprise_network.rs" Helper_fn "local_provider"
      "" 24 44 "" "a"
      "async free params:0 -> Result<(MockServer, TempDir)>" 3;
    lf "cli/tests/doctor_enterprise_network.rs" Helper_fn "local_command"
      "" 46 73 "" ""
      "sync free params:1 -> Result<Command>" 6;
    lf "cli/tests/doctor_enterprise_network.rs" Helper_fn "doctor_report"
      "" 454 463 "cfg(target_os = \"macos\")" ""
      "sync free params:1 -> Result<Value>" 2;

    (* cli/tests/doctor_path_safety.rs *)
    lf "cli/tests/doctor_path_safety.rs" Fixture_struct "Fixture"
      "" 26 33 "" ""
      "fields:root,program,workspace,home,marker,path" 11;
    lf "cli/tests/doctor_path_safety.rs" Impl_block "Fixture"
      "" 35 153 "" ""
      "Fixture" 0;
    lf "cli/tests/doctor_path_safety.rs" Helper_fn "new"
      "impl:Fixture" 36 116 "" ""
      "sync free params:0 -> Result<Self>" 17;
    lf "cli/tests/doctor_path_safety.rs" Helper_fn "command"
      "impl:Fixture" 118 152 "" ""
      "sync &self params:0 -> Result<assert_cmd::Command>" 23;

    (* cli/tests/exec_mcp_shutdown.rs *)
    lf "cli/tests/exec_mcp_shutdown.rs" Fixture_const "LAUNCHER"
      "" 14 50 "" ""
      "type:&str" 0;

    (* cli/tests/exec_server.rs *)
    lf "cli/tests/exec_server.rs" Module_decl "pid_namespace_tests"
      "" 3 3 "cfg(target_os = \"linux\")" ""
      "path:exec_server/pid_namespace_tests.rs" 0;
    lf "cli/tests/exec_server.rs" Module_decl "auth_refresh_tests"
      "" 6 6 "" ""
      "path:exec_server/auth_refresh_tests.rs" 0;
    lf "cli/tests/exec_server.rs" Helper_fn "codex_command"
      "" 64 68 "" ""
      "sync free params:1 -> Result<assert_cmd::Command>" 4;
    lf "cli/tests/exec_server.rs" Fixture_enum "PatCredentialChange"
      "" 210 217 "" ""
      "variants:Rotate,SwitchAccount,Logout,Unchanged,UnavailableReplacement,SlowReplacement" 30;
    lf "cli/tests/exec_server.rs" Helper_fn "assert_pat_registry_reload"
      "" 219 422 "" "a"
      "async free params:1 -> Result<()>" 6;
    lf "cli/tests/exec_server.rs" Fixture_const "ENVIRONMENT_ID"
      "fn:remote_exec_server_gracefully_stops_when_parent_stdin_closes" 456 456 "" ""
      "type:&str" 3;
    lf "cli/tests/exec_server.rs" Fixture_const "EXECUTOR_REGISTRATION_ID"
      "fn:remote_exec_server_gracefully_stops_when_parent_stdin_closes" 457 457 "" ""
      "type:&str" 2;
    lf "cli/tests/exec_server.rs" Fixture_const "TEST_TIMEOUT"
      "fn:remote_exec_server_gracefully_stops_when_parent_stdin_closes" 458 458 "" ""
      "type:Duration value:Duration::from_secs(30)" 6;
    lf "cli/tests/exec_server.rs" Fixture_const "ENVIRONMENT"
      "fn:remote_exec_server_scoped_credentials_authenticate_only_register_and_validate" 755 755 "" ""
      "type:&str" 5;
    lf "cli/tests/exec_server.rs" Fixture_const "CREDENTIAL"
      "fn:remote_exec_server_scoped_credentials_authenticate_only_register_and_validate" 756 756 "" ""
      "type:&str" 5;
    lf "cli/tests/exec_server.rs" Fixture_const "ROTATED_CREDENTIAL"
      "fn:remote_exec_server_scoped_credentials_authenticate_only_register_and_validate" 757 757 "" ""
      "type:&str" 3;
    lf "cli/tests/exec_server.rs" Fixture_const "TIMEOUT"
      "fn:remote_exec_server_scoped_credentials_authenticate_only_register_and_validate" 758 758 "" ""
      "type:Duration value:Duration::from_secs(30)" 8;
    lf "cli/tests/exec_server.rs" Helper_fn "accept_parent_lifetime_websocket"
      "" 1041 1052 "" "a"
      "async free params:2 -> Result<WebSocketStream<tokio::net::TcpStream>>" 3;
    lf "cli/tests/exec_server.rs" Helper_fn "registered_parent_lifetime_executor_public_key"
      "" 1054 1067 "" "a"
      "async free params:1 -> Result<NoiseChannelPublicKey>" 2;
    lf "cli/tests/exec_server.rs" Helper_fn "proxy_parent_lifetime_relay"
      "" 1069 1090 "" "a"
      "async free params:2 -> Result<()>" 2;
    lf "cli/tests/exec_server.rs" Helper_fn "send_json_line"
      "" 1241 1250 "" "a"
      "async free params:2 -> Result<()>" 9;
    lf "cli/tests/exec_server.rs" Helper_fn "wait_for_response"
      "" 1300 1318 "" "a"
      "async free params:2 -> Result<serde_json::Value>" 4;
    lf "cli/tests/exec_server.rs" Helper_fn "assert_metric_point"
      "" 1320 1360 "" ""
      "sync free params:4 -> ()" 10;

    (* cli/tests/exec_server_websocket_auth.rs *)
    lf "cli/tests/exec_server_websocket_auth.rs" Fixture_enum "AuthMode"
      "" 24 28 "" ""
      "variants:TokenHash,TokenFile,SignedBearer" 6;
    lf "cli/tests/exec_server_websocket_auth.rs" Fixture_enum "Source"
      "fn:app_server_executor_auth_supports_tokens_and_legacy_configuration" 233 236 "" ""
      "variants:Rpc,Toml" 5;

    (* cli/tests/features.rs *)
    lf "cli/tests/features.rs" Helper_fn "codex_command"
      "" 22 26 "" ""
      "sync free params:1 -> Result<assert_cmd::Command>" 19;

    (* cli/tests/login.rs *)
    lf "cli/tests/login.rs" Helper_fn "codex_command"
      "" 33 37 "" ""
      "sync free params:1 -> Result<assert_cmd::Command>" 18;
    lf "cli/tests/login.rs" Helper_fn "workload_identity_command"
      "" 39 49 "" ""
      "sync free params:2 -> Result<assert_cmd::Command>" 2;
    lf "cli/tests/login.rs" Helper_fn "write_file_auth_config"
      "" 51 57 "" ""
      "sync free params:1 -> Result<()>" 7;
    lf "cli/tests/login.rs" Helper_fn "read_auth_json"
      "" 59 62 "" ""
      "sync free params:1 -> Result<Value>" 6;
    lf "cli/tests/login.rs" Fixture_const "SITES_GIT_REQUEST"
      "" 64 64 "" ""
      "type:&str" 1;

    (* cli/tests/marketplace_add.rs *)
    lf "cli/tests/marketplace_add.rs" Helper_fn "codex_command"
      "" 11 15 "" ""
      "sync free params:1 -> Result<assert_cmd::Command>" 7;
    lf "cli/tests/marketplace_add.rs" Helper_fn "write_marketplace_source"
      "" 17 41 "" ""
      "sync free params:2 -> Result<()>" 5;

    (* cli/tests/marketplace_remove.rs *)
    lf "cli/tests/marketplace_remove.rs" Helper_fn "codex_command"
      "" 12 16 "" ""
      "sync free params:1 -> Result<assert_cmd::Command>" 4;
    lf "cli/tests/marketplace_remove.rs" Helper_fn "configured_marketplace_update"
      "" 18 25 "" ""
      "sync free params:0 -> MarketplaceConfigUpdate<'static>" 3;
    lf "cli/tests/marketplace_remove.rs" Helper_fn "write_installed_marketplace"
      "" 27 33 "" ""
      "sync free params:2 -> Result<()>" 3;

    (* cli/tests/marketplace_upgrade.rs *)
    lf "cli/tests/marketplace_upgrade.rs" Helper_fn "codex_command"
      "" 10 14 "" ""
      "sync free params:1 -> Result<assert_cmd::Command>" 3;

    (* cli/tests/mcp_add_remove.rs *)
    lf "cli/tests/mcp_add_remove.rs" Helper_fn "codex_command"
      "" 17 21 "" ""
      "sync free params:1 -> Result<assert_cmd::Command>" 22;

    (* cli/tests/mcp_list.rs *)
    lf "cli/tests/mcp_list.rs" Helper_fn "codex_command"
      "" 32 36 "" ""
      "sync free params:1 -> Result<assert_cmd::Command>" 17;
    lf "cli/tests/mcp_list.rs" Helper_fn "configure_http_oauth_server"
      "" 38 48 "" "a"
      "async free params:2 -> Result<()>" 3;

    (* cli/tests/mcp_login.rs *)
    lf "cli/tests/mcp_login.rs" Fixture_const "TEST_TIMEOUT"
      "" 32 32 "" ""
      "type:Duration value:Duration::from_secs(30)" 4;
    lf "cli/tests/mcp_login.rs" Fixture_struct "Fixture"
      "" 34 38 "" ""
      "fields:server,home,issuer" 10;
    lf "cli/tests/mcp_login.rs" Impl_block "Fixture"
      "" 40 171 "" ""
      "Fixture" 0;
    lf "cli/tests/mcp_login.rs" Helper_fn "new"
      "impl:Fixture" 41 43 "" "a"
      "async free params:1 -> Result<Self>" 23;
    lf "cli/tests/mcp_login.rs" Helper_fn "with_scopes"
      "impl:Fixture" 45 73 "" "a"
      "async free params:2 -> Result<Self>" 3;
    lf "cli/tests/mcp_login.rs" Helper_fn "mount_oauth"
      "impl:Fixture" 75 110 "" "a"
      "async &self params:1 -> ()" 2;
    lf "cli/tests/mcp_login.rs" Helper_fn "mount_resource_metadata"
      "impl:Fixture" 112 134 "" "a"
      "async &self params:2 -> ()" 3;
    lf "cli/tests/mcp_login.rs" Helper_fn "start"
      "impl:Fixture" 136 170 "" "a"
      "async &self params:0 -> Result<Login>" 6;
    lf "cli/tests/mcp_login.rs" Helper_fn "read_authorization_url"
      "" 173 191 "" "a"
      "async free params:2 -> Result<Url>" 2;
    lf "cli/tests/mcp_login.rs" Fixture_struct "Login"
      "" 193 198 "" ""
      "fields:child,stdout,transcript,authorization_url" 3;
    lf "cli/tests/mcp_login.rs" Impl_block "Login"
      "" 200 224 "" ""
      "Login" 0;
    lf "cli/tests/mcp_login.rs" Helper_fn "callback"
      "impl:Login" 201 210 "" ""
      "sync &self params:1 -> Result<Url>" 27;
    lf "cli/tests/mcp_login.rs" Helper_fn "finish"
      "impl:Login" 212 223 "" "a"
      "async mutself params:0 -> Result<Output>" 5;
    lf "cli/tests/mcp_login.rs" Fixture_const "CLIENT_SECRET"
      "fn:add_persists_client_secret_for_subsequent_login_without_disclosure" 273 273 "" ""
      "type:&str" 7;
    lf "cli/tests/mcp_login.rs" Helper_fn "assert_no_browser_exchanges_pasted_callback_and_saves_credentials"
      "" 332 413 "" "a"
      "async free params:2 -> Result<()>" 4;

    (* cli/tests/plugin_cli.rs *)
    lf "cli/tests/plugin_cli.rs" Fixture_const "MARKETPLACE_HEADER"
      "" 35 35 "" ""
      "type:&str" 1;
    lf "cli/tests/plugin_cli.rs" Fixture_const "MARKETPLACE_LIST_HEADER"
      "" 36 36 "" ""
      "type:&str" 3;
    lf "cli/tests/plugin_cli.rs" Helper_fn "marketplace_list_row"
      "" 38 44 "" ""
      "sync free params:2 -> String" 3;
    lf "cli/tests/plugin_cli.rs" Helper_fn "codex_command"
      "" 46 51 "" ""
      "sync free params:1 -> Result<assert_cmd::Command>" 40;
    lf "cli/tests/plugin_cli.rs" Helper_fn "codex_command_in"
      "" 53 57 "" ""
      "sync free params:2 -> Result<assert_cmd::Command>" 2;
    lf "cli/tests/plugin_cli.rs" Helper_fn "configured_local_marketplace"
      "" 59 66 "" ""
      "sync free params:1 -> MarketplaceConfigUpdate<'_>" 7;
    lf "cli/tests/plugin_cli.rs" Helper_fn "write_plugins_enabled_config"
      "" 68 76 "" ""
      "sync free params:1 -> Result<()>" 11;
    lf "cli/tests/plugin_cli.rs" Helper_fn "write_marketplace_source_with_manifest"
      "" 78 97 "" ""
      "sync free params:2 -> Result<()>" 4;
    lf "cli/tests/plugin_cli.rs" Helper_fn "write_marketplace_source"
      "" 99 115 "" ""
      "sync free params:1 -> Result<()>" 7;
    lf "cli/tests/plugin_cli.rs" Helper_fn "write_marketplace_source_with_explicit_empty_products"
      "" 117 136 "" ""
      "sync free params:1 -> Result<()>" 1;
    lf "cli/tests/plugin_cli.rs" Helper_fn "setup_local_marketplace"
      "" 138 150 "" ""
      "sync free params:0 -> Result<(TempDir, TempDir)>" 16;
    lf "cli/tests/plugin_cli.rs" Helper_fn "setup_unconfigured_local_marketplace"
      "" 152 158 "" ""
      "sync free params:0 -> Result<(TempDir, TempDir)>" 2;
    lf "cli/tests/plugin_cli.rs" Helper_fn "setup_local_marketplace_with_explicit_empty_products"
      "" 160 172 "" ""
      "sync free params:0 -> Result<(TempDir, TempDir)>" 1;
    lf "cli/tests/plugin_cli.rs" Helper_fn "setup_configured_marketplace_without_manifest"
      "" 174 185 "" ""
      "sync free params:0 -> Result<(TempDir, TempDir)>" 2;
    lf "cli/tests/plugin_cli.rs" Helper_fn "setup_configured_marketplace_with_malformed_manifest"
      "" 187 207 "" ""
      "sync free params:0 -> Result<(TempDir, TempDir)>" 2;
    lf "cli/tests/plugin_cli.rs" Helper_fn "setup_local_marketplace_with_implicit_system_roots"
      "" 209 242 "" ""
      "sync free params:0 -> Result<(TempDir, TempDir, TempDir)>" 1;
    lf "cli/tests/plugin_cli.rs" Helper_fn "setup_custom_marketplace_under_implicit_system_root"
      "" 244 262 "" ""
      "sync free params:0 -> Result<(TempDir, std::path::PathBuf)>" 1;
    lf "cli/tests/plugin_cli.rs" Helper_fn "remove_installed_plugin_config"
      "" 264 286 "" ""
      "sync free params:2 -> Result<()>" 1;
    lf "cli/tests/plugin_cli.rs" Helper_fn "setup_configured_local_marketplace_with_missing_source"
      "" 288 300 "" ""
      "sync free params:0 -> Result<TempDir>" 1;
    lf "cli/tests/plugin_cli.rs" Helper_fn "setup_configured_local_marketplace_with_invalid_name"
      "" 302 315 "" ""
      "sync free params:0 -> Result<TempDir>" 1;
    lf "cli/tests/plugin_cli.rs" Helper_fn "assert_configured_marketplace_snapshot_failure"
      "" 317 330 "" ""
      "sync free params:3 -> ()" 2;
    lf "cli/tests/plugin_cli.rs" Helper_fn "assert_marketplace_failure"
      "" 332 344 "" ""
      "sync free params:4 -> ()" 3;
    lf "cli/tests/plugin_cli.rs" Helper_fn "assert_plugin_list_succeeds_when_stdout_closes_early"
      "" 654 700 "" "a"
      "async free params:1 -> Result<()>" 2;
    lf "cli/tests/plugin_cli.rs" Fixture_const "REMOTE_ID"
      "" 1190 1190 "" ""
      "type:&str" 7;
    lf "cli/tests/plugin_cli.rs" Fixture_const "MARKETPLACE"
      "" 1191 1191 "" ""
      "type:&str" 18;
    lf "cli/tests/plugin_cli.rs" Fixture_const "PLUGIN_KEY"
      "" 1192 1192 "" ""
      "type:&str" 9;
    lf "cli/tests/plugin_cli.rs" Helper_fn "sample_remote_plugin_bundle"
      "" 1194 1213 "" ""
      "sync free params:0 -> Result<Vec<u8>>" 2;
    lf "cli/tests/plugin_cli.rs" Fixture_struct "RemoteMarketplaceFixture"
      "" 1215 1219 "" ""
      "fields:home,server,plugin" 10;
    lf "cli/tests/plugin_cli.rs" Impl_block "RemoteMarketplaceFixture"
      "" 1221 1318 "" ""
      "RemoteMarketplaceFixture" 0;
    lf "cli/tests/plugin_cli.rs" Helper_fn "new"
      "impl:RemoteMarketplaceFixture" 1222 1260 "" "a"
      "async free params:0 -> Result<Self>" 73;
    lf "cli/tests/plugin_cli.rs" Helper_fn "write_local_curated_marketplace"
      "impl:RemoteMarketplaceFixture" 1262 1293 "" ""
      "sync &self params:0 -> Result<Value>" 3;
    lf "cli/tests/plugin_cli.rs" Helper_fn "run"
      "impl:RemoteMarketplaceFixture" 1295 1307 "" "a"
      "async &self params:1 -> Result<Output>" 4;
    lf "cli/tests/plugin_cli.rs" Helper_fn "success"
      "impl:RemoteMarketplaceFixture" 1309 1317 "" "a"
      "async &self params:1 -> Result<String>" 60;
    lf "cli/tests/plugin_cli.rs" Helper_fn "expected_remote_installation"
      "" 1320 1327 "" ""
      "sync free params:1 -> Value" 5;
    lf "cli/tests/plugin_cli.rs" Fixture_enum "CatalogCache"
      "fn:remote_plugin_add_limits_catalog_refresh_without_mutation" 1785 1789 "" ""
      "variants:Missing,Fresh,Expired" 7;

    (* cli/tests/queue.rs *)
    lf "cli/tests/queue.rs" Module_decl "remote_exec_support"
      "" 3 3 "cfg(unix)" ""
      "path:common/remote_exec.rs" 0;
    lf "cli/tests/queue.rs" Fixture_const "THREAD_ID"
      "" 20 20 "" ""
      "type:&str" 13;
    lf "cli/tests/queue.rs" Fixture_enum "QueueResponse"
      "" 22 28 "" ""
      "variants:Success,ResumeRejected,MethodNotFound,UnknownMethodVariant" 13;
    lf "cli/tests/queue.rs" Helper_fn "socket_test_home"
      "" 31 38 "cfg(unix)" ""
      "sync free params:0 -> Result<TempDir>" 4;
    lf "cli/tests/queue.rs" Helper_fn "respond_to_queue_request"
      "" 40 131 "" "a"
      "async free params:3 -> Result<Value>" 2;
    lf "cli/tests/queue.rs" Helper_fn "run_remote_queue_command"
      "" 225 270 "" "a"
      "async free params:1 -> Result<(Output, Value)>" 3;
    lf "cli/tests/queue.rs" Helper_fn "wait_for_socket"
      "" 273 284 "cfg(unix)" "a"
      "async free params:1 -> Result<()>" 1;
    lf "cli/tests/queue.rs" Fixture_const "MISSING_TOKEN"
      "fn:tui_session_commands_reject_conflicting_remotes_before_token_lookup" 850 850 "" ""
      "type:&str" 3;
    lf "cli/tests/queue.rs" Helper_fn "assert_queue_rejects_daemon_bypass"
      "" 991 1031 "cfg(unix)" "a"
      "async free params:1 -> Result<()>" 2;

    (* cli/tests/remote_exec.rs *)
    lf "cli/tests/remote_exec.rs" Module_decl "remote_exec_support"
      "" 5 5 "" ""
      "path:common/remote_exec.rs" 0;

    (* cli/tests/rollout_trace.rs *)
    lf "cli/tests/rollout_trace.rs" Helper_fn "reduce_with_recording_binary"
      "" 333 352 "" "a"
      "async free params:3 -> Result<RolloutTrace>" 3;

    (* cli/tests/sandbox_cloud_config.rs *)
    lf "cli/tests/sandbox_cloud_config.rs" Fixture_const "CLOUD_MANAGED_PERMISSION_PROFILE_REQUIREMENTS"
      "" 27 38 "" ""
      "type:&str" 1;
    lf "cli/tests/sandbox_cloud_config.rs" Helper_fn "run_cloud_sandbox"
      "" 253 269 "" "a"
      "async free params:2 -> Result<Option<TempDir>>" 2;
    lf "cli/tests/sandbox_cloud_config.rs" Helper_fn "run_cloud_sandbox_command"
      "" 271 372 "" "a"
      "async free params:4 -> Result<Option<(TempDir, Output)>>" 3;

    (* cli/tests/sandbox_network_proxy.rs *)
    lf "cli/tests/sandbox_network_proxy.rs" Fixture_const "LOOPBACK"
      "" 14 14 "cfg(target_os = \"macos\")" ""
      "type:&str" 3;
    lf "cli/tests/sandbox_network_proxy.rs" Fixture_const "LOOPBACK"
      "" 16 16 "cfg(target_os = \"linux\")" ""
      "type:&str" 3;
    lf "cli/tests/sandbox_network_proxy.rs" Helper_fn "sandbox_unavailable"
      "" 18 39 "" ""
      "sync free params:1 -> Result<bool>" 2;

    (* cli/tests/sandbox_tty.rs *)
    lf "cli/tests/sandbox_tty.rs" Fixture_const "PROBE"
      "" 17 41 "" ""
      "type:&str" 2;
    lf "cli/tests/sandbox_tty.rs" Helper_fn "run_probe"
      "" 93 132 "" "a"
      "async free params:4 -> anyhow::Result<()>" 2;

    (* cli/tests/shared_sandbox_launcher.rs *)
    lf "cli/tests/shared_sandbox_launcher.rs" Type_alias "Output"
      "" 25 25 "" ""
      "target:Lines<BufReader<ChildStdout>>" 1;
    lf "cli/tests/shared_sandbox_launcher.rs" Helper_fn "sandbox_available"
      "" 29 42 "cfg(target_os = \"macos\")" ""
      "sync free params:0 -> Result<bool>" 7;
    lf "cli/tests/shared_sandbox_launcher.rs" Helper_fn "sandbox_available"
      "" 46 69 "cfg(target_os = \"linux\")" ""
      "sync free params:0 -> Result<bool>" 7;
    lf "cli/tests/shared_sandbox_launcher.rs" Helper_fn "spawn_launcher"
      "" 95 108 "" ""
      "sync free params:3 -> Result<Child>" 2;
    lf "cli/tests/shared_sandbox_launcher.rs" Helper_fn "start_launcher"
      "" 111 117 "" "a"
      "async free params:1 -> Result<(Child, ChildStdin, Output)>" 7;
    lf "cli/tests/shared_sandbox_launcher.rs" Helper_fn "next_event"
      "" 120 127 "" "a"
      "async free params:1 -> Result<Value>" 15;
    lf "cli/tests/shared_sandbox_launcher.rs" Helper_fn "stop_launcher"
      "" 160 168 "" "a"
      "async free params:2 -> Result<()>" 7;

    (* cli/tests/update.rs *)
    lf "cli/tests/update.rs" Helper_fn "codex_command"
      "" 6 10 "" ""
      "sync free params:1 -> Result<assert_cmd::Command>" 1;

    (* cli/tests/worktree.rs *)
    lf "cli/tests/worktree.rs" Helper_fn "git"
      "" 20 37 "" ""
      "sync free params:2 -> anyhow::Result<String>" 14;
    lf "cli/tests/worktree.rs" Fixture_struct "TerminalQueries"
      "" 41 41 "" ""
      "tuple:1" 4;
    lf "cli/tests/worktree.rs" Impl_block "TerminalQueries"
      "" 43 62 "" ""
      "TerminalQueries" 0;
    lf "cli/tests/worktree.rs" Helper_fn "feed"
      "impl:TerminalQueries" 44 61 "" ""
      "sync &mutself params:1 -> Vec<u8>" 8;
    lf "cli/tests/worktree.rs" Helper_fn "rejected_start"
      "" 77 135 "" "a"
      "async free params:5 -> anyhow::Result<String>" 5;
    lf "cli/tests/worktree.rs" Helper_fn "worktree_start_and_fork"
      "" 151 1068 "" "a"
      "async free params:1 -> anyhow::Result<()>" 2;
    lf "cli/tests/worktree.rs" Fixture_struct "StopDaemon"
      "fn:worktree_start_and_fork" 277 277 "" ""
      "tuple:1" 2;
    lf "cli/tests/worktree.rs" Impl_block "Drop for StopDaemon"
      "fn:worktree_start_and_fork" 278 282 "" ""
      "Drop for StopDaemon" 0;
    lf "cli/tests/worktree.rs" Helper_fn "drop"
      "impl:Drop for StopDaemon" 279 281 "" ""
      "sync &mutself params:0 -> ()" 0;

    (* exec/tests/all.rs *)
    lf "exec/tests/all.rs" Module_decl "suite"
      "" 5 5 "" ""
      "file" 0;
    lf "exec/tests/all.rs" Module_decl "event_processor_with_json_output"
      "" 7 7 "" ""
      "file" 0;

    (* exec/tests/event_processor_with_json_output.rs *)
    lf "exec/tests/event_processor_with_json_output.rs" Helper_fn "final_answer_events"
      "" 1596 1611 "" ""
      "sync free params:1 -> Vec<ThreadEvent>" 2;
    lf "exec/tests/event_processor_with_json_output.rs" Helper_fn "check_streamed_final_message"
      "" 1831 1881 "" ""
      "sync free params:1 -> ()" 2;

    (* exec/tests/suite/approval_policy.rs *)
    lf "exec/tests/suite/approval_policy.rs" Helper_fn "run_exec_with_config"
      "" 7 32 "" "a"
      "async free params:2 -> anyhow::Result<(String, responses::ResponseMock)>" 5;
    lf "exec/tests/suite/approval_policy.rs" Helper_fn "run_exec_with_auto_review_config"
      "" 34 44 "" "a"
      "async free params:1 -> anyhow::Result<String>" 2;

    (* exec/tests/suite/completion_backfill_tests.rs *)
    lf "exec/tests/suite/completion_backfill_tests.rs" Fixture_const "TRACE_REQUESTS"
      "" 9 10 "" ""
      "type:&str" 2;
    lf "exec/tests/suite/completion_backfill_tests.rs" Fixture_const "PARENT_PROMPT"
      "" 12 12 "" ""
      "type:&str" 2;
    lf "exec/tests/suite/completion_backfill_tests.rs" Fixture_const "CHILD_PROMPT"
      "" 13 13 "" ""
      "type:&str" 2;
    lf "exec/tests/suite/completion_backfill_tests.rs" Fixture_const "SPAWN_CALL_ID"
      "" 14 14 "" ""
      "type:&str" 3;
    lf "exec/tests/suite/completion_backfill_tests.rs" Fixture_const "WAIT_CALL_ID"
      "" 15 15 "" ""
      "type:&str" 3;
    lf "exec/tests/suite/completion_backfill_tests.rs" Helper_fn "body_contains"
      "" 17 19 "" ""
      "sync free params:2 -> bool" 6;

    (* exec/tests/suite/daybreak.rs *)
    lf "exec/tests/suite/daybreak.rs" Helper_fn "started_thread"
      "" 9 21 "" ""
      "sync free params:1 -> anyhow::Result<String>" 4;
    lf "exec/tests/suite/daybreak.rs" Helper_fn "configured_daybreak_exec"
      "" 225 279 "" "a"
      "async free params:0 -> anyhow::Result<(TestCodexExecBuilder, wiremock::MockServer)>" 6;

    (* exec/tests/suite/ephemeral.rs *)
    lf "exec/tests/suite/ephemeral.rs" Helper_fn "exec_sse_response"
      "" 10 16 "" ""
      "sync free params:0 -> String" 2;
    lf "exec/tests/suite/ephemeral.rs" Helper_fn "session_rollout_count"
      "" 18 30 "" ""
      "sync free params:1 -> usize" 2;

    (* exec/tests/suite/mod.rs *)
    lf "exec/tests/suite/mod.rs" Module_decl "add_dir"
      "" 2 2 "" ""
      "file" 0;
    lf "exec/tests/suite/mod.rs" Module_decl "agents_md"
      "" 3 3 "" ""
      "file" 0;
    lf "exec/tests/suite/mod.rs" Module_decl "apply_patch"
      "" 4 4 "" ""
      "file" 0;
    lf "exec/tests/suite/mod.rs" Module_decl "approval_policy"
      "" 5 5 "" ""
      "file" 0;
    lf "exec/tests/suite/mod.rs" Module_decl "auth_env"
      "" 6 6 "" ""
      "file" 0;
    lf "exec/tests/suite/mod.rs" Module_decl "completion_backfill"
      "" 8 8 "" ""
      "path:completion_backfill_tests.rs" 0;
    lf "exec/tests/suite/mod.rs" Module_decl "cyber_access_program"
      "" 10 10 "" ""
      "path:cyber_access_program_tests.rs" 0;
    lf "exec/tests/suite/mod.rs" Module_decl "daybreak"
      "" 11 11 "" ""
      "file" 0;
    lf "exec/tests/suite/mod.rs" Module_decl "ephemeral"
      "" 12 12 "" ""
      "file" 0;
    lf "exec/tests/suite/mod.rs" Module_decl "hooks"
      "" 13 13 "" ""
      "file" 0;
    lf "exec/tests/suite/mod.rs" Module_decl "mcp_required_exit"
      "" 14 14 "" ""
      "file" 0;
    lf "exec/tests/suite/mod.rs" Module_decl "memories"
      "" 15 15 "" ""
      "file" 0;
    lf "exec/tests/suite/mod.rs" Module_decl "originator"
      "" 16 16 "" ""
      "file" 0;
    lf "exec/tests/suite/mod.rs" Module_decl "output_last_message"
      "" 17 17 "" ""
      "file" 0;
    lf "exec/tests/suite/mod.rs" Module_decl "output_schema"
      "" 18 18 "" ""
      "file" 0;
    lf "exec/tests/suite/mod.rs" Module_decl "prompt_stdin"
      "" 19 19 "" ""
      "file" 0;
    lf "exec/tests/suite/mod.rs" Module_decl "resume"
      "" 20 20 "" ""
      "file" 0;
    lf "exec/tests/suite/mod.rs" Module_decl "sandbox"
      "" 21 21 "" ""
      "file" 0;
    lf "exec/tests/suite/mod.rs" Module_decl "seatbelt"
      "" 23 23 "cfg(target_os = \"macos\")" ""
      "file" 0;
    lf "exec/tests/suite/mod.rs" Module_decl "server_error_exit"
      "" 24 24 "" ""
      "file" 0;
    lf "exec/tests/suite/mod.rs" Module_decl "worktree"
      "" 25 25 "" ""
      "file" 0;

    (* exec/tests/suite/resume.rs *)
    lf "exec/tests/suite/resume.rs" Helper_fn "find_session_file_containing_marker"
      "" 20 65 "" ""
      "sync free params:2 -> Option<std::path::PathBuf>" 28;
    lf "exec/tests/suite/resume.rs" Helper_fn "extract_conversation_id"
      "" 68 78 "" ""
      "sync free params:1 -> String" 12;
    lf "exec/tests/suite/resume.rs" Helper_fn "last_user_image_count"
      "" 80 111 "" ""
      "sync free params:1 -> usize" 1;
    lf "exec/tests/suite/resume.rs" Helper_fn "exec_sse_response"
      "" 113 121 "" ""
      "sync free params:1 -> String" 4;
    lf "exec/tests/suite/resume.rs" Helper_fn "mount_exec_responses"
      "" 123 128 "" "a"
      "async free params:2 -> core_test_support::responses::ResponseMock" 17;

    (* exec/tests/suite/sandbox.rs *)
    lf "exec/tests/suite/sandbox.rs" Helper_fn "spawn_command_under_sandbox"
      "" 15 94 "" "ap"
      "pub async free params:6 -> std::io::Result<Child>" 7;
    lf "exec/tests/suite/sandbox.rs" Helper_fn "linux_sandbox_test_env"
      "" 101 119 "cfg(target_os = \"linux\")" "ap"
      "pub async free params:1 -> Option<HashMap<String, String>>" 4;
    lf "exec/tests/suite/sandbox.rs" Helper_fn "can_apply_linux_sandbox_policy"
      "" 124 147 "cfg(target_os = \"linux\")" "a"
      "async free params:4 -> bool" 1;
    lf "exec/tests/suite/sandbox.rs" Helper_fn "unix_sock_body"
      "" 419 490 "" ""
      "sync free params:0 -> ()" 1;
    lf "exec/tests/suite/sandbox.rs" Fixture_const "IN_SANDBOX_ENV_VAR"
      "" 503 503 "" ""
      "type:&str" 1;
    lf "exec/tests/suite/sandbox.rs" Helper_fn "run_code_under_sandbox"
      "" 505 546 "" "ap"
      "pub async free params:4 -> Fut + Send + 'static, Fut: Future<Output = ()> + Send + 'static," 1;

    (* exec/tests/suite/seatbelt.rs *)
    lf "exec/tests/suite/seatbelt.rs" Helper_fn "workspace_fixture"
      "" 122 131 "" ""
      "sync free params:1 -> ()" 14;
    lf "exec/tests/suite/seatbelt.rs" Helper_fn "permission_profile"
      "" 133 152 "" ""
      "sync free params:2 -> PermissionProfile" 15;
    lf "exec/tests/suite/seatbelt.rs" Helper_fn "denied_glob_profile"
      "" 154 162 "" ""
      "sync free params:2 -> PermissionProfile" 6;
    lf "exec/tests/suite/seatbelt.rs" Helper_fn "run_sandboxed_command"
      "" 164 182 "" "a"
      "async free params:3 -> Output" 12;
    lf "exec/tests/suite/seatbelt.rs" Helper_fn "run_path_command"
      "" 184 196 "" "a"
      "async free params:4 -> Output" 9;
    lf "exec/tests/suite/seatbelt.rs" Helper_fn "assert_denied_read"
      "" 198 210 "" "a"
      "async free params:3 -> ()" 6;
    lf "exec/tests/suite/seatbelt.rs" Helper_fn "assert_file_contents"
      "" 212 214 "" ""
      "sync free params:2 -> ()" 12;
    lf "exec/tests/suite/seatbelt.rs" Helper_fn "run_shell_command"
      "" 216 234 "" "a"
      "async free params:4 -> Output" 7;
    lf "exec/tests/suite/seatbelt.rs" Helper_fn "run_after_policy_applied"
      "" 236 288 "" "a"
      "async free params:6 -> Output" 3;

    (* exec/tests/suite/server_error_exit.rs *)
    lf "exec/tests/suite/server_error_exit.rs" Fixture_enum "BlockedPipe"
      "" 26 29 "cfg(unix)" ""
      "variants:JsonStdout,HumanStderr" 10;
    lf "exec/tests/suite/server_error_exit.rs" Impl_block "BlockedPipe"
      "" 32 55 "cfg(unix)" ""
      "BlockedPipe" 0;
    lf "exec/tests/suite/server_error_exit.rs" Helper_fn "command"
      "impl:BlockedPipe" 33 54 "" ""
      "sync &self params:3 -> tokio::process::Command" 2;
    lf "exec/tests/suite/server_error_exit.rs" Helper_fn "check_sigterm_cleanup"
      "" 102 159 "cfg(unix)" "a"
      "async free params:1 -> anyhow::Result<()>" 2;

    (* exec/tests/suite/worktree.rs *)
    lf "exec/tests/suite/worktree.rs" Helper_fn "git"
      "" 24 41 "" ""
      "sync free params:2 -> anyhow::Result<()>" 7;
    lf "exec/tests/suite/worktree.rs" Helper_fn "started_thread"
      "" 43 59 "" ""
      "sync free params:1 -> anyhow::Result<String>" 3;

  ]

let kind_count k =
  List.length
    (List.filter (fun i -> i.lf_kind = k) live_fixture_items)

let domain_count d =
  List.length
    (List.filter
       (fun i -> domain_of_file i.lf_file = d)
       live_fixture_items)

let has_flag ch i =
  String.fold_left (fun acc c -> acc || c = ch) false i.lf_flags

let count_where p =
  List.length (List.filter p live_fixture_items)

let starts_with prefix s =
  String.length s >= String.length prefix
  && String.sub s 0 (String.length prefix) = prefix

let distinct_item_files =
  List.sort_uniq String.compare
    (List.map (fun i -> i.lf_file) live_fixture_items)

let registry_files =
  Codex_cli_doctor_integration_exec_outcomes.distinct_files

let live_fixture_goldens_check () =
  [
    ("240 fixture/helper items", List.length live_fixture_items = 240);
    ("141 helper fns", kind_count Helper_fn = 141);
    ( "565 fn definitions = 424 cases + 141 helpers",
      Codex_cli_doctor_integration_exec_outcomes.live_case_count
      + kind_count Helper_fn
      = 565 );
    ("40 fixture consts", kind_count Fixture_const = 40);
    ("29 module decls", kind_count Module_decl = 29);
    ("12 impl blocks", kind_count Impl_block = 12);
    ("10 fixture structs", kind_count Fixture_struct = 10);
    ("7 fixture enums", kind_count Fixture_enum = 7);
    ("1 type alias", kind_count Type_alias = 1);
    ("156 integration items", domain_count Integration_fixture = 156);
    ("40 exec items", domain_count Exec_fixture = 40);
    ("37 support items", domain_count Support_fixture = 37);
    ("7 doctor items", domain_count Doctor_fixture = 7);
    ("55 async helpers", count_where (has_flag 'a') = 55);
    ("13 pub items", count_where (has_flag 'p') = 13);
    ( "17 cfg-gated items",
      count_where (fun i -> i.lf_cfg <> "") = 17 );
    ( "193 top-level items",
      count_where (fun i -> i.lf_parent = "") = 193 );
    ( "29 impl-parented items",
      count_where (fun i -> starts_with "impl:" i.lf_parent) = 29 );
    ( "18 fn-parented items",
      count_where (fun i -> starts_with "fn:" i.lf_parent) = 18 );
    ("46 files define items", List.length distinct_item_files = 46);
    ( "item files are registry plus support",
      List.for_all
        (fun f ->
          List.mem f registry_files || List.mem f support_files)
        distinct_item_files );
    ( "42 registry files define items",
      List.length
        (List.filter
           (fun f -> List.mem f registry_files)
           distinct_item_files)
      = 42 );
    ( "21 registry files define nothing",
      List.length registry_files - 42 = 21 );
    ( "all 4 support files define items",
      List.for_all
        (fun f -> List.mem f distinct_item_files)
        support_files );
    ( "1331 same-file uses",
      List.fold_left (fun acc i -> acc + i.lf_uses) 0
        live_fixture_items
      = 1331 );
    ( "48 zero-use rows",
      count_where (fun i -> i.lf_uses = 0) = 48 );
    ( "7 named zero-use items",
      count_where
        (fun i ->
          i.lf_uses = 0 && i.lf_kind <> Impl_block
          && i.lf_kind <> Module_decl)
      = 7 );
    ( "5915 spanned lines",
      List.fold_left
        (fun acc i -> acc + i.lf_end_line - i.lf_line + 1)
        0 live_fixture_items
      = 5915 );
    ( "spans well formed",
      List.for_all
        (fun i -> i.lf_line <= i.lf_end_line)
        live_fixture_items );
    ( "definition lines unique per file",
      let keys =
        List.map
          (fun i -> i.lf_file ^ "\x00" ^ string_of_int i.lf_line)
          live_fixture_items
      in
      List.length (List.sort_uniq String.compare keys)
      = List.length keys );
    ( "every helper detail carries params and return",
      List.for_all
        (fun i ->
          i.lf_kind <> Helper_fn
          || (starts_with "sync " i.lf_detail
             || starts_with "async " i.lf_detail
             || starts_with "pub sync " i.lf_detail
             || starts_with "pub async " i.lf_detail))
        live_fixture_items );
    ( "async flag matches detail",
      List.for_all
        (fun i ->
          i.lf_kind <> Helper_fn
          || has_flag 'a' i
             = (starts_with "async " i.lf_detail
               || starts_with "pub async " i.lf_detail))
        live_fixture_items );
    ( "const details are types only",
      List.for_all
        (fun i ->
          i.lf_kind <> Fixture_const
          || starts_with "type:" i.lf_detail)
        live_fixture_items );
    ( "36 &str consts",
      count_where
        (fun i ->
          i.lf_kind = Fixture_const && i.lf_detail = "type:&str")
      = 36 );
    ( "3 Duration consts from_secs(30)",
      count_where
        (fun i ->
          i.lf_detail
          = "type:Duration value:Duration::from_secs(30)")
      = 3 );
    ( "7 path module decls",
      count_where
        (fun i ->
          i.lf_kind = Module_decl
          && starts_with "path:" i.lf_detail)
      = 7 );
    ( "no inline modules",
      count_where
        (fun i ->
          i.lf_kind = Module_decl && i.lf_detail = "inline")
      = 0 );
    ( "LOOPBACK defined under both gates",
      count_where (fun i -> i.lf_name = "LOOPBACK") = 2 );
    ( "sandbox_available defined under both gates",
      count_where (fun i -> i.lf_name = "sandbox_available") = 2 );
    ( "longest helper is worktree_start_and_fork",
      List.fold_left
        (fun acc i -> max acc (i.lf_end_line - i.lf_line + 1))
        0 live_fixture_items
      = 918 );
  ]
