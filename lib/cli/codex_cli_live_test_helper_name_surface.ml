(* Cli completeness deepening round 83: live-test
   helper name-morphology spine surface
   (2026-12-26; upstream 52baeae).

   Remaining untranscribed cli surface was 0; rounds
   20/22/24/26-82 transcribed the helper definitions,
   imports, attributes, helper-body surfaces, usage,
   signature, definition context and adjacency, but
   the helper name itself was only ever a row label:
   its length, its underscore segments in order, and
   how often the same name is reused across files
   were never one spine (round 77 kept the identifier
   vocabulary of helper bodies, not the names of the
   helpers).  This module transcribes that surface
   1:1 per helper, segments in name order then length
   and reuse, over the 39 live-test files that define
   helpers (row set and order equal the round-82
   adjacency rows exactly, 141 helpers, 55 async;
   every name re-verified against the upstream fn
   line).  The registered spine: 698 entries --
   Segment 416, Name_length 141, Duplicate_name 141.
   114 distinct names; 10 names repeat, codex_command
   13 times, new 5, command 4, drop 3, and start,
   write_marketplace_source, sandbox_available, git,
   started_thread, exec_sse_response twice each, so
   37 rows share a name with another helper.  Segment
   counts per name: 1x25, 2x37, 3x38, 4x24, 5x6,
   6x3, 7x6, 8x1, 9x1; 197 distinct segments,
   command 27, marketplace 20, codex 14, run 12,
   with 11, assert and local 10.  First segment codex
   14, run 12, assert 10, setup 9, write 8; last
   segment command 25, new/config/marketplace 5.
   Name lengths total 2,814 chars, shortest new (3),
   longest assert_no_browser_exchanges_pasted_
   callback_and_saves_credentials (65); no name
   carries a digit.  Async and domain splits are
   pinned by the goldens.  Nothing here runs a test;
   live replay of the 424 stays with the differential
   loop.

   The kind is the morphology slot, the subject the
   segment or full name, the detail the segment
   position marker, the chars/segments marker, or
   the files:<n> reuse marker; the first int is the
   segment position, name length or reuse count, the
   second the segment length, segment count or
   distinct-file count.  Goldens cross-check the row
   set against the round-82 adjacency rows and pin
   every kind, domain and async count and the
   segment/reuse profile.

   Reuse: ococ has no codex live-test surface;
   nothing carried verbatim per lion criterion, no
   link to ocaml_opencode_lib.  New-write share:
   100% (helper name data is upstream semantics
   copied 1:1; names only, no fixture values). *)

type helper_name_kind =
  | Segment
  | Name_length
  | Duplicate_name

type helper_name_domain =
  | Doctor_helper
  | Integration_helper
  | Exec_helper
  | Support_helper

type live_helper_name_case = {
  hn_file : string;
  hn_name : string;
  hn_line : int;
  hn_async : bool;
  hn_entries :
    (helper_name_kind * string * string * int * int)
    list;
      (* morphology slot, segment or name, marker
         detail, position/length/reuse, segment
         length/count/files, in name order *)
}

let hn file name line async_ entries =
  {
    hn_file = file;
    hn_name = name;
    hn_line = line;
    hn_async = async_;
    hn_entries = entries;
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

let live_helper_name_cases =
  [


    (* cli/tests/app_server.rs *)
    hn "cli/tests/app_server.rs" "codex_command" 14 false
      [ (Segment,"codex","pos:1/2",1,5); 
        (Segment,"command","pos:2/2",2,7); 
        (Name_length,"codex_command","chars",13,2); 
        (Duplicate_name,"codex_command","files:13",13,13) ];

    (* cli/tests/app_server_daemon/package.rs *)
    hn "cli/tests/app_server_daemon/package.rs" "packaged_daemon_launch" 21 false
      [ (Segment,"packaged","pos:1/3",1,8); 
        (Segment,"daemon","pos:2/3",2,6); 
        (Segment,"launch","pos:3/3",3,6); 
        (Name_length,"packaged_daemon_launch","chars",22,3); 
        (Duplicate_name,"packaged_daemon_launch","files:1",1,1) ];

    (* cli/tests/app_server_daemon/support.rs *)
    hn "cli/tests/app_server_daemon/support.rs" "new" 24 false
      [ (Segment,"new","pos:1/1",1,3); (Name_length,"new","chars",3,1); 
        (Duplicate_name,"new","files:5",5,5) ];

    (* cli/tests/app_server_daemon/support.rs *)
    hn "cli/tests/app_server_daemon/support.rs" "command" 75 false
      [ (Segment,"command","pos:1/1",1,7); 
        (Name_length,"command","chars",7,1); 
        (Duplicate_name,"command","files:4",4,4) ];

    (* cli/tests/app_server_daemon/support.rs *)
    hn "cli/tests/app_server_daemon/support.rs" "lifecycle" 81 false
      [ (Segment,"lifecycle","pos:1/1",1,9); 
        (Name_length,"lifecycle","chars",9,1); 
        (Duplicate_name,"lifecycle","files:1",1,1) ];

    (* cli/tests/app_server_daemon/support.rs *)
    hn "cli/tests/app_server_daemon/support.rs" "pid" 94 false
      [ (Segment,"pid","pos:1/1",1,3); (Name_length,"pid","chars",3,1); 
        (Duplicate_name,"pid","files:1",1,1) ];

    (* cli/tests/app_server_daemon/support.rs *)
    hn "cli/tests/app_server_daemon/support.rs" "drop" 104 false
      [ (Segment,"drop","pos:1/1",1,4); 
        (Name_length,"drop","chars",4,1); 
        (Duplicate_name,"drop","files:3",3,3) ];

    (* cli/tests/app_server_daemon/support.rs *)
    hn "cli/tests/app_server_daemon/support.rs" "signal" 116 false
      [ (Segment,"signal","pos:1/1",1,6); 
        (Name_length,"signal","chars",6,1); 
        (Duplicate_name,"signal","files:1",1,1) ];

    (* cli/tests/app_server_daemon/support.rs *)
    hn "cli/tests/app_server_daemon/support.rs" "wait_for_exit" 126 false
      [ (Segment,"wait","pos:1/3",1,4); (Segment,"for","pos:2/3",2,3); 
        (Segment,"exit","pos:3/3",3,4); 
        (Name_length,"wait_for_exit","chars",13,3); 
        (Duplicate_name,"wait_for_exit","files:1",1,1) ];

    (* cli/tests/app_server_daemon_windows.rs *)
    hn "cli/tests/app_server_daemon_windows.rs" "drop" 56 false
      [ (Segment,"drop","pos:1/1",1,4); 
        (Name_length,"drop","chars",4,1); 
        (Duplicate_name,"drop","files:3",3,3) ];

    (* cli/tests/cloud_config.rs *)
    hn "cli/tests/cloud_config.rs" "for_backend" 59 true
      [ (Segment,"for","pos:1/2",1,3); 
        (Segment,"backend","pos:2/2",2,7); 
        (Name_length,"for_backend","chars",11,2); 
        (Duplicate_name,"for_backend","files:1",1,1) ];

    (* cli/tests/cloud_config.rs *)
    hn "cli/tests/cloud_config.rs" "new" 105 true
      [ (Segment,"new","pos:1/1",1,3); (Name_length,"new","chars",3,1); 
        (Duplicate_name,"new","files:5",5,5) ];

    (* cli/tests/cloud_config.rs *)
    hn "cli/tests/cloud_config.rs" "command" 142 false
      [ (Segment,"command","pos:1/1",1,7); 
        (Name_length,"command","chars",7,1); 
        (Duplicate_name,"command","files:4",4,4) ];

    (* cli/tests/cloud_config.rs *)
    hn "cli/tests/cloud_config.rs" "output" 160 true
      [ (Segment,"output","pos:1/1",1,6); 
        (Name_length,"output","chars",6,1); 
        (Duplicate_name,"output","files:1",1,1) ];

    (* cli/tests/cloud_config.rs *)
    hn "cli/tests/cloud_config.rs" "assert_user_config_unchanged" 173 false
      [ (Segment,"assert","pos:1/4",1,6); 
        (Segment,"user","pos:2/4",2,4); 
        (Segment,"config","pos:3/4",3,6); 
        (Segment,"unchanged","pos:4/4",4,9); 
        (Name_length,"assert_user_config_unchanged","chars",28,4); 
        (Duplicate_name,"assert_user_config_unchanged","files:1",1,1) ];

    (* cli/tests/cloud_config.rs *)
    hn "cli/tests/cloud_config.rs" "mock_startup_bundle" 475 true
      [ (Segment,"mock","pos:1/3",1,4); 
        (Segment,"startup","pos:2/3",2,7); 
        (Segment,"bundle","pos:3/3",3,6); 
        (Name_length,"mock_startup_bundle","chars",19,3); 
        (Duplicate_name,"mock_startup_bundle","files:1",1,1) ];

    (* cli/tests/cloud_config.rs *)
    hn "cli/tests/cloud_config.rs" "successful_json" 535 true
      [ (Segment,"successful","pos:1/2",1,10); 
        (Segment,"json","pos:2/2",2,4); 
        (Name_length,"successful_json","chars",15,2); 
        (Duplicate_name,"successful_json","files:1",1,1) ];

    (* cli/tests/cloud_config.rs *)
    hn "cli/tests/cloud_config.rs" "check_registration" 764 true
      [ (Segment,"check","pos:1/2",1,5); 
        (Segment,"registration","pos:2/2",2,12); 
        (Name_length,"check_registration","chars",18,2); 
        (Duplicate_name,"check_registration","files:1",1,1) ];

    (* cli/tests/common/remote_exec.rs *)
    hn "cli/tests/common/remote_exec.rs" "start" 38 true
      [ (Segment,"start","pos:1/1",1,5); 
        (Name_length,"start","chars",5,1); 
        (Duplicate_name,"start","files:2",2,2) ];

    (* cli/tests/common/remote_exec.rs *)
    hn "cli/tests/common/remote_exec.rs" "caller_command" 109 false
      [ (Segment,"caller","pos:1/2",1,6); 
        (Segment,"command","pos:2/2",2,7); 
        (Name_length,"caller_command","chars",14,2); 
        (Duplicate_name,"caller_command","files:1",1,1) ];

    (* cli/tests/daemon_startup.rs *)
    hn "cli/tests/daemon_startup.rs" "check_terminal_resume_procfs" 16 false
      [ (Segment,"check","pos:1/4",1,5); 
        (Segment,"terminal","pos:2/4",2,8); 
        (Segment,"resume","pos:3/4",3,6); 
        (Segment,"procfs","pos:4/4",4,6); 
        (Name_length,"check_terminal_resume_procfs","chars",28,4); 
        (Duplicate_name,"check_terminal_resume_procfs","files:1",1,1) ];

    (* cli/tests/daemon_startup.rs *)
    hn "cli/tests/daemon_startup.rs" "daemon_startup" 241 true
      [ (Segment,"daemon","pos:1/2",1,6); 
        (Segment,"startup","pos:2/2",2,7); 
        (Name_length,"daemon_startup","chars",14,2); 
        (Duplicate_name,"daemon_startup","files:1",1,1) ];

    (* cli/tests/debug_clear_memories.rs *)
    hn "cli/tests/debug_clear_memories.rs" "codex_command" 9 false
      [ (Segment,"codex","pos:1/2",1,5); 
        (Segment,"command","pos:2/2",2,7); 
        (Name_length,"codex_command","chars",13,2); 
        (Duplicate_name,"codex_command","files:13",13,13) ];

    (* cli/tests/debug_models.rs *)
    hn "cli/tests/debug_models.rs" "codex_command" 6 false
      [ (Segment,"codex","pos:1/2",1,5); 
        (Segment,"command","pos:2/2",2,7); 
        (Name_length,"codex_command","chars",13,2); 
        (Duplicate_name,"codex_command","files:13",13,13) ];

    (* cli/tests/doctor_enterprise_network.rs *)
    hn "cli/tests/doctor_enterprise_network.rs" "local_provider" 24 true
      [ (Segment,"local","pos:1/2",1,5); 
        (Segment,"provider","pos:2/2",2,8); 
        (Name_length,"local_provider","chars",14,2); 
        (Duplicate_name,"local_provider","files:1",1,1) ];

    (* cli/tests/doctor_enterprise_network.rs *)
    hn "cli/tests/doctor_enterprise_network.rs" "local_command" 46 false
      [ (Segment,"local","pos:1/2",1,5); 
        (Segment,"command","pos:2/2",2,7); 
        (Name_length,"local_command","chars",13,2); 
        (Duplicate_name,"local_command","files:1",1,1) ];

    (* cli/tests/doctor_enterprise_network.rs *)
    hn "cli/tests/doctor_enterprise_network.rs" "doctor_report" 454 false
      [ (Segment,"doctor","pos:1/2",1,6); 
        (Segment,"report","pos:2/2",2,6); 
        (Name_length,"doctor_report","chars",13,2); 
        (Duplicate_name,"doctor_report","files:1",1,1) ];

    (* cli/tests/doctor_path_safety.rs *)
    hn "cli/tests/doctor_path_safety.rs" "new" 36 false
      [ (Segment,"new","pos:1/1",1,3); (Name_length,"new","chars",3,1); 
        (Duplicate_name,"new","files:5",5,5) ];

    (* cli/tests/doctor_path_safety.rs *)
    hn "cli/tests/doctor_path_safety.rs" "command" 118 false
      [ (Segment,"command","pos:1/1",1,7); 
        (Name_length,"command","chars",7,1); 
        (Duplicate_name,"command","files:4",4,4) ];

    (* cli/tests/exec_server.rs *)
    hn "cli/tests/exec_server.rs" "codex_command" 64 false
      [ (Segment,"codex","pos:1/2",1,5); 
        (Segment,"command","pos:2/2",2,7); 
        (Name_length,"codex_command","chars",13,2); 
        (Duplicate_name,"codex_command","files:13",13,13) ];

    (* cli/tests/exec_server.rs *)
    hn "cli/tests/exec_server.rs" "assert_pat_registry_reload" 219 true
      [ (Segment,"assert","pos:1/4",1,6); (Segment,"pat","pos:2/4",2,3); 
        (Segment,"registry","pos:3/4",3,8); 
        (Segment,"reload","pos:4/4",4,6); 
        (Name_length,"assert_pat_registry_reload","chars",26,4); 
        (Duplicate_name,"assert_pat_registry_reload","files:1",1,1) ];

    (* cli/tests/exec_server.rs *)
    hn "cli/tests/exec_server.rs" "accept_parent_lifetime_websocket" 1041 true
      [ (Segment,"accept","pos:1/4",1,6); 
        (Segment,"parent","pos:2/4",2,6); 
        (Segment,"lifetime","pos:3/4",3,8); 
        (Segment,"websocket","pos:4/4",4,9); 
        (Name_length,"accept_parent_lifetime_websocket","chars",32,4); 
        (Duplicate_name,"accept_parent_lifetime_websocket","files:1",1,1) ];

    (* cli/tests/exec_server.rs *)
    hn "cli/tests/exec_server.rs" "registered_parent_lifetime_executor_public_key" 1054 true
      [ (Segment,"registered","pos:1/6",1,10); 
        (Segment,"parent","pos:2/6",2,6); 
        (Segment,"lifetime","pos:3/6",3,8); 
        (Segment,"executor","pos:4/6",4,8); 
        (Segment,"public","pos:5/6",5,6); (Segment,"key","pos:6/6",6,3); 
        (Name_length,"registered_parent_lifetime_executor_public_key","chars",46,6); 
        (Duplicate_name,"registered_parent_lifetime_executor_public_key","files:1",1,1) ];

    (* cli/tests/exec_server.rs *)
    hn "cli/tests/exec_server.rs" "proxy_parent_lifetime_relay" 1069 true
      [ (Segment,"proxy","pos:1/4",1,5); 
        (Segment,"parent","pos:2/4",2,6); 
        (Segment,"lifetime","pos:3/4",3,8); 
        (Segment,"relay","pos:4/4",4,5); 
        (Name_length,"proxy_parent_lifetime_relay","chars",27,4); 
        (Duplicate_name,"proxy_parent_lifetime_relay","files:1",1,1) ];

    (* cli/tests/exec_server.rs *)
    hn "cli/tests/exec_server.rs" "send_json_line" 1241 true
      [ (Segment,"send","pos:1/3",1,4); (Segment,"json","pos:2/3",2,4); 
        (Segment,"line","pos:3/3",3,4); 
        (Name_length,"send_json_line","chars",14,3); 
        (Duplicate_name,"send_json_line","files:1",1,1) ];

    (* cli/tests/exec_server.rs *)
    hn "cli/tests/exec_server.rs" "wait_for_response" 1300 true
      [ (Segment,"wait","pos:1/3",1,4); (Segment,"for","pos:2/3",2,3); 
        (Segment,"response","pos:3/3",3,8); 
        (Name_length,"wait_for_response","chars",17,3); 
        (Duplicate_name,"wait_for_response","files:1",1,1) ];

    (* cli/tests/exec_server.rs *)
    hn "cli/tests/exec_server.rs" "assert_metric_point" 1320 false
      [ (Segment,"assert","pos:1/3",1,6); 
        (Segment,"metric","pos:2/3",2,6); 
        (Segment,"point","pos:3/3",3,5); 
        (Name_length,"assert_metric_point","chars",19,3); 
        (Duplicate_name,"assert_metric_point","files:1",1,1) ];

    (* cli/tests/features.rs *)
    hn "cli/tests/features.rs" "codex_command" 22 false
      [ (Segment,"codex","pos:1/2",1,5); 
        (Segment,"command","pos:2/2",2,7); 
        (Name_length,"codex_command","chars",13,2); 
        (Duplicate_name,"codex_command","files:13",13,13) ];

    (* cli/tests/login.rs *)
    hn "cli/tests/login.rs" "codex_command" 33 false
      [ (Segment,"codex","pos:1/2",1,5); 
        (Segment,"command","pos:2/2",2,7); 
        (Name_length,"codex_command","chars",13,2); 
        (Duplicate_name,"codex_command","files:13",13,13) ];

    (* cli/tests/login.rs *)
    hn "cli/tests/login.rs" "workload_identity_command" 39 false
      [ (Segment,"workload","pos:1/3",1,8); 
        (Segment,"identity","pos:2/3",2,8); 
        (Segment,"command","pos:3/3",3,7); 
        (Name_length,"workload_identity_command","chars",25,3); 
        (Duplicate_name,"workload_identity_command","files:1",1,1) ];

    (* cli/tests/login.rs *)
    hn "cli/tests/login.rs" "write_file_auth_config" 51 false
      [ (Segment,"write","pos:1/4",1,5); (Segment,"file","pos:2/4",2,4); 
        (Segment,"auth","pos:3/4",3,4); 
        (Segment,"config","pos:4/4",4,6); 
        (Name_length,"write_file_auth_config","chars",22,4); 
        (Duplicate_name,"write_file_auth_config","files:1",1,1) ];

    (* cli/tests/login.rs *)
    hn "cli/tests/login.rs" "read_auth_json" 59 false
      [ (Segment,"read","pos:1/3",1,4); (Segment,"auth","pos:2/3",2,4); 
        (Segment,"json","pos:3/3",3,4); 
        (Name_length,"read_auth_json","chars",14,3); 
        (Duplicate_name,"read_auth_json","files:1",1,1) ];

    (* cli/tests/marketplace_add.rs *)
    hn "cli/tests/marketplace_add.rs" "codex_command" 11 false
      [ (Segment,"codex","pos:1/2",1,5); 
        (Segment,"command","pos:2/2",2,7); 
        (Name_length,"codex_command","chars",13,2); 
        (Duplicate_name,"codex_command","files:13",13,13) ];

    (* cli/tests/marketplace_add.rs *)
    hn "cli/tests/marketplace_add.rs" "write_marketplace_source" 17 false
      [ (Segment,"write","pos:1/3",1,5); 
        (Segment,"marketplace","pos:2/3",2,11); 
        (Segment,"source","pos:3/3",3,6); 
        (Name_length,"write_marketplace_source","chars",24,3); 
        (Duplicate_name,"write_marketplace_source","files:2",2,2) ];

    (* cli/tests/marketplace_remove.rs *)
    hn "cli/tests/marketplace_remove.rs" "codex_command" 12 false
      [ (Segment,"codex","pos:1/2",1,5); 
        (Segment,"command","pos:2/2",2,7); 
        (Name_length,"codex_command","chars",13,2); 
        (Duplicate_name,"codex_command","files:13",13,13) ];

    (* cli/tests/marketplace_remove.rs *)
    hn "cli/tests/marketplace_remove.rs" "configured_marketplace_update" 18 false
      [ (Segment,"configured","pos:1/3",1,10); 
        (Segment,"marketplace","pos:2/3",2,11); 
        (Segment,"update","pos:3/3",3,6); 
        (Name_length,"configured_marketplace_update","chars",29,3); 
        (Duplicate_name,"configured_marketplace_update","files:1",1,1) ];

    (* cli/tests/marketplace_remove.rs *)
    hn "cli/tests/marketplace_remove.rs" "write_installed_marketplace" 27 false
      [ (Segment,"write","pos:1/3",1,5); 
        (Segment,"installed","pos:2/3",2,9); 
        (Segment,"marketplace","pos:3/3",3,11); 
        (Name_length,"write_installed_marketplace","chars",27,3); 
        (Duplicate_name,"write_installed_marketplace","files:1",1,1) ];

    (* cli/tests/marketplace_upgrade.rs *)
    hn "cli/tests/marketplace_upgrade.rs" "codex_command" 10 false
      [ (Segment,"codex","pos:1/2",1,5); 
        (Segment,"command","pos:2/2",2,7); 
        (Name_length,"codex_command","chars",13,2); 
        (Duplicate_name,"codex_command","files:13",13,13) ];

    (* cli/tests/mcp_add_remove.rs *)
    hn "cli/tests/mcp_add_remove.rs" "codex_command" 17 false
      [ (Segment,"codex","pos:1/2",1,5); 
        (Segment,"command","pos:2/2",2,7); 
        (Name_length,"codex_command","chars",13,2); 
        (Duplicate_name,"codex_command","files:13",13,13) ];

    (* cli/tests/mcp_list.rs *)
    hn "cli/tests/mcp_list.rs" "codex_command" 32 false
      [ (Segment,"codex","pos:1/2",1,5); 
        (Segment,"command","pos:2/2",2,7); 
        (Name_length,"codex_command","chars",13,2); 
        (Duplicate_name,"codex_command","files:13",13,13) ];

    (* cli/tests/mcp_list.rs *)
    hn "cli/tests/mcp_list.rs" "configure_http_oauth_server" 38 true
      [ (Segment,"configure","pos:1/4",1,9); 
        (Segment,"http","pos:2/4",2,4); (Segment,"oauth","pos:3/4",3,5); 
        (Segment,"server","pos:4/4",4,6); 
        (Name_length,"configure_http_oauth_server","chars",27,4); 
        (Duplicate_name,"configure_http_oauth_server","files:1",1,1) ];

    (* cli/tests/mcp_login.rs *)
    hn "cli/tests/mcp_login.rs" "new" 41 true
      [ (Segment,"new","pos:1/1",1,3); (Name_length,"new","chars",3,1); 
        (Duplicate_name,"new","files:5",5,5) ];

    (* cli/tests/mcp_login.rs *)
    hn "cli/tests/mcp_login.rs" "with_scopes" 45 true
      [ (Segment,"with","pos:1/2",1,4); 
        (Segment,"scopes","pos:2/2",2,6); 
        (Name_length,"with_scopes","chars",11,2); 
        (Duplicate_name,"with_scopes","files:1",1,1) ];

    (* cli/tests/mcp_login.rs *)
    hn "cli/tests/mcp_login.rs" "mount_oauth" 75 true
      [ (Segment,"mount","pos:1/2",1,5); 
        (Segment,"oauth","pos:2/2",2,5); 
        (Name_length,"mount_oauth","chars",11,2); 
        (Duplicate_name,"mount_oauth","files:1",1,1) ];

    (* cli/tests/mcp_login.rs *)
    hn "cli/tests/mcp_login.rs" "mount_resource_metadata" 112 true
      [ (Segment,"mount","pos:1/3",1,5); 
        (Segment,"resource","pos:2/3",2,8); 
        (Segment,"metadata","pos:3/3",3,8); 
        (Name_length,"mount_resource_metadata","chars",23,3); 
        (Duplicate_name,"mount_resource_metadata","files:1",1,1) ];

    (* cli/tests/mcp_login.rs *)
    hn "cli/tests/mcp_login.rs" "start" 136 true
      [ (Segment,"start","pos:1/1",1,5); 
        (Name_length,"start","chars",5,1); 
        (Duplicate_name,"start","files:2",2,2) ];

    (* cli/tests/mcp_login.rs *)
    hn "cli/tests/mcp_login.rs" "read_authorization_url" 173 true
      [ (Segment,"read","pos:1/3",1,4); 
        (Segment,"authorization","pos:2/3",2,13); 
        (Segment,"url","pos:3/3",3,3); 
        (Name_length,"read_authorization_url","chars",22,3); 
        (Duplicate_name,"read_authorization_url","files:1",1,1) ];

    (* cli/tests/mcp_login.rs *)
    hn "cli/tests/mcp_login.rs" "callback" 201 false
      [ (Segment,"callback","pos:1/1",1,8); 
        (Name_length,"callback","chars",8,1); 
        (Duplicate_name,"callback","files:1",1,1) ];

    (* cli/tests/mcp_login.rs *)
    hn "cli/tests/mcp_login.rs" "finish" 212 true
      [ (Segment,"finish","pos:1/1",1,6); 
        (Name_length,"finish","chars",6,1); 
        (Duplicate_name,"finish","files:1",1,1) ];

    (* cli/tests/mcp_login.rs *)
    hn "cli/tests/mcp_login.rs" "assert_no_browser_exchanges_pasted_callback_and_saves_credentials" 332 true
      [ (Segment,"assert","pos:1/9",1,6); (Segment,"no","pos:2/9",2,2); 
        (Segment,"browser","pos:3/9",3,7); 
        (Segment,"exchanges","pos:4/9",4,9); 
        (Segment,"pasted","pos:5/9",5,6); 
        (Segment,"callback","pos:6/9",6,8); 
        (Segment,"and","pos:7/9",7,3); (Segment,"saves","pos:8/9",8,5); 
        (Segment,"credentials","pos:9/9",9,11); 
        (Name_length,"assert_no_browser_exchanges_pasted_callback_and_saves_credentials","chars",65,9); 
        (Duplicate_name,"assert_no_browser_exchanges_pasted_callback_and_saves_credentials","files:1",1,1) ];

    (* cli/tests/plugin_cli.rs *)
    hn "cli/tests/plugin_cli.rs" "marketplace_list_row" 38 false
      [ (Segment,"marketplace","pos:1/3",1,11); 
        (Segment,"list","pos:2/3",2,4); (Segment,"row","pos:3/3",3,3); 
        (Name_length,"marketplace_list_row","chars",20,3); 
        (Duplicate_name,"marketplace_list_row","files:1",1,1) ];

    (* cli/tests/plugin_cli.rs *)
    hn "cli/tests/plugin_cli.rs" "codex_command" 46 false
      [ (Segment,"codex","pos:1/2",1,5); 
        (Segment,"command","pos:2/2",2,7); 
        (Name_length,"codex_command","chars",13,2); 
        (Duplicate_name,"codex_command","files:13",13,13) ];

    (* cli/tests/plugin_cli.rs *)
    hn "cli/tests/plugin_cli.rs" "codex_command_in" 53 false
      [ (Segment,"codex","pos:1/3",1,5); 
        (Segment,"command","pos:2/3",2,7); (Segment,"in","pos:3/3",3,2); 
        (Name_length,"codex_command_in","chars",16,3); 
        (Duplicate_name,"codex_command_in","files:1",1,1) ];

    (* cli/tests/plugin_cli.rs *)
    hn "cli/tests/plugin_cli.rs" "configured_local_marketplace" 59 false
      [ (Segment,"configured","pos:1/3",1,10); 
        (Segment,"local","pos:2/3",2,5); 
        (Segment,"marketplace","pos:3/3",3,11); 
        (Name_length,"configured_local_marketplace","chars",28,3); 
        (Duplicate_name,"configured_local_marketplace","files:1",1,1) ];

    (* cli/tests/plugin_cli.rs *)
    hn "cli/tests/plugin_cli.rs" "write_plugins_enabled_config" 68 false
      [ (Segment,"write","pos:1/4",1,5); 
        (Segment,"plugins","pos:2/4",2,7); 
        (Segment,"enabled","pos:3/4",3,7); 
        (Segment,"config","pos:4/4",4,6); 
        (Name_length,"write_plugins_enabled_config","chars",28,4); 
        (Duplicate_name,"write_plugins_enabled_config","files:1",1,1) ];

    (* cli/tests/plugin_cli.rs *)
    hn "cli/tests/plugin_cli.rs" "write_marketplace_source_with_manifest" 78 false
      [ (Segment,"write","pos:1/5",1,5); 
        (Segment,"marketplace","pos:2/5",2,11); 
        (Segment,"source","pos:3/5",3,6); 
        (Segment,"with","pos:4/5",4,4); 
        (Segment,"manifest","pos:5/5",5,8); 
        (Name_length,"write_marketplace_source_with_manifest","chars",38,5); 
        (Duplicate_name,"write_marketplace_source_with_manifest","files:1",1,1) ];

    (* cli/tests/plugin_cli.rs *)
    hn "cli/tests/plugin_cli.rs" "write_marketplace_source" 99 false
      [ (Segment,"write","pos:1/3",1,5); 
        (Segment,"marketplace","pos:2/3",2,11); 
        (Segment,"source","pos:3/3",3,6); 
        (Name_length,"write_marketplace_source","chars",24,3); 
        (Duplicate_name,"write_marketplace_source","files:2",2,2) ];

    (* cli/tests/plugin_cli.rs *)
    hn "cli/tests/plugin_cli.rs" "write_marketplace_source_with_explicit_empty_products" 117 false
      [ (Segment,"write","pos:1/7",1,5); 
        (Segment,"marketplace","pos:2/7",2,11); 
        (Segment,"source","pos:3/7",3,6); 
        (Segment,"with","pos:4/7",4,4); 
        (Segment,"explicit","pos:5/7",5,8); 
        (Segment,"empty","pos:6/7",6,5); 
        (Segment,"products","pos:7/7",7,8); 
        (Name_length,"write_marketplace_source_with_explicit_empty_products","chars",53,7); 
        (Duplicate_name,"write_marketplace_source_with_explicit_empty_products","files:1",1,1) ];

    (* cli/tests/plugin_cli.rs *)
    hn "cli/tests/plugin_cli.rs" "setup_local_marketplace" 138 false
      [ (Segment,"setup","pos:1/3",1,5); 
        (Segment,"local","pos:2/3",2,5); 
        (Segment,"marketplace","pos:3/3",3,11); 
        (Name_length,"setup_local_marketplace","chars",23,3); 
        (Duplicate_name,"setup_local_marketplace","files:1",1,1) ];

    (* cli/tests/plugin_cli.rs *)
    hn "cli/tests/plugin_cli.rs" "setup_unconfigured_local_marketplace" 152 false
      [ (Segment,"setup","pos:1/4",1,5); 
        (Segment,"unconfigured","pos:2/4",2,12); 
        (Segment,"local","pos:3/4",3,5); 
        (Segment,"marketplace","pos:4/4",4,11); 
        (Name_length,"setup_unconfigured_local_marketplace","chars",36,4); 
        (Duplicate_name,"setup_unconfigured_local_marketplace","files:1",1,1) ];

    (* cli/tests/plugin_cli.rs *)
    hn "cli/tests/plugin_cli.rs" "setup_local_marketplace_with_explicit_empty_products" 160 false
      [ (Segment,"setup","pos:1/7",1,5); 
        (Segment,"local","pos:2/7",2,5); 
        (Segment,"marketplace","pos:3/7",3,11); 
        (Segment,"with","pos:4/7",4,4); 
        (Segment,"explicit","pos:5/7",5,8); 
        (Segment,"empty","pos:6/7",6,5); 
        (Segment,"products","pos:7/7",7,8); 
        (Name_length,"setup_local_marketplace_with_explicit_empty_products","chars",52,7); 
        (Duplicate_name,"setup_local_marketplace_with_explicit_empty_products","files:1",1,1) ];

    (* cli/tests/plugin_cli.rs *)
    hn "cli/tests/plugin_cli.rs" "setup_configured_marketplace_without_manifest" 174 false
      [ (Segment,"setup","pos:1/5",1,5); 
        (Segment,"configured","pos:2/5",2,10); 
        (Segment,"marketplace","pos:3/5",3,11); 
        (Segment,"without","pos:4/5",4,7); 
        (Segment,"manifest","pos:5/5",5,8); 
        (Name_length,"setup_configured_marketplace_without_manifest","chars",45,5); 
        (Duplicate_name,"setup_configured_marketplace_without_manifest","files:1",1,1) ];

    (* cli/tests/plugin_cli.rs *)
    hn "cli/tests/plugin_cli.rs" "setup_configured_marketplace_with_malformed_manifest" 187 false
      [ (Segment,"setup","pos:1/6",1,5); 
        (Segment,"configured","pos:2/6",2,10); 
        (Segment,"marketplace","pos:3/6",3,11); 
        (Segment,"with","pos:4/6",4,4); 
        (Segment,"malformed","pos:5/6",5,9); 
        (Segment,"manifest","pos:6/6",6,8); 
        (Name_length,"setup_configured_marketplace_with_malformed_manifest","chars",52,6); 
        (Duplicate_name,"setup_configured_marketplace_with_malformed_manifest","files:1",1,1) ];

    (* cli/tests/plugin_cli.rs *)
    hn "cli/tests/plugin_cli.rs" "setup_local_marketplace_with_implicit_system_roots" 209 false
      [ (Segment,"setup","pos:1/7",1,5); 
        (Segment,"local","pos:2/7",2,5); 
        (Segment,"marketplace","pos:3/7",3,11); 
        (Segment,"with","pos:4/7",4,4); 
        (Segment,"implicit","pos:5/7",5,8); 
        (Segment,"system","pos:6/7",6,6); 
        (Segment,"roots","pos:7/7",7,5); 
        (Name_length,"setup_local_marketplace_with_implicit_system_roots","chars",50,7); 
        (Duplicate_name,"setup_local_marketplace_with_implicit_system_roots","files:1",1,1) ];

    (* cli/tests/plugin_cli.rs *)
    hn "cli/tests/plugin_cli.rs" "setup_custom_marketplace_under_implicit_system_root" 244 false
      [ (Segment,"setup","pos:1/7",1,5); 
        (Segment,"custom","pos:2/7",2,6); 
        (Segment,"marketplace","pos:3/7",3,11); 
        (Segment,"under","pos:4/7",4,5); 
        (Segment,"implicit","pos:5/7",5,8); 
        (Segment,"system","pos:6/7",6,6); 
        (Segment,"root","pos:7/7",7,4); 
        (Name_length,"setup_custom_marketplace_under_implicit_system_root","chars",51,7); 
        (Duplicate_name,"setup_custom_marketplace_under_implicit_system_root","files:1",1,1) ];

    (* cli/tests/plugin_cli.rs *)
    hn "cli/tests/plugin_cli.rs" "remove_installed_plugin_config" 264 false
      [ (Segment,"remove","pos:1/4",1,6); 
        (Segment,"installed","pos:2/4",2,9); 
        (Segment,"plugin","pos:3/4",3,6); 
        (Segment,"config","pos:4/4",4,6); 
        (Name_length,"remove_installed_plugin_config","chars",30,4); 
        (Duplicate_name,"remove_installed_plugin_config","files:1",1,1) ];

    (* cli/tests/plugin_cli.rs *)
    hn "cli/tests/plugin_cli.rs" "setup_configured_local_marketplace_with_missing_source" 288 false
      [ (Segment,"setup","pos:1/7",1,5); 
        (Segment,"configured","pos:2/7",2,10); 
        (Segment,"local","pos:3/7",3,5); 
        (Segment,"marketplace","pos:4/7",4,11); 
        (Segment,"with","pos:5/7",5,4); 
        (Segment,"missing","pos:6/7",6,7); 
        (Segment,"source","pos:7/7",7,6); 
        (Name_length,"setup_configured_local_marketplace_with_missing_source","chars",54,7); 
        (Duplicate_name,"setup_configured_local_marketplace_with_missing_source","files:1",1,1) ];

    (* cli/tests/plugin_cli.rs *)
    hn "cli/tests/plugin_cli.rs" "setup_configured_local_marketplace_with_invalid_name" 302 false
      [ (Segment,"setup","pos:1/7",1,5); 
        (Segment,"configured","pos:2/7",2,10); 
        (Segment,"local","pos:3/7",3,5); 
        (Segment,"marketplace","pos:4/7",4,11); 
        (Segment,"with","pos:5/7",5,4); 
        (Segment,"invalid","pos:6/7",6,7); 
        (Segment,"name","pos:7/7",7,4); 
        (Name_length,"setup_configured_local_marketplace_with_invalid_name","chars",52,7); 
        (Duplicate_name,"setup_configured_local_marketplace_with_invalid_name","files:1",1,1) ];

    (* cli/tests/plugin_cli.rs *)
    hn "cli/tests/plugin_cli.rs" "assert_configured_marketplace_snapshot_failure" 317 false
      [ (Segment,"assert","pos:1/5",1,6); 
        (Segment,"configured","pos:2/5",2,10); 
        (Segment,"marketplace","pos:3/5",3,11); 
        (Segment,"snapshot","pos:4/5",4,8); 
        (Segment,"failure","pos:5/5",5,7); 
        (Name_length,"assert_configured_marketplace_snapshot_failure","chars",46,5); 
        (Duplicate_name,"assert_configured_marketplace_snapshot_failure","files:1",1,1) ];

    (* cli/tests/plugin_cli.rs *)
    hn "cli/tests/plugin_cli.rs" "assert_marketplace_failure" 332 false
      [ (Segment,"assert","pos:1/3",1,6); 
        (Segment,"marketplace","pos:2/3",2,11); 
        (Segment,"failure","pos:3/3",3,7); 
        (Name_length,"assert_marketplace_failure","chars",26,3); 
        (Duplicate_name,"assert_marketplace_failure","files:1",1,1) ];

    (* cli/tests/plugin_cli.rs *)
    hn "cli/tests/plugin_cli.rs" "assert_plugin_list_succeeds_when_stdout_closes_early" 654 true
      [ (Segment,"assert","pos:1/8",1,6); 
        (Segment,"plugin","pos:2/8",2,6); 
        (Segment,"list","pos:3/8",3,4); 
        (Segment,"succeeds","pos:4/8",4,8); 
        (Segment,"when","pos:5/8",5,4); 
        (Segment,"stdout","pos:6/8",6,6); 
        (Segment,"closes","pos:7/8",7,6); 
        (Segment,"early","pos:8/8",8,5); 
        (Name_length,"assert_plugin_list_succeeds_when_stdout_closes_early","chars",52,8); 
        (Duplicate_name,"assert_plugin_list_succeeds_when_stdout_closes_early","files:1",1,1) ];

    (* cli/tests/plugin_cli.rs *)
    hn "cli/tests/plugin_cli.rs" "sample_remote_plugin_bundle" 1194 false
      [ (Segment,"sample","pos:1/4",1,6); 
        (Segment,"remote","pos:2/4",2,6); 
        (Segment,"plugin","pos:3/4",3,6); 
        (Segment,"bundle","pos:4/4",4,6); 
        (Name_length,"sample_remote_plugin_bundle","chars",27,4); 
        (Duplicate_name,"sample_remote_plugin_bundle","files:1",1,1) ];

    (* cli/tests/plugin_cli.rs *)
    hn "cli/tests/plugin_cli.rs" "new" 1222 true
      [ (Segment,"new","pos:1/1",1,3); (Name_length,"new","chars",3,1); 
        (Duplicate_name,"new","files:5",5,5) ];

    (* cli/tests/plugin_cli.rs *)
    hn "cli/tests/plugin_cli.rs" "write_local_curated_marketplace" 1262 false
      [ (Segment,"write","pos:1/4",1,5); 
        (Segment,"local","pos:2/4",2,5); 
        (Segment,"curated","pos:3/4",3,7); 
        (Segment,"marketplace","pos:4/4",4,11); 
        (Name_length,"write_local_curated_marketplace","chars",31,4); 
        (Duplicate_name,"write_local_curated_marketplace","files:1",1,1) ];

    (* cli/tests/plugin_cli.rs *)
    hn "cli/tests/plugin_cli.rs" "run" 1295 true
      [ (Segment,"run","pos:1/1",1,3); (Name_length,"run","chars",3,1); 
        (Duplicate_name,"run","files:1",1,1) ];

    (* cli/tests/plugin_cli.rs *)
    hn "cli/tests/plugin_cli.rs" "success" 1309 true
      [ (Segment,"success","pos:1/1",1,7); 
        (Name_length,"success","chars",7,1); 
        (Duplicate_name,"success","files:1",1,1) ];

    (* cli/tests/plugin_cli.rs *)
    hn "cli/tests/plugin_cli.rs" "expected_remote_installation" 1320 false
      [ (Segment,"expected","pos:1/3",1,8); 
        (Segment,"remote","pos:2/3",2,6); 
        (Segment,"installation","pos:3/3",3,12); 
        (Name_length,"expected_remote_installation","chars",28,3); 
        (Duplicate_name,"expected_remote_installation","files:1",1,1) ];

    (* cli/tests/queue.rs *)
    hn "cli/tests/queue.rs" "socket_test_home" 31 false
      [ (Segment,"socket","pos:1/3",1,6); 
        (Segment,"test","pos:2/3",2,4); (Segment,"home","pos:3/3",3,4); 
        (Name_length,"socket_test_home","chars",16,3); 
        (Duplicate_name,"socket_test_home","files:1",1,1) ];

    (* cli/tests/queue.rs *)
    hn "cli/tests/queue.rs" "respond_to_queue_request" 40 true
      [ (Segment,"respond","pos:1/4",1,7); (Segment,"to","pos:2/4",2,2); 
        (Segment,"queue","pos:3/4",3,5); 
        (Segment,"request","pos:4/4",4,7); 
        (Name_length,"respond_to_queue_request","chars",24,4); 
        (Duplicate_name,"respond_to_queue_request","files:1",1,1) ];

    (* cli/tests/queue.rs *)
    hn "cli/tests/queue.rs" "run_remote_queue_command" 225 true
      [ (Segment,"run","pos:1/4",1,3); (Segment,"remote","pos:2/4",2,6); 
        (Segment,"queue","pos:3/4",3,5); 
        (Segment,"command","pos:4/4",4,7); 
        (Name_length,"run_remote_queue_command","chars",24,4); 
        (Duplicate_name,"run_remote_queue_command","files:1",1,1) ];

    (* cli/tests/queue.rs *)
    hn "cli/tests/queue.rs" "wait_for_socket" 273 true
      [ (Segment,"wait","pos:1/3",1,4); (Segment,"for","pos:2/3",2,3); 
        (Segment,"socket","pos:3/3",3,6); 
        (Name_length,"wait_for_socket","chars",15,3); 
        (Duplicate_name,"wait_for_socket","files:1",1,1) ];

    (* cli/tests/queue.rs *)
    hn "cli/tests/queue.rs" "assert_queue_rejects_daemon_bypass" 991 true
      [ (Segment,"assert","pos:1/5",1,6); 
        (Segment,"queue","pos:2/5",2,5); 
        (Segment,"rejects","pos:3/5",3,7); 
        (Segment,"daemon","pos:4/5",4,6); 
        (Segment,"bypass","pos:5/5",5,6); 
        (Name_length,"assert_queue_rejects_daemon_bypass","chars",34,5); 
        (Duplicate_name,"assert_queue_rejects_daemon_bypass","files:1",1,1) ];

    (* cli/tests/rollout_trace.rs *)
    hn "cli/tests/rollout_trace.rs" "reduce_with_recording_binary" 333 true
      [ (Segment,"reduce","pos:1/4",1,6); 
        (Segment,"with","pos:2/4",2,4); 
        (Segment,"recording","pos:3/4",3,9); 
        (Segment,"binary","pos:4/4",4,6); 
        (Name_length,"reduce_with_recording_binary","chars",28,4); 
        (Duplicate_name,"reduce_with_recording_binary","files:1",1,1) ];

    (* cli/tests/sandbox_cloud_config.rs *)
    hn "cli/tests/sandbox_cloud_config.rs" "run_cloud_sandbox" 253 true
      [ (Segment,"run","pos:1/3",1,3); (Segment,"cloud","pos:2/3",2,5); 
        (Segment,"sandbox","pos:3/3",3,7); 
        (Name_length,"run_cloud_sandbox","chars",17,3); 
        (Duplicate_name,"run_cloud_sandbox","files:1",1,1) ];

    (* cli/tests/sandbox_cloud_config.rs *)
    hn "cli/tests/sandbox_cloud_config.rs" "run_cloud_sandbox_command" 271 true
      [ (Segment,"run","pos:1/4",1,3); (Segment,"cloud","pos:2/4",2,5); 
        (Segment,"sandbox","pos:3/4",3,7); 
        (Segment,"command","pos:4/4",4,7); 
        (Name_length,"run_cloud_sandbox_command","chars",25,4); 
        (Duplicate_name,"run_cloud_sandbox_command","files:1",1,1) ];

    (* cli/tests/sandbox_network_proxy.rs *)
    hn "cli/tests/sandbox_network_proxy.rs" "sandbox_unavailable" 18 false
      [ (Segment,"sandbox","pos:1/2",1,7); 
        (Segment,"unavailable","pos:2/2",2,11); 
        (Name_length,"sandbox_unavailable","chars",19,2); 
        (Duplicate_name,"sandbox_unavailable","files:1",1,1) ];

    (* cli/tests/sandbox_tty.rs *)
    hn "cli/tests/sandbox_tty.rs" "run_probe" 93 true
      [ (Segment,"run","pos:1/2",1,3); (Segment,"probe","pos:2/2",2,5); 
        (Name_length,"run_probe","chars",9,2); 
        (Duplicate_name,"run_probe","files:1",1,1) ];

    (* cli/tests/shared_sandbox_launcher.rs *)
    hn "cli/tests/shared_sandbox_launcher.rs" "sandbox_available" 29 false
      [ (Segment,"sandbox","pos:1/2",1,7); 
        (Segment,"available","pos:2/2",2,9); 
        (Name_length,"sandbox_available","chars",17,2); 
        (Duplicate_name,"sandbox_available","files:1",2,1) ];

    (* cli/tests/shared_sandbox_launcher.rs *)
    hn "cli/tests/shared_sandbox_launcher.rs" "sandbox_available" 46 false
      [ (Segment,"sandbox","pos:1/2",1,7); 
        (Segment,"available","pos:2/2",2,9); 
        (Name_length,"sandbox_available","chars",17,2); 
        (Duplicate_name,"sandbox_available","files:1",2,1) ];

    (* cli/tests/shared_sandbox_launcher.rs *)
    hn "cli/tests/shared_sandbox_launcher.rs" "spawn_launcher" 95 false
      [ (Segment,"spawn","pos:1/2",1,5); 
        (Segment,"launcher","pos:2/2",2,8); 
        (Name_length,"spawn_launcher","chars",14,2); 
        (Duplicate_name,"spawn_launcher","files:1",1,1) ];

    (* cli/tests/shared_sandbox_launcher.rs *)
    hn "cli/tests/shared_sandbox_launcher.rs" "start_launcher" 111 true
      [ (Segment,"start","pos:1/2",1,5); 
        (Segment,"launcher","pos:2/2",2,8); 
        (Name_length,"start_launcher","chars",14,2); 
        (Duplicate_name,"start_launcher","files:1",1,1) ];

    (* cli/tests/shared_sandbox_launcher.rs *)
    hn "cli/tests/shared_sandbox_launcher.rs" "next_event" 120 true
      [ (Segment,"next","pos:1/2",1,4); (Segment,"event","pos:2/2",2,5); 
        (Name_length,"next_event","chars",10,2); 
        (Duplicate_name,"next_event","files:1",1,1) ];

    (* cli/tests/shared_sandbox_launcher.rs *)
    hn "cli/tests/shared_sandbox_launcher.rs" "stop_launcher" 160 true
      [ (Segment,"stop","pos:1/2",1,4); 
        (Segment,"launcher","pos:2/2",2,8); 
        (Name_length,"stop_launcher","chars",13,2); 
        (Duplicate_name,"stop_launcher","files:1",1,1) ];

    (* cli/tests/update.rs *)
    hn "cli/tests/update.rs" "codex_command" 6 false
      [ (Segment,"codex","pos:1/2",1,5); 
        (Segment,"command","pos:2/2",2,7); 
        (Name_length,"codex_command","chars",13,2); 
        (Duplicate_name,"codex_command","files:13",13,13) ];

    (* cli/tests/worktree.rs *)
    hn "cli/tests/worktree.rs" "git" 20 false
      [ (Segment,"git","pos:1/1",1,3); (Name_length,"git","chars",3,1); 
        (Duplicate_name,"git","files:2",2,2) ];

    (* cli/tests/worktree.rs *)
    hn "cli/tests/worktree.rs" "feed" 44 false
      [ (Segment,"feed","pos:1/1",1,4); 
        (Name_length,"feed","chars",4,1); 
        (Duplicate_name,"feed","files:1",1,1) ];

    (* cli/tests/worktree.rs *)
    hn "cli/tests/worktree.rs" "rejected_start" 77 true
      [ (Segment,"rejected","pos:1/2",1,8); 
        (Segment,"start","pos:2/2",2,5); 
        (Name_length,"rejected_start","chars",14,2); 
        (Duplicate_name,"rejected_start","files:1",1,1) ];

    (* cli/tests/worktree.rs *)
    hn "cli/tests/worktree.rs" "worktree_start_and_fork" 151 true
      [ (Segment,"worktree","pos:1/4",1,8); 
        (Segment,"start","pos:2/4",2,5); (Segment,"and","pos:3/4",3,3); 
        (Segment,"fork","pos:4/4",4,4); 
        (Name_length,"worktree_start_and_fork","chars",23,4); 
        (Duplicate_name,"worktree_start_and_fork","files:1",1,1) ];

    (* cli/tests/worktree.rs *)
    hn "cli/tests/worktree.rs" "drop" 279 false
      [ (Segment,"drop","pos:1/1",1,4); 
        (Name_length,"drop","chars",4,1); 
        (Duplicate_name,"drop","files:3",3,3) ];

    (* exec/tests/event_processor_with_json_output.rs *)
    hn "exec/tests/event_processor_with_json_output.rs" "final_answer_events" 1596 false
      [ (Segment,"final","pos:1/3",1,5); 
        (Segment,"answer","pos:2/3",2,6); 
        (Segment,"events","pos:3/3",3,6); 
        (Name_length,"final_answer_events","chars",19,3); 
        (Duplicate_name,"final_answer_events","files:1",1,1) ];

    (* exec/tests/event_processor_with_json_output.rs *)
    hn "exec/tests/event_processor_with_json_output.rs" "check_streamed_final_message" 1831 false
      [ (Segment,"check","pos:1/4",1,5); 
        (Segment,"streamed","pos:2/4",2,8); 
        (Segment,"final","pos:3/4",3,5); 
        (Segment,"message","pos:4/4",4,7); 
        (Name_length,"check_streamed_final_message","chars",28,4); 
        (Duplicate_name,"check_streamed_final_message","files:1",1,1) ];

    (* exec/tests/suite/approval_policy.rs *)
    hn "exec/tests/suite/approval_policy.rs" "run_exec_with_config" 7 true
      [ (Segment,"run","pos:1/4",1,3); (Segment,"exec","pos:2/4",2,4); 
        (Segment,"with","pos:3/4",3,4); 
        (Segment,"config","pos:4/4",4,6); 
        (Name_length,"run_exec_with_config","chars",20,4); 
        (Duplicate_name,"run_exec_with_config","files:1",1,1) ];

    (* exec/tests/suite/approval_policy.rs *)
    hn "exec/tests/suite/approval_policy.rs" "run_exec_with_auto_review_config" 34 true
      [ (Segment,"run","pos:1/6",1,3); (Segment,"exec","pos:2/6",2,4); 
        (Segment,"with","pos:3/6",3,4); (Segment,"auto","pos:4/6",4,4); 
        (Segment,"review","pos:5/6",5,6); 
        (Segment,"config","pos:6/6",6,6); 
        (Name_length,"run_exec_with_auto_review_config","chars",32,6); 
        (Duplicate_name,"run_exec_with_auto_review_config","files:1",1,1) ];

    (* exec/tests/suite/completion_backfill_tests.rs *)
    hn "exec/tests/suite/completion_backfill_tests.rs" "body_contains" 17 false
      [ (Segment,"body","pos:1/2",1,4); 
        (Segment,"contains","pos:2/2",2,8); 
        (Name_length,"body_contains","chars",13,2); 
        (Duplicate_name,"body_contains","files:1",1,1) ];

    (* exec/tests/suite/daybreak.rs *)
    hn "exec/tests/suite/daybreak.rs" "started_thread" 9 false
      [ (Segment,"started","pos:1/2",1,7); 
        (Segment,"thread","pos:2/2",2,6); 
        (Name_length,"started_thread","chars",14,2); 
        (Duplicate_name,"started_thread","files:2",2,2) ];

    (* exec/tests/suite/daybreak.rs *)
    hn "exec/tests/suite/daybreak.rs" "configured_daybreak_exec" 225 true
      [ (Segment,"configured","pos:1/3",1,10); 
        (Segment,"daybreak","pos:2/3",2,8); 
        (Segment,"exec","pos:3/3",3,4); 
        (Name_length,"configured_daybreak_exec","chars",24,3); 
        (Duplicate_name,"configured_daybreak_exec","files:1",1,1) ];

    (* exec/tests/suite/ephemeral.rs *)
    hn "exec/tests/suite/ephemeral.rs" "exec_sse_response" 10 false
      [ (Segment,"exec","pos:1/3",1,4); (Segment,"sse","pos:2/3",2,3); 
        (Segment,"response","pos:3/3",3,8); 
        (Name_length,"exec_sse_response","chars",17,3); 
        (Duplicate_name,"exec_sse_response","files:2",2,2) ];

    (* exec/tests/suite/ephemeral.rs *)
    hn "exec/tests/suite/ephemeral.rs" "session_rollout_count" 18 false
      [ (Segment,"session","pos:1/3",1,7); 
        (Segment,"rollout","pos:2/3",2,7); 
        (Segment,"count","pos:3/3",3,5); 
        (Name_length,"session_rollout_count","chars",21,3); 
        (Duplicate_name,"session_rollout_count","files:1",1,1) ];

    (* exec/tests/suite/resume.rs *)
    hn "exec/tests/suite/resume.rs" "find_session_file_containing_marker" 20 false
      [ (Segment,"find","pos:1/5",1,4); 
        (Segment,"session","pos:2/5",2,7); 
        (Segment,"file","pos:3/5",3,4); 
        (Segment,"containing","pos:4/5",4,10); 
        (Segment,"marker","pos:5/5",5,6); 
        (Name_length,"find_session_file_containing_marker","chars",35,5); 
        (Duplicate_name,"find_session_file_containing_marker","files:1",1,1) ];

    (* exec/tests/suite/resume.rs *)
    hn "exec/tests/suite/resume.rs" "extract_conversation_id" 68 false
      [ (Segment,"extract","pos:1/3",1,7); 
        (Segment,"conversation","pos:2/3",2,12); 
        (Segment,"id","pos:3/3",3,2); 
        (Name_length,"extract_conversation_id","chars",23,3); 
        (Duplicate_name,"extract_conversation_id","files:1",1,1) ];

    (* exec/tests/suite/resume.rs *)
    hn "exec/tests/suite/resume.rs" "last_user_image_count" 80 false
      [ (Segment,"last","pos:1/4",1,4); (Segment,"user","pos:2/4",2,4); 
        (Segment,"image","pos:3/4",3,5); 
        (Segment,"count","pos:4/4",4,5); 
        (Name_length,"last_user_image_count","chars",21,4); 
        (Duplicate_name,"last_user_image_count","files:1",1,1) ];

    (* exec/tests/suite/resume.rs *)
    hn "exec/tests/suite/resume.rs" "exec_sse_response" 113 false
      [ (Segment,"exec","pos:1/3",1,4); (Segment,"sse","pos:2/3",2,3); 
        (Segment,"response","pos:3/3",3,8); 
        (Name_length,"exec_sse_response","chars",17,3); 
        (Duplicate_name,"exec_sse_response","files:2",2,2) ];

    (* exec/tests/suite/resume.rs *)
    hn "exec/tests/suite/resume.rs" "mount_exec_responses" 123 true
      [ (Segment,"mount","pos:1/3",1,5); (Segment,"exec","pos:2/3",2,4); 
        (Segment,"responses","pos:3/3",3,9); 
        (Name_length,"mount_exec_responses","chars",20,3); 
        (Duplicate_name,"mount_exec_responses","files:1",1,1) ];

    (* exec/tests/suite/sandbox.rs *)
    hn "exec/tests/suite/sandbox.rs" "spawn_command_under_sandbox" 15 true
      [ (Segment,"spawn","pos:1/4",1,5); 
        (Segment,"command","pos:2/4",2,7); 
        (Segment,"under","pos:3/4",3,5); 
        (Segment,"sandbox","pos:4/4",4,7); 
        (Name_length,"spawn_command_under_sandbox","chars",27,4); 
        (Duplicate_name,"spawn_command_under_sandbox","files:1",1,1) ];

    (* exec/tests/suite/sandbox.rs *)
    hn "exec/tests/suite/sandbox.rs" "linux_sandbox_test_env" 101 true
      [ (Segment,"linux","pos:1/4",1,5); 
        (Segment,"sandbox","pos:2/4",2,7); 
        (Segment,"test","pos:3/4",3,4); (Segment,"env","pos:4/4",4,3); 
        (Name_length,"linux_sandbox_test_env","chars",22,4); 
        (Duplicate_name,"linux_sandbox_test_env","files:1",1,1) ];

    (* exec/tests/suite/sandbox.rs *)
    hn "exec/tests/suite/sandbox.rs" "can_apply_linux_sandbox_policy" 124 true
      [ (Segment,"can","pos:1/5",1,3); (Segment,"apply","pos:2/5",2,5); 
        (Segment,"linux","pos:3/5",3,5); 
        (Segment,"sandbox","pos:4/5",4,7); 
        (Segment,"policy","pos:5/5",5,6); 
        (Name_length,"can_apply_linux_sandbox_policy","chars",30,5); 
        (Duplicate_name,"can_apply_linux_sandbox_policy","files:1",1,1) ];

    (* exec/tests/suite/sandbox.rs *)
    hn "exec/tests/suite/sandbox.rs" "unix_sock_body" 419 false
      [ (Segment,"unix","pos:1/3",1,4); (Segment,"sock","pos:2/3",2,4); 
        (Segment,"body","pos:3/3",3,4); 
        (Name_length,"unix_sock_body","chars",14,3); 
        (Duplicate_name,"unix_sock_body","files:1",1,1) ];

    (* exec/tests/suite/sandbox.rs *)
    hn "exec/tests/suite/sandbox.rs" "run_code_under_sandbox" 505 true
      [ (Segment,"run","pos:1/4",1,3); (Segment,"code","pos:2/4",2,4); 
        (Segment,"under","pos:3/4",3,5); 
        (Segment,"sandbox","pos:4/4",4,7); 
        (Name_length,"run_code_under_sandbox","chars",22,4); 
        (Duplicate_name,"run_code_under_sandbox","files:1",1,1) ];

    (* exec/tests/suite/seatbelt.rs *)
    hn "exec/tests/suite/seatbelt.rs" "workspace_fixture" 122 false
      [ (Segment,"workspace","pos:1/2",1,9); 
        (Segment,"fixture","pos:2/2",2,7); 
        (Name_length,"workspace_fixture","chars",17,2); 
        (Duplicate_name,"workspace_fixture","files:1",1,1) ];

    (* exec/tests/suite/seatbelt.rs *)
    hn "exec/tests/suite/seatbelt.rs" "permission_profile" 133 false
      [ (Segment,"permission","pos:1/2",1,10); 
        (Segment,"profile","pos:2/2",2,7); 
        (Name_length,"permission_profile","chars",18,2); 
        (Duplicate_name,"permission_profile","files:1",1,1) ];

    (* exec/tests/suite/seatbelt.rs *)
    hn "exec/tests/suite/seatbelt.rs" "denied_glob_profile" 154 false
      [ (Segment,"denied","pos:1/3",1,6); 
        (Segment,"glob","pos:2/3",2,4); 
        (Segment,"profile","pos:3/3",3,7); 
        (Name_length,"denied_glob_profile","chars",19,3); 
        (Duplicate_name,"denied_glob_profile","files:1",1,1) ];

    (* exec/tests/suite/seatbelt.rs *)
    hn "exec/tests/suite/seatbelt.rs" "run_sandboxed_command" 164 true
      [ (Segment,"run","pos:1/3",1,3); 
        (Segment,"sandboxed","pos:2/3",2,9); 
        (Segment,"command","pos:3/3",3,7); 
        (Name_length,"run_sandboxed_command","chars",21,3); 
        (Duplicate_name,"run_sandboxed_command","files:1",1,1) ];

    (* exec/tests/suite/seatbelt.rs *)
    hn "exec/tests/suite/seatbelt.rs" "run_path_command" 184 true
      [ (Segment,"run","pos:1/3",1,3); (Segment,"path","pos:2/3",2,4); 
        (Segment,"command","pos:3/3",3,7); 
        (Name_length,"run_path_command","chars",16,3); 
        (Duplicate_name,"run_path_command","files:1",1,1) ];

    (* exec/tests/suite/seatbelt.rs *)
    hn "exec/tests/suite/seatbelt.rs" "assert_denied_read" 198 true
      [ (Segment,"assert","pos:1/3",1,6); 
        (Segment,"denied","pos:2/3",2,6); 
        (Segment,"read","pos:3/3",3,4); 
        (Name_length,"assert_denied_read","chars",18,3); 
        (Duplicate_name,"assert_denied_read","files:1",1,1) ];

    (* exec/tests/suite/seatbelt.rs *)
    hn "exec/tests/suite/seatbelt.rs" "assert_file_contents" 212 false
      [ (Segment,"assert","pos:1/3",1,6); 
        (Segment,"file","pos:2/3",2,4); 
        (Segment,"contents","pos:3/3",3,8); 
        (Name_length,"assert_file_contents","chars",20,3); 
        (Duplicate_name,"assert_file_contents","files:1",1,1) ];

    (* exec/tests/suite/seatbelt.rs *)
    hn "exec/tests/suite/seatbelt.rs" "run_shell_command" 216 true
      [ (Segment,"run","pos:1/3",1,3); (Segment,"shell","pos:2/3",2,5); 
        (Segment,"command","pos:3/3",3,7); 
        (Name_length,"run_shell_command","chars",17,3); 
        (Duplicate_name,"run_shell_command","files:1",1,1) ];

    (* exec/tests/suite/seatbelt.rs *)
    hn "exec/tests/suite/seatbelt.rs" "run_after_policy_applied" 236 true
      [ (Segment,"run","pos:1/4",1,3); (Segment,"after","pos:2/4",2,5); 
        (Segment,"policy","pos:3/4",3,6); 
        (Segment,"applied","pos:4/4",4,7); 
        (Name_length,"run_after_policy_applied","chars",24,4); 
        (Duplicate_name,"run_after_policy_applied","files:1",1,1) ];

    (* exec/tests/suite/server_error_exit.rs *)
    hn "exec/tests/suite/server_error_exit.rs" "command" 33 false
      [ (Segment,"command","pos:1/1",1,7); 
        (Name_length,"command","chars",7,1); 
        (Duplicate_name,"command","files:4",4,4) ];

    (* exec/tests/suite/server_error_exit.rs *)
    hn "exec/tests/suite/server_error_exit.rs" "check_sigterm_cleanup" 102 true
      [ (Segment,"check","pos:1/3",1,5); 
        (Segment,"sigterm","pos:2/3",2,7); 
        (Segment,"cleanup","pos:3/3",3,7); 
        (Name_length,"check_sigterm_cleanup","chars",21,3); 
        (Duplicate_name,"check_sigterm_cleanup","files:1",1,1) ];

    (* exec/tests/suite/worktree.rs *)
    hn "exec/tests/suite/worktree.rs" "git" 24 false
      [ (Segment,"git","pos:1/1",1,3); (Name_length,"git","chars",3,1); 
        (Duplicate_name,"git","files:2",2,2) ];

    (* exec/tests/suite/worktree.rs *)
    hn "exec/tests/suite/worktree.rs" "started_thread" 43 false
      [ (Segment,"started","pos:1/2",1,7); 
        (Segment,"thread","pos:2/2",2,6); 
        (Name_length,"started_thread","chars",14,2); 
        (Duplicate_name,"started_thread","files:2",2,2) ];
  ]

let all_entries =
  List.concat_map (fun c -> c.hn_entries)
    live_helper_name_cases

let distinct xs =
  List.length (List.sort_uniq compare xs)

let kind_count kind =
  List.length
    (List.filter (fun (k, _, _, _, _) -> k = kind)
       all_entries)

let entries_of_async async_ =
  List.fold_left
    (fun acc c ->
      if c.hn_async = async_ then
        acc + List.length c.hn_entries
      else acc)
    0 live_helper_name_cases

let domain_rows domain =
  List.length
    (List.filter
       (fun c -> domain_of_file c.hn_file = domain)
       live_helper_name_cases)

let domain_entries domain =
  List.fold_left
    (fun acc c ->
      if domain_of_file c.hn_file = domain then
        acc + List.length c.hn_entries
      else acc)
    0 live_helper_name_cases

let entries_of_kind kind =
  List.filter (fun (k, _, _, _, _) -> k = kind)
    all_entries

let subject_count kind subject =
  List.length
    (List.filter
       (fun (k, s, _, _, _) -> k = kind && s = subject)
       all_entries)


let live_helper_name_goldens_check () =
  [
    ( "141 helper rows, 55 async, row set equals \
       round-82 adjacency rows",
      List.length live_helper_name_cases = 141
      && List.length
           (List.filter (fun c -> c.hn_async)
              live_helper_name_cases)
         = 55
      && List.map
           (fun c ->
             (c.hn_file, c.hn_name, c.hn_line, c.hn_async))
           live_helper_name_cases
         = List.map
             (fun c ->
               ( c.Codex_cli_live_test_helper_adjacency_surface
                 .ha_file,
                 c.Codex_cli_live_test_helper_adjacency_surface
                 .ha_name,
                 c.Codex_cli_live_test_helper_adjacency_surface
                 .ha_line,
                 c.Codex_cli_live_test_helper_adjacency_surface
                 .ha_async ))
             Codex_cli_live_test_helper_adjacency_surface
             .live_helper_adjacency_cases );
    ( "698 entries: Segment 416, Name_length 141, \
       Duplicate_name 141",
      List.length all_entries = 698
      && kind_count Segment = 416
      && kind_count Name_length = 141
      && kind_count Duplicate_name = 141 );
    ( "async 280 entries, sync 418",
      entries_of_async true = 280
      && entries_of_async false = 418 );
    ( "domain entry and row splits",
      domain_entries Integration_helper
      = 485
      && domain_rows Integration_helper = 95
      && domain_entries Exec_helper
         = 165
      && domain_rows Exec_helper = 32
      && domain_entries Doctor_helper
         = 18
      && domain_rows Doctor_helper = 5
      && domain_entries Support_helper
         = 30
      && domain_rows Support_helper = 9 );
    ( "114 distinct names, 197 distinct segments, \
       39 files",
      distinct
        (List.map (fun c -> c.hn_name)
           live_helper_name_cases)
      = 114
      && distinct
           (List.map
              (fun (_, s, _, _, _) -> s)
              (entries_of_kind Segment))
         = 197
      && distinct
           (List.map (fun c -> c.hn_file)
              live_helper_name_cases)
         = 39 );
    ( "segment vocabulary head: command 27, \
       marketplace 20, codex 14",
      subject_count Segment "command" = 27
      && subject_count Segment "marketplace" = 20
      && subject_count Segment "codex" = 14
      && subject_count Segment "run" = 12
      && subject_count Segment "with" = 11 );
    ( "name length profile: total 2814, min 3, \
       max 65",
      List.fold_left
        (fun acc (_, _, _, n, _) -> acc + n)
        0 (entries_of_kind Name_length)
      = 2814
      && List.fold_left
           (fun acc (_, _, _, n, _) -> min acc n)
           max_int (entries_of_kind Name_length)
         = 3
      && List.fold_left
           (fun acc (_, _, _, n, _) -> max acc n)
           0 (entries_of_kind Name_length)
         = 65
      && List.fold_left
           (fun acc (_, _, _, _, n) -> max acc n)
           0 (entries_of_kind Name_length)
         = 9 );
    ( "reuse: codex_command 13, new 5, command 4, \
       drop 3",
      subject_count Duplicate_name "codex_command" = 13
      && subject_count Duplicate_name "new" = 5
      && subject_count Duplicate_name "command" = 4
      && subject_count Duplicate_name "drop" = 3
      && List.length
           (List.filter
              (fun (_, _, _, n, _) -> n > 1)
              (entries_of_kind Duplicate_name))
         = 37 );
  ]

