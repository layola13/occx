(* Cli completeness deepening round 43: live-test
   helper-body free/path call surface
   (2026-12-25; upstream 52baeae).

   Remaining untranscribed cli surface was 0; rounds
   20/22/24/26-42 transcribed the helper definitions,
   imports, attributes and helper-body async/time,
   filesystem, JSON, network, environment/
   configuration, process-launch, assertion/failure,
   text, collection/iterator, conversion/ownership,
   control-flow, macro-invocation, scalar-literal,
   binding, value-operator, projection and
   method-call surfaces, but no round extracted the
   non-method calls the 141 helper fns themselves
   spell -- the Command::new / TempDir::new
   constructors, std::fs writes and imported wiremock
   matchers every scenario is built from, each
   previously counted only as a receiver, argument
   or flag of its own round's taxonomy.  This module
   transcribes that surface 1:1 per helper, in body
   order, over all 67 live-test .rs files (string/
   comment/raw-string aware, nested fn bodies
   excluded from their parent and counted in their
   own row, closure bodies included, attribute spans
   excluded; the fn census reconciles exactly
   565 = 424 cases + 141 helpers, the (file, name,
   line) row set and order equal the round-20
   Helper_fn set and the round-42 rows exactly with
   async agreement): 842 entries in 133 helpers, the
   other 8 calling nothing free/path in-body.
   Async-led: 54 of 55 async helpers carry entries
   (564) against 79 of 86 sync (278).  Domains
   integration 623 entries in 87 helpers, exec
   138/32, support 48/9, doctor 33/5; 38 of the 39
   helper files carry entries (only
   app_server_daemon_windows, whose sole helper is
   a Drop impl, carries none); max 143 in
   worktree_start_and_fork, then daemon_startup 67
   and assert_pat_registry_reload 52.  The kind is
   the callee form, the subject is the final path
   segment, the detail is qual:<qualifier path> for
   a path call (a +turbofish suffix marks a turbofish
   call) or ctx:<preceding-token class> for a free
   call (Type_path_call when the qualifier's last
   segment is capitalized, Module_path_call when it
   is lowercase -- a syntactic split, so e.g.
   libc::pid_t::try_from files as module), the int
   is the brace depth of the callee
   inside the helper body (0 at body top level;
   struct and json! braces count, so it is syntactic
   nesting, not block nesting alone).  Only
   lowercase-final callees are entries: capitalized
   tuple constructors/variants are pattern-ambiguous
   and counted outside the taxonomy below.

   - Type_path_call 344 in 97 helpers, 30 subjects
     on 64 qualifiers: new 151 (TempDir 27,
     ResponseTemplate 22, Command 21,
     assert_cmd::Command 14, String 10, Path 8,
     Vec 7, tokio::process::Command 7),
     from_utf8_lossy 38 (all String::), from_secs
     27 (Duration), given 25 (Mock), default 11,
     piped 10 (Stdio), from_utf8 10, start 9
     (MockServer), last_os_error 7 (io::Error),
     from_millis 6 -- fixture/command construction
     is the whole surface.
   - Module_path_call 323 in 87, 67 subjects on 33
     qualifiers: write 63 (std::fs 39, fs 22,
     libc 2), cargo_bin 28, create_dir_all 18,
     read 18, timeout 17, from_slice 14, from_str
     12, create_dir 9, read_to_string 9,
     remove_file 7, path 7, sleep 6; qualifiers
     std::fs 75, fs 55, serde_json 35 (+3 turbofish
     = 38), codex_utils_cargo_bin 33, responses 23,
     tokio::time 22, libc 11, wiremock::matchers 11,
     std::env 9.
   - Free_call 173 in 61, 51 subjects: method 18,
     path 18, header 16 (the imported wiremock
     matchers), git 14, timeout 8, contains 8,
     record_user_marketplace 7,
     configured_local_marketplace 7,
     write_plugins_enabled_config 6,
     rejected_start 5; context ctx:arg 69,
     ctx:stmt 53, ctx:bind 40, ctx:ref 7,
     ctx:field 2, ctx:scrutinee 1, ctx:cond 1.
   - Self_path_call 2 in 2, both integration:
     Self::for_backend and Self::with_scopes.  No
     crate::/super:: path, no leading-:: path and
     no qualified <Type>:: call is spelled anywhere
     in helper bodies.  Path lengths: 2 segments
     463, 3 segments 177, 4 segments 23, 5 segments
     5, 6 segments 1, beside the 173 free calls.
   - Turbofish calls 3, all serde_json: from_slice
     2, from_str 1.  Subjects: 138 distinct, 54
     singletons, 18 subjects with >= 10 calls hold
     529 entries; new 151, write 63,
     from_utf8_lossy 38, cargo_bin 29, from_secs
     27, given/path/timeout 25 each, method 22
     lead.  105 distinct details, qual:std::fs 75
     the mode, then ctx:arg 69.  Depth 0 holds 558
     entries, depth >= 4 holds 43, max depth 9.
     Kinds per helper: 50 one, 52 two, 31 three,
     none four.  Doctor is module-led (17 module /
     12 type / 4 free), exec splits type/module
     60/60 with 18 free, support 22/18/8,
     integration 250/228/143 plus both Self calls.
   - Post-call shape, counted by the extractor (not
     stored per entry): 130 entries are directly
     method-chained on their result (type 101,
     module 27, free 2), 84 are .await-ed (free 36,
     module 34, type 12, Self 2 -- every Self call
     is awaited) and 298 are ?-tried (module 200,
     free 52, type 46).
   - Outside the taxonomy, counted here: macro
     calls 375 (paren 346, bracket 21, brace 8),
     capitalized constructors 244 (Ok 144, Some 74,
     Bool 5, Inherited 4, Err 3, Text 3, String 2,
     StopDaemon 2, 7 more variants; 35 directly
     after let/for, i.e. pattern position),
     keyword parens 28 (let 16, for 9, if 2, mut 1
     -- tuple patterns and parenthesized
     conditions), attribute spans 32 holding 47
     inner calls (cfg 32, not 9, all 6), and the
     sole paren call, an immediately-invoked async
     closure in worktree_start_and_fork.  The
     3,787 '(' tokens in helper bodies reconcile
     exactly as 842 entries + 2,121 plain method
     calls + 20 turbofish method calls + 346 macro
     parens + 244 constructors + 28 keyword parens
     + 186 grouping/tuple/unit/pattern parens.

   Recheck of rounds 26/39/40/42 against this
   extractor (registered, earlier rounds not
   rewritten): round 42's assoc: receiver detail
   127 reproduces as the 128 method-chained path
   calls here minus the one turbofish
   serde_json::from_str::<Value>(..).ok it filed
   under turbofish-call:, its call: 2 as the 2
   method-chained free calls, and its assoc:new 59
   as the 59 method-chained new entries here;
   round 40's 375 macro bangs reproduce as the 375
   macro calls outside the taxonomy; rounds 26/39's
   timeout shapes reproduce as subject timeout 25
   (17 module-path tokio::time::timeout, 8 free
   imported timeout).  The 漏登记 is the
   free/path call layer itself: 842 calls no round
   registered as a surface, in particular the 151
   ::new constructions, 63 fs writes and 52
   imported wiremock matcher calls.  No production
   deviation found this round (test-only surface,
   no production cli code touched).  Goldens
   cross-check the row set against the round-20
   Helper_fn registry and the round-42 rows (exact
   set and order equality on file/name/line, async
   agreement), pin every aggregate and per-domain
   split, the subject/detail shapes and depths.
   Nothing here runs a test; live replay of the 424
   stays with the differential loop.

   Reuse: ococ has no codex live-test surface;
   nothing carried verbatim per lion criterion, no
   link to ocaml_opencode_lib.  New-write share:
   100% (helper call data is upstream semantics
   copied 1:1; callee names, qualifiers and counts
   only, no argument or fixture values). *)

type helper_call_kind =
  | Free_call
  | Module_path_call
  | Type_path_call
  | Self_path_call

type helper_call_domain =
  | Doctor_helper
  | Integration_helper
  | Exec_helper
  | Support_helper

type live_helper_call_case = {
  hc_file : string;
  hc_name : string;
  hc_line : int;
  hc_async : bool;
  hc_entries :
    (helper_call_kind * string * string * int) list;
      (* kind, final callee segment, qualifier/context
         detail, brace depth, in body order *)
}

let hc file name line async_ entries =
  {
    hc_file = file;
    hc_name = name;
    hc_line = line;
    hc_async = async_;
    hc_entries = entries;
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

let live_helper_call_cases =
  [


    (* cli/tests/app_server.rs *)
    hc "cli/tests/app_server.rs" "codex_command" 14 false
      [(Type_path_call, "new", "qual:assert_cmd::Command", 0); (Module_path_call, "cargo_bin", "qual:codex_utils_cargo_bin", 0)];

    (* cli/tests/app_server_daemon/package.rs *)
    hc "cli/tests/app_server_daemon/package.rs" "packaged_daemon_launch" 21 false
      [(Type_path_call, "new", "qual:TestDaemon", 0); (Module_path_call, "create_dir_all", "qual:std::fs", 1); (Module_path_call, "hard_link", "qual:std::fs", 0);
        (Module_path_call, "write_executable", "qual:codex_utils_cargo_bin", 1); (Module_path_call, "write", "qual:std::fs", 0); (Module_path_call, "to_vec", "qual:serde_json", 0);
        (Module_path_call, "remove_file", "qual:std::fs", 1); (Module_path_call, "symlink", "qual:std::os::unix::fs", 1); (Module_path_call, "remove_file", "qual:std::fs", 1);
        (Module_path_call, "write", "qual:std::fs", 3); (Module_path_call, "write", "qual:std::fs", 0); (Type_path_call, "from_utf8_lossy", "qual:String", 0);
        (Type_path_call, "from_utf8_lossy", "qual:String", 0); (Module_path_call, "from_slice", "qual:serde_json", 0); (Module_path_call, "read", "qual:std::fs", 1);
        (Type_path_call, "from_utf8_lossy", "qual:String", 1); (Module_path_call, "remove_file", "qual:std::fs", 1); (Module_path_call, "write_executable", "qual:codex_utils_cargo_bin", 1);
        (Type_path_call, "from_utf8_lossy", "qual:String", 1); (Module_path_call, "from_slice", "qual:serde_json", 1); (Free_call, "wait_for_exit", "ctx:stmt", 1);
        (Free_call, "wait_for_exit", "ctx:stmt", 2); (Module_path_call, "read", "qual:std::fs", 1); (Module_path_call, "read", "qual:std::fs", 1);
        (Module_path_call, "read", "qual:std::fs", 2)];

    (* cli/tests/app_server_daemon/support.rs *)
    hc "cli/tests/app_server_daemon/support.rs" "new" 24 false
      [(Type_path_call, "new", "qual:tempfile::Builder", 0); (Module_path_call, "cargo_bin", "qual:codex_utils_cargo_bin", 0); (Module_path_call, "canonicalize", "qual:std::fs", 0);
        (Module_path_call, "create_dir_all", "qual:std::fs", 0); (Free_call, "copy_executable", "ctx:stmt", 1); (Type_path_call, "new", "qual:Command", 1);
        (Module_path_call, "hard_link", "qual:std::fs", 0); (Free_call, "copy_executable", "ctx:stmt", 1); (Module_path_call, "write", "qual:std::fs", 0);
        (Module_path_call, "symlink", "qual:std::os::unix::fs", 0); (Type_path_call, "from", "qual:PathBuf", 0); (Module_path_call, "create_dir", "qual:std::fs", 0);
        (Module_path_call, "write", "qual:std::fs", 0)];
    hc "cli/tests/app_server_daemon/support.rs" "command" 75 false
      [(Type_path_call, "new", "qual:Command", 0)];
    hc "cli/tests/app_server_daemon/support.rs" "lifecycle" 81 false
      [(Type_path_call, "from_utf8_lossy", "qual:String", 0); (Module_path_call, "from_slice", "qual:serde_json", 0)];
    hc "cli/tests/app_server_daemon/support.rs" "pid" 94 false
      [(Module_path_call, "read", "qual:std::fs", 0); (Module_path_call, "from_slice", "qual:serde_json+turbofish", 0)];
    hc "cli/tests/app_server_daemon/support.rs" "drop" 104 false
      [(Free_call, "signal", "ctx:bind", 1)];
    hc "cli/tests/app_server_daemon/support.rs" "signal" 116 false
      [(Module_path_call, "try_from", "qual:libc::pid_t", 0); (Module_path_call, "kill", "qual:libc", 1); (Type_path_call, "last_os_error", "qual:std::io::Error", 0)];
    hc "cli/tests/app_server_daemon/support.rs" "wait_for_exit" 126 false
      [(Type_path_call, "now", "qual:Instant", 0); (Type_path_call, "from_secs", "qual:Duration", 0); (Type_path_call, "new", "qual:Command", 1);
        (Type_path_call, "from_utf8_lossy", "qual:String", 1); (Type_path_call, "now", "qual:Instant", 1); (Module_path_call, "sleep", "qual:std::thread", 1);
        (Type_path_call, "from_millis", "qual:Duration", 1)];

    (* cli/tests/app_server_daemon_windows.rs *)
    hc "cli/tests/app_server_daemon_windows.rs" "drop" 56 false [];

    (* cli/tests/cloud_config.rs *)
    hc "cli/tests/cloud_config.rs" "for_backend" 59 true
      [(Type_path_call, "start", "qual:MockServer", 0); (Type_path_call, "new", "qual:TempDir", 0); (Module_path_call, "write", "qual:std::fs", 0);
        (Free_call, "load_config_toml_with_layer_stack", "ctx:bind", 0); (Type_path_call, "from_absolute_path", "qual:AbsolutePathBuf", 0); (Type_path_call, "new", "qual:Vec", 0);
        (Type_path_call, "default", "qual:ConfigLoadOptions", 0); (Free_call, "write_chatgpt_auth", "ctx:stmt", 0); (Type_path_call, "new", "qual:ChatGptAuthFixture", 0)];
    hc "cli/tests/cloud_config.rs" "new" 105 true
      [(Self_path_call, "for_backend", "qual:Self", 0); (Type_path_call, "given", "qual:Mock", 0); (Free_call, "method", "ctx:arg", 0);
        (Free_call, "path", "ctx:arg", 0); (Free_call, "header", "ctx:arg", 0); (Free_call, "header", "ctx:arg", 0);
        (Type_path_call, "new", "qual:ResponseTemplate", 0)];
    hc "cli/tests/cloud_config.rs" "command" 142 false
      [(Type_path_call, "new", "qual:Command", 0); (Module_path_call, "cargo_bin", "qual:codex_utils_cargo_bin", 0)];
    hc "cli/tests/cloud_config.rs" "output" 160 true
      [(Type_path_call, "from_utf8_lossy", "qual:String", 0); (Type_path_call, "from_utf8_lossy", "qual:String", 0)];
    hc "cli/tests/cloud_config.rs" "assert_user_config_unchanged" 173 false
      [(Module_path_call, "read_to_string", "qual:std::fs", 0)];
    hc "cli/tests/cloud_config.rs" "mock_startup_bundle" 475 true
      [(Type_path_call, "given", "qual:Mock", 0); (Free_call, "method", "ctx:arg", 0); (Free_call, "path", "ctx:arg", 0);
        (Free_call, "header", "ctx:arg", 0); (Type_path_call, "new", "qual:ResponseTemplate", 0); (Free_call, "layer", "ctx:field", 1);
        (Free_call, "layer", "ctx:field", 1)];
    hc "cli/tests/cloud_config.rs" "successful_json" 535 true
      [(Module_path_call, "from_slice", "qual:serde_json", 0)];
    hc "cli/tests/cloud_config.rs" "check_registration" 764 true
      [(Type_path_call, "for_backend", "qual:CloudManagedConfigFixture", 0); (Free_call, "mock_startup_bundle", "ctx:stmt", 1); (Type_path_call, "given", "qual:Mock", 0);
        (Free_call, "method", "ctx:arg", 0); (Free_call, "path", "ctx:arg", 0); (Free_call, "header", "ctx:arg", 0);
        (Type_path_call, "new", "qual:ResponseTemplate", 0); (Module_path_call, "write", "qual:std::fs", 0); (Free_call, "timeout", "ctx:bind", 0);
        (Type_path_call, "from_secs", "qual:Duration", 0); (Type_path_call, "from_utf8_lossy", "qual:String", 0)];

    (* cli/tests/common/remote_exec.rs *)
    hc "cli/tests/common/remote_exec.rs" "start" 38 true
      [(Module_path_call, "start_mock_server", "qual:responses", 0); (Type_path_call, "given", "qual:Mock", 0); (Free_call, "method", "ctx:arg", 0);
        (Free_call, "path", "ctx:arg", 0); (Module_path_call, "sse_response", "qual:responses", 0); (Free_call, "create_final_assistant_message_sse_response", "ctx:arg", 0);
        (Free_call, "configure", "ctx:stmt", 0); (Type_path_call, "new", "qual:MockResponsesConfig", 0); (Type_path_call, "builder", "qual:TestAppServer", 0);
        (Module_path_call, "app_server_control_socket_path", "qual:codex_app_server", 0); (Free_call, "timeout", "ctx:stmt", 0); (Type_path_call, "from_secs", "qual:Duration", 0);
        (Module_path_call, "sleep", "qual:tokio::time", 2); (Type_path_call, "from_millis", "qual:Duration", 2); (Type_path_call, "connect", "qual:RemoteAppServerClient", 0);
        (Type_path_call, "new", "qual:Vec", 1); (Type_path_call, "default", "qual:ThreadStartParams", 1); (Type_path_call, "new", "qual:TempDir", 1)];
    hc "cli/tests/common/remote_exec.rs" "caller_command" 109 false
      [(Type_path_call, "new", "qual:Command", 0)];

    (* cli/tests/daemon_startup.rs *)
    hc "cli/tests/daemon_startup.rs" "check_terminal_resume_procfs" 16 false
      [(Type_path_call, "from", "qual:std::path::PathBuf", 0); (Module_path_call, "read_link", "qual:fs", 0); (Module_path_call, "read_link", "qual:fs", 0);
        (Module_path_call, "read", "qual:fs", 0)];
    hc "cli/tests/daemon_startup.rs" "daemon_startup" 241 true
      [(Module_path_call, "is_elevated", "qual:codex_app_server_daemon", 0); (Module_path_call, "cargo_bin", "qual:codex_utils_cargo_bin", 0); (Module_path_call, "tempdir", "qual:tempfile", 0);
        (Type_path_call, "new", "qual:tempfile::Builder", 0); (Module_path_call, "tempdir", "qual:tempfile", 0); (Type_path_call, "new", "qual:Command", 0);
        (Module_path_call, "create_dir", "qual:fs", 1); (Module_path_call, "write", "qual:fs", 1); (Module_path_call, "create_mock_responses_server_sequence_unchecked", "qual:app_test_support", 1);
        (Module_path_call, "create_final_assistant_message_sse_response", "qual:app_test_support", 1); (Module_path_call, "create_final_assistant_message_sse_response", "qual:app_test_support", 1); (Module_path_call, "write", "qual:fs", 0);
        (Type_path_call, "new", "qual:String", 1); (Module_path_call, "to_string", "qual:serde_json", 0); (Module_path_call, "write", "qual:fs", 1);
        (Module_path_call, "vars", "qual:std::env", 0); (Module_path_call, "tempdir", "qual:tempfile", 0); (Module_path_call, "symlink", "qual:std::os::unix::fs", 1);
        (Type_path_call, "new", "qual:VecDeque", 0); (Module_path_call, "create_dir_all", "qual:fs", 1); (Module_path_call, "symlink", "qual:std::os::unix::fs", 1);
        (Module_path_call, "hard_link", "qual:fs", 1); (Module_path_call, "copy_executable", "qual:codex_utils_cargo_bin", 1); (Module_path_call, "prepare_private_socket_directory", "qual:codex_uds", 2);
        (Module_path_call, "write", "qual:fs", 2); (Type_path_call, "new", "qual:Command", 2); (Type_path_call, "from_utf8_lossy", "qual:String", 2);
        (Module_path_call, "read", "qual:fs", 2); (Type_path_call, "new_for_testing", "qual:codex_state::SqliteConfig", 3); (Module_path_call, "write", "qual:fs", 3);
        (Module_path_call, "create_dir_all", "qual:fs", 3); (Module_path_call, "write", "qual:fs", 3); (Module_path_call, "current_exe", "qual:std::env", 2);
        (Module_path_call, "spawn_pty_process", "qual:codex_utils_pty", 1); (Type_path_call, "new", "qual:String", 1); (Type_path_call, "new", "qual:String", 1);
        (Type_path_call, "new", "qual:vt100::Parser", 1); (Type_path_call, "from_secs", "qual:Duration", 1); (Module_path_call, "timeout", "qual:tokio::time", 1);
        (Module_path_call, "sleep", "qual:tokio::time", 4); (Type_path_call, "from_millis", "qual:Duration", 4); (Type_path_call, "from_utf8_lossy", "qual:String", 3);
        (Type_path_call, "from_string", "qual:codex_protocol::ThreadId", 5); (Module_path_call, "read", "qual:fs", 6); (Module_path_call, "read", "qual:fs", 5);
        (Module_path_call, "read", "qual:fs", 5); (Module_path_call, "from_slice", "qual:serde_json", 5); (Module_path_call, "read", "qual:fs", 5);
        (Type_path_call, "new", "qual:tokio::process::Command", 5); (Type_path_call, "from_utf8_lossy", "qual:String", 5); (Module_path_call, "read_to_string", "qual:fs", 5);
        (Module_path_call, "read", "qual:fs", 5); (Module_path_call, "from_slice", "qual:serde_json", 7); (Module_path_call, "read", "qual:fs", 7);
        (Type_path_call, "from_string", "qual:codex_protocol::ThreadId", 5); (Type_path_call, "digest", "qual:sha2::Sha256", 8); (Free_call, "check_terminal_resume_procfs", "ctx:stmt", 9);
        (Type_path_call, "now", "qual:chrono::Utc", 8); (Type_path_call, "from_utf8_lossy", "qual:String", 7); (Module_path_call, "read", "qual:fs", 5);
        (Module_path_call, "read", "qual:fs", 5); (Module_path_call, "timeout", "qual:tokio::time", 2); (Type_path_call, "from_secs", "qual:Duration", 2);
        (Type_path_call, "new", "qual:Command", 0); (Module_path_call, "received_responses_requests", "qual:core_test_support::responses", 1); (Type_path_call, "default", "qual:codex_core::config::ConfigBuilder", 1);
        (Type_path_call, "from_utf8_lossy", "qual:String", 0)];

    (* cli/tests/debug_clear_memories.rs *)
    hc "cli/tests/debug_clear_memories.rs" "codex_command" 9 false
      [(Type_path_call, "new", "qual:assert_cmd::Command", 0); (Module_path_call, "cargo_bin", "qual:codex_utils_cargo_bin", 0)];

    (* cli/tests/debug_models.rs *)
    hc "cli/tests/debug_models.rs" "codex_command" 6 false
      [(Type_path_call, "new", "qual:assert_cmd::Command", 0); (Module_path_call, "cargo_bin", "qual:codex_utils_cargo_bin", 0)];

    (* cli/tests/doctor_enterprise_network.rs *)
    hc "cli/tests/doctor_enterprise_network.rs" "local_provider" 24 true
      [(Type_path_call, "start", "qual:MockServer", 0); (Type_path_call, "given", "qual:Mock", 1); (Free_call, "method", "ctx:arg", 1);
        (Free_call, "path", "ctx:arg", 1); (Type_path_call, "new", "qual:ResponseTemplate", 1); (Type_path_call, "new", "qual:TempDir", 0);
        (Module_path_call, "write", "qual:std::fs", 0)];
    hc "cli/tests/doctor_enterprise_network.rs" "local_command" 46 false
      [(Type_path_call, "new", "qual:Command", 0); (Module_path_call, "cargo_bin", "qual:codex_utils_cargo_bin", 0); (Type_path_call, "null", "qual:Stdio", 0)];
    hc "cli/tests/doctor_enterprise_network.rs" "doctor_report" 454 false
      [(Type_path_call, "new", "qual:Command", 0); (Module_path_call, "cargo_bin", "qual:codex_utils_cargo_bin", 0); (Type_path_call, "null", "qual:Stdio", 0);
        (Module_path_call, "from_slice", "qual:serde_json", 0)];

    (* cli/tests/doctor_path_safety.rs *)
    hc "cli/tests/doctor_path_safety.rs" "new" 36 false
      [(Type_path_call, "new", "qual:TempDir", 0); (Module_path_call, "create_dir", "qual:std::fs", 0); (Module_path_call, "cargo_bin", "qual:codex_utils_cargo_bin", 0);
        (Free_call, "copy_executable", "ctx:stmt", 1); (Type_path_call, "new", "qual:std::process::Command", 1); (Module_path_call, "hard_link", "qual:std::fs", 0);
        (Free_call, "copy_executable", "ctx:stmt", 1); (Module_path_call, "create_dir_all", "qual:std::fs", 0); (Module_path_call, "create_dir_all", "qual:std::fs", 0);
        (Module_path_call, "write", "qual:std::fs", 0); (Module_path_call, "write_executable", "qual:codex_utils_cargo_bin", 2); (Module_path_call, "write", "qual:std::fs", 1);
        (Module_path_call, "write", "qual:std::fs", 0); (Module_path_call, "join_paths", "qual:std::env", 0); (Module_path_call, "once", "qual:std::iter", 0);
        (Module_path_call, "split_paths", "qual:std::env", 0); (Module_path_call, "var_os", "qual:std::env", 0)];
    hc "cli/tests/doctor_path_safety.rs" "command" 118 false
      [(Type_path_call, "new", "qual:assert_cmd::Command", 0); (Type_path_call, "from_secs", "qual:Duration", 0)];

    (* cli/tests/exec_server.rs *)
    hc "cli/tests/exec_server.rs" "codex_command" 64 false
      [(Type_path_call, "new", "qual:assert_cmd::Command", 0); (Module_path_call, "cargo_bin", "qual:codex_utils_cargo_bin", 0)];
    hc "cli/tests/exec_server.rs" "assert_pat_registry_reload" 219 true
      [(Type_path_call, "new", "qual:TempDir", 0); (Type_path_call, "start", "qual:MockServer", 0); (Type_path_call, "given", "qual:Mock", 0);
        (Free_call, "method", "ctx:arg", 0); (Free_call, "path", "ctx:arg", 0); (Free_call, "header", "ctx:arg", 0);
        (Type_path_call, "new", "qual:ResponseTemplate", 0); (Module_path_call, "write", "qual:std::fs", 0); (Module_path_call, "write", "qual:std::fs", 0);
        (Module_path_call, "to_vec", "qual:serde_json", 0); (Type_path_call, "start", "qual:MockServer", 0); (Type_path_call, "given", "qual:Mock", 0);
        (Free_call, "method", "ctx:arg", 0); (Free_call, "path", "ctx:arg", 0); (Free_call, "header", "ctx:arg", 0);
        (Type_path_call, "new", "qual:ResponseTemplate", 0); (Type_path_call, "given", "qual:Mock", 0); (Free_call, "method", "ctx:arg", 0);
        (Free_call, "path", "ctx:arg", 0); (Type_path_call, "new", "qual:ResponseTemplate", 0); (Type_path_call, "given", "qual:Mock", 2);
        (Free_call, "method", "ctx:arg", 2); (Free_call, "path", "ctx:arg", 2); (Free_call, "header", "ctx:arg", 2);
        (Type_path_call, "new", "qual:ResponseTemplate", 2); (Type_path_call, "new", "qual:ResponseTemplate", 1); (Type_path_call, "from_secs", "qual:Duration", 2);
        (Type_path_call, "given", "qual:Mock", 1); (Free_call, "method", "ctx:arg", 1); (Free_call, "path", "ctx:arg", 1);
        (Free_call, "header", "ctx:arg", 1); (Type_path_call, "start", "qual:MockServer", 0); (Module_path_call, "unbounded_channel", "qual:tokio::sync::mpsc", 0);
        (Type_path_call, "given", "qual:Mock", 0); (Free_call, "method", "ctx:arg", 0); (Free_call, "path", "ctx:arg", 0);
        (Free_call, "header", "ctx:arg", 0); (Free_call, "header", "ctx:arg", 0); (Module_path_call, "write", "qual:std::fs", 2);
        (Module_path_call, "remove_file", "qual:std::fs", 2); (Type_path_call, "new", "qual:ResponseTemplate", 1); (Type_path_call, "given", "qual:Mock", 0);
        (Free_call, "method", "ctx:arg", 0); (Free_call, "path", "ctx:arg", 0); (Free_call, "header", "ctx:arg", 0);
        (Free_call, "header", "ctx:arg", 0); (Type_path_call, "new", "qual:ResponseTemplate", 0); (Type_path_call, "new", "qual:tokio::process::Command", 0);
        (Module_path_call, "cargo_bin", "qual:codex_utils_cargo_bin", 0); (Module_path_call, "timeout", "qual:tokio::time", 0); (Type_path_call, "from_secs", "qual:Duration", 0);
        (Type_path_call, "from_utf8_lossy", "qual:String", 0)];
    hc "cli/tests/exec_server.rs" "accept_parent_lifetime_websocket" 1041 true
      [(Module_path_call, "timeout", "qual:tokio::time", 0); (Module_path_call, "timeout", "qual:tokio::time", 0); (Free_call, "accept_async", "ctx:arg", 0)];
    hc "cli/tests/exec_server.rs" "registered_parent_lifetime_executor_public_key" 1054 true
      [(Module_path_call, "from_slice", "qual:serde_json", 0); (Module_path_call, "from_value", "qual:serde_json", 0)];
    hc "cli/tests/exec_server.rs" "proxy_parent_lifetime_relay" 1069 true [];
    hc "cli/tests/exec_server.rs" "send_json_line" 1241 true
      [(Module_path_call, "to_vec", "qual:serde_json", 0)];
    hc "cli/tests/exec_server.rs" "wait_for_response" 1300 true
      [(Type_path_call, "new", "qual:String", 1); (Module_path_call, "from_str", "qual:serde_json", 1)];
    hc "cli/tests/exec_server.rs" "assert_metric_point" 1320 false [];

    (* cli/tests/features.rs *)
    hc "cli/tests/features.rs" "codex_command" 22 false
      [(Type_path_call, "new", "qual:assert_cmd::Command", 0); (Module_path_call, "cargo_bin", "qual:codex_utils_cargo_bin", 0)];

    (* cli/tests/login.rs *)
    hc "cli/tests/login.rs" "codex_command" 33 false
      [(Type_path_call, "new", "qual:assert_cmd::Command", 0); (Module_path_call, "cargo_bin", "qual:codex_utils_cargo_bin", 0)];
    hc "cli/tests/login.rs" "workload_identity_command" 39 false
      [(Free_call, "codex_command", "ctx:bind", 0)];
    hc "cli/tests/login.rs" "write_file_auth_config" 51 false
      [(Module_path_call, "write", "qual:std::fs", 0)];
    hc "cli/tests/login.rs" "read_auth_json" 59 false
      [(Module_path_call, "read_to_string", "qual:std::fs", 0); (Module_path_call, "from_str", "qual:serde_json", 0)];

    (* cli/tests/marketplace_add.rs *)
    hc "cli/tests/marketplace_add.rs" "codex_command" 11 false
      [(Type_path_call, "new", "qual:assert_cmd::Command", 0); (Module_path_call, "cargo_bin", "qual:codex_utils_cargo_bin", 0)];
    hc "cli/tests/marketplace_add.rs" "write_marketplace_source" 17 false
      [(Module_path_call, "create_dir_all", "qual:std::fs", 0); (Module_path_call, "create_dir_all", "qual:std::fs", 0); (Module_path_call, "write", "qual:std::fs", 0);
        (Module_path_call, "write", "qual:std::fs", 0); (Module_path_call, "write", "qual:std::fs", 0)];

    (* cli/tests/marketplace_remove.rs *)
    hc "cli/tests/marketplace_remove.rs" "codex_command" 12 false
      [(Type_path_call, "new", "qual:assert_cmd::Command", 0); (Module_path_call, "cargo_bin", "qual:codex_utils_cargo_bin", 0)];
    hc "cli/tests/marketplace_remove.rs" "configured_marketplace_update" 18 false [];
    hc "cli/tests/marketplace_remove.rs" "write_installed_marketplace" 27 false
      [(Free_call, "marketplace_install_root", "ctx:bind", 0); (Module_path_call, "create_dir_all", "qual:std::fs", 0); (Module_path_call, "write", "qual:std::fs", 0);
        (Module_path_call, "write", "qual:std::fs", 0)];

    (* cli/tests/marketplace_upgrade.rs *)
    hc "cli/tests/marketplace_upgrade.rs" "codex_command" 10 false
      [(Type_path_call, "new", "qual:assert_cmd::Command", 0); (Module_path_call, "cargo_bin", "qual:codex_utils_cargo_bin", 0)];

    (* cli/tests/mcp_add_remove.rs *)
    hc "cli/tests/mcp_add_remove.rs" "codex_command" 17 false
      [(Type_path_call, "new", "qual:assert_cmd::Command", 0); (Module_path_call, "cargo_bin", "qual:codex_utils_cargo_bin", 0)];

    (* cli/tests/mcp_list.rs *)
    hc "cli/tests/mcp_list.rs" "codex_command" 32 false
      [(Type_path_call, "new", "qual:assert_cmd::Command", 0); (Module_path_call, "cargo_bin", "qual:codex_utils_cargo_bin", 0)];
    hc "cli/tests/mcp_list.rs" "configure_http_oauth_server" 38 true
      [(Free_call, "load_global_mcp_servers", "ctx:bind", 0); (Module_path_call, "from_str", "qual:toml", 0); (Type_path_call, "new", "qual:ConfigEditsBuilder", 0)];

    (* cli/tests/mcp_login.rs *)
    hc "cli/tests/mcp_login.rs" "new" 41 true
      [(Self_path_call, "with_scopes", "qual:Self", 0)];
    hc "cli/tests/mcp_login.rs" "with_scopes" 45 true
      [(Type_path_call, "start", "qual:MockServer", 0); (Type_path_call, "new", "qual:TempDir", 0); (Type_path_call, "new", "qual:String", 1);
        (Module_path_call, "write", "qual:std::fs", 0)];
    hc "cli/tests/mcp_login.rs" "mount_oauth" 75 true
      [(Type_path_call, "given", "qual:Mock", 0); (Free_call, "method", "ctx:arg", 0); (Free_call, "path", "ctx:arg", 0);
        (Type_path_call, "new", "qual:ResponseTemplate", 0); (Type_path_call, "given", "qual:Mock", 0); (Free_call, "method", "ctx:arg", 0);
        (Free_call, "path", "ctx:arg", 0); (Module_path_call, "parse", "qual:url::form_urlencoded", 1); (Type_path_call, "new", "qual:ResponseTemplate", 0)];
    hc "cli/tests/mcp_login.rs" "mount_resource_metadata" 112 true
      [(Type_path_call, "given", "qual:Mock", 0); (Free_call, "method", "ctx:arg", 0); (Free_call, "path", "ctx:arg", 0);
        (Type_path_call, "new", "qual:ResponseTemplate", 0); (Type_path_call, "given", "qual:Mock", 0); (Free_call, "method", "ctx:arg", 0);
        (Free_call, "path", "ctx:arg", 0); (Type_path_call, "new", "qual:ResponseTemplate", 0)];
    hc "cli/tests/mcp_login.rs" "start" 136 true
      [(Type_path_call, "new", "qual:Command", 0); (Module_path_call, "cargo_bin", "qual:codex_utils_cargo_bin", 0); (Type_path_call, "piped", "qual:Stdio", 0);
        (Type_path_call, "piped", "qual:Stdio", 0); (Type_path_call, "piped", "qual:Stdio", 0); (Type_path_call, "new", "qual:BufReader", 0);
        (Type_path_call, "new", "qual:String", 0); (Free_call, "read_authorization_url", "ctx:scrutinee", 0); (Type_path_call, "new", "qual:String", 2);
        (Free_call, "timeout", "ctx:bind", 3); (Type_path_call, "from_secs", "qual:Duration", 3)];
    hc "cli/tests/mcp_login.rs" "read_authorization_url" 173 true
      [(Free_call, "timeout", "ctx:stmt", 0); (Type_path_call, "new", "qual:String", 2); (Type_path_call, "parse", "qual:Url", 3)];
    hc "cli/tests/mcp_login.rs" "callback" 201 false
      [(Type_path_call, "parse", "qual:Url", 0)];
    hc "cli/tests/mcp_login.rs" "finish" 212 true
      [(Free_call, "timeout", "ctx:bind", 0)];
    hc "cli/tests/mcp_login.rs" "assert_no_browser_exchanges_pasted_callback_and_saves_credentials" 332 true
      [(Type_path_call, "from_utf8_lossy", "qual:String", 0); (Type_path_call, "from_utf8", "qual:String", 0); (Type_path_call, "from_utf8", "qual:String", 0);
        (Module_path_call, "parse", "qual:url::form_urlencoded", 0); (Type_path_call, "from", "qual:BTreeMap", 0); (Module_path_call, "from_slice", "qual:serde_json", 0);
        (Module_path_call, "read", "qual:std::fs", 0)];

    (* cli/tests/plugin_cli.rs *)
    hc "cli/tests/plugin_cli.rs" "marketplace_list_row" 38 false [];
    hc "cli/tests/plugin_cli.rs" "codex_command" 46 false
      [(Type_path_call, "new", "qual:assert_cmd::Command", 0); (Module_path_call, "cargo_bin", "qual:codex_utils_cargo_bin", 0)];
    hc "cli/tests/plugin_cli.rs" "codex_command_in" 53 false
      [(Free_call, "codex_command", "ctx:bind", 0)];
    hc "cli/tests/plugin_cli.rs" "configured_local_marketplace" 59 false [];
    hc "cli/tests/plugin_cli.rs" "write_plugins_enabled_config" 68 false
      [(Module_path_call, "write", "qual:std::fs", 0)];
    hc "cli/tests/plugin_cli.rs" "write_marketplace_source_with_manifest" 78 false
      [(Module_path_call, "create_dir_all", "qual:std::fs", 0); (Module_path_call, "create_dir_all", "qual:std::fs", 0); (Module_path_call, "write", "qual:std::fs", 0);
        (Module_path_call, "write", "qual:std::fs", 0)];
    hc "cli/tests/plugin_cli.rs" "write_marketplace_source" 99 false
      [(Free_call, "write_marketplace_source_with_manifest", "ctx:stmt", 0)];
    hc "cli/tests/plugin_cli.rs" "write_marketplace_source_with_explicit_empty_products" 117 false
      [(Free_call, "write_marketplace_source_with_manifest", "ctx:stmt", 0)];
    hc "cli/tests/plugin_cli.rs" "setup_local_marketplace" 138 false
      [(Type_path_call, "new", "qual:TempDir", 0); (Type_path_call, "new", "qual:TempDir", 0); (Free_call, "write_plugins_enabled_config", "ctx:stmt", 0);
        (Free_call, "write_marketplace_source", "ctx:stmt", 0); (Free_call, "record_user_marketplace", "ctx:stmt", 0); (Free_call, "configured_local_marketplace", "ctx:ref", 0)];
    hc "cli/tests/plugin_cli.rs" "setup_unconfigured_local_marketplace" 152 false
      [(Type_path_call, "new", "qual:TempDir", 0); (Type_path_call, "new", "qual:TempDir", 0); (Free_call, "write_plugins_enabled_config", "ctx:stmt", 0);
        (Free_call, "write_marketplace_source", "ctx:stmt", 0)];
    hc "cli/tests/plugin_cli.rs" "setup_local_marketplace_with_explicit_empty_products" 160 false
      [(Type_path_call, "new", "qual:TempDir", 0); (Type_path_call, "new", "qual:TempDir", 0); (Free_call, "write_plugins_enabled_config", "ctx:stmt", 0);
        (Free_call, "write_marketplace_source_with_explicit_empty_products", "ctx:stmt", 0); (Free_call, "record_user_marketplace", "ctx:stmt", 0); (Free_call, "configured_local_marketplace", "ctx:ref", 0)];
    hc "cli/tests/plugin_cli.rs" "setup_configured_marketplace_without_manifest" 174 false
      [(Type_path_call, "new", "qual:TempDir", 0); (Type_path_call, "new", "qual:TempDir", 0); (Free_call, "write_plugins_enabled_config", "ctx:stmt", 0);
        (Free_call, "record_user_marketplace", "ctx:stmt", 0); (Free_call, "configured_local_marketplace", "ctx:ref", 0)];
    hc "cli/tests/plugin_cli.rs" "setup_configured_marketplace_with_malformed_manifest" 187 false
      [(Type_path_call, "new", "qual:TempDir", 0); (Type_path_call, "new", "qual:TempDir", 0); (Free_call, "write_plugins_enabled_config", "ctx:stmt", 0);
        (Module_path_call, "create_dir_all", "qual:std::fs", 0); (Module_path_call, "write", "qual:std::fs", 0); (Free_call, "record_user_marketplace", "ctx:stmt", 0);
        (Free_call, "configured_local_marketplace", "ctx:ref", 0)];
    hc "cli/tests/plugin_cli.rs" "setup_local_marketplace_with_implicit_system_roots" 209 false
      [(Free_call, "setup_local_marketplace", "ctx:bind", 0); (Module_path_call, "create_dir_all", "qual:std::fs", 0); (Free_call, "record_user_marketplace", "ctx:stmt", 0);
        (Free_call, "configured_local_marketplace", "ctx:ref", 0); (Type_path_call, "new", "qual:TempDir", 0); (Module_path_call, "create_dir_all", "qual:std::fs", 0);
        (Free_call, "record_user_marketplace", "ctx:stmt", 0); (Free_call, "configured_local_marketplace", "ctx:ref", 0)];
    hc "cli/tests/plugin_cli.rs" "setup_custom_marketplace_under_implicit_system_root" 244 false
      [(Type_path_call, "new", "qual:TempDir", 0); (Free_call, "write_plugins_enabled_config", "ctx:stmt", 0); (Module_path_call, "create_dir_all", "qual:std::fs", 0);
        (Free_call, "record_user_marketplace", "ctx:stmt", 0); (Free_call, "configured_local_marketplace", "ctx:ref", 0)];
    hc "cli/tests/plugin_cli.rs" "remove_installed_plugin_config" 264 false
      [(Module_path_call, "read_to_string", "qual:std::fs", 0); (Type_path_call, "new", "qual:Vec", 0); (Module_path_call, "write", "qual:std::fs", 0)];
    hc "cli/tests/plugin_cli.rs" "setup_configured_local_marketplace_with_missing_source" 288 false
      [(Type_path_call, "new", "qual:TempDir", 0); (Module_path_call, "write", "qual:std::fs", 0)];
    hc "cli/tests/plugin_cli.rs" "setup_configured_local_marketplace_with_invalid_name" 302 false
      [(Type_path_call, "new", "qual:TempDir", 0); (Module_path_call, "write", "qual:std::fs", 0)];
    hc "cli/tests/plugin_cli.rs" "assert_configured_marketplace_snapshot_failure" 317 false
      [(Free_call, "contains", "ctx:arg", 0); (Free_call, "contains", "ctx:arg", 0); (Free_call, "contains", "ctx:arg", 0);
        (Free_call, "contains", "ctx:arg", 0)];
    hc "cli/tests/plugin_cli.rs" "assert_marketplace_failure" 332 false
      [(Free_call, "contains", "ctx:arg", 0); (Free_call, "contains", "ctx:arg", 0); (Free_call, "contains", "ctx:arg", 0);
        (Free_call, "contains", "ctx:arg", 0)];
    hc "cli/tests/plugin_cli.rs" "assert_plugin_list_succeeds_when_stdout_closes_early" 654 true
      [(Free_call, "setup_local_marketplace", "ctx:bind", 0); (Free_call, "write_marketplace_source_with_manifest", "ctx:stmt", 0); (Free_call, "codex_command", "ctx:bind", 0);
        (Type_path_call, "new", "qual:Command", 0); (Module_path_call, "cargo_bin", "qual:codex_utils_cargo_bin", 0); (Type_path_call, "piped", "qual:Stdio", 0);
        (Type_path_call, "piped", "qual:Stdio", 0); (Free_call, "drop", "ctx:stmt", 0); (Type_path_call, "from_utf8_lossy", "qual:String", 0);
        (Type_path_call, "from_utf8", "qual:String", 0)];
    hc "cli/tests/plugin_cli.rs" "sample_remote_plugin_bundle" 1194 false
      [(Type_path_call, "new", "qual:tar::Builder", 0); (Type_path_call, "new", "qual:GzEncoder", 0); (Type_path_call, "new", "qual:Vec", 0);
        (Type_path_call, "default", "qual:Compression", 0); (Type_path_call, "new_gnu", "qual:tar::Header", 1)];
    hc "cli/tests/plugin_cli.rs" "new" 1222 true
      [(Type_path_call, "new", "qual:TempDir", 0); (Type_path_call, "start", "qual:MockServer", 0); (Module_path_call, "write", "qual:std::fs", 0);
        (Free_call, "write_chatgpt_auth", "ctx:stmt", 0); (Type_path_call, "new", "qual:ChatGptAuthFixture", 0); (Type_path_call, "given", "qual:Mock", 0);
        (Free_call, "method", "ctx:arg", 0); (Free_call, "path", "ctx:arg", 0); (Free_call, "query_param", "ctx:arg", 0);
        (Free_call, "header", "ctx:arg", 0); (Free_call, "header", "ctx:arg", 0); (Type_path_call, "new", "qual:ResponseTemplate", 0)];
    hc "cli/tests/plugin_cli.rs" "write_local_curated_marketplace" 1262 false
      [(Free_call, "canonicalize_existing_preserving_symlinks", "ctx:bind", 0); (Free_call, "write_marketplace_source_with_manifest", "ctx:stmt", 0); (Module_path_call, "write", "qual:std::fs", 0);
        (Module_path_call, "write", "qual:std::fs", 0)];
    hc "cli/tests/plugin_cli.rs" "run" 1295 true
      [(Type_path_call, "new", "qual:Command", 0); (Module_path_call, "cargo_bin", "qual:codex_utils_cargo_bin", 0)];
    hc "cli/tests/plugin_cli.rs" "success" 1309 true
      [(Type_path_call, "from_utf8_lossy", "qual:String", 0); (Type_path_call, "from_utf8", "qual:String", 0)];
    hc "cli/tests/plugin_cli.rs" "expected_remote_installation" 1320 false [];

    (* cli/tests/queue.rs *)
    hc "cli/tests/queue.rs" "socket_test_home" 31 false
      [(Module_path_call, "tempdir_in", "qual:tempfile", 0); (Type_path_call, "new", "qual:TempDir", 0)];
    hc "cli/tests/queue.rs" "respond_to_queue_request" 40 true
      [(Free_call, "accept_async", "ctx:bind", 0); (Module_path_call, "from_str", "qual:serde_json", 0); (Module_path_call, "from_str", "qual:serde_json", 0);
        (Module_path_call, "from_str", "qual:serde_json", 0); (Module_path_call, "from_str", "qual:serde_json", 2)];
    hc "cli/tests/queue.rs" "run_remote_queue_command" 225 true
      [(Type_path_call, "new", "qual:TempDir", 0); (Module_path_call, "write", "qual:std::fs", 0); (Type_path_call, "bind", "qual:TcpListener", 0);
        (Module_path_call, "spawn", "qual:tokio", 0); (Free_call, "respond_to_queue_request", "ctx:stmt", 1); (Type_path_call, "new", "qual:tokio::process::Command", 0);
        (Module_path_call, "cargo_bin", "qual:codex_utils_cargo_bin", 0); (Module_path_call, "timeout", "qual:tokio::time", 0); (Type_path_call, "from_secs", "qual:std::time::Duration", 0);
        (Type_path_call, "from_utf8_lossy", "qual:String", 0)];
    hc "cli/tests/queue.rs" "wait_for_socket" 273 true
      [(Free_call, "timeout", "ctx:stmt", 0); (Type_path_call, "from_secs", "qual:Duration", 0); (Module_path_call, "sleep", "qual:tokio::time", 2);
        (Type_path_call, "from_millis", "qual:Duration", 2)];
    hc "cli/tests/queue.rs" "assert_queue_rejects_daemon_bypass" 991 true
      [(Free_call, "socket_test_home", "ctx:bind", 0); (Type_path_call, "new_for_testing", "qual:codex_state::SqliteConfig", 0); (Module_path_call, "app_server_control_socket_path", "qual:codex_app_server", 0);
        (Module_path_call, "create_dir_all", "qual:std::fs", 0); (Type_path_call, "bind", "qual:tokio::net::UnixListener", 0); (Module_path_call, "spawn", "qual:tokio", 0);
        (Free_call, "drop", "ctx:stmt", 2); (Type_path_call, "new", "qual:tokio::process::Command", 0); (Module_path_call, "cargo_bin", "qual:codex_utils_cargo_bin", 0);
        (Type_path_call, "from_utf8", "qual:String", 0)];

    (* cli/tests/rollout_trace.rs *)
    hc "cli/tests/rollout_trace.rs" "reduce_with_recording_binary" 333 true
      [(Type_path_call, "new", "qual:tokio::process::Command", 0); (Type_path_call, "from_utf8_lossy", "qual:String", 0); (Module_path_call, "from_reader", "qual:serde_json", 0);
        (Type_path_call, "open", "qual:std::fs::File", 0)];

    (* cli/tests/sandbox_cloud_config.rs *)
    hc "cli/tests/sandbox_cloud_config.rs" "run_cloud_sandbox" 253 true
      [(Free_call, "cargo_bin", "ctx:bind", 0); (Free_call, "run_cloud_sandbox_command", "ctx:bind", 0); (Type_path_call, "from_utf8", "qual:String", 1)];
    hc "cli/tests/sandbox_cloud_config.rs" "run_cloud_sandbox_command" 271 true
      [(Type_path_call, "start", "qual:MockServer", 0); (Type_path_call, "new", "qual:TempDir", 0); (Module_path_call, "write", "qual:std::fs", 0);
        (Free_call, "load_config_toml_with_layer_stack", "ctx:bind", 0); (Type_path_call, "from_absolute_path", "qual:AbsolutePathBuf", 0); (Type_path_call, "default", "qual:ConfigLoadOptions", 0);
        (Free_call, "write_chatgpt_auth", "ctx:stmt", 0); (Type_path_call, "new", "qual:ChatGptAuthFixture", 0); (Type_path_call, "given", "qual:Mock", 0);
        (Free_call, "method", "ctx:arg", 0); (Free_call, "path", "ctx:arg", 0); (Free_call, "header", "ctx:arg", 0);
        (Free_call, "header", "ctx:arg", 0); (Type_path_call, "new", "qual:ResponseTemplate", 0); (Type_path_call, "new", "qual:Command", 0);
        (Free_call, "child", "ctx:stmt", 0); (Type_path_call, "from_utf8_lossy", "qual:String", 0); (Type_path_call, "from_utf8_lossy", "qual:String", 0)];

    (* cli/tests/sandbox_network_proxy.rs *)
    hc "cli/tests/sandbox_network_proxy.rs" "sandbox_unavailable" 18 false
      [(Type_path_call, "new", "qual:std::process::Command", 1); (Type_path_call, "from_utf8_lossy", "qual:String", 1)];

    (* cli/tests/sandbox_tty.rs *)
    hc "cli/tests/sandbox_tty.rs" "run_probe" 93 true
      [(Free_call, "spawn_pty_process", "ctx:bind", 0); (Type_path_call, "default", "qual:TerminalSize", 0); (Type_path_call, "new", "qual:Vec", 0);
        (Module_path_call, "timeout", "qual:tokio::time", 0); (Type_path_call, "from_secs", "qual:Duration", 0); (Type_path_call, "from_utf8_lossy", "qual:String", 2);
        (Type_path_call, "from_utf8_lossy", "qual:String", 0)];

    (* cli/tests/shared_sandbox_launcher.rs *)
    hc "cli/tests/shared_sandbox_launcher.rs" "sandbox_available" 29 false
      [(Type_path_call, "new", "qual:std::process::Command", 0); (Type_path_call, "from_utf8_lossy", "qual:String", 0)];
    hc "cli/tests/shared_sandbox_launcher.rs" "sandbox_available" 46 false
      [(Type_path_call, "new", "qual:TempDir", 0); (Module_path_call, "write", "qual:std::fs", 0); (Type_path_call, "new", "qual:std::process::Command", 0);
        (Module_path_call, "cargo_bin", "qual:codex_utils_cargo_bin", 0); (Type_path_call, "from_utf8_lossy", "qual:String", 0)];
    hc "cli/tests/shared_sandbox_launcher.rs" "spawn_launcher" 95 false
      [(Module_path_call, "write", "qual:std::fs", 0); (Type_path_call, "new", "qual:Command", 0); (Module_path_call, "cargo_bin", "qual:codex_utils_cargo_bin", 0);
        (Type_path_call, "inherit", "qual:Stdio", 0)];
    hc "cli/tests/shared_sandbox_launcher.rs" "start_launcher" 111 true
      [(Free_call, "spawn_launcher", "ctx:bind", 0); (Type_path_call, "piped", "qual:Stdio", 0); (Type_path_call, "piped", "qual:Stdio", 0);
        (Type_path_call, "new", "qual:BufReader", 0); (Free_call, "next_event", "ctx:arg", 0)];
    hc "cli/tests/shared_sandbox_launcher.rs" "next_event" 120 true
      [(Free_call, "timeout", "ctx:bind", 0); (Type_path_call, "from_secs", "qual:Duration", 0); (Module_path_call, "from_str", "qual:serde_json", 0)];
    hc "cli/tests/shared_sandbox_launcher.rs" "stop_launcher" 160 true
      [(Free_call, "drop", "ctx:stmt", 0); (Free_call, "timeout", "ctx:arg", 0); (Type_path_call, "from_secs", "qual:Duration", 0)];

    (* cli/tests/update.rs *)
    hc "cli/tests/update.rs" "codex_command" 6 false
      [(Type_path_call, "new", "qual:assert_cmd::Command", 0); (Module_path_call, "cargo_bin", "qual:codex_utils_cargo_bin", 0)];

    (* cli/tests/worktree.rs *)
    hc "cli/tests/worktree.rs" "git" 20 false
      [(Type_path_call, "new", "qual:Command", 0); (Type_path_call, "from_utf8_lossy", "qual:String", 0); (Type_path_call, "from_utf8", "qual:String", 0)];
    hc "cli/tests/worktree.rs" "feed" 44 false
      [(Type_path_call, "new", "qual:Vec", 0)];
    hc "cli/tests/worktree.rs" "rejected_start" 77 true
      [(Module_path_call, "spawn_pty_process", "qual:codex_utils_pty", 0); (Type_path_call, "new", "qual:String", 0); (Type_path_call, "default", "qual:TerminalQueries", 0);
        (Module_path_call, "timeout", "qual:tokio::time", 0); (Type_path_call, "from_secs", "qual:Duration", 0); (Type_path_call, "from_utf8_lossy", "qual:String", 4);
        (Module_path_call, "stderr", "qual:std::io", 1)];
    hc "cli/tests/worktree.rs" "worktree_start_and_fork" 151 true
      [(Type_path_call, "new", "qual:tempfile::Builder", 0); (Type_path_call, "new", "qual:TempDir", 0); (Type_path_call, "from_absolute_path", "qual:codex_utils_absolute_path::AbsolutePathBuf", 0);
        (Module_path_call, "create_dir", "qual:fs", 1); (Module_path_call, "create_dir", "qual:fs", 0); (Module_path_call, "write", "qual:fs", 0);
        (Module_path_call, "write", "qual:fs", 0); (Type_path_call, "start", "qual:MockServer", 0); (Module_path_call, "create_dir", "qual:fs", 0);
        (Module_path_call, "write", "qual:fs", 0); (Free_call, "git", "ctx:stmt", 0); (Free_call, "git", "ctx:stmt", 0);
        (Free_call, "git", "ctx:stmt", 0); (Module_path_call, "write", "qual:fs", 0); (Module_path_call, "to_string", "qual:serde_json", 0);
        (Module_path_call, "to_string", "qual:serde_json", 0); (Module_path_call, "write", "qual:fs", 0); (Module_path_call, "write", "qual:fs", 0);
        (Module_path_call, "write_chatgpt_auth", "qual:app_test_support", 0); (Type_path_call, "new", "qual:app_test_support::ChatGptAuthFixture", 0); (Module_path_call, "cargo_bin", "qual:codex_utils_cargo_bin", 0);
        (Type_path_call, "new", "qual:Command", 0); (Module_path_call, "vars", "qual:std::env", 0); (Module_path_call, "create_dir_all", "qual:fs", 1);
        (Module_path_call, "symlink", "qual:std::os::unix::fs", 1); (Module_path_call, "hard_link", "qual:fs", 1); (Module_path_call, "copy_executable", "qual:codex_utils_cargo_bin", 1);
        (Module_path_call, "create_dir", "qual:fs", 1); (Module_path_call, "write", "qual:fs", 1); (Type_path_call, "new", "qual:Command", 1);
        (Type_path_call, "default", "qual:codex_core::config::ConfigBuilder", 0); (Type_path_call, "new", "qual:Vec", 0); (Module_path_call, "write", "qual:fs", 2);
        (Free_call, "git", "ctx:stmt", 2); (Module_path_call, "write", "qual:fs", 2); (Module_path_call, "unbounded_channel", "qual:tokio::sync::mpsc", 1);
        (Type_path_call, "given", "qual:Mock", 1); (Module_path_call, "path", "qual:wiremock::matchers", 1); (Type_path_call, "new", "qual:ResponseTemplate", 2);
        (Type_path_call, "given", "qual:Mock", 1); (Module_path_call, "method", "qual:wiremock::matchers", 1); (Module_path_call, "path", "qual:wiremock::matchers", 1);
        (Type_path_call, "new", "qual:ResponseTemplate", 1); (Module_path_call, "unbounded_channel", "qual:tokio::sync::mpsc", 1); (Module_path_call, "create_final_assistant_message_sse_response", "qual:app_test_support", 1);
        (Type_path_call, "given", "qual:Mock", 1); (Module_path_call, "method", "qual:wiremock::matchers", 1); (Module_path_call, "path", "qual:wiremock::matchers", 1);
        (Free_call, "git", "ctx:bind", 3); (Type_path_call, "new", "qual:Path", 4); (Free_call, "git", "ctx:bind", 3);
        (Type_path_call, "new", "qual:Path", 3); (Module_path_call, "from_slice", "qual:serde_json", 3); (Module_path_call, "read", "qual:fs", 3);
        (Type_path_call, "new", "qual:Path", 3); (Type_path_call, "new", "qual:ResponseTemplate", 2); (Module_path_call, "tempdir", "qual:tempfile", 3);
        (Type_path_call, "new_for_testing", "qual:codex_state::SqliteConfig", 3); (Module_path_call, "write", "qual:fs", 3); (Module_path_call, "create_dir", "qual:fs", 3);
        (Free_call, "rejected_start", "ctx:bind", 3); (Module_path_call, "to_string", "qual:serde_json", 2); (Free_call, "rejected_start", "ctx:stmt", 2);
        (Type_path_call, "new_for_testing", "qual:codex_state::SqliteConfig", 1); (Module_path_call, "create_dir_all", "qual:fs", 2); (Module_path_call, "write", "qual:fs", 2);
        (Module_path_call, "spawn_pty_process", "qual:codex_utils_pty", 1); (Type_path_call, "new", "qual:String", 1); (Type_path_call, "default", "qual:TerminalQueries", 1);
        (Module_path_call, "timeout", "qual:tokio::time", 1); (Type_path_call, "from_secs", "qual:Duration", 1); (Module_path_call, "from_slice", "qual:serde_json", 5);
        (Type_path_call, "from_utf8_lossy", "qual:String", 5); (Module_path_call, "timeout", "qual:tokio::time", 2); (Type_path_call, "from_secs", "qual:Duration", 2);
        (Module_path_call, "timeout", "qual:tokio::time", 2); (Type_path_call, "from_secs", "qual:Duration", 2); (Type_path_call, "from_string", "qual:codex_protocol::ThreadId", 3);
        (Module_path_call, "find_thread_name_by_id", "qual:codex_rollout", 4); (Type_path_call, "from_utf8_lossy", "qual:String", 6); (Module_path_call, "sleep", "qual:tokio::time", 5);
        (Type_path_call, "from_millis", "qual:Duration", 5); (Module_path_call, "timeout", "qual:tokio::time", 2); (Type_path_call, "from_secs", "qual:Duration", 2);
        (Type_path_call, "from_utf8_lossy", "qual:String", 4); (Module_path_call, "read", "qual:fs", 3); (Type_path_call, "now", "qual:Instant", 3);
        (Type_path_call, "from_secs", "qual:Duration", 4); (Type_path_call, "from_secs", "qual:Duration", 4); (Module_path_call, "timeout", "qual:tokio::time", 3);
        (Module_path_call, "from_slice", "qual:serde_json", 7); (Type_path_call, "from_utf8_lossy", "qual:String", 7); (Type_path_call, "from_secs", "qual:Duration", 4);
        (Module_path_call, "stderr", "qual:std::io", 2); (Module_path_call, "timeout", "qual:tokio::time", 4); (Type_path_call, "from_secs", "qual:Duration", 4);
        (Type_path_call, "from_utf8_lossy", "qual:String", 6); (Module_path_call, "timeout", "qual:tokio::time", 1); (Type_path_call, "from_secs", "qual:Duration", 1);
        (Module_path_call, "timeout", "qual:tokio::time", 1); (Type_path_call, "from_secs", "qual:Duration", 1); (Type_path_call, "from_utf8_lossy", "qual:String", 3);
        (Module_path_call, "from", "qual:i32", 1); (Module_path_call, "from_slice", "qual:serde_json+turbofish", 1); (Type_path_call, "from", "qual:HashMap", 2);
        (Module_path_call, "is_elevated", "qual:codex_app_server_daemon", 2); (Free_call, "git", "ctx:arg", 1); (Type_path_call, "new", "qual:Path", 1);
        (Type_path_call, "new_for_testing", "qual:codex_state::SqliteConfig", 2); (Type_path_call, "from_absolute_path", "qual:codex_utils_absolute_path::AbsolutePathBuf", 2); (Module_path_call, "query", "qual:sqlx", 2);
        (Module_path_call, "read_to_string", "qual:fs", 2); (Module_path_call, "write", "qual:fs", 2); (Module_path_call, "remove_file", "qual:fs", 3);
        (Type_path_call, "given", "qual:Mock", 2); (Module_path_call, "path", "qual:wiremock::matchers", 2); (Type_path_call, "new", "qual:ResponseTemplate", 2);
        (Module_path_call, "to_string", "qual:serde_json", 5); (Module_path_call, "project_trust_key", "qual:codex_config::loader", 5); (Type_path_call, "new", "qual:Path", 5);
        (Free_call, "git", "ctx:bind", 2); (Free_call, "rejected_start", "ctx:stmt", 2); (Free_call, "git", "ctx:arg", 2);
        (Module_path_call, "remove_file", "qual:fs", 3); (Type_path_call, "given", "qual:Mock", 2); (Module_path_call, "path", "qual:wiremock::matchers", 2);
        (Type_path_call, "new", "qual:ResponseTemplate", 2); (Module_path_call, "to_string", "qual:serde_json", 5); (Module_path_call, "project_trust_key", "qual:codex_config::loader", 5);
        (Free_call, "rejected_start", "ctx:bind", 2); (Free_call, "git", "ctx:bind", 2); (Free_call, "git", "ctx:bind", 2);
        (Type_path_call, "new", "qual:Path", 2); (Type_path_call, "new", "qual:Path", 2); (Module_path_call, "write", "qual:fs", 2);
        (Module_path_call, "remove_file", "qual:fs", 3); (Module_path_call, "write", "qual:fs", 0); (Free_call, "git", "ctx:stmt", 0);
        (Module_path_call, "write", "qual:fs", 0); (Free_call, "git", "ctx:bind", 0); (Free_call, "rejected_start", "ctx:bind", 0);
        (Free_call, "git", "ctx:bind", 0); (Type_path_call, "new", "qual:Path", 0)];
    hc "cli/tests/worktree.rs" "drop" 279 false [];

    (* exec/tests/event_processor_with_json_output.rs *)
    hc "exec/tests/event_processor_with_json_output.rs" "final_answer_events" 1596 false
      [(Type_path_call, "default", "qual:Usage", 1)];
    hc "exec/tests/event_processor_with_json_output.rs" "check_streamed_final_message" 1831 false
      [(Type_path_call, "new", "qual:EventProcessorWithJsonOutput", 0); (Type_path_call, "new", "qual:ItemCompletedNotification", 0); (Type_path_call, "default", "qual:Usage", 2)];

    (* exec/tests/suite/approval_policy.rs *)
    hc "exec/tests/suite/approval_policy.rs" "run_exec_with_config" 7 true
      [(Free_call, "test_codex_exec", "ctx:bind", 0); (Module_path_call, "write", "qual:std::fs", 0); (Module_path_call, "start_mock_server", "qual:responses", 0);
        (Module_path_call, "sse", "qual:responses", 0); (Module_path_call, "ev_response_created", "qual:responses", 0); (Module_path_call, "ev_assistant_message", "qual:responses", 0);
        (Module_path_call, "ev_completed", "qual:responses", 0); (Module_path_call, "mount_sse_once", "qual:responses", 0); (Type_path_call, "from_utf8", "qual:String", 0)];
    hc "exec/tests/suite/approval_policy.rs" "run_exec_with_auto_review_config" 34 true
      [(Free_call, "run_exec_with_config", "ctx:bind", 0)];

    (* exec/tests/suite/completion_backfill_tests.rs *)
    hc "exec/tests/suite/completion_backfill_tests.rs" "body_contains" 17 false
      [(Module_path_call, "from_utf8", "qual:std::str", 0)];

    (* exec/tests/suite/daybreak.rs *)
    hc "exec/tests/suite/daybreak.rs" "started_thread" 9 false
      [(Type_path_call, "from_utf8_lossy", "qual:String", 0); (Type_path_call, "from_utf8", "qual:String", 0); (Module_path_call, "from_str", "qual:serde_json+turbofish", 0)];
    hc "exec/tests/suite/daybreak.rs" "configured_daybreak_exec" 225 true
      [(Free_call, "test_codex_exec", "ctx:bind", 0); (Module_path_call, "start_mock_server", "qual:responses", 0); (Module_path_call, "write", "qual:std::fs", 0);
        (Module_path_call, "to_vec", "qual:serde_json", 0); (Module_path_call, "write", "qual:std::fs", 0); (Module_path_call, "to_vec", "qual:serde_json", 0);
        (Module_path_call, "write", "qual:std::fs", 0); (Type_path_call, "given", "qual:wiremock::Mock", 0); (Module_path_call, "method", "qual:wiremock::matchers", 0);
        (Module_path_call, "path", "qual:wiremock::matchers", 0); (Type_path_call, "new", "qual:wiremock::ResponseTemplate", 0); (Type_path_call, "given", "qual:wiremock::Mock", 0);
        (Module_path_call, "method", "qual:wiremock::matchers", 0); (Module_path_call, "path", "qual:wiremock::matchers", 0); (Type_path_call, "new", "qual:wiremock::ResponseTemplate", 0)];

    (* exec/tests/suite/ephemeral.rs *)
    hc "exec/tests/suite/ephemeral.rs" "exec_sse_response" 10 false
      [(Module_path_call, "sse", "qual:responses", 0); (Module_path_call, "ev_response_created", "qual:responses", 0); (Module_path_call, "ev_assistant_message", "qual:responses", 0);
        (Module_path_call, "ev_completed", "qual:responses", 0)];
    hc "exec/tests/suite/ephemeral.rs" "session_rollout_count" 18 false
      [(Type_path_call, "new", "qual:WalkDir", 0)];

    (* exec/tests/suite/resume.rs *)
    hc "exec/tests/suite/resume.rs" "find_session_file_containing_marker" 20 false
      [(Type_path_call, "new", "qual:WalkDir", 0); (Module_path_call, "read_to_string", "qual:std::fs", 1); (Module_path_call, "from_str", "qual:serde_json", 2)];
    hc "exec/tests/suite/resume.rs" "extract_conversation_id" 68 false
      [(Module_path_call, "read_to_string", "qual:std::fs", 0); (Module_path_call, "from_str", "qual:serde_json", 0)];
    hc "exec/tests/suite/resume.rs" "last_user_image_count" 80 false
      [(Module_path_call, "read_to_string", "qual:std::fs", 0); (Module_path_call, "from_str", "qual:serde_json", 1)];
    hc "exec/tests/suite/resume.rs" "exec_sse_response" 113 false
      [(Module_path_call, "sse", "qual:responses", 0); (Module_path_call, "ev_response_created", "qual:responses", 0); (Module_path_call, "ev_assistant_message", "qual:responses", 0);
        (Module_path_call, "ev_completed", "qual:responses", 0)];
    hc "exec/tests/suite/resume.rs" "mount_exec_responses" 123 true
      [(Module_path_call, "mount_sse_sequence", "qual:responses", 0)];

    (* exec/tests/suite/sandbox.rs *)
    hc "exec/tests/suite/sandbox.rs" "spawn_command_under_sandbox" 15 true
      [(Module_path_call, "find_codex_linux_sandbox_exe", "qual:core_test_support", 0); (Type_path_call, "new", "qual:io::Error", 0); (Free_call, "build_exec_request", "ctx:bind", 0);
        (Type_path_call, "from_abs_path", "qual:PathUri", 0); (Type_path_call, "other", "qual:io::Error", 0); (Type_path_call, "new", "qual:io::Error", 0);
        (Type_path_call, "new", "qual:tokio::process::Command", 0); (Type_path_call, "other", "qual:io::Error", 0); (Type_path_call, "null", "qual:Stdio", 2);
        (Type_path_call, "piped", "qual:Stdio", 2); (Type_path_call, "piped", "qual:Stdio", 2); (Type_path_call, "inherit", "qual:Stdio", 2);
        (Type_path_call, "inherit", "qual:Stdio", 2); (Type_path_call, "inherit", "qual:Stdio", 2)];
    hc "exec/tests/suite/sandbox.rs" "linux_sandbox_test_env" 101 true
      [(Type_path_call, "current_dir", "qual:AbsolutePathBuf", 0); (Type_path_call, "read_only", "qual:PermissionProfile", 0); (Free_call, "can_apply_linux_sandbox_policy", "ctx:cond", 0);
        (Type_path_call, "new", "qual:HashMap", 0); (Type_path_call, "new", "qual:HashMap", 1)];
    hc "exec/tests/suite/sandbox.rs" "can_apply_linux_sandbox_policy" 124 true
      [(Free_call, "spawn_command_under_sandbox", "ctx:bind", 0)];
    hc "exec/tests/suite/sandbox.rs" "unix_sock_body" 419 false
      [(Module_path_call, "socketpair", "qual:libc", 1); (Type_path_call, "last_os_error", "qual:io::Error", 1); (Module_path_call, "write", "qual:libc", 1);
        (Type_path_call, "last_os_error", "qual:io::Error", 1); (Module_path_call, "recvfrom", "qual:libc", 1); (Module_path_call, "null_mut", "qual:std::ptr", 1);
        (Module_path_call, "null_mut", "qual:std::ptr", 1); (Type_path_call, "last_os_error", "qual:io::Error", 1); (Module_path_call, "socketpair", "qual:libc", 1);
        (Type_path_call, "last_os_error", "qual:io::Error", 1); (Module_path_call, "write", "qual:libc", 1); (Type_path_call, "last_os_error", "qual:io::Error", 1);
        (Module_path_call, "recv", "qual:libc", 1); (Type_path_call, "last_os_error", "qual:io::Error", 1); (Module_path_call, "close", "qual:libc", 1);
        (Module_path_call, "close", "qual:libc", 1); (Module_path_call, "close", "qual:libc", 1); (Module_path_call, "close", "qual:libc", 1)];
    hc "exec/tests/suite/sandbox.rs" "run_code_under_sandbox" 505 true
      [(Module_path_call, "var", "qual:std::env", 0); (Module_path_call, "current_exe", "qual:std::env", 1); (Module_path_call, "args", "qual:std::env", 1);
        (Type_path_call, "current_dir", "qual:AbsolutePathBuf", 1); (Free_call, "spawn_command_under_sandbox", "ctx:bind", 1); (Type_path_call, "from", "qual:HashMap", 1);
        (Free_call, "child_body", "ctx:stmt", 1)];

    (* exec/tests/suite/seatbelt.rs *)
    hc "exec/tests/suite/seatbelt.rs" "workspace_fixture" 122 false
      [(Type_path_call, "new", "qual:TempDir", 0); (Module_path_call, "create_dir", "qual:fs", 0); (Type_path_call, "from_absolute_path", "qual:AbsolutePathBuf", 0)];
    hc "exec/tests/suite/seatbelt.rs" "permission_profile" 133 false
      [(Type_path_call, "read_only", "qual:FileSystemSandboxPolicy", 0); (Type_path_call, "new", "qual:FileSystemSandboxEntry", 0); (Type_path_call, "new", "qual:FileSystemSandboxEntry", 0);
        (Type_path_call, "from_runtime_permissions", "qual:PermissionProfile", 0)];
    hc "exec/tests/suite/seatbelt.rs" "denied_glob_profile" 154 false
      [(Free_call, "permission_profile", "ctx:stmt", 0)];
    hc "exec/tests/suite/seatbelt.rs" "run_sandboxed_command" 164 true
      [(Free_call, "spawn_command_under_sandbox", "ctx:stmt", 0); (Type_path_call, "new", "qual:HashMap", 0)];
    hc "exec/tests/suite/seatbelt.rs" "run_path_command" 184 true
      [(Free_call, "run_sandboxed_command", "ctx:stmt", 0)];
    hc "exec/tests/suite/seatbelt.rs" "assert_denied_read" 198 true
      [(Free_call, "run_path_command", "ctx:bind", 0)];
    hc "exec/tests/suite/seatbelt.rs" "assert_file_contents" 212 false
      [(Module_path_call, "read_to_string", "qual:fs", 0)];
    hc "exec/tests/suite/seatbelt.rs" "run_shell_command" 216 true
      [(Free_call, "run_sandboxed_command", "ctx:stmt", 0)];
    hc "exec/tests/suite/seatbelt.rs" "run_after_policy_applied" 236 true
      [(Free_call, "spawn_command_under_sandbox", "ctx:bind", 0); (Type_path_call, "new", "qual:HashMap", 0); (Module_path_call, "timeout", "qual:tokio::time", 0);
        (Type_path_call, "from_secs", "qual:Duration", 0); (Module_path_call, "sleep", "qual:tokio::time", 2); (Type_path_call, "from_millis", "qual:Duration", 2);
        (Free_call, "setup", "ctx:stmt", 0); (Module_path_call, "write", "qual:fs", 0)];

    (* exec/tests/suite/server_error_exit.rs *)
    hc "exec/tests/suite/server_error_exit.rs" "command" 33 false
      [(Type_path_call, "new", "qual:tokio::process::Command", 0); (Type_path_call, "null", "qual:Stdio", 0); (Type_path_call, "null", "qual:Stdio", 1)];
    hc "exec/tests/suite/server_error_exit.rs" "check_sigterm_cleanup" 102 true
      [(Free_call, "test_codex_exec", "ctx:bind", 0); (Module_path_call, "start_mock_server", "qual:responses", 0); (Type_path_call, "new", "qual:Command", 0);
        (Type_path_call, "new", "qual:tokio::net::unix::pipe::OpenOptions", 0); (Module_path_call, "mount_sse_once", "qual:responses", 0); (Module_path_call, "sse", "qual:responses", 0);
        (Module_path_call, "ev_function_call", "qual:responses", 0); (Module_path_call, "ev_completed", "qual:responses", 0); (Type_path_call, "piped", "qual:Stdio", 0);
        (Type_path_call, "new", "qual:Command", 0); (Type_path_call, "now", "qual:tokio::time::Instant", 0); (Type_path_call, "from_secs", "qual:std::time::Duration", 0);
        (Free_call, "timeout_at", "ctx:arg", 0); (Free_call, "timeout_at", "ctx:arg", 0)];

    (* exec/tests/suite/worktree.rs *)
    hc "exec/tests/suite/worktree.rs" "git" 24 false
      [(Type_path_call, "new", "qual:Command", 0); (Type_path_call, "from_utf8_lossy", "qual:String", 0)];
    hc "exec/tests/suite/worktree.rs" "started_thread" 43 false
      [(Type_path_call, "from_utf8_lossy", "qual:String", 0); (Type_path_call, "from_utf8", "qual:String", 0)];
  ]


let live_helper_call_case_count =
  List.length live_helper_call_cases

let key file name line =
  file ^ "\t" ^ name ^ "\t" ^ string_of_int line

let row_keys =
  List.sort String.compare
    (List.map
       (fun c -> key c.hc_file c.hc_name c.hc_line)
       live_helper_call_cases)

let all_entries =
  List.concat_map (fun c -> c.hc_entries)
    live_helper_call_cases

let kind_count kind =
  List.length
    (List.filter (fun (k, _, _, _) -> k = kind)
       all_entries)

let kind_cases kind =
  List.length
    (List.filter
       (fun c ->
         List.exists (fun (k, _, _, _) -> k = kind)
           c.hc_entries)
       live_helper_call_cases)

let subject_count subject =
  List.length
    (List.filter
       (fun (_, s, _, _) -> s = subject)
       all_entries)

let detail_count detail =
  List.length
    (List.filter
       (fun (_, _, d, _) -> d = detail)
       all_entries)

let contains hay needle =
  let n = String.length needle in
  let rec go i =
    i + n <= String.length hay
    && (String.sub hay i n = needle || go (i + 1))
  in
  go 0

let detail_contains_count needle =
  List.length
    (List.filter
       (fun (_, _, d, _) -> contains d needle)
       all_entries)

let kind_detail_count kind detail =
  List.length
    (List.filter
       (fun (k, _, d, _) -> k = kind && d = detail)
       all_entries)

let kind_subject_count kind subject =
  List.length
    (List.filter
       (fun (k, s, _, _) -> k = kind && s = subject)
       all_entries)

let subject_detail_count subject detail =
  List.length
    (List.filter
       (fun (_, s, d, _) -> s = subject && d = detail)
       all_entries)

let distinct strings =
  List.length (List.sort_uniq String.compare strings)

let kind_distinct_subjects kind =
  distinct
    (List.filter_map
       (fun (k, s, _, _) ->
         if k = kind then Some s else None)
       all_entries)

let kind_distinct_details kind =
  distinct
    (List.filter_map
       (fun (k, _, d, _) ->
         if k = kind then Some d else None)
       all_entries)

let subject_counts =
  List.map
    (fun s -> (s, subject_count s))
    (List.sort_uniq String.compare
       (List.map (fun (_, s, _, _) -> s) all_entries))

let domain_entries domain =
  List.fold_left
    (fun acc c ->
      acc
      + if domain_of_file c.hc_file = domain then
          List.length c.hc_entries
        else 0)
    0 live_helper_call_cases

let domain_kind_count domain kind =
  List.fold_left
    (fun acc c ->
      acc
      + if domain_of_file c.hc_file = domain then
          List.length
            (List.filter
               (fun (k, _, _, _) -> k = kind)
               c.hc_entries)
        else 0)
    0 live_helper_call_cases

let domain_cases domain =
  List.length
    (List.filter
       (fun c ->
         domain_of_file c.hc_file = domain
         && c.hc_entries <> [])
       live_helper_call_cases)

let domain_rows domain =
  List.length
    (List.filter
       (fun c -> domain_of_file c.hc_file = domain)
       live_helper_call_cases)

let cases_with_kind_count n =
  List.length
    (List.filter
       (fun c ->
         c.hc_entries <> []
         && List.length
              (List.sort_uniq compare
                 (List.map (fun (k, _, _, _) -> k)
                    c.hc_entries))
            = n)
       live_helper_call_cases)

let live_helper_call_goldens_check () =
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
  let round42_keys =
    List.sort String.compare
      (List.map
         (fun c ->
           let open
             Codex_cli_live_test_helper_method_surface
           in
           key c.hm_file c.hm_name c.hm_line)
         Codex_cli_live_test_helper_method_surface
         .live_helper_method_cases)
  in
  [
    ( "141 helper rows, set equals round-20 Helper_fn \
       registry and round-42 rows",
      live_helper_call_case_count = 141
      && row_keys = registry_keys
      && row_keys = round42_keys );
    ( "row order and async flags agree with round 42, \
       55 async",
      List.length
        (List.filter (fun c -> c.hc_async)
           live_helper_call_cases)
      = 55
      && List.for_all2
           (fun c d ->
             let open
               Codex_cli_live_test_helper_method_surface
             in
             c.hc_file = d.hm_file && c.hc_name = d.hm_name
             && c.hc_line = d.hm_line
             && c.hc_async = d.hm_async)
           live_helper_call_cases
           Codex_cli_live_test_helper_method_surface
           .live_helper_method_cases );
    ( "842 entries in 133 helpers, 8 without",
      List.length all_entries = 842
      && List.length
           (List.filter
              (fun c -> c.hc_entries <> [])
              live_helper_call_cases)
         = 133
      && List.length
           (List.filter
              (fun c -> c.hc_entries = [])
              live_helper_call_cases)
         = 8 );
    ( "async-led: 54 of 55 async (564), 79 of 86 sync \
       (278) carry entries",
      List.length
        (List.filter
           (fun c -> c.hc_async && c.hc_entries <> [])
           live_helper_call_cases)
      = 54
      && List.length
           (List.filter
              (fun c ->
                (not c.hc_async) && c.hc_entries <> [])
              live_helper_call_cases)
         = 79
      && List.fold_left
           (fun acc c ->
             acc
             + if c.hc_async then
                 List.length c.hc_entries
               else 0)
           0 live_helper_call_cases
         = 564 );
    ( "623 integration, 138 exec, 48 support, 33 doctor \
       entries",
      domain_entries Integration_helper = 623
      && domain_entries Exec_helper = 138
      && domain_entries Support_helper = 48
      && domain_entries Doctor_helper = 33 );
    ( "95/32/9/5 rows, 87/32/9/5 helpers with entries \
       by domain",
      domain_rows Integration_helper = 95
      && domain_rows Exec_helper = 32
      && domain_rows Support_helper = 9
      && domain_rows Doctor_helper = 5
      && domain_cases Integration_helper = 87
      && domain_cases Exec_helper = 32
      && domain_cases Support_helper = 9
      && domain_cases Doctor_helper = 5 );
    ( "39 files define helpers, 38 carry entries",
      distinct
        (List.map (fun c -> c.hc_file)
           live_helper_call_cases)
      = 39
      && distinct
           (List.filter_map
              (fun c ->
                if c.hc_entries <> [] then Some c.hc_file
                else None)
              live_helper_call_cases)
         = 38 );
    ( "max 143 entries in one helper, two scenario \
       helpers hold 210",
      List.fold_left
        (fun acc c ->
          max acc (List.length c.hc_entries))
        0 live_helper_call_cases
      = 143
      && List.fold_left
           (fun acc c ->
             acc
             + if
                 c.hc_name = "worktree_start_and_fork"
                 || c.hc_name = "daemon_startup"
               then List.length c.hc_entries
               else 0)
           0 live_helper_call_cases
         = 210 );
    ( "Type_path_call 344 in 97, new 151, \
       from_utf8_lossy 38 all String",
      kind_count Type_path_call = 344
      && kind_cases Type_path_call = 97
      && kind_subject_count Type_path_call "new" = 151
      && subject_detail_count "new" "qual:TempDir" = 27
      && subject_detail_count "from_utf8_lossy"
           "qual:String"
         = 38
      && kind_distinct_subjects Type_path_call = 30
      && kind_distinct_details Type_path_call = 64 );
    ( "Module_path_call 323 in 87, write 63, \
       qual:std::fs 75",
      kind_count Module_path_call = 323
      && kind_cases Module_path_call = 87
      && kind_subject_count Module_path_call "write" = 63
      && subject_detail_count "write" "qual:std::fs" = 39
      && subject_detail_count "write" "qual:fs" = 22
      && detail_count "qual:std::fs" = 75
      && kind_distinct_subjects Module_path_call = 67
      && kind_distinct_details Module_path_call = 33 );
    ( "Free_call 173 in 61, method/path 18, ctx:arg 69",
      kind_count Free_call = 173
      && kind_cases Free_call = 61
      && kind_subject_count Free_call "method" = 18
      && kind_subject_count Free_call "path" = 18
      && kind_subject_count Free_call "header" = 16
      && kind_detail_count Free_call "ctx:arg" = 69
      && kind_detail_count Free_call "ctx:stmt" = 53
      && kind_detail_count Free_call "ctx:bind" = 40
      && kind_distinct_subjects Free_call = 51 );
    ( "Self_path_call 2: for_backend, with_scopes",
      kind_count Self_path_call = 2
      && kind_cases Self_path_call = 2
      && kind_subject_count Self_path_call "for_backend"
         = 1
      && kind_subject_count Self_path_call "with_scopes"
         = 1
      && subject_count "for_backend" = 2
      && detail_count "qual:Self" = 2 );
    ( "turbofish 3, all serde_json from_slice/from_str",
      detail_contains_count "+turbofish" = 3
      && detail_count "qual:serde_json+turbofish" = 3
      && detail_count "qual:serde_json" = 35 );
    ( "138 distinct subjects, 105 details, new 151, \
       write 63, cargo_bin 29",
      distinct (List.map (fun (_, s, _, _) -> s)
                  all_entries)
      = 138
      && distinct (List.map (fun (_, _, d, _) -> d)
                      all_entries)
         = 105
      && subject_count "new" = 151
      && subject_count "write" = 63
      && subject_count "cargo_bin" = 29
      && subject_count "from_secs" = 27
      && subject_count "given" = 25 );
    ( "54 singleton subjects, 18 subjects >= 10 hold \
       529 entries",
      List.length
        (List.filter (fun (_, n) -> n = 1) subject_counts)
      = 54
      && List.length
           (List.filter (fun (_, n) -> n >= 10)
              subject_counts)
         = 18
      && List.fold_left
           (fun acc (_, n) ->
             acc + if n >= 10 then n else 0)
           0 subject_counts
         = 529 );
    ( "recheck rounds 26/39: timeout 25 = 17 module + \
       8 free, path 25, method 22",
      subject_count "timeout" = 25
      && kind_subject_count Module_path_call "timeout"
         = 17
      && kind_subject_count Free_call "timeout" = 8
      && subject_count "path" = 25
      && subject_count "method" = 22
      && subject_count "git" = 14 );
    ( "depth 0 holds 558, depth >= 4 holds 43, max \
       depth 9",
      List.length
        (List.filter (fun (_, _, _, d) -> d = 0)
           all_entries)
      = 558
      && List.length
           (List.filter (fun (_, _, _, d) -> d >= 4)
              all_entries)
         = 43
      && List.fold_left
           (fun acc (_, _, _, d) -> max acc d)
           0 all_entries
         = 9 );
    ( "kinds per helper: 50 one, 52 two, 31 three, \
       none four",
      cases_with_kind_count 1 = 50
      && cases_with_kind_count 2 = 52
      && cases_with_kind_count 3 = 31
      && cases_with_kind_count 4 = 0 );
    ( "doctor module-led 17/12/4, exec type/module \
       60/60, Self integration-only",
      domain_kind_count Doctor_helper Module_path_call
      = 17
      && domain_kind_count Doctor_helper Type_path_call
         = 12
      && domain_kind_count Doctor_helper Free_call = 4
      && domain_kind_count Exec_helper Type_path_call
         = 60
      && domain_kind_count Exec_helper Module_path_call
         = 60
      && domain_kind_count Integration_helper
           Self_path_call
         = 2
      && domain_kind_count Support_helper Free_call = 8 );
  ]
