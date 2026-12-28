(* Cli completeness deepening round 27: live-test
   helper-body filesystem-fixture surface
   (2026-12-25; upstream 52baeae).

   Remaining untranscribed cli surface was 0; round
   8 transcribed the filesystem-fixture surface of
   the 424 live case bodies (1,240 entries) and
   rounds 20/22/24/26 the helper definitions,
   imports, attributes and helper-body async/time
   surface, but no round extracted the on-disk
   state the 141 helper fns themselves seed, read
   back or demand absent -- the packaged-daemon,
   worktree and daemon-startup scenario builders
   where most fixture trees are actually planted.
   This module transcribes that surface 1:1 per
   helper, in body order, over all 67 live-test
   .rs files (string/comment/raw-string aware,
   nested fn bodies excluded from their parent;
   the fn census reconciles exactly 565 = 424
   cases + 141 helpers with no unclassified fn,
   the (file, name, line) row set equals the
   round-20 Helper_fn set and the round-26 row
   set exactly, and the same extractor over case
   bodies reproduces round 8 kind-for-kind --
   Join_segment 503, Write_file 212, Exists_probe
   69 with the same negation split, every other
   round-8 kind exact): 409 entries in 52 helpers,
   the other 89 planting nothing in-body.  Unlike
   the async surface this one is sync-led: 33 of
   86 sync helpers carry entries against 19 of 55
   async.  Domains: integration 338 entries in
   36 helpers, exec 25/10, support 22/3, doctor
   24/3; 39 files define helpers, 24 carry
   entries; max 74 in worktree_start_and_fork,
   then packaged_daemon_launch 67 and
   daemon_startup 57 -- the three scenario
   builders hold 198 of the 409.  The bool is
   negation for the probes and false elsewhere;
   detail is the spelling, literal path segment
   or dynamic argument head as written, never a
   seeded payload.

   - Tempdir_new 35 in 24 helpers (TempDir::new
     27, tempfile::tempdir 4, tempfile::Builder::
     new 3 -- every Builder chain ends in
     .tempdir_in("/tmp"), the short-sun_path
     socket homes -- and tempfile::tempdir_in 1,
     the queue socket home).  Join_segment 165
     in 35 (70 distinct, longest 40, none empty
     or non-ASCII; config.toml 19 in 17 helpers,
     plugins 10, current and .codex/config.toml
     8 each, .codex 7, app-server-daemon 6,
     auth.json and .agents 5 each).  The 5 string
     joins (.join("\n") x3, " " and "," once
     each) are excluded and counted here.
     Join_dynamic 22 in 12 (CONFIG_TOML_FILE 4,
     release_name / name / metadata 2 each, 2
     if-cfg!(windows) codex.exe/codex executable
     pairs, 5 format! templates kept as
     format!:<template>, rest single bindings).
   - Mutations, detail = fs prefix spelling:
     Write_file 61 in 28 (std::fs 39, fs 22),
     Create_dir_all 18/12, Create_dir 9/5,
     Remove_file 7/3, Symlink_create 5 in 4
     (every one std::os::unix::fs::symlink; the
     windows arm is always the hard-link/copy
     fallback), Hard_link_create 5 in 5 -- a
     kind round 8 never needed, no case body
     hard-links -- Write_executable 3 in 2 and
     Copy_executable 2 in 2 (both codex_utils_
     cargo_bin, the packaged runtime fixtures).
     4 helpers pair a symlink with a hard link
     (the cfg(unix)/cfg(not(unix)) managed-
     binary install); 15 both take a tempdir
     and write, 23 write under a joined segment.
   - Reads: Read_bytes 18 in 6 (fs 12, std::fs
     6 -- settings/pid read-backs concentrate in
     the scenario builders), Read_to_string 9
     in 9, Read_link 2 in 1 (the daemon_startup
     /proc exe+cwd pair).  Canonicalize_path 19
     in 6: 18 method .canonicalize() against 1
     std::fs::canonicalize -- the method form
     round 8's taxonomy did not carry.  File_
     open 1 (std::fs::File::open, the exec
     stdin fixture; the sole OpenOptions in
     helper bodies is a tokio pipe, not fs).
   - Probes, negated = [!] in the same statement
     arm (macro bangs excluded): Exists_probe
     25 in 8, 18 negated (exists 16, both
     try_exists socket polls) against 7 asserted
     -- the must-not-exist surface (no pid file,
     no auth.json, no worktrees dir left
     behind); 4 helpers both write a file and
     demand some path absent.  Is_file_probe 2,
     both on DirEntry file_type() while scanning
     session dirs (1 negated), never on a path;
     Is_dir_probe 1 asserted (db-backups).
     Zero census: Rename_path, Copy_file,
     Remove_dir, Remove_dir_all, Set_permissions,
     Read_dir, Metadata_probe, File_create,
     Is_symlink_probe, tokio::fs of any kind,
     NamedTempFile -- helpers plant and probe,
     they never rename, copy or chmod.  Outside
     the taxonomy, counted here: Path::new 8 in
     1 helper (the worktree retained-path joins),
     PathBuf::from 2, .path() 128 in 40 (tempdir
     accessors), .push( 14 (all vec/args, no
     PathBuf push), .parent()/.file_name() 3
     each, zero .extension()/.with_extension()/
     .metadata().

   Recheck of round 8 against this extractor
   (registered, round 8 not rewritten): its
   1,240 entries reproduce exactly except 25
   forms outside or missed by its taxonomy --
   tempfile::tempdir_in 2 in case bodies
   (remote_exec, statsig_startup) spelled but
   never registered, method .canonicalize() 21,
   Write_executable 1 and Copy_executable 1;
   and its File::open / File::create details
   normalise away the std::fs:: prefix spelled
   upstream (4 each), where this module keeps
   the spelling verbatim.  No production
   deviation found this round.  Goldens
   cross-check the row set against the round-20
   Helper_fn registry and the round-26 rows
   (exact set equality on file/name/line, async
   agreement), pin every aggregate and
   per-domain split, the negation split,
   cross-kind overlaps and detail shapes.
   Nothing here touches a disk; live replay of
   the 424 stays with the differential loop.

   Reuse: ococ has no codex live-test surface;
   nothing carried verbatim per lion criterion,
   no link to ocaml_opencode_lib.  New-write
   share: 100% (helper filesystem-fixture data
   is upstream semantics copied 1:1; seeded
   file contents deliberately not copied). *)

type helper_fs_kind =
  | Tempdir_new
  | Join_segment
  | Join_dynamic
  | Write_file
  | Write_executable
  | Copy_executable
  | Create_dir
  | Create_dir_all
  | Remove_file
  | Remove_dir
  | Remove_dir_all
  | Rename_path
  | Copy_file
  | Set_permissions
  | Symlink_create
  | Hard_link_create
  | File_create
  | File_open
  | Read_to_string
  | Read_bytes
  | Read_dir
  | Read_link
  | Metadata_probe
  | Canonicalize_path
  | Exists_probe
  | Is_file_probe
  | Is_dir_probe
  | Is_symlink_probe

type helper_fs_domain =
  | Doctor_helper
  | Integration_helper
  | Exec_helper
  | Support_helper

type live_helper_fs_case = {
  hf_file : string;
  hf_name : string;
  hf_line : int;
  hf_async : bool;
  hf_entries : (helper_fs_kind * bool * string) list;
      (* kind, negated (probes only), detail
         (spelling / path segment / dynamic
         argument head), in body order *)
}

let hf file name line async_ entries =
  {
    hf_file = file;
    hf_name = name;
    hf_line = line;
    hf_async = async_;
    hf_entries = entries;
  }

let support_files =
  [
    "cli/tests/app_server_daemon/support.rs";
    "cli/tests/common/remote_exec.rs";
    "exec/tests/all.rs";
    "exec/tests/suite/mod.rs";
  ]

let domain_of_file file =
  if List.mem file support_files then Support_helper
  else if
    file = "cli/tests/doctor_enterprise_network.rs"
    || file = "cli/tests/doctor_path_safety.rs"
  then Doctor_helper
  else if String.length file >= 5 && String.sub file 0 5 = "exec/"
  then Exec_helper
  else Integration_helper

let live_helper_fs_cases =
  [


    (* cli/tests/app_server.rs *)
    hf "cli/tests/app_server.rs" "codex_command" 14 false [];

    (* cli/tests/app_server_daemon/package.rs *)
    hf "cli/tests/app_server_daemon/package.rs" "packaged_daemon_launch" 21 false
      [(Join_segment, false, "packages/standalone"); (Join_segment, false, "releases/caller"); (Join_segment, false, "cli-package");
       (Create_dir_all, false, "std::fs"); (Join_dynamic, false, "directory"); (Hard_link_create, false, "std::fs");
       (Join_segment, false, "current/bin/codex"); (Join_segment, false, "bin/codex"); (Join_segment, false, "bin/codex");
       (Write_executable, false, "codex_utils_cargo_bin"); (Join_dynamic, false, "helper"); (Write_file, false, "std::fs");
       (Join_segment, false, "codex-package.json"); (Remove_file, false, "std::fs"); (Join_segment, false, "current");
       (Symlink_create, false, "std::os::unix::fs::symlink"); (Join_segment, false, "current"); (Join_segment, false, "current");
       (Canonicalize_path, false, "method"); (Join_segment, false, "app-server-daemon"); (Remove_file, false, "std::fs");
       (Join_segment, false, "app-server.stderr.log"); (Write_file, false, "std::fs"); (Join_dynamic, false, "log");
       (Write_file, false, "std::fs"); (Join_segment, false, "settings.json"); (Canonicalize_path, false, "method");
       (Canonicalize_path, false, "method"); (Join_segment, false, "packages/app-server-daemon"); (Canonicalize_path, false, "method");
       (Join_segment, false, "current/bin/codex"); (Canonicalize_path, false, "method"); (Join_segment, false, "current");
       (Canonicalize_path, false, "method"); (Join_dynamic, false, "initial_pid_file"); (Exists_probe, false, "exists");
       (Join_segment, false, "app-server-updater.pid"); (Exists_probe, true, "exists"); (Join_segment, false, "current");
       (Join_segment, false, "current"); (Canonicalize_path, false, "method"); (Read_bytes, false, "std::fs");
       (Join_segment, false, "settings.json"); (Canonicalize_path, false, "method"); (Exists_probe, true, "exists");
       (Remove_file, false, "std::fs"); (Join_segment, false, "bin/codex-code-mode-host"); (Canonicalize_path, false, "method");
       (Exists_probe, true, "exists"); (Write_executable, false, "codex_utils_cargo_bin"); (Join_segment, false, "bin/codex-code-mode-host");
       (Join_segment, false, "app-server.pid"); (Exists_probe, true, "exists"); (Join_segment, false, "app-server-updater.pid");
       (Exists_probe, true, "exists"); (Join_segment, false, "bin/codex"); (Canonicalize_path, false, "method");
       (Join_segment, false, "auto-update-version"); (Exists_probe, true, "exists"); (Read_bytes, false, "std::fs");
       (Join_segment, false, "settings.json"); (Read_bytes, false, "std::fs"); (Join_segment, false, "bin/codex-code-mode-host");
       (Read_bytes, false, "std::fs"); (Join_segment, false, "bin/codex-code-mode-host"); (Join_segment, false, "current");
       (Canonicalize_path, false, "method")];

    (* cli/tests/app_server_daemon/support.rs *)
    hf "cli/tests/app_server_daemon/support.rs" "new" 24 false
      [(Tempdir_new, false, "tempfile::Builder::new"); (Canonicalize_path, false, "std::fs"); (Join_segment, false, "packages/standalone");
       (Join_segment, false, "releases"); (Join_dynamic, false, "release_name"); (Join_segment, false, "bin/codex");
       (Create_dir_all, false, "std::fs"); (Hard_link_create, false, "std::fs"); (Write_file, false, "std::fs");
       (Join_segment, false, "auto-update-version"); (Symlink_create, false, "std::os::unix::fs::symlink"); (Join_dynamic, false, "release_name");
       (Join_segment, false, "current"); (Join_segment, false, "app-server-daemon"); (Create_dir, false, "std::fs");
       (Write_file, false, "std::fs"); (Join_segment, false, "app-server.stderr.log")];
    hf "cli/tests/app_server_daemon/support.rs" "command" 75 false [];
    hf "cli/tests/app_server_daemon/support.rs" "lifecycle" 81 false [];
    hf "cli/tests/app_server_daemon/support.rs" "pid" 94 false
      [(Read_bytes, false, "std::fs"); (Join_segment, false, "app-server-daemon"); (Join_dynamic, false, "name")];
    hf "cli/tests/app_server_daemon/support.rs" "drop" 104 false [];
    hf "cli/tests/app_server_daemon/support.rs" "signal" 116 false [];
    hf "cli/tests/app_server_daemon/support.rs" "wait_for_exit" 126 false [];

    (* cli/tests/app_server_daemon_windows.rs *)
    hf "cli/tests/app_server_daemon_windows.rs" "drop" 56 false [];

    (* cli/tests/cloud_config.rs *)
    hf "cli/tests/cloud_config.rs" "for_backend" 59 true
      [(Tempdir_new, false, "TempDir::new"); (Write_file, false, "std::fs"); (Join_segment, false, "config.toml")];
    hf "cli/tests/cloud_config.rs" "new" 105 true [];
    hf "cli/tests/cloud_config.rs" "command" 142 false [];
    hf "cli/tests/cloud_config.rs" "output" 160 true [];
    hf "cli/tests/cloud_config.rs" "assert_user_config_unchanged" 173 false
      [(Read_to_string, false, "std::fs"); (Join_segment, false, "config.toml")];
    hf "cli/tests/cloud_config.rs" "mock_startup_bundle" 475 true [];
    hf "cli/tests/cloud_config.rs" "successful_json" 535 true [];
    hf "cli/tests/cloud_config.rs" "check_registration" 764 true
      [(Write_file, false, "std::fs"); (Join_segment, false, "config.toml")];

    (* cli/tests/common/remote_exec.rs *)
    hf "cli/tests/common/remote_exec.rs" "start" 38 true
      [(Exists_probe, true, "try_exists"); (Tempdir_new, false, "TempDir::new")];
    hf "cli/tests/common/remote_exec.rs" "caller_command" 109 false [];

    (* cli/tests/daemon_startup.rs *)
    hf "cli/tests/daemon_startup.rs" "check_terminal_resume_procfs" 16 false
      [(Read_link, false, "fs"); (Join_segment, false, "exe"); (Canonicalize_path, false, "method");
       (Read_link, false, "fs"); (Join_segment, false, "cwd"); (Canonicalize_path, false, "method");
       (Read_bytes, false, "fs"); (Join_segment, false, "environ")];
    hf "cli/tests/daemon_startup.rs" "daemon_startup" 241 true
      [(Canonicalize_path, false, "method"); (Tempdir_new, false, "tempfile::tempdir"); (Canonicalize_path, false, "method");
       (Tempdir_new, false, "tempfile::Builder::new"); (Tempdir_new, false, "tempfile::tempdir"); (Create_dir, false, "fs");
       (Join_segment, false, ".codex"); (Write_file, false, "fs"); (Join_segment, false, ".codex/config.toml");
       (Write_file, false, "fs"); (Join_segment, false, "config.toml"); (Write_file, false, "fs");
       (Join_segment, false, "auth.json"); (Tempdir_new, false, "tempfile::tempdir"); (Symlink_create, false, "std::os::unix::fs::symlink");
       (Join_segment, false, ".codex"); (Join_segment, false, "packages/app-server-daemon/current/bin"); (Join_dynamic, false, "if-cfg:codex.exe/codex");
       (Create_dir_all, false, "fs"); (Join_segment, false, "packages/app-server-daemon/current/bin"); (Symlink_create, false, "std::os::unix::fs::symlink");
       (Hard_link_create, false, "fs"); (Copy_executable, false, "codex_utils_cargo_bin"); (Join_segment, false, "app-server-daemon");
       (Write_file, false, "fs"); (Join_segment, false, "app-server-daemon/settings.json"); (Join_segment, false, "app-server-daemon/daemon.pid");
       (Read_bytes, false, "fs"); (Write_file, false, "fs"); (Join_segment, false, "sessions/2025/01/05");
       (Create_dir_all, false, "fs"); (Write_file, false, "fs"); (Join_dynamic, false, "format!:rollout-2025-01-05T12-00-00-{thread_id}.jsonl");
       (Read_bytes, false, "fs"); (Read_bytes, false, "fs"); (Read_bytes, false, "fs");
       (Read_bytes, false, "fs"); (Join_segment, false, "app-server-daemon/settings.json"); (Join_segment, false, "db-backups");
       (Is_dir_probe, false, "is_dir"); (Read_to_string, false, "fs"); (Join_segment, false, "config.toml");
       (Read_bytes, false, "fs"); (Read_bytes, false, "fs"); (Join_segment, false, "app-server-daemon/settings.json");
       (Join_segment, false, "app-server-daemon/daemon.pid"); (Exists_probe, false, "exists"); (Exists_probe, false, "exists");
       (Exists_probe, true, "exists"); (Read_bytes, false, "fs"); (Read_bytes, false, "fs");
       (Join_segment, false, "app-server-daemon"); (Exists_probe, true, "exists"); (Join_segment, false, "packages/app-server-daemon");
       (Exists_probe, true, "exists"); (Exists_probe, false, "exists"); (Exists_probe, true, "exists")];

    (* cli/tests/debug_clear_memories.rs *)
    hf "cli/tests/debug_clear_memories.rs" "codex_command" 9 false [];

    (* cli/tests/debug_models.rs *)
    hf "cli/tests/debug_models.rs" "codex_command" 6 false [];

    (* cli/tests/doctor_enterprise_network.rs *)
    hf "cli/tests/doctor_enterprise_network.rs" "local_provider" 24 true
      [(Tempdir_new, false, "TempDir::new"); (Write_file, false, "std::fs"); (Join_segment, false, "config.toml")];
    hf "cli/tests/doctor_enterprise_network.rs" "local_command" 46 false [];
    hf "cli/tests/doctor_enterprise_network.rs" "doctor_report" 454 false [];

    (* cli/tests/doctor_path_safety.rs *)
    hf "cli/tests/doctor_path_safety.rs" "new" 36 false
      [(Tempdir_new, false, "TempDir::new"); (Join_segment, false, "home"); (Create_dir, false, "std::fs");
       (Join_dynamic, false, "format!:codex{}"); (Hard_link_create, false, "std::fs"); (Join_segment, false, "workspace");
       (Join_segment, false, "node_modules/.bin"); (Join_segment, false, "helper-ran"); (Create_dir_all, false, "std::fs");
       (Create_dir_all, false, "std::fs"); (Join_segment, false, ".git"); (Write_file, false, "std::fs");
       (Join_segment, false, "config.toml"); (Join_dynamic, false, "name"); (Write_executable, false, "codex_utils_cargo_bin");
       (Write_file, false, "std::fs"); (Join_dynamic, false, "format!:{name}.cmd"); (Write_file, false, "std::fs");
       (Join_segment, false, "rg.exe")];
    hf "cli/tests/doctor_path_safety.rs" "command" 118 false
      [(Join_segment, false, "node_modules/@openai/codex"); (Join_segment, false, "managed_config.toml")];

    (* cli/tests/exec_server.rs *)
    hf "cli/tests/exec_server.rs" "codex_command" 64 false [];
    hf "cli/tests/exec_server.rs" "assert_pat_registry_reload" 219 true
      [(Tempdir_new, false, "TempDir::new"); (Write_file, false, "std::fs"); (Join_segment, false, "config.toml");
       (Join_segment, false, "auth.json"); (Write_file, false, "std::fs"); (Write_file, false, "std::fs");
       (Remove_file, false, "std::fs")];
    hf "cli/tests/exec_server.rs" "accept_parent_lifetime_websocket" 1041 true [];
    hf "cli/tests/exec_server.rs" "registered_parent_lifetime_executor_public_key" 1054 true [];
    hf "cli/tests/exec_server.rs" "proxy_parent_lifetime_relay" 1069 true [];
    hf "cli/tests/exec_server.rs" "send_json_line" 1241 true [];
    hf "cli/tests/exec_server.rs" "wait_for_response" 1300 true [];
    hf "cli/tests/exec_server.rs" "assert_metric_point" 1320 false [];

    (* cli/tests/features.rs *)
    hf "cli/tests/features.rs" "codex_command" 22 false [];

    (* cli/tests/login.rs *)
    hf "cli/tests/login.rs" "codex_command" 33 false [];
    hf "cli/tests/login.rs" "workload_identity_command" 39 false [];
    hf "cli/tests/login.rs" "write_file_auth_config" 51 false
      [(Write_file, false, "std::fs"); (Join_segment, false, "config.toml")];
    hf "cli/tests/login.rs" "read_auth_json" 59 false
      [(Read_to_string, false, "std::fs"); (Join_segment, false, "auth.json")];

    (* cli/tests/marketplace_add.rs *)
    hf "cli/tests/marketplace_add.rs" "codex_command" 11 false [];
    hf "cli/tests/marketplace_add.rs" "write_marketplace_source" 17 false
      [(Create_dir_all, false, "std::fs"); (Join_segment, false, ".agents/plugins"); (Create_dir_all, false, "std::fs");
       (Join_segment, false, "plugins/sample/.codex-plugin"); (Write_file, false, "std::fs"); (Join_segment, false, ".agents/plugins/marketplace.json");
       (Write_file, false, "std::fs"); (Join_segment, false, "plugins/sample/.codex-plugin/plugin.json"); (Write_file, false, "std::fs");
       (Join_segment, false, "plugins/sample/marker.txt")];

    (* cli/tests/marketplace_remove.rs *)
    hf "cli/tests/marketplace_remove.rs" "codex_command" 12 false [];
    hf "cli/tests/marketplace_remove.rs" "configured_marketplace_update" 18 false [];
    hf "cli/tests/marketplace_remove.rs" "write_installed_marketplace" 27 false
      [(Join_dynamic, false, "marketplace_name"); (Create_dir_all, false, "std::fs"); (Join_segment, false, ".agents/plugins");
       (Write_file, false, "std::fs"); (Join_segment, false, ".agents/plugins/marketplace.json"); (Write_file, false, "std::fs");
       (Join_segment, false, "marker.txt")];

    (* cli/tests/marketplace_upgrade.rs *)
    hf "cli/tests/marketplace_upgrade.rs" "codex_command" 10 false [];

    (* cli/tests/mcp_add_remove.rs *)
    hf "cli/tests/mcp_add_remove.rs" "codex_command" 17 false [];

    (* cli/tests/mcp_list.rs *)
    hf "cli/tests/mcp_list.rs" "codex_command" 32 false [];
    hf "cli/tests/mcp_list.rs" "configure_http_oauth_server" 38 true [];

    (* cli/tests/mcp_login.rs *)
    hf "cli/tests/mcp_login.rs" "new" 41 true [];
    hf "cli/tests/mcp_login.rs" "with_scopes" 45 true
      [(Tempdir_new, false, "TempDir::new"); (Write_file, false, "std::fs"); (Join_segment, false, "config.toml")];
    hf "cli/tests/mcp_login.rs" "mount_oauth" 75 true [];
    hf "cli/tests/mcp_login.rs" "mount_resource_metadata" 112 true [];
    hf "cli/tests/mcp_login.rs" "start" 136 true [];
    hf "cli/tests/mcp_login.rs" "read_authorization_url" 173 true [];
    hf "cli/tests/mcp_login.rs" "callback" 201 false [];
    hf "cli/tests/mcp_login.rs" "finish" 212 true [];
    hf "cli/tests/mcp_login.rs" "assert_no_browser_exchanges_pasted_callback_and_saves_credentials" 332 true
      [(Read_bytes, false, "std::fs"); (Join_segment, false, ".credentials.json")];

    (* cli/tests/plugin_cli.rs *)
    hf "cli/tests/plugin_cli.rs" "marketplace_list_row" 38 false [];
    hf "cli/tests/plugin_cli.rs" "codex_command" 46 false [];
    hf "cli/tests/plugin_cli.rs" "codex_command_in" 53 false [];
    hf "cli/tests/plugin_cli.rs" "configured_local_marketplace" 59 false [];
    hf "cli/tests/plugin_cli.rs" "write_plugins_enabled_config" 68 false
      [(Write_file, false, "std::fs"); (Join_dynamic, false, "CONFIG_TOML_FILE")];
    hf "cli/tests/plugin_cli.rs" "write_marketplace_source_with_manifest" 78 false
      [(Create_dir_all, false, "std::fs"); (Join_segment, false, ".agents"); (Join_segment, false, "plugins");
       (Create_dir_all, false, "std::fs"); (Join_segment, false, "plugins"); (Join_segment, false, "sample");
       (Join_segment, false, ".codex-plugin"); (Write_file, false, "std::fs"); (Join_segment, false, ".agents");
       (Join_segment, false, "plugins"); (Join_segment, false, "marketplace.json"); (Write_file, false, "std::fs");
       (Join_segment, false, "plugins"); (Join_segment, false, "sample"); (Join_segment, false, ".codex-plugin");
       (Join_segment, false, "plugin.json")];
    hf "cli/tests/plugin_cli.rs" "write_marketplace_source" 99 false [];
    hf "cli/tests/plugin_cli.rs" "write_marketplace_source_with_explicit_empty_products" 117 false [];
    hf "cli/tests/plugin_cli.rs" "setup_local_marketplace" 138 false
      [(Tempdir_new, false, "TempDir::new"); (Tempdir_new, false, "TempDir::new")];
    hf "cli/tests/plugin_cli.rs" "setup_unconfigured_local_marketplace" 152 false
      [(Tempdir_new, false, "TempDir::new"); (Tempdir_new, false, "TempDir::new")];
    hf "cli/tests/plugin_cli.rs" "setup_local_marketplace_with_explicit_empty_products" 160 false
      [(Tempdir_new, false, "TempDir::new"); (Tempdir_new, false, "TempDir::new")];
    hf "cli/tests/plugin_cli.rs" "setup_configured_marketplace_without_manifest" 174 false
      [(Tempdir_new, false, "TempDir::new"); (Tempdir_new, false, "TempDir::new")];
    hf "cli/tests/plugin_cli.rs" "setup_configured_marketplace_with_malformed_manifest" 187 false
      [(Tempdir_new, false, "TempDir::new"); (Tempdir_new, false, "TempDir::new"); (Create_dir_all, false, "std::fs");
       (Join_segment, false, ".agents"); (Join_segment, false, "plugins"); (Write_file, false, "std::fs");
       (Join_segment, false, ".agents"); (Join_segment, false, "plugins"); (Join_segment, false, "marketplace.json")];
    hf "cli/tests/plugin_cli.rs" "setup_local_marketplace_with_implicit_system_roots" 209 false
      [(Join_segment, false, ".tmp"); (Join_segment, false, "bundled-marketplaces"); (Join_segment, false, "openai-bundled");
       (Create_dir_all, false, "std::fs"); (Tempdir_new, false, "TempDir::new"); (Join_segment, false, ".cache");
       (Join_segment, false, "codex-runtimes"); (Join_segment, false, "codex-primary-runtime"); (Join_segment, false, "plugins");
       (Join_segment, false, "openai-primary-runtime"); (Create_dir_all, false, "std::fs")];
    hf "cli/tests/plugin_cli.rs" "setup_custom_marketplace_under_implicit_system_root" 244 false
      [(Tempdir_new, false, "TempDir::new"); (Join_segment, false, ".tmp"); (Join_segment, false, "bundled-marketplaces");
       (Join_segment, false, "custom-marketplace"); (Create_dir_all, false, "std::fs")];
    hf "cli/tests/plugin_cli.rs" "remove_installed_plugin_config" 264 false
      [(Join_dynamic, false, "CONFIG_TOML_FILE"); (Read_to_string, false, "std::fs"); (Write_file, false, "std::fs")];
    hf "cli/tests/plugin_cli.rs" "setup_configured_local_marketplace_with_missing_source" 288 false
      [(Tempdir_new, false, "TempDir::new"); (Write_file, false, "std::fs"); (Join_dynamic, false, "CONFIG_TOML_FILE")];
    hf "cli/tests/plugin_cli.rs" "setup_configured_local_marketplace_with_invalid_name" 302 false
      [(Tempdir_new, false, "TempDir::new"); (Write_file, false, "std::fs"); (Join_dynamic, false, "CONFIG_TOML_FILE")];
    hf "cli/tests/plugin_cli.rs" "assert_configured_marketplace_snapshot_failure" 317 false [];
    hf "cli/tests/plugin_cli.rs" "assert_marketplace_failure" 332 false [];
    hf "cli/tests/plugin_cli.rs" "assert_plugin_list_succeeds_when_stdout_closes_early" 654 true [];
    hf "cli/tests/plugin_cli.rs" "sample_remote_plugin_bundle" 1194 false [];
    hf "cli/tests/plugin_cli.rs" "new" 1222 true
      [(Tempdir_new, false, "TempDir::new"); (Write_file, false, "std::fs"); (Join_segment, false, "config.toml")];
    hf "cli/tests/plugin_cli.rs" "write_local_curated_marketplace" 1262 false
      [(Join_segment, false, ".tmp"); (Join_segment, false, "plugins"); (Write_file, false, "std::fs");
       (Join_segment, false, ".tmp"); (Join_segment, false, "plugins.sha"); (Write_file, false, "std::fs");
       (Join_segment, false, ".agents"); (Join_segment, false, "plugins"); (Join_segment, false, "api_marketplace.json");
       (Join_segment, false, "plugins"); (Join_segment, false, "sample")];
    hf "cli/tests/plugin_cli.rs" "run" 1295 true [];
    hf "cli/tests/plugin_cli.rs" "success" 1309 true [];
    hf "cli/tests/plugin_cli.rs" "expected_remote_installation" 1320 false [];

    (* cli/tests/queue.rs *)
    hf "cli/tests/queue.rs" "socket_test_home" 31 false
      [(Tempdir_new, false, "tempfile::tempdir_in"); (Tempdir_new, false, "TempDir::new")];
    hf "cli/tests/queue.rs" "respond_to_queue_request" 40 true [];
    hf "cli/tests/queue.rs" "run_remote_queue_command" 225 true
      [(Tempdir_new, false, "TempDir::new"); (Write_file, false, "std::fs"); (Join_segment, false, "config.toml")];
    hf "cli/tests/queue.rs" "wait_for_socket" 273 true
      [(Exists_probe, true, "try_exists")];
    hf "cli/tests/queue.rs" "assert_queue_rejects_daemon_bypass" 991 true
      [(Create_dir_all, false, "std::fs"); (Exists_probe, true, "exists")];

    (* cli/tests/rollout_trace.rs *)
    hf "cli/tests/rollout_trace.rs" "reduce_with_recording_binary" 333 true
      [(File_open, false, "std::fs::File::open"); (Join_segment, false, "state.json")];

    (* cli/tests/sandbox_cloud_config.rs *)
    hf "cli/tests/sandbox_cloud_config.rs" "run_cloud_sandbox" 253 true [];
    hf "cli/tests/sandbox_cloud_config.rs" "run_cloud_sandbox_command" 271 true
      [(Tempdir_new, false, "TempDir::new"); (Write_file, false, "std::fs"); (Join_segment, false, "config.toml")];

    (* cli/tests/sandbox_network_proxy.rs *)
    hf "cli/tests/sandbox_network_proxy.rs" "sandbox_unavailable" 18 false [];

    (* cli/tests/sandbox_tty.rs *)
    hf "cli/tests/sandbox_tty.rs" "run_probe" 93 true [];

    (* cli/tests/shared_sandbox_launcher.rs *)
    hf "cli/tests/shared_sandbox_launcher.rs" "sandbox_available" 29 false [];
    hf "cli/tests/shared_sandbox_launcher.rs" "sandbox_available" 46 false
      [(Tempdir_new, false, "TempDir::new"); (Write_file, false, "std::fs"); (Join_segment, false, "config.toml")];
    hf "cli/tests/shared_sandbox_launcher.rs" "spawn_launcher" 95 false
      [(Write_file, false, "std::fs"); (Join_segment, false, "config.toml")];
    hf "cli/tests/shared_sandbox_launcher.rs" "start_launcher" 111 true [];
    hf "cli/tests/shared_sandbox_launcher.rs" "next_event" 120 true [];
    hf "cli/tests/shared_sandbox_launcher.rs" "stop_launcher" 160 true [];

    (* cli/tests/update.rs *)
    hf "cli/tests/update.rs" "codex_command" 6 false [];

    (* cli/tests/worktree.rs *)
    hf "cli/tests/worktree.rs" "git" 20 false [];
    hf "cli/tests/worktree.rs" "feed" 44 false [];
    hf "cli/tests/worktree.rs" "rejected_start" 77 true [];
    hf "cli/tests/worktree.rs" "worktree_start_and_fork" 151 true
      [(Tempdir_new, false, "tempfile::Builder::new"); (Tempdir_new, false, "TempDir::new"); (Canonicalize_path, false, "method");
       (Join_segment, false, "home"); (Join_segment, false, "source"); (Join_segment, false, "launcher");
       (Join_segment, false, "extra"); (Create_dir, false, "fs"); (Create_dir, false, "fs");
       (Join_segment, false, ".codex"); (Write_file, false, "fs"); (Join_segment, false, ".codex/config.toml");
       (Write_file, false, "fs"); (Join_segment, false, "AGENTS.md"); (Create_dir, false, "fs");
       (Join_segment, false, ".codex"); (Write_file, false, "fs"); (Join_segment, false, ".codex/config.toml");
       (Write_file, false, "fs"); (Join_segment, false, "config.toml"); (Write_file, false, "fs");
       (Join_segment, false, "AGENTS.md"); (Write_file, false, "fs"); (Join_segment, false, ".codex/config.toml");
       (Join_segment, false, "packages/app-server-daemon/current/bin"); (Create_dir_all, false, "fs"); (Join_dynamic, false, "if-cfg:codex.exe/codex");
       (Symlink_create, false, "std::os::unix::fs::symlink"); (Canonicalize_path, false, "method"); (Hard_link_create, false, "fs");
       (Copy_executable, false, "codex_utils_cargo_bin"); (Create_dir, false, "fs"); (Join_segment, false, "app-server-daemon");
       (Write_file, false, "fs"); (Join_segment, false, "app-server-daemon/settings.json"); (Write_file, false, "fs");
       (Join_segment, false, ".codex/config.toml"); (Write_file, false, "fs"); (Join_segment, false, ".codex/config.toml");
       (Join_segment, false, "worktrees"); (Read_bytes, false, "fs"); (Join_dynamic, false, "metadata");
       (Join_segment, false, ".codex"); (Tempdir_new, false, "tempfile::tempdir"); (Write_file, false, "fs");
       (Create_dir, false, "fs"); (Join_segment, false, "worktrees"); (Exists_probe, true, "exists");
       (Join_segment, false, "fork-sqlite"); (Create_dir_all, false, "fs"); (Write_file, false, "fs");
       (Join_segment, false, "auth.json"); (Exists_probe, true, "exists"); (Read_bytes, false, "fs");
       (Join_segment, false, "extra"); (Join_segment, false, "config.toml"); (Read_to_string, false, "fs");
       (Write_file, false, "fs"); (Join_segment, false, "cloud-config-bundle-cache.json"); (Exists_probe, false, "exists");
       (Remove_file, false, "fs"); (Exists_probe, false, "exists"); (Remove_file, false, "fs");
       (Join_segment, false, ".codex"); (Join_segment, false, ".codex"); (Join_dynamic, false, "metadata");
       (Exists_probe, true, "exists"); (Write_file, false, "fs"); (Exists_probe, false, "exists");
       (Remove_file, false, "fs"); (Write_file, false, "fs"); (Join_segment, false, ".codex/config.toml");
       (Write_file, false, "fs"); (Join_segment, false, ".codex/config.toml")];
    hf "cli/tests/worktree.rs" "drop" 279 false [];

    (* exec/tests/event_processor_with_json_output.rs *)
    hf "exec/tests/event_processor_with_json_output.rs" "final_answer_events" 1596 false [];
    hf "exec/tests/event_processor_with_json_output.rs" "check_streamed_final_message" 1831 false [];

    (* exec/tests/suite/approval_policy.rs *)
    hf "exec/tests/suite/approval_policy.rs" "run_exec_with_config" 7 true
      [(Write_file, false, "std::fs"); (Join_segment, false, "config.toml")];
    hf "exec/tests/suite/approval_policy.rs" "run_exec_with_auto_review_config" 34 true [];

    (* exec/tests/suite/completion_backfill_tests.rs *)
    hf "exec/tests/suite/completion_backfill_tests.rs" "body_contains" 17 false [];

    (* exec/tests/suite/daybreak.rs *)
    hf "exec/tests/suite/daybreak.rs" "started_thread" 9 false [];
    hf "exec/tests/suite/daybreak.rs" "configured_daybreak_exec" 225 true
      [(Write_file, false, "std::fs"); (Join_segment, false, "auth.json"); (Join_segment, false, "catalog.json");
       (Write_file, false, "std::fs"); (Write_file, false, "std::fs"); (Join_segment, false, "config.toml")];

    (* exec/tests/suite/ephemeral.rs *)
    hf "exec/tests/suite/ephemeral.rs" "exec_sse_response" 10 false [];
    hf "exec/tests/suite/ephemeral.rs" "session_rollout_count" 18 false
      [(Join_segment, false, "sessions"); (Exists_probe, true, "exists"); (Is_file_probe, false, "is_file")];

    (* exec/tests/suite/resume.rs *)
    hf "exec/tests/suite/resume.rs" "find_session_file_containing_marker" 20 false
      [(Is_file_probe, true, "is_file"); (Read_to_string, false, "std::fs")];
    hf "exec/tests/suite/resume.rs" "extract_conversation_id" 68 false
      [(Read_to_string, false, "std::fs")];
    hf "exec/tests/suite/resume.rs" "last_user_image_count" 80 false
      [(Read_to_string, false, "std::fs")];
    hf "exec/tests/suite/resume.rs" "exec_sse_response" 113 false [];
    hf "exec/tests/suite/resume.rs" "mount_exec_responses" 123 true [];

    (* exec/tests/suite/sandbox.rs *)
    hf "exec/tests/suite/sandbox.rs" "spawn_command_under_sandbox" 15 true [];
    hf "exec/tests/suite/sandbox.rs" "linux_sandbox_test_env" 101 true [];
    hf "exec/tests/suite/sandbox.rs" "can_apply_linux_sandbox_policy" 124 true [];
    hf "exec/tests/suite/sandbox.rs" "unix_sock_body" 419 false [];
    hf "exec/tests/suite/sandbox.rs" "run_code_under_sandbox" 505 true [];

    (* exec/tests/suite/seatbelt.rs *)
    hf "exec/tests/suite/seatbelt.rs" "workspace_fixture" 122 false
      [(Tempdir_new, false, "TempDir::new"); (Join_segment, false, "workspace"); (Create_dir, false, "fs");
       (Canonicalize_path, false, "method")];
    hf "exec/tests/suite/seatbelt.rs" "permission_profile" 133 false [];
    hf "exec/tests/suite/seatbelt.rs" "denied_glob_profile" 154 false [];
    hf "exec/tests/suite/seatbelt.rs" "run_sandboxed_command" 164 true [];
    hf "exec/tests/suite/seatbelt.rs" "run_path_command" 184 true [];
    hf "exec/tests/suite/seatbelt.rs" "assert_denied_read" 198 true [];
    hf "exec/tests/suite/seatbelt.rs" "assert_file_contents" 212 false
      [(Read_to_string, false, "fs")];
    hf "exec/tests/suite/seatbelt.rs" "run_shell_command" 216 true [];
    hf "exec/tests/suite/seatbelt.rs" "run_after_policy_applied" 236 true
      [(Join_dynamic, false, "format!:{label}.ready.txt"); (Join_dynamic, false, "format!:{label}.proceed.txt"); (Exists_probe, true, "exists");
       (Write_file, false, "fs")];

    (* exec/tests/suite/server_error_exit.rs *)
    hf "exec/tests/suite/server_error_exit.rs" "command" 33 false [];
    hf "exec/tests/suite/server_error_exit.rs" "check_sigterm_cleanup" 102 true
      [(Join_segment, false, "ready")];

    (* exec/tests/suite/worktree.rs *)
    hf "exec/tests/suite/worktree.rs" "git" 24 false [];
    hf "exec/tests/suite/worktree.rs" "started_thread" 43 false [];
  ]


let live_helper_fs_case_count =
  List.length live_helper_fs_cases

let key file name line =
  file ^ "\t" ^ name ^ "\t" ^ string_of_int line

let row_keys =
  List.sort String.compare
    (List.map
       (fun c -> key c.hf_file c.hf_name c.hf_line)
       live_helper_fs_cases)

let all_entries =
  List.concat_map (fun c -> c.hf_entries)
    live_helper_fs_cases

let kind_count kind =
  List.length
    (List.filter (fun (k, _, _) -> k = kind) all_entries)

let kind_cases kind =
  List.length
    (List.filter
       (fun c ->
         List.exists (fun (k, _, _) -> k = kind)
           c.hf_entries)
       live_helper_fs_cases)

let detail_count kind detail =
  List.length
    (List.filter
       (fun (k, _, d) -> k = kind && d = detail)
       all_entries)

let negated_count kind =
  List.length
    (List.filter (fun (k, neg, _) -> k = kind && neg)
       all_entries)

let cases_with kinds =
  List.length
    (List.filter
       (fun c ->
         List.for_all
           (fun kind ->
             List.exists (fun (k, _, _) -> k = kind)
               c.hf_entries)
           kinds)
       live_helper_fs_cases)

let domain_entries domain =
  List.fold_left
    (fun acc c ->
      acc
      + if domain_of_file c.hf_file = domain then
          List.length c.hf_entries
        else 0)
    0 live_helper_fs_cases

let domain_cases domain =
  List.length
    (List.filter
       (fun c ->
         domain_of_file c.hf_file = domain
         && c.hf_entries <> [])
       live_helper_fs_cases)

let domain_rows domain =
  List.length
    (List.filter
       (fun c -> domain_of_file c.hf_file = domain)
       live_helper_fs_cases)

let live_helper_fs_goldens_check () =
  let registry_keys =
    List.sort String.compare
      (List.filter_map
         (fun i ->
           let open Codex_cli_live_test_fixture_surface in
           if i.lf_kind = Helper_fn then
             Some (key i.lf_file i.lf_name i.lf_line)
           else None)
         Codex_cli_live_test_fixture_surface
         .live_fixture_items)
  in
  let round26_keys =
    List.sort String.compare
      (List.map
         (fun c ->
           let open
             Codex_cli_live_test_helper_async_time_surface
           in
           key c.ha_file c.ha_name c.ha_line)
         Codex_cli_live_test_helper_async_time_surface
         .live_helper_async_cases)
  in
  [
    ( "141 helper rows, set equals round-20 Helper_fn \
       registry and round-26 rows",
      live_helper_fs_case_count = 141
      && row_keys = registry_keys
      && row_keys = round26_keys );
    ( "async flags agree with round 26, 55 async",
      List.length
        (List.filter (fun c -> c.hf_async)
           live_helper_fs_cases)
      = 55
      && List.for_all2
           (fun c d ->
             let open
               Codex_cli_live_test_helper_async_time_surface
             in
             c.hf_file = d.ha_file && c.hf_name = d.ha_name
             && c.hf_line = d.ha_line
             && c.hf_async = d.ha_async)
           live_helper_fs_cases
           Codex_cli_live_test_helper_async_time_surface
           .live_helper_async_cases );
    ( "409 entries in 52 helpers, 89 without",
      List.length all_entries = 409
      && List.length
           (List.filter
              (fun c -> c.hf_entries <> [])
              live_helper_fs_cases)
         = 52
      && List.length
           (List.filter
              (fun c -> c.hf_entries = [])
              live_helper_fs_cases)
         = 89 );
    ( "sync-led: 33 of 86 sync, 19 of 55 async carry \
       entries",
      List.length
        (List.filter
           (fun c ->
             (not c.hf_async) && c.hf_entries <> [])
           live_helper_fs_cases)
      = 33
      && List.length
           (List.filter
              (fun c ->
                c.hf_async && c.hf_entries <> [])
              live_helper_fs_cases)
         = 19 );
    ( "338 integration, 25 exec, 22 support, 24 doctor \
       entries",
      domain_entries Integration_helper = 338
      && domain_entries Exec_helper = 25
      && domain_entries Support_helper = 22
      && domain_entries Doctor_helper = 24 );
    ( "95 integration, 32 exec, 9 support, 5 doctor rows",
      domain_rows Integration_helper = 95
      && domain_rows Exec_helper = 32
      && domain_rows Support_helper = 9
      && domain_rows Doctor_helper = 5 );
    ( "36 integration, 10 exec, 3 support, 3 doctor \
       helpers with entries",
      domain_cases Integration_helper = 36
      && domain_cases Exec_helper = 10
      && domain_cases Support_helper = 3
      && domain_cases Doctor_helper = 3 );
    ( "max 74 entries in one helper",
      List.fold_left
        (fun acc c -> max acc (List.length c.hf_entries))
        0 live_helper_fs_cases
      = 74 );
    ( "35 tempdir in 24 helpers by spelling",
      kind_count Tempdir_new = 35
      && kind_cases Tempdir_new = 24
      && detail_count Tempdir_new "TempDir::new" = 27
      && detail_count Tempdir_new "tempfile::tempdir" = 4
      && detail_count Tempdir_new "tempfile::Builder::new"
         = 3
      && detail_count Tempdir_new "tempfile::tempdir_in"
         = 1 );
    ( "165 join segments in 35 helpers, config.toml 19 \
       in 17",
      kind_count Join_segment = 165
      && kind_cases Join_segment = 35
      && detail_count Join_segment "config.toml" = 19
      && List.length
           (List.filter
              (fun c ->
                List.exists
                  (fun (k, _, d) ->
                    k = Join_segment && d = "config.toml")
                  c.hf_entries)
              live_helper_fs_cases)
         = 17
      && detail_count Join_segment "plugins" = 10
      && detail_count Join_segment "current" = 8
      && detail_count Join_segment ".codex/config.toml" = 8
      && detail_count Join_segment ".codex" = 7 );
    ( "join segments non-empty ASCII, longest 40",
      List.for_all
        (fun (k, _, d) ->
          k <> Join_segment
          || (d <> "" && String.length d <= 40
              && String.for_all
                   (fun ch -> Char.code ch < 128)
                   d))
        all_entries
      && List.exists
           (fun (k, _, d) ->
             k = Join_segment && String.length d = 40)
           all_entries );
    ( "22 dynamic joins in 12 helpers, 5 format \
       templates, 2 if-cfg pairs",
      kind_count Join_dynamic = 22
      && kind_cases Join_dynamic = 12
      && detail_count Join_dynamic "CONFIG_TOML_FILE" = 4
      && detail_count Join_dynamic
           "if-cfg:codex.exe/codex"
         = 2
      && List.length
           (List.filter
              (fun (k, _, d) ->
                k = Join_dynamic
                && String.length d > 8
                && String.sub d 0 8 = "format!:")
              all_entries)
         = 5 );
    ( "61 writes in 28 helpers, std::fs 39 fs 22",
      kind_count Write_file = 61
      && kind_cases Write_file = 28
      && detail_count Write_file "std::fs" = 39
      && detail_count Write_file "fs" = 22 );
    ( "27 create-dir, 7 remove, 5 symlink, 5 hard-link",
      kind_count Create_dir = 9
      && kind_cases Create_dir = 5
      && kind_count Create_dir_all = 18
      && kind_cases Create_dir_all = 12
      && kind_count Remove_file = 7
      && kind_cases Remove_file = 3
      && kind_count Symlink_create = 5
      && kind_cases Symlink_create = 4
      && detail_count Symlink_create
           "std::os::unix::fs::symlink"
         = 5
      && kind_count Hard_link_create = 5
      && kind_cases Hard_link_create = 5 );
    ( "3 write-executable, 2 copy-executable, 1 file-open",
      kind_count Write_executable = 3
      && kind_cases Write_executable = 2
      && kind_count Copy_executable = 2
      && kind_cases Copy_executable = 2
      && kind_count File_open = 1
      && detail_count File_open "std::fs::File::open" = 1 );
    ( "18 read-bytes, 9 read-to-string, 2 read-link",
      kind_count Read_bytes = 18
      && kind_cases Read_bytes = 6
      && detail_count Read_bytes "fs" = 12
      && detail_count Read_bytes "std::fs" = 6
      && kind_count Read_to_string = 9
      && kind_cases Read_to_string = 9
      && kind_count Read_link = 2
      && kind_cases Read_link = 1 );
    ( "19 canonicalize in 6 helpers, 18 method 1 std::fs",
      kind_count Canonicalize_path = 19
      && kind_cases Canonicalize_path = 6
      && detail_count Canonicalize_path "method" = 18
      && detail_count Canonicalize_path "std::fs" = 1 );
    ( "25 exists probes in 8 helpers, 18 negated, 7 \
       asserted",
      kind_count Exists_probe = 25
      && kind_cases Exists_probe = 8
      && detail_count Exists_probe "exists" = 23
      && detail_count Exists_probe "try_exists" = 2
      && negated_count Exists_probe = 18
      && List.length
           (List.filter
              (fun c ->
                List.exists
                  (fun (k, neg, _) ->
                    k = Exists_probe && neg)
                  c.hf_entries)
              live_helper_fs_cases)
         = 8 );
    ( "2 is-file (1 negated), 1 is-dir asserted, \
       negation only on probes",
      kind_count Is_file_probe = 2
      && negated_count Is_file_probe = 1
      && kind_count Is_dir_probe = 1
      && negated_count Is_dir_probe = 0
      && List.for_all
           (fun (k, neg, _) ->
             (not neg)
             || k = Exists_probe || k = Is_file_probe
                || k = Is_dir_probe || k = Is_symlink_probe)
           all_entries );
    ( "zero census: rename, copy, remove-dir, \
       set-permissions, read-dir, metadata, \
       file-create, is-symlink",
      kind_count Rename_path = 0
      && kind_count Copy_file = 0
      && kind_count Remove_dir = 0
      && kind_count Remove_dir_all = 0
      && kind_count Set_permissions = 0
      && kind_count Read_dir = 0
      && kind_count Metadata_probe = 0
      && kind_count File_create = 0
      && kind_count Is_symlink_probe = 0 );
    ( "15 tempdir+write, 23 write+join, 9 \
       create-dir-all+write helpers",
      cases_with [ Tempdir_new; Write_file ] = 15
      && cases_with [ Write_file; Join_segment ] = 23
      && cases_with [ Create_dir_all; Write_file ] = 9 );
    ( "4 symlink+hard-link, 4 write+must-not-exist \
       helpers",
      cases_with [ Symlink_create; Hard_link_create ] = 4
      && List.length
           (List.filter
              (fun c ->
                List.exists
                  (fun (k, _, _) -> k = Write_file)
                  c.hf_entries
                && List.exists
                     (fun (k, neg, _) ->
                       k = Exists_probe && neg)
                     c.hf_entries)
              live_helper_fs_cases)
         = 4 );
    ( "fs prefix details from the closed spelling set",
      List.for_all
        (fun (k, _, d) ->
          match k with
          | Write_file | Create_dir | Create_dir_all
          | Remove_file | Hard_link_create
          | Read_to_string | Read_bytes | Read_link ->
              d = "std::fs" || d = "fs"
          | Write_executable | Copy_executable ->
              d = "codex_utils_cargo_bin"
          | _ -> true)
        all_entries );
    ( "39 files define helpers, 24 carry entries",
      List.length
        (List.sort_uniq String.compare
           (List.map (fun c -> c.hf_file)
              live_helper_fs_cases))
      = 39
      && List.length
           (List.sort_uniq String.compare
              (List.filter_map
                 (fun c ->
                   if c.hf_entries <> [] then
                     Some c.hf_file
                   else None)
                 live_helper_fs_cases))
         = 24 );
    ( "three scenario builders hold 198 entries",
      List.fold_left
        (fun acc c ->
          acc
          + if
              c.hf_name = "worktree_start_and_fork"
              || c.hf_name = "packaged_daemon_launch"
              || c.hf_name = "daemon_startup"
            then List.length c.hf_entries
            else 0)
        0 live_helper_fs_cases
      = 198 );
  ]
