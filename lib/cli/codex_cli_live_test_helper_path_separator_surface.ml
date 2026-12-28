(* Cli completeness deepening round 68: live-test
   helper-body path-separator surface (2026-12-26;
   upstream 52baeae).

   Remaining untranscribed cli surface was 0; rounds
   20/22/24/26-67 transcribed the helper definitions,
   imports, attributes and helper-body async/time,
   filesystem, JSON, network, environment/
   configuration, process-launch, assertion/failure,
   text, collection/iterator, conversion/ownership,
   control-flow, macro-invocation, scalar-literal,
   binding, value-operator, projection, method-call,
   free/path-call, constructor/variant, borrow/
   reference, closure, aggregate, explicit-type,
   postfix-operator, named-entry, pattern, brace-block,
   bracket-group, string-escape, comment,
   trailing-comma, semicolon, colon, equals, pipe,
   ampersand, exclamation, angle-bracket, sigil,
   underscore, self/Self and mut surfaces, but no
   round registered the :: path separators the 141
   helper fns themselves spell in-body -- round 58
   entered the 302 single colons and counted the
   1,206 separators (2,412 colon characters) outside
   its taxonomy, leaving them with the call,
   constructor and type rounds, none of which enters
   every separator per helper.  This module
   transcribes that surface 1:1 per helper, in body
   order, over all 67 live-test .rs files (string/
   comment/raw-string aware, nested fn bodies
   excluded from their parent and counted in their
   own row, closure bodies included, signature paths
   outside the body never counted; fn census
   reconciles exactly 565 = 424 cases + 141 helpers,
   row set and order equal the round-20 Helper_fn
   set and the round-67 rows with async agreement;
   extractor validated against known totals ? 580,
   ! 464, & 495, | 317, < 68, > 127, # 32, @ 1, 79
   standalone underscores, 57 self, 10 Self and 123
   mut before use): 1,206 entries in 125 helpers,
   the other 16 spelling no :: in-body (12 sync,
   4 async -- the seatbelt runners and the auto-
   review exec runner, which drive imported free
   calls only).  Async-led by entries, sync-led by
   carriers: 51 of 55 async helpers carry 800
   entries against 74 of 86 sync carrying 406.
   Domains integration 849 entries in 83 helpers,
   exec 241/28, support 68/9, doctor 48/5 -- every
   support and doctor helper carries at least one;
   39 files define helpers, 38 carry entries (only
   app_server_daemon_windows, whose sole helper is
   a Drop impl, carries none); max 219 in
   worktree_start_and_fork, then 131 in
   daemon_startup and 68 in assert_pat_registry_
   reload -- the two scenario helpers hold 350 of
   the 1,206.  The subject is the segment left of
   the separator, the detail the segment right of
   it plus next:<the token form that follows that
   segment> (colon-colon, open-paren, bang,
   turbofish, group, fat-arrow, pipe, open-brace,
   comma, close-paren, semi, gt, lt, equals,
   close-brace, plus), the int is the brace depth
   of the separator inside the helper body (0 at
   body top level; struct and json! braces count,
   so it is syntactic nesting, not block nesting
   alone).  Head names and counts only, no fixture
   values.

   - Call_separator 666 in 119 helpers, the path-
     call spine: a lowercase final segment directly
     called.  Subjects fs 135 (std::fs and imported
     fs writes/reads), String 58, Command 46,
     serde_json 35, codex_utils_cargo_bin and
     Duration 33 each; details new 151, write 63,
     from_utf8_lossy 38, cargo_bin 28, from_secs
     27, given 25.  The 2 Self:: calls (for_backend,
     with_scopes) sit here, reproducing round 43's
     Self_path_call pair.
   - Module_separator 204 in 58 (right segment
     lowercase and itself followed by ::): subjects
     std 115 -- every std separator is a module
     separator -- tokio 38, wiremock 11; right
     segments fs 81, time 28, env and process 13
     each, matchers 11.  Type_separator 81 in 37
     (right segment capitalized, followed by ::):
     subjects assert_cmd 14, io 13, process 11;
     right segments Command 25, Error 11,
     SqliteConfig 5.  Together the 285 separators
     whose right segment continues the path.
   - Terminal_separator 104 in 36: the path ends
     without a call, macro or pattern -- a type,
     variant value, associated const or fn pointer
     handed onward.  Subjects anyhow 13 (the
     anyhow::Error turbofish argument, Error+next:gt
     11), libc 9, InitialDaemon 7,
     AuthCredentialsStoreMode and serde_json 6
     each; following forms close-paren 29, comma
     28, semi 13 (the in-body use declarations
     among them), gt 12, open-brace 7 (equality and
     for-loop block braces after a variant/const
     value, not struct literals), lt and equals 4
     each, pipe 4 (the wiremock::Request closure-
     parameter types), close-brace 2, plus 1 (the
     dyn AsyncRead bound).  The 4 libc::c_void
     terminals are the 2 *mut casts round 67
     entered plus their 2 *const twins.
   - Macro_separator 44 in 14: serde_json::json 14,
     anyhow ensure 8 and bail 6, tokio select 7 and
     try_join 1, insta 5 (assert_snapshot 3,
     with_settings and allow_duplicates 1 each),
     core_test_support skip macros 2,
     codex_utils_cargo_bin::find_resource 1.  No
     other qualified macro is spelled in-body.
   - Pattern_separator 41 in 8: a capitalized final
     segment closing a match arm (fat-arrow 28) or
     an alternation (pipe 13).  Subjects
     PatCredentialChange 19, WebSearchMode 8,
     InitialDaemon and QueueResponse 4 each,
     StdioPolicy, Self and BlockedPipe 2 each --
     seven enums are the whole pattern-path surface.
   - Turbofish_separator 35 in 10: collect 18, Ok
     11, from_slice, parse and from_str 2 each.
     Variant_call_separator 22 in 9: Value::Bool 5,
     ChildFds::Inherited 4, Message::Text 3,
     ThreadEvent variants 3, Value::String 2.
     Struct_separator 8 in 6: codex_utils_pty::
     TerminalSize 4, the UnixSocket, ThreadStart,
     AgentMessage and GlobPattern struct variants
     1 each.  Group_separator 1, the lone braced
     in-body import base64::{...} in daemon_startup;
     no glob ::* separator anywhere in-body.
   - 154 distinct subjects, fs 136 the mode, then
     std 115 and serde_json/String 61 each; 270
     distinct details, new+next:open-paren 151 the
     mode, then fs+next:colon-colon 81 and
     write+next:open-paren 63.  Brace depth 0 holds
     689 entries, 1 holds 256, 2 holds 136, 3 holds
     41, 4 holds 18, 5 holds 43, 6 holds 8, 7 holds
     7, 8 the deepest 8.  Kinds per helper: 41 carry
     one kind, 46 two, 14 three, 12 four, 6 five,
     3 six, and daemon_startup alone carries all
     ten (worktree_start_and_fork nine, missing only
     the group separator), 16 none.

   Outside the taxonomy, counted here: the 141
   bodies spell 1,206 :: separators outside strings
   and comments and every one is entered above; the
   889 maximal ident(::ident)+ chains hold 1,170 of
   them (2 segments 650, 3 segments 204, 4 segments
   29, 5 segments 5, 6 segments 1; 253 distinct
   chains, std::fs::write 39 the mode), the other
   36 being the 35 turbofish and 1 group separators
   that break a chain.  No crate::, super::, self::
   or leading-:: path and no qualified <Type>::
   separator occurs in-body; the only Self subjects
   are the 2 calls and 2 patterns above.  24 of the
   separators sit inside the 12 in-body use
   declarations round 57 counted by their item
   semicolons.  Recheck of rounds 43/58/65/66/67
   against this extractor (registered, earlier
   rounds not rewritten): the 1,206 separators plus
   round 58's 302 single colons reproduce its 2,714
   colon characters exactly; the 666 call separators
   plus the 4 path turbofish calls (from_slice and
   from_str, 2 each) give 670 lowercase path calls
   against round 43's 669 type/module/Self path
   calls, the one-call difference being a second
   serde_json::from_str turbofish call its extractor
   filed once -- registered as an extractor-boundary
   difference; the 11 Ok turbofish separators
   reproduce round 65's 11 Type_inference Ok entries
   (its prose 12 is a prose miscount, its golden
   subject total 15 = 11 type + 3 tuple + 1 variant
   stands); the 4 Self subjects reproduce round 66's
   2 Self_path_call and 2 Self_variant_pattern
   entries, its 6 Self struct literals spelling no
   separator; the row set, order and async flags
   reproduce round 67 exactly.  Extractor deviations
   found and fixed this round: pattern pipe first
   claimed the 4 wiremock::Request closure-parameter
   types until the wiremock subject was excluded,
   and struct brace first claimed the 7 equality/
   for-loop block braces until the preceding ==/in
   was required to file them terminal.  The path-
   separator layer is the unregistered surface:
   1,206 separators no round registered as a
   surface, in particular the terminal type/const
   endings and the seven-enum pattern discipline.
   Goldens cross-check the row set against the
   round-20 Helper_fn registry and the round-67
   rows (exact set and order equality on
   file/name/line, async agreement) and pin every
   kind, subject and shape, per-domain splits and
   depths.  Nothing here runs a test; live replay
   of the 424 stays with the differential loop.

   Reuse: ococ has no codex live-test surface;
   nothing carried verbatim per lion criterion, no
   link to ocaml_opencode_lib.  New-write share:
   100% (helper path-separator data is upstream
   semantics copied 1:1; head names and counts
   only, no fixture values). *)

type helper_path_separator_kind =
  | Call_separator
  | Module_separator
  | Type_separator
  | Terminal_separator
  | Macro_separator
  | Pattern_separator
  | Turbofish_separator
  | Variant_call_separator
  | Struct_separator
  | Group_separator

type helper_path_separator_domain =
  | Doctor_helper
  | Integration_helper
  | Exec_helper
  | Support_helper

type live_helper_path_separator_case = {
  hsep_file : string;
  hsep_name : string;
  hsep_line : int;
  hsep_async : bool;
  hsep_entries :
    (helper_path_separator_kind * string * string
     * int) list;
      (* kind, left segment, right segment plus
         following-token form, brace depth, in body
         order *)
}

let hsep file name line async_ entries =
  {
    hsep_file = file;
    hsep_name = name;
    hsep_line = line;
    hsep_async = async_;
    hsep_entries = entries;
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

let live_helper_path_separator_cases =
  [


    (* cli/tests/app_server.rs *)
    hsep "cli/tests/app_server.rs" "codex_command" 14 false
      [(Type_separator, "assert_cmd", "Command+next:colon-colon", 0);
       (Call_separator, "Command", "new+next:open-paren", 0);
       (Call_separator, "codex_utils_cargo_bin", "cargo_bin+next:open-paren", 0)];

    (* cli/tests/app_server_daemon/package.rs *)
    hsep "cli/tests/app_server_daemon/package.rs" "packaged_daemon_launch" 21 false
      [(Call_separator, "TestDaemon", "new+next:open-paren", 0);
       (Terminal_separator, "InitialDaemon", "Missing+next:open-brace", 0);
       (Module_separator, "std", "fs+next:colon-colon", 1);
       (Call_separator, "fs", "create_dir_all+next:open-paren", 1);
       (Module_separator, "std", "fs+next:colon-colon", 0);
       (Call_separator, "fs", "hard_link+next:open-paren", 0);
       (Call_separator, "codex_utils_cargo_bin", "write_executable+next:open-paren", 1);
       (Module_separator, "std", "env+next:colon-colon", 0);
       (Module_separator, "env", "consts+next:colon-colon", 0);
       (Terminal_separator, "consts", "ARCH+next:comma", 0);
       (Module_separator, "std", "fs+next:colon-colon", 0); (Call_separator, "fs", "write+next:open-paren", 0);
       (Call_separator, "serde_json", "to_vec+next:open-paren", 0);
       (Macro_separator, "serde_json", "json+next:bang", 0);
       (Terminal_separator, "InitialDaemon", "Missing+next:open-brace", 0);
       (Module_separator, "std", "fs+next:colon-colon", 1);
       (Call_separator, "fs", "remove_file+next:open-paren", 1);
       (Module_separator, "std", "os+next:colon-colon", 1);
       (Module_separator, "os", "unix+next:colon-colon", 1);
       (Module_separator, "unix", "fs+next:colon-colon", 1);
       (Call_separator, "fs", "symlink+next:open-paren", 1);
       (Terminal_separator, "InitialDaemon", "Missing+next:open-brace", 0);
       (Module_separator, "std", "fs+next:colon-colon", 1);
       (Call_separator, "fs", "remove_file+next:open-paren", 1);
       (Module_separator, "std", "fs+next:colon-colon", 3); (Call_separator, "fs", "write+next:open-paren", 3);
       (Module_separator, "std", "fs+next:colon-colon", 0); (Call_separator, "fs", "write+next:open-paren", 0);
       (Call_separator, "String", "from_utf8_lossy+next:open-paren", 0);
       (Call_separator, "String", "from_utf8_lossy+next:open-paren", 0);
       (Terminal_separator, "InitialDaemon", "Missing+next:close-paren", 0);
       (Call_separator, "serde_json", "from_slice+next:open-paren", 0);
       (Pattern_separator, "InitialDaemon", "Missing+next:fat-arrow", 1);
       (Pattern_separator, "InitialDaemon", "Legacy+next:fat-arrow", 1);
       (Pattern_separator, "InitialDaemon", "Missing+next:fat-arrow", 1);
       (Pattern_separator, "InitialDaemon", "Legacy+next:fat-arrow", 1);
       (Module_separator, "std", "fs+next:colon-colon", 1); (Call_separator, "fs", "read+next:open-paren", 1);
       (Call_separator, "String", "from_utf8_lossy+next:open-paren", 1);
       (Terminal_separator, "InitialDaemon", "Legacy+next:open-brace", 1);
       (Module_separator, "std", "fs+next:colon-colon", 1);
       (Call_separator, "fs", "remove_file+next:open-paren", 1);
       (Terminal_separator, "InitialDaemon", "Legacy+next:open-brace", 1);
       (Call_separator, "codex_utils_cargo_bin", "write_executable+next:open-paren", 1);
       (Call_separator, "String", "from_utf8_lossy+next:open-paren", 1);
       (Call_separator, "serde_json", "from_slice+next:open-paren", 1);
       (Module_separator, "std", "fs+next:colon-colon", 1); (Call_separator, "fs", "read+next:open-paren", 1);
       (Module_separator, "std", "fs+next:colon-colon", 1); (Call_separator, "fs", "read+next:open-paren", 1);
       (Terminal_separator, "InitialDaemon", "Missing+next:open-brace", 1);
       (Module_separator, "std", "fs+next:colon-colon", 2); (Call_separator, "fs", "read+next:open-paren", 2)];

    (* cli/tests/app_server_daemon/support.rs *)
    hsep "cli/tests/app_server_daemon/support.rs" "new" 24 false
      [(Type_separator, "tempfile", "Builder+next:colon-colon", 0);
       (Call_separator, "Builder", "new+next:open-paren", 0);
       (Call_separator, "codex_utils_cargo_bin", "cargo_bin+next:open-paren", 0);
       (Module_separator, "std", "fs+next:colon-colon", 0);
       (Call_separator, "fs", "canonicalize+next:open-paren", 0);
       (Module_separator, "std", "env+next:colon-colon", 1);
       (Module_separator, "env", "consts+next:colon-colon", 1);
       (Terminal_separator, "consts", "ARCH+next:close-paren", 1);
       (Module_separator, "std", "env+next:colon-colon", 1);
       (Module_separator, "env", "consts+next:colon-colon", 1);
       (Terminal_separator, "consts", "ARCH+next:close-paren", 1);
       (Module_separator, "std", "fs+next:colon-colon", 0);
       (Call_separator, "fs", "create_dir_all+next:open-paren", 0);
       (Call_separator, "Command", "new+next:open-paren", 1);
       (Module_separator, "std", "fs+next:colon-colon", 0);
       (Call_separator, "fs", "hard_link+next:open-paren", 0);
       (Module_separator, "std", "fs+next:colon-colon", 0); (Call_separator, "fs", "write+next:open-paren", 0);
       (Module_separator, "std", "os+next:colon-colon", 0);
       (Module_separator, "os", "unix+next:colon-colon", 0);
       (Module_separator, "unix", "fs+next:colon-colon", 0);
       (Call_separator, "fs", "symlink+next:open-paren", 0);
       (Call_separator, "PathBuf", "from+next:open-paren", 0);
       (Module_separator, "std", "fs+next:colon-colon", 0);
       (Call_separator, "fs", "create_dir+next:open-paren", 0);
       (Module_separator, "std", "fs+next:colon-colon", 0); (Call_separator, "fs", "write+next:open-paren", 0)];
    hsep "cli/tests/app_server_daemon/support.rs" "command" 75 false
      [(Call_separator, "Command", "new+next:open-paren", 0)];
    hsep "cli/tests/app_server_daemon/support.rs" "lifecycle" 81 false
      [(Call_separator, "String", "from_utf8_lossy+next:open-paren", 0);
       (Call_separator, "serde_json", "from_slice+next:open-paren", 0)];
    hsep "cli/tests/app_server_daemon/support.rs" "pid" 94 false
      [(Module_separator, "std", "fs+next:colon-colon", 0); (Call_separator, "fs", "read+next:open-paren", 0);
       (Module_separator, "serde_json", "from_slice+next:colon-colon", 0);
       (Turbofish_separator, "from_slice", "<+next:turbofish", 0)];
    hsep "cli/tests/app_server_daemon/support.rs" "drop" 104 false
      [(Terminal_separator, "libc", "SIGTERM+next:close-paren", 1)];
    hsep "cli/tests/app_server_daemon/support.rs" "signal" 116 false
      [(Module_separator, "libc", "pid_t+next:colon-colon", 0);
       (Call_separator, "pid_t", "try_from+next:open-paren", 0);
       (Call_separator, "libc", "kill+next:open-paren", 1);
       (Module_separator, "std", "io+next:colon-colon", 0);
       (Type_separator, "io", "Error+next:colon-colon", 0);
       (Call_separator, "Error", "last_os_error+next:open-paren", 0)];
    hsep "cli/tests/app_server_daemon/support.rs" "wait_for_exit" 126 false
      [(Call_separator, "Instant", "now+next:open-paren", 0);
       (Call_separator, "Duration", "from_secs+next:open-paren", 0);
       (Call_separator, "Command", "new+next:open-paren", 1);
       (Call_separator, "String", "from_utf8_lossy+next:open-paren", 1);
       (Call_separator, "Instant", "now+next:open-paren", 1);
       (Module_separator, "std", "thread+next:colon-colon", 1);
       (Call_separator, "thread", "sleep+next:open-paren", 1);
       (Call_separator, "Duration", "from_millis+next:open-paren", 1)];

    (* cli/tests/app_server_daemon_windows.rs *)
    hsep "cli/tests/app_server_daemon_windows.rs" "drop" 56 false
      [];

    (* cli/tests/cloud_config.rs *)
    hsep "cli/tests/cloud_config.rs" "for_backend" 59 true
      [(Call_separator, "MockServer", "start+next:open-paren", 0);
       (Call_separator, "TempDir", "new+next:open-paren", 0);
       (Module_separator, "std", "fs+next:colon-colon", 0); (Call_separator, "fs", "write+next:open-paren", 0);
       (Call_separator, "AbsolutePathBuf", "from_absolute_path+next:open-paren", 0);
       (Call_separator, "Vec", "new+next:open-paren", 0);
       (Call_separator, "ConfigLoadOptions", "default+next:open-paren", 0);
       (Terminal_separator, "AuthCredentialsStoreMode", "File+next:close-paren", 0);
       (Call_separator, "ChatGptAuthFixture", "new+next:open-paren", 0);
       (Terminal_separator, "AuthCredentialsStoreMode", "File+next:comma", 0)];
    hsep "cli/tests/cloud_config.rs" "new" 105 true
      [(Call_separator, "Self", "for_backend+next:open-paren", 0);
       (Call_separator, "Mock", "given+next:open-paren", 0);
       (Call_separator, "ResponseTemplate", "new+next:open-paren", 0)];
    hsep "cli/tests/cloud_config.rs" "command" 142 false
      [(Call_separator, "Command", "new+next:open-paren", 0);
       (Call_separator, "codex_utils_cargo_bin", "cargo_bin+next:open-paren", 0)];
    hsep "cli/tests/cloud_config.rs" "output" 160 true
      [(Call_separator, "String", "from_utf8_lossy+next:open-paren", 0);
       (Call_separator, "String", "from_utf8_lossy+next:open-paren", 0)];
    hsep "cli/tests/cloud_config.rs" "assert_user_config_unchanged" 173 false
      [(Module_separator, "std", "fs+next:colon-colon", 0);
       (Call_separator, "fs", "read_to_string+next:open-paren", 0)];
    hsep "cli/tests/cloud_config.rs" "mock_startup_bundle" 475 true
      [(Call_separator, "Mock", "given+next:open-paren", 0);
       (Call_separator, "ResponseTemplate", "new+next:open-paren", 0)];
    hsep "cli/tests/cloud_config.rs" "successful_json" 535 true
      [(Call_separator, "serde_json", "from_slice+next:open-paren", 0)];
    hsep "cli/tests/cloud_config.rs" "check_registration" 764 true
      [(Call_separator, "CloudManagedConfigFixture", "for_backend+next:open-paren", 0);
       (Call_separator, "Mock", "given+next:open-paren", 0);
       (Call_separator, "ResponseTemplate", "new+next:open-paren", 0);
       (Module_separator, "std", "fs+next:colon-colon", 0); (Call_separator, "fs", "write+next:open-paren", 0);
       (Call_separator, "Duration", "from_secs+next:open-paren", 0);
       (Call_separator, "String", "from_utf8_lossy+next:open-paren", 0)];

    (* cli/tests/common/remote_exec.rs *)
    hsep "cli/tests/common/remote_exec.rs" "start" 38 true
      [(Call_separator, "responses", "start_mock_server+next:open-paren", 0);
       (Call_separator, "Mock", "given+next:open-paren", 0);
       (Call_separator, "responses", "sse_response+next:open-paren", 0);
       (Call_separator, "MockResponsesConfig", "new+next:open-paren", 0);
       (Call_separator, "TestAppServer", "builder+next:open-paren", 0);
       (Call_separator, "codex_app_server", "app_server_control_socket_path+next:open-paren", 0);
       (Call_separator, "Duration", "from_secs+next:open-paren", 0);
       (Module_separator, "tokio", "time+next:colon-colon", 2);
       (Call_separator, "time", "sleep+next:open-paren", 2);
       (Call_separator, "Duration", "from_millis+next:open-paren", 2);
       (Variant_call_separator, "anyhow", "Ok+next:open-paren", 1);
       (Call_separator, "RemoteAppServerClient", "connect+next:open-paren", 0);
       (Struct_separator, "RemoteAppServerEndpoint", "UnixSocket+next:open-brace", 1);
       (Call_separator, "Vec", "new+next:open-paren", 1);
       (Struct_separator, "ClientRequest", "ThreadStart+next:open-brace", 0);
       (Variant_call_separator, "RequestId", "Integer+next:open-paren", 1);
       (Call_separator, "ThreadStartParams", "default+next:open-paren", 1);
       (Call_separator, "TempDir", "new+next:open-paren", 1)];
    hsep "cli/tests/common/remote_exec.rs" "caller_command" 109 false
      [(Call_separator, "Command", "new+next:open-paren", 0)];

    (* cli/tests/daemon_startup.rs *)
    hsep "cli/tests/daemon_startup.rs" "check_terminal_resume_procfs" 16 false
      [(Module_separator, "std", "path+next:colon-colon", 0);
       (Type_separator, "path", "PathBuf+next:colon-colon", 0);
       (Call_separator, "PathBuf", "from+next:open-paren", 0);
       (Call_separator, "fs", "read_link+next:open-paren", 0);
       (Call_separator, "fs", "read_link+next:open-paren", 0);
       (Call_separator, "fs", "read+next:open-paren", 0)];
    hsep "cli/tests/daemon_startup.rs" "daemon_startup" 241 true
      [(Call_separator, "codex_app_server_daemon", "is_elevated+next:open-paren", 0);
       (Call_separator, "codex_utils_cargo_bin", "cargo_bin+next:open-paren", 0);
       (Call_separator, "tempfile", "tempdir+next:open-paren", 0);
       (Type_separator, "tempfile", "Builder+next:colon-colon", 0);
       (Call_separator, "Builder", "new+next:open-paren", 0);
       (Call_separator, "tempfile", "tempdir+next:open-paren", 0);
       (Macro_separator, "anyhow", "ensure+next:bang", 0);
       (Call_separator, "Command", "new+next:open-paren", 0);
       (Call_separator, "fs", "create_dir+next:open-paren", 1);
       (Call_separator, "fs", "write+next:open-paren", 1);
       (Call_separator, "app_test_support", "create_mock_responses_server_sequence_unchecked+next:open-paren", 1);
       (Call_separator, "app_test_support", "create_final_assistant_message_sse_response+next:open-paren", 1);
       (Call_separator, "app_test_support", "create_final_assistant_message_sse_response+next:open-paren", 1);
       (Call_separator, "fs", "write+next:open-paren", 0);
       (Call_separator, "String", "new+next:open-paren", 1);
       (Call_separator, "serde_json", "to_string+next:open-paren", 0);
       (Call_separator, "fs", "write+next:open-paren", 1);
       (Module_separator, "std", "env+next:colon-colon", 0);
       (Call_separator, "env", "vars+next:open-paren", 0);
       (Turbofish_separator, "collect", "<+next:turbofish", 0);
       (Module_separator, "std", "collections+next:colon-colon", 0);
       (Terminal_separator, "collections", "HashMap+next:lt", 0);
       (Call_separator, "tempfile", "tempdir+next:open-paren", 0);
       (Module_separator, "std", "os+next:colon-colon", 1);
       (Module_separator, "os", "unix+next:colon-colon", 1);
       (Module_separator, "unix", "fs+next:colon-colon", 1);
       (Call_separator, "fs", "symlink+next:open-paren", 1);
       (Call_separator, "VecDeque", "new+next:open-paren", 0);
       (Call_separator, "fs", "create_dir_all+next:open-paren", 1);
       (Module_separator, "std", "os+next:colon-colon", 1);
       (Module_separator, "os", "unix+next:colon-colon", 1);
       (Module_separator, "unix", "fs+next:colon-colon", 1);
       (Call_separator, "fs", "symlink+next:open-paren", 1);
       (Call_separator, "fs", "hard_link+next:open-paren", 1);
       (Call_separator, "codex_utils_cargo_bin", "copy_executable+next:open-paren", 1);
       (Call_separator, "codex_uds", "prepare_private_socket_directory+next:open-paren", 2);
       (Call_separator, "fs", "write+next:open-paren", 2);
       (Call_separator, "Command", "new+next:open-paren", 2);
       (Call_separator, "String", "from_utf8_lossy+next:open-paren", 2);
       (Call_separator, "fs", "read+next:open-paren", 2);
       (Type_separator, "codex_state", "SqliteConfig+next:colon-colon", 3);
       (Call_separator, "SqliteConfig", "new_for_testing+next:open-paren", 3);
       (Call_separator, "fs", "write+next:open-paren", 3);
       (Terminal_separator, "str", "to_owned+next:close-paren", 2);
       (Terminal_separator, "str", "to_owned+next:close-paren", 2);
       (Terminal_separator, "String", "from+next:close-paren", 2);
       (Call_separator, "fs", "create_dir_all+next:open-paren", 3);
       (Macro_separator, "serde_json", "json+next:bang", 3);
       (Macro_separator, "serde_json", "json+next:bang", 3);
       (Call_separator, "fs", "write+next:open-paren", 3);
       (Module_separator, "std", "env+next:colon-colon", 2);
       (Call_separator, "env", "current_exe+next:open-paren", 2);
       (Call_separator, "codex_utils_pty", "spawn_pty_process+next:open-paren", 1);
       (Struct_separator, "codex_utils_pty", "TerminalSize+next:open-brace", 1);
       (Type_separator, "codex_utils_pty", "ChildFds+next:colon-colon", 1);
       (Variant_call_separator, "ChildFds", "Inherited+next:open-paren", 1);
       (Call_separator, "String", "new+next:open-paren", 1);
       (Call_separator, "String", "new+next:open-paren", 1);
       (Type_separator, "vt100", "Parser+next:colon-colon", 1);
       (Call_separator, "Parser", "new+next:open-paren", 1);
       (Call_separator, "Duration", "from_secs+next:open-paren", 1);
       (Module_separator, "tokio", "time+next:colon-colon", 1);
       (Call_separator, "time", "timeout+next:open-paren", 1);
       (Macro_separator, "tokio", "select+next:bang", 3);
       (Module_separator, "tokio", "time+next:colon-colon", 4);
       (Call_separator, "time", "sleep+next:open-paren", 4);
       (Call_separator, "Duration", "from_millis+next:open-paren", 4);
       (Call_separator, "String", "from_utf8_lossy+next:open-paren", 3);
       (Type_separator, "codex_protocol", "ThreadId+next:colon-colon", 5);
       (Call_separator, "ThreadId", "from_string+next:open-paren", 5);
       (Call_separator, "fs", "read+next:open-paren", 6); (Call_separator, "fs", "read+next:open-paren", 5);
       (Call_separator, "fs", "read+next:open-paren", 5);
       (Terminal_separator, "serde_json", "Value+next:equals", 5);
       (Call_separator, "serde_json", "from_slice+next:open-paren", 5);
       (Call_separator, "fs", "read+next:open-paren", 5);
       (Module_separator, "tokio", "process+next:colon-colon", 5);
       (Type_separator, "process", "Command+next:colon-colon", 5);
       (Call_separator, "Command", "new+next:open-paren", 5);
       (Call_separator, "String", "from_utf8_lossy+next:open-paren", 5);
       (Call_separator, "fs", "read_to_string+next:open-paren", 5);
       (Terminal_separator, "str", "trim_end+next:close-paren", 5);
       (Turbofish_separator, "collect", "<+next:turbofish", 5);
       (Macro_separator, "codex_utils_cargo_bin", "find_resource+next:bang", 5);
       (Macro_separator, "insta", "with_settings+next:bang", 5);
       (Macro_separator, "insta", "assert_snapshot+next:bang", 6);
       (Call_separator, "fs", "read+next:open-paren", 5);
       (Terminal_separator, "serde_json", "Value+next:equals", 7);
       (Call_separator, "serde_json", "from_slice+next:open-paren", 7);
       (Call_separator, "fs", "read+next:open-paren", 7); (Macro_separator, "serde_json", "json+next:bang", 7);
       (Group_separator, "base64", "{+next:group", 5);
       (Module_separator, "engine", "general_purpose+next:colon-colon", 6);
       (Terminal_separator, "general_purpose", "STANDARD+next:close-brace", 6);
       (Terminal_separator, "sha2", "Digest+next:semi", 5);
       (Type_separator, "codex_protocol", "ThreadId+next:colon-colon", 5);
       (Call_separator, "ThreadId", "from_string+next:open-paren", 5);
       (Type_separator, "sha2", "Sha256+next:colon-colon", 8);
       (Call_separator, "Sha256", "digest+next:open-paren", 8);
       (Turbofish_separator, "parse", "<+next:turbofish", 8);
       (Type_separator, "chrono", "Utc+next:colon-colon", 8);
       (Call_separator, "Utc", "now+next:open-paren", 8);
       (Turbofish_separator, "parse", "<+next:turbofish", 8);
       (Call_separator, "String", "from_utf8_lossy+next:open-paren", 7);
       (Call_separator, "fs", "read+next:open-paren", 5); (Call_separator, "fs", "read+next:open-paren", 5);
       (Macro_separator, "insta", "assert_snapshot+next:bang", 6);
       (Turbofish_separator, "Ok", "<+next:turbofish", 4); (Terminal_separator, "anyhow", "Error+next:gt", 4);
       (Macro_separator, "anyhow", "bail+next:bang", 2);
       (Module_separator, "tokio", "time+next:colon-colon", 2);
       (Call_separator, "time", "timeout+next:open-paren", 2);
       (Call_separator, "Duration", "from_secs+next:open-paren", 2);
       (Turbofish_separator, "Ok", "<+next:turbofish", 1); (Terminal_separator, "anyhow", "Error+next:gt", 1);
       (Call_separator, "Command", "new+next:open-paren", 0);
       (Module_separator, "core_test_support", "responses+next:colon-colon", 1);
       (Call_separator, "responses", "received_responses_requests+next:open-paren", 1);
       (Macro_separator, "anyhow", "bail+next:bang", 2);
       (Module_separator, "codex_core", "config+next:colon-colon", 1);
       (Type_separator, "config", "ConfigBuilder+next:colon-colon", 1);
       (Call_separator, "ConfigBuilder", "default+next:open-paren", 1);
       (Pattern_separator, "WebSearchMode", "Disabled+next:fat-arrow", 2);
       (Pattern_separator, "WebSearchMode", "Cached+next:fat-arrow", 2);
       (Type_separator, "serde_json", "Value+next:colon-colon", 2);
       (Variant_call_separator, "Value", "Bool+next:open-paren", 2);
       (Pattern_separator, "WebSearchMode", "Live+next:pipe", 2);
       (Pattern_separator, "WebSearchMode", "Indexed+next:fat-arrow", 2);
       (Type_separator, "serde_json", "Value+next:colon-colon", 2);
       (Variant_call_separator, "Value", "Bool+next:open-paren", 2);
       (Call_separator, "String", "from_utf8_lossy+next:open-paren", 0)];

    (* cli/tests/debug_clear_memories.rs *)
    hsep "cli/tests/debug_clear_memories.rs" "codex_command" 9 false
      [(Type_separator, "assert_cmd", "Command+next:colon-colon", 0);
       (Call_separator, "Command", "new+next:open-paren", 0);
       (Call_separator, "codex_utils_cargo_bin", "cargo_bin+next:open-paren", 0)];

    (* cli/tests/debug_models.rs *)
    hsep "cli/tests/debug_models.rs" "codex_command" 6 false
      [(Type_separator, "assert_cmd", "Command+next:colon-colon", 0);
       (Call_separator, "Command", "new+next:open-paren", 0);
       (Call_separator, "codex_utils_cargo_bin", "cargo_bin+next:open-paren", 0)];

    (* cli/tests/doctor_enterprise_network.rs *)
    hsep "cli/tests/doctor_enterprise_network.rs" "local_provider" 24 true
      [(Call_separator, "MockServer", "start+next:open-paren", 0);
       (Call_separator, "Mock", "given+next:open-paren", 1);
       (Call_separator, "ResponseTemplate", "new+next:open-paren", 1);
       (Call_separator, "TempDir", "new+next:open-paren", 0);
       (Module_separator, "std", "fs+next:colon-colon", 0); (Call_separator, "fs", "write+next:open-paren", 0)];
    hsep "cli/tests/doctor_enterprise_network.rs" "local_command" 46 false
      [(Call_separator, "Command", "new+next:open-paren", 0);
       (Call_separator, "codex_utils_cargo_bin", "cargo_bin+next:open-paren", 0);
       (Call_separator, "Stdio", "null+next:open-paren", 0)];
    hsep "cli/tests/doctor_enterprise_network.rs" "doctor_report" 454 false
      [(Call_separator, "Command", "new+next:open-paren", 0);
       (Call_separator, "codex_utils_cargo_bin", "cargo_bin+next:open-paren", 0);
       (Call_separator, "Stdio", "null+next:open-paren", 0);
       (Call_separator, "serde_json", "from_slice+next:open-paren", 0)];

    (* cli/tests/doctor_path_safety.rs *)
    hsep "cli/tests/doctor_path_safety.rs" "new" 36 false
      [(Call_separator, "TempDir", "new+next:open-paren", 0);
       (Module_separator, "std", "fs+next:colon-colon", 0);
       (Call_separator, "fs", "create_dir+next:open-paren", 0);
       (Module_separator, "std", "env+next:colon-colon", 0);
       (Module_separator, "env", "consts+next:colon-colon", 0);
       (Terminal_separator, "consts", "EXE_SUFFIX+next:close-paren", 0);
       (Call_separator, "codex_utils_cargo_bin", "cargo_bin+next:open-paren", 0);
       (Macro_separator, "anyhow", "ensure+next:bang", 1);
       (Module_separator, "std", "process+next:colon-colon", 1);
       (Type_separator, "process", "Command+next:colon-colon", 1);
       (Call_separator, "Command", "new+next:open-paren", 1);
       (Module_separator, "std", "fs+next:colon-colon", 0);
       (Call_separator, "fs", "hard_link+next:open-paren", 0);
       (Module_separator, "std", "fs+next:colon-colon", 0);
       (Call_separator, "fs", "create_dir_all+next:open-paren", 0);
       (Module_separator, "std", "fs+next:colon-colon", 0);
       (Call_separator, "fs", "create_dir_all+next:open-paren", 0);
       (Module_separator, "std", "fs+next:colon-colon", 0); (Call_separator, "fs", "write+next:open-paren", 0);
       (Call_separator, "codex_utils_cargo_bin", "write_executable+next:open-paren", 2);
       (Module_separator, "std", "fs+next:colon-colon", 1); (Call_separator, "fs", "write+next:open-paren", 1);
       (Module_separator, "std", "fs+next:colon-colon", 0); (Call_separator, "fs", "write+next:open-paren", 0);
       (Module_separator, "std", "env+next:colon-colon", 0);
       (Call_separator, "env", "join_paths+next:open-paren", 0);
       (Module_separator, "std", "iter+next:colon-colon", 0);
       (Call_separator, "iter", "once+next:open-paren", 0);
       (Module_separator, "std", "env+next:colon-colon", 0);
       (Call_separator, "env", "split_paths+next:open-paren", 0);
       (Module_separator, "std", "env+next:colon-colon", 0);
       (Call_separator, "env", "var_os+next:open-paren", 0)];
    hsep "cli/tests/doctor_path_safety.rs" "command" 118 false
      [(Type_separator, "assert_cmd", "Command+next:colon-colon", 0);
       (Call_separator, "Command", "new+next:open-paren", 0);
       (Call_separator, "Duration", "from_secs+next:open-paren", 0)];

    (* cli/tests/exec_server.rs *)
    hsep "cli/tests/exec_server.rs" "codex_command" 64 false
      [(Type_separator, "assert_cmd", "Command+next:colon-colon", 0);
       (Call_separator, "Command", "new+next:open-paren", 0);
       (Call_separator, "codex_utils_cargo_bin", "cargo_bin+next:open-paren", 0)];
    hsep "cli/tests/exec_server.rs" "assert_pat_registry_reload" 219 true
      [(Call_separator, "TempDir", "new+next:open-paren", 0);
       (Call_separator, "MockServer", "start+next:open-paren", 0);
       (Call_separator, "Mock", "given+next:open-paren", 0);
       (Call_separator, "ResponseTemplate", "new+next:open-paren", 0);
       (Macro_separator, "serde_json", "json+next:bang", 0);
       (Module_separator, "std", "fs+next:colon-colon", 0); (Call_separator, "fs", "write+next:open-paren", 0);
       (Module_separator, "std", "fs+next:colon-colon", 0); (Call_separator, "fs", "write+next:open-paren", 0);
       (Call_separator, "serde_json", "to_vec+next:open-paren", 0);
       (Macro_separator, "serde_json", "json+next:bang", 0);
       (Call_separator, "MockServer", "start+next:open-paren", 0);
       (Call_separator, "Mock", "given+next:open-paren", 0);
       (Call_separator, "ResponseTemplate", "new+next:open-paren", 0);
       (Macro_separator, "serde_json", "json+next:bang", 0);
       (Call_separator, "Mock", "given+next:open-paren", 0);
       (Call_separator, "ResponseTemplate", "new+next:open-paren", 0);
       (Pattern_separator, "PatCredentialChange", "Logout+next:pipe", 0);
       (Terminal_separator, "PatCredentialChange", "Unchanged+next:close-paren", 0);
       (Pattern_separator, "PatCredentialChange", "Rotate+next:pipe", 2);
       (Pattern_separator, "PatCredentialChange", "UnavailableReplacement+next:pipe", 2);
       (Pattern_separator, "PatCredentialChange", "SlowReplacement+next:fat-arrow", 2);
       (Pattern_separator, "PatCredentialChange", "SwitchAccount+next:fat-arrow", 2);
       (Pattern_separator, "PatCredentialChange", "Logout+next:pipe", 2);
       (Pattern_separator, "PatCredentialChange", "Unchanged+next:fat-arrow", 2);
       (Terminal_separator, "PatCredentialChange", "UnavailableReplacement+next:close-paren", 1);
       (Call_separator, "Mock", "given+next:open-paren", 2);
       (Call_separator, "ResponseTemplate", "new+next:open-paren", 2);
       (Call_separator, "ResponseTemplate", "new+next:open-paren", 1);
       (Macro_separator, "serde_json", "json+next:bang", 1);
       (Terminal_separator, "PatCredentialChange", "SlowReplacement+next:close-paren", 1);
       (Call_separator, "Duration", "from_secs+next:open-paren", 2);
       (Call_separator, "Mock", "given+next:open-paren", 1);
       (Pattern_separator, "PatCredentialChange", "Rotate+next:pipe", 1);
       (Pattern_separator, "PatCredentialChange", "Unchanged+next:pipe", 1);
       (Pattern_separator, "PatCredentialChange", "UnavailableReplacement+next:pipe", 1);
       (Pattern_separator, "PatCredentialChange", "SlowReplacement+next:fat-arrow", 1);
       (Pattern_separator, "PatCredentialChange", "SwitchAccount+next:pipe", 1);
       (Pattern_separator, "PatCredentialChange", "Logout+next:fat-arrow", 1);
       (Terminal_separator, "PatCredentialChange", "Unchanged+next:close-paren", 0);
       (Call_separator, "MockServer", "start+next:open-paren", 0);
       (Module_separator, "tokio", "sync+next:colon-colon", 0);
       (Module_separator, "sync", "mpsc+next:colon-colon", 0);
       (Call_separator, "mpsc", "unbounded_channel+next:open-paren", 0);
       (Call_separator, "Mock", "given+next:open-paren", 0);
       (Terminal_separator, "wiremock", "Request+next:pipe", 0);
       (Pattern_separator, "PatCredentialChange", "Rotate+next:pipe", 2);
       (Pattern_separator, "PatCredentialChange", "SwitchAccount+next:pipe", 2);
       (Pattern_separator, "PatCredentialChange", "UnavailableReplacement+next:pipe", 2);
       (Pattern_separator, "PatCredentialChange", "SlowReplacement+next:fat-arrow", 2);
       (Module_separator, "std", "fs+next:colon-colon", 2); (Call_separator, "fs", "write+next:open-paren", 2);
       (Pattern_separator, "PatCredentialChange", "Logout+next:fat-arrow", 2);
       (Module_separator, "std", "fs+next:colon-colon", 2);
       (Call_separator, "fs", "remove_file+next:open-paren", 2);
       (Pattern_separator, "PatCredentialChange", "Unchanged+next:fat-arrow", 2);
       (Call_separator, "ResponseTemplate", "new+next:open-paren", 1);
       (Macro_separator, "serde_json", "json+next:bang", 1);
       (Call_separator, "Mock", "given+next:open-paren", 0);
       (Call_separator, "ResponseTemplate", "new+next:open-paren", 0);
       (Module_separator, "tokio", "process+next:colon-colon", 0);
       (Type_separator, "process", "Command+next:colon-colon", 0);
       (Call_separator, "Command", "new+next:open-paren", 0);
       (Call_separator, "codex_utils_cargo_bin", "cargo_bin+next:open-paren", 0);
       (Module_separator, "tokio", "time+next:colon-colon", 0);
       (Call_separator, "time", "timeout+next:open-paren", 0);
       (Call_separator, "Duration", "from_secs+next:open-paren", 0);
       (Call_separator, "String", "from_utf8_lossy+next:open-paren", 0)];
    hsep "cli/tests/exec_server.rs" "accept_parent_lifetime_websocket" 1041 true
      [(Module_separator, "tokio", "time+next:colon-colon", 0);
       (Call_separator, "time", "timeout+next:open-paren", 0);
       (Module_separator, "tokio", "time+next:colon-colon", 0);
       (Call_separator, "time", "timeout+next:open-paren", 0);
       (Terminal_separator, "Into", "into+next:close-paren", 0)];
    hsep "cli/tests/exec_server.rs" "registered_parent_lifetime_executor_public_key" 1054 true
      [(Terminal_separator, "serde_json", "Value+next:equals", 0);
       (Call_separator, "serde_json", "from_slice+next:open-paren", 0);
       (Call_separator, "serde_json", "from_value+next:open-paren", 0);
       (Terminal_separator, "Into", "into+next:close-paren", 0)];
    hsep "cli/tests/exec_server.rs" "proxy_parent_lifetime_relay" 1069 true
      [(Macro_separator, "tokio", "select+next:bang", 1)];
    hsep "cli/tests/exec_server.rs" "send_json_line" 1241 true
      [(Call_separator, "serde_json", "to_vec+next:open-paren", 0)];
    hsep "cli/tests/exec_server.rs" "wait_for_response" 1300 true
      [(Call_separator, "String", "new+next:open-paren", 1); (Macro_separator, "anyhow", "bail+next:bang", 2);
       (Terminal_separator, "serde_json", "Value+next:equals", 1);
       (Call_separator, "serde_json", "from_str+next:open-paren", 1);
       (Macro_separator, "anyhow", "ensure+next:bang", 2)];
    hsep "cli/tests/exec_server.rs" "assert_metric_point" 1320 false
      [(Terminal_separator, "Vec", "as_slice+next:close-paren", 1)];

    (* cli/tests/features.rs *)
    hsep "cli/tests/features.rs" "codex_command" 22 false
      [(Type_separator, "assert_cmd", "Command+next:colon-colon", 0);
       (Call_separator, "Command", "new+next:open-paren", 0);
       (Call_separator, "codex_utils_cargo_bin", "cargo_bin+next:open-paren", 0)];

    (* cli/tests/login.rs *)
    hsep "cli/tests/login.rs" "codex_command" 33 false
      [(Type_separator, "assert_cmd", "Command+next:colon-colon", 0);
       (Call_separator, "Command", "new+next:open-paren", 0);
       (Call_separator, "codex_utils_cargo_bin", "cargo_bin+next:open-paren", 0)];
    hsep "cli/tests/login.rs" "workload_identity_command" 39 false
      [];
    hsep "cli/tests/login.rs" "write_file_auth_config" 51 false
      [(Module_separator, "std", "fs+next:colon-colon", 0); (Call_separator, "fs", "write+next:open-paren", 0)];
    hsep "cli/tests/login.rs" "read_auth_json" 59 false
      [(Module_separator, "std", "fs+next:colon-colon", 0);
       (Call_separator, "fs", "read_to_string+next:open-paren", 0);
       (Call_separator, "serde_json", "from_str+next:open-paren", 0)];

    (* cli/tests/marketplace_add.rs *)
    hsep "cli/tests/marketplace_add.rs" "codex_command" 11 false
      [(Type_separator, "assert_cmd", "Command+next:colon-colon", 0);
       (Call_separator, "Command", "new+next:open-paren", 0);
       (Call_separator, "codex_utils_cargo_bin", "cargo_bin+next:open-paren", 0)];
    hsep "cli/tests/marketplace_add.rs" "write_marketplace_source" 17 false
      [(Module_separator, "std", "fs+next:colon-colon", 0);
       (Call_separator, "fs", "create_dir_all+next:open-paren", 0);
       (Module_separator, "std", "fs+next:colon-colon", 0);
       (Call_separator, "fs", "create_dir_all+next:open-paren", 0);
       (Module_separator, "std", "fs+next:colon-colon", 0); (Call_separator, "fs", "write+next:open-paren", 0);
       (Module_separator, "std", "fs+next:colon-colon", 0); (Call_separator, "fs", "write+next:open-paren", 0);
       (Module_separator, "std", "fs+next:colon-colon", 0); (Call_separator, "fs", "write+next:open-paren", 0)];

    (* cli/tests/marketplace_remove.rs *)
    hsep "cli/tests/marketplace_remove.rs" "codex_command" 12 false
      [(Type_separator, "assert_cmd", "Command+next:colon-colon", 0);
       (Call_separator, "Command", "new+next:open-paren", 0);
       (Call_separator, "codex_utils_cargo_bin", "cargo_bin+next:open-paren", 0)];
    hsep "cli/tests/marketplace_remove.rs" "configured_marketplace_update" 18 false
      [];
    hsep "cli/tests/marketplace_remove.rs" "write_installed_marketplace" 27 false
      [(Module_separator, "std", "fs+next:colon-colon", 0);
       (Call_separator, "fs", "create_dir_all+next:open-paren", 0);
       (Module_separator, "std", "fs+next:colon-colon", 0); (Call_separator, "fs", "write+next:open-paren", 0);
       (Module_separator, "std", "fs+next:colon-colon", 0); (Call_separator, "fs", "write+next:open-paren", 0)];

    (* cli/tests/marketplace_upgrade.rs *)
    hsep "cli/tests/marketplace_upgrade.rs" "codex_command" 10 false
      [(Type_separator, "assert_cmd", "Command+next:colon-colon", 0);
       (Call_separator, "Command", "new+next:open-paren", 0);
       (Call_separator, "codex_utils_cargo_bin", "cargo_bin+next:open-paren", 0)];

    (* cli/tests/mcp_add_remove.rs *)
    hsep "cli/tests/mcp_add_remove.rs" "codex_command" 17 false
      [(Type_separator, "assert_cmd", "Command+next:colon-colon", 0);
       (Call_separator, "Command", "new+next:open-paren", 0);
       (Call_separator, "codex_utils_cargo_bin", "cargo_bin+next:open-paren", 0)];

    (* cli/tests/mcp_list.rs *)
    hsep "cli/tests/mcp_list.rs" "codex_command" 32 false
      [(Type_separator, "assert_cmd", "Command+next:colon-colon", 0);
       (Call_separator, "Command", "new+next:open-paren", 0);
       (Call_separator, "codex_utils_cargo_bin", "cargo_bin+next:open-paren", 0)];
    hsep "cli/tests/mcp_list.rs" "configure_http_oauth_server" 38 true
      [(Call_separator, "toml", "from_str+next:open-paren", 0);
       (Call_separator, "ConfigEditsBuilder", "new+next:open-paren", 0)];

    (* cli/tests/mcp_login.rs *)
    hsep "cli/tests/mcp_login.rs" "new" 41 true
      [(Call_separator, "Self", "with_scopes+next:open-paren", 0)];
    hsep "cli/tests/mcp_login.rs" "with_scopes" 45 true
      [(Call_separator, "MockServer", "start+next:open-paren", 0);
       (Call_separator, "TempDir", "new+next:open-paren", 0);
       (Call_separator, "String", "new+next:open-paren", 1);
       (Module_separator, "std", "fs+next:colon-colon", 0); (Call_separator, "fs", "write+next:open-paren", 0)];
    hsep "cli/tests/mcp_login.rs" "mount_oauth" 75 true
      [(Call_separator, "Mock", "given+next:open-paren", 0);
       (Call_separator, "ResponseTemplate", "new+next:open-paren", 0);
       (Call_separator, "Mock", "given+next:open-paren", 0);
       (Terminal_separator, "wiremock", "Request+next:pipe", 0);
       (Module_separator, "url", "form_urlencoded+next:colon-colon", 1);
       (Call_separator, "form_urlencoded", "parse+next:open-paren", 1);
       (Terminal_separator, "String", "as_str+next:close-paren", 1);
       (Call_separator, "ResponseTemplate", "new+next:open-paren", 0)];
    hsep "cli/tests/mcp_login.rs" "mount_resource_metadata" 112 true
      [(Call_separator, "Mock", "given+next:open-paren", 0);
       (Call_separator, "ResponseTemplate", "new+next:open-paren", 0);
       (Call_separator, "Mock", "given+next:open-paren", 0);
       (Call_separator, "ResponseTemplate", "new+next:open-paren", 0)];
    hsep "cli/tests/mcp_login.rs" "start" 136 true
      [(Call_separator, "Command", "new+next:open-paren", 0);
       (Call_separator, "codex_utils_cargo_bin", "cargo_bin+next:open-paren", 0);
       (Call_separator, "Stdio", "piped+next:open-paren", 0);
       (Call_separator, "Stdio", "piped+next:open-paren", 0);
       (Call_separator, "Stdio", "piped+next:open-paren", 0);
       (Call_separator, "BufReader", "new+next:open-paren", 0);
       (Call_separator, "String", "new+next:open-paren", 0);
       (Call_separator, "String", "new+next:open-paren", 2);
       (Call_separator, "Duration", "from_secs+next:open-paren", 3)];
    hsep "cli/tests/mcp_login.rs" "read_authorization_url" 173 true
      [(Call_separator, "String", "new+next:open-paren", 2);
       (Call_separator, "Url", "parse+next:open-paren", 3)];
    hsep "cli/tests/mcp_login.rs" "callback" 201 false
      [(Call_separator, "Url", "parse+next:open-paren", 0)];
    hsep "cli/tests/mcp_login.rs" "finish" 212 true
      [(Macro_separator, "tokio", "try_join+next:bang", 1)];
    hsep "cli/tests/mcp_login.rs" "assert_no_browser_exchanges_pasted_callback_and_saves_credentials" 332 true
      [(Terminal_separator, "String", "as_str+next:close-paren", 0);
       (Call_separator, "String", "from_utf8_lossy+next:open-paren", 0);
       (Call_separator, "String", "from_utf8+next:open-paren", 0);
       (Call_separator, "String", "from_utf8+next:open-paren", 0);
       (Macro_separator, "insta", "allow_duplicates+next:bang", 0);
       (Macro_separator, "insta", "assert_snapshot+next:bang", 1);
       (Module_separator, "url", "form_urlencoded+next:colon-colon", 0);
       (Call_separator, "form_urlencoded", "parse+next:open-paren", 0);
       (Call_separator, "BTreeMap", "from+next:open-paren", 0);
       (Call_separator, "serde_json", "from_slice+next:open-paren", 0);
       (Module_separator, "std", "fs+next:colon-colon", 0); (Call_separator, "fs", "read+next:open-paren", 0);
       (Turbofish_separator, "collect", "<+next:turbofish", 0)];

    (* cli/tests/plugin_cli.rs *)
    hsep "cli/tests/plugin_cli.rs" "marketplace_list_row" 38 false
      [];
    hsep "cli/tests/plugin_cli.rs" "codex_command" 46 false
      [(Type_separator, "assert_cmd", "Command+next:colon-colon", 0);
       (Call_separator, "Command", "new+next:open-paren", 0);
       (Call_separator, "codex_utils_cargo_bin", "cargo_bin+next:open-paren", 0)];
    hsep "cli/tests/plugin_cli.rs" "codex_command_in" 53 false
      [];
    hsep "cli/tests/plugin_cli.rs" "configured_local_marketplace" 59 false
      [];
    hsep "cli/tests/plugin_cli.rs" "write_plugins_enabled_config" 68 false
      [(Module_separator, "std", "fs+next:colon-colon", 0); (Call_separator, "fs", "write+next:open-paren", 0)];
    hsep "cli/tests/plugin_cli.rs" "write_marketplace_source_with_manifest" 78 false
      [(Module_separator, "std", "fs+next:colon-colon", 0);
       (Call_separator, "fs", "create_dir_all+next:open-paren", 0);
       (Module_separator, "std", "fs+next:colon-colon", 0);
       (Call_separator, "fs", "create_dir_all+next:open-paren", 0);
       (Module_separator, "std", "fs+next:colon-colon", 0); (Call_separator, "fs", "write+next:open-paren", 0);
       (Module_separator, "std", "fs+next:colon-colon", 0); (Call_separator, "fs", "write+next:open-paren", 0)];
    hsep "cli/tests/plugin_cli.rs" "write_marketplace_source" 99 false
      [];
    hsep "cli/tests/plugin_cli.rs" "write_marketplace_source_with_explicit_empty_products" 117 false
      [];
    hsep "cli/tests/plugin_cli.rs" "setup_local_marketplace" 138 false
      [(Call_separator, "TempDir", "new+next:open-paren", 0);
       (Call_separator, "TempDir", "new+next:open-paren", 0)];
    hsep "cli/tests/plugin_cli.rs" "setup_unconfigured_local_marketplace" 152 false
      [(Call_separator, "TempDir", "new+next:open-paren", 0);
       (Call_separator, "TempDir", "new+next:open-paren", 0)];
    hsep "cli/tests/plugin_cli.rs" "setup_local_marketplace_with_explicit_empty_products" 160 false
      [(Call_separator, "TempDir", "new+next:open-paren", 0);
       (Call_separator, "TempDir", "new+next:open-paren", 0)];
    hsep "cli/tests/plugin_cli.rs" "setup_configured_marketplace_without_manifest" 174 false
      [(Call_separator, "TempDir", "new+next:open-paren", 0);
       (Call_separator, "TempDir", "new+next:open-paren", 0)];
    hsep "cli/tests/plugin_cli.rs" "setup_configured_marketplace_with_malformed_manifest" 187 false
      [(Call_separator, "TempDir", "new+next:open-paren", 0);
       (Call_separator, "TempDir", "new+next:open-paren", 0);
       (Module_separator, "std", "fs+next:colon-colon", 0);
       (Call_separator, "fs", "create_dir_all+next:open-paren", 0);
       (Module_separator, "std", "fs+next:colon-colon", 0); (Call_separator, "fs", "write+next:open-paren", 0)];
    hsep "cli/tests/plugin_cli.rs" "setup_local_marketplace_with_implicit_system_roots" 209 false
      [(Module_separator, "std", "fs+next:colon-colon", 0);
       (Call_separator, "fs", "create_dir_all+next:open-paren", 0);
       (Call_separator, "TempDir", "new+next:open-paren", 0);
       (Module_separator, "std", "fs+next:colon-colon", 0);
       (Call_separator, "fs", "create_dir_all+next:open-paren", 0)];
    hsep "cli/tests/plugin_cli.rs" "setup_custom_marketplace_under_implicit_system_root" 244 false
      [(Call_separator, "TempDir", "new+next:open-paren", 0);
       (Module_separator, "std", "fs+next:colon-colon", 0);
       (Call_separator, "fs", "create_dir_all+next:open-paren", 0)];
    hsep "cli/tests/plugin_cli.rs" "remove_installed_plugin_config" 264 false
      [(Module_separator, "std", "fs+next:colon-colon", 0);
       (Call_separator, "fs", "read_to_string+next:open-paren", 0);
       (Call_separator, "Vec", "new+next:open-paren", 0); (Module_separator, "std", "fs+next:colon-colon", 0);
       (Call_separator, "fs", "write+next:open-paren", 0)];
    hsep "cli/tests/plugin_cli.rs" "setup_configured_local_marketplace_with_missing_source" 288 false
      [(Call_separator, "TempDir", "new+next:open-paren", 0);
       (Module_separator, "std", "fs+next:colon-colon", 0); (Call_separator, "fs", "write+next:open-paren", 0)];
    hsep "cli/tests/plugin_cli.rs" "setup_configured_local_marketplace_with_invalid_name" 302 false
      [(Call_separator, "TempDir", "new+next:open-paren", 0);
       (Module_separator, "std", "fs+next:colon-colon", 0); (Call_separator, "fs", "write+next:open-paren", 0)];
    hsep "cli/tests/plugin_cli.rs" "assert_configured_marketplace_snapshot_failure" 317 false
      [];
    hsep "cli/tests/plugin_cli.rs" "assert_marketplace_failure" 332 false
      [];
    hsep "cli/tests/plugin_cli.rs" "assert_plugin_list_succeeds_when_stdout_closes_early" 654 true
      [(Turbofish_separator, "collect", "<+next:turbofish", 0);
       (Call_separator, "Command", "new+next:open-paren", 0);
       (Call_separator, "codex_utils_cargo_bin", "cargo_bin+next:open-paren", 0);
       (Call_separator, "Stdio", "piped+next:open-paren", 0);
       (Call_separator, "Stdio", "piped+next:open-paren", 0);
       (Call_separator, "String", "from_utf8_lossy+next:open-paren", 0);
       (Call_separator, "String", "from_utf8+next:open-paren", 0)];
    hsep "cli/tests/plugin_cli.rs" "sample_remote_plugin_bundle" 1194 false
      [(Type_separator, "tar", "Builder+next:colon-colon", 0);
       (Call_separator, "Builder", "new+next:open-paren", 0);
       (Call_separator, "GzEncoder", "new+next:open-paren", 0);
       (Call_separator, "Vec", "new+next:open-paren", 0);
       (Call_separator, "Compression", "default+next:open-paren", 0);
       (Type_separator, "tar", "Header+next:colon-colon", 1);
       (Call_separator, "Header", "new_gnu+next:open-paren", 1)];
    hsep "cli/tests/plugin_cli.rs" "new" 1222 true
      [(Call_separator, "TempDir", "new+next:open-paren", 0);
       (Call_separator, "MockServer", "start+next:open-paren", 0);
       (Module_separator, "std", "fs+next:colon-colon", 0); (Call_separator, "fs", "write+next:open-paren", 0);
       (Call_separator, "ChatGptAuthFixture", "new+next:open-paren", 0);
       (Terminal_separator, "AuthCredentialsStoreMode", "File+next:comma", 0);
       (Call_separator, "Mock", "given+next:open-paren", 0);
       (Call_separator, "ResponseTemplate", "new+next:open-paren", 0)];
    hsep "cli/tests/plugin_cli.rs" "write_local_curated_marketplace" 1262 false
      [(Module_separator, "std", "fs+next:colon-colon", 0); (Call_separator, "fs", "write+next:open-paren", 0);
       (Module_separator, "std", "fs+next:colon-colon", 0); (Call_separator, "fs", "write+next:open-paren", 0)];
    hsep "cli/tests/plugin_cli.rs" "run" 1295 true
      [(Call_separator, "Command", "new+next:open-paren", 0);
       (Call_separator, "codex_utils_cargo_bin", "cargo_bin+next:open-paren", 0)];
    hsep "cli/tests/plugin_cli.rs" "success" 1309 true
      [(Call_separator, "String", "from_utf8_lossy+next:open-paren", 0);
       (Call_separator, "String", "from_utf8+next:open-paren", 0)];
    hsep "cli/tests/plugin_cli.rs" "expected_remote_installation" 1320 false
      [];

    (* cli/tests/queue.rs *)
    hsep "cli/tests/queue.rs" "socket_test_home" 31 false
      [(Call_separator, "tempfile", "tempdir_in+next:open-paren", 0);
       (Call_separator, "TempDir", "new+next:open-paren", 0)];
    hsep "cli/tests/queue.rs" "respond_to_queue_request" 40 true
      [(Call_separator, "serde_json", "from_str+next:open-paren", 0);
       (Variant_call_separator, "Message", "Text+next:open-paren", 0);
       (Call_separator, "serde_json", "from_str+next:open-paren", 0);
       (Call_separator, "serde_json", "from_str+next:open-paren", 0);
       (Pattern_separator, "QueueResponse", "Success+next:pipe", 1);
       (Pattern_separator, "QueueResponse", "ResumeRejected+next:fat-arrow", 1);
       (Pattern_separator, "QueueResponse", "MethodNotFound+next:fat-arrow", 1);
       (Pattern_separator, "QueueResponse", "UnknownMethodVariant+next:fat-arrow", 1);
       (Variant_call_separator, "Message", "Text+next:open-paren", 0);
       (Terminal_separator, "QueueResponse", "ResumeRejected+next:close-paren", 0);
       (Call_separator, "serde_json", "from_str+next:open-paren", 2);
       (Variant_call_separator, "Message", "Text+next:open-paren", 2)];
    hsep "cli/tests/queue.rs" "run_remote_queue_command" 225 true
      [(Call_separator, "TempDir", "new+next:open-paren", 0);
       (Module_separator, "std", "fs+next:colon-colon", 0); (Call_separator, "fs", "write+next:open-paren", 0);
       (Call_separator, "TcpListener", "bind+next:open-paren", 0);
       (Terminal_separator, "QueueResponse", "MethodNotFound+next:close-paren", 0);
       (Terminal_separator, "QueueResponse", "ResumeRejected+next:close-paren", 0);
       (Call_separator, "tokio", "spawn+next:open-paren", 0);
       (Module_separator, "tokio", "process+next:colon-colon", 0);
       (Type_separator, "process", "Command+next:colon-colon", 0);
       (Call_separator, "Command", "new+next:open-paren", 0);
       (Call_separator, "codex_utils_cargo_bin", "cargo_bin+next:open-paren", 0);
       (Module_separator, "tokio", "time+next:colon-colon", 0);
       (Call_separator, "time", "timeout+next:open-paren", 0);
       (Module_separator, "std", "time+next:colon-colon", 0);
       (Type_separator, "time", "Duration+next:colon-colon", 0);
       (Call_separator, "Duration", "from_secs+next:open-paren", 0);
       (Call_separator, "String", "from_utf8_lossy+next:open-paren", 0)];
    hsep "cli/tests/queue.rs" "wait_for_socket" 273 true
      [(Module_separator, "std", "time+next:colon-colon", 0);
       (Terminal_separator, "time", "Duration+next:semi", 0);
       (Module_separator, "tokio", "time+next:colon-colon", 0);
       (Terminal_separator, "time", "timeout+next:semi", 0);
       (Call_separator, "Duration", "from_secs+next:open-paren", 0);
       (Module_separator, "tokio", "time+next:colon-colon", 2);
       (Call_separator, "time", "sleep+next:open-paren", 2);
       (Call_separator, "Duration", "from_millis+next:open-paren", 2);
       (Turbofish_separator, "Ok", "<+next:turbofish", 1); (Terminal_separator, "anyhow", "Error+next:gt", 1)];
    hsep "cli/tests/queue.rs" "assert_queue_rejects_daemon_bypass" 991 true
      [(Type_separator, "codex_state", "SqliteConfig+next:colon-colon", 0);
       (Call_separator, "SqliteConfig", "new_for_testing+next:open-paren", 0);
       (Call_separator, "codex_app_server", "app_server_control_socket_path+next:open-paren", 0);
       (Module_separator, "std", "fs+next:colon-colon", 0);
       (Call_separator, "fs", "create_dir_all+next:open-paren", 0);
       (Module_separator, "tokio", "net+next:colon-colon", 0);
       (Type_separator, "net", "UnixListener+next:colon-colon", 0);
       (Call_separator, "UnixListener", "bind+next:open-paren", 0);
       (Call_separator, "tokio", "spawn+next:open-paren", 0);
       (Module_separator, "tokio", "process+next:colon-colon", 0);
       (Type_separator, "process", "Command+next:colon-colon", 0);
       (Call_separator, "Command", "new+next:open-paren", 0);
       (Call_separator, "codex_utils_cargo_bin", "cargo_bin+next:open-paren", 0);
       (Module_separator, "codex_protocol", "shell_environment+next:colon-colon", 0);
       (Terminal_separator, "shell_environment", "NON_INHERITABLE_ENV_VARS+next:open-brace", 0);
       (Call_separator, "String", "from_utf8+next:open-paren", 0)];

    (* cli/tests/rollout_trace.rs *)
    hsep "cli/tests/rollout_trace.rs" "reduce_with_recording_binary" 333 true
      [(Module_separator, "tokio", "process+next:colon-colon", 0);
       (Type_separator, "process", "Command+next:colon-colon", 0);
       (Call_separator, "Command", "new+next:open-paren", 0);
       (Call_separator, "String", "from_utf8_lossy+next:open-paren", 0);
       (Call_separator, "serde_json", "from_reader+next:open-paren", 0);
       (Module_separator, "std", "fs+next:colon-colon", 0); (Type_separator, "fs", "File+next:colon-colon", 0);
       (Call_separator, "File", "open+next:open-paren", 0)];

    (* cli/tests/sandbox_cloud_config.rs *)
    hsep "cli/tests/sandbox_cloud_config.rs" "run_cloud_sandbox" 253 true
      [(Call_separator, "String", "from_utf8+next:open-paren", 1)];
    hsep "cli/tests/sandbox_cloud_config.rs" "run_cloud_sandbox_command" 271 true
      [(Call_separator, "MockServer", "start+next:open-paren", 0);
       (Call_separator, "TempDir", "new+next:open-paren", 0);
       (Module_separator, "std", "fs+next:colon-colon", 0); (Call_separator, "fs", "write+next:open-paren", 0);
       (Call_separator, "AbsolutePathBuf", "from_absolute_path+next:open-paren", 0);
       (Type_separator, "toml", "Value+next:colon-colon", 0);
       (Variant_call_separator, "Value", "String+next:open-paren", 0);
       (Type_separator, "toml", "Value+next:colon-colon", 0);
       (Variant_call_separator, "Value", "String+next:open-paren", 0);
       (Call_separator, "ConfigLoadOptions", "default+next:open-paren", 0);
       (Terminal_separator, "AuthCredentialsStoreMode", "File+next:close-paren", 0);
       (Call_separator, "ChatGptAuthFixture", "new+next:open-paren", 0);
       (Terminal_separator, "AuthCredentialsStoreMode", "File+next:comma", 0);
       (Call_separator, "Mock", "given+next:open-paren", 0);
       (Call_separator, "ResponseTemplate", "new+next:open-paren", 0);
       (Call_separator, "Command", "new+next:open-paren", 0);
       (Call_separator, "String", "from_utf8_lossy+next:open-paren", 0);
       (Call_separator, "String", "from_utf8_lossy+next:open-paren", 0)];

    (* cli/tests/sandbox_network_proxy.rs *)
    hsep "cli/tests/sandbox_network_proxy.rs" "sandbox_unavailable" 18 false
      [(Module_separator, "std", "process+next:colon-colon", 1);
       (Type_separator, "process", "Command+next:colon-colon", 1);
       (Call_separator, "Command", "new+next:open-paren", 1);
       (Call_separator, "String", "from_utf8_lossy+next:open-paren", 1)];

    (* cli/tests/sandbox_tty.rs *)
    hsep "cli/tests/sandbox_tty.rs" "run_probe" 93 true
      [(Call_separator, "TerminalSize", "default+next:open-paren", 0);
       (Type_separator, "codex_utils_pty", "ChildFds+next:colon-colon", 0);
       (Variant_call_separator, "ChildFds", "Inherited+next:open-paren", 0);
       (Call_separator, "Vec", "new+next:open-paren", 0);
       (Module_separator, "tokio", "time+next:colon-colon", 0);
       (Call_separator, "time", "timeout+next:open-paren", 0);
       (Call_separator, "Duration", "from_secs+next:open-paren", 0);
       (Call_separator, "String", "from_utf8_lossy+next:open-paren", 2);
       (Turbofish_separator, "Ok", "<+next:turbofish", 1); (Terminal_separator, "anyhow", "Error+next:gt", 1);
       (Call_separator, "String", "from_utf8_lossy+next:open-paren", 0)];

    (* cli/tests/shared_sandbox_launcher.rs *)
    hsep "cli/tests/shared_sandbox_launcher.rs" "sandbox_available" 29 false
      [(Module_separator, "std", "process+next:colon-colon", 0);
       (Type_separator, "process", "Command+next:colon-colon", 0);
       (Call_separator, "Command", "new+next:open-paren", 0);
       (Call_separator, "String", "from_utf8_lossy+next:open-paren", 0);
       (Macro_separator, "anyhow", "ensure+next:bang", 0)];
    hsep "cli/tests/shared_sandbox_launcher.rs" "sandbox_available" 46 false
      [(Call_separator, "TempDir", "new+next:open-paren", 0);
       (Module_separator, "std", "fs+next:colon-colon", 0); (Call_separator, "fs", "write+next:open-paren", 0);
       (Module_separator, "std", "process+next:colon-colon", 0);
       (Type_separator, "process", "Command+next:colon-colon", 0);
       (Call_separator, "Command", "new+next:open-paren", 0);
       (Call_separator, "codex_utils_cargo_bin", "cargo_bin+next:open-paren", 0);
       (Call_separator, "String", "from_utf8_lossy+next:open-paren", 0);
       (Macro_separator, "anyhow", "ensure+next:bang", 0)];
    hsep "cli/tests/shared_sandbox_launcher.rs" "spawn_launcher" 95 false
      [(Module_separator, "std", "fs+next:colon-colon", 0); (Call_separator, "fs", "write+next:open-paren", 0);
       (Call_separator, "Command", "new+next:open-paren", 0);
       (Call_separator, "codex_utils_cargo_bin", "cargo_bin+next:open-paren", 0);
       (Call_separator, "Stdio", "inherit+next:open-paren", 0)];
    hsep "cli/tests/shared_sandbox_launcher.rs" "start_launcher" 111 true
      [(Call_separator, "Stdio", "piped+next:open-paren", 0);
       (Call_separator, "Stdio", "piped+next:open-paren", 0);
       (Call_separator, "BufReader", "new+next:open-paren", 0)];
    hsep "cli/tests/shared_sandbox_launcher.rs" "next_event" 120 true
      [(Call_separator, "Duration", "from_secs+next:open-paren", 0);
       (Call_separator, "serde_json", "from_str+next:open-paren", 0)];
    hsep "cli/tests/shared_sandbox_launcher.rs" "stop_launcher" 160 true
      [(Call_separator, "Duration", "from_secs+next:open-paren", 0)];

    (* cli/tests/update.rs *)
    hsep "cli/tests/update.rs" "codex_command" 6 false
      [(Type_separator, "assert_cmd", "Command+next:colon-colon", 0);
       (Call_separator, "Command", "new+next:open-paren", 0);
       (Call_separator, "codex_utils_cargo_bin", "cargo_bin+next:open-paren", 0)];

    (* cli/tests/worktree.rs *)
    hsep "cli/tests/worktree.rs" "git" 20 false
      [(Call_separator, "Command", "new+next:open-paren", 0);
       (Macro_separator, "anyhow", "ensure+next:bang", 0);
       (Call_separator, "String", "from_utf8_lossy+next:open-paren", 0);
       (Call_separator, "String", "from_utf8+next:open-paren", 0)];
    hsep "cli/tests/worktree.rs" "feed" 44 false
      [(Call_separator, "Vec", "new+next:open-paren", 0)];
    hsep "cli/tests/worktree.rs" "rejected_start" 77 true
      [(Call_separator, "codex_utils_pty", "spawn_pty_process+next:open-paren", 0);
       (Struct_separator, "codex_utils_pty", "TerminalSize+next:open-brace", 0);
       (Type_separator, "codex_utils_pty", "ChildFds+next:colon-colon", 0);
       (Variant_call_separator, "ChildFds", "Inherited+next:open-paren", 0);
       (Call_separator, "String", "new+next:open-paren", 0);
       (Call_separator, "TerminalQueries", "default+next:open-paren", 0);
       (Module_separator, "tokio", "time+next:colon-colon", 0);
       (Call_separator, "time", "timeout+next:open-paren", 0);
       (Call_separator, "Duration", "from_secs+next:open-paren", 0);
       (Macro_separator, "tokio", "select+next:bang", 2); (Turbofish_separator, "Ok", "<+next:turbofish", 3);
       (Terminal_separator, "anyhow", "Error+next:gt", 3); (Macro_separator, "anyhow", "ensure+next:bang", 5);
       (Call_separator, "String", "from_utf8_lossy+next:open-paren", 4);
       (Module_separator, "std", "io+next:colon-colon", 1);
       (Call_separator, "io", "stderr+next:open-paren", 1);
       (Turbofish_separator, "collect", "<+next:turbofish", 1);
       (Turbofish_separator, "collect", "<+next:turbofish", 1)];
    hsep "cli/tests/worktree.rs" "worktree_start_and_fork" 151 true
      [(Type_separator, "tempfile", "Builder+next:colon-colon", 0);
       (Call_separator, "Builder", "new+next:open-paren", 0);
       (Call_separator, "TempDir", "new+next:open-paren", 0);
       (Type_separator, "codex_utils_absolute_path", "AbsolutePathBuf+next:colon-colon", 0);
       (Call_separator, "AbsolutePathBuf", "from_absolute_path+next:open-paren", 0);
       (Call_separator, "fs", "create_dir+next:open-paren", 1);
       (Call_separator, "fs", "create_dir+next:open-paren", 0);
       (Call_separator, "fs", "write+next:open-paren", 0); (Call_separator, "fs", "write+next:open-paren", 0);
       (Call_separator, "MockServer", "start+next:open-paren", 0);
       (Call_separator, "fs", "create_dir+next:open-paren", 0);
       (Call_separator, "fs", "write+next:open-paren", 0); (Call_separator, "fs", "write+next:open-paren", 0);
       (Call_separator, "serde_json", "to_string+next:open-paren", 0);
       (Call_separator, "serde_json", "to_string+next:open-paren", 0);
       (Call_separator, "fs", "write+next:open-paren", 0); (Call_separator, "fs", "write+next:open-paren", 0);
       (Call_separator, "app_test_support", "write_chatgpt_auth+next:open-paren", 0);
       (Type_separator, "app_test_support", "ChatGptAuthFixture+next:colon-colon", 0);
       (Call_separator, "ChatGptAuthFixture", "new+next:open-paren", 0);
       (Module_separator, "codex_config", "types+next:colon-colon", 0);
       (Type_separator, "types", "AuthCredentialsStoreMode+next:colon-colon", 0);
       (Terminal_separator, "AuthCredentialsStoreMode", "File+next:comma", 0);
       (Call_separator, "codex_utils_cargo_bin", "cargo_bin+next:open-paren", 0);
       (Macro_separator, "anyhow", "ensure+next:bang", 0);
       (Call_separator, "Command", "new+next:open-paren", 0);
       (Module_separator, "std", "env+next:colon-colon", 0);
       (Call_separator, "env", "vars+next:open-paren", 0);
       (Call_separator, "fs", "create_dir_all+next:open-paren", 1);
       (Module_separator, "std", "os+next:colon-colon", 1);
       (Module_separator, "os", "unix+next:colon-colon", 1);
       (Module_separator, "unix", "fs+next:colon-colon", 1);
       (Call_separator, "fs", "symlink+next:open-paren", 1);
       (Call_separator, "fs", "hard_link+next:open-paren", 1);
       (Call_separator, "codex_utils_cargo_bin", "copy_executable+next:open-paren", 1);
       (Call_separator, "fs", "create_dir+next:open-paren", 1);
       (Call_separator, "fs", "write+next:open-paren", 1);
       (Call_separator, "Command", "new+next:open-paren", 1);
       (Module_separator, "codex_core", "config+next:colon-colon", 0);
       (Type_separator, "config", "ConfigBuilder+next:colon-colon", 0);
       (Call_separator, "ConfigBuilder", "default+next:open-paren", 0);
       (Call_separator, "Vec", "new+next:open-paren", 0); (Call_separator, "fs", "write+next:open-paren", 2);
       (Call_separator, "fs", "write+next:open-paren", 2);
       (Module_separator, "tokio", "sync+next:colon-colon", 1);
       (Module_separator, "sync", "mpsc+next:colon-colon", 1);
       (Call_separator, "mpsc", "unbounded_channel+next:open-paren", 1);
       (Call_separator, "Mock", "given+next:open-paren", 1);
       (Module_separator, "wiremock", "matchers+next:colon-colon", 1);
       (Call_separator, "matchers", "path+next:open-paren", 1);
       (Terminal_separator, "wiremock", "Request+next:pipe", 1);
       (Call_separator, "ResponseTemplate", "new+next:open-paren", 2);
       (Macro_separator, "serde_json", "json+next:bang", 2);
       (Call_separator, "Mock", "given+next:open-paren", 1);
       (Module_separator, "wiremock", "matchers+next:colon-colon", 1);
       (Call_separator, "matchers", "method+next:open-paren", 1);
       (Module_separator, "wiremock", "matchers+next:colon-colon", 1);
       (Call_separator, "matchers", "path+next:open-paren", 1);
       (Call_separator, "ResponseTemplate", "new+next:open-paren", 1);
       (Macro_separator, "serde_json", "json+next:bang", 1);
       (Module_separator, "tokio", "sync+next:colon-colon", 1);
       (Module_separator, "sync", "mpsc+next:colon-colon", 1);
       (Call_separator, "mpsc", "unbounded_channel+next:open-paren", 1);
       (Call_separator, "app_test_support", "create_final_assistant_message_sse_response+next:open-paren", 1);
       (Call_separator, "Mock", "given+next:open-paren", 1);
       (Module_separator, "wiremock", "matchers+next:colon-colon", 1);
       (Call_separator, "matchers", "method+next:open-paren", 1);
       (Module_separator, "wiremock", "matchers+next:colon-colon", 1);
       (Call_separator, "matchers", "path+next:open-paren", 1);
       (Terminal_separator, "wiremock", "Request+next:pipe", 1);
       (Call_separator, "Path", "new+next:open-paren", 4); (Call_separator, "Path", "new+next:open-paren", 3);
       (Call_separator, "serde_json", "from_slice+next:open-paren", 3);
       (Call_separator, "fs", "read+next:open-paren", 3); (Call_separator, "Path", "new+next:open-paren", 3);
       (Turbofish_separator, "Ok", "<+next:turbofish", 3); (Terminal_separator, "anyhow", "Error+next:gt", 3);
       (Call_separator, "ResponseTemplate", "new+next:open-paren", 2);
       (Call_separator, "tempfile", "tempdir+next:open-paren", 3);
       (Type_separator, "codex_state", "SqliteConfig+next:colon-colon", 3);
       (Call_separator, "SqliteConfig", "new_for_testing+next:open-paren", 3);
       (Call_separator, "fs", "write+next:open-paren", 3);
       (Call_separator, "fs", "create_dir+next:open-paren", 3);
       (Call_separator, "serde_json", "to_string+next:open-paren", 2);
       (Type_separator, "codex_state", "SqliteConfig+next:colon-colon", 1);
       (Call_separator, "SqliteConfig", "new_for_testing+next:open-paren", 1);
       (Call_separator, "fs", "create_dir_all+next:open-paren", 2);
       (Call_separator, "fs", "write+next:open-paren", 2);
       (Call_separator, "codex_utils_pty", "spawn_pty_process+next:open-paren", 1);
       (Struct_separator, "codex_utils_pty", "TerminalSize+next:open-brace", 1);
       (Type_separator, "codex_utils_pty", "ChildFds+next:colon-colon", 1);
       (Variant_call_separator, "ChildFds", "Inherited+next:open-paren", 1);
       (Call_separator, "String", "new+next:open-paren", 1);
       (Call_separator, "TerminalQueries", "default+next:open-paren", 1);
       (Module_separator, "tokio", "time+next:colon-colon", 1);
       (Call_separator, "time", "timeout+next:open-paren", 1);
       (Call_separator, "Duration", "from_secs+next:open-paren", 1);
       (Macro_separator, "tokio", "select+next:bang", 3);
       (Call_separator, "serde_json", "from_slice+next:open-paren", 5);
       (Turbofish_separator, "Ok", "<+next:turbofish", 5); (Terminal_separator, "anyhow", "Error+next:gt", 5);
       (Call_separator, "String", "from_utf8_lossy+next:open-paren", 5);
       (Macro_separator, "anyhow", "bail+next:bang", 6);
       (Module_separator, "tokio", "time+next:colon-colon", 2);
       (Call_separator, "time", "timeout+next:open-paren", 2);
       (Call_separator, "Duration", "from_secs+next:open-paren", 2);
       (Module_separator, "tokio", "time+next:colon-colon", 2);
       (Call_separator, "time", "timeout+next:open-paren", 2);
       (Call_separator, "Duration", "from_secs+next:open-paren", 2);
       (Type_separator, "codex_protocol", "ThreadId+next:colon-colon", 3);
       (Call_separator, "ThreadId", "from_string+next:open-paren", 3);
       (Call_separator, "codex_rollout", "find_thread_name_by_id+next:open-paren", 4);
       (Turbofish_separator, "Ok", "<+next:turbofish", 5); (Terminal_separator, "anyhow", "Error+next:gt", 5);
       (Macro_separator, "tokio", "select+next:bang", 4);
       (Call_separator, "String", "from_utf8_lossy+next:open-paren", 6);
       (Module_separator, "tokio", "time+next:colon-colon", 5);
       (Call_separator, "time", "sleep+next:open-paren", 5);
       (Call_separator, "Duration", "from_millis+next:open-paren", 5);
       (Module_separator, "std", "convert+next:colon-colon", 2);
       (Terminal_separator, "convert", "identity+next:close-paren", 2);
       (Module_separator, "tokio", "time+next:colon-colon", 2);
       (Call_separator, "time", "timeout+next:open-paren", 2);
       (Call_separator, "Duration", "from_secs+next:open-paren", 2);
       (Call_separator, "String", "from_utf8_lossy+next:open-paren", 4);
       (Turbofish_separator, "Ok", "<+next:turbofish", 3); (Terminal_separator, "anyhow", "Error+next:gt", 3);
       (Call_separator, "fs", "read+next:open-paren", 3);
       (Call_separator, "Instant", "now+next:open-paren", 3);
       (Struct_separator, "codex_utils_pty", "TerminalSize+next:open-brace", 4);
       (Call_separator, "Duration", "from_secs+next:open-paren", 4);
       (Call_separator, "Duration", "from_secs+next:open-paren", 4);
       (Module_separator, "tokio", "time+next:colon-colon", 3);
       (Call_separator, "time", "timeout+next:open-paren", 3);
       (Macro_separator, "tokio", "select+next:bang", 5);
       (Call_separator, "serde_json", "from_slice+next:open-paren", 7);
       (Turbofish_separator, "Ok", "<+next:turbofish", 8); (Terminal_separator, "anyhow", "Error+next:gt", 8);
       (Call_separator, "String", "from_utf8_lossy+next:open-paren", 7);
       (Call_separator, "Duration", "from_secs+next:open-paren", 4);
       (Module_separator, "std", "io+next:colon-colon", 2);
       (Call_separator, "io", "stderr+next:open-paren", 2);
       (Turbofish_separator, "collect", "<+next:turbofish", 2);
       (Module_separator, "tokio", "time+next:colon-colon", 4);
       (Call_separator, "time", "timeout+next:open-paren", 4);
       (Call_separator, "Duration", "from_secs+next:open-paren", 4);
       (Call_separator, "String", "from_utf8_lossy+next:open-paren", 6);
       (Turbofish_separator, "Ok", "<+next:turbofish", 5); (Terminal_separator, "anyhow", "Error+next:gt", 5);
       (Module_separator, "tokio", "time+next:colon-colon", 1);
       (Call_separator, "time", "timeout+next:open-paren", 1);
       (Call_separator, "Duration", "from_secs+next:open-paren", 1);
       (Module_separator, "tokio", "time+next:colon-colon", 1);
       (Call_separator, "time", "timeout+next:open-paren", 1);
       (Call_separator, "Duration", "from_secs+next:open-paren", 1);
       (Call_separator, "String", "from_utf8_lossy+next:open-paren", 3);
       (Call_separator, "i32", "from+next:open-paren", 1);
       (Module_separator, "serde_json", "from_slice+next:colon-colon", 1);
       (Turbofish_separator, "from_slice", "<+next:turbofish", 1);
       (Turbofish_separator, "collect", "<+next:turbofish", 1);
       (Terminal_separator, "serde_json", "Result+next:lt", 1);
       (Turbofish_separator, "collect", "<+next:turbofish", 2);
       (Turbofish_separator, "collect", "<+next:turbofish", 2);
       (Terminal_separator, "anyhow", "Result+next:lt", 2);
       (Call_separator, "HashMap", "from+next:open-paren", 2);
       (Call_separator, "codex_app_server_daemon", "is_elevated+next:open-paren", 2);
       (Turbofish_separator, "collect", "<+next:turbofish", 2);
       (Turbofish_separator, "collect", "<+next:turbofish", 3);
       (Terminal_separator, "anyhow", "Result+next:lt", 3); (Macro_separator, "anyhow", "bail+next:bang", 4);
       (Turbofish_separator, "collect", "<+next:turbofish", 2);
       (Turbofish_separator, "collect", "<+next:turbofish", 2);
       (Turbofish_separator, "collect", "<+next:turbofish", 2);
       (Call_separator, "Path", "new+next:open-paren", 1);
       (Turbofish_separator, "collect", "<+next:turbofish", 1);
       (Terminal_separator, "WebSearchMode", "Disabled+next:close-brace", 2);
       (Pattern_separator, "WebSearchMode", "Disabled+next:fat-arrow", 2);
       (Pattern_separator, "WebSearchMode", "Cached+next:fat-arrow", 2);
       (Variant_call_separator, "Value", "Bool+next:open-paren", 2);
       (Pattern_separator, "WebSearchMode", "Live+next:fat-arrow", 2);
       (Variant_call_separator, "Value", "Bool+next:open-paren", 2);
       (Pattern_separator, "WebSearchMode", "Indexed+next:fat-arrow", 2);
       (Variant_call_separator, "Value", "Bool+next:open-paren", 2);
       (Type_separator, "codex_state", "SqliteConfig+next:colon-colon", 2);
       (Call_separator, "SqliteConfig", "new_for_testing+next:open-paren", 2);
       (Type_separator, "codex_utils_absolute_path", "AbsolutePathBuf+next:colon-colon", 2);
       (Call_separator, "AbsolutePathBuf", "from_absolute_path+next:open-paren", 2);
       (Call_separator, "sqlx", "query+next:open-paren", 2);
       (Call_separator, "fs", "read_to_string+next:open-paren", 2);
       (Call_separator, "fs", "write+next:open-paren", 2);
       (Call_separator, "fs", "remove_file+next:open-paren", 3);
       (Call_separator, "Mock", "given+next:open-paren", 2);
       (Module_separator, "wiremock", "matchers+next:colon-colon", 2);
       (Call_separator, "matchers", "path+next:open-paren", 2);
       (Call_separator, "ResponseTemplate", "new+next:open-paren", 2);
       (Macro_separator, "serde_json", "json+next:bang", 2);
       (Call_separator, "serde_json", "to_string+next:open-paren", 5);
       (Module_separator, "codex_config", "loader+next:colon-colon", 5);
       (Call_separator, "loader", "project_trust_key+next:open-paren", 5);
       (Call_separator, "Path", "new+next:open-paren", 5);
       (Call_separator, "fs", "remove_file+next:open-paren", 3);
       (Call_separator, "Mock", "given+next:open-paren", 2);
       (Module_separator, "wiremock", "matchers+next:colon-colon", 2);
       (Call_separator, "matchers", "path+next:open-paren", 2);
       (Call_separator, "ResponseTemplate", "new+next:open-paren", 2);
       (Macro_separator, "serde_json", "json+next:bang", 2);
       (Call_separator, "serde_json", "to_string+next:open-paren", 5);
       (Module_separator, "codex_config", "loader+next:colon-colon", 5);
       (Call_separator, "loader", "project_trust_key+next:open-paren", 5);
       (Turbofish_separator, "collect", "<+next:turbofish", 2);
       (Call_separator, "Path", "new+next:open-paren", 2); (Call_separator, "Path", "new+next:open-paren", 2);
       (Call_separator, "fs", "write+next:open-paren", 2);
       (Call_separator, "fs", "remove_file+next:open-paren", 3);
       (Call_separator, "fs", "write+next:open-paren", 0); (Call_separator, "fs", "write+next:open-paren", 0);
       (Call_separator, "Path", "new+next:open-paren", 0);
       (Module_separator, "std", "path+next:colon-colon", 0);
       (Terminal_separator, "path", "MAIN_SEPARATOR_STR+next:close-paren", 0)];
    hsep "cli/tests/worktree.rs" "drop" 279 false
      [];

    (* exec/tests/event_processor_with_json_output.rs *)
    hsep "exec/tests/event_processor_with_json_output.rs" "final_answer_events" 1596 false
      [(Variant_call_separator, "ThreadEvent", "ItemCompleted+next:open-paren", 0);
       (Variant_call_separator, "ThreadItemDetails", "AgentMessage+next:open-paren", 2);
       (Variant_call_separator, "ThreadEvent", "TurnCompleted+next:open-paren", 0);
       (Call_separator, "Usage", "default+next:open-paren", 1)];
    hsep "exec/tests/event_processor_with_json_output.rs" "check_streamed_final_message" 1831 false
      [(Call_separator, "EventProcessorWithJsonOutput", "new+next:open-paren", 0);
       (Variant_call_separator, "ServerNotification", "ItemCompleted+next:open-paren", 0);
       (Call_separator, "ItemCompletedNotification", "new+next:open-paren", 0);
       (Struct_separator, "ThreadItemPayload", "AgentMessage+next:open-brace", 0);
       (Variant_call_separator, "ServerNotification", "TurnCompleted+next:open-paren", 0);
       (Type_separator, "codex_app_server_protocol", "TurnItemsView+next:colon-colon", 2);
       (Terminal_separator, "TurnItemsView", "Full+next:comma", 2);
       (Terminal_separator, "TurnStatus", "Completed+next:comma", 2);
       (Variant_call_separator, "ThreadEvent", "TurnCompleted+next:open-paren", 1);
       (Call_separator, "Usage", "default+next:open-paren", 2);
       (Terminal_separator, "CodexStatus", "InitiateShutdown+next:comma", 1)];

    (* exec/tests/suite/approval_policy.rs *)
    hsep "exec/tests/suite/approval_policy.rs" "run_exec_with_config" 7 true
      [(Module_separator, "std", "fs+next:colon-colon", 0); (Call_separator, "fs", "write+next:open-paren", 0);
       (Call_separator, "responses", "start_mock_server+next:open-paren", 0);
       (Call_separator, "responses", "sse+next:open-paren", 0);
       (Call_separator, "responses", "ev_response_created+next:open-paren", 0);
       (Call_separator, "responses", "ev_assistant_message+next:open-paren", 0);
       (Call_separator, "responses", "ev_completed+next:open-paren", 0);
       (Call_separator, "responses", "mount_sse_once+next:open-paren", 0);
       (Call_separator, "String", "from_utf8+next:open-paren", 0)];
    hsep "exec/tests/suite/approval_policy.rs" "run_exec_with_auto_review_config" 34 true
      [];

    (* exec/tests/suite/completion_backfill_tests.rs *)
    hsep "exec/tests/suite/completion_backfill_tests.rs" "body_contains" 17 false
      [(Module_separator, "std", "str+next:colon-colon", 0);
       (Call_separator, "str", "from_utf8+next:open-paren", 0)];

    (* exec/tests/suite/daybreak.rs *)
    hsep "exec/tests/suite/daybreak.rs" "started_thread" 9 false
      [(Call_separator, "String", "from_utf8_lossy+next:open-paren", 0);
       (Call_separator, "String", "from_utf8+next:open-paren", 0);
       (Module_separator, "serde_json", "from_str+next:colon-colon", 0);
       (Turbofish_separator, "from_str", "<+next:turbofish", 0);
       (Terminal_separator, "serde_json", "Value+next:gt", 0);
       (Terminal_separator, "str", "to_owned+next:close-paren", 0)];
    hsep "exec/tests/suite/daybreak.rs" "configured_daybreak_exec" 225 true
      [(Call_separator, "responses", "start_mock_server+next:open-paren", 0);
       (Module_separator, "std", "fs+next:colon-colon", 0); (Call_separator, "fs", "write+next:open-paren", 0);
       (Call_separator, "serde_json", "to_vec+next:open-paren", 0);
       (Module_separator, "std", "fs+next:colon-colon", 0); (Call_separator, "fs", "write+next:open-paren", 0);
       (Call_separator, "serde_json", "to_vec+next:open-paren", 0);
       (Module_separator, "std", "fs+next:colon-colon", 0); (Call_separator, "fs", "write+next:open-paren", 0);
       (Type_separator, "wiremock", "Mock+next:colon-colon", 0);
       (Call_separator, "Mock", "given+next:open-paren", 0);
       (Module_separator, "wiremock", "matchers+next:colon-colon", 0);
       (Call_separator, "matchers", "method+next:open-paren", 0);
       (Module_separator, "wiremock", "matchers+next:colon-colon", 0);
       (Call_separator, "matchers", "path+next:open-paren", 0);
       (Type_separator, "wiremock", "ResponseTemplate+next:colon-colon", 0);
       (Call_separator, "ResponseTemplate", "new+next:open-paren", 0);
       (Type_separator, "wiremock", "Mock+next:colon-colon", 0);
       (Call_separator, "Mock", "given+next:open-paren", 0);
       (Module_separator, "wiremock", "matchers+next:colon-colon", 0);
       (Call_separator, "matchers", "method+next:open-paren", 0);
       (Module_separator, "wiremock", "matchers+next:colon-colon", 0);
       (Call_separator, "matchers", "path+next:open-paren", 0);
       (Type_separator, "wiremock", "ResponseTemplate+next:colon-colon", 0);
       (Call_separator, "ResponseTemplate", "new+next:open-paren", 0)];

    (* exec/tests/suite/ephemeral.rs *)
    hsep "exec/tests/suite/ephemeral.rs" "exec_sse_response" 10 false
      [(Call_separator, "responses", "sse+next:open-paren", 0);
       (Call_separator, "responses", "ev_response_created+next:open-paren", 0);
       (Call_separator, "responses", "ev_assistant_message+next:open-paren", 0);
       (Call_separator, "responses", "ev_completed+next:open-paren", 0)];
    hsep "exec/tests/suite/ephemeral.rs" "session_rollout_count" 18 false
      [(Call_separator, "WalkDir", "new+next:open-paren", 0);
       (Terminal_separator, "Result", "ok+next:close-paren", 0)];

    (* exec/tests/suite/resume.rs *)
    hsep "exec/tests/suite/resume.rs" "find_session_file_containing_marker" 20 false
      [(Call_separator, "WalkDir", "new+next:open-paren", 0);
       (Module_separator, "std", "fs+next:colon-colon", 1);
       (Call_separator, "fs", "read_to_string+next:open-paren", 1);
       (Call_separator, "serde_json", "from_str+next:open-paren", 2);
       (Terminal_separator, "ToString", "to_string+next:close-paren", 2)];
    hsep "exec/tests/suite/resume.rs" "extract_conversation_id" 68 false
      [(Module_separator, "std", "fs+next:colon-colon", 0);
       (Call_separator, "fs", "read_to_string+next:open-paren", 0);
       (Call_separator, "serde_json", "from_str+next:open-paren", 0)];
    hsep "exec/tests/suite/resume.rs" "last_user_image_count" 80 false
      [(Module_separator, "std", "fs+next:colon-colon", 0);
       (Call_separator, "fs", "read_to_string+next:open-paren", 0);
       (Call_separator, "serde_json", "from_str+next:open-paren", 1)];
    hsep "exec/tests/suite/resume.rs" "exec_sse_response" 113 false
      [(Call_separator, "responses", "sse+next:open-paren", 0);
       (Call_separator, "responses", "ev_response_created+next:open-paren", 0);
       (Call_separator, "responses", "ev_assistant_message+next:open-paren", 0);
       (Call_separator, "responses", "ev_completed+next:open-paren", 0)];
    hsep "exec/tests/suite/resume.rs" "mount_exec_responses" 123 true
      [(Call_separator, "responses", "mount_sse_sequence+next:open-paren", 0)];

    (* exec/tests/suite/sandbox.rs *)
    hsep "exec/tests/suite/sandbox.rs" "spawn_command_under_sandbox" 15 true
      [(Module_separator, "codex_core", "exec+next:colon-colon", 0);
       (Terminal_separator, "exec", "ExecCapturePolicy+next:semi", 0);
       (Module_separator, "codex_core", "exec+next:colon-colon", 0);
       (Terminal_separator, "exec", "ExecParams+next:semi", 0);
       (Module_separator, "codex_core", "exec+next:colon-colon", 0);
       (Terminal_separator, "exec", "build_exec_request+next:semi", 0);
       (Module_separator, "codex_core", "sandboxing+next:colon-colon", 0);
       (Terminal_separator, "sandboxing", "SandboxPermissions+next:semi", 0);
       (Module_separator, "codex_protocol", "config_types+next:colon-colon", 0);
       (Terminal_separator, "config_types", "WindowsSandboxLevel+next:semi", 0);
       (Module_separator, "std", "process+next:colon-colon", 0);
       (Terminal_separator, "process", "Stdio+next:semi", 0);
       (Call_separator, "core_test_support", "find_codex_linux_sandbox_exe+next:open-paren", 0);
       (Type_separator, "io", "Error+next:colon-colon", 0);
       (Call_separator, "Error", "new+next:open-paren", 0);
       (Type_separator, "io", "ErrorKind+next:colon-colon", 0);
       (Terminal_separator, "ErrorKind", "NotFound+next:comma", 0);
       (Terminal_separator, "ExecCapturePolicy", "ShellTool+next:comma", 1);
       (Terminal_separator, "SandboxPermissions", "UseDefault+next:comma", 1);
       (Terminal_separator, "WindowsSandboxLevel", "Disabled+next:comma", 1);
       (Call_separator, "PathUri", "from_abs_path+next:open-paren", 0);
       (Module_separator, "codex_protocol", "sandbox+next:colon-colon", 0);
       (Type_separator, "sandbox", "SandboxType+next:colon-colon", 0);
       (Terminal_separator, "SandboxType", "None+next:comma", 0);
       (Type_separator, "io", "Error+next:colon-colon", 0);
       (Call_separator, "Error", "other+next:open-paren", 0);
       (Type_separator, "io", "Error+next:colon-colon", 0);
       (Call_separator, "Error", "new+next:open-paren", 0);
       (Type_separator, "io", "ErrorKind+next:colon-colon", 0);
       (Terminal_separator, "ErrorKind", "InvalidInput+next:comma", 0);
       (Module_separator, "tokio", "process+next:colon-colon", 0);
       (Type_separator, "process", "Command+next:colon-colon", 0);
       (Call_separator, "Command", "new+next:open-paren", 0);
       (Type_separator, "io", "Error+next:colon-colon", 0);
       (Call_separator, "Error", "other+next:open-paren", 0);
       (Pattern_separator, "StdioPolicy", "RedirectForShellTool+next:fat-arrow", 1);
       (Call_separator, "Stdio", "null+next:open-paren", 2);
       (Call_separator, "Stdio", "piped+next:open-paren", 2);
       (Call_separator, "Stdio", "piped+next:open-paren", 2);
       (Pattern_separator, "StdioPolicy", "Inherit+next:fat-arrow", 1);
       (Call_separator, "Stdio", "inherit+next:open-paren", 2);
       (Call_separator, "Stdio", "inherit+next:open-paren", 2);
       (Call_separator, "Stdio", "inherit+next:open-paren", 2)];
    hsep "exec/tests/suite/sandbox.rs" "linux_sandbox_test_env" 101 true
      [(Call_separator, "AbsolutePathBuf", "current_dir+next:open-paren", 0);
       (Call_separator, "PermissionProfile", "read_only+next:open-paren", 0);
       (Call_separator, "HashMap", "new+next:open-paren", 0);
       (Call_separator, "HashMap", "new+next:open-paren", 1)];
    hsep "exec/tests/suite/sandbox.rs" "can_apply_linux_sandbox_policy" 124 true
      [(Terminal_separator, "StdioPolicy", "RedirectForShellTool+next:comma", 0)];
    hsep "exec/tests/suite/sandbox.rs" "unix_sock_body" 419 false
      [(Call_separator, "libc", "socketpair+next:open-paren", 1);
       (Terminal_separator, "libc", "AF_UNIX+next:comma", 1);
       (Terminal_separator, "libc", "SOCK_DGRAM+next:comma", 1);
       (Type_separator, "io", "Error+next:colon-colon", 1);
       (Call_separator, "Error", "last_os_error+next:open-paren", 1);
       (Call_separator, "libc", "write+next:open-paren", 1);
       (Terminal_separator, "libc", "c_void+next:comma", 1);
       (Type_separator, "io", "Error+next:colon-colon", 1);
       (Call_separator, "Error", "last_os_error+next:open-paren", 1);
       (Call_separator, "libc", "recvfrom+next:open-paren", 1);
       (Terminal_separator, "libc", "c_void+next:comma", 1);
       (Module_separator, "std", "ptr+next:colon-colon", 1);
       (Call_separator, "ptr", "null_mut+next:open-paren", 1);
       (Module_separator, "std", "ptr+next:colon-colon", 1);
       (Call_separator, "ptr", "null_mut+next:open-paren", 1);
       (Type_separator, "io", "Error+next:colon-colon", 1);
       (Call_separator, "Error", "last_os_error+next:open-paren", 1);
       (Call_separator, "libc", "socketpair+next:open-paren", 1);
       (Terminal_separator, "libc", "AF_UNIX+next:comma", 1);
       (Terminal_separator, "libc", "SOCK_STREAM+next:comma", 1);
       (Type_separator, "io", "Error+next:colon-colon", 1);
       (Call_separator, "Error", "last_os_error+next:open-paren", 1);
       (Call_separator, "libc", "write+next:open-paren", 1);
       (Terminal_separator, "libc", "c_void+next:comma", 1);
       (Type_separator, "io", "Error+next:colon-colon", 1);
       (Call_separator, "Error", "last_os_error+next:open-paren", 1);
       (Call_separator, "libc", "recv+next:open-paren", 1);
       (Terminal_separator, "libc", "c_void+next:comma", 1);
       (Type_separator, "io", "Error+next:colon-colon", 1);
       (Call_separator, "Error", "last_os_error+next:open-paren", 1);
       (Call_separator, "libc", "close+next:open-paren", 1);
       (Call_separator, "libc", "close+next:open-paren", 1);
       (Call_separator, "libc", "close+next:open-paren", 1);
       (Call_separator, "libc", "close+next:open-paren", 1)];
    hsep "exec/tests/suite/sandbox.rs" "run_code_under_sandbox" 505 true
      [(Module_separator, "std", "env+next:colon-colon", 0); (Call_separator, "env", "var+next:open-paren", 0);
       (Module_separator, "std", "env+next:colon-colon", 1);
       (Call_separator, "env", "current_exe+next:open-paren", 1);
       (Terminal_separator, "StdioPolicy", "RedirectForShellTool+next:semi", 1);
       (Module_separator, "std", "env+next:colon-colon", 1);
       (Call_separator, "env", "args+next:open-paren", 1);
       (Terminal_separator, "StdioPolicy", "Inherit+next:semi", 2);
       (Call_separator, "AbsolutePathBuf", "current_dir+next:open-paren", 1);
       (Call_separator, "HashMap", "from+next:open-paren", 1)];

    (* exec/tests/suite/seatbelt.rs *)
    hsep "exec/tests/suite/seatbelt.rs" "workspace_fixture" 122 false
      [(Call_separator, "TempDir", "new+next:open-paren", 0);
       (Call_separator, "fs", "create_dir+next:open-paren", 0);
       (Call_separator, "AbsolutePathBuf", "from_absolute_path+next:open-paren", 0)];
    hsep "exec/tests/suite/seatbelt.rs" "permission_profile" 133 false
      [(Call_separator, "FileSystemSandboxPolicy", "read_only+next:open-paren", 0);
       (Call_separator, "FileSystemSandboxEntry", "new+next:open-paren", 0);
       (Terminal_separator, "FileSystemAccessMode", "Write+next:comma", 0);
       (Call_separator, "FileSystemSandboxEntry", "new+next:open-paren", 0);
       (Call_separator, "PermissionProfile", "from_runtime_permissions+next:open-paren", 0);
       (Terminal_separator, "NetworkSandboxPolicy", "Restricted+next:comma", 0)];
    hsep "exec/tests/suite/seatbelt.rs" "denied_glob_profile" 154 false
      [(Struct_separator, "FileSystemPath", "GlobPattern+next:open-brace", 0);
       (Terminal_separator, "FileSystemAccessMode", "Deny+next:comma", 0)];
    hsep "exec/tests/suite/seatbelt.rs" "run_sandboxed_command" 164 true
      [(Terminal_separator, "StdioPolicy", "RedirectForShellTool+next:comma", 0);
       (Call_separator, "HashMap", "new+next:open-paren", 0)];
    hsep "exec/tests/suite/seatbelt.rs" "run_path_command" 184 true
      [];
    hsep "exec/tests/suite/seatbelt.rs" "assert_denied_read" 198 true
      [];
    hsep "exec/tests/suite/seatbelt.rs" "assert_file_contents" 212 false
      [(Call_separator, "fs", "read_to_string+next:open-paren", 0)];
    hsep "exec/tests/suite/seatbelt.rs" "run_shell_command" 216 true
      [];
    hsep "exec/tests/suite/seatbelt.rs" "run_after_policy_applied" 236 true
      [(Terminal_separator, "StdioPolicy", "RedirectForShellTool+next:comma", 0);
       (Call_separator, "HashMap", "new+next:open-paren", 0);
       (Module_separator, "tokio", "time+next:colon-colon", 0);
       (Call_separator, "time", "timeout+next:open-paren", 0);
       (Call_separator, "Duration", "from_secs+next:open-paren", 0);
       (Module_separator, "tokio", "time+next:colon-colon", 2);
       (Call_separator, "time", "sleep+next:open-paren", 2);
       (Call_separator, "Duration", "from_millis+next:open-paren", 2);
       (Call_separator, "fs", "write+next:open-paren", 0)];

    (* exec/tests/suite/server_error_exit.rs *)
    hsep "exec/tests/suite/server_error_exit.rs" "command" 33 false
      [(Module_separator, "tokio", "process+next:colon-colon", 0);
       (Type_separator, "process", "Command+next:colon-colon", 0);
       (Call_separator, "Command", "new+next:open-paren", 0);
       (Call_separator, "Stdio", "null+next:open-paren", 0);
       (Pattern_separator, "Self", "JsonStdout+next:fat-arrow", 1);
       (Pattern_separator, "Self", "HumanStderr+next:fat-arrow", 1);
       (Call_separator, "Stdio", "null+next:open-paren", 1)];
    hsep "exec/tests/suite/server_error_exit.rs" "check_sigterm_cleanup" 102 true
      [(Module_separator, "std", "process+next:colon-colon", 0);
       (Terminal_separator, "process", "Command+next:semi", 0);
       (Module_separator, "tokio", "time+next:colon-colon", 0);
       (Terminal_separator, "time", "timeout_at+next:semi", 0);
       (Macro_separator, "core_test_support", "skip_if_no_network+next:bang", 0);
       (Macro_separator, "core_test_support", "skip_if_sandbox+next:bang", 0);
       (Call_separator, "responses", "start_mock_server+next:open-paren", 0);
       (Call_separator, "Command", "new+next:open-paren", 0);
       (Module_separator, "tokio", "net+next:colon-colon", 0);
       (Module_separator, "net", "unix+next:colon-colon", 0);
       (Module_separator, "unix", "pipe+next:colon-colon", 0);
       (Type_separator, "pipe", "OpenOptions+next:colon-colon", 0);
       (Call_separator, "OpenOptions", "new+next:open-paren", 0);
       (Macro_separator, "serde_json", "json+next:bang", 0);
       (Call_separator, "responses", "mount_sse_once+next:open-paren", 0);
       (Call_separator, "responses", "sse+next:open-paren", 0);
       (Call_separator, "responses", "ev_function_call+next:open-paren", 0);
       (Call_separator, "responses", "ev_completed+next:open-paren", 0);
       (Call_separator, "Stdio", "piped+next:open-paren", 0);
       (Macro_separator, "tokio", "select+next:bang", 0); (Macro_separator, "anyhow", "bail+next:bang", 1);
       (Module_separator, "tokio", "io+next:colon-colon", 0);
       (Terminal_separator, "io", "AsyncRead+next:plus", 0);
       (Pattern_separator, "BlockedPipe", "JsonStdout+next:fat-arrow", 1);
       (Pattern_separator, "BlockedPipe", "HumanStderr+next:fat-arrow", 1);
       (Call_separator, "Command", "new+next:open-paren", 0);
       (Module_separator, "tokio", "time+next:colon-colon", 0);
       (Type_separator, "time", "Instant+next:colon-colon", 0);
       (Call_separator, "Instant", "now+next:open-paren", 0);
       (Module_separator, "std", "time+next:colon-colon", 0);
       (Type_separator, "time", "Duration+next:colon-colon", 0);
       (Call_separator, "Duration", "from_secs+next:open-paren", 0)];

    (* exec/tests/suite/worktree.rs *)
    hsep "exec/tests/suite/worktree.rs" "git" 24 false
      [(Call_separator, "Command", "new+next:open-paren", 0);
       (Call_separator, "String", "from_utf8_lossy+next:open-paren", 0)];
    hsep "exec/tests/suite/worktree.rs" "started_thread" 43 false
      [(Call_separator, "String", "from_utf8_lossy+next:open-paren", 0);
       (Call_separator, "String", "from_utf8+next:open-paren", 0);
       (Module_separator, "serde_json", "from_str+next:colon-colon", 0);
       (Turbofish_separator, "from_str", "<+next:turbofish", 0);
       (Turbofish_separator, "collect", "<+next:turbofish", 0);
       (Terminal_separator, "str", "to_owned+next:close-paren", 0)];
  ]

let live_helper_path_separator_case_count =
  List.length live_helper_path_separator_cases

let key file name line =
  file ^ "\t" ^ name ^ "\t" ^ string_of_int line

let row_keys =
  List.sort String.compare
    (List.map
       (fun c -> key c.hsep_file c.hsep_name c.hsep_line)
       live_helper_path_separator_cases)

let all_entries =
  List.concat_map (fun c -> c.hsep_entries)
    live_helper_path_separator_cases

let kind_count kind =
  List.length
    (List.filter (fun (k, _, _, _) -> k = kind)
       all_entries)

let kind_cases kind =
  List.length
    (List.filter
       (fun c ->
         List.exists (fun (k, _, _, _) -> k = kind)
           c.hsep_entries)
       live_helper_path_separator_cases)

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

let distinct strings =
  List.length (List.sort_uniq String.compare strings)

let domain_entries domain =
  List.fold_left
    (fun acc c ->
      acc
      + if domain_of_file c.hsep_file = domain then
          List.length c.hsep_entries
        else 0)
    0 live_helper_path_separator_cases

let domain_kind_count domain kind =
  List.fold_left
    (fun acc c ->
      acc
      + if domain_of_file c.hsep_file = domain then
          List.length
            (List.filter
               (fun (k, _, _, _) -> k = kind)
               c.hsep_entries)
        else 0)
    0 live_helper_path_separator_cases

let domain_rows domain =
  List.length
    (List.filter
       (fun c -> domain_of_file c.hsep_file = domain)
       live_helper_path_separator_cases)

let domain_cases_with_entries domain =
  List.length
    (List.filter
       (fun c ->
         domain_of_file c.hsep_file = domain
         && c.hsep_entries <> [])
       live_helper_path_separator_cases)

let cases_with_kind_count n =
  List.length
    (List.filter
       (fun c ->
         List.length
           (List.sort_uniq compare
              (List.map (fun (k, _, _, _) -> k)
                 c.hsep_entries))
         = n)
       live_helper_path_separator_cases)

let entries_of_async async_ =
  List.fold_left
    (fun acc c ->
      acc
      + if c.hsep_async = async_ then
          List.length c.hsep_entries
        else 0)
    0 live_helper_path_separator_cases

let max_entries =
  List.fold_left
    (fun acc c -> max acc (List.length c.hsep_entries))
    0 live_helper_path_separator_cases

let depth_count n =
  List.length
    (List.filter (fun (_, _, _, d) -> d = n)
       all_entries)

let live_helper_path_separator_goldens_check () =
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
  let round67_keys =
    List.sort String.compare
      (List.map
         (fun c ->
           let open
             Codex_cli_live_test_helper_mut_surface
           in
           key c.hmut_file c.hmut_name c.hmut_line)
         Codex_cli_live_test_helper_mut_surface
         .live_helper_mut_cases)
  in
  [
    ( "141 helper rows, set equals round-20 Helper_fn \
       registry and round-67 rows",
      live_helper_path_separator_case_count = 141
      && row_keys = registry_keys
      && row_keys = round67_keys );
    ( "row order and async flags agree with round 67, \
       55 async",
      List.length
        (List.filter (fun c -> c.hsep_async)
           live_helper_path_separator_cases)
      = 55
      && List.for_all2
           (fun c d ->
             let open
               Codex_cli_live_test_helper_mut_surface
             in
             c.hsep_file = d.hmut_file
             && c.hsep_name = d.hmut_name
             && c.hsep_line = d.hmut_line
             && c.hsep_async = d.hmut_async)
           live_helper_path_separator_cases
           Codex_cli_live_test_helper_mut_surface
           .live_helper_mut_cases );
    ( "1206 entries in 125 helpers, 16 spelling none",
      List.length all_entries = 1206
      && List.length
           (List.filter
              (fun c -> c.hsep_entries <> [])
              live_helper_path_separator_cases)
         = 125 );
    ( "async 800 against sync 406 entries, 51 async \
       and 74 sync helpers carrying",
      entries_of_async true = 800
      && entries_of_async false = 406
      && List.length
           (List.filter
              (fun c -> c.hsep_async && c.hsep_entries <> [])
              live_helper_path_separator_cases)
         = 51
      && List.length
           (List.filter
              (fun c ->
                (not c.hsep_async) && c.hsep_entries <> [])
              live_helper_path_separator_cases)
         = 74 );
    ( "849 integration, 241 exec, 68 support, 48 \
       doctor entries",
      domain_entries Integration_helper = 849
      && domain_entries Exec_helper = 241
      && domain_entries Support_helper = 68
      && domain_entries Doctor_helper = 48 );
    ( "95/32/5/9 rows, 83/28/5/9 carrying entries by \
       domain",
      domain_rows Integration_helper = 95
      && domain_rows Exec_helper = 32
      && domain_rows Doctor_helper = 5
      && domain_rows Support_helper = 9
      && domain_cases_with_entries Integration_helper
         = 83
      && domain_cases_with_entries Exec_helper = 28
      && domain_cases_with_entries Doctor_helper = 5
      && domain_cases_with_entries Support_helper = 9 );
    ( "39 files define helpers, 38 carry entries",
      distinct
        (List.map (fun c -> c.hsep_file)
           live_helper_path_separator_cases)
      = 39
      && distinct
           (List.map (fun c -> c.hsep_file)
              (List.filter
                 (fun c -> c.hsep_entries <> [])
                 live_helper_path_separator_cases))
         = 38 );
    ( "max 219 entries, worktree fork and daemon \
       startup hold 350 of 1206",
      max_entries = 219
      && List.fold_left
           (fun acc c ->
             acc
             + if
                 c.hsep_name = "worktree_start_and_fork"
                 || c.hsep_name = "daemon_startup"
               then List.length c.hsep_entries
               else 0)
           0 live_helper_path_separator_cases
         = 350 );
    ( "Call 666 in 119, Module 204 in 58",
      kind_count Call_separator = 666
      && kind_cases Call_separator = 119
      && kind_count Module_separator = 204
      && kind_cases Module_separator = 58 );
    ( "Type 81 in 37, Terminal 104 in 36",
      kind_count Type_separator = 81
      && kind_cases Type_separator = 37
      && kind_count Terminal_separator = 104
      && kind_cases Terminal_separator = 36 );
    ( "Macro 44, Pattern 41, Turbofish 35",
      kind_count Macro_separator = 44
      && kind_cases Macro_separator = 14
      && kind_count Pattern_separator = 41
      && kind_cases Pattern_separator = 8
      && kind_count Turbofish_separator = 35
      && kind_cases Turbofish_separator = 10 );
    ( "Variant call 22, Struct 8, Group 1",
      kind_count Variant_call_separator = 22
      && kind_cases Variant_call_separator = 9
      && kind_count Struct_separator = 8
      && kind_cases Struct_separator = 6
      && kind_count Group_separator = 1
      && kind_cases Group_separator = 1 );
    ( "subjects fs 136, std 115, serde_json and \
       String 61 each",
      subject_count "fs" = 136
      && subject_count "std" = 115
      && subject_count "serde_json" = 61
      && subject_count "String" = 61
      && subject_count "tokio" = 48
      && subject_count "Command" = 46 );
    ( "details new 151, fs module 81, write 63",
      detail_count "new+next:open-paren" = 151
      && detail_count "fs+next:colon-colon" = 81
      && detail_count "write+next:open-paren" = 63
      && detail_count "from_utf8_lossy+next:open-paren"
         = 38
      && detail_count "cargo_bin+next:open-paren" = 28 );
    ( "154 distinct subjects, fs 136 the mode; 270 \
       distinct details",
      distinct (List.map (fun (_, s, _, _) -> s)
                  all_entries)
      = 154
      && distinct (List.map (fun (_, _, d, _) -> d)
                     all_entries)
         = 270 );
    ( "following forms open-paren 688, colon-colon \
       285, bang 44, fat-arrow 28",
      detail_contains_count "+next:open-paren" = 688
      && detail_contains_count "+next:colon-colon" = 285
      && detail_contains_count "+next:bang" = 44
      && detail_contains_count "+next:fat-arrow" = 28
      && detail_contains_count "+next:turbofish" = 35 );
    ( "one kind in 41 helpers, two in 46, three in \
       14, none in 16, all ten in 1",
      cases_with_kind_count 1 = 41
      && cases_with_kind_count 2 = 46
      && cases_with_kind_count 3 = 14
      && cases_with_kind_count 0 = 16
      && cases_with_kind_count 10 = 1
      && cases_with_kind_count 9 = 1 );
    ( "doctor call and module led, no pattern or \
       turbofish; group integration only",
      domain_kind_count Doctor_helper Call_separator
      = 29
      && domain_kind_count Doctor_helper
           Module_separator
         = 15
      && domain_kind_count Doctor_helper
           Pattern_separator
         = 0
      && domain_kind_count Doctor_helper
           Turbofish_separator
         = 0
      && domain_kind_count Integration_helper
           Group_separator
         = 1
      && domain_kind_count Exec_helper
           Pattern_separator
         = 6 );
    ( "Self subject 4, no crate super or self path",
      subject_count "Self" = 4
      && subject_count "crate" = 0
      && subject_count "super" = 0
      && subject_count "self" = 0
      && detail_count "for_backend+next:open-paren" = 2
      && detail_count "JsonStdout+next:fat-arrow" = 2 );
    ( "macro subjects serde_json and anyhow 14 each, \
       tokio 8",
      detail_count "json+next:bang" = 14
      && detail_count "ensure+next:bang" = 8
      && detail_count "bail+next:bang" = 6
      && detail_count "select+next:bang" = 7
      && subject_count "anyhow" = 28 );
    ( "chain separators 1170, turbofish and group \
       break 36; intermediate 285",
      List.length all_entries
      - kind_count Turbofish_separator
      - kind_count Group_separator
      = 1170
      && kind_count Module_separator
         + kind_count Type_separator
         = 285
      && kind_count Call_separator
         + kind_count Variant_call_separator
         = 688 );
    ( "brace depth 0/1/2/3 as 689/256/136/41, \
       deepest 8 holds 8",
      depth_count 0 = 689
      && depth_count 1 = 256
      && depth_count 2 = 136
      && depth_count 3 = 41
      && depth_count 5 = 43
      && depth_count 8 = 8
      && depth_count 9 = 0 );
  ]
