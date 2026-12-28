(* Cli completeness deepening round 66: live-test
   helper-body self/Self surface (2026-12-26;
   upstream 52baeae).

   Remaining untranscribed cli surface was 0; rounds
   20/22/24/26-65 transcribed the helper definitions,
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
   ampersand, exclamation, angle-bracket, sigil and
   underscore surfaces, but no round registered the
   self and Self tokens the 141 helper fns themselves
   spell in-body -- the fixture-state reads round 41
   counted only as receiver:self projections, the
   Self { .. } fixture constructions round 43 entered
   as generic struct literals and the lone match self
   dispatch no round entered at all.  This module
   transcribes that surface 1:1 per helper, in body
   order, over all 67 live-test .rs files (string/
   comment/raw-string aware, nested fn bodies
   excluded from their parent and counted in their
   own row, closure bodies included; receiver
   signatures are outside the body and never counted;
   the fn census reconciles exactly 565 = 424 cases
   + 141 helpers, the (file, name, line) row set and
   order equal the round-20 Helper_fn set and the
   round-65 rows exactly with async agreement;
   extractor validated against known totals ? 580,
   ! 464, | 317, < 68, > 127, # 32, @ 1, & 495 and
   79 standalone plus 3 prefixed underscores before
   use): 67 entries in 29 helpers, the other 112
   spelling neither token in-body.  Sync-led, the
   only such surface so far: 16 of 86 sync helpers
   carry 40 entries against 13 of 55 async carrying
   27, because the fixture command builders and Drop
   impls are sync.  Domains integration 43 entries
   in 19 helpers, support 12/7, doctor 9/2, exec
   3/1; 39 files define helpers, 9 carry entries;
   max 8 in worktree feed and the doctor path-safety
   command, then 5 in each mcp_login mount helper.
   The subject is the member read (field, tuple
   index or method name), the wrapper head for a
   Self struct literal (Ok, Ok(Some), Ok(tuple),
   let), the associated name for a Self path, and
   self itself for the bare value; the detail is
   borrow form plus continuation (plain/borrow/
   mut-borrow + terminal or chain:<next member>),
   fields:<n> for a struct literal, arm-pattern
   for a variant pattern and match-scrutinee for
   the bare value; the int is the brace depth of
   the token inside the helper body (0 at body top
   level; struct and json! braces count, so it is
   syntactic nesting, not block nesting alone).
   Head names and counts only, no fixture values.

   - Self_field 41 in 14 helpers, the fixture-state
     spine: home 11, server 7, codex_home and
     issuer 3 each, codex/caller_home/workspace/
     transcript 2 each, six singletons.  Plain 29
     (15 chaining into path(), 3 into uri(), 2 into
     join(), take/query_pairs/wait_with_output/
     read_to_string/into_bytes 1 each, 4 terminal
     json/argument values), borrow 11 (every one
     terminal: &self.codex/program/workspace/home/
     path/marker/server handed to Command::new,
     current_dir, env or mount), mut-borrow 1
     (&mut self.transcript read_to_string target
     in mcp_login finish).  No field is ever
     assigned through self, indexed, or compared
     directly; every write goes through a method.
   - Self_tuple_field 10 in 3 helpers, every one
     self.0: worktree feed 8 (the reply queue:
     push 1, clear 2, remove 1, two == comparisons
     terminal, two &self.0 starts_with borrows),
     the windows daemon drop and worktree drop
     output() 1 each.  No tuple index above 0 and
     no named field on a tuple struct.
   - Self_method 5 in 4 helpers: command 2 (the
     daemon lifecycle and cloud output builders,
     chaining into args/terminal), lifecycle, pid
     and run 1 each (run chaining into await).
     Every self method call is a sibling helper on
     the same fixture; none is recursive.
   - Self_struct_literal 6 in 6 helpers, every
     fixture constructor: Ok(Self) 3 (fields 3/6/3),
     Ok(Some(Self)) 1 (fields 4), Ok(tuple) 1 (the
     remote_exec start, fields 6, carrying the
     round-65 _server/_model fields), let 1 (the
     mcp_login with_scopes fixture, fields 3).
     Field counts 3 three times, 6 twice, 4 once;
     no Self literal uses struct update syntax.
   - Self_path_call 2: Self::for_backend().await
     and Self::with_scopes(..).await, both plain
     and chaining into await, both delegating
     constructors.  Self_variant_pattern 2 and the
     lone Self_value share one helper: the exec
     server_error_exit command match self over
     Self::JsonStdout / Self::HumanStderr, the
     only by-value self and the only Self variant
     patterns in any helper body.  No Self type
     ascription, no Self in a generic argument, no
     qualified <Self as Trait> path in-body.
   - 31 distinct subjects, home 11 the mode, then
     tuple 0 at 10 and server 7; 22 distinct
     details, plain+chain:path 15 the mode, then
     borrow+terminal 13 and plain+terminal 9.
     Brace depth 0 holds 49 entries, 1 holds 13,
     2 holds 4, 3 the deepest 1 (the feed queue
     clear inside the reply match); no self token
     sits deeper than 3, against underscore depth
     8 last round.  Kinds per helper: 27 carry one
     kind, 2 carry two (cloud_config new and
     mcp_login with_scopes, struct literal plus
     path call / field), none carries three.

   Outside the taxonomy, counted here: the 141
   bodies spell 57 self and 10 Self tokens outside
   strings and comments and every one is entered
   above; receiver signatures (&self/&mut self/
   self parameters, round 20) and return-type Self
   are outside the body and excluded, as are the
   nested-fn signatures the extractor blanks with
   their bodies.  Recheck of rounds 41/43/57/65
   against this extractor (registered, earlier
   rounds not rewritten): the 57 self entries
   reproduce round 41's 57 receiver:self
   projections exactly (41 fields + 10 tuple + 5
   methods + 1 match scrutinee, which round 41
   entered as a projection receiver); the 6 struct
   literals reproduce round 43's Self 6 with field
   counts 3/4/6/6/3/3 in body order; the 2 variant
   patterns reproduce round 43's qual:Self pair;
   the 14 borrow-form entries sit inside round
   57's borrow census as its self subjects.  The
   self layer is the unregistered surface: 67
   tokens no round registered as a surface, in
   particular the borrow-terminal discipline (12
   of 13 borrows terminal, the mut-borrow the
   lone exception class) and the sync-led split.
   Goldens cross-check the row set against the
   round-20 Helper_fn registry and the round-65
   rows (exact set and order equality on
   file/name/line, async agreement) and pin every
   kind, subject and shape, per-domain splits and
   depths.  Nothing here runs a test; live replay
   of the 424 stays with the differential loop.

   Reuse: ococ has no codex live-test surface;
   nothing carried verbatim per lion criterion, no
   link to ocaml_opencode_lib.  New-write share:
   100% (helper self data is upstream semantics
   copied 1:1; head names and counts only, no
   fixture values). *)

type helper_self_kind =
  | Self_field
  | Self_tuple_field
  | Self_method
  | Self_struct_literal
  | Self_path_call
  | Self_variant_pattern
  | Self_value

type helper_self_domain =
  | Doctor_helper
  | Integration_helper
  | Exec_helper
  | Support_helper

type live_helper_self_case = {
  hself_file : string;
  hself_name : string;
  hself_line : int;
  hself_async : bool;
  hself_entries :
    (helper_self_kind * string * string * int) list;
      (* kind, member/wrapper head, borrow form plus
         continuation, brace depth, in body order *)
}

let hself file name line async_ entries =
  {
    hself_file = file;
    hself_name = name;
    hself_line = line;
    hself_async = async_;
    hself_entries = entries;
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

let live_helper_self_cases =
  [


    (* cli/tests/app_server.rs *)
    hself "cli/tests/app_server.rs" "codex_command" 14 false
      [];

    (* cli/tests/app_server_daemon/package.rs *)
    hself "cli/tests/app_server_daemon/package.rs" "packaged_daemon_launch" 21 false
      [];

    (* cli/tests/app_server_daemon/support.rs *)
    hself "cli/tests/app_server_daemon/support.rs" "new" 24 false
      [(Self_struct_literal, "Ok", "fields:3", 0)];
    hself "cli/tests/app_server_daemon/support.rs" "command" 75 false
      [(Self_field, "codex", "borrow+terminal", 0); (Self_field, "home", "plain+chain:path", 0)];
    hself "cli/tests/app_server_daemon/support.rs" "lifecycle" 81 false
      [(Self_method, "command", "plain+chain:args", 0)];
    hself "cli/tests/app_server_daemon/support.rs" "pid" 94 false
      [(Self_field, "home", "plain+chain:path", 0)];
    hself "cli/tests/app_server_daemon/support.rs" "drop" 104 false
      [(Self_field, "unmanaged", "plain+chain:take", 0); (Self_method, "lifecycle", "plain+terminal", 0); (Self_method, "pid", "plain+terminal", 0)];
    hself "cli/tests/app_server_daemon/support.rs" "signal" 116 false
      [];
    hself "cli/tests/app_server_daemon/support.rs" "wait_for_exit" 126 false
      [];

    (* cli/tests/app_server_daemon_windows.rs *)
    hself "cli/tests/app_server_daemon_windows.rs" "drop" 56 false
      [(Self_tuple_field, "0", "plain+chain:output", 0)];

    (* cli/tests/cloud_config.rs *)
    hself "cli/tests/cloud_config.rs" "for_backend" 59 true
      [(Self_struct_literal, "Ok(Some)", "fields:4", 0)];
    hself "cli/tests/cloud_config.rs" "new" 105 true
      [(Self_path_call, "for_backend", "plain+chain:await", 0)];
    hself "cli/tests/cloud_config.rs" "command" 142 false
      [(Self_field, "codex_home", "plain+chain:path", 0); (Self_field, "codex_home", "plain+chain:path", 0)];
    hself "cli/tests/cloud_config.rs" "output" 160 true
      [(Self_method, "command", "plain+terminal", 0)];
    hself "cli/tests/cloud_config.rs" "assert_user_config_unchanged" 173 false
      [(Self_field, "codex_home", "plain+chain:path", 0); (Self_field, "user_config", "plain+terminal", 0)];
    hself "cli/tests/cloud_config.rs" "mock_startup_bundle" 475 true
      [];
    hself "cli/tests/cloud_config.rs" "successful_json" 535 true
      [];
    hself "cli/tests/cloud_config.rs" "check_registration" 764 true
      [];

    (* cli/tests/common/remote_exec.rs *)
    hself "cli/tests/common/remote_exec.rs" "start" 38 true
      [(Self_struct_literal, "Ok(tuple)", "fields:6", 0)];
    hself "cli/tests/common/remote_exec.rs" "caller_command" 109 false
      [(Self_field, "codex", "borrow+terminal", 0); (Self_field, "caller_home", "plain+chain:path", 0); (Self_field, "caller_home", "plain+chain:path", 0)];

    (* cli/tests/daemon_startup.rs *)
    hself "cli/tests/daemon_startup.rs" "check_terminal_resume_procfs" 16 false
      [];
    hself "cli/tests/daemon_startup.rs" "daemon_startup" 241 true
      [];

    (* cli/tests/debug_clear_memories.rs *)
    hself "cli/tests/debug_clear_memories.rs" "codex_command" 9 false
      [];

    (* cli/tests/debug_models.rs *)
    hself "cli/tests/debug_models.rs" "codex_command" 6 false
      [];

    (* cli/tests/doctor_enterprise_network.rs *)
    hself "cli/tests/doctor_enterprise_network.rs" "local_provider" 24 true
      [];
    hself "cli/tests/doctor_enterprise_network.rs" "local_command" 46 false
      [];
    hself "cli/tests/doctor_enterprise_network.rs" "doctor_report" 454 false
      [];

    (* cli/tests/doctor_path_safety.rs *)
    hself "cli/tests/doctor_path_safety.rs" "new" 36 false
      [(Self_struct_literal, "Ok", "fields:6", 0)];
    hself "cli/tests/doctor_path_safety.rs" "command" 118 false
      [(Self_field, "program", "borrow+terminal", 0); (Self_field, "workspace", "borrow+terminal", 0); (Self_field, "home", "borrow+terminal", 0); (Self_field, "root", "plain+chain:path", 0); (Self_field, "path", "borrow+terminal", 0); (Self_field, "marker", "borrow+terminal", 0); (Self_field, "workspace", "plain+chain:join", 0); (Self_field, "home", "plain+chain:join", 0)];

    (* cli/tests/exec_server.rs *)
    hself "cli/tests/exec_server.rs" "codex_command" 64 false
      [];
    hself "cli/tests/exec_server.rs" "assert_pat_registry_reload" 219 true
      [];
    hself "cli/tests/exec_server.rs" "accept_parent_lifetime_websocket" 1041 true
      [];
    hself "cli/tests/exec_server.rs" "registered_parent_lifetime_executor_public_key" 1054 true
      [];
    hself "cli/tests/exec_server.rs" "proxy_parent_lifetime_relay" 1069 true
      [];
    hself "cli/tests/exec_server.rs" "send_json_line" 1241 true
      [];
    hself "cli/tests/exec_server.rs" "wait_for_response" 1300 true
      [];
    hself "cli/tests/exec_server.rs" "assert_metric_point" 1320 false
      [];

    (* cli/tests/features.rs *)
    hself "cli/tests/features.rs" "codex_command" 22 false
      [];

    (* cli/tests/login.rs *)
    hself "cli/tests/login.rs" "codex_command" 33 false
      [];
    hself "cli/tests/login.rs" "workload_identity_command" 39 false
      [];
    hself "cli/tests/login.rs" "write_file_auth_config" 51 false
      [];
    hself "cli/tests/login.rs" "read_auth_json" 59 false
      [];

    (* cli/tests/marketplace_add.rs *)
    hself "cli/tests/marketplace_add.rs" "codex_command" 11 false
      [];
    hself "cli/tests/marketplace_add.rs" "write_marketplace_source" 17 false
      [];

    (* cli/tests/marketplace_remove.rs *)
    hself "cli/tests/marketplace_remove.rs" "codex_command" 12 false
      [];
    hself "cli/tests/marketplace_remove.rs" "configured_marketplace_update" 18 false
      [];
    hself "cli/tests/marketplace_remove.rs" "write_installed_marketplace" 27 false
      [];

    (* cli/tests/marketplace_upgrade.rs *)
    hself "cli/tests/marketplace_upgrade.rs" "codex_command" 10 false
      [];

    (* cli/tests/mcp_add_remove.rs *)
    hself "cli/tests/mcp_add_remove.rs" "codex_command" 17 false
      [];

    (* cli/tests/mcp_list.rs *)
    hself "cli/tests/mcp_list.rs" "codex_command" 32 false
      [];
    hself "cli/tests/mcp_list.rs" "configure_http_oauth_server" 38 true
      [];

    (* cli/tests/mcp_login.rs *)
    hself "cli/tests/mcp_login.rs" "new" 41 true
      [(Self_path_call, "with_scopes", "plain+chain:await", 0)];
    hself "cli/tests/mcp_login.rs" "with_scopes" 45 true
      [(Self_struct_literal, "let", "fields:3", 0)];
    hself "cli/tests/mcp_login.rs" "mount_oauth" 75 true
      [(Self_field, "issuer", "plain+terminal", 1); (Self_field, "server", "plain+chain:uri", 1); (Self_field, "server", "plain+chain:uri", 1); (Self_field, "server", "borrow+terminal", 0); (Self_field, "server", "borrow+terminal", 0)];
    hself "cli/tests/mcp_login.rs" "mount_resource_metadata" 112 true
      [(Self_field, "server", "plain+chain:uri", 0); (Self_field, "server", "borrow+terminal", 0); (Self_field, "issuer", "plain+terminal", 1); (Self_field, "issuer", "plain+terminal", 1); (Self_field, "server", "borrow+terminal", 0)];
    hself "cli/tests/mcp_login.rs" "start" 136 true
      [(Self_field, "home", "plain+chain:path", 0); (Self_field, "home", "plain+chain:path", 0)];
    hself "cli/tests/mcp_login.rs" "read_authorization_url" 173 true
      [];
    hself "cli/tests/mcp_login.rs" "callback" 201 false
      [(Self_field, "authorization_url", "plain+chain:query_pairs", 0)];
    hself "cli/tests/mcp_login.rs" "finish" 212 true
      [(Self_field, "child", "plain+chain:wait_with_output", 1); (Self_field, "stdout", "plain+chain:read_to_string", 1); (Self_field, "transcript", "mut-borrow+terminal", 1); (Self_field, "transcript", "plain+chain:into_bytes", 0)];
    hself "cli/tests/mcp_login.rs" "assert_no_browser_exchanges_pasted_callback_and_saves_credentials" 332 true
      [];

    (* cli/tests/plugin_cli.rs *)
    hself "cli/tests/plugin_cli.rs" "marketplace_list_row" 38 false
      [];
    hself "cli/tests/plugin_cli.rs" "codex_command" 46 false
      [];
    hself "cli/tests/plugin_cli.rs" "codex_command_in" 53 false
      [];
    hself "cli/tests/plugin_cli.rs" "configured_local_marketplace" 59 false
      [];
    hself "cli/tests/plugin_cli.rs" "write_plugins_enabled_config" 68 false
      [];
    hself "cli/tests/plugin_cli.rs" "write_marketplace_source_with_manifest" 78 false
      [];
    hself "cli/tests/plugin_cli.rs" "write_marketplace_source" 99 false
      [];
    hself "cli/tests/plugin_cli.rs" "write_marketplace_source_with_explicit_empty_products" 117 false
      [];
    hself "cli/tests/plugin_cli.rs" "setup_local_marketplace" 138 false
      [];
    hself "cli/tests/plugin_cli.rs" "setup_unconfigured_local_marketplace" 152 false
      [];
    hself "cli/tests/plugin_cli.rs" "setup_local_marketplace_with_explicit_empty_products" 160 false
      [];
    hself "cli/tests/plugin_cli.rs" "setup_configured_marketplace_without_manifest" 174 false
      [];
    hself "cli/tests/plugin_cli.rs" "setup_configured_marketplace_with_malformed_manifest" 187 false
      [];
    hself "cli/tests/plugin_cli.rs" "setup_local_marketplace_with_implicit_system_roots" 209 false
      [];
    hself "cli/tests/plugin_cli.rs" "setup_custom_marketplace_under_implicit_system_root" 244 false
      [];
    hself "cli/tests/plugin_cli.rs" "remove_installed_plugin_config" 264 false
      [];
    hself "cli/tests/plugin_cli.rs" "setup_configured_local_marketplace_with_missing_source" 288 false
      [];
    hself "cli/tests/plugin_cli.rs" "setup_configured_local_marketplace_with_invalid_name" 302 false
      [];
    hself "cli/tests/plugin_cli.rs" "assert_configured_marketplace_snapshot_failure" 317 false
      [];
    hself "cli/tests/plugin_cli.rs" "assert_marketplace_failure" 332 false
      [];
    hself "cli/tests/plugin_cli.rs" "assert_plugin_list_succeeds_when_stdout_closes_early" 654 true
      [];
    hself "cli/tests/plugin_cli.rs" "sample_remote_plugin_bundle" 1194 false
      [];
    hself "cli/tests/plugin_cli.rs" "new" 1222 true
      [(Self_struct_literal, "Ok", "fields:3", 0)];
    hself "cli/tests/plugin_cli.rs" "write_local_curated_marketplace" 1262 false
      [(Self_field, "home", "plain+chain:path", 0); (Self_field, "home", "plain+chain:path", 0)];
    hself "cli/tests/plugin_cli.rs" "run" 1295 true
      [(Self_field, "home", "plain+chain:path", 0); (Self_field, "home", "plain+chain:path", 0); (Self_field, "home", "plain+chain:path", 0)];
    hself "cli/tests/plugin_cli.rs" "success" 1309 true
      [(Self_method, "run", "plain+chain:await", 0)];
    hself "cli/tests/plugin_cli.rs" "expected_remote_installation" 1320 false
      [];

    (* cli/tests/queue.rs *)
    hself "cli/tests/queue.rs" "socket_test_home" 31 false
      [];
    hself "cli/tests/queue.rs" "respond_to_queue_request" 40 true
      [];
    hself "cli/tests/queue.rs" "run_remote_queue_command" 225 true
      [];
    hself "cli/tests/queue.rs" "wait_for_socket" 273 true
      [];
    hself "cli/tests/queue.rs" "assert_queue_rejects_daemon_bypass" 991 true
      [];

    (* cli/tests/rollout_trace.rs *)
    hself "cli/tests/rollout_trace.rs" "reduce_with_recording_binary" 333 true
      [];

    (* cli/tests/sandbox_cloud_config.rs *)
    hself "cli/tests/sandbox_cloud_config.rs" "run_cloud_sandbox" 253 true
      [];
    hself "cli/tests/sandbox_cloud_config.rs" "run_cloud_sandbox_command" 271 true
      [];

    (* cli/tests/sandbox_network_proxy.rs *)
    hself "cli/tests/sandbox_network_proxy.rs" "sandbox_unavailable" 18 false
      [];

    (* cli/tests/sandbox_tty.rs *)
    hself "cli/tests/sandbox_tty.rs" "run_probe" 93 true
      [];

    (* cli/tests/shared_sandbox_launcher.rs *)
    hself "cli/tests/shared_sandbox_launcher.rs" "sandbox_available" 29 false
      [];
    hself "cli/tests/shared_sandbox_launcher.rs" "sandbox_available" 46 false
      [];
    hself "cli/tests/shared_sandbox_launcher.rs" "spawn_launcher" 95 false
      [];
    hself "cli/tests/shared_sandbox_launcher.rs" "start_launcher" 111 true
      [];
    hself "cli/tests/shared_sandbox_launcher.rs" "next_event" 120 true
      [];
    hself "cli/tests/shared_sandbox_launcher.rs" "stop_launcher" 160 true
      [];

    (* cli/tests/update.rs *)
    hself "cli/tests/update.rs" "codex_command" 6 false
      [];

    (* cli/tests/worktree.rs *)
    hself "cli/tests/worktree.rs" "git" 20 false
      [];
    hself "cli/tests/worktree.rs" "feed" 44 false
      [(Self_tuple_field, "0", "plain+chain:push", 1); (Self_tuple_field, "0", "plain+terminal", 1); (Self_tuple_field, "0", "plain+chain:clear", 2); (Self_tuple_field, "0", "plain+terminal", 1); (Self_tuple_field, "0", "plain+chain:clear", 2); (Self_tuple_field, "0", "borrow+terminal", 2); (Self_tuple_field, "0", "borrow+terminal", 2); (Self_tuple_field, "0", "plain+chain:remove", 3)];
    hself "cli/tests/worktree.rs" "rejected_start" 77 true
      [];
    hself "cli/tests/worktree.rs" "worktree_start_and_fork" 151 true
      [];
    hself "cli/tests/worktree.rs" "drop" 279 false
      [(Self_tuple_field, "0", "plain+chain:output", 0)];

    (* exec/tests/event_processor_with_json_output.rs *)
    hself "exec/tests/event_processor_with_json_output.rs" "final_answer_events" 1596 false
      [];
    hself "exec/tests/event_processor_with_json_output.rs" "check_streamed_final_message" 1831 false
      [];

    (* exec/tests/suite/approval_policy.rs *)
    hself "exec/tests/suite/approval_policy.rs" "run_exec_with_config" 7 true
      [];
    hself "exec/tests/suite/approval_policy.rs" "run_exec_with_auto_review_config" 34 true
      [];

    (* exec/tests/suite/completion_backfill_tests.rs *)
    hself "exec/tests/suite/completion_backfill_tests.rs" "body_contains" 17 false
      [];

    (* exec/tests/suite/daybreak.rs *)
    hself "exec/tests/suite/daybreak.rs" "started_thread" 9 false
      [];
    hself "exec/tests/suite/daybreak.rs" "configured_daybreak_exec" 225 true
      [];

    (* exec/tests/suite/ephemeral.rs *)
    hself "exec/tests/suite/ephemeral.rs" "exec_sse_response" 10 false
      [];
    hself "exec/tests/suite/ephemeral.rs" "session_rollout_count" 18 false
      [];

    (* exec/tests/suite/resume.rs *)
    hself "exec/tests/suite/resume.rs" "find_session_file_containing_marker" 20 false
      [];
    hself "exec/tests/suite/resume.rs" "extract_conversation_id" 68 false
      [];
    hself "exec/tests/suite/resume.rs" "last_user_image_count" 80 false
      [];
    hself "exec/tests/suite/resume.rs" "exec_sse_response" 113 false
      [];
    hself "exec/tests/suite/resume.rs" "mount_exec_responses" 123 true
      [];

    (* exec/tests/suite/sandbox.rs *)
    hself "exec/tests/suite/sandbox.rs" "spawn_command_under_sandbox" 15 true
      [];
    hself "exec/tests/suite/sandbox.rs" "linux_sandbox_test_env" 101 true
      [];
    hself "exec/tests/suite/sandbox.rs" "can_apply_linux_sandbox_policy" 124 true
      [];
    hself "exec/tests/suite/sandbox.rs" "unix_sock_body" 419 false
      [];
    hself "exec/tests/suite/sandbox.rs" "run_code_under_sandbox" 505 true
      [];

    (* exec/tests/suite/seatbelt.rs *)
    hself "exec/tests/suite/seatbelt.rs" "workspace_fixture" 122 false
      [];
    hself "exec/tests/suite/seatbelt.rs" "permission_profile" 133 false
      [];
    hself "exec/tests/suite/seatbelt.rs" "denied_glob_profile" 154 false
      [];
    hself "exec/tests/suite/seatbelt.rs" "run_sandboxed_command" 164 true
      [];
    hself "exec/tests/suite/seatbelt.rs" "run_path_command" 184 true
      [];
    hself "exec/tests/suite/seatbelt.rs" "assert_denied_read" 198 true
      [];
    hself "exec/tests/suite/seatbelt.rs" "assert_file_contents" 212 false
      [];
    hself "exec/tests/suite/seatbelt.rs" "run_shell_command" 216 true
      [];
    hself "exec/tests/suite/seatbelt.rs" "run_after_policy_applied" 236 true
      [];

    (* exec/tests/suite/server_error_exit.rs *)
    hself "exec/tests/suite/server_error_exit.rs" "command" 33 false
      [(Self_value, "self", "match-scrutinee", 0); (Self_variant_pattern, "JsonStdout", "arm-pattern", 1); (Self_variant_pattern, "HumanStderr", "arm-pattern", 1)];
    hself "exec/tests/suite/server_error_exit.rs" "check_sigterm_cleanup" 102 true
      [];

    (* exec/tests/suite/worktree.rs *)
    hself "exec/tests/suite/worktree.rs" "git" 24 false
      [];
    hself "exec/tests/suite/worktree.rs" "started_thread" 43 false
      [];
  ]

let live_helper_self_case_count =
  List.length live_helper_self_cases

let key file name line =
  file ^ "\t" ^ name ^ "\t" ^ string_of_int line

let row_keys =
  List.sort String.compare
    (List.map
       (fun c -> key c.hself_file c.hself_name c.hself_line)
       live_helper_self_cases)

let all_entries =
  List.concat_map (fun c -> c.hself_entries)
    live_helper_self_cases

let kind_count kind =
  List.length
    (List.filter (fun (k, _, _, _) -> k = kind)
       all_entries)

let kind_cases kind =
  List.length
    (List.filter
       (fun c ->
         List.exists (fun (k, _, _, _) -> k = kind)
           c.hself_entries)
       live_helper_self_cases)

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

let subject_contains_count needle =
  List.length
    (List.filter
       (fun (_, s, _, _) -> contains s needle)
       all_entries)

let distinct strings =
  List.length (List.sort_uniq String.compare strings)

let domain_entries domain =
  List.fold_left
    (fun acc c ->
      acc
      + if domain_of_file c.hself_file = domain then
          List.length c.hself_entries
        else 0)
    0 live_helper_self_cases

let domain_kind_count domain kind =
  List.fold_left
    (fun acc c ->
      acc
      + if domain_of_file c.hself_file = domain then
          List.length
            (List.filter
               (fun (k, _, _, _) -> k = kind)
               c.hself_entries)
        else 0)
    0 live_helper_self_cases

let domain_rows domain =
  List.length
    (List.filter
       (fun c -> domain_of_file c.hself_file = domain)
       live_helper_self_cases)

let domain_cases_with_entries domain =
  List.length
    (List.filter
       (fun c ->
         domain_of_file c.hself_file = domain
         && c.hself_entries <> [])
       live_helper_self_cases)

let cases_with_kind_count n =
  List.length
    (List.filter
       (fun c ->
         List.length
           (List.sort_uniq compare
              (List.map (fun (k, _, _, _) -> k)
                 c.hself_entries))
         = n)
       live_helper_self_cases)

let entries_of_async async_ =
  List.fold_left
    (fun acc c ->
      acc
      + if c.hself_async = async_ then
          List.length c.hself_entries
        else 0)
    0 live_helper_self_cases

let max_entries =
  List.fold_left
    (fun acc c -> max acc (List.length c.hself_entries))
    0 live_helper_self_cases

let depth_count n =
  List.length
    (List.filter (fun (_, _, _, d) -> d = n)
       all_entries)



let live_helper_self_goldens_check () =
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
  let round65_keys =
    List.sort String.compare
      (List.map
         (fun c ->
           let open
             Codex_cli_live_test_helper_underscore_surface
           in
           key c.huns_file c.huns_name c.huns_line)
         Codex_cli_live_test_helper_underscore_surface
         .live_helper_underscore_cases)
  in
  [
    ( "141 helper rows, set equals round-20 Helper_fn \
       registry and round-65 rows",
      live_helper_self_case_count = 141
      && row_keys = registry_keys
      && row_keys = round65_keys );
    ( "row order and async flags agree with round 65, \
       55 async",
      List.length
        (List.filter (fun c -> c.hself_async)
           live_helper_self_cases)
      = 55
      && List.for_all2
           (fun c d ->
             let open
               Codex_cli_live_test_helper_underscore_surface
             in
             c.hself_file = d.huns_file
             && c.hself_name = d.huns_name
             && c.hself_line = d.huns_line
             && c.hself_async = d.huns_async)
           live_helper_self_cases
           Codex_cli_live_test_helper_underscore_surface
           .live_helper_underscore_cases );
    ( "67 entries in 29 helpers, 112 spelling none",
      List.length all_entries = 67
      && List.length
           (List.filter
              (fun c -> c.hself_entries <> [])
              live_helper_self_cases)
         = 29 );
    ( "sync 40 against async 27 entries, 16 sync and \
       13 async helpers carrying",
      entries_of_async false = 40
      && entries_of_async true = 27
      && List.length
           (List.filter
              (fun c ->
                (not c.hself_async) && c.hself_entries <> [])
              live_helper_self_cases)
         = 16
      && List.length
           (List.filter
              (fun c -> c.hself_async && c.hself_entries <> [])
              live_helper_self_cases)
         = 13 );
    ( "43 integration, 12 support, 9 doctor, 3 exec \
       entries",
      domain_entries Integration_helper = 43
      && domain_entries Support_helper = 12
      && domain_entries Doctor_helper = 9
      && domain_entries Exec_helper = 3 );
    ( "95/32/5/9 rows, 19/1/2/7 carrying entries by \
       domain",
      domain_rows Integration_helper = 95
      && domain_rows Exec_helper = 32
      && domain_rows Doctor_helper = 5
      && domain_rows Support_helper = 9
      && domain_cases_with_entries Integration_helper
         = 19
      && domain_cases_with_entries Exec_helper = 1
      && domain_cases_with_entries Doctor_helper = 2
      && domain_cases_with_entries Support_helper = 7 );
    ( "39 files define helpers, 9 carry entries",
      distinct
        (List.map (fun c -> c.hself_file)
           live_helper_self_cases)
      = 39
      && distinct
           (List.map (fun c -> c.hself_file)
              (List.filter
                 (fun c -> c.hself_entries <> [])
                 live_helper_self_cases))
         = 9 );
    ( "max 8 entries, feed and doctor command hold \
       16 of 67",
      max_entries = 8
      && List.fold_left
           (fun acc c ->
             acc
             + if
                 c.hself_name = "feed"
                 || c.hself_file
                    = "cli/tests/doctor_path_safety.rs"
                    && c.hself_name = "command"
               then List.length c.hself_entries
               else 0)
           0 live_helper_self_cases
         = 16 );
    ( "Self_field 41 in 14, Self_tuple_field 10 in 3",
      kind_count Self_field = 41
      && kind_cases Self_field = 14
      && kind_count Self_tuple_field = 10
      && kind_cases Self_tuple_field = 3 );
    ( "struct literal 6, method 5, path call and \
       variant 2 each, value 1",
      kind_count Self_struct_literal = 6
      && kind_count Self_method = 5
      && kind_count Self_path_call = 2
      && kind_count Self_variant_pattern = 2
      && kind_count Self_value = 1 );
    ( "field heads home 11, server 7, codex_home and \
       issuer 3",
      subject_count "home" = 11
      && subject_count "server" = 7
      && subject_count "codex_home" = 3
      && subject_count "issuer" = 3 );
    ( "tuple index 0 ten times, command method 2",
      subject_count "0" = 10
      && subject_count "command" = 2
      && subject_count "run" = 1 );
    ( "plain chain path 15, borrow terminal 13, \
       plain terminal 9",
      detail_count "plain+chain:path" = 15
      && detail_count "borrow+terminal" = 13
      && detail_count "plain+terminal" = 9 );
    ( "chain uri 3, await 3, join output clear 2 \
       each",
      detail_count "plain+chain:uri" = 3
      && detail_count "plain+chain:await" = 3
      && detail_count "plain+chain:join" = 2
      && detail_count "plain+chain:output" = 2
      && detail_count "plain+chain:clear" = 2 );
    ( "one mut-borrow, the transcript; no borrow \
       chains",
      detail_count "mut-borrow+terminal" = 1
      && subject_count "transcript" = 2
      && List.for_all
           (fun (_, _, d, _) ->
             not (contains d "borrow+chain"))
           all_entries );
    ( "struct wrappers Ok 3, Ok(Some) Ok(tuple) let \
       1 each; fields 3/6/4 as 3/2/1",
      subject_count "Ok" = 3
      && subject_count "Ok(Some)" = 1
      && subject_count "Ok(tuple)" = 1
      && subject_count "let" = 1
      && detail_count "fields:3" = 3
      && detail_count "fields:6" = 2
      && detail_count "fields:4" = 1 );
    ( "path calls for_backend with_scopes, variants \
       JsonStdout HumanStderr, lone match self",
      subject_count "for_backend" = 1
      && subject_count "with_scopes" = 1
      && subject_count "JsonStdout" = 1
      && subject_count "HumanStderr" = 1
      && detail_count "arm-pattern" = 2
      && detail_count "match-scrutinee" = 1 );
    ( "31 distinct subjects, home 11 the mode; 22 \
       distinct details",
      distinct (List.map (fun (_, s, _, _) -> s)
                  all_entries)
      = 31
      && distinct (List.map (fun (_, _, d, _) -> d)
                     all_entries)
         = 22 );
    ( "one kind in 27 helpers, two in 2, none in \
       112",
      cases_with_kind_count 1 = 27
      && cases_with_kind_count 2 = 2
      && cases_with_kind_count 0 = 112 );
    ( "exec holds only value and variants; doctor \
       field-led",
      domain_kind_count Exec_helper Self_value = 1
      && domain_kind_count Exec_helper
           Self_variant_pattern
         = 2
      && domain_kind_count Exec_helper Self_field = 0
      && domain_kind_count Doctor_helper Self_field = 8
      && domain_kind_count Support_helper Self_method
         = 3 );
    ( "57 self against 10 Self tokens by kind split",
      kind_count Self_field + kind_count Self_tuple_field
      + kind_count Self_method + kind_count Self_value
      = 57
      && kind_count Self_struct_literal
         + kind_count Self_path_call
         + kind_count Self_variant_pattern
         = 10 );
    ( "brace depth 0/1/2/3 as 49/13/4/1, none deeper",
      depth_count 0 = 49
      && depth_count 1 = 13
      && depth_count 2 = 4
      && depth_count 3 = 1
      && depth_count 4 = 0 );
  ]
