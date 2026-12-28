(* Cli completeness deepening round 21: unit-test
   fixture / helper definition surface
   (2026-12-25; upstream 52baeae).

   Remaining untranscribed cli surface was 0; rounds
   17-19 pinned the 447 unit cases (cli/src 357 +
   exec/src 76 + arg0/src 14, 49 files) by
   environment/configuration, network and
   async/time surface, and round 20 transcribed the
   live-test fixture/helper definitions -- but the
   unit analogue was missing: every unit round
   extracted case bodies only, so the helper and
   fixture definitions the cases drive, and the
   module wiring that mounts the test files, were
   never transcribed.  This module transcribes that
   definition surface 1:1 (string/comment/raw-string
   aware; the extracted case set equals the
   assertion registry exactly, 447 cases, no
   duplicates): 108 non-case items in 41 files,
   reconciling exactly with the fn census -- 501
   fn definitions in test scope = 447 cases + 54
   helpers.  Scope is the test scope of the 49
   registry files (the whole file for the 28
   *_tests.rs files, the #[cfg(test)] mod tests
   body for the 21 inline files; the container mod
   itself is not an item) plus the 28 #[path]
   wiring declarations that mount the 28 test
   files, wherever they are declared (24 parent
   files, 20 of them wiring-only files outside the
   registry).  Production items in the same files
   are other rounds' surface and are excluded.

   - Kinds: Helper_fn 54 (async 6: build_debug_
     sandbox_config, test_config, Fixture::new,
     insert_thread_row, isolated_test_home,
     config_with_application_network; free 41,
     &self 8, &mut self 4, &'a self 1; params
     0 x17, 1 x19, 2 x8, 3 x6, 4 x3, 6 x1; top
     returns () 13, HumanOutputOptions 4,
     String 3 -- argument-finalize and sample-
     builder shapes dominate, unlike the live
     command-builder/fixture-constructor shapes),
     Module_decl 28 (every one a #[path] wiring
     decl mounting a *_tests.rs file: 20 named
     tests, 8 named for their file --
     auth_tests, desktop_tests, status_tests,
     storage_tests, exec_args_tests,
     exec_server_args_tests, daemon_update_tests,
     janitor_tests; no file or inline mod anywhere
     in test scope), Fixture_const 12 (&str 11,
     u32 1; CHILD x4 and PROMPT x4, every one
     fn-parented inside a case or helper, the
     re-exec gate and prompt literals;
     CLOUD_MANAGED_PERMISSION_PROFILE_REQUIREMENTS
     defined twice at top level, debug_sandbox.rs
     and its cloud_config_tests.rs; values never
     copied, only the type), Impl_block 6
     (RecordingProgress + DoctorProgress for
     RecordingProgress, Fixture, Write for
     FailingWriter, MakeWriter for TestLogWriter,
     Write for TestLogSink -- 4 of 6 are trait
     impls, no Drop), Fixture_struct 6 (all
     named-field: PackagePathTestFixture,
     RecordingProgress, Fixture, FailingWriter,
     TestLogWriter, TestLogSink; no tuple or unit
     struct), Fixture_enum 1 (Failure: Write,
     Flush), Type_alias 1 (Writer = TestLogSink,
     inside the MakeWriter impl).  Zero census:
     trait, union, static and macro_rules
     definitions, pub items of any kind.
   - Areas: cli 82, exec 22, arg0 4.  Cfg-gated
     29: the 28 wiring decls (27 cfg(test), 1
     cfg(all(test, unix)) mounting daemon_update_
     tests from cli/src/main.rs outside its mod
     tests) plus write_macos_bundle under
     cfg(target_os = "macos"), the sole gated
     definition inside test scope.
   - Parenting: top-level 85, inside an impl 15
     (14 methods + the Writer alias), inside a fn
     8 (every one a Fixture_const: CHILD x4,
     PROMPT x4 -- no struct/enum/impl is defined
     inside a case or helper, unlike live).
     Longest item is sample_report at 111 lines,
     then the Fixture impl at 96; the 108 items
     span 1,074 lines in total.  21 of the 49
     registry files define an item (login.rs only
     its 2 wiring decls); the other 28 define
     nothing outside their cases.
   - Same-file identifier uses within test scope
     (definition excluded; fn-parented consts
     counted inside their enclosing fn, impl
     methods as Type::name / .name( calls, impl
     and mod rows 0 by construction): 333 total.
     Heaviest: assert_detail 30, app_server_from_
     args 22, finalize_resume_from_args 15,
     write_rollout 14, insert_thread_row and
     terminal_inputs and Fixture 12 each,
     Fixture::new 11.  10 named items have zero
     uses, each explained: the 4 DoctorProgress
     methods, write and flush x2 and make_writer
     are trait-invoked, CURRENT_SESSION is
     referenced only inside a format string.

   Detail encoding: Helper_fn is "async|sync
   <self-kind> params:<n> -> <return type>"
   (self excluded from params); Fixture_struct
   "fields:<names>"; Fixture_enum
   "variants:<names>"; Impl_block the impl header;
   Fixture_const "type:<type>"; Module_decl
   "path:<target>"; Type_alias "target:<type>".
   Flags: a = async (p = pub never occurs).
   Spans are definition line to closing line at
   52baeae.  Goldens pin every aggregate, the
   501 = 447 + 54 reconciliation against the
   registry, the file-set relation (41 item files
   = 21 registry + 20 wiring-only, 28 registry
   files defining nothing), parenting, cfg and
   detail shapes.  Nothing here runs a fixture;
   correctness replay of the 447 stays with the
   differential loop.

   Reuse: ococ has no codex unit-test surface;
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

type fixture_area = Cli_area | Exec_area | Arg0_area

type unit_fixture_item = {
  uf_file : string;
  uf_kind : fixture_kind;
  uf_name : string;
  uf_parent : string;
      (* "" = top-level, else "impl:<header>" or
         "fn:<enclosing helper/case>" *)
  uf_line : int;
  uf_end_line : int;
  uf_cfg : string; (* cfg gate, "" = ungated *)
  uf_flags : string; (* a = async, p = pub *)
  uf_detail : string;
  uf_uses : int;
      (* same-file uses within test scope,
         definition excluded; 0 for impl/mod *)
}

let uf file kind name parent line end_line cfg flags detail uses =
  {
    uf_file = file;
    uf_kind = kind;
    uf_name = name;
    uf_parent = parent;
    uf_line = line;
    uf_end_line = end_line;
    uf_cfg = cfg;
    uf_flags = flags;
    uf_detail = detail;
    uf_uses = uses;
  }

(* Parent files outside the 49-file registry whose
   only transcribed item is a #[path] wiring decl
   mounting a *_tests.rs registry file. *)
let wiring_only_files =
  [
    "cli/src/config_override_args.rs";
    "cli/src/daemon_install.rs";
    "cli/src/debug_sandbox/cloud_config.rs";
    "cli/src/doctor/desktop/macos_security.rs";
    "cli/src/doctor/desktop/windows_security.rs";
    "cli/src/doctor/disk.rs";
    "cli/src/doctor/filesystem_paths.rs";
    "cli/src/doctor/network.rs";
    "cli/src/doctor/sandbox.rs";
    "cli/src/doctor/security.rs";
    "cli/src/doctor/windows_dev_drive.rs";
    "cli/src/mcp_cmd.rs";
    "cli/src/mcp_login.rs";
    "cli/src/plugin_cmd.rs";
    "exec/src/cli.rs";
    "exec/src/event_processor_with_human_output.rs";
    "exec/src/event_processor_with_jsonl_output.rs";
    "exec/src/lib.rs";
    "exec/src/main.rs";
    "exec/src/remote.rs";
  ]

let area_of_file file =
  if String.length file >= 5 && String.sub file 0 5 = "exec/" then
    Exec_area
  else if String.length file >= 5 && String.sub file 0 5 = "arg0/"
  then Arg0_area
  else Cli_area

let unit_fixture_items =
  [
    (* arg0/src/lib.rs *)
    uf "arg0/src/lib.rs" Module_decl "janitor_tests"
      "" 593 593 "cfg(test)" ""
      "path:janitor_tests.rs" 0;
    uf "arg0/src/lib.rs" Fixture_struct "PackagePathTestFixture"
      "" 617 623 "" ""
      "fields:_temp_dir,arg0_dir,existing_dir,install_context,path_dir" 2;
    uf "arg0/src/lib.rs" Helper_fn "create_lock"
      "" 625 633 "" ""
      "sync free params:1 -> std::io::Result<File>" 5;
    uf "arg0/src/lib.rs" Helper_fn "package_path_test_fixture"
      "" 635 665 "" ""
      "sync free params:0 -> anyhow::Result<PackagePathTestFixture>" 2;

    (* cli/src/config_override_args.rs *)
    uf "cli/src/config_override_args.rs" Module_decl "tests"
      "" 113 113 "cfg(test)" ""
      "path:config_override_args_tests.rs" 0;

    (* cli/src/daemon_install.rs *)
    uf "cli/src/daemon_install.rs" Module_decl "tests"
      "" 42 42 "cfg(test)" ""
      "path:daemon_install_tests.rs" 0;

    (* cli/src/daemon_update_tests.rs *)
    uf "cli/src/daemon_update_tests.rs" Fixture_const "CHILD"
      "fn:package_update_runs_outside_the_project" 14 14 "" ""
      "type:&str" 2;

    (* cli/src/debug_sandbox.rs *)
    uf "cli/src/debug_sandbox.rs" Fixture_const "CLOUD_MANAGED_PERMISSION_PROFILE_REQUIREMENTS"
      "" 898 909 "" ""
      "type:&str" 3;
    uf "cli/src/debug_sandbox.rs" Helper_fn "build_debug_sandbox_config"
      "" 911 928 "" "a"
      "async free params:6 -> std::io::Result<Config>" 7;
    uf "cli/src/debug_sandbox.rs" Helper_fn "escape_toml_path"
      "" 930 932 "" ""
      "sync free params:1 -> String" 2;
    uf "cli/src/debug_sandbox.rs" Helper_fn "write_permissions_profile_config"
      "" 934 944 "" ""
      "sync free params:4 -> std::io::Result<()>" 2;
    uf "cli/src/debug_sandbox.rs" Helper_fn "write_permissions_profile_config_to_path"
      "" 946 966 "" ""
      "sync free params:4 -> std::io::Result<()>" 2;

    (* cli/src/debug_sandbox/cloud_config.rs *)
    uf "cli/src/debug_sandbox/cloud_config.rs" Module_decl "tests"
      "" 57 57 "cfg(test)" ""
      "path:cloud_config_tests.rs" 0;

    (* cli/src/debug_sandbox/cloud_config_tests.rs *)
    uf "cli/src/debug_sandbox/cloud_config_tests.rs" Fixture_const "CLOUD_MANAGED_PERMISSION_PROFILE_REQUIREMENTS"
      "" 26 37 "" ""
      "type:&str" 2;

    (* cli/src/desktop_app/mac.rs *)
    uf "cli/src/desktop_app/mac.rs" Helper_fn "write_app_bundle"
      "" 363 373 "" ""
      "sync free params:2 -> ()" 5;

    (* cli/src/doctor.rs *)
    uf "cli/src/doctor.rs" Module_decl "auth_tests"
      "" 97 97 "cfg(test)" ""
      "path:doctor/auth_tests.rs" 0;
    uf "cli/src/doctor.rs" Module_decl "desktop_tests"
      "" 100 100 "cfg(test)" ""
      "path:doctor/desktop_tests.rs" 0;
    uf "cli/src/doctor.rs" Fixture_struct "RecordingProgress"
      "" 3223 3225 "" ""
      "fields:events" 4;
    uf "cli/src/doctor.rs" Impl_block "RecordingProgress"
      "" 3227 3231 "" ""
      "RecordingProgress" 0;
    uf "cli/src/doctor.rs" Helper_fn "events"
      "impl:RecordingProgress" 3228 3230 "" ""
      "sync &self params:0 -> Vec<String>" 2;
    uf "cli/src/doctor.rs" Impl_block "DoctorProgress for RecordingProgress"
      "" 3233 3261 "" ""
      "DoctorProgress for RecordingProgress" 0;
    uf "cli/src/doctor.rs" Helper_fn "begin"
      "impl:DoctorProgress for RecordingProgress" 3234 3239 "" ""
      "sync &self params:1 -> ()" 0;
    uf "cli/src/doctor.rs" Helper_fn "heartbeat"
      "impl:DoctorProgress for RecordingProgress" 3241 3246 "" ""
      "sync &self params:2 -> ()" 0;
    uf "cli/src/doctor.rs" Helper_fn "finish"
      "impl:DoctorProgress for RecordingProgress" 3248 3253 "" ""
      "sync &self params:2 -> ()" 0;
    uf "cli/src/doctor.rs" Helper_fn "settle"
      "impl:DoctorProgress for RecordingProgress" 3255 3260 "" ""
      "sync &self params:0 -> ()" 0;
    uf "cli/src/doctor.rs" Helper_fn "respond_once"
      "" 3263 3268 "" ""
      "sync free params:2 -> ()" 4;
    uf "cli/src/doctor.rs" Helper_fn "terminal_inputs"
      "" 4467 4488 "" ""
      "sync free params:0 -> TerminalCheckInputs" 12;
    uf "cli/src/doctor.rs" Helper_fn "set_terminal_env"
      "" 4490 4497 "" ""
      "sync free params:3 -> ()" 9;

    (* cli/src/doctor/background.rs *)
    uf "cli/src/doctor/background.rs" Helper_fn "test_config"
      "" 242 248 "" "a"
      "async free params:1 -> Config" 3;
    uf "cli/src/doctor/background.rs" Helper_fn "create_socket_placeholder"
      "" 250 256 "" ""
      "sync free params:1 -> ()" 1;

    (* cli/src/doctor/desktop/macos_security.rs *)
    uf "cli/src/doctor/desktop/macos_security.rs" Module_decl "tests"
      "" 236 236 "cfg(test)" ""
      "path:macos_security_tests.rs" 0;

    (* cli/src/doctor/desktop/windows_security.rs *)
    uf "cli/src/doctor/desktop/windows_security.rs" Module_decl "tests"
      "" 232 232 "cfg(test)" ""
      "path:windows_security_tests.rs" 0;

    (* cli/src/doctor/desktop/windows_security_tests.rs *)
    uf "cli/src/doctor/desktop/windows_security_tests.rs" Helper_fn "fixture"
      "" 77 85 "" ""
      "sync free params:3 -> String" 5;

    (* cli/src/doctor/desktop_tests.rs *)
    uf "cli/src/doctor/desktop_tests.rs" Fixture_const "CURRENT_SESSION"
      "" 9 9 "" ""
      "type:&str" 0;
    uf "cli/src/doctor/desktop_tests.rs" Fixture_const "CURRENT_PROCESS"
      "" 10 10 "" ""
      "type:u32" 1;
    uf "cli/src/doctor/desktop_tests.rs" Helper_fn "write_log"
      "" 89 97 "" ""
      "sync free params:2 -> ()" 4;

    (* cli/src/doctor/disk.rs *)
    uf "cli/src/doctor/disk.rs" Module_decl "tests"
      "" 178 178 "cfg(test)" ""
      "path:disk_tests.rs" 0;

    (* cli/src/doctor/filesystem_paths.rs *)
    uf "cli/src/doctor/filesystem_paths.rs" Module_decl "tests"
      "" 375 375 "cfg(test)" ""
      "path:filesystem_paths_tests.rs" 0;

    (* cli/src/doctor/network.rs *)
    uf "cli/src/doctor/network.rs" Module_decl "tests"
      "" 224 224 "cfg(test)" ""
      "path:network_tests.rs" 0;

    (* cli/src/doctor/output.rs *)
    uf "cli/src/doctor/output.rs" Helper_fn "detailed_no_color_unicode_options"
      "" 1204 1211 "" ""
      "sync free params:0 -> HumanOutputOptions" 7;
    uf "cli/src/doctor/output.rs" Helper_fn "summary_no_color_unicode_options"
      "" 1213 1220 "" ""
      "sync free params:0 -> HumanOutputOptions" 3;
    uf "cli/src/doctor/output.rs" Helper_fn "detailed_all_no_color_unicode_options"
      "" 1222 1229 "" ""
      "sync free params:0 -> HumanOutputOptions" 2;
    uf "cli/src/doctor/output.rs" Helper_fn "detailed_color_unicode_options"
      "" 1231 1238 "" ""
      "sync free params:0 -> HumanOutputOptions" 3;
    uf "cli/src/doctor/output.rs" Helper_fn "sample_report"
      "" 1240 1350 "" ""
      "sync free params:0 -> DoctorReport" 8;

    (* cli/src/doctor/sandbox.rs *)
    uf "cli/src/doctor/sandbox.rs" Module_decl "tests"
      "" 361 361 "cfg(test)" ""
      "path:sandbox_tests.rs" 0;

    (* cli/src/doctor/security.rs *)
    uf "cli/src/doctor/security.rs" Module_decl "tests"
      "" 254 254 "cfg(test)" ""
      "path:security_tests.rs" 0;

    (* cli/src/doctor/thread_inventory.rs *)
    uf "cli/src/doctor/thread_inventory.rs" Fixture_struct "Fixture"
      "" 1284 1287 "" ""
      "fields:codex_home,sqlite_home" 12;
    uf "cli/src/doctor/thread_inventory.rs" Helper_fn "compress_rollout"
      "" 1289 1301 "" ""
      "sync free params:1 -> ()" 5;
    uf "cli/src/doctor/thread_inventory.rs" Impl_block "Fixture"
      "" 1303 1398 "" ""
      "Fixture" 0;
    uf "cli/src/doctor/thread_inventory.rs" Helper_fn "new"
      "impl:Fixture" 1304 1317 "" "a"
      "async free params:0 -> Self" 11;
    uf "cli/src/doctor/thread_inventory.rs" Helper_fn "sqlite"
      "impl:Fixture" 1319 1321 "" ""
      "sync &self params:0 -> codex_state::SqliteConfig" 10;
    uf "cli/src/doctor/thread_inventory.rs" Helper_fn "write_rollout"
      "impl:Fixture" 1323 1355 "" ""
      "sync &self params:3 -> PathBuf" 14;
    uf "cli/src/doctor/thread_inventory.rs" Helper_fn "insert_thread_row"
      "impl:Fixture" 1357 1397 "" "a"
      "async &self params:3 -> ()" 12;
    uf "cli/src/doctor/thread_inventory.rs" Helper_fn "assert_detail"
      "" 1400 1408 "" ""
      "sync free params:3 -> ()" 30;

    (* cli/src/doctor/updates.rs *)
    uf "cli/src/doctor/updates.rs" Helper_fn "write_macos_bundle"
      "" 665 678 "cfg(target_os = \"macos\")" ""
      "sync free params:3 -> ()" 2;

    (* cli/src/doctor/windows_dev_drive.rs *)
    uf "cli/src/doctor/windows_dev_drive.rs" Module_decl "tests"
      "" 160 160 "cfg(test)" ""
      "path:windows_dev_drive_tests.rs" 0;

    (* cli/src/login.rs *)
    uf "cli/src/login.rs" Module_decl "status_tests"
      "" 800 800 "cfg(test)" ""
      "path:login_status_tests.rs" 0;
    uf "cli/src/login.rs" Module_decl "storage_tests"
      "" 804 804 "cfg(test)" ""
      "path:login_storage_tests.rs" 0;

    (* cli/src/main.rs *)
    uf "cli/src/main.rs" Module_decl "exec_args_tests"
      "" 61 61 "cfg(test)" ""
      "path:exec_args_tests.rs" 0;
    uf "cli/src/main.rs" Module_decl "exec_server_args_tests"
      "" 64 64 "cfg(test)" ""
      "path:exec_server_args_tests.rs" 0;
    uf "cli/src/main.rs" Helper_fn "finalize_resume_from_args"
      "" 3026 3057 "" ""
      "sync free params:1 -> TuiCli" 15;
    uf "cli/src/main.rs" Helper_fn "finalize_fork_from_args"
      "" 3059 3081 "" ""
      "sync free params:1 -> TuiCli" 9;
    uf "cli/src/main.rs" Helper_fn "finalize_exec_from_args"
      "" 3083 3097 "" ""
      "sync free params:1 -> ExecCli" 3;
    uf "cli/src/main.rs" Helper_fn "finalize_archive_from_args"
      "" 3099 3123 "" ""
      "sync free params:1 -> (String, TuiCli, InteractiveRemoteOptions)" 1;
    uf "cli/src/main.rs" Helper_fn "profile_v2_for_args"
      "" 3125 3135 "" ""
      "sync free params:1 -> anyhow::Result<Option<String>>" 5;
    uf "cli/src/main.rs" Helper_fn "app_server_from_args"
      "" 3505 3511 "" ""
      "sync free params:1 -> AppServerCommand" 22;
    uf "cli/src/main.rs" Helper_fn "default_app_server_socket_path"
      "" 3513 3517 "" ""
      "sync free params:0 -> AbsolutePathBuf" 1;
    uf "cli/src/main.rs" Helper_fn "help_from_args"
      "" 3570 3574 "" ""
      "sync free params:1 -> String" 6;
    uf "cli/src/main.rs" Helper_fn "sample_exit_info"
      "" 3894 3912 "" ""
      "sync free params:2 -> AppExitInfo" 7;
    uf "cli/src/main.rs" Helper_fn "strict_config_feature_toggle_error"
      "" 5067 5076 "" ""
      "sync free params:1 -> anyhow::Error" 3;
    uf "cli/src/main.rs" Module_decl "daemon_update_tests"
      "" 5081 5081 "cfg(all(test, unix))" ""
      "path:daemon_update_tests.rs" 0;

    (* cli/src/mcp_cmd.rs *)
    uf "cli/src/mcp_cmd.rs" Module_decl "tests"
      "" 56 56 "cfg(test)" ""
      "path:mcp_cmd_tests.rs" 0;

    (* cli/src/mcp_cmd_tests.rs *)
    uf "cli/src/mcp_cmd_tests.rs" Helper_fn "isolated_test_home"
      "" 71 104 "" "a"
      "async free params:1 -> anyhow::Result<Option<PathBuf>>" 7;
    uf "cli/src/mcp_cmd_tests.rs" Fixture_const "CHILD"
      "fn:isolated_test_home" 72 72 "" ""
      "type:&str" 2;
    uf "cli/src/mcp_cmd_tests.rs" Helper_fn "config_with_application_network"
      "" 146 173 "" "a"
      "async free params:4 -> anyhow::Result<codex_core::config::Config>" 6;
    uf "cli/src/mcp_cmd_tests.rs" Helper_fn "http_add_args"
      "" 175 182 "" ""
      "sync free params:1 -> super::AddArgs" 2;

    (* cli/src/mcp_login.rs *)
    uf "cli/src/mcp_login.rs" Module_decl "tests"
      "" 266 266 "cfg(test)" ""
      "path:mcp_login_tests.rs" 0;

    (* cli/src/plugin_cmd.rs *)
    uf "cli/src/plugin_cmd.rs" Module_decl "tests"
      "" 1195 1195 "cfg(test)" ""
      "path:plugin_cmd_tests.rs" 0;

    (* cli/src/plugin_cmd_tests.rs *)
    uf "cli/src/plugin_cmd_tests.rs" Fixture_enum "Failure"
      "" 10 13 "" ""
      "variants:Write,Flush" 9;
    uf "cli/src/plugin_cmd_tests.rs" Fixture_struct "FailingWriter"
      "" 15 18 "" ""
      "fields:failure,kind" 3;
    uf "cli/src/plugin_cmd_tests.rs" Impl_block "Write for FailingWriter"
      "" 20 34 "" ""
      "Write for FailingWriter" 0;
    uf "cli/src/plugin_cmd_tests.rs" Helper_fn "write"
      "impl:Write for FailingWriter" 21 26 "" ""
      "sync &mut self params:1 -> io::Result<usize>" 0;
    uf "cli/src/plugin_cmd_tests.rs" Helper_fn "flush"
      "impl:Write for FailingWriter" 28 33 "" ""
      "sync &mut self params:0 -> io::Result<()>" 0;

    (* cli/src/remote_control_cmd.rs *)
    uf "cli/src/remote_control_cmd.rs" Helper_fn "remote_control_status"
      "" 590 599 "" ""
      "sync free params:2 -> AppServerRemoteControlReadyStatus" 6;
    uf "cli/src/remote_control_cmd.rs" Helper_fn "daemon_ready_output"
      "" 601 622 "" ""
      "sync free params:2 -> AppServerRemoteControlReadyOutput" 3;
    uf "cli/src/remote_control_cmd.rs" Helper_fn "pairing_response"
      "" 624 631 "" ""
      "sync free params:1 -> RemoteControlPairingStartResponse" 3;

    (* exec/src/cli.rs *)
    uf "exec/src/cli.rs" Module_decl "tests"
      "" 426 426 "cfg(test)" ""
      "path:cli_tests.rs" 0;

    (* exec/src/cli_tests.rs *)
    uf "exec/src/cli_tests.rs" Fixture_const "PROMPT"
      "fn:resume_parses_prompt_after_global_flags" 39 39 "" ""
      "type:&str" 2;
    uf "exec/src/cli_tests.rs" Fixture_const "PROMPT"
      "fn:resume_accepts_output_flags_after_subcommand" 79 79 "" ""
      "type:&str" 2;
    uf "exec/src/cli_tests.rs" Fixture_const "PROMPT"
      "fn:fork_parses_prompt_after_global_flags" 105 105 "" ""
      "type:&str" 2;

    (* exec/src/event_processor_with_human_output.rs *)
    uf "exec/src/event_processor_with_human_output.rs" Module_decl "tests"
      "" 648 648 "cfg(test)" ""
      "path:event_processor_with_human_output_tests.rs" 0;

    (* exec/src/event_processor_with_human_output_tests.rs *)
    uf "exec/src/event_processor_with_human_output_tests.rs" Fixture_const "CHILD"
      "fn:mcp_progress_prints_changed_messages_for_active_calls" 37 37 "" ""
      "type:&str" 2;
    uf "exec/src/event_processor_with_human_output_tests.rs" Fixture_const "CHILD"
      "fn:turn_diff_notifications_render_only_changes" 105 105 "" ""
      "type:&str" 2;

    (* exec/src/event_processor_with_jsonl_output.rs *)
    uf "exec/src/event_processor_with_jsonl_output.rs" Module_decl "tests"
      "" 905 905 "cfg(test)" ""
      "path:event_processor_with_jsonl_output_tests.rs" 0;

    (* exec/src/lib.rs *)
    uf "exec/src/lib.rs" Module_decl "tests"
      "" 3082 3082 "cfg(test)" ""
      "path:lib_tests.rs" 0;

    (* exec/src/lib_tests.rs *)
    uf "exec/src/lib_tests.rs" Helper_fn "test_tracing_subscriber"
      "" 23 27 "" ""
      "sync free params:0 -> impl tracing::Subscriber + Send + Sync" 1;
    uf "exec/src/lib_tests.rs" Fixture_struct "TestLogWriter"
      "" 30 32 "" ""
      "fields:buffer" 2;
    uf "exec/src/lib_tests.rs" Fixture_struct "TestLogSink"
      "" 34 36 "" ""
      "fields:buffer" 3;
    uf "exec/src/lib_tests.rs" Impl_block "<'a> tracing_subscriber::fmt::MakeWriter<'a> for TestLogWriter"
      "" 38 46 "" ""
      "<'a> tracing_subscriber::fmt::MakeWriter<'a> for TestLogWriter" 0;
    uf "exec/src/lib_tests.rs" Type_alias "Writer"
      "impl:<'a> tracing_subscriber::fmt::MakeWriter<'a> for TestLogWriter" 39 39 "" ""
      "target:TestLogSink" 1;
    uf "exec/src/lib_tests.rs" Helper_fn "make_writer"
      "impl:<'a> tracing_subscriber::fmt::MakeWriter<'a> for TestLogWriter" 41 45 "" ""
      "sync &'a self params:0 -> Self::Writer" 0;
    uf "exec/src/lib_tests.rs" Impl_block "Write for TestLogSink"
      "" 48 57 "" ""
      "Write for TestLogSink" 0;
    uf "exec/src/lib_tests.rs" Helper_fn "write"
      "impl:Write for TestLogSink" 49 52 "" ""
      "sync &mut self params:1 -> io::Result<usize>" 0;
    uf "exec/src/lib_tests.rs" Helper_fn "flush"
      "impl:Write for TestLogSink" 54 56 "" ""
      "sync &mut self params:0 -> io::Result<()>" 0;
    uf "exec/src/lib_tests.rs" Helper_fn "sample_thread_start_response"
      "" 954 1012 "" ""
      "sync free params:0 -> ThreadStartResponse" 3;

    (* exec/src/main.rs *)
    uf "exec/src/main.rs" Module_decl "tests"
      "" 61 61 "cfg(test)" ""
      "path:main_tests.rs" 0;

    (* exec/src/main_tests.rs *)
    uf "exec/src/main_tests.rs" Fixture_const "PROMPT"
      "fn:top_cli_parses_resume_prompt_after_config_flag" 6 6 "" ""
      "type:&str" 2;

    (* exec/src/remote.rs *)
    uf "exec/src/remote.rs" Module_decl "tests"
      "" 359 359 "cfg(test)" ""
      "path:remote_tests.rs" 0;
  ]

let kind_count k =
  List.length
    (List.filter (fun i -> i.uf_kind = k) unit_fixture_items)

let area_count a =
  List.length
    (List.filter
       (fun i -> area_of_file i.uf_file = a)
       unit_fixture_items)

let has_flag ch i =
  String.fold_left (fun acc c -> acc || c = ch) false i.uf_flags

let count_where p =
  List.length (List.filter p unit_fixture_items)

let starts_with prefix s =
  String.length s >= String.length prefix
  && String.sub s 0 (String.length prefix) = prefix

let contains_sub s sub =
  let n = String.length s and m = String.length sub in
  let rec go i =
    i + m <= n && (String.sub s i m = sub || go (i + 1))
  in
  m = 0 || go 0

let distinct_item_files =
  List.sort_uniq String.compare
    (List.map (fun i -> i.uf_file) unit_fixture_items)

let registry_files =
  List.map
    (fun f -> f.Codex_cli_src_unit_tests.utf_path)
    Codex_cli_src_unit_tests.unit_test_files

let unit_fixture_goldens_check () =
  [
    ("108 fixture/helper items", List.length unit_fixture_items = 108);
    ("54 helper fns", kind_count Helper_fn = 54);
    ( "501 fn definitions = 447 cases + 54 helpers",
      Codex_cli_src_unit_tests.unit_test_case_count
      + kind_count Helper_fn
      = 501 );
    ("12 fixture consts", kind_count Fixture_const = 12);
    ("28 module decls", kind_count Module_decl = 28);
    ("6 impl blocks", kind_count Impl_block = 6);
    ("6 fixture structs", kind_count Fixture_struct = 6);
    ("1 fixture enum", kind_count Fixture_enum = 1);
    ("1 type alias", kind_count Type_alias = 1);
    ("82 cli items", area_count Cli_area = 82);
    ("22 exec items", area_count Exec_area = 22);
    ("4 arg0 items", area_count Arg0_area = 4);
    ("6 async helpers", count_where (has_flag 'a') = 6);
    ("no pub items", count_where (has_flag 'p') = 0);
    ( "29 cfg-gated items",
      count_where (fun i -> i.uf_cfg <> "") = 29 );
    ( "85 top-level items",
      count_where (fun i -> i.uf_parent = "") = 85 );
    ( "15 impl-parented items",
      count_where (fun i -> starts_with "impl:" i.uf_parent) = 15 );
    ( "8 fn-parented items",
      count_where (fun i -> starts_with "fn:" i.uf_parent) = 8 );
    ( "every fn-parented item is a const",
      List.for_all
        (fun i ->
          (not (starts_with "fn:" i.uf_parent))
          || i.uf_kind = Fixture_const)
        unit_fixture_items );
    ("41 files define items", List.length distinct_item_files = 41);
    ( "item files are registry plus wiring-only",
      List.for_all
        (fun f ->
          List.mem f registry_files || List.mem f wiring_only_files)
        distinct_item_files );
    ( "21 registry files define items",
      List.length
        (List.filter
           (fun f -> List.mem f registry_files)
           distinct_item_files)
      = 21 );
    ( "28 registry files define nothing",
      List.length registry_files - 21 = 28 );
    ( "all 20 wiring-only files define items",
      List.for_all
        (fun f -> List.mem f distinct_item_files)
        wiring_only_files );
    ( "333 same-file uses",
      List.fold_left (fun acc i -> acc + i.uf_uses) 0
        unit_fixture_items
      = 333 );
    ( "44 zero-use rows",
      count_where (fun i -> i.uf_uses = 0) = 44 );
    ( "10 named zero-use items",
      count_where
        (fun i ->
          i.uf_uses = 0 && i.uf_kind <> Impl_block
          && i.uf_kind <> Module_decl)
      = 10 );
    ( "1074 spanned lines",
      List.fold_left
        (fun acc i -> acc + i.uf_end_line - i.uf_line + 1)
        0 unit_fixture_items
      = 1074 );
    ( "spans well formed",
      List.for_all
        (fun i -> i.uf_line <= i.uf_end_line)
        unit_fixture_items );
    ( "definition lines unique per file",
      let keys =
        List.map
          (fun i -> i.uf_file ^ "\x00" ^ string_of_int i.uf_line)
          unit_fixture_items
      in
      List.length (List.sort_uniq String.compare keys)
      = List.length keys );
    ( "every helper detail carries params and return",
      List.for_all
        (fun i ->
          i.uf_kind <> Helper_fn
          || (starts_with "sync " i.uf_detail
             || starts_with "async " i.uf_detail))
        unit_fixture_items );
    ( "async flag matches detail",
      List.for_all
        (fun i ->
          i.uf_kind <> Helper_fn
          || has_flag 'a' i = starts_with "async " i.uf_detail)
        unit_fixture_items );
    ( "17 helpers take no params",
      count_where
        (fun i ->
          i.uf_kind = Helper_fn
          && contains_sub i.uf_detail " params:0 ->")
      = 17 );
    ( "19 helpers take one param",
      count_where
        (fun i ->
          i.uf_kind = Helper_fn
          && contains_sub i.uf_detail " params:1 ->")
      = 19 );
    ( "13 helpers return unit",
      count_where
        (fun i ->
          i.uf_kind = Helper_fn
          && contains_sub i.uf_detail " -> ()")
      = 13 );
    ( "const details are types only",
      List.for_all
        (fun i ->
          i.uf_kind <> Fixture_const
          || starts_with "type:" i.uf_detail)
        unit_fixture_items );
    ( "11 &str consts",
      count_where
        (fun i ->
          i.uf_kind = Fixture_const && i.uf_detail = "type:&str")
      = 11 );
    ( "CHILD defined 4 times, all fn-parented",
      count_where
        (fun i ->
          i.uf_name = "CHILD" && starts_with "fn:" i.uf_parent)
      = 4 );
    ( "PROMPT defined 4 times, all fn-parented",
      count_where
        (fun i ->
          i.uf_name = "PROMPT" && starts_with "fn:" i.uf_parent)
      = 4 );
    ( "cloud requirements const defined twice",
      count_where
        (fun i ->
          i.uf_name
          = "CLOUD_MANAGED_PERMISSION_PROFILE_REQUIREMENTS")
      = 2 );
    ( "all 28 module decls are path wiring",
      count_where
        (fun i ->
          i.uf_kind = Module_decl
          && starts_with "path:" i.uf_detail)
      = 28 );
    ( "20 wiring decls named tests",
      count_where
        (fun i -> i.uf_kind = Module_decl && i.uf_name = "tests")
      = 20 );
    ( "27 cfg(test) wiring decls",
      count_where (fun i -> i.uf_cfg = "cfg(test)") = 27 );
    ( "1 cfg(all(test, unix)) wiring decl",
      count_where (fun i -> i.uf_cfg = "cfg(all(test, unix))") = 1 );
    ( "sole gated definition is write_macos_bundle",
      count_where
        (fun i ->
          i.uf_cfg <> "" && i.uf_kind <> Module_decl
          && i.uf_name = "write_macos_bundle")
      = 1 );
    ( "all structs are named-field",
      List.for_all
        (fun i ->
          i.uf_kind <> Fixture_struct
          || starts_with "fields:" i.uf_detail)
        unit_fixture_items );
    ( "longest item is sample_report at 111 lines",
      List.fold_left
        (fun acc i -> max acc (i.uf_end_line - i.uf_line + 1))
        0 unit_fixture_items
      = 111 );
    ( "assert_detail used 30 times",
      count_where
        (fun i -> i.uf_name = "assert_detail" && i.uf_uses = 30)
      = 1 );
    ( "Fixture::new used 11 times",
      count_where (fun i -> i.uf_name = "new" && i.uf_uses = 11)
      = 1 );
  ]
