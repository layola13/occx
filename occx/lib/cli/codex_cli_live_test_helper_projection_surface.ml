(* Cli completeness deepening round 41: live-test
   helper-body projection surface
   (2026-12-25; upstream 52baeae).

   Remaining untranscribed cli surface was 0; rounds
   20/22/24/26-40 transcribed the helper definitions,
   imports, attributes and helper-body async/time,
   filesystem, JSON, network, environment/
   configuration, process-launch, assertion/failure,
   text, collection/iterator, conversion/ownership,
   control-flow, macro-invocation, scalar-literal,
   binding and value-operator surfaces, but no round
   extracted the projections the 141 helper fns
   themselves spell -- the output.status/stderr/
   stdout reads every scenario asserts on, the
   self.home/self.server fixture state, and the
   string-key indexing into JSON responses and
   metric payloads, each previously counted only as
   the receiver or argument of its own round's
   taxonomy.  This module transcribes that surface
   1:1 per helper, in body order, over all 67
   live-test .rs files (string/comment/raw-string
   aware, nested fn bodies excluded from their
   parent and counted in their own row, closure
   bodies included; the fn census reconciles
   exactly 565 = 424 cases + 141 helpers, the
   (file, name, line) row set and order equal the
   round-20 Helper_fn set and the round-40 rows
   exactly with async agreement): 331 entries in
   61 helpers, the other 80 projecting nothing
   in-body.  Async-led: 32 of 55 async helpers
   carry entries (217) against 29 of 86 sync
   (114).  Domains integration 269 entries in 40
   helpers, exec 36/10, support 16/8, doctor 10/3;
   39 files define helpers, 24 carry entries; max
   61 in worktree_start_and_fork, then
   packaged_daemon_launch 23 -- the two hold 84 of
   the 331.  The subject is the projected member
   (field name, tuple index, or index-key form:
   literal for a string key, literal:<n> for a
   numeric key, ident:<name>, range:<form>; string
   key values are never copied), the detail is
   receiver:<terminal> (the receiver expression's
   terminal identifier, call name for a call/try
   receiver, base[..] for an indexed receiver,
   paren for a parenthesised receiver), the int
   is the brace depth of the projection inside
   the helper body (0 at body top level; struct
   and json! braces count, so it is syntactic
   nesting, not block nesting alone).

   - Named_field 198 in 53 helpers, 37 distinct
     fields on 28 distinct receivers: status 39
     (receiver:output 27, probe 4, and eight
     lifecycle-result singletons), stderr 30 and
     stdout 22 (output 17/14 -- the process-output
     triple is 91 of the 198), home 16 (self 11,
     daemon 4, fixture 1), server 10 (self 7,
     fixture 3), url/body/issuer 7 each (request
     url 5 + body 6 is the captured-request pair;
     issuer is fixture 4 + self 3), codex 5,
     config_toml/codex_home/exit_rx/session 4
     each, then a 3/2/1 tail (stdout_rx,
     authorization_url; cli_auth_credentials_
     store, chatgpt_base_url, user_config,
     caller_home, web_search_mode on receiver:
     build, program, workspace, child, transcript,
     stdin, entries; unmanaged, mcp_url, thread,
     id, root, path, marker, arg0, args, cwd,
     env).  Receivers: output 58, self 41,
     fixture/request/spawned 11 each, daemon 7,
     child/probe 6, command 5, result/
     bootstrap_config/config_toml 4; the one
     indexed receiver is tokens[..].body and the
     one call receiver get_output().stdout.
     No field is ever projected through a deref
     or a parenthesised receiver.
   - Tuple_field 10 in 3 helpers, every one
     self.0 (feed 8, the two drop impls 1 each):
     no .1 or higher tuple index anywhere, and
     the six method calls chained on self.0
     (output/push/clear/remove) are method calls,
     not projections.
   - Index 123 in 16 helpers, 45 distinct
     receivers: literal 109 -- string-key JSON
     projection is the spine (metric 8, request
     7, body/point/attribute 6, tool/params/
     event 5, output/metric[..] 4), literal:0 6
     and literal:1 4 (fds/sfds socket pairs,
     tokens[0], update_point[0]), ident:kind 1
     (metric[kind], the only variable key),
     range 3 (output[end..], buf[..recvd],
     msg[..], the only slices).  18 indexes
     chain on an indexed receiver (metric[..] 4,
     request[..]/attribute[..] 3, settings[..]
     2, six singletons incl. the two triple
     chains initialize[..][..] and
     update[..][..]); 4 index a try receiver
     (lifecycle 2, next_event 1, paren 1, the
     from_slice::<Value>(..)? projection).  No
     index key is an expression, a tuple or a
     negative literal.
   - Shapes: 45 distinct subjects, 71 distinct
     details; subject literal 109 the mode, then
     status 39, stderr 30, stdout 22, home 16;
     detail receiver:output 63, receiver:self
     51, receiver:request 18.  Depth 0 holds
     181 entries, depth >= 4 holds 29, max
     depth 8.  Kinds per helper: 50 carry one
     kind, 11 two, none all three; the 11
     two-kind helpers are exactly the Named_field
     + Index overlap, Tuple_field never mixes.
     Doctor projects only named fields (10),
     support almost only (15 named, 1 index),
     exec has no tuple field.
   - Outside the taxonomy, counted here: the
     2,541 dot tokens reconcile exactly as 198
     named fields + 10 tuple fields + 2,121
     method calls + 20 turbofish method calls
     (collect 18, parse 2) + 191 await + 1
     range dot ((0..count).map, not a .count
     field) + 0 float literals; the 308 [
     tokens reconcile as 123 indexes + 48 after
     ( (call-argument arrays) + 32 attribute
     #[ + 30 slice/array after & + 23 after :
     (types and json! values) + 21 macro vec![
     + 17 for-in array literals + 6 after = +
     5 after { + 2 &mut array repeats + 1
     let-else slice pattern ([before, after],
     round 39's array binding).  None is a
     projection and none is spelled as an entry
     here.

   Recheck of rounds 26/28/32/37/39/40 against
   this extractor (registered, earlier rounds not
   rewritten): round 26's await 191 reproduces
   exactly outside the taxonomy and its async
   split as 32 of 55 async helpers projecting;
   round 28's JSON surface is the literal-key
   index spine (109) plus the named request/body
   fields, its json! 39 staying macro surface
   (round 37); round 32's ? 580 includes the 10
   try receivers here (6 named-field, 4 index);
   round 39's let-else [before, after] is the
   one slice-pattern bracket outside the index
   count; round 40's Range end rhs:open is
   output[end..] here, its deref assignment
   targets project nothing, and its subject
   command equalities read no field.  The
  漏登记 is the projection layer itself: 331
   field/index reads no round registered as a
   surface, in particular the 91 output-triple
   reads, 109 string-key JSON indexes, 18
   chained indexes and the self.0-only tuple
   surface.  No production deviation found this
   round (test-only surface, no production cli
   code touched).  Goldens cross-check the row
   set against the round-20 Helper_fn registry
   and the round-40 rows (exact set and order
   equality on file/name/line, async agreement),
   pin every aggregate and per-domain split, the
   subject/detail shapes, depths and overlaps.
   Nothing here runs a test; live replay of the
   424 stays with the differential loop.

   Reuse: ococ has no codex live-test surface;
   nothing carried verbatim per lion criterion, no
   link to ocaml_opencode_lib.  New-write share:
   100% (helper projection data is upstream
   semantics copied 1:1; field names, key forms,
   receiver terminals and counts only, no string
   key or fixture values). *)

type helper_projection_kind =
  | Named_field
  | Tuple_field
  | Index

type helper_projection_domain =
  | Doctor_helper
  | Integration_helper
  | Exec_helper
  | Support_helper

type live_helper_projection_case = {
  hp_file : string;
  hp_name : string;
  hp_line : int;
  hp_async : bool;
  hp_entries :
    (helper_projection_kind * string * string * int)
    list;
      (* kind, projected member/key form,
         receiver:<terminal>, brace depth, in body
         order *)
}

let hp file name line async_ entries =
  {
    hp_file = file;
    hp_name = name;
    hp_line = line;
    hp_async = async_;
    hp_entries = entries;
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

let live_helper_projection_cases =
  [


    (* cli/tests/app_server.rs *)
    hp "cli/tests/app_server.rs" "codex_command" 14 false
      [];

    (* cli/tests/app_server_daemon/package.rs *)
    hp "cli/tests/app_server_daemon/package.rs" "packaged_daemon_launch" 21 false
      [(Named_field, "home", "receiver:daemon", 0); (Named_field, "home", "receiver:daemon", 1);
        (Named_field, "codex", "receiver:daemon", 0); (Named_field, "home", "receiver:daemon", 0);
        (Named_field, "codex", "receiver:daemon", 0); (Named_field, "status", "receiver:result", 0);
        (Named_field, "stderr", "receiver:result", 0); (Named_field, "stderr", "receiver:result", 0);
        (Named_field, "stdout", "receiver:result", 0); (Named_field, "home", "receiver:daemon", 0);
        (Index, "literal", "receiver:output", 0); (Named_field, "codex", "receiver:daemon", 0);
        (Named_field, "status", "receiver:refused", 1); (Named_field, "stderr", "receiver:refused", 1);
        (Named_field, "status", "receiver:invalid", 1); (Named_field, "status", "receiver:replaced", 1);
        (Named_field, "stderr", "receiver:replaced", 1); (Named_field, "stdout", "receiver:replaced", 1);
        (Index, "literal", "receiver:output", 1); (Index, "literal", "receiver:output", 1);
        (Index, "literal", "receiver:lifecycle", 1); (Index, "literal", "receiver:lifecycle", 1);
        (Index, "literal", "receiver:output", 1)];

    (* cli/tests/app_server_daemon/support.rs *)
    hp "cli/tests/app_server_daemon/support.rs" "new" 24 false
      [(Named_field, "status", "receiver:output", 1)];
    hp "cli/tests/app_server_daemon/support.rs" "command" 75 false
      [(Named_field, "codex", "receiver:self", 0); (Named_field, "home", "receiver:self", 0)];
    hp "cli/tests/app_server_daemon/support.rs" "lifecycle" 81 false
      [(Named_field, "status", "receiver:output", 0); (Named_field, "stderr", "receiver:output", 0);
        (Named_field, "stdout", "receiver:output", 0)];
    hp "cli/tests/app_server_daemon/support.rs" "pid" 94 false
      [(Named_field, "home", "receiver:self", 0); (Index, "literal", "receiver:paren", 0)];
    hp "cli/tests/app_server_daemon/support.rs" "drop" 104 false
      [(Named_field, "unmanaged", "receiver:self", 0)];
    hp "cli/tests/app_server_daemon/support.rs" "signal" 116 false
      [];
    hp "cli/tests/app_server_daemon/support.rs" "wait_for_exit" 126 false
      [(Named_field, "stdout", "receiver:output", 1); (Named_field, "status", "receiver:output", 1)];

    (* cli/tests/app_server_daemon_windows.rs *)
    hp "cli/tests/app_server_daemon_windows.rs" "drop" 56 false
      [(Tuple_field, "0", "receiver:self", 0)];

    (* cli/tests/cloud_config.rs *)
    hp "cli/tests/cloud_config.rs" "for_backend" 59 true
      [(Named_field, "config_toml", "receiver:bootstrap_config", 0);
        (Named_field, "cli_auth_credentials_store", "receiver:config_toml", 0);
        (Named_field, "config_toml", "receiver:bootstrap_config", 0);
        (Named_field, "chatgpt_base_url", "receiver:config_toml", 0)];
    hp "cli/tests/cloud_config.rs" "new" 105 true
      [(Named_field, "mcp_url", "receiver:fixture", 0); (Named_field, "server", "receiver:fixture", 0)];
    hp "cli/tests/cloud_config.rs" "command" 142 false
      [(Named_field, "codex_home", "receiver:self", 0); (Named_field, "codex_home", "receiver:self", 0)];
    hp "cli/tests/cloud_config.rs" "output" 160 true
      [(Named_field, "status", "receiver:output", 0); (Named_field, "status", "receiver:output", 0);
        (Named_field, "stdout", "receiver:output", 0); (Named_field, "stderr", "receiver:output", 0)];
    hp "cli/tests/cloud_config.rs" "assert_user_config_unchanged" 173 false
      [(Named_field, "codex_home", "receiver:self", 0); (Named_field, "user_config", "receiver:self", 0)];
    hp "cli/tests/cloud_config.rs" "mock_startup_bundle" 475 true
      [];
    hp "cli/tests/cloud_config.rs" "successful_json" 535 true
      [(Named_field, "status", "receiver:output", 0); (Named_field, "stdout", "receiver:output", 0)];
    hp "cli/tests/cloud_config.rs" "check_registration" 764 true
      [(Named_field, "server", "receiver:fixture", 0); (Named_field, "codex_home", "receiver:fixture", 0);
        (Named_field, "user_config", "receiver:fixture", 0); (Named_field, "stderr", "receiver:output", 0);
        (Named_field, "status", "receiver:output", 0); (Named_field, "url", "receiver:request", 0)];

    (* cli/tests/common/remote_exec.rs *)
    hp "cli/tests/common/remote_exec.rs" "start" 38 true
      [(Named_field, "thread", "receiver:started", 0); (Named_field, "id", "receiver:thread", 0)];
    hp "cli/tests/common/remote_exec.rs" "caller_command" 109 false
      [(Named_field, "codex", "receiver:self", 0); (Named_field, "caller_home", "receiver:self", 0);
        (Named_field, "caller_home", "receiver:self", 0)];

    (* cli/tests/daemon_startup.rs *)
    hp "cli/tests/daemon_startup.rs" "check_terminal_resume_procfs" 16 false
      [];
    hp "cli/tests/daemon_startup.rs" "daemon_startup" 241 true
      [(Named_field, "status", "receiver:output", 0); (Named_field, "status", "receiver:started", 2);
        (Named_field, "stderr", "receiver:started", 2); (Named_field, "exit_rx", "receiver:spawned", 1);
        (Named_field, "session", "receiver:spawned", 1); (Named_field, "stdout_rx", "receiver:spawned", 1);
        (Index, "range:end..", "receiver:output", 3); (Index, "literal", "receiver:settings", 6);
        (Index, "literal", "receiver:settings[..]", 6); (Index, "literal", "receiver:settings", 6);
        (Index, "literal", "receiver:settings[..]", 6); (Named_field, "status", "receiver:restarted", 5);
        (Named_field, "stderr", "receiver:restarted", 5); (Index, "literal", "receiver:settings", 7);
        (Named_field, "web_search_mode", "receiver:build", 1); (Index, "literal", "receiver:body", 2);
        (Index, "literal", "receiver:tool", 2); (Index, "literal", "receiver:tool", 2);
        (Named_field, "status", "receiver:stopped", 0); (Named_field, "stderr", "receiver:stopped", 0)];

    (* cli/tests/debug_clear_memories.rs *)
    hp "cli/tests/debug_clear_memories.rs" "codex_command" 9 false
      [];

    (* cli/tests/debug_models.rs *)
    hp "cli/tests/debug_models.rs" "codex_command" 6 false
      [];

    (* cli/tests/doctor_enterprise_network.rs *)
    hp "cli/tests/doctor_enterprise_network.rs" "local_provider" 24 true
      [];
    hp "cli/tests/doctor_enterprise_network.rs" "local_command" 46 false
      [];
    hp "cli/tests/doctor_enterprise_network.rs" "doctor_report" 454 false
      [(Named_field, "stdout", "receiver:output", 0)];

    (* cli/tests/doctor_path_safety.rs *)
    hp "cli/tests/doctor_path_safety.rs" "new" 36 false
      [(Named_field, "status", "receiver:output", 1)];
    hp "cli/tests/doctor_path_safety.rs" "command" 118 false
      [(Named_field, "program", "receiver:self", 0); (Named_field, "workspace", "receiver:self", 0);
        (Named_field, "home", "receiver:self", 0); (Named_field, "root", "receiver:self", 0);
        (Named_field, "path", "receiver:self", 0); (Named_field, "marker", "receiver:self", 0);
        (Named_field, "workspace", "receiver:self", 0); (Named_field, "home", "receiver:self", 0)];

    (* cli/tests/exec_server.rs *)
    hp "cli/tests/exec_server.rs" "codex_command" 64 false
      [];
    hp "cli/tests/exec_server.rs" "assert_pat_registry_reload" 219 true
      [(Named_field, "status", "receiver:output", 0); (Named_field, "stderr", "receiver:output", 0);
        (Named_field, "status", "receiver:output", 0)];
    hp "cli/tests/exec_server.rs" "accept_parent_lifetime_websocket" 1041 true
      [];
    hp "cli/tests/exec_server.rs" "registered_parent_lifetime_executor_public_key" 1054 true
      [(Named_field, "url", "receiver:request", 0); (Named_field, "body", "receiver:request", 0);
        (Index, "literal", "receiver:body", 0)];
    hp "cli/tests/exec_server.rs" "proxy_parent_lifetime_relay" 1069 true
      [];
    hp "cli/tests/exec_server.rs" "send_json_line" 1241 true
      [];
    hp "cli/tests/exec_server.rs" "wait_for_response" 1300 true
      [(Index, "literal", "receiver:message", 1)];
    hp "cli/tests/exec_server.rs" "assert_metric_point" 1320 false
      [(Index, "literal", "receiver:payload", 0); (Index, "literal", "receiver:resource", 0);
        (Index, "literal", "receiver:scope", 0); (Index, "literal", "receiver:metric", 0);
        (Index, "ident:kind", "receiver:metric", 1); (Index, "literal", "receiver:metric[..]", 1);
        (Index, "literal", "receiver:point", 1); (Index, "literal", "receiver:actual", 3);
        (Index, "literal", "receiver:actual", 3); (Index, "literal", "receiver:actual[..]", 3);
        (Index, "literal", "receiver:point", 1); (Index, "literal", "receiver:point", 1)];

    (* cli/tests/features.rs *)
    hp "cli/tests/features.rs" "codex_command" 22 false
      [];

    (* cli/tests/login.rs *)
    hp "cli/tests/login.rs" "codex_command" 33 false
      [];
    hp "cli/tests/login.rs" "workload_identity_command" 39 false
      [];
    hp "cli/tests/login.rs" "write_file_auth_config" 51 false
      [];
    hp "cli/tests/login.rs" "read_auth_json" 59 false
      [];

    (* cli/tests/marketplace_add.rs *)
    hp "cli/tests/marketplace_add.rs" "codex_command" 11 false
      [];
    hp "cli/tests/marketplace_add.rs" "write_marketplace_source" 17 false
      [];

    (* cli/tests/marketplace_remove.rs *)
    hp "cli/tests/marketplace_remove.rs" "codex_command" 12 false
      [];
    hp "cli/tests/marketplace_remove.rs" "configured_marketplace_update" 18 false
      [];
    hp "cli/tests/marketplace_remove.rs" "write_installed_marketplace" 27 false
      [];

    (* cli/tests/marketplace_upgrade.rs *)
    hp "cli/tests/marketplace_upgrade.rs" "codex_command" 10 false
      [];

    (* cli/tests/mcp_add_remove.rs *)
    hp "cli/tests/mcp_add_remove.rs" "codex_command" 17 false
      [];

    (* cli/tests/mcp_list.rs *)
    hp "cli/tests/mcp_list.rs" "codex_command" 32 false
      [];
    hp "cli/tests/mcp_list.rs" "configure_http_oauth_server" 38 true
      [];

    (* cli/tests/mcp_login.rs *)
    hp "cli/tests/mcp_login.rs" "new" 41 true
      [];
    hp "cli/tests/mcp_login.rs" "with_scopes" 45 true
      [];
    hp "cli/tests/mcp_login.rs" "mount_oauth" 75 true
      [(Named_field, "issuer", "receiver:self", 1); (Named_field, "server", "receiver:self", 1);
        (Named_field, "server", "receiver:self", 1); (Named_field, "server", "receiver:self", 0);
        (Named_field, "body", "receiver:request", 1); (Named_field, "server", "receiver:self", 0)];
    hp "cli/tests/mcp_login.rs" "mount_resource_metadata" 112 true
      [(Named_field, "server", "receiver:self", 0); (Named_field, "server", "receiver:self", 0);
        (Named_field, "issuer", "receiver:self", 1); (Named_field, "issuer", "receiver:self", 1);
        (Named_field, "server", "receiver:self", 0)];
    hp "cli/tests/mcp_login.rs" "start" 136 true
      [(Named_field, "home", "receiver:self", 0); (Named_field, "home", "receiver:self", 0);
        (Named_field, "stdout", "receiver:child", 0); (Named_field, "stderr", "receiver:child", 2)];
    hp "cli/tests/mcp_login.rs" "read_authorization_url" 173 true
      [];
    hp "cli/tests/mcp_login.rs" "callback" 201 false
      [(Named_field, "authorization_url", "receiver:self", 0); (Index, "literal", "receiver:params", 0);
        (Index, "literal", "receiver:params", 0)];
    hp "cli/tests/mcp_login.rs" "finish" 212 true
      [(Named_field, "child", "receiver:self", 1); (Named_field, "stdout", "receiver:self", 1);
        (Named_field, "transcript", "receiver:self", 1); (Named_field, "stdout", "receiver:output", 0);
        (Named_field, "transcript", "receiver:self", 0)];
    hp "cli/tests/mcp_login.rs" "assert_no_browser_exchanges_pasted_callback_and_saves_credentials" 332 true
      [(Named_field, "authorization_url", "receiver:login", 0);
        (Named_field, "authorization_url", "receiver:login", 0); (Named_field, "issuer", "receiver:fixture", 0);
        (Named_field, "child", "receiver:login", 0); (Named_field, "stdin", "receiver:child", 0);
        (Named_field, "status", "receiver:output", 0); (Named_field, "stderr", "receiver:output", 0);
        (Named_field, "stdout", "receiver:output", 0); (Named_field, "stderr", "receiver:output", 0);
        (Named_field, "server", "receiver:fixture", 0); (Named_field, "url", "receiver:r", 0);
        (Index, "literal:0", "receiver:tokens", 0); (Named_field, "body", "receiver:tokens[..]", 0);
        (Index, "literal", "receiver:params", 0); (Index, "literal", "receiver:params", 0);
        (Index, "literal", "receiver:params", 0); (Named_field, "issuer", "receiver:fixture", 0);
        (Named_field, "home", "receiver:fixture", 0); (Named_field, "issuer", "receiver:fixture", 1);
        (Named_field, "issuer", "receiver:fixture", 1)];

    (* cli/tests/plugin_cli.rs *)
    hp "cli/tests/plugin_cli.rs" "marketplace_list_row" 38 false
      [];
    hp "cli/tests/plugin_cli.rs" "codex_command" 46 false
      [];
    hp "cli/tests/plugin_cli.rs" "codex_command_in" 53 false
      [];
    hp "cli/tests/plugin_cli.rs" "configured_local_marketplace" 59 false
      [];
    hp "cli/tests/plugin_cli.rs" "write_plugins_enabled_config" 68 false
      [];
    hp "cli/tests/plugin_cli.rs" "write_marketplace_source_with_manifest" 78 false
      [];
    hp "cli/tests/plugin_cli.rs" "write_marketplace_source" 99 false
      [];
    hp "cli/tests/plugin_cli.rs" "write_marketplace_source_with_explicit_empty_products" 117 false
      [];
    hp "cli/tests/plugin_cli.rs" "setup_local_marketplace" 138 false
      [];
    hp "cli/tests/plugin_cli.rs" "setup_unconfigured_local_marketplace" 152 false
      [];
    hp "cli/tests/plugin_cli.rs" "setup_local_marketplace_with_explicit_empty_products" 160 false
      [];
    hp "cli/tests/plugin_cli.rs" "setup_configured_marketplace_without_manifest" 174 false
      [];
    hp "cli/tests/plugin_cli.rs" "setup_configured_marketplace_with_malformed_manifest" 187 false
      [];
    hp "cli/tests/plugin_cli.rs" "setup_local_marketplace_with_implicit_system_roots" 209 false
      [];
    hp "cli/tests/plugin_cli.rs" "setup_custom_marketplace_under_implicit_system_root" 244 false
      [];
    hp "cli/tests/plugin_cli.rs" "remove_installed_plugin_config" 264 false
      [];
    hp "cli/tests/plugin_cli.rs" "setup_configured_local_marketplace_with_missing_source" 288 false
      [];
    hp "cli/tests/plugin_cli.rs" "setup_configured_local_marketplace_with_invalid_name" 302 false
      [];
    hp "cli/tests/plugin_cli.rs" "assert_configured_marketplace_snapshot_failure" 317 false
      [];
    hp "cli/tests/plugin_cli.rs" "assert_marketplace_failure" 332 false
      [];
    hp "cli/tests/plugin_cli.rs" "assert_plugin_list_succeeds_when_stdout_closes_early" 654 true
      [(Named_field, "stdout", "receiver:get_output", 0); (Named_field, "stdout", "receiver:child", 0);
        (Named_field, "status", "receiver:output", 0); (Named_field, "status", "receiver:output", 0);
        (Named_field, "stderr", "receiver:output", 0); (Named_field, "stderr", "receiver:output", 0)];
    hp "cli/tests/plugin_cli.rs" "sample_remote_plugin_bundle" 1194 false
      [];
    hp "cli/tests/plugin_cli.rs" "new" 1222 true
      [];
    hp "cli/tests/plugin_cli.rs" "write_local_curated_marketplace" 1262 false
      [(Named_field, "home", "receiver:self", 0); (Named_field, "home", "receiver:self", 0);
        (Index, "literal", "receiver:manifest", 0)];
    hp "cli/tests/plugin_cli.rs" "run" 1295 true
      [(Named_field, "home", "receiver:self", 0); (Named_field, "home", "receiver:self", 0);
        (Named_field, "home", "receiver:self", 0)];
    hp "cli/tests/plugin_cli.rs" "success" 1309 true
      [(Named_field, "status", "receiver:output", 0); (Named_field, "stderr", "receiver:output", 0);
        (Named_field, "stdout", "receiver:output", 0)];
    hp "cli/tests/plugin_cli.rs" "expected_remote_installation" 1320 false
      [];

    (* cli/tests/queue.rs *)
    hp "cli/tests/queue.rs" "socket_test_home" 31 false
      [];
    hp "cli/tests/queue.rs" "respond_to_queue_request" 40 true
      [(Index, "literal", "receiver:initialize", 0); (Index, "literal", "receiver:initialize", 0);
        (Index, "literal", "receiver:initialize[..]", 0); (Index, "literal", "receiver:initialize[..][..]", 0);
        (Index, "literal", "receiver:initialize", 1); (Index, "literal", "receiver:initialized", 0);
        (Index, "literal", "receiver:request", 0); (Index, "literal", "receiver:request", 0);
        (Index, "literal", "receiver:request[..]", 0); (Index, "literal", "receiver:request", 2);
        (Index, "literal", "receiver:request", 4); (Index, "literal", "receiver:request[..]", 4);
        (Index, "literal", "receiver:request", 4); (Index, "literal", "receiver:request[..]", 4);
        (Index, "literal", "receiver:request", 2); (Index, "literal", "receiver:request", 2);
        (Index, "literal", "receiver:rpc", 2); (Index, "literal", "receiver:rpc", 2);
        (Index, "literal", "receiver:rpc[..]", 2); (Index, "literal", "receiver:reply", 2);
        (Index, "literal", "receiver:rpc", 2)];
    hp "cli/tests/queue.rs" "run_remote_queue_command" 225 true
      [(Named_field, "stderr", "receiver:output", 0)];
    hp "cli/tests/queue.rs" "wait_for_socket" 273 true
      [];
    hp "cli/tests/queue.rs" "assert_queue_rejects_daemon_bypass" 991 true
      [(Named_field, "status", "receiver:output", 0); (Named_field, "stderr", "receiver:output", 0)];

    (* cli/tests/rollout_trace.rs *)
    hp "cli/tests/rollout_trace.rs" "reduce_with_recording_binary" 333 true
      [(Named_field, "status", "receiver:reduced", 0); (Named_field, "stderr", "receiver:reduced", 0)];

    (* cli/tests/sandbox_cloud_config.rs *)
    hp "cli/tests/sandbox_cloud_config.rs" "run_cloud_sandbox" 253 true
      [(Named_field, "status", "receiver:output", 0); (Named_field, "stdout", "receiver:output", 1)];
    hp "cli/tests/sandbox_cloud_config.rs" "run_cloud_sandbox_command" 271 true
      [(Named_field, "config_toml", "receiver:bootstrap_config", 0);
        (Named_field, "cli_auth_credentials_store", "receiver:config_toml", 0);
        (Named_field, "config_toml", "receiver:bootstrap_config", 0);
        (Named_field, "chatgpt_base_url", "receiver:config_toml", 0);
        (Named_field, "url", "receiver:request", 0); (Named_field, "stderr", "receiver:output", 0);
        (Named_field, "status", "receiver:output", 0); (Named_field, "status", "receiver:output", 0);
        (Named_field, "status", "receiver:output", 0); (Named_field, "stdout", "receiver:output", 0)];

    (* cli/tests/sandbox_network_proxy.rs *)
    hp "cli/tests/sandbox_network_proxy.rs" "sandbox_unavailable" 18 false
      [(Named_field, "stderr", "receiver:control", 1)];

    (* cli/tests/sandbox_tty.rs *)
    hp "cli/tests/sandbox_tty.rs" "run_probe" 93 true
      [];

    (* cli/tests/shared_sandbox_launcher.rs *)
    hp "cli/tests/shared_sandbox_launcher.rs" "sandbox_available" 29 false
      [(Named_field, "status", "receiver:probe", 0); (Named_field, "stderr", "receiver:probe", 0);
        (Named_field, "status", "receiver:probe", 0)];
    hp "cli/tests/shared_sandbox_launcher.rs" "sandbox_available" 46 false
      [(Named_field, "stderr", "receiver:probe", 0); (Named_field, "status", "receiver:probe", 0);
        (Named_field, "status", "receiver:probe", 0)];
    hp "cli/tests/shared_sandbox_launcher.rs" "spawn_launcher" 95 false
      [];
    hp "cli/tests/shared_sandbox_launcher.rs" "start_launcher" 111 true
      [(Named_field, "stdin", "receiver:child", 0); (Named_field, "stdout", "receiver:child", 0);
        (Index, "literal", "receiver:next_event", 0)];
    hp "cli/tests/shared_sandbox_launcher.rs" "next_event" 120 true
      [(Index, "literal", "receiver:event", 0)];
    hp "cli/tests/shared_sandbox_launcher.rs" "stop_launcher" 160 true
      [];

    (* cli/tests/update.rs *)
    hp "cli/tests/update.rs" "codex_command" 6 false
      [];

    (* cli/tests/worktree.rs *)
    hp "cli/tests/worktree.rs" "git" 20 false
      [(Named_field, "status", "receiver:output", 0); (Named_field, "stderr", "receiver:output", 0);
        (Named_field, "stdout", "receiver:output", 0)];
    hp "cli/tests/worktree.rs" "feed" 44 false
      [(Tuple_field, "0", "receiver:self", 1); (Tuple_field, "0", "receiver:self", 1);
        (Tuple_field, "0", "receiver:self", 2); (Tuple_field, "0", "receiver:self", 1);
        (Tuple_field, "0", "receiver:self", 2); (Tuple_field, "0", "receiver:self", 2);
        (Tuple_field, "0", "receiver:self", 2); (Tuple_field, "0", "receiver:self", 3)];
    hp "cli/tests/worktree.rs" "rejected_start" 77 true
      [(Named_field, "stdout_rx", "receiver:spawned", 0); (Named_field, "exit_rx", "receiver:spawned", 0);
        (Named_field, "session", "receiver:spawned", 5); (Named_field, "session", "receiver:spawned", 1)];
    hp "cli/tests/worktree.rs" "worktree_start_and_fork" 151 true
      [(Named_field, "status", "receiver:output", 0); (Named_field, "web_search_mode", "receiver:build", 0);
        (Named_field, "body", "receiver:request", 2); (Named_field, "body", "receiver:request", 3);
        (Named_field, "session", "receiver:spawned", 1); (Named_field, "stdout_rx", "receiver:spawned", 1);
        (Index, "literal", "receiver:body", 5); (Index, "literal", "receiver:item", 7);
        (Index, "literal", "receiver:item", 7); (Index, "literal", "receiver:part", 8);
        (Named_field, "exit_rx", "receiver:spawned", 2); (Index, "literal", "receiver:metadata", 3);
        (Index, "literal", "receiver:payload", 7); (Index, "literal", "receiver:resource", 7);
        (Index, "literal", "receiver:scope", 7); (Index, "literal", "receiver:metric", 7);
        (Index, "literal", "receiver:metric", 7); (Index, "literal", "receiver:metric[..]", 7);
        (Index, "literal", "receiver:point", 7); (Index, "literal", "receiver:attribute", 7);
        (Index, "literal", "receiver:attribute", 7); (Index, "literal", "receiver:attribute[..]", 7);
        (Named_field, "exit_rx", "receiver:spawned", 1); (Named_field, "url", "receiver:request", 1);
        (Named_field, "body", "receiver:request", 1); (Index, "literal", "receiver:payload", 2);
        (Index, "literal", "receiver:resource", 2); (Index, "literal", "receiver:scope", 2);
        (Index, "literal", "receiver:metric", 3); (Index, "literal", "receiver:update", 3);
        (Index, "literal", "receiver:update[..]", 3); (Index, "literal:0", "receiver:update[..][..]", 3);
        (Index, "literal", "receiver:update_point", 3); (Index, "literal", "receiver:metric", 2);
        (Index, "literal", "receiver:metric", 2); (Index, "literal", "receiver:metric[..]", 2);
        (Index, "literal", "receiver:point", 2); (Index, "literal", "receiver:point", 2);
        (Index, "literal", "receiver:attribute", 3); (Index, "literal", "receiver:attribute", 3);
        (Index, "literal", "receiver:attribute[..]", 3); (Index, "literal", "receiver:metric", 2);
        (Index, "literal", "receiver:metric", 2); (Index, "literal", "receiver:metric[..]", 2);
        (Index, "literal", "receiver:observation", 3); (Index, "literal", "receiver:observation", 3);
        (Index, "literal", "receiver:attribute", 4); (Index, "literal", "receiver:attribute", 4);
        (Index, "literal", "receiver:attribute[..]", 4); (Index, "literal", "receiver:observation_tags", 3);
        (Index, "literal", "receiver:metadata", 1); (Index, "literal", "receiver:body", 1);
        (Index, "literal", "receiver:item", 1); (Index, "literal", "receiver:part", 1);
        (Index, "literal", "receiver:body", 1); (Index, "literal", "receiver:body", 1);
        (Index, "literal", "receiver:tool", 1); (Index, "literal", "receiver:tool", 1);
        (Index, "literal", "receiver:tool", 1); (Named_field, "url", "receiver:request", 2);
        (Named_field, "url", "receiver:r", 2)];
    hp "cli/tests/worktree.rs" "drop" 279 false
      [(Tuple_field, "0", "receiver:self", 0)];

    (* exec/tests/event_processor_with_json_output.rs *)
    hp "exec/tests/event_processor_with_json_output.rs" "final_answer_events" 1596 false
      [];
    hp "exec/tests/event_processor_with_json_output.rs" "check_streamed_final_message" 1831 false
      [];

    (* exec/tests/suite/approval_policy.rs *)
    hp "exec/tests/suite/approval_policy.rs" "run_exec_with_config" 7 true
      [(Named_field, "status", "receiver:output", 0); (Named_field, "stderr", "receiver:output", 0)];
    hp "exec/tests/suite/approval_policy.rs" "run_exec_with_auto_review_config" 34 true
      [];

    (* exec/tests/suite/completion_backfill_tests.rs *)
    hp "exec/tests/suite/completion_backfill_tests.rs" "body_contains" 17 false
      [(Named_field, "body", "receiver:request", 0)];

    (* exec/tests/suite/daybreak.rs *)
    hp "exec/tests/suite/daybreak.rs" "started_thread" 9 false
      [(Named_field, "status", "receiver:output", 0); (Named_field, "stderr", "receiver:output", 0);
        (Named_field, "stdout", "receiver:output", 0); (Index, "literal", "receiver:event", 0);
        (Index, "literal", "receiver:event", 0)];
    hp "exec/tests/suite/daybreak.rs" "configured_daybreak_exec" 225 true
      [];

    (* exec/tests/suite/ephemeral.rs *)
    hp "exec/tests/suite/ephemeral.rs" "exec_sse_response" 10 false
      [];
    hp "exec/tests/suite/ephemeral.rs" "session_rollout_count" 18 false
      [];

    (* exec/tests/suite/resume.rs *)
    hp "exec/tests/suite/resume.rs" "find_session_file_containing_marker" 20 false
      [];
    hp "exec/tests/suite/resume.rs" "extract_conversation_id" 68 false
      [];
    hp "exec/tests/suite/resume.rs" "last_user_image_count" 80 false
      [];
    hp "exec/tests/suite/resume.rs" "exec_sse_response" 113 false
      [];
    hp "exec/tests/suite/resume.rs" "mount_exec_responses" 123 true
      [];

    (* exec/tests/suite/sandbox.rs *)
    hp "exec/tests/suite/sandbox.rs" "spawn_command_under_sandbox" 15 true
      [(Named_field, "program", "receiver:command", 0); (Named_field, "arg0", "receiver:command", 0);
        (Named_field, "args", "receiver:command", 0); (Named_field, "cwd", "receiver:command", 0);
        (Named_field, "env", "receiver:command", 0)];
    hp "exec/tests/suite/sandbox.rs" "linux_sandbox_test_env" 101 true
      [];
    hp "exec/tests/suite/sandbox.rs" "can_apply_linux_sandbox_policy" 124 true
      [];
    hp "exec/tests/suite/sandbox.rs" "unix_sock_body" 419 false
      [(Index, "literal:0", "receiver:fds", 1); (Index, "literal:1", "receiver:fds", 1);
        (Index, "range:..recvd", "receiver:buf", 1); (Index, "range:..", "receiver:msg", 1);
        (Index, "literal:0", "receiver:sfds", 1); (Index, "literal:1", "receiver:sfds", 1);
        (Index, "literal:0", "receiver:sfds", 1); (Index, "literal:1", "receiver:sfds", 1);
        (Index, "literal:0", "receiver:fds", 1); (Index, "literal:1", "receiver:fds", 1)];
    hp "exec/tests/suite/sandbox.rs" "run_code_under_sandbox" 505 true
      [];

    (* exec/tests/suite/seatbelt.rs *)
    hp "exec/tests/suite/seatbelt.rs" "workspace_fixture" 122 false
      [];
    hp "exec/tests/suite/seatbelt.rs" "permission_profile" 133 false
      [(Named_field, "entries", "receiver:file_system_policy", 0);
        (Named_field, "entries", "receiver:file_system_policy", 0)];
    hp "exec/tests/suite/seatbelt.rs" "denied_glob_profile" 154 false
      [];
    hp "exec/tests/suite/seatbelt.rs" "run_sandboxed_command" 164 true
      [];
    hp "exec/tests/suite/seatbelt.rs" "run_path_command" 184 true
      [];
    hp "exec/tests/suite/seatbelt.rs" "assert_denied_read" 198 true
      [(Named_field, "status", "receiver:output", 0); (Named_field, "stdout", "receiver:output", 0)];
    hp "exec/tests/suite/seatbelt.rs" "assert_file_contents" 212 false
      [];
    hp "exec/tests/suite/seatbelt.rs" "run_shell_command" 216 true
      [];
    hp "exec/tests/suite/seatbelt.rs" "run_after_policy_applied" 236 true
      [];

    (* exec/tests/suite/server_error_exit.rs *)
    hp "exec/tests/suite/server_error_exit.rs" "command" 33 false
      [];
    hp "exec/tests/suite/server_error_exit.rs" "check_sigterm_cleanup" 102 true
      [(Named_field, "stdout", "receiver:cli", 1); (Named_field, "stderr", "receiver:cli", 1)];

    (* exec/tests/suite/worktree.rs *)
    hp "exec/tests/suite/worktree.rs" "git" 24 false
      [(Named_field, "status", "receiver:output", 0); (Named_field, "stderr", "receiver:output", 0)];
    hp "exec/tests/suite/worktree.rs" "started_thread" 43 false
      [(Named_field, "status", "receiver:output", 0); (Named_field, "stderr", "receiver:output", 0);
        (Named_field, "stdout", "receiver:output", 0); (Index, "literal", "receiver:event", 0);
        (Index, "literal", "receiver:event", 0)];
  ]


let live_helper_projection_case_count =
  List.length live_helper_projection_cases

let key file name line =
  file ^ "\t" ^ name ^ "\t" ^ string_of_int line

let row_keys =
  List.sort String.compare
    (List.map
       (fun c -> key c.hp_file c.hp_name c.hp_line)
       live_helper_projection_cases)

let all_entries =
  List.concat_map (fun c -> c.hp_entries)
    live_helper_projection_cases

let kind_count kind =
  List.length
    (List.filter (fun (k, _, _, _) -> k = kind)
       all_entries)

let kind_cases kind =
  List.length
    (List.filter
       (fun c ->
         List.exists (fun (k, _, _, _) -> k = kind)
           c.hp_entries)
       live_helper_projection_cases)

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

let kind_detail_contains_count kind needle =
  List.length
    (List.filter
       (fun (k, _, d, _) ->
         k = kind && contains d needle)
       all_entries)

let kind_detail_count kind detail =
  List.length
    (List.filter
       (fun (k, _, d, _) -> k = kind && d = detail)
       all_entries)

let kind_subject_count kind subject =
  List.length
    (List.filter
       (fun (k, s, _, _) -> k = kind && s = subject)
       all_entries)

let subject_detail_count subject detail =
  List.length
    (List.filter
       (fun (_, s, d, _) -> s = subject && d = detail)
       all_entries)

let distinct strings =
  List.length (List.sort_uniq String.compare strings)

let kind_distinct_subjects kind =
  distinct
    (List.filter_map
       (fun (k, s, _, _) ->
         if k = kind then Some s else None)
       all_entries)

let kind_distinct_details kind =
  distinct
    (List.filter_map
       (fun (k, _, d, _) ->
         if k = kind then Some d else None)
       all_entries)

let cases_with_both kinds1 kinds2 =
  List.length
    (List.filter
       (fun c ->
         List.exists
           (fun (k, _, _, _) -> List.mem k kinds1)
           c.hp_entries
         && List.exists
              (fun (k, _, _, _) -> List.mem k kinds2)
              c.hp_entries)
       live_helper_projection_cases)

let domain_entries domain =
  List.fold_left
    (fun acc c ->
      acc
      + if domain_of_file c.hp_file = domain then
          List.length c.hp_entries
        else 0)
    0 live_helper_projection_cases

let domain_kind_count domain kind =
  List.fold_left
    (fun acc c ->
      acc
      + if domain_of_file c.hp_file = domain then
          List.length
            (List.filter
               (fun (k, _, _, _) -> k = kind)
               c.hp_entries)
        else 0)
    0 live_helper_projection_cases

let domain_cases domain =
  List.length
    (List.filter
       (fun c ->
         domain_of_file c.hp_file = domain
         && c.hp_entries <> [])
       live_helper_projection_cases)

let domain_rows domain =
  List.length
    (List.filter
       (fun c -> domain_of_file c.hp_file = domain)
       live_helper_projection_cases)

let cases_with_kind_count n =
  List.length
    (List.filter
       (fun c ->
         c.hp_entries <> []
         && List.length
              (List.sort_uniq compare
                 (List.map (fun (k, _, _, _) -> k)
                    c.hp_entries))
            = n)
       live_helper_projection_cases)

let live_helper_projection_goldens_check () =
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
  let round40_keys =
    List.sort String.compare
      (List.map
         (fun c ->
           let open
             Codex_cli_live_test_helper_operator_surface
           in
           key c.ho_file c.ho_name c.ho_line)
         Codex_cli_live_test_helper_operator_surface
         .live_helper_operator_cases)
  in
  [
    ( "141 helper rows, set equals round-20 Helper_fn \
       registry and round-40 rows",
      live_helper_projection_case_count = 141
      && row_keys = registry_keys
      && row_keys = round40_keys );
    ( "row order and async flags agree with round 40, \
       55 async",
      List.length
        (List.filter (fun c -> c.hp_async)
           live_helper_projection_cases)
      = 55
      && List.for_all2
           (fun c d ->
             let open
               Codex_cli_live_test_helper_operator_surface
             in
             c.hp_file = d.ho_file && c.hp_name = d.ho_name
             && c.hp_line = d.ho_line
             && c.hp_async = d.ho_async)
           live_helper_projection_cases
           Codex_cli_live_test_helper_operator_surface
           .live_helper_operator_cases );
    ( "331 entries in 61 helpers, 80 without",
      List.length all_entries = 331
      && List.length
           (List.filter
              (fun c -> c.hp_entries <> [])
              live_helper_projection_cases)
         = 61
      && List.length
           (List.filter
              (fun c -> c.hp_entries = [])
              live_helper_projection_cases)
         = 80 );
    ( "async-led: 32 of 55 async (217), 29 of 86 sync \
       (114) carry entries",
      List.length
        (List.filter
           (fun c -> c.hp_async && c.hp_entries <> [])
           live_helper_projection_cases)
      = 32
      && List.length
           (List.filter
              (fun c ->
                (not c.hp_async) && c.hp_entries <> [])
              live_helper_projection_cases)
         = 29
      && List.fold_left
           (fun acc c ->
             acc
             + if c.hp_async then
                 List.length c.hp_entries
               else 0)
           0 live_helper_projection_cases
         = 217 );
    ( "269 integration, 36 exec, 16 support, 10 doctor \
       entries",
      domain_entries Integration_helper = 269
      && domain_entries Exec_helper = 36
      && domain_entries Support_helper = 16
      && domain_entries Doctor_helper = 10 );
    ( "95/32/9/5 rows, 40/10/8/3 helpers with entries \
       by domain",
      domain_rows Integration_helper = 95
      && domain_rows Exec_helper = 32
      && domain_rows Support_helper = 9
      && domain_rows Doctor_helper = 5
      && domain_cases Integration_helper = 40
      && domain_cases Exec_helper = 10
      && domain_cases Support_helper = 8
      && domain_cases Doctor_helper = 3 );
    ( "39 files define helpers, 24 carry entries",
      distinct
        (List.map (fun c -> c.hp_file)
           live_helper_projection_cases)
      = 39
      && distinct
           (List.filter_map
              (fun c ->
                if c.hp_entries <> [] then Some c.hp_file
                else None)
              live_helper_projection_cases)
         = 24 );
    ( "max 61 entries in one helper, two scenario \
       helpers hold 84",
      List.fold_left
        (fun acc c ->
          max acc (List.length c.hp_entries))
        0 live_helper_projection_cases
      = 61
      && List.fold_left
           (fun acc c ->
             acc
             + if
                 c.hp_name = "worktree_start_and_fork"
                 || c.hp_name = "packaged_daemon_launch"
               then List.length c.hp_entries
               else 0)
           0 live_helper_projection_cases
         = 84 );
    ( "Named_field 198 in 53, status 39, stderr 30, \
       stdout 22, home 16",
      kind_count Named_field = 198
      && kind_cases Named_field = 53
      && kind_subject_count Named_field "status" = 39
      && kind_subject_count Named_field "stderr" = 30
      && kind_subject_count Named_field "stdout" = 22
      && kind_subject_count Named_field "home" = 16 );
    ( "37 named fields on 28 receivers, output 58, \
       self 41",
      kind_distinct_subjects Named_field = 37
      && kind_distinct_details Named_field = 28
      && kind_detail_count Named_field "receiver:output"
         = 58
      && kind_detail_count Named_field "receiver:self"
         = 41 );
    ( "output triple: status 27, stderr 17, stdout 14 \
       on receiver:output",
      subject_detail_count "status" "receiver:output"
      = 27
      && subject_detail_count "stderr" "receiver:output"
         = 17
      && subject_detail_count "stdout" "receiver:output"
         = 14
      && detail_count "receiver:output" = 63 );
    ( "self state: home 11, server 7, codex_home 3",
      subject_detail_count "home" "receiver:self" = 11
      && subject_detail_count "server" "receiver:self"
         = 7
      && subject_detail_count "codex_home"
           "receiver:self"
         = 3
      && detail_count "receiver:self" = 51 );
    ( "Tuple_field 10 in 3, every one self.0",
      kind_count Tuple_field = 10
      && kind_cases Tuple_field = 3
      && kind_subject_count Tuple_field "0" = 10
      && kind_detail_count Tuple_field "receiver:self"
         = 10 );
    ( "Index 123 in 16, literal string keys 109",
      kind_count Index = 123
      && kind_cases Index = 16
      && kind_subject_count Index "literal" = 109
      && kind_distinct_details Index = 45 );
    ( "index keys: literal:0 6, literal:1 4, \
       ident:kind 1, range 3",
      kind_subject_count Index "literal:0" = 6
      && kind_subject_count Index "literal:1" = 4
      && kind_subject_count Index "ident:kind" = 1
      && kind_subject_count Index "range:end.." = 1
      && kind_subject_count Index "range:..recvd" = 1
      && kind_subject_count Index "range:.." = 1 );
    ( "index receivers metric 9, request 7, 18 chained \
       on an indexed receiver",
      kind_detail_count Index "receiver:metric" = 9
      && kind_detail_count Index "receiver:request" = 7
      && kind_detail_contains_count Index "[..]" = 18
      && detail_contains_count "[..]" = 19 );
    ( "try receivers: lifecycle 2, next_event and paren \
       1, build web_search_mode 2",
      kind_detail_count Index "receiver:lifecycle" = 2
      && kind_detail_count Index "receiver:next_event"
         = 1
      && kind_detail_count Index "receiver:paren" = 1
      && subject_detail_count "web_search_mode"
           "receiver:build"
         = 2 );
    ( "45 distinct subjects, 71 distinct details, \
       literal mode 109",
      distinct (List.map (fun (_, s, _, _) -> s)
                  all_entries)
      = 45
      && distinct (List.map (fun (_, _, d, _) -> d)
                      all_entries)
         = 71
      && subject_count "literal" = 109
      && subject_count "status" = 39 );
    ( "depth 0 holds 181, depth >= 4 holds 29, max \
       depth 8",
      List.length
        (List.filter (fun (_, _, _, d) -> d = 0)
           all_entries)
      = 181
      && List.length
           (List.filter (fun (_, _, _, d) -> d >= 4)
              all_entries)
         = 29
      && List.fold_left
           (fun acc (_, _, _, d) -> max acc d)
           0 all_entries
         = 8 );
    ( "kinds per helper: 50 one, 11 two, none three; \
       tuple never mixes",
      cases_with_kind_count 1 = 50
      && cases_with_kind_count 2 = 11
      && cases_with_kind_count 3 = 0
      && cases_with_both [ Named_field ] [ Index ] = 11
      && cases_with_both [ Tuple_field ] [ Named_field ]
         = 0
      && cases_with_both [ Tuple_field ] [ Index ] = 0 );
    ( "doctor named-only 10, support 15 named 1 index, \
       exec no tuple",
      domain_kind_count Doctor_helper Named_field = 10
      && domain_kind_count Doctor_helper Index = 0
      && domain_kind_count Support_helper Named_field
         = 15
      && domain_kind_count Support_helper Index = 1
      && domain_kind_count Exec_helper Tuple_field = 0
      && domain_kind_count Integration_helper Tuple_field
         = 10 );
  ]
