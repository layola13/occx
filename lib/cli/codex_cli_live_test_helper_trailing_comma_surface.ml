(* Cli completeness deepening round 56: live-test
   helper-body trailing-comma surface (2026-12-25;
   upstream 52baeae).

   Remaining untranscribed cli surface was 0; rounds
   20/22/24/26-55 transcribed the helper definitions,
   imports, attributes and helper-body async/time,
   filesystem, JSON, network, environment/
   configuration, process-launch, assertion/failure,
   text, collection/iterator, conversion/ownership,
   control-flow, macro-invocation, scalar-literal,
   binding, value-operator, projection, method-call,
   free/path-call, constructor/variant, borrow/
   reference, closure, aggregate, explicit-type,
   postfix-operator, named-entry, pattern, brace-block,
   bracket-group, string-escape and comment surfaces,
   but no round registered the trailing commas the
   141 helper fns themselves spell -- the comma that
   closes a multiline argument list, array, struct
   literal, json! object or match, each previously
   counted only inside another round's taxonomy
   (round 47 flagged trailing only on its own
   aggregate literals, round 53 counted the bracket
   groups, round 52 the brace blocks).  This module
   transcribes that surface 1:1 per helper, in body
   order, over all 67 live-test .rs files (string/
   comment/raw-string aware, nested fn bodies
   excluded from their parent and counted in their
   own row, closure bodies included, attribute spans
   excluded; the fn census reconciles exactly 565 =
   424 cases + 141 helpers, the (file, name, line)
   row set and order equal the round-20 Helper_fn
   set and the round-55 rows exactly with async
   agreement): 251 entries in 78 helpers, the other
   63 spelling no trailing comma in-body.  Every one
   ends its line with the closer on the next line
   (the rustfmt multiline shape): zero same-line
   trailing commas and zero comment gaps in any
   helper body.  Async-led: 39 of 55 async helpers
   carry 177 entries against 39 of 86 sync carrying
   74.  Domains integration 185 entries in 49
   helpers, exec 48/23, doctor 10/4, support 8/2;
   39 files define helpers, 29 carry entries; max
   50 in worktree_start_and_fork, then daemon_startup
   22 -- the two scenario builders hold 72 of the
   251.  The subject is the container form and head
   as written (path-call:/free-call:/method-call:/
   macro:<name>, tuple, array:<context>, vec-macro,
   struct:/struct-variant:/match:<head>, json-object,
   select-macro, variant:<name>), the detail is the
   container element count and last-element tail form
   (elems:<n>/last:<form>), the int is the brace
   depth of the comma inside the helper body (0 at
   statement level; a brace container's comma sits
   inside its own brace, so brace entries are never
   depth 0).  Container heads, shapes and counts
   only, no argument or fixture values.

   - Paren_trailing_comma 150 in 63 helpers:
     path-call 71 (write 43 in 22 helpers -- the
     std::fs::write config-fixture calls dominate
     the whole surface, then spawn_pty_process and
     new 3 each), free-call 41
     (record_user_marketplace 7, git and
     rejected_start 5 each), macro 13 (assert 5,
     format 4), tuple 13, method-call 10 (insert 5,
     env 2), variant Some 2.  Element counts:
     elems:2 the mode at 88, elems:1 21, elems:3 17,
     widest elems:8 once; last-element tails call
     49, string 46, try and macro 13 each, path 7.
   - Bracket_trailing_comma 39 in 22 helpers:
     array 27 (for-in iterable 10, argument 9,
     borrow 6, block-tail 2) and vec-macro 12;
     elems:5 the mode at 10, elems:3 8, elems:2 7,
     the widest container of the surface the
     14-element local_command flag table; last tails
     string 13, call 12, tuple 10 (the
     (path, contents) fixture tables).
   - Brace_trailing_comma 62 in 27 helpers:
     json-object 23, struct 19 (Self 6),
     match 13 (scrutinee change 3, initial and mode
     2 each), struct-variant 6 (TerminalSize 4),
     select-macro 1 (the check_sigterm_cleanup
     tokio::select!); elems:2 24, elems:1 and
     elems:3 and elems:4 10 each; last tails name
     16, call 11, block 9, array and number 6 each.
     83 distinct subjects overall, path-call:write
     43 the mode, 49 singletons; 54 distinct details,
     elems:2/last:string 36 the mode, then
     elems:2/last:call 27.  Brace depth 0 holds 128
     entries, 1 holds 63, 2 holds 41, 3 holds 15,
     4 holds 3, 5 the deepest 1.  Kinds per helper:
     52 carry one kind, 18 two, 8 all three, 63
     none.  Support helpers spell paren and brace
     only, no bracket.

   Outside the taxonomy, counted here: the 141
   bodies spell 1,631 commas in all, of which these
   251 are trailing and the other 1,380 separators
   between elements.  Recheck of rounds 47/52/53/55
   against this extractor (registered, earlier
   rounds not rewritten): the row set, order and
   async flags reproduce round 55 exactly; round
   47's 52 aggregate trailing flags reconcile term
   for term as this surface's array 27 + vec-macro
   12 + tuple 13 subset; round 53's 276 bracket
   groups contain these 39 trailing brackets and
   round 52's 486 opening braces these 62 trailing
   brace containers, the masked bodies also
   reproducing round 49's 580 try operators and
   round 39's 588 let bindings.  The漏登记 is the
   trailing-comma layer itself: 251 commas no round
   registered as a surface, in particular the 43
   path-call:write fixture writes, the 23 json!
   objects and the 13 match-arm closings.  No
   production deviation found this round (test-only
   surface, no production cli code touched).
   Goldens cross-check the row set against the
   round-20 Helper_fn registry and the round-55
   rows (exact set and order equality on
   file/name/line, async agreement), pin every
   kind, subject and shape, per-domain splits and
   depths.  Nothing here runs a test; live replay
   of the 424 stays with the differential loop.

   Reuse: ococ has no codex live-test surface;
   nothing carried verbatim per lion criterion, no
   link to ocaml_opencode_lib.  New-write share:
   100% (helper trailing-comma data is upstream
   semantics copied 1:1; container heads, shapes
   and counts only, no argument values). *)


type helper_trailing_comma_kind =
  | Paren_trailing_comma
  | Bracket_trailing_comma
  | Brace_trailing_comma

type helper_trailing_comma_domain =
  | Doctor_helper
  | Integration_helper
  | Exec_helper
  | Support_helper

type live_helper_trailing_comma_case = {
  htrl_file : string;
  htrl_name : string;
  htrl_line : int;
  htrl_async : bool;
  htrl_entries :
    (helper_trailing_comma_kind * string * string * int)
      list;
      (* kind, container form/head, elems/last detail,
         brace depth, in body order *)
}

let htrl file name line async_ entries =
  {
    htrl_file = file;
    htrl_name = name;
    htrl_line = line;
    htrl_async = async_;
    htrl_entries = entries;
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

let live_helper_trailing_comma_cases =
  [


    (* cli/tests/app_server.rs *)
    htrl "cli/tests/app_server.rs" "codex_command" 14 false [];

    (* cli/tests/app_server_daemon/package.rs *)
    htrl "cli/tests/app_server_daemon/package.rs" "packaged_daemon_launch" 21 false
      [(Paren_trailing_comma, "path-call:hard_link", "elems:2/last:call", 0);
       (Bracket_trailing_comma, "array:for-in", "elems:3/last:string", 0);
       (Paren_trailing_comma, "path-call:write", "elems:2/last:try", 0);
       (Paren_trailing_comma, "path-call:write", "elems:2/last:string", 0);
       (Brace_trailing_comma, "match:initial", "elems:2/last:tuple", 1);
       (Brace_trailing_comma, "match:initial", "elems:1/last:call", 1);
       (Paren_trailing_comma, "path-call:write_executable", "elems:2/last:string", 1)];

    (* cli/tests/app_server_daemon/support.rs *)
    htrl "cli/tests/app_server_daemon/support.rs" "new" 24 false
      [(Paren_trailing_comma, "path-call:symlink", "elems:2/last:call", 0);
       (Brace_trailing_comma, "struct:Self", "elems:3/last:name", 1)];
    htrl "cli/tests/app_server_daemon/support.rs" "command" 75 false [];
    htrl "cli/tests/app_server_daemon/support.rs" "lifecycle" 81 false [];
    htrl "cli/tests/app_server_daemon/support.rs" "pid" 94 false [];
    htrl "cli/tests/app_server_daemon/support.rs" "drop" 104 false [];
    htrl "cli/tests/app_server_daemon/support.rs" "signal" 116 false [];
    htrl "cli/tests/app_server_daemon/support.rs" "wait_for_exit" 126 false [];

    (* cli/tests/app_server_daemon_windows.rs *)
    htrl "cli/tests/app_server_daemon_windows.rs" "drop" 56 false [];

    (* cli/tests/cloud_config.rs *)
    htrl "cli/tests/cloud_config.rs" "for_backend" 59 true
      [(Paren_trailing_comma, "free-call:load_config_toml_with_layer_stack", "elems:4/last:call", 0);
       (Paren_trailing_comma, "free-call:write_chatgpt_auth", "elems:3/last:path", 0);
       (Brace_trailing_comma, "struct:Self", "elems:4/last:name", 1)];
    htrl "cli/tests/cloud_config.rs" "new" 105 true
      [(Brace_trailing_comma, "json-object", "elems:3/last:name", 3);
       (Brace_trailing_comma, "json-object", "elems:1/last:array", 2);
       (Brace_trailing_comma, "json-object", "elems:1/last:block", 1)];
    htrl "cli/tests/cloud_config.rs" "command" 142 false [];
    htrl "cli/tests/cloud_config.rs" "output" 160 true
      [(Paren_trailing_comma, "macro:ensure", "elems:6/last:call", 0)];
    htrl "cli/tests/cloud_config.rs" "assert_user_config_unchanged" 173 false [];
    htrl "cli/tests/cloud_config.rs" "mock_startup_bundle" 475 true
      [(Brace_trailing_comma, "json-object", "elems:2/last:call", 1)];
    htrl "cli/tests/cloud_config.rs" "successful_json" 535 true [];
    htrl "cli/tests/cloud_config.rs" "check_registration" 764 true
      [(Paren_trailing_comma, "path-call:write", "elems:2/last:macro", 0);
       (Bracket_trailing_comma, "array:borrow", "elems:5/last:string", 0)];

    (* cli/tests/common/remote_exec.rs *)
    htrl "cli/tests/common/remote_exec.rs" "start" 38 true
      [(Paren_trailing_comma, "path-call:sse_response", "elems:1/last:try", 0);
       (Paren_trailing_comma, "free-call:configure", "elems:1/last:call", 0);
       (Brace_trailing_comma, "struct:RemoteAppServerConnectArgs", "elems:8/last:name", 1);
       (Brace_trailing_comma, "struct-variant:ThreadStart", "elems:2/last:call", 1);
       (Brace_trailing_comma, "struct:Self", "elems:6/last:name", 1);
       (Paren_trailing_comma, "tuple", "elems:3/last:field", 0)];
    htrl "cli/tests/common/remote_exec.rs" "caller_command" 109 false [];

    (* cli/tests/daemon_startup.rs *)
    htrl "cli/tests/daemon_startup.rs" "check_terminal_resume_procfs" 16 false
      [(Paren_trailing_comma, "tuple", "elems:2/last:call", 0);
       (Bracket_trailing_comma, "array:for-in", "elems:3/last:tuple", 0)];
    htrl "cli/tests/daemon_startup.rs" "daemon_startup" 241 true
      [(Paren_trailing_comma, "path-call:write", "elems:2/last:string", 1);
       (Paren_trailing_comma, "path-call:create_final_assistant_message_sse_response", "elems:1/last:string", 1);
       (Paren_trailing_comma, "path-call:create_final_assistant_message_sse_response", "elems:1/last:string", 1);
       (Bracket_trailing_comma, "vec-macro", "elems:2/last:try", 1);
       (Paren_trailing_comma, "variant:Some", "elems:1/last:await", 1);
       (Paren_trailing_comma, "macro:format", "elems:2/last:call", 1);
       (Paren_trailing_comma, "macro:format", "elems:5/last:block", 0);
       (Paren_trailing_comma, "path-call:write", "elems:2/last:macro", 0);
       (Paren_trailing_comma, "path-call:write", "elems:2/last:string", 1);
       (Bracket_trailing_comma, "array:for-in", "elems:9/last:string", 0);
       (Paren_trailing_comma, "method-call:insert", "elems:2/last:call", 0);
       (Paren_trailing_comma, "path-call:write", "elems:2/last:block", 2);
       (Paren_trailing_comma, "path-call:new_for_testing", "elems:1/last:try", 3);
       (Brace_trailing_comma, "match:command", "elems:4/last:macro", 3);
       (Paren_trailing_comma, "path-call:write", "elems:2/last:macro", 3);
       (Bracket_trailing_comma, "vec-macro", "elems:3/last:call", 2);
       (Brace_trailing_comma, "struct-variant:TerminalSize", "elems:2/last:number", 2);
       (Paren_trailing_comma, "path-call:spawn_pty_process", "elems:7/last:call", 1);
       (Paren_trailing_comma, "path-call:new", "elems:3/last:number", 1);
       (Bracket_trailing_comma, "vec-macro", "elems:5/last:tuple", 1);
       (Paren_trailing_comma, "tuple", "elems:2/last:call", 1);
       (Brace_trailing_comma, "match:mode", "elems:3/last:call", 2)];

    (* cli/tests/debug_clear_memories.rs *)
    htrl "cli/tests/debug_clear_memories.rs" "codex_command" 9 false [];

    (* cli/tests/debug_models.rs *)
    htrl "cli/tests/debug_models.rs" "codex_command" 6 false [];

    (* cli/tests/doctor_enterprise_network.rs *)
    htrl "cli/tests/doctor_enterprise_network.rs" "local_provider" 24 true
      [(Paren_trailing_comma, "path-call:write", "elems:2/last:macro", 0)];
    htrl "cli/tests/doctor_enterprise_network.rs" "local_command" 46 false
      [(Bracket_trailing_comma, "array:for-in", "elems:14/last:string", 0)];
    htrl "cli/tests/doctor_enterprise_network.rs" "doctor_report" 454 false [];

    (* cli/tests/doctor_path_safety.rs *)
    htrl "cli/tests/doctor_path_safety.rs" "new" 36 false
      [(Paren_trailing_comma, "path-call:write", "elems:2/last:string", 0);
       (Bracket_trailing_comma, "array:for-in", "elems:9/last:string", 0);
       (Paren_trailing_comma, "path-call:write_executable", "elems:2/last:string", 2);
       (Paren_trailing_comma, "path-call:write", "elems:2/last:string", 1);
       (Paren_trailing_comma, "path-call:split_paths", "elems:1/last:call", 0);
       (Brace_trailing_comma, "struct:Self", "elems:6/last:name", 1)];
    htrl "cli/tests/doctor_path_safety.rs" "command" 118 false
      [(Paren_trailing_comma, "method-call:env", "elems:2/last:call", 0);
       (Paren_trailing_comma, "method-call:env", "elems:2/last:call", 0)];

    (* cli/tests/exec_server.rs *)
    htrl "cli/tests/exec_server.rs" "codex_command" 64 false [];
    htrl "cli/tests/exec_server.rs" "assert_pat_registry_reload" 219 true
      [(Brace_trailing_comma, "json-object", "elems:2/last:block", 1);
       (Paren_trailing_comma, "macro:format", "elems:2/last:call", 0);
       (Paren_trailing_comma, "path-call:write", "elems:2/last:macro", 0);
       (Brace_trailing_comma, "json-object", "elems:1/last:string", 1);
       (Paren_trailing_comma, "path-call:write", "elems:2/last:try", 0);
       (Brace_trailing_comma, "json-object", "elems:4/last:bool", 1);
       (Brace_trailing_comma, "match:change", "elems:3/last:macro", 2);
       (Paren_trailing_comma, "free-call:header", "elems:2/last:string", 2);
       (Brace_trailing_comma, "json-object", "elems:4/last:bool", 2);
       (Paren_trailing_comma, "free-call:header", "elems:2/last:string", 1);
       (Brace_trailing_comma, "match:change", "elems:2/last:number", 1);
       (Paren_trailing_comma, "path-call:write", "elems:2/last:string", 2);
       (Brace_trailing_comma, "match:change", "elems:3/last:call", 2);
       (Brace_trailing_comma, "json-object", "elems:1/last:block", 2);
       (Bracket_trailing_comma, "array:arg", "elems:5/last:string", 0);
       (Paren_trailing_comma, "macro:assert", "elems:3/last:call", 0);
       (Paren_trailing_comma, "macro:assert", "elems:4/last:call", 0)];
    htrl "cli/tests/exec_server.rs" "accept_parent_lifetime_websocket" 1041 true [];
    htrl "cli/tests/exec_server.rs" "registered_parent_lifetime_executor_public_key" 1054 true [];
    htrl "cli/tests/exec_server.rs" "proxy_parent_lifetime_relay" 1069 true [];
    htrl "cli/tests/exec_server.rs" "send_json_line" 1241 true [];
    htrl "cli/tests/exec_server.rs" "wait_for_response" 1300 true [];
    htrl "cli/tests/exec_server.rs" "assert_metric_point" 1320 false [];

    (* cli/tests/features.rs *)
    htrl "cli/tests/features.rs" "codex_command" 22 false [];

    (* cli/tests/login.rs *)
    htrl "cli/tests/login.rs" "codex_command" 33 false [];
    htrl "cli/tests/login.rs" "workload_identity_command" 39 false [];
    htrl "cli/tests/login.rs" "write_file_auth_config" 51 false
      [(Paren_trailing_comma, "path-call:write", "elems:2/last:string", 0)];
    htrl "cli/tests/login.rs" "read_auth_json" 59 false [];

    (* cli/tests/marketplace_add.rs *)
    htrl "cli/tests/marketplace_add.rs" "codex_command" 11 false [];
    htrl "cli/tests/marketplace_add.rs" "write_marketplace_source" 17 false
      [(Paren_trailing_comma, "path-call:write", "elems:2/last:string", 0);
       (Paren_trailing_comma, "path-call:write", "elems:2/last:string", 0)];

    (* cli/tests/marketplace_remove.rs *)
    htrl "cli/tests/marketplace_remove.rs" "codex_command" 12 false [];
    htrl "cli/tests/marketplace_remove.rs" "configured_marketplace_update" 18 false
      [(Brace_trailing_comma, "struct:MarketplaceConfigUpdate", "elems:4/last:array", 1)];
    htrl "cli/tests/marketplace_remove.rs" "write_installed_marketplace" 27 false [];

    (* cli/tests/marketplace_upgrade.rs *)
    htrl "cli/tests/marketplace_upgrade.rs" "codex_command" 10 false [];

    (* cli/tests/mcp_add_remove.rs *)
    htrl "cli/tests/mcp_add_remove.rs" "codex_command" 17 false [];

    (* cli/tests/mcp_list.rs *)
    htrl "cli/tests/mcp_list.rs" "codex_command" 32 false [];
    htrl "cli/tests/mcp_list.rs" "configure_http_oauth_server" 38 true
      [(Paren_trailing_comma, "method-call:insert", "elems:2/last:try", 0)];

    (* cli/tests/mcp_login.rs *)
    htrl "cli/tests/mcp_login.rs" "new" 41 true [];
    htrl "cli/tests/mcp_login.rs" "with_scopes" 45 true
      [(Paren_trailing_comma, "path-call:write", "elems:2/last:macro", 0);
       (Brace_trailing_comma, "struct:Self", "elems:3/last:name", 1)];
    htrl "cli/tests/mcp_login.rs" "mount_oauth" 75 true
      [(Brace_trailing_comma, "json-object", "elems:8/last:array", 1);
       (Brace_trailing_comma, "json-object", "elems:4/last:string", 1)];
    htrl "cli/tests/mcp_login.rs" "mount_resource_metadata" 112 true
      [(Brace_trailing_comma, "json-object", "elems:3/last:name", 1)];
    htrl "cli/tests/mcp_login.rs" "start" 136 true
      [(Paren_trailing_comma, "free-call:timeout", "elems:2/last:call", 3);
       (Brace_trailing_comma, "struct:Login", "elems:4/last:name", 1)];
    htrl "cli/tests/mcp_login.rs" "read_authorization_url" 173 true [];
    htrl "cli/tests/mcp_login.rs" "callback" 201 false [];
    htrl "cli/tests/mcp_login.rs" "finish" 212 true
      [(Paren_trailing_comma, "macro:try_join", "elems:2/last:call", 1)];
    htrl "cli/tests/mcp_login.rs" "assert_no_browser_exchanges_pasted_callback_and_saves_credentials" 332 true
      [(Bracket_trailing_comma, "array:arg", "elems:5/last:tuple", 0);
       (Paren_trailing_comma, "path-call:read", "elems:1/last:call", 0);
       (Brace_trailing_comma, "json-object", "elems:8/last:array", 1)];

    (* cli/tests/plugin_cli.rs *)
    htrl "cli/tests/plugin_cli.rs" "marketplace_list_row" 38 false [];
    htrl "cli/tests/plugin_cli.rs" "codex_command" 46 false [];
    htrl "cli/tests/plugin_cli.rs" "codex_command_in" 53 false [];
    htrl "cli/tests/plugin_cli.rs" "configured_local_marketplace" 59 false
      [(Brace_trailing_comma, "struct:MarketplaceConfigUpdate", "elems:4/last:array", 1)];
    htrl "cli/tests/plugin_cli.rs" "write_plugins_enabled_config" 68 false
      [(Paren_trailing_comma, "path-call:write", "elems:2/last:string", 0)];
    htrl "cli/tests/plugin_cli.rs" "write_marketplace_source_with_manifest" 78 false
      [(Paren_trailing_comma, "path-call:write", "elems:2/last:name", 0);
       (Paren_trailing_comma, "path-call:write", "elems:2/last:string", 0)];
    htrl "cli/tests/plugin_cli.rs" "write_marketplace_source" 99 false
      [(Paren_trailing_comma, "free-call:write_marketplace_source_with_manifest", "elems:2/last:string", 0)];
    htrl "cli/tests/plugin_cli.rs" "write_marketplace_source_with_explicit_empty_products" 117 false
      [(Paren_trailing_comma, "free-call:write_marketplace_source_with_manifest", "elems:2/last:string", 0)];
    htrl "cli/tests/plugin_cli.rs" "setup_local_marketplace" 138 false
      [(Paren_trailing_comma, "free-call:record_user_marketplace", "elems:3/last:call", 0)];
    htrl "cli/tests/plugin_cli.rs" "setup_unconfigured_local_marketplace" 152 false [];
    htrl "cli/tests/plugin_cli.rs" "setup_local_marketplace_with_explicit_empty_products" 160 false
      [(Paren_trailing_comma, "free-call:record_user_marketplace", "elems:3/last:call", 0)];
    htrl "cli/tests/plugin_cli.rs" "setup_configured_marketplace_without_manifest" 174 false
      [(Paren_trailing_comma, "free-call:record_user_marketplace", "elems:3/last:call", 0)];
    htrl "cli/tests/plugin_cli.rs" "setup_configured_marketplace_with_malformed_manifest" 187 false
      [(Paren_trailing_comma, "path-call:write", "elems:2/last:string", 0);
       (Paren_trailing_comma, "free-call:record_user_marketplace", "elems:3/last:call", 0)];
    htrl "cli/tests/plugin_cli.rs" "setup_local_marketplace_with_implicit_system_roots" 209 false
      [(Paren_trailing_comma, "free-call:record_user_marketplace", "elems:3/last:call", 0);
       (Paren_trailing_comma, "free-call:record_user_marketplace", "elems:3/last:call", 0)];
    htrl "cli/tests/plugin_cli.rs" "setup_custom_marketplace_under_implicit_system_root" 244 false
      [(Paren_trailing_comma, "free-call:record_user_marketplace", "elems:3/last:call", 0)];
    htrl "cli/tests/plugin_cli.rs" "remove_installed_plugin_config" 264 false [];
    htrl "cli/tests/plugin_cli.rs" "setup_configured_local_marketplace_with_missing_source" 288 false
      [(Paren_trailing_comma, "path-call:write", "elems:2/last:string", 0)];
    htrl "cli/tests/plugin_cli.rs" "setup_configured_local_marketplace_with_invalid_name" 302 false
      [(Paren_trailing_comma, "path-call:write", "elems:2/last:string", 0)];
    htrl "cli/tests/plugin_cli.rs" "assert_configured_marketplace_snapshot_failure" 317 false
      [(Paren_trailing_comma, "free-call:contains", "elems:1/last:string", 0)];
    htrl "cli/tests/plugin_cli.rs" "assert_marketplace_failure" 332 false [];
    htrl "cli/tests/plugin_cli.rs" "assert_plugin_list_succeeds_when_stdout_closes_early" 654 true
      [(Brace_trailing_comma, "json-object", "elems:2/last:block", 2);
       (Paren_trailing_comma, "free-call:write_marketplace_source_with_manifest", "elems:2/last:call", 0);
       (Paren_trailing_comma, "macro:assert", "elems:4/last:call", 0)];
    htrl "cli/tests/plugin_cli.rs" "sample_remote_plugin_bundle" 1194 false
      [(Paren_trailing_comma, "tuple", "elems:2/last:string", 0);
       (Paren_trailing_comma, "tuple", "elems:2/last:string", 0);
       (Bracket_trailing_comma, "array:for-in", "elems:2/last:tuple", 0)];
    htrl "cli/tests/plugin_cli.rs" "new" 1222 true
      [(Paren_trailing_comma, "path-call:write", "elems:2/last:macro", 0);
       (Paren_trailing_comma, "free-call:write_chatgpt_auth", "elems:3/last:path", 0);
       (Paren_trailing_comma, "method-call:set_body_json", "elems:1/last:macro", 0);
       (Brace_trailing_comma, "struct:Self", "elems:3/last:name", 1)];
    htrl "cli/tests/plugin_cli.rs" "write_local_curated_marketplace" 1262 false
      [(Paren_trailing_comma, "path-call:write", "elems:2/last:string", 0);
       (Paren_trailing_comma, "path-call:write", "elems:2/last:call", 0)];
    htrl "cli/tests/plugin_cli.rs" "run" 1295 true [];
    htrl "cli/tests/plugin_cli.rs" "success" 1309 true [];
    htrl "cli/tests/plugin_cli.rs" "expected_remote_installation" 1320 false [];

    (* cli/tests/queue.rs *)
    htrl "cli/tests/queue.rs" "socket_test_home" 31 false [];
    htrl "cli/tests/queue.rs" "respond_to_queue_request" 40 true
      [(Brace_trailing_comma, "json-object", "elems:2/last:name", 2);
       (Brace_trailing_comma, "json-object", "elems:2/last:block", 1);
       (Brace_trailing_comma, "json-object", "elems:3/last:array", 4);
       (Brace_trailing_comma, "json-object", "elems:1/last:block", 3);
       (Brace_trailing_comma, "json-object", "elems:2/last:block", 2);
       (Brace_trailing_comma, "json-object", "elems:2/last:block", 2);
       (Brace_trailing_comma, "json-object", "elems:2/last:string", 3);
       (Brace_trailing_comma, "json-object", "elems:2/last:block", 2);
       (Brace_trailing_comma, "match:response", "elems:3/last:macro", 1);
       (Paren_trailing_comma, "tuple", "elems:2/last:macro", 1);
       (Paren_trailing_comma, "tuple", "elems:2/last:macro", 1);
       (Bracket_trailing_comma, "array:for-in", "elems:2/last:tuple", 1)];
    htrl "cli/tests/queue.rs" "run_remote_queue_command" 225 true
      [(Paren_trailing_comma, "path-call:write", "elems:2/last:string", 0);
       (Bracket_trailing_comma, "array:block-tail", "elems:5/last:string", 1);
       (Bracket_trailing_comma, "array:block-tail", "elems:5/last:string", 1)];
    htrl "cli/tests/queue.rs" "wait_for_socket" 273 true [];
    htrl "cli/tests/queue.rs" "assert_queue_rejects_daemon_bypass" 991 true
      [(Paren_trailing_comma, "path-call:create_dir_all", "elems:1/last:try", 0)];

    (* cli/tests/rollout_trace.rs *)
    htrl "cli/tests/rollout_trace.rs" "reduce_with_recording_binary" 333 true
      [(Paren_trailing_comma, "path-call:open", "elems:1/last:call", 0)];

    (* cli/tests/sandbox_cloud_config.rs *)
    htrl "cli/tests/sandbox_cloud_config.rs" "run_cloud_sandbox" 253 true
      [(Paren_trailing_comma, "macro:assert", "elems:2/last:string", 1)];
    htrl "cli/tests/sandbox_cloud_config.rs" "run_cloud_sandbox_command" 271 true
      [(Paren_trailing_comma, "macro:format", "elems:1/last:string", 0);
       (Paren_trailing_comma, "path-call:write", "elems:2/last:macro", 0);
       (Paren_trailing_comma, "tuple", "elems:2/last:call", 0);
       (Paren_trailing_comma, "tuple", "elems:2/last:call", 0);
       (Bracket_trailing_comma, "vec-macro", "elems:2/last:tuple", 0);
       (Paren_trailing_comma, "free-call:load_config_toml_with_layer_stack", "elems:4/last:call", 0);
       (Paren_trailing_comma, "free-call:write_chatgpt_auth", "elems:3/last:path", 0);
       (Paren_trailing_comma, "macro:assert", "elems:5/last:name", 0)];

    (* cli/tests/sandbox_network_proxy.rs *)
    htrl "cli/tests/sandbox_network_proxy.rs" "sandbox_unavailable" 18 false [];

    (* cli/tests/sandbox_tty.rs *)
    htrl "cli/tests/sandbox_tty.rs" "run_probe" 93 true
      [(Paren_trailing_comma, "free-call:spawn_pty_process", "elems:7/last:call", 0)];

    (* cli/tests/shared_sandbox_launcher.rs *)
    htrl "cli/tests/shared_sandbox_launcher.rs" "sandbox_available" 29 false [];
    htrl "cli/tests/shared_sandbox_launcher.rs" "sandbox_available" 46 false
      [(Paren_trailing_comma, "path-call:write", "elems:2/last:string", 0)];
    htrl "cli/tests/shared_sandbox_launcher.rs" "spawn_launcher" 95 false
      [(Paren_trailing_comma, "path-call:write", "elems:2/last:string", 0)];
    htrl "cli/tests/shared_sandbox_launcher.rs" "start_launcher" 111 true [];
    htrl "cli/tests/shared_sandbox_launcher.rs" "next_event" 120 true [];
    htrl "cli/tests/shared_sandbox_launcher.rs" "stop_launcher" 160 true [];

    (* cli/tests/update.rs *)
    htrl "cli/tests/update.rs" "codex_command" 6 false [];

    (* cli/tests/worktree.rs *)
    htrl "cli/tests/worktree.rs" "git" 20 false
      [(Bracket_trailing_comma, "array:arg", "elems:4/last:string", 0)];
    htrl "cli/tests/worktree.rs" "feed" 44 false [];
    htrl "cli/tests/worktree.rs" "rejected_start" 77 true
      [(Brace_trailing_comma, "struct-variant:TerminalSize", "elems:2/last:number", 1);
       (Paren_trailing_comma, "path-call:spawn_pty_process", "elems:7/last:call", 0)];
    htrl "cli/tests/worktree.rs" "worktree_start_and_fork" 151 true
      [(Paren_trailing_comma, "path-call:write", "elems:2/last:string", 0);
       (Paren_trailing_comma, "path-call:write", "elems:2/last:string", 0);
       (Paren_trailing_comma, "path-call:write", "elems:2/last:string", 0);
       (Paren_trailing_comma, "free-call:git", "elems:2/last:array", 0);
       (Paren_trailing_comma, "path-call:write", "elems:2/last:macro", 0);
       (Paren_trailing_comma, "path-call:write", "elems:2/last:string", 0);
       (Paren_trailing_comma, "path-call:write", "elems:2/last:string", 0);
       (Paren_trailing_comma, "path-call:write_chatgpt_auth", "elems:3/last:path", 0);
       (Paren_trailing_comma, "method-call:insert", "elems:2/last:call", 0);
       (Bracket_trailing_comma, "array:for-in", "elems:9/last:string", 0);
       (Paren_trailing_comma, "path-call:write", "elems:2/last:string", 1);
       (Bracket_trailing_comma, "vec-macro", "elems:6/last:call", 0);
       (Bracket_trailing_comma, "array:for-in", "elems:5/last:tuple", 0);
       (Paren_trailing_comma, "path-call:write", "elems:2/last:string", 2);
       (Bracket_trailing_comma, "array:borrow", "elems:5/last:string", 2);
       (Paren_trailing_comma, "free-call:git", "elems:2/last:array", 2);
       (Paren_trailing_comma, "path-call:path", "elems:1/last:string", 1);
       (Paren_trailing_comma, "free-call:git", "elems:2/last:array", 3);
       (Bracket_trailing_comma, "array:arg", "elems:4/last:block", 2);
       (Bracket_trailing_comma, "array:arg", "elems:4/last:macro", 2);
       (Paren_trailing_comma, "method-call:insert", "elems:2/last:call", 3);
       (Paren_trailing_comma, "free-call:rejected_start", "elems:5/last:string", 3);
       (Bracket_trailing_comma, "array:arg", "elems:2/last:macro", 2);
       (Paren_trailing_comma, "free-call:rejected_start", "elems:5/last:string", 2);
       (Paren_trailing_comma, "method-call:insert", "elems:2/last:call", 2);
       (Brace_trailing_comma, "struct-variant:TerminalSize", "elems:2/last:number", 2);
       (Paren_trailing_comma, "path-call:spawn_pty_process", "elems:7/last:call", 1);
       (Paren_trailing_comma, "path-call:from_string", "elems:1/last:try", 3);
       (Brace_trailing_comma, "struct-variant:TerminalSize", "elems:2/last:number", 5);
       (Bracket_trailing_comma, "array:for-in", "elems:3/last:tuple", 3);
       (Paren_trailing_comma, "tuple", "elems:2/last:try", 3);
       (Paren_trailing_comma, "tuple", "elems:2/last:block", 2);
       (Bracket_trailing_comma, "array:arg", "elems:11/last:tuple", 2);
       (Bracket_trailing_comma, "array:arg", "elems:3/last:tuple", 3);
       (Paren_trailing_comma, "tuple", "elems:2/last:try", 4);
       (Brace_trailing_comma, "match:reason", "elems:1/last:macro", 4);
       (Brace_trailing_comma, "match:mode", "elems:4/last:call", 2);
       (Paren_trailing_comma, "macro:assert_eq", "elems:2/last:name", 1);
       (Paren_trailing_comma, "path-call:new_for_testing", "elems:1/last:try", 2);
       (Paren_trailing_comma, "method-call:replace", "elems:2/last:string", 2);
       (Paren_trailing_comma, "path-call:write", "elems:2/last:call", 2);
       (Bracket_trailing_comma, "array:borrow", "elems:6/last:call", 2);
       (Paren_trailing_comma, "free-call:rejected_start", "elems:5/last:string", 2);
       (Bracket_trailing_comma, "array:borrow", "elems:6/last:call", 2);
       (Paren_trailing_comma, "free-call:rejected_start", "elems:5/last:string", 2);
       (Paren_trailing_comma, "free-call:git", "elems:2/last:array", 2);
       (Bracket_trailing_comma, "array:borrow", "elems:5/last:string", 0);
       (Paren_trailing_comma, "free-call:git", "elems:2/last:array", 0);
       (Bracket_trailing_comma, "array:borrow", "elems:6/last:call", 0);
       (Paren_trailing_comma, "free-call:rejected_start", "elems:5/last:string", 0)];
    htrl "cli/tests/worktree.rs" "drop" 279 false [];

    (* exec/tests/event_processor_with_json_output.rs *)
    htrl "exec/tests/event_processor_with_json_output.rs" "final_answer_events" 1596 false
      [(Brace_trailing_comma, "struct:AgentMessageItem", "elems:2/last:name", 3);
       (Brace_trailing_comma, "struct:ExecThreadItem", "elems:2/last:call", 2);
       (Brace_trailing_comma, "struct:ItemCompletedEvent", "elems:1/last:struct", 1);
       (Brace_trailing_comma, "struct:TurnCompletedEvent", "elems:1/last:call", 1);
       (Bracket_trailing_comma, "vec-macro", "elems:2/last:call", 0)];
    htrl "exec/tests/event_processor_with_json_output.rs" "check_streamed_final_message" 1831 false
      [(Brace_trailing_comma, "struct-variant:AgentMessage", "elems:9/last:name", 1);
       (Paren_trailing_comma, "path-call:new", "elems:5/last:number", 0);
       (Paren_trailing_comma, "path-call:ItemCompleted", "elems:1/last:call", 0);
       (Brace_trailing_comma, "struct:Turn", "elems:10/last:name", 2);
       (Brace_trailing_comma, "struct:TurnCompletedNotification", "elems:2/last:struct", 1);
       (Paren_trailing_comma, "path-call:TurnCompleted", "elems:1/last:struct", 0);
       (Brace_trailing_comma, "struct:TurnCompletedEvent", "elems:1/last:call", 2);
       (Brace_trailing_comma, "struct:CollectedThreadEvents", "elems:2/last:path", 1)];

    (* exec/tests/suite/approval_policy.rs *)
    htrl "exec/tests/suite/approval_policy.rs" "run_exec_with_config" 7 true
      [(Bracket_trailing_comma, "vec-macro", "elems:3/last:call", 0)];
    htrl "exec/tests/suite/approval_policy.rs" "run_exec_with_auto_review_config" 34 true
      [(Paren_trailing_comma, "free-call:run_exec_with_config", "elems:2/last:name", 0)];

    (* exec/tests/suite/completion_backfill_tests.rs *)
    htrl "exec/tests/suite/completion_backfill_tests.rs" "body_contains" 17 false [];

    (* exec/tests/suite/daybreak.rs *)
    htrl "exec/tests/suite/daybreak.rs" "started_thread" 9 false [];
    htrl "exec/tests/suite/daybreak.rs" "configured_daybreak_exec" 225 true
      [(Paren_trailing_comma, "macro:concat", "elems:3/last:string", 0);
       (Paren_trailing_comma, "path-call:write", "elems:2/last:try", 0);
       (Paren_trailing_comma, "path-call:write", "elems:2/last:try", 0);
       (Paren_trailing_comma, "path-call:write", "elems:2/last:macro", 0)];

    (* exec/tests/suite/ephemeral.rs *)
    htrl "exec/tests/suite/ephemeral.rs" "exec_sse_response" 10 false
      [(Bracket_trailing_comma, "vec-macro", "elems:3/last:call", 0)];
    htrl "exec/tests/suite/ephemeral.rs" "session_rollout_count" 18 false [];

    (* exec/tests/suite/resume.rs *)
    htrl "exec/tests/suite/resume.rs" "find_session_file_containing_marker" 20 false
      [(Brace_trailing_comma, "match:entry", "elems:2/last:name", 2)];
    htrl "exec/tests/suite/resume.rs" "extract_conversation_id" 68 false [];
    htrl "exec/tests/suite/resume.rs" "last_user_image_count" 80 false [];
    htrl "exec/tests/suite/resume.rs" "exec_sse_response" 113 false
      [(Bracket_trailing_comma, "vec-macro", "elems:3/last:call", 0)];
    htrl "exec/tests/suite/resume.rs" "mount_exec_responses" 123 true [];

    (* exec/tests/suite/sandbox.rs *)
    htrl "exec/tests/suite/sandbox.rs" "spawn_command_under_sandbox" 15 true
      [(Paren_trailing_comma, "variant:Some", "elems:1/last:try", 0);
       (Brace_trailing_comma, "struct:ExecParams", "elems:11/last:name", 1);
       (Paren_trailing_comma, "free-call:build_exec_request", "elems:8/last:bool", 0)];
    htrl "exec/tests/suite/sandbox.rs" "linux_sandbox_test_env" 101 true
      [(Paren_trailing_comma, "free-call:can_apply_linux_sandbox_policy", "elems:4/last:call", 0)];
    htrl "exec/tests/suite/sandbox.rs" "can_apply_linux_sandbox_policy" 124 true
      [(Paren_trailing_comma, "free-call:spawn_command_under_sandbox", "elems:6/last:name", 0)];
    htrl "exec/tests/suite/sandbox.rs" "unix_sock_body" 419 false
      [(Paren_trailing_comma, "path-call:recvfrom", "elems:6/last:call", 1)];
    htrl "exec/tests/suite/sandbox.rs" "run_code_under_sandbox" 505 true
      [(Paren_trailing_comma, "free-call:spawn_command_under_sandbox", "elems:6/last:call", 1)];

    (* exec/tests/suite/seatbelt.rs *)
    htrl "exec/tests/suite/seatbelt.rs" "workspace_fixture" 122 false
      [(Paren_trailing_comma, "path-call:from_absolute_path", "elems:1/last:call", 0)];
    htrl "exec/tests/suite/seatbelt.rs" "permission_profile" 133 false
      [(Paren_trailing_comma, "path-call:new", "elems:2/last:path", 0);
       (Paren_trailing_comma, "method-call:extend", "elems:1/last:call", 0);
       (Paren_trailing_comma, "path-call:from_runtime_permissions", "elems:2/last:path", 0)];
    htrl "exec/tests/suite/seatbelt.rs" "denied_glob_profile" 154 false
      [(Paren_trailing_comma, "tuple", "elems:2/last:path", 0);
       (Paren_trailing_comma, "free-call:permission_profile", "elems:2/last:array", 0)];
    htrl "exec/tests/suite/seatbelt.rs" "run_sandboxed_command" 164 true
      [(Paren_trailing_comma, "free-call:spawn_command_under_sandbox", "elems:6/last:call", 0)];
    htrl "exec/tests/suite/seatbelt.rs" "run_path_command" 184 true
      [(Paren_trailing_comma, "free-call:run_sandboxed_command", "elems:3/last:name", 0)];
    htrl "exec/tests/suite/seatbelt.rs" "assert_denied_read" 198 true [];
    htrl "exec/tests/suite/seatbelt.rs" "assert_file_contents" 212 false [];
    htrl "exec/tests/suite/seatbelt.rs" "run_shell_command" 216 true
      [(Bracket_trailing_comma, "vec-macro", "elems:5/last:call", 0);
       (Paren_trailing_comma, "free-call:run_sandboxed_command", "elems:3/last:name", 0)];
    htrl "exec/tests/suite/seatbelt.rs" "run_after_policy_applied" 236 true
      [(Bracket_trailing_comma, "vec-macro", "elems:7/last:call", 0);
       (Paren_trailing_comma, "free-call:spawn_command_under_sandbox", "elems:6/last:call", 0)];

    (* exec/tests/suite/server_error_exit.rs *)
    htrl "exec/tests/suite/server_error_exit.rs" "command" 33 false
      [(Brace_trailing_comma, "match:self", "elems:2/last:call", 1)];
    htrl "exec/tests/suite/server_error_exit.rs" "check_sigterm_cleanup" 102 true
      [(Brace_trailing_comma, "json-object", "elems:4/last:number", 1);
       (Bracket_trailing_comma, "vec-macro", "elems:2/last:call", 0);
       (Paren_trailing_comma, "path-call:mount_sse_once", "elems:2/last:call", 0);
       (Brace_trailing_comma, "select-macro", "elems:2/last:macro", 1);
       (Brace_trailing_comma, "match:pipe", "elems:2/last:call", 1)];

    (* exec/tests/suite/worktree.rs *)
    htrl "exec/tests/suite/worktree.rs" "git" 24 false
      [(Bracket_trailing_comma, "array:arg", "elems:4/last:string", 0)];
    htrl "exec/tests/suite/worktree.rs" "started_thread" 43 false [];
  ]

let live_helper_trailing_comma_case_count =
  List.length live_helper_trailing_comma_cases

let key file name line =
  file ^ "\t" ^ name ^ "\t" ^ string_of_int line

let row_keys =
  List.sort String.compare
    (List.map
       (fun c -> key c.htrl_file c.htrl_name c.htrl_line)
       live_helper_trailing_comma_cases)

let all_entries =
  List.concat_map (fun c -> c.htrl_entries)
    live_helper_trailing_comma_cases

let kind_count kind =
  List.length
    (List.filter (fun (k, _, _, _) -> k = kind)
       all_entries)

let kind_cases kind =
  List.length
    (List.filter
       (fun c ->
         List.exists (fun (k, _, _, _) -> k = kind)
           c.htrl_entries)
       live_helper_trailing_comma_cases)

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

let kind_subject_count kind subject =
  List.length
    (List.filter
       (fun (k, s, _, _) -> k = kind && s = subject)
       all_entries)

let kind_detail_count kind detail =
  List.length
    (List.filter
       (fun (k, _, d, _) -> k = kind && d = detail)
       all_entries)

let kind_detail_contains_count kind needle =
  List.length
    (List.filter
       (fun (k, _, d, _) -> k = kind && contains d needle)
       all_entries)

let detail_contains_count needle =
  List.length
    (List.filter
       (fun (_, _, d, _) -> contains d needle)
       all_entries)

let distinct strings =
  List.length (List.sort_uniq String.compare strings)

let subject_counts =
  List.map
    (fun s -> (s, subject_count s))
    (List.sort_uniq String.compare
       (List.map (fun (_, s, _, _) -> s) all_entries))

let domain_entries domain =
  List.fold_left
    (fun acc c ->
      acc
      + if domain_of_file c.htrl_file = domain then
          List.length c.htrl_entries
        else 0)
    0 live_helper_trailing_comma_cases

let domain_kind_count domain kind =
  List.fold_left
    (fun acc c ->
      acc
      + if domain_of_file c.htrl_file = domain then
          List.length
            (List.filter
               (fun (k, _, _, _) -> k = kind)
               c.htrl_entries)
        else 0)
    0 live_helper_trailing_comma_cases

let domain_rows domain =
  List.length
    (List.filter
       (fun c -> domain_of_file c.htrl_file = domain)
       live_helper_trailing_comma_cases)

let domain_cases_with_entries domain =
  List.length
    (List.filter
       (fun c ->
         domain_of_file c.htrl_file = domain
         && c.htrl_entries <> [])
       live_helper_trailing_comma_cases)

let cases_with_kind_count n =
  List.length
    (List.filter
       (fun c ->
         List.length
           (List.sort_uniq compare
              (List.map (fun (k, _, _, _) -> k)
                 c.htrl_entries))
         = n)
       live_helper_trailing_comma_cases)

let entries_of_async async_ =
  List.fold_left
    (fun acc c ->
      acc
      + if c.htrl_async = async_ then
          List.length c.htrl_entries
        else 0)
    0 live_helper_trailing_comma_cases

let max_entries kind_opt =
  List.fold_left
    (fun acc c ->
      max acc
        (List.length
           (List.filter
              (fun (k, _, _, _) ->
                match kind_opt with
                | None -> true
                | Some kind -> k = kind)
              c.htrl_entries)))
    0 live_helper_trailing_comma_cases

let depth_count n =
  List.length
    (List.filter (fun (_, _, _, d) -> d = n)
       all_entries)


let live_helper_trailing_comma_goldens_check () =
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
  let round55_keys =
    List.sort String.compare
      (List.map
         (fun c ->
           let open
             Codex_cli_live_test_helper_comment_surface
           in
           key c.hcmt_file c.hcmt_name c.hcmt_line)
         Codex_cli_live_test_helper_comment_surface
         .live_helper_comment_cases)
  in
  [
    ( "141 helper rows, set equals round-20 Helper_fn \
       registry and round-55 rows",
      live_helper_trailing_comma_case_count = 141
      && row_keys = registry_keys
      && row_keys = round55_keys );
    ( "row order and async flags agree with round 55, \
       55 async",
      List.length
        (List.filter (fun c -> c.htrl_async)
           live_helper_trailing_comma_cases)
      = 55
      && List.for_all2
           (fun c d ->
             let open
               Codex_cli_live_test_helper_comment_surface
             in
             c.htrl_file = d.hcmt_file
             && c.htrl_name = d.hcmt_name
             && c.htrl_line = d.hcmt_line
             && c.htrl_async = d.hcmt_async)
           live_helper_trailing_comma_cases
           Codex_cli_live_test_helper_comment_surface
           .live_helper_comment_cases );
    ( "251 entries in 78 helpers, 63 spelling none",
      List.length all_entries = 251
      && List.length
           (List.filter
              (fun c -> c.htrl_entries <> [])
              live_helper_trailing_comma_cases)
         = 78 );
    ( "async 177 against sync 74 entries, 39 async \
       and 39 sync helpers carrying",
      entries_of_async true = 177
      && entries_of_async false = 74
      && List.length
           (List.filter
              (fun c -> c.htrl_async && c.htrl_entries <> [])
              live_helper_trailing_comma_cases)
         = 39
      && List.length
           (List.filter
              (fun c ->
                (not c.htrl_async) && c.htrl_entries <> [])
              live_helper_trailing_comma_cases)
         = 39 );
    ( "185 integration, 48 exec, 8 support, 10 doctor \
       entries",
      domain_entries Integration_helper = 185
      && domain_entries Exec_helper = 48
      && domain_entries Support_helper = 8
      && domain_entries Doctor_helper = 10 );
    ( "95/32/5/9 rows, 49/23/4/2 carrying entries by \
       domain",
      domain_rows Integration_helper = 95
      && domain_rows Exec_helper = 32
      && domain_rows Doctor_helper = 5
      && domain_rows Support_helper = 9
      && domain_cases_with_entries Integration_helper
         = 49
      && domain_cases_with_entries Exec_helper = 23
      && domain_cases_with_entries Doctor_helper = 4
      && domain_cases_with_entries Support_helper
         = 2 );
    ( "39 files define helpers, 29 carry entries",
      distinct
        (List.map (fun c -> c.htrl_file)
           live_helper_trailing_comma_cases)
      = 39
      && distinct
           (List.map (fun c -> c.htrl_file)
              (List.filter
                 (fun c -> c.htrl_entries <> [])
                 live_helper_trailing_comma_cases))
         = 29 );
    ( "max 50 entries in one helper, top two hold 72",
      max_entries None = 50
      && List.fold_left
           (fun acc c ->
             acc
             + if
                 c.htrl_name = "worktree_start_and_fork"
                 || c.htrl_name = "daemon_startup"
               then List.length c.htrl_entries
               else 0)
           0 live_helper_trailing_comma_cases
         = 72 );
    ( "Paren_trailing_comma 150 in 63: path-call 71, \
       free-call 41, macro and tuple 13 each",
      kind_count Paren_trailing_comma = 150
      && kind_cases Paren_trailing_comma = 63
      && List.length
           (List.filter
              (fun (_, s, _, _) -> contains s "path-call:")
              all_entries)
         = 71
      && List.length
           (List.filter
              (fun (_, s, _, _) -> contains s "free-call:")
              all_entries)
         = 41
      && subject_count "tuple" = 13
      && kind_subject_count Paren_trailing_comma
           "path-call:write"
         = 43
      && subject_count "method-call:insert" = 5 );
    ( "Bracket_trailing_comma 39 in 22: array 27, \
       vec-macro 12, aggregate subset 52 with tuple",
      kind_count Bracket_trailing_comma = 39
      && kind_cases Bracket_trailing_comma = 22
      && subject_count "vec-macro" = 12
      && subject_count "array:for-in" = 10
      && subject_count "array:arg" = 9
      && subject_count "array:borrow" = 6
      && subject_count "tuple"
         + kind_count Bracket_trailing_comma
         = 52 );
    ( "Brace_trailing_comma 62 in 27: json-object 23, \
       struct Self 6, select-macro 1, never depth 0",
      kind_count Brace_trailing_comma = 62
      && kind_cases Brace_trailing_comma = 27
      && subject_count "json-object" = 23
      && subject_count "struct:Self" = 6
      && subject_count "struct-variant:TerminalSize"
         = 4
      && subject_count "select-macro" = 1
      && List.for_all
           (fun (k, _, _, d) ->
             k <> Brace_trailing_comma || d >= 1)
           all_entries );
    ( "match containers 13, scrutinee change 3; \
       variant Some 2 the only variant parens",
      List.length
        (List.filter
           (fun (_, s, _, _) -> contains s "match:")
           all_entries)
      = 13
      && List.length
           (List.filter
              (fun (_, s, _, _) -> contains s "struct:")
              all_entries)
         = 19
      && subject_count "match:change" = 3
      && subject_count "match:initial" = 2
      && subject_count "variant:Some" = 2
      && subject_count "macro:assert" = 5
      && subject_count "macro:format" = 4 );
    ( "element counts elems:2 119, elems:1 31, \
       elems:3 35, widest elems:14 once",
      detail_contains_count "elems:2/" = 119
      && detail_contains_count "elems:1/" = 31
      && detail_contains_count "elems:3/" = 35
      && detail_contains_count "elems:5/" = 18
      && detail_contains_count "elems:14/" = 1 );
    ( "last tails string 62, call 72, name 23, macro \
       20, try 14, block 13, array 12, tuple 11",
      detail_contains_count "/last:string" = 62
      && detail_contains_count "/last:call" = 72
      && detail_contains_count "/last:name" = 23
      && detail_contains_count "/last:macro" = 20
      && detail_contains_count "/last:try" = 14
      && detail_contains_count "/last:block" = 13
      && detail_contains_count "/last:array" = 12
      && detail_contains_count "/last:tuple" = 11 );
    ( "detail mode elems:2/last:string 36, then \
       elems:2/last:call 27",
      detail_count "elems:2/last:string" = 36
      && detail_count "elems:2/last:call" = 27
      && detail_count "elems:2/last:macro" = 14
      && detail_count "elems:3/last:call" = 14 );
    ( "one kind 52 helpers, two 18, all three 8, \
       empty 63",
      cases_with_kind_count 1 = 52
      && cases_with_kind_count 2 = 18
      && cases_with_kind_count 3 = 8
      && cases_with_kind_count 0 = 63 );
    ( "83 distinct subjects, path-call:write 43 the \
       mode; 54 distinct details",
      distinct (List.map (fun (_, s, _, _) -> s)
                  all_entries)
      = 83
      && subject_count "path-call:write" = 43
      && subject_count "json-object" = 23
      && distinct (List.map (fun (_, _, d, _) -> d)
                     all_entries)
         = 54
      && detail_count "elems:2/last:string" = 36 );
    ( "support paren and brace only; doctor brace 1; \
       integration paren 114 and brace 42",
      domain_kind_count Support_helper
        Bracket_trailing_comma
      = 0
      && domain_kind_count Support_helper
           Paren_trailing_comma
         = 4
      && domain_kind_count Doctor_helper
           Brace_trailing_comma
         = 1
      && domain_kind_count Integration_helper
           Paren_trailing_comma
         = 114
      && domain_kind_count Integration_helper
           Brace_trailing_comma
         = 42
      && domain_kind_count Exec_helper
           Bracket_trailing_comma
         = 8 );
    ( "brace depth 0/1/2/3/4/5 as 128/63/41/15/3/1",
      depth_count 0 = 128
      && depth_count 1 = 63
      && depth_count 2 = 41
      && depth_count 3 = 15
      && depth_count 4 = 3
      && depth_count 5 = 1 );
  ]
