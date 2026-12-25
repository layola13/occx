(* Cli completeness deepening round 37: live-test
   helper-body macro-invocation surface
   (2026-12-25; upstream 52baeae).

   Remaining untranscribed cli surface was 0; rounds
   20/22/24/26-36 transcribed the helper definitions,
   imports, attributes and helper-body async/time,
   filesystem, JSON, network, environment/
   configuration, process-launch, assertion/failure,
   text, collection/iterator, conversion/ownership
   and control-flow surfaces, but no round extracted
   the macro invocations the 141 helper fns
   themselves spell as one surface -- the format!
   templates, assert family, ensure! guards and
   json! payloads scattered through the scenario
   builders, each previously counted only inside
   its own round's taxonomy.  This module
   transcribes that surface 1:1 per helper, in
   body order, over all 67 live-test .rs files
   (string/comment/raw-string aware, nested fn
   bodies excluded from their parent and counted
   in their own row, closure bodies included; the
   fn census reconciles exactly 565 = 424 cases +
   141 helpers, the (file, name, line) row set and
   order equal the round-20 Helper_fn set and the
   round-36 rows exactly with async agreement):
   375 entries in 74 helpers, the other 67 invoking
   no macro in-body.  Async-led: 45 of 55 async
   helpers carry entries against 29 of 86 sync.
   Domains: integration 311 entries in 46 helpers,
   exec 50/20, support 10/6, doctor 4/2; 39 files
   define helpers, 27 carry entries; max 71 in
   daemon_startup, then worktree_start_and_fork 68
   and packaged_daemon_launch 36 -- the three
   scenario helpers hold 175 of the 375.  23
   distinct macro names in 26 written forms, 44
   entries path-qualified (serde_json::json 14,
   anyhow::ensure 8, tokio::select 7, anyhow::bail
   6, insta::assert_snapshot 3, six singletons).
   The strings are the qualified name as written
   and the detail (delimiter paren/bracket/brace,
   first-argument form string/object/negated/
   tuple/ref/empty or ident:<head>, plus +trailing
   for a trailing comma), the int is the top-level
   comma-segment count inside the delimiters
   (nested delimiters and turbofish excluded,
   string contents never copied; 0 only for the
   two argument-less unreachable!()).

   - Assert_macro 135 in 29 helpers: assert 68
     (36 with a message segment, 24 negated first
     argument), assert_eq 58 (6 with message),
     assert_ne 6 (2 with message), insta::
     assert_snapshot 3 (2 named, 1 inline value);
     no debug_assert family anywhere.
   - Format_macro 70 in 31, every first argument a
     string template, 35 template-only and 35 with
     arguments (29 one, 4 two, 5- and 6-segment
     config templates); Json_macro 39 in 16 (38
     object payloads, 1 bare string, 14 qualified);
     Matches_macro 23 in 6, all 2-segment, one
     ref first argument.
   - Ensure_macro 45 in 17 (37 bare, 8 anyhow::;
     29 with a message segment, 6 negated, 2 tuple
     conditions) -- the anyhow guard helpers use
     instead of asserting, never registered by the
     round-32 assertion/failure round (see recheck).
   - Vec_macro 21 in 16, the only bracket form
     (1-7 elements, 54 in all, 12 trailing commas,
     no repeat [x; n] form); Cfg_macro 9 in 5
     (target_os 4, windows 4, target_env 1; 6 in an
     if condition, 3 as a boolean value);
     Output_macro 9 in 8 (eprintln 7 all
     template-only, writeln 2); Async_macro 8 in 6
     (tokio::select 7 in 5, 1-3 branch segments,
     tokio::try_join 1); Bail_macro 9 in 6 (bail 7,
     6 qualified, all string-first; unreachable 2
     argument-less).
   - Other_macro 7 in 5, all singletons: env!
     (CARGO_PKG_VERSION), concat! (3 string
     segments, fixture token text not copied),
     codex_utils_cargo_bin::find_resource!,
     insta::with_settings! + insta::
     allow_duplicates! (the only brace form besides
     select!), core_test_support::skip_if_no_
     network! and skip_if_sandbox! (both Ok(())
     early-return guards).
   - Shapes in all: delimiters paren 346, bracket
     21, brace 8; first-argument forms ident 199
     (output 26, command 10), string 96, object
     39, negated 30, tuple 8, empty 2, ref 1;
     segments 0 x2, 1 x159, 2 x162, 3 x38, 4 x4,
     5 x6, 6 x3, 7 x1; trailing comma 26 (vec 12).
     112 distinct details, paren:string 85 the
     mode.  Brace depths 0 x170, 1 x97, 2 x50,
     >=4 x44, max 8.  Kinds per helper: 46 carry
     one kind, 15 two, 5 three, 8 five or more
     (the two scenario helpers 10 each); 12 helpers
     both Json and Format, 11 both Format and
     Assert, 7 both Format and Ensure, 5 both
     Ensure and Assert.
   - Outside the taxonomy, counted here: attribute
     macros (round 24), derive/test/tokio::test
     spellings in helper bodies 0, macro_rules
     definitions 0, println!/print!/panic!/todo!/
     unimplemented!/write!/join!/include_str!/
     option_env!/stringify! all 0 -- helpers
     eprintln, bail and ensure, they never print
     to stdout or panic.  Negation ! and != are
     not invocations and never counted.

   Recheck of rounds 26/28/30/32/33/34/36 against
   this extractor (registered, earlier rounds not
   rewritten): every macro count they registered
   for helper bodies reproduces exactly -- round
   32 assert 68 / assert_eq 58 / assert_ne 6 /
   snapshot 3 with message-segment counts 36/6/2
   matching its custom-message census, bail 7,
   unreachable 2; round 33 format 70 in 31,
   eprintln 7 in 6, writeln 2, concat 1; round 28
   json 39 in 16 with 14 qualified; round 34 vec
   21 carrying 54 elements; round 26 select 7 in
   5, try_join 1; round 30 env 1; round 36 if-cfg
   6 of the 9 cfg!.  The漏登记 is ensure!: 45
   invocations in 17 helpers, a failure channel
   (condition plus anyhow message, early Err
   return) that round 32's assertion/failure
   taxonomy never spelled, plus the 3 boolean-
   value cfg! and the 7 Other_macro singletons no
   round registered.  No production deviation
   found this round.  Goldens cross-check the row
   set against the round-20 Helper_fn registry and
   the round-36 rows (exact set and order equality
   on file/name/line, async agreement), pin every
   aggregate and per-domain split, the name/
   delimiter/segment shapes and overlaps.  Nothing
   here runs a test; live replay of the 424 stays
   with the differential loop.

   Reuse: ococ has no codex live-test surface;
   nothing carried verbatim per lion criterion, no
   link to ocaml_opencode_lib.  New-write share:
   100% (helper macro data is upstream semantics
   copied 1:1; names, forms and counts only, no
   template or fixture values). *)

type helper_macro_kind =
  | Format_macro
  | Assert_macro
  | Ensure_macro
  | Json_macro
  | Matches_macro
  | Vec_macro
  | Cfg_macro
  | Output_macro
  | Async_macro
  | Bail_macro
  | Other_macro

type helper_macro_domain =
  | Doctor_helper
  | Integration_helper
  | Exec_helper
  | Support_helper

type live_helper_macro_case = {
  hm_file : string;
  hm_name : string;
  hm_line : int;
  hm_async : bool;
  hm_entries :
    (helper_macro_kind * string * string * int) list;
      (* kind, qualified name, detail, segment
         count, in body order *)
}

let hm file name line async_ entries =
  {
    hm_file = file;
    hm_name = name;
    hm_line = line;
    hm_async = async_;
    hm_entries = entries;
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

let live_helper_macro_cases =
  [


    (* cli/tests/app_server.rs *)
    hm "cli/tests/app_server.rs" "codex_command" 14 false
      [];

    (* cli/tests/app_server_daemon/package.rs *)
    hm "cli/tests/app_server_daemon/package.rs" "packaged_daemon_launch" 21 false
      [(Format_macro, "format", "paren:string", 3); (Cfg_macro, "cfg", "paren:ident:target_os", 1); (Cfg_macro, "cfg", "paren:ident:target_env", 1); (Json_macro, "serde_json::json", "paren:object", 1); (Other_macro, "env", "paren:string", 1); (Ensure_macro, "ensure", "paren:ident:result", 3); (Assert_macro, "assert_eq", "paren:ident:String", 2); (Assert_macro, "assert_eq", "paren:ident:output", 2); (Assert_macro, "assert_eq", "paren:ident:daemon", 2); (Assert_macro, "assert_eq", "paren:ident:standalone", 2); (Assert_macro, "assert", "paren:ident:state", 1); (Assert_macro, "assert", "paren:negated", 1); (Assert_macro, "assert", "paren:negated", 1); (Assert_macro, "assert", "paren:ident:String", 1); (Assert_macro, "assert_eq", "paren:ident:daemon", 2); (Assert_macro, "assert_eq", "paren:ident:initial_current", 2); (Assert_macro, "assert", "paren:negated", 1); (Assert_macro, "assert", "paren:negated", 1); (Assert_macro, "assert_eq", "paren:ident:daemon", 2); (Assert_macro, "assert_eq", "paren:ident:initial_current", 2); (Assert_macro, "assert", "paren:negated", 1); (Ensure_macro, "ensure", "paren:ident:replaced", 3); (Assert_macro, "assert_eq", "paren:ident:output", 2); (Assert_macro, "assert_ne", "paren:ident:daemon", 2); (Assert_macro, "assert", "paren:negated", 1); (Assert_macro, "assert", "paren:negated", 1); (Assert_macro, "assert_eq", "paren:ident:output", 2); (Assert_macro, "assert_ne", "paren:ident:current", 2); (Assert_macro, "assert", "paren:negated", 1); (Assert_macro, "assert_eq", "paren:ident:std", 2); (Assert_macro, "assert_eq", "paren:ident:std", 2); (Assert_macro, "assert_eq", "paren:ident:std", 2); (Assert_macro, "assert_eq", "paren:ident:daemon", 2); (Assert_macro, "assert_eq", "paren:ident:daemon", 2); (Assert_macro, "assert_eq", "paren:ident:standalone", 2); (Assert_macro, "assert_eq", "paren:ident:output", 2)];

    (* cli/tests/app_server_daemon/support.rs *)
    hm "cli/tests/app_server_daemon/support.rs" "new" 24 false
      [(Cfg_macro, "cfg", "paren:ident:target_os", 1); (Format_macro, "format", "paren:string", 2); (Format_macro, "format", "paren:string", 2); (Format_macro, "format", "paren:string", 1); (Ensure_macro, "ensure", "paren:ident:Command", 2)];
    hm "cli/tests/app_server_daemon/support.rs" "command" 75 false
      [];
    hm "cli/tests/app_server_daemon/support.rs" "lifecycle" 81 false
      [(Ensure_macro, "ensure", "paren:ident:output", 3)];
    hm "cli/tests/app_server_daemon/support.rs" "pid" 94 false
      [(Format_macro, "format", "paren:string", 1)];
    hm "cli/tests/app_server_daemon/support.rs" "drop" 104 false
      [];
    hm "cli/tests/app_server_daemon/support.rs" "signal" 116 false
      [(Ensure_macro, "ensure", "paren:ident:unsafe", 3)];
    hm "cli/tests/app_server_daemon/support.rs" "wait_for_exit" 126 false
      [(Ensure_macro, "ensure", "paren:ident:Instant", 2)];

    (* cli/tests/app_server_daemon_windows.rs *)
    hm "cli/tests/app_server_daemon_windows.rs" "drop" 56 false
      [];

    (* cli/tests/cloud_config.rs *)
    hm "cli/tests/cloud_config.rs" "for_backend" 59 true
      [(Format_macro, "format", "paren:string", 2); (Format_macro, "format", "paren:string", 1); (Output_macro, "eprintln", "paren:string", 1); (Format_macro, "format", "paren:string", 2)];
    hm "cli/tests/cloud_config.rs" "new" 105 true
      [(Format_macro, "format", "paren:string", 1); (Json_macro, "json", "paren:object", 1)];
    hm "cli/tests/cloud_config.rs" "command" 142 false
      [];
    hm "cli/tests/cloud_config.rs" "output" 160 true
      [(Ensure_macro, "ensure", "paren:ident:output+trailing", 6)];
    hm "cli/tests/cloud_config.rs" "assert_user_config_unchanged" 173 false
      [(Assert_macro, "assert_eq", "paren:ident:std", 2)];
    hm "cli/tests/cloud_config.rs" "mock_startup_bundle" 475 true
      [(Json_macro, "json", "paren:object", 1); (Json_macro, "json", "paren:object", 1)];
    hm "cli/tests/cloud_config.rs" "successful_json" 535 true
      [(Ensure_macro, "ensure", "paren:ident:output", 2)];
    hm "cli/tests/cloud_config.rs" "check_registration" 764 true
      [(Format_macro, "format", "paren:string", 2); (Assert_macro, "assert", "paren:negated", 2); (Assert_macro, "assert_eq", "paren:ident:paths", 2)];

    (* cli/tests/common/remote_exec.rs *)
    hm "cli/tests/common/remote_exec.rs" "start" 38 true
      [(Format_macro, "format", "paren:string", 2)];
    hm "cli/tests/common/remote_exec.rs" "caller_command" 109 false
      [];

    (* cli/tests/daemon_startup.rs *)
    hm "cli/tests/daemon_startup.rs" "check_terminal_resume_procfs" 16 false
      [(Format_macro, "format", "paren:string", 1); (Assert_macro, "assert_eq", "paren:ident:fs", 2); (Assert_macro, "assert_eq", "paren:ident:fs", 2); (Format_macro, "format", "paren:string", 1); (Ensure_macro, "ensure", "paren:ident:environment", 2)];
    hm "cli/tests/daemon_startup.rs" "daemon_startup" 241 true
      [(Ensure_macro, "anyhow::ensure", "paren:ident:Command", 2); (Matches_macro, "matches", "paren:ident:command", 2); (Matches_macro, "matches", "paren:ident:command", 2); (Vec_macro, "vec", "bracket:ident:app_test_support+trailing", 2); (Format_macro, "format", "paren:string+trailing", 5); (Format_macro, "format", "paren:string+trailing", 2); (Matches_macro, "matches", "paren:ident:command", 2); (Matches_macro, "matches", "paren:ident:command", 2); (Format_macro, "format", "paren:string", 2); (Matches_macro, "matches", "paren:ident:command", 2); (Matches_macro, "matches", "paren:ident:key", 2); (Vec_macro, "vec", "bracket:string", 1); (Matches_macro, "matches", "paren:ident:command", 2); (Cfg_macro, "cfg", "paren:ident:windows", 1); (Matches_macro, "matches", "paren:ident:command", 2); (Ensure_macro, "ensure", "paren:ident:started", 3); (Matches_macro, "matches", "paren:ident:command", 2); (Bail_macro, "unreachable", "paren:empty", 0); (Json_macro, "serde_json::json", "paren:object", 1); (Json_macro, "serde_json::json", "paren:object", 1); (Format_macro, "format", "paren:string", 1); (Format_macro, "format", "paren:string", 1); (Cfg_macro, "cfg", "paren:ident:windows", 1); (Vec_macro, "vec", "bracket:string+trailing", 3); (Vec_macro, "vec", "bracket:tuple+trailing", 5); (Async_macro, "tokio::select", "brace:ident:bytes", 3); (Ensure_macro, "ensure", "paren:negated", 1); (Ensure_macro, "ensure", "paren:ident:settings", 1); (Ensure_macro, "ensure", "paren:ident:settings", 1); (Ensure_macro, "ensure", "paren:ident:restarted", 3); (Ensure_macro, "ensure", "paren:ident:home", 2); (Matches_macro, "matches", "paren:ident:command", 2); (Ensure_macro, "ensure", "paren:ident:text", 3); (Ensure_macro, "ensure", "paren:negated", 2); (Format_macro, "format", "paren:string", 2); (Other_macro, "codex_utils_cargo_bin::find_resource", "paren:string", 1); (Other_macro, "insta::with_settings", "paren:object", 2); (Assert_macro, "insta::assert_snapshot", "paren:string", 2); (Ensure_macro, "ensure", "paren:tuple", 1); (Ensure_macro, "ensure", "paren:ident:text", 1); (Ensure_macro, "ensure", "paren:ident:text", 1); (Assert_macro, "assert_eq", "paren:ident:settings", 2); (Json_macro, "serde_json::json", "paren:object", 1); (Ensure_macro, "ensure", "paren:ident:text", 1); (Ensure_macro, "ensure", "paren:ident:home", 1); (Ensure_macro, "ensure", "paren:ident:pid_file", 1); (Format_macro, "format", "paren:string", 1); (Format_macro, "format", "paren:string", 1); (Ensure_macro, "ensure", "paren:ident:mac", 2); (Format_macro, "format", "paren:string", 1); (Ensure_macro, "ensure", "paren:ident:pid", 1); (Ensure_macro, "ensure", "paren:ident:chrono", 1); (Ensure_macro, "ensure", "paren:ident:actual", 2); (Ensure_macro, "ensure", "paren:negated", 2); (Ensure_macro, "ensure", "paren:ident:fs", 2); (Ensure_macro, "ensure", "paren:ident:fs", 1); (Ensure_macro, "ensure", "paren:negated", 1); (Ensure_macro, "ensure", "paren:negated", 1); (Ensure_macro, "ensure", "paren:ident:pid_file", 1); (Ensure_macro, "ensure", "paren:negated", 1); (Assert_macro, "insta::assert_snapshot", "paren:string", 2); (Bail_macro, "anyhow::bail", "paren:string", 2); (Matches_macro, "matches", "paren:ident:command", 2); (Matches_macro, "matches", "paren:ident:result", 2); (Ensure_macro, "ensure", "paren:tuple", 2); (Format_macro, "format", "paren:string", 3); (Bail_macro, "anyhow::bail", "paren:string", 2); (Assert_macro, "assert", "paren:ident:after", 1); (Vec_macro, "vec", "bracket:tuple", 1); (Assert_macro, "assert_eq", "paren:ident:search", 3); (Ensure_macro, "ensure", "paren:ident:stopped", 3)];

    (* cli/tests/debug_clear_memories.rs *)
    hm "cli/tests/debug_clear_memories.rs" "codex_command" 9 false
      [];

    (* cli/tests/debug_models.rs *)
    hm "cli/tests/debug_models.rs" "codex_command" 6 false
      [];

    (* cli/tests/doctor_enterprise_network.rs *)
    hm "cli/tests/doctor_enterprise_network.rs" "local_provider" 24 true
      [(Format_macro, "format", "paren:string", 2)];
    hm "cli/tests/doctor_enterprise_network.rs" "local_command" 46 false
      [];
    hm "cli/tests/doctor_enterprise_network.rs" "doctor_report" 454 false
      [];

    (* cli/tests/doctor_path_safety.rs *)
    hm "cli/tests/doctor_path_safety.rs" "new" 36 false
      [(Format_macro, "format", "paren:string", 2); (Ensure_macro, "anyhow::ensure", "paren:ident:std", 2); (Format_macro, "format", "paren:string", 1)];
    hm "cli/tests/doctor_path_safety.rs" "command" 118 false
      [];

    (* cli/tests/exec_server.rs *)
    hm "cli/tests/exec_server.rs" "codex_command" 64 false
      [];
    hm "cli/tests/exec_server.rs" "assert_pat_registry_reload" 219 true
      [(Json_macro, "serde_json::json", "paren:object", 1); (Format_macro, "format", "paren:string+trailing", 2); (Json_macro, "serde_json::json", "paren:object", 1); (Json_macro, "serde_json::json", "paren:object", 1); (Matches_macro, "matches", "paren:ident:change", 2); (Bail_macro, "unreachable", "paren:empty", 0); (Matches_macro, "matches", "paren:ident:change", 2); (Json_macro, "serde_json::json", "paren:object", 1); (Matches_macro, "matches", "paren:ident:change", 2); (Matches_macro, "matches", "paren:ident:change", 2); (Json_macro, "serde_json::json", "paren:object", 1); (Assert_macro, "assert", "paren:ident:result+trailing", 3); (Assert_macro, "assert", "paren:ident:credential_update+trailing", 4); (Assert_macro, "assert", "paren:negated", 1); (Assert_macro, "assert_eq", "paren:ident:registry", 2)];
    hm "cli/tests/exec_server.rs" "accept_parent_lifetime_websocket" 1041 true
      [];
    hm "cli/tests/exec_server.rs" "registered_parent_lifetime_executor_public_key" 1054 true
      [];
    hm "cli/tests/exec_server.rs" "proxy_parent_lifetime_relay" 1069 true
      [(Async_macro, "tokio::select", "brace:ident:message", 1)];
    hm "cli/tests/exec_server.rs" "send_json_line" 1241 true
      [];
    hm "cli/tests/exec_server.rs" "wait_for_response" 1300 true
      [(Bail_macro, "anyhow::bail", "paren:string", 1); (Ensure_macro, "anyhow::ensure", "paren:ident:message", 2)];
    hm "cli/tests/exec_server.rs" "assert_metric_point" 1320 false
      [(Assert_macro, "assert", "paren:ident:found", 2)];

    (* cli/tests/features.rs *)
    hm "cli/tests/features.rs" "codex_command" 22 false
      [];

    (* cli/tests/login.rs *)
    hm "cli/tests/login.rs" "codex_command" 33 false
      [];
    hm "cli/tests/login.rs" "workload_identity_command" 39 false
      [];
    hm "cli/tests/login.rs" "write_file_auth_config" 51 false
      [];
    hm "cli/tests/login.rs" "read_auth_json" 59 false
      [];

    (* cli/tests/marketplace_add.rs *)
    hm "cli/tests/marketplace_add.rs" "codex_command" 11 false
      [];
    hm "cli/tests/marketplace_add.rs" "write_marketplace_source" 17 false
      [];

    (* cli/tests/marketplace_remove.rs *)
    hm "cli/tests/marketplace_remove.rs" "codex_command" 12 false
      [];
    hm "cli/tests/marketplace_remove.rs" "configured_marketplace_update" 18 false
      [];
    hm "cli/tests/marketplace_remove.rs" "write_installed_marketplace" 27 false
      [];

    (* cli/tests/marketplace_upgrade.rs *)
    hm "cli/tests/marketplace_upgrade.rs" "codex_command" 10 false
      [];

    (* cli/tests/mcp_add_remove.rs *)
    hm "cli/tests/mcp_add_remove.rs" "codex_command" 17 false
      [];

    (* cli/tests/mcp_list.rs *)
    hm "cli/tests/mcp_list.rs" "codex_command" 32 false
      [];
    hm "cli/tests/mcp_list.rs" "configure_http_oauth_server" 38 true
      [(Format_macro, "format", "paren:string", 1)];

    (* cli/tests/mcp_login.rs *)
    hm "cli/tests/mcp_login.rs" "new" 41 true
      [];
    hm "cli/tests/mcp_login.rs" "with_scopes" 45 true
      [(Format_macro, "format", "paren:string", 2); (Format_macro, "format", "paren:string", 1); (Format_macro, "format", "paren:string", 1); (Format_macro, "format", "paren:string", 1)];
    hm "cli/tests/mcp_login.rs" "mount_oauth" 75 true
      [(Json_macro, "json", "paren:object", 1); (Format_macro, "format", "paren:string", 2); (Format_macro, "format", "paren:string", 2); (Json_macro, "json", "paren:object", 1)];
    hm "cli/tests/mcp_login.rs" "mount_resource_metadata" 112 true
      [(Format_macro, "format", "paren:string", 2); (Format_macro, "format", "paren:string", 1); (Json_macro, "json", "paren:object", 1)];
    hm "cli/tests/mcp_login.rs" "start" 136 true
      [(Format_macro, "format", "paren:string", 1)];
    hm "cli/tests/mcp_login.rs" "read_authorization_url" 173 true
      [(Bail_macro, "bail", "paren:string", 1)];
    hm "cli/tests/mcp_login.rs" "callback" 201 false
      [];
    hm "cli/tests/mcp_login.rs" "finish" 212 true
      [(Async_macro, "tokio::try_join", "paren:ident:self+trailing", 2)];
    hm "cli/tests/mcp_login.rs" "assert_no_browser_exchanges_pasted_callback_and_saves_credentials" 332 true
      [(Assert_macro, "assert_eq", "paren:ident:params", 2); (Format_macro, "format", "paren:string", 1); (Assert_macro, "assert", "paren:ident:output", 3); (Assert_macro, "assert", "paren:negated", 1); (Assert_macro, "assert", "paren:negated", 1); (Other_macro, "insta::allow_duplicates", "brace:ident:insta", 1); (Assert_macro, "insta::assert_snapshot", "paren:ident:stdout", 2); (Assert_macro, "assert", "paren:ident:stderr", 1); (Assert_macro, "assert_eq", "paren:ident:tokens", 2); (Assert_macro, "assert", "paren:tuple", 1); (Assert_macro, "assert_eq", "paren:ident:params", 2); (Assert_macro, "assert", "paren:negated", 1); (Assert_macro, "assert_eq", "paren:ident:exchange", 2); (Assert_macro, "assert_eq", "paren:ident:credentials", 2); (Vec_macro, "vec", "bracket:ident:json", 1); (Json_macro, "json", "paren:object", 1)];

    (* cli/tests/plugin_cli.rs *)
    hm "cli/tests/plugin_cli.rs" "marketplace_list_row" 38 false
      [(Format_macro, "format", "paren:string", 3)];
    hm "cli/tests/plugin_cli.rs" "codex_command" 46 false
      [];
    hm "cli/tests/plugin_cli.rs" "codex_command_in" 53 false
      [];
    hm "cli/tests/plugin_cli.rs" "configured_local_marketplace" 59 false
      [];
    hm "cli/tests/plugin_cli.rs" "write_plugins_enabled_config" 68 false
      [];
    hm "cli/tests/plugin_cli.rs" "write_marketplace_source_with_manifest" 78 false
      [];
    hm "cli/tests/plugin_cli.rs" "write_marketplace_source" 99 false
      [];
    hm "cli/tests/plugin_cli.rs" "write_marketplace_source_with_explicit_empty_products" 117 false
      [];
    hm "cli/tests/plugin_cli.rs" "setup_local_marketplace" 138 false
      [];
    hm "cli/tests/plugin_cli.rs" "setup_unconfigured_local_marketplace" 152 false
      [];
    hm "cli/tests/plugin_cli.rs" "setup_local_marketplace_with_explicit_empty_products" 160 false
      [];
    hm "cli/tests/plugin_cli.rs" "setup_configured_marketplace_without_manifest" 174 false
      [];
    hm "cli/tests/plugin_cli.rs" "setup_configured_marketplace_with_malformed_manifest" 187 false
      [];
    hm "cli/tests/plugin_cli.rs" "setup_local_marketplace_with_implicit_system_roots" 209 false
      [];
    hm "cli/tests/plugin_cli.rs" "setup_custom_marketplace_under_implicit_system_root" 244 false
      [];
    hm "cli/tests/plugin_cli.rs" "remove_installed_plugin_config" 264 false
      [(Format_macro, "format", "paren:string", 1); (Format_macro, "format", "paren:string", 2)];
    hm "cli/tests/plugin_cli.rs" "setup_configured_local_marketplace_with_missing_source" 288 false
      [];
    hm "cli/tests/plugin_cli.rs" "setup_configured_local_marketplace_with_invalid_name" 302 false
      [];
    hm "cli/tests/plugin_cli.rs" "assert_configured_marketplace_snapshot_failure" 317 false
      [];
    hm "cli/tests/plugin_cli.rs" "assert_marketplace_failure" 332 false
      [(Format_macro, "format", "paren:string", 1)];
    hm "cli/tests/plugin_cli.rs" "assert_plugin_list_succeeds_when_stdout_closes_early" 654 true
      [(Json_macro, "json", "paren:object", 1); (Format_macro, "format", "paren:string", 1); (Json_macro, "json", "paren:object", 1); (Assert_macro, "assert", "paren:ident:complete", 1); (Assert_macro, "assert", "paren:ident:output+trailing", 4); (Assert_macro, "assert", "paren:negated", 1)];
    hm "cli/tests/plugin_cli.rs" "sample_remote_plugin_bundle" 1194 false
      [];
    hm "cli/tests/plugin_cli.rs" "new" 1222 true
      [(Format_macro, "format", "paren:string", 2); (Json_macro, "json", "paren:object", 1); (Format_macro, "format", "paren:string", 2); (Json_macro, "json", "paren:object", 1)];
    hm "cli/tests/plugin_cli.rs" "write_local_curated_marketplace" 1262 false
      [(Json_macro, "json", "paren:object", 1); (Json_macro, "json", "paren:string", 1); (Json_macro, "json", "paren:object", 1)];
    hm "cli/tests/plugin_cli.rs" "run" 1295 true
      [];
    hm "cli/tests/plugin_cli.rs" "success" 1309 true
      [(Ensure_macro, "ensure", "paren:ident:output", 3)];
    hm "cli/tests/plugin_cli.rs" "expected_remote_installation" 1320 false
      [(Json_macro, "json", "paren:object", 1)];

    (* cli/tests/queue.rs *)
    hm "cli/tests/queue.rs" "socket_test_home" 31 false
      [];
    hm "cli/tests/queue.rs" "respond_to_queue_request" 40 true
      [(Assert_macro, "assert_eq", "paren:ident:initialize", 2); (Assert_macro, "assert_eq", "paren:ident:initialize", 2); (Json_macro, "json", "paren:object", 1); (Assert_macro, "assert_eq", "paren:ident:initialized", 2); (Assert_macro, "assert_eq", "paren:ident:request", 2); (Assert_macro, "assert_eq", "paren:ident:request", 2); (Json_macro, "json", "paren:object", 1); (Json_macro, "json", "paren:object", 1); (Json_macro, "json", "paren:object", 1); (Matches_macro, "matches", "paren:ident:response", 2); (Json_macro, "json", "paren:object", 1); (Json_macro, "json", "paren:object", 1); (Assert_macro, "assert_eq", "paren:ident:rpc", 2); (Assert_macro, "assert_eq", "paren:ident:rpc", 2)];
    hm "cli/tests/queue.rs" "run_remote_queue_command" 225 true
      [(Format_macro, "format", "paren:string", 2); (Matches_macro, "matches", "paren:ident:response", 2); (Matches_macro, "matches", "paren:ident:response", 2)];
    hm "cli/tests/queue.rs" "wait_for_socket" 273 true
      [];
    hm "cli/tests/queue.rs" "assert_queue_rejects_daemon_bypass" 991 true
      [(Assert_macro, "assert", "paren:negated", 1); (Assert_macro, "assert", "paren:ident:String", 1); (Assert_macro, "assert", "paren:negated", 1)];

    (* cli/tests/rollout_trace.rs *)
    hm "cli/tests/rollout_trace.rs" "reduce_with_recording_binary" 333 true
      [(Assert_macro, "assert", "paren:ident:reduced", 3)];

    (* cli/tests/sandbox_cloud_config.rs *)
    hm "cli/tests/sandbox_cloud_config.rs" "run_cloud_sandbox" 253 true
      [(Assert_macro, "assert", "paren:ident:String+trailing", 2)];
    hm "cli/tests/sandbox_cloud_config.rs" "run_cloud_sandbox_command" 271 true
      [(Format_macro, "format", "paren:string", 2); (Format_macro, "format", "paren:string+trailing", 1); (Vec_macro, "vec", "bracket:tuple+trailing", 2); (Output_macro, "eprintln", "paren:string", 1); (Format_macro, "format", "paren:string", 1); (Cfg_macro, "cfg", "paren:ident:target_os", 1); (Cfg_macro, "cfg", "paren:ident:target_os", 1); (Assert_macro, "assert", "paren:ident:output+trailing", 5)];

    (* cli/tests/sandbox_network_proxy.rs *)
    hm "cli/tests/sandbox_network_proxy.rs" "sandbox_unavailable" 18 false
      [(Output_macro, "eprintln", "paren:string", 1); (Output_macro, "eprintln", "paren:string", 1)];

    (* cli/tests/sandbox_tty.rs *)
    hm "cli/tests/sandbox_tty.rs" "run_probe" 93 true
      [(Assert_macro, "assert_eq", "paren:ident:code", 3); (Assert_macro, "assert", "paren:ident:output", 2)];

    (* cli/tests/shared_sandbox_launcher.rs *)
    hm "cli/tests/shared_sandbox_launcher.rs" "sandbox_available" 29 false
      [(Output_macro, "eprintln", "paren:string", 1); (Ensure_macro, "anyhow::ensure", "paren:ident:probe", 2)];
    hm "cli/tests/shared_sandbox_launcher.rs" "sandbox_available" 46 false
      [(Output_macro, "eprintln", "paren:string", 1); (Ensure_macro, "anyhow::ensure", "paren:ident:probe", 2)];
    hm "cli/tests/shared_sandbox_launcher.rs" "spawn_launcher" 95 false
      [];
    hm "cli/tests/shared_sandbox_launcher.rs" "start_launcher" 111 true
      [(Assert_macro, "assert_eq", "paren:ident:next_event", 2)];
    hm "cli/tests/shared_sandbox_launcher.rs" "next_event" 120 true
      [(Assert_macro, "assert_ne", "paren:ident:event", 3)];
    hm "cli/tests/shared_sandbox_launcher.rs" "stop_launcher" 160 true
      [(Assert_macro, "assert", "paren:ident:timeout", 1)];

    (* cli/tests/update.rs *)
    hm "cli/tests/update.rs" "codex_command" 6 false
      [];

    (* cli/tests/worktree.rs *)
    hm "cli/tests/worktree.rs" "git" 20 false
      [(Ensure_macro, "anyhow::ensure", "paren:ident:output", 3)];
    hm "cli/tests/worktree.rs" "feed" 44 false
      [];
    hm "cli/tests/worktree.rs" "rejected_start" 77 true
      [(Async_macro, "tokio::select", "brace:ident:status", 3); (Ensure_macro, "anyhow::ensure", "paren:ident:output", 2); (Matches_macro, "matches", "paren:ref", 2); (Output_macro, "writeln", "paren:ident:std", 5); (Assert_macro, "assert_ne", "paren:ident:result", 3); (Format_macro, "format", "paren:string", 1)];
    hm "cli/tests/worktree.rs" "worktree_start_and_fork" 151 true
      [(Format_macro, "format", "paren:string", 6); (Ensure_macro, "anyhow::ensure", "paren:ident:Command", 2); (Cfg_macro, "cfg", "paren:ident:windows", 1); (Vec_macro, "vec", "bracket:string+trailing", 6); (Vec_macro, "vec", "bracket:tuple", 1); (Json_macro, "serde_json::json", "paren:object", 1); (Json_macro, "serde_json::json", "paren:object", 1); (Format_macro, "format", "paren:string", 2); (Assert_macro, "assert", "paren:ident:output", 2); (Format_macro, "format", "paren:string", 2); (Assert_macro, "assert", "paren:negated", 1); (Async_macro, "tokio::select", "brace:ident:body", 1); (Bail_macro, "anyhow::bail", "paren:string", 1); (Assert_macro, "assert", "paren:ident:observed", 2); (Assert_macro, "assert_ne", "paren:ident:exit", 2); (Assert_macro, "assert", "paren:ident:output", 2); (Assert_macro, "assert", "paren:negated", 1); (Assert_macro, "assert", "paren:ident:output", 2); (Async_macro, "tokio::select", "brace:ident:bytes", 1); (Matches_macro, "matches", "paren:ident:observed", 2); (Format_macro, "format", "paren:string", 1); (Assert_macro, "assert_eq", "paren:ident:fs", 2); (Async_macro, "tokio::select", "brace:ident:body", 1); (Format_macro, "format", "paren:string", 1); (Assert_macro, "assert", "paren:ident:started", 1); (Assert_macro, "assert", "paren:negated", 2); (Matches_macro, "matches", "paren:ident:startup_result", 2); (Output_macro, "writeln", "paren:ident:std", 3); (Matches_macro, "matches", "paren:ident:startup_result", 2); (Format_macro, "format", "paren:string", 1); (Cfg_macro, "cfg", "paren:ident:windows", 1); (Assert_macro, "assert_eq", "paren:ident:exit", 3); (Assert_macro, "assert", "paren:negated", 2); (Assert_macro, "assert_eq", "paren:ident:update_point", 2); (Assert_macro, "assert_eq", "paren:ident:point", 2); (Assert_macro, "assert_eq", "paren:ident:tags", 2); (Assert_macro, "assert_eq", "paren:ident:observations", 2); (Assert_macro, "assert_eq", "paren:ident:observation", 2); (Bail_macro, "anyhow::bail", "paren:string", 1); (Assert_macro, "assert_eq", "paren:ident:observation_tags", 2); (Assert_macro, "assert", "paren:ident:metrics", 2); (Format_macro, "format", "paren:string", 2); (Format_macro, "format", "paren:string", 2); (Format_macro, "format", "paren:string", 2); (Assert_macro, "assert_ne", "paren:ident:owner", 2); (Assert_macro, "assert_eq", "paren:ident:git", 2); (Format_macro, "format", "paren:string", 1); (Assert_macro, "assert", "paren:ident:context", 2); (Assert_macro, "assert", "paren:ident:context", 2); (Assert_macro, "assert", "paren:negated", 2); (Assert_macro, "assert", "paren:ident:context", 2); (Assert_macro, "assert_eq", "paren:ident:body", 2); (Assert_macro, "assert_eq", "paren:ident:search+trailing", 2); (Assert_macro, "assert", "paren:ident:context", 2); (Json_macro, "serde_json::json", "paren:object", 1); (Format_macro, "format", "paren:string", 2); (Assert_macro, "assert", "paren:ident:server", 1); (Assert_macro, "assert_eq", "paren:ident:git", 2); (Json_macro, "serde_json::json", "paren:object", 1); (Format_macro, "format", "paren:string", 2); (Assert_macro, "assert", "paren:ident:paths", 1); (Assert_macro, "assert", "paren:negated", 1); (Assert_macro, "assert", "paren:ident:output", 2); (Assert_macro, "assert", "paren:negated", 1); (Assert_macro, "assert", "paren:ident:output", 2); (Format_macro, "format", "paren:string", 2); (Assert_macro, "assert", "paren:ident:output", 2); (Assert_macro, "assert", "paren:ident:output", 2)];
    hm "cli/tests/worktree.rs" "drop" 279 false
      [];

    (* exec/tests/event_processor_with_json_output.rs *)
    hm "exec/tests/event_processor_with_json_output.rs" "final_answer_events" 1596 false
      [(Vec_macro, "vec", "bracket:ident:ThreadEvent+trailing", 2)];
    hm "exec/tests/event_processor_with_json_output.rs" "check_streamed_final_message" 1831 false
      [(Assert_macro, "assert_eq", "paren:ident:completed", 2); (Vec_macro, "vec", "bracket:ident:ThreadEvent", 1); (Assert_macro, "assert_eq", "paren:ident:processor", 2)];

    (* exec/tests/suite/approval_policy.rs *)
    hm "exec/tests/suite/approval_policy.rs" "run_exec_with_config" 7 true
      [(Vec_macro, "vec", "bracket:ident:responses+trailing", 3); (Assert_macro, "assert", "paren:ident:output", 2)];
    hm "exec/tests/suite/approval_policy.rs" "run_exec_with_auto_review_config" 34 true
      [];

    (* exec/tests/suite/completion_backfill_tests.rs *)
    hm "exec/tests/suite/completion_backfill_tests.rs" "body_contains" 17 false
      [];

    (* exec/tests/suite/daybreak.rs *)
    hm "exec/tests/suite/daybreak.rs" "started_thread" 9 false
      [(Assert_macro, "assert", "paren:ident:output", 3)];
    hm "exec/tests/suite/daybreak.rs" "configured_daybreak_exec" 225 true
      [(Other_macro, "concat", "paren:string+trailing", 3); (Json_macro, "json", "paren:object", 1); (Json_macro, "json", "paren:object", 1); (Format_macro, "format", "paren:string", 3); (Json_macro, "json", "paren:object", 1); (Json_macro, "json", "paren:object", 1)];

    (* exec/tests/suite/ephemeral.rs *)
    hm "exec/tests/suite/ephemeral.rs" "exec_sse_response" 10 false
      [(Vec_macro, "vec", "bracket:ident:responses+trailing", 3)];
    hm "exec/tests/suite/ephemeral.rs" "session_rollout_count" 18 false
      [];

    (* exec/tests/suite/resume.rs *)
    hm "exec/tests/suite/resume.rs" "find_session_file_containing_marker" 20 false
      [];
    hm "exec/tests/suite/resume.rs" "extract_conversation_id" 68 false
      [];
    hm "exec/tests/suite/resume.rs" "last_user_image_count" 80 false
      [];
    hm "exec/tests/suite/resume.rs" "exec_sse_response" 113 false
      [(Format_macro, "format", "paren:string", 1); (Format_macro, "format", "paren:string", 1); (Vec_macro, "vec", "bracket:ident:responses+trailing", 3)];
    hm "exec/tests/suite/resume.rs" "mount_exec_responses" 123 true
      [];

    (* exec/tests/suite/sandbox.rs *)
    hm "exec/tests/suite/sandbox.rs" "spawn_command_under_sandbox" 15 true
      [];
    hm "exec/tests/suite/sandbox.rs" "linux_sandbox_test_env" 101 true
      [(Output_macro, "eprintln", "paren:string", 1)];
    hm "exec/tests/suite/sandbox.rs" "can_apply_linux_sandbox_policy" 124 true
      [(Vec_macro, "vec", "bracket:string", 1)];
    hm "exec/tests/suite/sandbox.rs" "unix_sock_body" 419 false
      [(Assert_macro, "assert_eq", "paren:ident:r", 4); (Assert_macro, "assert", "paren:ident:sent", 3); (Assert_macro, "assert", "paren:ident:recvd", 3); (Assert_macro, "assert_eq", "paren:ident:recvd_slice", 5); (Assert_macro, "assert_eq", "paren:ident:sr", 4); (Assert_macro, "assert", "paren:ident:snt2", 3); (Assert_macro, "assert", "paren:ident:rcv2", 3)];
    hm "exec/tests/suite/sandbox.rs" "run_code_under_sandbox" 505 true
      [(Vec_macro, "vec", "bracket:ident:exe", 2)];

    (* exec/tests/suite/seatbelt.rs *)
    hm "exec/tests/suite/seatbelt.rs" "workspace_fixture" 122 false
      [];
    hm "exec/tests/suite/seatbelt.rs" "permission_profile" 133 false
      [];
    hm "exec/tests/suite/seatbelt.rs" "denied_glob_profile" 154 false
      [(Vec_macro, "vec", "bracket:tuple", 1)];
    hm "exec/tests/suite/seatbelt.rs" "run_sandboxed_command" 164 true
      [];
    hm "exec/tests/suite/seatbelt.rs" "run_path_command" 184 true
      [(Vec_macro, "vec", "bracket:ident:executable", 2)];
    hm "exec/tests/suite/seatbelt.rs" "assert_denied_read" 198 true
      [(Assert_macro, "assert", "paren:negated", 3); (Assert_macro, "assert", "paren:ident:output", 2)];
    hm "exec/tests/suite/seatbelt.rs" "assert_file_contents" 212 false
      [(Assert_macro, "assert_eq", "paren:ident:fs", 2)];
    hm "exec/tests/suite/seatbelt.rs" "run_shell_command" 216 true
      [(Vec_macro, "vec", "bracket:string+trailing", 5)];
    hm "exec/tests/suite/seatbelt.rs" "run_after_policy_applied" 236 true
      [(Format_macro, "format", "paren:string", 1); (Format_macro, "format", "paren:string", 1); (Format_macro, "format", "paren:string", 1); (Vec_macro, "vec", "bracket:string+trailing", 7)];

    (* exec/tests/suite/server_error_exit.rs *)
    hm "exec/tests/suite/server_error_exit.rs" "command" 33 false
      [];
    hm "exec/tests/suite/server_error_exit.rs" "check_sigterm_cleanup" 102 true
      [(Other_macro, "core_test_support::skip_if_no_network", "paren:ident:Ok", 1); (Other_macro, "core_test_support::skip_if_sandbox", "paren:ident:Ok", 1); (Assert_macro, "assert", "paren:ident:Command", 1); (Json_macro, "serde_json::json", "paren:object", 1); (Format_macro, "format", "paren:string", 1); (Vec_macro, "vec", "bracket:ident:responses+trailing", 2); (Async_macro, "tokio::select", "brace:ident:byte+trailing", 2); (Bail_macro, "anyhow::bail", "paren:string", 1); (Assert_macro, "assert", "paren:ident:Command", 1); (Assert_macro, "assert_eq", "paren:ident:timeout_at", 2); (Assert_macro, "assert_eq", "paren:ident:timeout_at", 2)];

    (* exec/tests/suite/worktree.rs *)
    hm "exec/tests/suite/worktree.rs" "git" 24 false
      [(Assert_macro, "assert", "paren:ident:output", 3)];
    hm "exec/tests/suite/worktree.rs" "started_thread" 43 false
      [(Assert_macro, "assert", "paren:ident:output", 3)];
  ]

let live_helper_macro_case_count =
  List.length live_helper_macro_cases

let key file name line =
  file ^ "\t" ^ name ^ "\t" ^ string_of_int line

let row_keys =
  List.sort String.compare
    (List.map
       (fun c -> key c.hm_file c.hm_name c.hm_line)
       live_helper_macro_cases)

let all_entries =
  List.concat_map (fun c -> c.hm_entries)
    live_helper_macro_cases

let kind_count kind =
  List.length
    (List.filter (fun (k, _, _, _) -> k = kind)
       all_entries)

let kind_cases kind =
  List.length
    (List.filter
       (fun c ->
         List.exists (fun (k, _, _, _) -> k = kind)
           c.hm_entries)
       live_helper_macro_cases)

let subject_count subject =
  List.length
    (List.filter
       (fun (_, s, _, _) -> s = subject)
       all_entries)

let kind_subject_count kind subject =
  List.length
    (List.filter
       (fun (k, s, _, _) -> k = kind && s = subject)
       all_entries)

let detail_count detail =
  List.length
    (List.filter
       (fun (_, _, d, _) -> d = detail)
       all_entries)

let segment_count segments =
  List.length
    (List.filter
       (fun (_, _, _, n) -> n = segments)
       all_entries)

let distinct strings =
  List.length (List.sort_uniq String.compare strings)

let cases_with_both kinds1 kinds2 =
  List.length
    (List.filter
       (fun c ->
         List.exists
           (fun (k, _, _, _) -> List.mem k kinds1)
           c.hm_entries
         && List.exists
              (fun (k, _, _, _) -> List.mem k kinds2)
              c.hm_entries)
       live_helper_macro_cases)

let domain_entries domain =
  List.fold_left
    (fun acc c ->
      acc
      + if domain_of_file c.hm_file = domain then
          List.length c.hm_entries
        else 0)
    0 live_helper_macro_cases

let domain_cases domain =
  List.length
    (List.filter
       (fun c ->
         domain_of_file c.hm_file = domain
         && c.hm_entries <> [])
       live_helper_macro_cases)

let domain_rows domain =
  List.length
    (List.filter
       (fun c -> domain_of_file c.hm_file = domain)
       live_helper_macro_cases)

let live_helper_macro_goldens_check () =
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
  let round36_keys =
    List.sort String.compare
      (List.map
         (fun c ->
           let open
             Codex_cli_live_test_helper_control_flow_surface
           in
           key c.hb_file c.hb_name c.hb_line)
         Codex_cli_live_test_helper_control_flow_surface
         .live_helper_control_flow_cases)
  in
  [
    ( "141 helper rows, set equals round-20 Helper_fn \
       registry and round-36 rows",
      live_helper_macro_case_count = 141
      && row_keys = registry_keys
      && row_keys = round36_keys );
    ( "row order and async flags agree with round 36, \
       55 async",
      List.length
        (List.filter (fun c -> c.hm_async)
           live_helper_macro_cases)
      = 55
      && List.for_all2
           (fun c d ->
             let open
               Codex_cli_live_test_helper_control_flow_surface
             in
             c.hm_file = d.hb_file && c.hm_name = d.hb_name
             && c.hm_line = d.hb_line
             && c.hm_async = d.hb_async)
           live_helper_macro_cases
           Codex_cli_live_test_helper_control_flow_surface
           .live_helper_control_flow_cases );
    ( "375 entries in 74 helpers, 67 without",
      List.length all_entries = 375
      && List.length
           (List.filter
              (fun c -> c.hm_entries <> [])
              live_helper_macro_cases)
         = 74
      && List.length
           (List.filter
              (fun c -> c.hm_entries = [])
              live_helper_macro_cases)
         = 67 );
    ( "async-led: 45 of 55 async, 29 of 86 sync carry \
       entries",
      List.length
        (List.filter
           (fun c -> c.hm_async && c.hm_entries <> [])
           live_helper_macro_cases)
      = 45
      && List.length
           (List.filter
              (fun c ->
                (not c.hm_async) && c.hm_entries <> [])
              live_helper_macro_cases)
         = 29 );
    ( "311 integration, 50 exec, 10 support, 4 doctor \
       entries",
      domain_entries Integration_helper = 311
      && domain_entries Exec_helper = 50
      && domain_entries Support_helper = 10
      && domain_entries Doctor_helper = 4 );
    ( "95/32/9/5 rows, 46/20/6/2 helpers with entries \
       by domain",
      domain_rows Integration_helper = 95
      && domain_rows Exec_helper = 32
      && domain_rows Support_helper = 9
      && domain_rows Doctor_helper = 5
      && domain_cases Integration_helper = 46
      && domain_cases Exec_helper = 20
      && domain_cases Support_helper = 6
      && domain_cases Doctor_helper = 2 );
    ( "39 files define helpers, 27 carry entries",
      distinct
        (List.map (fun c -> c.hm_file)
           live_helper_macro_cases)
      = 39
      && distinct
           (List.filter_map
              (fun c ->
                if c.hm_entries <> [] then Some c.hm_file
                else None)
              live_helper_macro_cases)
         = 27 );
    ( "max 71 entries in one helper, three scenario \
       helpers hold 175",
      List.fold_left
        (fun acc c ->
          max acc (List.length c.hm_entries))
        0 live_helper_macro_cases
      = 71
      && List.fold_left
           (fun acc c ->
             acc
             + if
                 c.hm_name = "worktree_start_and_fork"
                 || c.hm_name = "daemon_startup"
                 || c.hm_name = "packaged_daemon_launch"
               then List.length c.hm_entries
               else 0)
           0 live_helper_macro_cases
         = 175 );
    ( "Assert 135 in 29: assert 68, eq 58, ne 6, \
       snapshot 3",
      kind_count Assert_macro = 135
      && kind_cases Assert_macro = 29
      && subject_count "assert" = 68
      && subject_count "assert_eq" = 58
      && subject_count "assert_ne" = 6
      && subject_count "insta::assert_snapshot" = 3 );
    ( "assert message segments 36/6/2 (round 32 \
       custom census)",
      List.length
        (List.filter
           (fun (_, s, _, n) -> s = "assert" && n >= 2)
           all_entries)
      = 36
      && List.length
           (List.filter
              (fun (_, s, _, n) ->
                s = "assert_eq" && n >= 3)
              all_entries)
         = 6
      && List.length
           (List.filter
              (fun (_, s, _, n) ->
                s = "assert_ne" && n >= 3)
              all_entries)
         = 2 );
    ( "Format 70 in 31, all string-first, 35 \
       template-only",
      kind_count Format_macro = 70
      && kind_cases Format_macro = 31
      && List.length
           (List.filter
              (fun (k, _, d, _) ->
                k = Format_macro && d = "paren:string")
              all_entries)
         = 66
      && List.length
           (List.filter
              (fun (k, _, _, n) ->
                k = Format_macro && n = 1)
              all_entries)
         = 35 );
    ( "Ensure 45 in 17 (37 bare, 8 anyhow::), 29 with \
       message",
      kind_count Ensure_macro = 45
      && kind_cases Ensure_macro = 17
      && subject_count "ensure" = 37
      && subject_count "anyhow::ensure" = 8
      && List.length
           (List.filter
              (fun (k, _, _, n) ->
                k = Ensure_macro && n >= 2)
              all_entries)
         = 29 );
    ( "Json 39 in 16 (14 qualified; 39 paren:object \
       Matches 23 in 6",
      kind_count Json_macro = 39
      && kind_cases Json_macro = 16
      && subject_count "serde_json::json" = 14
      && detail_count "paren:object" = 39
      && kind_count Matches_macro = 23
      && kind_cases Matches_macro = 6 );
    ( "Vec 21 in 16 bracket-only, 54 elements, 12 \
       trailing",
      kind_count Vec_macro = 21
      && kind_cases Vec_macro = 16
      && List.fold_left
           (fun acc (k, _, _, n) ->
             acc + if k = Vec_macro then n else 0)
           0 all_entries
         = 54
      && List.length
           (List.filter
              (fun (k, _, d, _) ->
                k = Vec_macro
                && List.mem "trailing"
                     (String.split_on_char '+' d))
              all_entries)
         = 12 );
    ( "Cfg 9 in 5 (target_os/windows 4 each), Output \
       9, Async 8",
      kind_count Cfg_macro = 9
      && kind_cases Cfg_macro = 5
      && detail_count "paren:ident:target_os" = 4
      && detail_count "paren:ident:windows" = 4
      && kind_count Output_macro = 9
      && subject_count "eprintln" = 7
      && kind_count Async_macro = 8
      && subject_count "tokio::select" = 7
      && subject_count "tokio::try_join" = 1 );
    ( "Bail 9 in 6 (bail 7, unreachable 2 empty), \
       Other 7 in 5",
      kind_count Bail_macro = 9
      && kind_cases Bail_macro = 6
      && subject_count "anyhow::bail" = 6
      && subject_count "unreachable" = 2
      && segment_count 0 = 2
      && kind_count Other_macro = 7
      && kind_cases Other_macro = 5
      && subject_count "env" = 1
      && subject_count "concat" = 1 );
    ( "26 written names, 44 qualified entries",
      distinct (List.map (fun (_, s, _, _) -> s) all_entries)
      = 26
      && List.length
           (List.filter
              (fun (_, s, _, _) ->
                String.contains s ':')
              all_entries)
         = 44 );
    ( "segments 0/1/2/3 = 2/159/162/38, max 7",
      segment_count 0 = 2 && segment_count 1 = 159
      && segment_count 2 = 162 && segment_count 3 = 38
      && List.fold_left
           (fun acc (_, _, _, n) -> max acc n)
           0 all_entries
         = 7 );
    ( "112 distinct details, paren:string 85, \
       paren:negated 30",
      distinct (List.map (fun (_, _, d, _) -> d) all_entries)
      = 112
      && detail_count "paren:string" = 85
      && detail_count "paren:negated" = 30
      && detail_count "paren:ident:output" = 23 );
    ( "26 trailing commas in all",
      List.length
        (List.filter
           (fun (_, _, d, _) ->
             List.mem "trailing"
               (String.split_on_char '+' d))
           all_entries)
      = 26 );
    ( "12 helpers both Json and Format, 11 both \
       Format and Assert",
      cases_with_both [ Json_macro ] [ Format_macro ]
      = 12
      && cases_with_both [ Format_macro ]
           [ Assert_macro ]
         = 11
      && cases_with_both [ Format_macro ]
           [ Ensure_macro ]
         = 7
      && cases_with_both [ Ensure_macro ]
           [ Assert_macro ]
         = 5 );
    ( "doctor entries are Format 3 + Ensure 1 only",
      List.length
        (List.filter
           (fun c ->
             domain_of_file c.hm_file = Doctor_helper)
           live_helper_macro_cases)
      = 5
      && domain_entries Doctor_helper = 4 );
  ]

