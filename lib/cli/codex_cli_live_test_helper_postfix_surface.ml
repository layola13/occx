(* Cli completeness deepening round 49: live-test
   helper-body postfix operator surface
   (2026-12-25; upstream 52baeae).

   Remaining untranscribed cli surface was 0; rounds
   20/22/24/26-48 transcribed the helper definitions,
   imports, attributes and helper-body async/time,
   filesystem, JSON, network, environment/
   configuration, process-launch, assertion/failure,
   text, collection/iterator, conversion/ownership,
   control-flow, macro-invocation, scalar-literal,
   binding, value-operator, projection, method-call,
   free/path-call, constructor/variant, borrow/
   reference, closure, aggregate and explicit-type
   surfaces, but no round extracted the postfix
   operators the 141 helper fns themselves spell --
   the ? error propagation every scenario builder
   returns through and the .await suspension points
   of the 55 async helpers, each previously counted
   only outside another round's taxonomy (round 32
   [?] 580 with 80 [.await?], round 40 await 191,
   round 39 the +try/+await flags on let
   initializers).  This module transcribes that
   surface 1:1 per helper, in body order, over all
   67 live-test .rs files (string/comment/raw-string
   aware, nested fn bodies excluded from their
   parent and counted in their own row, closure
   bodies included, attribute spans excluded; the
   fn census reconciles exactly 565 = 424 cases +
   141 helpers, the (file, name, line) row set and
   order equal the round-20 Helper_fn set and the
   round-48 rows exactly with async agreement):
   771 entries in 111 helpers, the other 30 spelling
   neither operator in-body (every one sync -- all
   55 async helpers await).  Async-led: async
   helpers carry 587 entries against 184 sync.
   Domains integration 656 entries in 84 helpers,
   exec 59/17, support 36/6, doctor 20/4; 39 files
   define helpers, 35 carry entries; max 176 in
   worktree_start_and_fork, then daemon_startup 82
   -- the two scenario helpers hold 258 of the 771.
   The subject is the operand head form (path:/
   method:/call:<callee>, await, try, name:<ident>,
   macro:<name>, async_block, paren), the detail is
   the token that follows the operator (next:semi,
   next:try, next:close_paren, next:comma,
   next:method:/field:<name>, next:brace,
   next:close_brace, next:body_tail, next:index,
   next:else, next:cast, next:op:<op>), the int is
   the brace depth of the operator inside the helper
   body (0 at statement level).

   - Try_operator 580 in 100 helpers (44 of 55 async
     carrying 396, 56 of 86 sync carrying 184), the
     propagation spine: operand path: 246 (write 59,
     cargo_bin 28, new 27, create_dir_all 18, read
     16, from_slice 12), method: 167 (context 74,
     canonicalize and output 17 each, with_context
     9, pid 5, try_into 4 -- the 3 collect::<Result>
     turbofish collects among them), await 80 (the
     .await? sequence), call: 52 (git 14,
     record_user_marketplace 7,
     write_plugins_enabled_config 6), try 25 (the
     second ? of a ?? chain, one of them a third),
     name: 8 (result 3, message 2, credential_
     update/status/byte singletons), macro:
     find_resource 1 and paren 1 (the grouped tail
     of started_thread) complete the operands; no
     field, index, literal, struct or block operand
     is ever tried directly.  What follows: semi 374
     (statement position), close_paren 71 and comma
     43 (argument position), try 25 (the ?? chains),
     method: 41 (iter 6, join/context/len/success
     3 each -- a tried value chained onward), index
     4, field:status 4, brace 3 (if-condition),
     close_brace 3, op:== 3 and op:!= 2, else 2
     (let-else scrutinee), body_tail 2, cast 1.
   - Await_operator 191 in 55 helpers, exactly the
     async set, none in a sync helper: operand
     method: 104 (mount 24, send 20,
     received_requests 11, output 7, recv 5, verify
     4), path: 48 (timeout 17, start 9,
     start_mock_server 4, sleep and spawn_pty_
     process 3), call: 36 (timeout 8, rejected_start
     5, spawn_command_under_sandbox 4), name: 2
     (the exit/exit_rx channel receivers) and
     async_block 1 (the immediately-awaited block
     in daemon_startup); no macro, field, index or
     literal is ever awaited.  What follows: try 80
     (the .await? sequence), semi 64, method: 36
     (context 24 and with_context 4 -- the awaited
     value contextualized before its own ?, expect
     5, map 2, map_err 1), brace 5 (if/while
     condition), body_tail 4, comma 1, close_brace
     1.  44 helpers spell both operators, 56 try
     only, 11 await only, 30 neither.  Subjects 146
     distinct, await 80 the mode, then method:
     context 74 and path:write 59; the 17 subjects
     with >= 10 entries hold 476 of the 771, 63 are
     singletons.  Details 38 distinct, next:semi
     438 the mode, then next:try 105 (80 awaited
     plus 25 double-try), next:close_paren 71,
     next:comma 44.  Brace depth 0 holds 465
     entries, 1 holds 109, 2 holds 79, 3 holds 46,
     4 holds 12, 5 holds 32 (the select!/match
     nests of the two scenario helpers), 6/7/8 hold
     10/9/8, max 9 once.

   Outside the taxonomy, counted here: the ?
   spellings that are not propagation -- none in
   any helper body outside strings and comments
   (no Option<?> type, no ?Sized bound, the 580
   reconcile as every ? token of the 141 bodies);
   await as a plain identifier -- none, every await
   token is the postfix operator (191 = every
   .await); the .await of a nested fn is that
   helper's own row, excluded here with its body.
   Recheck of rounds 26/32/36/39/40/42/43 against
   this extractor (registered, earlier rounds not
   rewritten): round 32's [?] 580 in 100 helpers
   with max 132 and the integration 502 / exec 31 /
   support 29 / doctor 18 split reproduce term for
   term as Try_operator, its 80 [.await?] as the
   await operand, its 58 propagating with no assert
   entry being the complement of its own taxonomy;
   rounds 26/40's await 191 reproduces as
   Await_operator and round 26's all-55-async-await
   as its 55 helpers; round 42's 36 directly
   method-chained awaits reproduce as the await
   next:method: count; round 43's post-call shapes
   reproduce exactly as direct operands -- its 298
   ?-tried path/free calls are the 246 path: plus
   52 call: try operands, its 84 .await-ed the 48
   path: plus 36 call: await operands; round 39's
   +try 259 / +await 95 let-initializer flags are
   the subset of these operators sitting in a let
   initializer, not re-registered here.  The
  漏登记 is the postfix layer itself: 771 operators
   no round registered as a surface, in particular
   the 374 statement-position tries, the 25 ??
   double propagations and the 36 await-then-
   contextualize chains.  No production deviation
   found this round (test-only surface, no
   production cli code touched).  Goldens cross-
   check the row set against the round-20 Helper_fn
   registry and the round-48 rows (exact set and
   order equality on file/name/line, async
   agreement), pin every operand and following-
   token shape, per-domain splits and depths.
   Nothing here runs a test; live replay of the 424
   stays with the differential loop.

   Reuse: ococ has no codex live-test surface;
   nothing carried verbatim per lion criterion, no
   link to ocaml_opencode_lib.  New-write share:
   100% (helper postfix data is upstream semantics
   copied 1:1; operand heads, following tokens and
   counts only, no string or fixture values). *)

type helper_postfix_kind =
  | Try_operator
  | Await_operator

type helper_postfix_domain =
  | Doctor_helper
  | Integration_helper
  | Exec_helper
  | Support_helper

type live_helper_postfix_case = {
  hp_file : string;
  hp_name : string;
  hp_line : int;
  hp_async : bool;
  hp_entries :
    (helper_postfix_kind * string * string * int) list;
      (* kind, operand head, following-token detail,
         brace depth, in body order *)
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

let live_helper_postfix_cases =
  [

    (* cli/tests/app_server.rs *)
    hp "cli/tests/app_server.rs" "codex_command" 14 false
      [(Try_operator, "path:cargo_bin", "next:close_paren", 0)];

    (* cli/tests/app_server_daemon/package.rs *)
    hp "cli/tests/app_server_daemon/package.rs" "packaged_daemon_launch" 21 false
      [(Try_operator, "path:new", "next:semi", 0);
        (Try_operator, "path:create_dir_all", "next:semi", 1);
        (Try_operator, "path:hard_link", "next:semi", 0);
        (Try_operator, "path:write_executable", "next:semi", 1);
        (Try_operator, "path:to_vec", "next:comma", 0);
        (Try_operator, "path:write", "next:semi", 0);
        (Try_operator, "path:remove_file", "next:semi", 1);
        (Try_operator, "path:symlink", "next:semi", 1);
        (Try_operator, "method:canonicalize", "next:semi", 0);
        (Try_operator, "path:remove_file", "next:semi", 1);
        (Try_operator, "path:write", "next:semi", 3);
        (Try_operator, "path:write", "next:semi", 0);
        (Try_operator, "method:canonicalize", "next:semi", 0);
        (Try_operator, "method:context", "next:semi", 0);
        (Try_operator, "path:from_slice", "next:semi", 0);
        (Try_operator, "method:canonicalize", "next:method:join", 0);
        (Try_operator, "method:canonicalize", "next:method:join", 0);
        (Try_operator, "method:context", "next:close_paren", 0);
        (Try_operator, "method:canonicalize", "next:comma", 0);
        (Try_operator, "method:canonicalize", "next:comma", 0);
        (Try_operator, "method:pid", "next:close_paren", 1);
        (Try_operator, "method:canonicalize", "next:semi", 1);
        (Try_operator, "method:pid", "next:semi", 1);
        (Try_operator, "path:read", "next:semi", 1);
        (Try_operator, "method:output", "next:semi", 1);
        (Try_operator, "method:pid", "next:comma", 1);
        (Try_operator, "method:canonicalize", "next:comma", 1);
        (Try_operator, "path:remove_file", "next:semi", 1);
        (Try_operator, "method:output", "next:semi", 1);
        (Try_operator, "method:pid", "next:comma", 1);
        (Try_operator, "method:canonicalize", "next:comma", 1);
        (Try_operator, "path:write_executable", "next:semi", 1);
        (Try_operator, "method:output", "next:semi", 1);
        (Try_operator, "path:from_slice", "next:semi", 1);
        (Try_operator, "method:pid", "next:comma", 1);
        (Try_operator, "call:wait_for_exit", "next:semi", 1);
        (Try_operator, "call:wait_for_exit", "next:semi", 2);
        (Try_operator, "method:context", "next:close_paren", 1);
        (Try_operator, "method:canonicalize", "next:comma", 1);
        (Try_operator, "path:read", "next:comma", 1);
        (Try_operator, "path:read", "next:comma", 1);
        (Try_operator, "path:read", "next:comma", 2);
        (Try_operator, "method:lifecycle", "next:index", 1);
        (Try_operator, "method:lifecycle", "next:index", 1);
        (Try_operator, "method:canonicalize", "next:comma", 1)];

    (* cli/tests/app_server_daemon/support.rs *)
    hp "cli/tests/app_server_daemon/support.rs" "new" 24 false
      [(Try_operator, "method:tempdir_in", "next:semi", 0);
        (Try_operator, "path:cargo_bin", "next:semi", 0);
        (Try_operator, "path:canonicalize", "next:semi", 0);
        (Try_operator, "method:context", "next:close_paren", 0);
        (Try_operator, "path:create_dir_all", "next:semi", 0);
        (Try_operator, "call:copy_executable", "next:semi", 1);
        (Try_operator, "method:output", "next:field:status", 1);
        (Try_operator, "call:copy_executable", "next:semi", 1);
        (Try_operator, "path:write", "next:semi", 0);
        (Try_operator, "path:symlink", "next:semi", 0);
        (Try_operator, "path:create_dir", "next:semi", 0);
        (Try_operator, "path:write", "next:semi", 0)];
    hp "cli/tests/app_server_daemon/support.rs" "command" 75 false [];
    hp "cli/tests/app_server_daemon/support.rs" "lifecycle" 81 false
      [(Try_operator, "method:output", "next:semi", 0);
        (Try_operator, "path:from_slice", "next:close_paren", 0)];
    hp "cli/tests/app_server_daemon/support.rs" "pid" 94 false
      [(Try_operator, "method:with_context", "next:semi", 0);
        (Try_operator, "path:from_slice", "next:index", 0);
        (Try_operator, "method:context", "next:cast", 0)];
    hp "cli/tests/app_server_daemon/support.rs" "drop" 104 false [];
    hp "cli/tests/app_server_daemon/support.rs" "signal" 116 false
      [(Try_operator, "method:context", "next:semi", 0)];
    hp "cli/tests/app_server_daemon/support.rs" "wait_for_exit" 126 false
      [(Try_operator, "method:context", "next:semi", 1)];

    (* cli/tests/app_server_daemon_windows.rs *)
    hp "cli/tests/app_server_daemon_windows.rs" "drop" 56 false [];

    (* cli/tests/cloud_config.rs *)
    hp "cli/tests/cloud_config.rs" "for_backend" 59 true
      [(Await_operator, "path:start", "next:semi", 0);
        (Try_operator, "path:new", "next:semi", 0);
        (Try_operator, "path:write", "next:semi", 0);
        (Try_operator, "path:from_absolute_path", "next:close_paren", 0);
        (Await_operator, "call:load_config_toml_with_layer_stack", "next:try", 0);
        (Try_operator, "await", "next:semi", 0);
        (Try_operator, "call:write_chatgpt_auth", "next:semi", 0)];
    hp "cli/tests/cloud_config.rs" "new" 105 true
      [(Await_operator, "path:for_backend", "next:try", 0);
        (Try_operator, "await", "next:else", 0);
        (Await_operator, "method:mount", "next:semi", 0)];
    hp "cli/tests/cloud_config.rs" "command" 142 false
      [(Try_operator, "path:cargo_bin", "next:close_paren", 0)];
    hp "cli/tests/cloud_config.rs" "output" 160 true
      [(Try_operator, "method:command", "next:method:output", 0);
        (Await_operator, "method:output", "next:try", 0);
        (Try_operator, "await", "next:semi", 0)];
    hp "cli/tests/cloud_config.rs" "assert_user_config_unchanged" 173 false
      [(Try_operator, "path:read_to_string", "next:comma", 0)];
    hp "cli/tests/cloud_config.rs" "mock_startup_bundle" 475 true
      [(Await_operator, "method:reset", "next:semi", 0);
        (Await_operator, "method:mount", "next:semi", 0)];
    hp "cli/tests/cloud_config.rs" "successful_json" 535 true
      [(Await_operator, "method:output", "next:try", 0);
        (Try_operator, "await", "next:semi", 0);
        (Try_operator, "path:from_slice", "next:close_paren", 0)];
    hp "cli/tests/cloud_config.rs" "check_registration" 764 true
      [(Await_operator, "path:for_backend", "next:try", 0);
        (Try_operator, "await", "next:method:context", 0);
        (Try_operator, "method:context", "next:semi", 0);
        (Await_operator, "call:mock_startup_bundle", "next:semi", 1);
        (Await_operator, "method:mount", "next:semi", 0);
        (Try_operator, "path:write", "next:semi", 0);
        (Try_operator, "method:command", "next:semi", 0);
        (Await_operator, "call:timeout", "next:try", 0);
        (Try_operator, "await", "next:try", 0);
        (Try_operator, "try", "next:semi", 0);
        (Await_operator, "method:received_requests", "next:method:context", 0);
        (Try_operator, "method:context", "next:semi", 0)];

    (* cli/tests/common/remote_exec.rs *)
    hp "cli/tests/common/remote_exec.rs" "start" 38 true
      [(Await_operator, "path:start_mock_server", "next:semi", 0);
        (Try_operator, "call:create_final_assistant_message_sse_response", "next:comma", 0);
        (Await_operator, "method:mount_as_scoped", "next:semi", 0);
        (Try_operator, "method:write", "next:semi", 0);
        (Await_operator, "method:build", "next:try", 0);
        (Try_operator, "await", "next:semi", 0);
        (Try_operator, "path:app_server_control_socket_path", "next:semi", 0);
        (Try_operator, "method:try_exists", "next:brace", 1);
        (Await_operator, "path:sleep", "next:semi", 2);
        (Await_operator, "call:timeout", "next:try", 0);
        (Try_operator, "await", "next:try", 0);
        (Try_operator, "try", "next:semi", 0);
        (Await_operator, "path:connect", "next:try", 0);
        (Try_operator, "await", "next:semi", 0);
        (Await_operator, "method:request_typed", "next:try", 0);
        (Try_operator, "await", "next:semi", 0);
        (Try_operator, "path:new", "next:comma", 1)];
    hp "cli/tests/common/remote_exec.rs" "caller_command" 109 false [];

    (* cli/tests/daemon_startup.rs *)
    hp "cli/tests/daemon_startup.rs" "check_terminal_resume_procfs" 16 false
      [(Try_operator, "path:read_link", "next:comma", 0);
        (Try_operator, "method:canonicalize", "next:close_paren", 0);
        (Try_operator, "path:read_link", "next:comma", 0);
        (Try_operator, "method:canonicalize", "next:close_paren", 0);
        (Try_operator, "path:read", "next:semi", 0)];
    hp "cli/tests/daemon_startup.rs" "daemon_startup" 241 true
      [(Try_operator, "path:is_elevated", "next:semi", 0);
        (Try_operator, "path:cargo_bin", "next:method:canonicalize", 0);
        (Try_operator, "method:canonicalize", "next:semi", 0);
        (Try_operator, "path:tempdir", "next:semi", 0);
        (Try_operator, "method:canonicalize", "next:semi", 0);
        (Try_operator, "method:tempdir_in", "next:semi", 0);
        (Try_operator, "path:tempdir", "next:semi", 0);
        (Try_operator, "method:output", "next:field:status", 0);
        (Try_operator, "path:create_dir", "next:semi", 1);
        (Try_operator, "path:write", "next:semi", 1);
        (Try_operator, "path:create_final_assistant_message_sse_response", "next:comma", 1);
        (Try_operator, "path:create_final_assistant_message_sse_response", "next:comma", 1);
        (Await_operator, "path:create_mock_responses_server_sequence_unchecked", "next:comma", 1);
        (Try_operator, "path:to_string", "next:comma", 0);
        (Try_operator, "path:write", "next:semi", 0);
        (Try_operator, "path:write", "next:semi", 1);
        (Try_operator, "path:tempdir", "next:semi", 0);
        (Try_operator, "path:symlink", "next:semi", 1);
        (Try_operator, "path:create_dir_all", "next:semi", 1);
        (Try_operator, "path:symlink", "next:semi", 1);
        (Try_operator, "method:or_else", "next:semi", 1);
        (Await_operator, "path:prepare_private_socket_directory", "next:try", 2);
        (Try_operator, "await", "next:semi", 2);
        (Try_operator, "path:write", "next:semi", 2);
        (Try_operator, "method:output", "next:semi", 2);
        (Try_operator, "path:read", "next:close_paren", 2);
        (Try_operator, "method:try_into", "next:comma", 3);
        (Try_operator, "path:write", "next:semi", 3);
        (Try_operator, "path:create_dir_all", "next:semi", 3);
        (Try_operator, "path:write", "next:semi", 3);
        (Try_operator, "path:current_exe", "next:close_brace", 2);
        (Await_operator, "path:spawn_pty_process", "next:try", 1);
        (Try_operator, "await", "next:semi", 1);
        (Await_operator, "method:send", "next:try", 5);
        (Try_operator, "await", "next:semi", 5);
        (Await_operator, "method:send", "next:try", 5);
        (Try_operator, "await", "next:semi", 5);
        (Try_operator, "path:read", "next:close_paren", 6);
        (Try_operator, "path:read", "next:close_paren", 5);
        (Try_operator, "path:read", "next:close_paren", 5);
        (Try_operator, "path:from_slice", "next:semi", 5);
        (Await_operator, "method:output", "next:try", 5);
        (Try_operator, "await", "next:semi", 5);
        (Await_operator, "method:send", "next:try", 5);
        (Try_operator, "await", "next:semi", 5);
        (Try_operator, "path:read_to_string", "next:semi", 5);
        (Try_operator, "macro:find_resource", "next:semi", 5);
        (Try_operator, "method:context", "next:close_brace", 6);
        (Try_operator, "method:context", "next:semi", 5);
        (Try_operator, "path:read", "next:op:!=", 5);
        (Try_operator, "path:read", "next:close_paren", 7);
        (Try_operator, "path:from_slice", "next:semi", 7);
        (Try_operator, "method:context", "next:semi", 5);
        (Try_operator, "method:context", "next:close_paren", 5);
        (Await_operator, "method:send", "next:try", 6);
        (Try_operator, "await", "next:semi", 6);
        (Try_operator, "method:context", "next:semi", 8);
        (Try_operator, "method:context", "next:semi", 8);
        (Try_operator, "method:context", "next:method:parse", 8);
        (Try_operator, "method:parse", "next:semi", 8);
        (Try_operator, "call:check_terminal_resume_procfs", "next:semi", 9);
        (Try_operator, "method:context", "next:semi", 8);
        (Try_operator, "method:parse", "next:close_paren", 8);
        (Await_operator, "method:recv", "next:method:context", 7);
        (Try_operator, "method:context", "next:semi", 7);
        (Try_operator, "method:context", "next:semi", 5);
        (Try_operator, "path:read", "next:op:!=", 5);
        (Try_operator, "path:read", "next:op:==", 5);
        (Try_operator, "method:context", "next:semi", 6);
        (Await_operator, "path:timeout", "next:semi", 1);
        (Await_operator, "path:timeout", "next:try", 2);
        (Try_operator, "await", "next:try", 2);
        (Try_operator, "try", "next:semi", 2);
        (Await_operator, "async_block", "next:semi", 0);
        (Try_operator, "method:output", "next:semi", 0);
        (Try_operator, "name:result", "next:semi", 0);
        (Try_operator, "name:result", "next:try", 0);
        (Try_operator, "try", "next:semi", 0);
        (Await_operator, "path:received_responses_requests", "next:semi", 1);
        (Await_operator, "method:build", "next:try", 1);
        (Try_operator, "await", "next:field:web_search_mode", 1);
        (Try_operator, "method:context", "next:method:iter", 2)];

    (* cli/tests/debug_clear_memories.rs *)
    hp "cli/tests/debug_clear_memories.rs" "codex_command" 9 false
      [(Try_operator, "path:cargo_bin", "next:close_paren", 0)];

    (* cli/tests/debug_models.rs *)
    hp "cli/tests/debug_models.rs" "codex_command" 6 false
      [(Try_operator, "path:cargo_bin", "next:close_paren", 0)];

    (* cli/tests/doctor_enterprise_network.rs *)
    hp "cli/tests/doctor_enterprise_network.rs" "local_provider" 24 true
      [(Await_operator, "path:start", "next:semi", 0);
        (Await_operator, "method:mount", "next:semi", 1);
        (Try_operator, "path:new", "next:semi", 0);
        (Try_operator, "path:write", "next:semi", 0)];
    hp "cli/tests/doctor_enterprise_network.rs" "local_command" 46 false
      [(Try_operator, "path:cargo_bin", "next:close_paren", 0)];
    hp "cli/tests/doctor_enterprise_network.rs" "doctor_report" 454 false
      [(Try_operator, "path:cargo_bin", "next:close_paren", 0);
        (Try_operator, "method:context", "next:semi", 0)];

    (* cli/tests/doctor_path_safety.rs *)
    hp "cli/tests/doctor_path_safety.rs" "new" 36 false
      [(Try_operator, "path:new", "next:semi", 0);
        (Try_operator, "path:create_dir", "next:semi", 0);
        (Try_operator, "path:cargo_bin", "next:semi", 0);
        (Try_operator, "call:copy_executable", "next:semi", 1);
        (Try_operator, "method:output", "next:field:status", 1);
        (Try_operator, "call:copy_executable", "next:semi", 1);
        (Try_operator, "path:create_dir_all", "next:semi", 0);
        (Try_operator, "path:create_dir_all", "next:semi", 0);
        (Try_operator, "path:write", "next:semi", 0);
        (Try_operator, "path:write_executable", "next:semi", 2);
        (Try_operator, "path:write", "next:semi", 1);
        (Try_operator, "path:write", "next:semi", 0);
        (Try_operator, "path:join_paths", "next:semi", 0)];
    hp "cli/tests/doctor_path_safety.rs" "command" 118 false [];

    (* cli/tests/exec_server.rs *)
    hp "cli/tests/exec_server.rs" "codex_command" 64 false
      [(Try_operator, "path:cargo_bin", "next:close_paren", 0)];
    hp "cli/tests/exec_server.rs" "assert_pat_registry_reload" 219 true
      [(Try_operator, "path:new", "next:semi", 0);
        (Await_operator, "path:start", "next:semi", 0);
        (Await_operator, "method:mount", "next:semi", 0);
        (Try_operator, "path:write", "next:semi", 0);
        (Try_operator, "path:to_vec", "next:comma", 0);
        (Try_operator, "path:write", "next:semi", 0);
        (Await_operator, "path:start", "next:semi", 0);
        (Await_operator, "method:mount", "next:semi", 0);
        (Await_operator, "method:mount", "next:semi", 0);
        (Await_operator, "method:mount", "next:semi", 2);
        (Await_operator, "method:mount", "next:semi", 1);
        (Await_operator, "path:start", "next:semi", 0);
        (Await_operator, "method:mount", "next:semi", 0);
        (Await_operator, "method:mount", "next:semi", 0);
        (Try_operator, "path:cargo_bin", "next:close_paren", 0);
        (Await_operator, "path:timeout", "next:semi", 0);
        (Await_operator, "method:received_requests", "next:method:map", 0);
        (Try_operator, "name:result", "next:try", 0);
        (Try_operator, "try", "next:semi", 0);
        (Try_operator, "name:credential_update", "next:method:context", 0);
        (Try_operator, "method:context", "next:semi", 0);
        (Await_operator, "method:verify", "next:semi", 0);
        (Await_operator, "method:verify", "next:semi", 0);
        (Await_operator, "method:verify", "next:semi", 0);
        (Await_operator, "method:received_requests", "next:method:context", 0);
        (Try_operator, "method:context", "next:method:len", 0)];
    hp "cli/tests/exec_server.rs" "accept_parent_lifetime_websocket" 1041 true
      [(Await_operator, "path:timeout", "next:method:context", 0);
        (Try_operator, "method:context", "next:try", 0);
        (Try_operator, "try", "next:semi", 0);
        (Await_operator, "path:timeout", "next:method:context", 0);
        (Try_operator, "method:context", "next:method:map_err", 0)];
    hp "cli/tests/exec_server.rs" "registered_parent_lifetime_executor_public_key" 1054 true
      [(Await_operator, "method:received_requests", "next:method:context", 0);
        (Try_operator, "method:context", "next:semi", 0);
        (Try_operator, "method:context", "next:semi", 0);
        (Try_operator, "path:from_slice", "next:semi", 0)];
    hp "cli/tests/exec_server.rs" "proxy_parent_lifetime_relay" 1069 true
      [(Try_operator, "name:message", "next:close_paren", 3);
        (Await_operator, "method:send", "next:try", 3);
        (Try_operator, "await", "next:semi", 3);
        (Try_operator, "name:message", "next:close_paren", 3);
        (Await_operator, "method:send", "next:try", 3);
        (Try_operator, "await", "next:semi", 3)];
    hp "cli/tests/exec_server.rs" "send_json_line" 1241 true
      [(Try_operator, "path:to_vec", "next:semi", 0);
        (Await_operator, "method:write_all", "next:try", 0);
        (Try_operator, "await", "next:semi", 0);
        (Await_operator, "method:flush", "next:try", 0);
        (Try_operator, "await", "next:semi", 0)];
    hp "cli/tests/exec_server.rs" "wait_for_response" 1300 true
      [(Await_operator, "method:read_line", "next:try", 1);
        (Try_operator, "await", "next:op:==", 1);
        (Try_operator, "path:from_str", "next:semi", 1)];
    hp "cli/tests/exec_server.rs" "assert_metric_point" 1320 false
      [(Try_operator, "method:as_str", "next:method:parse", 1)];

    (* cli/tests/features.rs *)
    hp "cli/tests/features.rs" "codex_command" 22 false
      [(Try_operator, "path:cargo_bin", "next:close_paren", 0)];

    (* cli/tests/login.rs *)
    hp "cli/tests/login.rs" "codex_command" 33 false
      [(Try_operator, "path:cargo_bin", "next:close_paren", 0)];
    hp "cli/tests/login.rs" "workload_identity_command" 39 false
      [(Try_operator, "call:codex_command", "next:semi", 0)];
    hp "cli/tests/login.rs" "write_file_auth_config" 51 false
      [(Try_operator, "path:write", "next:semi", 0)];
    hp "cli/tests/login.rs" "read_auth_json" 59 false
      [(Try_operator, "path:read_to_string", "next:semi", 0);
        (Try_operator, "path:from_str", "next:close_paren", 0)];

    (* cli/tests/marketplace_add.rs *)
    hp "cli/tests/marketplace_add.rs" "codex_command" 11 false
      [(Try_operator, "path:cargo_bin", "next:close_paren", 0)];
    hp "cli/tests/marketplace_add.rs" "write_marketplace_source" 17 false
      [(Try_operator, "path:create_dir_all", "next:semi", 0);
        (Try_operator, "path:create_dir_all", "next:semi", 0);
        (Try_operator, "path:write", "next:semi", 0);
        (Try_operator, "path:write", "next:semi", 0);
        (Try_operator, "path:write", "next:semi", 0)];

    (* cli/tests/marketplace_remove.rs *)
    hp "cli/tests/marketplace_remove.rs" "codex_command" 12 false
      [(Try_operator, "path:cargo_bin", "next:close_paren", 0)];
    hp "cli/tests/marketplace_remove.rs" "configured_marketplace_update" 18 false [];
    hp "cli/tests/marketplace_remove.rs" "write_installed_marketplace" 27 false
      [(Try_operator, "path:create_dir_all", "next:semi", 0);
        (Try_operator, "path:write", "next:semi", 0);
        (Try_operator, "path:write", "next:semi", 0)];

    (* cli/tests/marketplace_upgrade.rs *)
    hp "cli/tests/marketplace_upgrade.rs" "codex_command" 10 false
      [(Try_operator, "path:cargo_bin", "next:close_paren", 0)];

    (* cli/tests/mcp_add_remove.rs *)
    hp "cli/tests/mcp_add_remove.rs" "codex_command" 17 false
      [(Try_operator, "path:cargo_bin", "next:close_paren", 0)];

    (* cli/tests/mcp_list.rs *)
    hp "cli/tests/mcp_list.rs" "codex_command" 32 false
      [(Try_operator, "path:cargo_bin", "next:close_paren", 0)];
    hp "cli/tests/mcp_list.rs" "configure_http_oauth_server" 38 true
      [(Await_operator, "call:load_global_mcp_servers", "next:try", 0);
        (Try_operator, "await", "next:semi", 0);
        (Try_operator, "path:from_str", "next:comma", 0);
        (Try_operator, "method:apply_blocking", "next:semi", 0)];

    (* cli/tests/mcp_login.rs *)
    hp "cli/tests/mcp_login.rs" "new" 41 true
      [(Await_operator, "path:with_scopes", "next:body_tail", 0)];
    hp "cli/tests/mcp_login.rs" "with_scopes" 45 true
      [(Await_operator, "path:start", "next:semi", 0);
        (Try_operator, "path:new", "next:semi", 0);
        (Try_operator, "path:write", "next:semi", 0);
        (Await_operator, "method:mount_oauth", "next:semi", 0)];
    hp "cli/tests/mcp_login.rs" "mount_oauth" 75 true
      [(Await_operator, "method:mount", "next:semi", 0);
        (Await_operator, "method:mount", "next:semi", 0)];
    hp "cli/tests/mcp_login.rs" "mount_resource_metadata" 112 true
      [(Await_operator, "method:mount", "next:semi", 0);
        (Await_operator, "method:mount", "next:semi", 0)];
    hp "cli/tests/mcp_login.rs" "start" 136 true
      [(Try_operator, "path:cargo_bin", "next:close_paren", 0);
        (Try_operator, "method:spawn", "next:semi", 0);
        (Try_operator, "method:context", "next:close_paren", 0);
        (Await_operator, "call:read_authorization_url", "next:brace", 0);
        (Await_operator, "call:timeout", "next:semi", 3)];
    hp "cli/tests/mcp_login.rs" "read_authorization_url" 173 true
      [(Await_operator, "method:read_line", "next:try", 2);
        (Try_operator, "await", "next:op:==", 2);
        (Try_operator, "path:parse", "next:close_paren", 3);
        (Await_operator, "call:timeout", "next:method:context", 0);
        (Try_operator, "method:context", "next:body_tail", 0)];
    hp "cli/tests/mcp_login.rs" "callback" 201 false
      [(Try_operator, "path:parse", "next:semi", 0)];
    hp "cli/tests/mcp_login.rs" "finish" 212 true
      [(Await_operator, "call:timeout", "next:method:context", 0);
        (Try_operator, "method:context", "next:try", 0);
        (Try_operator, "try", "next:semi", 0)];
    hp "cli/tests/mcp_login.rs" "assert_no_browser_exchanges_pasted_callback_and_saves_credentials" 332 true
      [(Await_operator, "method:start", "next:try", 0);
        (Try_operator, "await", "next:semi", 0);
        (Try_operator, "method:callback", "next:semi", 0);
        (Try_operator, "method:context", "next:method:write_all", 0);
        (Await_operator, "method:write_all", "next:try", 0);
        (Try_operator, "await", "next:semi", 0);
        (Await_operator, "method:finish", "next:try", 0);
        (Try_operator, "await", "next:semi", 0);
        (Try_operator, "path:from_utf8", "next:semi", 0);
        (Try_operator, "path:from_utf8", "next:semi", 0);
        (Await_operator, "method:received_requests", "next:method:context", 0);
        (Try_operator, "method:context", "next:semi", 0);
        (Try_operator, "method:context", "next:semi", 0);
        (Try_operator, "path:read", "next:close_paren", 0);
        (Try_operator, "path:from_slice", "next:semi", 0)];

    (* cli/tests/plugin_cli.rs *)
    hp "cli/tests/plugin_cli.rs" "marketplace_list_row" 38 false [];
    hp "cli/tests/plugin_cli.rs" "codex_command" 46 false
      [(Try_operator, "path:cargo_bin", "next:close_paren", 0)];
    hp "cli/tests/plugin_cli.rs" "codex_command_in" 53 false
      [(Try_operator, "call:codex_command", "next:semi", 0)];
    hp "cli/tests/plugin_cli.rs" "configured_local_marketplace" 59 false [];
    hp "cli/tests/plugin_cli.rs" "write_plugins_enabled_config" 68 false
      [(Try_operator, "path:write", "next:semi", 0)];
    hp "cli/tests/plugin_cli.rs" "write_marketplace_source_with_manifest" 78 false
      [(Try_operator, "path:create_dir_all", "next:semi", 0);
        (Try_operator, "path:create_dir_all", "next:semi", 0);
        (Try_operator, "path:write", "next:semi", 0);
        (Try_operator, "path:write", "next:semi", 0)];
    hp "cli/tests/plugin_cli.rs" "write_marketplace_source" 99 false [];
    hp "cli/tests/plugin_cli.rs" "write_marketplace_source_with_explicit_empty_products" 117 false [];
    hp "cli/tests/plugin_cli.rs" "setup_local_marketplace" 138 false
      [(Try_operator, "path:new", "next:semi", 0);
        (Try_operator, "path:new", "next:semi", 0);
        (Try_operator, "call:write_plugins_enabled_config", "next:semi", 0);
        (Try_operator, "call:write_marketplace_source", "next:semi", 0);
        (Try_operator, "call:record_user_marketplace", "next:semi", 0)];
    hp "cli/tests/plugin_cli.rs" "setup_unconfigured_local_marketplace" 152 false
      [(Try_operator, "path:new", "next:semi", 0);
        (Try_operator, "path:new", "next:semi", 0);
        (Try_operator, "call:write_plugins_enabled_config", "next:semi", 0);
        (Try_operator, "call:write_marketplace_source", "next:semi", 0)];
    hp "cli/tests/plugin_cli.rs" "setup_local_marketplace_with_explicit_empty_products" 160 false
      [(Try_operator, "path:new", "next:semi", 0);
        (Try_operator, "path:new", "next:semi", 0);
        (Try_operator, "call:write_plugins_enabled_config", "next:semi", 0);
        (Try_operator, "call:write_marketplace_source_with_explicit_empty_products", "next:semi", 0);
        (Try_operator, "call:record_user_marketplace", "next:semi", 0)];
    hp "cli/tests/plugin_cli.rs" "setup_configured_marketplace_without_manifest" 174 false
      [(Try_operator, "path:new", "next:semi", 0);
        (Try_operator, "path:new", "next:semi", 0);
        (Try_operator, "call:write_plugins_enabled_config", "next:semi", 0);
        (Try_operator, "call:record_user_marketplace", "next:semi", 0)];
    hp "cli/tests/plugin_cli.rs" "setup_configured_marketplace_with_malformed_manifest" 187 false
      [(Try_operator, "path:new", "next:semi", 0);
        (Try_operator, "path:new", "next:semi", 0);
        (Try_operator, "call:write_plugins_enabled_config", "next:semi", 0);
        (Try_operator, "path:create_dir_all", "next:semi", 0);
        (Try_operator, "path:write", "next:semi", 0);
        (Try_operator, "call:record_user_marketplace", "next:semi", 0)];
    hp "cli/tests/plugin_cli.rs" "setup_local_marketplace_with_implicit_system_roots" 209 false
      [(Try_operator, "call:setup_local_marketplace", "next:semi", 0);
        (Try_operator, "path:create_dir_all", "next:semi", 0);
        (Try_operator, "call:record_user_marketplace", "next:semi", 0);
        (Try_operator, "path:new", "next:semi", 0);
        (Try_operator, "path:create_dir_all", "next:semi", 0);
        (Try_operator, "call:record_user_marketplace", "next:semi", 0)];
    hp "cli/tests/plugin_cli.rs" "setup_custom_marketplace_under_implicit_system_root" 244 false
      [(Try_operator, "path:new", "next:semi", 0);
        (Try_operator, "call:write_plugins_enabled_config", "next:semi", 0);
        (Try_operator, "path:create_dir_all", "next:semi", 0);
        (Try_operator, "call:record_user_marketplace", "next:semi", 0)];
    hp "cli/tests/plugin_cli.rs" "remove_installed_plugin_config" 264 false
      [(Try_operator, "path:read_to_string", "next:semi", 0);
        (Try_operator, "path:write", "next:semi", 0)];
    hp "cli/tests/plugin_cli.rs" "setup_configured_local_marketplace_with_missing_source" 288 false
      [(Try_operator, "path:new", "next:semi", 0);
        (Try_operator, "path:write", "next:semi", 0)];
    hp "cli/tests/plugin_cli.rs" "setup_configured_local_marketplace_with_invalid_name" 302 false
      [(Try_operator, "path:new", "next:semi", 0);
        (Try_operator, "path:write", "next:semi", 0)];
    hp "cli/tests/plugin_cli.rs" "assert_configured_marketplace_snapshot_failure" 317 false [];
    hp "cli/tests/plugin_cli.rs" "assert_marketplace_failure" 332 false [];
    hp "cli/tests/plugin_cli.rs" "assert_plugin_list_succeeds_when_stdout_closes_early" 654 true
      [(Try_operator, "call:setup_local_marketplace", "next:semi", 0);
        (Try_operator, "call:write_marketplace_source_with_manifest", "next:semi", 0);
        (Try_operator, "call:codex_command", "next:method:args", 0);
        (Try_operator, "path:cargo_bin", "next:close_paren", 0);
        (Try_operator, "method:spawn", "next:semi", 0);
        (Try_operator, "method:context", "next:semi", 0);
        (Await_operator, "method:read_exact", "next:try", 0);
        (Try_operator, "await", "next:semi", 0);
        (Await_operator, "method:wait_with_output", "next:try", 0);
        (Try_operator, "await", "next:semi", 0);
        (Try_operator, "path:from_utf8", "next:method:contains", 0)];
    hp "cli/tests/plugin_cli.rs" "sample_remote_plugin_bundle" 1194 false
      [(Try_operator, "method:append_data", "next:semi", 1);
        (Try_operator, "method:into_inner", "next:method:finish", 0);
        (Try_operator, "method:finish", "next:close_paren", 0)];
    hp "cli/tests/plugin_cli.rs" "new" 1222 true
      [(Try_operator, "path:new", "next:semi", 0);
        (Await_operator, "path:start", "next:semi", 0);
        (Try_operator, "path:write", "next:semi", 0);
        (Try_operator, "call:write_chatgpt_auth", "next:semi", 0);
        (Await_operator, "method:mount", "next:semi", 0)];
    hp "cli/tests/plugin_cli.rs" "write_local_curated_marketplace" 1262 false
      [(Try_operator, "call:canonicalize_existing_preserving_symlinks", "next:method:join", 0);
        (Try_operator, "call:write_marketplace_source_with_manifest", "next:semi", 0);
        (Try_operator, "path:write", "next:semi", 0);
        (Try_operator, "path:write", "next:semi", 0)];
    hp "cli/tests/plugin_cli.rs" "run" 1295 true
      [(Try_operator, "path:cargo_bin", "next:close_paren", 0);
        (Await_operator, "method:output", "next:try", 0);
        (Try_operator, "await", "next:close_paren", 0)];
    hp "cli/tests/plugin_cli.rs" "success" 1309 true
      [(Await_operator, "method:run", "next:try", 0);
        (Try_operator, "await", "next:semi", 0);
        (Try_operator, "path:from_utf8", "next:close_paren", 0)];
    hp "cli/tests/plugin_cli.rs" "expected_remote_installation" 1320 false [];

    (* cli/tests/queue.rs *)
    hp "cli/tests/queue.rs" "socket_test_home" 31 false
      [(Try_operator, "path:tempdir_in", "next:semi", 0);
        (Try_operator, "path:new", "next:semi", 0)];
    hp "cli/tests/queue.rs" "respond_to_queue_request" 40 true
      [(Await_operator, "call:accept_async", "next:try", 0);
        (Try_operator, "await", "next:semi", 0);
        (Await_operator, "method:next", "next:method:context", 0);
        (Try_operator, "method:context", "next:try", 0);
        (Try_operator, "try", "next:semi", 0);
        (Try_operator, "method:to_text", "next:close_paren", 0);
        (Try_operator, "path:from_str", "next:semi", 0);
        (Await_operator, "method:send", "next:try", 0);
        (Try_operator, "await", "next:semi", 0);
        (Await_operator, "method:next", "next:method:context", 0);
        (Try_operator, "method:context", "next:try", 0);
        (Try_operator, "try", "next:semi", 0);
        (Try_operator, "method:to_text", "next:close_paren", 0);
        (Try_operator, "path:from_str", "next:semi", 0);
        (Await_operator, "method:next", "next:method:context", 0);
        (Try_operator, "method:context", "next:try", 0);
        (Try_operator, "try", "next:semi", 0);
        (Try_operator, "method:to_text", "next:close_paren", 0);
        (Try_operator, "path:from_str", "next:semi", 0);
        (Await_operator, "method:send", "next:try", 0);
        (Try_operator, "await", "next:semi", 0);
        (Await_operator, "method:next", "next:method:context", 2);
        (Try_operator, "method:context", "next:try", 2);
        (Try_operator, "try", "next:semi", 2);
        (Try_operator, "method:to_text", "next:close_paren", 2);
        (Try_operator, "path:from_str", "next:semi", 2);
        (Await_operator, "method:send", "next:try", 2);
        (Try_operator, "await", "next:semi", 2)];
    hp "cli/tests/queue.rs" "run_remote_queue_command" 225 true
      [(Try_operator, "path:new", "next:semi", 0);
        (Try_operator, "path:write", "next:semi", 0);
        (Await_operator, "path:bind", "next:try", 0);
        (Try_operator, "await", "next:semi", 0);
        (Try_operator, "method:local_addr", "next:close_paren", 0);
        (Await_operator, "method:accept", "next:try", 1);
        (Try_operator, "await", "next:semi", 1);
        (Await_operator, "call:respond_to_queue_request", "next:close_brace", 1);
        (Try_operator, "path:cargo_bin", "next:close_paren", 0);
        (Await_operator, "method:output", "next:try", 0);
        (Try_operator, "await", "next:semi", 0);
        (Await_operator, "path:timeout", "next:method:with_context", 0);
        (Try_operator, "method:with_context", "next:try", 0);
        (Try_operator, "try", "next:try", 0);
        (Try_operator, "try", "next:semi", 0)];
    hp "cli/tests/queue.rs" "wait_for_socket" 273 true
      [(Try_operator, "method:try_exists", "next:brace", 1);
        (Await_operator, "path:sleep", "next:semi", 2);
        (Await_operator, "call:timeout", "next:try", 0);
        (Try_operator, "await", "next:body_tail", 0)];
    hp "cli/tests/queue.rs" "assert_queue_rejects_daemon_bypass" 991 true
      [(Try_operator, "call:socket_test_home", "next:semi", 0);
        (Try_operator, "method:try_into", "next:close_paren", 0);
        (Try_operator, "path:app_server_control_socket_path", "next:semi", 0);
        (Try_operator, "method:context", "next:comma", 0);
        (Try_operator, "path:create_dir_all", "next:semi", 0);
        (Try_operator, "path:bind", "next:semi", 0);
        (Await_operator, "method:accept", "next:brace", 1);
        (Try_operator, "path:cargo_bin", "next:close_paren", 0);
        (Await_operator, "method:output", "next:try", 0);
        (Try_operator, "await", "next:semi", 0);
        (Try_operator, "path:from_utf8", "next:method:contains", 0)];

    (* cli/tests/rollout_trace.rs *)
    hp "cli/tests/rollout_trace.rs" "reduce_with_recording_binary" 333 true
      [(Await_operator, "method:output", "next:try", 0);
        (Try_operator, "await", "next:semi", 0);
        (Try_operator, "path:open", "next:close_paren", 0);
        (Try_operator, "path:from_reader", "next:close_paren", 0)];

    (* cli/tests/sandbox_cloud_config.rs *)
    hp "cli/tests/sandbox_cloud_config.rs" "run_cloud_sandbox" 253 true
      [(Try_operator, "call:cargo_bin", "next:semi", 0);
        (Await_operator, "call:run_cloud_sandbox_command", "next:try", 0);
        (Try_operator, "await", "next:else", 0);
        (Try_operator, "path:from_utf8", "next:method:starts_with", 1)];
    hp "cli/tests/sandbox_cloud_config.rs" "run_cloud_sandbox_command" 271 true
      [(Await_operator, "path:start", "next:semi", 0);
        (Try_operator, "path:new", "next:semi", 0);
        (Try_operator, "path:write", "next:semi", 0);
        (Try_operator, "path:from_absolute_path", "next:close_paren", 0);
        (Await_operator, "call:load_config_toml_with_layer_stack", "next:try", 0);
        (Try_operator, "await", "next:semi", 0);
        (Try_operator, "call:write_chatgpt_auth", "next:semi", 0);
        (Await_operator, "method:mount", "next:semi", 0);
        (Try_operator, "method:output", "next:semi", 0);
        (Await_operator, "method:received_requests", "next:method:context", 0);
        (Try_operator, "method:context", "next:method:into_iter", 0);
        (Await_operator, "method:verify", "next:semi", 0)];

    (* cli/tests/sandbox_network_proxy.rs *)
    hp "cli/tests/sandbox_network_proxy.rs" "sandbox_unavailable" 18 false
      [(Try_operator, "method:output", "next:semi", 1)];

    (* cli/tests/sandbox_tty.rs *)
    hp "cli/tests/sandbox_tty.rs" "run_probe" 93 true
      [(Await_operator, "call:spawn_pty_process", "next:try", 0);
        (Try_operator, "await", "next:semi", 0);
        (Await_operator, "method:recv", "next:brace", 1);
        (Await_operator, "method:send", "next:try", 3);
        (Try_operator, "await", "next:semi", 3);
        (Await_operator, "name:exit_rx", "next:try", 1);
        (Try_operator, "await", "next:close_paren", 1);
        (Await_operator, "path:timeout", "next:method:context", 0);
        (Try_operator, "method:context", "next:try", 0);
        (Try_operator, "try", "next:semi", 0)];

    (* cli/tests/shared_sandbox_launcher.rs *)
    hp "cli/tests/shared_sandbox_launcher.rs" "sandbox_available" 29 false
      [(Try_operator, "method:output", "next:semi", 0)];
    hp "cli/tests/shared_sandbox_launcher.rs" "sandbox_available" 46 false
      [(Try_operator, "path:new", "next:semi", 0);
        (Try_operator, "path:write", "next:semi", 0);
        (Try_operator, "path:cargo_bin", "next:close_paren", 0);
        (Try_operator, "method:output", "next:semi", 0)];
    hp "cli/tests/shared_sandbox_launcher.rs" "spawn_launcher" 95 false
      [(Try_operator, "path:write", "next:semi", 0);
        (Try_operator, "path:cargo_bin", "next:close_paren", 0);
        (Try_operator, "method:spawn", "next:close_paren", 0)];
    hp "cli/tests/shared_sandbox_launcher.rs" "start_launcher" 111 true
      [(Try_operator, "call:spawn_launcher", "next:semi", 0);
        (Try_operator, "method:context", "next:semi", 0);
        (Try_operator, "method:context", "next:close_paren", 0);
        (Await_operator, "call:next_event", "next:try", 0);
        (Try_operator, "await", "next:index", 0)];
    hp "cli/tests/shared_sandbox_launcher.rs" "next_event" 120 true
      [(Await_operator, "call:timeout", "next:try", 0);
        (Try_operator, "await", "next:try", 0);
        (Try_operator, "try", "next:method:context", 0);
        (Try_operator, "method:context", "next:semi", 0);
        (Try_operator, "path:from_str", "next:semi", 0)];
    hp "cli/tests/shared_sandbox_launcher.rs" "stop_launcher" 160 true
      [(Await_operator, "call:timeout", "next:try", 0);
        (Try_operator, "await", "next:try", 0);
        (Try_operator, "try", "next:method:success", 0)];

    (* cli/tests/update.rs *)
    hp "cli/tests/update.rs" "codex_command" 6 false
      [(Try_operator, "path:cargo_bin", "next:close_paren", 0)];

    (* cli/tests/worktree.rs *)
    hp "cli/tests/worktree.rs" "git" 20 false
      [(Try_operator, "method:output", "next:semi", 0);
        (Try_operator, "path:from_utf8", "next:method:trim", 0)];
    hp "cli/tests/worktree.rs" "feed" 44 false [];
    hp "cli/tests/worktree.rs" "rejected_start" 77 true
      [(Await_operator, "path:spawn_pty_process", "next:try", 0);
        (Try_operator, "await", "next:semi", 0);
        (Try_operator, "name:status", "next:close_paren", 3);
        (Await_operator, "name:exit", "next:try", 5);
        (Try_operator, "await", "next:close_paren", 5);
        (Await_operator, "method:send", "next:try", 5);
        (Try_operator, "await", "next:semi", 5);
        (Await_operator, "path:timeout", "next:semi", 0);
        (Try_operator, "method:with_context", "next:try", 0);
        (Try_operator, "try", "next:comma", 0)];
    hp "cli/tests/worktree.rs" "worktree_start_and_fork" 151 true
      [(Try_operator, "method:tempdir_in", "next:semi", 0);
        (Try_operator, "path:new", "next:semi", 0);
        (Try_operator, "path:from_absolute_path", "next:method:canonicalize", 0);
        (Try_operator, "method:canonicalize", "next:method:into_path_buf", 0);
        (Try_operator, "path:create_dir", "next:semi", 1);
        (Try_operator, "path:create_dir", "next:semi", 0);
        (Try_operator, "path:write", "next:semi", 0);
        (Try_operator, "path:write", "next:semi", 0);
        (Await_operator, "path:start", "next:semi", 0);
        (Try_operator, "path:create_dir", "next:semi", 0);
        (Try_operator, "path:write", "next:semi", 0);
        (Try_operator, "call:git", "next:semi", 0);
        (Try_operator, "call:git", "next:semi", 0);
        (Try_operator, "call:git", "next:semi", 0);
        (Try_operator, "path:to_string", "next:comma", 0);
        (Try_operator, "path:to_string", "next:close_paren", 0);
        (Try_operator, "path:write", "next:semi", 0);
        (Try_operator, "path:write", "next:semi", 0);
        (Try_operator, "path:write", "next:semi", 0);
        (Try_operator, "path:write_chatgpt_auth", "next:semi", 0);
        (Try_operator, "path:cargo_bin", "next:semi", 0);
        (Try_operator, "method:output", "next:field:status", 0);
        (Try_operator, "path:create_dir_all", "next:semi", 1);
        (Try_operator, "method:canonicalize", "next:comma", 1);
        (Try_operator, "path:symlink", "next:semi", 1);
        (Try_operator, "method:or_else", "next:semi", 1);
        (Try_operator, "path:create_dir", "next:semi", 1);
        (Try_operator, "path:write", "next:semi", 1);
        (Await_operator, "method:build", "next:try", 0);
        (Try_operator, "await", "next:field:web_search_mode", 0);
        (Try_operator, "path:write", "next:semi", 2);
        (Try_operator, "call:git", "next:semi", 2);
        (Try_operator, "path:write", "next:semi", 2);
        (Await_operator, "method:mount", "next:semi", 1);
        (Await_operator, "method:mount", "next:semi", 1);
        (Try_operator, "path:create_final_assistant_message_sse_response", "next:semi", 1);
        (Try_operator, "call:git", "next:semi", 3);
        (Try_operator, "method:context", "next:method:to_owned", 3);
        (Try_operator, "call:git", "next:semi", 3);
        (Try_operator, "path:read", "next:close_paren", 3);
        (Try_operator, "path:from_slice", "next:semi", 3);
        (Await_operator, "method:mount", "next:semi", 1);
        (Try_operator, "method:context", "next:close_brace", 3);
        (Try_operator, "path:tempdir", "next:semi", 3);
        (Try_operator, "method:try_into", "next:close_paren", 3);
        (Try_operator, "path:write", "next:semi", 3);
        (Try_operator, "path:create_dir", "next:semi", 3);
        (Await_operator, "call:rejected_start", "next:try", 3);
        (Try_operator, "await", "next:semi", 3);
        (Try_operator, "path:to_string", "next:close_paren", 2);
        (Await_operator, "call:rejected_start", "next:try", 2);
        (Try_operator, "await", "next:semi", 2);
        (Try_operator, "method:try_into", "next:close_paren", 1);
        (Try_operator, "path:create_dir_all", "next:semi", 2);
        (Try_operator, "path:write", "next:semi", 2);
        (Await_operator, "path:spawn_pty_process", "next:try", 1);
        (Try_operator, "await", "next:semi", 1);
        (Try_operator, "method:context", "next:try", 5);
        (Try_operator, "try", "next:semi", 5);
        (Try_operator, "path:from_slice", "next:semi", 5);
        (Try_operator, "method:context", "next:semi", 5);
        (Await_operator, "method:send", "next:try", 6);
        (Try_operator, "await", "next:semi", 6);
        (Await_operator, "path:timeout", "next:semi", 1);
        (Await_operator, "path:timeout", "next:try", 2);
        (Try_operator, "await", "next:try", 2);
        (Try_operator, "try", "next:semi", 2);
        (Await_operator, "method:send", "next:try", 3);
        (Try_operator, "await", "next:semi", 3);
        (Try_operator, "method:context", "next:comma", 3);
        (Try_operator, "path:from_string", "next:semi", 3);
        (Await_operator, "path:find_thread_name_by_id", "next:try", 4);
        (Try_operator, "await", "next:method:as_deref", 4);
        (Try_operator, "method:context", "next:semi", 6);
        (Await_operator, "method:send", "next:try", 7);
        (Try_operator, "await", "next:semi", 7);
        (Await_operator, "path:timeout", "next:method:context", 2);
        (Await_operator, "method:send", "next:try", 2);
        (Try_operator, "await", "next:semi", 2);
        (Await_operator, "method:recv", "next:method:context", 4);
        (Try_operator, "method:context", "next:semi", 4);
        (Await_operator, "method:send", "next:try", 5);
        (Try_operator, "await", "next:semi", 5);
        (Await_operator, "path:timeout", "next:method:with_context", 2);
        (Try_operator, "method:with_context", "next:try", 2);
        (Try_operator, "try", "next:semi", 2);
        (Try_operator, "path:read", "next:comma", 3);
        (Await_operator, "method:send", "next:try", 2);
        (Try_operator, "await", "next:semi", 2);
        (Try_operator, "method:resize", "next:semi", 4);
        (Try_operator, "method:context", "next:close_paren", 7);
        (Try_operator, "path:from_slice", "next:semi", 7);
        (Try_operator, "method:context", "next:semi", 7);
        (Await_operator, "method:send", "next:try", 8);
        (Try_operator, "await", "next:semi", 8);
        (Await_operator, "path:timeout", "next:method:with_context", 3);
        (Try_operator, "method:with_context", "next:try", 3);
        (Try_operator, "try", "next:semi", 3);
        (Await_operator, "method:send", "next:try", 4);
        (Try_operator, "await", "next:semi", 4);
        (Await_operator, "method:recv", "next:method:context", 6);
        (Try_operator, "method:context", "next:semi", 6);
        (Await_operator, "path:timeout", "next:method:with_context", 4);
        (Try_operator, "method:with_context", "next:try", 4);
        (Try_operator, "try", "next:semi", 4);
        (Await_operator, "method:send", "next:try", 3);
        (Try_operator, "await", "next:semi", 3);
        (Await_operator, "path:timeout", "next:method:context", 1);
        (Try_operator, "method:context", "next:try", 1);
        (Try_operator, "try", "next:semi", 1);
        (Await_operator, "method:recv", "next:brace", 2);
        (Await_operator, "path:timeout", "next:semi", 1);
        (Await_operator, "method:received_requests", "next:method:context", 1);
        (Try_operator, "method:context", "next:method:into_iter", 1);
        (Try_operator, "method:collect", "next:semi", 1);
        (Try_operator, "method:context", "next:semi", 3);
        (Try_operator, "method:context", "next:semi", 2);
        (Try_operator, "method:context", "next:method:iter", 2);
        (Try_operator, "method:context", "next:comma", 3);
        (Try_operator, "method:context", "next:comma", 3);
        (Try_operator, "method:collect", "next:semi", 2);
        (Try_operator, "path:is_elevated", "next:brace", 2);
        (Try_operator, "method:context", "next:method:iter", 3);
        (Try_operator, "method:context", "next:comma", 4);
        (Try_operator, "method:context", "next:comma", 4);
        (Try_operator, "method:collect", "next:semi", 3);
        (Try_operator, "method:with_context", "next:method:with_context", 1);
        (Try_operator, "method:with_context", "next:semi", 1);
        (Try_operator, "method:with_context", "next:semi", 1);
        (Try_operator, "method:context", "next:method:to_owned", 1);
        (Try_operator, "call:git", "next:comma", 1);
        (Try_operator, "method:context", "next:method:iter", 1);
        (Try_operator, "method:context", "next:method:iter", 1);
        (Try_operator, "path:from_absolute_path", "next:comma", 2);
        (Await_operator, "method:open_read_write_pool", "next:try", 2);
        (Try_operator, "await", "next:semi", 2);
        (Await_operator, "method:execute", "next:try", 2);
        (Try_operator, "await", "next:semi", 2);
        (Await_operator, "method:close", "next:semi", 2);
        (Try_operator, "path:read_to_string", "next:semi", 2);
        (Try_operator, "path:write", "next:semi", 2);
        (Try_operator, "path:remove_file", "next:semi", 3);
        (Await_operator, "method:received_requests", "next:method:context", 2);
        (Try_operator, "method:context", "next:method:len", 2);
        (Try_operator, "path:to_string", "next:close_paren", 5);
        (Await_operator, "method:mount", "next:semi", 2);
        (Try_operator, "call:git", "next:semi", 2);
        (Await_operator, "call:rejected_start", "next:try", 2);
        (Try_operator, "await", "next:semi", 2);
        (Await_operator, "method:received_requests", "next:method:context", 2);
        (Try_operator, "method:context", "next:method:iter", 2);
        (Try_operator, "call:git", "next:comma", 2);
        (Await_operator, "method:reset", "next:semi", 2);
        (Try_operator, "path:remove_file", "next:semi", 3);
        (Await_operator, "method:received_requests", "next:method:context", 2);
        (Try_operator, "method:context", "next:method:len", 2);
        (Try_operator, "path:to_string", "next:close_paren", 5);
        (Await_operator, "method:mount", "next:semi", 2);
        (Await_operator, "call:rejected_start", "next:try", 2);
        (Try_operator, "await", "next:semi", 2);
        (Await_operator, "method:received_requests", "next:method:context", 2);
        (Try_operator, "method:context", "next:semi", 2);
        (Try_operator, "call:git", "next:semi", 2);
        (Try_operator, "method:context", "next:semi", 2);
        (Try_operator, "call:git", "next:semi", 2);
        (Try_operator, "path:write", "next:semi", 2);
        (Try_operator, "path:remove_file", "next:semi", 3);
        (Await_operator, "method:reset", "next:semi", 1);
        (Try_operator, "path:write", "next:semi", 0);
        (Try_operator, "call:git", "next:semi", 0);
        (Try_operator, "path:write", "next:semi", 0);
        (Try_operator, "call:git", "next:semi", 0);
        (Await_operator, "call:rejected_start", "next:try", 0);
        (Try_operator, "await", "next:semi", 0);
        (Try_operator, "call:git", "next:semi", 0);
        (Try_operator, "method:context", "next:semi", 0)];
    hp "cli/tests/worktree.rs" "drop" 279 false [];

    (* exec/tests/event_processor_with_json_output.rs *)
    hp "exec/tests/event_processor_with_json_output.rs" "final_answer_events" 1596 false [];
    hp "exec/tests/event_processor_with_json_output.rs" "check_streamed_final_message" 1831 false [];

    (* exec/tests/suite/approval_policy.rs *)
    hp "exec/tests/suite/approval_policy.rs" "run_exec_with_config" 7 true
      [(Try_operator, "path:write", "next:semi", 0);
        (Await_operator, "path:start_mock_server", "next:semi", 0);
        (Await_operator, "path:mount_sse_once", "next:semi", 0);
        (Try_operator, "method:output", "next:semi", 0);
        (Try_operator, "path:from_utf8", "next:comma", 0)];
    hp "exec/tests/suite/approval_policy.rs" "run_exec_with_auto_review_config" 34 true
      [(Await_operator, "call:run_exec_with_config", "next:try", 0);
        (Try_operator, "await", "next:semi", 0)];

    (* exec/tests/suite/completion_backfill_tests.rs *)
    hp "exec/tests/suite/completion_backfill_tests.rs" "body_contains" 17 false [];

    (* exec/tests/suite/daybreak.rs *)
    hp "exec/tests/suite/daybreak.rs" "started_thread" 9 false
      [(Try_operator, "path:from_utf8", "next:method:lines", 0)];
    hp "exec/tests/suite/daybreak.rs" "configured_daybreak_exec" 225 true
      [(Await_operator, "path:start_mock_server", "next:semi", 0);
        (Try_operator, "path:to_vec", "next:comma", 0);
        (Try_operator, "path:write", "next:semi", 0);
        (Try_operator, "path:to_vec", "next:comma", 0);
        (Try_operator, "path:write", "next:semi", 0);
        (Try_operator, "path:write", "next:semi", 0);
        (Await_operator, "method:mount", "next:semi", 0);
        (Await_operator, "method:mount", "next:semi", 0)];

    (* exec/tests/suite/ephemeral.rs *)
    hp "exec/tests/suite/ephemeral.rs" "exec_sse_response" 10 false [];
    hp "exec/tests/suite/ephemeral.rs" "session_rollout_count" 18 false [];

    (* exec/tests/suite/resume.rs *)
    hp "exec/tests/suite/resume.rs" "find_session_file_containing_marker" 20 false [];
    hp "exec/tests/suite/resume.rs" "extract_conversation_id" 68 false [];
    hp "exec/tests/suite/resume.rs" "last_user_image_count" 80 false [];
    hp "exec/tests/suite/resume.rs" "exec_sse_response" 113 false [];
    hp "exec/tests/suite/resume.rs" "mount_exec_responses" 123 true
      [(Await_operator, "path:mount_sse_sequence", "next:body_tail", 0)];

    (* exec/tests/suite/sandbox.rs *)
    hp "exec/tests/suite/sandbox.rs" "spawn_command_under_sandbox" 15 true
      [(Try_operator, "method:map_err", "next:comma", 0);
        (Await_operator, "call:build_exec_request", "next:method:map_err", 0);
        (Try_operator, "method:map_err", "next:semi", 0);
        (Try_operator, "method:ok_or_else", "next:semi", 0);
        (Try_operator, "method:map_err", "next:semi", 0)];
    hp "exec/tests/suite/sandbox.rs" "linux_sandbox_test_env" 101 true
      [(Try_operator, "method:ok", "next:semi", 0);
        (Await_operator, "call:can_apply_linux_sandbox_policy", "next:brace", 0)];
    hp "exec/tests/suite/sandbox.rs" "can_apply_linux_sandbox_policy" 124 true
      [(Await_operator, "call:spawn_command_under_sandbox", "next:semi", 0);
        (Await_operator, "method:wait", "next:method:map", 0)];
    hp "exec/tests/suite/sandbox.rs" "unix_sock_body" 419 false [];
    hp "exec/tests/suite/sandbox.rs" "run_code_under_sandbox" 505 true
      [(Try_operator, "path:current_exe", "next:semi", 1);
        (Await_operator, "call:spawn_command_under_sandbox", "next:try", 1);
        (Try_operator, "await", "next:semi", 1);
        (Await_operator, "method:wait", "next:try", 1);
        (Try_operator, "await", "next:semi", 1);
        (Await_operator, "call:child_body", "next:semi", 1)];

    (* exec/tests/suite/seatbelt.rs *)
    hp "exec/tests/suite/seatbelt.rs" "workspace_fixture" 122 false [];
    hp "exec/tests/suite/seatbelt.rs" "permission_profile" 133 false [];
    hp "exec/tests/suite/seatbelt.rs" "denied_glob_profile" 154 false [];
    hp "exec/tests/suite/seatbelt.rs" "run_sandboxed_command" 164 true
      [(Await_operator, "call:spawn_command_under_sandbox", "next:method:expect", 0);
        (Await_operator, "method:wait_with_output", "next:method:expect", 0)];
    hp "exec/tests/suite/seatbelt.rs" "run_path_command" 184 true
      [(Await_operator, "call:run_sandboxed_command", "next:body_tail", 0)];
    hp "exec/tests/suite/seatbelt.rs" "assert_denied_read" 198 true
      [(Await_operator, "call:run_path_command", "next:semi", 0)];
    hp "exec/tests/suite/seatbelt.rs" "assert_file_contents" 212 false [];
    hp "exec/tests/suite/seatbelt.rs" "run_shell_command" 216 true
      [(Await_operator, "call:run_sandboxed_command", "next:body_tail", 0)];
    hp "exec/tests/suite/seatbelt.rs" "run_after_policy_applied" 236 true
      [(Await_operator, "call:spawn_command_under_sandbox", "next:method:expect", 0);
        (Await_operator, "path:sleep", "next:semi", 2);
        (Await_operator, "path:timeout", "next:method:expect", 0);
        (Await_operator, "method:wait_with_output", "next:method:expect", 0)];

    (* exec/tests/suite/server_error_exit.rs *)
    hp "exec/tests/suite/server_error_exit.rs" "command" 33 false [];
    hp "exec/tests/suite/server_error_exit.rs" "check_sigterm_cleanup" 102 true
      [(Await_operator, "path:start_mock_server", "next:semi", 0);
        (Try_operator, "method:status", "next:method:success", 0);
        (Try_operator, "method:open_receiver", "next:semi", 0);
        (Await_operator, "path:mount_sse_once", "next:semi", 0);
        (Try_operator, "method:spawn", "next:semi", 0);
        (Try_operator, "name:byte", "next:comma", 1);
        (Await_operator, "method:read_exact", "next:try", 0);
        (Try_operator, "await", "next:semi", 0);
        (Try_operator, "method:status", "next:method:success", 0);
        (Await_operator, "call:timeout_at", "next:try", 0);
        (Try_operator, "await", "next:try", 0);
        (Try_operator, "try", "next:method:code", 0);
        (Await_operator, "call:timeout_at", "next:try", 0);
        (Try_operator, "await", "next:try", 0);
        (Try_operator, "try", "next:comma", 0)];

    (* exec/tests/suite/worktree.rs *)
    hp "exec/tests/suite/worktree.rs" "git" 24 false
      [(Try_operator, "method:output", "next:semi", 0)];
    hp "exec/tests/suite/worktree.rs" "started_thread" 43 false
      [(Try_operator, "path:from_utf8", "next:method:lines", 0);
        (Try_operator, "paren", "next:semi", 0)];
  ]

let live_helper_postfix_case_count =
  List.length live_helper_postfix_cases

let key file name line =
  file ^ "\t" ^ name ^ "\t" ^ string_of_int line

let row_keys =
  List.sort String.compare
    (List.map
       (fun c -> key c.hp_file c.hp_name c.hp_line)
       live_helper_postfix_cases)

let all_entries =
  List.concat_map (fun c -> c.hp_entries)
    live_helper_postfix_cases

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
       live_helper_postfix_cases)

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

let kind_subject_contains_count kind needle =
  List.length
    (List.filter
       (fun (k, s, _, _) -> k = kind && contains s needle)
       all_entries)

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
      + if domain_of_file c.hp_file = domain then
          List.length c.hp_entries
        else 0)
    0 live_helper_postfix_cases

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
    0 live_helper_postfix_cases

let domain_rows domain =
  List.length
    (List.filter
       (fun c -> domain_of_file c.hp_file = domain)
       live_helper_postfix_cases)

let domain_cases_with_entries domain =
  List.length
    (List.filter
       (fun c ->
         domain_of_file c.hp_file = domain
         && c.hp_entries <> [])
       live_helper_postfix_cases)

let cases_with_kind_count n =
  List.length
    (List.filter
       (fun c ->
         List.length
           (List.sort_uniq compare
              (List.map (fun (k, _, _, _) -> k)
                 c.hp_entries))
         = n)
       live_helper_postfix_cases)

let entries_of_async async_ =
  List.fold_left
    (fun acc c ->
      acc
      + if c.hp_async = async_ then
          List.length c.hp_entries
        else 0)
    0 live_helper_postfix_cases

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
              c.hp_entries)))
    0 live_helper_postfix_cases

let depth_count n =
  List.length
    (List.filter (fun (_, _, _, d) -> d = n)
       all_entries)

let live_helper_postfix_goldens_check () =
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
  let round48_keys =
    List.sort String.compare
      (List.map
         (fun c ->
           let open
             Codex_cli_live_test_helper_type_surface
           in
           key c.ht_file c.ht_name c.ht_line)
         Codex_cli_live_test_helper_type_surface
         .live_helper_type_cases)
  in
  [
    ( "141 helper rows, set equals round-20 Helper_fn \
       registry and round-48 rows",
      live_helper_postfix_case_count = 141
      && row_keys = registry_keys
      && row_keys = round48_keys );
    ( "row order and async flags agree with round 48, \
       55 async",
      List.length
        (List.filter (fun c -> c.hp_async)
           live_helper_postfix_cases)
      = 55
      && List.for_all2
           (fun c d ->
             let open
               Codex_cli_live_test_helper_type_surface
             in
             c.hp_file = d.ht_file
             && c.hp_name = d.ht_name
             && c.hp_line = d.ht_line
             && c.hp_async = d.ht_async)
           live_helper_postfix_cases
           Codex_cli_live_test_helper_type_surface
           .live_helper_type_cases );
    ( "771 entries in 111 helpers, 30 spelling \
       neither, every empty helper sync",
      List.length all_entries = 771
      && List.length
           (List.filter
              (fun c -> c.hp_entries <> [])
              live_helper_postfix_cases)
         = 111
      && List.for_all
           (fun c -> c.hp_entries <> [] || not c.hp_async)
           live_helper_postfix_cases );
    ( "async 587 against sync 184 entries",
      entries_of_async true = 587
      && entries_of_async false = 184 );
    ( "656 integration, 59 exec, 36 support, 20 \
       doctor entries",
      domain_entries Integration_helper = 656
      && domain_entries Exec_helper = 59
      && domain_entries Support_helper = 36
      && domain_entries Doctor_helper = 20 );
    ( "95/32/5/9 rows, 84/17/6/4 carrying entries by \
       domain",
      domain_rows Integration_helper = 95
      && domain_rows Exec_helper = 32
      && domain_rows Doctor_helper = 5
      && domain_rows Support_helper = 9
      && domain_cases_with_entries Integration_helper
         = 84
      && domain_cases_with_entries Exec_helper = 17
      && domain_cases_with_entries Support_helper = 6
      && domain_cases_with_entries Doctor_helper = 4 );
    ( "39 files define helpers, 35 carry entries",
      distinct
        (List.map (fun c -> c.hp_file)
           live_helper_postfix_cases)
      = 39
      && distinct
           (List.map (fun c -> c.hp_file)
              (List.filter
                 (fun c -> c.hp_entries <> [])
                 live_helper_postfix_cases))
         = 35 );
    ( "max 176 entries in one helper, two scenario \
       helpers hold 258",
      max_entries None = 176
      && List.fold_left
           (fun acc c ->
             acc
             + if
                 c.hp_name = "worktree_start_and_fork"
                 || c.hp_name = "daemon_startup"
               then List.length c.hp_entries
               else 0)
           0 live_helper_postfix_cases
         = 258 );
    ( "Try_operator 580 in 100, domain split \
       502/31/29/18, max 132",
      kind_count Try_operator = 580
      && kind_cases Try_operator = 100
      && domain_kind_count Integration_helper
           Try_operator
         = 502
      && domain_kind_count Exec_helper Try_operator
         = 31
      && domain_kind_count Support_helper Try_operator
         = 29
      && domain_kind_count Doctor_helper Try_operator
         = 18
      && max_entries (Some Try_operator) = 132 );
    ( "Await_operator 191 in 55, exactly the async \
       set, none sync",
      kind_count Await_operator = 191
      && kind_cases Await_operator = 55
      && List.for_all
           (fun c ->
             c.hp_async
             = List.exists
                 (fun (k, _, _, _) -> k = Await_operator)
                 c.hp_entries)
           live_helper_postfix_cases );
    ( "both kinds 44, try only 56, await only 11, \
       neither 30",
      cases_with_kind_count 2 = 44
      && cases_with_kind_count 1 = 67
      && cases_with_kind_count 0 = 30
      && kind_cases Try_operator
         - cases_with_kind_count 2
         = 56
      && kind_cases Await_operator
         - cases_with_kind_count 2
         = 11 );
    ( "try operands path 246, method 167, await 80, \
       call 52, try 25, name 8",
      kind_subject_contains_count Try_operator "path:"
      = 246
      && kind_subject_contains_count Try_operator
           "method:"
         = 167
      && kind_subject_count Try_operator "await" = 80
      && kind_subject_contains_count Try_operator
           "call:"
         = 52
      && kind_subject_count Try_operator "try" = 25
      && kind_subject_contains_count Try_operator
           "name:"
         = 8
      && kind_subject_contains_count Try_operator
           "macro:"
         = 1
      && kind_subject_count Try_operator "paren" = 1 );
    ( "try operand heads write 59, context 74, \
       cargo_bin 28, new 27, git 14",
      kind_subject_count Try_operator "path:write"
      = 59
      && kind_subject_count Try_operator
           "method:context"
         = 74
      && kind_subject_count Try_operator
           "path:cargo_bin"
         = 28
      && kind_subject_count Try_operator "path:new"
         = 27
      && kind_subject_count Try_operator "call:git"
         = 14
      && kind_subject_count Try_operator
           "method:canonicalize"
         = 17
      && kind_subject_count Try_operator
           "method:output"
         = 17 );
    ( "await operands method 104, path 48, call 36, \
       name 2, async_block 1",
      kind_subject_contains_count Await_operator
        "method:"
      = 104
      && kind_subject_contains_count Await_operator
           "path:"
         = 48
      && kind_subject_contains_count Await_operator
           "call:"
         = 36
      && kind_subject_contains_count Await_operator
           "name:"
         = 2
      && kind_subject_count Await_operator
           "async_block"
         = 1 );
    ( "await operand heads mount 24, send 20, \
       timeout 17 path and 8 call",
      kind_subject_count Await_operator "method:mount"
      = 24
      && kind_subject_count Await_operator
           "method:send"
         = 20
      && kind_subject_count Await_operator
           "path:timeout"
         = 17
      && kind_subject_count Await_operator
           "call:timeout"
         = 8
      && kind_subject_count Await_operator
           "method:received_requests"
         = 11 );
    ( "try followed by semi 374, close_paren 71, \
       comma 43, try 25, method 41",
      kind_detail_count Try_operator "next:semi" = 374
      && kind_detail_count Try_operator
           "next:close_paren"
         = 71
      && kind_detail_count Try_operator "next:comma"
         = 43
      && kind_detail_count Try_operator "next:try"
         = 25
      && kind_detail_contains_count Try_operator
           "next:method:"
         = 41
      && kind_detail_count Try_operator "next:index"
         = 4
      && kind_detail_count Try_operator
           "next:field:status"
         = 4
      && kind_detail_count Try_operator "next:else"
         = 2
      && kind_detail_count Try_operator "next:cast"
         = 1 );
    ( "await followed by try 80, semi 64, method 36, \
       context 24, brace 5",
      kind_detail_count Await_operator "next:try" = 80
      && kind_detail_count Await_operator "next:semi"
         = 64
      && kind_detail_contains_count Await_operator
           "next:method:"
         = 36
      && kind_detail_count Await_operator
           "next:method:context"
         = 24
      && kind_detail_count Await_operator
           "next:method:with_context"
         = 4
      && kind_detail_count Await_operator "next:brace"
         = 5
      && kind_detail_count Await_operator
           "next:body_tail"
         = 4 );
    ( "146 distinct subjects, await 80, 17 subjects \
       >= 10 hold 476, 63 singletons",
      distinct (List.map (fun (_, s, _, _) -> s)
                  all_entries)
      = 146
      && subject_count "await" = 80
      && subject_count "method:context" = 74
      && subject_count "path:write" = 59
      && List.length
           (List.filter (fun (_, n) -> n >= 10)
              subject_counts)
         = 17
      && List.fold_left
           (fun acc (_, n) ->
             if n >= 10 then acc + n else acc)
           0 subject_counts
         = 476
      && List.length
           (List.filter (fun (_, n) -> n = 1)
              subject_counts)
         = 63 );
    ( "38 distinct details, next:semi 438, next:try \
       105, next:close_paren 71",
      distinct (List.map (fun (_, _, d, _) -> d)
                  all_entries)
      = 38
      && detail_count "next:semi" = 438
      && detail_count "next:try" = 105
      && detail_count "next:close_paren" = 71
      && detail_count "next:comma" = 44 );
    ( "brace depth 0/1/2/3/4/5 as \
       465/109/79/46/12/32, max 9",
      depth_count 0 = 465
      && depth_count 1 = 109
      && depth_count 2 = 79
      && depth_count 3 = 46
      && depth_count 4 = 12
      && depth_count 5 = 32
      && List.fold_left
           (fun acc (_, _, _, n) -> max acc n)
           0 all_entries
         = 9 );
    ( "recheck rounds 32/42/43: tried path+call 298, \
       awaited path+call 84, await-chained 36",
      kind_subject_contains_count Try_operator "path:"
      + kind_subject_contains_count Try_operator
          "call:"
      = 298
      && kind_subject_contains_count Await_operator
           "path:"
         + kind_subject_contains_count Await_operator
             "call:"
         = 84
      && kind_detail_contains_count Await_operator
           "next:method:"
         = 36
      && kind_subject_count Try_operator "await" = 80 );
  ]

