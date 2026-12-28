(* Cli completeness deepening round 77: live-test
   helper-body identifier vocabulary spine surface
   (2026-12-26; upstream 52baeae).

   Remaining untranscribed cli surface was 0; rounds
   20/22/24/26-76 transcribed the helper definitions,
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
   underscore, self/Self, mut, path-separator, dot,
   comma, paren-group, brace-group, keyword,
   arithmetic/residual-glyph, string-literal and
   format-placeholder surfaces, but no round registered
   the identifier vocabulary itself: every earlier
   round entered only the head names its own taxonomy
   seated (method, callee, field, binding, type), so
   the distinct names a helper spells, their naming
   forms and their reuse counts were never entered as
   one spine.  This module transcribes that surface
   1:1 per helper, distinct names in first-occurrence
   body order, over all 67 live-test .rs files
   (string/comment/raw-string/char aware, nested fn
   item excluded from its parent and counted in its
   own row, closure bodies included, attribute spans
   and signatures excluded; keywords including
   self/Self and the 79 standalone underscores are
   not identifiers here, their rounds own them, and
   names inside string literals belong to round 76;
   fn census reconciles exactly 565 = 424 cases + 141
   helpers, row set and order equal the round-76
   format-placeholder rows with async agreement;
   extractor validated against known totals let 588,
   if 196, else 88, await 191, mut 123, self 57,
   Self 10, ? 580, == 126, semicolons 1,245, commas
   1,631, :: 1,206 and the 2,011 string literals,
   all reproduced exactly, and the 8,101 identifier
   occurrences below are the 8,180 identifier tokens
   less the 79 standalone underscores): 3,499
   distinct-per-helper entries in 139 helpers, the
   other 2 (the empty Drop helpers in
   app_server_daemon_windows and worktree) spelling
   no identifier in-body; 1,001 distinct names
   overall, 73 of them in at least 10 helpers.
   Async-led: all 55 async helpers carry 2,180
   entries against 84 of 86 sync carrying 1,319.
   Domains integration 2,396/93, exec 754/32, doctor
   117/5, support 232/9; 39 files define helpers, 38
   carry entries; max 320 in worktree_start_and_fork,
   then 294 in daemon_startup -- the two scenario
   helpers hold 614 of the 3,499.  The kind is the
   naming form, the subject the identifier itself,
   the detail the first-occurrence seat class, the
   first int the in-body occurrence count, the second
   int the brace depth of the first occurrence.

   - Lower 1,872 entries in 138 helpers (406 distinct
     names, 5,222 occurrences): the method/field
     vocabulary, first seated after a dot 647 times,
     at a binding and as a path segment 345 each.
   - Snake 1,029 in 134 (408 distinct, 1,849
     occurrences): dot 378, path-segment 239, binding
     123; the widest name in any helper body is the
     53-char write_marketplace_source_with_explicit_
     empty_products, seated once as a call head.
   - Camel 542 in 124 (147 distinct, 936
     occurrences): path-head 208, path-segment 155,
     call-head 105 -- the type/constructor layer;
     Ok alone is entered in 97 helpers, new (Lower)
     in 80, path and join carry the most occurrences
     overall (183 and 192).
   - Screaming 31 in 21 (23 distinct, 42
     occurrences, plain seat 18: the env/const
     names), Upper 6 in 6 (ARCH twice, SIGTERM,
     REGISTER, STANDARD, MARKETPLACE), Single 16 in
     10 (nine letters a c e k p r s t v, plain seat
     14), Underscore 3 in 2 (_server, _model,
     _daemon, each once): no raw identifier and no
     lifetime name anywhere in a helper body.
   - Seats: dot 1,025, path-segment 749, binding
     487, path-head 422, plain 396, call-head 216,
     macro-head 129, type 75.  Reuse: 2,045 entries
     occur once in their helper, 104 occur at least
     10 times, widest command x60 in daemon_startup
     then into x54 in worktree_start_and_fork.
     First-seat depths 0/1/2/3/4/5/6/7/8/9 as
     2,412/620/220/101/34/61/18/16/16/1, the depth-9
     one check_terminal_resume_procfs called deep in
     daemon_startup.  Kinds per helper: 2 none, 1
     one, 15 two, 97 three, 19 four, 5 five, 2 six.
     Goldens cross-check the row set against the
     round-76 format-placeholder rows (exact set and
     order equality on file/name/line, async
     agreement) and pin every kind, seat and domain
     count, occurrence sums and depths.  Nothing here
     runs a test; live replay of the 424 stays with
     the differential loop.

   Reuse: ococ has no codex live-test surface;
   nothing carried verbatim per lion criterion, no
   link to ocaml_opencode_lib.  New-write share:
   100% (helper identifier data is upstream semantics
   copied 1:1; names, seats and counts only, no
   fixture values). *)

type helper_identifier_kind =
  | Lower
  | Snake
  | Camel
  | Screaming
  | Upper
  | Single
  | Underscore

type helper_identifier_domain =
  | Doctor_helper
  | Integration_helper
  | Exec_helper
  | Support_helper

type live_helper_identifier_case = {
  hi_file : string;
  hi_name : string;
  hi_line : int;
  hi_async : bool;
  hi_entries :
    (helper_identifier_kind * string * string * int
     * int)
    list;
      (* naming form, identifier, first seat,
         occurrence count, first-seat brace depth, in
         first-occurrence body order *)
}

let hi file name line async_ entries =
  {
    hi_file = file;
    hi_name = name;
    hi_line = line;
    hi_async = async_;
    hi_entries = entries;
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
  else if
    String.length file >= 5 && String.sub file 0 5 = "exec/"
  then Exec_helper
  else Integration_helper

let live_helper_identifier_cases =
  [


    (* cli/tests/app_server.rs *)
    hi "cli/tests/app_server.rs" "codex_command" 14 false
      [ (Lower,"cmd","binding",3,0);(Snake,"assert_cmd","head",1,0);(Camel,"Command","segment",1,0);
        (Lower,"new","segment",1,0);(Snake,"codex_utils_cargo_bin","head",1,0);(Snake,"cargo_bin","segment",1,0);
        (Lower,"env","dot",1,0);(Snake,"codex_home","plain",1,0);(Snake,"env_remove","dot",6,0);(Camel,"Ok","call",1,0) ];

    (* cli/tests/app_server_daemon/package.rs *)
    hi "cli/tests/app_server_daemon/package.rs" "packaged_daemon_launch" 21 false
      [ (Lower,"daemon","binding",19,0);(Camel,"TestDaemon","head",1,0);(Lower,"new","segment",1,0);
        (Lower,"standalone","binding",9,0);(Lower,"home","dot",4,0);(Lower,"path","dot",4,0);(Lower,"join","dot",34,0);
        (Lower,"package","binding",9,0);(Lower,"action","plain",6,0);(Lower,"initial","plain",9,0);
        (Camel,"InitialDaemon","head",11,0);(Camel,"Missing","segment",7,0);(Lower,"directory","binding",2,0);
        (Lower,"std","head",14,1);(Lower,"fs","segment",13,1);(Snake,"create_dir_all","segment",1,1);
        (Snake,"hard_link","segment",1,0);(Lower,"codex","dot",3,0);(Lower,"helper","binding",2,0);
        (Snake,"codex_utils_cargo_bin","head",2,1);(Snake,"write_executable","segment",2,1);(Lower,"target","binding",2,0);
        (Lower,"format","macro",1,0);(Lower,"env","segment",2,0);(Lower,"consts","segment",1,0);(Upper,"ARCH","segment",1,0);
        (Lower,"cfg","macro",2,0);(Snake,"target_os","plain",1,0);(Snake,"target_env","plain",1,0);
        (Lower,"write","segment",3,0);(Snake,"serde_json","head",4,0);(Snake,"to_vec","segment",1,0);
        (Lower,"json","segment",1,0);(Snake,"remove_file","segment",3,1);(Lower,"os","segment",1,1);
        (Lower,"unix","segment",1,1);(Lower,"symlink","segment",1,1);(Snake,"cli_selection","binding",3,0);
        (Lower,"canonicalize","dot",11,0);(Lower,"state","binding",10,0);(Lower,"log","binding",2,2);
        (Snake,"cli_before","binding",2,0);(Lower,"result","binding",5,0);(Lower,"command","dot",4,0);(Lower,"args","dot",4,0);
        (Lower,"output","dot",10,0);(Lower,"context","dot",3,0);(Lower,"ensure","macro",2,0);(Lower,"status","dot",4,0);
        (Lower,"success","dot",4,0);(Camel,"String","head",4,0);(Snake,"from_utf8_lossy","segment",4,0);
        (Lower,"stderr","dot",4,0);(Snake,"assert_eq","macro",17,0);(Lower,"contains","dot",2,0);(Camel,"Value","type",2,0);
        (Snake,"from_slice","segment",2,0);(Lower,"stdout","dot",2,0);(Lower,"dedicated","binding",4,0);
        (Snake,"initial_root","plain",3,0);(Snake,"initial_pid_file","plain",5,0);(Camel,"Legacy","segment",4,1);
        (Snake,"to_str","dot",2,0);(Lower,"assert","macro",10,0);(Lower,"exists","dot",7,0);
        (Snake,"legacy_updater","binding",2,0);(Camel,"None","plain",1,2);(Camel,"Some","call",2,1);(Lower,"pid","dot",7,1);
        (Snake,"initial_current","binding",4,1);(Lower,"current","binding",6,1);(Lower,"original","binding",5,1);
        (Snake,"original_pid","binding",5,1);(Snake,"settings_before","binding",2,1);(Lower,"read","segment",4,1);
        (Lower,"refused","binding",3,1);(Lower,"invalid","binding",2,1);(Lower,"replaced","binding",4,1);
        (Snake,"assert_ne","macro",2,1);(Snake,"wait_for_exit","call",2,1);(Lower,"lifecycle","dot",2,1);
        (Camel,"Ok","call",1,0) ];

    (* cli/tests/app_server_daemon/support.rs *)
    hi "cli/tests/app_server_daemon/support.rs" "new" 24 false
      [ (Lower,"home","binding",5,0);(Lower,"tempfile","head",1,0);(Camel,"Builder","segment",1,0);(Lower,"new","segment",2,0);
        (Snake,"tempdir_in","dot",1,0);(Lower,"codex","binding",3,0);(Snake,"codex_utils_cargo_bin","head",1,0);
        (Snake,"cargo_bin","segment",1,0);(Snake,"codex_source","binding",4,0);(Lower,"std","head",9,0);
        (Lower,"fs","segment",7,0);(Lower,"canonicalize","segment",1,0);(Lower,"target","binding",1,0);
        (Lower,"cfg","macro",1,0);(Snake,"target_os","plain",1,0);(Lower,"format","macro",3,1);(Lower,"env","segment",3,1);
        (Lower,"consts","segment",2,1);(Upper,"ARCH","segment",2,1);(Lower,"standalone","binding",4,0);
        (Lower,"path","dot",3,0);(Lower,"join","dot",9,0);(Snake,"release_name","binding",4,0);(Lower,"managed","binding",6,0);
        (Snake,"create_dir_all","segment",1,0);(Lower,"parent","dot",1,0);(Lower,"context","dot",1,0);
        (Snake,"copy_executable","call",2,1);(Lower,"ensure","macro",1,1);(Camel,"Command","head",1,1);(Lower,"arg","dot",1,1);
        (Lower,"output","dot",1,1);(Lower,"status","dot",1,1);(Lower,"success","dot",1,1);(Snake,"hard_link","segment",1,0);
        (Snake,"is_err","dot",1,0);(Lower,"write","segment",2,0);(Lower,"os","segment",1,0);(Lower,"unix","segment",1,0);
        (Lower,"symlink","segment",1,0);(Camel,"PathBuf","head",1,0);(Lower,"from","segment",1,0);
        (Lower,"state","binding",3,0);(Snake,"create_dir","segment",1,0);(Camel,"Ok","call",1,0);
        (Lower,"unmanaged","plain",1,1);(Camel,"None","type",1,1) ];

    (* cli/tests/app_server_daemon/support.rs *)
    hi "cli/tests/app_server_daemon/support.rs" "command" 75 false
      [ (Lower,"command","binding",3,0);(Camel,"Command","head",1,0);(Lower,"new","segment",1,0);(Lower,"codex","dot",1,0);
        (Lower,"env","dot",1,0);(Lower,"home","dot",1,0);(Lower,"path","dot",1,0) ];

    (* cli/tests/app_server_daemon/support.rs *)
    hi "cli/tests/app_server_daemon/support.rs" "lifecycle" 81 false
      [ (Lower,"output","binding",5,0);(Lower,"command","dot",1,0);(Lower,"args","dot",1,0);(Lower,"action","plain",1,0);
        (Lower,"ensure","macro",1,0);(Lower,"status","dot",1,0);(Lower,"success","dot",1,0);(Camel,"String","head",1,0);
        (Snake,"from_utf8_lossy","segment",1,0);(Lower,"stderr","dot",1,0);(Camel,"Ok","call",1,0);
        (Snake,"serde_json","head",1,0);(Snake,"from_slice","segment",1,0);(Lower,"stdout","dot",1,0) ];

    (* cli/tests/app_server_daemon/support.rs *)
    hi "cli/tests/app_server_daemon/support.rs" "pid" 94 false
      [ (Lower,"record","binding",2,0);(Lower,"std","head",1,0);(Lower,"fs","segment",1,0);(Lower,"read","segment",1,0);
        (Lower,"home","dot",1,0);(Lower,"path","dot",1,0);(Lower,"join","dot",2,0);(Lower,"name","plain",1,0);
        (Snake,"with_context","dot",1,0);(Lower,"format","macro",1,0);(Camel,"Ok","call",1,0);(Snake,"serde_json","head",1,0);
        (Snake,"from_slice","segment",1,0);(Camel,"Value","type",1,0);(Snake,"as_u64","dot",1,0);(Lower,"context","dot",1,0);
        (Lower,"u32","plain",1,0) ];

    (* cli/tests/app_server_daemon/support.rs *)
    hi "cli/tests/app_server_daemon/support.rs" "drop" 104 false
      [ (Camel,"Some","binding",1,0);(Lower,"child","binding",3,0);(Lower,"unmanaged","dot",1,0);(Lower,"take","dot",1,0);
        (Lower,"kill","dot",1,1);(Lower,"wait","dot",1,1);(Lower,"lifecycle","dot",1,0);(Camel,"Ok","binding",1,0);
        (Lower,"pid","plain",3,0);(Lower,"signal","call",1,1);(Lower,"libc","head",1,1);(Upper,"SIGTERM","segment",1,1) ];

    (* cli/tests/app_server_daemon/support.rs *)
    hi "cli/tests/app_server_daemon/support.rs" "signal" 116 false
      [ (Snake,"raw_pid","binding",2,0);(Lower,"libc","head",2,0);(Snake,"pid_t","segment",1,0);
        (Snake,"try_from","segment",1,0);(Lower,"pid","plain",1,0);(Lower,"context","dot",1,0);(Lower,"ensure","macro",1,0);
        (Lower,"kill","segment",1,1);(Lower,"signal","plain",1,1);(Lower,"std","head",1,0);(Lower,"io","segment",1,0);
        (Camel,"Error","segment",1,0);(Snake,"last_os_error","segment",1,0);(Camel,"Ok","call",1,0) ];

    (* cli/tests/app_server_daemon/support.rs *)
    hi "cli/tests/app_server_daemon/support.rs" "wait_for_exit" 126 false
      [ (Lower,"deadline","binding",2,0);(Camel,"Instant","head",2,0);(Lower,"now","segment",2,0);
        (Camel,"Duration","head",2,0);(Snake,"from_secs","segment",1,0);(Lower,"output","binding",4,1);
        (Camel,"Command","head",1,1);(Lower,"new","segment",1,1);(Lower,"args","dot",1,1);(Lower,"pid","plain",1,1);
        (Snake,"to_string","dot",1,1);(Lower,"context","dot",1,1);(Lower,"state","binding",2,1);(Camel,"String","head",1,1);
        (Snake,"from_utf8_lossy","segment",1,1);(Lower,"stdout","dot",1,1);(Lower,"status","dot",1,1);
        (Lower,"success","dot",1,1);(Lower,"trim","dot",1,1);(Snake,"starts_with","dot",1,1);(Camel,"Ok","call",1,2);
        (Lower,"ensure","macro",1,1);(Lower,"std","head",1,1);(Lower,"thread","segment",1,1);(Lower,"sleep","segment",1,1);
        (Snake,"from_millis","segment",1,1) ];

    (* cli/tests/app_server_daemon_windows.rs *)
    hi "cli/tests/app_server_daemon_windows.rs" "drop" 56 false [];

    (* cli/tests/cloud_config.rs *)
    hi "cli/tests/cloud_config.rs" "for_backend" 59 true
      [ (Lower,"server","binding",4,0);(Camel,"MockServer","head",1,0);(Lower,"start","segment",1,0);
        (Snake,"chatgpt_base_url","binding",3,0);(Lower,"format","macro",3,0);(Lower,"uri","dot",2,0);
        (Snake,"codex_home","binding",6,0);(Camel,"TempDir","head",1,0);(Lower,"new","segment",3,0);
        (Snake,"user_config","binding",3,0);(Lower,"std","head",1,0);(Lower,"fs","segment",1,0);(Lower,"write","segment",1,0);
        (Lower,"path","dot",4,0);(Lower,"join","dot",1,0);(Snake,"bootstrap_config","binding",3,0);
        (Snake,"load_config_toml_with_layer_stack","call",1,0);(Camel,"Some","call",4,0);(Camel,"AbsolutePathBuf","head",1,0);
        (Snake,"from_absolute_path","segment",1,0);(Camel,"Vec","head",1,0);(Camel,"ConfigLoadOptions","head",1,0);
        (Lower,"default","segment",1,0);(Snake,"config_toml","dot",2,0);(Snake,"cli_auth_credentials_store","dot",1,0);
        (Camel,"AuthCredentialsStoreMode","head",2,0);(Camel,"File","segment",2,0);(Snake,"as_deref","dot",1,0);
        (Snake,"as_str","dot",1,0);(Lower,"eprintln","macro",1,1);(Camel,"Ok","call",2,1);(Camel,"None","plain",1,1);
        (Snake,"write_chatgpt_auth","call",1,0);(Camel,"ChatGptAuthFixture","head",1,0);(Snake,"account_id","dot",1,0);
        (Snake,"chatgpt_account_id","dot",1,0);(Snake,"chatgpt_user_id","dot",1,0);(Snake,"plan_type","dot",1,0);
        (Snake,"mcp_url","binding",2,0) ];

    (* cli/tests/cloud_config.rs *)
    hi "cli/tests/cloud_config.rs" "new" 105 true
      [ (Camel,"Some","binding",2,0);(Lower,"fixture","plain",4,0);(Snake,"for_backend","segment",1,0);(Camel,"Ok","call",2,1);
        (Camel,"None","plain",1,1);(Snake,"mcp_url","binding",2,0);(Snake,"managed_config","binding",2,0);
        (Lower,"format","macro",1,0);(Camel,"Mock","head",1,0);(Lower,"given","segment",1,0);(Lower,"method","call",1,0);
        (Lower,"and","dot",3,0);(Lower,"path","call",1,0);(Lower,"header","call",2,0);(Snake,"respond_with","dot",1,0);
        (Camel,"ResponseTemplate","head",1,0);(Lower,"new","segment",1,0);(Snake,"set_body_json","dot",1,0);
        (Lower,"json","macro",1,0);(Lower,"expect","dot",1,0);(Lower,"mount","dot",1,0);(Lower,"server","dot",1,0) ];

    (* cli/tests/cloud_config.rs *)
    hi "cli/tests/cloud_config.rs" "command" 142 false
      [ (Lower,"command","binding",3,0);(Camel,"Command","head",1,0);(Lower,"new","segment",1,0);
        (Snake,"codex_utils_cargo_bin","head",1,0);(Snake,"cargo_bin","segment",1,0);(Snake,"kill_on_drop","dot",1,0);
        (Snake,"current_dir","dot",1,0);(Snake,"codex_home","dot",2,0);(Lower,"path","dot",2,0);(Lower,"env","dot",3,0);
        (Snake,"env_remove","dot",6,0);(Lower,"args","dot",2,0);(Camel,"Ok","call",1,0) ];

    (* cli/tests/cloud_config.rs *)
    hi "cli/tests/cloud_config.rs" "output" 160 true
      [ (Lower,"output","binding",7,0);(Lower,"command","dot",1,0);(Lower,"args","plain",2,0);(Lower,"ensure","macro",1,0);
        (Lower,"status","dot",2,0);(Lower,"success","dot",1,0);(Lower,"join","dot",1,0);(Camel,"String","head",2,0);
        (Snake,"from_utf8_lossy","segment",2,0);(Lower,"stdout","dot",1,0);(Lower,"stderr","dot",1,0);(Camel,"Ok","call",1,0) ];

    (* cli/tests/cloud_config.rs *)
    hi "cli/tests/cloud_config.rs" "assert_user_config_unchanged" 173 false
      [ (Snake,"assert_eq","macro",1,0);(Lower,"std","head",1,0);(Lower,"fs","segment",1,0);
        (Snake,"read_to_string","segment",1,0);(Snake,"codex_home","dot",1,0);(Lower,"path","dot",1,0);
        (Lower,"join","dot",1,0);(Snake,"user_config","dot",1,0);(Camel,"Ok","call",1,0) ];

    (* cli/tests/cloud_config.rs *)
    hi "cli/tests/cloud_config.rs" "mock_startup_bundle" 475 true
      [ (Lower,"server","plain",2,0);(Lower,"reset","dot",1,0);(Lower,"layer","binding",3,0);(Lower,"contents","plain",2,0);
        (Lower,"str","plain",1,0);(Lower,"json","macro",2,1);(Camel,"Mock","head",1,0);(Lower,"given","segment",1,0);
        (Lower,"method","call",1,0);(Lower,"and","dot",2,0);(Lower,"path","call",1,0);(Lower,"header","call",1,0);
        (Snake,"respond_with","dot",1,0);(Camel,"ResponseTemplate","head",1,0);(Lower,"new","segment",1,0);
        (Lower,"status","plain",1,0);(Snake,"set_body_json","dot",1,0);(Lower,"config","plain",1,1);
        (Lower,"requirements","plain",1,1);(Lower,"expect","dot",1,0);(Lower,"mount","dot",1,0) ];

    (* cli/tests/cloud_config.rs *)
    hi "cli/tests/cloud_config.rs" "successful_json" 535 true
      [ (Lower,"output","binding",4,0);(Lower,"command","plain",1,0);(Lower,"ensure","macro",1,0);(Lower,"status","dot",1,0);
        (Lower,"success","dot",1,0);(Camel,"Ok","call",1,0);(Snake,"serde_json","head",1,0);(Snake,"from_slice","segment",1,0);
        (Lower,"stdout","dot",1,0) ];

    (* cli/tests/cloud_config.rs *)
    hi "cli/tests/cloud_config.rs" "check_registration" 764 true
      [ (Lower,"fixture","binding",5,0);(Camel,"CloudManagedConfigFixture","head",1,0);(Snake,"for_backend","segment",1,0);
        (Lower,"context","dot",2,0);(Lower,"server","binding",6,0);(Camel,"Some","binding",1,0);(Lower,"config","plain",2,0);
        (Lower,"requirements","plain",2,0);(Lower,"bundle","plain",1,0);(Snake,"mock_startup_bundle","call",1,1);
        (Camel,"Mock","head",1,0);(Lower,"given","segment",1,0);(Lower,"method","call",1,0);(Lower,"and","dot",2,0);
        (Lower,"path","call",3,0);(Upper,"REGISTER","plain",1,0);(Lower,"header","call",1,0);
        (Snake,"registration_auth","plain",1,0);(Snake,"respond_with","dot",1,0);(Camel,"ResponseTemplate","head",1,0);
        (Lower,"new","segment",1,0);(Snake,"set_body_string","dot",1,0);(Screaming,"REGISTRATION_REACHED","plain",1,0);
        (Lower,"mount","dot",1,0);(Lower,"std","head",1,0);(Lower,"fs","segment",1,0);(Lower,"write","segment",1,0);
        (Snake,"codex_home","dot",1,0);(Lower,"join","dot",1,0);(Lower,"format","macro",1,0);(Snake,"user_config","dot",1,0);
        (Lower,"command","binding",4,0);(Lower,"uri","dot",1,0);(Lower,"env","dot",1,0);(Lower,"output","binding",4,0);
        (Lower,"timeout","call",1,0);(Camel,"Duration","head",1,0);(Snake,"from_secs","segment",1,0);
        (Lower,"stderr","binding",3,0);(Camel,"String","head",1,0);(Snake,"from_utf8_lossy","segment",1,0);
        (Lower,"assert","macro",1,0);(Lower,"status","dot",1,0);(Lower,"success","dot",1,0);(Lower,"contains","dot",1,0);
        (Snake,"expected_error","plain",1,0);(Lower,"requests","binding",2,0);(Snake,"received_requests","dot",1,0);
        (Lower,"paths","binding",2,0);(Camel,"Vec","type",1,0);(Lower,"iter","dot",1,0);(Lower,"map","dot",1,0);
        (Lower,"request","plain",2,0);(Lower,"url","dot",1,0);(Lower,"collect","dot",1,0);(Snake,"assert_eq","macro",1,0);
        (Snake,"expected_paths","plain",1,0);(Camel,"Ok","call",1,0) ];

    (* cli/tests/common/remote_exec.rs *)
    hi "cli/tests/common/remote_exec.rs" "start" 38 true
      [ (Lower,"model","binding",4,0);(Lower,"responses","head",2,0);(Snake,"start_mock_server","segment",1,0);
        (Lower,"requests","binding",2,0);(Camel,"Mock","head",1,0);(Lower,"given","segment",1,0);(Lower,"method","call",1,0);
        (Lower,"and","dot",1,0);(Lower,"path","call",1,0);(Snake,"respond_with","dot",1,0);
        (Snake,"sse_response","segment",1,0);(Snake,"create_final_assistant_message_sse_response","call",1,0);
        (Lower,"response","plain",1,0);(Lower,"expect","dot",1,0);(Snake,"expected_requests","plain",1,0);
        (Snake,"mount_as_scoped","dot",1,0);(Lower,"configure","call",1,0);(Camel,"MockResponsesConfig","head",1,0);
        (Lower,"new","segment",3,0);(Lower,"uri","dot",1,0);(Snake,"with_root_config","dot",1,0);(Lower,"write","dot",1,0);
        (Snake,"server_home","plain",3,0);(Lower,"server","binding",2,0);(Camel,"TestAppServer","head",1,0);
        (Lower,"builder","segment",1,0);(Snake,"with_program","dot",1,0);(Lower,"codex","plain",3,0);
        (Snake,"with_codex_home","dot",1,0);(Snake,"with_plugin_startup_tasks","dot",1,0);
        (Snake,"without_managed_config","dot",1,0);(Snake,"with_args","dot",1,0);(Snake,"with_env_overrides","dot",1,0);
        (Snake,"env_overrides","plain",1,0);(Lower,"build","dot",1,0);(Snake,"socket_path","binding",4,0);
        (Snake,"codex_app_server","head",1,0);(Snake,"app_server_control_socket_path","segment",1,0);
        (Lower,"timeout","call",1,0);(Camel,"Duration","head",2,0);(Snake,"from_secs","segment",1,0);
        (Snake,"as_path","dot",2,1);(Snake,"try_exists","dot",1,1);(Lower,"tokio","head",1,2);(Lower,"time","segment",1,2);
        (Lower,"sleep","segment",1,2);(Snake,"from_millis","segment",1,2);(Lower,"anyhow","head",1,1);
        (Camel,"Ok","segment",2,1);(Lower,"endpoint","binding",3,0);(Lower,"format","macro",1,0);(Lower,"display","dot",1,0);
        (Lower,"app","binding",3,0);(Camel,"RemoteAppServerClient","head",1,0);(Lower,"connect","segment",1,0);
        (Camel,"RemoteAppServerConnectArgs","plain",1,0);(Snake,"required_human_approval","plain",1,1);
        (Camel,"RemoteAppServerEndpoint","head",1,1);(Camel,"UnixSocket","segment",1,1);(Snake,"client_name","plain",1,1);
        (Snake,"to_string","dot",2,1);(Snake,"client_version","plain",1,1);(Snake,"experimental_api","plain",1,1);
        (Snake,"mcp_server_openai_form_elicitation","plain",1,1);(Snake,"opt_out_notification_methods","plain",1,1);
        (Camel,"Vec","head",1,1);(Snake,"channel_capacity","plain",1,1);
        (Screaming,"DEFAULT_IN_PROCESS_CHANNEL_CAPACITY","type",1,1);(Lower,"started","binding",2,0);
        (Camel,"ThreadStartResponse","type",1,0);(Snake,"request_typed","dot",1,0);(Camel,"ClientRequest","head",1,0);
        (Camel,"ThreadStart","segment",1,0);(Snake,"request_id","plain",1,1);(Camel,"RequestId","head",1,1);
        (Camel,"Integer","segment",1,1);(Lower,"params","plain",1,1);(Camel,"ThreadStartParams","head",1,1);
        (Lower,"default","segment",1,1);(Snake,"caller_home","plain",1,1);(Camel,"TempDir","head",1,1);
        (Snake,"to_path_buf","dot",1,1);(Underscore,"_server","plain",1,1);(Underscore,"_model","plain",1,1);
        (Lower,"thread","dot",1,0);(Lower,"id","dot",1,0) ];

    (* cli/tests/common/remote_exec.rs *)
    hi "cli/tests/common/remote_exec.rs" "caller_command" 109 false
      [ (Lower,"command","binding",3,0);(Camel,"Command","head",1,0);(Lower,"new","segment",1,0);(Lower,"codex","dot",1,0);
        (Lower,"env","dot",1,0);(Snake,"caller_home","dot",2,0);(Lower,"path","dot",2,0);(Snake,"current_dir","dot",1,0);
        (Snake,"kill_on_drop","dot",1,0) ];

    (* cli/tests/daemon_startup.rs *)
    hi "cli/tests/daemon_startup.rs" "check_terminal_resume_procfs" 16 false
      [ (Lower,"proc","binding",4,0);(Lower,"std","head",1,0);(Lower,"path","segment",1,0);(Camel,"PathBuf","segment",1,0);
        (Lower,"from","segment",1,0);(Lower,"format","macro",2,0);(Snake,"assert_eq","macro",2,0);(Lower,"fs","head",3,0);
        (Snake,"read_link","segment",2,0);(Lower,"join","dot",3,0);(Lower,"executable","plain",1,0);
        (Lower,"canonicalize","dot",2,0);(Lower,"cwd","plain",1,0);(Lower,"environment","binding",2,0);
        (Lower,"read","segment",1,0);(Lower,"key","plain",1,0);(Lower,"value","plain",1,0);(Lower,"repeat","dot",2,0);
        (Lower,"token","plain",1,0);(Lower,"len","dot",2,0);(Screaming,"LEGACY_RESUME_TOKEN","plain",1,0);
        (Snake,"to_string","dot",1,0);(Lower,"expected","binding",2,1);(Lower,"ensure","macro",1,1);(Lower,"split","dot",1,1);
        (Lower,"byte","plain",2,1);(Lower,"any","dot",1,1);(Lower,"entry","plain",2,1);(Snake,"as_bytes","dot",1,1);
        (Camel,"Ok","call",1,0) ];

    (* cli/tests/daemon_startup.rs *)
    hi "cli/tests/daemon_startup.rs" "daemon_startup" 241 true
      [ (Screaming,"MODEL_LABEL","binding",10,0);(Lower,"str","plain",6,0);(Lower,"elevated","binding",7,0);
        (Snake,"codex_app_server_daemon","head",1,0);(Snake,"is_elevated","segment",1,0);
        (Snake,"elevated_launch","binding",3,0);(Lower,"command","plain",60,0);(Snake,"starts_with","dot",5,0);
        (Snake,"custom_oss","binding",5,0);(Lower,"codex","binding",11,0);(Snake,"codex_utils_cargo_bin","head",3,0);
        (Snake,"cargo_bin","segment",1,0);(Lower,"canonicalize","dot",2,0);(Lower,"workspace","binding",2,0);
        (Lower,"tempfile","head",4,0);(Lower,"tempdir","segment",3,0);(Snake,"workspace_path","binding",12,0);
        (Lower,"path","dot",27,0);(Lower,"home","binding",24,0);(Camel,"Builder","segment",1,0);(Lower,"new","segment",10,0);
        (Snake,"tempdir_in","dot",1,0);(Lower,"anyhow","head",5,0);(Lower,"ensure","segment",28,0);
        (Camel,"Command","head",4,0);(Lower,"env","dot",28,0);(Lower,"arg","dot",3,0);(Lower,"output","dot",15,0);
        (Lower,"status","dot",8,0);(Lower,"success","dot",4,0);(Lower,"mismatch","binding",6,0);
        (Snake,"bedrock_onboarding","binding",5,0);(Lower,"matches","macro",13,0);(Snake,"trust_restart","binding",7,0);
        (Lower,"fs","head",22,1);(Snake,"create_dir","segment",1,1);(Lower,"join","dot",22,1);(Lower,"write","segment",6,1);
        (Lower,"model","binding",7,0);(Camel,"Some","call",16,1);(Snake,"app_test_support","head",3,1);
        (Snake,"create_mock_responses_server_sequence_unchecked","segment",1,1);(Lower,"vec","macro",5,1);
        (Snake,"create_final_assistant_message_sse_response","segment",2,1);(Camel,"None","plain",4,1);
        (Lower,"format","macro",10,0);(Snake,"to_string","dot",9,1);(Lower,"uri","dot",1,1);(Camel,"String","head",10,1);
        (Snake,"serde_json","head",10,0);(Lower,"persisted","binding",5,0);(Lower,"disabling","binding",7,0);
        (Lower,"restart","binding",5,0);(Lower,"std","head",5,0);(Lower,"vars","segment",1,0);(Lower,"collect","dot",3,0);
        (Lower,"collections","segment",1,0);(Camel,"HashMap","segment",1,0);(Lower,"key","binding",6,0);
        (Lower,"remove","dot",6,1);(Snake,"user_home","binding",3,0);(Lower,"os","segment",2,1);(Lower,"unix","segment",2,1);
        (Lower,"symlink","segment",2,1);(Lower,"insert","dot",12,1);(Lower,"into","dot",49,1);(Lower,"display","dot",4,1);
        (Lower,"entry","dot",1,1);(Snake,"or_default","dot",1,1);(Lower,"token","binding",3,0);(Lower,"retain","dot",1,1);
        (Snake,"as_str","dot",2,2);(Screaming,"LEGACY_RESUME_TOKEN","plain",1,1);(Lower,"args","binding",20,0);
        (Lower,"steps","binding",39,0);(Camel,"VecDeque","type",2,0);(Lower,"u8","plain",3,0);(Lower,"managed","binding",4,1);
        (Lower,"cfg","macro",2,1);(Lower,"windows","plain",2,1);(Snake,"create_dir_all","segment",2,1);
        (Snake,"hard_link","segment",1,1);(Snake,"or_else","dot",1,1);(Snake,"copy_executable","segment",1,1);
        (Snake,"codex_uds","head",1,2);(Snake,"prepare_private_socket_directory","segment",1,2);
        (Snake,"pid_file","binding",12,0);(Lower,"result","binding",8,0);(Snake,"existing_daemon","binding",9,1);
        (Lower,"started","binding",3,2);(Snake,"env_clear","dot",3,2);(Lower,"envs","dot",3,2);(Snake,"current_dir","dot",2,2);
        (Snake,"from_utf8_lossy","segment",5,2);(Lower,"stderr","dot",3,2);(Lower,"read","segment",9,2);
        (Lower,"expected","binding",6,1);(Lower,"sqlite","binding",2,3);(Snake,"codex_state","head",1,3);
        (Camel,"SqliteConfig","segment",1,3);(Snake,"new_for_testing","segment",1,3);(Snake,"to_path_buf","dot",2,3);
        (Snake,"try_into","dot",1,3);(Snake,"state_db_path","dot",1,3);(Snake,"missing_id","binding",2,2);
        (Lower,"extend","dot",10,2);(Lower,"map","dot",6,2);(Snake,"to_owned","segment",2,2);(Snake,"push_back","dot",32,2);
        (Lower,"from","segment",1,2);(Lower,"push","dot",4,2);(Snake,"push_front","dot",1,3);(Lower,"action","plain",5,2);
        (Snake,"strip_prefix","dot",2,2);(Lower,"input","binding",10,2);(Lower,"unreachable","macro",1,3);
        (Snake,"thread_id","binding",3,3);(Lower,"sessions","binding",3,3);(Lower,"metadata","binding",1,3);
        (Lower,"json","segment",3,3);(Lower,"message","binding",1,3);(Lower,"program","binding",2,1);
        (Snake,"current_exe","segment",1,2);(Lower,"clone","dot",1,2);(Lower,"spawned","binding",4,1);
        (Snake,"codex_utils_pty","head",3,1);(Snake,"spawn_pty_process","segment",1,1);(Snake,"as_os_str","dot",1,1);
        (Camel,"TerminalSize","segment",1,1);(Lower,"rows","plain",1,2);(Lower,"cols","plain",1,2);
        (Camel,"ChildFds","segment",1,1);(Camel,"Inherited","segment",1,1);(Lower,"exit","binding",2,1);
        (Snake,"exit_rx","dot",1,1);(Lower,"session","binding",8,1);(Lower,"writer","binding",5,1);
        (Snake,"writer_sender","dot",1,1);(Lower,"stdout","binding",3,1);(Snake,"stdout_rx","dot",1,1);
        (Snake,"initial_agents_screen","binding",3,1);(Lower,"screen","binding",21,1);(Lower,"vt100","head",1,1);
        (Camel,"Parser","segment",1,1);(Lower,"queries","binding",2,1);(Camel,"Vec","type",2,1);
        (Lower,"timeout","binding",4,1);(Camel,"Duration","head",3,1);(Snake,"from_secs","segment",2,1);
        (Lower,"tokio","head",5,1);(Lower,"time","segment",7,1);(Lower,"bytes","binding",10,3);(Lower,"select","segment",1,3);
        (Lower,"recv","dot",2,4);(Lower,"sleep","segment",1,4);(Snake,"from_millis","segment",1,4);(Lower,"front","dot",3,4);
        (Snake,"is_some_and","dot",2,4);(Lower,"ready","plain",11,4);(Lower,"send","dot",4,5);(Snake,"to_vec","dot",4,5);
        (Snake,"push_str","dot",2,3);(Lower,"process","dot",3,3);(Lower,"contains","dot",14,4);(Lower,"query","plain",4,3);
        (Lower,"reply","plain",2,3);(Snake,"is_empty","dot",2,4);(Lower,"rfind","dot",1,3);(Snake,"is_none_or","dot",1,3);
        (Lower,"end","plain",2,3);(Lower,"text","binding",11,3);(Lower,"contents","dot",11,3);(Lower,"chars","dot",1,3);
        (Lower,"filter","dot",1,3);(Single,"c","plain",2,3);(Snake,"is_whitespace","dot",1,3);
        (Snake,"split_whitespace","dot",2,4);(Lower,"any","dot",2,4);(Lower,"part","plain",2,4);
        (Snake,"codex_protocol","head",2,5);(Camel,"ThreadId","segment",2,5);(Snake,"from_string","segment",2,5);
        (Snake,"is_ok","dot",2,5);(Snake,"is_ok_and","dot",1,5);(Lower,"pid","plain",5,5);(Lower,"settings","binding",5,5);
        (Camel,"Value","segment",4,5);(Snake,"from_slice","segment",2,5);(Snake,"is_null","dot",1,6);
        (Lower,"restarted","binding",3,5);(Snake,"kill_on_drop","dot",1,5);(Snake,"pop_front","dot",1,4);
        (Lower,"clear","dot",2,4);(Snake,"is_dir","dot",1,5);(Lower,"hint","binding",3,5);(Lower,"count","dot",1,5);
        (Snake,"split_once","dot",5,5);(Lower,"before","plain",4,5);(Lower,"config","binding",3,5);
        (Snake,"read_to_string","segment",1,5);(Lower,"transition","binding",4,5);(Lower,"replace","dot",5,5);
        (Snake,"to_string_lossy","dot",2,5);(Lower,"lines","dot",2,5);(Snake,"trim_end","segment",1,5);
        (Lower,"snapshot","binding",2,5);(Snake,"find_resource","segment",1,5);(Lower,"insta","head",3,5);
        (Snake,"with_settings","segment",1,5);(Snake,"snapshot_path","plain",1,6);(Lower,"parent","dot",1,6);
        (Lower,"context","dot",12,6);(Snake,"assert_snapshot","segment",2,6);(Snake,"previous_pid","binding",4,5);
        (Snake,"as_ref","dot",3,5);(Lower,"flag","binding",2,7);(Snake,"assert_eq","macro",2,7);(Lower,"exists","dot",7,5);
        (Lower,"base64","head",1,5);(Camel,"Engine","plain",1,6);(Lower,"engine","head",1,6);
        (Snake,"general_purpose","segment",1,6);(Upper,"STANDARD","segment",3,6);(Lower,"sha2","head",2,5);
        (Camel,"Digest","segment",1,5);(Lower,"id","plain",2,5);(Lower,"find","dot",3,5);(Single,"s","plain",2,5);
        (Lower,"executable","binding",2,5);(Snake,"to_str","dot",2,5);(Lower,"argv","binding",1,5);(Lower,"encode","dot",2,5);
        (Lower,"cwd","binding",1,5);(Lower,"restore","binding",3,5);(Snake,"as_bytes","dot",1,6);(Lower,"tail","plain",2,7);
        (Lower,"frame","plain",2,7);(Lower,"body","plain",4,8);(Lower,"mac","plain",2,8);(Snake,"rsplit_once","dot",1,8);
        (Lower,"digest","binding",2,8);(Camel,"Sha256","segment",1,8);(Lower,"owner","plain",2,8);(Lower,"parse","dot",2,8);
        (Lower,"u32","type",1,8);(Snake,"check_terminal_resume_procfs","call",1,9);(Lower,"actual","plain",2,8);
        (Lower,"chrono","head",1,8);(Camel,"Utc","segment",1,8);(Lower,"now","segment",1,8);(Lower,"timestamp","dot",1,8);
        (Snake,"abs_diff","dot",1,8);(Lower,"i64","type",1,8);(Lower,"warning","binding",2,6);(Lower,"line","plain",2,6);
        (Lower,"trim","dot",1,6);(Camel,"Ok","head",9,4);(Camel,"Error","segment",2,4);(Lower,"bail","segment",2,2);
        (Snake,"with_context","dot",1,1);(Snake,"map_or","dot",1,1);(Lower,"terminate","dot",2,1);
        (Lower,"stopped","binding",3,0);(Lower,"requests","binding",3,1);(Snake,"core_test_support","head",1,1);
        (Lower,"responses","segment",1,1);(Snake,"received_responses_requests","segment",1,1);(Lower,"after","plain",3,1);
        (Snake,"as_slice","dot",1,1);(Lower,"len","dot",1,2);(Lower,"assert","macro",1,1);
        (Snake,"message_input_texts","dot",1,1);(Lower,"iter","dot",2,1);(Lower,"mode","binding",2,1);
        (Snake,"codex_core","head",1,1);(Camel,"ConfigBuilder","segment",1,1);(Lower,"default","segment",1,1);
        (Snake,"codex_home","dot",1,1);(Snake,"cli_overrides","dot",1,1);(Lower,"build","dot",1,1);
        (Snake,"web_search_mode","dot",1,1);(Lower,"value","dot",1,1);(Camel,"WebSearchMode","head",4,2);
        (Camel,"Disabled","segment",1,2);(Camel,"Cached","segment",1,2);(Camel,"Bool","segment",2,2);
        (Camel,"Live","segment",1,2);(Camel,"Indexed","segment",1,2);(Lower,"phase","plain",1,1);(Lower,"request","plain",2,1);
        (Snake,"body_json","dot",1,2);(Lower,"search","binding",2,2);(Snake,"as_array","dot",1,2);(Lower,"tool","plain",4,2) ];

    (* cli/tests/debug_clear_memories.rs *)
    hi "cli/tests/debug_clear_memories.rs" "codex_command" 9 false
      [ (Lower,"cmd","binding",3,0);(Snake,"assert_cmd","head",1,0);(Camel,"Command","segment",1,0);
        (Lower,"new","segment",1,0);(Snake,"codex_utils_cargo_bin","head",1,0);(Snake,"cargo_bin","segment",1,0);
        (Lower,"env","dot",1,0);(Snake,"codex_home","plain",1,0);(Camel,"Ok","call",1,0) ];

    (* cli/tests/debug_models.rs *)
    hi "cli/tests/debug_models.rs" "codex_command" 6 false
      [ (Lower,"cmd","binding",3,0);(Snake,"assert_cmd","head",1,0);(Camel,"Command","segment",1,0);
        (Lower,"new","segment",1,0);(Snake,"codex_utils_cargo_bin","head",1,0);(Snake,"cargo_bin","segment",1,0);
        (Lower,"env","dot",1,0);(Snake,"codex_home","plain",1,0);(Camel,"Ok","call",1,0) ];

    (* cli/tests/doctor_enterprise_network.rs *)
    hi "cli/tests/doctor_enterprise_network.rs" "local_provider" 24 true
      [ (Lower,"server","binding",4,0);(Camel,"MockServer","head",1,0);(Lower,"start","segment",1,0);
        (Snake,"request_method","plain",2,0);(Snake,"request_path","type",2,0);(Lower,"status","plain",2,0);
        (Camel,"Mock","head",1,1);(Lower,"given","segment",1,1);(Lower,"method","call",1,1);(Lower,"and","dot",1,1);
        (Lower,"path","call",2,1);(Snake,"respond_with","dot",1,1);(Camel,"ResponseTemplate","head",1,1);
        (Lower,"new","segment",2,1);(Snake,"insert_header","dot",1,1);(Lower,"mount","dot",1,1);(Lower,"home","binding",3,0);
        (Camel,"TempDir","head",1,0);(Lower,"std","head",1,0);(Lower,"fs","segment",1,0);(Lower,"write","segment",1,0);
        (Lower,"join","dot",1,0);(Lower,"format","macro",1,0);(Lower,"uri","dot",1,0);(Camel,"Ok","call",1,0) ];

    (* cli/tests/doctor_enterprise_network.rs *)
    hi "cli/tests/doctor_enterprise_network.rs" "local_command" 46 false
      [ (Lower,"command","binding",4,0);(Camel,"Command","head",1,0);(Lower,"new","segment",1,0);
        (Snake,"codex_utils_cargo_bin","head",1,0);(Snake,"cargo_bin","segment",1,0);(Snake,"current_dir","dot",1,0);
        (Lower,"home","plain",2,0);(Lower,"path","dot",2,0);(Lower,"env","dot",3,0);(Lower,"stdin","dot",1,0);
        (Camel,"Stdio","head",1,0);(Lower,"null","segment",1,0);(Lower,"name","binding",2,0);(Snake,"env_remove","dot",1,1);
        (Camel,"Ok","call",1,0) ];

    (* cli/tests/doctor_enterprise_network.rs *)
    hi "cli/tests/doctor_enterprise_network.rs" "doctor_report" 454 false
      [ (Lower,"output","binding",3,0);(Camel,"Command","head",1,0);(Lower,"new","segment",1,0);
        (Snake,"codex_utils_cargo_bin","head",1,0);(Snake,"cargo_bin","segment",1,0);(Lower,"args","dot",1,0);
        (Lower,"env","dot",1,0);(Snake,"codex_home","plain",1,0);(Lower,"stdin","dot",1,0);(Camel,"Stdio","head",1,0);
        (Lower,"null","segment",1,0);(Lower,"context","dot",2,0);(Snake,"serde_json","head",1,0);
        (Snake,"from_slice","segment",1,0);(Lower,"stdout","dot",1,0) ];

    (* cli/tests/doctor_path_safety.rs *)
    hi "cli/tests/doctor_path_safety.rs" "new" 36 false
      [ (Lower,"root","binding",6,0);(Camel,"TempDir","head",1,0);(Lower,"new","segment",2,0);(Lower,"home","binding",5,0);
        (Lower,"path","dot",6,0);(Lower,"join","dot",10,0);(Lower,"std","head",13,0);(Lower,"fs","segment",7,0);
        (Snake,"create_dir","segment",1,0);(Lower,"program","binding",6,0);(Lower,"format","macro",2,0);
        (Lower,"env","segment",5,0);(Lower,"consts","segment",1,0);(Screaming,"EXE_SUFFIX","segment",1,0);
        (Lower,"source","binding",4,0);(Snake,"codex_utils_cargo_bin","head",2,0);(Snake,"cargo_bin","segment",1,0);
        (Snake,"copy_executable","call",2,1);(Lower,"anyhow","head",1,1);(Lower,"ensure","segment",1,1);
        (Lower,"process","segment",1,1);(Camel,"Command","segment",1,1);(Lower,"arg","dot",1,1);(Lower,"output","dot",1,1);
        (Lower,"status","dot",1,1);(Lower,"success","dot",1,1);(Snake,"hard_link","segment",1,0);(Snake,"is_err","dot",1,0);
        (Lower,"workspace","binding",4,0);(Lower,"bin","binding",6,0);(Lower,"marker","binding",2,0);
        (Snake,"create_dir_all","segment",2,0);(Lower,"write","segment",3,0);(Lower,"name","binding",2,0);
        (Lower,"executable","binding",2,2);(Snake,"write_executable","segment",1,2);(Snake,"join_paths","segment",1,0);
        (Lower,"iter","segment",1,0);(Lower,"once","segment",1,0);(Lower,"chain","dot",1,0);
        (Snake,"split_paths","segment",1,0);(Snake,"var_os","segment",1,0);(Snake,"unwrap_or_default","dot",1,0);
        (Camel,"Ok","call",1,0) ];

    (* cli/tests/doctor_path_safety.rs *)
    hi "cli/tests/doctor_path_safety.rs" "command" 118 false
      [ (Lower,"command","binding",3,0);(Snake,"assert_cmd","head",1,0);(Camel,"Command","segment",1,0);
        (Lower,"new","segment",1,0);(Lower,"program","dot",1,0);(Snake,"current_dir","dot",1,0);(Lower,"workspace","dot",2,0);
        (Lower,"env","dot",17,0);(Lower,"home","dot",2,0);(Lower,"root","dot",1,0);(Lower,"path","dot",2,0);
        (Lower,"marker","dot",1,0);(Lower,"join","dot",2,0);(Snake,"env_remove","dot",5,0);(Lower,"timeout","dot",1,0);
        (Camel,"Duration","head",1,0);(Snake,"from_secs","segment",1,0);(Camel,"Ok","call",1,0) ];

    (* cli/tests/exec_server.rs *)
    hi "cli/tests/exec_server.rs" "codex_command" 64 false
      [ (Lower,"cmd","binding",3,0);(Snake,"assert_cmd","head",1,0);(Camel,"Command","segment",1,0);
        (Lower,"new","segment",1,0);(Snake,"codex_utils_cargo_bin","head",1,0);(Snake,"cargo_bin","segment",1,0);
        (Lower,"env","dot",1,0);(Snake,"codex_home","plain",1,0);(Camel,"Ok","call",1,0) ];

    (* cli/tests/exec_server.rs *)
    hi "cli/tests/exec_server.rs" "assert_pat_registry_reload" 219 true
      [ (Lower,"home","binding",5,0);(Camel,"TempDir","head",1,0);(Lower,"new","segment",9,0);
        (Snake,"config_server","binding",4,0);(Camel,"MockServer","head",3,0);(Lower,"start","segment",3,0);
        (Camel,"Mock","head",7,0);(Lower,"given","segment",7,0);(Lower,"method","call",7,0);(Lower,"and","dot",15,0);
        (Lower,"path","call",11,0);(Lower,"header","call",8,0);(Snake,"respond_with","dot",7,0);
        (Camel,"ResponseTemplate","head",7,0);(Snake,"set_body_json","dot",4,0);(Snake,"serde_json","head",6,0);
        (Lower,"json","segment",5,0);(Lower,"expect","dot",7,0);(Lower,"mount","dot",7,0);(Lower,"std","head",4,0);
        (Lower,"fs","segment",4,0);(Lower,"write","segment",3,0);(Lower,"join","dot",2,0);(Lower,"format","macro",1,0);
        (Lower,"uri","dot",3,0);(Snake,"auth_path","binding",4,0);(Snake,"to_vec","segment",1,0);
        (Snake,"auth_server","binding",8,0);(Snake,"with_priority","dot",6,0);(Snake,"up_to_n_times","dot",3,0);
        (Lower,"matches","macro",4,0);(Lower,"change","plain",7,0);(Camel,"PatCredentialChange","head",23,0);
        (Camel,"Logout","segment",4,0);(Camel,"Unchanged","segment",5,0);(Lower,"account","binding",2,1);
        (Camel,"Rotate","segment",3,2);(Camel,"UnavailableReplacement","segment",4,2);(Camel,"SlowReplacement","segment",4,2);
        (Camel,"SwitchAccount","segment",3,2);(Lower,"unreachable","macro",1,2);(Lower,"response","binding",5,1);
        (Snake,"set_delay","dot",1,2);(Camel,"Duration","head",2,2);(Snake,"from_secs","segment",2,2);
        (Snake,"expected_registry_requests","binding",3,0);(Snake,"second_bearer","binding",2,0);
        (Lower,"registry","binding",6,0);(Snake,"registration_path","binding",3,0);(Snake,"credential_change_tx","plain",2,0);
        (Snake,"credential_change_rx","binding",2,0);(Lower,"tokio","head",3,0);(Lower,"sync","segment",1,0);
        (Lower,"mpsc","segment",1,0);(Snake,"unbounded_channel","segment",1,0);(Lower,"wiremock","head",1,0);
        (Camel,"Request","segment",1,0);(Lower,"result","binding",5,1);(Snake,"remove_file","segment",1,2);
        (Camel,"Ok","call",2,2);(Lower,"send","dot",1,1);(Lower,"command","binding",3,0);(Lower,"process","segment",1,0);
        (Camel,"Command","segment",1,0);(Snake,"codex_utils_cargo_bin","head",1,0);(Snake,"cargo_bin","segment",1,0);
        (Snake,"current_dir","dot",1,0);(Lower,"env","dot",4,0);(Snake,"env_remove","dot",3,0);(Lower,"args","dot",1,0);
        (Snake,"kill_on_drop","dot",1,0);(Lower,"time","segment",1,0);(Lower,"timeout","segment",1,0);
        (Lower,"output","dot",5,0);(Lower,"assert","macro",3,0);(Snake,"is_ok","dot",2,0);
        (Snake,"received_requests","dot",2,0);(Lower,"map","dot",1,0);(Lower,"requests","plain",2,0);(Lower,"len","dot",2,0);
        (Snake,"credential_update","binding",3,0);(Snake,"try_recv","dot",1,0);(Lower,"status","dot",2,0);
        (Camel,"String","head",1,0);(Snake,"from_utf8_lossy","segment",1,0);(Lower,"stderr","dot",1,0);
        (Lower,"context","dot",2,0);(Lower,"success","dot",1,0);(Lower,"verify","dot",3,0);(Snake,"assert_eq","macro",1,0);
        (Lower,"usize","plain",1,0) ];

    (* cli/tests/exec_server.rs *)
    hi "cli/tests/exec_server.rs" "accept_parent_lifetime_websocket" 1041 true
      [ (Lower,"socket","plain",2,0);(Lower,"tokio","head",2,0);(Lower,"time","segment",2,0);(Lower,"timeout","segment",4,0);
        (Lower,"listener","plain",1,0);(Lower,"accept","dot",1,0);(Lower,"context","dot",2,0);
        (Snake,"accept_async","call",1,0);(Snake,"map_err","dot",1,0);(Camel,"Into","head",1,0);(Lower,"into","segment",1,0) ];

    (* cli/tests/exec_server.rs *)
    hi "cli/tests/exec_server.rs" "registered_parent_lifetime_executor_public_key" 1054 true
      [ (Lower,"requests","binding",2,0);(Lower,"registry","plain",1,0);(Snake,"received_requests","dot",1,0);
        (Lower,"context","dot",2,0);(Lower,"request","binding",4,0);(Lower,"iter","dot",1,0);(Lower,"find","dot",1,0);
        (Lower,"url","dot",1,0);(Lower,"path","dot",1,0);(Snake,"ends_with","dot",1,0);(Lower,"body","binding",3,0);
        (Snake,"serde_json","head",3,0);(Camel,"Value","segment",1,0);(Snake,"from_slice","segment",1,0);
        (Snake,"from_value","segment",1,0);(Lower,"clone","dot",1,0);(Snake,"map_err","dot",1,0);(Camel,"Into","head",1,0);
        (Lower,"into","segment",1,0) ];

    (* cli/tests/exec_server.rs *)
    hi "cli/tests/exec_server.rs" "proxy_parent_lifetime_relay" 1069 true
      [ (Lower,"tokio","head",1,1);(Lower,"select","segment",1,1);(Lower,"message","plain",8,2);
        (Lower,"environment","plain",2,2);(Lower,"next","dot",2,2);(Camel,"Some","binding",2,3);(Lower,"harness","plain",2,3);
        (Lower,"send","dot",2,3);(Camel,"Ok","call",1,0) ];

    (* cli/tests/exec_server.rs *)
    hi "cli/tests/exec_server.rs" "send_json_line" 1241 true
      [ (Lower,"encoded","binding",3,0);(Snake,"serde_json","head",1,0);(Snake,"to_vec","segment",1,0);
        (Lower,"message","plain",1,0);(Lower,"push","dot",1,0);(Lower,"stdin","plain",2,0);(Snake,"write_all","dot",1,0);
        (Lower,"flush","dot",1,0);(Camel,"Ok","call",1,0) ];

    (* cli/tests/exec_server.rs *)
    hi "cli/tests/exec_server.rs" "wait_for_response" 1300 true
      [ (Lower,"line","binding",3,1);(Camel,"String","head",1,1);(Lower,"new","segment",1,1);(Lower,"stdout","plain",1,1);
        (Snake,"read_line","dot",1,1);(Lower,"anyhow","head",2,2);(Lower,"bail","segment",1,2);(Lower,"message","binding",4,1);
        (Snake,"serde_json","head",2,1);(Camel,"Value","segment",1,1);(Snake,"from_str","segment",1,1);
        (Snake,"as_i64","dot",1,1);(Camel,"Some","call",1,1);(Snake,"expected_id","plain",1,1);(Lower,"ensure","segment",1,2);
        (Lower,"get","dot",1,2);(Snake,"is_none","dot",1,2);(Camel,"Ok","call",1,2) ];

    (* cli/tests/exec_server.rs *)
    hi "cli/tests/exec_server.rs" "assert_metric_point" 1320 false
      [ (Lower,"found","binding",2,0);(Lower,"payloads","plain",1,0);(Lower,"iter","dot",3,0);(Snake,"flat_map","dot",4,0);
        (Lower,"payload","plain",2,0);(Snake,"as_array","dot",5,0);(Snake,"into_iter","dot",5,0);(Lower,"flatten","dot",4,0);
        (Lower,"resource","plain",2,0);(Lower,"scope","plain",2,0);(Lower,"filter","dot",1,0);(Lower,"metric","plain",4,0);
        (Snake,"as_str","dot",4,0);(Camel,"Some","call",4,0);(Lower,"name","plain",1,0);(Snake,"find_map","dot",1,1);
        (Lower,"kind","plain",2,1);(Lower,"any","dot",2,0);(Lower,"point","plain",4,0);
        (Snake,"actual_attributes","binding",3,1);(Lower,"map","dot",1,1);(Camel,"Vec","head",1,1);
        (Snake,"as_slice","segment",1,1);(Snake,"unwrap_or_default","dot",1,1);(Snake,"attributes_match","binding",2,1);
        (Lower,"len","dot",2,1);(Lower,"attributes","plain",2,1);(Lower,"all","dot",1,1);(Snake,"expected_key","plain",2,1);
        (Snake,"expected_value","plain",2,1);(Lower,"actual","plain",3,2);(Snake,"actual_value","binding",2,1);
        (Snake,"as_i64","dot",1,1);(Snake,"or_else","dot",1,1);(Lower,"parse","dot",1,1);(Lower,"ok","dot",1,1);
        (Lower,"value","plain",1,1);(Snake,"is_none_or","dot",1,1);(Lower,"expected","plain",2,1);(Lower,"assert","macro",1,0) ];

    (* cli/tests/features.rs *)
    hi "cli/tests/features.rs" "codex_command" 22 false
      [ (Lower,"cmd","binding",3,0);(Snake,"assert_cmd","head",1,0);(Camel,"Command","segment",1,0);
        (Lower,"new","segment",1,0);(Snake,"codex_utils_cargo_bin","head",1,0);(Snake,"cargo_bin","segment",1,0);
        (Lower,"env","dot",1,0);(Snake,"codex_home","plain",1,0);(Camel,"Ok","call",1,0) ];

    (* cli/tests/login.rs *)
    hi "cli/tests/login.rs" "codex_command" 33 false
      [ (Lower,"cmd","binding",3,0);(Snake,"assert_cmd","head",1,0);(Camel,"Command","segment",1,0);
        (Lower,"new","segment",1,0);(Snake,"codex_utils_cargo_bin","head",1,0);(Snake,"cargo_bin","segment",1,0);
        (Lower,"env","dot",1,0);(Snake,"codex_home","plain",1,0);(Camel,"Ok","call",1,0) ];

    (* cli/tests/login.rs *)
    hi "cli/tests/login.rs" "workload_identity_command" 39 false
      [ (Lower,"command","binding",3,0);(Snake,"codex_command","call",1,0);(Snake,"codex_home","plain",1,0);
        (Snake,"env_remove","dot",3,0);(Screaming,"CODEX_ACCESS_TOKEN_ENV_VAR","plain",1,0);
        (Screaming,"OPENAI_SPIFFE_AUDIENCE_ENV_VAR","plain",1,0);(Screaming,"OPENAI_SPIFFE_ID_ENV_VAR","plain",1,0);
        (Lower,"env","dot",3,0);(Screaming,"OPENAI_IDENTITY_TOKEN_SOURCE_ENV_VAR","plain",1,0);
        (Screaming,"OPENAI_IDENTITY_TOKEN_FILE_ENV_VAR","plain",1,0);(Snake,"token_file","plain",1,0);
        (Screaming,"OPENAI_FEDERATION_RULE_ID_ENV_VAR","plain",1,0);(Camel,"Ok","call",1,0) ];

    (* cli/tests/login.rs *)
    hi "cli/tests/login.rs" "write_file_auth_config" 51 false
      [ (Lower,"std","head",1,0);(Lower,"fs","segment",1,0);(Lower,"write","segment",1,0);(Snake,"codex_home","plain",1,0);
        (Lower,"join","dot",1,0);(Camel,"Ok","call",1,0) ];

    (* cli/tests/login.rs *)
    hi "cli/tests/login.rs" "read_auth_json" 59 false
      [ (Snake,"auth_json","binding",2,0);(Lower,"std","head",1,0);(Lower,"fs","segment",1,0);
        (Snake,"read_to_string","segment",1,0);(Snake,"codex_home","plain",1,0);(Lower,"join","dot",1,0);
        (Camel,"Ok","call",1,0);(Snake,"serde_json","head",1,0);(Snake,"from_str","segment",1,0) ];

    (* cli/tests/marketplace_add.rs *)
    hi "cli/tests/marketplace_add.rs" "codex_command" 11 false
      [ (Lower,"cmd","binding",3,0);(Snake,"assert_cmd","head",1,0);(Camel,"Command","segment",1,0);
        (Lower,"new","segment",1,0);(Snake,"codex_utils_cargo_bin","head",1,0);(Snake,"cargo_bin","segment",1,0);
        (Lower,"env","dot",1,0);(Snake,"codex_home","plain",1,0);(Camel,"Ok","call",1,0) ];

    (* cli/tests/marketplace_add.rs *)
    hi "cli/tests/marketplace_add.rs" "write_marketplace_source" 17 false
      [ (Lower,"std","head",5,0);(Lower,"fs","segment",5,0);(Snake,"create_dir_all","segment",2,0);
        (Lower,"source","plain",5,0);(Lower,"join","dot",5,0);(Lower,"write","segment",3,0);(Lower,"marker","plain",1,0);
        (Camel,"Ok","call",1,0) ];

    (* cli/tests/marketplace_remove.rs *)
    hi "cli/tests/marketplace_remove.rs" "codex_command" 12 false
      [ (Lower,"cmd","binding",3,0);(Snake,"assert_cmd","head",1,0);(Camel,"Command","segment",1,0);
        (Lower,"new","segment",1,0);(Snake,"codex_utils_cargo_bin","head",1,0);(Snake,"cargo_bin","segment",1,0);
        (Lower,"env","dot",1,0);(Snake,"codex_home","plain",1,0);(Camel,"Ok","call",1,0) ];

    (* cli/tests/marketplace_remove.rs *)
    hi "cli/tests/marketplace_remove.rs" "configured_marketplace_update" 18 false
      [ (Camel,"MarketplaceConfigUpdate","plain",1,0);(Snake,"source_type","plain",1,1);(Lower,"source","plain",1,1);
        (Snake,"ref_name","plain",1,1);(Camel,"Some","call",1,1);(Snake,"sparse_paths","plain",1,1) ];

    (* cli/tests/marketplace_remove.rs *)
    hi "cli/tests/marketplace_remove.rs" "write_installed_marketplace" 27 false
      [ (Lower,"root","binding",4,0);(Snake,"marketplace_install_root","call",1,0);(Snake,"codex_home","plain",1,0);
        (Lower,"join","dot",4,0);(Snake,"marketplace_name","plain",1,0);(Lower,"std","head",3,0);(Lower,"fs","segment",3,0);
        (Snake,"create_dir_all","segment",1,0);(Lower,"write","segment",2,0);(Camel,"Ok","call",1,0) ];

    (* cli/tests/marketplace_upgrade.rs *)
    hi "cli/tests/marketplace_upgrade.rs" "codex_command" 10 false
      [ (Lower,"cmd","binding",3,0);(Snake,"assert_cmd","head",1,0);(Camel,"Command","segment",1,0);
        (Lower,"new","segment",1,0);(Snake,"codex_utils_cargo_bin","head",1,0);(Snake,"cargo_bin","segment",1,0);
        (Lower,"env","dot",1,0);(Snake,"codex_home","plain",1,0);(Camel,"Ok","call",1,0) ];

    (* cli/tests/mcp_add_remove.rs *)
    hi "cli/tests/mcp_add_remove.rs" "codex_command" 17 false
      [ (Lower,"cmd","binding",3,0);(Snake,"assert_cmd","head",1,0);(Camel,"Command","segment",1,0);
        (Lower,"new","segment",1,0);(Snake,"codex_utils_cargo_bin","head",1,0);(Snake,"cargo_bin","segment",1,0);
        (Lower,"env","dot",1,0);(Snake,"codex_home","plain",1,0);(Camel,"Ok","call",1,0) ];

    (* cli/tests/mcp_list.rs *)
    hi "cli/tests/mcp_list.rs" "codex_command" 32 false
      [ (Lower,"cmd","binding",3,0);(Snake,"assert_cmd","head",1,0);(Camel,"Command","segment",1,0);
        (Lower,"new","segment",1,0);(Snake,"codex_utils_cargo_bin","head",1,0);(Snake,"cargo_bin","segment",1,0);
        (Lower,"env","dot",1,0);(Snake,"codex_home","plain",1,0);(Camel,"Ok","call",1,0) ];

    (* cli/tests/mcp_list.rs *)
    hi "cli/tests/mcp_list.rs" "configure_http_oauth_server" 38 true
      [ (Lower,"servers","binding",3,0);(Snake,"load_global_mcp_servers","call",1,0);(Snake,"codex_home","plain",2,0);
        (Lower,"insert","dot",1,0);(Snake,"to_string","dot",1,0);(Lower,"toml","head",1,0);(Snake,"from_str","segment",1,0);
        (Lower,"format","macro",1,0);(Camel,"ConfigEditsBuilder","head",1,0);(Lower,"new","segment",1,0);
        (Snake,"replace_mcp_servers","dot",1,0);(Snake,"apply_blocking","dot",1,0);(Camel,"Ok","call",1,0) ];

    (* cli/tests/mcp_login.rs *)
    hi "cli/tests/mcp_login.rs" "new" 41 true
      [ (Snake,"with_scopes","segment",1,0);(Snake,"client_secret","plain",1,0) ];

    (* cli/tests/mcp_login.rs *)
    hi "cli/tests/mcp_login.rs" "with_scopes" 45 true
      [ (Lower,"server","binding",3,0);(Camel,"MockServer","head",1,0);(Lower,"start","segment",1,0);
        (Lower,"home","binding",3,0);(Camel,"TempDir","head",1,0);(Lower,"new","segment",2,0);(Lower,"issuer","binding",2,0);
        (Lower,"format","macro",4,0);(Lower,"uri","dot",1,0);(Snake,"saved_client_secret","binding",1,0);
        (Snake,"client_secret","plain",2,0);(Lower,"map","dot",1,0);(Lower,"secret","plain",1,0);
        (Snake,"unwrap_or_default","dot",1,0);(Snake,"saved_scopes","binding",1,0);(Lower,"scopes","plain",1,0);
        (Snake,"is_empty","dot",1,0);(Camel,"String","head",1,1);(Lower,"std","head",1,0);(Lower,"fs","segment",1,0);
        (Lower,"write","segment",1,0);(Lower,"path","dot",1,0);(Lower,"join","dot",1,0);(Lower,"fixture","binding",3,0);
        (Snake,"mount_oauth","dot",1,0);(Camel,"Ok","call",1,0) ];

    (* cli/tests/mcp_login.rs *)
    hi "cli/tests/mcp_login.rs" "mount_oauth" 75 true
      [ (Camel,"Mock","head",2,0);(Lower,"given","segment",2,0);(Lower,"method","call",2,0);(Lower,"and","dot",3,0);
        (Lower,"path","call",2,0);(Snake,"respond_with","dot",2,0);(Camel,"ResponseTemplate","head",2,0);
        (Lower,"new","segment",2,0);(Snake,"set_body_json","dot",2,0);(Lower,"json","macro",2,0);(Lower,"issuer","dot",1,1);
        (Lower,"format","macro",2,1);(Lower,"server","dot",4,1);(Lower,"uri","dot",2,1);(Snake,"client_secret","plain",2,1);
        (Snake,"is_some","dot",1,1);(Lower,"mount","dot",2,0);(Lower,"request","plain",2,0);(Lower,"wiremock","head",1,0);
        (Camel,"Request","segment",1,0);(Lower,"body","binding",3,1);(Camel,"BTreeMap","type",1,1);(Lower,"url","head",1,1);
        (Snake,"form_urlencoded","segment",1,1);(Lower,"parse","segment",1,1);(Snake,"into_owned","dot",1,1);
        (Lower,"collect","dot",1,1);(Lower,"get","dot",1,1);(Lower,"map","dot",1,1);(Camel,"String","head",1,1);
        (Snake,"as_str","segment",1,1) ];

    (* cli/tests/mcp_login.rs *)
    hi "cli/tests/mcp_login.rs" "mount_resource_metadata" 112 true
      [ (Lower,"challenge","binding",3,0);(Lower,"format","macro",2,0);(Lower,"server","dot",3,0);(Lower,"uri","dot",1,0);
        (Camel,"Some","binding",1,0);(Lower,"scope","plain",1,0);(Snake,"challenge_scope","plain",1,0);
        (Snake,"push_str","dot",1,1);(Camel,"Mock","head",2,0);(Lower,"given","segment",2,0);(Lower,"method","call",2,0);
        (Lower,"and","dot",2,0);(Lower,"path","call",2,0);(Snake,"respond_with","dot",2,0);
        (Camel,"ResponseTemplate","head",2,0);(Lower,"new","segment",2,0);(Snake,"insert_header","dot",1,0);
        (Lower,"mount","dot",2,0);(Snake,"set_body_json","dot",1,0);(Lower,"json","macro",1,0);(Lower,"issuer","dot",2,1);
        (Lower,"scopes","type",1,1) ];

    (* cli/tests/mcp_login.rs *)
    hi "cli/tests/mcp_login.rs" "start" 136 true
      [ (Lower,"child","binding",4,0);(Camel,"Command","head",1,0);(Lower,"new","segment",4,0);
        (Snake,"codex_utils_cargo_bin","head",1,0);(Snake,"cargo_bin","segment",1,0);(Snake,"kill_on_drop","dot",1,0);
        (Snake,"current_dir","dot",1,0);(Lower,"home","dot",2,0);(Lower,"path","dot",2,0);(Lower,"env","dot",3,0);
        (Lower,"args","dot",1,0);(Lower,"stdin","dot",1,0);(Camel,"Stdio","head",3,0);(Lower,"piped","segment",3,0);
        (Lower,"stdout","dot",5,0);(Lower,"stderr","dot",4,0);(Lower,"spawn","dot",1,0);(Camel,"BufReader","head",1,0);
        (Lower,"take","dot",3,0);(Lower,"context","dot",2,0);(Lower,"transcript","binding",3,0);(Camel,"String","head",2,0);
        (Snake,"authorization_url","binding",4,0);(Snake,"read_authorization_url","call",1,0);(Camel,"Ok","call",2,1);
        (Camel,"Err","call",2,1);(Lower,"error","plain",2,1);(Camel,"Some","binding",1,2);(Snake,"stderr_pipe","plain",2,2);
        (Lower,"timeout","call",1,3);(Camel,"Duration","head",1,3);(Snake,"from_secs","segment",1,3);
        (Snake,"read_to_string","dot",1,3);(Lower,"format","macro",1,2);(Camel,"Login","plain",1,0) ];

    (* cli/tests/mcp_login.rs *)
    hi "cli/tests/mcp_login.rs" "read_authorization_url" 173 true
      [ (Lower,"timeout","call",1,0);(Screaming,"TEST_TIMEOUT","plain",1,0);(Lower,"line","binding",5,2);
        (Camel,"String","head",1,2);(Lower,"new","segment",1,2);(Lower,"stdout","plain",1,2);(Snake,"read_line","dot",1,2);
        (Lower,"bail","macro",1,3);(Lower,"transcript","plain",1,2);(Snake,"push_str","dot",1,2);
        (Snake,"starts_with","dot",1,2);(Camel,"Ok","call",1,3);(Camel,"Url","head",1,3);(Lower,"parse","segment",1,3);
        (Lower,"trim","dot",1,3);(Lower,"context","dot",1,0) ];

    (* cli/tests/mcp_login.rs *)
    hi "cli/tests/mcp_login.rs" "callback" 201 false
      [ (Lower,"params","binding",3,0);(Camel,"BTreeMap","type",1,0);(Snake,"authorization_url","dot",1,0);
        (Snake,"query_pairs","dot",1,0);(Snake,"into_owned","dot",1,0);(Lower,"collect","dot",1,0);
        (Lower,"callback","binding",3,0);(Camel,"Url","head",1,0);(Lower,"parse","segment",1,0);
        (Snake,"query_pairs_mut","dot",1,0);(Snake,"append_pair","dot",3,0);(Lower,"issuer","plain",1,0);
        (Camel,"Ok","call",1,0) ];

    (* cli/tests/mcp_login.rs *)
    hi "cli/tests/mcp_login.rs" "finish" 212 true
      [ (Lower,"output","binding",3,0);(Lower,"timeout","call",1,0);(Screaming,"TEST_TIMEOUT","plain",1,0);
        (Lower,"tokio","head",1,1);(Snake,"try_join","segment",1,1);(Lower,"child","dot",1,1);
        (Snake,"wait_with_output","dot",1,1);(Lower,"stdout","dot",2,1);(Snake,"read_to_string","dot",1,1);
        (Lower,"transcript","dot",2,1);(Lower,"context","dot",1,0);(Snake,"into_bytes","dot",1,0);(Camel,"Ok","call",1,0) ];

    (* cli/tests/mcp_login.rs *)
    hi "cli/tests/mcp_login.rs" "assert_no_browser_exchanges_pasted_callback_and_saves_credentials" 332 true
      [ (Lower,"login","binding",6,0);(Lower,"fixture","plain",7,0);(Lower,"start","dot",1,0);
        (Snake,"authorization_url","binding",4,0);(Snake,"to_string","dot",11,0);(Lower,"params","binding",5,0);
        (Camel,"BTreeMap","type",4,0);(Snake,"query_pairs","dot",1,0);(Snake,"into_owned","dot",2,0);
        (Lower,"collect","dot",4,0);(Snake,"assert_eq","macro",5,0);(Lower,"get","dot",1,0);(Lower,"map","dot",1,0);
        (Camel,"String","head",5,0);(Snake,"as_str","segment",1,0);(Camel,"Some","call",3,0);(Lower,"callback","binding",2,0);
        (Lower,"issuer","dot",4,0);(Lower,"child","dot",1,0);(Lower,"stdin","dot",1,0);(Snake,"as_mut","dot",1,0);
        (Lower,"context","dot",3,0);(Snake,"write_all","dot",1,0);(Lower,"format","macro",1,0);(Snake,"as_bytes","dot",1,0);
        (Lower,"output","binding",5,0);(Lower,"finish","dot",1,0);(Lower,"assert","macro",6,0);(Lower,"status","dot",1,0);
        (Lower,"success","dot",1,0);(Snake,"from_utf8_lossy","segment",1,0);(Lower,"stderr","dot",5,0);
        (Lower,"stdout","binding",4,0);(Snake,"from_utf8","segment",2,0);(Snake,"client_secret","plain",7,0);
        (Lower,"contains","dot",4,1);(Lower,"insta","head",2,0);(Snake,"allow_duplicates","segment",1,0);
        (Snake,"assert_snapshot","segment",1,1);(Lower,"replace","dot",1,1);(Single,"r","plain",3,1);
        (Lower,"requests","binding",2,0);(Lower,"server","dot",1,0);(Snake,"received_requests","dot",1,0);
        (Lower,"tokens","binding",3,0);(Camel,"Vec","type",2,0);(Lower,"iter","dot",1,0);(Lower,"filter","dot",1,0);
        (Lower,"url","dot",2,0);(Lower,"path","dot",2,0);(Lower,"len","dot",2,0);(Lower,"exchange","binding",3,0);
        (Snake,"form_urlencoded","segment",1,0);(Lower,"parse","segment",1,0);(Lower,"body","dot",1,0);
        (Lower,"verifier","binding",2,0);(Lower,"remove","dot",1,0);(Snake,"is_empty","dot",1,0);
        (Snake,"expected_exchange","binding",3,0);(Lower,"from","segment",1,0);(Lower,"clone","dot",2,0);
        (Lower,"insert","dot",1,1);(Lower,"credentials","binding",2,0);(Camel,"Value","type",1,0);
        (Snake,"serde_json","head",1,0);(Snake,"from_slice","segment",1,0);(Lower,"std","head",1,0);(Lower,"fs","segment",1,0);
        (Lower,"read","segment",1,0);(Lower,"home","dot",1,0);(Lower,"join","dot",1,0);(Snake,"into_values","dot",1,0);
        (Lower,"vec","macro",1,0);(Lower,"json","macro",1,0);(Lower,"null","type",1,1);(Camel,"Ok","call",1,0) ];

    (* cli/tests/plugin_cli.rs *)
    hi "cli/tests/plugin_cli.rs" "marketplace_list_row" 38 false
      [ (Lower,"format","macro",1,0);(Lower,"root","plain",1,0);(Lower,"display","dot",1,0);(Lower,"width","plain",1,0);
        (Screaming,"MARKETPLACE_HEADER","plain",1,0);(Lower,"len","dot",1,0) ];

    (* cli/tests/plugin_cli.rs *)
    hi "cli/tests/plugin_cli.rs" "codex_command" 46 false
      [ (Lower,"cmd","binding",4,0);(Snake,"assert_cmd","head",1,0);(Camel,"Command","segment",1,0);
        (Lower,"new","segment",1,0);(Snake,"codex_utils_cargo_bin","head",1,0);(Snake,"cargo_bin","segment",1,0);
        (Lower,"env","dot",2,0);(Snake,"codex_home","plain",2,0);(Camel,"Ok","call",1,0) ];

    (* cli/tests/plugin_cli.rs *)
    hi "cli/tests/plugin_cli.rs" "codex_command_in" 53 false
      [ (Lower,"cmd","binding",3,0);(Snake,"codex_command","call",1,0);(Snake,"codex_home","plain",1,0);
        (Snake,"current_dir","dot",2,0);(Camel,"Ok","call",1,0) ];

    (* cli/tests/plugin_cli.rs *)
    hi "cli/tests/plugin_cli.rs" "configured_local_marketplace" 59 false
      [ (Camel,"MarketplaceConfigUpdate","plain",1,0);(Snake,"source_type","plain",1,1);(Lower,"source","type",1,1);
        (Snake,"ref_name","plain",1,1);(Camel,"None","type",1,1);(Snake,"sparse_paths","plain",1,1) ];

    (* cli/tests/plugin_cli.rs *)
    hi "cli/tests/plugin_cli.rs" "write_plugins_enabled_config" 68 false
      [ (Lower,"std","head",1,0);(Lower,"fs","segment",1,0);(Lower,"write","segment",1,0);(Snake,"codex_home","plain",1,0);
        (Lower,"join","dot",1,0);(Screaming,"CONFIG_TOML_FILE","plain",1,0);(Camel,"Ok","call",1,0) ];

    (* cli/tests/plugin_cli.rs *)
    hi "cli/tests/plugin_cli.rs" "write_marketplace_source_with_manifest" 78 false
      [ (Lower,"std","head",4,0);(Lower,"fs","segment",4,0);(Snake,"create_dir_all","segment",2,0);
        (Lower,"source","plain",4,0);(Lower,"join","dot",12,0);(Lower,"write","segment",2,0);
        (Snake,"marketplace_manifest","type",1,0);(Camel,"Ok","call",1,0) ];

    (* cli/tests/plugin_cli.rs *)
    hi "cli/tests/plugin_cli.rs" "write_marketplace_source" 99 false
      [ (Snake,"write_marketplace_source_with_manifest","call",1,0);(Lower,"source","plain",1,0) ];

    (* cli/tests/plugin_cli.rs *)
    hi "cli/tests/plugin_cli.rs" "write_marketplace_source_with_explicit_empty_products" 117 false
      [ (Snake,"write_marketplace_source_with_manifest","call",1,0);(Lower,"source","plain",1,0) ];

    (* cli/tests/plugin_cli.rs *)
    hi "cli/tests/plugin_cli.rs" "setup_local_marketplace" 138 false
      [ (Snake,"codex_home","binding",4,0);(Camel,"TempDir","head",2,0);(Lower,"new","segment",2,0);
        (Lower,"source","binding",4,0);(Snake,"write_plugins_enabled_config","call",1,0);(Lower,"path","dot",4,0);
        (Snake,"write_marketplace_source","call",1,0);(Snake,"source_path","binding",2,0);(Snake,"to_string_lossy","dot",1,0);
        (Snake,"into_owned","dot",1,0);(Snake,"record_user_marketplace","call",1,0);
        (Snake,"configured_local_marketplace","call",1,0);(Camel,"Ok","call",1,0) ];

    (* cli/tests/plugin_cli.rs *)
    hi "cli/tests/plugin_cli.rs" "setup_unconfigured_local_marketplace" 152 false
      [ (Snake,"codex_home","binding",3,0);(Camel,"TempDir","head",2,0);(Lower,"new","segment",2,0);
        (Lower,"source","binding",3,0);(Snake,"write_plugins_enabled_config","call",1,0);(Lower,"path","dot",2,0);
        (Snake,"write_marketplace_source","call",1,0);(Camel,"Ok","call",1,0) ];

    (* cli/tests/plugin_cli.rs *)
    hi "cli/tests/plugin_cli.rs" "setup_local_marketplace_with_explicit_empty_products" 160 false
      [ (Snake,"codex_home","binding",4,0);(Camel,"TempDir","head",2,0);(Lower,"new","segment",2,0);
        (Lower,"source","binding",4,0);(Snake,"write_plugins_enabled_config","call",1,0);(Lower,"path","dot",4,0);
        (Snake,"write_marketplace_source_with_explicit_empty_products","call",1,0);(Snake,"source_path","binding",2,0);
        (Snake,"to_string_lossy","dot",1,0);(Snake,"into_owned","dot",1,0);(Snake,"record_user_marketplace","call",1,0);
        (Snake,"configured_local_marketplace","call",1,0);(Camel,"Ok","call",1,0) ];

    (* cli/tests/plugin_cli.rs *)
    hi "cli/tests/plugin_cli.rs" "setup_configured_marketplace_without_manifest" 174 false
      [ (Snake,"codex_home","binding",4,0);(Camel,"TempDir","head",2,0);(Lower,"new","segment",2,0);
        (Lower,"source","binding",3,0);(Snake,"write_plugins_enabled_config","call",1,0);(Lower,"path","dot",3,0);
        (Snake,"source_path","binding",2,0);(Snake,"to_string_lossy","dot",1,0);(Snake,"into_owned","dot",1,0);
        (Snake,"record_user_marketplace","call",1,0);(Snake,"configured_local_marketplace","call",1,0);(Camel,"Ok","call",1,0) ];

    (* cli/tests/plugin_cli.rs *)
    hi "cli/tests/plugin_cli.rs" "setup_configured_marketplace_with_malformed_manifest" 187 false
      [ (Snake,"codex_home","binding",4,0);(Camel,"TempDir","head",2,0);(Lower,"new","segment",2,0);
        (Lower,"source","binding",5,0);(Snake,"write_plugins_enabled_config","call",1,0);(Lower,"path","dot",5,0);
        (Lower,"std","head",2,0);(Lower,"fs","segment",2,0);(Snake,"create_dir_all","segment",1,0);(Lower,"join","dot",5,0);
        (Lower,"write","segment",1,0);(Snake,"source_path","binding",2,0);(Snake,"to_string_lossy","dot",1,0);
        (Snake,"into_owned","dot",1,0);(Snake,"record_user_marketplace","call",1,0);
        (Snake,"configured_local_marketplace","call",1,0);(Camel,"Ok","call",1,0) ];

    (* cli/tests/plugin_cli.rs *)
    hi "cli/tests/plugin_cli.rs" "setup_local_marketplace_with_implicit_system_roots" 209 false
      [ (Snake,"codex_home","plain",5,0);(Lower,"source","plain",2,0);(Snake,"setup_local_marketplace","call",1,0);
        (Snake,"bundled_root","binding",3,0);(Lower,"path","dot",4,0);(Lower,"join","dot",8,0);(Lower,"std","head",2,0);
        (Lower,"fs","segment",2,0);(Snake,"create_dir_all","segment",2,0);(Snake,"bundled_source","binding",2,0);
        (Lower,"display","dot",2,0);(Snake,"to_string","dot",2,0);(Snake,"record_user_marketplace","call",2,0);
        (Snake,"configured_local_marketplace","call",2,0);(Snake,"cache_home","binding",3,0);(Camel,"TempDir","head",1,0);
        (Lower,"new","segment",1,0);(Snake,"runtime_root","binding",3,0);(Snake,"runtime_source","binding",2,0);
        (Camel,"Ok","call",1,0) ];

    (* cli/tests/plugin_cli.rs *)
    hi "cli/tests/plugin_cli.rs" "setup_custom_marketplace_under_implicit_system_root" 244 false
      [ (Snake,"codex_home","binding",5,0);(Camel,"TempDir","head",1,0);(Lower,"new","segment",1,0);
        (Snake,"write_plugins_enabled_config","call",1,0);(Lower,"path","dot",3,0);(Snake,"custom_root","binding",4,0);
        (Lower,"join","dot",3,0);(Lower,"std","head",1,0);(Lower,"fs","segment",1,0);(Snake,"create_dir_all","segment",1,0);
        (Snake,"custom_source","binding",2,0);(Lower,"display","dot",1,0);(Snake,"to_string","dot",1,0);
        (Snake,"record_user_marketplace","call",1,0);(Snake,"configured_local_marketplace","call",1,0);(Camel,"Ok","call",1,0) ];

    (* cli/tests/plugin_cli.rs *)
    hi "cli/tests/plugin_cli.rs" "remove_installed_plugin_config" 264 false
      [ (Snake,"config_path","binding",3,0);(Snake,"codex_home","plain",1,0);(Lower,"join","dot",2,0);
        (Screaming,"CONFIG_TOML_FILE","plain",1,0);(Snake,"plugin_header","binding",2,0);(Lower,"format","macro",2,0);
        (Lower,"config","binding",2,0);(Lower,"std","head",2,0);(Lower,"fs","segment",2,0);
        (Snake,"read_to_string","segment",1,0);(Lower,"rewritten","binding",3,0);(Camel,"Vec","head",1,0);
        (Lower,"new","segment",1,0);(Lower,"skipping","binding",5,0);(Lower,"line","binding",4,0);(Lower,"lines","dot",1,0);
        (Snake,"starts_with","dot",1,1);(Lower,"push","dot",1,2);(Lower,"write","segment",1,0);(Camel,"Ok","call",1,0) ];

    (* cli/tests/plugin_cli.rs *)
    hi "cli/tests/plugin_cli.rs" "setup_configured_local_marketplace_with_missing_source" 288 false
      [ (Snake,"codex_home","binding",3,0);(Camel,"TempDir","head",1,0);(Lower,"new","segment",1,0);(Lower,"std","head",1,0);
        (Lower,"fs","segment",1,0);(Lower,"write","segment",1,0);(Lower,"path","dot",1,0);(Lower,"join","dot",1,0);
        (Screaming,"CONFIG_TOML_FILE","plain",1,0);(Camel,"Ok","call",1,0) ];

    (* cli/tests/plugin_cli.rs *)
    hi "cli/tests/plugin_cli.rs" "setup_configured_local_marketplace_with_invalid_name" 302 false
      [ (Snake,"codex_home","binding",3,0);(Camel,"TempDir","head",1,0);(Lower,"new","segment",1,0);(Lower,"std","head",1,0);
        (Lower,"fs","segment",1,0);(Lower,"write","segment",1,0);(Lower,"path","dot",1,0);(Lower,"join","dot",1,0);
        (Screaming,"CONFIG_TOML_FILE","plain",1,0);(Camel,"Ok","call",1,0) ];

    (* cli/tests/plugin_cli.rs *)
    hi "cli/tests/plugin_cli.rs" "assert_configured_marketplace_snapshot_failure" 317 false
      [ (Lower,"assert","plain",1,0);(Lower,"failure","dot",1,0);(Lower,"stderr","dot",4,0);(Lower,"contains","call",4,0);
        (Lower,"source","plain",1,0);(Lower,"display","dot",1,0);(Snake,"to_string","dot",1,0);(Lower,"detail","plain",1,0) ];

    (* cli/tests/plugin_cli.rs *)
    hi "cli/tests/plugin_cli.rs" "assert_marketplace_failure" 332 false
      [ (Lower,"assert","plain",1,0);(Lower,"failure","dot",1,0);(Lower,"stderr","dot",4,0);(Lower,"contains","call",4,0);
        (Lower,"format","macro",1,0);(Lower,"source","plain",1,0);(Lower,"display","dot",1,0);(Snake,"to_string","dot",1,0);
        (Lower,"detail","plain",1,0) ];

    (* cli/tests/plugin_cli.rs *)
    hi "cli/tests/plugin_cli.rs" "assert_plugin_list_succeeds_when_stdout_closes_early" 654 true
      [ (Snake,"codex_home","plain",5,0);(Lower,"source","plain",2,0);(Snake,"setup_local_marketplace","call",1,0);
        (Lower,"plugins","binding",2,0);(Lower,"map","dot",1,0);(Lower,"index","plain",1,0);(Lower,"json","macro",2,1);
        (Lower,"format","macro",1,2);(Lower,"collect","dot",1,0);(Camel,"Vec","plain",1,0);
        (Snake,"write_marketplace_source_with_manifest","call",1,0);(Lower,"path","dot",5,0);(Snake,"to_string","dot",1,0);
        (Lower,"complete","binding",2,0);(Snake,"codex_command","call",1,0);(Lower,"args","dot",6,0);
        (Lower,"assert","dot",4,0);(Lower,"success","dot",2,0);(Snake,"get_output","dot",1,0);(Lower,"stdout","dot",6,0);
        (Lower,"len","dot",1,0);(Lower,"child","binding",3,0);(Camel,"Command","head",1,0);(Lower,"new","segment",1,0);
        (Snake,"codex_utils_cargo_bin","head",1,0);(Snake,"cargo_bin","segment",1,0);(Lower,"env","dot",2,0);
        (Snake,"current_dir","dot",1,0);(Camel,"Stdio","head",2,0);(Lower,"piped","segment",2,0);(Lower,"stderr","dot",3,0);
        (Lower,"spawn","dot",1,0);(Lower,"take","dot",1,0);(Lower,"context","dot",1,0);(Lower,"prefix","binding",2,0);
        (Snake,"read_exact","dot",1,0);(Lower,"drop","call",1,0);(Lower,"output","binding",5,0);
        (Snake,"wait_with_output","dot",1,0);(Lower,"status","dot",2,0);(Camel,"String","head",2,0);
        (Snake,"from_utf8_lossy","segment",1,0);(Snake,"from_utf8","segment",1,0);(Lower,"contains","dot",1,0);
        (Camel,"Ok","call",1,0) ];

    (* cli/tests/plugin_cli.rs *)
    hi "cli/tests/plugin_cli.rs" "sample_remote_plugin_bundle" 1194 false
      [ (Lower,"archive","binding",3,0);(Lower,"tar","head",2,0);(Camel,"Builder","segment",1,0);(Lower,"new","segment",3,0);
        (Camel,"GzEncoder","head",1,0);(Camel,"Vec","head",1,0);(Camel,"Compression","head",1,0);
        (Lower,"default","segment",1,0);(Lower,"path","plain",2,0);(Lower,"contents","plain",3,0);
        (Lower,"header","binding",5,1);(Camel,"Header","segment",1,1);(Snake,"new_gnu","segment",1,1);
        (Snake,"set_size","dot",1,1);(Lower,"len","dot",1,1);(Lower,"u64","plain",1,1);(Snake,"set_mode","dot",1,1);
        (Snake,"set_cksum","dot",1,1);(Snake,"append_data","dot",1,1);(Snake,"as_bytes","dot",1,1);(Camel,"Ok","call",1,0);
        (Snake,"into_inner","dot",1,0);(Lower,"finish","dot",1,0) ];

    (* cli/tests/plugin_cli.rs *)
    hi "cli/tests/plugin_cli.rs" "new" 1222 true
      [ (Lower,"home","binding",4,0);(Camel,"TempDir","head",1,0);(Lower,"new","segment",3,0);(Lower,"server","binding",5,0);
        (Camel,"MockServer","head",1,0);(Lower,"start","segment",1,0);(Lower,"std","head",1,0);(Lower,"fs","segment",1,0);
        (Lower,"write","segment",1,0);(Lower,"path","dot",3,0);(Lower,"join","dot",1,0);(Lower,"format","macro",2,0);
        (Lower,"uri","dot",2,0);(Snake,"write_chatgpt_auth","call",1,0);(Camel,"ChatGptAuthFixture","head",1,0);
        (Snake,"account_id","dot",1,0);(Snake,"chatgpt_account_id","dot",1,0);(Camel,"AuthCredentialsStoreMode","head",1,0);
        (Camel,"File","segment",1,0);(Lower,"plugin","binding",3,0);(Lower,"json","macro",2,0);
        (Screaming,"REMOTE_ID","type",1,1);(Camel,"Mock","head",1,0);(Lower,"given","segment",1,0);(Lower,"method","call",1,0);
        (Lower,"and","dot",4,0);(Snake,"query_param","call",1,0);(Lower,"header","call",2,0);(Snake,"respond_with","dot",1,0);
        (Camel,"ResponseTemplate","head",1,0);(Snake,"set_body_json","dot",1,0);(Lower,"clone","dot",1,1);
        (Lower,"null","type",1,2);(Lower,"mount","dot",1,0);(Camel,"Ok","call",1,0) ];

    (* cli/tests/plugin_cli.rs *)
    hi "cli/tests/plugin_cli.rs" "write_local_curated_marketplace" 1262 false
      [ (Lower,"source","binding",4,0);(Snake,"canonicalize_existing_preserving_symlinks","call",1,0);(Lower,"home","dot",2,0);
        (Lower,"path","dot",2,0);(Lower,"join","dot",9,0);(Lower,"manifest","binding",4,0);(Lower,"json","macro",3,0);
        (Snake,"write_marketplace_source_with_manifest","call",1,0);(Snake,"to_string","dot",2,0);(Lower,"std","head",2,0);
        (Lower,"fs","segment",2,0);(Lower,"write","segment",2,0);(Camel,"Ok","call",1,0) ];

    (* cli/tests/plugin_cli.rs *)
    hi "cli/tests/plugin_cli.rs" "run" 1295 true
      [ (Camel,"Ok","call",1,0);(Camel,"Command","head",1,0);(Lower,"new","segment",1,0);
        (Snake,"codex_utils_cargo_bin","head",1,0);(Snake,"cargo_bin","segment",1,0);(Snake,"current_dir","dot",1,0);
        (Lower,"home","dot",3,0);(Lower,"path","dot",3,0);(Lower,"env","dot",3,0);(Snake,"env_remove","dot",3,0);
        (Lower,"args","dot",2,0);(Lower,"output","dot",1,0) ];

    (* cli/tests/plugin_cli.rs *)
    hi "cli/tests/plugin_cli.rs" "success" 1309 true
      [ (Lower,"output","binding",4,0);(Lower,"run","dot",1,0);(Lower,"args","plain",1,0);(Lower,"ensure","macro",1,0);
        (Lower,"status","dot",1,0);(Lower,"success","dot",1,0);(Camel,"String","head",2,0);
        (Snake,"from_utf8_lossy","segment",1,0);(Lower,"stderr","dot",1,0);(Camel,"Ok","call",1,0);
        (Snake,"from_utf8","segment",1,0);(Lower,"stdout","dot",1,0) ];

    (* cli/tests/plugin_cli.rs *)
    hi "cli/tests/plugin_cli.rs" "expected_remote_installation" 1320 false
      [ (Lower,"json","macro",1,0);(Screaming,"PLUGIN_KEY","type",1,2);(Upper,"MARKETPLACE","type",1,2);
        (Lower,"enabled","type",1,2);(Screaming,"REMOTE_ID","type",1,3) ];

    (* cli/tests/queue.rs *)
    hi "cli/tests/queue.rs" "socket_test_home" 31 false
      [ (Lower,"home","binding",3,0);(Lower,"tempfile","head",1,0);(Snake,"tempdir_in","segment",1,0);
        (Camel,"TempDir","head",1,0);(Lower,"new","segment",1,0);(Camel,"Ok","call",1,0) ];

    (* cli/tests/queue.rs *)
    hi "cli/tests/queue.rs" "respond_to_queue_request" 40 true
      [ (Lower,"websocket","binding",8,0);(Snake,"accept_async","call",1,0);(Lower,"stream","plain",1,0);
        (Lower,"initialize","binding",6,0);(Lower,"next","dot",4,0);(Lower,"context","dot",4,0);(Camel,"Value","type",4,0);
        (Snake,"serde_json","head",4,0);(Snake,"from_str","segment",4,0);(Snake,"to_text","dot",4,0);
        (Snake,"assert_eq","macro",7,0);(Snake,"initialized_response","binding",2,0);(Lower,"json","macro",6,0);
        (Snake,"codex_home","type",1,2);(Lower,"send","dot",3,0);(Camel,"Message","head",3,0);(Camel,"Text","segment",3,0);
        (Snake,"to_string","dot",3,0);(Lower,"into","dot",3,0);(Lower,"initialized","binding",4,0);
        (Lower,"request","binding",11,0);(Screaming,"THREAD_ID","plain",2,0);(Lower,"result","binding",2,0);
        (Lower,"response","plain",2,0);(Camel,"QueueResponse","head",5,1);(Camel,"Success","segment",1,1);
        (Camel,"ResumeRejected","segment",2,1);(Camel,"MethodNotFound","segment",1,1);
        (Camel,"UnknownMethodVariant","segment",1,1);(Lower,"matches","macro",1,0);(Lower,"method","plain",2,1);
        (Lower,"reply","binding",3,1);(Single,"r","type",1,4);(Lower,"rpc","binding",6,2);(Lower,"clone","dot",1,2);
        (Camel,"Ok","call",1,0) ];

    (* cli/tests/queue.rs *)
    hi "cli/tests/queue.rs" "run_remote_queue_command" 225 true
      [ (Snake,"codex_home","binding",4,0);(Camel,"TempDir","head",1,0);(Lower,"new","segment",2,0);(Lower,"std","head",2,0);
        (Lower,"fs","segment",1,0);(Lower,"write","segment",1,0);(Lower,"path","dot",3,0);(Lower,"join","dot",1,0);
        (Lower,"listener","binding",3,0);(Camel,"TcpListener","head",1,0);(Lower,"bind","segment",1,0);
        (Lower,"endpoint","binding",3,0);(Lower,"format","macro",1,0);(Snake,"local_addr","dot",1,0);
        (Snake,"remote_first","binding",2,0);(Lower,"matches","macro",2,0);(Lower,"response","plain",3,0);
        (Camel,"QueueResponse","head",2,0);(Camel,"MethodNotFound","segment",1,0);(Lower,"resume","binding",2,0);
        (Camel,"ResumeRejected","segment",1,0);(Snake,"server_home","binding",2,0);(Snake,"to_path_buf","dot",1,0);
        (Lower,"server","binding",2,0);(Lower,"tokio","head",3,0);(Lower,"spawn","segment",1,0);(Lower,"stream","plain",2,1);
        (Lower,"accept","dot",1,1);(Snake,"respond_to_queue_request","call",1,1);(Snake,"as_path","dot",1,1);
        (Snake,"remote_args","binding",2,0);(Snake,"as_str","dot",2,1);(Lower,"output","binding",4,0);
        (Lower,"process","segment",1,0);(Camel,"Command","segment",1,0);(Snake,"codex_utils_cargo_bin","head",1,0);
        (Snake,"cargo_bin","segment",1,0);(Lower,"env","dot",2,0);(Lower,"args","dot",3,0);(Snake,"then_some","dot",1,0);
        (Screaming,"THREAD_ID","type",1,0);(Lower,"request","binding",2,0);(Lower,"time","segment",2,0);
        (Lower,"timeout","segment",1,0);(Camel,"Duration","segment",1,0);(Snake,"from_secs","segment",1,0);
        (Snake,"with_context","dot",1,0);(Camel,"String","head",1,0);(Snake,"from_utf8_lossy","segment",1,0);
        (Lower,"stderr","dot",1,0);(Snake,"into_owned","dot",1,0);(Camel,"Ok","call",1,0) ];

    (* cli/tests/queue.rs *)
    hi "cli/tests/queue.rs" "wait_for_socket" 273 true
      [ (Lower,"std","head",1,0);(Lower,"time","segment",3,0);(Camel,"Duration","segment",3,0);(Lower,"tokio","head",2,0);
        (Lower,"timeout","segment",2,0);(Snake,"from_secs","segment",1,0);(Snake,"socket_path","plain",1,1);
        (Snake,"try_exists","dot",1,1);(Lower,"sleep","segment",1,2);(Snake,"from_millis","segment",1,2);
        (Camel,"Ok","head",1,1);(Lower,"anyhow","head",1,1);(Camel,"Error","segment",1,1) ];

    (* cli/tests/queue.rs *)
    hi "cli/tests/queue.rs" "assert_queue_rejects_daemon_bypass" 991 true
      [ (Snake,"codex_home","binding",5,0);(Snake,"socket_test_home","call",1,0);(Lower,"sqlite","binding",2,0);
        (Snake,"codex_state","head",1,0);(Camel,"SqliteConfig","segment",1,0);(Snake,"new_for_testing","segment",1,0);
        (Lower,"path","dot",4,0);(Snake,"try_into","dot",1,0);(Snake,"socket_path","binding",3,0);
        (Snake,"codex_app_server","head",1,0);(Snake,"app_server_control_socket_path","segment",1,0);(Lower,"std","head",1,0);
        (Lower,"fs","segment",1,0);(Snake,"create_dir_all","segment",1,0);(Snake,"as_path","dot",2,0);
        (Lower,"parent","dot",1,0);(Lower,"context","dot",1,0);(Lower,"listener","binding",2,0);(Lower,"tokio","head",3,0);
        (Lower,"net","segment",1,0);(Camel,"UnixListener","segment",1,0);(Lower,"bind","segment",1,0);
        (Lower,"server","binding",2,0);(Lower,"spawn","segment",1,0);(Camel,"Ok","binding",2,1);(Lower,"stream","plain",2,1);
        (Lower,"accept","dot",1,1);(Lower,"drop","call",1,2);(Lower,"command","binding",3,0);(Lower,"process","segment",1,0);
        (Camel,"Command","segment",1,0);(Lower,"new","segment",1,0);(Snake,"codex_utils_cargo_bin","head",1,0);
        (Snake,"cargo_bin","segment",1,0);(Lower,"key","binding",2,0);(Snake,"codex_protocol","head",1,0);
        (Snake,"shell_environment","segment",1,0);(Screaming,"NON_INHERITABLE_ENV_VARS","segment",1,0);
        (Snake,"env_remove","dot",2,1);(Lower,"output","binding",4,0);(Lower,"env","dot",2,0);(Lower,"args","dot",3,0);
        (Lower,"overrides","plain",1,0);(Screaming,"THREAD_ID","type",1,0);(Lower,"abort","dot",1,0);
        (Lower,"assert","macro",3,0);(Lower,"status","dot",1,0);(Lower,"success","dot",1,0);(Camel,"String","head",1,0);
        (Snake,"from_utf8","segment",1,0);(Lower,"stderr","dot",1,0);(Lower,"contains","dot",1,0);
        (Snake,"state_db_path","dot",1,0);(Lower,"exists","dot",1,0) ];

    (* cli/tests/rollout_trace.rs *)
    hi "cli/tests/rollout_trace.rs" "reduce_with_recording_binary" 333 true
      [ (Lower,"reduced","binding",3,0);(Lower,"tokio","head",1,0);(Lower,"process","segment",1,0);
        (Camel,"Command","segment",1,0);(Lower,"new","segment",1,0);(Lower,"codex","plain",1,0);(Lower,"env","dot",1,0);
        (Lower,"home","plain",1,0);(Lower,"args","dot",1,0);(Lower,"arg","dot",1,0);(Lower,"bundle","plain",2,0);
        (Lower,"output","dot",1,0);(Lower,"assert","macro",1,0);(Lower,"status","dot",1,0);(Lower,"success","dot",1,0);
        (Camel,"String","head",1,0);(Snake,"from_utf8_lossy","segment",1,0);(Lower,"stderr","dot",1,0);(Camel,"Ok","call",1,0);
        (Snake,"serde_json","head",1,0);(Snake,"from_reader","segment",1,0);(Lower,"std","head",1,0);
        (Lower,"fs","segment",1,0);(Camel,"File","segment",1,0);(Lower,"open","segment",1,0);(Lower,"join","dot",1,0) ];

    (* cli/tests/sandbox_cloud_config.rs *)
    hi "cli/tests/sandbox_cloud_config.rs" "run_cloud_sandbox" 253 true
      [ (Lower,"codex","binding",3,0);(Snake,"cargo_bin","call",1,0);(Camel,"Some","binding",2,0);(Lower,"home","plain",2,0);
        (Lower,"output","plain",3,0);(Snake,"run_cloud_sandbox_command","call",1,0);(Lower,"args","type",1,0);
        (Lower,"bundle","type",1,0);(Lower,"cmd","plain",2,0);(Lower,"arg","dot",2,1);(Camel,"Ok","call",2,1);
        (Camel,"None","plain",1,1);(Lower,"status","dot",1,0);(Lower,"success","dot",1,0);(Lower,"assert","macro",1,1);
        (Camel,"String","head",1,1);(Snake,"from_utf8","segment",1,1);(Lower,"stdout","dot",1,1);
        (Snake,"starts_with","dot",1,1) ];

    (* cli/tests/sandbox_cloud_config.rs *)
    hi "cli/tests/sandbox_cloud_config.rs" "run_cloud_sandbox_command" 271 true
      [ (Lower,"server","binding",5,0);(Camel,"MockServer","head",1,0);(Lower,"start","segment",1,0);
        (Snake,"chatgpt_base_url","binding",4,0);(Lower,"format","macro",3,0);(Lower,"uri","dot",1,0);
        (Snake,"codex_home","binding",8,0);(Camel,"TempDir","head",1,0);(Lower,"new","segment",4,0);(Lower,"std","head",1,0);
        (Lower,"fs","segment",1,0);(Lower,"write","segment",1,0);(Lower,"path","dot",8,0);(Lower,"join","dot",1,0);
        (Snake,"bootstrap_config","binding",3,0);(Snake,"load_config_toml_with_layer_stack","call",1,0);
        (Camel,"Some","call",5,0);(Camel,"AbsolutePathBuf","head",1,0);(Snake,"from_absolute_path","segment",1,0);
        (Lower,"vec","macro",1,0);(Snake,"to_string","dot",4,0);(Lower,"toml","head",2,0);(Camel,"Value","segment",2,0);
        (Camel,"String","segment",4,0);(Lower,"clone","dot",1,0);(Camel,"ConfigLoadOptions","head",1,0);
        (Lower,"default","segment",1,0);(Snake,"config_toml","dot",2,0);(Snake,"cli_auth_credentials_store","dot",1,0);
        (Camel,"AuthCredentialsStoreMode","head",2,0);(Camel,"File","segment",2,0);(Snake,"as_deref","dot",1,0);
        (Snake,"as_str","dot",2,0);(Lower,"eprintln","macro",1,1);(Camel,"Ok","call",2,1);(Camel,"None","plain",1,1);
        (Snake,"write_chatgpt_auth","call",1,0);(Camel,"ChatGptAuthFixture","head",1,0);(Snake,"account_id","dot",1,0);
        (Snake,"chatgpt_account_id","dot",1,0);(Snake,"chatgpt_user_id","dot",1,0);(Snake,"plan_type","dot",1,0);
        (Camel,"Mock","head",1,0);(Lower,"given","segment",1,0);(Lower,"method","call",1,0);(Lower,"and","dot",3,0);
        (Lower,"header","call",2,0);(Snake,"respond_with","dot",1,0);(Camel,"ResponseTemplate","head",1,0);
        (Snake,"set_body_json","dot",1,0);(Lower,"bundle","plain",1,0);(Lower,"expect","dot",1,0);(Lower,"mount","dot",1,0);
        (Snake,"chatgpt_base_url_override","binding",2,0);(Lower,"cli","binding",4,0);(Camel,"Command","head",1,0);
        (Lower,"codex","plain",1,0);(Snake,"current_dir","dot",1,0);(Lower,"env","dot",3,0);(Snake,"env_remove","dot",5,0);
        (Lower,"args","dot",4,0);(Lower,"arg","dot",2,0);(Lower,"child","call",1,0);(Lower,"output","binding",8,0);
        (Snake,"cloud_bundle_request_paths","binding",1,0);(Camel,"Vec","type",1,0);(Snake,"received_requests","dot",1,0);
        (Lower,"context","dot",1,0);(Snake,"into_iter","dot",1,0);(Lower,"map","dot",1,0);(Lower,"request","plain",2,0);
        (Lower,"url","dot",1,0);(Lower,"collect","dot",1,0);(Lower,"stderr","binding",5,0);
        (Snake,"from_utf8_lossy","segment",2,0);(Snake,"nested_sandbox_unavailable","binding",2,0);(Lower,"cfg","macro",2,0);
        (Snake,"target_os","plain",2,0);(Lower,"status","dot",3,0);(Lower,"code","dot",2,0);(Lower,"contains","dot",2,0);
        (Lower,"assert","macro",1,0);(Lower,"success","dot",1,0);(Lower,"stdout","dot",1,0);(Lower,"verify","dot",1,0) ];

    (* cli/tests/sandbox_network_proxy.rs *)
    hi "cli/tests/sandbox_network_proxy.rs" "sandbox_unavailable" 18 false
      [ (Lower,"stderr","plain",4,0);(Lower,"contains","dot",4,0);(Lower,"eprintln","macro",2,1);(Camel,"Ok","call",3,1);
        (Lower,"control","binding",2,1);(Lower,"std","head",1,1);(Lower,"process","segment",1,1);
        (Camel,"Command","segment",1,1);(Lower,"new","segment",1,1);(Lower,"args","dot",1,1);(Lower,"output","dot",1,1);
        (Camel,"String","head",1,1);(Snake,"from_utf8_lossy","segment",1,1) ];

    (* cli/tests/sandbox_tty.rs *)
    hi "cli/tests/sandbox_tty.rs" "run_probe" 93 true
      [ (Camel,"SpawnedProcess","binding",1,0);(Lower,"session","plain",2,1);(Snake,"stdout_rx","binding",2,1);
        (Snake,"exit_rx","type",2,1);(Snake,"spawn_pty_process","call",1,0);(Lower,"program","plain",1,0);
        (Lower,"args","plain",1,0);(Lower,"cwd","type",1,0);(Lower,"env","type",1,0);(Camel,"None","plain",1,0);
        (Camel,"TerminalSize","head",1,0);(Lower,"default","segment",1,0);(Snake,"codex_utils_pty","head",1,0);
        (Camel,"ChildFds","segment",1,0);(Camel,"Inherited","segment",1,0);(Lower,"output","binding",6,0);
        (Camel,"Vec","head",1,0);(Lower,"new","segment",1,0);(Snake,"sent_input","binding",3,0);(Lower,"code","binding",2,0);
        (Lower,"tokio","head",1,0);(Lower,"time","segment",1,0);(Lower,"timeout","segment",1,0);(Camel,"Duration","head",1,0);
        (Snake,"from_secs","segment",1,0);(Camel,"Some","binding",1,1);(Lower,"bytes","plain",2,1);(Lower,"recv","dot",1,1);
        (Snake,"extend_from_slice","dot",1,2);(Camel,"String","head",2,2);(Snake,"from_utf8_lossy","segment",2,2);
        (Lower,"contains","dot",2,2);(Snake,"writer_sender","dot",1,3);(Lower,"send","dot",1,3);(Snake,"to_vec","dot",1,3);
        (Camel,"Ok","head",2,1);(Lower,"anyhow","head",1,1);(Camel,"Error","segment",1,1);(Lower,"context","dot",1,0);
        (Snake,"assert_eq","macro",1,0);(Lower,"assert","macro",1,0) ];

    (* cli/tests/shared_sandbox_launcher.rs *)
    hi "cli/tests/shared_sandbox_launcher.rs" "sandbox_available" 29 false
      [ (Lower,"probe","binding",4,0);(Lower,"std","head",1,0);(Lower,"process","segment",1,0);(Camel,"Command","segment",1,0);
        (Lower,"new","segment",1,0);(Lower,"args","dot",1,0);(Lower,"output","dot",1,0);(Lower,"status","dot",2,0);
        (Lower,"success","dot",2,0);(Camel,"String","head",1,0);(Snake,"from_utf8_lossy","segment",1,0);
        (Lower,"stderr","dot",1,0);(Lower,"contains","dot",1,0);(Lower,"eprintln","macro",1,1);(Camel,"Ok","call",2,1);
        (Lower,"anyhow","head",1,0);(Lower,"ensure","segment",1,0) ];

    (* cli/tests/shared_sandbox_launcher.rs *)
    hi "cli/tests/shared_sandbox_launcher.rs" "sandbox_available" 46 false
      [ (Lower,"home","binding",3,0);(Camel,"TempDir","head",1,0);(Lower,"new","segment",2,0);(Lower,"std","head",2,0);
        (Lower,"fs","segment",1,0);(Lower,"write","segment",1,0);(Lower,"path","dot",2,0);(Lower,"join","dot",1,0);
        (Lower,"probe","binding",4,0);(Lower,"process","segment",1,0);(Camel,"Command","segment",1,0);
        (Snake,"codex_utils_cargo_bin","head",1,0);(Snake,"cargo_bin","segment",1,0);(Lower,"args","dot",1,0);
        (Lower,"env","dot",1,0);(Lower,"output","dot",1,0);(Lower,"stderr","binding",4,0);(Camel,"String","head",1,0);
        (Snake,"from_utf8_lossy","segment",1,0);(Lower,"status","dot",2,0);(Lower,"success","dot",2,0);
        (Lower,"contains","dot",2,0);(Lower,"eprintln","macro",1,1);(Camel,"Ok","call",2,1);(Lower,"anyhow","head",1,0);
        (Lower,"ensure","segment",1,0) ];

    (* cli/tests/shared_sandbox_launcher.rs *)
    hi "cli/tests/shared_sandbox_launcher.rs" "spawn_launcher" 95 false
      [ (Lower,"std","head",1,0);(Lower,"fs","segment",1,0);(Lower,"write","segment",1,0);(Lower,"home","plain",2,0);
        (Lower,"path","dot",2,0);(Lower,"join","dot",1,0);(Camel,"Ok","call",1,0);(Camel,"Command","head",1,0);
        (Lower,"new","segment",1,0);(Snake,"codex_utils_cargo_bin","head",1,0);(Snake,"cargo_bin","segment",1,0);
        (Lower,"arg","dot",1,0);(Lower,"env","dot",1,0);(Lower,"stdin","dot",2,0);(Lower,"stdout","dot",2,0);
        (Lower,"stderr","dot",1,0);(Camel,"Stdio","head",1,0);(Lower,"inherit","segment",1,0);(Snake,"kill_on_drop","dot",1,0);
        (Lower,"spawn","dot",1,0) ];

    (* cli/tests/shared_sandbox_launcher.rs *)
    hi "cli/tests/shared_sandbox_launcher.rs" "start_launcher" 111 true
      [ (Lower,"child","binding",4,0);(Snake,"spawn_launcher","call",1,0);(Lower,"home","plain",1,0);
        (Camel,"Stdio","head",2,0);(Lower,"piped","segment",2,0);(Lower,"input","binding",2,0);(Lower,"stdin","dot",1,0);
        (Lower,"take","dot",2,0);(Lower,"context","dot",2,0);(Lower,"output","binding",3,0);(Camel,"BufReader","head",1,0);
        (Lower,"new","segment",1,0);(Lower,"stdout","dot",1,0);(Lower,"lines","dot",1,0);(Snake,"assert_eq","macro",1,0);
        (Snake,"next_event","call",1,0);(Camel,"Ok","call",1,0) ];

    (* cli/tests/shared_sandbox_launcher.rs *)
    hi "cli/tests/shared_sandbox_launcher.rs" "next_event" 120 true
      [ (Lower,"line","binding",2,0);(Lower,"timeout","call",1,0);(Camel,"Duration","head",1,0);
        (Snake,"from_secs","segment",1,0);(Lower,"output","plain",1,0);(Snake,"next_line","dot",1,0);
        (Lower,"context","dot",1,0);(Lower,"event","binding",3,0);(Camel,"Value","type",1,0);(Snake,"serde_json","head",1,0);
        (Snake,"from_str","segment",1,0);(Snake,"assert_ne","macro",1,0);(Camel,"Ok","call",1,0) ];

    (* cli/tests/shared_sandbox_launcher.rs *)
    hi "cli/tests/shared_sandbox_launcher.rs" "stop_launcher" 160 true
      [ (Lower,"drop","call",1,0);(Lower,"input","plain",1,0);(Lower,"assert","macro",1,0);(Lower,"timeout","call",1,0);
        (Camel,"Duration","head",1,0);(Snake,"from_secs","segment",1,0);(Lower,"child","plain",1,0);(Lower,"wait","dot",1,0);
        (Lower,"success","dot",1,0);(Camel,"Ok","call",1,0) ];

    (* cli/tests/update.rs *)
    hi "cli/tests/update.rs" "codex_command" 6 false
      [ (Lower,"cmd","binding",3,0);(Snake,"assert_cmd","head",1,0);(Camel,"Command","segment",1,0);
        (Lower,"new","segment",1,0);(Snake,"codex_utils_cargo_bin","head",1,0);(Snake,"cargo_bin","segment",1,0);
        (Lower,"env","dot",1,0);(Snake,"codex_home","plain",1,0);(Camel,"Ok","call",1,0) ];

    (* cli/tests/worktree.rs *)
    hi "cli/tests/worktree.rs" "git" 20 false
      [ (Lower,"output","binding",5,0);(Camel,"Command","head",1,0);(Lower,"new","segment",1,0);
        (Snake,"current_dir","dot",1,0);(Lower,"cwd","plain",1,0);(Lower,"args","dot",3,0);(Lower,"anyhow","head",1,0);
        (Lower,"ensure","segment",1,0);(Lower,"status","dot",1,0);(Lower,"success","dot",1,0);(Camel,"String","head",2,0);
        (Snake,"from_utf8_lossy","segment",1,0);(Lower,"stderr","dot",1,0);(Camel,"Ok","call",1,0);
        (Snake,"from_utf8","segment",1,0);(Lower,"stdout","dot",1,0);(Lower,"trim","dot",1,0);(Snake,"to_owned","dot",1,0) ];

    (* cli/tests/worktree.rs *)
    hi "cli/tests/worktree.rs" "feed" 44 false
      [ (Lower,"replies","binding",4,0);(Camel,"Vec","head",1,0);(Lower,"new","segment",1,0);(Lower,"byte","plain",2,0);
        (Lower,"bytes","plain",1,0);(Snake,"extend_from_slice","dot",2,2);(Snake,"starts_with","dot",2,2) ];

    (* cli/tests/worktree.rs *)
    hi "cli/tests/worktree.rs" "rejected_start" 77 true
      [ (Lower,"spawned","binding",5,0);(Snake,"codex_utils_pty","head",3,0);(Snake,"spawn_pty_process","segment",1,0);
        (Lower,"program","plain",1,0);(Snake,"as_os_str","dot",1,0);(Lower,"args","type",1,0);(Lower,"cwd","type",1,0);
        (Lower,"env","type",1,0);(Camel,"None","plain",1,0);(Camel,"TerminalSize","segment",1,0);(Lower,"rows","plain",1,1);
        (Lower,"cols","plain",1,1);(Camel,"ChildFds","segment",1,0);(Camel,"Inherited","segment",1,0);
        (Lower,"stdout","binding",2,0);(Snake,"stdout_rx","dot",1,0);(Lower,"exit","binding",3,0);(Snake,"exit_rx","dot",1,0);
        (Lower,"output","binding",6,0);(Camel,"String","head",4,0);(Lower,"new","segment",1,0);(Lower,"queries","binding",2,0);
        (Camel,"TerminalQueries","head",1,0);(Lower,"default","segment",1,0);(Lower,"result","binding",5,0);
        (Lower,"tokio","head",2,0);(Lower,"time","segment",1,0);(Lower,"timeout","segment",1,0);(Camel,"Duration","head",1,0);
        (Snake,"from_secs","segment",1,0);(Lower,"select","segment",1,2);(Lower,"status","plain",2,3);
        (Lower,"contains","dot",2,3);(Lower,"expected","plain",3,3);(Camel,"Ok","head",5,3);(Lower,"anyhow","head",2,3);
        (Camel,"Error","segment",1,3);(Lower,"bytes","plain",5,3);(Lower,"recv","dot",1,3);(Camel,"Some","binding",1,4);
        (Lower,"ensure","segment",1,5);(Snake,"push_str","dot",1,4);(Snake,"from_utf8_lossy","segment",1,4);
        (Lower,"replies","binding",3,4);(Lower,"feed","dot",1,4);(Snake,"is_empty","dot",1,4);(Lower,"session","dot",2,5);
        (Snake,"writer_sender","dot",1,5);(Lower,"send","dot",1,5);(Lower,"matches","macro",1,0);(Lower,"code","plain",2,0);
        (Lower,"writeln","macro",1,1);(Lower,"std","head",1,1);(Lower,"io","segment",1,1);(Lower,"stderr","segment",1,1);
        (Snake,"is_err","dot",2,1);(Lower,"chars","dot",2,1);(Lower,"take","dot",2,1);(Lower,"collect","dot",2,1);
        (Lower,"terminate","dot",1,1);(Snake,"assert_ne","macro",1,0);(Snake,"with_context","dot",1,0);
        (Lower,"format","macro",1,0) ];

    (* cli/tests/worktree.rs *)
    hi "cli/tests/worktree.rs" "worktree_start_and_fork" 151 true
      [ (Lower,"root","binding",8,0);(Lower,"tempfile","head",2,0);(Camel,"Builder","segment",1,0);
        (Lower,"new","segment",20,0);(Snake,"tempdir_in","dot",1,0);(Camel,"TempDir","head",1,0);
        (Snake,"codex_utils_absolute_path","head",2,0);(Camel,"AbsolutePathBuf","segment",2,0);
        (Snake,"from_absolute_path","segment",2,0);(Lower,"path","dot",21,0);(Lower,"canonicalize","dot",2,0);
        (Snake,"into_path_buf","dot",1,0);(Lower,"home","binding",18,0);(Lower,"join","dot",33,0);
        (Lower,"source","binding",30,0);(Lower,"launcher","binding",13,0);(Lower,"fs","head",30,1);
        (Snake,"create_dir","segment",5,1);(Lower,"write","segment",15,0);(Lower,"server","binding",16,0);
        (Camel,"MockServer","head",1,0);(Lower,"start","segment",1,0);(Lower,"git","call",14,0);(Lower,"format","macro",13,0);
        (Lower,"uri","dot",3,0);(Lower,"backend","plain",10,0);(Snake,"serde_json","head",14,0);
        (Snake,"to_string","segment",15,0);(Snake,"app_test_support","head",3,0);(Snake,"write_chatgpt_auth","segment",1,0);
        (Camel,"ChatGptAuthFixture","segment",1,0);(Snake,"account_id","dot",1,0);(Snake,"chatgpt_account_id","dot",1,0);
        (Snake,"chatgpt_user_id","dot",1,0);(Snake,"plan_type","dot",1,0);(Snake,"codex_config","head",3,0);
        (Lower,"types","segment",1,0);(Camel,"AuthCredentialsStoreMode","segment",1,0);(Camel,"File","segment",1,0);
        (Lower,"program","binding",12,0);(Snake,"codex_utils_cargo_bin","head",2,0);(Snake,"cargo_bin","segment",1,0);
        (Lower,"anyhow","head",11,0);(Lower,"ensure","segment",1,0);(Camel,"Command","head",3,0);(Lower,"env","dot",19,0);
        (Lower,"arg","dot",1,0);(Lower,"output","dot",29,0);(Lower,"status","dot",1,0);(Lower,"success","dot",1,0);
        (Camel,"HashMap","type",4,0);(Camel,"String","type",15,0);(Lower,"std","head",5,0);(Lower,"vars","segment",1,0);
        (Lower,"collect","dot",12,0);(Lower,"insert","dot",14,0);(Lower,"into","dot",54,0);(Lower,"display","dot",9,0);
        (Lower,"key","binding",2,0);(Lower,"remove","dot",1,1);(Camel,"StopDaemon","binding",3,0);(Camel,"Drop","binding",1,0);
        (Underscore,"_daemon","binding",1,0);(Lower,"bin","binding",3,1);(Snake,"create_dir_all","segment",2,1);
        (Lower,"managed","binding",4,1);(Lower,"cfg","macro",2,1);(Lower,"windows","plain",2,1);(Lower,"os","segment",1,1);
        (Lower,"unix","segment",1,1);(Lower,"symlink","segment",1,1);(Snake,"hard_link","segment",1,1);
        (Snake,"or_else","dot",1,1);(Snake,"copy_executable","segment",1,1);(Snake,"daemon_stop","binding",3,1);
        (Lower,"envs","dot",1,1);(Lower,"args","dot",11,1);(Camel,"Some","call",10,1);(Camel,"None","plain",4,1);
        (Snake,"worktree_args","binding",3,0);(Camel,"Vec","type",8,0);(Lower,"vec","macro",2,0);
        (Snake,"requested_search","binding",2,0);(Snake,"codex_core","head",1,0);(Lower,"config","segment",1,0);
        (Camel,"ConfigBuilder","segment",1,0);(Lower,"default","segment",2,0);(Snake,"codex_home","dot",1,0);
        (Lower,"clone","dot",15,0);(Snake,"cli_overrides","dot",1,0);(Lower,"build","dot",1,0);
        (Snake,"web_search_mode","dot",1,0);(Lower,"value","dot",1,0);(Lower,"owner","binding",4,0);
        (Lower,"previous","binding",8,0);(Lower,"prompt","binding",3,0);(Lower,"fork","plain",10,0);
        (Snake,"explicit_cd","type",5,0);(Lower,"analytics","type",5,0);(Snake,"auth_failure","plain",4,0);
        (Snake,"metric_tx","plain",2,1);(Snake,"metric_rx","binding",2,1);(Lower,"tokio","head",14,1);
        (Lower,"sync","segment",2,1);(Lower,"mpsc","segment",2,1);(Snake,"unbounded_channel","segment",2,1);
        (Camel,"Mock","head",5,1);(Lower,"given","segment",5,1);(Lower,"wiremock","head",9,1);(Lower,"matchers","segment",7,1);
        (Snake,"respond_with","dot",5,1);(Lower,"request","plain",10,1);(Camel,"Request","segment",2,1);
        (Lower,"send","dot",11,2);(Lower,"body","dot",16,2);(Camel,"ResponseTemplate","head",5,2);
        (Snake,"set_body_json","dot",4,2);(Lower,"json","segment",4,2);(Lower,"mount","dot",5,1);
        (Lower,"method","segment",2,1);(Lower,"and","dot",2,1);(Lower,"tx","plain",2,1);(Lower,"rx","binding",2,1);
        (Lower,"response","binding",2,1);(Snake,"create_final_assistant_message_sse_response","segment",1,1);
        (Snake,"observed_source","binding",2,1);(Snake,"observed_pool","binding",2,1);
        (Snake,"observed_previous","binding",2,1);(Lower,"observed","binding",8,2);(Lower,"checkouts","binding",2,3);
        (Lower,"checkout","binding",10,3);(Lower,"lines","dot",5,3);(Snake,"filter_map","dot",5,3);(Lower,"line","plain",10,3);
        (Snake,"strip_prefix","dot",5,3);(Lower,"find","dot",5,3);(Camel,"Path","head",8,4);(Snake,"starts_with","dot",1,4);
        (Lower,"contains","dot",22,4);(Lower,"context","dot",36,3);(Snake,"to_owned","dot",4,3);
        (Lower,"metadata","binding",12,3);(Camel,"Value","type",7,3);(Snake,"from_slice","segment",4,3);
        (Lower,"read","segment",2,3);(Camel,"Ok","head",18,3);(Camel,"Error","segment",6,3);(Snake,"insert_header","dot",1,2);
        (Snake,"set_body_string","dot",1,2);(Snake,"live_search","binding",3,1);(Snake,"is_empty","dot",9,1);
        (Lower,"push","dot",4,2);(Lower,"extend","dot",8,2);(Lower,"storage","binding",3,3);(Lower,"tempdir","segment",1,3);
        (Lower,"sqlite","binding",6,3);(Snake,"codex_state","head",3,3);(Camel,"SqliteConfig","segment",3,3);
        (Snake,"new_for_testing","segment",3,3);(Snake,"try_into","dot",2,3);(Snake,"state_db_path","dot",3,3);
        (Snake,"goals_db_path","dot",1,3);(Lower,"isolated","binding",3,3);(Snake,"rejected_start","call",5,3);
        (Lower,"assert","macro",23,3);(Snake,"untrusted_args","binding",3,2);(Lower,"exists","dot",6,2);
        (Snake,"client_env","binding",3,1);(Snake,"client_home","binding",4,1);(Snake,"client_db","binding",3,1);
        (Snake,"as_path","dot",1,1);(Lower,"spawned","binding",5,1);(Snake,"codex_utils_pty","head",4,1);
        (Snake,"spawn_pty_process","segment",1,1);(Snake,"as_os_str","dot",1,1);(Camel,"TerminalSize","segment",2,1);
        (Lower,"rows","plain",2,2);(Lower,"cols","plain",2,2);(Camel,"ChildFds","segment",1,1);
        (Camel,"Inherited","segment",1,1);(Lower,"session","binding",13,1);(Lower,"stdout","binding",7,1);
        (Snake,"stdout_rx","dot",1,1);(Lower,"queries","binding",5,1);(Camel,"TerminalQueries","head",1,1);
        (Lower,"time","segment",9,1);(Lower,"timeout","segment",8,1);(Camel,"Duration","head",11,1);
        (Snake,"from_secs","segment",10,1);(Lower,"select","segment",3,3);(Lower,"recv","dot",8,4);
        (Snake,"is_user_turn","binding",2,5);(Snake,"as_array","dot",17,5);(Snake,"is_some_and","dot",2,5);
        (Lower,"input","plain",4,5);(Lower,"iter","dot",12,6);(Lower,"any","dot",7,6);(Lower,"item","plain",5,6);
        (Lower,"content","plain",2,7);(Lower,"part","plain",4,8);(Lower,"bytes","plain",22,4);(Lower,"text","binding",2,5);
        (Snake,"from_utf8_lossy","segment",6,5);(Snake,"push_str","dot",6,5);(Lower,"bail","segment",2,6);
        (Lower,"replies","binding",12,5);(Lower,"feed","dot",4,5);(Snake,"writer_sender","dot",9,6);
        (Snake,"is_ok_and","dot",1,2);(Lower,"result","plain",4,2);(Snake,"is_err","dot",2,2);(Lower,"exit","binding",4,2);
        (Snake,"exit_rx","dot",2,2);(Snake,"assert_ne","macro",2,2);(Lower,"renamed","binding",4,1);(Snake,"to_vec","dot",5,3);
        (Snake,"thread_id","binding",2,3);(Snake,"codex_protocol","head",1,3);(Camel,"ThreadId","segment",1,3);
        (Snake,"from_string","segment",1,3);(Snake,"as_str","dot",7,3);(Snake,"codex_rollout","head",1,4);
        (Snake,"find_thread_name_by_id","segment",1,4);(Snake,"as_deref","dot",1,4);(Lower,"sleep","segment",1,5);
        (Snake,"from_millis","segment",1,5);(Snake,"and_then","dot",1,2);(Lower,"convert","segment",1,2);
        (Lower,"identity","segment",1,2);(Lower,"matches","macro",3,1);(Snake,"with_context","dot",6,2);
        (Snake,"assert_eq","macro",12,3);(Lower,"reason","binding",7,2);(Lower,"started","binding",2,3);
        (Camel,"Instant","head",1,3);(Lower,"now","segment",1,3);(Lower,"wait","binding",2,3);(Lower,"resize","dot",1,4);
        (Lower,"payload","binding",4,7);(Lower,"found","binding",2,7);(Snake,"into_iter","dot",11,7);
        (Lower,"flatten","dot",11,7);(Snake,"flat_map","dot",8,7);(Lower,"resource","plain",4,7);(Lower,"scope","plain",4,7);
        (Lower,"filter","dot",4,7);(Lower,"metric","plain",14,7);(Lower,"point","plain",5,7);(Lower,"attribute","plain",9,7);
        (Lower,"elapsed","dot",1,4);(Snake,"startup_result","binding",3,1);(Snake,"as_ref","dot",4,1);(Lower,"map","dot",7,1);
        (Lower,"writeln","macro",1,2);(Lower,"io","segment",1,2);(Lower,"stderr","segment",1,2);(Lower,"chars","dot",4,2);
        (Lower,"take","dot",4,2);(Snake,"is_ok","dot",1,1);(Lower,"expected","plain",11,3);(Snake,"as_bytes","dot",1,4);
        (Lower,"terminate","dot",1,2);(Snake,"elevated_handoff","binding",2,1);(Lower,"i32","head",1,1);
        (Lower,"from","segment",2,1);(Lower,"metrics","binding",3,1);(Snake,"received_requests","dot",5,1);
        (Lower,"url","dot",3,1);(Camel,"Result","segment",3,1);(Lower,"exported","binding",4,2);(Lower,"update","binding",2,3);
        (Snake,"update_point","binding",2,3);(Lower,"next","dot",1,2);(Lower,"tags","binding",2,2);
        (Snake,"expected_tags","binding",5,2);(Snake,"codex_app_server_daemon","head",1,2);(Snake,"is_elevated","segment",1,2);
        (Lower,"observations","binding",3,2);(Lower,"len","dot",3,2);(Lower,"observation","binding",3,2);
        (Snake,"observation_tags","binding",3,3);(Lower,"other","plain",1,4);(Snake,"next_owner","binding",5,1);
        (Lower,"replace","dot",4,2);(Lower,"search","binding",2,1);(Lower,"tool","plain",5,1);(Lower,"mode","binding",2,1);
        (Camel,"WebSearchMode","head",5,2);(Camel,"Disabled","segment",2,2);(Camel,"Cached","segment",1,2);
        (Camel,"Bool","segment",3,2);(Camel,"Live","segment",1,2);(Camel,"Indexed","segment",1,2);(Lower,"db","binding",3,2);
        (Snake,"open_read_write_pool","dot",1,2);(Lower,"sqlx","head",1,2);(Lower,"query","segment",1,2);
        (Lower,"bind","dot",2,2);(Snake,"to_string_lossy","dot",1,2);(Lower,"execute","dot",1,2);(Lower,"close","dot",1,2);
        (Snake,"home_config","binding",4,2);(Snake,"launcher_config","binding",3,2);(Snake,"read_to_string","segment",1,2);
        (Lower,"cache","binding",7,2);(Snake,"remove_file","segment",3,3);(Snake,"request_count","binding",2,2);
        (Lower,"loader","segment",2,5);(Snake,"project_trust_key","segment",2,5);(Snake,"with_priority","dot",1,2);
        (Lower,"before","binding",5,2);(Lower,"skip","dot",2,2);(Lower,"reset","dot",2,2);(Lower,"count","binding",2,2);
        (Lower,"requests","binding",2,2);(Lower,"paths","binding",3,2);(Single,"r","plain",2,2);(Lower,"after","binding",4,2);
        (Lower,"retained","binding",6,2);(Screaming,"MAIN_SEPARATOR_STR","segment",1,0) ];

    (* cli/tests/worktree.rs *)
    hi "cli/tests/worktree.rs" "drop" 279 false [];

    (* exec/tests/event_processor_with_json_output.rs *)
    hi "exec/tests/event_processor_with_json_output.rs" "final_answer_events" 1596 false
      [ (Lower,"vec","macro",1,0);(Camel,"ThreadEvent","head",2,0);(Camel,"ItemCompleted","segment",1,0);
        (Camel,"ItemCompletedEvent","plain",1,0);(Lower,"item","plain",1,1);(Camel,"ExecThreadItem","type",1,1);
        (Lower,"id","plain",2,2);(Snake,"to_string","dot",2,2);(Lower,"details","plain",1,2);
        (Camel,"ThreadItemDetails","head",1,2);(Camel,"AgentMessage","segment",1,2);(Camel,"AgentMessageItem","plain",1,2);
        (Lower,"text","plain",1,3);(Lower,"phase","plain",1,3);(Camel,"None","type",1,3);(Camel,"TurnCompleted","segment",1,0);
        (Camel,"TurnCompletedEvent","plain",1,0);(Lower,"usage","plain",1,1);(Camel,"Usage","head",1,1);
        (Lower,"default","segment",1,1) ];

    (* exec/tests/event_processor_with_json_output.rs *)
    hi "exec/tests/event_processor_with_json_output.rs" "check_streamed_final_message" 1831 false
      [ (Lower,"processor","binding",4,0);(Camel,"EventProcessorWithJsonOutput","head",1,0);(Lower,"new","segment",2,0);
        (Camel,"None","plain",15,0);(Snake,"collect_thread_events","dot",2,0);(Camel,"ServerNotification","head",2,0);
        (Camel,"ItemCompleted","segment",1,0);(Camel,"ItemCompletedNotification","head",1,0);(Snake,"to_string","dot",6,0);
        (Camel,"ThreadItemPayload","head",1,0);(Camel,"AgentMessage","segment",1,0);(Snake,"file_environment","plain",1,1);
        (Lower,"moderation","plain",1,1);(Lower,"id","plain",2,1);(Lower,"text","plain",1,1);(Lower,"phase","plain",1,1);
        (Snake,"memory_citation","plain",1,1);(Lower,"delivery","plain",1,1);(Lower,"questions","plain",1,1);
        (Snake,"intelligent_ui","plain",1,1);(Lower,"completed","binding",2,0);(Camel,"TurnCompleted","segment",2,0);
        (Camel,"TurnCompletedNotification","plain",1,0);(Snake,"thread_id","plain",1,1);(Lower,"turn","plain",1,1);
        (Camel,"Turn","type",1,1);(Snake,"client_turn_id","plain",1,2);(Snake,"root_turn_id","plain",1,2);
        (Snake,"items_view","plain",1,2);(Snake,"codex_app_server_protocol","head",1,2);(Camel,"TurnItemsView","segment",1,2);
        (Camel,"Full","segment",1,2);(Lower,"items","type",1,2);(Lower,"status","plain",2,2);(Camel,"TurnStatus","head",1,2);
        (Camel,"Completed","segment",1,2);(Lower,"error","plain",1,2);(Snake,"started_at","plain",1,2);
        (Snake,"completed_at","plain",1,2);(Snake,"duration_ms","plain",1,2);(Snake,"assert_eq","macro",2,0);
        (Camel,"CollectedThreadEvents","plain",1,0);(Lower,"events","plain",1,1);(Lower,"vec","macro",1,1);
        (Camel,"ThreadEvent","head",1,1);(Camel,"TurnCompletedEvent","plain",1,1);(Lower,"usage","plain",1,2);
        (Camel,"Usage","head",1,2);(Lower,"default","segment",1,2);(Camel,"CodexStatus","head",1,1);
        (Camel,"InitiateShutdown","segment",1,1);(Snake,"final_message","dot",1,0);(Camel,"Some","call",1,0) ];

    (* exec/tests/suite/approval_policy.rs *)
    hi "exec/tests/suite/approval_policy.rs" "run_exec_with_config" 7 true
      [ (Lower,"test","binding",3,0);(Snake,"test_codex_exec","call",1,0);(Lower,"std","head",1,0);(Lower,"fs","segment",1,0);
        (Lower,"write","segment",1,0);(Snake,"home_path","dot",1,0);(Lower,"join","dot",1,0);(Snake,"config_toml","plain",1,0);
        (Lower,"server","binding",3,0);(Lower,"responses","head",6,0);(Snake,"start_mock_server","segment",1,0);
        (Lower,"body","binding",2,0);(Lower,"sse","segment",1,0);(Lower,"vec","macro",1,0);
        (Snake,"ev_response_created","segment",1,0);(Snake,"ev_assistant_message","segment",1,0);
        (Snake,"ev_completed","segment",1,0);(Lower,"mock","binding",2,0);(Snake,"mount_sse_once","segment",1,0);
        (Lower,"cmd","binding",2,0);(Snake,"cmd_with_server","dot",1,0);(Lower,"output","binding",4,0);(Lower,"arg","dot",2,0);
        (Lower,"args","dot",1,0);(Snake,"extra_args","plain",1,0);(Lower,"assert","macro",1,0);(Lower,"status","dot",1,0);
        (Lower,"success","dot",1,0);(Camel,"Ok","call",1,0);(Camel,"String","head",1,0);(Snake,"from_utf8","segment",1,0);
        (Lower,"stderr","dot",1,0) ];

    (* exec/tests/suite/approval_policy.rs *)
    hi "exec/tests/suite/approval_policy.rs" "run_exec_with_auto_review_config" 34 true
      [ (Lower,"stderr","plain",2,0);(Snake,"run_exec_with_config","call",1,0);(Snake,"extra_args","type",1,0);
        (Camel,"Ok","call",1,0) ];

    (* exec/tests/suite/completion_backfill_tests.rs *)
    hi "exec/tests/suite/completion_backfill_tests.rs" "body_contains" 17 false
      [ (Lower,"std","head",1,0);(Lower,"str","segment",1,0);(Snake,"from_utf8","segment",1,0);(Lower,"request","plain",1,0);
        (Lower,"body","dot",3,0);(Snake,"is_ok_and","dot",1,0);(Lower,"contains","dot",1,0);(Lower,"text","plain",1,0) ];

    (* exec/tests/suite/daybreak.rs *)
    hi "exec/tests/suite/daybreak.rs" "started_thread" 9 false
      [ (Lower,"assert","macro",1,0);(Lower,"output","plain",3,0);(Lower,"status","dot",1,0);(Lower,"success","dot",1,0);
        (Camel,"String","head",2,0);(Snake,"from_utf8_lossy","segment",1,0);(Lower,"stderr","dot",1,0);
        (Snake,"from_utf8","segment",1,0);(Lower,"stdout","dot",1,0);(Lower,"lines","dot",1,0);(Snake,"filter_map","dot",1,0);
        (Lower,"line","plain",2,0);(Snake,"serde_json","head",2,0);(Snake,"from_str","segment",1,0);
        (Camel,"Value","segment",1,0);(Lower,"ok","dot",1,0);(Lower,"find","dot",1,0);(Lower,"event","plain",4,0);
        (Snake,"and_then","dot",1,0);(Snake,"as_str","dot",1,0);(Lower,"map","dot",1,0);(Lower,"str","head",1,0);
        (Snake,"to_owned","segment",1,0);(Lower,"context","dot",1,0) ];

    (* exec/tests/suite/daybreak.rs *)
    hi "exec/tests/suite/daybreak.rs" "configured_daybreak_exec" 225 true
      [ (Lower,"test","binding",5,0);(Snake,"test_codex_exec","call",1,0);(Lower,"server","binding",5,0);
        (Lower,"responses","head",1,0);(Snake,"start_mock_server","segment",1,0);(Lower,"token","binding",2,0);
        (Lower,"concat","macro",1,0);(Lower,"std","head",3,0);(Lower,"fs","segment",3,0);(Lower,"write","segment",3,0);
        (Snake,"home_path","dot",3,0);(Lower,"join","dot",3,0);(Snake,"serde_json","head",2,0);(Snake,"to_vec","segment",2,0);
        (Lower,"json","macro",4,0);(Lower,"catalog","binding",3,0);(Lower,"format","macro",1,0);(Lower,"uri","dot",1,0);
        (Lower,"display","dot",1,0);(Lower,"wiremock","head",8,0);(Camel,"Mock","segment",2,0);(Lower,"given","segment",2,0);
        (Lower,"matchers","segment",4,0);(Lower,"method","segment",2,0);(Lower,"and","dot",2,0);(Lower,"path","segment",2,0);
        (Snake,"respond_with","dot",2,0);(Camel,"ResponseTemplate","segment",2,0);(Lower,"new","segment",2,0);
        (Snake,"set_body_json","dot",2,0);(Lower,"mount","dot",2,0);(Camel,"Ok","call",1,0) ];

    (* exec/tests/suite/ephemeral.rs *)
    hi "exec/tests/suite/ephemeral.rs" "exec_sse_response" 10 false
      [ (Lower,"responses","head",4,0);(Lower,"sse","segment",1,0);(Lower,"vec","macro",1,0);
        (Snake,"ev_response_created","segment",1,0);(Snake,"ev_assistant_message","segment",1,0);
        (Snake,"ev_completed","segment",1,0) ];

    (* exec/tests/suite/ephemeral.rs *)
    hi "exec/tests/suite/ephemeral.rs" "session_rollout_count" 18 false
      [ (Snake,"sessions_dir","binding",3,0);(Snake,"home_path","plain",1,0);(Lower,"join","dot",1,0);
        (Lower,"exists","dot",1,0);(Camel,"WalkDir","head",1,0);(Lower,"new","segment",1,0);(Snake,"into_iter","dot",1,0);
        (Snake,"filter_map","dot",1,0);(Camel,"Result","head",1,0);(Lower,"ok","segment",1,0);(Lower,"filter","dot",2,0);
        (Lower,"entry","plain",4,0);(Snake,"file_type","dot",1,0);(Snake,"is_file","dot",1,0);(Snake,"file_name","dot",1,0);
        (Snake,"to_string_lossy","dot",1,0);(Snake,"ends_with","dot",1,0);(Lower,"count","dot",1,0) ];

    (* exec/tests/suite/resume.rs *)
    hi "exec/tests/suite/resume.rs" "find_session_file_containing_marker" 20 false
      [ (Lower,"entry","binding",6,0);(Camel,"WalkDir","head",1,0);(Lower,"new","segment",1,0);
        (Snake,"sessions_dir","plain",1,0);(Camel,"Ok","call",3,2);(Single,"e","plain",2,2);(Camel,"Err","call",1,2);
        (Snake,"file_type","dot",1,1);(Snake,"is_file","dot",1,1);(Snake,"file_name","dot",1,1);
        (Snake,"to_string_lossy","dot",1,1);(Snake,"ends_with","dot",1,1);(Lower,"path","binding",4,1);
        (Lower,"content","plain",2,1);(Lower,"std","head",1,1);(Lower,"fs","segment",1,1);
        (Snake,"read_to_string","segment",1,1);(Lower,"lines","binding",4,1);(Lower,"next","dot",1,1);
        (Snake,"is_none","dot",1,1);(Lower,"line","binding",3,1);(Lower,"trim","dot",1,2);(Snake,"is_empty","dot",1,2);
        (Lower,"item","plain",3,2);(Camel,"Result","type",1,2);(Camel,"Value","type",1,2);(Snake,"serde_json","head",1,2);
        (Snake,"from_str","segment",1,2);(Lower,"get","dot",4,2);(Snake,"and_then","dot",2,2);(Single,"t","plain",4,2);
        (Snake,"as_str","dot",2,2);(Camel,"Some","call",4,2);(Lower,"payload","plain",3,2);(Lower,"map","dot",1,2);
        (Camel,"ToString","head",1,2);(Snake,"to_string","segment",1,2);(Snake,"unwrap_or_default","dot",1,2);
        (Lower,"contains","dot",1,2);(Lower,"marker","plain",1,2);(Snake,"to_path_buf","dot",1,3);(Camel,"None","plain",1,0) ];

    (* exec/tests/suite/resume.rs *)
    hi "exec/tests/suite/resume.rs" "extract_conversation_id" 68 false
      [ (Lower,"content","binding",2,0);(Lower,"std","head",1,0);(Lower,"fs","segment",1,0);
        (Snake,"read_to_string","segment",1,0);(Lower,"path","plain",1,0);(Lower,"unwrap","dot",1,0);
        (Lower,"lines","binding",3,0);(Snake,"meta_line","binding",2,0);(Lower,"next","dot",1,0);(Lower,"expect","dot",2,0);
        (Lower,"meta","binding",2,0);(Camel,"Value","type",1,0);(Snake,"serde_json","head",1,0);
        (Snake,"from_str","segment",1,0);(Lower,"get","dot",2,0);(Snake,"and_then","dot",2,0);(Single,"p","plain",2,0);
        (Single,"v","plain",2,0);(Snake,"as_str","dot",1,0);(Snake,"unwrap_or_default","dot",1,0);
        (Snake,"to_string","dot",1,0) ];

    (* exec/tests/suite/resume.rs *)
    hi "exec/tests/suite/resume.rs" "last_user_image_count" 80 false
      [ (Lower,"content","binding",2,0);(Lower,"std","head",1,0);(Lower,"fs","segment",1,0);
        (Snake,"read_to_string","segment",1,0);(Lower,"path","plain",1,0);(Snake,"unwrap_or_default","dot",1,0);
        (Snake,"last_count","binding",3,0);(Lower,"line","binding",3,0);(Lower,"lines","dot",1,0);(Lower,"trim","dot",1,1);
        (Snake,"is_empty","dot",1,1);(Camel,"Ok","binding",1,1);(Lower,"item","plain",3,1);(Camel,"Result","type",1,1);
        (Camel,"Value","type",1,1);(Snake,"serde_json","head",1,1);(Snake,"from_str","segment",1,1);(Lower,"get","dot",6,1);
        (Snake,"and_then","dot",5,1);(Single,"t","plain",6,1);(Snake,"as_str","dot",4,1);(Camel,"Some","call",6,1);
        (Lower,"payload","plain",4,1);(Single,"r","plain",2,1);(Snake,"content_items","plain",2,1);(Single,"v","plain",2,1);
        (Snake,"as_array","dot",1,1);(Lower,"iter","dot",1,1);(Lower,"filter","dot",1,1);(Lower,"entry","plain",2,1);
        (Lower,"count","dot",1,1) ];

    (* exec/tests/suite/resume.rs *)
    hi "exec/tests/suite/resume.rs" "exec_sse_response" 113 false
      [ (Snake,"response_id","binding",3,0);(Lower,"format","macro",2,0);(Snake,"message_id","binding",2,0);
        (Lower,"responses","head",4,0);(Lower,"sse","segment",1,0);(Lower,"vec","macro",1,0);
        (Snake,"ev_response_created","segment",1,0);(Snake,"ev_assistant_message","segment",1,0);
        (Snake,"ev_completed","segment",1,0) ];

    (* exec/tests/suite/resume.rs *)
    hi "exec/tests/suite/resume.rs" "mount_exec_responses" 123 true
      [ (Lower,"responses","head",1,0);(Snake,"mount_sse_sequence","segment",1,0);(Lower,"server","plain",1,0);
        (Lower,"map","dot",1,0);(Snake,"exec_sse_response","plain",1,0);(Lower,"collect","dot",1,0) ];

    (* exec/tests/suite/sandbox.rs *)
    hi "exec/tests/suite/sandbox.rs" "spawn_command_under_sandbox" 15 true
      [ (Snake,"codex_core","head",4,0);(Lower,"exec","segment",3,0);(Camel,"ExecCapturePolicy","segment",2,0);
        (Camel,"ExecParams","segment",2,0);(Snake,"build_exec_request","segment",2,0);(Lower,"sandboxing","segment",1,0);
        (Camel,"SandboxPermissions","segment",2,0);(Snake,"codex_protocol","head",2,0);(Snake,"config_types","segment",1,0);
        (Camel,"WindowsSandboxLevel","segment",2,0);(Lower,"std","head",1,0);(Lower,"process","segment",2,0);
        (Camel,"Stdio","segment",7,0);(Snake,"codex_linux_sandbox_exe","binding",3,0);(Camel,"Some","call",2,0);
        (Snake,"core_test_support","head",1,0);(Snake,"find_codex_linux_sandbox_exe","segment",1,0);
        (Snake,"map_err","dot",3,0);(Lower,"err","plain",6,0);(Lower,"io","head",6,0);(Camel,"Error","segment",4,0);
        (Lower,"new","segment",3,0);(Camel,"ErrorKind","segment",2,0);(Camel,"NotFound","segment",1,0);
        (Camel,"None","plain",7,0);(Snake,"exec_request","binding",2,0);(Lower,"command","plain",7,1);
        (Lower,"cwd","plain",2,1);(Snake,"command_cwd","type",1,1);(Lower,"expiration","plain",1,1);
        (Snake,"capture_policy","plain",1,1);(Camel,"ShellTool","segment",1,1);(Lower,"env","type",2,1);
        (Lower,"network","plain",1,1);(Snake,"network_environment_id","plain",1,1);(Snake,"sandbox_permissions","plain",1,1);
        (Camel,"UseDefault","segment",1,1);(Snake,"windows_sandbox_level","plain",1,1);(Camel,"Disabled","segment",1,1);
        (Lower,"justification","plain",1,1);(Lower,"arg0","plain",5,1);(Snake,"permission_profile","type",1,0);
        (Snake,"sandbox_cwd","type",2,0);(Camel,"PathUri","head",1,0);(Snake,"from_abs_path","segment",1,0);
        (Lower,"sandbox","segment",1,0);(Camel,"SandboxType","segment",1,0);(Lower,"other","segment",2,0);
        (Snake,"to_string","dot",2,0);(Snake,"direct_command","dot",1,0);(Snake,"ok_or_else","dot",1,0);
        (Camel,"InvalidInput","segment",1,0);(Lower,"child","binding",10,0);(Lower,"tokio","head",1,0);
        (Camel,"Command","segment",1,0);(Lower,"program","dot",1,0);(Lower,"args","dot",2,0);
        (Snake,"native_cwd","binding",2,0);(Snake,"to_abs_path","dot",1,0);(Snake,"current_dir","dot",1,0);
        (Snake,"env_clear","dot",1,0);(Lower,"envs","dot",1,0);(Snake,"stdio_policy","plain",1,0);
        (Camel,"StdioPolicy","head",2,1);(Camel,"RedirectForShellTool","segment",1,1);(Lower,"stdin","dot",2,2);
        (Lower,"null","segment",1,2);(Lower,"stdout","dot",2,2);(Lower,"piped","segment",2,2);(Lower,"stderr","dot",2,2);
        (Camel,"Inherit","segment",1,1);(Lower,"inherit","segment",3,2);(Snake,"kill_on_drop","dot",1,0);
        (Lower,"spawn","dot",1,0) ];

    (* exec/tests/suite/sandbox.rs *)
    hi "exec/tests/suite/sandbox.rs" "linux_sandbox_test_env" 101 true
      [ (Snake,"command_cwd","binding",3,0);(Camel,"AbsolutePathBuf","head",1,0);(Snake,"current_dir","segment",1,0);
        (Lower,"ok","dot",1,0);(Snake,"sandbox_cwd","binding",2,0);(Lower,"clone","dot",1,0);
        (Snake,"permission_profile","binding",2,0);(Camel,"PermissionProfile","head",1,0);(Snake,"read_only","segment",1,0);
        (Snake,"can_apply_linux_sandbox_policy","call",1,0);(Camel,"HashMap","head",2,0);(Lower,"new","segment",2,0);
        (Camel,"Some","call",1,1);(Lower,"eprintln","macro",1,0);(Camel,"None","plain",1,0) ];

    (* exec/tests/suite/sandbox.rs *)
    hi "exec/tests/suite/sandbox.rs" "can_apply_linux_sandbox_policy" 124 true
      [ (Snake,"spawn_result","binding",2,0);(Snake,"spawn_command_under_sandbox","call",1,0);(Lower,"vec","macro",1,0);
        (Snake,"to_string","dot",1,0);(Snake,"command_cwd","plain",1,0);(Lower,"clone","dot",1,0);
        (Snake,"permission_profile","type",1,0);(Snake,"sandbox_cwd","type",1,0);(Camel,"StdioPolicy","head",1,0);
        (Camel,"RedirectForShellTool","segment",1,0);(Lower,"env","type",1,0);(Camel,"Ok","binding",1,0);
        (Lower,"child","binding",2,0);(Lower,"wait","dot",1,0);(Lower,"map","dot",1,0);(Lower,"status","plain",2,0);
        (Lower,"success","dot",1,0);(Snake,"unwrap_or","dot",1,0) ];

    (* exec/tests/suite/sandbox.rs *)
    hi "exec/tests/suite/sandbox.rs" "unix_sock_body" 419 false
      [ (Lower,"fds","binding",6,1);(Single,"r","binding",2,1);(Lower,"libc","head",18,1);(Lower,"socketpair","segment",2,1);
        (Screaming,"AF_UNIX","segment",2,1);(Screaming,"SOCK_DGRAM","segment",1,1);(Snake,"as_mut_ptr","dot",4,1);
        (Snake,"assert_eq","macro",3,1);(Lower,"io","head",6,1);(Camel,"Error","segment",6,1);
        (Snake,"last_os_error","segment",6,1);(Lower,"msg","binding",7,1);(Lower,"sent","binding",2,1);
        (Lower,"write","segment",2,1);(Snake,"as_ptr","dot",2,1);(Snake,"c_void","segment",4,1);(Lower,"len","dot",5,1);
        (Lower,"assert","macro",4,1);(Lower,"buf","binding",4,1);(Lower,"recvd","binding",4,1);
        (Lower,"recvfrom","segment",1,1);(Lower,"std","head",2,1);(Lower,"ptr","segment",2,1);(Snake,"null_mut","segment",2,1);
        (Snake,"recvd_slice","binding",2,1);(Lower,"usize","plain",1,1);(Lower,"sfds","binding",6,1);
        (Lower,"sr","binding",2,1);(Screaming,"SOCK_STREAM","segment",1,1);(Lower,"snt2","binding",2,1);
        (Lower,"b2","binding",3,1);(Lower,"rcv2","binding",2,1);(Lower,"recv","segment",1,1);(Lower,"close","segment",4,1) ];

    (* exec/tests/suite/sandbox.rs *)
    hi "exec/tests/suite/sandbox.rs" "run_code_under_sandbox" 505 true
      [ (Lower,"std","head",3,0);(Lower,"env","segment",3,0);(Lower,"var","segment",1,0);
        (Screaming,"IN_SANDBOX_ENV_VAR","plain",1,0);(Snake,"is_err","dot",1,0);(Lower,"exe","binding",2,1);
        (Snake,"current_exe","segment",1,1);(Lower,"cmds","binding",4,1);(Lower,"vec","macro",1,1);
        (Snake,"to_string_lossy","dot",1,1);(Snake,"into_owned","dot",1,1);(Lower,"into","dot",5,1);
        (Snake,"stdio_policy","binding",3,1);(Camel,"StdioPolicy","head",2,1);(Camel,"RedirectForShellTool","segment",1,1);
        (Lower,"args","segment",1,1);(Lower,"any","dot",1,1);(Single,"a","plain",2,1);(Lower,"push","dot",2,2);
        (Camel,"Inherit","segment",1,2);(Snake,"test_selector","plain",1,1);(Snake,"command_cwd","binding",3,1);
        (Camel,"AbsolutePathBuf","head",1,1);(Snake,"current_dir","segment",1,1);(Lower,"expect","dot",1,1);
        (Snake,"sandbox_cwd","binding",2,1);(Lower,"clone","dot",1,1);(Lower,"child","binding",2,1);
        (Snake,"spawn_command_under_sandbox","call",1,1);(Snake,"permission_profile","type",1,1);(Camel,"HashMap","head",1,1);
        (Lower,"from","segment",1,1);(Lower,"status","binding",2,1);(Lower,"wait","dot",1,1);(Camel,"Ok","call",2,1);
        (Camel,"Some","call",1,1);(Snake,"child_body","call",1,1);(Camel,"None","plain",1,1) ];

    (* exec/tests/suite/seatbelt.rs *)
    hi "exec/tests/suite/seatbelt.rs" "workspace_fixture" 122 false
      [ (Snake,"temp_dir","binding",3,0);(Camel,"TempDir","head",1,0);(Lower,"new","segment",1,0);(Lower,"expect","dot",4,0);
        (Lower,"workspace","binding",5,0);(Lower,"path","dot",1,0);(Lower,"join","dot",1,0);(Lower,"fs","head",1,0);
        (Snake,"create_dir","segment",1,0);(Camel,"AbsolutePathBuf","head",1,0);(Snake,"from_absolute_path","segment",1,0);
        (Lower,"canonicalize","dot",1,0) ];

    (* exec/tests/suite/seatbelt.rs *)
    hi "exec/tests/suite/seatbelt.rs" "permission_profile" 133 false
      [ (Snake,"file_system_policy","binding",4,0);(Camel,"FileSystemSandboxPolicy","head",1,0);
        (Snake,"read_only","segment",1,0);(Lower,"entries","dot",2,0);(Lower,"push","dot",1,0);
        (Camel,"FileSystemSandboxEntry","head",2,0);(Lower,"new","segment",2,0);(Lower,"workspace","plain",1,0);
        (Lower,"clone","dot",1,0);(Lower,"into","dot",1,0);(Camel,"FileSystemAccessMode","head",1,0);
        (Camel,"Write","segment",1,0);(Lower,"extend","dot",1,0);(Snake,"restricted_paths","plain",1,0);
        (Snake,"into_iter","dot",1,0);(Lower,"map","dot",1,0);(Lower,"path","plain",2,0);(Lower,"access","plain",2,0);
        (Camel,"PermissionProfile","head",1,0);(Snake,"from_runtime_permissions","segment",1,0);
        (Camel,"NetworkSandboxPolicy","head",1,0);(Camel,"Restricted","segment",1,0) ];

    (* exec/tests/suite/seatbelt.rs *)
    hi "exec/tests/suite/seatbelt.rs" "denied_glob_profile" 154 false
      [ (Snake,"permission_profile","call",1,0);(Lower,"workspace","plain",1,0);(Lower,"vec","macro",1,0);
        (Camel,"FileSystemPath","head",1,0);(Camel,"GlobPattern","segment",1,0);(Lower,"pattern","plain",1,1);
        (Camel,"FileSystemAccessMode","head",1,0);(Camel,"Deny","segment",1,0) ];

    (* exec/tests/suite/seatbelt.rs *)
    hi "exec/tests/suite/seatbelt.rs" "run_sandboxed_command" 164 true
      [ (Snake,"spawn_command_under_sandbox","call",1,0);(Lower,"command","plain",1,0);(Lower,"workspace","plain",2,0);
        (Lower,"clone","dot",1,0);(Snake,"permission_profile","type",1,0);(Camel,"StdioPolicy","head",1,0);
        (Camel,"RedirectForShellTool","segment",1,0);(Camel,"HashMap","head",1,0);(Lower,"new","segment",1,0);
        (Lower,"expect","dot",2,0);(Snake,"wait_with_output","dot",1,0) ];

    (* exec/tests/suite/seatbelt.rs *)
    hi "exec/tests/suite/seatbelt.rs" "run_path_command" 184 true
      [ (Snake,"run_sandboxed_command","call",1,0);(Lower,"vec","macro",1,0);(Lower,"executable","plain",1,0);
        (Snake,"to_string","dot",2,0);(Lower,"path","plain",1,0);(Lower,"display","dot",1,0);(Lower,"workspace","type",1,0);
        (Lower,"profile","type",1,0) ];

    (* exec/tests/suite/seatbelt.rs *)
    hi "exec/tests/suite/seatbelt.rs" "assert_denied_read" 198 true
      [ (Lower,"output","binding",3,0);(Snake,"run_path_command","call",1,0);(Lower,"path","type",2,0);
        (Lower,"workspace","type",1,0);(Lower,"profile","plain",1,0);(Lower,"assert","macro",2,0);(Lower,"status","dot",1,0);
        (Lower,"success","dot",1,0);(Lower,"display","dot",1,0);(Lower,"stdout","dot",1,0);(Snake,"is_empty","dot",1,0) ];

    (* exec/tests/suite/seatbelt.rs *)
    hi "exec/tests/suite/seatbelt.rs" "assert_file_contents" 212 false
      [ (Snake,"assert_eq","macro",1,0);(Lower,"fs","head",1,0);(Snake,"read_to_string","segment",1,0);
        (Lower,"path","plain",1,0);(Lower,"expect","dot",1,0);(Lower,"contents","plain",1,0) ];

    (* exec/tests/suite/seatbelt.rs *)
    hi "exec/tests/suite/seatbelt.rs" "run_shell_command" 216 true
      [ (Snake,"run_sandboxed_command","call",1,0);(Lower,"vec","macro",1,0);(Snake,"to_string","dot",5,0);
        (Lower,"script","plain",1,0);(Lower,"path","plain",1,0);(Lower,"display","dot",1,0);(Lower,"workspace","type",1,0);
        (Lower,"profile","type",1,0) ];

    (* exec/tests/suite/seatbelt.rs *)
    hi "exec/tests/suite/seatbelt.rs" "run_after_policy_applied" 236 true
      [ (Lower,"label","binding",1,0);(Lower,"target","plain",2,0);(Snake,"as_path","dot",2,0);(Snake,"file_name","dot",1,0);
        (Lower,"expect","dot",5,0);(Snake,"to_string_lossy","dot",1,0);(Lower,"ready","binding",3,0);
        (Lower,"workspace","plain",4,0);(Lower,"join","dot",2,0);(Lower,"format","macro",3,0);(Lower,"proceed","binding",3,0);
        (Lower,"script","binding",2,0);(Lower,"command","binding",3,0);(Lower,"vec","macro",1,0);(Snake,"to_string","dot",6,0);
        (Lower,"display","dot",3,0);(Lower,"extend","dot",1,0);(Snake,"extra_args","plain",1,0);(Lower,"child","binding",2,0);
        (Snake,"spawn_command_under_sandbox","call",1,0);(Lower,"clone","dot",1,0);(Lower,"profile","type",1,0);
        (Camel,"StdioPolicy","head",1,0);(Camel,"RedirectForShellTool","segment",1,0);(Camel,"HashMap","head",1,0);
        (Lower,"new","segment",1,0);(Lower,"tokio","head",2,0);(Lower,"time","segment",2,0);(Lower,"timeout","segment",1,0);
        (Camel,"Duration","head",2,0);(Snake,"from_secs","segment",1,0);(Lower,"exists","dot",1,1);
        (Lower,"sleep","segment",1,2);(Snake,"from_millis","segment",1,2);(Lower,"setup","call",1,0);(Lower,"fs","head",1,0);
        (Lower,"write","segment",1,0);(Snake,"wait_with_output","dot",1,0) ];

    (* exec/tests/suite/server_error_exit.rs *)
    hi "exec/tests/suite/server_error_exit.rs" "command" 33 false
      [ (Lower,"cmd","binding",4,0);(Lower,"test","plain",2,0);(Snake,"cmd_with_server","dot",1,0);
        (Lower,"server","plain",1,0);(Lower,"cli","binding",5,0);(Lower,"tokio","head",1,0);(Lower,"process","segment",1,0);
        (Camel,"Command","segment",1,0);(Lower,"new","segment",1,0);(Snake,"get_program","dot",1,0);(Lower,"args","dot",1,0);
        (Snake,"get_args","dot",1,0);(Lower,"envs","dot",1,0);(Snake,"get_envs","dot",1,0);(Snake,"filter_map","dot",1,0);
        (Single,"k","plain",2,0);(Single,"v","plain",4,0);(Lower,"map","dot",1,0);(Lower,"env","dot",1,0);
        (Snake,"current_dir","dot",1,0);(Snake,"cwd_path","dot",1,0);(Lower,"arg","dot",2,0);(Lower,"stdin","dot",1,0);
        (Camel,"Stdio","head",2,0);(Lower,"null","segment",2,0);(Snake,"kill_on_drop","dot",1,0);
        (Camel,"JsonStdout","segment",1,1);(Lower,"stdout","dot",2,1);(Lower,"writer","plain",2,1);
        (Camel,"HumanStderr","segment",1,1);(Lower,"stderr","dot",1,1) ];

    (* exec/tests/suite/server_error_exit.rs *)
    hi "exec/tests/suite/server_error_exit.rs" "check_sigterm_cleanup" 102 true
      [ (Lower,"std","head",2,0);(Lower,"process","segment",1,0);(Camel,"Command","segment",3,0);(Lower,"tokio","head",5,0);
        (Lower,"time","segment",3,0);(Snake,"timeout_at","segment",3,0);(Snake,"core_test_support","head",2,0);
        (Snake,"skip_if_no_network","segment",1,0);(Camel,"Ok","call",3,0);(Snake,"skip_if_sandbox","segment",1,0);
        (Lower,"test","binding",3,0);(Snake,"test_codex_exec","call",1,0);(Lower,"server","binding",3,0);
        (Lower,"responses","head",5,0);(Snake,"start_mock_server","segment",1,0);(Lower,"fifo","binding",3,0);
        (Snake,"cwd_path","dot",1,0);(Lower,"join","dot",1,0);(Lower,"assert","macro",2,0);(Lower,"new","segment",3,0);
        (Lower,"arg","dot",3,0);(Lower,"status","dot",3,0);(Lower,"success","dot",2,0);(Lower,"ready","binding",3,0);
        (Lower,"net","segment",1,0);(Lower,"unix","segment",1,0);(Lower,"pipe","segment",3,0);
        (Camel,"OpenOptions","segment",1,0);(Snake,"open_receiver","dot",1,0);(Lower,"padding","binding",1,0);
        (Lower,"repeat","dot",1,0);(Lower,"args","binding",4,0);(Snake,"serde_json","head",1,0);(Lower,"json","segment",1,0);
        (Lower,"format","macro",1,1);(Snake,"mount_sse_once","segment",1,0);(Lower,"sse","segment",1,0);
        (Lower,"vec","macro",1,0);(Snake,"ev_function_call","segment",1,0);(Snake,"to_string","dot",2,0);
        (Snake,"ev_completed","segment",1,0);(Lower,"cli","binding",10,0);(Lower,"command","dot",1,0);
        (Camel,"Stdio","head",1,0);(Lower,"piped","segment",1,0);(Lower,"spawn","dot",1,0);(Lower,"select","segment",1,0);
        (Lower,"byte","plain",2,1);(Snake,"read_u8","dot",1,1);(Lower,"wait","dot",2,1);(Lower,"anyhow","head",1,1);
        (Lower,"bail","segment",1,1);(Lower,"reader","binding",2,0);(Lower,"io","segment",1,0);
        (Camel,"AsyncRead","segment",1,0);(Camel,"Unpin","plain",1,0);(Camel,"BlockedPipe","head",2,1);
        (Camel,"JsonStdout","segment",1,1);(Lower,"stdout","dot",1,1);(Snake,"as_mut","dot",2,1);(Lower,"expect","dot",3,1);
        (Camel,"HumanStderr","segment",1,1);(Lower,"stderr","dot",1,1);(Snake,"read_exact","dot",1,0);
        (Lower,"pid","binding",2,0);(Lower,"id","dot",1,0);(Lower,"deadline","binding",3,0);(Camel,"Instant","segment",1,0);
        (Lower,"now","segment",1,0);(Camel,"Duration","segment",1,0);(Snake,"from_secs","segment",1,0);
        (Snake,"assert_eq","macro",2,0);(Lower,"code","dot",1,0);(Camel,"Some","call",1,0);(Lower,"read","dot",1,0) ];

    (* exec/tests/suite/worktree.rs *)
    hi "exec/tests/suite/worktree.rs" "git" 24 false
      [ (Lower,"output","binding",4,0);(Camel,"Command","head",1,0);(Lower,"new","segment",1,0);
        (Snake,"current_dir","dot",1,0);(Lower,"cwd","plain",1,0);(Lower,"args","dot",3,0);(Lower,"assert","macro",1,0);
        (Lower,"status","dot",1,0);(Lower,"success","dot",1,0);(Camel,"String","head",1,0);
        (Snake,"from_utf8_lossy","segment",1,0);(Lower,"stderr","dot",1,0);(Camel,"Ok","call",1,0) ];

    (* exec/tests/suite/worktree.rs *)
    hi "exec/tests/suite/worktree.rs" "started_thread" 43 false
      [ (Lower,"assert","macro",1,0);(Lower,"output","plain",3,0);(Lower,"status","dot",1,0);(Lower,"success","dot",1,0);
        (Camel,"String","head",2,0);(Snake,"from_utf8_lossy","segment",1,0);(Lower,"stderr","dot",1,0);
        (Lower,"events","binding",2,0);(Snake,"from_utf8","segment",1,0);(Lower,"stdout","dot",1,0);(Lower,"lines","dot",1,0);
        (Lower,"map","dot",2,0);(Snake,"serde_json","head",1,0);(Snake,"from_str","segment",1,0);(Camel,"Value","type",1,0);
        (Lower,"collect","dot",1,0);(Camel,"Result","plain",1,0);(Camel,"Vec","plain",1,0);(Lower,"iter","dot",1,0);
        (Lower,"find","dot",1,0);(Lower,"event","plain",4,0);(Snake,"and_then","dot",1,0);(Snake,"as_str","dot",1,0);
        (Lower,"str","head",1,0);(Snake,"to_owned","segment",1,0);(Lower,"context","dot",1,0) ];
  ]


let all_entries =
  List.concat_map (fun c -> c.hi_entries)
    live_helper_identifier_cases

let distinct xs =
  List.length (List.sort_uniq compare xs)

let kind_count kind =
  List.length
    (List.filter (fun (k, _, _, _, _) -> k = kind)
       all_entries)

let kind_cases kind =
  List.length
    (List.filter
       (fun c ->
         List.exists (fun (k, _, _, _, _) -> k = kind)
           c.hi_entries)
       live_helper_identifier_cases)

let kind_occurrences kind =
  List.fold_left
    (fun acc (k, _, _, n, _) ->
      if k = kind then acc + n else acc)
    0 all_entries

let seat_count seat =
  List.length
    (List.filter (fun (_, _, s, _, _) -> s = seat)
       all_entries)

let kind_seat_count kind seat =
  List.length
    (List.filter
       (fun (k, _, s, _, _) -> k = kind && s = seat)
       all_entries)

let depth_count depth =
  List.length
    (List.filter (fun (_, _, _, _, d) -> d = depth)
       all_entries)

let entries_of_async async_ =
  List.fold_left
    (fun acc c ->
      if c.hi_async = async_ then
        acc + List.length c.hi_entries
      else acc)
    0 live_helper_identifier_cases

let cases_with_entries_of_async async_ =
  List.length
    (List.filter
       (fun c -> c.hi_async = async_ && c.hi_entries <> [])
       live_helper_identifier_cases)

let domain_rows domain =
  List.length
    (List.filter
       (fun c -> domain_of_file c.hi_file = domain)
       live_helper_identifier_cases)

let domain_entries domain =
  List.fold_left
    (fun acc c ->
      if domain_of_file c.hi_file = domain then
        acc + List.length c.hi_entries
      else acc)
    0 live_helper_identifier_cases

let domain_cases_with_entries domain =
  List.length
    (List.filter
       (fun c ->
         domain_of_file c.hi_file = domain
         && c.hi_entries <> [])
       live_helper_identifier_cases)

let entries_of_helper name =
  List.fold_left
    (fun acc c ->
      if c.hi_name = name then
        acc + List.length c.hi_entries
      else acc)
    0 live_helper_identifier_cases

let max_entries =
  List.fold_left
    (fun acc c -> max acc (List.length c.hi_entries))
    0 live_helper_identifier_cases

let cases_with_kind_count n =
  List.length
    (List.filter
       (fun c ->
         distinct
           (List.map (fun (k, _, _, _, _) -> k)
              c.hi_entries)
         = n)
       live_helper_identifier_cases)

let subject_cases subject =
  List.length
    (List.filter
       (fun c ->
         List.exists
           (fun (_, s, _, _, _) -> s = subject)
           c.hi_entries)
       live_helper_identifier_cases)

let subject_occurrences subject =
  List.fold_left
    (fun acc (_, s, _, n, _) ->
      if s = subject then acc + n else acc)
    0 all_entries

let live_helper_identifier_goldens_check () =
  [
    ( "141 helper rows, 55 async, row set equals \
       round-76 format-placeholder rows",
      List.length live_helper_identifier_cases = 141
      && List.length
           (List.filter (fun c -> c.hi_async)
              live_helper_identifier_cases)
         = 55
      && List.for_all2
           (fun c d ->
             let open
               Codex_cli_live_test_helper_format_placeholder_surface
             in
             c.hi_file = d.hp_file
             && c.hi_name = d.hp_name
             && c.hi_line = d.hp_line
             && c.hi_async = d.hp_async)
           live_helper_identifier_cases
           Codex_cli_live_test_helper_format_placeholder_surface
           .live_helper_format_placeholder_cases );
    ( "3499 entries in 139 helpers, 2 empty Drop \
       helpers, 1001 distinct names",
      List.length all_entries = 3499
      && List.length
           (List.filter (fun c -> c.hi_entries <> [])
              live_helper_identifier_cases)
         = 139
      && cases_with_kind_count 0 = 2
      && distinct
           (List.map (fun (_, s, _, _, _) -> s)
              all_entries)
         = 1001 );
    ( "async 2180 in 55 of 55, sync 1319 in 84 of 86",
      entries_of_async true = 2180
      && cases_with_entries_of_async true = 55
      && entries_of_async false = 1319
      && cases_with_entries_of_async false = 84 );
    ( "domains integration 2396/93 exec 754/32 doctor \
       117/5 support 232/9",
      domain_entries Integration_helper = 2396
      && domain_cases_with_entries Integration_helper
         = 93
      && domain_entries Exec_helper = 754
      && domain_cases_with_entries Exec_helper = 32
      && domain_entries Doctor_helper = 117
      && domain_cases_with_entries Doctor_helper = 5
      && domain_entries Support_helper = 232
      && domain_cases_with_entries Support_helper = 9
      && domain_rows Integration_helper = 95
      && domain_rows Exec_helper = 32
      && domain_rows Doctor_helper = 5
      && domain_rows Support_helper = 9 );
    ( "39 files define helpers, 38 carry entries, max \
       320 then 294 scenario helpers",
      distinct
        (List.map (fun c -> c.hi_file)
           live_helper_identifier_cases)
      = 39
      && distinct
           (List.map (fun c -> c.hi_file)
              (List.filter (fun c -> c.hi_entries <> [])
                 live_helper_identifier_cases))
         = 38
      && max_entries = 320
      && entries_of_helper "worktree_start_and_fork"
         = 320
      && entries_of_helper "daemon_startup" = 294 );
    ( "every naming kind and carrier count",
      kind_count Lower = 1872
      && kind_count Snake = 1029
      && kind_count Camel = 542
      && kind_count Screaming = 31
      && kind_count Upper = 6
      && kind_count Single = 16
      && kind_count Underscore = 3
      && kind_cases Lower = 138
      && kind_cases Snake = 134
      && kind_cases Camel = 124
      && kind_cases Screaming = 21
      && kind_cases Upper = 6
      && kind_cases Single = 10
      && kind_cases Underscore = 2 );
    ( "occurrence sums 8101 by kind",
      kind_occurrences Lower = 5222
      && kind_occurrences Snake = 1849
      && kind_occurrences Camel = 936
      && kind_occurrences Screaming = 42
      && kind_occurrences Upper = 9
      && kind_occurrences Single = 40
      && kind_occurrences Underscore = 3
      && List.fold_left
           (fun acc (_, _, _, n, _) -> acc + n)
           0 all_entries
         = 8101 );
    ( "first seats dot 1025 path-segment 749 binding \
       487 path-head 422 plain 396",
      seat_count "dot" = 1025
      && seat_count "segment" = 749
      && seat_count "binding" = 487
      && seat_count "head" = 422
      && seat_count "plain" = 396
      && seat_count "call" = 216
      && seat_count "macro" = 129
      && seat_count "type" = 75
      && kind_seat_count Lower "dot" = 647
      && kind_seat_count Camel "head" = 208
      && kind_seat_count Snake "dot" = 378 );
    ( "widest subjects Ok in 97 helpers, join 192 \
       occurrences, hapax 2045",
      subject_cases "Ok" = 97
      && subject_cases "new" = 80
      && subject_occurrences "join" = 192
      && subject_occurrences "path" = 183
      && List.length
           (List.filter
              (fun (_, _, _, n, _) -> n = 1)
              all_entries)
         = 2045
      && List.length
           (List.filter
              (fun (_, _, _, n, _) -> n >= 10)
              all_entries)
         = 104 );
    ( "kinds per helper distribution",
      cases_with_kind_count 1 = 1
      && cases_with_kind_count 2 = 15
      && cases_with_kind_count 3 = 97
      && cases_with_kind_count 4 = 19
      && cases_with_kind_count 5 = 5
      && cases_with_kind_count 6 = 2 );
    ( "first-seat depths 2412/620/220/101/34/61",
      depth_count 0 = 2412 && depth_count 1 = 620
      && depth_count 2 = 220 && depth_count 3 = 101
      && depth_count 4 = 34 && depth_count 5 = 61
      && depth_count 6 = 18 && depth_count 7 = 16
      && depth_count 8 = 16 && depth_count 9 = 1 );
  ]
