(* Cli completeness deepening round 81: live-test
   helper definition-context spine surface
   (2026-12-26; upstream 52baeae).

   Remaining untranscribed cli surface was 0; rounds
   20/22/24/26-80 transcribed the helper definitions,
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
   arithmetic/residual-glyph, string-literal,
   format-placeholder, identifier-vocabulary,
   punctuation-vocabulary, usage/reachability and
   signature surfaces, but no round registered where
   each helper is defined: the enclosing item chain
   (free fn, impl block, trait impl, or nested inside
   another fn) and the body span/depth profile of the
   definition itself were never one spine (round 80
   kept the receiver form, which does not name the
   enclosing type, and no round kept the definition
   end line).  This module transcribes that surface
   1:1 per helper, enclosing chain outermost first
   then span and depth, over all 67 live-test .rs
   files (string/comment/raw-string/char aware; row
   set and order equal the round-80 signature rows
   exactly, 141 helpers, 55 async).  The registered
   spine: 425 entries -- Free_context 112,
   Impl_context 26, Trait_impl_context 3 (all Drop),
   Nested_fn_context 2, Span_lines 141,
   Max_brace_depth 141.  No helper is enclosed by a
   mod or a trait definition.  29 helpers sit in an
   impl/trait-impl (13 async) against 112 free (42
   async); the two nested helpers are both Drop impls
   defined inside a test-case fn
   (winget_package_starts_and_reselects_daemon,
   worktree_start_and_fork).  Nine enclosing types:
   Fixture 7, TestDaemon and CloudManagedConfigFixture
   5, RemoteMarketplaceFixture 4, StopDaemon,
   RemoteExecFixture and Login 2, TerminalQueries and
   BlockedPipe 1, across 9 files.  Async 165 entries,
   sync 260; domains integration 287/95, exec 96/32,
   support 27/9, doctor 15/5.  Definition spans total
   4,967 lines; buckets 1-5:20, 6-10:27, 11-20:46,
   21-50:32, 51-100:11, over 100:5, widest
   worktree_start_and_fork 918 then daemon_startup
   736.  Signature occupies one line in 109 helpers.
   Max brace depth in body: 1 x79, 2 x27, 3 x14,
   4 x16, 5 x1, 6 x2, 9 x1, 10 x1; 55 blank lines
   inside definitions.  Entries per helper: 139
   three, 2 four (the nested Drop impls).

   The kind is the context/metric slot, the subject
   the enclosing type/fn or helper name (span/depth
   for the metrics), the detail the trait for a
   trait impl, the start-end lines for span, or
   blank:<n> for depth; the first int is the chain
   position, span lines or max depth, the second
   the brace depth at the fn keyword, signature
   lines or blank lines.  Goldens cross-check the
   row set against the round-80 signature rows and
   pin every kind, domain and async count, the
   enclosing-type vocabulary and the span/depth
   profile.  Nothing here runs a test; live replay
   of the 424 stays with the differential loop.

   Reuse: ococ has no codex live-test surface;
   nothing carried verbatim per lion criterion, no
   link to ocaml_opencode_lib.  New-write share:
   100% (helper context data is upstream semantics
   copied 1:1; names and line spans only, no fixture
   values). *)

type helper_context_kind =
  | Free_context
  | Impl_context
  | Trait_impl_context
  | Nested_fn_context
  | Span_lines
  | Max_brace_depth

type helper_context_domain =
  | Doctor_helper
  | Integration_helper
  | Exec_helper
  | Support_helper

type live_helper_context_case = {
  hc_file : string;
  hc_name : string;
  hc_line : int;
  hc_async : bool;
  hc_entries :
    (helper_context_kind * string * string * int * int)
    list;
      (* context/metric slot, subject name, detail,
         chain position or metric value, brace depth
         or secondary metric, in chain order *)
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
  else if
    String.length file >= 5 && String.sub file 0 5 = "exec/"
  then Exec_helper
  else Integration_helper

let live_helper_context_cases =
  [


    (* cli/tests/app_server.rs *)
    hc "cli/tests/app_server.rs" "codex_command" 14 false
      [ (Free_context,"codex_command","-",0,0);
        (Span_lines,"span","14-24",11,1);
        (Max_brace_depth,"depth","blank:0",1,0) ];

    (* cli/tests/app_server_daemon/package.rs *)
    hc "cli/tests/app_server_daemon/package.rs" "packaged_daemon_launch" 21 false
      [ (Free_context,"packaged_daemon_launch","-",0,0);
        (Span_lines,"span","21-204",184,1);
        (Max_brace_depth,"depth","blank:1",4,1) ];

    (* cli/tests/app_server_daemon/support.rs *)
    hc "cli/tests/app_server_daemon/support.rs" "new" 24 false
      [ (Impl_context,"TestDaemon","-",0,1);
        (Span_lines,"span","24-73",50,1);
        (Max_brace_depth,"depth","blank:0",2,0) ];

    (* cli/tests/app_server_daemon/support.rs *)
    hc "cli/tests/app_server_daemon/support.rs" "command" 75 false
      [ (Impl_context,"TestDaemon","-",0,1);
        (Span_lines,"span","75-79",5,1);
        (Max_brace_depth,"depth","blank:0",1,0) ];

    (* cli/tests/app_server_daemon/support.rs *)
    hc "cli/tests/app_server_daemon/support.rs" "lifecycle" 81 false
      [ (Impl_context,"TestDaemon","-",0,1);
        (Span_lines,"span","81-92",12,1);
        (Max_brace_depth,"depth","blank:0",1,0) ];

    (* cli/tests/app_server_daemon/support.rs *)
    hc "cli/tests/app_server_daemon/support.rs" "pid" 94 false
      [ (Impl_context,"TestDaemon","-",0,1);
        (Span_lines,"span","94-100",7,1);
        (Max_brace_depth,"depth","blank:0",1,0) ];

    (* cli/tests/app_server_daemon/support.rs *)
    hc "cli/tests/app_server_daemon/support.rs" "drop" 104 false
      [ (Trait_impl_context,"TestDaemon","Drop",0,1);
        (Span_lines,"span","104-113",10,1);
        (Max_brace_depth,"depth","blank:0",2,0) ];

    (* cli/tests/app_server_daemon/support.rs *)
    hc "cli/tests/app_server_daemon/support.rs" "signal" 116 false
      [ (Free_context,"signal","-",0,0);
        (Span_lines,"span","116-124",9,1);
        (Max_brace_depth,"depth","blank:0",2,0) ];

    (* cli/tests/app_server_daemon/support.rs *)
    hc "cli/tests/app_server_daemon/support.rs" "wait_for_exit" 126 false
      [ (Free_context,"wait_for_exit","-",0,0);
        (Span_lines,"span","126-140",15,1);
        (Max_brace_depth,"depth","blank:0",3,0) ];

    (* cli/tests/app_server_daemon_windows.rs *)
    hc "cli/tests/app_server_daemon_windows.rs" "drop" 56 false
      [ (Nested_fn_context,"winget_package_starts_and_reselects_daemon","-",0,1);
        (Trait_impl_context,"StopDaemon","Drop",1,2);
        (Span_lines,"span","56-58",3,1);
        (Max_brace_depth,"depth","blank:0",1,0) ];

    (* cli/tests/cloud_config.rs *)
    hc "cli/tests/cloud_config.rs" "for_backend" 59 true
      [ (Impl_context,"CloudManagedConfigFixture","-",0,1);
        (Span_lines,"span","59-103",45,1);
        (Max_brace_depth,"depth","blank:3",2,3) ];

    (* cli/tests/cloud_config.rs *)
    hc "cli/tests/cloud_config.rs" "new" 105 true
      [ (Impl_context,"CloudManagedConfigFixture","-",0,1);
        (Span_lines,"span","105-140",36,1);
        (Max_brace_depth,"depth","blank:1",4,1) ];

    (* cli/tests/cloud_config.rs *)
    hc "cli/tests/cloud_config.rs" "command" 142 false
      [ (Impl_context,"CloudManagedConfigFixture","-",0,1);
        (Span_lines,"span","142-158",17,1);
        (Max_brace_depth,"depth","blank:0",1,0) ];

    (* cli/tests/cloud_config.rs *)
    hc "cli/tests/cloud_config.rs" "output" 160 true
      [ (Impl_context,"CloudManagedConfigFixture","-",0,1);
        (Span_lines,"span","160-171",12,1);
        (Max_brace_depth,"depth","blank:0",1,0) ];

    (* cli/tests/cloud_config.rs *)
    hc "cli/tests/cloud_config.rs" "assert_user_config_unchanged" 173 false
      [ (Impl_context,"CloudManagedConfigFixture","-",0,1);
        (Span_lines,"span","173-179",7,1);
        (Max_brace_depth,"depth","blank:0",1,0) ];

    (* cli/tests/cloud_config.rs *)
    hc "cli/tests/cloud_config.rs" "mock_startup_bundle" 475 true
      [ (Free_context,"mock_startup_bundle","-",0,0);
        (Span_lines,"span","475-491",17,1);
        (Max_brace_depth,"depth","blank:0",4,0) ];

    (* cli/tests/cloud_config.rs *)
    hc "cli/tests/cloud_config.rs" "successful_json" 535 true
      [ (Free_context,"successful_json","-",0,0);
        (Span_lines,"span","535-539",5,1);
        (Max_brace_depth,"depth","blank:0",1,0) ];

    (* cli/tests/cloud_config.rs *)
    hc "cli/tests/cloud_config.rs" "check_registration" 764 true
      [ (Free_context,"check_registration","-",0,0);
        (Span_lines,"span","764-809",46,7);
        (Max_brace_depth,"depth","blank:0",2,0) ];

    (* cli/tests/common/remote_exec.rs *)
    hc "cli/tests/common/remote_exec.rs" "start" 38 true
      [ (Impl_context,"RemoteExecFixture","-",0,1);
        (Span_lines,"span","38-107",70,8);
        (Max_brace_depth,"depth","blank:0",3,0) ];

    (* cli/tests/common/remote_exec.rs *)
    hc "cli/tests/common/remote_exec.rs" "caller_command" 109 false
      [ (Impl_context,"RemoteExecFixture","-",0,1);
        (Span_lines,"span","109-116",8,1);
        (Max_brace_depth,"depth","blank:0",1,0) ];

    (* cli/tests/daemon_startup.rs *)
    hc "cli/tests/daemon_startup.rs" "check_terminal_resume_procfs" 16 false
      [ (Free_context,"check_terminal_resume_procfs","-",0,0);
        (Span_lines,"span","16-45",30,6);
        (Max_brace_depth,"depth","blank:0",2,0) ];

    (* cli/tests/daemon_startup.rs *)
    hc "cli/tests/daemon_startup.rs" "daemon_startup" 241 true
      [ (Free_context,"daemon_startup","-",0,0);
        (Span_lines,"span","241-976",736,1);
        (Max_brace_depth,"depth","blank:1",10,1) ];

    (* cli/tests/debug_clear_memories.rs *)
    hc "cli/tests/debug_clear_memories.rs" "codex_command" 9 false
      [ (Free_context,"codex_command","-",0,0);
        (Span_lines,"span","9-13",5,1);
        (Max_brace_depth,"depth","blank:0",1,0) ];

    (* cli/tests/debug_models.rs *)
    hc "cli/tests/debug_models.rs" "codex_command" 6 false
      [ (Free_context,"codex_command","-",0,0);
        (Span_lines,"span","6-10",5,1);
        (Max_brace_depth,"depth","blank:0",1,0) ];

    (* cli/tests/doctor_enterprise_network.rs *)
    hc "cli/tests/doctor_enterprise_network.rs" "local_provider" 24 true
      [ (Free_context,"local_provider","-",0,0);
        (Span_lines,"span","24-44",21,1);
        (Max_brace_depth,"depth","blank:0",2,0) ];

    (* cli/tests/doctor_enterprise_network.rs *)
    hc "cli/tests/doctor_enterprise_network.rs" "local_command" 46 false
      [ (Free_context,"local_command","-",0,0);
        (Span_lines,"span","46-73",28,1);
        (Max_brace_depth,"depth","blank:0",2,0) ];

    (* cli/tests/doctor_enterprise_network.rs *)
    hc "cli/tests/doctor_enterprise_network.rs" "doctor_report" 454 false
      [ (Free_context,"doctor_report","-",0,0);
        (Span_lines,"span","454-463",10,1);
        (Max_brace_depth,"depth","blank:1",1,1) ];

    (* cli/tests/doctor_path_safety.rs *)
    hc "cli/tests/doctor_path_safety.rs" "new" 36 false
      [ (Impl_context,"Fixture","-",0,1);
        (Span_lines,"span","36-116",81,1);
        (Max_brace_depth,"depth","blank:0",3,0) ];

    (* cli/tests/doctor_path_safety.rs *)
    hc "cli/tests/doctor_path_safety.rs" "command" 118 false
      [ (Impl_context,"Fixture","-",0,1);
        (Span_lines,"span","118-152",35,1);
        (Max_brace_depth,"depth","blank:0",1,0) ];

    (* cli/tests/exec_server.rs *)
    hc "cli/tests/exec_server.rs" "codex_command" 64 false
      [ (Free_context,"codex_command","-",0,0);
        (Span_lines,"span","64-68",5,1);
        (Max_brace_depth,"depth","blank:0",1,0) ];

    (* cli/tests/exec_server.rs *)
    hc "cli/tests/exec_server.rs" "assert_pat_registry_reload" 219 true
      [ (Free_context,"assert_pat_registry_reload","-",0,0);
        (Span_lines,"span","219-422",204,1);
        (Max_brace_depth,"depth","blank:1",4,1) ];

    (* cli/tests/exec_server.rs *)
    hc "cli/tests/exec_server.rs" "accept_parent_lifetime_websocket" 1041 true
      [ (Free_context,"accept_parent_lifetime_websocket","-",0,0);
        (Span_lines,"span","1041-1052",12,4);
        (Max_brace_depth,"depth","blank:0",1,0) ];

    (* cli/tests/exec_server.rs *)
    hc "cli/tests/exec_server.rs" "registered_parent_lifetime_executor_public_key" 1054 true
      [ (Free_context,"registered_parent_lifetime_executor_public_key","-",0,0);
        (Span_lines,"span","1054-1067",14,3);
        (Max_brace_depth,"depth","blank:0",1,0) ];

    (* cli/tests/exec_server.rs *)
    hc "cli/tests/exec_server.rs" "proxy_parent_lifetime_relay" 1069 true
      [ (Free_context,"proxy_parent_lifetime_relay","-",0,0);
        (Span_lines,"span","1069-1090",22,4);
        (Max_brace_depth,"depth","blank:0",5,0) ];

    (* cli/tests/exec_server.rs *)
    hc "cli/tests/exec_server.rs" "send_json_line" 1241 true
      [ (Free_context,"send_json_line","-",0,0);
        (Span_lines,"span","1241-1250",10,4);
        (Max_brace_depth,"depth","blank:0",1,0) ];

    (* cli/tests/exec_server.rs *)
    hc "cli/tests/exec_server.rs" "wait_for_response" 1300 true
      [ (Free_context,"wait_for_response","-",0,0);
        (Span_lines,"span","1300-1318",19,4);
        (Max_brace_depth,"depth","blank:0",3,0) ];

    (* cli/tests/exec_server.rs *)
    hc "cli/tests/exec_server.rs" "assert_metric_point" 1320 false
      [ (Free_context,"assert_metric_point","-",0,0);
        (Span_lines,"span","1320-1360",41,6);
        (Max_brace_depth,"depth","blank:0",4,0) ];

    (* cli/tests/features.rs *)
    hc "cli/tests/features.rs" "codex_command" 22 false
      [ (Free_context,"codex_command","-",0,0);
        (Span_lines,"span","22-26",5,1);
        (Max_brace_depth,"depth","blank:0",1,0) ];

    (* cli/tests/login.rs *)
    hc "cli/tests/login.rs" "codex_command" 33 false
      [ (Free_context,"codex_command","-",0,0);
        (Span_lines,"span","33-37",5,1);
        (Max_brace_depth,"depth","blank:0",1,0) ];

    (* cli/tests/login.rs *)
    hc "cli/tests/login.rs" "workload_identity_command" 39 false
      [ (Free_context,"workload_identity_command","-",0,0);
        (Span_lines,"span","39-49",11,1);
        (Max_brace_depth,"depth","blank:0",1,0) ];

    (* cli/tests/login.rs *)
    hc "cli/tests/login.rs" "write_file_auth_config" 51 false
      [ (Free_context,"write_file_auth_config","-",0,0);
        (Span_lines,"span","51-57",7,1);
        (Max_brace_depth,"depth","blank:0",1,0) ];

    (* cli/tests/login.rs *)
    hc "cli/tests/login.rs" "read_auth_json" 59 false
      [ (Free_context,"read_auth_json","-",0,0);
        (Span_lines,"span","59-62",4,1);
        (Max_brace_depth,"depth","blank:0",1,0) ];

    (* cli/tests/marketplace_add.rs *)
    hc "cli/tests/marketplace_add.rs" "codex_command" 11 false
      [ (Free_context,"codex_command","-",0,0);
        (Span_lines,"span","11-15",5,1);
        (Max_brace_depth,"depth","blank:0",1,0) ];

    (* cli/tests/marketplace_add.rs *)
    hc "cli/tests/marketplace_add.rs" "write_marketplace_source" 17 false
      [ (Free_context,"write_marketplace_source","-",0,0);
        (Span_lines,"span","17-41",25,1);
        (Max_brace_depth,"depth","blank:0",1,0) ];

    (* cli/tests/marketplace_remove.rs *)
    hc "cli/tests/marketplace_remove.rs" "codex_command" 12 false
      [ (Free_context,"codex_command","-",0,0);
        (Span_lines,"span","12-16",5,1);
        (Max_brace_depth,"depth","blank:0",1,0) ];

    (* cli/tests/marketplace_remove.rs *)
    hc "cli/tests/marketplace_remove.rs" "configured_marketplace_update" 18 false
      [ (Free_context,"configured_marketplace_update","-",0,0);
        (Span_lines,"span","18-25",8,1);
        (Max_brace_depth,"depth","blank:0",2,0) ];

    (* cli/tests/marketplace_remove.rs *)
    hc "cli/tests/marketplace_remove.rs" "write_installed_marketplace" 27 false
      [ (Free_context,"write_installed_marketplace","-",0,0);
        (Span_lines,"span","27-33",7,1);
        (Max_brace_depth,"depth","blank:0",1,0) ];

    (* cli/tests/marketplace_upgrade.rs *)
    hc "cli/tests/marketplace_upgrade.rs" "codex_command" 10 false
      [ (Free_context,"codex_command","-",0,0);
        (Span_lines,"span","10-14",5,1);
        (Max_brace_depth,"depth","blank:0",1,0) ];

    (* cli/tests/mcp_add_remove.rs *)
    hc "cli/tests/mcp_add_remove.rs" "codex_command" 17 false
      [ (Free_context,"codex_command","-",0,0);
        (Span_lines,"span","17-21",5,1);
        (Max_brace_depth,"depth","blank:0",1,0) ];

    (* cli/tests/mcp_list.rs *)
    hc "cli/tests/mcp_list.rs" "codex_command" 32 false
      [ (Free_context,"codex_command","-",0,0);
        (Span_lines,"span","32-36",5,1);
        (Max_brace_depth,"depth","blank:0",1,0) ];

    (* cli/tests/mcp_list.rs *)
    hc "cli/tests/mcp_list.rs" "configure_http_oauth_server" 38 true
      [ (Free_context,"configure_http_oauth_server","-",0,0);
        (Span_lines,"span","38-48",11,1);
        (Max_brace_depth,"depth","blank:0",1,0) ];

    (* cli/tests/mcp_login.rs *)
    hc "cli/tests/mcp_login.rs" "new" 41 true
      [ (Impl_context,"Fixture","-",0,1);
        (Span_lines,"span","41-43",3,1);
        (Max_brace_depth,"depth","blank:0",1,0) ];

    (* cli/tests/mcp_login.rs *)
    hc "cli/tests/mcp_login.rs" "with_scopes" 45 true
      [ (Impl_context,"Fixture","-",0,1);
        (Span_lines,"span","45-73",29,1);
        (Max_brace_depth,"depth","blank:0",2,0) ];

    (* cli/tests/mcp_login.rs *)
    hc "cli/tests/mcp_login.rs" "mount_oauth" 75 true
      [ (Impl_context,"Fixture","-",0,1);
        (Span_lines,"span","75-110",36,1);
        (Max_brace_depth,"depth","blank:0",3,0) ];

    (* cli/tests/mcp_login.rs *)
    hc "cli/tests/mcp_login.rs" "mount_resource_metadata" 112 true
      [ (Impl_context,"Fixture","-",0,1);
        (Span_lines,"span","112-134",23,1);
        (Max_brace_depth,"depth","blank:0",2,0) ];

    (* cli/tests/mcp_login.rs *)
    hc "cli/tests/mcp_login.rs" "start" 136 true
      [ (Impl_context,"Fixture","-",0,1);
        (Span_lines,"span","136-170",35,1);
        (Max_brace_depth,"depth","blank:0",4,0) ];

    (* cli/tests/mcp_login.rs *)
    hc "cli/tests/mcp_login.rs" "read_authorization_url" 173 true
      [ (Free_context,"read_authorization_url","-",0,0);
        (Span_lines,"span","173-191",19,4);
        (Max_brace_depth,"depth","blank:0",4,0) ];

    (* cli/tests/mcp_login.rs *)
    hc "cli/tests/mcp_login.rs" "callback" 201 false
      [ (Impl_context,"Login","-",0,1);
        (Span_lines,"span","201-210",10,1);
        (Max_brace_depth,"depth","blank:0",1,0) ];

    (* cli/tests/mcp_login.rs *)
    hc "cli/tests/mcp_login.rs" "finish" 212 true
      [ (Impl_context,"Login","-",0,1);
        (Span_lines,"span","212-223",12,1);
        (Max_brace_depth,"depth","blank:0",2,0) ];

    (* cli/tests/mcp_login.rs *)
    hc "cli/tests/mcp_login.rs" "assert_no_browser_exchanges_pasted_callback_and_saves_credentials" 332 true
      [ (Free_context,"assert_no_browser_exchanges_pasted_callback_and_saves_credentials","-",0,0);
        (Span_lines,"span","332-413",82,4);
        (Max_brace_depth,"depth","blank:1",2,1) ];

    (* cli/tests/plugin_cli.rs *)
    hc "cli/tests/plugin_cli.rs" "marketplace_list_row" 38 false
      [ (Free_context,"marketplace_list_row","-",0,0);
        (Span_lines,"span","38-44",7,1);
        (Max_brace_depth,"depth","blank:0",1,0) ];

    (* cli/tests/plugin_cli.rs *)
    hc "cli/tests/plugin_cli.rs" "codex_command" 46 false
      [ (Free_context,"codex_command","-",0,0);
        (Span_lines,"span","46-51",6,1);
        (Max_brace_depth,"depth","blank:0",1,0) ];

    (* cli/tests/plugin_cli.rs *)
    hc "cli/tests/plugin_cli.rs" "codex_command_in" 53 false
      [ (Free_context,"codex_command_in","-",0,0);
        (Span_lines,"span","53-57",5,1);
        (Max_brace_depth,"depth","blank:0",1,0) ];

    (* cli/tests/plugin_cli.rs *)
    hc "cli/tests/plugin_cli.rs" "configured_local_marketplace" 59 false
      [ (Free_context,"configured_local_marketplace","-",0,0);
        (Span_lines,"span","59-66",8,1);
        (Max_brace_depth,"depth","blank:0",2,0) ];

    (* cli/tests/plugin_cli.rs *)
    hc "cli/tests/plugin_cli.rs" "write_plugins_enabled_config" 68 false
      [ (Free_context,"write_plugins_enabled_config","-",0,0);
        (Span_lines,"span","68-76",9,1);
        (Max_brace_depth,"depth","blank:0",1,0) ];

    (* cli/tests/plugin_cli.rs *)
    hc "cli/tests/plugin_cli.rs" "write_marketplace_source_with_manifest" 78 false
      [ (Free_context,"write_marketplace_source_with_manifest","-",0,0);
        (Span_lines,"span","78-97",20,1);
        (Max_brace_depth,"depth","blank:0",1,0) ];

    (* cli/tests/plugin_cli.rs *)
    hc "cli/tests/plugin_cli.rs" "write_marketplace_source" 99 false
      [ (Free_context,"write_marketplace_source","-",0,0);
        (Span_lines,"span","99-115",17,1);
        (Max_brace_depth,"depth","blank:0",1,0) ];

    (* cli/tests/plugin_cli.rs *)
    hc "cli/tests/plugin_cli.rs" "write_marketplace_source_with_explicit_empty_products" 117 false
      [ (Free_context,"write_marketplace_source_with_explicit_empty_products","-",0,0);
        (Span_lines,"span","117-136",20,1);
        (Max_brace_depth,"depth","blank:0",1,0) ];

    (* cli/tests/plugin_cli.rs *)
    hc "cli/tests/plugin_cli.rs" "setup_local_marketplace" 138 false
      [ (Free_context,"setup_local_marketplace","-",0,0);
        (Span_lines,"span","138-150",13,1);
        (Max_brace_depth,"depth","blank:0",1,0) ];

    (* cli/tests/plugin_cli.rs *)
    hc "cli/tests/plugin_cli.rs" "setup_unconfigured_local_marketplace" 152 false
      [ (Free_context,"setup_unconfigured_local_marketplace","-",0,0);
        (Span_lines,"span","152-158",7,1);
        (Max_brace_depth,"depth","blank:0",1,0) ];

    (* cli/tests/plugin_cli.rs *)
    hc "cli/tests/plugin_cli.rs" "setup_local_marketplace_with_explicit_empty_products" 160 false
      [ (Free_context,"setup_local_marketplace_with_explicit_empty_products","-",0,0);
        (Span_lines,"span","160-172",13,1);
        (Max_brace_depth,"depth","blank:0",1,0) ];

    (* cli/tests/plugin_cli.rs *)
    hc "cli/tests/plugin_cli.rs" "setup_configured_marketplace_without_manifest" 174 false
      [ (Free_context,"setup_configured_marketplace_without_manifest","-",0,0);
        (Span_lines,"span","174-185",12,1);
        (Max_brace_depth,"depth","blank:0",1,0) ];

    (* cli/tests/plugin_cli.rs *)
    hc "cli/tests/plugin_cli.rs" "setup_configured_marketplace_with_malformed_manifest" 187 false
      [ (Free_context,"setup_configured_marketplace_with_malformed_manifest","-",0,0);
        (Span_lines,"span","187-207",21,1);
        (Max_brace_depth,"depth","blank:0",1,0) ];

    (* cli/tests/plugin_cli.rs *)
    hc "cli/tests/plugin_cli.rs" "setup_local_marketplace_with_implicit_system_roots" 209 false
      [ (Free_context,"setup_local_marketplace_with_implicit_system_roots","-",0,0);
        (Span_lines,"span","209-242",34,1);
        (Max_brace_depth,"depth","blank:3",1,3) ];

    (* cli/tests/plugin_cli.rs *)
    hc "cli/tests/plugin_cli.rs" "setup_custom_marketplace_under_implicit_system_root" 244 false
      [ (Free_context,"setup_custom_marketplace_under_implicit_system_root","-",0,0);
        (Span_lines,"span","244-262",19,1);
        (Max_brace_depth,"depth","blank:2",1,2) ];

    (* cli/tests/plugin_cli.rs *)
    hc "cli/tests/plugin_cli.rs" "remove_installed_plugin_config" 264 false
      [ (Free_context,"remove_installed_plugin_config","-",0,0);
        (Span_lines,"span","264-286",23,1);
        (Max_brace_depth,"depth","blank:2",3,2) ];

    (* cli/tests/plugin_cli.rs *)
    hc "cli/tests/plugin_cli.rs" "setup_configured_local_marketplace_with_missing_source" 288 false
      [ (Free_context,"setup_configured_local_marketplace_with_missing_source","-",0,0);
        (Span_lines,"span","288-300",13,1);
        (Max_brace_depth,"depth","blank:1",1,1) ];

    (* cli/tests/plugin_cli.rs *)
    hc "cli/tests/plugin_cli.rs" "setup_configured_local_marketplace_with_invalid_name" 302 false
      [ (Free_context,"setup_configured_local_marketplace_with_invalid_name","-",0,0);
        (Span_lines,"span","302-315",14,1);
        (Max_brace_depth,"depth","blank:1",1,1) ];

    (* cli/tests/plugin_cli.rs *)
    hc "cli/tests/plugin_cli.rs" "assert_configured_marketplace_snapshot_failure" 317 false
      [ (Free_context,"assert_configured_marketplace_snapshot_failure","-",0,0);
        (Span_lines,"span","317-330",14,5);
        (Max_brace_depth,"depth","blank:0",1,0) ];

    (* cli/tests/plugin_cli.rs *)
    hc "cli/tests/plugin_cli.rs" "assert_marketplace_failure" 332 false
      [ (Free_context,"assert_marketplace_failure","-",0,0);
        (Span_lines,"span","332-344",13,6);
        (Max_brace_depth,"depth","blank:0",1,0) ];

    (* cli/tests/plugin_cli.rs *)
    hc "cli/tests/plugin_cli.rs" "assert_plugin_list_succeeds_when_stdout_closes_early" 654 true
      [ (Free_context,"assert_plugin_list_succeeds_when_stdout_closes_early","-",0,0);
        (Span_lines,"span","654-700",47,1);
        (Max_brace_depth,"depth","blank:3",4,3) ];

    (* cli/tests/plugin_cli.rs *)
    hc "cli/tests/plugin_cli.rs" "sample_remote_plugin_bundle" 1194 false
      [ (Free_context,"sample_remote_plugin_bundle","-",0,0);
        (Span_lines,"span","1194-1213",20,1);
        (Max_brace_depth,"depth","blank:0",2,0) ];

    (* cli/tests/plugin_cli.rs *)
    hc "cli/tests/plugin_cli.rs" "new" 1222 true
      [ (Impl_context,"RemoteMarketplaceFixture","-",0,1);
        (Span_lines,"span","1222-1260",39,1);
        (Max_brace_depth,"depth","blank:0",4,0) ];

    (* cli/tests/plugin_cli.rs *)
    hc "cli/tests/plugin_cli.rs" "write_local_curated_marketplace" 1262 false
      [ (Impl_context,"RemoteMarketplaceFixture","-",0,1);
        (Span_lines,"span","1262-1293",32,1);
        (Max_brace_depth,"depth","blank:0",4,0) ];

    (* cli/tests/plugin_cli.rs *)
    hc "cli/tests/plugin_cli.rs" "run" 1295 true
      [ (Impl_context,"RemoteMarketplaceFixture","-",0,1);
        (Span_lines,"span","1295-1307",13,1);
        (Max_brace_depth,"depth","blank:0",1,0) ];

    (* cli/tests/plugin_cli.rs *)
    hc "cli/tests/plugin_cli.rs" "success" 1309 true
      [ (Impl_context,"RemoteMarketplaceFixture","-",0,1);
        (Span_lines,"span","1309-1317",9,1);
        (Max_brace_depth,"depth","blank:0",1,0) ];

    (* cli/tests/plugin_cli.rs *)
    hc "cli/tests/plugin_cli.rs" "expected_remote_installation" 1320 false
      [ (Free_context,"expected_remote_installation","-",0,0);
        (Span_lines,"span","1320-1327",8,1);
        (Max_brace_depth,"depth","blank:0",4,0) ];

    (* cli/tests/queue.rs *)
    hc "cli/tests/queue.rs" "socket_test_home" 31 false
      [ (Free_context,"socket_test_home","-",0,0);
        (Span_lines,"span","31-38",8,1);
        (Max_brace_depth,"depth","blank:0",1,0) ];

    (* cli/tests/queue.rs *)
    hc "cli/tests/queue.rs" "respond_to_queue_request" 40 true
      [ (Free_context,"respond_to_queue_request","-",0,0);
        (Span_lines,"span","40-131",92,8);
        (Max_brace_depth,"depth","blank:3",6,3) ];

    (* cli/tests/queue.rs *)
    hc "cli/tests/queue.rs" "run_remote_queue_command" 225 true
      [ (Free_context,"run_remote_queue_command","-",0,0);
        (Span_lines,"span","225-270",46,1);
        (Max_brace_depth,"depth","blank:1",2,1) ];

    (* cli/tests/queue.rs *)
    hc "cli/tests/queue.rs" "wait_for_socket" 273 true
      [ (Free_context,"wait_for_socket","-",0,0);
        (Span_lines,"span","273-284",12,1);
        (Max_brace_depth,"depth","blank:1",3,1) ];

    (* cli/tests/queue.rs *)
    hc "cli/tests/queue.rs" "assert_queue_rejects_daemon_bypass" 991 true
      [ (Free_context,"assert_queue_rejects_daemon_bypass","-",0,0);
        (Span_lines,"span","991-1031",41,1);
        (Max_brace_depth,"depth","blank:1",3,1) ];

    (* cli/tests/rollout_trace.rs *)
    hc "cli/tests/rollout_trace.rs" "reduce_with_recording_binary" 333 true
      [ (Free_context,"reduce_with_recording_binary","-",0,0);
        (Span_lines,"span","333-352",20,5);
        (Max_brace_depth,"depth","blank:0",1,0) ];

    (* cli/tests/sandbox_cloud_config.rs *)
    hc "cli/tests/sandbox_cloud_config.rs" "run_cloud_sandbox" 253 true
      [ (Free_context,"run_cloud_sandbox","-",0,0);
        (Span_lines,"span","253-269",17,1);
        (Max_brace_depth,"depth","blank:0",2,0) ];

    (* cli/tests/sandbox_cloud_config.rs *)
    hc "cli/tests/sandbox_cloud_config.rs" "run_cloud_sandbox_command" 271 true
      [ (Free_context,"run_cloud_sandbox_command","-",0,0);
        (Span_lines,"span","271-372",102,6);
        (Max_brace_depth,"depth","blank:3",2,3) ];

    (* cli/tests/sandbox_network_proxy.rs *)
    hc "cli/tests/sandbox_network_proxy.rs" "sandbox_unavailable" 18 false
      [ (Free_context,"sandbox_unavailable","-",0,0);
        (Span_lines,"span","18-39",22,1);
        (Max_brace_depth,"depth","blank:0",3,0) ];

    (* cli/tests/sandbox_tty.rs *)
    hc "cli/tests/sandbox_tty.rs" "run_probe" 93 true
      [ (Free_context,"run_probe","-",0,0);
        (Span_lines,"span","93-132",40,6);
        (Max_brace_depth,"depth","blank:0",4,0) ];

    (* cli/tests/shared_sandbox_launcher.rs *)
    hc "cli/tests/shared_sandbox_launcher.rs" "sandbox_available" 29 false
      [ (Free_context,"sandbox_available","-",0,0);
        (Span_lines,"span","29-42",14,1);
        (Max_brace_depth,"depth","blank:0",2,0) ];

    (* cli/tests/shared_sandbox_launcher.rs *)
    hc "cli/tests/shared_sandbox_launcher.rs" "sandbox_available" 46 false
      [ (Free_context,"sandbox_available","-",0,0);
        (Span_lines,"span","46-69",24,1);
        (Max_brace_depth,"depth","blank:0",2,0) ];

    (* cli/tests/shared_sandbox_launcher.rs *)
    hc "cli/tests/shared_sandbox_launcher.rs" "spawn_launcher" 95 false
      [ (Free_context,"spawn_launcher","-",0,0);
        (Span_lines,"span","95-108",14,1);
        (Max_brace_depth,"depth","blank:0",1,0) ];

    (* cli/tests/shared_sandbox_launcher.rs *)
    hc "cli/tests/shared_sandbox_launcher.rs" "start_launcher" 111 true
      [ (Free_context,"start_launcher","-",0,0);
        (Span_lines,"span","111-117",7,1);
        (Max_brace_depth,"depth","blank:0",1,0) ];

    (* cli/tests/shared_sandbox_launcher.rs *)
    hc "cli/tests/shared_sandbox_launcher.rs" "next_event" 120 true
      [ (Free_context,"next_event","-",0,0);
        (Span_lines,"span","120-127",8,1);
        (Max_brace_depth,"depth","blank:0",1,0) ];

    (* cli/tests/shared_sandbox_launcher.rs *)
    hc "cli/tests/shared_sandbox_launcher.rs" "stop_launcher" 160 true
      [ (Free_context,"stop_launcher","-",0,0);
        (Span_lines,"span","160-168",9,1);
        (Max_brace_depth,"depth","blank:0",1,0) ];

    (* cli/tests/update.rs *)
    hc "cli/tests/update.rs" "codex_command" 6 false
      [ (Free_context,"codex_command","-",0,0);
        (Span_lines,"span","6-10",5,1);
        (Max_brace_depth,"depth","blank:0",1,0) ];

    (* cli/tests/worktree.rs *)
    hc "cli/tests/worktree.rs" "git" 20 false
      [ (Free_context,"git","-",0,0);
        (Span_lines,"span","20-37",18,1);
        (Max_brace_depth,"depth","blank:0",1,0) ];

    (* cli/tests/worktree.rs *)
    hc "cli/tests/worktree.rs" "feed" 44 false
      [ (Impl_context,"TerminalQueries","-",0,1);
        (Span_lines,"span","44-61",18,1);
        (Max_brace_depth,"depth","blank:0",4,0) ];

    (* cli/tests/worktree.rs *)
    hc "cli/tests/worktree.rs" "rejected_start" 77 true
      [ (Free_context,"rejected_start","-",0,0);
        (Span_lines,"span","77-135",59,7);
        (Max_brace_depth,"depth","blank:0",6,0) ];

    (* cli/tests/worktree.rs *)
    hc "cli/tests/worktree.rs" "worktree_start_and_fork" 151 true
      [ (Free_context,"worktree_start_and_fork","-",0,0);
        (Span_lines,"span","151-1068",918,1);
        (Max_brace_depth,"depth","blank:0",9,0) ];

    (* cli/tests/worktree.rs *)
    hc "cli/tests/worktree.rs" "drop" 279 false
      [ (Nested_fn_context,"worktree_start_and_fork","-",0,1);
        (Trait_impl_context,"StopDaemon","Drop",1,2);
        (Span_lines,"span","279-281",3,1);
        (Max_brace_depth,"depth","blank:0",1,0) ];

    (* exec/tests/event_processor_with_json_output.rs *)
    hc "exec/tests/event_processor_with_json_output.rs" "final_answer_events" 1596 false
      [ (Free_context,"final_answer_events","-",0,0);
        (Span_lines,"span","1596-1611",16,1);
        (Max_brace_depth,"depth","blank:0",4,0) ];

    (* exec/tests/event_processor_with_json_output.rs *)
    hc "exec/tests/event_processor_with_json_output.rs" "check_streamed_final_message" 1831 false
      [ (Free_context,"check_streamed_final_message","-",0,0);
        (Span_lines,"span","1831-1881",51,1);
        (Max_brace_depth,"depth","blank:2",3,2) ];

    (* exec/tests/suite/approval_policy.rs *)
    hc "exec/tests/suite/approval_policy.rs" "run_exec_with_config" 7 true
      [ (Free_context,"run_exec_with_config","-",0,0);
        (Span_lines,"span","7-32",26,4);
        (Max_brace_depth,"depth","blank:4",1,4) ];

    (* exec/tests/suite/approval_policy.rs *)
    hc "exec/tests/suite/approval_policy.rs" "run_exec_with_auto_review_config" 34 true
      [ (Free_context,"run_exec_with_auto_review_config","-",0,0);
        (Span_lines,"span","34-44",11,1);
        (Max_brace_depth,"depth","blank:0",1,0) ];

    (* exec/tests/suite/completion_backfill_tests.rs *)
    hc "exec/tests/suite/completion_backfill_tests.rs" "body_contains" 17 false
      [ (Free_context,"body_contains","-",0,0);
        (Span_lines,"span","17-19",3,1);
        (Max_brace_depth,"depth","blank:0",1,0) ];

    (* exec/tests/suite/daybreak.rs *)
    hc "exec/tests/suite/daybreak.rs" "started_thread" 9 false
      [ (Free_context,"started_thread","-",0,0);
        (Span_lines,"span","9-21",13,1);
        (Max_brace_depth,"depth","blank:0",1,0) ];

    (* exec/tests/suite/daybreak.rs *)
    hc "exec/tests/suite/daybreak.rs" "configured_daybreak_exec" 225 true
      [ (Free_context,"configured_daybreak_exec","-",0,0);
        (Span_lines,"span","225-279",55,2);
        (Max_brace_depth,"depth","blank:0",4,0) ];

    (* exec/tests/suite/ephemeral.rs *)
    hc "exec/tests/suite/ephemeral.rs" "exec_sse_response" 10 false
      [ (Free_context,"exec_sse_response","-",0,0);
        (Span_lines,"span","10-16",7,1);
        (Max_brace_depth,"depth","blank:0",1,0) ];

    (* exec/tests/suite/ephemeral.rs *)
    hc "exec/tests/suite/ephemeral.rs" "session_rollout_count" 18 false
      [ (Free_context,"session_rollout_count","-",0,0);
        (Span_lines,"span","18-30",13,1);
        (Max_brace_depth,"depth","blank:1",2,1) ];

    (* exec/tests/suite/resume.rs *)
    hc "exec/tests/suite/resume.rs" "find_session_file_containing_marker" 20 false
      [ (Free_context,"find_session_file_containing_marker","-",0,0);
        (Span_lines,"span","20-65",46,4);
        (Max_brace_depth,"depth","blank:0",4,0) ];

    (* exec/tests/suite/resume.rs *)
    hc "exec/tests/suite/resume.rs" "extract_conversation_id" 68 false
      [ (Free_context,"extract_conversation_id","-",0,0);
        (Span_lines,"span","68-78",11,1);
        (Max_brace_depth,"depth","blank:0",1,0) ];

    (* exec/tests/suite/resume.rs *)
    hc "exec/tests/suite/resume.rs" "last_user_image_count" 80 false
      [ (Free_context,"last_user_image_count","-",0,0);
        (Span_lines,"span","80-111",32,1);
        (Max_brace_depth,"depth","blank:0",3,0) ];

    (* exec/tests/suite/resume.rs *)
    hc "exec/tests/suite/resume.rs" "exec_sse_response" 113 false
      [ (Free_context,"exec_sse_response","-",0,0);
        (Span_lines,"span","113-121",9,1);
        (Max_brace_depth,"depth","blank:0",1,0) ];

    (* exec/tests/suite/resume.rs *)
    hc "exec/tests/suite/resume.rs" "mount_exec_responses" 123 true
      [ (Free_context,"mount_exec_responses","-",0,0);
        (Span_lines,"span","123-128",6,4);
        (Max_brace_depth,"depth","blank:0",1,0) ];

    (* exec/tests/suite/sandbox.rs *)
    hc "exec/tests/suite/sandbox.rs" "spawn_command_under_sandbox" 15 true
      [ (Free_context,"spawn_command_under_sandbox","-",0,0);
        (Span_lines,"span","15-94",80,8);
        (Max_brace_depth,"depth","blank:5",3,5) ];

    (* exec/tests/suite/sandbox.rs *)
    hc "exec/tests/suite/sandbox.rs" "linux_sandbox_test_env" 101 true
      [ (Free_context,"linux_sandbox_test_env","-",0,0);
        (Span_lines,"span","101-119",19,1);
        (Max_brace_depth,"depth","blank:2",2,2) ];

    (* exec/tests/suite/sandbox.rs *)
    hc "exec/tests/suite/sandbox.rs" "can_apply_linux_sandbox_policy" 124 true
      [ (Free_context,"can_apply_linux_sandbox_policy","-",0,0);
        (Span_lines,"span","124-147",24,6);
        (Max_brace_depth,"depth","blank:0",2,0) ];

    (* exec/tests/suite/sandbox.rs *)
    hc "exec/tests/suite/sandbox.rs" "unix_sock_body" 419 false
      [ (Free_context,"unix_sock_body","-",0,0);
        (Span_lines,"span","419-490",72,1);
        (Max_brace_depth,"depth","blank:5",2,5) ];

    (* exec/tests/suite/sandbox.rs *)
    hc "exec/tests/suite/sandbox.rs" "run_code_under_sandbox" 505 true
      [ (Free_context,"run_code_under_sandbox","-",0,0);
        (Span_lines,"span","505-546",42,9);
        (Max_brace_depth,"depth","blank:2",3,2) ];

    (* exec/tests/suite/seatbelt.rs *)
    hc "exec/tests/suite/seatbelt.rs" "workspace_fixture" 122 false
      [ (Free_context,"workspace_fixture","-",0,0);
        (Span_lines,"span","122-131",10,1);
        (Max_brace_depth,"depth","blank:0",1,0) ];

    (* exec/tests/suite/seatbelt.rs *)
    hc "exec/tests/suite/seatbelt.rs" "permission_profile" 133 false
      [ (Free_context,"permission_profile","-",0,0);
        (Span_lines,"span","133-152",20,4);
        (Max_brace_depth,"depth","blank:1",1,1) ];

    (* exec/tests/suite/seatbelt.rs *)
    hc "exec/tests/suite/seatbelt.rs" "denied_glob_profile" 154 false
      [ (Free_context,"denied_glob_profile","-",0,0);
        (Span_lines,"span","154-162",9,1);
        (Max_brace_depth,"depth","blank:0",2,0) ];

    (* exec/tests/suite/seatbelt.rs *)
    hc "exec/tests/suite/seatbelt.rs" "run_sandboxed_command" 164 true
      [ (Free_context,"run_sandboxed_command","-",0,0);
        (Span_lines,"span","164-182",19,5);
        (Max_brace_depth,"depth","blank:0",1,0) ];

    (* exec/tests/suite/seatbelt.rs *)
    hc "exec/tests/suite/seatbelt.rs" "run_path_command" 184 true
      [ (Free_context,"run_path_command","-",0,0);
        (Span_lines,"span","184-196",13,6);
        (Max_brace_depth,"depth","blank:0",1,0) ];

    (* exec/tests/suite/seatbelt.rs *)
    hc "exec/tests/suite/seatbelt.rs" "assert_denied_read" 198 true
      [ (Free_context,"assert_denied_read","-",0,0);
        (Span_lines,"span","198-210",13,5);
        (Max_brace_depth,"depth","blank:0",1,0) ];

    (* exec/tests/suite/seatbelt.rs *)
    hc "exec/tests/suite/seatbelt.rs" "assert_file_contents" 212 false
      [ (Free_context,"assert_file_contents","-",0,0);
        (Span_lines,"span","212-214",3,1);
        (Max_brace_depth,"depth","blank:0",1,0) ];

    (* exec/tests/suite/seatbelt.rs *)
    hc "exec/tests/suite/seatbelt.rs" "run_shell_command" 216 true
      [ (Free_context,"run_shell_command","-",0,0);
        (Span_lines,"span","216-234",19,6);
        (Max_brace_depth,"depth","blank:0",1,0) ];

    (* exec/tests/suite/seatbelt.rs *)
    hc "exec/tests/suite/seatbelt.rs" "run_after_policy_applied" 236 true
      [ (Free_context,"run_after_policy_applied","-",0,0);
        (Span_lines,"span","236-288",53,8);
        (Max_brace_depth,"depth","blank:1",3,1) ];

    (* exec/tests/suite/server_error_exit.rs *)
    hc "exec/tests/suite/server_error_exit.rs" "command" 33 false
      [ (Impl_context,"BlockedPipe","-",0,1);
        (Span_lines,"span","33-54",22,6);
        (Max_brace_depth,"depth","blank:0",2,0) ];

    (* exec/tests/suite/server_error_exit.rs *)
    hc "exec/tests/suite/server_error_exit.rs" "check_sigterm_cleanup" 102 true
      [ (Free_context,"check_sigterm_cleanup","-",0,0);
        (Span_lines,"span","102-159",58,1);
        (Max_brace_depth,"depth","blank:2",2,2) ];

    (* exec/tests/suite/worktree.rs *)
    hc "exec/tests/suite/worktree.rs" "git" 24 false
      [ (Free_context,"git","-",0,0);
        (Span_lines,"span","24-41",18,1);
        (Max_brace_depth,"depth","blank:0",1,0) ];

    (* exec/tests/suite/worktree.rs *)
    hc "exec/tests/suite/worktree.rs" "started_thread" 43 false
      [ (Free_context,"started_thread","-",0,0);
        (Span_lines,"span","43-59",17,1);
        (Max_brace_depth,"depth","blank:0",1,0) ];

  ]


let all_entries =
  List.concat_map (fun c -> c.hc_entries)
    live_helper_context_cases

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
           c.hc_entries)
       live_helper_context_cases)

let subject_count kind subject =
  List.length
    (List.filter
       (fun (k, s, _, _, _) -> k = kind && s = subject)
       all_entries)

let entries_of_async async_ =
  List.fold_left
    (fun acc c ->
      if c.hc_async = async_ then
        acc + List.length c.hc_entries
      else acc)
    0 live_helper_context_cases

let domain_rows domain =
  List.length
    (List.filter
       (fun c -> domain_of_file c.hc_file = domain)
       live_helper_context_cases)

let domain_entries domain =
  List.fold_left
    (fun acc c ->
      if domain_of_file c.hc_file = domain then
        acc + List.length c.hc_entries
      else acc)
    0 live_helper_context_cases

let cases_with_entry_count n =
  List.length
    (List.filter
       (fun c -> List.length c.hc_entries = n)
       live_helper_context_cases)

let span_entries =
  List.filter
    (fun (k, _, _, _, _) -> k = Span_lines)
    all_entries

let depth_entries =
  List.filter
    (fun (k, _, _, _, _) -> k = Max_brace_depth)
    all_entries

let context_entries =
  List.filter
    (fun (k, _, _, _, _) ->
      k = Impl_context || k = Trait_impl_context)
    all_entries

let live_helper_context_goldens_check () =
  [
    ( "141 helper rows, 55 async, row set equals \
       round-80 signature rows",
      List.length live_helper_context_cases = 141
      && List.length
           (List.filter (fun c -> c.hc_async)
              live_helper_context_cases)
         = 55
      && List.map
           (fun c ->
             (c.hc_file, c.hc_name, c.hc_line, c.hc_async))
           live_helper_context_cases
         = List.map
             (fun c ->
               ( c.Codex_cli_live_test_helper_signature_surface
                 .hs_file,
                 c.Codex_cli_live_test_helper_signature_surface
                 .hs_name,
                 c.Codex_cli_live_test_helper_signature_surface
                 .hs_line,
                 c.Codex_cli_live_test_helper_signature_surface
                 .hs_async ))
             Codex_cli_live_test_helper_signature_surface
             .live_helper_signature_cases );
    ( "425 entries, every context and metric count",
      List.length all_entries = 425
      && kind_count Free_context = 112
      && kind_count Impl_context = 26
      && kind_count Trait_impl_context = 3
      && kind_count Nested_fn_context = 2
      && kind_count Span_lines = 141
      && kind_count Max_brace_depth = 141
      && kind_cases Impl_context = 26
      && kind_cases Trait_impl_context = 3 );
    ( "async 165 entries, sync 260",
      entries_of_async true = 165
      && entries_of_async false = 260 );
    ( "domains integration 287/95 exec 96/32 doctor \
       15/5 support 27/9",
      domain_entries Integration_helper = 287
      && domain_rows Integration_helper = 95
      && domain_entries Exec_helper = 96
      && domain_rows Exec_helper = 32
      && domain_entries Doctor_helper = 15
      && domain_rows Doctor_helper = 5
      && domain_entries Support_helper = 27
      && domain_rows Support_helper = 9 );
    ( "nine enclosing types, Fixture widest at seven",
      distinct
        (List.map (fun (_, s, _, _, _) -> s)
           context_entries)
      = 9
      && subject_count Impl_context "Fixture" = 7
      && subject_count Impl_context "TestDaemon" = 4
      && subject_count Trait_impl_context "TestDaemon"
         = 1
      && subject_count Trait_impl_context "StopDaemon"
         = 2
      && subject_count Impl_context
           "CloudManagedConfigFixture"
         = 5
      && subject_count Impl_context
           "RemoteMarketplaceFixture"
         = 4 );
    ( "spans total 4967 lines, buckets and widest",
      List.fold_left
        (fun acc (_, _, _, n, _) -> acc + n)
        0 span_entries
      = 4967
      && List.length
           (List.filter
              (fun (_, _, _, n, _) -> n <= 5)
              span_entries)
         = 20
      && List.length
           (List.filter
              (fun (_, _, _, n, _) -> n > 100)
              span_entries)
         = 5
      && List.fold_left
           (fun acc (_, _, _, n, _) -> max acc n)
           0 span_entries
         = 918
      && List.length
           (List.filter
              (fun (_, _, _, _, s) -> s = 1)
              span_entries)
         = 109 );
    ( "depth profile and 55 blank lines",
      List.length
        (List.filter (fun (_, _, _, n, _) -> n = 1)
           depth_entries)
      = 79
      && List.length
           (List.filter (fun (_, _, _, n, _) -> n = 2)
              depth_entries)
         = 27
      && List.length
           (List.filter (fun (_, _, _, n, _) -> n = 4)
              depth_entries)
         = 16
      && List.fold_left
           (fun acc (_, _, _, n, _) -> max acc n)
           0 depth_entries
         = 10
      && List.fold_left
           (fun acc (_, _, _, _, b) -> acc + b)
           0 depth_entries
         = 55 );
    ( "entries per helper 139 three, 2 four",
      cases_with_entry_count 3 = 139
      && cases_with_entry_count 4 = 2 );
  ]

