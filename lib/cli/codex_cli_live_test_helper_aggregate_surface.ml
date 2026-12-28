(* Cli completeness deepening round 47: live-test
   helper-body aggregate literal surface
   (2026-12-25; upstream 52baeae).

   Remaining untranscribed cli surface was 0; rounds
   20/22/24/26-46 transcribed the helper definitions,
   imports, attributes and helper-body async/time,
   filesystem, JSON, network, environment/
   configuration, process-launch, assertion/failure,
   text, collection/iterator, conversion/ownership,
   control-flow, macro-invocation, scalar-literal,
   binding, value-operator, projection, method-call,
   free/path-call, constructor/variant, borrow/
   reference and closure surfaces, but no round
   extracted the aggregate forms the 141 helper fns
   themselves spell -- the argv arrays handed to
   every command builder, the vec! event scripts,
   the (key, value) pairs the scenario tables are
   built from and the tuple destructures that take
   them apart, each previously counted only outside
   another round's taxonomy (round 41 registered
   the 308 [ tokens, round 39 the 16 tuple bindings
   and the one array binding, round 45 the 27 slice
   borrows, round 46 the 6 closure destructures).
   This module transcribes that surface 1:1 per
   helper, in body order, over all 67 live-test .rs
   files (string/comment/raw-string aware, nested
   fn bodies excluded from their parent and counted
   in their own row, closure bodies included,
   attribute spans excluded; the fn census
   reconciles exactly 565 = 424 cases + 141
   helpers, the (file, name, line) row set and
   order equal the round-20 Helper_fn set and the
   round-46 rows exactly with async agreement):
   301 entries in 70 helpers, the other 71 spelling
   no aggregate in-body.  Async-led: 36 of 55 async
   helpers carry entries (243) against 34 of 86
   sync (58).  Domains integration 251 entries in
   43 helpers, exec 38/20, doctor 8/4, support 4/3;
   27 of the 39 helper files carry entries; max 84
   in daemon_startup, then worktree_start_and_fork
   76 -- the two scenario helpers hold 160 of the
   301, packaged_daemon_launch 10 next.  The
   subject is the aggregate shape (elems:<n> for
   arrays and vec!, repeat for the [value; len]
   form, arity:<n> for tuples), the detail is
   ctx:<the position the aggregate sits in> plus
   trailing/object-elems/tuple-elems flags where
   the spelling carries them, the int is the brace
   depth of the opening bracket or paren inside
   the helper body (0 at body top level; struct
   and json! braces count, so it is syntactic
   nesting, not block nesting alone).

   - Array_literal 128 in 45 helpers, the argv and
     fixture-table spine: ctx arg 48 (the
     .args([..]) command lines), borrow 27 (the
     &[..] slices, 6 of them the empty &[]),
     json 23 (every one a json! value, 9 with
     object elements, 6 empty), for 17 (the
     scenario tables iterated in place, 8 with
     tuple elements), bind 6, block 5, mut-borrow
     2.  Subjects elems:3 29, elems:2 27, elems:1
     20, elems:4 13, elems:0 12, elems:5 11,
     repeat 6 (the zeroed read buffers), elems:6
     4, elems:9 3, elems:7/11/14 one each -- the
     14-element local_command flag table the
     widest.  Trailing comma on 27.
   - Vec_macro 21 in 16 helpers, every bracket
     macro in the helper bodies a vec!: elems:1
     7, elems:2 6, elems:3 4, elems:5 2, elems:6
     and elems:7 one each; trailing comma on 12,
     tuple elements on 5 (the override and
     permission pair lists).  Exec-led, the only
     kind that is: exec 12 against integration 9,
     doctor and support none.
   - Tuple_literal 111 in 25 helpers, arity:2 99,
     arity:3 7, arity:4 5 (the worktree backend
     flag matrix): ctx arg 55 (33 of them
     push_back/push_front scenario steps, the rest
     mostly Ok((..)) helper returns), elem 51 (the pairs
     inside the array and vec! tables above), arm
     2 (the InitialDaemon match), closure-body 2,
     tail 1 (workspace_fixture's returned pair).
     Trailing comma on 13.
   - Tuple_pattern 39 in 20 helpers, arity:2 34,
     arity:3 4, arity:4 1: ctx let 16 (the
     split_once and join destructures), for 9,
     let-ctor 8 (the if-let/while-let Some((..))
     and Ok((..)) extractions), closure 6 (the
     |(ready, _)| predicates).  No match-arm,
     parameter or nested-in-tuple tuple pattern
     anywhere; support spells none.
   - Tuple_type 2, both in daemon_startup and
     both arity:2: the VecDeque<(&str, &[u8])>
     step queue and the Vec<(&str, &[u8])> query
     list -- the only tuple types the helpers
     spell, each pairing a label with the slice
     type round 45 registered.  Subjects 15
     distinct, arity:2 135 the mode, elems:3 and
     elems:2 33 each, elems:1 27; the 6 subjects
     with >= 13 hold 254 of 301, elems:11 and
     elems:14 the only singletons.  Details 29
     distinct, ctx:arg 89 the mode, then ctx:elem
     42.  Depth 0 holds 118 entries, depth >= 4
     holds 18, max depth 8.  Kinds per helper: 47
     one, 12 two, 9 three, 1 four, 1 five
     (daemon_startup alone spells all five).
     Doctor spells 4 arrays, 3 tuple literals and
     1 tuple pattern; support 3 arrays and the
     one arity:3 Ok tuple in start.

   Outside the taxonomy, counted here: the 308 [
   tokens reconcile exactly as round 41 registered
   them -- 123 indexes (its Index surface) + 128
   array literals + 21 vec![ + 32 attribute
   brackets + 3 &[u8] slice types + 1 let-else
   [before, after] slice pattern; the tuple
   parens are 152 of the helper-body ( tokens,
   the rest call, constructor, grouping and empty
   parens (the Ok/Some tuple constructors are
   round 44's, the self.0 tuple fields round
   41's); no single-element (value,) tuple and no
   struct literal is an aggregate here (round 44
   counted the 19 struct literals).  Recheck of
   rounds 37/39/41/45/46 against this extractor
   (registered, earlier rounds not rewritten):
   round 41's bracket decomposition reproduces
   term for term, round 45's 27 slice borrows and
   6 empty &[] as the ctx:borrow arrays and its
   3 [u8] reference types as the excluded slice
   types, round 39's 16 Tuple_binding as the
   ctx:let patterns and its one Array_binding as
   the excluded slice pattern, round 46's 6
   closure destructures as the ctx:closure
   patterns, round 37's vec! 21 as the Vec_macro
   count.  The漏登记 is the aggregate layer
   itself: 301 arrays, vec! lists and tuple forms
   no round registered as a surface, in particular
   the 48 argument arrays, 51 element pairs and
   39 tuple destructures.  No production deviation
   found this round (test-only surface, no
   production cli code touched).  Goldens
   cross-check the row set against the round-20
   Helper_fn registry and the round-46 rows (exact
   set and order equality on file/name/line, async
   agreement), pin every aggregate and per-domain
   split, the subject/detail shapes and depths.
   Nothing here runs a test; live replay of the
   424 stays with the differential loop.

   Reuse: ococ has no codex live-test surface;
   nothing carried verbatim per lion criterion, no
   link to ocaml_opencode_lib.  New-write share:
   100% (helper aggregate data is upstream
   semantics copied 1:1; shapes, contexts and
   counts only, no string or fixture values). *)

type helper_aggregate_kind =
  | Array_literal
  | Vec_macro
  | Tuple_literal
  | Tuple_pattern
  | Tuple_type

type helper_aggregate_domain =
  | Doctor_helper
  | Integration_helper
  | Exec_helper
  | Support_helper

type live_helper_aggregate_case = {
  hag_file : string;
  hag_name : string;
  hag_line : int;
  hag_async : bool;
  hag_entries :
    (helper_aggregate_kind * string * string * int) list;
      (* kind, elems/arity shape, ctx detail,
         brace depth, in body order *)
}

let hag file name line async_ entries =
  {
    hag_file = file;
    hag_name = name;
    hag_line = line;
    hag_async = async_;
    hag_entries = entries;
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

let live_helper_aggregate_cases =
  [


    (* cli/tests/app_server.rs *)
    hag "cli/tests/app_server.rs" "codex_command" 14 false [];

    (* cli/tests/app_server_daemon/package.rs *)
    hag "cli/tests/app_server_daemon/package.rs" "packaged_daemon_launch" 21 false
      [(Array_literal, "elems:3", "ctx:for", 0); 
        (Array_literal, "elems:3", "ctx:for/trailing", 0); 
        (Array_literal, "elems:2", "ctx:for", 2); 
        (Array_literal, "elems:3", "ctx:arg", 0); 
        (Tuple_pattern, "arity:2", "ctx:let", 0); 
        (Tuple_literal, "arity:2", "ctx:arm", 1); 
        (Tuple_literal, "arity:2", "ctx:arm", 1); 
        (Array_literal, "elems:4", "ctx:arg", 1); 
        (Array_literal, "elems:5", "ctx:arg", 1); 
        (Array_literal, "elems:5", "ctx:arg", 1)];

    (* cli/tests/app_server_daemon/support.rs *)
    hag "cli/tests/app_server_daemon/support.rs" "new" 24 false [];
    hag "cli/tests/app_server_daemon/support.rs" "command" 75 false [];
    hag "cli/tests/app_server_daemon/support.rs" "lifecycle" 81 false
      [(Array_literal, "elems:3", "ctx:arg", 0)];
    hag "cli/tests/app_server_daemon/support.rs" "pid" 94 false [];
    hag "cli/tests/app_server_daemon/support.rs" "drop" 104 false [];
    hag "cli/tests/app_server_daemon/support.rs" "signal" 116 false [];
    hag "cli/tests/app_server_daemon/support.rs" "wait_for_exit" 126 false
      [(Array_literal, "elems:4", "ctx:arg", 1)];

    (* cli/tests/app_server_daemon_windows.rs *)
    hag "cli/tests/app_server_daemon_windows.rs" "drop" 56 false [];

    (* cli/tests/cloud_config.rs *)
    hag "cli/tests/cloud_config.rs" "for_backend" 59 true [];
    hag "cli/tests/cloud_config.rs" "new" 105 true
      [(Array_literal, "elems:1", "ctx:json/object-elems", 2)];
    hag "cli/tests/cloud_config.rs" "command" 142 false [];
    hag "cli/tests/cloud_config.rs" "output" 160 true [];
    hag "cli/tests/cloud_config.rs" "assert_user_config_unchanged" 173 false [];
    hag "cli/tests/cloud_config.rs" "mock_startup_bundle" 475 true
      [(Array_literal, "elems:1", "ctx:json/object-elems", 2)];
    hag "cli/tests/cloud_config.rs" "successful_json" 535 true [];
    hag "cli/tests/cloud_config.rs" "check_registration" 764 true
      [(Tuple_pattern, "arity:2", "ctx:let-ctor", 0); 
        (Array_literal, "elems:5", "ctx:borrow/trailing", 0)];

    (* cli/tests/common/remote_exec.rs *)
    hag "cli/tests/common/remote_exec.rs" "start" 38 true
      [(Array_literal, "elems:3", "ctx:borrow", 0); 
        (Tuple_literal, "arity:3", "ctx:arg/trailing", 0)];
    hag "cli/tests/common/remote_exec.rs" "caller_command" 109 false [];

    (* cli/tests/daemon_startup.rs *)
    hag "cli/tests/daemon_startup.rs" "check_terminal_resume_procfs" 16 false
      [(Tuple_pattern, "arity:2", "ctx:for", 0); 
        (Array_literal, "elems:3", "ctx:for/trailing/tuple-elems", 0); 
        (Tuple_literal, "arity:2", "ctx:elem", 0); 
        (Tuple_literal, "arity:2", "ctx:elem/trailing", 0); 
        (Tuple_literal, "arity:2", "ctx:elem", 0)];
    hag "cli/tests/daemon_startup.rs" "daemon_startup" 241 true
      [(Vec_macro, "elems:2", "ctx:vec/trailing", 1); 
        (Array_literal, "elems:9", "ctx:for/trailing", 0); 
        (Vec_macro, "elems:1", "ctx:vec", 0); 
        (Tuple_type, "arity:2", "ctx:generic", 0); 
        (Array_literal, "elems:3", "ctx:arg", 2); 
        (Array_literal, "elems:4", "ctx:arg", 2); 
        (Array_literal, "elems:6", "ctx:arg", 2); 
        (Array_literal, "elems:2", "ctx:arg", 2); 
        (Tuple_literal, "arity:2", "ctx:arg", 2); 
        (Array_literal, "elems:7", "ctx:arg", 2); 
        (Tuple_literal, "arity:2", "ctx:arg", 2); 
        (Tuple_literal, "arity:2", "ctx:arg", 2); 
        (Tuple_literal, "arity:2", "ctx:arg", 2); 
        (Array_literal, "elems:3", "ctx:arg", 2); 
        (Array_literal, "elems:2", "ctx:arg", 3); 
        (Tuple_literal, "arity:2", "ctx:arg", 2); 
        (Array_literal, "elems:2", "ctx:arg", 2); 
        (Tuple_literal, "arity:2", "ctx:arg", 2); 
        (Tuple_literal, "arity:2", "ctx:arg", 2); 
        (Tuple_literal, "arity:2", "ctx:arg", 2); 
        (Tuple_literal, "arity:2", "ctx:arg", 2); 
        (Tuple_literal, "arity:2", "ctx:arg", 2); 
        (Tuple_literal, "arity:2", "ctx:arg", 2); 
        (Tuple_literal, "arity:2", "ctx:arg", 3); 
        (Tuple_literal, "arity:2", "ctx:arg", 2); 
        (Array_literal, "elems:3", "ctx:arg", 2); 
        (Tuple_literal, "arity:2", "ctx:arg", 2); 
        (Tuple_literal, "arity:2", "ctx:arg", 2); 
        (Tuple_literal, "arity:2", "ctx:arg", 2); 
        (Tuple_literal, "arity:2", "ctx:arg", 2); 
        (Tuple_literal, "arity:2", "ctx:arg", 2); 
        (Tuple_literal, "arity:2", "ctx:arg", 2); 
        (Tuple_literal, "arity:2", "ctx:arg", 2); 
        (Tuple_literal, "arity:2", "ctx:arg", 2); 
        (Tuple_literal, "arity:2", "ctx:arg", 2); 
        (Tuple_literal, "arity:2", "ctx:arg", 3); 
        (Tuple_literal, "arity:2", "ctx:arg", 2); 
        (Tuple_literal, "arity:2", "ctx:arg", 2); 
        (Array_literal, "elems:2", "ctx:block", 3); 
        (Array_literal, "elems:2", "ctx:block", 3); 
        (Tuple_literal, "arity:2", "ctx:arg", 2); 
        (Tuple_literal, "arity:2", "ctx:arg", 3); 
        (Tuple_literal, "arity:2", "ctx:arg", 2); 
        (Tuple_literal, "arity:2", "ctx:arg", 2); 
        (Tuple_literal, "arity:2", "ctx:arg", 2); 
        (Array_literal, "elems:2", "ctx:arg", 2); 
        (Tuple_literal, "arity:2", "ctx:arg", 3); 
        (Tuple_literal, "arity:2", "ctx:arg", 3); 
        (Tuple_literal, "arity:2", "ctx:arg", 2); 
        (Vec_macro, "elems:3", "ctx:vec/trailing", 2); 
        (Array_literal, "elems:0", "ctx:borrow", 1); 
        (Tuple_type, "arity:2", "ctx:generic", 1); 
        (Vec_macro, "elems:5", "ctx:vec/trailing/tuple-elems", 1); 
        (Tuple_literal, "arity:2", "ctx:elem", 1); 
        (Tuple_literal, "arity:2", "ctx:elem", 1); 
        (Tuple_literal, "arity:2", "ctx:elem", 1); 
        (Tuple_literal, "arity:2", "ctx:elem", 1); 
        (Tuple_literal, "arity:2", "ctx:elem", 1); 
        (Tuple_pattern, "arity:2", "ctx:closure", 4); 
        (Tuple_pattern, "arity:2", "ctx:for", 3); 
        (Tuple_pattern, "arity:2", "ctx:let-ctor", 3); 
        (Array_literal, "elems:3", "ctx:arg", 5); 
        (Tuple_pattern, "arity:2", "ctx:closure", 5); 
        (Array_literal, "elems:3", "ctx:bind", 5); 
        (Tuple_pattern, "arity:2", "ctx:for", 5); 
        (Array_literal, "elems:2", "ctx:for/tuple-elems", 5); 
        (Tuple_literal, "arity:2", "ctx:elem", 5); 
        (Tuple_literal, "arity:2", "ctx:elem", 5); 
        (Tuple_pattern, "arity:2", "ctx:let-ctor", 7); 
        (Tuple_pattern, "arity:2", "ctx:let-ctor", 7); 
        (Tuple_pattern, "arity:2", "ctx:let", 8); 
        (Tuple_pattern, "arity:2", "ctx:let", 8); 
        (Tuple_pattern, "arity:2", "ctx:let", 8); 
        (Tuple_literal, "arity:2", "ctx:arg/trailing", 1); 
        (Tuple_pattern, "arity:2", "ctx:closure", 1); 
        (Tuple_pattern, "arity:2", "ctx:let-ctor", 0); 
        (Array_literal, "elems:3", "ctx:arg", 0); 
        (Tuple_pattern, "arity:2", "ctx:let", 0); 
        (Vec_macro, "elems:1", "ctx:vec/tuple-elems", 1); 
        (Tuple_literal, "arity:2", "ctx:elem", 1); 
        (Tuple_pattern, "arity:2", "ctx:for", 1); 
        (Array_literal, "elems:2", "ctx:for/tuple-elems", 1); 
        (Tuple_literal, "arity:2", "ctx:elem", 1); 
        (Tuple_literal, "arity:2", "ctx:elem", 1)];

    (* cli/tests/debug_clear_memories.rs *)
    hag "cli/tests/debug_clear_memories.rs" "codex_command" 9 false [];

    (* cli/tests/debug_models.rs *)
    hag "cli/tests/debug_models.rs" "codex_command" 6 false [];

    (* cli/tests/doctor_enterprise_network.rs *)
    hag "cli/tests/doctor_enterprise_network.rs" "local_provider" 24 true
      [(Tuple_pattern, "arity:3", "ctx:for", 0); 
        (Array_literal, "elems:2", "ctx:for/tuple-elems", 0); 
        (Tuple_literal, "arity:3", "ctx:elem", 0); 
        (Tuple_literal, "arity:3", "ctx:elem", 0); 
        (Tuple_literal, "arity:2", "ctx:arg", 0)];
    hag "cli/tests/doctor_enterprise_network.rs" "local_command" 46 false
      [(Array_literal, "elems:14", "ctx:for/trailing", 0)];
    hag "cli/tests/doctor_enterprise_network.rs" "doctor_report" 454 false
      [(Array_literal, "elems:2", "ctx:arg", 0)];

    (* cli/tests/doctor_path_safety.rs *)
    hag "cli/tests/doctor_path_safety.rs" "new" 36 false
      [(Array_literal, "elems:9", "ctx:for/trailing", 0)];
    hag "cli/tests/doctor_path_safety.rs" "command" 118 false [];

    (* cli/tests/exec_server.rs *)
    hag "cli/tests/exec_server.rs" "codex_command" 64 false [];
    hag "cli/tests/exec_server.rs" "assert_pat_registry_reload" 219 true
      [(Array_literal, "elems:0", "ctx:json", 2); 
        (Array_literal, "elems:0", "ctx:json", 2); 
        (Tuple_pattern, "arity:2", "ctx:let", 0); 
        (Array_literal, "elems:5", "ctx:arg/trailing", 0)];
    hag "cli/tests/exec_server.rs" "accept_parent_lifetime_websocket" 1041 true
      [(Tuple_pattern, "arity:2", "ctx:let", 0)];
    hag "cli/tests/exec_server.rs" "registered_parent_lifetime_executor_public_key" 1054 true [];
    hag "cli/tests/exec_server.rs" "proxy_parent_lifetime_relay" 1069 true [];
    hag "cli/tests/exec_server.rs" "send_json_line" 1241 true [];
    hag "cli/tests/exec_server.rs" "wait_for_response" 1300 true [];
    hag "cli/tests/exec_server.rs" "assert_metric_point" 1320 false
      [(Array_literal, "elems:3", "ctx:block", 1); 
        (Tuple_pattern, "arity:2", "ctx:closure", 1)];

    (* cli/tests/features.rs *)
    hag "cli/tests/features.rs" "codex_command" 22 false [];

    (* cli/tests/login.rs *)
    hag "cli/tests/login.rs" "codex_command" 33 false [];
    hag "cli/tests/login.rs" "workload_identity_command" 39 false [];
    hag "cli/tests/login.rs" "write_file_auth_config" 51 false [];
    hag "cli/tests/login.rs" "read_auth_json" 59 false [];

    (* cli/tests/marketplace_add.rs *)
    hag "cli/tests/marketplace_add.rs" "codex_command" 11 false [];
    hag "cli/tests/marketplace_add.rs" "write_marketplace_source" 17 false [];

    (* cli/tests/marketplace_remove.rs *)
    hag "cli/tests/marketplace_remove.rs" "codex_command" 12 false [];
    hag "cli/tests/marketplace_remove.rs" "configured_marketplace_update" 18 false
      [(Array_literal, "elems:0", "ctx:borrow", 1)];
    hag "cli/tests/marketplace_remove.rs" "write_installed_marketplace" 27 false [];

    (* cli/tests/marketplace_upgrade.rs *)
    hag "cli/tests/marketplace_upgrade.rs" "codex_command" 10 false [];

    (* cli/tests/mcp_add_remove.rs *)
    hag "cli/tests/mcp_add_remove.rs" "codex_command" 17 false [];

    (* cli/tests/mcp_list.rs *)
    hag "cli/tests/mcp_list.rs" "codex_command" 32 false [];
    hag "cli/tests/mcp_list.rs" "configure_http_oauth_server" 38 true [];

    (* cli/tests/mcp_login.rs *)
    hag "cli/tests/mcp_login.rs" "new" 41 true
      [(Array_literal, "elems:1", "ctx:borrow", 0)];
    hag "cli/tests/mcp_login.rs" "with_scopes" 45 true [];
    hag "cli/tests/mcp_login.rs" "mount_oauth" 75 true
      [(Array_literal, "elems:1", "ctx:json", 1); 
        (Array_literal, "elems:1", "ctx:json", 1); 
        (Array_literal, "elems:1", "ctx:json", 1); 
        (Array_literal, "elems:1", "ctx:json", 1)];
    hag "cli/tests/mcp_login.rs" "mount_resource_metadata" 112 true
      [(Array_literal, "elems:1", "ctx:json", 1)];
    hag "cli/tests/mcp_login.rs" "start" 136 true
      [(Array_literal, "elems:4", "ctx:arg", 0)];
    hag "cli/tests/mcp_login.rs" "read_authorization_url" 173 true [];
    hag "cli/tests/mcp_login.rs" "callback" 201 false [];
    hag "cli/tests/mcp_login.rs" "finish" 212 true
      [(Tuple_pattern, "arity:2", "ctx:let", 0)];
    hag "cli/tests/mcp_login.rs" "assert_no_browser_exchanges_pasted_callback_and_saves_credentials" 332 true
      [(Array_literal, "elems:5", "ctx:arg/trailing/tuple-elems", 0); 
        (Tuple_literal, "arity:2", "ctx:elem", 0); 
        (Tuple_literal, "arity:2", "ctx:elem", 0); 
        (Tuple_literal, "arity:2", "ctx:elem", 0); 
        (Tuple_literal, "arity:2", "ctx:elem", 0); 
        (Tuple_literal, "arity:2", "ctx:elem", 0); 
        (Vec_macro, "elems:1", "ctx:vec", 0); 
        (Array_literal, "elems:1", "ctx:json", 1)];

    (* cli/tests/plugin_cli.rs *)
    hag "cli/tests/plugin_cli.rs" "marketplace_list_row" 38 false [];
    hag "cli/tests/plugin_cli.rs" "codex_command" 46 false [];
    hag "cli/tests/plugin_cli.rs" "codex_command_in" 53 false [];
    hag "cli/tests/plugin_cli.rs" "configured_local_marketplace" 59 false
      [(Array_literal, "elems:0", "ctx:borrow", 1)];
    hag "cli/tests/plugin_cli.rs" "write_plugins_enabled_config" 68 false [];
    hag "cli/tests/plugin_cli.rs" "write_marketplace_source_with_manifest" 78 false [];
    hag "cli/tests/plugin_cli.rs" "write_marketplace_source" 99 false [];
    hag "cli/tests/plugin_cli.rs" "write_marketplace_source_with_explicit_empty_products" 117 false [];
    hag "cli/tests/plugin_cli.rs" "setup_local_marketplace" 138 false
      [(Tuple_literal, "arity:2", "ctx:arg", 0)];
    hag "cli/tests/plugin_cli.rs" "setup_unconfigured_local_marketplace" 152 false
      [(Tuple_literal, "arity:2", "ctx:arg", 0)];
    hag "cli/tests/plugin_cli.rs" "setup_local_marketplace_with_explicit_empty_products" 160 false
      [(Tuple_literal, "arity:2", "ctx:arg", 0)];
    hag "cli/tests/plugin_cli.rs" "setup_configured_marketplace_without_manifest" 174 false
      [(Tuple_literal, "arity:2", "ctx:arg", 0)];
    hag "cli/tests/plugin_cli.rs" "setup_configured_marketplace_with_malformed_manifest" 187 false
      [(Tuple_literal, "arity:2", "ctx:arg", 0)];
    hag "cli/tests/plugin_cli.rs" "setup_local_marketplace_with_implicit_system_roots" 209 false
      [(Tuple_pattern, "arity:2", "ctx:let", 0); 
        (Tuple_literal, "arity:3", "ctx:arg", 0)];
    hag "cli/tests/plugin_cli.rs" "setup_custom_marketplace_under_implicit_system_root" 244 false
      [(Tuple_literal, "arity:2", "ctx:arg", 0)];
    hag "cli/tests/plugin_cli.rs" "remove_installed_plugin_config" 264 false [];
    hag "cli/tests/plugin_cli.rs" "setup_configured_local_marketplace_with_missing_source" 288 false [];
    hag "cli/tests/plugin_cli.rs" "setup_configured_local_marketplace_with_invalid_name" 302 false [];
    hag "cli/tests/plugin_cli.rs" "assert_configured_marketplace_snapshot_failure" 317 false [];
    hag "cli/tests/plugin_cli.rs" "assert_marketplace_failure" 332 false [];
    hag "cli/tests/plugin_cli.rs" "assert_plugin_list_succeeds_when_stdout_closes_early" 654 true
      [(Tuple_pattern, "arity:2", "ctx:let", 0); 
        (Array_literal, "elems:4", "ctx:arg", 0); 
        (Array_literal, "elems:4", "ctx:arg", 0); 
        (Array_literal, "repeat", "ctx:bind", 0)];
    hag "cli/tests/plugin_cli.rs" "sample_remote_plugin_bundle" 1194 false
      [(Tuple_pattern, "arity:2", "ctx:for", 0); 
        (Array_literal, "elems:2", "ctx:for/trailing/tuple-elems", 0); 
        (Tuple_literal, "arity:2", "ctx:elem/trailing", 0); 
        (Tuple_literal, "arity:2", "ctx:elem/trailing", 0)];
    hag "cli/tests/plugin_cli.rs" "new" 1222 true
      [(Array_literal, "elems:1", "ctx:json", 1)];
    hag "cli/tests/plugin_cli.rs" "write_local_curated_marketplace" 1262 false
      [(Array_literal, "elems:1", "ctx:json/object-elems", 1)];
    hag "cli/tests/plugin_cli.rs" "run" 1295 true [];
    hag "cli/tests/plugin_cli.rs" "success" 1309 true [];
    hag "cli/tests/plugin_cli.rs" "expected_remote_installation" 1320 false
      [(Array_literal, "elems:1", "ctx:json/object-elems", 1); 
        (Array_literal, "elems:0", "ctx:json", 1)];

    (* cli/tests/queue.rs *)
    hag "cli/tests/queue.rs" "socket_test_home" 31 false [];
    hag "cli/tests/queue.rs" "respond_to_queue_request" 40 true
      [(Tuple_pattern, "arity:2", "ctx:for", 1); 
        (Array_literal, "elems:2", "ctx:for/trailing/tuple-elems", 1); 
        (Tuple_literal, "arity:2", "ctx:elem/trailing", 1); 
        (Tuple_literal, "arity:2", "ctx:elem/trailing", 1)];
    hag "cli/tests/queue.rs" "run_remote_queue_command" 225 true
      [(Tuple_pattern, "arity:2", "ctx:let", 1); 
        (Array_literal, "elems:5", "ctx:block/trailing", 1); 
        (Array_literal, "elems:5", "ctx:block/trailing", 1); 
        (Array_literal, "elems:4", "ctx:arg", 0); 
        (Tuple_literal, "arity:2", "ctx:arg", 0)];
    hag "cli/tests/queue.rs" "wait_for_socket" 273 true [];
    hag "cli/tests/queue.rs" "assert_queue_rejects_daemon_bypass" 991 true
      [(Tuple_pattern, "arity:2", "ctx:let-ctor", 1); 
        (Array_literal, "elems:3", "ctx:arg", 0); 
        (Array_literal, "elems:4", "ctx:arg", 0)];

    (* cli/tests/rollout_trace.rs *)
    hag "cli/tests/rollout_trace.rs" "reduce_with_recording_binary" 333 true
      [(Array_literal, "elems:2", "ctx:arg", 0)];

    (* cli/tests/sandbox_cloud_config.rs *)
    hag "cli/tests/sandbox_cloud_config.rs" "run_cloud_sandbox" 253 true
      [(Tuple_pattern, "arity:2", "ctx:let-ctor", 0)];
    hag "cli/tests/sandbox_cloud_config.rs" "run_cloud_sandbox_command" 271 true
      [(Vec_macro, "elems:2", "ctx:vec/trailing/tuple-elems", 0); 
        (Tuple_literal, "arity:2", "ctx:elem/trailing", 0); 
        (Tuple_literal, "arity:2", "ctx:elem/trailing", 0); 
        (Array_literal, "elems:2", "ctx:arg", 0); 
        (Array_literal, "elems:2", "ctx:arg", 0); 
        (Tuple_literal, "arity:2", "ctx:arg", 0)];

    (* cli/tests/sandbox_network_proxy.rs *)
    hag "cli/tests/sandbox_network_proxy.rs" "sandbox_unavailable" 18 false
      [(Array_literal, "elems:3", "ctx:arg", 1)];

    (* cli/tests/sandbox_tty.rs *)
    hag "cli/tests/sandbox_tty.rs" "run_probe" 93 true
      [(Array_literal, "elems:0", "ctx:borrow", 0)];

    (* cli/tests/shared_sandbox_launcher.rs *)
    hag "cli/tests/shared_sandbox_launcher.rs" "sandbox_available" 29 false
      [(Array_literal, "elems:3", "ctx:arg", 0)];
    hag "cli/tests/shared_sandbox_launcher.rs" "sandbox_available" 46 false
      [(Array_literal, "elems:3", "ctx:arg", 0)];
    hag "cli/tests/shared_sandbox_launcher.rs" "spawn_launcher" 95 false [];
    hag "cli/tests/shared_sandbox_launcher.rs" "start_launcher" 111 true
      [(Tuple_literal, "arity:3", "ctx:arg", 0)];
    hag "cli/tests/shared_sandbox_launcher.rs" "next_event" 120 true [];
    hag "cli/tests/shared_sandbox_launcher.rs" "stop_launcher" 160 true [];

    (* cli/tests/update.rs *)
    hag "cli/tests/update.rs" "codex_command" 6 false [];

    (* cli/tests/worktree.rs *)
    hag "cli/tests/worktree.rs" "git" 20 false
      [(Array_literal, "elems:4", "ctx:arg/trailing", 0)];
    hag "cli/tests/worktree.rs" "feed" 44 false [];
    hag "cli/tests/worktree.rs" "rejected_start" 77 true
      [(Array_literal, "elems:0", "ctx:borrow", 0)];
    hag "cli/tests/worktree.rs" "worktree_start_and_fork" 151 true
      [(Array_literal, "elems:4", "ctx:for", 0); 
        (Array_literal, "elems:2", "ctx:borrow", 0); 
        (Array_literal, "elems:2", "ctx:borrow", 0); 
        (Array_literal, "elems:5", "ctx:borrow", 0); 
        (Array_literal, "elems:9", "ctx:for/trailing", 0); 
        (Array_literal, "elems:3", "ctx:arg", 1); 
        (Vec_macro, "elems:6", "ctx:vec/trailing", 0); 
        (Vec_macro, "elems:1", "ctx:vec/tuple-elems", 0); 
        (Tuple_literal, "arity:2", "ctx:elem", 0); 
        (Tuple_pattern, "arity:4", "ctx:for", 0); 
        (Array_literal, "elems:5", "ctx:for/trailing/tuple-elems", 0); 
        (Tuple_literal, "arity:4", "ctx:elem", 0); 
        (Tuple_literal, "arity:4", "ctx:elem", 0); 
        (Tuple_literal, "arity:4", "ctx:elem", 0); 
        (Tuple_literal, "arity:4", "ctx:elem", 0); 
        (Tuple_literal, "arity:4", "ctx:elem", 0); 
        (Array_literal, "elems:5", "ctx:borrow/trailing", 2); 
        (Tuple_pattern, "arity:2", "ctx:let", 1); 
        (Array_literal, "elems:1", "ctx:json/object-elems", 3); 
        (Tuple_pattern, "arity:2", "ctx:let", 1); 
        (Array_literal, "elems:3", "ctx:borrow", 3); 
        (Array_literal, "elems:3", "ctx:borrow", 3); 
        (Tuple_literal, "arity:3", "ctx:arg", 3); 
        (Array_literal, "elems:2", "ctx:arg", 2); 
        (Array_literal, "elems:4", "ctx:arg/trailing", 2); 
        (Array_literal, "elems:2", "ctx:arg", 2); 
        (Array_literal, "elems:2", "ctx:arg", 2); 
        (Array_literal, "elems:4", "ctx:arg/trailing", 2); 
        (Array_literal, "elems:2", "ctx:arg", 3); 
        (Array_literal, "elems:2", "ctx:arg/trailing", 2); 
        (Array_literal, "elems:0", "ctx:borrow", 1); 
        (Tuple_pattern, "arity:3", "ctx:let", 5); 
        (Tuple_literal, "arity:3", "ctx:arg", 5); 
        (Tuple_pattern, "arity:3", "ctx:let-ctor", 1); 
        (Array_literal, "elems:2", "ctx:for", 2); 
        (Tuple_pattern, "arity:2", "ctx:for", 3); 
        (Array_literal, "elems:3", "ctx:for/trailing/tuple-elems", 3); 
        (Tuple_literal, "arity:2", "ctx:elem", 3); 
        (Tuple_literal, "arity:2", "ctx:elem", 3); 
        (Tuple_literal, "arity:2", "ctx:elem", 3); 
        (Tuple_literal, "arity:2", "ctx:arg/trailing", 3); 
        (Array_literal, "elems:11", "ctx:arg/trailing/tuple-elems", 2); 
        (Tuple_literal, "arity:2", "ctx:elem", 2); 
        (Tuple_literal, "arity:2", "ctx:elem", 2); 
        (Tuple_literal, "arity:2", "ctx:elem", 2); 
        (Tuple_literal, "arity:2", "ctx:elem", 2); 
        (Tuple_literal, "arity:2", "ctx:elem", 2); 
        (Tuple_literal, "arity:2", "ctx:elem", 2); 
        (Tuple_literal, "arity:2", "ctx:elem/trailing", 2); 
        (Tuple_literal, "arity:2", "ctx:elem", 2); 
        (Tuple_literal, "arity:2", "ctx:elem", 2); 
        (Tuple_literal, "arity:2", "ctx:elem", 2); 
        (Tuple_literal, "arity:2", "ctx:elem", 2); 
        (Array_literal, "elems:3", "ctx:arg/trailing/tuple-elems", 3); 
        (Tuple_literal, "arity:2", "ctx:elem", 3); 
        (Tuple_literal, "arity:2", "ctx:elem", 3); 
        (Tuple_literal, "arity:2", "ctx:elem", 3); 
        (Tuple_literal, "arity:2", "ctx:arg/trailing", 4); 
        (Tuple_pattern, "arity:3", "ctx:let", 1); 
        (Array_literal, "elems:2", "ctx:borrow", 1); 
        (Tuple_literal, "arity:2", "ctx:arg", 2); 
        (Tuple_literal, "arity:2", "ctx:arg", 2); 
        (Tuple_literal, "arity:2", "ctx:arg", 2); 
        (Tuple_literal, "arity:2", "ctx:closure-body", 1); 
        (Array_literal, "elems:1", "ctx:json/object-elems", 4); 
        (Array_literal, "elems:3", "ctx:borrow", 2); 
        (Array_literal, "elems:6", "ctx:borrow/trailing", 2); 
        (Array_literal, "elems:3", "ctx:borrow", 2); 
        (Array_literal, "elems:1", "ctx:json/object-elems", 4); 
        (Array_literal, "elems:6", "ctx:borrow/trailing", 2); 
        (Array_literal, "elems:3", "ctx:borrow", 2); 
        (Array_literal, "elems:3", "ctx:borrow", 2); 
        (Array_literal, "elems:5", "ctx:borrow/trailing", 0); 
        (Array_literal, "elems:3", "ctx:borrow", 0); 
        (Array_literal, "elems:6", "ctx:borrow/trailing", 0); 
        (Array_literal, "elems:3", "ctx:borrow", 0)];
    hag "cli/tests/worktree.rs" "drop" 279 false [];

    (* exec/tests/event_processor_with_json_output.rs *)
    hag "exec/tests/event_processor_with_json_output.rs" "final_answer_events" 1596 false
      [(Vec_macro, "elems:2", "ctx:vec/trailing", 0)];
    hag "exec/tests/event_processor_with_json_output.rs" "check_streamed_final_message" 1831 false
      [(Vec_macro, "elems:1", "ctx:vec", 1)];

    (* exec/tests/suite/approval_policy.rs *)
    hag "exec/tests/suite/approval_policy.rs" "run_exec_with_config" 7 true
      [(Vec_macro, "elems:3", "ctx:vec/trailing", 0); 
        (Tuple_literal, "arity:2", "ctx:arg", 0)];
    hag "exec/tests/suite/approval_policy.rs" "run_exec_with_auto_review_config" 34 true
      [(Tuple_pattern, "arity:2", "ctx:let", 0)];

    (* exec/tests/suite/completion_backfill_tests.rs *)
    hag "exec/tests/suite/completion_backfill_tests.rs" "body_contains" 17 false [];

    (* exec/tests/suite/daybreak.rs *)
    hag "exec/tests/suite/daybreak.rs" "started_thread" 9 false [];
    hag "exec/tests/suite/daybreak.rs" "configured_daybreak_exec" 225 true
      [(Array_literal, "elems:1", "ctx:json/object-elems", 1); 
        (Array_literal, "elems:0", "ctx:json", 2); 
        (Array_literal, "elems:0", "ctx:json", 2); 
        (Array_literal, "elems:3", "ctx:json", 3); 
        (Array_literal, "elems:0", "ctx:json", 2); 
        (Array_literal, "elems:1", "ctx:json/object-elems", 1); 
        (Tuple_literal, "arity:2", "ctx:arg", 0)];

    (* exec/tests/suite/ephemeral.rs *)
    hag "exec/tests/suite/ephemeral.rs" "exec_sse_response" 10 false
      [(Vec_macro, "elems:3", "ctx:vec/trailing", 0)];
    hag "exec/tests/suite/ephemeral.rs" "session_rollout_count" 18 false [];

    (* exec/tests/suite/resume.rs *)
    hag "exec/tests/suite/resume.rs" "find_session_file_containing_marker" 20 false [];
    hag "exec/tests/suite/resume.rs" "extract_conversation_id" 68 false [];
    hag "exec/tests/suite/resume.rs" "last_user_image_count" 80 false [];
    hag "exec/tests/suite/resume.rs" "exec_sse_response" 113 false
      [(Vec_macro, "elems:3", "ctx:vec/trailing", 0)];
    hag "exec/tests/suite/resume.rs" "mount_exec_responses" 123 true [];

    (* exec/tests/suite/sandbox.rs *)
    hag "exec/tests/suite/sandbox.rs" "spawn_command_under_sandbox" 15 true
      [(Array_literal, "elems:1", "ctx:borrow", 0)];
    hag "exec/tests/suite/sandbox.rs" "linux_sandbox_test_env" 101 true [];
    hag "exec/tests/suite/sandbox.rs" "can_apply_linux_sandbox_policy" 124 true
      [(Vec_macro, "elems:1", "ctx:vec", 0)];
    hag "exec/tests/suite/sandbox.rs" "unix_sock_body" 419 false
      [(Array_literal, "repeat", "ctx:bind", 1); 
        (Array_literal, "repeat", "ctx:bind", 1); 
        (Array_literal, "repeat", "ctx:bind", 1); 
        (Array_literal, "repeat", "ctx:bind", 1)];
    hag "exec/tests/suite/sandbox.rs" "run_code_under_sandbox" 505 true
      [(Vec_macro, "elems:2", "ctx:vec", 1); 
        (Array_literal, "elems:1", "ctx:arg/tuple-elems", 1); 
        (Tuple_literal, "arity:2", "ctx:elem", 1)];

    (* exec/tests/suite/seatbelt.rs *)
    hag "exec/tests/suite/seatbelt.rs" "workspace_fixture" 122 false
      [(Tuple_literal, "arity:2", "ctx:tail", 0)];
    hag "exec/tests/suite/seatbelt.rs" "permission_profile" 133 false
      [(Tuple_pattern, "arity:2", "ctx:closure", 0)];
    hag "exec/tests/suite/seatbelt.rs" "denied_glob_profile" 154 false
      [(Vec_macro, "elems:1", "ctx:vec/tuple-elems", 0); 
        (Tuple_literal, "arity:2", "ctx:elem/trailing", 0)];
    hag "exec/tests/suite/seatbelt.rs" "run_sandboxed_command" 164 true [];
    hag "exec/tests/suite/seatbelt.rs" "run_path_command" 184 true
      [(Vec_macro, "elems:2", "ctx:vec", 0)];
    hag "exec/tests/suite/seatbelt.rs" "assert_denied_read" 198 true [];
    hag "exec/tests/suite/seatbelt.rs" "assert_file_contents" 212 false [];
    hag "exec/tests/suite/seatbelt.rs" "run_shell_command" 216 true
      [(Vec_macro, "elems:5", "ctx:vec/trailing", 0)];
    hag "exec/tests/suite/seatbelt.rs" "run_after_policy_applied" 236 true
      [(Vec_macro, "elems:7", "ctx:vec/trailing", 0)];

    (* exec/tests/suite/server_error_exit.rs *)
    hag "exec/tests/suite/server_error_exit.rs" "command" 33 false
      [(Tuple_pattern, "arity:2", "ctx:closure", 0); 
        (Tuple_literal, "arity:2", "ctx:closure-body", 0)];
    hag "exec/tests/suite/server_error_exit.rs" "check_sigterm_cleanup" 102 true
      [(Vec_macro, "elems:2", "ctx:vec/trailing", 0); 
        (Array_literal, "elems:2", "ctx:arg", 0); 
        (Array_literal, "repeat", "ctx:mut-borrow", 0); 
        (Array_literal, "elems:2", "ctx:arg", 0); 
        (Array_literal, "elems:1", "ctx:mut-borrow", 0)];

    (* exec/tests/suite/worktree.rs *)
    hag "exec/tests/suite/worktree.rs" "git" 24 false
      [(Array_literal, "elems:4", "ctx:arg/trailing", 0)];
    hag "exec/tests/suite/worktree.rs" "started_thread" 43 false [];
  ]

let live_helper_aggregate_case_count =
  List.length live_helper_aggregate_cases

let key file name line =
  file ^ "\t" ^ name ^ "\t" ^ string_of_int line

let row_keys =
  List.sort String.compare
    (List.map
       (fun c -> key c.hag_file c.hag_name c.hag_line)
       live_helper_aggregate_cases)

let all_entries =
  List.concat_map (fun c -> c.hag_entries)
    live_helper_aggregate_cases

let kind_count kind =
  List.length
    (List.filter (fun (k, _, _, _) -> k = kind)
       all_entries)

let kind_cases kind =
  List.length
    (List.filter
       (fun c ->
         List.exists (fun (k, _, _, _) -> k = kind)
           c.hag_entries)
       live_helper_aggregate_cases)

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
       (fun (k, _, d, _) -> k = kind && contains d needle)
       all_entries)

let kind_subject_count kind subject =
  List.length
    (List.filter
       (fun (k, s, _, _) -> k = kind && s = subject)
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
      + if domain_of_file c.hag_file = domain then
          List.length c.hag_entries
        else 0)
    0 live_helper_aggregate_cases

let domain_kind_count domain kind =
  List.fold_left
    (fun acc c ->
      acc
      + if domain_of_file c.hag_file = domain then
          List.length
            (List.filter
               (fun (k, _, _, _) -> k = kind)
               c.hag_entries)
        else 0)
    0 live_helper_aggregate_cases

let domain_cases domain =
  List.length
    (List.filter
       (fun c ->
         domain_of_file c.hag_file = domain
         && c.hag_entries <> [])
       live_helper_aggregate_cases)

let domain_rows domain =
  List.length
    (List.filter
       (fun c -> domain_of_file c.hag_file = domain)
       live_helper_aggregate_cases)

let cases_with_kind_count n =
  List.length
    (List.filter
       (fun c ->
         c.hag_entries <> []
         && List.length
              (List.sort_uniq compare
                 (List.map (fun (k, _, _, _) -> k)
                    c.hag_entries))
            = n)
       live_helper_aggregate_cases)



let live_helper_aggregate_goldens_check () =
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
  let round46_keys =
    List.sort String.compare
      (List.map
         (fun c ->
           let open
             Codex_cli_live_test_helper_closure_surface
           in
           key c.hcl_file c.hcl_name c.hcl_line)
         Codex_cli_live_test_helper_closure_surface
         .live_helper_closure_cases)
  in

  [
    ( "141 helper rows, set equals round-20 Helper_fn \
       registry and round-46 rows",
      live_helper_aggregate_case_count = 141
      && row_keys = registry_keys
      && row_keys = round46_keys );
    ( "row order and async flags agree with round 46, \
       55 async",
      List.length
        (List.filter (fun c -> c.hag_async)
           live_helper_aggregate_cases)
      = 55
      && List.for_all2
           (fun c d ->
             let open
               Codex_cli_live_test_helper_closure_surface
             in
             c.hag_file = d.hcl_file
             && c.hag_name = d.hcl_name
             && c.hag_line = d.hcl_line
             && c.hag_async = d.hcl_async)
           live_helper_aggregate_cases
           Codex_cli_live_test_helper_closure_surface
           .live_helper_closure_cases );
    ( "301 entries in 70 helpers, 71 without",
      List.length all_entries = 301
      && List.length
           (List.filter
              (fun c -> c.hag_entries <> [])
              live_helper_aggregate_cases)
         = 70
      && List.length
           (List.filter
              (fun c -> c.hag_entries = [])
              live_helper_aggregate_cases)
         = 71 );
    ( "async-led: 36 of 55 async (243), 34 of 86 sync \
       (58) carry entries",
      List.length
        (List.filter
           (fun c -> c.hag_async && c.hag_entries <> [])
           live_helper_aggregate_cases)
      = 36
      && List.length
           (List.filter
              (fun c ->
                (not c.hag_async) && c.hag_entries <> [])
              live_helper_aggregate_cases)
         = 34
      && List.fold_left
           (fun acc c ->
             acc
             + if c.hag_async then
                 List.length c.hag_entries
               else 0)
           0 live_helper_aggregate_cases
         = 243 );
    ( "251 integration, 38 exec, 8 doctor, 4 support \
       entries",
      domain_entries Integration_helper = 251
      && domain_entries Exec_helper = 38
      && domain_entries Doctor_helper = 8
      && domain_entries Support_helper = 4 );
    ( "95/32/5/9 rows, 43/20/4/3 helpers with entries \
       by domain",
      domain_rows Integration_helper = 95
      && domain_rows Exec_helper = 32
      && domain_rows Doctor_helper = 5
      && domain_rows Support_helper = 9
      && domain_cases Integration_helper = 43
      && domain_cases Exec_helper = 20
      && domain_cases Doctor_helper = 4
      && domain_cases Support_helper = 3 );
    ( "39 files define helpers, 27 carry entries",
      distinct
        (List.map (fun c -> c.hag_file)
           live_helper_aggregate_cases)
      = 39
      && distinct
           (List.filter_map
              (fun c ->
                if c.hag_entries <> [] then
                  Some c.hag_file
                else None)
              live_helper_aggregate_cases)
         = 27 );
    ( "max 84 entries in one helper, two scenario \
       helpers hold 160",
      List.fold_left
        (fun acc c ->
          max acc (List.length c.hag_entries))
        0 live_helper_aggregate_cases
      = 84
      && List.fold_left
           (fun acc c ->
             acc
             + if
                 c.hag_name = "daemon_startup"
                 || c.hag_name
                    = "worktree_start_and_fork"
               then List.length c.hag_entries
               else 0)
           0 live_helper_aggregate_cases
         = 160 );
    ( "Array_literal 128 in 45, arg 48, borrow 27, \
       json 23, for 17",
      kind_count Array_literal = 128
      && kind_cases Array_literal = 45
      && kind_detail_contains_count Array_literal
           "ctx:arg"
         = 48
      && kind_detail_contains_count Array_literal
           "ctx:borrow"
         = 27
      && kind_detail_contains_count Array_literal
           "ctx:json"
         = 23
      && kind_detail_contains_count Array_literal
           "ctx:for"
         = 17
      && kind_detail_contains_count Array_literal
           "ctx:bind"
         = 6
      && kind_detail_contains_count Array_literal
           "ctx:block"
         = 5
      && kind_detail_contains_count Array_literal
           "ctx:mut-borrow"
         = 2 );
    ( "Vec_macro 21 in 16, trailing 12, tuple-elems \
       5, exec-led 12",
      kind_count Vec_macro = 21
      && kind_cases Vec_macro = 16
      && kind_detail_contains_count Vec_macro
           "trailing"
         = 12
      && kind_detail_contains_count Vec_macro
           "tuple-elems"
         = 5
      && domain_kind_count Exec_helper Vec_macro = 12
      && domain_kind_count Integration_helper
           Vec_macro
         = 9 );
    ( "Tuple_literal 111 in 25, arg 55, elem 51, arm \
       2, closure-body 2, tail 1",
      kind_count Tuple_literal = 111
      && kind_cases Tuple_literal = 25
      && kind_detail_contains_count Tuple_literal
           "ctx:arg"
         = 55
      && kind_detail_contains_count Tuple_literal
           "ctx:elem"
         = 51
      && kind_detail_contains_count Tuple_literal
           "ctx:arm"
         = 2
      && kind_detail_contains_count Tuple_literal
           "ctx:closure-body"
         = 2
      && detail_count "ctx:tail" = 1 );
    ( "Tuple_pattern 39 in 20, let 16, for 9, \
       let-ctor 8, closure 6",
      kind_count Tuple_pattern = 39
      && kind_cases Tuple_pattern = 20
      && kind_detail_contains_count Tuple_pattern
           "ctx:let/"
         = 0
      && detail_count "ctx:let" = 16
      && kind_detail_contains_count Tuple_pattern
           "ctx:for"
         = 9
      && detail_count "ctx:let-ctor" = 8
      && detail_count "ctx:closure" = 6 );
    ( "Tuple_type 2 generic, arity:2 135 of 152 \
       tuple forms",
      kind_count Tuple_type = 2
      && kind_cases Tuple_type = 1
      && detail_count "ctx:generic" = 2
      && subject_count "arity:2" = 135
      && subject_count "arity:3" = 11
      && subject_count "arity:4" = 6 );
    ( "elems:3 and elems:2 33 each, elems:1 27, \
       elems:0 12, repeat 6",
      subject_count "elems:3" = 33
      && subject_count "elems:2" = 33
      && subject_count "elems:1" = 27
      && subject_count "elems:0" = 12
      && subject_count "repeat" = 6
      && kind_subject_count Array_literal "elems:0"
         = 12 );
    ( "15 distinct subjects, 6 subjects >= 13 hold \
       254, 2 singletons",
      distinct (List.map (fun (_, s, _, _) -> s)
                  all_entries)
      = 15
      && List.length
           (List.filter (fun (_, n) -> n >= 13)
              subject_counts)
         = 6
      && List.fold_left
           (fun acc (_, n) ->
             if n >= 13 then acc + n else acc)
           0 subject_counts
         = 254
      && List.length
           (List.filter (fun (_, n) -> n = 1)
              subject_counts)
         = 2 );
    ( "29 distinct details, ctx:arg mode 89, \
       ctx:elem 42",
      distinct (List.map (fun (_, _, d, _) -> d)
                      all_entries)
      = 29
      && detail_count "ctx:arg" = 89
      && detail_count "ctx:elem" = 42
      && detail_count "ctx:borrow" = 21 );
    ( "depth 0 holds 118, depth >= 4 holds 18, max \
       depth 8",
      List.length
        (List.filter (fun (_, _, _, d) -> d = 0)
           all_entries)
      = 118
      && List.length
           (List.filter (fun (_, _, _, d) -> d >= 4)
              all_entries)
         = 18
      && List.fold_left
           (fun acc (_, _, _, d) -> max acc d)
           0 all_entries
         = 8 );
    ( "kinds per helper: 47 one, 12 two, 9 three, 1 \
       four, 1 five",
      cases_with_kind_count 1 = 47
      && cases_with_kind_count 2 = 12
      && cases_with_kind_count 3 = 9
      && cases_with_kind_count 4 = 1
      && cases_with_kind_count 5 = 1 );
    ( "trailing 52, tuple-elems 17, object-elems 9",
      detail_contains_count "trailing" = 52
      && detail_contains_count "tuple-elems" = 17
      && detail_contains_count "object-elems" = 9 );
    ( "domain kinds: integration array 104 tuple \
       101 pattern 35, doctor 4/3/1",
      domain_kind_count Integration_helper
        Array_literal
      = 104
      && domain_kind_count Integration_helper
           Tuple_literal
         = 101
      && domain_kind_count Integration_helper
           Tuple_pattern
         = 35
      && domain_kind_count Doctor_helper Array_literal
         = 4
      && domain_kind_count Doctor_helper Tuple_literal
         = 3
      && domain_kind_count Doctor_helper Tuple_pattern
         = 1
      && domain_kind_count Support_helper
           Tuple_pattern
         = 0 );
    ( "recheck rounds 37/39/41/45/46: vec 21, let \
       pattern 16, borrow 27, closure 6, brackets \
       308",
      kind_count Vec_macro = 21
      && detail_count "ctx:let" = 16
      && kind_detail_contains_count Array_literal
           "ctx:borrow"
         = 27
      && detail_count "ctx:closure" = 6
      && kind_count Array_literal + kind_count Vec_macro
         + 123 + 32 + 3 + 1
         = 308 );
  ]
