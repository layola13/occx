(* Cli completeness deepening round 80: live-test
   helper signature spine surface (2026-12-26;
   upstream 52baeae).

   Remaining untranscribed cli surface was 0; rounds
   20/22/24/26-79 transcribed the helper definitions,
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
   punctuation-vocabulary and usage/reachability
   surfaces, but the signature each helper itself
   spells was only ever an aggregate: round 20 kept
   a params:<n> count and a return-type string per
   helper, never the parameter names, their types in
   order, the receiver form, visibility, generics or
   where bounds as one spine.  This module transcribes
   that surface 1:1 per helper, in signature order,
   over all 67 live-test .rs files (string/comment/
   raw-string/char aware; the signature is read from
   the fn line through the body brace, attributes and
   bodies excluded; row set and order equal the
   round-79 usage rows exactly, file/name/line/async,
   141 helpers, 55 async).  Direct extraction gives
   382 entries: Param 199 in 105 helpers, Param_mut 2
   in 1 (the two WebSocketStream parameters of
   proxy_parent_lifetime_relay), Receiver_ref 16,
   Receiver_mut_ref 4, Receiver_mut_value 1 (finish),
   Return_value 128, Return_unit 13, Visibility_pub
   3, Visibility_pub_super 8, Generic_param 5 in 4
   helpers, Where_bound 3 in 2.  Async helpers carry
   185 entries, sync 197.  Domains integration 239
   entries in 95 helpers, exec 102/32, support 33/9,
   doctor 8/5.  Parameters: 201 named, 98 distinct
   names (codex_home 23, args 11, source and
   workspace 7), 62 distinct types (&Path 44, &str
   36, &[&str] and &AbsolutePathBuf 15,
   &PermissionProfile 8, &std::path::Path 6); 149 by
   reference (7 of them &mut), 52 owned; impl-trait
   parameters 5, no dyn, no pattern parameter, no
   underscore parameter.  Returns: 51 distinct types,
   Result-family 102 of 141 (Result<()> 24,
   Result<assert_cmd::Command> 16, Result<Value> 7,
   Result<Self> and Result<(TempDir, TempDir)> and
   anyhow::Result<String> 5 each), unit 13, String
   and Output and anyhow::Result<()> 4 each.
   Generics only in respond_to_queue_request<S>,
   next_event<R: AsyncRead + Unpin>, stop_launcher<T>
   and run_code_under_sandbox<F, Fut>; where bounds
   only in the first and last of those.  Entries per
   helper: 23 one, 54 two, 37 three, 10 four, 10
   five, 3 six, 1 seven, 2 eight, 1 nine
   (run_code_under_sandbox).  25 helpers take no
   parameter at all and 10 take only a receiver.
   Angle depth: parameters 179 at depth 0, 21 at 1,
   1 at 2; returns 33/100/8.

   Registered discrepancy, not fake-aligned: round
   20's aggregate encoding (free 123, &self 13,
   params 0 x31 1 x57 2 x31, unit returns 14) does
   not reproduce under direct signature extraction
   at the same upstream 52baeae -- impl methods were
   encoded free with the receiver counted as a
   parameter there.  This spine pins the directly
   extracted forms; the round-20 rows are left as
   registered, for the differential loop to judge.

   The kind is the signature slot, the subject the
   parameter/generic/where name (self, return, or the
   helper name for visibility), the detail the type
   or bound as written (whitespace normalised), the
   first int the slot position, the second int the
   angle-bracket depth of the type (bound count for
   generic/where slots).  Goldens cross-check the
   row set against the round-79 usage rows and pin
   every kind, domain and async count, the parameter
   and return vocabularies and the depth profile.
   Nothing here runs a test; live replay of the 424
   stays with the differential loop.

   Reuse: ococ has no codex live-test surface;
   nothing carried verbatim per lion criterion, no
   link to ocaml_opencode_lib.  New-write share:
   100% (helper signature data is upstream semantics
   copied 1:1; names and types only, no fixture
   values). *)

type helper_signature_kind =
  | Visibility_pub
  | Visibility_pub_super
  | Generic_param
  | Receiver_ref
  | Receiver_mut_ref
  | Receiver_mut_value
  | Param
  | Param_mut
  | Where_bound
  | Return_unit
  | Return_value

type helper_signature_domain =
  | Doctor_helper
  | Integration_helper
  | Exec_helper
  | Support_helper

type live_helper_signature_case = {
  hs_file : string;
  hs_name : string;
  hs_line : int;
  hs_async : bool;
  hs_entries :
    (helper_signature_kind * string * string * int * int)
    list;
      (* signature slot, subject name, type/bound as
         written, slot position, angle depth or bound
         count, in signature order *)
}

let hs file name line async_ entries =
  {
    hs_file = file;
    hs_name = name;
    hs_line = line;
    hs_async = async_;
    hs_entries = entries;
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

let live_helper_signature_cases =
  [

    (* cli/tests/app_server.rs *)
    hs "cli/tests/app_server.rs" "codex_command" 14 false
      [ (Param,"codex_home","&Path",0,0);
        (Return_value,"return","Result<assert_cmd::Command>",1,1) ];

    (* cli/tests/app_server_daemon/package.rs *)
    hs "cli/tests/app_server_daemon/package.rs" "packaged_daemon_launch" 21 false
      [ (Param,"action","&str",0,0);
        (Param,"initial","InitialDaemon",1,0);
        (Return_value,"return","Result<()>",2,1) ];

    (* cli/tests/app_server_daemon/support.rs *)
    hs "cli/tests/app_server_daemon/support.rs" "new" 24 false
      [ (Visibility_pub_super,"new","pub(super)",0,0);
        (Return_value,"return","Result<Self>",0,1) ];

    (* cli/tests/app_server_daemon/support.rs *)
    hs "cli/tests/app_server_daemon/support.rs" "command" 75 false
      [ (Visibility_pub_super,"command","pub(super)",0,0);
        (Receiver_ref,"self","&self",0,0);
        (Return_value,"return","Command",1,0) ];

    (* cli/tests/app_server_daemon/support.rs *)
    hs "cli/tests/app_server_daemon/support.rs" "lifecycle" 81 false
      [ (Visibility_pub_super,"lifecycle","pub(super)",0,0);
        (Receiver_ref,"self","&self",0,0);
        (Param,"action","&str",1,0);
        (Return_value,"return","Result<Value>",2,1) ];

    (* cli/tests/app_server_daemon/support.rs *)
    hs "cli/tests/app_server_daemon/support.rs" "pid" 94 false
      [ (Visibility_pub_super,"pid","pub(super)",0,0);
        (Receiver_ref,"self","&self",0,0);
        (Param,"name","&str",1,0);
        (Return_value,"return","Result<u32>",2,1) ];

    (* cli/tests/app_server_daemon/support.rs *)
    hs "cli/tests/app_server_daemon/support.rs" "drop" 104 false
      [ (Receiver_mut_ref,"self","&mut self",0,0);
        (Return_unit,"return","()",1,0) ];

    (* cli/tests/app_server_daemon/support.rs *)
    hs "cli/tests/app_server_daemon/support.rs" "signal" 116 false
      [ (Visibility_pub_super,"signal","pub(super)",0,0);
        (Param,"pid","u32",0,0);
        (Param,"signal","libc::c_int",1,0);
        (Return_value,"return","Result<()>",2,1) ];

    (* cli/tests/app_server_daemon/support.rs *)
    hs "cli/tests/app_server_daemon/support.rs" "wait_for_exit" 126 false
      [ (Visibility_pub_super,"wait_for_exit","pub(super)",0,0);
        (Param,"pid","u32",0,0);
        (Return_value,"return","Result<()>",1,1) ];

    (* cli/tests/app_server_daemon_windows.rs *)
    hs "cli/tests/app_server_daemon_windows.rs" "drop" 56 false
      [ (Receiver_mut_ref,"self","&mut self",0,0);
        (Return_unit,"return","()",1,0) ];

    (* cli/tests/cloud_config.rs *)
    hs "cli/tests/cloud_config.rs" "for_backend" 59 true
      [ (Return_value,"return","Result<Option<Self>>",0,2) ];

    (* cli/tests/cloud_config.rs *)
    hs "cli/tests/cloud_config.rs" "new" 105 true
      [ (Return_value,"return","Result<Option<Self>>",0,2) ];

    (* cli/tests/cloud_config.rs *)
    hs "cli/tests/cloud_config.rs" "command" 142 false
      [ (Receiver_ref,"self","&self",0,0);
        (Param,"args","&[&str]",1,0);
        (Return_value,"return","Result<Command>",2,1) ];

    (* cli/tests/cloud_config.rs *)
    hs "cli/tests/cloud_config.rs" "output" 160 true
      [ (Receiver_ref,"self","&self",0,0);
        (Param,"args","&[&str]",1,0);
        (Return_value,"return","Result<Output>",2,1) ];

    (* cli/tests/cloud_config.rs *)
    hs "cli/tests/cloud_config.rs" "assert_user_config_unchanged" 173 false
      [ (Receiver_ref,"self","&self",0,0);
        (Return_value,"return","Result<()>",1,1) ];

    (* cli/tests/cloud_config.rs *)
    hs "cli/tests/cloud_config.rs" "mock_startup_bundle" 475 true
      [ (Param,"server","&MockServer",0,0);
        (Param,"status","u16",1,0);
        (Param,"config","&str",2,0);
        (Param,"requirements","&str",3,0);
        (Return_unit,"return","()",4,0) ];

    (* cli/tests/cloud_config.rs *)
    hs "cli/tests/cloud_config.rs" "successful_json" 535 true
      [ (Param,"command","&mut Command",0,0);
        (Return_value,"return","Result<Value>",1,1) ];

    (* cli/tests/cloud_config.rs *)
    hs "cli/tests/cloud_config.rs" "check_registration" 764 true
      [ (Param,"config","&str",0,0);
        (Param,"bundle","Option<(&str, &str)>",1,1);
        (Param,"registration_auth","&str",2,0);
        (Param,"expected_error","&str",3,0);
        (Param,"expected_paths","&[&str]",4,0);
        (Return_value,"return","Result<()>",5,1) ];

    (* cli/tests/common/remote_exec.rs *)
    hs "cli/tests/common/remote_exec.rs" "start" 38 true
      [ (Visibility_pub,"start","pub",0,0);
        (Param,"codex","&Path",0,0);
        (Param,"server_home","&Path",1,0);
        (Param,"response","&str",2,0);
        (Param,"expected_requests","u64",3,0);
        (Param,"configure","impl FnOnce(MockResponsesConfig) -> MockResponsesConfig",4,0);
        (Param,"env_overrides","&[(&str, Option<&str>)]",5,1);
        (Return_value,"return","Result<(Self, RemoteAppServerClient, String)>",6,1) ];

    (* cli/tests/common/remote_exec.rs *)
    hs "cli/tests/common/remote_exec.rs" "caller_command" 109 false
      [ (Visibility_pub,"caller_command","pub",0,0);
        (Receiver_ref,"self","&self",0,0);
        (Return_value,"return","Command",1,0) ];

    (* cli/tests/daemon_startup.rs *)
    hs "cli/tests/daemon_startup.rs" "check_terminal_resume_procfs" 16 false
      [ (Param,"pid","u32",0,0);
        (Param,"executable","&std::path::Path",1,0);
        (Param,"cwd","&std::path::Path",2,0);
        (Param,"token","&str",3,0);
        (Return_value,"return","Result<()>",4,1) ];

    (* cli/tests/daemon_startup.rs *)
    hs "cli/tests/daemon_startup.rs" "daemon_startup" 241 true
      [ (Param,"command","&str",0,0);
        (Return_value,"return","Result<()>",1,1) ];

    (* cli/tests/debug_clear_memories.rs *)
    hs "cli/tests/debug_clear_memories.rs" "codex_command" 9 false
      [ (Param,"codex_home","&Path",0,0);
        (Return_value,"return","Result<assert_cmd::Command>",1,1) ];

    (* cli/tests/debug_models.rs *)
    hs "cli/tests/debug_models.rs" "codex_command" 6 false
      [ (Param,"codex_home","&Path",0,0);
        (Return_value,"return","Result<assert_cmd::Command>",1,1) ];

    (* cli/tests/doctor_enterprise_network.rs *)
    hs "cli/tests/doctor_enterprise_network.rs" "local_provider" 24 true
      [ (Return_value,"return","Result<(MockServer, TempDir)>",0,1) ];

    (* cli/tests/doctor_enterprise_network.rs *)
    hs "cli/tests/doctor_enterprise_network.rs" "local_command" 46 false
      [ (Param,"home","&TempDir",0,0);
        (Return_value,"return","Result<Command>",1,1) ];

    (* cli/tests/doctor_enterprise_network.rs *)
    hs "cli/tests/doctor_enterprise_network.rs" "doctor_report" 454 false
      [ (Param,"codex_home","&Path",0,0);
        (Return_value,"return","Result<Value>",1,1) ];

    (* cli/tests/doctor_path_safety.rs *)
    hs "cli/tests/doctor_path_safety.rs" "new" 36 false
      [ (Return_value,"return","Result<Self>",0,1) ];

    (* cli/tests/doctor_path_safety.rs *)
    hs "cli/tests/doctor_path_safety.rs" "command" 118 false
      [ (Receiver_ref,"self","&self",0,0);
        (Return_value,"return","Result<assert_cmd::Command>",1,1) ];

    (* cli/tests/exec_server.rs *)
    hs "cli/tests/exec_server.rs" "codex_command" 64 false
      [ (Param,"codex_home","&Path",0,0);
        (Return_value,"return","Result<assert_cmd::Command>",1,1) ];

    (* cli/tests/exec_server.rs *)
    hs "cli/tests/exec_server.rs" "assert_pat_registry_reload" 219 true
      [ (Param,"change","PatCredentialChange",0,0);
        (Return_value,"return","Result<()>",1,1) ];

    (* cli/tests/exec_server.rs *)
    hs "cli/tests/exec_server.rs" "accept_parent_lifetime_websocket" 1041 true
      [ (Param,"listener","&TcpListener",0,0);
        (Param,"timeout","Duration",1,0);
        (Return_value,"return","Result<WebSocketStream<tokio::net::TcpStream>>",2,2) ];

    (* cli/tests/exec_server.rs *)
    hs "cli/tests/exec_server.rs" "registered_parent_lifetime_executor_public_key" 1054 true
      [ (Param,"registry","&MockServer",0,0);
        (Return_value,"return","Result<NoiseChannelPublicKey>",1,1) ];

    (* cli/tests/exec_server.rs *)
    hs "cli/tests/exec_server.rs" "proxy_parent_lifetime_relay" 1069 true
      [ (Param_mut,"environment","WebSocketStream<tokio::net::TcpStream>",0,1);
        (Param_mut,"harness","WebSocketStream<tokio::net::TcpStream>",1,1);
        (Return_value,"return","Result<()>",2,1) ];

    (* cli/tests/exec_server.rs *)
    hs "cli/tests/exec_server.rs" "send_json_line" 1241 true
      [ (Param,"stdin","&mut (impl tokio::io::AsyncWrite + Unpin)",0,0);
        (Param,"message","&serde_json::Value",1,0);
        (Return_value,"return","Result<()>",2,1) ];

    (* cli/tests/exec_server.rs *)
    hs "cli/tests/exec_server.rs" "wait_for_response" 1300 true
      [ (Param,"stdout","&mut (impl tokio::io::AsyncBufRead + Unpin)",0,0);
        (Param,"expected_id","i64",1,0);
        (Return_value,"return","Result<serde_json::Value>",2,1) ];

    (* cli/tests/exec_server.rs *)
    hs "cli/tests/exec_server.rs" "assert_metric_point" 1320 false
      [ (Param,"payloads","&[serde_json::Value]",0,0);
        (Param,"name","&str",1,0);
        (Param,"attributes","&[(&str, &str)]",2,0);
        (Param,"value","Option<i64>",3,1);
        (Return_unit,"return","()",4,0) ];

    (* cli/tests/features.rs *)
    hs "cli/tests/features.rs" "codex_command" 22 false
      [ (Param,"codex_home","&Path",0,0);
        (Return_value,"return","Result<assert_cmd::Command>",1,1) ];

    (* cli/tests/login.rs *)
    hs "cli/tests/login.rs" "codex_command" 33 false
      [ (Param,"codex_home","&Path",0,0);
        (Return_value,"return","Result<assert_cmd::Command>",1,1) ];

    (* cli/tests/login.rs *)
    hs "cli/tests/login.rs" "workload_identity_command" 39 false
      [ (Param,"codex_home","&Path",0,0);
        (Param,"token_file","&Path",1,0);
        (Return_value,"return","Result<assert_cmd::Command>",2,1) ];

    (* cli/tests/login.rs *)
    hs "cli/tests/login.rs" "write_file_auth_config" 51 false
      [ (Param,"codex_home","&Path",0,0);
        (Return_value,"return","Result<()>",1,1) ];

    (* cli/tests/login.rs *)
    hs "cli/tests/login.rs" "read_auth_json" 59 false
      [ (Param,"codex_home","&Path",0,0);
        (Return_value,"return","Result<Value>",1,1) ];

    (* cli/tests/marketplace_add.rs *)
    hs "cli/tests/marketplace_add.rs" "codex_command" 11 false
      [ (Param,"codex_home","&Path",0,0);
        (Return_value,"return","Result<assert_cmd::Command>",1,1) ];

    (* cli/tests/marketplace_add.rs *)
    hs "cli/tests/marketplace_add.rs" "write_marketplace_source" 17 false
      [ (Param,"source","&Path",0,0);
        (Param,"marker","&str",1,0);
        (Return_value,"return","Result<()>",2,1) ];

    (* cli/tests/marketplace_remove.rs *)
    hs "cli/tests/marketplace_remove.rs" "codex_command" 12 false
      [ (Param,"codex_home","&Path",0,0);
        (Return_value,"return","Result<assert_cmd::Command>",1,1) ];

    (* cli/tests/marketplace_remove.rs *)
    hs "cli/tests/marketplace_remove.rs" "configured_marketplace_update" 18 false
      [ (Return_value,"return","MarketplaceConfigUpdate<'static>",0,1) ];

    (* cli/tests/marketplace_remove.rs *)
    hs "cli/tests/marketplace_remove.rs" "write_installed_marketplace" 27 false
      [ (Param,"codex_home","&Path",0,0);
        (Param,"marketplace_name","&str",1,0);
        (Return_value,"return","Result<()>",2,1) ];

    (* cli/tests/marketplace_upgrade.rs *)
    hs "cli/tests/marketplace_upgrade.rs" "codex_command" 10 false
      [ (Param,"codex_home","&Path",0,0);
        (Return_value,"return","Result<assert_cmd::Command>",1,1) ];

    (* cli/tests/mcp_add_remove.rs *)
    hs "cli/tests/mcp_add_remove.rs" "codex_command" 17 false
      [ (Param,"codex_home","&Path",0,0);
        (Return_value,"return","Result<assert_cmd::Command>",1,1) ];

    (* cli/tests/mcp_list.rs *)
    hs "cli/tests/mcp_list.rs" "codex_command" 32 false
      [ (Param,"codex_home","&Path",0,0);
        (Return_value,"return","Result<assert_cmd::Command>",1,1) ];

    (* cli/tests/mcp_list.rs *)
    hs "cli/tests/mcp_list.rs" "configure_http_oauth_server" 38 true
      [ (Param,"codex_home","&Path",0,0);
        (Param,"url","&str",1,0);
        (Return_value,"return","Result<()>",2,1) ];

    (* cli/tests/mcp_login.rs *)
    hs "cli/tests/mcp_login.rs" "new" 41 true
      [ (Param,"client_secret","Option<&'static str>",0,1);
        (Return_value,"return","Result<Self>",1,1) ];

    (* cli/tests/mcp_login.rs *)
    hs "cli/tests/mcp_login.rs" "with_scopes" 45 true
      [ (Param,"client_secret","Option<&'static str>",0,1);
        (Param,"scopes","&[&str]",1,0);
        (Return_value,"return","Result<Self>",2,1) ];

    (* cli/tests/mcp_login.rs *)
    hs "cli/tests/mcp_login.rs" "mount_oauth" 75 true
      [ (Receiver_ref,"self","&self",0,0);
        (Param,"client_secret","Option<&'static str>",1,1);
        (Return_unit,"return","()",2,0) ];

    (* cli/tests/mcp_login.rs *)
    hs "cli/tests/mcp_login.rs" "mount_resource_metadata" 112 true
      [ (Receiver_ref,"self","&self",0,0);
        (Param,"scopes","&[&str]",1,0);
        (Param,"challenge_scope","Option<&str>",2,1);
        (Return_unit,"return","()",3,0) ];

    (* cli/tests/mcp_login.rs *)
    hs "cli/tests/mcp_login.rs" "start" 136 true
      [ (Receiver_ref,"self","&self",0,0);
        (Return_value,"return","Result<Login>",1,1) ];

    (* cli/tests/mcp_login.rs *)
    hs "cli/tests/mcp_login.rs" "read_authorization_url" 173 true
      [ (Param,"stdout","&mut BufReader<ChildStdout>",0,1);
        (Param,"transcript","&mut String",1,0);
        (Return_value,"return","Result<Url>",2,1) ];

    (* cli/tests/mcp_login.rs *)
    hs "cli/tests/mcp_login.rs" "callback" 201 false
      [ (Receiver_ref,"self","&self",0,0);
        (Param,"issuer","&str",1,0);
        (Return_value,"return","Result<Url>",2,1) ];

    (* cli/tests/mcp_login.rs *)
    hs "cli/tests/mcp_login.rs" "finish" 212 true
      [ (Receiver_mut_value,"self","mut self",0,0);
        (Return_value,"return","Result<Output>",1,1) ];

    (* cli/tests/mcp_login.rs *)
    hs "cli/tests/mcp_login.rs" "assert_no_browser_exchanges_pasted_callback_and_saves_credentials" 332 true
      [ (Param,"fixture","Fixture",0,0);
        (Param,"client_secret","Option<&'static str>",1,1);
        (Return_value,"return","Result<()>",2,1) ];

    (* cli/tests/plugin_cli.rs *)
    hs "cli/tests/plugin_cli.rs" "marketplace_list_row" 38 false
      [ (Param,"marketplace_name","&str",0,0);
        (Param,"root","&Path",1,0);
        (Return_value,"return","String",2,0) ];

    (* cli/tests/plugin_cli.rs *)
    hs "cli/tests/plugin_cli.rs" "codex_command" 46 false
      [ (Param,"codex_home","&Path",0,0);
        (Return_value,"return","Result<assert_cmd::Command>",1,1) ];

    (* cli/tests/plugin_cli.rs *)
    hs "cli/tests/plugin_cli.rs" "codex_command_in" 53 false
      [ (Param,"codex_home","&Path",0,0);
        (Param,"current_dir","&Path",1,0);
        (Return_value,"return","Result<assert_cmd::Command>",2,1) ];

    (* cli/tests/plugin_cli.rs *)
    hs "cli/tests/plugin_cli.rs" "configured_local_marketplace" 59 false
      [ (Param,"source","&str",0,0);
        (Return_value,"return","MarketplaceConfigUpdate<'_>",1,1) ];

    (* cli/tests/plugin_cli.rs *)
    hs "cli/tests/plugin_cli.rs" "write_plugins_enabled_config" 68 false
      [ (Param,"codex_home","&Path",0,0);
        (Return_value,"return","Result<()>",1,1) ];

    (* cli/tests/plugin_cli.rs *)
    hs "cli/tests/plugin_cli.rs" "write_marketplace_source_with_manifest" 78 false
      [ (Param,"source","&Path",0,0);
        (Param,"marketplace_manifest","&str",1,0);
        (Return_value,"return","Result<()>",2,1) ];

    (* cli/tests/plugin_cli.rs *)
    hs "cli/tests/plugin_cli.rs" "write_marketplace_source" 99 false
      [ (Param,"source","&Path",0,0);
        (Return_value,"return","Result<()>",1,1) ];

    (* cli/tests/plugin_cli.rs *)
    hs "cli/tests/plugin_cli.rs" "write_marketplace_source_with_explicit_empty_products" 117 false
      [ (Param,"source","&Path",0,0);
        (Return_value,"return","Result<()>",1,1) ];

    (* cli/tests/plugin_cli.rs *)
    hs "cli/tests/plugin_cli.rs" "setup_local_marketplace" 138 false
      [ (Return_value,"return","Result<(TempDir, TempDir)>",0,1) ];

    (* cli/tests/plugin_cli.rs *)
    hs "cli/tests/plugin_cli.rs" "setup_unconfigured_local_marketplace" 152 false
      [ (Return_value,"return","Result<(TempDir, TempDir)>",0,1) ];

    (* cli/tests/plugin_cli.rs *)
    hs "cli/tests/plugin_cli.rs" "setup_local_marketplace_with_explicit_empty_products" 160 false
      [ (Return_value,"return","Result<(TempDir, TempDir)>",0,1) ];

    (* cli/tests/plugin_cli.rs *)
    hs "cli/tests/plugin_cli.rs" "setup_configured_marketplace_without_manifest" 174 false
      [ (Return_value,"return","Result<(TempDir, TempDir)>",0,1) ];

    (* cli/tests/plugin_cli.rs *)
    hs "cli/tests/plugin_cli.rs" "setup_configured_marketplace_with_malformed_manifest" 187 false
      [ (Return_value,"return","Result<(TempDir, TempDir)>",0,1) ];

    (* cli/tests/plugin_cli.rs *)
    hs "cli/tests/plugin_cli.rs" "setup_local_marketplace_with_implicit_system_roots" 209 false
      [ (Return_value,"return","Result<(TempDir, TempDir, TempDir)>",0,1) ];

    (* cli/tests/plugin_cli.rs *)
    hs "cli/tests/plugin_cli.rs" "setup_custom_marketplace_under_implicit_system_root" 244 false
      [ (Return_value,"return","Result<(TempDir, std::path::PathBuf)>",0,1) ];

    (* cli/tests/plugin_cli.rs *)
    hs "cli/tests/plugin_cli.rs" "remove_installed_plugin_config" 264 false
      [ (Param,"codex_home","&Path",0,0);
        (Param,"plugin_key","&str",1,0);
        (Return_value,"return","Result<()>",2,1) ];

    (* cli/tests/plugin_cli.rs *)
    hs "cli/tests/plugin_cli.rs" "setup_configured_local_marketplace_with_missing_source" 288 false
      [ (Return_value,"return","Result<TempDir>",0,1) ];

    (* cli/tests/plugin_cli.rs *)
    hs "cli/tests/plugin_cli.rs" "setup_configured_local_marketplace_with_invalid_name" 302 false
      [ (Return_value,"return","Result<TempDir>",0,1) ];

    (* cli/tests/plugin_cli.rs *)
    hs "cli/tests/plugin_cli.rs" "assert_configured_marketplace_snapshot_failure" 317 false
      [ (Param,"assert","assert_cmd::assert::Assert",0,0);
        (Param,"source","&Path",1,0);
        (Param,"detail","&str",2,0);
        (Return_unit,"return","()",3,0) ];

    (* cli/tests/plugin_cli.rs *)
    hs "cli/tests/plugin_cli.rs" "assert_marketplace_failure" 332 false
      [ (Param,"assert","assert_cmd::assert::Assert",0,0);
        (Param,"marketplace_name","&str",1,0);
        (Param,"source","&Path",2,0);
        (Param,"detail","&str",3,0);
        (Return_unit,"return","()",4,0) ];

    (* cli/tests/plugin_cli.rs *)
    hs "cli/tests/plugin_cli.rs" "assert_plugin_list_succeeds_when_stdout_closes_early" 654 true
      [ (Param,"args","&[&str]",0,0);
        (Return_value,"return","Result<()>",1,1) ];

    (* cli/tests/plugin_cli.rs *)
    hs "cli/tests/plugin_cli.rs" "sample_remote_plugin_bundle" 1194 false
      [ (Return_value,"return","Result<Vec<u8>>",0,2) ];

    (* cli/tests/plugin_cli.rs *)
    hs "cli/tests/plugin_cli.rs" "new" 1222 true
      [ (Return_value,"return","Result<Self>",0,1) ];

    (* cli/tests/plugin_cli.rs *)
    hs "cli/tests/plugin_cli.rs" "write_local_curated_marketplace" 1262 false
      [ (Receiver_ref,"self","&self",0,0);
        (Return_value,"return","Result<Value>",1,1) ];

    (* cli/tests/plugin_cli.rs *)
    hs "cli/tests/plugin_cli.rs" "run" 1295 true
      [ (Receiver_ref,"self","&self",0,0);
        (Param,"args","&[&str]",1,0);
        (Return_value,"return","Result<Output>",2,1) ];

    (* cli/tests/plugin_cli.rs *)
    hs "cli/tests/plugin_cli.rs" "success" 1309 true
      [ (Receiver_ref,"self","&self",0,0);
        (Param,"args","&[&str]",1,0);
        (Return_value,"return","Result<String>",2,1) ];

    (* cli/tests/plugin_cli.rs *)
    hs "cli/tests/plugin_cli.rs" "expected_remote_installation" 1320 false
      [ (Param,"enabled","bool",0,0);
        (Return_value,"return","Value",1,0) ];

    (* cli/tests/queue.rs *)
    hs "cli/tests/queue.rs" "socket_test_home" 31 false
      [ (Return_value,"return","Result<TempDir>",0,1) ];

    (* cli/tests/queue.rs *)
    hs "cli/tests/queue.rs" "respond_to_queue_request" 40 true
      [ (Generic_param,"S","-",0,0);
        (Param,"stream","S",0,0);
        (Param,"codex_home","&Path",1,0);
        (Param,"response","QueueResponse",2,0);
        (Where_bound,"S","tokio::io::AsyncRead + tokio::io::AsyncWrite + Unpin",0,3);
        (Return_value,"return","Result<Value>",3,1) ];

    (* cli/tests/queue.rs *)
    hs "cli/tests/queue.rs" "run_remote_queue_command" 225 true
      [ (Param,"response","QueueResponse",0,0);
        (Return_value,"return","Result<(Output, Value)>",1,1) ];

    (* cli/tests/queue.rs *)
    hs "cli/tests/queue.rs" "wait_for_socket" 273 true
      [ (Param,"socket_path","&Path",0,0);
        (Return_value,"return","Result<()>",1,1) ];

    (* cli/tests/queue.rs *)
    hs "cli/tests/queue.rs" "assert_queue_rejects_daemon_bypass" 991 true
      [ (Param,"overrides","&[&str]",0,0);
        (Return_value,"return","Result<()>",1,1) ];

    (* cli/tests/rollout_trace.rs *)
    hs "cli/tests/rollout_trace.rs" "reduce_with_recording_binary" 333 true
      [ (Param,"codex","&Path",0,0);
        (Param,"home","&Path",1,0);
        (Param,"bundle","&Path",2,0);
        (Return_value,"return","Result<RolloutTrace>",3,1) ];

    (* cli/tests/sandbox_cloud_config.rs *)
    hs "cli/tests/sandbox_cloud_config.rs" "run_cloud_sandbox" 253 true
      [ (Param,"args","&[&str]",0,0);
        (Param,"bundle","Value",1,0);
        (Return_value,"return","Result<Option<TempDir>>",2,2) ];

    (* cli/tests/sandbox_cloud_config.rs *)
    hs "cli/tests/sandbox_cloud_config.rs" "run_cloud_sandbox_command" 271 true
      [ (Param,"codex","&Path",0,0);
        (Param,"args","&[&str]",1,0);
        (Param,"bundle","Value",2,0);
        (Param,"child","impl FnOnce(&mut Command)",3,0);
        (Return_value,"return","Result<Option<(TempDir, Output)>>",4,2) ];

    (* cli/tests/sandbox_network_proxy.rs *)
    hs "cli/tests/sandbox_network_proxy.rs" "sandbox_unavailable" 18 false
      [ (Param,"stderr","&str",0,0);
        (Return_value,"return","Result<bool>",1,1) ];

    (* cli/tests/sandbox_tty.rs *)
    hs "cli/tests/sandbox_tty.rs" "run_probe" 93 true
      [ (Param,"program","&str",0,0);
        (Param,"args","Vec<String>",1,1);
        (Param,"cwd","&Path",2,0);
        (Param,"env","&HashMap<String, String>",3,1);
        (Return_value,"return","anyhow::Result<()>",4,1) ];

    (* cli/tests/shared_sandbox_launcher.rs *)
    hs "cli/tests/shared_sandbox_launcher.rs" "sandbox_available" 29 false
      [ (Return_value,"return","Result<bool>",0,1) ];

    (* cli/tests/shared_sandbox_launcher.rs *)
    hs "cli/tests/shared_sandbox_launcher.rs" "sandbox_available" 46 false
      [ (Return_value,"return","Result<bool>",0,1) ];

    (* cli/tests/shared_sandbox_launcher.rs *)
    hs "cli/tests/shared_sandbox_launcher.rs" "spawn_launcher" 95 false
      [ (Param,"home","&TempDir",0,0);
        (Param,"stdin","Stdio",1,0);
        (Param,"stdout","Stdio",2,0);
        (Return_value,"return","Result<Child>",3,1) ];

    (* cli/tests/shared_sandbox_launcher.rs *)
    hs "cli/tests/shared_sandbox_launcher.rs" "start_launcher" 111 true
      [ (Param,"home","&TempDir",0,0);
        (Return_value,"return","Result<(Child, ChildStdin, Output)>",1,1) ];

    (* cli/tests/shared_sandbox_launcher.rs *)
    hs "cli/tests/shared_sandbox_launcher.rs" "next_event" 120 true
      [ (Generic_param,"R","AsyncRead + Unpin",0,2);
        (Param,"output","&mut Lines<BufReader<R>>",0,2);
        (Return_value,"return","Result<Value>",1,1) ];

    (* cli/tests/shared_sandbox_launcher.rs *)
    hs "cli/tests/shared_sandbox_launcher.rs" "stop_launcher" 160 true
      [ (Generic_param,"T","-",0,0);
        (Param,"child","&mut Child",0,0);
        (Param,"input","T",1,0);
        (Return_value,"return","Result<()>",2,1) ];

    (* cli/tests/update.rs *)
    hs "cli/tests/update.rs" "codex_command" 6 false
      [ (Param,"codex_home","&Path",0,0);
        (Return_value,"return","Result<assert_cmd::Command>",1,1) ];

    (* cli/tests/worktree.rs *)
    hs "cli/tests/worktree.rs" "git" 20 false
      [ (Param,"cwd","&Path",0,0);
        (Param,"args","&[&str]",1,0);
        (Return_value,"return","anyhow::Result<String>",2,1) ];

    (* cli/tests/worktree.rs *)
    hs "cli/tests/worktree.rs" "feed" 44 false
      [ (Receiver_mut_ref,"self","&mut self",0,0);
        (Param,"bytes","&[u8]",1,0);
        (Return_value,"return","Vec<u8>",2,1) ];

    (* cli/tests/worktree.rs *)
    hs "cli/tests/worktree.rs" "rejected_start" 77 true
      [ (Param,"program","&Path",0,0);
        (Param,"args","&[String]",1,0);
        (Param,"cwd","&Path",2,0);
        (Param,"env","&HashMap<String, String>",3,1);
        (Param,"expected","&str",4,0);
        (Return_value,"return","anyhow::Result<String>",5,1) ];

    (* cli/tests/worktree.rs *)
    hs "cli/tests/worktree.rs" "worktree_start_and_fork" 151 true
      [ (Param,"backend","&str",0,0);
        (Return_value,"return","anyhow::Result<()>",1,1) ];

    (* cli/tests/worktree.rs *)
    hs "cli/tests/worktree.rs" "drop" 279 false
      [ (Receiver_mut_ref,"self","&mut self",0,0);
        (Return_unit,"return","()",1,0) ];

    (* exec/tests/event_processor_with_json_output.rs *)
    hs "exec/tests/event_processor_with_json_output.rs" "final_answer_events" 1596 false
      [ (Param,"id","&str",0,0);
        (Return_value,"return","Vec<ThreadEvent>",1,1) ];

    (* exec/tests/event_processor_with_json_output.rs *)
    hs "exec/tests/event_processor_with_json_output.rs" "check_streamed_final_message" 1831 false
      [ (Param,"items","Vec<ThreadItem>",0,1);
        (Return_unit,"return","()",1,0) ];

    (* exec/tests/suite/approval_policy.rs *)
    hs "exec/tests/suite/approval_policy.rs" "run_exec_with_config" 7 true
      [ (Param,"config_toml","&str",0,0);
        (Param,"extra_args","&[&str]",1,0);
        (Return_value,"return","anyhow::Result<(String, responses::ResponseMock)>",2,1) ];

    (* exec/tests/suite/approval_policy.rs *)
    hs "exec/tests/suite/approval_policy.rs" "run_exec_with_auto_review_config" 34 true
      [ (Param,"extra_args","&[&str]",0,0);
        (Return_value,"return","anyhow::Result<String>",1,1) ];

    (* exec/tests/suite/completion_backfill_tests.rs *)
    hs "exec/tests/suite/completion_backfill_tests.rs" "body_contains" 17 false
      [ (Param,"request","&wiremock::Request",0,0);
        (Param,"text","&str",1,0);
        (Return_value,"return","bool",2,0) ];

    (* exec/tests/suite/daybreak.rs *)
    hs "exec/tests/suite/daybreak.rs" "started_thread" 9 false
      [ (Param,"output","std::process::Output",0,0);
        (Return_value,"return","anyhow::Result<String>",1,1) ];

    (* exec/tests/suite/daybreak.rs *)
    hs "exec/tests/suite/daybreak.rs" "configured_daybreak_exec" 225 true
      [ (Return_value,"return","anyhow::Result<(TestCodexExecBuilder, wiremock::MockServer)>",0,1) ];

    (* exec/tests/suite/ephemeral.rs *)
    hs "exec/tests/suite/ephemeral.rs" "exec_sse_response" 10 false
      [ (Return_value,"return","String",0,0) ];

    (* exec/tests/suite/ephemeral.rs *)
    hs "exec/tests/suite/ephemeral.rs" "session_rollout_count" 18 false
      [ (Param,"home_path","&std::path::Path",0,0);
        (Return_value,"return","usize",1,0) ];

    (* exec/tests/suite/resume.rs *)
    hs "exec/tests/suite/resume.rs" "find_session_file_containing_marker" 20 false
      [ (Param,"sessions_dir","&std::path::Path",0,0);
        (Param,"marker","&str",1,0);
        (Return_value,"return","Option<std::path::PathBuf>",2,1) ];

    (* exec/tests/suite/resume.rs *)
    hs "exec/tests/suite/resume.rs" "extract_conversation_id" 68 false
      [ (Param,"path","&std::path::Path",0,0);
        (Return_value,"return","String",1,0) ];

    (* exec/tests/suite/resume.rs *)
    hs "exec/tests/suite/resume.rs" "last_user_image_count" 80 false
      [ (Param,"path","&std::path::Path",0,0);
        (Return_value,"return","usize",1,0) ];

    (* exec/tests/suite/resume.rs *)
    hs "exec/tests/suite/resume.rs" "exec_sse_response" 113 false
      [ (Param,"index","usize",0,0);
        (Return_value,"return","String",1,0) ];

    (* exec/tests/suite/resume.rs *)
    hs "exec/tests/suite/resume.rs" "mount_exec_responses" 123 true
      [ (Param,"server","&MockServer",0,0);
        (Param,"count","usize",1,0);
        (Return_value,"return","core_test_support::responses::ResponseMock",2,0) ];

    (* exec/tests/suite/sandbox.rs *)
    hs "exec/tests/suite/sandbox.rs" "spawn_command_under_sandbox" 15 true
      [ (Visibility_pub_super,"spawn_command_under_sandbox","pub(super)",0,0);
        (Param,"command","Vec<String>",0,1);
        (Param,"command_cwd","AbsolutePathBuf",1,0);
        (Param,"permission_profile","&PermissionProfile",2,0);
        (Param,"sandbox_cwd","&AbsolutePathBuf",3,0);
        (Param,"stdio_policy","StdioPolicy",4,0);
        (Param,"env","HashMap<String, String>",5,1);
        (Return_value,"return","std::io::Result<Child>",6,1) ];

    (* exec/tests/suite/sandbox.rs *)
    hs "exec/tests/suite/sandbox.rs" "linux_sandbox_test_env" 101 true
      [ (Visibility_pub_super,"linux_sandbox_test_env","pub(super)",0,0);
        (Return_value,"return","Option<HashMap<String, String>>",0,2) ];

    (* exec/tests/suite/sandbox.rs *)
    hs "exec/tests/suite/sandbox.rs" "can_apply_linux_sandbox_policy" 124 true
      [ (Param,"permission_profile","&PermissionProfile",0,0);
        (Param,"command_cwd","&AbsolutePathBuf",1,0);
        (Param,"sandbox_cwd","&AbsolutePathBuf",2,0);
        (Param,"env","HashMap<String, String>",3,1);
        (Return_value,"return","bool",4,0) ];

    (* exec/tests/suite/sandbox.rs *)
    hs "exec/tests/suite/sandbox.rs" "unix_sock_body" 419 false
      [ (Return_unit,"return","()",0,0) ];

    (* exec/tests/suite/sandbox.rs *)
    hs "exec/tests/suite/sandbox.rs" "run_code_under_sandbox" 505 true
      [ (Visibility_pub,"run_code_under_sandbox","pub",0,0);
        (Generic_param,"F","-",0,0);
        (Generic_param,"Fut","-",1,0);
        (Param,"test_selector","&str",0,0);
        (Param,"permission_profile","&PermissionProfile",1,0);
        (Param,"child_body","F",2,0);
        (Where_bound,"F","FnOnce() -> Fut + Send + 'static",0,3);
        (Where_bound,"Fut","Future<Output = ()> + Send + 'static",1,3);
        (Return_value,"return","io::Result<Option<ExitStatus>>",3,2) ];

    (* exec/tests/suite/seatbelt.rs *)
    hs "exec/tests/suite/seatbelt.rs" "workspace_fixture" 122 false
      [ (Return_value,"return","(TempDir, AbsolutePathBuf)",0,0) ];

    (* exec/tests/suite/seatbelt.rs *)
    hs "exec/tests/suite/seatbelt.rs" "permission_profile" 133 false
      [ (Param,"workspace","&AbsolutePathBuf",0,0);
        (Param,"restricted_paths","Vec<(FileSystemPath, FileSystemAccessMode)>",1,1);
        (Return_value,"return","PermissionProfile",2,0) ];

    (* exec/tests/suite/seatbelt.rs *)
    hs "exec/tests/suite/seatbelt.rs" "denied_glob_profile" 154 false
      [ (Param,"workspace","&AbsolutePathBuf",0,0);
        (Param,"pattern","String",1,0);
        (Return_value,"return","PermissionProfile",2,0) ];

    (* exec/tests/suite/seatbelt.rs *)
    hs "exec/tests/suite/seatbelt.rs" "run_sandboxed_command" 164 true
      [ (Param,"command","Vec<String>",0,1);
        (Param,"workspace","&AbsolutePathBuf",1,0);
        (Param,"permission_profile","&PermissionProfile",2,0);
        (Return_value,"return","Output",3,0) ];

    (* exec/tests/suite/seatbelt.rs *)
    hs "exec/tests/suite/seatbelt.rs" "run_path_command" 184 true
      [ (Param,"executable","&str",0,0);
        (Param,"path","&AbsolutePathBuf",1,0);
        (Param,"workspace","&AbsolutePathBuf",2,0);
        (Param,"profile","&PermissionProfile",3,0);
        (Return_value,"return","Output",4,0) ];

    (* exec/tests/suite/seatbelt.rs *)
    hs "exec/tests/suite/seatbelt.rs" "assert_denied_read" 198 true
      [ (Param,"path","&AbsolutePathBuf",0,0);
        (Param,"workspace","&AbsolutePathBuf",1,0);
        (Param,"profile","&PermissionProfile",2,0);
        (Return_unit,"return","()",3,0) ];

    (* exec/tests/suite/seatbelt.rs *)
    hs "exec/tests/suite/seatbelt.rs" "assert_file_contents" 212 false
      [ (Param,"path","&AbsolutePathBuf",0,0);
        (Param,"contents","&str",1,0);
        (Return_unit,"return","()",2,0) ];

    (* exec/tests/suite/seatbelt.rs *)
    hs "exec/tests/suite/seatbelt.rs" "run_shell_command" 216 true
      [ (Param,"script","&str",0,0);
        (Param,"path","&AbsolutePathBuf",1,0);
        (Param,"workspace","&AbsolutePathBuf",2,0);
        (Param,"profile","&PermissionProfile",3,0);
        (Return_value,"return","Output",4,0) ];

    (* exec/tests/suite/seatbelt.rs *)
    hs "exec/tests/suite/seatbelt.rs" "run_after_policy_applied" 236 true
      [ (Param,"operation","&str",0,0);
        (Param,"target","&AbsolutePathBuf",1,0);
        (Param,"extra_args","Vec<String>",2,1);
        (Param,"workspace","&AbsolutePathBuf",3,0);
        (Param,"profile","&PermissionProfile",4,0);
        (Param,"setup","impl FnOnce()",5,0);
        (Return_value,"return","Output",6,0) ];

    (* exec/tests/suite/server_error_exit.rs *)
    hs "exec/tests/suite/server_error_exit.rs" "command" 33 false
      [ (Receiver_ref,"self","&self",0,0);
        (Param,"test","&core_test_support::test_codex_exec::TestCodexExecBuilder",1,0);
        (Param,"server","&wiremock::MockServer",2,0);
        (Param,"writer","Stdio",3,0);
        (Return_value,"return","tokio::process::Command",4,0) ];

    (* exec/tests/suite/server_error_exit.rs *)
    hs "exec/tests/suite/server_error_exit.rs" "check_sigterm_cleanup" 102 true
      [ (Param,"pipe","BlockedPipe",0,0);
        (Return_value,"return","anyhow::Result<()>",1,1) ];

    (* exec/tests/suite/worktree.rs *)
    hs "exec/tests/suite/worktree.rs" "git" 24 false
      [ (Param,"cwd","&Path",0,0);
        (Param,"args","&[&str]",1,0);
        (Return_value,"return","anyhow::Result<()>",2,1) ];

    (* exec/tests/suite/worktree.rs *)
    hs "exec/tests/suite/worktree.rs" "started_thread" 43 false
      [ (Param,"output","Output",0,0);
        (Return_value,"return","anyhow::Result<String>",1,1) ];

  ]


let all_entries =
  List.concat_map (fun c -> c.hs_entries)
    live_helper_signature_cases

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
           c.hs_entries)
       live_helper_signature_cases)

let subject_count kind subject =
  List.length
    (List.filter
       (fun (k, s, _, _, _) -> k = kind && s = subject)
       all_entries)

let detail_count kind detail =
  List.length
    (List.filter
       (fun (k, _, d, _, _) -> k = kind && d = detail)
       all_entries)

let entries_of_async async_ =
  List.fold_left
    (fun acc c ->
      if c.hs_async = async_ then
        acc + List.length c.hs_entries
      else acc)
    0 live_helper_signature_cases

let domain_rows domain =
  List.length
    (List.filter
       (fun c -> domain_of_file c.hs_file = domain)
       live_helper_signature_cases)

let domain_entries domain =
  List.fold_left
    (fun acc c ->
      if domain_of_file c.hs_file = domain then
        acc + List.length c.hs_entries
      else acc)
    0 live_helper_signature_cases

let cases_with_entry_count n =
  List.length
    (List.filter
       (fun c -> List.length c.hs_entries = n)
       live_helper_signature_cases)

let param_entries =
  List.filter
    (fun (k, _, _, _, _) -> k = Param || k = Param_mut)
    all_entries

let return_entries =
  List.filter
    (fun (k, _, _, _, _) ->
      k = Return_unit || k = Return_value)
    all_entries

let starts_with prefix s =
  String.length s >= String.length prefix
  && String.sub s 0 (String.length prefix) = prefix

let contains hay needle =
  let n = String.length needle and h = String.length hay in
  let rec go i =
    i + n <= h && (String.sub hay i n = needle || go (i + 1))
  in
  n = 0 || go 0

let live_helper_signature_goldens_check () =
  [
    ( "141 helper rows, 55 async, row set equals \
       round-79 usage rows",
      List.length live_helper_signature_cases = 141
      && List.length
           (List.filter (fun c -> c.hs_async)
              live_helper_signature_cases)
         = 55
      && List.for_all2
           (fun c d ->
             let open
               Codex_cli_live_test_helper_usage_surface
             in
             c.hs_file = d.hu_file
             && c.hs_name = d.hu_name
             && c.hs_line = d.hu_line
             && c.hs_async = d.hu_async)
           live_helper_signature_cases
           Codex_cli_live_test_helper_usage_surface
           .live_helper_usage_cases );
    ( "382 entries, every signature slot and carrier \
       count",
      List.length all_entries = 382
      && kind_count Param = 199
      && kind_cases Param = 105
      && kind_count Param_mut = 2
      && kind_cases Param_mut = 1
      && kind_count Receiver_ref = 16
      && kind_count Receiver_mut_ref = 4
      && kind_count Receiver_mut_value = 1
      && kind_count Return_value = 128
      && kind_count Return_unit = 13
      && kind_count Visibility_pub = 3
      && kind_count Visibility_pub_super = 8
      && kind_count Generic_param = 5
      && kind_cases Generic_param = 4
      && kind_count Where_bound = 3
      && kind_cases Where_bound = 2 );
    ( "async 185 entries, sync 197",
      entries_of_async true = 185
      && entries_of_async false = 197 );
    ( "domains integration 239/95 exec 102/32 doctor \
       8/5 support 33/9",
      domain_entries Integration_helper = 239
      && domain_rows Integration_helper = 95
      && domain_entries Exec_helper = 102
      && domain_rows Exec_helper = 32
      && domain_entries Doctor_helper = 8
      && domain_rows Doctor_helper = 5
      && domain_entries Support_helper = 33
      && domain_rows Support_helper = 9 );
    ( "201 named parameters, 98 names, 62 types, \
       reference and owned split",
      List.length param_entries = 201
      && distinct
           (List.map (fun (_, s, _, _, _) -> s)
              param_entries)
         = 98
      && distinct
           (List.map (fun (_, _, d, _, _) -> d)
              param_entries)
         = 62
      && subject_count Param "codex_home" = 23
      && subject_count Param "args" = 11
      && detail_count Param "&Path" = 44
      && detail_count Param "&str" = 36
      && detail_count Param "&[&str]" = 15
      && detail_count Param "&AbsolutePathBuf" = 15
      && List.length
           (List.filter
              (fun (_, _, d, _, _) -> starts_with "&" d)
              param_entries)
         = 149
      && List.length
           (List.filter
              (fun (_, _, d, _, _) ->
                starts_with "&mut" d)
              param_entries)
         = 7
      && List.length
           (List.filter
              (fun (_, _, d, _, _) -> contains d "impl ")
              param_entries)
         = 5 );
    ( "141 returns, 51 types, Result family 102",
      List.length return_entries = 141
      && distinct
           (List.map (fun (_, _, d, _, _) -> d)
              return_entries)
         = 51
      && detail_count Return_value "Result<()>" = 24
      && detail_count Return_value
           "Result<assert_cmd::Command>"
         = 16
      && detail_count Return_value "Result<Value>" = 7
      && detail_count Return_unit "()" = 13
      && List.length
           (List.filter
              (fun (_, _, d, _, _) ->
                contains d "Result<")
              return_entries)
         = 102 );
    ( "entries per helper distribution, widest nine",
      cases_with_entry_count 1 = 23
      && cases_with_entry_count 2 = 54
      && cases_with_entry_count 3 = 37
      && cases_with_entry_count 4 = 10
      && cases_with_entry_count 5 = 10
      && cases_with_entry_count 6 = 3
      && cases_with_entry_count 7 = 1
      && cases_with_entry_count 8 = 2
      && cases_with_entry_count 9 = 1 );
    ( "angle depth profile parameters and returns",
      List.length
        (List.filter (fun (_, _, _, _, d) -> d = 0)
           param_entries)
      = 179
      && List.length
           (List.filter (fun (_, _, _, _, d) -> d = 1)
              param_entries)
         = 21
      && List.length
           (List.filter (fun (_, _, _, _, d) -> d = 2)
              param_entries)
         = 1
      && List.length
           (List.filter (fun (_, _, _, _, d) -> d = 0)
              return_entries)
         = 33
      && List.length
           (List.filter (fun (_, _, _, _, d) -> d = 1)
              return_entries)
         = 100
      && List.length
           (List.filter (fun (_, _, _, _, d) -> d = 2)
              return_entries)
         = 8 );
  ]
