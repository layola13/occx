(* Cli completeness deepening round 40: live-test
   helper-body value-operator surface
   (2026-12-25; upstream 52baeae).

   Remaining untranscribed cli surface was 0; rounds
   20/22/24/26-39 transcribed the helper definitions,
   imports, attributes and helper-body async/time,
   filesystem, JSON, network, environment/
   configuration, process-launch, assertion/failure,
   text, collection/iterator, conversion/ownership,
   control-flow, macro-invocation, scalar-literal
   and binding surfaces, but no round extracted the
   value operators the 141 helper fns themselves
   spell -- the command/backend equality dispatch
   that drives the two scenario helpers, the negated
   exists/success/contains probes every assertion
   leans on, and the &&/|| chains that gate each
   scenario arm, each previously counted only as a
   flag or argument of its own round's taxonomy
   (round 36 registered and/or/negated as condition
   flags, round 39 the 4 let-chain && spellings).
   This module transcribes that surface 1:1 per
   helper, in body order, over all 67 live-test .rs
   files (string/comment/raw-string aware, nested
   fn bodies excluded from their parent and counted
   in their own row, closure bodies included; the
   fn census reconciles exactly 565 = 424 cases +
   141 helpers, the (file, name, line) row set and
   order equal the round-20 Helper_fn set and the
   round-39 rows exactly with async agreement):
   338 entries in 39 helpers, the other 102
   spelling no value operator in-body (straight-line
   builders whose only punctuation is call, path,
   borrow and try).  Async-led: 23 of 55 async
   helpers carry entries (264) against 16 of 86
   sync (74).  Domains integration 306 entries in
   25 helpers, exec 26/11, support 6/3, doctor 0/0;
   39 files define helpers, 21 carry entries; max
   148 in daemon_startup, then
   worktree_start_and_fork 66 -- the two scenario
   helpers hold 214 of the 338.  The strings are
   the left/operand terminal identifier (chain
   terminal for a call/field/path expression,
   literal for a string/char literal, literal:<n>
   for a numeric literal, index:<head> for an
   indexed value, paren/block/open for a
   parenthesised, block or absent operand) and the
   detail (rhs:<terminal> for a binary operator,
   operand:call/name/macro for a negation,
   context:<position> for a deref, json_value for
   a unary minus), the int is the brace depth of
   the operator inside the helper body (0 at body
   top level; struct and json! braces count, so it
   is syntactic nesting, not block nesting alone).

   - Comparison 149: Equal 126 in 18 helpers, the
     dispatch spine (subject command 42, backend
     10, initial 7, action 6; rhs:literal 86 --
     two thirds of all equalities compare against
     a string literal, rhs:Some 12, rhs:Missing 5,
     rhs:literal:0 5), Not_equal 14 in 5
     (rhs:Some 7, the credential-store and
     and_then guards), and ordering almost absent:
     Less 1 (now < deadline, the wait_for_exit
     poll), Less_equal 1 (abs_diff <= 60),
     Greater 2 (len > 1024 * 1024, pid > 0),
     Greater_equal 5 in 2 (sent/recvd/snt2/rcv2
     >= 0 in unix_sock_body, elapsed >=
     from_secs in worktree).  No chained
     comparison, no float ordering, no <=/>=
     outside those six.
   - Logic 74: And_and 54 in 12 (rhs:contains 15,
     subject literal 12 -- a command equality
     feeding the next conjunct, rhs:let: 4, the
     let-chain spellings round 39 registered as
     bindings: let:Ok 2, let:Some 2), Or_or 20
     in 7 (subject matches 4, literal 4; rhs:
     mismatch 3, contains 3, as_deref 2 -- the
     credential-store fallback pair in
     for_backend and run_cloud_sandbox_command).
     The 13 empty-closure || spellings
     (with_context/or_else/ok_or_else arguments
     and one (|| { .. }) block) are not logical
     or and stay outside, reconciling the 33 ||
     tokens as 20 + 13.
   - Negation 75 in 21, the widest kind:
     operand:call 57 (subject exists 16, contains
     14, success 9, is_empty 7, try_exists and
     starts_with 2), operand:name 14 (fork,
     disabling, persisted, skipping, sent_input
     and the literal-receiver starts_with pair in
     feed), operand:macro 4, every one
     !matches!.  No negation of a literal, field
     or parenthesised operand; the 464 ! tokens
     reconcile exactly as 375 macro bangs + 75
     negations + 14 !=.
   - Deref 25 in 5 (ready 7, input 4, path 3,
     query and previous_pid 2; context:comparison
     15 -- the steps-queue *ready/*input screen
     matches and the pid-file *previous_pid /
     *existing_daemon checks, context:argument 5
     (contains(deref-query), Some(deref-path) and
     Some(deref-expected_key/value)), context:
     assignment 2 (deref path and deref query, the only
     deref stores), context:borrow 2 (the &*
     to_string_lossy replaces), context:value 1
     (the map_or |(ready, _)| *ready tail).
     The 31 * tokens reconcile as 25 derefs + 2
     multiplications + 4 pointer types
     (star-const/star-mut c_void in unix_sock_body).
   - Range 7 in 6: literal:1 rhs:open (the
     expect(1..) mock bound), end rhs:open
     (output[end..]), open rhs:recvd and open
     rhs:open (the unix_sock_body slices),
     literal:43 rhs:literal:128:inclusive (the
     PKCE verifier length), literal:0 rhs:
     literal:32_768 and literal:0 rhs:count (the
     plugin and exec-response generators); the
     one struct-rest .. in run_probe is not a
     range, reconciling the 8 .. tokens as 7 + 1.
   - Arithmetic 8, nearly absent: Add 2, both
     now + from_secs deadline construction
     (wait_for_exit, check_sigterm_cleanup; the
     third + token is the dyn AsyncRead + Unpin
     trait bound), Subtract 1
     (expected_registry_requests - 1, the mock
     expect count), Multiply 2 (1024 * 1024 and
     112 * 1024 buffer sizes), Unary_minus 3,
     every one a json_value JSON-RPC error code
     (-32601/-32600/-32603 in
     respond_to_queue_request).  No division,
     remainder, compound assignment, shift or
     bitwise operator anywhere in a helper body.
   - Shapes: 96 distinct subjects, 71 distinct
     details, rhs:literal 88 the mode, then
     operand:call 57 and rhs:Some 19; subject
     command 44, contains 18, exists 17, literal
     16, success 14, ready 13.  Depth 0 holds 80
     entries, depth >= 4 holds 97, max depth 8
     (the nested metric-attribute checks in
     worktree_start_and_fork).  Kinds per helper:
     17 carry one kind, 9 two, 8 three, 3 four,
     1 six and daemon_startup alone nine; 10
     helpers both Negation and And_and, 8 Equal
     and And_and, 7 Equal and Negation.
   - Outside the taxonomy, counted here: ? 580
     (round 32's try surface), single & 388
     borrow/type spellings (round 35 ownership),
     macro bang 375, empty-closure || 13,
     generic/turbofish angle brackets (< 68
     tokens = Less 1 + Less_equal 1 + turbofish
     35 + generic 31; > 127 = Greater 2 +
     Greater_equal 5 + fat arrow 54 + generic
     closings 66), pointer *const/*mut 4,
     dyn-bound + 1, struct-rest .. 1, await 191.
     None is a value operator and none is
     spelled as an entry here.

   Recheck of rounds 26/29/32/36/38/39 against
   this extractor (registered, earlier rounds not
   rewritten): round 39's 4 let-chain bindings
   reproduce exactly as the 4 And_and rhs:let:
   entries (let:Ok 2, let:Some 2) and its
   if-let/while-let contexts carry no extra &&;
   round 38's negated JSON-RPC codes 32600/
   32601/32603 reproduce as the 3 Unary_minus
   json_value entries, its 0/1/200 literal census
   as rhs:literal:0 11 across kinds; round 36's
   condition flags are per-condition, not
   per-operator -- its If negated 23 and While
   negated 6 are the condition-position subset
   of the 75 negations (the rest sit in assert!/
   ensure! arguments and closure bodies), its If
   and 34 / or 12 flags likewise subset the 54
   And_and and 20 Or_or operators, and its
   matches! negated spellings are the 4
   operand:macro entries; round 29's Mock_expect
   range bound expect(1..) is the literal:1
   rhs:open Range; round 26's deadline shapes
   reproduce as Add now rhs:from_secs 2 and the
   sole Less now rhs:deadline; round 32's ?
   census 580 reproduces exactly outside the
   taxonomy.  The漏登记 is the operator layer
   itself: 338 value operators no round
   registered as a surface, in particular the 86
   literal-rhs equalities, 57 call negations, 15
   comparison-position derefs and the near-total
   absence of ordering/arithmetic (15 of 338).
   No production deviation found this round (the
   surface is test-only; no production cli code
   touched).  Goldens cross-check the row set
   against the round-20 Helper_fn registry and
   the round-39 rows (exact set and order
   equality on file/name/line, async agreement),
   pin every aggregate and per-domain split, the
   subject/detail shapes, depths and overlaps.
   Nothing here runs a test; live replay of the
   424 stays with the differential loop.

   Reuse: ococ has no codex live-test surface;
   nothing carried verbatim per lion criterion, no
   link to ocaml_opencode_lib.  New-write share:
   100% (helper operator data is upstream semantics
   copied 1:1; operand heads, forms and counts
   only, no literal or fixture values beyond the
   numeric spellings the operators compare
   against). *)

type helper_operator_kind =
  | Equal
  | Not_equal
  | Less
  | Less_equal
  | Greater
  | Greater_equal
  | And_and
  | Or_or
  | Negation
  | Deref
  | Range
  | Add
  | Subtract
  | Multiply
  | Unary_minus

type helper_operator_domain =
  | Doctor_helper
  | Integration_helper
  | Exec_helper
  | Support_helper

type live_helper_operator_case = {
  ho_file : string;
  ho_name : string;
  ho_line : int;
  ho_async : bool;
  ho_entries :
    (helper_operator_kind * string * string * int) list;
      (* kind, left/operand terminal, detail, brace
         depth, in body order *)
}

let ho file name line async_ entries =
  {
    ho_file = file;
    ho_name = name;
    ho_line = line;
    ho_async = async_;
    ho_entries = entries;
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

let live_helper_operator_cases =
  [


    (* cli/tests/app_server.rs *)
    ho "cli/tests/app_server.rs" "codex_command" 14 false
      [];

    (* cli/tests/app_server_daemon/package.rs *)
    ho "cli/tests/app_server_daemon/package.rs" "packaged_daemon_launch" 21 false
      [(Equal, "action", "rhs:literal", 0); (And_and, "literal", "rhs:initial", 0); (Equal, "initial", "rhs:Missing", 0);
        (Equal, "action", "rhs:literal", 0); (And_and, "literal", "rhs:initial", 0); (Equal, "initial", "rhs:Missing", 0);
        (Equal, "initial", "rhs:Missing", 0); (Equal, "action", "rhs:literal", 1); (Equal, "initial", "rhs:Missing", 0);
        (Negation, "exists", "operand:call", 2); (Equal, "action", "rhs:literal", 0); (Negation, "success", "operand:call", 1);
        (Equal, "initial", "rhs:Legacy", 1); (Negation, "exists", "operand:call", 2); (Negation, "success", "operand:call", 1);
        (Equal, "initial", "rhs:Legacy", 1); (Negation, "exists", "operand:call", 2); (Negation, "exists", "operand:call", 1);
        (Negation, "exists", "operand:call", 1); (Negation, "exists", "operand:call", 1); (Equal, "initial", "rhs:Missing", 1);
        (Equal, "action", "rhs:literal", 0)];

    (* cli/tests/app_server_daemon/support.rs *)
    ho "cli/tests/app_server_daemon/support.rs" "new" 24 false
      [];
    ho "cli/tests/app_server_daemon/support.rs" "command" 75 false
      [];
    ho "cli/tests/app_server_daemon/support.rs" "lifecycle" 81 false
      [];
    ho "cli/tests/app_server_daemon/support.rs" "pid" 94 false
      [];
    ho "cli/tests/app_server_daemon/support.rs" "drop" 104 false
      [];
    ho "cli/tests/app_server_daemon/support.rs" "signal" 116 false
      [(Equal, "block", "rhs:literal:0", 0)];
    ho "cli/tests/app_server_daemon/support.rs" "wait_for_exit" 126 false
      [(Add, "now", "rhs:from_secs", 0); (Negation, "success", "operand:call", 1); (Or_or, "success", "rhs:starts_with", 1);
        (Less, "now", "rhs:deadline", 1)];

    (* cli/tests/app_server_daemon_windows.rs *)
    ho "cli/tests/app_server_daemon_windows.rs" "drop" 56 false
      [];

    (* cli/tests/cloud_config.rs *)
    ho "cli/tests/cloud_config.rs" "for_backend" 59 true
      [(Not_equal, "cli_auth_credentials_store", "rhs:Some", 0); (Or_or, "Some", "rhs:as_deref", 0); (Not_equal, "as_deref", "rhs:Some", 0)];
    ho "cli/tests/cloud_config.rs" "new" 105 true
      [];
    ho "cli/tests/cloud_config.rs" "command" 142 false
      [];
    ho "cli/tests/cloud_config.rs" "output" 160 true
      [];
    ho "cli/tests/cloud_config.rs" "assert_user_config_unchanged" 173 false
      [];
    ho "cli/tests/cloud_config.rs" "mock_startup_bundle" 475 true
      [(Range, "literal:1", "rhs:open", 0)];
    ho "cli/tests/cloud_config.rs" "successful_json" 535 true
      [];
    ho "cli/tests/cloud_config.rs" "check_registration" 764 true
      [(Negation, "success", "operand:call", 0); (And_and, "success", "rhs:contains", 0)];

    (* cli/tests/common/remote_exec.rs *)
    ho "cli/tests/common/remote_exec.rs" "start" 38 true
      [(Negation, "try_exists", "operand:call", 1)];
    ho "cli/tests/common/remote_exec.rs" "caller_command" 109 false
      [];

    (* cli/tests/daemon_startup.rs *)
    ho "cli/tests/daemon_startup.rs" "check_terminal_resume_procfs" 16 false
      [(Deref, "byte", "context:comparison", 1); (Equal, "byte", "rhs:literal:0", 1); (Equal, "entry", "rhs:as_bytes", 1)];
    ho "cli/tests/daemon_startup.rs" "daemon_startup" 241 true
      [(Equal, "command", "rhs:literal", 0); (Equal, "command", "rhs:literal", 0); (Equal, "command", "rhs:literal", 0);
        (Equal, "command", "rhs:literal", 0); (Equal, "command", "rhs:literal", 0); (Or_or, "matches", "rhs:mismatch", 0);
        (And_and, "mismatch", "rhs:command", 0); (Not_equal, "command", "rhs:literal", 0); (Equal, "command", "rhs:literal", 0);
        (Equal, "command", "rhs:literal", 0); (Equal, "command", "rhs:literal", 0); (Or_or, "literal", "rhs:disabling", 0);
        (Negation, "bedrock_onboarding", "operand:name", 0); (And_and, "bedrock_onboarding", "rhs:custom_oss", 0); (Negation, "custom_oss", "operand:name", 0);
        (Equal, "command", "rhs:literal", 0); (Deref, "path", "context:assignment", 1); (Negation, "starts_with", "operand:call", 2);
        (And_and, "starts_with", "rhs:starts_with", 2); (Negation, "starts_with", "operand:call", 2); (And_and, "starts_with", "rhs:matches", 2);
        (Negation, "matches", "operand:macro", 2); (Or_or, "matches", "rhs:mismatch", 0); (Or_or, "mismatch", "rhs:custom_oss", 0);
        (Or_or, "custom_oss", "rhs:trust_restart", 0); (Not_equal, "command", "rhs:literal", 1); (Or_or, "matches", "rhs:command", 1);
        (Equal, "command", "rhs:literal", 1); (Or_or, "literal", "rhs:mismatch", 1); (And_and, "mismatch", "rhs:disabling", 1);
        (Negation, "disabling", "operand:name", 1); (Equal, "command", "rhs:literal", 2); (Equal, "command", "rhs:literal", 1);
        (Equal, "command", "rhs:literal", 2); (Equal, "command", "rhs:literal", 1); (Equal, "command", "rhs:literal", 1);
        (Equal, "command", "rhs:literal", 1); (Equal, "command", "rhs:literal", 2); (Equal, "command", "rhs:literal", 1);
        (Equal, "command", "rhs:literal", 1); (Equal, "command", "rhs:literal", 2); (Equal, "command", "rhs:literal", 1);
        (Equal, "command", "rhs:literal", 1); (Or_or, "elevated_launch", "rhs:command", 1); (Equal, "command", "rhs:literal", 1);
        (And_and, "literal", "rhs:elevated", 1); (Equal, "command", "rhs:literal", 1); (And_and, "disabling", "rhs:persisted", 2);
        (Negation, "persisted", "operand:name", 2); (Equal, "command", "rhs:literal", 2); (Equal, "command", "rhs:literal", 1);
        (Equal, "command", "rhs:literal", 2); (And_and, "cfg", "rhs:command", 1); (Equal, "command", "rhs:literal", 1);
        (Deref, "ready", "context:comparison", 4); (Equal, "ready", "rhs:literal", 4); (Equal, "command", "rhs:literal", 3);
        (Negation, "contains", "operand:call", 4); (Negation, "is_empty", "operand:call", 4); (And_and, "is_empty", "rhs:contains", 4);
        (Deref, "query", "context:argument", 4); (Deref, "query", "context:assignment", 5); (Equal, "command", "rhs:literal", 3);
        (And_and, "literal", "rhs:is_none_or", 3); (Range, "end", "rhs:open", 3); (Negation, "is_whitespace", "operand:call", 3);
        (And_and, "front", "rhs:contains", 3); (Equal, "command", "rhs:literal", 4); (And_and, "literal", "rhs:ready", 4);
        (Deref, "ready", "context:comparison", 4); (Equal, "ready", "rhs:literal", 4); (Negation, "contains", "operand:call", 5);
        (Deref, "ready", "context:comparison", 4); (Equal, "ready", "rhs:literal", 4); (Or_or, "literal", "rhs:input", 4);
        (Deref, "input", "context:comparison", 4); (Equal, "input", "rhs:literal", 4); (And_and, "paren", "rhs:any", 4);
        (Negation, "any", "operand:call", 4); (Equal, "command", "rhs:literal", 4); (Deref, "ready", "context:comparison", 5);
        (Equal, "ready", "rhs:literal", 5); (Deref, "input", "context:comparison", 5); (Equal, "input", "rhs:literal", 5);
        (And_and, "literal", "rhs:contains", 5); (Negation, "contains", "operand:call", 5); (Deref, "input", "context:comparison", 5);
        (Equal, "input", "rhs:literal", 5); (Or_or, "literal", "rhs:input", 5); (Deref, "input", "context:comparison", 5);
        (Equal, "input", "rhs:literal", 5); (And_and, "paren", "rhs:is_ok_and", 5); (Negation, "is_ok_and", "operand:call", 5);
        (Not_equal, "Some", "rhs:existing_daemon", 5); (Or_or, "is_ok_and", "rhs:contains", 5); (And_and, "disabling", "rhs:ready", 4);
        (Deref, "ready", "context:comparison", 4); (Equal, "ready", "rhs:literal", 4); (Equal, "index", "rhs:true", 6);
        (And_and, "trust_restart", "rhs:ready", 4); (Deref, "ready", "context:comparison", 4); (Equal, "ready", "rhs:literal", 4);
        (And_and, "is_empty", "rhs:contains", 3); (Equal, "command", "rhs:literal", 4); (Equal, "count", "rhs:literal:1", 5);
        (And_and, "literal:1", "rhs:is_some_and", 5); (Negation, "contains", "operand:call", 5); (Equal, "command", "rhs:literal", 4);
        (Deref, "to_string_lossy", "context:borrow", 5); (Deref, "to_string_lossy", "context:borrow", 5); (Not_equal, "read", "rhs:previous_pid", 5);
        (Deref, "previous_pid", "context:comparison", 5); (Equal, "paren", "rhs:restart", 5); (Equal, "command", "rhs:literal", 5);
        (Equal, "contains", "rhs:restart", 6); (And_and, "disabling", "rhs:persisted", 7); (Negation, "persisted", "operand:name", 7);
        (Equal, "command", "rhs:literal", 4); (Equal, "command", "rhs:literal", 4); (And_and, "split_once", "rhs:let:Some", 7);
        (Equal, "mac", "rhs:format", 8); (Greater, "pid", "rhs:literal:0", 8); (Equal, "action", "rhs:restore", 8);
        (Less_equal, "abs_diff", "rhs:literal:60", 8); (Equal, "actual", "rhs:action", 8); (Equal, "command", "rhs:literal", 4);
        (Negation, "exists", "operand:call", 5); (Equal, "command", "rhs:literal", 4); (Not_equal, "read", "rhs:previous_pid", 5);
        (Deref, "previous_pid", "context:comparison", 5); (Equal, "read", "rhs:existing_daemon", 5); (Deref, "existing_daemon", "context:comparison", 5);
        (Negation, "exists", "operand:call", 5); (Negation, "exists", "operand:call", 5); (Not_equal, "exists", "rhs:elevated", 5);
        (Equal, "command", "rhs:literal", 4); (Negation, "exists", "operand:call", 5); (Negation, "elevated", "operand:name", 5);
        (And_and, "matches", "rhs:matches", 1); (Equal, "status", "rhs:literal:0", 2); (Equal, "paren", "rhs:command", 2);
        (Equal, "command", "rhs:literal", 2); (Deref, "ready", "context:value", 1); (And_and, "elevated", "rhs:command", 0);
        (Equal, "command", "rhs:literal", 0); (And_and, "literal", "rhs:let:Ok", 0); (Equal, "text", "rhs:literal", 1);
        (Equal, "index:tool", "rhs:literal", 2)];

    (* cli/tests/debug_clear_memories.rs *)
    ho "cli/tests/debug_clear_memories.rs" "codex_command" 9 false
      [];

    (* cli/tests/debug_models.rs *)
    ho "cli/tests/debug_models.rs" "codex_command" 6 false
      [];

    (* cli/tests/doctor_enterprise_network.rs *)
    ho "cli/tests/doctor_enterprise_network.rs" "local_provider" 24 true
      [];
    ho "cli/tests/doctor_enterprise_network.rs" "local_command" 46 false
      [];
    ho "cli/tests/doctor_enterprise_network.rs" "doctor_report" 454 false
      [];

    (* cli/tests/doctor_path_safety.rs *)
    ho "cli/tests/doctor_path_safety.rs" "new" 36 false
      [];
    ho "cli/tests/doctor_path_safety.rs" "command" 118 false
      [];

    (* cli/tests/exec_server.rs *)
    ho "cli/tests/exec_server.rs" "codex_command" 64 false
      [];
    ho "cli/tests/exec_server.rs" "assert_pat_registry_reload" 219 true
      [(Negation, "matches", "operand:macro", 0); (Subtract, "expected_registry_requests", "rhs:literal:1", 0); (Negation, "success", "operand:call", 0)];
    ho "cli/tests/exec_server.rs" "accept_parent_lifetime_websocket" 1041 true
      [];
    ho "cli/tests/exec_server.rs" "registered_parent_lifetime_executor_public_key" 1054 true
      [];
    ho "cli/tests/exec_server.rs" "proxy_parent_lifetime_relay" 1069 true
      [];
    ho "cli/tests/exec_server.rs" "send_json_line" 1241 true
      [];
    ho "cli/tests/exec_server.rs" "wait_for_response" 1300 true
      [(Equal, "expr:.", "rhs:literal:0", 1); (Equal, "as_i64", "rhs:Some", 1)];
    ho "cli/tests/exec_server.rs" "assert_metric_point" 1320 false
      [(Equal, "as_str", "rhs:Some", 0); (Equal, "len", "rhs:len", 1); (And_and, "len", "rhs:all", 1);
        (Equal, "as_str", "rhs:Some", 3); (Deref, "expected_key", "context:argument", 3); (And_and, "Some", "rhs:as_str", 3);
        (Equal, "as_str", "rhs:Some", 3); (Deref, "expected_value", "context:argument", 3); (And_and, "attributes_match", "rhs:is_none_or", 1);
        (Equal, "actual_value", "rhs:Some", 1)];

    (* cli/tests/features.rs *)
    ho "cli/tests/features.rs" "codex_command" 22 false
      [];

    (* cli/tests/login.rs *)
    ho "cli/tests/login.rs" "codex_command" 33 false
      [];
    ho "cli/tests/login.rs" "workload_identity_command" 39 false
      [];
    ho "cli/tests/login.rs" "write_file_auth_config" 51 false
      [];
    ho "cli/tests/login.rs" "read_auth_json" 59 false
      [];

    (* cli/tests/marketplace_add.rs *)
    ho "cli/tests/marketplace_add.rs" "codex_command" 11 false
      [];
    ho "cli/tests/marketplace_add.rs" "write_marketplace_source" 17 false
      [];

    (* cli/tests/marketplace_remove.rs *)
    ho "cli/tests/marketplace_remove.rs" "codex_command" 12 false
      [];
    ho "cli/tests/marketplace_remove.rs" "configured_marketplace_update" 18 false
      [];
    ho "cli/tests/marketplace_remove.rs" "write_installed_marketplace" 27 false
      [];

    (* cli/tests/marketplace_upgrade.rs *)
    ho "cli/tests/marketplace_upgrade.rs" "codex_command" 10 false
      [];

    (* cli/tests/mcp_add_remove.rs *)
    ho "cli/tests/mcp_add_remove.rs" "codex_command" 17 false
      [];

    (* cli/tests/mcp_list.rs *)
    ho "cli/tests/mcp_list.rs" "codex_command" 32 false
      [];
    ho "cli/tests/mcp_list.rs" "configure_http_oauth_server" 38 true
      [];

    (* cli/tests/mcp_login.rs *)
    ho "cli/tests/mcp_login.rs" "new" 41 true
      [];
    ho "cli/tests/mcp_login.rs" "with_scopes" 45 true
      [];
    ho "cli/tests/mcp_login.rs" "mount_oauth" 75 true
      [(Equal, "map", "rhs:client_secret", 1)];
    ho "cli/tests/mcp_login.rs" "mount_resource_metadata" 112 true
      [];
    ho "cli/tests/mcp_login.rs" "start" 136 true
      [];
    ho "cli/tests/mcp_login.rs" "read_authorization_url" 173 true
      [(Equal, "expr:.", "rhs:literal:0", 2)];
    ho "cli/tests/mcp_login.rs" "callback" 201 false
      [];
    ho "cli/tests/mcp_login.rs" "finish" 212 true
      [];
    ho "cli/tests/mcp_login.rs" "assert_no_browser_exchanges_pasted_callback_and_saves_credentials" 332 true
      [(Negation, "contains", "operand:call", 1); (Negation, "contains", "operand:call", 1); (Equal, "path", "rhs:literal", 0);
        (Range, "literal:43", "rhs:literal:128:inclusive", 0); (Negation, "is_empty", "operand:call", 0)];

    (* cli/tests/plugin_cli.rs *)
    ho "cli/tests/plugin_cli.rs" "marketplace_list_row" 38 false
      [];
    ho "cli/tests/plugin_cli.rs" "codex_command" 46 false
      [];
    ho "cli/tests/plugin_cli.rs" "codex_command_in" 53 false
      [];
    ho "cli/tests/plugin_cli.rs" "configured_local_marketplace" 59 false
      [];
    ho "cli/tests/plugin_cli.rs" "write_plugins_enabled_config" 68 false
      [];
    ho "cli/tests/plugin_cli.rs" "write_marketplace_source_with_manifest" 78 false
      [];
    ho "cli/tests/plugin_cli.rs" "write_marketplace_source" 99 false
      [];
    ho "cli/tests/plugin_cli.rs" "write_marketplace_source_with_explicit_empty_products" 117 false
      [];
    ho "cli/tests/plugin_cli.rs" "setup_local_marketplace" 138 false
      [];
    ho "cli/tests/plugin_cli.rs" "setup_unconfigured_local_marketplace" 152 false
      [];
    ho "cli/tests/plugin_cli.rs" "setup_local_marketplace_with_explicit_empty_products" 160 false
      [];
    ho "cli/tests/plugin_cli.rs" "setup_configured_marketplace_without_manifest" 174 false
      [];
    ho "cli/tests/plugin_cli.rs" "setup_configured_marketplace_with_malformed_manifest" 187 false
      [];
    ho "cli/tests/plugin_cli.rs" "setup_local_marketplace_with_implicit_system_roots" 209 false
      [];
    ho "cli/tests/plugin_cli.rs" "setup_custom_marketplace_under_implicit_system_root" 244 false
      [];
    ho "cli/tests/plugin_cli.rs" "remove_installed_plugin_config" 264 false
      [(Equal, "line", "rhs:plugin_header", 1); (And_and, "skipping", "rhs:starts_with", 1); (Negation, "skipping", "operand:name", 1)];
    ho "cli/tests/plugin_cli.rs" "setup_configured_local_marketplace_with_missing_source" 288 false
      [];
    ho "cli/tests/plugin_cli.rs" "setup_configured_local_marketplace_with_invalid_name" 302 false
      [];
    ho "cli/tests/plugin_cli.rs" "assert_configured_marketplace_snapshot_failure" 317 false
      [];
    ho "cli/tests/plugin_cli.rs" "assert_marketplace_failure" 332 false
      [];
    ho "cli/tests/plugin_cli.rs" "assert_plugin_list_succeeds_when_stdout_closes_early" 654 true
      [(Range, "literal:0", "rhs:literal:32_768", 0); (Greater, "len", "rhs:literal:1024", 0); (Multiply, "literal:1024", "rhs:literal:1024", 0);
        (Negation, "contains", "operand:call", 0)];
    ho "cli/tests/plugin_cli.rs" "sample_remote_plugin_bundle" 1194 false
      [];
    ho "cli/tests/plugin_cli.rs" "new" 1222 true
      [];
    ho "cli/tests/plugin_cli.rs" "write_local_curated_marketplace" 1262 false
      [];
    ho "cli/tests/plugin_cli.rs" "run" 1295 true
      [];
    ho "cli/tests/plugin_cli.rs" "success" 1309 true
      [];
    ho "cli/tests/plugin_cli.rs" "expected_remote_installation" 1320 false
      [];

    (* cli/tests/queue.rs *)
    ho "cli/tests/queue.rs" "socket_test_home" 31 false
      [];
    ho "cli/tests/queue.rs" "respond_to_queue_request" 40 true
      [(Unary_minus, "literal:32601", "json_value", 3); (Unary_minus, "literal:32600", "json_value", 3); (Unary_minus, "literal:32603", "json_value", 3)];
    ho "cli/tests/queue.rs" "run_remote_queue_command" 225 true
      [];
    ho "cli/tests/queue.rs" "wait_for_socket" 273 true
      [(Negation, "try_exists", "operand:call", 1)];
    ho "cli/tests/queue.rs" "assert_queue_rejects_daemon_bypass" 991 true
      [(Negation, "success", "operand:call", 0); (Negation, "exists", "operand:call", 0)];

    (* cli/tests/rollout_trace.rs *)
    ho "cli/tests/rollout_trace.rs" "reduce_with_recording_binary" 333 true
      [];

    (* cli/tests/sandbox_cloud_config.rs *)
    ho "cli/tests/sandbox_cloud_config.rs" "run_cloud_sandbox" 253 true
      [];
    ho "cli/tests/sandbox_cloud_config.rs" "run_cloud_sandbox_command" 271 true
      [(Not_equal, "cli_auth_credentials_store", "rhs:Some", 0); (Or_or, "Some", "rhs:as_deref", 0); (Not_equal, "as_deref", "rhs:Some", 0);
        (And_and, "cfg", "rhs:code", 0); (Equal, "code", "rhs:Some", 0); (And_and, "Some", "rhs:contains", 0);
        (Or_or, "paren", "rhs:cfg", 0); (And_and, "cfg", "rhs:contains", 0); (Or_or, "success", "rhs:nested_sandbox_unavailable", 0)];

    (* cli/tests/sandbox_network_proxy.rs *)
    ho "cli/tests/sandbox_network_proxy.rs" "sandbox_unavailable" 18 false
      [(Or_or, "contains", "rhs:contains", 0)];

    (* cli/tests/sandbox_tty.rs *)
    ho "cli/tests/sandbox_tty.rs" "run_probe" 93 true
      [(Negation, "sent_input", "operand:name", 2); (And_and, "sent_input", "rhs:contains", 2)];

    (* cli/tests/shared_sandbox_launcher.rs *)
    ho "cli/tests/shared_sandbox_launcher.rs" "sandbox_available" 29 false
      [(Negation, "success", "operand:call", 0); (And_and, "success", "rhs:contains", 0)];
    ho "cli/tests/shared_sandbox_launcher.rs" "sandbox_available" 46 false
      [(Negation, "success", "operand:call", 0); (And_and, "success", "rhs:contains", 0); (Or_or, "contains", "rhs:contains", 0)];
    ho "cli/tests/shared_sandbox_launcher.rs" "spawn_launcher" 95 false
      [];
    ho "cli/tests/shared_sandbox_launcher.rs" "start_launcher" 111 true
      [];
    ho "cli/tests/shared_sandbox_launcher.rs" "next_event" 120 true
      [];
    ho "cli/tests/shared_sandbox_launcher.rs" "stop_launcher" 160 true
      [];

    (* cli/tests/update.rs *)
    ho "cli/tests/update.rs" "codex_command" 6 false
      [];

    (* cli/tests/worktree.rs *)
    ho "cli/tests/worktree.rs" "git" 20 false
      [];
    ho "cli/tests/worktree.rs" "feed" 44 false
      [(Equal, "literal:0", "rhs:literal", 1); (Equal, "literal:0", "rhs:literal", 1); (Negation, "starts_with", "operand:name", 2);
        (And_and, "starts_with", "rhs:starts_with", 2); (Negation, "starts_with", "operand:name", 2)];
    ho "cli/tests/worktree.rs" "rejected_start" 77 true
      [(Negation, "is_empty", "operand:call", 4); (Negation, "matches", "operand:macro", 0); (Deref, "code", "context:comparison", 0);
        (Not_equal, "code", "rhs:literal:0", 0)];
    ho "cli/tests/worktree.rs" "worktree_start_and_fork" 151 true
      [(Equal, "backend", "rhs:literal", 0); (Equal, "backend", "rhs:literal", 0); (And_and, "starts_with", "rhs:contains", 4);
        (Negation, "contains", "operand:call", 4); (Or_or, "is_empty", "rhs:explicit_cd", 1); (Equal, "backend", "rhs:literal", 1);
        (And_and, "literal", "rhs:is_empty", 1); (Equal, "backend", "rhs:literal", 2); (Negation, "exists", "operand:call", 2);
        (Equal, "backend", "rhs:literal", 1); (And_and, "literal", "rhs:fork", 1); (Equal, "index:item", "rhs:literal", 7);
        (And_and, "literal", "rhs:is_some_and", 7); (Equal, "index:part", "rhs:prompt", 8); (Negation, "is_user_turn", "operand:name", 5);
        (And_and, "auth_failure", "rhs:contains", 5); (And_and, "contains", "rhs:contains", 5); (Negation, "is_empty", "operand:call", 5);
        (Negation, "exists", "operand:call", 2); (Negation, "fork", "operand:name", 1); (And_and, "fork", "rhs:let:Ok", 1);
        (Equal, "as_deref", "rhs:Some", 4); (Negation, "is_empty", "operand:call", 6); (Equal, "backend", "rhs:literal", 1);
        (And_and, "literal", "rhs:analytics", 1); (Negation, "analytics", "operand:name", 1); (And_and, "analytics", "rhs:matches", 1);
        (Negation, "contains", "operand:call", 3); (Negation, "is_empty", "operand:call", 4); (Equal, "reason", "rhs:literal", 3);
        (Equal, "index:metric", "rhs:literal", 7); (Equal, "index:attribute", "rhs:literal", 7); (And_and, "literal", "rhs:attribute", 7);
        (Equal, "index", "rhs:reason", 7); (Negation, "is_empty", "operand:call", 7); (Equal, "reason", "rhs:literal", 3);
        (Greater_equal, "elapsed", "rhs:from_secs", 4); (Negation, "contains", "operand:call", 1); (Negation, "matches", "operand:macro", 1);
        (Or_or, "matches", "rhs:is_err", 1); (And_and, "matches", "rhs:is_ok", 1); (Negation, "fork", "operand:name", 2);
        (And_and, "fork", "rhs:backend", 2); (Equal, "backend", "rhs:literal", 2); (Negation, "contains", "operand:call", 5);
        (And_and, "cfg", "rhs:contains", 1); (Negation, "contains", "operand:call", 1); (Equal, "path", "rhs:literal", 1);
        (Equal, "backend", "rhs:literal", 2); (Equal, "index:metric", "rhs:literal", 3); (Equal, "index:metric", "rhs:literal", 2);
        (Equal, "backend", "rhs:literal", 2); (Equal, "backend", "rhs:literal", 2); (Equal, "index:metric", "rhs:literal", 2);
        (Negation, "contains", "operand:call", 1); (Equal, "index:tool", "rhs:literal", 1); (Equal, "index:tool", "rhs:true", 1);
        (Equal, "path", "rhs:literal", 2); (Negation, "contains", "operand:call", 2); (Negation, "any", "operand:call", 3);
        (Equal, "strip_prefix", "rhs:Some", 3); (Deref, "path", "context:argument", 3); (Negation, "exists", "operand:call", 2);
        (Negation, "any", "operand:call", 1); (Equal, "strip_prefix", "rhs:Some", 1); (Deref, "path", "context:argument", 1)];
    ho "cli/tests/worktree.rs" "drop" 279 false
      [];

    (* exec/tests/event_processor_with_json_output.rs *)
    ho "exec/tests/event_processor_with_json_output.rs" "final_answer_events" 1596 false
      [];
    ho "exec/tests/event_processor_with_json_output.rs" "check_streamed_final_message" 1831 false
      [];

    (* exec/tests/suite/approval_policy.rs *)
    ho "exec/tests/suite/approval_policy.rs" "run_exec_with_config" 7 true
      [];
    ho "exec/tests/suite/approval_policy.rs" "run_exec_with_auto_review_config" 34 true
      [];

    (* exec/tests/suite/completion_backfill_tests.rs *)
    ho "exec/tests/suite/completion_backfill_tests.rs" "body_contains" 17 false
      [];

    (* exec/tests/suite/daybreak.rs *)
    ho "exec/tests/suite/daybreak.rs" "started_thread" 9 false
      [(Equal, "index:event", "rhs:literal", 0)];
    ho "exec/tests/suite/daybreak.rs" "configured_daybreak_exec" 225 true
      [];

    (* exec/tests/suite/ephemeral.rs *)
    ho "exec/tests/suite/ephemeral.rs" "exec_sse_response" 10 false
      [];
    ho "exec/tests/suite/ephemeral.rs" "session_rollout_count" 18 false
      [(Negation, "exists", "operand:call", 0)];

    (* exec/tests/suite/resume.rs *)
    ho "exec/tests/suite/resume.rs" "find_session_file_containing_marker" 20 false
      [(Negation, "is_file", "operand:call", 1); (Negation, "ends_with", "operand:call", 1); (Equal, "and_then", "rhs:Some", 2);
        (And_and, "Some", "rhs:let:Some", 2); (And_and, "get", "rhs:and_then", 2); (Equal, "and_then", "rhs:Some", 2);
        (And_and, "Some", "rhs:contains", 2)];
    ho "exec/tests/suite/resume.rs" "extract_conversation_id" 68 false
      [];
    ho "exec/tests/suite/resume.rs" "last_user_image_count" 80 false
      [(Not_equal, "and_then", "rhs:Some", 1); (Not_equal, "and_then", "rhs:Some", 1); (Not_equal, "and_then", "rhs:Some", 1);
        (Equal, "and_then", "rhs:Some", 1)];
    ho "exec/tests/suite/resume.rs" "exec_sse_response" 113 false
      [];
    ho "exec/tests/suite/resume.rs" "mount_exec_responses" 123 true
      [(Range, "literal:0", "rhs:count", 0)];

    (* exec/tests/suite/sandbox.rs *)
    ho "exec/tests/suite/sandbox.rs" "spawn_command_under_sandbox" 15 true
      [];
    ho "exec/tests/suite/sandbox.rs" "linux_sandbox_test_env" 101 true
      [];
    ho "exec/tests/suite/sandbox.rs" "can_apply_linux_sandbox_policy" 124 true
      [];
    ho "exec/tests/suite/sandbox.rs" "unix_sock_body" 419 false
      [(Greater_equal, "sent", "rhs:literal:0", 1); (Greater_equal, "recvd", "rhs:literal:0", 1); (Range, "open", "rhs:recvd", 1);
        (Range, "open", "rhs:open", 1); (Greater_equal, "snt2", "rhs:literal:0", 1); (Greater_equal, "rcv2", "rhs:literal:0", 1)];
    ho "exec/tests/suite/sandbox.rs" "run_code_under_sandbox" 505 true
      [(Equal, "a", "rhs:literal", 1)];

    (* exec/tests/suite/seatbelt.rs *)
    ho "exec/tests/suite/seatbelt.rs" "workspace_fixture" 122 false
      [];
    ho "exec/tests/suite/seatbelt.rs" "permission_profile" 133 false
      [];
    ho "exec/tests/suite/seatbelt.rs" "denied_glob_profile" 154 false
      [];
    ho "exec/tests/suite/seatbelt.rs" "run_sandboxed_command" 164 true
      [];
    ho "exec/tests/suite/seatbelt.rs" "run_path_command" 184 true
      [];
    ho "exec/tests/suite/seatbelt.rs" "assert_denied_read" 198 true
      [(Negation, "success", "operand:call", 0)];
    ho "exec/tests/suite/seatbelt.rs" "assert_file_contents" 212 false
      [];
    ho "exec/tests/suite/seatbelt.rs" "run_shell_command" 216 true
      [];
    ho "exec/tests/suite/seatbelt.rs" "run_after_policy_applied" 236 true
      [(Negation, "exists", "operand:call", 1)];

    (* exec/tests/suite/server_error_exit.rs *)
    ho "exec/tests/suite/server_error_exit.rs" "command" 33 false
      [];
    ho "exec/tests/suite/server_error_exit.rs" "check_sigterm_cleanup" 102 true
      [(Multiply, "literal:112", "rhs:literal:1024", 0); (Add, "now", "rhs:from_secs", 0)];

    (* exec/tests/suite/worktree.rs *)
    ho "exec/tests/suite/worktree.rs" "git" 24 false
      [];
    ho "exec/tests/suite/worktree.rs" "started_thread" 43 false
      [(Equal, "index:event", "rhs:literal", 0)];
  ]


let live_helper_operator_case_count =
  List.length live_helper_operator_cases

let key file name line =
  file ^ "\t" ^ name ^ "\t" ^ string_of_int line

let row_keys =
  List.sort String.compare
    (List.map
       (fun c -> key c.ho_file c.ho_name c.ho_line)
       live_helper_operator_cases)

let all_entries =
  List.concat_map (fun c -> c.ho_entries)
    live_helper_operator_cases

let kind_count kind =
  List.length
    (List.filter (fun (k, _, _, _) -> k = kind)
       all_entries)

let kind_cases kind =
  List.length
    (List.filter
       (fun c ->
         List.exists (fun (k, _, _, _) -> k = kind)
           c.ho_entries)
       live_helper_operator_cases)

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

let distinct strings =
  List.length (List.sort_uniq String.compare strings)

let cases_with_both kinds1 kinds2 =
  List.length
    (List.filter
       (fun c ->
         List.exists
           (fun (k, _, _, _) -> List.mem k kinds1)
           c.ho_entries
         && List.exists
              (fun (k, _, _, _) -> List.mem k kinds2)
              c.ho_entries)
       live_helper_operator_cases)

let domain_entries domain =
  List.fold_left
    (fun acc c ->
      acc
      + if domain_of_file c.ho_file = domain then
          List.length c.ho_entries
        else 0)
    0 live_helper_operator_cases

let domain_cases domain =
  List.length
    (List.filter
       (fun c ->
         domain_of_file c.ho_file = domain
         && c.ho_entries <> [])
       live_helper_operator_cases)

let domain_rows domain =
  List.length
    (List.filter
       (fun c -> domain_of_file c.ho_file = domain)
       live_helper_operator_cases)

let cases_with_kind_count n =
  List.length
    (List.filter
       (fun c ->
         c.ho_entries <> []
         && List.length
              (List.sort_uniq compare
                 (List.map (fun (k, _, _, _) -> k)
                    c.ho_entries))
            = n)
       live_helper_operator_cases)

let live_helper_operator_goldens_check () =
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
  let round39_keys =
    List.sort String.compare
      (List.map
         (fun c ->
           let open
             Codex_cli_live_test_helper_binding_surface
           in
           key c.hb_file c.hb_name c.hb_line)
         Codex_cli_live_test_helper_binding_surface
         .live_helper_binding_cases)
  in
  [
    ( "141 helper rows, set equals round-20 Helper_fn \
       registry and round-39 rows",
      live_helper_operator_case_count = 141
      && row_keys = registry_keys
      && row_keys = round39_keys );
    ( "row order and async flags agree with round 39, \
       55 async",
      List.length
        (List.filter (fun c -> c.ho_async)
           live_helper_operator_cases)
      = 55
      && List.for_all2
           (fun c d ->
             let open
               Codex_cli_live_test_helper_binding_surface
             in
             c.ho_file = d.hb_file && c.ho_name = d.hb_name
             && c.ho_line = d.hb_line
             && c.ho_async = d.hb_async)
           live_helper_operator_cases
           Codex_cli_live_test_helper_binding_surface
           .live_helper_binding_cases );
    ( "338 entries in 39 helpers, 102 without",
      List.length all_entries = 338
      && List.length
           (List.filter
              (fun c -> c.ho_entries <> [])
              live_helper_operator_cases)
         = 39
      && List.length
           (List.filter
              (fun c -> c.ho_entries = [])
              live_helper_operator_cases)
         = 102 );
    ( "async-led: 23 of 55 async (264), 16 of 86 sync \
       (74) carry entries",
      List.length
        (List.filter
           (fun c -> c.ho_async && c.ho_entries <> [])
           live_helper_operator_cases)
      = 23
      && List.length
           (List.filter
              (fun c ->
                (not c.ho_async) && c.ho_entries <> [])
              live_helper_operator_cases)
         = 16
      && List.fold_left
           (fun acc c ->
             acc
             + if c.ho_async then
                 List.length c.ho_entries
               else 0)
           0 live_helper_operator_cases
         = 264 );
    ( "306 integration, 26 exec, 6 support, 0 doctor \
       entries",
      domain_entries Integration_helper = 306
      && domain_entries Exec_helper = 26
      && domain_entries Support_helper = 6
      && domain_entries Doctor_helper = 0 );
    ( "95/32/9/5 rows, 25/11/3/0 helpers with entries \
       by domain",
      domain_rows Integration_helper = 95
      && domain_rows Exec_helper = 32
      && domain_rows Support_helper = 9
      && domain_rows Doctor_helper = 5
      && domain_cases Integration_helper = 25
      && domain_cases Exec_helper = 11
      && domain_cases Support_helper = 3
      && domain_cases Doctor_helper = 0 );
    ( "39 files define helpers, 21 carry entries",
      distinct
        (List.map (fun c -> c.ho_file)
           live_helper_operator_cases)
      = 39
      && distinct
           (List.filter_map
              (fun c ->
                if c.ho_entries <> [] then Some c.ho_file
                else None)
              live_helper_operator_cases)
         = 21 );
    ( "max 148 entries in one helper, two scenario \
       helpers hold 214",
      List.fold_left
        (fun acc c ->
          max acc (List.length c.ho_entries))
        0 live_helper_operator_cases
      = 148
      && List.fold_left
           (fun acc c ->
             acc
             + if
                 c.ho_name = "worktree_start_and_fork"
                 || c.ho_name = "daemon_startup"
               then List.length c.ho_entries
               else 0)
           0 live_helper_operator_cases
         = 214 );
    ( "Equal 126 in 18, rhs:literal 86, command 42",
      kind_count Equal = 126
      && kind_cases Equal = 18
      && kind_detail_count Equal "rhs:literal" = 86
      && kind_subject_count Equal "command" = 42
      && subject_count "command" = 44 );
    ( "comparison 149: Not_equal 14, ordering 9",
      kind_count Not_equal = 14
      && kind_count Equal + kind_count Not_equal
         + kind_count Less + kind_count Less_equal
         + kind_count Greater + kind_count Greater_equal
         = 149
      && kind_detail_count Not_equal "rhs:Some" = 7 );
    ( "Less 1, Less_equal 1, Greater 2, Greater_equal \
       5, no other ordering",
      kind_count Less = 1
      && kind_count Less_equal = 1
      && kind_count Greater = 2
      && kind_count Greater_equal = 5
      && kind_subject_count Less "now" = 1
      && kind_detail_count Less "rhs:deadline" = 1 );
    ( "And_and 54 in 12 with 4 let-chain, Or_or 20 \
       in 7",
      kind_count And_and = 54
      && kind_cases And_and = 12
      && detail_contains_count "rhs:let:" = 4
      && kind_detail_count And_and "rhs:let:Ok" = 2
      && kind_count Or_or = 20
      && kind_cases Or_or = 7 );
    ( "Negation 75 in 21: call 57, name 14, macro 4",
      kind_count Negation = 75
      && kind_cases Negation = 21
      && kind_detail_count Negation "operand:call" = 57
      && kind_detail_count Negation "operand:name" = 14
      && kind_detail_count Negation "operand:macro" = 4
      && kind_subject_count Negation "exists" = 16
      && kind_subject_count Negation "matches" = 4 );
    ( "Deref 25 in 5: comparison 15, argument 5, \
       assignment and borrow 2, value 1",
      kind_count Deref = 25
      && kind_cases Deref = 5
      && kind_detail_count Deref "context:comparison"
         = 15
      && kind_detail_count Deref "context:argument" = 5
      && kind_detail_count Deref "context:assignment" = 2
      && kind_detail_count Deref "context:borrow" = 2
      && kind_detail_count Deref "context:value" = 1
      && kind_subject_count Deref "ready" = 7 );
    ( "Range 7 in 6, rhs:open 3, one inclusive",
      kind_count Range = 7
      && kind_cases Range = 6
      && kind_detail_count Range "rhs:open" = 3
      && detail_contains_count ":inclusive" = 1
      && kind_subject_count Range "open" = 2 );
    ( "arithmetic 8: Add 2, Subtract 1, Multiply 2, \
       Unary_minus 3 json_value",
      kind_count Add = 2
      && kind_count Subtract = 1
      && kind_count Multiply = 2
      && kind_count Unary_minus = 3
      && kind_detail_count Unary_minus "json_value" = 3
      && kind_subject_count Add "now" = 2
      && kind_detail_count Add "rhs:from_secs" = 2 );
    ( "96 distinct subjects, 71 distinct details, \
       rhs:literal mode 88",
      distinct (List.map (fun (_, s, _, _) -> s)
                  all_entries)
      = 96
      && distinct (List.map (fun (_, _, d, _) -> d)
                      all_entries)
         = 71
      && detail_count "rhs:literal" = 88
      && detail_count "operand:call" = 57
      && subject_count "contains" = 18
      && subject_count "exists" = 17 );
    ( "depth 0 holds 80, depth >= 4 holds 97, max \
       depth 8",
      List.length
        (List.filter (fun (_, _, _, d) -> d = 0)
           all_entries)
      = 80
      && List.length
           (List.filter (fun (_, _, _, d) -> d >= 4)
              all_entries)
         = 97
      && List.fold_left
           (fun acc (_, _, _, d) -> max acc d)
           0 all_entries
         = 8 );
    ( "10 helpers Negation and And_and, 8 Equal and \
       And_and, 7 Equal and Negation",
      cases_with_both [ Negation ] [ And_and ] = 10
      && cases_with_both [ Equal ] [ And_and ] = 8
      && cases_with_both [ Equal ] [ Negation ] = 7
      && cases_with_both [ Deref ] [ Equal ] = 4 );
    ( "kinds per helper: 17 one, 9 two, 8 three, 3 \
       four, 1 six, 1 nine",
      cases_with_kind_count 1 = 17
      && cases_with_kind_count 2 = 9
      && cases_with_kind_count 3 = 8
      && cases_with_kind_count 4 = 3
      && cases_with_kind_count 6 = 1
      && cases_with_kind_count 9 = 1 );
    ( "doctor spells no operator, exec holds 4 of 5 \
       Greater_equal",
      domain_entries Doctor_helper = 0
      && List.fold_left
           (fun acc c ->
             acc
             + if
                 domain_of_file c.ho_file = Exec_helper
               then
                 List.length
                   (List.filter
                      (fun (k, _, _, _) ->
                        k = Greater_equal)
                      c.ho_entries)
               else 0)
           0 live_helper_operator_cases
         = 4
      && kind_cases Negation = 21
      && kind_cases Deref = 5 );
  ]
