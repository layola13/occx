(* Cli completeness deepening round 70: live-test
   helper-body comma surface (2026-12-26; upstream
   52baeae).

   Remaining untranscribed cli surface was 0; rounds
   20/22/24/26-69 transcribed the helper definitions,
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
   underscore, self/Self, mut, path-separator and dot
   surfaces, but no round registered every comma the
   141 helper fns themselves spell in-body -- round 56
   entered only the 251 trailing commas and counted
   the other 1,380 separators outside its taxonomy.
   This module transcribes that surface 1:1 per
   helper, in body order, over all 67 live-test .rs
   files (string/comment/raw-string aware, nested fn
   bodies excluded from their parent and counted in
   their own row, closure bodies included, attribute
   spans and signature commas excluded; fn census
   reconciles exactly 565 = 424 cases + 141 helpers,
   row set and order equal the round-20 Helper_fn set
   and the round-69 rows with async agreement;
   extractor validated against known totals :: 1,206,
   ? 580, @ 1, 79 standalone underscores, 57 self, 10
   Self, 123 mut, 588 let, 191 await, 1,245
   semicolons and 2,540 single dots): 1,631 entries
   in 127 helpers, the other 14 spelling no comma
   in-body.  Async-led: 52 of 55 async helpers carry
   1,188 entries against 75 of 86 sync carrying 443.
   Domains integration 1,233 entries in 85 helpers,
   exec 266/29, doctor 79/5, support 53/8; 39 files
   define helpers, 37 carry entries; max 358 in
   worktree_start_and_fork, then daemon_startup 245
   -- the two scenario helpers hold 603 of the 1,631.
   The kind is the innermost enclosing delimiter
   (paren, bracket, brace or generic angle) crossed
   with separator against trailing (next token the
   matching closer), the subject the token form left
   of the comma, the detail next:<token form right
   of it>, the int the brace depth of the comma
   inside the helper body (0 at body top level;
   struct and json! braces count, so it is syntactic
   nesting, not block nesting alone).  Head names and
   counts only, no fixture values (string, char and
   number literals fold to their form).

   - Paren_separator 862 in 119 helpers and
     Paren_trailing 150 in 63, the argument-list
     spine: subjects string 550 across all kinds and
     close-paren 478, the fixture-write and builder
     chains; next forms string 623 and ampersand 92.
   - Bracket_separator 275 in 38 and
     Bracket_trailing 39 in 22, the array/vec layer;
     Brace_separator 220 in 31 and Brace_trailing 62
     in 27, the struct/json!/match layer -- the one
     closure-parameter comma (|key, _| in
     daemon_startup env.retain) sits in
     Brace_separator by its enclosing delimiter, no
     pipe container anywhere else.
   - Angle_separator 23 in 11, the generic layer no
     round entered: subjects underscore 18, String 2,
     Value 2 and one angle-close (the nested
     Result<Vec<_>, _> outer comma); next forms
     anyhow 11 (Result<_, anyhow::Error>), underscore
     10, Value 1, String 1; no angle trailing comma
     and no bare comma anywhere -- every one of the
     1,631 sits inside a delimiter.  The 66 generic
     angle opens (prev ident or ::) close as 42
     single > plus 12 >>, the one remaining < being
     the now() < deadline comparison and the other
     two > the round-40 Greater operators.
   - Trailing 251 (paren 150, bracket 39, brace 62)
     reproduces round 56 term for term, and
     separators 1,380 its outside-taxonomy count;
     row set, order and async flags reproduce round
     69 exactly (registered, earlier rounds not
     rewritten).  The comma layer is the
     unregistered surface: 1,631 commas no round
     registered as a surface, in particular the 862
     paren separators and the 23 angle separators.
     Goldens cross-check the row set against the
     round-20 Helper_fn registry and the round-69
     rows (exact set and order equality on
     file/name/line, async agreement) and pin every
     kind, subject and shape, per-domain splits and
     depths.  Nothing here runs a test; live replay
     of the 424 stays with the differential loop.

   Reuse: ococ has no codex live-test surface;
   nothing carried verbatim per lion criterion, no
   link to ocaml_opencode_lib.  New-write share:
   100% (helper comma data is upstream semantics
   copied 1:1; head names and counts only, no
   fixture values). *)

type helper_comma_kind =
  | Paren_separator
  | Paren_trailing
  | Bracket_separator
  | Bracket_trailing
  | Brace_separator
  | Brace_trailing
  | Angle_separator

type helper_comma_domain =
  | Doctor_helper
  | Integration_helper
  | Exec_helper
  | Support_helper

type live_helper_comma_case = {
  hcomma_file : string;
  hcomma_name : string;
  hcomma_line : int;
  hcomma_async : bool;
  hcomma_entries :
    (helper_comma_kind * string * string * int) list;
      (* kind, left token form, next token form,
         brace depth, in body order *)
}

let hcomma file name line async_ entries =
  {
    hcomma_file = file;
    hcomma_name = name;
    hcomma_line = line;
    hcomma_async = async_;
    hcomma_entries = entries;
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

let live_helper_comma_cases =
  [


    (* cli/tests/app_server.rs *)
    hcomma "cli/tests/app_server.rs" "codex_command" 14 false
      [(Paren_separator, "string", "next:codex_home", 0)];

    (* cli/tests/app_server_daemon/package.rs *)
    hcomma "cli/tests/app_server_daemon/package.rs" "packaged_daemon_launch" 21 false
      [(Bracket_separator, "string", "next:string", 0); (Bracket_separator, "string",
       "next:string", 0); (Paren_separator, "close-paren", "next:package", 0); (Paren_trailing,
       "close-paren", "next:close-paren", 0); (Bracket_separator, "string", "next:string", 0);
       (Bracket_separator, "string", "next:string", 0); (Bracket_trailing, "string",
       "next:close-bracket", 0); (Paren_separator, "close-paren", "next:string", 1);
       (Paren_separator, "string", "next:std", 0); (Paren_separator, "ARCH", "next:if", 0);
       (Paren_separator, "close-paren", "next:serde_json", 0); (Brace_separator, "close-paren",
       "next:string", 1); (Brace_separator, "target", "next:string", 1); (Paren_trailing, "try",
       "next:close-paren", 0); (Paren_separator, "package", "next:standalone", 1);
       (Bracket_separator, "string", "next:string", 2); (Paren_separator, "close-paren",
       "next:string", 3); (Paren_separator, "close-paren", "next:string", 0); (Paren_trailing,
       "string", "next:close-paren", 0); (Bracket_separator, "string", "next:string", 0);
       (Bracket_separator, "string", "next:action", 0); (Paren_separator, "close-paren",
       "next:string", 0); (Paren_separator, "string", "next:String", 0); (Paren_separator,
       "close-paren", "next:initial", 0); (Paren_separator, "initial_root",
       "next:initial_pid_file", 0); (Paren_separator, "dedicated", "next:string", 1);
       (Brace_separator, "close-paren", "next:InitialDaemon", 1); (Paren_separator, "standalone",
       "next:string", 1); (Brace_trailing, "close-paren", "next:close-brace", 1);
       (Paren_separator, "close-bracket", "next:initial_root", 0); (Paren_separator, "try",
       "next:cli_before", 0); (Paren_separator, "try", "next:cli_selection", 0); (Brace_trailing,
       "close-paren", "next:close-brace", 1); (Bracket_separator, "string", "next:string", 1);
       (Bracket_separator, "string", "next:string", 1); (Bracket_separator, "string",
       "next:string", 1); (Paren_separator, "try", "next:original_pid", 1); (Paren_separator,
       "try", "next:original", 1); (Bracket_separator, "string", "next:string", 1);
       (Bracket_separator, "string", "next:string", 1); (Bracket_separator, "string",
       "next:string", 1); (Bracket_separator, "string", "next:string", 1); (Paren_separator,
       "try", "next:original_pid", 1); (Paren_separator, "try", "next:original", 1);
       (Paren_separator, "close-paren", "next:string", 1); (Paren_trailing, "string",
       "next:close-paren", 1); (Bracket_separator, "string", "next:string", 1);
       (Bracket_separator, "string", "next:string", 1); (Bracket_separator, "string",
       "next:string", 1); (Bracket_separator, "string", "next:string", 1); (Paren_separator,
       "close-paren", "next:string", 1); (Paren_separator, "string", "next:String", 1);
       (Paren_separator, "close-bracket", "next:string", 1); (Paren_separator, "try",
       "next:original_pid", 1); (Paren_separator, "close-bracket", "next:current", 1);
       (Paren_separator, "try", "next:original", 1); (Paren_separator, "try",
       "next:settings_before", 1); (Paren_separator, "try", "next:string", 1); (Paren_separator,
       "try", "next:string", 2); (Paren_separator, "close-bracket", "next:string", 1);
       (Paren_separator, "close-bracket", "next:string", 1); (Paren_separator, "try",
       "next:cli_selection", 1); (Paren_separator, "close-bracket", "next:false", 1)];

    (* cli/tests/app_server_daemon/support.rs *)
    hcomma "cli/tests/app_server_daemon/support.rs" "new" 24 false
      [(Paren_separator, "string", "next:std", 1); (Paren_separator, "string", "next:std", 1);
       (Paren_separator, "codex_source", "next:ampersand", 1); (Paren_separator, "string",
       "next:home", 1); (Paren_separator, "close-paren", "next:string", 1); (Paren_separator,
       "codex_source", "next:ampersand", 0); (Paren_separator, "codex_source", "next:ampersand",
       1); (Paren_separator, "close-paren", "next:ampersand", 0); (Paren_separator, "close-paren",
       "next:standalone", 0); (Paren_trailing, "close-paren", "next:close-paren", 0);
       (Paren_separator, "close-paren", "next:string", 0); (Brace_separator, "home", "next:codex",
       1); (Brace_separator, "codex", "next:unmanaged", 1); (Brace_trailing, "None",
       "next:close-brace", 1)];
    hcomma "cli/tests/app_server_daemon/support.rs" "command" 75 false
      [(Paren_separator, "string", "next:self", 0)];
    hcomma "cli/tests/app_server_daemon/support.rs" "lifecycle" 81 false
      [(Bracket_separator, "string", "next:string", 0); (Bracket_separator, "string",
       "next:action", 0); (Paren_separator, "close-paren", "next:string", 0); (Paren_separator,
       "string", "next:String", 0)];
    hcomma "cli/tests/app_server_daemon/support.rs" "pid" 94 false
      [];
    hcomma "cli/tests/app_server_daemon/support.rs" "drop" 104 false
      [(Paren_separator, "pid", "next:libc", 1)];
    hcomma "cli/tests/app_server_daemon/support.rs" "signal" 116 false
      [(Paren_separator, "raw_pid", "next:signal", 1); (Paren_separator, "number", "next:string",
       0); (Paren_separator, "string", "next:std", 0)];
    hcomma "cli/tests/app_server_daemon/support.rs" "wait_for_exit" 126 false
      [(Bracket_separator, "string", "next:ampersand", 1); (Bracket_separator, "close-paren",
       "next:string", 1); (Bracket_separator, "string", "next:string", 1); (Paren_separator,
       "deadline", "next:string", 1)];

    (* cli/tests/app_server_daemon_windows.rs *)
    hcomma "cli/tests/app_server_daemon_windows.rs" "drop" 56 false
      [];

    (* cli/tests/cloud_config.rs *)
    hcomma "cli/tests/cloud_config.rs" "for_backend" 59 true
      [(Paren_separator, "string", "next:server", 0); (Paren_separator, "close-paren",
       "next:ampersand", 0); (Paren_separator, "close-paren", "next:Some", 0); (Paren_separator,
       "close-paren", "next:Vec", 0); (Paren_separator, "close-paren", "next:ConfigLoadOptions",
       0); (Paren_trailing, "close-paren", "next:close-paren", 0); (Paren_separator,
       "close-paren", "next:ChatGptAuthFixture", 0); (Paren_separator, "close-paren",
       "next:AuthCredentialsStoreMode", 0); (Paren_trailing, "File", "next:close-paren", 0);
       (Paren_separator, "string", "next:server", 0); (Brace_separator, "server",
       "next:codex_home", 1); (Brace_separator, "codex_home", "next:user_config", 1);
       (Brace_separator, "user_config", "next:mcp_url", 1); (Brace_trailing, "mcp_url",
       "next:close-brace", 1)];
    hcomma "cli/tests/cloud_config.rs" "new" 105 true
      [(Paren_separator, "string", "next:string", 0); (Paren_separator, "string", "next:string",
       0); (Brace_separator, "string", "next:string", 3); (Brace_separator, "string",
       "next:string", 3); (Brace_trailing, "managed_config", "next:close-brace", 3);
       (Brace_trailing, "close-bracket", "next:close-brace", 2); (Brace_trailing, "close-brace",
       "next:close-brace", 1)];
    hcomma "cli/tests/cloud_config.rs" "command" 142 false
      [(Paren_separator, "string", "next:self", 0); (Paren_separator, "string", "next:string", 0);
       (Paren_separator, "string", "next:string", 0)];
    hcomma "cli/tests/cloud_config.rs" "output" 160 true
      [(Paren_separator, "close-paren", "next:string", 0); (Paren_separator, "string",
       "next:args", 0); (Paren_separator, "close-paren", "next:output", 0); (Paren_separator,
       "status", "next:String", 0); (Paren_separator, "close-paren", "next:String", 0);
       (Paren_trailing, "close-paren", "next:close-paren", 0)];
    hcomma "cli/tests/cloud_config.rs" "assert_user_config_unchanged" 173 false
      [(Paren_separator, "try", "next:self", 0)];
    hcomma "cli/tests/cloud_config.rs" "mock_startup_bundle" 475 true
      [(Brace_separator, "string", "next:string", 3); (Brace_separator, "string", "next:string",
       3); (Paren_separator, "string", "next:string", 0); (Brace_separator, "close-paren",
       "next:string", 1); (Brace_trailing, "close-paren", "next:close-brace", 1)];
    hcomma "cli/tests/cloud_config.rs" "successful_json" 535 true
      [(Paren_separator, "close-paren", "next:string", 0)];
    hcomma "cli/tests/cloud_config.rs" "check_registration" 764 true
      [(Paren_separator, "config", "next:requirements", 0); (Paren_separator, "server",
       "next:number", 1); (Paren_separator, "number", "next:config", 1); (Paren_separator,
       "config", "next:requirements", 1); (Paren_separator, "string", "next:registration_auth",
       0); (Paren_separator, "close-paren", "next:format", 0); (Paren_separator, "string",
       "next:fixture", 0); (Paren_trailing, "close-paren", "next:close-paren", 0);
       (Bracket_separator, "string", "next:string", 0); (Bracket_separator, "string",
       "next:ampersand", 0); (Bracket_separator, "close-paren", "next:string", 0);
       (Bracket_separator, "string", "next:string", 0); (Bracket_trailing, "string",
       "next:close-bracket", 0); (Paren_separator, "string", "next:string", 0); (Paren_separator,
       "close-paren", "next:command", 0); (Paren_separator, "close-paren", "next:string", 0);
       (Paren_separator, "paths", "next:expected_paths", 0)];

    (* cli/tests/common/remote_exec.rs *)
    hcomma "cli/tests/common/remote_exec.rs" "start" 38 true
      [(Paren_trailing, "try", "next:close-paren", 0); (Paren_trailing, "close-paren",
       "next:close-paren", 0); (Bracket_separator, "string", "next:string", 0);
       (Bracket_separator, "string", "next:string", 0); (Paren_separator, "close-paren",
       "next:async", 0); (Paren_separator, "string", "next:socket_path", 0); (Brace_separator,
       "false", "next:endpoint", 1); (Brace_separator, "close-brace", "next:client_name", 1);
       (Brace_separator, "close-paren", "next:client_version", 1); (Brace_separator,
       "close-paren", "next:experimental_api", 1); (Brace_separator, "true",
       "next:mcp_server_openai_form_elicitation", 1); (Brace_separator, "false",
       "next:opt_out_notification_methods", 1); (Brace_separator, "close-paren",
       "next:channel_capacity", 1); (Brace_trailing, "DEFAULT_IN_PROCESS_CHANNEL_CAPACITY",
       "next:close-brace", 1); (Brace_separator, "close-paren", "next:params", 1);
       (Brace_trailing, "close-paren", "next:close-brace", 1); (Brace_separator, "endpoint",
       "next:caller_home", 1); (Brace_separator, "try", "next:requests", 1); (Brace_separator,
       "requests", "next:codex", 1); (Brace_separator, "close-paren", "next:_server", 1);
       (Brace_separator, "server", "next:_model", 1); (Brace_trailing, "model",
       "next:close-brace", 1); (Paren_separator, "close-brace", "next:app", 0); (Paren_separator,
       "app", "next:started", 0); (Paren_trailing, "id", "next:close-paren", 0)];
    hcomma "cli/tests/common/remote_exec.rs" "caller_command" 109 false
      [(Paren_separator, "string", "next:self", 0)];

    (* cli/tests/daemon_startup.rs *)
    hcomma "cli/tests/daemon_startup.rs" "check_terminal_resume_procfs" 16 false
      [(Paren_separator, "try", "next:executable", 0); (Paren_separator, "try", "next:cwd", 0);
       (Paren_separator, "key", "next:value", 0); (Paren_separator, "string", "next:string", 0);
       (Bracket_separator, "close-paren", "next:open-paren", 0); (Paren_separator, "string",
       "next:string", 0); (Paren_trailing, "close-paren", "next:close-paren", 0);
       (Bracket_separator, "close-paren", "next:open-paren", 0); (Paren_separator, "string",
       "next:string", 0); (Bracket_trailing, "close-paren", "next:close-bracket", 0);
       (Paren_separator, "close-paren", "next:string", 1)];
    hcomma "cli/tests/daemon_startup.rs" "daemon_startup" 241 true
      [(Paren_separator, "string", "next:home", 0); (Paren_separator, "close-paren",
       "next:string", 0); (Paren_separator, "command", "next:string", 0); (Paren_separator,
       "command", "next:string", 0); (Paren_separator, "close-paren", "next:string", 1);
       (Paren_trailing, "string", "next:close-paren", 1); (Paren_trailing, "string",
       "next:close-paren", 1); (Bracket_separator, "try", "next:app_test_support", 1);
       (Paren_trailing, "string", "next:close-paren", 1); (Bracket_trailing, "try",
       "next:close-bracket", 1); (Paren_trailing, "await", "next:close-paren", 1);
       (Paren_separator, "close-paren", "next:format", 0); (Paren_separator, "string", "next:if",
       0); (Paren_separator, "close-brace", "next:if", 0); (Paren_separator, "string",
       "next:model", 1); (Paren_trailing, "close-paren", "next:close-paren", 1); (Paren_separator,
       "command", "next:string", 0); (Paren_separator, "close-brace", "next:serde_json", 0);
       (Paren_separator, "try", "next:if", 0); (Paren_trailing, "close-brace", "next:close-paren",
       0); (Paren_trailing, "close-paren", "next:close-paren", 0); (Paren_separator, "command",
       "next:string", 0); (Paren_separator, "close-paren", "next:string", 1); (Paren_trailing,
       "string", "next:close-paren", 1); (Angle_separator, "_", "next:_", 0); (Bracket_separator,
       "string", "next:string", 0); (Bracket_separator, "string", "next:string", 0);
       (Bracket_separator, "string", "next:string", 0); (Bracket_separator, "string",
       "next:string", 0); (Bracket_separator, "string", "next:string", 0); (Bracket_separator,
       "string", "next:string", 0); (Bracket_separator, "string", "next:string", 0);
       (Bracket_separator, "string", "next:string", 0); (Bracket_trailing, "string",
       "next:close-bracket", 0); (Paren_separator, "close-paren", "next:user_home", 1);
       (Paren_separator, "close-paren", "next:user_home", 1); (Paren_separator, "string",
       "next:workspace_path", 1); (Paren_separator, "close-paren", "next:home", 0);
       (Paren_separator, "close-paren", "next:home", 0); (Paren_trailing, "close-paren",
       "next:close-paren", 0); (Paren_separator, "close-paren", "next:string", 0);
       (Paren_separator, "command", "next:string", 0); (Paren_separator, "key", "next:_", 1);
       (Paren_separator, "close-paren", "next:string", 2); (Paren_separator, "close-paren",
       "next:token", 1); (Paren_separator, "close-paren", "next:LEGACY_RESUME_TOKEN", 1);
       (Paren_separator, "close-paren", "next:string", 1); (Paren_separator, "str",
       "next:ampersand", 0); (Paren_separator, "command", "next:string", 0); (Paren_separator,
       "codex", "next:ampersand", 1); (Paren_separator, "codex", "next:ampersand", 1);
       (Paren_separator, "codex", "next:ampersand", 1); (Paren_separator, "close-paren",
       "next:if", 2); (Paren_trailing, "close-brace", "next:close-paren", 2); (Paren_separator,
       "command", "next:string", 1); (Paren_separator, "close-paren", "next:string", 3);
       (Paren_separator, "close-paren", "next:string", 3); (Paren_separator, "close-paren",
       "next:string", 3); (Paren_separator, "close-paren", "next:string", 3); (Bracket_separator,
       "string", "next:string", 2); (Bracket_separator, "string", "next:string", 2);
       (Paren_separator, "close-paren", "next:string", 2); (Paren_separator, "string",
       "next:String", 2); (Paren_separator, "command", "next:string", 1); (Paren_trailing, "try",
       "next:close-paren", 3); (Paren_separator, "close-paren", "next:string", 3);
       (Bracket_separator, "string", "next:string", 2); (Bracket_separator, "string",
       "next:string", 2); (Bracket_separator, "string", "next:missing_id", 2); (Bracket_separator,
       "string", "next:string", 2); (Bracket_separator, "string", "next:string", 2);
       (Bracket_separator, "string", "next:string", 2); (Bracket_separator, "string",
       "next:string", 2); (Bracket_separator, "string", "next:string", 2); (Bracket_separator,
       "close-paren", "next:string", 2); (Paren_separator, "MODEL_LABEL", "next:string", 2);
       (Bracket_separator, "string", "next:string", 2); (Bracket_separator, "string",
       "next:string", 2); (Bracket_separator, "string", "next:string", 2); (Bracket_separator,
       "string", "next:string", 2); (Bracket_separator, "string", "next:string", 2);
       (Bracket_separator, "string", "next:string", 2); (Paren_separator, "string", "next:string",
       2); (Paren_separator, "MODEL_LABEL", "next:string", 2); (Paren_separator, "string",
       "next:string", 2); (Bracket_separator, "close-paren", "next:string", 2);
       (Bracket_separator, "close-paren", "next:string", 2); (Bracket_separator, "close-paren",
       "next:string", 3); (Paren_separator, "string", "next:string", 2); (Bracket_separator,
       "close-paren", "next:string", 2); (Paren_separator, "string", "next:string", 2);
       (Paren_separator, "MODEL_LABEL", "next:string", 2); (Paren_separator, "string",
       "next:string", 2); (Paren_separator, "MODEL_LABEL", "next:string", 2); (Paren_separator,
       "string", "next:string", 2); (Paren_separator, "string", "next:string", 2);
       (Paren_separator, "string", "next:string", 3); (Paren_separator, "string", "next:string",
       2); (Bracket_separator, "close-paren", "next:string", 2); (Bracket_separator,
       "close-paren", "next:string", 2); (Paren_separator, "string", "next:string", 2);
       (Paren_separator, "string", "next:string", 2); (Paren_separator, "string", "next:string",
       2); (Paren_separator, "string", "next:string", 2); (Paren_separator, "string",
       "next:string", 2); (Paren_separator, "string", "next:string", 2); (Paren_separator,
       "string", "next:string", 2); (Paren_separator, "string", "next:string", 2);
       (Paren_separator, "string", "next:string", 2); (Paren_separator, "string", "next:string",
       3); (Paren_separator, "MODEL_LABEL", "next:string", 2); (Paren_separator, "MODEL_LABEL",
       "next:string", 2); (Bracket_separator, "close-paren", "next:string", 3);
       (Bracket_separator, "close-paren", "next:string", 3); (Brace_separator, "string",
       "next:string", 3); (Brace_separator, "string", "next:string", 3); (Brace_separator,
       "string", "next:_", 3); (Brace_trailing, "close-paren", "next:close-brace", 3);
       (Paren_separator, "string", "next:input", 2); (Paren_separator, "MODEL_LABEL",
       "next:string", 3); (Paren_separator, "string", "next:string", 2); (Paren_separator,
       "string", "next:string", 2); (Paren_separator, "string", "next:string", 2);
       (Bracket_separator, "close-paren", "next:string", 2); (Brace_separator, "string",
       "next:string", 4); (Brace_separator, "string", "next:string", 4); (Brace_separator,
       "thread_id", "next:string", 5); (Brace_separator, "thread_id", "next:string", 5);
       (Brace_separator, "string", "next:string", 5); (Brace_separator, "workspace_path",
       "next:string", 5); (Brace_separator, "string", "next:string", 5); (Brace_separator,
       "string", "next:string", 5); (Brace_separator, "string", "next:string", 5);
       (Brace_separator, "string", "next:string", 4); (Brace_separator, "string", "next:string",
       4); (Brace_separator, "string", "next:string", 5); (Brace_separator, "string",
       "next:string", 5); (Paren_separator, "close-paren", "next:format", 3); (Paren_trailing,
       "close-paren", "next:close-paren", 3); (Paren_separator, "string", "next:string", 3);
       (Paren_separator, "string", "next:string", 3); (Paren_separator, "MODEL_LABEL",
       "next:string", 2); (Paren_separator, "close-paren", "next:string", 2); (Bracket_separator,
       "close-paren", "next:string", 2); (Bracket_separator, "close-paren", "next:string", 2);
       (Bracket_trailing, "close-paren", "next:close-bracket", 2); (Paren_separator,
       "close-paren", "next:ampersand", 1); (Paren_separator, "args", "next:ampersand", 1);
       (Paren_separator, "workspace_path", "next:ampersand", 1); (Paren_separator, "env",
       "next:ampersand", 1); (Paren_separator, "None", "next:codex_utils_pty", 1);
       (Brace_separator, "number", "next:cols", 2); (Brace_trailing, "number", "next:close-brace",
       2); (Paren_separator, "close-brace", "next:codex_utils_pty", 1); (Paren_trailing,
       "close-paren", "next:close-paren", 1); (Paren_separator, "number", "next:number", 1);
       (Paren_separator, "number", "next:number", 1); (Paren_trailing, "number",
       "next:close-paren", 1); (Paren_separator, "str", "next:ampersand", 1); (Paren_separator,
       "string", "next:string", 1); (Bracket_separator, "close-paren", "next:open-paren", 1);
       (Paren_separator, "string", "next:string", 1); (Bracket_separator, "close-paren",
       "next:open-paren", 1); (Paren_separator, "string", "next:string", 1); (Bracket_separator,
       "close-paren", "next:open-paren", 1); (Paren_separator, "string", "next:string", 1);
       (Bracket_separator, "close-paren", "next:open-paren", 1); (Paren_separator, "string",
       "next:string", 1); (Bracket_trailing, "close-paren", "next:close-bracket", 1);
       (Paren_separator, "timeout", "next:async", 1); (Brace_separator, "bytes",
       "next:open-paren", 4); (Brace_separator, "close-paren", "next:if", 4); (Paren_separator,
       "ready", "next:_", 4); (Paren_separator, "query", "next:reply", 3); (Paren_separator,
       "ready", "next:input", 3); (Bracket_separator, "string", "next:string", 5);
       (Bracket_separator, "string", "next:string", 5); (Paren_separator, "close-paren",
       "next:string", 5); (Paren_separator, "string", "next:String", 5); (Paren_separator,
       "close-paren", "next:string", 5); (Paren_separator, "command", "next:string", 4);
       (Paren_separator, "before", "next:_", 5); (Paren_separator, "close-paren", "next:string",
       5); (Paren_separator, "string", "next:screen", 5); (Paren_separator, "close-paren",
       "next:string", 5); (Paren_separator, "string", "next:screen", 5); (Paren_separator,
       "close-paren", "next:string", 5); (Paren_separator, "close-paren", "next:string", 5);
       (Paren_separator, "string", "next:string", 5); (Paren_separator, "string", "next:string",
       5); (Paren_separator, "string", "next:string", 5); (Paren_separator, "close-brace",
       "next:open-brace", 5); (Paren_separator, "string", "next:transition", 6); (Paren_separator,
       "close-bracket", "next:serde_json", 7); (Brace_separator, "Engine", "next:engine", 6);
       (Bracket_separator, "executable", "next:string", 5); (Bracket_separator, "string",
       "next:id", 5); (Paren_separator, "input", "next:action", 5); (Paren_separator, "string",
       "next:restore", 5); (Bracket_separator, "close-paren", "next:open-paren", 5);
       (Paren_separator, "string", "next:string", 5); (Paren_separator, "_", "next:tail", 7);
       (Paren_separator, "frame", "next:_", 7); (Paren_separator, "body", "next:mac", 8);
       (Paren_separator, "close-paren", "next:string", 8); (Paren_separator, "owner", "next:time",
       8); (Paren_separator, "pid", "next:ampersand", 9); (Paren_separator, "codex",
       "next:ampersand", 9); (Paren_separator, "workspace_path", "next:token", 9);
       (Paren_separator, "time", "next:actual", 8); (Paren_separator, "action", "next:string", 8);
       (Paren_separator, "close-paren", "next:string", 5); (Paren_separator, "previous_pid",
       "next:string", 5); (Paren_separator, "string", "next:warning", 6); (Angle_separator, "_",
       "next:anyhow", 4); (Paren_separator, "string", "next:screen", 2); (Paren_separator,
       "command", "next:string", 1); (Paren_separator, "result", "next:Ok", 1); (Paren_separator,
       "close-paren", "next:exit", 2); (Paren_separator, "close-paren", "next:string", 2);
       (Angle_separator, "_", "next:anyhow", 1); (Paren_separator, "session", "next:result", 1);
       (Paren_separator, "string", "next:steps", 1); (Paren_separator, "expected", "next:pipe",
       1); (Paren_separator, "ready", "next:_", 1); (Paren_separator, "close-paren",
       "next:screen", 1); (Paren_trailing, "close-paren", "next:close-paren", 1);
       (Paren_separator, "session", "next:Ok", 0); (Bracket_separator, "string", "next:string",
       0); (Bracket_separator, "string", "next:string", 0); (Paren_separator, "session",
       "next:result", 0); (Bracket_separator, "before", "next:after", 1); (Paren_separator,
       "string", "next:requests", 2); (Paren_separator, "close-paren", "next:string", 1);
       (Brace_separator, "None", "next:WebSearchMode", 2); (Brace_separator, "close-paren",
       "next:WebSearchMode", 2); (Brace_trailing, "close-paren", "next:close-brace", 2);
       (Paren_separator, "phase", "next:request", 1); (Paren_separator, "string", "next:before",
       1); (Bracket_separator, "close-paren", "next:open-paren", 1); (Paren_separator, "string",
       "next:after", 1); (Paren_separator, "close-paren", "next:expected", 2); (Paren_separator,
       "close-paren", "next:string", 2); (Paren_separator, "close-paren", "next:string", 0);
       (Paren_separator, "string", "next:String", 0)];

    (* cli/tests/debug_clear_memories.rs *)
    hcomma "cli/tests/debug_clear_memories.rs" "codex_command" 9 false
      [(Paren_separator, "string", "next:codex_home", 0)];

    (* cli/tests/debug_models.rs *)
    hcomma "cli/tests/debug_models.rs" "codex_command" 6 false
      [(Paren_separator, "string", "next:codex_home", 0)];

    (* cli/tests/doctor_enterprise_network.rs *)
    hcomma "cli/tests/doctor_enterprise_network.rs" "local_provider" 24 true
      [(Paren_separator, "request_method", "next:request_path", 0); (Paren_separator,
       "request_path", "next:status", 0); (Paren_separator, "string", "next:string", 0);
       (Paren_separator, "string", "next:number", 0); (Bracket_separator, "close-paren",
       "next:open-paren", 0); (Paren_separator, "string", "next:string", 0); (Paren_separator,
       "string", "next:number", 0); (Paren_separator, "string", "next:string", 1);
       (Paren_separator, "close-paren", "next:format", 0); (Paren_separator, "string",
       "next:server", 0); (Paren_trailing, "close-paren", "next:close-paren", 0);
       (Paren_separator, "server", "next:home", 0)];
    hcomma "cli/tests/doctor_enterprise_network.rs" "local_command" 46 false
      [(Paren_separator, "string", "next:home", 0); (Paren_separator, "string", "next:string", 0);
       (Paren_separator, "string", "next:string", 0); (Bracket_separator, "string", "next:string",
       0); (Bracket_separator, "string", "next:string", 0); (Bracket_separator, "string",
       "next:string", 0); (Bracket_separator, "string", "next:string", 0); (Bracket_separator,
       "string", "next:string", 0); (Bracket_separator, "string", "next:string", 0);
       (Bracket_separator, "string", "next:string", 0); (Bracket_separator, "string",
       "next:string", 0); (Bracket_separator, "string", "next:string", 0); (Bracket_separator,
       "string", "next:string", 0); (Bracket_separator, "string", "next:string", 0);
       (Bracket_separator, "string", "next:string", 0); (Bracket_separator, "string",
       "next:string", 0); (Bracket_trailing, "string", "next:close-bracket", 0)];
    hcomma "cli/tests/doctor_enterprise_network.rs" "doctor_report" 454 false
      [(Bracket_separator, "string", "next:string", 0); (Paren_separator, "string",
       "next:codex_home", 0)];

    (* cli/tests/doctor_path_safety.rs *)
    hcomma "cli/tests/doctor_path_safety.rs" "new" 36 false
      [(Paren_separator, "string", "next:std", 0); (Paren_separator, "source", "next:ampersand",
       1); (Paren_separator, "string", "next:ampersand", 1); (Paren_separator, "close-paren",
       "next:string", 1); (Paren_separator, "source", "next:ampersand", 0); (Paren_separator,
       "source", "next:ampersand", 1); (Paren_separator, "close-paren", "next:string", 0);
       (Paren_trailing, "string", "next:close-paren", 0); (Bracket_separator, "string",
       "next:string", 0); (Bracket_separator, "string", "next:string", 0); (Bracket_separator,
       "string", "next:string", 0); (Bracket_separator, "string", "next:string", 0);
       (Bracket_separator, "string", "next:string", 0); (Bracket_separator, "string",
       "next:string", 0); (Bracket_separator, "string", "next:string", 0); (Bracket_separator,
       "string", "next:string", 0); (Bracket_trailing, "string", "next:close-bracket", 0);
       (Paren_separator, "executable", "next:string", 2); (Paren_trailing, "string",
       "next:close-paren", 2); (Paren_separator, "close-paren", "next:string", 1);
       (Paren_trailing, "string", "next:close-paren", 1); (Paren_separator, "close-paren",
       "next:string", 0); (Paren_trailing, "close-paren", "next:close-paren", 0);
       (Brace_separator, "root", "next:program", 1); (Brace_separator, "program",
       "next:workspace", 1); (Brace_separator, "workspace", "next:home", 1); (Brace_separator,
       "home", "next:marker", 1); (Brace_separator, "marker", "next:path", 1); (Brace_trailing,
       "path", "next:close-brace", 1)];
    hcomma "cli/tests/doctor_path_safety.rs" "command" 118 false
      [(Paren_separator, "string", "next:ampersand", 0); (Paren_separator, "string", "next:self",
       0); (Paren_separator, "string", "next:ampersand", 0); (Paren_separator, "string",
       "next:ampersand", 0); (Paren_separator, "string", "next:string", 0); (Paren_separator,
       "string", "next:self", 0); (Paren_trailing, "close-paren", "next:close-paren", 0);
       (Paren_separator, "string", "next:self", 0); (Paren_trailing, "close-paren",
       "next:close-paren", 0); (Paren_separator, "string", "next:string", 0); (Paren_separator,
       "string", "next:string", 0); (Paren_separator, "string", "next:string", 0);
       (Paren_separator, "string", "next:string", 0); (Paren_separator, "string", "next:string",
       0); (Paren_separator, "string", "next:string", 0); (Paren_separator, "string",
       "next:string", 0); (Paren_separator, "string", "next:string", 0); (Paren_separator,
       "string", "next:string", 0); (Paren_separator, "string", "next:string", 0)];

    (* cli/tests/exec_server.rs *)
    hcomma "cli/tests/exec_server.rs" "codex_command" 64 false
      [(Paren_separator, "string", "next:codex_home", 0)];
    hcomma "cli/tests/exec_server.rs" "assert_pat_registry_reload" 219 true
      [(Paren_separator, "string", "next:string", 0); (Brace_separator, "close-brace",
       "next:string", 1); (Brace_trailing, "close-brace", "next:close-brace", 1);
       (Paren_separator, "close-paren", "next:format", 0); (Paren_separator, "string",
       "next:config_server", 0); (Paren_trailing, "close-paren", "next:close-paren", 0);
       (Paren_trailing, "close-paren", "next:close-paren", 0); (Paren_separator, "auth_path",
       "next:serde_json", 0); (Brace_trailing, "string", "next:close-brace", 1); (Paren_trailing,
       "try", "next:close-paren", 0); (Paren_separator, "string", "next:string", 0);
       (Brace_separator, "string", "next:string", 1); (Brace_separator, "string", "next:string",
       1); (Brace_separator, "string", "next:string", 1); (Brace_trailing, "false",
       "next:close-brace", 1); (Paren_separator, "change", "next:PatCredentialChange", 0);
       (Brace_separator, "string", "next:PatCredentialChange", 2); (Brace_separator, "string",
       "next:PatCredentialChange", 2); (Brace_trailing, "close-paren", "next:close-brace", 2);
       (Paren_separator, "change", "next:PatCredentialChange", 1); (Paren_separator, "string",
       "next:string", 2); (Paren_trailing, "string", "next:close-paren", 2); (Brace_separator,
       "string", "next:string", 2); (Brace_separator, "account", "next:string", 2);
       (Brace_separator, "string", "next:string", 2); (Brace_trailing, "false",
       "next:close-brace", 2); (Paren_separator, "change", "next:PatCredentialChange", 1);
       (Paren_separator, "string", "next:string", 1); (Paren_trailing, "string",
       "next:close-paren", 1); (Brace_separator, "number", "next:PatCredentialChange", 1);
       (Brace_trailing, "number", "next:close-brace", 1); (Paren_separator, "change",
       "next:PatCredentialChange", 0); (Paren_separator, "credential_change_tx", "next:mut", 0);
       (Paren_separator, "string", "next:string", 0); (Paren_separator, "string", "next:string",
       0); (Paren_separator, "auth_path", "next:string", 2); (Paren_trailing, "string",
       "next:close-paren", 2); (Brace_separator, "close-paren", "next:PatCredentialChange", 2);
       (Brace_separator, "close-paren", "next:PatCredentialChange", 2); (Brace_trailing,
       "close-paren", "next:close-brace", 2); (Brace_trailing, "close-brace", "next:close-brace",
       2); (Paren_separator, "string", "next:second_bearer", 0); (Paren_separator, "string",
       "next:string", 0); (Paren_separator, "string", "next:home", 0); (Paren_separator, "string",
       "next:auth_server", 0); (Paren_separator, "string", "next:string", 0); (Paren_separator,
       "string", "next:string", 0); (Bracket_separator, "string", "next:string", 0);
       (Bracket_separator, "string", "next:ampersand", 0); (Bracket_separator, "close-paren",
       "next:string", 0); (Bracket_separator, "string", "next:string", 0); (Bracket_trailing,
       "string", "next:close-bracket", 0); (Paren_separator, "close-paren", "next:command", 0);
       (Paren_separator, "close-paren", "next:string", 0); (Paren_separator, "string",
       "next:auth_server", 0); (Paren_trailing, "close-paren", "next:close-paren", 0);
       (Paren_separator, "close-paren", "next:string", 0); (Paren_separator, "string",
       "next:output", 0); (Paren_separator, "status", "next:String", 0); (Paren_trailing,
       "close-paren", "next:close-paren", 0); (Paren_separator, "close-paren",
       "next:expected_registry_requests", 0)];
    hcomma "cli/tests/exec_server.rs" "accept_parent_lifetime_websocket" 1041 true
      [(Paren_separator, "socket", "next:_", 0); (Paren_separator, "timeout", "next:listener", 0);
       (Paren_separator, "timeout", "next:accept_async", 0)];
    hcomma "cli/tests/exec_server.rs" "registered_parent_lifetime_executor_public_key" 1054 true
      [];
    hcomma "cli/tests/exec_server.rs" "proxy_parent_lifetime_relay" 1069 true
      [];
    hcomma "cli/tests/exec_server.rs" "send_json_line" 1241 true
      [];
    hcomma "cli/tests/exec_server.rs" "wait_for_response" 1300 true
      [(Paren_separator, "close-paren", "next:string", 2)];
    hcomma "cli/tests/exec_server.rs" "assert_metric_point" 1320 false
      [(Bracket_separator, "string", "next:string", 1); (Bracket_separator, "string",
       "next:string", 1); (Paren_separator, "expected_key", "next:expected_value", 1);
       (Paren_separator, "found", "next:string", 0)];

    (* cli/tests/features.rs *)
    hcomma "cli/tests/features.rs" "codex_command" 22 false
      [(Paren_separator, "string", "next:codex_home", 0)];

    (* cli/tests/login.rs *)
    hcomma "cli/tests/login.rs" "codex_command" 33 false
      [(Paren_separator, "string", "next:codex_home", 0)];
    hcomma "cli/tests/login.rs" "workload_identity_command" 39 false
      [(Paren_separator, "OPENAI_IDENTITY_TOKEN_SOURCE_ENV_VAR", "next:string", 0);
       (Paren_separator, "OPENAI_IDENTITY_TOKEN_FILE_ENV_VAR", "next:token_file", 0);
       (Paren_separator, "OPENAI_FEDERATION_RULE_ID_ENV_VAR", "next:string", 0)];
    hcomma "cli/tests/login.rs" "write_file_auth_config" 51 false
      [(Paren_separator, "close-paren", "next:string", 0); (Paren_trailing, "string",
       "next:close-paren", 0)];
    hcomma "cli/tests/login.rs" "read_auth_json" 59 false
      [];

    (* cli/tests/marketplace_add.rs *)
    hcomma "cli/tests/marketplace_add.rs" "codex_command" 11 false
      [(Paren_separator, "string", "next:codex_home", 0)];
    hcomma "cli/tests/marketplace_add.rs" "write_marketplace_source" 17 false
      [(Paren_separator, "close-paren", "next:string", 0); (Paren_trailing, "string",
       "next:close-paren", 0); (Paren_separator, "close-paren", "next:string", 0);
       (Paren_trailing, "string", "next:close-paren", 0); (Paren_separator, "close-paren",
       "next:marker", 0)];

    (* cli/tests/marketplace_remove.rs *)
    hcomma "cli/tests/marketplace_remove.rs" "codex_command" 12 false
      [(Paren_separator, "string", "next:codex_home", 0)];
    hcomma "cli/tests/marketplace_remove.rs" "configured_marketplace_update" 18 false
      [(Brace_separator, "string", "next:source", 1); (Brace_separator, "string", "next:ref_name",
       1); (Brace_separator, "close-paren", "next:sparse_paths", 1); (Brace_trailing,
       "close-bracket", "next:close-brace", 1)];
    hcomma "cli/tests/marketplace_remove.rs" "write_installed_marketplace" 27 false
      [(Paren_separator, "close-paren", "next:string", 0); (Paren_separator, "close-paren",
       "next:string", 0)];

    (* cli/tests/marketplace_upgrade.rs *)
    hcomma "cli/tests/marketplace_upgrade.rs" "codex_command" 10 false
      [(Paren_separator, "string", "next:codex_home", 0)];

    (* cli/tests/mcp_add_remove.rs *)
    hcomma "cli/tests/mcp_add_remove.rs" "codex_command" 17 false
      [(Paren_separator, "string", "next:codex_home", 0)];

    (* cli/tests/mcp_list.rs *)
    hcomma "cli/tests/mcp_list.rs" "codex_command" 32 false
      [(Paren_separator, "string", "next:codex_home", 0)];
    hcomma "cli/tests/mcp_list.rs" "configure_http_oauth_server" 38 true
      [(Paren_separator, "close-paren", "next:toml", 0); (Paren_trailing, "try",
       "next:close-paren", 0)];

    (* cli/tests/mcp_login.rs *)
    hcomma "cli/tests/mcp_login.rs" "new" 41 true
      [(Paren_separator, "client_secret", "next:ampersand", 0)];
    hcomma "cli/tests/mcp_login.rs" "with_scopes" 45 true
      [(Paren_separator, "string", "next:server", 0); (Paren_separator, "close-paren",
       "next:format", 0); (Paren_trailing, "close-paren", "next:close-paren", 0);
       (Brace_separator, "server", "next:home", 1); (Brace_separator, "home", "next:issuer", 1);
       (Brace_trailing, "issuer", "next:close-brace", 1)];
    hcomma "cli/tests/mcp_login.rs" "mount_oauth" 75 true
      [(Brace_separator, "issuer", "next:string", 1); (Paren_separator, "string", "next:self", 1);
       (Brace_separator, "close-paren", "next:string", 1); (Paren_separator, "string",
       "next:self", 1); (Brace_separator, "close-paren", "next:string", 1); (Brace_separator,
       "close-bracket", "next:string", 1); (Brace_separator, "close-bracket", "next:string", 1);
       (Brace_separator, "close-bracket", "next:string", 1); (Brace_separator, "true",
       "next:string", 1); (Brace_trailing, "close-bracket", "next:close-brace", 1);
       (Angle_separator, "_", "next:_", 1); (Brace_separator, "string", "next:string", 1);
       (Brace_separator, "string", "next:string", 1); (Brace_separator, "string", "next:string",
       1); (Brace_trailing, "string", "next:close-brace", 1)];
    hcomma "cli/tests/mcp_login.rs" "mount_resource_metadata" 112 true
      [(Paren_separator, "string", "next:self", 0); (Paren_separator, "string", "next:challenge",
       0); (Brace_separator, "issuer", "next:string", 1); (Brace_separator, "close-bracket",
       "next:string", 1); (Brace_trailing, "scopes", "next:close-brace", 1)];
    hcomma "cli/tests/mcp_login.rs" "start" 136 true
      [(Paren_separator, "string", "next:self", 0); (Paren_separator, "string", "next:string", 0);
       (Paren_separator, "string", "next:string", 0); (Bracket_separator, "string", "next:string",
       0); (Bracket_separator, "string", "next:string", 0); (Bracket_separator, "string",
       "next:string", 0); (Paren_separator, "stdout", "next:ampersand", 0); (Brace_separator,
       "authorization_url", "next:Err", 1); (Paren_separator, "close-paren", "next:stderr_pipe",
       3); (Paren_trailing, "close-paren", "next:close-paren", 3); (Brace_separator, "child",
       "next:stdout", 1); (Brace_separator, "stdout", "next:transcript", 1); (Brace_separator,
       "transcript", "next:authorization_url", 1); (Brace_trailing, "authorization_url",
       "next:close-brace", 1)];
    hcomma "cli/tests/mcp_login.rs" "read_authorization_url" 173 true
      [(Paren_separator, "TEST_TIMEOUT", "next:async", 0)];
    hcomma "cli/tests/mcp_login.rs" "callback" 201 false
      [(Angle_separator, "_", "next:_", 0); (Paren_separator, "string", "next:string", 0);
       (Paren_separator, "string", "next:ampersand", 0); (Paren_separator, "string",
       "next:issuer", 0)];
    hcomma "cli/tests/mcp_login.rs" "finish" 212 true
      [(Paren_separator, "output", "next:_", 0); (Paren_separator, "TEST_TIMEOUT", "next:async",
       0); (Paren_separator, "close-paren", "next:self", 1); (Paren_trailing, "close-paren",
       "next:close-paren", 1)];
    hcomma "cli/tests/mcp_login.rs" "assert_no_browser_exchanges_pasted_callback_and_saves_credentials" 332 true
      [(Angle_separator, "_", "next:_", 0); (Paren_separator, "close-paren", "next:Some", 0);
       (Paren_separator, "close-paren", "next:string", 0); (Paren_separator, "string",
       "next:String", 0); (Paren_separator, "authorization_url", "next:string", 1);
       (Paren_separator, "close-paren", "next:@", 1); (Paren_separator, "close-paren",
       "next:number", 0); (Angle_separator, "_", "next:_", 0); (Paren_separator, "close-bracket",
       "next:string", 0); (Paren_separator, "close-paren", "next:string", 0); (Bracket_separator,
       "close-paren", "next:open-paren", 0); (Paren_separator, "close-paren", "next:string", 0);
       (Bracket_separator, "close-paren", "next:open-paren", 0); (Paren_separator, "close-paren",
       "next:string", 0); (Bracket_separator, "close-paren", "next:open-paren", 0);
       (Paren_separator, "close-paren", "next:params", 0); (Bracket_separator, "close-paren",
       "next:open-paren", 0); (Paren_separator, "close-paren", "next:fixture", 0);
       (Bracket_trailing, "close-paren", "next:close-bracket", 0); (Paren_separator,
       "close-paren", "next:client_secret", 1); (Paren_separator, "exchange",
       "next:expected_exchange", 0); (Angle_separator, "String", "next:Value", 0);
       (Paren_trailing, "close-paren", "next:close-paren", 0); (Paren_separator, "close-paren",
       "next:vec", 0); (Brace_separator, "string", "next:string", 1); (Brace_separator, "issuer",
       "next:string", 1); (Brace_separator, "issuer", "next:string", 1); (Brace_separator,
       "string", "next:string", 1); (Brace_separator, "string", "next:string", 1);
       (Brace_separator, "string", "next:string", 1); (Brace_separator, "null", "next:string", 1);
       (Brace_trailing, "close-bracket", "next:close-brace", 1)];

    (* cli/tests/plugin_cli.rs *)
    hcomma "cli/tests/plugin_cli.rs" "marketplace_list_row" 38 false
      [(Paren_separator, "string", "next:root", 0); (Paren_separator, "close-paren", "next:width",
       0)];
    hcomma "cli/tests/plugin_cli.rs" "codex_command" 46 false
      [(Paren_separator, "string", "next:codex_home", 0); (Paren_separator, "string",
       "next:codex_home", 0)];
    hcomma "cli/tests/plugin_cli.rs" "codex_command_in" 53 false
      [];
    hcomma "cli/tests/plugin_cli.rs" "configured_local_marketplace" 59 false
      [(Brace_separator, "string", "next:source", 1); (Brace_separator, "source", "next:ref_name",
       1); (Brace_separator, "None", "next:sparse_paths", 1); (Brace_trailing, "close-bracket",
       "next:close-brace", 1)];
    hcomma "cli/tests/plugin_cli.rs" "write_plugins_enabled_config" 68 false
      [(Paren_separator, "close-paren", "next:string", 0); (Paren_trailing, "string",
       "next:close-paren", 0)];
    hcomma "cli/tests/plugin_cli.rs" "write_marketplace_source_with_manifest" 78 false
      [(Paren_separator, "close-paren", "next:marketplace_manifest", 0); (Paren_trailing,
       "marketplace_manifest", "next:close-paren", 0); (Paren_separator, "close-paren",
       "next:string", 0); (Paren_trailing, "string", "next:close-paren", 0)];
    hcomma "cli/tests/plugin_cli.rs" "write_marketplace_source" 99 false
      [(Paren_separator, "source", "next:string", 0); (Paren_trailing, "string",
       "next:close-paren", 0)];
    hcomma "cli/tests/plugin_cli.rs" "write_marketplace_source_with_explicit_empty_products" 117 false
      [(Paren_separator, "source", "next:string", 0); (Paren_trailing, "string",
       "next:close-paren", 0)];
    hcomma "cli/tests/plugin_cli.rs" "setup_local_marketplace" 138 false
      [(Paren_separator, "close-paren", "next:string", 0); (Paren_separator, "string",
       "next:ampersand", 0); (Paren_trailing, "close-paren", "next:close-paren", 0);
       (Paren_separator, "codex_home", "next:source", 0)];
    hcomma "cli/tests/plugin_cli.rs" "setup_unconfigured_local_marketplace" 152 false
      [(Paren_separator, "codex_home", "next:source", 0)];
    hcomma "cli/tests/plugin_cli.rs" "setup_local_marketplace_with_explicit_empty_products" 160 false
      [(Paren_separator, "close-paren", "next:string", 0); (Paren_separator, "string",
       "next:ampersand", 0); (Paren_trailing, "close-paren", "next:close-paren", 0);
       (Paren_separator, "codex_home", "next:source", 0)];
    hcomma "cli/tests/plugin_cli.rs" "setup_configured_marketplace_without_manifest" 174 false
      [(Paren_separator, "close-paren", "next:string", 0); (Paren_separator, "string",
       "next:ampersand", 0); (Paren_trailing, "close-paren", "next:close-paren", 0);
       (Paren_separator, "codex_home", "next:source", 0)];
    hcomma "cli/tests/plugin_cli.rs" "setup_configured_marketplace_with_malformed_manifest" 187 false
      [(Paren_separator, "close-paren", "next:string", 0); (Paren_trailing, "string",
       "next:close-paren", 0); (Paren_separator, "close-paren", "next:string", 0);
       (Paren_separator, "string", "next:ampersand", 0); (Paren_trailing, "close-paren",
       "next:close-paren", 0); (Paren_separator, "codex_home", "next:source", 0)];
    hcomma "cli/tests/plugin_cli.rs" "setup_local_marketplace_with_implicit_system_roots" 209 false
      [(Paren_separator, "codex_home", "next:source", 0); (Paren_separator, "close-paren",
       "next:string", 0); (Paren_separator, "string", "next:ampersand", 0); (Paren_trailing,
       "close-paren", "next:close-paren", 0); (Paren_separator, "close-paren", "next:string", 0);
       (Paren_separator, "string", "next:ampersand", 0); (Paren_trailing, "close-paren",
       "next:close-paren", 0); (Paren_separator, "codex_home", "next:source", 0);
       (Paren_separator, "source", "next:cache_home", 0)];
    hcomma "cli/tests/plugin_cli.rs" "setup_custom_marketplace_under_implicit_system_root" 244 false
      [(Paren_separator, "close-paren", "next:string", 0); (Paren_separator, "string",
       "next:ampersand", 0); (Paren_trailing, "close-paren", "next:close-paren", 0);
       (Paren_separator, "codex_home", "next:custom_root", 0)];
    hcomma "cli/tests/plugin_cli.rs" "remove_installed_plugin_config" 264 false
      [(Paren_separator, "config_path", "next:format", 0); (Paren_separator, "string",
       "next:rewritten", 0)];
    hcomma "cli/tests/plugin_cli.rs" "setup_configured_local_marketplace_with_missing_source" 288 false
      [(Paren_separator, "close-paren", "next:string", 0); (Paren_trailing, "string",
       "next:close-paren", 0)];
    hcomma "cli/tests/plugin_cli.rs" "setup_configured_local_marketplace_with_invalid_name" 302 false
      [(Paren_separator, "close-paren", "next:string", 0); (Paren_trailing, "string",
       "next:close-paren", 0)];
    hcomma "cli/tests/plugin_cli.rs" "assert_configured_marketplace_snapshot_failure" 317 false
      [(Paren_trailing, "string", "next:close-paren", 0)];
    hcomma "cli/tests/plugin_cli.rs" "assert_marketplace_failure" 332 false
      [];
    hcomma "cli/tests/plugin_cli.rs" "assert_plugin_list_succeeds_when_stdout_closes_early" 654 true
      [(Paren_separator, "codex_home", "next:source", 0); (Brace_separator, "close-paren",
       "next:string", 2); (Brace_separator, "string", "next:string", 3); (Brace_trailing,
       "close-brace", "next:close-brace", 2); (Paren_separator, "close-paren", "next:ampersand",
       0); (Brace_separator, "string", "next:string", 1); (Paren_trailing, "close-paren",
       "next:close-paren", 0); (Bracket_separator, "string", "next:string", 0);
       (Bracket_separator, "string", "next:string", 0); (Bracket_separator, "string",
       "next:string", 0); (Paren_separator, "string", "next:codex_home", 0); (Paren_separator,
       "string", "next:codex_home", 0); (Bracket_separator, "string", "next:string", 0);
       (Bracket_separator, "string", "next:string", 0); (Bracket_separator, "string",
       "next:string", 0); (Paren_separator, "close-paren", "next:string", 0); (Paren_separator,
       "string", "next:output", 0); (Paren_separator, "status", "next:String", 0);
       (Paren_trailing, "close-paren", "next:close-paren", 0)];
    hcomma "cli/tests/plugin_cli.rs" "sample_remote_plugin_bundle" 1194 false
      [(Paren_separator, "close-paren", "next:Compression", 0); (Paren_separator, "path",
       "next:contents", 0); (Paren_separator, "string", "next:string", 0); (Paren_trailing,
       "string", "next:close-paren", 0); (Bracket_separator, "close-paren", "next:open-paren", 0);
       (Paren_separator, "string", "next:string", 0); (Paren_trailing, "string",
       "next:close-paren", 0); (Bracket_trailing, "close-paren", "next:close-bracket", 0);
       (Paren_separator, "header", "next:path", 1); (Paren_separator, "path", "next:contents", 1)];
    hcomma "cli/tests/plugin_cli.rs" "new" 1222 true
      [(Paren_separator, "close-paren", "next:format", 0); (Paren_separator, "string",
       "next:server", 0); (Paren_trailing, "close-paren", "next:close-paren", 0);
       (Paren_separator, "close-paren", "next:ChatGptAuthFixture", 0); (Paren_separator,
       "close-paren", "next:AuthCredentialsStoreMode", 0); (Paren_trailing, "File",
       "next:close-paren", 0); (Brace_separator, "REMOTE_ID", "next:string", 1); (Brace_separator,
       "string", "next:string", 1); (Brace_separator, "string", "next:string", 1);
       (Brace_separator, "string", "next:string", 1); (Brace_separator, "string", "next:string",
       1); (Brace_separator, "string", "next:string", 2); (Brace_separator, "string",
       "next:string", 2); (Brace_separator, "string", "next:string", 2); (Brace_separator,
       "close-brace", "next:string", 2); (Paren_separator, "string", "next:server", 2);
       (Paren_separator, "string", "next:string", 0); (Paren_separator, "string", "next:string",
       0); (Paren_separator, "string", "next:string", 0); (Brace_separator, "close-bracket",
       "next:string", 1); (Paren_trailing, "close-paren", "next:close-paren", 0);
       (Brace_separator, "home", "next:server", 1); (Brace_separator, "server", "next:plugin", 1);
       (Brace_trailing, "plugin", "next:close-brace", 1)];
    hcomma "cli/tests/plugin_cli.rs" "write_local_curated_marketplace" 1262 false
      [(Brace_separator, "string", "next:string", 1); (Brace_separator, "string", "next:string",
       2); (Brace_separator, "string", "next:string", 3); (Paren_separator, "source",
       "next:ampersand", 0); (Paren_separator, "close-paren", "next:string", 0); (Paren_trailing,
       "string", "next:close-paren", 0); (Paren_separator, "close-paren", "next:manifest", 0);
       (Paren_trailing, "close-paren", "next:close-paren", 0); (Brace_separator, "string",
       "next:string", 1); (Brace_separator, "string", "next:string", 1); (Brace_separator,
       "string", "next:string", 1); (Brace_separator, "string", "next:string", 1);
       (Brace_separator, "false", "next:string", 1); (Brace_separator, "false", "next:string", 1);
       (Brace_separator, "string", "next:string", 2); (Brace_separator, "close-brace",
       "next:string", 1); (Brace_separator, "string", "next:string", 1)];
    hcomma "cli/tests/plugin_cli.rs" "run" 1295 true
      [(Paren_separator, "string", "next:self", 0); (Paren_separator, "string", "next:self", 0);
       (Paren_separator, "string", "next:string", 0)];
    hcomma "cli/tests/plugin_cli.rs" "success" 1309 true
      [(Paren_separator, "close-paren", "next:string", 0); (Paren_separator, "string",
       "next:String", 0)];
    hcomma "cli/tests/plugin_cli.rs" "expected_remote_installation" 1320 false
      [(Brace_separator, "PLUGIN_KEY", "next:string", 2); (Brace_separator, "string",
       "next:string", 2); (Brace_separator, "MARKETPLACE", "next:string", 2); (Brace_separator,
       "string", "next:string", 2); (Brace_separator, "true", "next:string", 2); (Brace_separator,
       "enabled", "next:string", 2); (Brace_separator, "string", "next:string", 3);
       (Brace_separator, "close-brace", "next:string", 2); (Brace_separator, "string",
       "next:string", 2); (Brace_separator, "close-bracket", "next:string", 1)];

    (* cli/tests/queue.rs *)
    hcomma "cli/tests/queue.rs" "socket_test_home" 31 false
      [];
    hcomma "cli/tests/queue.rs" "respond_to_queue_request" 40 true
      [(Paren_separator, "close-bracket", "next:string", 0); (Paren_separator, "close-bracket",
       "next:true", 0); (Brace_separator, "close-bracket", "next:string", 1); (Brace_separator,
       "string", "next:string", 2); (Brace_trailing, "codex_home", "next:close-brace", 2);
       (Brace_trailing, "close-brace", "next:close-brace", 1); (Paren_separator, "close-bracket",
       "next:string", 0); (Paren_separator, "close-bracket", "next:string", 0); (Paren_separator,
       "close-bracket", "next:THREAD_ID", 0); (Brace_separator, "close-bracket", "next:string",
       2); (Brace_separator, "string", "next:string", 4); (Brace_separator, "close-bracket",
       "next:string", 4); (Brace_trailing, "close-bracket", "next:close-brace", 4);
       (Brace_trailing, "close-brace", "next:close-brace", 3); (Brace_trailing, "close-brace",
       "next:close-brace", 2); (Brace_separator, "close-paren", "next:QueueResponse", 1);
       (Brace_separator, "close-bracket", "next:string", 2); (Brace_separator, "number",
       "next:string", 3); (Brace_trailing, "close-brace", "next:close-brace", 2);
       (Brace_separator, "close-paren", "next:QueueResponse", 1); (Brace_separator,
       "close-bracket", "next:string", 2); (Brace_separator, "number", "next:string", 3);
       (Brace_trailing, "string", "next:close-brace", 3); (Brace_trailing, "close-brace",
       "next:close-brace", 2); (Brace_trailing, "close-paren", "next:close-brace", 1);
       (Paren_separator, "response", "next:QueueResponse", 0); (Paren_separator, "method",
       "next:mut", 1); (Paren_separator, "string", "next:json", 1); (Brace_separator,
       "close-brace", "next:string", 4); (Paren_trailing, "close-paren", "next:close-paren", 1);
       (Bracket_separator, "close-paren", "next:open-paren", 1); (Paren_separator, "string",
       "next:json", 1); (Brace_separator, "number", "next:string", 3); (Paren_trailing,
       "close-paren", "next:close-paren", 1); (Bracket_trailing, "close-paren",
       "next:close-bracket", 1); (Paren_separator, "close-bracket", "next:method", 2);
       (Paren_separator, "close-bracket", "next:THREAD_ID", 2)];
    hcomma "cli/tests/queue.rs" "run_remote_queue_command" 225 true
      [(Paren_separator, "close-paren", "next:string", 0); (Paren_trailing, "string",
       "next:close-paren", 0); (Paren_separator, "string", "next:listener", 0); (Paren_separator,
       "response", "next:QueueResponse", 0); (Paren_separator, "response", "next:QueueResponse",
       0); (Paren_separator, "stream", "next:_", 1); (Paren_separator, "stream",
       "next:server_home", 1); (Paren_separator, "close-paren", "next:response", 1);
       (Bracket_separator, "string", "next:endpoint", 1); (Bracket_separator, "close-paren",
       "next:string", 1); (Bracket_separator, "string", "next:string", 1); (Bracket_separator,
       "string", "next:string", 1); (Bracket_trailing, "string", "next:close-bracket", 1);
       (Bracket_separator, "string", "next:string", 1); (Bracket_separator, "string",
       "next:endpoint", 1); (Bracket_separator, "close-paren", "next:string", 1);
       (Bracket_separator, "string", "next:string", 1); (Bracket_trailing, "string",
       "next:close-bracket", 1); (Paren_separator, "string", "next:codex_home", 0);
       (Paren_separator, "string", "next:string", 0); (Bracket_separator, "string",
       "next:THREAD_ID", 0); (Bracket_separator, "THREAD_ID", "next:string", 0);
       (Bracket_separator, "string", "next:string", 0); (Paren_separator, "close-paren",
       "next:server", 0); (Paren_separator, "output", "next:request", 0)];
    hcomma "cli/tests/queue.rs" "wait_for_socket" 273 true
      [(Paren_separator, "close-paren", "next:async", 0); (Angle_separator, "_", "next:anyhow",
       1)];
    hcomma "cli/tests/queue.rs" "assert_queue_rejects_daemon_bypass" 991 true
      [(Paren_trailing, "try", "next:close-paren", 0); (Paren_separator, "stream", "next:_", 1);
       (Paren_separator, "string", "next:codex_home", 0); (Paren_separator, "string",
       "next:codex_home", 0); (Bracket_separator, "string", "next:string", 0); (Bracket_separator,
       "string", "next:string", 0); (Bracket_separator, "string", "next:THREAD_ID", 0);
       (Bracket_separator, "THREAD_ID", "next:string", 0); (Bracket_separator, "string",
       "next:string", 0)];

    (* cli/tests/rollout_trace.rs *)
    hcomma "cli/tests/rollout_trace.rs" "reduce_with_recording_binary" 333 true
      [(Paren_separator, "string", "next:home", 0); (Bracket_separator, "string", "next:string",
       0); (Paren_separator, "close-paren", "next:string", 0); (Paren_separator, "string",
       "next:String", 0); (Paren_trailing, "close-paren", "next:close-paren", 0)];

    (* cli/tests/sandbox_cloud_config.rs *)
    hcomma "cli/tests/sandbox_cloud_config.rs" "run_cloud_sandbox" 253 true
      [(Paren_separator, "home", "next:output", 0); (Paren_separator, "codex", "next:args", 0);
       (Paren_separator, "args", "next:bundle", 0); (Paren_separator, "bundle", "next:pipe", 0);
       (Paren_separator, "close-paren", "next:string", 1); (Paren_trailing, "string",
       "next:close-paren", 1)];
    hcomma "cli/tests/sandbox_cloud_config.rs" "run_cloud_sandbox_command" 271 true
      [(Paren_separator, "string", "next:server", 0); (Paren_separator, "close-paren",
       "next:format", 0); (Paren_trailing, "string", "next:close-paren", 0); (Paren_trailing,
       "close-paren", "next:close-paren", 0); (Paren_separator, "close-paren", "next:Some", 0);
       (Paren_separator, "close-paren", "next:vec", 0); (Paren_separator, "close-paren",
       "next:toml", 0); (Paren_trailing, "close-paren", "next:close-paren", 0);
       (Bracket_separator, "close-paren", "next:open-paren", 0); (Paren_separator, "close-paren",
       "next:toml", 0); (Paren_trailing, "close-paren", "next:close-paren", 0); (Bracket_trailing,
       "close-paren", "next:close-bracket", 0); (Paren_separator, "close-bracket",
       "next:ConfigLoadOptions", 0); (Paren_trailing, "close-paren", "next:close-paren", 0);
       (Paren_separator, "close-paren", "next:ChatGptAuthFixture", 0); (Paren_separator,
       "close-paren", "next:AuthCredentialsStoreMode", 0); (Paren_trailing, "File",
       "next:close-paren", 0); (Paren_separator, "string", "next:string", 0); (Paren_separator,
       "string", "next:string", 0); (Paren_separator, "string", "next:codex_home", 0);
       (Paren_separator, "string", "next:string", 0); (Paren_separator, "string", "next:string",
       0); (Bracket_separator, "string", "next:string", 0); (Bracket_separator, "string",
       "next:chatgpt_base_url_override", 0); (Paren_separator, "nested_sandbox_unavailable",
       "next:string", 0); (Paren_separator, "string", "next:output", 0); (Paren_separator,
       "close-paren", "next:String", 0); (Paren_separator, "close-paren", "next:stderr", 0);
       (Paren_trailing, "stderr", "next:close-paren", 0); (Paren_separator, "codex_home",
       "next:output", 0)];

    (* cli/tests/sandbox_network_proxy.rs *)
    hcomma "cli/tests/sandbox_network_proxy.rs" "sandbox_unavailable" 18 false
      [(Bracket_separator, "string", "next:string", 1); (Bracket_separator, "string",
       "next:string", 1)];

    (* cli/tests/sandbox_tty.rs *)
    hcomma "cli/tests/sandbox_tty.rs" "run_probe" 93 true
      [(Brace_separator, "session", "next:mut", 1); (Brace_separator, "stdout_rx", "next:exit_rx",
       1); (Brace_separator, "exit_rx", "next:..", 1); (Paren_separator, "program",
       "next:ampersand", 0); (Paren_separator, "args", "next:cwd", 0); (Paren_separator, "cwd",
       "next:env", 0); (Paren_separator, "env", "next:ampersand", 0); (Paren_separator, "None",
       "next:TerminalSize", 0); (Paren_separator, "close-paren", "next:codex_utils_pty", 0);
       (Paren_trailing, "close-paren", "next:close-paren", 0); (Paren_separator, "close-paren",
       "next:async", 0); (Angle_separator, "_", "next:anyhow", 1); (Paren_separator, "code",
       "next:number", 0); (Paren_separator, "number", "next:string", 0); (Paren_separator,
       "close-paren", "next:string", 0)];

    (* cli/tests/shared_sandbox_launcher.rs *)
    hcomma "cli/tests/shared_sandbox_launcher.rs" "sandbox_available" 29 false
      [(Bracket_separator, "string", "next:string", 0); (Bracket_separator, "string",
       "next:string", 0); (Paren_separator, "close-paren", "next:string", 0)];
    hcomma "cli/tests/shared_sandbox_launcher.rs" "sandbox_available" 46 false
      [(Paren_separator, "close-paren", "next:string", 0); (Paren_trailing, "string",
       "next:close-paren", 0); (Bracket_separator, "string", "next:string", 0);
       (Bracket_separator, "string", "next:string", 0); (Paren_separator, "string", "next:home",
       0); (Paren_separator, "close-paren", "next:string", 0)];
    hcomma "cli/tests/shared_sandbox_launcher.rs" "spawn_launcher" 95 false
      [(Paren_separator, "close-paren", "next:string", 0); (Paren_trailing, "string",
       "next:close-paren", 0); (Paren_separator, "string", "next:home", 0)];
    hcomma "cli/tests/shared_sandbox_launcher.rs" "start_launcher" 111 true
      [(Paren_separator, "home", "next:Stdio", 0); (Paren_separator, "close-paren", "next:Stdio",
       0); (Paren_separator, "close-bracket", "next:string", 0); (Paren_separator, "child",
       "next:input", 0); (Paren_separator, "input", "next:output", 0)];
    hcomma "cli/tests/shared_sandbox_launcher.rs" "next_event" 120 true
      [(Paren_separator, "close-paren", "next:output", 0); (Paren_separator, "close-bracket",
       "next:string", 0); (Paren_separator, "string", "next:string", 0)];
    hcomma "cli/tests/shared_sandbox_launcher.rs" "stop_launcher" 160 true
      [(Paren_separator, "close-paren", "next:child", 0)];

    (* cli/tests/update.rs *)
    hcomma "cli/tests/update.rs" "codex_command" 6 false
      [(Paren_separator, "string", "next:codex_home", 0)];

    (* cli/tests/worktree.rs *)
    hcomma "cli/tests/worktree.rs" "git" 20 false
      [(Bracket_separator, "string", "next:string", 0); (Bracket_separator, "string",
       "next:string", 0); (Bracket_separator, "string", "next:string", 0); (Bracket_trailing,
       "string", "next:close-bracket", 0); (Paren_separator, "close-paren", "next:string", 0);
       (Paren_separator, "string", "next:String", 0)];
    hcomma "cli/tests/worktree.rs" "feed" 44 false
      [];
    hcomma "cli/tests/worktree.rs" "rejected_start" 77 true
      [(Paren_separator, "close-paren", "next:args", 0); (Paren_separator, "args", "next:cwd", 0);
       (Paren_separator, "cwd", "next:env", 0); (Paren_separator, "env", "next:ampersand", 0);
       (Paren_separator, "None", "next:codex_utils_pty", 0); (Brace_separator, "number",
       "next:cols", 1); (Brace_trailing, "number", "next:close-brace", 1); (Paren_separator,
       "close-brace", "next:codex_utils_pty", 0); (Paren_trailing, "close-paren",
       "next:close-paren", 0); (Paren_separator, "close-paren", "next:async", 0);
       (Brace_separator, "exit", "next:if", 3); (Angle_separator, "_", "next:anyhow", 3);
       (Brace_separator, "close-paren", "next:bytes", 3); (Paren_separator, "close-paren",
       "next:string", 5); (Paren_separator, "result", "next:Ok", 0); (Paren_separator,
       "close-paren", "next:string", 1); (Paren_separator, "string", "next:result", 1);
       (Paren_separator, "close-paren", "next:expected", 1); (Paren_separator, "close-paren",
       "next:output", 1); (Paren_separator, "try", "next:number", 0); (Paren_separator, "number",
       "next:string", 0)];
    hcomma "cli/tests/worktree.rs" "worktree_start_and_fork" 151 true
      [(Bracket_separator, "home", "next:ampersand", 0); (Bracket_separator, "source",
       "next:ampersand", 0); (Bracket_separator, "launcher", "next:ampersand", 0);
       (Paren_separator, "close-paren", "next:string", 0); (Paren_trailing, "string",
       "next:close-paren", 0); (Paren_separator, "close-paren", "next:string", 0);
       (Paren_trailing, "string", "next:close-paren", 0); (Paren_separator, "close-paren",
       "next:string", 0); (Paren_trailing, "string", "next:close-paren", 0); (Paren_separator,
       "source", "next:ampersand", 0); (Bracket_separator, "string", "next:string", 0);
       (Paren_separator, "source", "next:ampersand", 0); (Bracket_separator, "string",
       "next:string", 0); (Paren_separator, "source", "next:ampersand", 0); (Bracket_separator,
       "string", "next:string", 0); (Bracket_separator, "string", "next:string", 0);
       (Bracket_separator, "string", "next:string", 0); (Bracket_separator, "string",
       "next:string", 0); (Paren_trailing, "close-bracket", "next:close-paren", 0);
       (Paren_separator, "close-paren", "next:format", 0); (Paren_separator, "string",
       "next:server", 0); (Paren_separator, "close-paren", "next:backend", 0); (Paren_separator,
       "string", "next:server", 0); (Paren_separator, "close-paren", "next:serde_json", 0);
       (Paren_separator, "try", "next:serde_json", 0); (Paren_trailing, "close-paren",
       "next:close-paren", 0); (Paren_separator, "close-paren", "next:string", 0);
       (Paren_trailing, "string", "next:close-paren", 0); (Paren_separator, "close-paren",
       "next:string", 0); (Paren_trailing, "string", "next:close-paren", 0); (Paren_separator,
       "home", "next:app_test_support", 0); (Paren_separator, "close-paren", "next:codex_config",
       0); (Paren_trailing, "File", "next:close-paren", 0); (Paren_separator, "string",
       "next:ampersand", 0); (Paren_separator, "close-paren", "next:string", 0); (Angle_separator,
       "String", "next:String", 0); (Paren_separator, "close-paren", "next:home", 0);
       (Paren_separator, "close-paren", "next:home", 0); (Paren_separator, "close-paren",
       "next:string", 0); (Paren_separator, "close-paren", "next:string", 0); (Paren_separator,
       "close-paren", "next:string", 0); (Paren_separator, "close-paren", "next:string", 0);
       (Paren_separator, "close-paren", "next:string", 0); (Paren_separator, "close-paren",
       "next:string", 0); (Paren_trailing, "close-paren", "next:close-paren", 0);
       (Bracket_separator, "string", "next:string", 0); (Bracket_separator, "string",
       "next:string", 0); (Bracket_separator, "string", "next:string", 0); (Bracket_separator,
       "string", "next:string", 0); (Bracket_separator, "string", "next:string", 0);
       (Bracket_separator, "string", "next:string", 0); (Bracket_separator, "string",
       "next:string", 0); (Bracket_separator, "string", "next:string", 0); (Bracket_trailing,
       "string", "next:close-bracket", 0); (Paren_separator, "try", "next:ampersand", 1);
       (Paren_separator, "program", "next:ampersand", 1); (Paren_separator, "program",
       "next:ampersand", 1); (Paren_separator, "close-paren", "next:string", 1); (Paren_trailing,
       "string", "next:close-paren", 1); (Bracket_separator, "string", "next:string", 1);
       (Bracket_separator, "string", "next:string", 1); (Bracket_separator, "close-paren",
       "next:string", 0); (Bracket_separator, "close-paren", "next:string", 0);
       (Bracket_separator, "close-paren", "next:string", 0); (Bracket_separator, "close-paren",
       "next:string", 0); (Bracket_separator, "close-paren", "next:string", 0); (Bracket_trailing,
       "close-paren", "next:close-bracket", 0); (Paren_separator, "close-paren", "next:string",
       0); (Paren_separator, "fork", "next:explicit_cd", 0); (Paren_separator, "explicit_cd",
       "next:analytics", 0); (Paren_separator, "analytics", "next:auth_failure", 0);
       (Paren_separator, "false", "next:false", 0); (Paren_separator, "false", "next:false", 0);
       (Paren_separator, "false", "next:false", 0); (Bracket_separator, "close-paren",
       "next:open-paren", 0); (Paren_separator, "true", "next:false", 0); (Paren_separator,
       "false", "next:false", 0); (Paren_separator, "false", "next:false", 0); (Bracket_separator,
       "close-paren", "next:open-paren", 0); (Paren_separator, "true", "next:true", 0);
       (Paren_separator, "true", "next:false", 0); (Paren_separator, "false", "next:false", 0);
       (Bracket_separator, "close-paren", "next:open-paren", 0); (Paren_separator, "false",
       "next:false", 0); (Paren_separator, "false", "next:true", 0); (Paren_separator, "true",
       "next:false", 0); (Bracket_separator, "close-paren", "next:open-paren", 0);
       (Paren_separator, "false", "next:false", 0); (Paren_separator, "false", "next:false", 0);
       (Paren_separator, "false", "next:true", 0); (Bracket_trailing, "close-paren",
       "next:close-bracket", 0); (Paren_separator, "close-paren", "next:string", 2);
       (Paren_trailing, "string", "next:close-paren", 2); (Paren_separator, "source",
       "next:ampersand", 2); (Bracket_separator, "string", "next:string", 2); (Bracket_separator,
       "string", "next:string", 2); (Bracket_separator, "string", "next:string", 2);
       (Bracket_separator, "string", "next:string", 2); (Bracket_trailing, "string",
       "next:close-bracket", 2); (Paren_trailing, "close-bracket", "next:close-paren", 2);
       (Paren_separator, "close-paren", "next:string", 2); (Paren_separator, "metric_tx",
       "next:mut", 1); (Paren_trailing, "string", "next:close-paren", 1); (Brace_separator,
       "string", "next:string", 4); (Brace_separator, "string", "next:string", 4);
       (Paren_separator, "tx", "next:mut", 1); (Paren_separator, "observed_source",
       "next:ampersand", 3); (Bracket_separator, "string", "next:string", 3); (Bracket_separator,
       "string", "next:string", 3); (Paren_separator, "close-paren", "next:ampersand", 3);
       (Bracket_separator, "string", "next:string", 3); (Bracket_separator, "string",
       "next:string", 3); (Paren_trailing, "close-bracket", "next:close-paren", 3);
       (Angle_separator, "_", "next:anyhow", 3); (Paren_separator, "close-paren", "next:checkout",
       3); (Paren_separator, "checkout", "next:metadata", 3); (Paren_separator, "string",
       "next:string", 2); (Bracket_separator, "close-paren", "next:string", 2);
       (Bracket_separator, "close-paren", "next:string", 2); (Bracket_separator, "close-paren",
       "next:string", 2); (Bracket_separator, "close-paren", "next:if", 2); (Bracket_trailing,
       "close-brace", "next:close-bracket", 2); (Bracket_separator, "close-paren", "next:source",
       2); (Bracket_separator, "close-paren", "next:source", 2); (Bracket_separator,
       "close-paren", "next:string", 2); (Bracket_separator, "close-paren", "next:string", 2);
       (Bracket_separator, "close-paren", "next:format", 2); (Paren_separator, "string",
       "next:server", 2); (Bracket_trailing, "close-paren", "next:close-bracket", 2);
       (Paren_separator, "close-paren", "next:string", 3); (Bracket_separator, "close-paren",
       "next:string", 3); (Paren_separator, "close-paren", "next:storage", 3); (Paren_trailing,
       "close-paren", "next:close-paren", 3); (Paren_separator, "program", "next:ampersand", 3);
       (Paren_separator, "fork", "next:ampersand", 3); (Paren_separator, "source",
       "next:ampersand", 3); (Paren_separator, "isolated", "next:string", 3); (Paren_trailing,
       "string", "next:close-paren", 3); (Paren_separator, "close-paren", "next:string", 3);
       (Bracket_separator, "close-paren", "next:format", 2); (Paren_separator, "string",
       "next:serde_json", 2); (Bracket_trailing, "close-paren", "next:close-bracket", 2);
       (Paren_separator, "program", "next:ampersand", 2); (Paren_separator, "untrusted_args",
       "next:ampersand", 2); (Paren_separator, "launcher", "next:ampersand", 2); (Paren_separator,
       "env", "next:string", 2); (Paren_trailing, "string", "next:close-paren", 2);
       (Paren_separator, "client_db", "next:string", 2); (Paren_separator, "close-paren",
       "next:client_home", 2); (Paren_trailing, "close-paren", "next:close-paren", 2);
       (Paren_separator, "close-paren", "next:ampersand", 1); (Paren_separator, "args",
       "next:ampersand", 1); (Paren_separator, "launcher", "next:ampersand", 1); (Paren_separator,
       "client_env", "next:ampersand", 1); (Paren_separator, "None", "next:codex_utils_pty", 1);
       (Brace_separator, "number", "next:cols", 2); (Brace_trailing, "number", "next:close-brace",
       2); (Paren_separator, "close-brace", "next:codex_utils_pty", 1); (Paren_trailing,
       "close-paren", "next:close-paren", 1); (Paren_separator, "close-paren", "next:async", 1);
       (Paren_separator, "body", "next:checkout", 5); (Paren_separator, "checkout",
       "next:metadata", 5); (Angle_separator, "_", "next:anyhow", 5); (Paren_separator, "body",
       "next:checkout", 5); (Paren_separator, "checkout", "next:metadata", 5); (Paren_separator,
       "close-paren", "next:string", 2); (Paren_separator, "close-paren", "next:spawned", 2);
       (Paren_separator, "exit", "next:number", 2); (Paren_separator, "close-paren",
       "next:string", 2); (Paren_separator, "close-paren", "next:string", 2); (Paren_separator,
       "_", "next:_", 1); (Paren_separator, "_", "next:metadata", 1); (Paren_separator,
       "close-paren", "next:async", 2); (Paren_trailing, "try", "next:close-paren", 3);
       (Paren_separator, "home", "next:ampersand", 4); (Angle_separator, "_", "next:anyhow", 5);
       (Paren_separator, "observed", "next:Ok", 1); (Paren_separator, "close-paren", "next:async",
       2); (Angle_separator, "_", "next:anyhow", 3); (Paren_separator, "try", "next:string", 3);
       (Bracket_separator, "string", "next:string", 2); (Brace_separator, "number", "next:cols",
       5); (Brace_trailing, "number", "next:close-brace", 5); (Paren_separator, "wait",
       "next:async", 3); (Angle_separator, "_", "next:anyhow", 8); (Paren_separator,
       "close-paren", "next:string", 1); (Paren_separator, "startup_result", "next:Ok", 1);
       (Paren_separator, "close-paren", "next:string", 2); (Paren_separator, "string",
       "next:output", 2); (Paren_separator, "startup_result", "next:Ok", 1); (Paren_separator,
       "input", "next:expected", 3); (Paren_separator, "string", "next:string", 3);
       (Bracket_separator, "close-paren", "next:open-paren", 3); (Paren_separator, "string",
       "next:string", 3); (Bracket_separator, "close-paren", "next:open-paren", 3);
       (Paren_separator, "string", "next:string", 3); (Bracket_trailing, "close-paren",
       "next:close-bracket", 3); (Paren_separator, "close-paren", "next:async", 4);
       (Angle_separator, "_", "next:anyhow", 5); (Paren_separator, "close-paren", "next:spawned",
       1); (Paren_separator, "close-paren", "next:async", 1); (Paren_separator, "exit",
       "next:i32", 1); (Paren_separator, "close-paren", "next:string", 1); (Paren_separator,
       "close-paren", "next:string", 1); (Paren_separator, "close-bracket", "next:number", 3);
       (Paren_separator, "close-bracket", "next:number", 2); (Paren_separator, "try",
       "next:attribute", 3); (Paren_trailing, "try", "next:close-paren", 3); (Angle_separator,
       "_", "next:_", 2); (Paren_separator, "string", "next:string", 2); (Bracket_separator,
       "close-paren", "next:open-paren", 2); (Paren_separator, "string", "next:string", 2);
       (Bracket_separator, "close-paren", "next:open-paren", 2); (Paren_separator, "string",
       "next:string", 2); (Bracket_separator, "close-paren", "next:open-paren", 2);
       (Paren_separator, "string", "next:string", 2); (Bracket_separator, "close-paren",
       "next:open-paren", 2); (Paren_separator, "string", "next:string", 2); (Bracket_separator,
       "close-paren", "next:open-paren", 2); (Paren_separator, "string", "next:string", 2);
       (Bracket_separator, "close-paren", "next:open-paren", 2); (Paren_separator, "string",
       "next:if", 2); (Paren_trailing, "close-brace", "next:close-paren", 2); (Bracket_separator,
       "close-paren", "next:open-paren", 2); (Paren_separator, "string", "next:string", 2);
       (Bracket_separator, "close-paren", "next:open-paren", 2); (Paren_separator, "string",
       "next:string", 2); (Bracket_separator, "close-paren", "next:open-paren", 2);
       (Paren_separator, "string", "next:string", 2); (Bracket_separator, "close-paren",
       "next:open-paren", 2); (Paren_separator, "string", "next:string", 2); (Bracket_trailing,
       "close-paren", "next:close-bracket", 2); (Paren_separator, "string", "next:string", 3);
       (Paren_separator, "string", "next:string", 3); (Bracket_separator, "close-paren",
       "next:open-paren", 3); (Paren_separator, "string", "next:string", 3); (Bracket_separator,
       "close-paren", "next:open-paren", 3); (Paren_separator, "string", "next:string", 3);
       (Bracket_trailing, "close-paren", "next:close-bracket", 3); (Paren_separator, "tags",
       "next:expected_tags", 2); (Paren_separator, "close-paren", "next:number", 2);
       (Paren_separator, "close-bracket", "next:number", 3); (Paren_separator, "try",
       "next:attribute", 4); (Paren_trailing, "try", "next:close-paren", 4); (Angle_separator,
       "_", "next:_", 3); (Paren_separator, "string", "next:reason", 3); (Paren_separator,
       "string", "next:string", 5); (Paren_separator, "string", "next:string", 5);
       (Brace_trailing, "close-paren", "next:close-brace", 4); (Paren_separator,
       "observation_tags", "next:expected", 3); (Paren_separator, "close-paren", "next:string",
       2); (Paren_separator, "body", "next:checkout", 1); (Paren_separator, "checkout",
       "next:metadata", 1); (Paren_separator, "string", "next:output", 2); (Paren_separator,
       "string", "next:output", 2); (Paren_separator, "string", "next:output", 2);
       (Paren_separator, "close-paren", "next:Some", 1); (Paren_separator, "close-paren",
       "next:ampersand", 1); (Bracket_separator, "string", "next:string", 1); (Paren_separator,
       "try", "next:string", 1); (Paren_separator, "char", "next:string", 2); (Paren_separator,
       "char", "next:string", 2); (Paren_separator, "close-paren", "next:string", 2);
       (Paren_separator, "close-paren", "next:string", 1); (Paren_separator, "close-paren",
       "next:string", 1); (Paren_separator, "close-paren", "next:string", 2); (Paren_separator,
       "close-bracket", "next:string", 1); (Brace_separator, "None", "next:WebSearchMode", 2);
       (Paren_separator, "close-paren", "next:false", 2); (Brace_separator, "close-paren",
       "next:WebSearchMode", 2); (Paren_separator, "close-paren", "next:false", 2);
       (Brace_separator, "close-paren", "next:WebSearchMode", 2); (Paren_separator, "close-paren",
       "next:true", 2); (Brace_trailing, "close-paren", "next:close-brace", 2); (Paren_separator,
       "close-paren", "next:tool", 1); (Paren_separator, "close-paren", "next:expected", 1);
       (Paren_trailing, "expected", "next:close-paren", 1); (Paren_separator, "close-paren",
       "next:string", 1); (Paren_trailing, "try", "next:close-paren", 2); (Paren_separator,
       "home_config", "next:launcher_config", 2); (Paren_separator, "string", "next:string", 2);
       (Paren_trailing, "string", "next:close-paren", 2); (Paren_trailing, "close-paren",
       "next:close-paren", 2); (Brace_separator, "string", "next:string", 5); (Brace_separator,
       "string", "next:string", 5); (Paren_separator, "string", "next:serde_json", 5);
       (Paren_separator, "source", "next:ampersand", 2); (Bracket_separator, "string",
       "next:string", 2); (Bracket_separator, "string", "next:string", 2); (Paren_separator,
       "program", "next:ampersand", 2); (Bracket_separator, "close-paren", "next:string", 2);
       (Bracket_separator, "close-paren", "next:string", 2); (Bracket_separator, "close-paren",
       "next:string", 2); (Bracket_separator, "close-paren", "next:string", 2);
       (Bracket_separator, "close-paren", "next:next_owner", 2); (Bracket_trailing, "close-paren",
       "next:close-bracket", 2); (Paren_separator, "close-bracket", "next:ampersand", 2);
       (Paren_separator, "launcher", "next:ampersand", 2); (Paren_separator, "env", "next:string",
       2); (Paren_trailing, "string", "next:close-paren", 2); (Paren_separator, "source",
       "next:ampersand", 2); (Bracket_separator, "string", "next:string", 2); (Bracket_separator,
       "string", "next:string", 2); (Paren_separator, "try", "next:before", 2); (Brace_separator,
       "string", "next:string", 5); (Brace_separator, "string", "next:string", 5);
       (Paren_separator, "string", "next:serde_json", 5); (Paren_separator, "program",
       "next:ampersand", 2); (Bracket_separator, "close-paren", "next:string", 2);
       (Bracket_separator, "close-paren", "next:string", 2); (Bracket_separator, "close-paren",
       "next:string", 2); (Bracket_separator, "close-paren", "next:string", 2);
       (Bracket_separator, "close-paren", "next:source", 2); (Bracket_trailing, "close-paren",
       "next:close-bracket", 2); (Paren_separator, "close-bracket", "next:ampersand", 2);
       (Paren_separator, "launcher", "next:ampersand", 2); (Paren_separator, "env", "next:string",
       2); (Paren_trailing, "string", "next:close-paren", 2); (Paren_separator, "source",
       "next:ampersand", 2); (Bracket_separator, "string", "next:string", 2); (Bracket_separator,
       "string", "next:string", 2); (Paren_separator, "close-paren", "next:string", 2);
       (Paren_separator, "close-paren", "next:ampersand", 2); (Bracket_separator, "string",
       "next:string", 2); (Bracket_separator, "string", "next:string", 2); (Paren_trailing,
       "close-bracket", "next:close-paren", 2); (Paren_separator, "home_config",
       "next:launcher_config", 2); (Paren_separator, "close-paren", "next:string", 0);
       (Paren_separator, "source", "next:ampersand", 0); (Bracket_separator, "string",
       "next:string", 0); (Bracket_separator, "string", "next:string", 0); (Bracket_separator,
       "string", "next:string", 0); (Bracket_separator, "string", "next:string", 0);
       (Bracket_trailing, "string", "next:close-bracket", 0); (Paren_trailing, "close-bracket",
       "next:close-paren", 0); (Paren_separator, "close-paren", "next:string", 0);
       (Paren_separator, "source", "next:ampersand", 0); (Bracket_separator, "string",
       "next:string", 0); (Bracket_separator, "string", "next:string", 0); (Paren_separator,
       "program", "next:ampersand", 0); (Bracket_separator, "close-paren", "next:string", 0);
       (Bracket_separator, "close-paren", "next:string", 0); (Bracket_separator, "close-paren",
       "next:string", 0); (Bracket_separator, "close-paren", "next:string", 0);
       (Bracket_separator, "close-paren", "next:source", 0); (Bracket_trailing, "close-paren",
       "next:close-bracket", 0); (Paren_separator, "close-bracket", "next:ampersand", 0);
       (Paren_separator, "launcher", "next:ampersand", 0); (Paren_separator, "env", "next:string",
       0); (Paren_trailing, "string", "next:close-paren", 0); (Paren_separator, "source",
       "next:ampersand", 0); (Bracket_separator, "string", "next:string", 0); (Bracket_separator,
       "string", "next:string", 0); (Paren_separator, "string", "next:Path", 0); (Paren_separator,
       "char", "next:std", 0); (Paren_separator, "close-paren", "next:string", 0);
       (Paren_separator, "close-paren", "next:string", 0); (Paren_separator, "close-paren",
       "next:string", 0)];
    hcomma "cli/tests/worktree.rs" "drop" 279 false
      [];

    (* exec/tests/event_processor_with_json_output.rs *)
    hcomma "exec/tests/event_processor_with_json_output.rs" "final_answer_events" 1596 false
      [(Brace_separator, "close-paren", "next:details", 2); (Brace_separator, "close-paren",
       "next:phase", 3); (Brace_trailing, "None", "next:close-brace", 3); (Brace_trailing,
       "close-paren", "next:close-brace", 2); (Brace_trailing, "close-brace", "next:close-brace",
       1); (Bracket_separator, "close-paren", "next:ThreadEvent", 0); (Brace_trailing,
       "close-paren", "next:close-brace", 1); (Bracket_trailing, "close-paren",
       "next:close-bracket", 0)];
    hcomma "exec/tests/event_processor_with_json_output.rs" "check_streamed_final_message" 1831 false
      [(Paren_separator, "close-paren", "next:string", 0); (Paren_separator, "close-paren",
       "next:ThreadItemPayload", 0); (Brace_separator, "None", "next:moderation", 1);
       (Brace_separator, "None", "next:id", 1); (Brace_separator, "close-paren", "next:text", 1);
       (Brace_separator, "close-paren", "next:phase", 1); (Brace_separator, "None",
       "next:memory_citation", 1); (Brace_separator, "None", "next:delivery", 1);
       (Brace_separator, "None", "next:questions", 1); (Brace_separator, "None",
       "next:intelligent_ui", 1); (Brace_trailing, "None", "next:close-brace", 1);
       (Paren_separator, "close-brace", "next:None", 0); (Paren_separator, "None", "next:number",
       0); (Paren_trailing, "number", "next:close-paren", 0); (Paren_trailing, "close-paren",
       "next:close-paren", 0); (Brace_separator, "close-paren", "next:turn", 1); (Brace_separator,
       "close-paren", "next:client_turn_id", 2); (Brace_separator, "None", "next:root_turn_id",
       2); (Brace_separator, "None", "next:items_view", 2); (Brace_separator, "Full",
       "next:items", 2); (Brace_separator, "items", "next:status", 2); (Brace_separator,
       "Completed", "next:error", 2); (Brace_separator, "None", "next:started_at", 2);
       (Brace_separator, "None", "next:completed_at", 2); (Brace_separator, "None",
       "next:duration_ms", 2); (Brace_trailing, "None", "next:close-brace", 2); (Brace_trailing,
       "close-brace", "next:close-brace", 1); (Paren_trailing, "close-brace", "next:close-paren",
       0); (Paren_separator, "completed", "next:CollectedThreadEvents", 0); (Brace_trailing,
       "close-paren", "next:close-brace", 2); (Brace_separator, "close-bracket", "next:status",
       1); (Brace_trailing, "InitiateShutdown", "next:close-brace", 1); (Paren_separator,
       "close-paren", "next:Some", 0)];

    (* exec/tests/suite/approval_policy.rs *)
    hcomma "exec/tests/suite/approval_policy.rs" "run_exec_with_config" 7 true
      [(Paren_separator, "close-paren", "next:config_toml", 0); (Bracket_separator, "close-paren",
       "next:responses", 0); (Paren_separator, "string", "next:string", 0); (Bracket_separator,
       "close-paren", "next:responses", 0); (Bracket_trailing, "close-paren",
       "next:close-bracket", 0); (Paren_separator, "server", "next:body", 0); (Paren_separator,
       "close-paren", "next:string", 0); (Paren_separator, "try", "next:mock", 0)];
    hcomma "exec/tests/suite/approval_policy.rs" "run_exec_with_auto_review_config" 34 true
      [(Paren_separator, "stderr", "next:_", 0); (Paren_separator, "string", "next:extra_args",
       0); (Paren_trailing, "extra_args", "next:close-paren", 0)];

    (* exec/tests/suite/completion_backfill_tests.rs *)
    hcomma "exec/tests/suite/completion_backfill_tests.rs" "body_contains" 17 false
      [];

    (* exec/tests/suite/daybreak.rs *)
    hcomma "exec/tests/suite/daybreak.rs" "started_thread" 9 false
      [(Paren_separator, "close-paren", "next:string", 0); (Paren_separator, "string",
       "next:String", 0)];
    hcomma "exec/tests/suite/daybreak.rs" "configured_daybreak_exec" 225 true
      [(Paren_separator, "string", "next:string", 0); (Paren_separator, "string", "next:string",
       0); (Paren_trailing, "string", "next:close-paren", 0); (Paren_separator, "close-paren",
       "next:serde_json", 0); (Brace_separator, "string", "next:string", 1); (Brace_separator,
       "token", "next:string", 2); (Brace_separator, "string", "next:string", 2);
       (Brace_separator, "string", "next:string", 2); (Brace_separator, "close-brace",
       "next:string", 1); (Paren_trailing, "try", "next:close-paren", 0); (Paren_separator,
       "catalog", "next:serde_json", 0); (Brace_separator, "string", "next:string", 2);
       (Brace_separator, "string", "next:string", 2); (Brace_separator, "string", "next:string",
       2); (Brace_separator, "close-bracket", "next:string", 2); (Brace_separator, "string",
       "next:string", 2); (Brace_separator, "string", "next:string", 2); (Brace_separator, "true",
       "next:string", 2); (Brace_separator, "number", "next:string", 2); (Brace_separator,
       "false", "next:string", 2); (Brace_separator, "string", "next:string", 3);
       (Brace_separator, "close-brace", "next:string", 2); (Brace_separator, "close-bracket",
       "next:string", 2); (Bracket_separator, "string", "next:string", 3); (Bracket_separator,
       "string", "next:string", 3); (Paren_trailing, "try", "next:close-paren", 0);
       (Paren_separator, "close-paren", "next:format", 0); (Paren_separator, "string",
       "next:server", 0); (Paren_separator, "close-paren", "next:catalog", 0); (Paren_trailing,
       "close-paren", "next:close-paren", 0); (Brace_separator, "string", "next:string", 2);
       (Brace_separator, "string", "next:string", 2); (Paren_separator, "test", "next:server", 0)];

    (* exec/tests/suite/ephemeral.rs *)
    hcomma "exec/tests/suite/ephemeral.rs" "exec_sse_response" 10 false
      [(Bracket_separator, "close-paren", "next:responses", 0); (Paren_separator, "string",
       "next:string", 0); (Bracket_separator, "close-paren", "next:responses", 0);
       (Bracket_trailing, "close-paren", "next:close-bracket", 0)];
    hcomma "exec/tests/suite/ephemeral.rs" "session_rollout_count" 18 false
      [];

    (* exec/tests/suite/resume.rs *)
    hcomma "exec/tests/suite/resume.rs" "find_session_file_containing_marker" 20 false
      [(Brace_separator, "e", "next:Err", 2); (Brace_trailing, "continue", "next:close-brace", 2);
       (Angle_separator, "Value", "next:_", 2)];
    hcomma "exec/tests/suite/resume.rs" "extract_conversation_id" 68 false
      [];
    hcomma "exec/tests/suite/resume.rs" "last_user_image_count" 80 false
      [(Angle_separator, "Value", "next:_", 1)];
    hcomma "exec/tests/suite/resume.rs" "exec_sse_response" 113 false
      [(Bracket_separator, "close-paren", "next:responses", 0); (Paren_separator, "message_id",
       "next:string", 0); (Bracket_separator, "close-paren", "next:responses", 0);
       (Bracket_trailing, "close-paren", "next:close-bracket", 0)];
    hcomma "exec/tests/suite/resume.rs" "mount_exec_responses" 123 true
      [(Paren_separator, "server", "next:open-paren", 0)];

    (* exec/tests/suite/sandbox.rs *)
    hcomma "exec/tests/suite/sandbox.rs" "spawn_command_under_sandbox" 15 true
      [(Paren_separator, "NotFound", "next:err", 0); (Paren_trailing, "try", "next:close-paren",
       0); (Brace_separator, "command", "next:cwd", 1); (Brace_separator, "command_cwd",
       "next:expiration", 1); (Brace_separator, "close-paren", "next:capture_policy", 1);
       (Brace_separator, "ShellTool", "next:env", 1); (Brace_separator, "env", "next:network", 1);
       (Brace_separator, "None", "next:network_environment_id", 1); (Brace_separator, "None",
       "next:sandbox_permissions", 1); (Brace_separator, "UseDefault",
       "next:windows_sandbox_level", 1); (Brace_separator, "Disabled", "next:justification", 1);
       (Brace_separator, "None", "next:arg0", 1); (Brace_trailing, "None", "next:close-brace", 1);
       (Paren_separator, "close-brace", "next:permission_profile", 0); (Paren_separator,
       "permission_profile", "next:sandbox_cwd", 0); (Paren_separator, "sandbox_cwd",
       "next:ampersand", 0); (Paren_separator, "close-bracket", "next:ampersand", 0);
       (Paren_separator, "codex_linux_sandbox_exe", "next:ampersand", 0); (Paren_separator,
       "None", "next:codex_protocol", 0); (Paren_separator, "None", "next:false", 0);
       (Paren_trailing, "false", "next:close-paren", 0); (Paren_separator, "InvalidInput",
       "next:string", 0)];
    hcomma "exec/tests/suite/sandbox.rs" "linux_sandbox_test_env" 101 true
      [(Paren_separator, "permission_profile", "next:ampersand", 0); (Paren_separator,
       "command_cwd", "next:ampersand", 0); (Paren_separator, "sandbox_cwd", "next:HashMap", 0);
       (Paren_trailing, "close-paren", "next:close-paren", 0)];
    hcomma "exec/tests/suite/sandbox.rs" "can_apply_linux_sandbox_policy" 124 true
      [(Paren_separator, "close-bracket", "next:command_cwd", 0); (Paren_separator, "close-paren",
       "next:permission_profile", 0); (Paren_separator, "permission_profile", "next:sandbox_cwd",
       0); (Paren_separator, "sandbox_cwd", "next:StdioPolicy", 0); (Paren_separator,
       "RedirectForShellTool", "next:env", 0); (Paren_trailing, "env", "next:close-paren", 0)];
    hcomma "exec/tests/suite/sandbox.rs" "unix_sock_body" 419 false
      [(Paren_separator, "AF_UNIX", "next:libc", 1); (Paren_separator, "SOCK_DGRAM",
       "next:number", 1); (Paren_separator, "number", "next:fds", 1); (Paren_separator, "r",
       "next:number", 1); (Paren_separator, "number", "next:string", 1); (Paren_separator,
       "string", "next:io", 1); (Paren_separator, "close-bracket", "next:msg", 1);
       (Paren_separator, "c_void", "next:msg", 1); (Paren_separator, "number", "next:string", 1);
       (Paren_separator, "string", "next:io", 1); (Paren_separator, "close-bracket", "next:buf",
       1); (Paren_separator, "c_void", "next:buf", 1); (Paren_separator, "close-paren",
       "next:number", 1); (Paren_separator, "number", "next:std", 1); (Paren_separator,
       "close-paren", "next:std", 1); (Paren_trailing, "close-paren", "next:close-paren", 1);
       (Paren_separator, "number", "next:string", 1); (Paren_separator, "string", "next:io", 1);
       (Paren_separator, "recvd_slice", "next:ampersand", 1); (Paren_separator, "close-bracket",
       "next:string", 1); (Paren_separator, "string", "next:msg", 1); (Paren_separator,
       "close-paren", "next:recvd", 1); (Paren_separator, "AF_UNIX", "next:libc", 1);
       (Paren_separator, "SOCK_STREAM", "next:number", 1); (Paren_separator, "number",
       "next:sfds", 1); (Paren_separator, "sr", "next:number", 1); (Paren_separator, "number",
       "next:string", 1); (Paren_separator, "string", "next:io", 1); (Paren_separator,
       "close-bracket", "next:msg", 1); (Paren_separator, "c_void", "next:msg", 1);
       (Paren_separator, "number", "next:string", 1); (Paren_separator, "string", "next:io", 1);
       (Paren_separator, "close-bracket", "next:b2", 1); (Paren_separator, "c_void", "next:b2",
       1); (Paren_separator, "close-paren", "next:number", 1); (Paren_separator, "number",
       "next:string", 1); (Paren_separator, "string", "next:io", 1)];
    hcomma "exec/tests/suite/sandbox.rs" "run_code_under_sandbox" 505 true
      [(Bracket_separator, "close-paren", "next:string", 1); (Paren_separator, "cmds",
       "next:command_cwd", 1); (Paren_separator, "command_cwd", "next:permission_profile", 1);
       (Paren_separator, "permission_profile", "next:ampersand", 1); (Paren_separator,
       "sandbox_cwd", "next:stdio_policy", 1); (Paren_separator, "stdio_policy", "next:HashMap",
       1); (Paren_separator, "close-paren", "next:string", 1); (Paren_trailing, "close-paren",
       "next:close-paren", 1)];

    (* exec/tests/suite/seatbelt.rs *)
    hcomma "exec/tests/suite/seatbelt.rs" "workspace_fixture" 122 false
      [(Paren_trailing, "close-paren", "next:close-paren", 0); (Paren_separator, "temp_dir",
       "next:workspace", 0)];
    hcomma "exec/tests/suite/seatbelt.rs" "permission_profile" 133 false
      [(Paren_separator, "close-paren", "next:FileSystemAccessMode", 0); (Paren_trailing, "Write",
       "next:close-paren", 0); (Paren_separator, "path", "next:access", 0); (Paren_separator,
       "path", "next:access", 0); (Paren_trailing, "close-paren", "next:close-paren", 0);
       (Paren_separator, "file_system_policy", "next:NetworkSandboxPolicy", 0); (Paren_trailing,
       "Restricted", "next:close-paren", 0)];
    hcomma "exec/tests/suite/seatbelt.rs" "denied_glob_profile" 154 false
      [(Paren_separator, "workspace", "next:vec", 0); (Paren_separator, "close-brace",
       "next:FileSystemAccessMode", 0); (Paren_trailing, "Deny", "next:close-paren", 0);
       (Paren_trailing, "close-bracket", "next:close-paren", 0)];
    hcomma "exec/tests/suite/seatbelt.rs" "run_sandboxed_command" 164 true
      [(Paren_separator, "command", "next:workspace", 0); (Paren_separator, "close-paren",
       "next:permission_profile", 0); (Paren_separator, "permission_profile", "next:workspace",
       0); (Paren_separator, "workspace", "next:StdioPolicy", 0); (Paren_separator,
       "RedirectForShellTool", "next:HashMap", 0); (Paren_trailing, "close-paren",
       "next:close-paren", 0)];
    hcomma "exec/tests/suite/seatbelt.rs" "run_path_command" 184 true
      [(Bracket_separator, "close-paren", "next:path", 0); (Paren_separator, "close-bracket",
       "next:workspace", 0); (Paren_separator, "workspace", "next:profile", 0); (Paren_trailing,
       "profile", "next:close-paren", 0)];
    hcomma "exec/tests/suite/seatbelt.rs" "assert_denied_read" 198 true
      [(Paren_separator, "string", "next:path", 0); (Paren_separator, "path", "next:workspace",
       0); (Paren_separator, "workspace", "next:profile", 0); (Paren_separator, "close-paren",
       "next:string", 0); (Paren_separator, "string", "next:path", 0); (Paren_separator,
       "close-paren", "next:string", 0)];
    hcomma "exec/tests/suite/seatbelt.rs" "assert_file_contents" 212 false
      [(Paren_separator, "close-paren", "next:contents", 0)];
    hcomma "exec/tests/suite/seatbelt.rs" "run_shell_command" 216 true
      [(Bracket_separator, "close-paren", "next:string", 0); (Bracket_separator, "close-paren",
       "next:script", 0); (Bracket_separator, "close-paren", "next:string", 0);
       (Bracket_separator, "close-paren", "next:path", 0); (Bracket_trailing, "close-paren",
       "next:close-bracket", 0); (Paren_separator, "close-bracket", "next:workspace", 0);
       (Paren_separator, "workspace", "next:profile", 0); (Paren_trailing, "profile",
       "next:close-paren", 0)];
    hcomma "exec/tests/suite/seatbelt.rs" "run_after_policy_applied" 236 true
      [(Bracket_separator, "close-paren", "next:string", 0); (Bracket_separator, "close-paren",
       "next:script", 0); (Bracket_separator, "script", "next:string", 0); (Bracket_separator,
       "close-paren", "next:target", 0); (Bracket_separator, "close-paren", "next:ready", 0);
       (Bracket_separator, "close-paren", "next:proceed", 0); (Bracket_trailing, "close-paren",
       "next:close-bracket", 0); (Paren_separator, "command", "next:workspace", 0);
       (Paren_separator, "close-paren", "next:profile", 0); (Paren_separator, "profile",
       "next:workspace", 0); (Paren_separator, "workspace", "next:StdioPolicy", 0);
       (Paren_separator, "RedirectForShellTool", "next:HashMap", 0); (Paren_trailing,
       "close-paren", "next:close-paren", 0); (Paren_separator, "close-paren", "next:async", 0);
       (Paren_separator, "proceed", "next:string", 0)];

    (* exec/tests/suite/server_error_exit.rs *)
    hcomma "exec/tests/suite/server_error_exit.rs" "command" 33 false
      [(Paren_separator, "k", "next:v", 0); (Paren_separator, "k", "next:v", 0); (Paren_separator,
       "string", "next:string", 0); (Brace_separator, "close-paren", "next:Self", 1);
       (Brace_trailing, "close-paren", "next:close-brace", 1)];
    hcomma "exec/tests/suite/server_error_exit.rs" "check_sigterm_cleanup" 102 true
      [(Brace_separator, "close-paren", "next:string", 1); (Brace_separator, "string",
       "next:string", 1); (Brace_separator, "false", "next:string", 1); (Brace_trailing, "number",
       "next:close-brace", 1); (Paren_separator, "server", "next:responses", 0); (Paren_separator,
       "string", "next:string", 0); (Paren_separator, "string", "next:ampersand", 0);
       (Bracket_separator, "close-paren", "next:responses", 0); (Bracket_trailing, "close-paren",
       "next:close-bracket", 0); (Paren_trailing, "close-paren", "next:close-paren", 0);
       (Paren_separator, "test", "next:ampersand", 0); (Paren_separator, "server", "next:Stdio",
       0); (Bracket_separator, "string", "next:string", 0); (Brace_separator, "try",
       "next:status", 1); (Brace_trailing, "close-paren", "next:close-brace", 1);
       (Brace_separator, "close-paren", "next:BlockedPipe", 1); (Brace_trailing, "close-paren",
       "next:close-brace", 1); (Bracket_separator, "string", "next:ampersand", 0);
       (Paren_separator, "deadline", "next:cli", 0); (Paren_separator, "close-paren", "next:Some",
       0); (Paren_separator, "deadline", "next:ready", 0); (Paren_separator, "try", "next:number",
       0)];

    (* exec/tests/suite/worktree.rs *)
    hcomma "exec/tests/suite/worktree.rs" "git" 24 false
      [(Bracket_separator, "string", "next:string", 0); (Bracket_separator, "string",
       "next:string", 0); (Bracket_separator, "string", "next:string", 0); (Bracket_trailing,
       "string", "next:close-bracket", 0); (Paren_separator, "close-paren", "next:string", 0);
       (Paren_separator, "string", "next:String", 0)];
    hcomma "exec/tests/suite/worktree.rs" "started_thread" 43 false
      [(Paren_separator, "close-paren", "next:string", 0); (Paren_separator, "string",
       "next:String", 0); (Angle_separator, "angle-close", "next:_", 0)];
  ]


let live_helper_comma_case_count =
  List.length live_helper_comma_cases

let key file name line =
  file ^ "\t" ^ name ^ "\t" ^ string_of_int line

let row_keys =
  List.sort String.compare
    (List.map
       (fun c -> key c.hcomma_file c.hcomma_name c.hcomma_line)
       live_helper_comma_cases)

let all_entries =
  List.concat_map (fun c -> c.hcomma_entries)
    live_helper_comma_cases

let kind_count kind =
  List.length
    (List.filter (fun (k, _, _, _) -> k = kind)
       all_entries)

let kind_cases kind =
  List.length
    (List.filter
       (fun c ->
         List.exists (fun (k, _, _, _) -> k = kind)
           c.hcomma_entries)
       live_helper_comma_cases)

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

let distinct strings =
  List.length (List.sort_uniq String.compare strings)

let domain_entries domain =
  List.fold_left
    (fun acc c ->
      acc
      + if domain_of_file c.hcomma_file = domain then
          List.length c.hcomma_entries
        else 0)
    0 live_helper_comma_cases

let domain_kind_count domain kind =
  List.fold_left
    (fun acc c ->
      acc
      + if domain_of_file c.hcomma_file = domain then
          List.length
            (List.filter
               (fun (k, _, _, _) -> k = kind)
               c.hcomma_entries)
        else 0)
    0 live_helper_comma_cases

let domain_rows domain =
  List.length
    (List.filter
       (fun c -> domain_of_file c.hcomma_file = domain)
       live_helper_comma_cases)

let domain_cases_with_entries domain =
  List.length
    (List.filter
       (fun c ->
         domain_of_file c.hcomma_file = domain
         && c.hcomma_entries <> [])
       live_helper_comma_cases)

let cases_with_kind_count n =
  List.length
    (List.filter
       (fun c ->
         List.length
           (List.sort_uniq compare
              (List.map (fun (k, _, _, _) -> k)
                 c.hcomma_entries))
         = n)
       live_helper_comma_cases)

let entries_of_async async_ =
  List.fold_left
    (fun acc c ->
      acc
      + if c.hcomma_async = async_ then
          List.length c.hcomma_entries
        else 0)
    0 live_helper_comma_cases

let max_entries =
  List.fold_left
    (fun acc c -> max acc (List.length c.hcomma_entries))
    0 live_helper_comma_cases

let depth_count n =
  List.length
    (List.filter (fun (_, _, _, d) -> d = n) all_entries)

let live_helper_comma_goldens_check () =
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
  let round69_keys =
    List.sort String.compare
      (List.map
         (fun c ->
           let open
             Codex_cli_live_test_helper_dot_surface
           in
           key c.hdot_file c.hdot_name c.hdot_line)
         Codex_cli_live_test_helper_dot_surface
         .live_helper_dot_cases)
  in
  [
    ( "141 helper rows, set equals round-20 Helper_fn \
       registry and round-69 rows",
      live_helper_comma_case_count = 141
      && row_keys = registry_keys
      && row_keys = round69_keys );
    ( "row order and async flags agree with round 69, \
       55 async",
      List.length
        (List.filter (fun c -> c.hcomma_async)
           live_helper_comma_cases)
      = 55
      && List.for_all2
           (fun c d ->
             let open
               Codex_cli_live_test_helper_dot_surface
             in
             c.hcomma_file = d.hdot_file
             && c.hcomma_name = d.hdot_name
             && c.hcomma_line = d.hdot_line
             && c.hcomma_async = d.hdot_async)
           live_helper_comma_cases
           Codex_cli_live_test_helper_dot_surface
           .live_helper_dot_cases );
    ( "1631 entries in 127 helpers, 14 spelling none",
      List.length all_entries = 1631
      && List.length
           (List.filter
              (fun c -> c.hcomma_entries <> [])
              live_helper_comma_cases)
         = 127 );
    ( "async 1188 against sync 443 entries, 52 async \
       and 75 sync helpers carrying",
      entries_of_async true = 1188
      && entries_of_async false = 443
      && List.length
           (List.filter
              (fun c -> c.hcomma_async && c.hcomma_entries <> [])
              live_helper_comma_cases)
         = 52
      && List.length
           (List.filter
              (fun c ->
                (not c.hcomma_async) && c.hcomma_entries <> [])
              live_helper_comma_cases)
         = 75 );
    ( "1233 integration, 266 exec, 79 doctor, 53 \
       support entries",
      domain_entries Integration_helper = 1233
      && domain_entries Exec_helper = 266
      && domain_entries Doctor_helper = 79
      && domain_entries Support_helper = 53 );
    ( "95/32/5/9 rows, 85/29/5/8 carrying entries by \
       domain",
      domain_rows Integration_helper = 95
      && domain_rows Exec_helper = 32
      && domain_rows Doctor_helper = 5
      && domain_rows Support_helper = 9
      && domain_cases_with_entries Integration_helper
         = 85
      && domain_cases_with_entries Exec_helper = 29
      && domain_cases_with_entries Doctor_helper = 5
      && domain_cases_with_entries Support_helper = 8 );
    ( "39 files define helpers, 37 carry entries",
      distinct
        (List.map (fun c -> c.hcomma_file)
           live_helper_comma_cases)
      = 39
      && distinct
           (List.map (fun c -> c.hcomma_file)
              (List.filter
                 (fun c -> c.hcomma_entries <> [])
                 live_helper_comma_cases))
         = 37 );
    ( "max 358 entries, worktree fork and daemon \
       startup hold 603 of 1631",
      max_entries = 358
      && List.fold_left
           (fun acc c ->
             acc
             + if
                 c.hcomma_name = "worktree_start_and_fork"
                 || c.hcomma_name = "daemon_startup"
               then List.length c.hcomma_entries
               else 0)
           0 live_helper_comma_cases
         = 603 );
    ( "Paren separator 862 in 119, trailing 150 in 63",
      kind_count Paren_separator = 862
      && kind_cases Paren_separator = 119
      && kind_count Paren_trailing = 150
      && kind_cases Paren_trailing = 63 );
    ( "Bracket separator 275 in 38, trailing 39 in 22",
      kind_count Bracket_separator = 275
      && kind_cases Bracket_separator = 38
      && kind_count Bracket_trailing = 39
      && kind_cases Bracket_trailing = 22 );
    ( "Brace separator 220 in 31, trailing 62 in 27",
      kind_count Brace_separator = 220
      && kind_cases Brace_separator = 31
      && kind_count Brace_trailing = 62
      && kind_cases Brace_trailing = 27 );
    ( "Angle separator 23 in 11, no bare or angle \
       trailing comma",
      kind_count Angle_separator = 23
      && kind_cases Angle_separator = 11 );
    ( "trailing 251 and separators 1380 reproduce \
       round 56",
      kind_count Paren_trailing + kind_count Bracket_trailing
      + kind_count Brace_trailing
      = 251
      && kind_count Paren_separator
         + kind_count Bracket_separator
         + kind_count Brace_separator
         + kind_count Angle_separator
         = 1380 );
    ( "subjects string 550, close-paren 478, \
       close-bracket 60, try 43",
      subject_count "string" = 550
      && subject_count "close-paren" = 478
      && subject_count "close-bracket" = 60
      && subject_count "try" = 43
      && subject_count "_" = 21 );
    ( "next forms string 623, ampersand 92, \
       close-paren 150, open-paren 36",
      detail_count "next:string" = 623
      && detail_count "next:ampersand" = 92
      && detail_count "next:close-paren" = 150
      && detail_count "next:open-paren" = 36
      && detail_count "next:anyhow" = 11 );
    ( "175 distinct subjects, 241 distinct details",
      distinct (List.map (fun (_, s, _, _) -> s)
                  all_entries)
      = 175
      && distinct (List.map (fun (_, _, d, _) -> d)
                     all_entries)
         = 241 );
    ( "kinds per helper 0/1/2/3/4/5/6/7 as \
       14/42/38/18/17/4/5/3",
      cases_with_kind_count 0 = 14
      && cases_with_kind_count 1 = 42
      && cases_with_kind_count 2 = 38
      && cases_with_kind_count 3 = 18
      && cases_with_kind_count 4 = 17
      && cases_with_kind_count 5 = 4
      && cases_with_kind_count 6 = 5
      && cases_with_kind_count 7 = 3 );
    ( "doctor no angle, support no bracket trailing; \
       angle integration 20 exec 3",
      domain_kind_count Doctor_helper Angle_separator = 0
      && domain_kind_count Support_helper Bracket_trailing
         = 0
      && domain_kind_count Integration_helper
           Angle_separator
         = 20
      && domain_kind_count Exec_helper Angle_separator = 3 );
    ( "brace depth 0/1/2/3 as 767/405/282/91, \
       deepest 9 holds 3",
      depth_count 0 = 767
      && depth_count 1 = 405
      && depth_count 2 = 282
      && depth_count 3 = 91
      && depth_count 5 = 51
      && depth_count 9 = 3
      && depth_count 10 = 0 );
  ]
