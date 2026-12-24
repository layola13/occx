(* Completeness census (user redirect 2026-12-24: completeness
   before correctness; no verdicts/fixes in this round).
   Semantic 1:1 registration of the upstream appserver-line
   surface not yet registered: every remaining upstream test
   (file + name + name-derived assertion class; no test code
   copied), every source file in the six line crates, and the
   non-test modules absent from codex_inventory.ml with their
   public-item surface.  Upstream baseline ~/workspace/codex
   (52baeae).  Regeneration: re-walk the six crates, diff
   (file,name) pairs against UNIT-TEST-SCAN.md. *)

module Types = Codex_appserver_upstream_census_types

let remaining_tests =
  Codex_appserver_upstream_census_app_server_suite_tests.entries
  @ Codex_appserver_upstream_census_app_server_src_tests.entries
  @ Codex_appserver_upstream_census_protocol_tests.entries
  @ Codex_appserver_upstream_census_mcp_tests.entries
  @ Codex_appserver_upstream_census_transport_tests.entries
  @ Codex_appserver_upstream_census_daemon_client_tests.entries

let files =
  Codex_appserver_upstream_census_files_app_server.entries
  @ Codex_appserver_upstream_census_files_rest.entries

let modules = Codex_appserver_upstream_census_modules_daemon_client.entries

let remaining_test_count = List.length remaining_tests
let file_count = List.length files
let module_count = List.length modules
