(* Cli completeness deepening round 76: live-test
   helper-body format-placeholder spine surface
   (2026-12-26; upstream 52baeae).

   Remaining untranscribed cli surface was 0; rounds
   20/22/24/26-75 transcribed the helper definitions,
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
   arithmetic/residual-glyph and string-literal
   surfaces, but no round registered the brace
   placeholders spelled inside those string literals:
   round 75 entered each of the 2,011 literals by form,
   seat and spelled length and round 54 only its
   escapes, while the {} / {name} / {:?} substitution
   points -- and the escaped and lone braces that must
   not substitute -- were never entered per helper.
   This module transcribes that surface 1:1 per
   helper, in body order, over all 67 live-test .rs
   files (string/comment/raw-string aware, nested fn
   interior excluded from its parent and counted in
   its own row, closure bodies included, attribute
   spans and signatures excluded; escape sequences
   inside plain/byte literals are skipped whole, so
   the braces of a unicode escape never count; a
   brace group counts as a placeholder only when it
   spells the format grammar -- empty, indexed or
   named argument with an optional valid format spec
   -- and every other brace is entered as escaped
   ({{ or }}) or lone; fn census reconciles exactly
   565 = 424 cases + 141 helpers, row set and order
   equal the round-20 Helper_fn set and the round-75
   rows with async agreement; extractor validated
   against known totals let 588, if 196, else 88,
   await 191, mut 123, self 57, Self 10, ? 580,
   == 126 and the round-75 literal census plain
   1,927 + byte 63 + raw 20 + raw-byte 1 = 2,011 with
   depths 862/388/397/160/61/93/14/22/14, all
   reproduced exactly): 249 entries in 60 helpers,
   the other 81 spelling no brace inside any string
   literal in-body; only 155 of the 2,011 literals
   carry an entry, at most 8 in one literal.
   Async-led: 32 of 55 async helpers carry 173
   entries against 28 of 86 sync carrying 76.
   Domains integration 212/42, exec 23/10, support
   11/6, doctor 3/2; 39 files define helpers, 27
   carry entries; max 51 in worktree_start_and_fork,
   then 45 in daemon_startup -- the two scenario
   helpers hold 96 of the 249.  The kind is the
   placeholder form, the subject the containing
   literal form, the detail spec:<format-spec feature
   class>, the first int the brace depth of the
   containing literal inside the helper body, the
   second int the spelled placeholder length
   (contents never copied).

   - Named_argument 107 in 37 helpers, every one in
     a plain literal: 91 bare, 13 debug-spec, and one
     each radix, align+width and zero-pad+width;
     spelled lengths 5 to 30, the widest placeholder
     in any helper body.
   - Empty_positional 82 in 34: 76 plain, 6 raw --
     the only placeholder kind seated in raw
     templates besides the lone braces.
   - Implicit_spec 6 in 4, every one the debug form
     spelled length 4; no Indexed_argument anywhere
     in a helper body, and no entry at all inside a
     byte literal.
   - Escaped_open 5 and Escaped_close 8, in 2
     helpers each (the TOML inline-table escapes of
     the two scenario helpers); Lone_open 24 in 10
     and Lone_close 17 in 8, almost all raw-literal
     JSON object braces (22 + 16 raw, 1 + 1 the
     raw-byte shutdown-grace object, 1 plain lone
     open) that must reach the fixture unsubstituted.
   - Seats: subjects plain 198, raw 49, raw-byte 2;
     details spec:none 227, spec:debug 19, and the
     three singleton specs above.  Depths
     0/1/2/3/4/5/8 as 129/47/41/14/3/10/5 (none at
     6 or 7).  Kinds per helper: 81 none, 36 one
     kind, 18 two, 3 three, 1 four, 2 six -- the two
     scenario helpers.  Goldens cross-check the row
     set against the round-75 string-literal rows
     (exact set and order equality on file/name/line,
     async agreement) and pin every kind, subject and
     detail count, per-domain splits and depths.
     Nothing here runs a test; live replay of the 424
     stays with the differential loop.

   Reuse: ococ has no codex live-test surface;
   nothing carried verbatim per lion criterion, no
   link to ocaml_opencode_lib.  New-write share:
   100% (helper format-placeholder data is upstream
   semantics copied 1:1; forms, seats and lengths
   only, no string or fixture contents). *)

type helper_format_placeholder_kind =
  | Empty_positional
  | Implicit_spec
  | Indexed_argument
  | Named_argument
  | Escaped_open
  | Escaped_close
  | Lone_open
  | Lone_close

type helper_format_placeholder_domain =
  | Doctor_helper
  | Integration_helper
  | Exec_helper
  | Support_helper

type live_helper_format_placeholder_case = {
  hp_file : string;
  hp_name : string;
  hp_line : int;
  hp_async : bool;
  hp_entries :
    (helper_format_placeholder_kind * string * string
     * int * int)
    list;
      (* kind, containing literal form, spec:<class>
         detail, brace depth, spelled length, in body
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

let live_helper_format_placeholder_cases =
  [


    (* cli/tests/app_server.rs *)
    hp "cli/tests/app_server.rs" "codex_command" 14 false [];

    (* cli/tests/app_server_daemon/package.rs *)
    hp "cli/tests/app_server_daemon/package.rs" "packaged_daemon_launch" 21 false
      [
       (Empty_positional, "plain", "spec:none", 0, 2); (Empty_positional, "plain", "spec:none", 0, 2);
       (Lone_open, "raw-byte", "spec:none", 0, 1); (Lone_close, "raw-byte", "spec:none", 0, 1);
       (Empty_positional, "plain", "spec:none", 0, 2); (Empty_positional, "plain", "spec:none", 1, 2) ];

    (* cli/tests/app_server_daemon/support.rs *)
    hp "cli/tests/app_server_daemon/support.rs" "new" 24 false
      [
       (Empty_positional, "plain", "spec:none", 1, 2); (Empty_positional, "plain", "spec:none", 1, 2);
       (Named_argument, "plain", "spec:none", 0, 8) ];
    hp "cli/tests/app_server_daemon/support.rs" "command" 75 false [];
    hp "cli/tests/app_server_daemon/support.rs" "lifecycle" 81 false
      [
       (Named_argument, "plain", "spec:none", 0, 8); (Empty_positional, "plain", "spec:none", 0, 2) ];
    hp "cli/tests/app_server_daemon/support.rs" "pid" 94 false
      [
       (Named_argument, "plain", "spec:none", 0, 6) ];
    hp "cli/tests/app_server_daemon/support.rs" "drop" 104 false [];
    hp "cli/tests/app_server_daemon/support.rs" "signal" 116 false
      [
       (Named_argument, "plain", "spec:none", 0, 5); (Empty_positional, "plain", "spec:none", 0, 2) ];
    hp "cli/tests/app_server_daemon/support.rs" "wait_for_exit" 126 false
      [
       (Named_argument, "plain", "spec:none", 1, 5); (Named_argument, "plain", "spec:none", 1, 7) ];

    (* cli/tests/app_server_daemon_windows.rs *)
    hp "cli/tests/app_server_daemon_windows.rs" "drop" 56 false [];

    (* cli/tests/cloud_config.rs *)
    hp "cli/tests/cloud_config.rs" "for_backend" 59 true
      [
       (Empty_positional, "plain", "spec:none", 0, 2); (Named_argument, "plain", "spec:none", 0, 18);
       (Empty_positional, "plain", "spec:none", 0, 2) ];
    hp "cli/tests/cloud_config.rs" "new" 105 true
      [
       (Named_argument, "plain", "spec:none", 0, 21); (Named_argument, "plain", "spec:none", 0, 9);
       (Named_argument, "plain", "spec:none", 0, 15); (Named_argument, "plain", "spec:none", 0, 21);
       (Named_argument, "plain", "spec:none", 0, 19) ];
    hp "cli/tests/cloud_config.rs" "command" 142 false [];
    hp "cli/tests/cloud_config.rs" "output" 160 true
      [
       (Empty_positional, "plain", "spec:none", 0, 2); (Empty_positional, "plain", "spec:none", 0, 2);
       (Empty_positional, "plain", "spec:none", 0, 2); (Empty_positional, "plain", "spec:none", 0, 2) ];
    hp "cli/tests/cloud_config.rs" "assert_user_config_unchanged" 173 false [];
    hp "cli/tests/cloud_config.rs" "mock_startup_bundle" 475 true [];
    hp "cli/tests/cloud_config.rs" "successful_json" 535 true
      [
       (Named_argument, "plain", "spec:debug", 0, 10) ];
    hp "cli/tests/cloud_config.rs" "check_registration" 764 true
      [
       (Empty_positional, "plain", "spec:none", 0, 2); (Named_argument, "plain", "spec:none", 0, 8);
       (Named_argument, "plain", "spec:none", 0, 8) ];

    (* cli/tests/common/remote_exec.rs *)
    hp "cli/tests/common/remote_exec.rs" "start" 38 true
      [
       (Empty_positional, "plain", "spec:none", 0, 2) ];
    hp "cli/tests/common/remote_exec.rs" "caller_command" 109 false [];

    (* cli/tests/daemon_startup.rs *)
    hp "cli/tests/daemon_startup.rs" "check_terminal_resume_procfs" 16 false
      [
       (Named_argument, "plain", "spec:none", 0, 5); (Named_argument, "plain", "spec:none", 1, 5);
       (Named_argument, "plain", "spec:none", 1, 7); (Named_argument, "plain", "spec:none", 1, 5) ];
    hp "cli/tests/daemon_startup.rs" "daemon_startup" 241 true
      [
       (Empty_positional, "plain", "spec:none", 0, 2); (Empty_positional, "plain", "spec:none", 0, 2);
       (Empty_positional, "plain", "spec:none", 0, 2); (Empty_positional, "plain", "spec:none", 0, 2);
       (Escaped_open, "raw", "spec:none", 1, 2); (Empty_positional, "raw", "spec:none", 1, 2);
       (Escaped_close, "raw", "spec:none", 1, 2); (Lone_open, "raw", "spec:none", 1, 1);
       (Lone_close, "raw", "spec:none", 1, 1); (Empty_positional, "plain", "spec:none", 1, 2);
       (Named_argument, "plain", "spec:none", 1, 6); (Lone_open, "raw", "spec:none", 3, 1);
       (Lone_open, "raw", "spec:none", 3, 1); (Lone_close, "raw", "spec:none", 3, 1);
       (Lone_open, "raw", "spec:none", 3, 1); (Escaped_close, "raw", "spec:none", 3, 2);
       (Lone_open, "raw", "spec:none", 3, 1); (Lone_open, "raw", "spec:none", 3, 1);
       (Escaped_close, "raw", "spec:none", 3, 2); (Empty_positional, "plain", "spec:none", 2, 2);
       (Named_argument, "plain", "spec:none", 3, 11); (Named_argument, "plain", "spec:none", 3, 10);
       (Named_argument, "plain", "spec:none", 3, 9); (Empty_positional, "plain", "spec:none", 5, 2);
       (Named_argument, "plain", "spec:none", 5, 9); (Empty_positional, "plain", "spec:none", 5, 2);
       (Named_argument, "plain", "spec:none", 5, 23); (Empty_positional, "plain", "spec:none", 5, 2);
       (Named_argument, "plain", "spec:none", 5, 6); (Named_argument, "plain", "spec:none", 5, 5);
       (Named_argument, "plain", "spec:none", 8, 6); (Named_argument, "plain", "spec:none", 8, 7);
       (Named_argument, "plain", "spec:radix", 8, 10); (Named_argument, "plain", "spec:none", 8, 8);
       (Named_argument, "plain", "spec:none", 8, 8); (Named_argument, "plain", "spec:none", 2, 10);
       (Empty_positional, "plain", "spec:none", 2, 2); (Named_argument, "plain", "spec:none", 2, 9);
       (Named_argument, "plain", "spec:none", 2, 8); (Named_argument, "plain", "spec:none", 1, 9);
       (Empty_positional, "plain", "spec:none", 1, 2); (Empty_positional, "plain", "spec:none", 1, 2);
       (Empty_positional, "plain", "spec:none", 2, 2); (Named_argument, "plain", "spec:none", 2, 7);
       (Empty_positional, "plain", "spec:none", 0, 2) ];

    (* cli/tests/debug_clear_memories.rs *)
    hp "cli/tests/debug_clear_memories.rs" "codex_command" 9 false [];

    (* cli/tests/debug_models.rs *)
    hp "cli/tests/debug_models.rs" "codex_command" 6 false [];

    (* cli/tests/doctor_enterprise_network.rs *)
    hp "cli/tests/doctor_enterprise_network.rs" "local_provider" 24 true
      [
       (Empty_positional, "plain", "spec:none", 0, 2) ];
    hp "cli/tests/doctor_enterprise_network.rs" "local_command" 46 false [];
    hp "cli/tests/doctor_enterprise_network.rs" "doctor_report" 454 false [];

    (* cli/tests/doctor_path_safety.rs *)
    hp "cli/tests/doctor_path_safety.rs" "new" 36 false
      [
       (Empty_positional, "plain", "spec:none", 0, 2); (Named_argument, "plain", "spec:none", 1, 6) ];
    hp "cli/tests/doctor_path_safety.rs" "command" 118 false [];

    (* cli/tests/exec_server.rs *)
    hp "cli/tests/exec_server.rs" "codex_command" 64 false [];
    hp "cli/tests/exec_server.rs" "assert_pat_registry_reload" 219 true
      [
       (Empty_positional, "plain", "spec:none", 0, 2); (Lone_open, "raw", "spec:none", 2, 1);
       (Lone_close, "raw", "spec:none", 2, 1); (Implicit_spec, "plain", "spec:debug", 0, 4);
       (Empty_positional, "plain", "spec:none", 0, 2); (Empty_positional, "plain", "spec:none", 0, 2) ];
    hp "cli/tests/exec_server.rs" "accept_parent_lifetime_websocket" 1041 true [];
    hp "cli/tests/exec_server.rs" "registered_parent_lifetime_executor_public_key" 1054 true [];
    hp "cli/tests/exec_server.rs" "proxy_parent_lifetime_relay" 1069 true [];
    hp "cli/tests/exec_server.rs" "send_json_line" 1241 true [];
    hp "cli/tests/exec_server.rs" "wait_for_response" 1300 true
      [
       (Named_argument, "plain", "spec:none", 2, 13); (Named_argument, "plain", "spec:none", 2, 13);
       (Named_argument, "plain", "spec:none", 2, 9) ];
    hp "cli/tests/exec_server.rs" "assert_metric_point" 1320 false
      [
       (Named_argument, "plain", "spec:none", 0, 6); (Named_argument, "plain", "spec:debug", 0, 14);
       (Named_argument, "plain", "spec:debug", 0, 9) ];

    (* cli/tests/features.rs *)
    hp "cli/tests/features.rs" "codex_command" 22 false [];

    (* cli/tests/login.rs *)
    hp "cli/tests/login.rs" "codex_command" 33 false [];
    hp "cli/tests/login.rs" "workload_identity_command" 39 false [];
    hp "cli/tests/login.rs" "write_file_auth_config" 51 false [];
    hp "cli/tests/login.rs" "read_auth_json" 59 false [];

    (* cli/tests/marketplace_add.rs *)
    hp "cli/tests/marketplace_add.rs" "codex_command" 11 false [];
    hp "cli/tests/marketplace_add.rs" "write_marketplace_source" 17 false
      [
       (Lone_open, "raw", "spec:none", 0, 1); (Lone_open, "raw", "spec:none", 0, 1);
       (Lone_open, "raw", "spec:none", 0, 1); (Lone_close, "raw", "spec:none", 0, 1);
       (Lone_close, "raw", "spec:none", 0, 1); (Lone_close, "raw", "spec:none", 0, 1);
       (Lone_open, "raw", "spec:none", 0, 1); (Lone_close, "raw", "spec:none", 0, 1) ];

    (* cli/tests/marketplace_remove.rs *)
    hp "cli/tests/marketplace_remove.rs" "codex_command" 12 false [];
    hp "cli/tests/marketplace_remove.rs" "configured_marketplace_update" 18 false [];
    hp "cli/tests/marketplace_remove.rs" "write_installed_marketplace" 27 false
      [
       (Empty_positional, "plain", "spec:none", 0, 2) ];

    (* cli/tests/marketplace_upgrade.rs *)
    hp "cli/tests/marketplace_upgrade.rs" "codex_command" 10 false [];

    (* cli/tests/mcp_add_remove.rs *)
    hp "cli/tests/mcp_add_remove.rs" "codex_command" 17 false [];

    (* cli/tests/mcp_list.rs *)
    hp "cli/tests/mcp_list.rs" "codex_command" 32 false [];
    hp "cli/tests/mcp_list.rs" "configure_http_oauth_server" 38 true
      [
       (Named_argument, "plain", "spec:none", 0, 5) ];

    (* cli/tests/mcp_login.rs *)
    hp "cli/tests/mcp_login.rs" "new" 41 true [];
    hp "cli/tests/mcp_login.rs" "with_scopes" 45 true
      [
       (Empty_positional, "plain", "spec:none", 0, 2); (Named_argument, "plain", "spec:none", 0, 8);
       (Named_argument, "plain", "spec:debug", 1, 10); (Named_argument, "plain", "spec:none", 0, 8);
       (Named_argument, "plain", "spec:none", 0, 14); (Named_argument, "plain", "spec:none", 0, 21) ];
    hp "cli/tests/mcp_login.rs" "mount_oauth" 75 true
      [
       (Empty_positional, "plain", "spec:none", 1, 2); (Empty_positional, "plain", "spec:none", 1, 2) ];
    hp "cli/tests/mcp_login.rs" "mount_resource_metadata" 112 true
      [
       (Empty_positional, "plain", "spec:none", 0, 2); (Named_argument, "plain", "spec:none", 1, 7) ];
    hp "cli/tests/mcp_login.rs" "start" 136 true
      [
       (Named_argument, "plain", "spec:none", 2, 8) ];
    hp "cli/tests/mcp_login.rs" "read_authorization_url" 173 true
      [
       (Named_argument, "plain", "spec:none", 3, 12) ];
    hp "cli/tests/mcp_login.rs" "callback" 201 false [];
    hp "cli/tests/mcp_login.rs" "finish" 212 true [];
    hp "cli/tests/mcp_login.rs" "assert_no_browser_exchanges_pasted_callback_and_saves_credentials" 332 true
      [
       (Named_argument, "plain", "spec:none", 0, 10); (Empty_positional, "plain", "spec:none", 0, 2) ];

    (* cli/tests/plugin_cli.rs *)
    hp "cli/tests/plugin_cli.rs" "marketplace_list_row" 38 false
      [
       (Named_argument, "plain", "spec:align+width", 0, 26); (Empty_positional, "plain", "spec:none", 0, 2) ];
    hp "cli/tests/plugin_cli.rs" "codex_command" 46 false [];
    hp "cli/tests/plugin_cli.rs" "codex_command_in" 53 false [];
    hp "cli/tests/plugin_cli.rs" "configured_local_marketplace" 59 false [];
    hp "cli/tests/plugin_cli.rs" "write_plugins_enabled_config" 68 false [];
    hp "cli/tests/plugin_cli.rs" "write_marketplace_source_with_manifest" 78 false
      [
       (Lone_open, "raw", "spec:none", 0, 1); (Lone_close, "raw", "spec:none", 0, 1) ];
    hp "cli/tests/plugin_cli.rs" "write_marketplace_source" 99 false
      [
       (Lone_open, "raw", "spec:none", 0, 1); (Lone_open, "raw", "spec:none", 0, 1);
       (Lone_open, "raw", "spec:none", 0, 1); (Lone_close, "raw", "spec:none", 0, 1);
       (Lone_close, "raw", "spec:none", 0, 1); (Lone_close, "raw", "spec:none", 0, 1) ];
    hp "cli/tests/plugin_cli.rs" "write_marketplace_source_with_explicit_empty_products" 117 false
      [
       (Lone_open, "raw", "spec:none", 0, 1); (Lone_open, "raw", "spec:none", 0, 1);
       (Lone_open, "raw", "spec:none", 0, 1); (Lone_close, "raw", "spec:none", 0, 1);
       (Lone_open, "raw", "spec:none", 0, 1); (Lone_close, "raw", "spec:none", 0, 1);
       (Lone_close, "raw", "spec:none", 0, 1); (Lone_close, "raw", "spec:none", 0, 1) ];
    hp "cli/tests/plugin_cli.rs" "setup_local_marketplace" 138 false [];
    hp "cli/tests/plugin_cli.rs" "setup_unconfigured_local_marketplace" 152 false [];
    hp "cli/tests/plugin_cli.rs" "setup_local_marketplace_with_explicit_empty_products" 160 false [];
    hp "cli/tests/plugin_cli.rs" "setup_configured_marketplace_without_manifest" 174 false [];
    hp "cli/tests/plugin_cli.rs" "setup_configured_marketplace_with_malformed_manifest" 187 false
      [
       (Lone_open, "plain", "spec:none", 0, 1) ];
    hp "cli/tests/plugin_cli.rs" "setup_local_marketplace_with_implicit_system_roots" 209 false [];
    hp "cli/tests/plugin_cli.rs" "setup_custom_marketplace_under_implicit_system_root" 244 false [];
    hp "cli/tests/plugin_cli.rs" "remove_installed_plugin_config" 264 false
      [
       (Named_argument, "plain", "spec:none", 0, 12); (Empty_positional, "plain", "spec:none", 0, 2) ];
    hp "cli/tests/plugin_cli.rs" "setup_configured_local_marketplace_with_missing_source" 288 false [];
    hp "cli/tests/plugin_cli.rs" "setup_configured_local_marketplace_with_invalid_name" 302 false [];
    hp "cli/tests/plugin_cli.rs" "assert_configured_marketplace_snapshot_failure" 317 false [];
    hp "cli/tests/plugin_cli.rs" "assert_marketplace_failure" 332 false
      [
       (Named_argument, "plain", "spec:none", 0, 18) ];
    hp "cli/tests/plugin_cli.rs" "assert_plugin_list_succeeds_when_stdout_closes_early" 654 true
      [
       (Named_argument, "plain", "spec:zero-pad+width", 2, 10); (Named_argument, "plain", "spec:debug", 0, 8);
       (Empty_positional, "plain", "spec:none", 0, 2); (Empty_positional, "plain", "spec:none", 0, 2) ];
    hp "cli/tests/plugin_cli.rs" "sample_remote_plugin_bundle" 1194 false
      [
       (Lone_open, "raw", "spec:none", 0, 1); (Lone_close, "raw", "spec:none", 0, 1) ];
    hp "cli/tests/plugin_cli.rs" "new" 1222 true
      [
       (Empty_positional, "plain", "spec:none", 0, 2); (Empty_positional, "plain", "spec:none", 2, 2) ];
    hp "cli/tests/plugin_cli.rs" "write_local_curated_marketplace" 1262 false [];
    hp "cli/tests/plugin_cli.rs" "run" 1295 true [];
    hp "cli/tests/plugin_cli.rs" "success" 1309 true
      [
       (Empty_positional, "plain", "spec:none", 0, 2) ];
    hp "cli/tests/plugin_cli.rs" "expected_remote_installation" 1320 false [];

    (* cli/tests/queue.rs *)
    hp "cli/tests/queue.rs" "socket_test_home" 31 false [];
    hp "cli/tests/queue.rs" "respond_to_queue_request" 40 true [];
    hp "cli/tests/queue.rs" "run_remote_queue_command" 225 true
      [
       (Empty_positional, "plain", "spec:none", 0, 2) ];
    hp "cli/tests/queue.rs" "wait_for_socket" 273 true [];
    hp "cli/tests/queue.rs" "assert_queue_rejects_daemon_bypass" 991 true [];

    (* cli/tests/rollout_trace.rs *)
    hp "cli/tests/rollout_trace.rs" "reduce_with_recording_binary" 333 true
      [
       (Empty_positional, "plain", "spec:none", 0, 2) ];

    (* cli/tests/sandbox_cloud_config.rs *)
    hp "cli/tests/sandbox_cloud_config.rs" "run_cloud_sandbox" 253 true [];
    hp "cli/tests/sandbox_cloud_config.rs" "run_cloud_sandbox_command" 271 true
      [
       (Empty_positional, "plain", "spec:none", 0, 2); (Named_argument, "plain", "spec:none", 0, 18);
       (Named_argument, "plain", "spec:none", 0, 18); (Implicit_spec, "plain", "spec:debug", 0, 4);
       (Empty_positional, "plain", "spec:none", 0, 2); (Empty_positional, "plain", "spec:none", 0, 2);
       (Named_argument, "plain", "spec:debug", 0, 30) ];

    (* cli/tests/sandbox_network_proxy.rs *)
    hp "cli/tests/sandbox_network_proxy.rs" "sandbox_unavailable" 18 false
      [
       (Named_argument, "plain", "spec:none", 1, 8) ];

    (* cli/tests/sandbox_tty.rs *)
    hp "cli/tests/sandbox_tty.rs" "run_probe" 93 true
      [
       (Named_argument, "plain", "spec:none", 0, 8); (Named_argument, "plain", "spec:none", 0, 8) ];

    (* cli/tests/shared_sandbox_launcher.rs *)
    hp "cli/tests/shared_sandbox_launcher.rs" "sandbox_available" 29 false
      [
       (Named_argument, "plain", "spec:debug", 0, 9) ];
    hp "cli/tests/shared_sandbox_launcher.rs" "sandbox_available" 46 false
      [
       (Named_argument, "plain", "spec:none", 1, 8); (Named_argument, "plain", "spec:debug", 0, 9) ];
    hp "cli/tests/shared_sandbox_launcher.rs" "spawn_launcher" 95 false [];
    hp "cli/tests/shared_sandbox_launcher.rs" "start_launcher" 111 true [];
    hp "cli/tests/shared_sandbox_launcher.rs" "next_event" 120 true
      [
       (Named_argument, "plain", "spec:none", 0, 7) ];
    hp "cli/tests/shared_sandbox_launcher.rs" "stop_launcher" 160 true [];

    (* cli/tests/update.rs *)
    hp "cli/tests/update.rs" "codex_command" 6 false [];

    (* cli/tests/worktree.rs *)
    hp "cli/tests/worktree.rs" "git" 20 false
      [
       (Empty_positional, "plain", "spec:none", 0, 2) ];
    hp "cli/tests/worktree.rs" "feed" 44 false [];
    hp "cli/tests/worktree.rs" "rejected_start" 77 true
      [
       (Named_argument, "plain", "spec:none", 5, 8); (Empty_positional, "plain", "spec:none", 1, 2);
       (Implicit_spec, "plain", "spec:debug", 1, 4); (Implicit_spec, "plain", "spec:debug", 1, 4);
       (Named_argument, "plain", "spec:none", 0, 8); (Named_argument, "plain", "spec:none", 0, 8) ];
    hp "cli/tests/worktree.rs" "worktree_start_and_fork" 151 true
      [
       (Empty_positional, "raw", "spec:none", 0, 2); (Empty_positional, "raw", "spec:none", 0, 2);
       (Empty_positional, "raw", "spec:none", 0, 2); (Empty_positional, "raw", "spec:none", 0, 2);
       (Empty_positional, "raw", "spec:none", 0, 2); (Lone_open, "raw", "spec:none", 1, 1);
       (Lone_open, "raw", "spec:none", 1, 1); (Escaped_close, "raw", "spec:none", 1, 2);
       (Escaped_open, "plain", "spec:none", 2, 2); (Escaped_open, "plain", "spec:none", 2, 2);
       (Empty_positional, "plain", "spec:none", 2, 2); (Escaped_close, "plain", "spec:none", 2, 2);
       (Escaped_close, "plain", "spec:none", 2, 2); (Named_argument, "plain", "spec:none", 3, 8);
       (Escaped_open, "plain", "spec:none", 2, 2); (Empty_positional, "plain", "spec:none", 2, 2);
       (Escaped_open, "plain", "spec:none", 2, 2); (Escaped_close, "plain", "spec:none", 2, 2);
       (Escaped_close, "plain", "spec:none", 2, 2); (Named_argument, "plain", "spec:none", 2, 8);
       (Named_argument, "plain", "spec:none", 2, 8); (Named_argument, "plain", "spec:none", 2, 8);
       (Named_argument, "plain", "spec:none", 2, 8); (Named_argument, "plain", "spec:none", 3, 8);
       (Named_argument, "plain", "spec:none", 1, 8); (Named_argument, "plain", "spec:none", 2, 6);
       (Named_argument, "plain", "spec:none", 2, 13); (Named_argument, "plain", "spec:debug", 2, 18);
       (Named_argument, "plain", "spec:debug", 2, 11); (Implicit_spec, "plain", "spec:debug", 2, 4);
       (Named_argument, "plain", "spec:none", 4, 10); (Named_argument, "plain", "spec:none", 4, 8);
       (Named_argument, "plain", "spec:none", 1, 8); (Named_argument, "plain", "spec:none", 1, 8);
       (Named_argument, "plain", "spec:none", 4, 7); (Empty_positional, "plain", "spec:none", 2, 2);
       (Empty_positional, "plain", "spec:none", 2, 2); (Empty_positional, "plain", "spec:none", 2, 2);
       (Named_argument, "plain", "spec:none", 2, 10); (Named_argument, "plain", "spec:none", 2, 9);
       (Named_argument, "plain", "spec:none", 1, 9); (Named_argument, "plain", "spec:none", 1, 9);
       (Named_argument, "plain", "spec:none", 2, 9); (Named_argument, "plain", "spec:none", 1, 9);
       (Empty_positional, "plain", "spec:none", 5, 2); (Empty_positional, "plain", "spec:none", 5, 2);
       (Named_argument, "plain", "spec:none", 2, 8); (Implicit_spec, "plain", "spec:debug", 0, 4);
       (Named_argument, "plain", "spec:none", 0, 8); (Named_argument, "plain", "spec:none", 0, 8);
       (Named_argument, "plain", "spec:none", 0, 8) ];
    hp "cli/tests/worktree.rs" "drop" 279 false [];

    (* exec/tests/event_processor_with_json_output.rs *)
    hp "exec/tests/event_processor_with_json_output.rs" "final_answer_events" 1596 false [];
    hp "exec/tests/event_processor_with_json_output.rs" "check_streamed_final_message" 1831 false [];

    (* exec/tests/suite/approval_policy.rs *)
    hp "exec/tests/suite/approval_policy.rs" "run_exec_with_config" 7 true
      [
       (Named_argument, "plain", "spec:debug", 0, 10) ];
    hp "exec/tests/suite/approval_policy.rs" "run_exec_with_auto_review_config" 34 true [];

    (* exec/tests/suite/completion_backfill_tests.rs *)
    hp "exec/tests/suite/completion_backfill_tests.rs" "body_contains" 17 false [];

    (* exec/tests/suite/daybreak.rs *)
    hp "exec/tests/suite/daybreak.rs" "started_thread" 9 false
      [
       (Empty_positional, "plain", "spec:none", 0, 2) ];
    hp "exec/tests/suite/daybreak.rs" "configured_daybreak_exec" 225 true
      [
       (Empty_positional, "plain", "spec:none", 0, 2); (Empty_positional, "plain", "spec:none", 0, 2) ];

    (* exec/tests/suite/ephemeral.rs *)
    hp "exec/tests/suite/ephemeral.rs" "exec_sse_response" 10 false [];
    hp "exec/tests/suite/ephemeral.rs" "session_rollout_count" 18 false [];

    (* exec/tests/suite/resume.rs *)
    hp "exec/tests/suite/resume.rs" "find_session_file_containing_marker" 20 false [];
    hp "exec/tests/suite/resume.rs" "extract_conversation_id" 68 false [];
    hp "exec/tests/suite/resume.rs" "last_user_image_count" 80 false [];
    hp "exec/tests/suite/resume.rs" "exec_sse_response" 113 false
      [
       (Named_argument, "plain", "spec:none", 0, 7); (Named_argument, "plain", "spec:none", 0, 7) ];
    hp "exec/tests/suite/resume.rs" "mount_exec_responses" 123 true [];

    (* exec/tests/suite/sandbox.rs *)
    hp "exec/tests/suite/sandbox.rs" "spawn_command_under_sandbox" 15 true [];
    hp "exec/tests/suite/sandbox.rs" "linux_sandbox_test_env" 101 true [];
    hp "exec/tests/suite/sandbox.rs" "can_apply_linux_sandbox_policy" 124 true [];
    hp "exec/tests/suite/sandbox.rs" "unix_sock_body" 419 false
      [
       (Empty_positional, "plain", "spec:none", 1, 2); (Empty_positional, "plain", "spec:none", 1, 2);
       (Empty_positional, "plain", "spec:none", 1, 2); (Empty_positional, "plain", "spec:none", 1, 2);
       (Empty_positional, "plain", "spec:none", 1, 2); (Empty_positional, "plain", "spec:none", 1, 2);
       (Empty_positional, "plain", "spec:none", 1, 2); (Empty_positional, "plain", "spec:none", 1, 2) ];
    hp "exec/tests/suite/sandbox.rs" "run_code_under_sandbox" 505 true [];

    (* exec/tests/suite/seatbelt.rs *)
    hp "exec/tests/suite/seatbelt.rs" "workspace_fixture" 122 false [];
    hp "exec/tests/suite/seatbelt.rs" "permission_profile" 133 false [];
    hp "exec/tests/suite/seatbelt.rs" "denied_glob_profile" 154 false [];
    hp "exec/tests/suite/seatbelt.rs" "run_sandboxed_command" 164 true [];
    hp "exec/tests/suite/seatbelt.rs" "run_path_command" 184 true [];
    hp "exec/tests/suite/seatbelt.rs" "assert_denied_read" 198 true
      [
       (Empty_positional, "plain", "spec:none", 0, 2); (Named_argument, "plain", "spec:debug", 0, 10) ];
    hp "exec/tests/suite/seatbelt.rs" "assert_file_contents" 212 false [];
    hp "exec/tests/suite/seatbelt.rs" "run_shell_command" 216 true [];
    hp "exec/tests/suite/seatbelt.rs" "run_after_policy_applied" 236 true
      [
       (Named_argument, "plain", "spec:none", 0, 7); (Named_argument, "plain", "spec:none", 0, 7);
       (Named_argument, "plain", "spec:none", 0, 11) ];

    (* exec/tests/suite/server_error_exit.rs *)
    hp "exec/tests/suite/server_error_exit.rs" "command" 33 false [];
    hp "exec/tests/suite/server_error_exit.rs" "check_sigterm_cleanup" 102 true
      [
       (Named_argument, "plain", "spec:none", 1, 9); (Named_argument, "plain", "spec:debug", 1, 10) ];

    (* exec/tests/suite/worktree.rs *)
    hp "exec/tests/suite/worktree.rs" "git" 24 false
      [
       (Empty_positional, "plain", "spec:none", 0, 2) ];
    hp "exec/tests/suite/worktree.rs" "started_thread" 43 false
      [
       (Empty_positional, "plain", "spec:none", 0, 2) ];
  ]

let all_entries =
  List.concat_map (fun c -> c.hp_entries)
    live_helper_format_placeholder_cases

let kind_count kind =
  List.length
    (List.filter (fun (k, _, _, _, _) -> k = kind)
       all_entries)

let kind_cases kind =
  List.length
    (List.filter
       (fun c ->
         List.exists (fun (k, _, _, _, _) -> k = kind)
           c.hp_entries)
       live_helper_format_placeholder_cases)

let kind_subject_count kind subject =
  List.length
    (List.filter
       (fun (k, s, _, _, _) -> k = kind && s = subject)
       all_entries)

let kind_detail_count kind detail =
  List.length
    (List.filter
       (fun (k, _, d, _, _) -> k = kind && d = detail)
       all_entries)

let subject_count subject =
  List.length
    (List.filter (fun (_, s, _, _, _) -> s = subject)
       all_entries)

let detail_count detail =
  List.length
    (List.filter (fun (_, _, d, _, _) -> d = detail)
       all_entries)

let distinct strings =
  List.length (List.sort_uniq String.compare strings)

let domain_entries domain =
  List.fold_left
    (fun acc c ->
      acc
      + if domain_of_file c.hp_file = domain then
          List.length c.hp_entries
        else 0)
    0 live_helper_format_placeholder_cases

let domain_rows domain =
  List.length
    (List.filter
       (fun c -> domain_of_file c.hp_file = domain)
       live_helper_format_placeholder_cases)

let domain_cases_with_entries domain =
  List.length
    (List.filter
       (fun c ->
         domain_of_file c.hp_file = domain
         && c.hp_entries <> [])
       live_helper_format_placeholder_cases)

let cases_with_kind_count n =
  List.length
    (List.filter
       (fun c ->
         List.length
           (List.sort_uniq compare
              (List.map (fun (k, _, _, _, _) -> k)
                 c.hp_entries))
         = n)
       live_helper_format_placeholder_cases)

let entries_of_async async_ =
  List.fold_left
    (fun acc c ->
      acc
      + if c.hp_async = async_ then
          List.length c.hp_entries
        else 0)
    0 live_helper_format_placeholder_cases

let cases_with_entries_of_async async_ =
  List.length
    (List.filter
       (fun c -> c.hp_async = async_ && c.hp_entries <> [])
       live_helper_format_placeholder_cases)

let max_entries =
  List.fold_left
    (fun acc c -> max acc (List.length c.hp_entries))
    0 live_helper_format_placeholder_cases

let entries_of_helper name =
  List.fold_left
    (fun acc c ->
      acc
      + if c.hp_name = name then List.length c.hp_entries
        else 0)
    0 live_helper_format_placeholder_cases

let depth_count n =
  List.length
    (List.filter (fun (_, _, _, d, _) -> d = n)
       all_entries)

let kind_max_length kind =
  List.fold_left
    (fun acc (k, _, _, _, len) ->
      if k = kind then max acc len else acc)
    0 all_entries

let live_helper_format_placeholder_goldens_check () =
  [
    ( "141 helper rows, 55 async, row set equals round-75 \
       string-literal rows",
      List.length live_helper_format_placeholder_cases
      = 141
      && List.length
           (List.filter (fun c -> c.hp_async)
              live_helper_format_placeholder_cases)
         = 55
      && List.for_all2
           (fun c d ->
             let open
               Codex_cli_live_test_helper_string_literal_surface
             in
             c.hp_file = d.hs_file
             && c.hp_name = d.hs_name
             && c.hp_line = d.hs_line
             && c.hp_async = d.hs_async)
           live_helper_format_placeholder_cases
           Codex_cli_live_test_helper_string_literal_surface
           .live_helper_string_literal_cases );
    ( "249 entries in 60 helpers, 81 spelling none",
      List.length all_entries = 249
      && List.length
           (List.filter (fun c -> c.hp_entries <> [])
              live_helper_format_placeholder_cases)
         = 60
      && cases_with_kind_count 0 = 81 );
    ( "async 173 in 32 of 55, sync 76 in 28 of 86",
      entries_of_async true = 173
      && cases_with_entries_of_async true = 32
      && entries_of_async false = 76
      && cases_with_entries_of_async false = 28 );
    ( "domains integration 212/42 exec 23/10 doctor \
       3/2 support 11/6",
      domain_entries Integration_helper = 212
      && domain_cases_with_entries Integration_helper = 42
      && domain_entries Exec_helper = 23
      && domain_cases_with_entries Exec_helper = 10
      && domain_entries Doctor_helper = 3
      && domain_cases_with_entries Doctor_helper = 2
      && domain_entries Support_helper = 11
      && domain_cases_with_entries Support_helper = 6
      && domain_rows Integration_helper = 95
      && domain_rows Exec_helper = 32
      && domain_rows Doctor_helper = 5
      && domain_rows Support_helper = 9 );
    ( "39 files define helpers, 27 carry entries, max \
       51 then 45 scenario helpers",
      distinct (List.map (fun c -> c.hp_file)
                  live_helper_format_placeholder_cases)
      = 39
      && distinct
           (List.map (fun c -> c.hp_file)
              (List.filter (fun c -> c.hp_entries <> [])
                 live_helper_format_placeholder_cases))
         = 27
      && max_entries = 51
      && entries_of_helper "worktree_start_and_fork" = 51
      && entries_of_helper "daemon_startup" = 45 );
    ( "every placeholder kind and carrier count",
      kind_count Named_argument = 107
      && kind_count Empty_positional = 82
      && kind_count Implicit_spec = 6
      && kind_count Indexed_argument = 0
      && kind_count Escaped_open = 5
      && kind_count Escaped_close = 8
      && kind_count Lone_open = 24
      && kind_count Lone_close = 17
      && kind_cases Named_argument = 37
      && kind_cases Empty_positional = 34
      && kind_cases Implicit_spec = 4
      && kind_cases Escaped_open = 2
      && kind_cases Escaped_close = 2
      && kind_cases Lone_open = 10
      && kind_cases Lone_close = 8 );
    ( "named all plain, empty raw seats, lone raw JSON \
       braces, no byte seat",
      kind_subject_count Named_argument "plain" = 107
      && kind_subject_count Empty_positional "plain" = 76
      && kind_subject_count Empty_positional "raw" = 6
      && kind_subject_count Implicit_spec "plain" = 6
      && kind_subject_count Lone_open "raw" = 22
      && kind_subject_count Lone_close "raw" = 16
      && kind_subject_count Lone_open "raw-byte" = 1
      && kind_subject_count Lone_close "raw-byte" = 1
      && kind_subject_count Lone_open "plain" = 1
      && subject_count "plain" = 198
      && subject_count "raw" = 49
      && subject_count "raw-byte" = 2
      && subject_count "byte" = 0 );
    ( "spec classes none 227 debug 19 three singletons",
      detail_count "spec:none" = 227
      && detail_count "spec:debug" = 19
      && detail_count "spec:radix" = 1
      && detail_count "spec:align+width" = 1
      && detail_count "spec:zero-pad+width" = 1
      && kind_detail_count Named_argument "spec:none" = 91
      && kind_detail_count Named_argument "spec:debug" = 13
      && kind_detail_count Implicit_spec "spec:debug" = 6 );
    ( "spelled lengths widest named 30 implicit 4",
      kind_max_length Named_argument = 30
      && kind_max_length Empty_positional = 2
      && kind_max_length Implicit_spec = 4
      && kind_max_length Escaped_open = 2
      && kind_max_length Escaped_close = 2
      && kind_max_length Lone_open = 1
      && kind_max_length Lone_close = 1 );
    ( "kinds per helper distribution",
      cases_with_kind_count 1 = 36
      && cases_with_kind_count 2 = 18
      && cases_with_kind_count 3 = 3
      && cases_with_kind_count 4 = 1
      && cases_with_kind_count 5 = 0
      && cases_with_kind_count 6 = 2 );
    ( "placeholder depths 129/47/41/14/3/10/5",
      depth_count 0 = 129 && depth_count 1 = 47
      && depth_count 2 = 41 && depth_count 3 = 14
      && depth_count 4 = 3 && depth_count 5 = 10
      && depth_count 6 = 0 && depth_count 7 = 0
      && depth_count 8 = 5 );
  ]

