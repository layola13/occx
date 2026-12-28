(* Cli completeness deepening round 82: live-test
   helper adjacency/position spine surface
   (2026-12-26; upstream 52baeae).

   Remaining untranscribed cli surface was 0; rounds
   20/22/24/26-81 transcribed the helper definitions,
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
   punctuation-vocabulary, usage/reachability,
   signature and definition-context surfaces, but no
   round registered where each helper sits among its
   neighbours: its ordinal among the helpers of its
   file, the line gap to the previous and next helper
   (or to the file edges), the attribute/doc lines
   attached directly above it, and the kind of item
   immediately before and after it were never one
   spine (round 81 kept the enclosing chain and span,
   round 24 the attribute layer file-wide, neither
   the per-helper neighbourhood).  This module
   transcribes that surface 1:1 per helper in
   neighbourhood order, over the 39 live-test files
   that define helpers (row set and order equal the
   round-81 context rows exactly, 141 helpers, 55
   async; spans reused from round 81).  The
   registered spine: 846 entries, six per helper --
   Ordinal_in_file, Prev_gap, Next_gap, Attachment,
   Preceding_item, Following_item, 141 each.  Helpers
   per file: 13 files define one, 12 define two, the
   widest is cli/tests/plugin_cli.rs with 27, then
   mcp_login and seatbelt with 9; 39 first-in-file,
   39 last, 13 sole.  Consecutive-helper gaps: 102
   pairs, 64 separated by exactly one blank line, one
   overlapping pair -- the nested Drop helper inside
   worktree_start_and_fork, gap -790 both ways, kept
   negative as the containment marker, not clamped;
   disjoint inner gaps total 4,771 lines, widest 706.
   Edge gaps: first helpers start 3,180 lines into
   their files in total, last helpers leave 9,704
   lines after them (widest mount_exec_responses
   1,383; widest prev edge final_answer_events
   1,595).  Attachment: 124 helpers carry nothing
   directly above, 17 carry 26 lines in all -- 10
   cfg attributes (the only attribute head attached
   to a helper) and 16 doc-comment lines, deepest
   linux_sandbox_test_env with cfg plus four doc
   lines.  Preceding item: closing_brace 102, use
   20, impl 12 (first method of its impl, Drop 3),
   const 6, type 1; never file_start.  Following
   item: fn 64 (in every case the next helper),
   attribute 45 (tokio::test 29, test 10, cfg 6 --
   the next test case), closing_brace 12, file_end
   11, doc_comment 5, struct 2, const 1, comment 1.
   Async 330 entries, sync 516; domains integration
   570/95, exec 192/32, support 54/9, doctor 30/5.

   The kind is the neighbourhood slot, the subject
   the neighbouring helper/item name or kind, the
   detail the of:/prev_end:/next_start:/total: marker
   or the attachment/item head, the first int the
   ordinal, gap, attached-line count or item
   distance, the second the file helper total,
   neighbour line, attribute count or item line.
   Goldens cross-check the row set against the
   round-81 context rows and pin every kind, domain
   and async count, the gap/attachment profile and
   the neighbour-kind vocabulary.  Nothing here runs
   a test; live replay of the 424 stays with the
   differential loop.

   Reuse: ococ has no codex live-test surface;
   nothing carried verbatim per lion criterion, no
   link to ocaml_opencode_lib.  New-write share:
   100% (helper adjacency data is upstream semantics
   copied 1:1; names and line positions only, no
   fixture values). *)

type helper_adjacency_kind =
  | Ordinal_in_file
  | Prev_gap
  | Next_gap
  | Attachment
  | Preceding_item
  | Following_item

type helper_adjacency_domain =
  | Doctor_helper
  | Integration_helper
  | Exec_helper
  | Support_helper

type live_helper_adjacency_case = {
  ha_file : string;
  ha_name : string;
  ha_line : int;
  ha_async : bool;
  ha_entries :
    (helper_adjacency_kind * string * string * int * int)
    list;
      (* neighbourhood slot, neighbour name or item
         kind, marker or head detail, ordinal/gap/
         count/distance, total/line/count, in
         neighbourhood order *)
}

let ha file name line async_ entries =
  {
    ha_file = file;
    ha_name = name;
    ha_line = line;
    ha_async = async_;
    ha_entries = entries;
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

let live_helper_adjacency_cases =
  [


    (* cli/tests/app_server.rs *)
    ha "cli/tests/app_server.rs" "codex_command" 14 false
      [ (Ordinal_in_file,"ordinal","of:1",1,1);
        (Prev_gap,"file_start","-",13,0);
        (Next_gap,"file_end","total:637",613,637);
        (Attachment,"none","-",0,0);
        (Preceding_item,"use","tempfile",2,12);
        (Following_item,"attribute","test",2,26) ];

    (* cli/tests/app_server_daemon/package.rs *)
    ha "cli/tests/app_server_daemon/package.rs" "packaged_daemon_launch" 21 false
      [ (Ordinal_in_file,"ordinal","of:1",1,1);
        (Prev_gap,"file_start","-",20,0);
        (Next_gap,"file_end","total:224",20,224);
        (Attachment,"none","-",0,0);
        (Preceding_item,"closing_brace","}",2,19);
        (Following_item,"attribute","test",2,206) ];

    (* cli/tests/app_server_daemon/support.rs *)
    ha "cli/tests/app_server_daemon/support.rs" "new" 24 false
      [ (Ordinal_in_file,"ordinal","of:7",1,7);
        (Prev_gap,"file_start","-",23,0);
        (Next_gap,"command","next_start:75",1,75);
        (Attachment,"none","-",0,0);
        (Preceding_item,"impl","TestDaemon",1,23);
        (Following_item,"fn","command",2,75) ];

    (* cli/tests/app_server_daemon/support.rs *)
    ha "cli/tests/app_server_daemon/support.rs" "command" 75 false
      [ (Ordinal_in_file,"ordinal","of:7",2,7);
        (Prev_gap,"new","prev_end:73",1,73);
        (Next_gap,"lifecycle","next_start:81",1,81);
        (Attachment,"none","-",0,0);
        (Preceding_item,"closing_brace","}",2,73);
        (Following_item,"fn","lifecycle",2,81) ];

    (* cli/tests/app_server_daemon/support.rs *)
    ha "cli/tests/app_server_daemon/support.rs" "lifecycle" 81 false
      [ (Ordinal_in_file,"ordinal","of:7",3,7);
        (Prev_gap,"command","prev_end:79",1,79);
        (Next_gap,"pid","next_start:94",1,94);
        (Attachment,"none","-",0,0);
        (Preceding_item,"closing_brace","}",2,79);
        (Following_item,"fn","pid",2,94) ];

    (* cli/tests/app_server_daemon/support.rs *)
    ha "cli/tests/app_server_daemon/support.rs" "pid" 94 false
      [ (Ordinal_in_file,"ordinal","of:7",4,7);
        (Prev_gap,"lifecycle","prev_end:92",1,92);
        (Next_gap,"drop","next_start:104",3,104);
        (Attachment,"none","-",0,0);
        (Preceding_item,"closing_brace","}",2,92);
        (Following_item,"closing_brace","}",1,101) ];

    (* cli/tests/app_server_daemon/support.rs *)
    ha "cli/tests/app_server_daemon/support.rs" "drop" 104 false
      [ (Ordinal_in_file,"ordinal","of:7",5,7);
        (Prev_gap,"pid","prev_end:100",3,100);
        (Next_gap,"signal","next_start:116",2,116);
        (Attachment,"none","-",0,0);
        (Preceding_item,"impl","Drop",1,103);
        (Following_item,"closing_brace","}",1,114) ];

    (* cli/tests/app_server_daemon/support.rs *)
    ha "cli/tests/app_server_daemon/support.rs" "signal" 116 false
      [ (Ordinal_in_file,"ordinal","of:7",6,7);
        (Prev_gap,"drop","prev_end:113",2,113);
        (Next_gap,"wait_for_exit","next_start:126",1,126);
        (Attachment,"none","-",0,0);
        (Preceding_item,"closing_brace","}",2,114);
        (Following_item,"fn","wait_for_exit",2,126) ];

    (* cli/tests/app_server_daemon/support.rs *)
    ha "cli/tests/app_server_daemon/support.rs" "wait_for_exit" 126 false
      [ (Ordinal_in_file,"ordinal","of:7",7,7);
        (Prev_gap,"signal","prev_end:124",1,124);
        (Next_gap,"file_end","total:140",0,140);
        (Attachment,"none","-",0,0);
        (Preceding_item,"closing_brace","}",2,124);
        (Following_item,"file_end","-",1,0) ];

    (* cli/tests/app_server_daemon_windows.rs *)
    ha "cli/tests/app_server_daemon_windows.rs" "drop" 56 false
      [ (Ordinal_in_file,"ordinal","of:1",1,1);
        (Prev_gap,"file_start","-",55,0);
        (Next_gap,"file_end","total:126",68,126);
        (Attachment,"none","-",0,0);
        (Preceding_item,"impl","Drop",1,55);
        (Following_item,"closing_brace","}",1,59) ];

    (* cli/tests/cloud_config.rs *)
    ha "cli/tests/cloud_config.rs" "for_backend" 59 true
      [ (Ordinal_in_file,"ordinal","of:8",1,8);
        (Prev_gap,"file_start","-",58,0);
        (Next_gap,"new","next_start:105",1,105);
        (Attachment,"none","-",0,0);
        (Preceding_item,"impl","CloudManagedConfigFixture",1,58);
        (Following_item,"fn","new",2,105) ];

    (* cli/tests/cloud_config.rs *)
    ha "cli/tests/cloud_config.rs" "new" 105 true
      [ (Ordinal_in_file,"ordinal","of:8",2,8);
        (Prev_gap,"for_backend","prev_end:103",1,103);
        (Next_gap,"command","next_start:142",1,142);
        (Attachment,"none","-",0,0);
        (Preceding_item,"closing_brace","}",2,103);
        (Following_item,"fn","command",2,142) ];

    (* cli/tests/cloud_config.rs *)
    ha "cli/tests/cloud_config.rs" "command" 142 false
      [ (Ordinal_in_file,"ordinal","of:8",3,8);
        (Prev_gap,"new","prev_end:140",1,140);
        (Next_gap,"output","next_start:160",1,160);
        (Attachment,"none","-",0,0);
        (Preceding_item,"closing_brace","}",2,140);
        (Following_item,"fn","output",2,160) ];

    (* cli/tests/cloud_config.rs *)
    ha "cli/tests/cloud_config.rs" "output" 160 true
      [ (Ordinal_in_file,"ordinal","of:8",4,8);
        (Prev_gap,"command","prev_end:158",1,158);
        (Next_gap,"assert_user_config_unchanged","next_start:173",1,173);
        (Attachment,"none","-",0,0);
        (Preceding_item,"closing_brace","}",2,158);
        (Following_item,"fn","assert_user_config_unchanged",2,173) ];

    (* cli/tests/cloud_config.rs *)
    ha "cli/tests/cloud_config.rs" "assert_user_config_unchanged" 173 false
      [ (Ordinal_in_file,"ordinal","of:8",5,8);
        (Prev_gap,"output","prev_end:171",1,171);
        (Next_gap,"mock_startup_bundle","next_start:475",295,475);
        (Attachment,"none","-",0,0);
        (Preceding_item,"closing_brace","}",2,171);
        (Following_item,"closing_brace","}",1,180) ];

    (* cli/tests/cloud_config.rs *)
    ha "cli/tests/cloud_config.rs" "mock_startup_bundle" 475 true
      [ (Ordinal_in_file,"ordinal","of:8",6,8);
        (Prev_gap,"assert_user_config_unchanged","prev_end:179",295,179);
        (Next_gap,"successful_json","next_start:535",43,535);
        (Attachment,"none","-",0,0);
        (Preceding_item,"closing_brace","}",2,473);
        (Following_item,"attribute","tokio::test",2,493) ];

    (* cli/tests/cloud_config.rs *)
    ha "cli/tests/cloud_config.rs" "successful_json" 535 true
      [ (Ordinal_in_file,"ordinal","of:8",7,8);
        (Prev_gap,"mock_startup_bundle","prev_end:491",43,491);
        (Next_gap,"check_registration","next_start:764",224,764);
        (Attachment,"none","-",0,0);
        (Preceding_item,"closing_brace","}",2,533);
        (Following_item,"attribute","tokio::test",2,541) ];

    (* cli/tests/cloud_config.rs *)
    ha "cli/tests/cloud_config.rs" "check_registration" 764 true
      [ (Ordinal_in_file,"ordinal","of:8",8,8);
        (Prev_gap,"successful_json","prev_end:539",224,539);
        (Next_gap,"file_end","total:809",0,809);
        (Attachment,"none","-",0,0);
        (Preceding_item,"closing_brace","}",2,762);
        (Following_item,"file_end","-",1,0) ];

    (* cli/tests/common/remote_exec.rs *)
    ha "cli/tests/common/remote_exec.rs" "start" 38 true
      [ (Ordinal_in_file,"ordinal","of:2",1,2);
        (Prev_gap,"file_start","-",37,0);
        (Next_gap,"caller_command","next_start:109",1,109);
        (Attachment,"none","-",0,0);
        (Preceding_item,"impl","RemoteExecFixture",1,37);
        (Following_item,"fn","caller_command",2,109) ];

    (* cli/tests/common/remote_exec.rs *)
    ha "cli/tests/common/remote_exec.rs" "caller_command" 109 false
      [ (Ordinal_in_file,"ordinal","of:2",2,2);
        (Prev_gap,"start","prev_end:107",1,107);
        (Next_gap,"file_end","total:117",1,117);
        (Attachment,"none","-",0,0);
        (Preceding_item,"closing_brace","}",2,107);
        (Following_item,"closing_brace","}",1,117) ];

    (* cli/tests/daemon_startup.rs *)
    ha "cli/tests/daemon_startup.rs" "check_terminal_resume_procfs" 16 false
      [ (Ordinal_in_file,"ordinal","of:2",1,2);
        (Prev_gap,"file_start","-",15,0);
        (Next_gap,"daemon_startup","next_start:241",195,241);
        (Attachment,"attribute","cfg",1,1);
        (Preceding_item,"const","LEGACY_RESUME_TOKEN",3,13);
        (Following_item,"attribute","tokio::test",2,47) ];

    (* cli/tests/daemon_startup.rs *)
    ha "cli/tests/daemon_startup.rs" "daemon_startup" 241 true
      [ (Ordinal_in_file,"ordinal","of:2",2,2);
        (Prev_gap,"check_terminal_resume_procfs","prev_end:45",195,45);
        (Next_gap,"file_end","total:976",0,976);
        (Attachment,"none","-",0,0);
        (Preceding_item,"closing_brace","}",2,239);
        (Following_item,"file_end","-",1,0) ];

    (* cli/tests/debug_clear_memories.rs *)
    ha "cli/tests/debug_clear_memories.rs" "codex_command" 9 false
      [ (Ordinal_in_file,"ordinal","of:1",1,1);
        (Prev_gap,"file_start","-",8,0);
        (Next_gap,"file_end","total:185",172,185);
        (Attachment,"none","-",0,0);
        (Preceding_item,"use","tempfile",2,7);
        (Following_item,"attribute","tokio::test",2,15) ];

    (* cli/tests/debug_models.rs *)
    ha "cli/tests/debug_models.rs" "codex_command" 6 false
      [ (Ordinal_in_file,"ordinal","of:1",1,1);
        (Prev_gap,"file_start","-",5,0);
        (Next_gap,"file_end","total:40",30,40);
        (Attachment,"none","-",0,0);
        (Preceding_item,"use","tempfile",2,4);
        (Following_item,"attribute","test",2,12) ];

    (* cli/tests/doctor_enterprise_network.rs *)
    ha "cli/tests/doctor_enterprise_network.rs" "local_provider" 24 true
      [ (Ordinal_in_file,"ordinal","of:3",1,3);
        (Prev_gap,"file_start","-",23,0);
        (Next_gap,"local_command","next_start:46",1,46);
        (Attachment,"none","-",0,0);
        (Preceding_item,"use","wiremock",2,22);
        (Following_item,"fn","local_command",2,46) ];

    (* cli/tests/doctor_enterprise_network.rs *)
    ha "cli/tests/doctor_enterprise_network.rs" "local_command" 46 false
      [ (Ordinal_in_file,"ordinal","of:3",2,3);
        (Prev_gap,"local_provider","prev_end:44",1,44);
        (Next_gap,"doctor_report","next_start:454",380,454);
        (Attachment,"none","-",0,0);
        (Preceding_item,"closing_brace","}",2,44);
        (Following_item,"attribute","tokio::test",2,75) ];

    (* cli/tests/doctor_enterprise_network.rs *)
    ha "cli/tests/doctor_enterprise_network.rs" "doctor_report" 454 false
      [ (Ordinal_in_file,"ordinal","of:3",3,3);
        (Prev_gap,"local_command","prev_end:73",380,73);
        (Next_gap,"file_end","total:463",0,463);
        (Attachment,"attribute","cfg",1,1);
        (Preceding_item,"closing_brace","}",3,451);
        (Following_item,"file_end","-",1,0) ];

    (* cli/tests/doctor_path_safety.rs *)
    ha "cli/tests/doctor_path_safety.rs" "new" 36 false
      [ (Ordinal_in_file,"ordinal","of:2",1,2);
        (Prev_gap,"file_start","-",35,0);
        (Next_gap,"command","next_start:118",1,118);
        (Attachment,"none","-",0,0);
        (Preceding_item,"impl","Fixture",1,35);
        (Following_item,"fn","command",2,118) ];

    (* cli/tests/doctor_path_safety.rs *)
    ha "cli/tests/doctor_path_safety.rs" "command" 118 false
      [ (Ordinal_in_file,"ordinal","of:2",2,2);
        (Prev_gap,"new","prev_end:116",1,116);
        (Next_gap,"file_end","total:689",537,689);
        (Attachment,"none","-",0,0);
        (Preceding_item,"closing_brace","}",2,116);
        (Following_item,"closing_brace","}",1,153) ];

    (* cli/tests/exec_server.rs *)
    ha "cli/tests/exec_server.rs" "codex_command" 64 false
      [ (Ordinal_in_file,"ordinal","of:8",1,8);
        (Prev_gap,"file_start","-",63,0);
        (Next_gap,"assert_pat_registry_reload","next_start:219",150,219);
        (Attachment,"none","-",0,0);
        (Preceding_item,"use","wiremock",2,62);
        (Following_item,"attribute","test",2,70) ];

    (* cli/tests/exec_server.rs *)
    ha "cli/tests/exec_server.rs" "assert_pat_registry_reload" 219 true
      [ (Ordinal_in_file,"ordinal","of:8",2,8);
        (Prev_gap,"codex_command","prev_end:68",150,68);
        (Next_gap,"accept_parent_lifetime_websocket","next_start:1041",618,1041);
        (Attachment,"none","-",0,0);
        (Preceding_item,"closing_brace","}",2,217);
        (Following_item,"attribute","tokio::test",2,424) ];

    (* cli/tests/exec_server.rs *)
    ha "cli/tests/exec_server.rs" "accept_parent_lifetime_websocket" 1041 true
      [ (Ordinal_in_file,"ordinal","of:8",3,8);
        (Prev_gap,"assert_pat_registry_reload","prev_end:422",618,422);
        (Next_gap,"registered_parent_lifetime_executor_public_key","next_start:1054",1,1054);
        (Attachment,"none","-",0,0);
        (Preceding_item,"closing_brace","}",2,1039);
        (Following_item,"fn","registered_parent_lifetime_executor_public_key",2,1054) ];

    (* cli/tests/exec_server.rs *)
    ha "cli/tests/exec_server.rs" "registered_parent_lifetime_executor_public_key" 1054 true
      [ (Ordinal_in_file,"ordinal","of:8",4,8);
        (Prev_gap,"accept_parent_lifetime_websocket","prev_end:1052",1,1052);
        (Next_gap,"proxy_parent_lifetime_relay","next_start:1069",1,1069);
        (Attachment,"none","-",0,0);
        (Preceding_item,"closing_brace","}",2,1052);
        (Following_item,"fn","proxy_parent_lifetime_relay",2,1069) ];

    (* cli/tests/exec_server.rs *)
    ha "cli/tests/exec_server.rs" "proxy_parent_lifetime_relay" 1069 true
      [ (Ordinal_in_file,"ordinal","of:8",5,8);
        (Prev_gap,"registered_parent_lifetime_executor_public_key","prev_end:1067",1,1067);
        (Next_gap,"send_json_line","next_start:1241",150,1241);
        (Attachment,"none","-",0,0);
        (Preceding_item,"closing_brace","}",2,1067);
        (Following_item,"attribute","tokio::test",2,1092) ];

    (* cli/tests/exec_server.rs *)
    ha "cli/tests/exec_server.rs" "send_json_line" 1241 true
      [ (Ordinal_in_file,"ordinal","of:8",6,8);
        (Prev_gap,"proxy_parent_lifetime_relay","prev_end:1090",150,1090);
        (Next_gap,"wait_for_response","next_start:1300",49,1300);
        (Attachment,"none","-",0,0);
        (Preceding_item,"closing_brace","}",2,1239);
        (Following_item,"attribute","cfg",2,1252) ];

    (* cli/tests/exec_server.rs *)
    ha "cli/tests/exec_server.rs" "wait_for_response" 1300 true
      [ (Ordinal_in_file,"ordinal","of:8",7,8);
        (Prev_gap,"send_json_line","prev_end:1250",49,1250);
        (Next_gap,"assert_metric_point","next_start:1320",1,1320);
        (Attachment,"none","-",0,0);
        (Preceding_item,"closing_brace","}",2,1298);
        (Following_item,"fn","assert_metric_point",2,1320) ];

    (* cli/tests/exec_server.rs *)
    ha "cli/tests/exec_server.rs" "assert_metric_point" 1320 false
      [ (Ordinal_in_file,"ordinal","of:8",8,8);
        (Prev_gap,"wait_for_response","prev_end:1318",1,1318);
        (Next_gap,"file_end","total:1360",0,1360);
        (Attachment,"none","-",0,0);
        (Preceding_item,"closing_brace","}",2,1318);
        (Following_item,"file_end","-",1,0) ];

    (* cli/tests/features.rs *)
    ha "cli/tests/features.rs" "codex_command" 22 false
      [ (Ordinal_in_file,"ordinal","of:1",1,1);
        (Prev_gap,"file_start","-",21,0);
        (Next_gap,"file_end","total:583",557,583);
        (Attachment,"none","-",0,0);
        (Preceding_item,"use","wiremock",2,20);
        (Following_item,"attribute","test",2,28) ];

    (* cli/tests/login.rs *)
    ha "cli/tests/login.rs" "codex_command" 33 false
      [ (Ordinal_in_file,"ordinal","of:4",1,4);
        (Prev_gap,"file_start","-",32,0);
        (Next_gap,"workload_identity_command","next_start:39",1,39);
        (Attachment,"none","-",0,0);
        (Preceding_item,"use","wiremock",2,31);
        (Following_item,"fn","workload_identity_command",2,39) ];

    (* cli/tests/login.rs *)
    ha "cli/tests/login.rs" "workload_identity_command" 39 false
      [ (Ordinal_in_file,"ordinal","of:4",2,4);
        (Prev_gap,"codex_command","prev_end:37",1,37);
        (Next_gap,"write_file_auth_config","next_start:51",1,51);
        (Attachment,"none","-",0,0);
        (Preceding_item,"closing_brace","}",2,37);
        (Following_item,"fn","write_file_auth_config",2,51) ];

    (* cli/tests/login.rs *)
    ha "cli/tests/login.rs" "write_file_auth_config" 51 false
      [ (Ordinal_in_file,"ordinal","of:4",3,4);
        (Prev_gap,"workload_identity_command","prev_end:49",1,49);
        (Next_gap,"read_auth_json","next_start:59",1,59);
        (Attachment,"none","-",0,0);
        (Preceding_item,"closing_brace","}",2,49);
        (Following_item,"fn","read_auth_json",2,59) ];

    (* cli/tests/login.rs *)
    ha "cli/tests/login.rs" "read_auth_json" 59 false
      [ (Ordinal_in_file,"ordinal","of:4",4,4);
        (Prev_gap,"write_file_auth_config","prev_end:57",1,57);
        (Next_gap,"file_end","total:667",605,667);
        (Attachment,"none","-",0,0);
        (Preceding_item,"closing_brace","}",2,57);
        (Following_item,"const","SITES_GIT_REQUEST",2,64) ];

    (* cli/tests/marketplace_add.rs *)
    ha "cli/tests/marketplace_add.rs" "codex_command" 11 false
      [ (Ordinal_in_file,"ordinal","of:2",1,2);
        (Prev_gap,"file_start","-",10,0);
        (Next_gap,"write_marketplace_source","next_start:17",1,17);
        (Attachment,"none","-",0,0);
        (Preceding_item,"use","tempfile",2,9);
        (Following_item,"fn","write_marketplace_source",2,17) ];

    (* cli/tests/marketplace_add.rs *)
    ha "cli/tests/marketplace_add.rs" "write_marketplace_source" 17 false
      [ (Ordinal_in_file,"ordinal","of:2",2,2);
        (Prev_gap,"codex_command","prev_end:15",1,15);
        (Next_gap,"file_end","total:253",212,253);
        (Attachment,"none","-",0,0);
        (Preceding_item,"closing_brace","}",2,15);
        (Following_item,"attribute","tokio::test",2,43) ];

    (* cli/tests/marketplace_remove.rs *)
    ha "cli/tests/marketplace_remove.rs" "codex_command" 12 false
      [ (Ordinal_in_file,"ordinal","of:3",1,3);
        (Prev_gap,"file_start","-",11,0);
        (Next_gap,"configured_marketplace_update","next_start:18",1,18);
        (Attachment,"none","-",0,0);
        (Preceding_item,"use","tempfile",2,10);
        (Following_item,"fn","configured_marketplace_update",2,18) ];

    (* cli/tests/marketplace_remove.rs *)
    ha "cli/tests/marketplace_remove.rs" "configured_marketplace_update" 18 false
      [ (Ordinal_in_file,"ordinal","of:3",2,3);
        (Prev_gap,"codex_command","prev_end:16",1,16);
        (Next_gap,"write_installed_marketplace","next_start:27",1,27);
        (Attachment,"none","-",0,0);
        (Preceding_item,"closing_brace","}",2,16);
        (Following_item,"fn","write_installed_marketplace",2,27) ];

    (* cli/tests/marketplace_remove.rs *)
    ha "cli/tests/marketplace_remove.rs" "write_installed_marketplace" 27 false
      [ (Ordinal_in_file,"ordinal","of:3",3,3);
        (Prev_gap,"configured_marketplace_update","prev_end:25",1,25);
        (Next_gap,"file_end","total:127",94,127);
        (Attachment,"none","-",0,0);
        (Preceding_item,"closing_brace","}",2,25);
        (Following_item,"attribute","tokio::test",2,35) ];

    (* cli/tests/marketplace_upgrade.rs *)
    ha "cli/tests/marketplace_upgrade.rs" "codex_command" 10 false
      [ (Ordinal_in_file,"ordinal","of:1",1,1);
        (Prev_gap,"file_start","-",9,0);
        (Next_gap,"file_end","total:118",104,118);
        (Attachment,"none","-",0,0);
        (Preceding_item,"use","tempfile",2,8);
        (Following_item,"attribute","tokio::test",2,16) ];

    (* cli/tests/mcp_add_remove.rs *)
    ha "cli/tests/mcp_add_remove.rs" "codex_command" 17 false
      [ (Ordinal_in_file,"ordinal","of:1",1,1);
        (Prev_gap,"file_start","-",16,0);
        (Next_gap,"file_end","total:647",626,647);
        (Attachment,"none","-",0,0);
        (Preceding_item,"use","wiremock",2,15);
        (Following_item,"attribute","tokio::test",2,23) ];

    (* cli/tests/mcp_list.rs *)
    ha "cli/tests/mcp_list.rs" "codex_command" 32 false
      [ (Ordinal_in_file,"ordinal","of:2",1,2);
        (Prev_gap,"file_start","-",31,0);
        (Next_gap,"configure_http_oauth_server","next_start:38",1,38);
        (Attachment,"none","-",0,0);
        (Preceding_item,"use","wiremock",2,30);
        (Following_item,"fn","configure_http_oauth_server",2,38) ];

    (* cli/tests/mcp_list.rs *)
    ha "cli/tests/mcp_list.rs" "configure_http_oauth_server" 38 true
      [ (Ordinal_in_file,"ordinal","of:2",2,2);
        (Prev_gap,"codex_command","prev_end:36",1,36);
        (Next_gap,"file_end","total:587",539,587);
        (Attachment,"none","-",0,0);
        (Preceding_item,"closing_brace","}",2,36);
        (Following_item,"attribute","test",2,50) ];

    (* cli/tests/mcp_login.rs *)
    ha "cli/tests/mcp_login.rs" "new" 41 true
      [ (Ordinal_in_file,"ordinal","of:9",1,9);
        (Prev_gap,"file_start","-",40,0);
        (Next_gap,"with_scopes","next_start:45",1,45);
        (Attachment,"none","-",0,0);
        (Preceding_item,"impl","Fixture",1,40);
        (Following_item,"fn","with_scopes",2,45) ];

    (* cli/tests/mcp_login.rs *)
    ha "cli/tests/mcp_login.rs" "with_scopes" 45 true
      [ (Ordinal_in_file,"ordinal","of:9",2,9);
        (Prev_gap,"new","prev_end:43",1,43);
        (Next_gap,"mount_oauth","next_start:75",1,75);
        (Attachment,"none","-",0,0);
        (Preceding_item,"closing_brace","}",2,43);
        (Following_item,"fn","mount_oauth",2,75) ];

    (* cli/tests/mcp_login.rs *)
    ha "cli/tests/mcp_login.rs" "mount_oauth" 75 true
      [ (Ordinal_in_file,"ordinal","of:9",3,9);
        (Prev_gap,"with_scopes","prev_end:73",1,73);
        (Next_gap,"mount_resource_metadata","next_start:112",1,112);
        (Attachment,"none","-",0,0);
        (Preceding_item,"closing_brace","}",2,73);
        (Following_item,"fn","mount_resource_metadata",2,112) ];

    (* cli/tests/mcp_login.rs *)
    ha "cli/tests/mcp_login.rs" "mount_resource_metadata" 112 true
      [ (Ordinal_in_file,"ordinal","of:9",4,9);
        (Prev_gap,"mount_oauth","prev_end:110",1,110);
        (Next_gap,"start","next_start:136",1,136);
        (Attachment,"none","-",0,0);
        (Preceding_item,"closing_brace","}",2,110);
        (Following_item,"fn","start",2,136) ];

    (* cli/tests/mcp_login.rs *)
    ha "cli/tests/mcp_login.rs" "start" 136 true
      [ (Ordinal_in_file,"ordinal","of:9",5,9);
        (Prev_gap,"mount_resource_metadata","prev_end:134",1,134);
        (Next_gap,"read_authorization_url","next_start:173",2,173);
        (Attachment,"none","-",0,0);
        (Preceding_item,"closing_brace","}",2,134);
        (Following_item,"closing_brace","}",1,171) ];

    (* cli/tests/mcp_login.rs *)
    ha "cli/tests/mcp_login.rs" "read_authorization_url" 173 true
      [ (Ordinal_in_file,"ordinal","of:9",6,9);
        (Prev_gap,"start","prev_end:170",2,170);
        (Next_gap,"callback","next_start:201",9,201);
        (Attachment,"none","-",0,0);
        (Preceding_item,"closing_brace","}",2,171);
        (Following_item,"struct","Login",2,193) ];

    (* cli/tests/mcp_login.rs *)
    ha "cli/tests/mcp_login.rs" "callback" 201 false
      [ (Ordinal_in_file,"ordinal","of:9",7,9);
        (Prev_gap,"read_authorization_url","prev_end:191",9,191);
        (Next_gap,"finish","next_start:212",1,212);
        (Attachment,"none","-",0,0);
        (Preceding_item,"impl","Login",1,200);
        (Following_item,"fn","finish",2,212) ];

    (* cli/tests/mcp_login.rs *)
    ha "cli/tests/mcp_login.rs" "finish" 212 true
      [ (Ordinal_in_file,"ordinal","of:9",8,9);
        (Prev_gap,"callback","prev_end:210",1,210);
        (Next_gap,"assert_no_browser_exchanges_pasted_callback_and_saves_credentials","next_start:332",108,332);
        (Attachment,"none","-",0,0);
        (Preceding_item,"closing_brace","}",2,210);
        (Following_item,"closing_brace","}",1,224) ];

    (* cli/tests/mcp_login.rs *)
    ha "cli/tests/mcp_login.rs" "assert_no_browser_exchanges_pasted_callback_and_saves_credentials" 332 true
      [ (Ordinal_in_file,"ordinal","of:9",9,9);
        (Prev_gap,"finish","prev_end:223",108,223);
        (Next_gap,"file_end","total:632",219,632);
        (Attachment,"none","-",0,0);
        (Preceding_item,"closing_brace","}",2,330);
        (Following_item,"attribute","tokio::test",2,415) ];

    (* cli/tests/plugin_cli.rs *)
    ha "cli/tests/plugin_cli.rs" "marketplace_list_row" 38 false
      [ (Ordinal_in_file,"ordinal","of:27",1,27);
        (Prev_gap,"file_start","-",37,0);
        (Next_gap,"codex_command","next_start:46",1,46);
        (Attachment,"none","-",0,0);
        (Preceding_item,"const","MARKETPLACE_LIST_HEADER",2,36);
        (Following_item,"fn","codex_command",2,46) ];

    (* cli/tests/plugin_cli.rs *)
    ha "cli/tests/plugin_cli.rs" "codex_command" 46 false
      [ (Ordinal_in_file,"ordinal","of:27",2,27);
        (Prev_gap,"marketplace_list_row","prev_end:44",1,44);
        (Next_gap,"codex_command_in","next_start:53",1,53);
        (Attachment,"none","-",0,0);
        (Preceding_item,"closing_brace","}",2,44);
        (Following_item,"fn","codex_command_in",2,53) ];

    (* cli/tests/plugin_cli.rs *)
    ha "cli/tests/plugin_cli.rs" "codex_command_in" 53 false
      [ (Ordinal_in_file,"ordinal","of:27",3,27);
        (Prev_gap,"codex_command","prev_end:51",1,51);
        (Next_gap,"configured_local_marketplace","next_start:59",1,59);
        (Attachment,"none","-",0,0);
        (Preceding_item,"closing_brace","}",2,51);
        (Following_item,"fn","configured_local_marketplace",2,59) ];

    (* cli/tests/plugin_cli.rs *)
    ha "cli/tests/plugin_cli.rs" "configured_local_marketplace" 59 false
      [ (Ordinal_in_file,"ordinal","of:27",4,27);
        (Prev_gap,"codex_command_in","prev_end:57",1,57);
        (Next_gap,"write_plugins_enabled_config","next_start:68",1,68);
        (Attachment,"none","-",0,0);
        (Preceding_item,"closing_brace","}",2,57);
        (Following_item,"fn","write_plugins_enabled_config",2,68) ];

    (* cli/tests/plugin_cli.rs *)
    ha "cli/tests/plugin_cli.rs" "write_plugins_enabled_config" 68 false
      [ (Ordinal_in_file,"ordinal","of:27",5,27);
        (Prev_gap,"configured_local_marketplace","prev_end:66",1,66);
        (Next_gap,"write_marketplace_source_with_manifest","next_start:78",1,78);
        (Attachment,"none","-",0,0);
        (Preceding_item,"closing_brace","}",2,66);
        (Following_item,"fn","write_marketplace_source_with_manifest",2,78) ];

    (* cli/tests/plugin_cli.rs *)
    ha "cli/tests/plugin_cli.rs" "write_marketplace_source_with_manifest" 78 false
      [ (Ordinal_in_file,"ordinal","of:27",6,27);
        (Prev_gap,"write_plugins_enabled_config","prev_end:76",1,76);
        (Next_gap,"write_marketplace_source","next_start:99",1,99);
        (Attachment,"none","-",0,0);
        (Preceding_item,"closing_brace","}",2,76);
        (Following_item,"fn","write_marketplace_source",2,99) ];

    (* cli/tests/plugin_cli.rs *)
    ha "cli/tests/plugin_cli.rs" "write_marketplace_source" 99 false
      [ (Ordinal_in_file,"ordinal","of:27",7,27);
        (Prev_gap,"write_marketplace_source_with_manifest","prev_end:97",1,97);
        (Next_gap,"write_marketplace_source_with_explicit_empty_products","next_start:117",1,117);
        (Attachment,"none","-",0,0);
        (Preceding_item,"closing_brace","}",2,97);
        (Following_item,"fn","write_marketplace_source_with_explicit_empty_products",2,117) ];

    (* cli/tests/plugin_cli.rs *)
    ha "cli/tests/plugin_cli.rs" "write_marketplace_source_with_explicit_empty_products" 117 false
      [ (Ordinal_in_file,"ordinal","of:27",8,27);
        (Prev_gap,"write_marketplace_source","prev_end:115",1,115);
        (Next_gap,"setup_local_marketplace","next_start:138",1,138);
        (Attachment,"none","-",0,0);
        (Preceding_item,"closing_brace","}",2,115);
        (Following_item,"fn","setup_local_marketplace",2,138) ];

    (* cli/tests/plugin_cli.rs *)
    ha "cli/tests/plugin_cli.rs" "setup_local_marketplace" 138 false
      [ (Ordinal_in_file,"ordinal","of:27",9,27);
        (Prev_gap,"write_marketplace_source_with_explicit_empty_products","prev_end:136",1,136);
        (Next_gap,"setup_unconfigured_local_marketplace","next_start:152",1,152);
        (Attachment,"none","-",0,0);
        (Preceding_item,"closing_brace","}",2,136);
        (Following_item,"fn","setup_unconfigured_local_marketplace",2,152) ];

    (* cli/tests/plugin_cli.rs *)
    ha "cli/tests/plugin_cli.rs" "setup_unconfigured_local_marketplace" 152 false
      [ (Ordinal_in_file,"ordinal","of:27",10,27);
        (Prev_gap,"setup_local_marketplace","prev_end:150",1,150);
        (Next_gap,"setup_local_marketplace_with_explicit_empty_products","next_start:160",1,160);
        (Attachment,"none","-",0,0);
        (Preceding_item,"closing_brace","}",2,150);
        (Following_item,"fn","setup_local_marketplace_with_explicit_empty_products",2,160) ];

    (* cli/tests/plugin_cli.rs *)
    ha "cli/tests/plugin_cli.rs" "setup_local_marketplace_with_explicit_empty_products" 160 false
      [ (Ordinal_in_file,"ordinal","of:27",11,27);
        (Prev_gap,"setup_unconfigured_local_marketplace","prev_end:158",1,158);
        (Next_gap,"setup_configured_marketplace_without_manifest","next_start:174",1,174);
        (Attachment,"none","-",0,0);
        (Preceding_item,"closing_brace","}",2,158);
        (Following_item,"fn","setup_configured_marketplace_without_manifest",2,174) ];

    (* cli/tests/plugin_cli.rs *)
    ha "cli/tests/plugin_cli.rs" "setup_configured_marketplace_without_manifest" 174 false
      [ (Ordinal_in_file,"ordinal","of:27",12,27);
        (Prev_gap,"setup_local_marketplace_with_explicit_empty_products","prev_end:172",1,172);
        (Next_gap,"setup_configured_marketplace_with_malformed_manifest","next_start:187",1,187);
        (Attachment,"none","-",0,0);
        (Preceding_item,"closing_brace","}",2,172);
        (Following_item,"fn","setup_configured_marketplace_with_malformed_manifest",2,187) ];

    (* cli/tests/plugin_cli.rs *)
    ha "cli/tests/plugin_cli.rs" "setup_configured_marketplace_with_malformed_manifest" 187 false
      [ (Ordinal_in_file,"ordinal","of:27",13,27);
        (Prev_gap,"setup_configured_marketplace_without_manifest","prev_end:185",1,185);
        (Next_gap,"setup_local_marketplace_with_implicit_system_roots","next_start:209",1,209);
        (Attachment,"none","-",0,0);
        (Preceding_item,"closing_brace","}",2,185);
        (Following_item,"fn","setup_local_marketplace_with_implicit_system_roots",2,209) ];

    (* cli/tests/plugin_cli.rs *)
    ha "cli/tests/plugin_cli.rs" "setup_local_marketplace_with_implicit_system_roots" 209 false
      [ (Ordinal_in_file,"ordinal","of:27",14,27);
        (Prev_gap,"setup_configured_marketplace_with_malformed_manifest","prev_end:207",1,207);
        (Next_gap,"setup_custom_marketplace_under_implicit_system_root","next_start:244",1,244);
        (Attachment,"none","-",0,0);
        (Preceding_item,"closing_brace","}",2,207);
        (Following_item,"fn","setup_custom_marketplace_under_implicit_system_root",2,244) ];

    (* cli/tests/plugin_cli.rs *)
    ha "cli/tests/plugin_cli.rs" "setup_custom_marketplace_under_implicit_system_root" 244 false
      [ (Ordinal_in_file,"ordinal","of:27",15,27);
        (Prev_gap,"setup_local_marketplace_with_implicit_system_roots","prev_end:242",1,242);
        (Next_gap,"remove_installed_plugin_config","next_start:264",1,264);
        (Attachment,"none","-",0,0);
        (Preceding_item,"closing_brace","}",2,242);
        (Following_item,"fn","remove_installed_plugin_config",2,264) ];

    (* cli/tests/plugin_cli.rs *)
    ha "cli/tests/plugin_cli.rs" "remove_installed_plugin_config" 264 false
      [ (Ordinal_in_file,"ordinal","of:27",16,27);
        (Prev_gap,"setup_custom_marketplace_under_implicit_system_root","prev_end:262",1,262);
        (Next_gap,"setup_configured_local_marketplace_with_missing_source","next_start:288",1,288);
        (Attachment,"none","-",0,0);
        (Preceding_item,"closing_brace","}",2,262);
        (Following_item,"fn","setup_configured_local_marketplace_with_missing_source",2,288) ];

    (* cli/tests/plugin_cli.rs *)
    ha "cli/tests/plugin_cli.rs" "setup_configured_local_marketplace_with_missing_source" 288 false
      [ (Ordinal_in_file,"ordinal","of:27",17,27);
        (Prev_gap,"remove_installed_plugin_config","prev_end:286",1,286);
        (Next_gap,"setup_configured_local_marketplace_with_invalid_name","next_start:302",1,302);
        (Attachment,"none","-",0,0);
        (Preceding_item,"closing_brace","}",2,286);
        (Following_item,"fn","setup_configured_local_marketplace_with_invalid_name",2,302) ];

    (* cli/tests/plugin_cli.rs *)
    ha "cli/tests/plugin_cli.rs" "setup_configured_local_marketplace_with_invalid_name" 302 false
      [ (Ordinal_in_file,"ordinal","of:27",18,27);
        (Prev_gap,"setup_configured_local_marketplace_with_missing_source","prev_end:300",1,300);
        (Next_gap,"assert_configured_marketplace_snapshot_failure","next_start:317",1,317);
        (Attachment,"none","-",0,0);
        (Preceding_item,"closing_brace","}",2,300);
        (Following_item,"fn","assert_configured_marketplace_snapshot_failure",2,317) ];

    (* cli/tests/plugin_cli.rs *)
    ha "cli/tests/plugin_cli.rs" "assert_configured_marketplace_snapshot_failure" 317 false
      [ (Ordinal_in_file,"ordinal","of:27",19,27);
        (Prev_gap,"setup_configured_local_marketplace_with_invalid_name","prev_end:315",1,315);
        (Next_gap,"assert_marketplace_failure","next_start:332",1,332);
        (Attachment,"none","-",0,0);
        (Preceding_item,"closing_brace","}",2,315);
        (Following_item,"fn","assert_marketplace_failure",2,332) ];

    (* cli/tests/plugin_cli.rs *)
    ha "cli/tests/plugin_cli.rs" "assert_marketplace_failure" 332 false
      [ (Ordinal_in_file,"ordinal","of:27",20,27);
        (Prev_gap,"assert_configured_marketplace_snapshot_failure","prev_end:330",1,330);
        (Next_gap,"assert_plugin_list_succeeds_when_stdout_closes_early","next_start:654",309,654);
        (Attachment,"none","-",0,0);
        (Preceding_item,"closing_brace","}",2,330);
        (Following_item,"attribute","tokio::test",2,346) ];

    (* cli/tests/plugin_cli.rs *)
    ha "cli/tests/plugin_cli.rs" "assert_plugin_list_succeeds_when_stdout_closes_early" 654 true
      [ (Ordinal_in_file,"ordinal","of:27",21,27);
        (Prev_gap,"assert_marketplace_failure","prev_end:344",309,344);
        (Next_gap,"sample_remote_plugin_bundle","next_start:1194",493,1194);
        (Attachment,"none","-",0,0);
        (Preceding_item,"closing_brace","}",2,652);
        (Following_item,"attribute","tokio::test",2,702) ];

    (* cli/tests/plugin_cli.rs *)
    ha "cli/tests/plugin_cli.rs" "sample_remote_plugin_bundle" 1194 false
      [ (Ordinal_in_file,"ordinal","of:27",22,27);
        (Prev_gap,"assert_plugin_list_succeeds_when_stdout_closes_early","prev_end:700",493,700);
        (Next_gap,"new","next_start:1222",8,1222);
        (Attachment,"none","-",0,0);
        (Preceding_item,"const","PLUGIN_KEY",2,1192);
        (Following_item,"struct","RemoteMarketplaceFixture",2,1215) ];

    (* cli/tests/plugin_cli.rs *)
    ha "cli/tests/plugin_cli.rs" "new" 1222 true
      [ (Ordinal_in_file,"ordinal","of:27",23,27);
        (Prev_gap,"sample_remote_plugin_bundle","prev_end:1213",8,1213);
        (Next_gap,"write_local_curated_marketplace","next_start:1262",1,1262);
        (Attachment,"none","-",0,0);
        (Preceding_item,"impl","RemoteMarketplaceFixture",1,1221);
        (Following_item,"fn","write_local_curated_marketplace",2,1262) ];

    (* cli/tests/plugin_cli.rs *)
    ha "cli/tests/plugin_cli.rs" "write_local_curated_marketplace" 1262 false
      [ (Ordinal_in_file,"ordinal","of:27",24,27);
        (Prev_gap,"new","prev_end:1260",1,1260);
        (Next_gap,"run","next_start:1295",1,1295);
        (Attachment,"none","-",0,0);
        (Preceding_item,"closing_brace","}",2,1260);
        (Following_item,"fn","run",2,1295) ];

    (* cli/tests/plugin_cli.rs *)
    ha "cli/tests/plugin_cli.rs" "run" 1295 true
      [ (Ordinal_in_file,"ordinal","of:27",25,27);
        (Prev_gap,"write_local_curated_marketplace","prev_end:1293",1,1293);
        (Next_gap,"success","next_start:1309",1,1309);
        (Attachment,"none","-",0,0);
        (Preceding_item,"closing_brace","}",2,1293);
        (Following_item,"fn","success",2,1309) ];

    (* cli/tests/plugin_cli.rs *)
    ha "cli/tests/plugin_cli.rs" "success" 1309 true
      [ (Ordinal_in_file,"ordinal","of:27",26,27);
        (Prev_gap,"run","prev_end:1307",1,1307);
        (Next_gap,"expected_remote_installation","next_start:1320",2,1320);
        (Attachment,"none","-",0,0);
        (Preceding_item,"closing_brace","}",2,1307);
        (Following_item,"closing_brace","}",1,1318) ];

    (* cli/tests/plugin_cli.rs *)
    ha "cli/tests/plugin_cli.rs" "expected_remote_installation" 1320 false
      [ (Ordinal_in_file,"ordinal","of:27",27,27);
        (Prev_gap,"success","prev_end:1317",2,1317);
        (Next_gap,"file_end","total:2043",716,2043);
        (Attachment,"none","-",0,0);
        (Preceding_item,"closing_brace","}",2,1318);
        (Following_item,"attribute","tokio::test",2,1329) ];

    (* cli/tests/queue.rs *)
    ha "cli/tests/queue.rs" "socket_test_home" 31 false
      [ (Ordinal_in_file,"ordinal","of:5",1,5);
        (Prev_gap,"file_start","-",30,0);
        (Next_gap,"respond_to_queue_request","next_start:40",1,40);
        (Attachment,"attribute","cfg",1,1);
        (Preceding_item,"closing_brace","}",3,28);
        (Following_item,"fn","respond_to_queue_request",2,40) ];

    (* cli/tests/queue.rs *)
    ha "cli/tests/queue.rs" "respond_to_queue_request" 40 true
      [ (Ordinal_in_file,"ordinal","of:5",2,5);
        (Prev_gap,"socket_test_home","prev_end:38",1,38);
        (Next_gap,"run_remote_queue_command","next_start:225",93,225);
        (Attachment,"none","-",0,0);
        (Preceding_item,"closing_brace","}",2,38);
        (Following_item,"attribute","tokio::test",2,133) ];

    (* cli/tests/queue.rs *)
    ha "cli/tests/queue.rs" "run_remote_queue_command" 225 true
      [ (Ordinal_in_file,"ordinal","of:5",3,5);
        (Prev_gap,"respond_to_queue_request","prev_end:131",93,131);
        (Next_gap,"wait_for_socket","next_start:273",2,273);
        (Attachment,"none","-",0,0);
        (Preceding_item,"closing_brace","}",2,223);
        (Following_item,"attribute","cfg",2,272) ];

    (* cli/tests/queue.rs *)
    ha "cli/tests/queue.rs" "wait_for_socket" 273 true
      [ (Ordinal_in_file,"ordinal","of:5",4,5);
        (Prev_gap,"run_remote_queue_command","prev_end:270",2,270);
        (Next_gap,"assert_queue_rejects_daemon_bypass","next_start:991",706,991);
        (Attachment,"attribute","cfg",1,1);
        (Preceding_item,"closing_brace","}",3,270);
        (Following_item,"attribute","cfg",2,286) ];

    (* cli/tests/queue.rs *)
    ha "cli/tests/queue.rs" "assert_queue_rejects_daemon_bypass" 991 true
      [ (Ordinal_in_file,"ordinal","of:5",5,5);
        (Prev_gap,"wait_for_socket","prev_end:284",706,284);
        (Next_gap,"file_end","total:1031",0,1031);
        (Attachment,"attribute","cfg",1,1);
        (Preceding_item,"closing_brace","}",3,988);
        (Following_item,"file_end","-",1,0) ];

    (* cli/tests/rollout_trace.rs *)
    ha "cli/tests/rollout_trace.rs" "reduce_with_recording_binary" 333 true
      [ (Ordinal_in_file,"ordinal","of:1",1,1);
        (Prev_gap,"file_start","-",332,0);
        (Next_gap,"file_end","total:352",0,352);
        (Attachment,"doc_comment","-",1,0);
        (Preceding_item,"closing_brace","}",3,330);
        (Following_item,"file_end","-",1,0) ];

    (* cli/tests/sandbox_cloud_config.rs *)
    ha "cli/tests/sandbox_cloud_config.rs" "run_cloud_sandbox" 253 true
      [ (Ordinal_in_file,"ordinal","of:2",1,2);
        (Prev_gap,"file_start","-",252,0);
        (Next_gap,"run_cloud_sandbox_command","next_start:271",1,271);
        (Attachment,"none","-",0,0);
        (Preceding_item,"closing_brace","}",2,251);
        (Following_item,"fn","run_cloud_sandbox_command",2,271) ];

    (* cli/tests/sandbox_cloud_config.rs *)
    ha "cli/tests/sandbox_cloud_config.rs" "run_cloud_sandbox_command" 271 true
      [ (Ordinal_in_file,"ordinal","of:2",2,2);
        (Prev_gap,"run_cloud_sandbox","prev_end:269",1,269);
        (Next_gap,"file_end","total:372",0,372);
        (Attachment,"none","-",0,0);
        (Preceding_item,"closing_brace","}",2,269);
        (Following_item,"file_end","-",1,0) ];

    (* cli/tests/sandbox_network_proxy.rs *)
    ha "cli/tests/sandbox_network_proxy.rs" "sandbox_unavailable" 18 false
      [ (Ordinal_in_file,"ordinal","of:1",1,1);
        (Prev_gap,"file_start","-",17,0);
        (Next_gap,"file_end","total:172",133,172);
        (Attachment,"none","-",0,0);
        (Preceding_item,"const","LOOPBACK",2,16);
        (Following_item,"attribute","test",2,41) ];

    (* cli/tests/sandbox_tty.rs *)
    ha "cli/tests/sandbox_tty.rs" "run_probe" 93 true
      [ (Ordinal_in_file,"ordinal","of:1",1,1);
        (Prev_gap,"file_start","-",92,0);
        (Next_gap,"file_end","total:132",0,132);
        (Attachment,"none","-",0,0);
        (Preceding_item,"closing_brace","}",2,91);
        (Following_item,"file_end","-",1,0) ];

    (* cli/tests/shared_sandbox_launcher.rs *)
    ha "cli/tests/shared_sandbox_launcher.rs" "sandbox_available" 29 false
      [ (Ordinal_in_file,"ordinal","of:6",1,6);
        (Prev_gap,"file_start","-",28,0);
        (Next_gap,"sandbox_available","next_start:46",3,46);
        (Attachment,"doc_comment+attribute","-+cfg",2,1);
        (Preceding_item,"type","Output",4,25);
        (Following_item,"doc_comment","-",2,44) ];

    (* cli/tests/shared_sandbox_launcher.rs *)
    ha "cli/tests/shared_sandbox_launcher.rs" "sandbox_available" 46 false
      [ (Ordinal_in_file,"ordinal","of:6",2,6);
        (Prev_gap,"sandbox_available","prev_end:42",3,42);
        (Next_gap,"spawn_launcher","next_start:95",25,95);
        (Attachment,"doc_comment+attribute","-+cfg",2,1);
        (Preceding_item,"closing_brace","}",4,42);
        (Following_item,"attribute","test",2,71) ];

    (* cli/tests/shared_sandbox_launcher.rs *)
    ha "cli/tests/shared_sandbox_launcher.rs" "spawn_launcher" 95 false
      [ (Ordinal_in_file,"ordinal","of:6",3,6);
        (Prev_gap,"sandbox_available","prev_end:69",25,69);
        (Next_gap,"start_launcher","next_start:111",2,111);
        (Attachment,"doc_comment","-",1,0);
        (Preceding_item,"closing_brace","}",3,92);
        (Following_item,"doc_comment","-",2,110) ];

    (* cli/tests/shared_sandbox_launcher.rs *)
    ha "cli/tests/shared_sandbox_launcher.rs" "start_launcher" 111 true
      [ (Ordinal_in_file,"ordinal","of:6",4,6);
        (Prev_gap,"spawn_launcher","prev_end:108",2,108);
        (Next_gap,"next_event","next_start:120",2,120);
        (Attachment,"doc_comment","-",1,0);
        (Preceding_item,"closing_brace","}",3,108);
        (Following_item,"doc_comment","-",2,119) ];

    (* cli/tests/shared_sandbox_launcher.rs *)
    ha "cli/tests/shared_sandbox_launcher.rs" "next_event" 120 true
      [ (Ordinal_in_file,"ordinal","of:6",5,6);
        (Prev_gap,"start_launcher","prev_end:117",2,117);
        (Next_gap,"stop_launcher","next_start:160",32,160);
        (Attachment,"doc_comment","-",1,0);
        (Preceding_item,"closing_brace","}",3,117);
        (Following_item,"attribute","tokio::test",2,129) ];

    (* cli/tests/shared_sandbox_launcher.rs *)
    ha "cli/tests/shared_sandbox_launcher.rs" "stop_launcher" 160 true
      [ (Ordinal_in_file,"ordinal","of:6",6,6);
        (Prev_gap,"next_event","prev_end:127",32,127);
        (Next_gap,"file_end","total:454",286,454);
        (Attachment,"doc_comment","-",1,0);
        (Preceding_item,"closing_brace","}",3,157);
        (Following_item,"attribute","tokio::test",2,170) ];

    (* cli/tests/update.rs *)
    ha "cli/tests/update.rs" "codex_command" 6 false
      [ (Ordinal_in_file,"ordinal","of:1",1,1);
        (Prev_gap,"file_start","-",5,0);
        (Next_gap,"file_end","total:24",14,24);
        (Attachment,"none","-",0,0);
        (Preceding_item,"use","tempfile",2,4);
        (Following_item,"attribute","cfg",2,12) ];

    (* cli/tests/worktree.rs *)
    ha "cli/tests/worktree.rs" "git" 20 false
      [ (Ordinal_in_file,"ordinal","of:5",1,5);
        (Prev_gap,"file_start","-",19,0);
        (Next_gap,"feed","next_start:44",6,44);
        (Attachment,"none","-",0,0);
        (Preceding_item,"use","wiremock",2,18);
        (Following_item,"comment","-",2,39) ];

    (* cli/tests/worktree.rs *)
    ha "cli/tests/worktree.rs" "feed" 44 false
      [ (Ordinal_in_file,"ordinal","of:5",2,5);
        (Prev_gap,"git","prev_end:37",6,37);
        (Next_gap,"rejected_start","next_start:77",15,77);
        (Attachment,"none","-",0,0);
        (Preceding_item,"impl","TerminalQueries",1,43);
        (Following_item,"closing_brace","}",1,62) ];

    (* cli/tests/worktree.rs *)
    ha "cli/tests/worktree.rs" "rejected_start" 77 true
      [ (Ordinal_in_file,"ordinal","of:5",3,5);
        (Prev_gap,"feed","prev_end:61",15,61);
        (Next_gap,"worktree_start_and_fork","next_start:151",15,151);
        (Attachment,"none","-",0,0);
        (Preceding_item,"closing_brace","}",2,75);
        (Following_item,"attribute","tokio::test",2,137) ];

    (* cli/tests/worktree.rs *)
    ha "cli/tests/worktree.rs" "worktree_start_and_fork" 151 true
      [ (Ordinal_in_file,"ordinal","of:5",4,5);
        (Prev_gap,"rejected_start","prev_end:135",15,135);
        (Next_gap,"drop","next_start:279",-790,279);
        (Attachment,"none","-",0,0);
        (Preceding_item,"closing_brace","}",2,149);
        (Following_item,"file_end","-",1,0) ];

    (* cli/tests/worktree.rs *)
    ha "cli/tests/worktree.rs" "drop" 279 false
      [ (Ordinal_in_file,"ordinal","of:5",5,5);
        (Prev_gap,"worktree_start_and_fork","prev_end:1068",-790,1068);
        (Next_gap,"file_end","total:1068",787,1068);
        (Attachment,"none","-",0,0);
        (Preceding_item,"impl","Drop",1,278);
        (Following_item,"closing_brace","}",1,282) ];

    (* exec/tests/event_processor_with_json_output.rs *)
    ha "exec/tests/event_processor_with_json_output.rs" "final_answer_events" 1596 false
      [ (Ordinal_in_file,"ordinal","of:2",1,2);
        (Prev_gap,"file_start","-",1595,0);
        (Next_gap,"check_streamed_final_message","next_start:1831",219,1831);
        (Attachment,"none","-",0,0);
        (Preceding_item,"closing_brace","}",2,1594);
        (Following_item,"attribute","test",2,1613) ];

    (* exec/tests/event_processor_with_json_output.rs *)
    ha "exec/tests/event_processor_with_json_output.rs" "check_streamed_final_message" 1831 false
      [ (Ordinal_in_file,"ordinal","of:2",2,2);
        (Prev_gap,"final_answer_events","prev_end:1611",219,1611);
        (Next_gap,"file_end","total:2056",175,2056);
        (Attachment,"none","-",0,0);
        (Preceding_item,"closing_brace","}",2,1829);
        (Following_item,"attribute","test",2,1883) ];

    (* exec/tests/suite/approval_policy.rs *)
    ha "exec/tests/suite/approval_policy.rs" "run_exec_with_config" 7 true
      [ (Ordinal_in_file,"ordinal","of:2",1,2);
        (Prev_gap,"file_start","-",6,0);
        (Next_gap,"run_exec_with_auto_review_config","next_start:34",1,34);
        (Attachment,"none","-",0,0);
        (Preceding_item,"use","core_test_support",2,5);
        (Following_item,"fn","run_exec_with_auto_review_config",2,34) ];

    (* exec/tests/suite/approval_policy.rs *)
    ha "exec/tests/suite/approval_policy.rs" "run_exec_with_auto_review_config" 34 true
      [ (Ordinal_in_file,"ordinal","of:2",2,2);
        (Prev_gap,"run_exec_with_config","prev_end:32",1,32);
        (Next_gap,"file_end","total:120",76,120);
        (Attachment,"none","-",0,0);
        (Preceding_item,"closing_brace","}",2,32);
        (Following_item,"attribute","tokio::test",2,46) ];

    (* exec/tests/suite/completion_backfill_tests.rs *)
    ha "exec/tests/suite/completion_backfill_tests.rs" "body_contains" 17 false
      [ (Ordinal_in_file,"ordinal","of:1",1,1);
        (Prev_gap,"file_start","-",16,0);
        (Next_gap,"file_end","total:329",310,329);
        (Attachment,"none","-",0,0);
        (Preceding_item,"const","WAIT_CALL_ID",2,15);
        (Following_item,"attribute","tokio::test",2,21) ];

    (* exec/tests/suite/daybreak.rs *)
    ha "exec/tests/suite/daybreak.rs" "started_thread" 9 false
      [ (Ordinal_in_file,"ordinal","of:2",1,2);
        (Prev_gap,"file_start","-",8,0);
        (Next_gap,"configured_daybreak_exec","next_start:225",203,225);
        (Attachment,"none","-",0,0);
        (Preceding_item,"use","serde_json",2,7);
        (Following_item,"attribute","tokio::test",2,23) ];

    (* exec/tests/suite/daybreak.rs *)
    ha "exec/tests/suite/daybreak.rs" "configured_daybreak_exec" 225 true
      [ (Ordinal_in_file,"ordinal","of:2",2,2);
        (Prev_gap,"started_thread","prev_end:21",203,21);
        (Next_gap,"file_end","total:464",185,464);
        (Attachment,"none","-",0,0);
        (Preceding_item,"closing_brace","}",2,223);
        (Following_item,"attribute","tokio::test",2,281) ];

    (* exec/tests/suite/ephemeral.rs *)
    ha "exec/tests/suite/ephemeral.rs" "exec_sse_response" 10 false
      [ (Ordinal_in_file,"ordinal","of:2",1,2);
        (Prev_gap,"file_start","-",9,0);
        (Next_gap,"session_rollout_count","next_start:18",1,18);
        (Attachment,"none","-",0,0);
        (Preceding_item,"use","wiremock",2,8);
        (Following_item,"fn","session_rollout_count",2,18) ];

    (* exec/tests/suite/ephemeral.rs *)
    ha "exec/tests/suite/ephemeral.rs" "session_rollout_count" 18 false
      [ (Ordinal_in_file,"ordinal","of:2",2,2);
        (Prev_gap,"exec_sse_response","prev_end:16",1,16);
        (Next_gap,"file_end","total:67",37,67);
        (Attachment,"none","-",0,0);
        (Preceding_item,"closing_brace","}",2,16);
        (Following_item,"attribute","tokio::test",2,32) ];

    (* exec/tests/suite/resume.rs *)
    ha "exec/tests/suite/resume.rs" "find_session_file_containing_marker" 20 false
      [ (Ordinal_in_file,"ordinal","of:5",1,5);
        (Prev_gap,"file_start","-",19,0);
        (Next_gap,"extract_conversation_id","next_start:68",2,68);
        (Attachment,"doc_comment+doc_comment","-+-",2,0);
        (Preceding_item,"use","wiremock",4,16);
        (Following_item,"doc_comment","-",2,67) ];

    (* exec/tests/suite/resume.rs *)
    ha "exec/tests/suite/resume.rs" "extract_conversation_id" 68 false
      [ (Ordinal_in_file,"ordinal","of:5",2,5);
        (Prev_gap,"find_session_file_containing_marker","prev_end:65",2,65);
        (Next_gap,"last_user_image_count","next_start:80",1,80);
        (Attachment,"doc_comment","-",1,0);
        (Preceding_item,"closing_brace","}",3,65);
        (Following_item,"fn","last_user_image_count",2,80) ];

    (* exec/tests/suite/resume.rs *)
    ha "exec/tests/suite/resume.rs" "last_user_image_count" 80 false
      [ (Ordinal_in_file,"ordinal","of:5",3,5);
        (Prev_gap,"extract_conversation_id","prev_end:78",1,78);
        (Next_gap,"exec_sse_response","next_start:113",1,113);
        (Attachment,"none","-",0,0);
        (Preceding_item,"closing_brace","}",2,78);
        (Following_item,"fn","exec_sse_response",2,113) ];

    (* exec/tests/suite/resume.rs *)
    ha "exec/tests/suite/resume.rs" "exec_sse_response" 113 false
      [ (Ordinal_in_file,"ordinal","of:5",4,5);
        (Prev_gap,"last_user_image_count","prev_end:111",1,111);
        (Next_gap,"mount_exec_responses","next_start:123",1,123);
        (Attachment,"none","-",0,0);
        (Preceding_item,"closing_brace","}",2,111);
        (Following_item,"fn","mount_exec_responses",2,123) ];

    (* exec/tests/suite/resume.rs *)
    ha "exec/tests/suite/resume.rs" "mount_exec_responses" 123 true
      [ (Ordinal_in_file,"ordinal","of:5",5,5);
        (Prev_gap,"exec_sse_response","prev_end:121",1,121);
        (Next_gap,"file_end","total:1511",1383,1511);
        (Attachment,"none","-",0,0);
        (Preceding_item,"closing_brace","}",2,121);
        (Following_item,"attribute","tokio::test",2,130) ];

    (* exec/tests/suite/sandbox.rs *)
    ha "exec/tests/suite/sandbox.rs" "spawn_command_under_sandbox" 15 true
      [ (Ordinal_in_file,"ordinal","of:5",1,5);
        (Prev_gap,"file_start","-",14,0);
        (Next_gap,"linux_sandbox_test_env","next_start:101",6,101);
        (Attachment,"none","-",0,0);
        (Preceding_item,"use","tokio",2,13);
        (Following_item,"attribute","cfg",2,96) ];

    (* exec/tests/suite/sandbox.rs *)
    ha "exec/tests/suite/sandbox.rs" "linux_sandbox_test_env" 101 true
      [ (Ordinal_in_file,"ordinal","of:5",2,5);
        (Prev_gap,"spawn_command_under_sandbox","prev_end:94",6,94);
        (Next_gap,"can_apply_linux_sandbox_policy","next_start:124",4,124);
        (Attachment,"attribute+doc_comment+doc_comment+doc_comment+doc_comment","cfg+-+-+-+-",5,1);
        (Preceding_item,"closing_brace","}",7,94);
        (Following_item,"attribute","cfg",2,121) ];

    (* exec/tests/suite/sandbox.rs *)
    ha "exec/tests/suite/sandbox.rs" "can_apply_linux_sandbox_policy" 124 true
      [ (Ordinal_in_file,"ordinal","of:5",3,5);
        (Prev_gap,"linux_sandbox_test_env","prev_end:119",4,119);
        (Next_gap,"unix_sock_body","next_start:419",271,419);
        (Attachment,"attribute+doc_comment+doc_comment","cfg+-+-",3,1);
        (Preceding_item,"closing_brace","}",5,119);
        (Following_item,"attribute","tokio::test",2,149) ];

    (* exec/tests/suite/sandbox.rs *)
    ha "exec/tests/suite/sandbox.rs" "unix_sock_body" 419 false
      [ (Ordinal_in_file,"ordinal","of:5",4,5);
        (Prev_gap,"can_apply_linux_sandbox_policy","prev_end:147",271,147);
        (Next_gap,"run_code_under_sandbox","next_start:505",14,505);
        (Attachment,"none","-",0,0);
        (Preceding_item,"closing_brace","}",2,417);
        (Following_item,"attribute","tokio::test",2,492) ];

    (* exec/tests/suite/sandbox.rs *)
    ha "exec/tests/suite/sandbox.rs" "run_code_under_sandbox" 505 true
      [ (Ordinal_in_file,"ordinal","of:5",5,5);
        (Prev_gap,"unix_sock_body","prev_end:490",14,490);
        (Next_gap,"file_end","total:546",0,546);
        (Attachment,"none","-",0,0);
        (Preceding_item,"const","IN_SANDBOX_ENV_VAR",2,503);
        (Following_item,"file_end","-",1,0) ];

    (* exec/tests/suite/seatbelt.rs *)
    ha "exec/tests/suite/seatbelt.rs" "workspace_fixture" 122 false
      [ (Ordinal_in_file,"ordinal","of:9",1,9);
        (Prev_gap,"file_start","-",121,0);
        (Next_gap,"permission_profile","next_start:133",1,133);
        (Attachment,"none","-",0,0);
        (Preceding_item,"closing_brace","}",2,120);
        (Following_item,"fn","permission_profile",2,133) ];

    (* exec/tests/suite/seatbelt.rs *)
    ha "exec/tests/suite/seatbelt.rs" "permission_profile" 133 false
      [ (Ordinal_in_file,"ordinal","of:9",2,9);
        (Prev_gap,"workspace_fixture","prev_end:131",1,131);
        (Next_gap,"denied_glob_profile","next_start:154",1,154);
        (Attachment,"none","-",0,0);
        (Preceding_item,"closing_brace","}",2,131);
        (Following_item,"fn","denied_glob_profile",2,154) ];

    (* exec/tests/suite/seatbelt.rs *)
    ha "exec/tests/suite/seatbelt.rs" "denied_glob_profile" 154 false
      [ (Ordinal_in_file,"ordinal","of:9",3,9);
        (Prev_gap,"permission_profile","prev_end:152",1,152);
        (Next_gap,"run_sandboxed_command","next_start:164",1,164);
        (Attachment,"none","-",0,0);
        (Preceding_item,"closing_brace","}",2,152);
        (Following_item,"fn","run_sandboxed_command",2,164) ];

    (* exec/tests/suite/seatbelt.rs *)
    ha "exec/tests/suite/seatbelt.rs" "run_sandboxed_command" 164 true
      [ (Ordinal_in_file,"ordinal","of:9",4,9);
        (Prev_gap,"denied_glob_profile","prev_end:162",1,162);
        (Next_gap,"run_path_command","next_start:184",1,184);
        (Attachment,"none","-",0,0);
        (Preceding_item,"closing_brace","}",2,162);
        (Following_item,"fn","run_path_command",2,184) ];

    (* exec/tests/suite/seatbelt.rs *)
    ha "exec/tests/suite/seatbelt.rs" "run_path_command" 184 true
      [ (Ordinal_in_file,"ordinal","of:9",5,9);
        (Prev_gap,"run_sandboxed_command","prev_end:182",1,182);
        (Next_gap,"assert_denied_read","next_start:198",1,198);
        (Attachment,"none","-",0,0);
        (Preceding_item,"closing_brace","}",2,182);
        (Following_item,"fn","assert_denied_read",2,198) ];

    (* exec/tests/suite/seatbelt.rs *)
    ha "exec/tests/suite/seatbelt.rs" "assert_denied_read" 198 true
      [ (Ordinal_in_file,"ordinal","of:9",6,9);
        (Prev_gap,"run_path_command","prev_end:196",1,196);
        (Next_gap,"assert_file_contents","next_start:212",1,212);
        (Attachment,"none","-",0,0);
        (Preceding_item,"closing_brace","}",2,196);
        (Following_item,"fn","assert_file_contents",2,212) ];

    (* exec/tests/suite/seatbelt.rs *)
    ha "exec/tests/suite/seatbelt.rs" "assert_file_contents" 212 false
      [ (Ordinal_in_file,"ordinal","of:9",7,9);
        (Prev_gap,"assert_denied_read","prev_end:210",1,210);
        (Next_gap,"run_shell_command","next_start:216",1,216);
        (Attachment,"none","-",0,0);
        (Preceding_item,"closing_brace","}",2,210);
        (Following_item,"fn","run_shell_command",2,216) ];

    (* exec/tests/suite/seatbelt.rs *)
    ha "exec/tests/suite/seatbelt.rs" "run_shell_command" 216 true
      [ (Ordinal_in_file,"ordinal","of:9",8,9);
        (Prev_gap,"assert_file_contents","prev_end:214",1,214);
        (Next_gap,"run_after_policy_applied","next_start:236",1,236);
        (Attachment,"none","-",0,0);
        (Preceding_item,"closing_brace","}",2,214);
        (Following_item,"fn","run_after_policy_applied",2,236) ];

    (* exec/tests/suite/seatbelt.rs *)
    ha "exec/tests/suite/seatbelt.rs" "run_after_policy_applied" 236 true
      [ (Ordinal_in_file,"ordinal","of:9",9,9);
        (Prev_gap,"run_shell_command","prev_end:234",1,234);
        (Next_gap,"file_end","total:974",686,974);
        (Attachment,"none","-",0,0);
        (Preceding_item,"closing_brace","}",2,234);
        (Following_item,"attribute","tokio::test",2,290) ];

    (* exec/tests/suite/server_error_exit.rs *)
    ha "exec/tests/suite/server_error_exit.rs" "command" 33 false
      [ (Ordinal_in_file,"ordinal","of:2",1,2);
        (Prev_gap,"file_start","-",32,0);
        (Next_gap,"check_sigterm_cleanup","next_start:102",47,102);
        (Attachment,"none","-",0,0);
        (Preceding_item,"impl","BlockedPipe",1,32);
        (Following_item,"closing_brace","}",1,55) ];

    (* exec/tests/suite/server_error_exit.rs *)
    ha "exec/tests/suite/server_error_exit.rs" "check_sigterm_cleanup" 102 true
      [ (Ordinal_in_file,"ordinal","of:2",2,2);
        (Prev_gap,"command","prev_end:54",47,54);
        (Next_gap,"file_end","total:232",73,232);
        (Attachment,"attribute","cfg",1,1);
        (Preceding_item,"closing_brace","}",3,99);
        (Following_item,"doc_comment","-",2,161) ];

    (* exec/tests/suite/worktree.rs *)
    ha "exec/tests/suite/worktree.rs" "git" 24 false
      [ (Ordinal_in_file,"ordinal","of:2",1,2);
        (Prev_gap,"file_start","-",23,0);
        (Next_gap,"started_thread","next_start:43",1,43);
        (Attachment,"none","-",0,0);
        (Preceding_item,"use","tokio",2,22);
        (Following_item,"fn","started_thread",2,43) ];

    (* exec/tests/suite/worktree.rs *)
    ha "exec/tests/suite/worktree.rs" "started_thread" 43 false
      [ (Ordinal_in_file,"ordinal","of:2",2,2);
        (Prev_gap,"git","prev_end:41",1,41);
        (Next_gap,"file_end","total:505",446,505);
        (Attachment,"none","-",0,0);
        (Preceding_item,"closing_brace","}",2,41);
        (Following_item,"attribute","tokio::test",2,61) ];

  ]

let all_entries =
  List.concat_map (fun c -> c.ha_entries)
    live_helper_adjacency_cases

let distinct xs =
  List.length (List.sort_uniq compare xs)

let kind_count kind =
  List.length
    (List.filter (fun (k, _, _, _, _) -> k = kind)
       all_entries)

let subject_count kind subject =
  List.length
    (List.filter
       (fun (k, s, _, _, _) -> k = kind && s = subject)
       all_entries)

let entries_of_async async_ =
  List.fold_left
    (fun acc c ->
      if c.ha_async = async_ then
        acc + List.length c.ha_entries
      else acc)
    0 live_helper_adjacency_cases

let domain_rows domain =
  List.length
    (List.filter
       (fun c -> domain_of_file c.ha_file = domain)
       live_helper_adjacency_cases)

let domain_entries domain =
  List.fold_left
    (fun acc c ->
      if domain_of_file c.ha_file = domain then
        acc + List.length c.ha_entries
      else acc)
    0 live_helper_adjacency_cases

let entries_of_kind kind =
  List.filter (fun (k, _, _, _, _) -> k = kind)
    all_entries

let gap_sum kind =
  List.fold_left
    (fun acc (_, _, _, n, _) -> acc + n)
    0 (entries_of_kind kind)

let live_helper_adjacency_goldens_check () =
  [
    ( "141 helper rows, 55 async, row set equals \
       round-81 context rows",
      List.length live_helper_adjacency_cases = 141
      && List.length
           (List.filter (fun c -> c.ha_async)
              live_helper_adjacency_cases)
         = 55
      && List.map
           (fun c ->
             (c.ha_file, c.ha_name, c.ha_line, c.ha_async))
           live_helper_adjacency_cases
         = List.map
             (fun c ->
               ( c.Codex_cli_live_test_helper_context_surface
                 .hc_file,
                 c.Codex_cli_live_test_helper_context_surface
                 .hc_name,
                 c.Codex_cli_live_test_helper_context_surface
                 .hc_line,
                 c.Codex_cli_live_test_helper_context_surface
                 .hc_async ))
             Codex_cli_live_test_helper_context_surface
             .live_helper_context_cases );
    ( "846 entries, six slots of 141 each",
      List.length all_entries = 846
      && kind_count Ordinal_in_file = 141
      && kind_count Prev_gap = 141
      && kind_count Next_gap = 141
      && kind_count Attachment = 141
      && kind_count Preceding_item = 141
      && kind_count Following_item = 141
      && List.for_all
           (fun c -> List.length c.ha_entries = 6)
           live_helper_adjacency_cases );
    ( "async 330 entries, sync 516",
      entries_of_async true = 330
      && entries_of_async false = 516 );
    ( "domains integration 570/95 exec 192/32 doctor \
       30/5 support 54/9",
      domain_entries Integration_helper = 570
      && domain_rows Integration_helper = 95
      && domain_entries Exec_helper = 192
      && domain_rows Exec_helper = 32
      && domain_entries Doctor_helper = 30
      && domain_rows Doctor_helper = 5
      && domain_entries Support_helper = 54
      && domain_rows Support_helper = 9 );
    ( "39 files, 39 first, 39 last, 13 sole, widest \
       file 27 helpers",
      distinct
        (List.map (fun c -> c.ha_file)
           live_helper_adjacency_cases)
      = 39
      && subject_count Prev_gap "file_start" = 39
      && subject_count Next_gap "file_end" = 39
      && List.length
           (List.filter
              (fun (_, _, _, _, total) -> total = 1)
              (entries_of_kind Ordinal_in_file))
         = 13
      && List.fold_left
           (fun acc (_, _, _, _, total) -> max acc total)
           0 (entries_of_kind Ordinal_in_file)
         = 27 );
    ( "gap profile: one blank line 64, one overlap \
       -790, edge sums",
      List.length
        (List.filter
           (fun (_, s, _, n, _) ->
             s <> "file_start" && n = 1)
           (entries_of_kind Prev_gap))
      = 64
      && List.length
           (List.filter
              (fun (_, _, _, n, _) -> n = -790)
              (entries_of_kind Prev_gap))
         = 1
      && List.length
           (List.filter
              (fun (_, _, _, n, _) -> n = -790)
              (entries_of_kind Next_gap))
         = 1
      && gap_sum Prev_gap = 7161
      && gap_sum Next_gap = 13685
      && List.fold_left
           (fun acc (_, _, _, n, _) -> max acc n)
           0 (entries_of_kind Prev_gap)
         = 1595
      && List.fold_left
           (fun acc (_, _, _, n, _) -> max acc n)
           0 (entries_of_kind Next_gap)
         = 1383 );
    ( "attachment: 124 bare, 17 carry 26 lines, 10 \
       cfg attributes",
      subject_count Attachment "none" = 124
      && List.fold_left
           (fun acc (_, _, _, n, _) -> acc + n)
           0 (entries_of_kind Attachment)
         = 26
      && List.fold_left
           (fun acc (_, _, _, _, n) -> acc + n)
           0 (entries_of_kind Attachment)
         = 10
      && List.fold_left
           (fun acc (_, _, _, n, _) -> max acc n)
           0 (entries_of_kind Attachment)
         = 5 );
    ( "preceding item vocabulary",
      subject_count Preceding_item "closing_brace" = 102
      && subject_count Preceding_item "use" = 20
      && subject_count Preceding_item "impl" = 12
      && subject_count Preceding_item "const" = 6
      && subject_count Preceding_item "type" = 1
      && subject_count Preceding_item "file_start" = 0 );
    ( "following item vocabulary",
      subject_count Following_item "fn" = 64
      && subject_count Following_item "attribute" = 45
      && subject_count Following_item "closing_brace"
         = 12
      && subject_count Following_item "file_end" = 11
      && subject_count Following_item "doc_comment" = 5
      && subject_count Following_item "struct" = 2
      && subject_count Following_item "const" = 1
      && subject_count Following_item "comment" = 1 );
  ]
