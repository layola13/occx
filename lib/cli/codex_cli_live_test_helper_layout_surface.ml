(* Cli completeness deepening round 84: live-test
   helper definition-layout spine surface
   (2026-12-26; upstream 52baeae).

   Remaining untranscribed cli surface was 0; rounds
   20/22/24/26-83 transcribed the helper definitions,
   imports, attributes, helper-body surfaces, usage,
   signature, definition context, adjacency and name
   morphology, but the physical layout of each helper
   definition was never one spine: round 81 kept the
   span, signature-line and blank-line counts, never
   the indentation of the fn and closing-brace lines,
   the column the fn keyword starts at (visibility
   and async prefixes), the indent step into the
   first body line, or how wide the widest line of
   the definition runs.  This module transcribes
   that surface 1:1 per helper in layout order, over
   the 39 live-test files that define helpers (row
   set and order equal the round-83 name rows
   exactly, 141 helpers, 55 async; spans reused from
   round 81, every name re-verified against the
   upstream fn line).  The registered spine: 846
   entries, six per helper -- Fn_indent,
   Closing_indent, Body_step, Max_line_width,
   Wide_lines, Span_chars, 141 each.  Layout is
   rustfmt-uniform: fn and closing indent 0 in 112
   helpers, 4 in 27 (impl methods), 8 in the 2
   nested Drop impls, closing always a bare brace
   at the fn indent, and the first body line always
   steps exactly 4 deeper; no definition line
   carries a tab or trailing whitespace.  The fn
   keyword column spreads over the prefix forms:
   0 x68, 6 x39 (async), 10 x13, 4 x9, 15 x4,
   8 x3, 11 x2, 14 and 17 once.  Line widths are
   the one irregular axis: widest line per helper
   runs 36..215 chars, 12 helpers carry a line over
   100 chars (64 such lines in total, concentrated
   in the scenario helpers), the widest single line
   215 chars in local_provider.  Definition text
   totals 192,101 chars over the 4,967 span lines.
   Async 330 entries, sync 516; domains integration
   570/95, exec 192/32, support 54/9, doctor 30/5.
   Nothing here runs a test; live replay of the 424
   stays with the differential loop.

   The kind is the layout slot, the subject the
   helper name (line:<n> for the widest line, >100
   for the wide count), the detail the unit marker,
   the first int the indent, step, width, count or
   char total, the second the fn column, end line,
   body indent, widest-line offset in the span, or
   span lines.  Goldens cross-check the row set
   against the round-83 name rows and pin every
   kind, domain and async count and the indent,
   step and width profile.

   Reuse: ococ has no codex live-test surface;
   nothing carried verbatim per lion criterion, no
   link to ocaml_opencode_lib.  New-write share:
   100% (helper layout data is upstream semantics
   copied 1:1; names and line metrics only, no
   fixture values). *)

type helper_layout_kind =
  | Fn_indent
  | Closing_indent
  | Body_step
  | Max_line_width
  | Wide_lines
  | Span_chars

type helper_layout_domain =
  | Doctor_helper
  | Integration_helper
  | Exec_helper
  | Support_helper

type live_helper_layout_case = {
  hl_file : string;
  hl_name : string;
  hl_line : int;
  hl_async : bool;
  hl_entries :
    (helper_layout_kind * string * string * int * int)
    list;
      (* layout slot, subject name or marker, unit
         detail, indent/step/width/count/chars, fn
         column/end line/body indent/offset/span, in
         layout order *)
}

let hl file name line async_ entries =
  {
    hl_file = file;
    hl_name = name;
    hl_line = line;
    hl_async = async_;
    hl_entries = entries;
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

let live_helper_layout_cases =
  [

    (* cli/tests/app_server.rs *)
    hl "cli/tests/app_server.rs" "codex_command" 14 false
      [ (Fn_indent,"codex_command","spaces",0,0);
        (Closing_indent,"codex_command","}",0,24);
        (Body_step,"codex_command","first-body-line",4,4);
        (Max_line_width,"line:15","chars",87,2);
        (Wide_lines,">100","count",0,11);
        (Span_chars,"codex_command","chars",471,11) ];

    (* cli/tests/app_server_daemon/package.rs *)
    hl "cli/tests/app_server_daemon/package.rs" "packaged_daemon_launch" 21 false
      [ (Fn_indent,"packaged_daemon_launch","spaces",0,0);
        (Closing_indent,"packaged_daemon_launch","}",0,204);
        (Body_step,"packaged_daemon_launch","first-body-line",4,4);
        (Max_line_width,"line:94","chars",95,74);
        (Wide_lines,">100","count",0,184);
        (Span_chars,"packaged_daemon_launch","chars",7060,184) ];

    (* cli/tests/app_server_daemon/support.rs *)
    hl "cli/tests/app_server_daemon/support.rs" "new" 24 false
      [ (Fn_indent,"new","spaces",4,15); (Closing_indent,"new","}",4,73);
        (Body_step,"new","first-body-line",4,8);
        (Max_line_width,"line:40","chars",91,17);
        (Wide_lines,">100","count",0,50);
        (Span_chars,"new","chars",2134,50) ];

    (* cli/tests/app_server_daemon/support.rs *)
    hl "cli/tests/app_server_daemon/support.rs" "command" 75 false
      [ (Fn_indent,"command","spaces",4,15);
        (Closing_indent,"command","}",4,79);
        (Body_step,"command","first-body-line",4,8);
        (Max_line_width,"line:76","chars",52,2);
        (Wide_lines,">100","count",0,5);
        (Span_chars,"command","chars",169,5) ];

    (* cli/tests/app_server_daemon/support.rs *)
    hl "cli/tests/app_server_daemon/support.rs" "lifecycle" 81 false
      [ (Fn_indent,"lifecycle","spaces",4,15);
        (Closing_indent,"lifecycle","}",4,92);
        (Body_step,"lifecycle","first-body-line",4,8);
        (Max_line_width,"line:81","chars",67,1);
        (Wide_lines,">100","count",0,12);
        (Span_chars,"lifecycle","chars",398,12) ];

    (* cli/tests/app_server_daemon/support.rs *)
    hl "cli/tests/app_server_daemon/support.rs" "pid" 94 false
      [ (Fn_indent,"pid","spaces",4,15); (Closing_indent,"pid","}",4,100);
        (Body_step,"pid","first-body-line",4,8);
        (Max_line_width,"line:95","chars",89,2);
        (Wide_lines,">100","count",0,7); (Span_chars,"pid","chars",339,7) ];

    (* cli/tests/app_server_daemon/support.rs *)
    hl "cli/tests/app_server_daemon/support.rs" "drop" 104 false
      [ (Fn_indent,"drop","spaces",4,4); (Closing_indent,"drop","}",4,113);
        (Body_step,"drop","first-body-line",4,8);
        (Max_line_width,"line:110","chars",61,7);
        (Wide_lines,">100","count",0,10);
        (Span_chars,"drop","chars",316,10) ];

    (* cli/tests/app_server_daemon/support.rs *)
    hl "cli/tests/app_server_daemon/support.rs" "signal" 116 false
      [ (Fn_indent,"signal","spaces",0,11);
        (Closing_indent,"signal","}",0,124);
        (Body_step,"signal","first-body-line",4,4);
        (Max_line_width,"line:117","chars",74,2);
        (Wide_lines,">100","count",0,9);
        (Span_chars,"signal","chars",302,9) ];

    (* cli/tests/app_server_daemon/support.rs *)
    hl "cli/tests/app_server_daemon/support.rs" "wait_for_exit" 126 false
      [ (Fn_indent,"wait_for_exit","spaces",0,11);
        (Closing_indent,"wait_for_exit","}",0,140);
        (Body_step,"wait_for_exit","first-body-line",4,4);
        (Max_line_width,"line:137","chars",78,12);
        (Wide_lines,">100","count",0,15);
        (Span_chars,"wait_for_exit","chars",594,15) ];

    (* cli/tests/app_server_daemon_windows.rs *)
    hl "cli/tests/app_server_daemon_windows.rs" "drop" 56 false
      [ (Fn_indent,"drop","spaces",8,8); (Closing_indent,"drop","}",8,58);
        (Body_step,"drop","first-body-line",4,12);
        (Max_line_width,"line:57","chars",36,2);
        (Wide_lines,">100","count",0,3); (Span_chars,"drop","chars",73,3) ];

    (* cli/tests/cloud_config.rs *)
    hl "cli/tests/cloud_config.rs" "for_backend" 59 true
      [ (Fn_indent,"for_backend","spaces",4,10);
        (Closing_indent,"for_backend","}",4,103);
        (Body_step,"for_backend","first-body-line",4,8);
        (Max_line_width,"line:81","chars",134,23);
        (Wide_lines,">100","count",1,45);
        (Span_chars,"for_backend","chars",1663,45) ];

    (* cli/tests/cloud_config.rs *)
    hl "cli/tests/cloud_config.rs" "new" 105 true
      [ (Fn_indent,"new","spaces",4,10); (Closing_indent,"new","}",4,140);
        (Body_step,"new","first-body-line",4,8);
        (Max_line_width,"line:126","chars",74,22);
        (Wide_lines,">100","count",0,36);
        (Span_chars,"new","chars",1380,36) ];

    (* cli/tests/cloud_config.rs *)
    hl "cli/tests/cloud_config.rs" "command" 142 false
      [ (Fn_indent,"command","spaces",4,4);
        (Closing_indent,"command","}",4,158);
        (Body_step,"command","first-body-line",4,8);
        (Max_line_width,"line:143","chars",83,2);
        (Wide_lines,">100","count",0,17);
        (Span_chars,"command","chars",728,17) ];

    (* cli/tests/cloud_config.rs *)
    hl "cli/tests/cloud_config.rs" "output" 160 true
      [ (Fn_indent,"output","spaces",4,10);
        (Closing_indent,"output","}",4,171);
        (Body_step,"output","first-body-line",4,8);
        (Max_line_width,"line:164","chars",67,5);
        (Wide_lines,">100","count",0,12);
        (Span_chars,"output","chars",427,12) ];

    (* cli/tests/cloud_config.rs *)
    hl "cli/tests/cloud_config.rs" "assert_user_config_unchanged" 173 false
      [ (Fn_indent,"assert_user_config_unchanged","spaces",4,4);
        (Closing_indent,"assert_user_config_unchanged","}",4,179);
        (Body_step,"assert_user_config_unchanged","first-body-line",4,8);
        (Max_line_width,"line:175","chars",81,3);
        (Wide_lines,">100","count",0,7);
        (Span_chars,"assert_user_config_unchanged","chars",215,7) ];

    (* cli/tests/cloud_config.rs *)
    hl "cli/tests/cloud_config.rs" "mock_startup_bundle" 475 true
      [ (Fn_indent,"mock_startup_bundle","spaces",0,6);
        (Closing_indent,"mock_startup_bundle","}",0,491);
        (Body_step,"mock_startup_bundle","first-body-line",4,4);
        (Max_line_width,"line:479","chars",101,5);
        (Wide_lines,">100","count",1,17);
        (Span_chars,"mock_startup_bundle","chars",659,17) ];

    (* cli/tests/cloud_config.rs *)
    hl "cli/tests/cloud_config.rs" "successful_json" 535 true
      [ (Fn_indent,"successful_json","spaces",0,6);
        (Closing_indent,"successful_json","}",0,539);
        (Body_step,"successful_json","first-body-line",4,4);
        (Max_line_width,"line:535","chars",66,1);
        (Wide_lines,">100","count",0,5);
        (Span_chars,"successful_json","chars",206,5) ];

    (* cli/tests/cloud_config.rs *)
    hl "cli/tests/cloud_config.rs" "check_registration" 764 true
      [ (Fn_indent,"check_registration","spaces",0,6);
        (Closing_indent,"check_registration","}",0,809);
        (Body_step,"check_registration","first-body-line",4,4);
        (Max_line_width,"line:781","chars",87,18);
        (Wide_lines,">100","count",0,46);
        (Span_chars,"check_registration","chars",1547,46) ];

    (* cli/tests/common/remote_exec.rs *)
    hl "cli/tests/common/remote_exec.rs" "start" 38 true
      [ (Fn_indent,"start","spaces",4,14);
        (Closing_indent,"start","}",4,107);
        (Body_step,"start","first-body-line",4,8);
        (Max_line_width,"line:57","chars",89,20);
        (Wide_lines,">100","count",0,70);
        (Span_chars,"start","chars",2697,70) ];

    (* cli/tests/common/remote_exec.rs *)
    hl "cli/tests/common/remote_exec.rs" "caller_command" 109 false
      [ (Fn_indent,"caller_command","spaces",4,8);
        (Closing_indent,"caller_command","}",4,116);
        (Body_step,"caller_command","first-body-line",4,8);
        (Max_line_width,"line:112","chars",55,4);
        (Wide_lines,">100","count",0,8);
        (Span_chars,"caller_command","chars",268,8) ];

    (* cli/tests/daemon_startup.rs *)
    hl "cli/tests/daemon_startup.rs" "check_terminal_resume_procfs" 16 false
      [ (Fn_indent,"check_terminal_resume_procfs","spaces",0,0);
        (Closing_indent,"check_terminal_resume_procfs","}",0,45);
        (Body_step,"check_terminal_resume_procfs","first-body-line",4,4);
        (Max_line_width,"line:23","chars",77,8);
        (Wide_lines,">100","count",0,30);
        (Span_chars,"check_terminal_resume_procfs","chars",1052,30) ];

    (* cli/tests/daemon_startup.rs *)
    hl "cli/tests/daemon_startup.rs" "daemon_startup" 241 true
      [ (Fn_indent,"daemon_startup","spaces",0,6);
        (Closing_indent,"daemon_startup","}",0,976);
        (Body_step,"daemon_startup","first-body-line",4,4);
        (Max_line_width,"line:908","chars",167,668);
        (Wide_lines,">100","count",31,736);
        (Span_chars,"daemon_startup","chars",35882,736) ];

    (* cli/tests/debug_clear_memories.rs *)
    hl "cli/tests/debug_clear_memories.rs" "codex_command" 9 false
      [ (Fn_indent,"codex_command","spaces",0,0);
        (Closing_indent,"codex_command","}",0,13);
        (Body_step,"codex_command","first-body-line",4,4);
        (Max_line_width,"line:10","chars",87,2);
        (Wide_lines,">100","count",0,5);
        (Span_chars,"codex_command","chars",205,5) ];

    (* cli/tests/debug_models.rs *)
    hl "cli/tests/debug_models.rs" "codex_command" 6 false
      [ (Fn_indent,"codex_command","spaces",0,0);
        (Closing_indent,"codex_command","}",0,10);
        (Body_step,"codex_command","first-body-line",4,4);
        (Max_line_width,"line:7","chars",87,2);
        (Wide_lines,">100","count",0,5);
        (Span_chars,"codex_command","chars",205,5) ];

    (* cli/tests/doctor_enterprise_network.rs *)
    hl "cli/tests/doctor_enterprise_network.rs" "local_provider" 24 true
      [ (Fn_indent,"local_provider","spaces",0,6);
        (Closing_indent,"local_provider","}",0,44);
        (Body_step,"local_provider","first-body-line",4,4);
        (Max_line_width,"line:39","chars",215,16);
        (Wide_lines,">100","count",1,21);
        (Span_chars,"local_provider","chars",840,21) ];

    (* cli/tests/doctor_enterprise_network.rs *)
    hl "cli/tests/doctor_enterprise_network.rs" "local_command" 46 false
      [ (Fn_indent,"local_command","spaces",0,0);
        (Closing_indent,"local_command","}",0,73);
        (Body_step,"local_command","first-body-line",4,4);
        (Max_line_width,"line:47","chars",79,2);
        (Wide_lines,">100","count",0,28);
        (Span_chars,"local_command","chars",792,28) ];

    (* cli/tests/doctor_enterprise_network.rs *)
    hl "cli/tests/doctor_enterprise_network.rs" "doctor_report" 454 false
      [ (Fn_indent,"doctor_report","spaces",0,0);
        (Closing_indent,"doctor_report","}",0,463);
        (Body_step,"doctor_report","first-body-line",4,4);
        (Max_line_width,"line:462","chars",93,9);
        (Wide_lines,">100","count",0,10);
        (Span_chars,"doctor_report","chars",386,10) ];

    (* cli/tests/doctor_path_safety.rs *)
    hl "cli/tests/doctor_path_safety.rs" "new" 36 false
      [ (Fn_indent,"new","spaces",4,4); (Closing_indent,"new","}",4,116);
        (Body_step,"new","first-body-line",4,8);
        (Max_line_width,"line:92","chars",99,57);
        (Wide_lines,">100","count",0,81);
        (Span_chars,"new","chars",3031,81) ];

    (* cli/tests/doctor_path_safety.rs *)
    hl "cli/tests/doctor_path_safety.rs" "command" 118 false
      [ (Fn_indent,"command","spaces",4,4);
        (Closing_indent,"command","}",4,152);
        (Body_step,"command","first-body-line",4,8);
        (Max_line_width,"line:119","chars",66,2);
        (Wide_lines,">100","count",0,35);
        (Span_chars,"command","chars",1428,35) ];

    (* cli/tests/exec_server.rs *)
    hl "cli/tests/exec_server.rs" "codex_command" 64 false
      [ (Fn_indent,"codex_command","spaces",0,0);
        (Closing_indent,"codex_command","}",0,68);
        (Body_step,"codex_command","first-body-line",4,4);
        (Max_line_width,"line:65","chars",87,2);
        (Wide_lines,">100","count",0,5);
        (Span_chars,"codex_command","chars",205,5) ];

    (* cli/tests/exec_server.rs *)
    hl "cli/tests/exec_server.rs" "assert_pat_registry_reload" 219 true
      [ (Fn_indent,"assert_pat_registry_reload","spaces",0,6);
        (Closing_indent,"assert_pat_registry_reload","}",0,422);
        (Body_step,"assert_pat_registry_reload","first-body-line",4,4);
        (Max_line_width,"line:334","chars",98,116);
        (Wide_lines,">100","count",0,204);
        (Span_chars,"assert_pat_registry_reload","chars",7968,204) ];

    (* cli/tests/exec_server.rs *)
    hl "cli/tests/exec_server.rs" "accept_parent_lifetime_websocket" 1041 true
      [ (Fn_indent,"accept_parent_lifetime_websocket","spaces",0,6);
        (Closing_indent,"accept_parent_lifetime_websocket","}",0,1052);
        (Body_step,"accept_parent_lifetime_websocket","first-body-line",4,4);
        (Max_line_width,"line:1047","chars",74,7);
        (Wide_lines,">100","count",0,12);
        (Span_chars,"accept_parent_lifetime_websocket","chars",473,12) ];

    (* cli/tests/exec_server.rs *)
    hl "cli/tests/exec_server.rs" "registered_parent_lifetime_executor_public_key" 1054 true
      [ (Fn_indent,"registered_parent_lifetime_executor_public_key","spaces",0,6);
        (Closing_indent,"registered_parent_lifetime_executor_public_key","}",0,1067);
        (Body_step,"registered_parent_lifetime_executor_public_key","first-body-line",4,4);
        (Max_line_width,"line:1066","chars",83,13);
        (Wide_lines,">100","count",0,14);
        (Span_chars,"registered_parent_lifetime_executor_public_key","chars",584,14) ];

    (* cli/tests/exec_server.rs *)
    hl "cli/tests/exec_server.rs" "proxy_parent_lifetime_relay" 1069 true
      [ (Fn_indent,"proxy_parent_lifetime_relay","spaces",0,6);
        (Closing_indent,"proxy_parent_lifetime_relay","}",0,1090);
        (Body_step,"proxy_parent_lifetime_relay","first-body-line",4,4);
        (Max_line_width,"line:1070","chars",60,2);
        (Wide_lines,">100","count",0,22);
        (Span_chars,"proxy_parent_lifetime_relay","chars",625,22) ];

    (* cli/tests/exec_server.rs *)
    hl "cli/tests/exec_server.rs" "send_json_line" 1241 true
      [ (Fn_indent,"send_json_line","spaces",0,6);
        (Closing_indent,"send_json_line","}",0,1250);
        (Body_step,"send_json_line","first-body-line",4,4);
        (Max_line_width,"line:1242","chars",53,2);
        (Wide_lines,">100","count",0,10);
        (Span_chars,"send_json_line","chars",274,10) ];

    (* cli/tests/exec_server.rs *)
    hl "cli/tests/exec_server.rs" "wait_for_response" 1300 true
      [ (Fn_indent,"wait_for_response","spaces",0,6);
        (Closing_indent,"wait_for_response","}",0,1318);
        (Body_step,"wait_for_response","first-body-line",4,4);
        (Max_line_width,"line:1307","chars",85,8);
        (Wide_lines,">100","count",0,19);
        (Span_chars,"wait_for_response","chars",659,19) ];

    (* cli/tests/exec_server.rs *)
    hl "cli/tests/exec_server.rs" "assert_metric_point" 1320 false
      [ (Fn_indent,"assert_metric_point","spaces",0,0);
        (Closing_indent,"assert_metric_point","}",0,1360);
        (Body_step,"assert_metric_point","first-body-line",4,4);
        (Max_line_width,"line:1348","chars",95,29);
        (Wide_lines,">100","count",0,41);
        (Span_chars,"assert_metric_point","chars",1663,41) ];

    (* cli/tests/features.rs *)
    hl "cli/tests/features.rs" "codex_command" 22 false
      [ (Fn_indent,"codex_command","spaces",0,0);
        (Closing_indent,"codex_command","}",0,26);
        (Body_step,"codex_command","first-body-line",4,4);
        (Max_line_width,"line:23","chars",87,2);
        (Wide_lines,">100","count",0,5);
        (Span_chars,"codex_command","chars",205,5) ];

    (* cli/tests/login.rs *)
    hl "cli/tests/login.rs" "codex_command" 33 false
      [ (Fn_indent,"codex_command","spaces",0,0);
        (Closing_indent,"codex_command","}",0,37);
        (Body_step,"codex_command","first-body-line",4,4);
        (Max_line_width,"line:34","chars",87,2);
        (Wide_lines,">100","count",0,5);
        (Span_chars,"codex_command","chars",205,5) ];

    (* cli/tests/login.rs *)
    hl "cli/tests/login.rs" "workload_identity_command" 39 false
      [ (Fn_indent,"workload_identity_command","spaces",0,0);
        (Closing_indent,"workload_identity_command","}",0,49);
        (Body_step,"workload_identity_command","first-body-line",4,4);
        (Max_line_width,"line:39","chars",99,1);
        (Wide_lines,">100","count",0,11);
        (Span_chars,"workload_identity_command","chars",497,11) ];

    (* cli/tests/login.rs *)
    hl "cli/tests/login.rs" "write_file_auth_config" 51 false
      [ (Fn_indent,"write_file_auth_config","spaces",0,0);
        (Closing_indent,"write_file_auth_config","}",0,57);
        (Body_step,"write_file_auth_config","first-body-line",4,4);
        (Max_line_width,"line:51","chars",60,1);
        (Wide_lines,">100","count",0,7);
        (Span_chars,"write_file_auth_config","chars",186,7) ];

    (* cli/tests/login.rs *)
    hl "cli/tests/login.rs" "read_auth_json" 59 false
      [ (Fn_indent,"read_auth_json","spaces",0,0);
        (Closing_indent,"read_auth_json","}",0,62);
        (Body_step,"read_auth_json","first-body-line",4,4);
        (Max_line_width,"line:60","chars",75,2);
        (Wide_lines,">100","count",0,4);
        (Span_chars,"read_auth_json","chars",172,4) ];

    (* cli/tests/marketplace_add.rs *)
    hl "cli/tests/marketplace_add.rs" "codex_command" 11 false
      [ (Fn_indent,"codex_command","spaces",0,0);
        (Closing_indent,"codex_command","}",0,15);
        (Body_step,"codex_command","first-body-line",4,4);
        (Max_line_width,"line:12","chars",87,2);
        (Wide_lines,">100","count",0,5);
        (Span_chars,"codex_command","chars",205,5) ];

    (* cli/tests/marketplace_add.rs *)
    hl "cli/tests/marketplace_add.rs" "write_marketplace_source" 17 false
      [ (Fn_indent,"write_marketplace_source","spaces",0,0);
        (Closing_indent,"write_marketplace_source","}",0,41);
        (Body_step,"write_marketplace_source","first-body-line",4,4);
        (Max_line_width,"line:19","chars",74,3);
        (Wide_lines,">100","count",0,25);
        (Span_chars,"write_marketplace_source","chars",659,25) ];

    (* cli/tests/marketplace_remove.rs *)
    hl "cli/tests/marketplace_remove.rs" "codex_command" 12 false
      [ (Fn_indent,"codex_command","spaces",0,0);
        (Closing_indent,"codex_command","}",0,16);
        (Body_step,"codex_command","first-body-line",4,4);
        (Max_line_width,"line:13","chars",87,2);
        (Wide_lines,">100","count",0,5);
        (Span_chars,"codex_command","chars",205,5) ];

    (* cli/tests/marketplace_remove.rs *)
    hl "cli/tests/marketplace_remove.rs" "configured_marketplace_update" 18 false
      [ (Fn_indent,"configured_marketplace_update","spaces",0,0);
        (Closing_indent,"configured_marketplace_update","}",0,25);
        (Body_step,"configured_marketplace_update","first-body-line",4,4);
        (Max_line_width,"line:18","chars",72,1);
        (Wide_lines,">100","count",0,8);
        (Span_chars,"configured_marketplace_update","chars",243,8) ];

    (* cli/tests/marketplace_remove.rs *)
    hl "cli/tests/marketplace_remove.rs" "write_installed_marketplace" 27 false
      [ (Fn_indent,"write_installed_marketplace","spaces",0,0);
        (Closing_indent,"write_installed_marketplace","}",0,33);
        (Body_step,"write_installed_marketplace","first-body-line",4,4);
        (Max_line_width,"line:27","chars",89,1);
        (Wide_lines,">100","count",0,7);
        (Span_chars,"write_installed_marketplace","chars",365,7) ];

    (* cli/tests/marketplace_upgrade.rs *)
    hl "cli/tests/marketplace_upgrade.rs" "codex_command" 10 false
      [ (Fn_indent,"codex_command","spaces",0,0);
        (Closing_indent,"codex_command","}",0,14);
        (Body_step,"codex_command","first-body-line",4,4);
        (Max_line_width,"line:11","chars",87,2);
        (Wide_lines,">100","count",0,5);
        (Span_chars,"codex_command","chars",205,5) ];

    (* cli/tests/mcp_add_remove.rs *)
    hl "cli/tests/mcp_add_remove.rs" "codex_command" 17 false
      [ (Fn_indent,"codex_command","spaces",0,0);
        (Closing_indent,"codex_command","}",0,21);
        (Body_step,"codex_command","first-body-line",4,4);
        (Max_line_width,"line:18","chars",87,2);
        (Wide_lines,">100","count",0,5);
        (Span_chars,"codex_command","chars",205,5) ];

    (* cli/tests/mcp_list.rs *)
    hl "cli/tests/mcp_list.rs" "codex_command" 32 false
      [ (Fn_indent,"codex_command","spaces",0,0);
        (Closing_indent,"codex_command","}",0,36);
        (Body_step,"codex_command","first-body-line",4,4);
        (Max_line_width,"line:33","chars",87,2);
        (Wide_lines,">100","count",0,5);
        (Span_chars,"codex_command","chars",205,5) ];

    (* cli/tests/mcp_list.rs *)
    hl "cli/tests/mcp_list.rs" "configure_http_oauth_server" 38 true
      [ (Fn_indent,"configure_http_oauth_server","spaces",0,6);
        (Closing_indent,"configure_http_oauth_server","}",0,48);
        (Body_step,"configure_http_oauth_server","first-body-line",4,4);
        (Max_line_width,"line:38","chars",82,1);
        (Wide_lines,">100","count",0,11);
        (Span_chars,"configure_http_oauth_server","chars",368,11) ];

    (* cli/tests/mcp_login.rs *)
    hl "cli/tests/mcp_login.rs" "new" 41 true
      [ (Fn_indent,"new","spaces",4,10); (Closing_indent,"new","}",4,43);
        (Body_step,"new","first-body-line",4,8);
        (Max_line_width,"line:41","chars",71,1);
        (Wide_lines,">100","count",0,3); (Span_chars,"new","chars",137,3) ];

    (* cli/tests/mcp_login.rs *)
    hl "cli/tests/mcp_login.rs" "with_scopes" 45 true
      [ (Fn_indent,"with_scopes","spaces",4,10);
        (Closing_indent,"with_scopes","}",4,73);
        (Body_step,"with_scopes","first-body-line",4,8);
        (Max_line_width,"line:45","chars",96,1);
        (Wide_lines,">100","count",0,29);
        (Span_chars,"with_scopes","chars",1041,29) ];

    (* cli/tests/mcp_login.rs *)
    hl "cli/tests/mcp_login.rs" "mount_oauth" 75 true
      [ (Fn_indent,"mount_oauth","spaces",4,10);
        (Closing_indent,"mount_oauth","}",4,110);
        (Body_step,"mount_oauth","first-body-line",4,8);
        (Max_line_width,"line:86","chars",86,12);
        (Wide_lines,">100","count",0,36);
        (Span_chars,"mount_oauth","chars",1627,36) ];

    (* cli/tests/mcp_login.rs *)
    hl "cli/tests/mcp_login.rs" "mount_resource_metadata" 112 true
      [ (Fn_indent,"mount_resource_metadata","spaces",4,10);
        (Closing_indent,"mount_resource_metadata","}",4,134);
        (Body_step,"mount_resource_metadata","first-body-line",4,8);
        (Max_line_width,"line:122","chars",98,11);
        (Wide_lines,">100","count",0,23);
        (Span_chars,"mount_resource_metadata","chars",926,23) ];

    (* cli/tests/mcp_login.rs *)
    hl "cli/tests/mcp_login.rs" "start" 136 true
      [ (Fn_indent,"start","spaces",4,10);
        (Closing_indent,"start","}",4,170);
        (Body_step,"start","first-body-line",4,8);
        (Max_line_width,"line:150","chars",98,15);
        (Wide_lines,">100","count",0,35);
        (Span_chars,"start","chars",1416,35) ];

    (* cli/tests/mcp_login.rs *)
    hl "cli/tests/mcp_login.rs" "read_authorization_url" 173 true
      [ (Fn_indent,"read_authorization_url","spaces",0,6);
        (Closing_indent,"read_authorization_url","}",0,191);
        (Body_step,"read_authorization_url","first-body-line",4,4);
        (Max_line_width,"line:181","chars",90,9);
        (Wide_lines,">100","count",0,19);
        (Span_chars,"read_authorization_url","chars",581,19) ];

    (* cli/tests/mcp_login.rs *)
    hl "cli/tests/mcp_login.rs" "callback" 201 false
      [ (Fn_indent,"callback","spaces",4,4);
        (Closing_indent,"callback","}",4,210);
        (Body_step,"callback","first-body-line",4,8);
        (Max_line_width,"line:202","chars",97,2);
        (Wide_lines,">100","count",0,10);
        (Span_chars,"callback","chars",421,10) ];

    (* cli/tests/mcp_login.rs *)
    hl "cli/tests/mcp_login.rs" "finish" 212 true
      [ (Fn_indent,"finish","spaces",4,10);
        (Closing_indent,"finish","}",4,223);
        (Body_step,"finish","first-body-line",4,8);
        (Max_line_width,"line:216","chars",65,5);
        (Wide_lines,">100","count",0,12);
        (Span_chars,"finish","chars",408,12) ];

    (* cli/tests/mcp_login.rs *)
    hl "cli/tests/mcp_login.rs" "assert_no_browser_exchanges_pasted_callback_and_saves_credentials" 332 true
      [ (Fn_indent,"assert_no_browser_exchanges_pasted_callback_and_saves_credentials","spaces",0,6);
        (Closing_indent,"assert_no_browser_exchanges_pasted_callback_and_saves_credentials","}",0,413);
        (Body_step,"assert_no_browser_exchanges_pasted_callback_and_saves_credentials","first-body-line",4,4);
        (Max_line_width,"line:338","chars",94,7);
        (Wide_lines,">100","count",0,82);
        (Span_chars,"assert_no_browser_exchanges_pasted_callback_and_saves_credentials","chars",3273,82) ];

    (* cli/tests/plugin_cli.rs *)
    hl "cli/tests/plugin_cli.rs" "marketplace_list_row" 38 false
      [ (Fn_indent,"marketplace_list_row","spaces",0,0);
        (Closing_indent,"marketplace_list_row","}",0,44);
        (Body_step,"marketplace_list_row","first-body-line",4,4);
        (Max_line_width,"line:38","chars",72,1);
        (Wide_lines,">100","count",0,7);
        (Span_chars,"marketplace_list_row","chars",194,7) ];

    (* cli/tests/plugin_cli.rs *)
    hl "cli/tests/plugin_cli.rs" "codex_command" 46 false
      [ (Fn_indent,"codex_command","spaces",0,0);
        (Closing_indent,"codex_command","}",0,51);
        (Body_step,"codex_command","first-body-line",4,4);
        (Max_line_width,"line:47","chars",87,2);
        (Wide_lines,">100","count",0,6);
        (Span_chars,"codex_command","chars",237,6) ];

    (* cli/tests/plugin_cli.rs *)
    hl "cli/tests/plugin_cli.rs" "codex_command_in" 53 false
      [ (Fn_indent,"codex_command_in","spaces",0,0);
        (Closing_indent,"codex_command_in","}",0,57);
        (Body_step,"codex_command_in","first-body-line",4,4);
        (Max_line_width,"line:53","chars",91,1);
        (Wide_lines,">100","count",0,5);
        (Span_chars,"codex_command_in","chars",181,5) ];

    (* cli/tests/plugin_cli.rs *)
    hl "cli/tests/plugin_cli.rs" "configured_local_marketplace" 59 false
      [ (Fn_indent,"configured_local_marketplace","spaces",0,0);
        (Closing_indent,"configured_local_marketplace","}",0,66);
        (Body_step,"configured_local_marketplace","first-body-line",4,4);
        (Max_line_width,"line:59","chars",78,1);
        (Wide_lines,">100","count",0,8);
        (Span_chars,"configured_local_marketplace","chars",206,8) ];

    (* cli/tests/plugin_cli.rs *)
    hl "cli/tests/plugin_cli.rs" "write_plugins_enabled_config" 68 false
      [ (Fn_indent,"write_plugins_enabled_config","spaces",0,0);
        (Closing_indent,"write_plugins_enabled_config","}",0,76);
        (Body_step,"write_plugins_enabled_config","first-body-line",4,4);
        (Max_line_width,"line:68","chars",66,1);
        (Wide_lines,">100","count",0,9);
        (Span_chars,"write_plugins_enabled_config","chars",183,9) ];

    (* cli/tests/plugin_cli.rs *)
    hl "cli/tests/plugin_cli.rs" "write_marketplace_source_with_manifest" 78 false
      [ (Fn_indent,"write_marketplace_source_with_manifest","spaces",0,0);
        (Closing_indent,"write_marketplace_source_with_manifest","}",0,97);
        (Body_step,"write_marketplace_source_with_manifest","first-body-line",4,4);
        (Max_line_width,"line:78","chars",100,1);
        (Wide_lines,">100","count",0,20);
        (Span_chars,"write_marketplace_source_with_manifest","chars",674,20) ];

    (* cli/tests/plugin_cli.rs *)
    hl "cli/tests/plugin_cli.rs" "write_marketplace_source" 99 false
      [ (Fn_indent,"write_marketplace_source","spaces",0,0);
        (Closing_indent,"write_marketplace_source","}",0,115);
        (Body_step,"write_marketplace_source","first-body-line",4,4);
        (Max_line_width,"line:99","chars",58,1);
        (Wide_lines,">100","count",0,17);
        (Span_chars,"write_marketplace_source","chars",290,17) ];

    (* cli/tests/plugin_cli.rs *)
    hl "cli/tests/plugin_cli.rs" "write_marketplace_source_with_explicit_empty_products" 117 false
      [ (Fn_indent,"write_marketplace_source_with_explicit_empty_products","spaces",0,0);
        (Closing_indent,"write_marketplace_source_with_explicit_empty_products","}",0,136);
        (Body_step,"write_marketplace_source_with_explicit_empty_products","first-body-line",4,4);
        (Max_line_width,"line:117","chars",87,1);
        (Wide_lines,">100","count",0,20);
        (Span_chars,"write_marketplace_source_with_explicit_empty_products","chars",366,20) ];

    (* cli/tests/plugin_cli.rs *)
    hl "cli/tests/plugin_cli.rs" "setup_local_marketplace" 138 false
      [ (Fn_indent,"setup_local_marketplace","spaces",0,0);
        (Closing_indent,"setup_local_marketplace","}",0,150);
        (Body_step,"setup_local_marketplace","first-body-line",4,4);
        (Max_line_width,"line:143","chars",67,6);
        (Wide_lines,">100","count",0,13);
        (Span_chars,"setup_local_marketplace","chars",453,13) ];

    (* cli/tests/plugin_cli.rs *)
    hl "cli/tests/plugin_cli.rs" "setup_unconfigured_local_marketplace" 152 false
      [ (Fn_indent,"setup_unconfigured_local_marketplace","spaces",0,0);
        (Closing_indent,"setup_unconfigured_local_marketplace","}",0,158);
        (Body_step,"setup_unconfigured_local_marketplace","first-body-line",4,4);
        (Max_line_width,"line:152","chars",73,1);
        (Wide_lines,">100","count",0,7);
        (Span_chars,"setup_unconfigured_local_marketplace","chars",270,7) ];

    (* cli/tests/plugin_cli.rs *)
    hl "cli/tests/plugin_cli.rs" "setup_local_marketplace_with_explicit_empty_products" 160 false
      [ (Fn_indent,"setup_local_marketplace_with_explicit_empty_products","spaces",0,0);
        (Closing_indent,"setup_local_marketplace_with_explicit_empty_products","}",0,172);
        (Body_step,"setup_local_marketplace_with_explicit_empty_products","first-body-line",4,4);
        (Max_line_width,"line:160","chars",89,1);
        (Wide_lines,">100","count",0,13);
        (Span_chars,"setup_local_marketplace_with_explicit_empty_products","chars",511,13) ];

    (* cli/tests/plugin_cli.rs *)
    hl "cli/tests/plugin_cli.rs" "setup_configured_marketplace_without_manifest" 174 false
      [ (Fn_indent,"setup_configured_marketplace_without_manifest","spaces",0,0);
        (Closing_indent,"setup_configured_marketplace_without_manifest","}",0,185);
        (Body_step,"setup_configured_marketplace_without_manifest","first-body-line",4,4);
        (Max_line_width,"line:174","chars",82,1);
        (Wide_lines,">100","count",0,12);
        (Span_chars,"setup_configured_marketplace_without_manifest","chars",430,12) ];

    (* cli/tests/plugin_cli.rs *)
    hl "cli/tests/plugin_cli.rs" "setup_configured_marketplace_with_malformed_manifest" 187 false
      [ (Fn_indent,"setup_configured_marketplace_with_malformed_manifest","spaces",0,0);
        (Closing_indent,"setup_configured_marketplace_with_malformed_manifest","}",0,207);
        (Body_step,"setup_configured_marketplace_with_malformed_manifest","first-body-line",4,4);
        (Max_line_width,"line:187","chars",89,1);
        (Wide_lines,">100","count",0,21);
        (Span_chars,"setup_configured_marketplace_with_malformed_manifest","chars",692,21) ];

    (* cli/tests/plugin_cli.rs *)
    hl "cli/tests/plugin_cli.rs" "setup_local_marketplace_with_implicit_system_roots" 209 false
      [ (Fn_indent,"setup_local_marketplace_with_implicit_system_roots","spaces",0,0);
        (Closing_indent,"setup_local_marketplace_with_implicit_system_roots","}",0,242);
        (Body_step,"setup_local_marketplace_with_implicit_system_roots","first-body-line",4,4);
        (Max_line_width,"line:209","chars",96,1);
        (Wide_lines,">100","count",0,34);
        (Span_chars,"setup_local_marketplace_with_implicit_system_roots","chars",1072,34) ];

    (* cli/tests/plugin_cli.rs *)
    hl "cli/tests/plugin_cli.rs" "setup_custom_marketplace_under_implicit_system_root" 244 false
      [ (Fn_indent,"setup_custom_marketplace_under_implicit_system_root","spaces",0,0);
        (Closing_indent,"setup_custom_marketplace_under_implicit_system_root","}",0,262);
        (Body_step,"setup_custom_marketplace_under_implicit_system_root","first-body-line",4,4);
        (Max_line_width,"line:244","chars",99,1);
        (Wide_lines,">100","count",0,19);
        (Span_chars,"setup_custom_marketplace_under_implicit_system_root","chars",609,19) ];

    (* cli/tests/plugin_cli.rs *)
    hl "cli/tests/plugin_cli.rs" "remove_installed_plugin_config" 264 false
      [ (Fn_indent,"remove_installed_plugin_config","spaces",0,0);
        (Closing_indent,"remove_installed_plugin_config","}",0,286);
        (Body_step,"remove_installed_plugin_config","first-body-line",4,4);
        (Max_line_width,"line:264","chars",86,1);
        (Wide_lines,">100","count",0,23);
        (Span_chars,"remove_installed_plugin_config","chars",684,23) ];

    (* cli/tests/plugin_cli.rs *)
    hl "cli/tests/plugin_cli.rs" "setup_configured_local_marketplace_with_missing_source" 288 false
      [ (Fn_indent,"setup_configured_local_marketplace_with_missing_source","spaces",0,0);
        (Closing_indent,"setup_configured_local_marketplace_with_missing_source","}",0,300);
        (Body_step,"setup_configured_local_marketplace_with_missing_source","first-body-line",4,4);
        (Max_line_width,"line:288","chars",80,1);
        (Wide_lines,">100","count",0,13);
        (Span_chars,"setup_configured_local_marketplace_with_missing_source","chars",290,13) ];

    (* cli/tests/plugin_cli.rs *)
    hl "cli/tests/plugin_cli.rs" "setup_configured_local_marketplace_with_invalid_name" 302 false
      [ (Fn_indent,"setup_configured_local_marketplace_with_invalid_name","spaces",0,0);
        (Closing_indent,"setup_configured_local_marketplace_with_invalid_name","}",0,315);
        (Body_step,"setup_configured_local_marketplace_with_invalid_name","first-body-line",4,4);
        (Max_line_width,"line:302","chars",78,1);
        (Wide_lines,">100","count",0,14);
        (Span_chars,"setup_configured_local_marketplace_with_invalid_name","chars",314,14) ];

    (* cli/tests/plugin_cli.rs *)
    hl "cli/tests/plugin_cli.rs" "assert_configured_marketplace_snapshot_failure" 317 false
      [ (Fn_indent,"assert_configured_marketplace_snapshot_failure","spaces",0,0);
        (Closing_indent,"assert_configured_marketplace_snapshot_failure","}",0,330);
        (Body_step,"assert_configured_marketplace_snapshot_failure","first-body-line",4,4);
        (Max_line_width,"line:325","chars",65,9);
        (Wide_lines,">100","count",0,14);
        (Span_chars,"assert_configured_marketplace_snapshot_failure","chars",381,14) ];

    (* cli/tests/plugin_cli.rs *)
    hl "cli/tests/plugin_cli.rs" "assert_marketplace_failure" 332 false
      [ (Fn_indent,"assert_marketplace_failure","spaces",0,0);
        (Closing_indent,"assert_marketplace_failure","}",0,344);
        (Body_step,"assert_marketplace_failure","first-body-line",4,4);
        (Max_line_width,"line:340","chars",59,9);
        (Wide_lines,">100","count",0,13);
        (Span_chars,"assert_marketplace_failure","chars",369,13) ];

    (* cli/tests/plugin_cli.rs *)
    hl "cli/tests/plugin_cli.rs" "assert_plugin_list_succeeds_when_stdout_closes_early" 654 true
      [ (Fn_indent,"assert_plugin_list_succeeds_when_stdout_closes_early","spaces",0,6);
        (Closing_indent,"assert_plugin_list_succeeds_when_stdout_closes_early","}",0,700);
        (Body_step,"assert_plugin_list_succeeds_when_stdout_closes_early","first-body-line",4,4);
        (Max_line_width,"line:654","chars",92,1);
        (Wide_lines,">100","count",0,47);
        (Span_chars,"assert_plugin_list_succeeds_when_stdout_closes_early","chars",1648,47) ];

    (* cli/tests/plugin_cli.rs *)
    hl "cli/tests/plugin_cli.rs" "sample_remote_plugin_bundle" 1194 false
      [ (Fn_indent,"sample_remote_plugin_bundle","spaces",0,0);
        (Closing_indent,"sample_remote_plugin_bundle","}",0,1213);
        (Body_step,"sample_remote_plugin_bundle","first-body-line",4,4);
        (Max_line_width,"line:1203","chars",95,10);
        (Wide_lines,">100","count",0,20);
        (Span_chars,"sample_remote_plugin_bundle","chars",720,20) ];

    (* cli/tests/plugin_cli.rs *)
    hl "cli/tests/plugin_cli.rs" "new" 1222 true
      [ (Fn_indent,"new","spaces",4,10); (Closing_indent,"new","}",4,1260);
        (Body_step,"new","first-body-line",4,8);
        (Max_line_width,"line:1228","chars",143,7);
        (Wide_lines,">100","count",2,39);
        (Span_chars,"new","chars",1606,39) ];

    (* cli/tests/plugin_cli.rs *)
    hl "cli/tests/plugin_cli.rs" "write_local_curated_marketplace" 1262 false
      [ (Fn_indent,"write_local_curated_marketplace","spaces",4,4);
        (Closing_indent,"write_local_curated_marketplace","}",4,1293);
        (Body_step,"write_local_curated_marketplace","first-body-line",4,8);
        (Max_line_width,"line:1290","chars",89,29);
        (Wide_lines,">100","count",0,32);
        (Span_chars,"write_local_curated_marketplace","chars",1254,32) ];

    (* cli/tests/plugin_cli.rs *)
    hl "cli/tests/plugin_cli.rs" "run" 1295 true
      [ (Fn_indent,"run","spaces",4,10); (Closing_indent,"run","}",4,1307);
        (Body_step,"run","first-body-line",4,8);
        (Max_line_width,"line:1303","chars",77,9);
        (Wide_lines,">100","count",0,13);
        (Span_chars,"run","chars",529,13) ];

    (* cli/tests/plugin_cli.rs *)
    hl "cli/tests/plugin_cli.rs" "success" 1309 true
      [ (Fn_indent,"success","spaces",4,10);
        (Closing_indent,"success","}",4,1317);
        (Body_step,"success","first-body-line",4,8);
        (Max_line_width,"line:1309","chars",62,1);
        (Wide_lines,">100","count",0,9);
        (Span_chars,"success","chars",285,9) ];

    (* cli/tests/plugin_cli.rs *)
    hl "cli/tests/plugin_cli.rs" "expected_remote_installation" 1320 false
      [ (Fn_indent,"expected_remote_installation","spaces",0,0);
        (Closing_indent,"expected_remote_installation","}",0,1327);
        (Body_step,"expected_remote_installation","first-body-line",4,4);
        (Max_line_width,"line:1322","chars",81,3);
        (Wide_lines,">100","count",0,8);
        (Span_chars,"expected_remote_installation","chars",372,8) ];

    (* cli/tests/queue.rs *)
    hl "cli/tests/queue.rs" "socket_test_home" 31 false
      [ (Fn_indent,"socket_test_home","spaces",0,0);
        (Closing_indent,"socket_test_home","}",0,38);
        (Body_step,"socket_test_home","first-body-line",4,4);
        (Max_line_width,"line:32","chars",67,2);
        (Wide_lines,">100","count",0,8);
        (Span_chars,"socket_test_home","chars",265,8) ];

    (* cli/tests/queue.rs *)
    hl "cli/tests/queue.rs" "respond_to_queue_request" 40 true
      [ (Fn_indent,"respond_to_queue_request","spaces",0,6);
        (Closing_indent,"respond_to_queue_request","}",0,131);
        (Body_step,"respond_to_queue_request","first-body-line",4,4);
        (Max_line_width,"line:102","chars",105,63);
        (Wide_lines,">100","count",3,92);
        (Span_chars,"respond_to_queue_request","chars",3187,92) ];

    (* cli/tests/queue.rs *)
    hl "cli/tests/queue.rs" "run_remote_queue_command" 225 true
      [ (Fn_indent,"run_remote_queue_command","spaces",0,6);
        (Closing_indent,"run_remote_queue_command","}",0,270);
        (Body_step,"run_remote_queue_command","first-body-line",4,4);
        (Max_line_width,"line:258","chars",89,34);
        (Wide_lines,">100","count",0,46);
        (Span_chars,"run_remote_queue_command","chars",1670,46) ];

    (* cli/tests/queue.rs *)
    hl "cli/tests/queue.rs" "wait_for_socket" 273 true
      [ (Fn_indent,"wait_for_socket","spaces",0,6);
        (Closing_indent,"wait_for_socket","}",0,284);
        (Body_step,"wait_for_socket","first-body-line",4,4);
        (Max_line_width,"line:279","chars",64,7);
        (Wide_lines,">100","count",0,12);
        (Span_chars,"wait_for_socket","chars",328,12) ];

    (* cli/tests/queue.rs *)
    hl "cli/tests/queue.rs" "assert_queue_rejects_daemon_bypass" 991 true
      [ (Fn_indent,"assert_queue_rejects_daemon_bypass","spaces",0,6);
        (Closing_indent,"assert_queue_rejects_daemon_bypass","}",0,1031);
        (Body_step,"assert_queue_rejects_daemon_bypass","first-body-line",4,4);
        (Max_line_width,"line:1010","chars",95,20);
        (Wide_lines,">100","count",0,41);
        (Span_chars,"assert_queue_rejects_daemon_bypass","chars",1619,41) ];

    (* cli/tests/rollout_trace.rs *)
    hl "cli/tests/rollout_trace.rs" "reduce_with_recording_binary" 333 true
      [ (Fn_indent,"reduce_with_recording_binary","spaces",0,6);
        (Closing_indent,"reduce_with_recording_binary","}",0,352);
        (Body_step,"reduce_with_recording_binary","first-body-line",4,4);
        (Max_line_width,"line:338","chars",53,6);
        (Wide_lines,">100","count",0,20);
        (Span_chars,"reduce_with_recording_binary","chars",501,20) ];

    (* cli/tests/sandbox_cloud_config.rs *)
    hl "cli/tests/sandbox_cloud_config.rs" "run_cloud_sandbox" 253 true
      [ (Fn_indent,"run_cloud_sandbox","spaces",0,6);
        (Closing_indent,"run_cloud_sandbox","}",0,269);
        (Body_step,"run_cloud_sandbox","first-body-line",4,4);
        (Max_line_width,"line:255","chars",86,3);
        (Wide_lines,">100","count",0,17);
        (Span_chars,"run_cloud_sandbox","chars",520,17) ];

    (* cli/tests/sandbox_cloud_config.rs *)
    hl "cli/tests/sandbox_cloud_config.rs" "run_cloud_sandbox_command" 271 true
      [ (Fn_indent,"run_cloud_sandbox_command","spaces",0,6);
        (Closing_indent,"run_cloud_sandbox_command","}",0,372);
        (Body_step,"run_cloud_sandbox_command","first-body-line",4,4);
        (Max_line_width,"line:365","chars",146,95);
        (Wide_lines,">100","count",2,102);
        (Span_chars,"run_cloud_sandbox_command","chars",3840,102) ];

    (* cli/tests/sandbox_network_proxy.rs *)
    hl "cli/tests/sandbox_network_proxy.rs" "sandbox_unavailable" 18 false
      [ (Fn_indent,"sandbox_unavailable","spaces",0,0);
        (Closing_indent,"sandbox_unavailable","}",0,39);
        (Body_step,"sandbox_unavailable","first-body-line",4,4);
        (Max_line_width,"line:34","chars",93,17);
        (Wide_lines,">100","count",0,22);
        (Span_chars,"sandbox_unavailable","chars",866,22) ];

    (* cli/tests/sandbox_tty.rs *)
    hl "cli/tests/sandbox_tty.rs" "run_probe" 93 true
      [ (Fn_indent,"run_probe","spaces",0,6);
        (Closing_indent,"run_probe","}",0,132);
        (Body_step,"run_probe","first-body-line",4,4);
        (Max_line_width,"line:119","chars",86,27);
        (Wide_lines,">100","count",0,40);
        (Span_chars,"run_probe","chars",1144,40) ];

    (* cli/tests/shared_sandbox_launcher.rs *)
    hl "cli/tests/shared_sandbox_launcher.rs" "sandbox_available" 29 false
      [ (Fn_indent,"sandbox_available","spaces",0,0);
        (Closing_indent,"sandbox_available","}",0,42);
        (Body_step,"sandbox_available","first-body-line",4,4);
        (Max_line_width,"line:40","chars",80,12);
        (Wide_lines,">100","count",0,14);
        (Span_chars,"sandbox_available","chars",552,14) ];

    (* cli/tests/shared_sandbox_launcher.rs *)
    hl "cli/tests/shared_sandbox_launcher.rs" "sandbox_available" 46 false
      [ (Fn_indent,"sandbox_available","spaces",0,0);
        (Closing_indent,"sandbox_available","}",0,69);
        (Body_step,"sandbox_available","first-body-line",4,4);
        (Max_line_width,"line:50","chars",128,5);
        (Wide_lines,">100","count",1,24);
        (Span_chars,"sandbox_available","chars",915,24) ];

    (* cli/tests/shared_sandbox_launcher.rs *)
    hl "cli/tests/shared_sandbox_launcher.rs" "spawn_launcher" 95 false
      [ (Fn_indent,"spawn_launcher","spaces",0,0);
        (Closing_indent,"spawn_launcher","}",0,108);
        (Body_step,"spawn_launcher","first-body-line",4,4);
        (Max_line_width,"line:98","chars",128,4);
        (Wide_lines,">100","count",1,14);
        (Span_chars,"spawn_launcher","chars",547,14) ];

    (* cli/tests/shared_sandbox_launcher.rs *)
    hl "cli/tests/shared_sandbox_launcher.rs" "start_launcher" 111 true
      [ (Fn_indent,"start_launcher","spaces",0,6);
        (Closing_indent,"start_launcher","}",0,117);
        (Body_step,"start_launcher","first-body-line",4,4);
        (Max_line_width,"line:114","chars",93,4);
        (Wide_lines,">100","count",0,7);
        (Span_chars,"start_launcher","chars",406,7) ];

    (* cli/tests/shared_sandbox_launcher.rs *)
    hl "cli/tests/shared_sandbox_launcher.rs" "next_event" 120 true
      [ (Fn_indent,"next_event","spaces",0,6);
        (Closing_indent,"next_event","}",0,127);
        (Body_step,"next_event","first-body-line",4,4);
        (Max_line_width,"line:120","chars",94,1);
        (Wide_lines,">100","count",0,8);
        (Span_chars,"next_event","chars",338,8) ];

    (* cli/tests/shared_sandbox_launcher.rs *)
    hl "cli/tests/shared_sandbox_launcher.rs" "stop_launcher" 160 true
      [ (Fn_indent,"stop_launcher","spaces",0,6);
        (Closing_indent,"stop_launcher","}",0,168);
        (Body_step,"stop_launcher","first-body-line",4,4);
        (Max_line_width,"line:160","chars",70,1);
        (Wide_lines,">100","count",0,9);
        (Span_chars,"stop_launcher","chars",211,9) ];

    (* cli/tests/update.rs *)
    hl "cli/tests/update.rs" "codex_command" 6 false
      [ (Fn_indent,"codex_command","spaces",0,0);
        (Closing_indent,"codex_command","}",0,10);
        (Body_step,"codex_command","first-body-line",4,4);
        (Max_line_width,"line:7","chars",87,2);
        (Wide_lines,">100","count",0,5);
        (Span_chars,"codex_command","chars",205,5) ];

    (* cli/tests/worktree.rs *)
    hl "cli/tests/worktree.rs" "git" 20 false
      [ (Fn_indent,"git","spaces",0,0); (Closing_indent,"git","}",0,37);
        (Body_step,"git","first-body-line",4,4);
        (Max_line_width,"line:20","chars",61,1);
        (Wide_lines,">100","count",0,18);
        (Span_chars,"git","chars",481,18) ];

    (* cli/tests/worktree.rs *)
    hl "cli/tests/worktree.rs" "feed" 44 false
      [ (Fn_indent,"feed","spaces",4,4); (Closing_indent,"feed","}",4,61);
        (Body_step,"feed","first-body-line",4,8);
        (Max_line_width,"line:55","chars",91,12);
        (Wide_lines,">100","count",0,18);
        (Span_chars,"feed","chars",606,18) ];

    (* cli/tests/worktree.rs *)
    hl "cli/tests/worktree.rs" "rejected_start" 77 true
      [ (Fn_indent,"rejected_start","spaces",0,6);
        (Closing_indent,"rejected_start","}",0,135);
        (Body_step,"rejected_start","first-body-line",4,4);
        (Max_line_width,"line:107","chars",108,31);
        (Wide_lines,">100","count",2,59);
        (Span_chars,"rejected_start","chars",1966,59) ];

    (* cli/tests/worktree.rs *)
    hl "cli/tests/worktree.rs" "worktree_start_and_fork" 151 true
      [ (Fn_indent,"worktree_start_and_fork","spaces",0,6);
        (Closing_indent,"worktree_start_and_fork","}",0,1068);
        (Body_step,"worktree_start_and_fork","first-body-line",4,4);
        (Max_line_width,"line:965","chars",184,815);
        (Wide_lines,">100","count",16,918);
        (Span_chars,"worktree_start_and_fork","chars",38386,918) ];

    (* cli/tests/worktree.rs *)
    hl "cli/tests/worktree.rs" "drop" 279 false
      [ (Fn_indent,"drop","spaces",8,8); (Closing_indent,"drop","}",8,281);
        (Body_step,"drop","first-body-line",4,12);
        (Max_line_width,"line:280","chars",36,2);
        (Wide_lines,">100","count",0,3); (Span_chars,"drop","chars",73,3) ];

    (* exec/tests/event_processor_with_json_output.rs *)
    hl "exec/tests/event_processor_with_json_output.rs" "final_answer_events" 1596 false
      [ (Fn_indent,"final_answer_events","spaces",0,0);
        (Closing_indent,"final_answer_events","}",0,1611);
        (Body_step,"final_answer_events","first-body-line",4,4);
        (Max_line_width,"line:1601","chars",75,6);
        (Wide_lines,">100","count",0,16);
        (Span_chars,"final_answer_events","chars",499,16) ];

    (* exec/tests/event_processor_with_json_output.rs *)
    hl "exec/tests/event_processor_with_json_output.rs" "check_streamed_final_message" 1831 false
      [ (Fn_indent,"check_streamed_final_message","spaces",0,0);
        (Closing_indent,"check_streamed_final_message","}",0,1881);
        (Body_step,"check_streamed_final_message","first-body-line",4,4);
        (Max_line_width,"line:1832","chars",86,2);
        (Wide_lines,">100","count",0,51);
        (Span_chars,"check_streamed_final_message","chars",1743,51) ];

    (* exec/tests/suite/approval_policy.rs *)
    hl "exec/tests/suite/approval_policy.rs" "run_exec_with_config" 7 true
      [ (Fn_indent,"run_exec_with_config","spaces",0,6);
        (Closing_indent,"run_exec_with_config","}",0,32);
        (Body_step,"run_exec_with_config","first-body-line",4,4);
        (Max_line_width,"line:12","chars",71,6);
        (Wide_lines,">100","count",0,26);
        (Span_chars,"run_exec_with_config","chars",857,26) ];

    (* exec/tests/suite/approval_policy.rs *)
    hl "exec/tests/suite/approval_policy.rs" "run_exec_with_auto_review_config" 34 true
      [ (Fn_indent,"run_exec_with_auto_review_config","spaces",0,6);
        (Closing_indent,"run_exec_with_auto_review_config","}",0,44);
        (Body_step,"run_exec_with_auto_review_config","first-body-line",4,4);
        (Max_line_width,"line:34","chars",90,1);
        (Wide_lines,">100","count",0,11);
        (Span_chars,"run_exec_with_auto_review_config","chars",262,11) ];

    (* exec/tests/suite/completion_backfill_tests.rs *)
    hl "exec/tests/suite/completion_backfill_tests.rs" "body_contains" 17 false
      [ (Fn_indent,"body_contains","spaces",0,0);
        (Closing_indent,"body_contains","}",0,19);
        (Body_step,"body_contains","first-body-line",4,4);
        (Max_line_width,"line:18","chars",76,2);
        (Wide_lines,">100","count",0,3);
        (Span_chars,"body_contains","chars",144,3) ];

    (* exec/tests/suite/daybreak.rs *)
    hl "exec/tests/suite/daybreak.rs" "started_thread" 9 false
      [ (Fn_indent,"started_thread","spaces",0,0);
        (Closing_indent,"started_thread","}",0,21);
        (Body_step,"started_thread","first-body-line",4,4);
        (Max_line_width,"line:17","chars",80,9);
        (Wide_lines,">100","count",0,13);
        (Span_chars,"started_thread","chars",500,13) ];

    (* exec/tests/suite/daybreak.rs *)
    hl "exec/tests/suite/daybreak.rs" "configured_daybreak_exec" 225 true
      [ (Fn_indent,"configured_daybreak_exec","spaces",0,6);
        (Closing_indent,"configured_daybreak_exec","}",0,279);
        (Body_step,"configured_daybreak_exec","first-body-line",4,4);
        (Max_line_width,"line:258","chars",183,34);
        (Wide_lines,">100","count",3,55);
        (Span_chars,"configured_daybreak_exec","chars",2524,55) ];

    (* exec/tests/suite/ephemeral.rs *)
    hl "exec/tests/suite/ephemeral.rs" "exec_sse_response" 10 false
      [ (Fn_indent,"exec_sse_response","spaces",0,0);
        (Closing_indent,"exec_sse_response","}",0,16);
        (Body_step,"exec_sse_response","first-body-line",4,4);
        (Max_line_width,"line:13","chars",79,4);
        (Wide_lines,">100","count",0,7);
        (Span_chars,"exec_sse_response","chars",251,7) ];

    (* exec/tests/suite/ephemeral.rs *)
    hl "exec/tests/suite/ephemeral.rs" "session_rollout_count" 18 false
      [ (Fn_indent,"session_rollout_count","spaces",0,0);
        (Closing_indent,"session_rollout_count","}",0,30);
        (Body_step,"session_rollout_count","first-body-line",4,4);
        (Max_line_width,"line:28","chars",80,11);
        (Wide_lines,">100","count",0,13);
        (Span_chars,"session_rollout_count","chars",397,13) ];

    (* exec/tests/suite/resume.rs *)
    hl "exec/tests/suite/resume.rs" "find_session_file_containing_marker" 20 false
      [ (Fn_indent,"find_session_file_containing_marker","spaces",0,0);
        (Closing_indent,"find_session_file_containing_marker","}",0,65);
        (Body_step,"find_session_file_containing_marker","first-body-line",4,4);
        (Max_line_width,"line:53","chars",82,34);
        (Wide_lines,">100","count",0,46);
        (Span_chars,"find_session_file_containing_marker","chars",1457,46) ];

    (* exec/tests/suite/resume.rs *)
    hl "exec/tests/suite/resume.rs" "extract_conversation_id" 68 false
      [ (Fn_indent,"extract_conversation_id","spaces",0,0);
        (Closing_indent,"extract_conversation_id","}",0,78);
        (Body_step,"extract_conversation_id","first-body-line",4,4);
        (Max_line_width,"line:72","chars",82,5);
        (Wide_lines,">100","count",0,11);
        (Span_chars,"extract_conversation_id","chars",437,11) ];

    (* exec/tests/suite/resume.rs *)
    hl "exec/tests/suite/resume.rs" "last_user_image_count" 80 false
      [ (Fn_indent,"last_user_image_count","spaces",0,0);
        (Closing_indent,"last_user_image_count","}",0,111);
        (Body_step,"last_user_image_count","first-body-line",4,4);
        (Max_line_width,"line:107","chars",94,28);
        (Wide_lines,">100","count",0,32);
        (Span_chars,"last_user_image_count","chars",1069,32) ];

    (* exec/tests/suite/resume.rs *)
    hl "exec/tests/suite/resume.rs" "exec_sse_response" 113 false
      [ (Fn_indent,"exec_sse_response","spaces",0,0);
        (Closing_indent,"exec_sse_response","}",0,121);
        (Body_step,"exec_sse_response","first-body-line",4,4);
        (Max_line_width,"line:118","chars",70,6);
        (Wide_lines,">100","count",0,9);
        (Span_chars,"exec_sse_response","chars",346,9) ];

    (* exec/tests/suite/resume.rs *)
    hl "exec/tests/suite/resume.rs" "mount_exec_responses" 123 true
      [ (Fn_indent,"mount_exec_responses","spaces",0,6);
        (Closing_indent,"mount_exec_responses","}",0,128);
        (Body_step,"mount_exec_responses","first-body-line",4,4);
        (Max_line_width,"line:127","chars",92,5);
        (Wide_lines,">100","count",0,6);
        (Span_chars,"mount_exec_responses","chars",213,6) ];

    (* exec/tests/suite/sandbox.rs *)
    hl "exec/tests/suite/sandbox.rs" "spawn_command_under_sandbox" 15 true
      [ (Fn_indent,"spawn_command_under_sandbox","spaces",0,17);
        (Closing_indent,"spawn_command_under_sandbox","}",0,94);
        (Body_step,"spawn_command_under_sandbox","first-body-line",4,4);
        (Max_line_width,"line:64","chars",95,50);
        (Wide_lines,">100","count",0,80);
        (Span_chars,"spawn_command_under_sandbox","chars",2620,80) ];

    (* exec/tests/suite/sandbox.rs *)
    hl "exec/tests/suite/sandbox.rs" "linux_sandbox_test_env" 101 true
      [ (Fn_indent,"linux_sandbox_test_env","spaces",0,17);
        (Closing_indent,"linux_sandbox_test_env","}",0,119);
        (Body_step,"linux_sandbox_test_env","first-body-line",4,4);
        (Max_line_width,"line:117","chars",85,17);
        (Wide_lines,">100","count",0,19);
        (Span_chars,"linux_sandbox_test_env","chars",528,19) ];

    (* exec/tests/suite/sandbox.rs *)
    hl "exec/tests/suite/sandbox.rs" "can_apply_linux_sandbox_policy" 124 true
      [ (Fn_indent,"can_apply_linux_sandbox_policy","spaces",0,6);
        (Closing_indent,"can_apply_linux_sandbox_policy","}",0,147);
        (Body_step,"can_apply_linux_sandbox_policy","first-body-line",4,4);
        (Max_line_width,"line:130","chars",51,7);
        (Wide_lines,">100","count",0,24);
        (Span_chars,"can_apply_linux_sandbox_policy","chars",606,24) ];

    (* exec/tests/suite/sandbox.rs *)
    hl "exec/tests/suite/sandbox.rs" "unix_sock_body" 419 false
      [ (Fn_indent,"unix_sock_body","spaces",0,0);
        (Closing_indent,"unix_sock_body","}",0,490);
        (Body_step,"unix_sock_body","first-body-line",4,4);
        (Max_line_width,"line:461","chars",94,43);
        (Wide_lines,">100","count",0,72);
        (Span_chars,"unix_sock_body","chars",2286,72) ];

    (* exec/tests/suite/sandbox.rs *)
    hl "exec/tests/suite/sandbox.rs" "run_code_under_sandbox" 505 true
      [ (Fn_indent,"run_code_under_sandbox","spaces",0,10);
        (Closing_indent,"run_code_under_sandbox","}",0,546);
        (Body_step,"run_code_under_sandbox","first-body-line",4,4);
        (Max_line_width,"line:527","chars",87,23);
        (Wide_lines,">100","count",0,42);
        (Span_chars,"run_code_under_sandbox","chars",1403,42) ];

    (* exec/tests/suite/seatbelt.rs *)
    hl "exec/tests/suite/seatbelt.rs" "workspace_fixture" 122 false
      [ (Fn_indent,"workspace_fixture","spaces",0,0);
        (Closing_indent,"workspace_fixture","}",0,131);
        (Body_step,"workspace_fixture","first-body-line",4,4);
        (Max_line_width,"line:123","chars",71,2);
        (Wide_lines,">100","count",0,10);
        (Span_chars,"workspace_fixture","chars",427,10) ];

    (* exec/tests/suite/seatbelt.rs *)
    hl "exec/tests/suite/seatbelt.rs" "permission_profile" 133 false
      [ (Fn_indent,"permission_profile","spaces",0,0);
        (Closing_indent,"permission_profile","}",0,152);
        (Body_step,"permission_profile","first-body-line",4,4);
        (Max_line_width,"line:145","chars",77,13);
        (Wide_lines,">100","count",0,20);
        (Span_chars,"permission_profile","chars",646,20) ];

    (* exec/tests/suite/seatbelt.rs *)
    hl "exec/tests/suite/seatbelt.rs" "denied_glob_profile" 154 false
      [ (Fn_indent,"denied_glob_profile","spaces",0,0);
        (Closing_indent,"denied_glob_profile","}",0,162);
        (Body_step,"denied_glob_profile","first-body-line",4,4);
        (Max_line_width,"line:154","chars",91,1);
        (Wide_lines,">100","count",0,9);
        (Span_chars,"denied_glob_profile","chars",254,9) ];

    (* exec/tests/suite/seatbelt.rs *)
    hl "exec/tests/suite/seatbelt.rs" "run_sandboxed_command" 164 true
      [ (Fn_indent,"run_sandboxed_command","spaces",0,6);
        (Closing_indent,"run_sandboxed_command","}",0,182);
        (Body_step,"run_sandboxed_command","first-body-line",4,4);
        (Max_line_width,"line:178","chars",61,15);
        (Wide_lines,">100","count",0,19);
        (Span_chars,"run_sandboxed_command","chars",479,19) ];

    (* exec/tests/suite/seatbelt.rs *)
    hl "exec/tests/suite/seatbelt.rs" "run_path_command" 184 true
      [ (Fn_indent,"run_path_command","spaces",0,6);
        (Closing_indent,"run_path_command","}",0,196);
        (Body_step,"run_path_command","first-body-line",4,4);
        (Max_line_width,"line:191","chars",65,8);
        (Wide_lines,">100","count",0,13);
        (Span_chars,"run_path_command","chars",292,13) ];

    (* exec/tests/suite/seatbelt.rs *)
    hl "exec/tests/suite/seatbelt.rs" "assert_denied_read" 198 true
      [ (Fn_indent,"assert_denied_read","spaces",0,6);
        (Closing_indent,"assert_denied_read","}",0,210);
        (Body_step,"assert_denied_read","first-body-line",4,4);
        (Max_line_width,"line:203","chars",78,6);
        (Wide_lines,">100","count",0,13);
        (Span_chars,"assert_denied_read","chars",391,13) ];

    (* exec/tests/suite/seatbelt.rs *)
    hl "exec/tests/suite/seatbelt.rs" "assert_file_contents" 212 false
      [ (Fn_indent,"assert_file_contents","spaces",0,0);
        (Closing_indent,"assert_file_contents","}",0,214);
        (Body_step,"assert_file_contents","first-body-line",4,4);
        (Max_line_width,"line:213","chars",74,2);
        (Wide_lines,">100","count",0,3);
        (Span_chars,"assert_file_contents","chars",140,3) ];

    (* exec/tests/suite/seatbelt.rs *)
    hl "exec/tests/suite/seatbelt.rs" "run_shell_command" 216 true
      [ (Fn_indent,"run_shell_command","spaces",0,6);
        (Closing_indent,"run_shell_command","}",0,234);
        (Body_step,"run_shell_command","first-body-line",4,4);
        (Max_line_width,"line:228","chars",39,13);
        (Wide_lines,">100","count",0,19);
        (Span_chars,"run_shell_command","chars",409,19) ];

    (* exec/tests/suite/seatbelt.rs *)
    hl "exec/tests/suite/seatbelt.rs" "run_after_policy_applied" 236 true
      [ (Fn_indent,"run_after_policy_applied","spaces",0,6);
        (Closing_indent,"run_after_policy_applied","}",0,288);
        (Body_step,"run_after_policy_applied","first-body-line",4,4);
        (Max_line_width,"line:252","chars",93,17);
        (Wide_lines,">100","count",0,53);
        (Span_chars,"run_after_policy_applied","chars",1542,53) ];

    (* exec/tests/suite/server_error_exit.rs *)
    hl "exec/tests/suite/server_error_exit.rs" "command" 33 false
      [ (Fn_indent,"command","spaces",4,4);
        (Closing_indent,"command","}",4,54);
        (Body_step,"command","first-body-line",4,8);
        (Max_line_width,"line:51","chars",74,19);
        (Wide_lines,">100","count",0,22);
        (Span_chars,"command","chars",844,22) ];

    (* exec/tests/suite/server_error_exit.rs *)
    hl "exec/tests/suite/server_error_exit.rs" "check_sigterm_cleanup" 102 true
      [ (Fn_indent,"check_sigterm_cleanup","spaces",0,6);
        (Closing_indent,"check_sigterm_cleanup","}",0,159);
        (Body_step,"check_sigterm_cleanup","first-body-line",4,4);
        (Max_line_width,"line:140","chars",99,39);
        (Wide_lines,">100","count",0,58);
        (Span_chars,"check_sigterm_cleanup","chars",2460,58) ];

    (* exec/tests/suite/worktree.rs *)
    hl "exec/tests/suite/worktree.rs" "git" 24 false
      [ (Fn_indent,"git","spaces",0,0); (Closing_indent,"git","}",0,41);
        (Body_step,"git","first-body-line",4,4);
        (Max_line_width,"line:24","chars",57,1);
        (Wide_lines,">100","count",0,18);
        (Span_chars,"git","chars",420,18) ];

    (* exec/tests/suite/worktree.rs *)
    hl "exec/tests/suite/worktree.rs" "started_thread" 43 false
      [ (Fn_indent,"started_thread","spaces",0,0);
        (Closing_indent,"started_thread","}",0,59);
        (Body_step,"started_thread","first-body-line",4,4);
        (Max_line_width,"line:43","chars",61,1);
        (Wide_lines,">100","count",0,17);
        (Span_chars,"started_thread","chars",536,17) ];

  ]

let all_entries =
  List.concat_map (fun c -> c.hl_entries)
    live_helper_layout_cases

let distinct xs =
  List.length (List.sort_uniq compare xs)

let kind_count kind =
  List.length
    (List.filter (fun (k, _, _, _, _) -> k = kind)
       all_entries)

let entries_of_async async_ =
  List.fold_left
    (fun acc c ->
      if c.hl_async = async_ then
        acc + List.length c.hl_entries
      else acc)
    0 live_helper_layout_cases

let domain_rows domain =
  List.length
    (List.filter
       (fun c -> domain_of_file c.hl_file = domain)
       live_helper_layout_cases)

let domain_entries domain =
  List.fold_left
    (fun acc c ->
      if domain_of_file c.hl_file = domain then
        acc + List.length c.hl_entries
      else acc)
    0 live_helper_layout_cases

let entries_of_kind kind =
  List.filter (fun (k, _, _, _, _) -> k = kind)
    all_entries

let first_count kind value =
  List.length
    (List.filter
       (fun (k, _, _, n, _) -> k = kind && n = value)
       all_entries)

let second_count kind value =
  List.length
    (List.filter
       (fun (k, _, _, _, n) -> k = kind && n = value)
       all_entries)

let live_helper_layout_goldens_check () =
  [
    ( "141 helper rows, 55 async, row set equals \
       round-83 name rows",
      List.length live_helper_layout_cases = 141
      && List.length
           (List.filter (fun c -> c.hl_async)
              live_helper_layout_cases)
         = 55
      && List.map
           (fun c ->
             (c.hl_file, c.hl_name, c.hl_line, c.hl_async))
           live_helper_layout_cases
         = List.map
             (fun c ->
               ( c.Codex_cli_live_test_helper_name_surface
                 .hn_file,
                 c.Codex_cli_live_test_helper_name_surface
                 .hn_name,
                 c.Codex_cli_live_test_helper_name_surface
                 .hn_line,
                 c.Codex_cli_live_test_helper_name_surface
                 .hn_async ))
             Codex_cli_live_test_helper_name_surface
             .live_helper_name_cases );
    ( "846 entries, six layout kinds at 141 each",
      List.length all_entries = 846
      && kind_count Fn_indent = 141
      && kind_count Closing_indent = 141
      && kind_count Body_step = 141
      && kind_count Max_line_width = 141
      && kind_count Wide_lines = 141
      && kind_count Span_chars = 141 );
    ( "async 330 entries, sync 516",
      entries_of_async true = 330
      && entries_of_async false = 516 );
    ( "domain entry and row splits",
      domain_entries Integration_helper = 570
      && domain_rows Integration_helper = 95
      && domain_entries Exec_helper = 192
      && domain_rows Exec_helper = 32
      && domain_entries Doctor_helper = 30
      && domain_rows Doctor_helper = 5
      && domain_entries Support_helper = 54
      && domain_rows Support_helper = 9 );
    ( "39 files, fn and closing indent 0/4/8 at \
       112/27/2",
      distinct
        (List.map (fun c -> c.hl_file)
           live_helper_layout_cases)
      = 39
      && first_count Fn_indent 0 = 112
      && first_count Fn_indent 4 = 27
      && first_count Fn_indent 8 = 2
      && first_count Closing_indent 0 = 112
      && first_count Closing_indent 4 = 27
      && first_count Closing_indent 8 = 2 );
    ( "body step always 4, fn column head 0 x68, \
       6 x39, 10 x13",
      first_count Body_step 4 = 141
      && second_count Fn_indent 0 = 68
      && second_count Fn_indent 6 = 39
      && second_count Fn_indent 10 = 13
      && second_count Fn_indent 4 = 9 );
    ( "width profile: widest 215, narrowest max 36, \
       12 helpers over 100",
      List.fold_left
        (fun acc (_, _, _, n, _) -> max acc n)
        0 (entries_of_kind Max_line_width)
      = 215
      && List.fold_left
           (fun acc (_, _, _, n, _) -> min acc n)
           max_int (entries_of_kind Max_line_width)
         = 36
      && List.length
           (List.filter
              (fun (_, _, _, n, _) -> n > 100)
              (entries_of_kind Max_line_width))
         = 12 );
    ( "64 wide lines, 192101 span chars over 4967 \
       span lines",
      List.fold_left
        (fun acc (_, _, _, n, _) -> acc + n)
        0 (entries_of_kind Wide_lines)
      = 64
      && List.fold_left
           (fun acc (_, _, _, n, _) -> acc + n)
           0 (entries_of_kind Span_chars)
         = 192101
      && List.fold_left
           (fun acc (_, _, _, _, n) -> acc + n)
           0 (entries_of_kind Span_chars)
         = 4967 );
  ]
