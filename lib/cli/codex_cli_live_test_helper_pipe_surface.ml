(* Cli completeness deepening round 60: live-test
   helper-body pipe surface (2026-12-26;
   upstream 52baeae).

   Remaining untranscribed cli surface was 0; rounds
   20/22/24/26-59 transcribed the helper definitions,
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
   trailing-comma, semicolon, colon and equals
   surfaces, but no round registered the pipe
   characters the 141 helper fns themselves spell --
   the closure parameter delimiters round 46 counted
   from the closure side, the or-pattern separators
   round 51 counted from the pattern side, and the
   two halves of every logical-or round 40 counted
   as one operator.  This module transcribes that
   surface 1:1 per helper, in body order, over all 67
   live-test .rs files (string/comment/raw-string
   aware, nested fn bodies excluded from their parent
   and counted in their own row, closure bodies
   included; the fn census reconciles exactly
   565 = 424 cases + 141 helpers, the (file, name,
   line) row set and order equal the round-20
   Helper_fn set and the round-59 rows exactly with
   async agreement): 317 entries in 34 helpers, the
   other 107 spelling no pipe in-body.  Async-led:
   19 of 55 async helpers carry 241 entries against
   15 of 86 sync carrying 76.  Domains integration
   259 entries in 20 helpers, exec 54/12, support
   4/2, doctor 0/0 -- no doctor helper spells a pipe
   at all; 39 files define helpers, 19 carry
   entries; max 102 in worktree_start_and_fork, then
   daemon_startup 81 -- the two scenario helpers
   hold 183 of the 317, the next widest
   assert_metric_point at 22.  The subject is the
   parameter pattern as written without its type for
   a closure pipe (() for the empty closure), the
   left alternative head for an or-pattern pipe
   (string for a string-literal alternative, the
   terminal path segment otherwise), and the
   left-hand head for a logical-or pipe (the callee
   name behind a call, literal behind a string
   comparison, paren behind a grouped operand); the
   detail is ctx:<the callee the closure is handed
   to, or let/iife, +move where spelled> on an
   opening pipe, body:<expr or block, +typed where
   the parameter list spells a type> on a closing
   pipe, <matches or match_arm>:<right alternative
   head> on an or-pattern pipe, and rhs:<first
   right-hand head, paren for a grouped operand,
   +deref behind a dereference> on either half of a
   logical-or; the int is the brace depth of the
   pipe inside the helper body (0 at body top level;
   struct and json! braces count, so it is syntactic
   nesting, not block nesting alone).  Pattern, key
   and head names only, no fixture values.

   - Closure_open_pipe 106 and Closure_close_pipe
     106, the same 26 helpers (73 async against 33
     sync on each side): every parameterised closure
     of round 46 seen from its two delimiters.
     Subjects request 9 and metric 9 (the wiremock
     and metric-payload walks), line 7, t 5, entry/
     tool/event/_ 4 each; 47 distinct subjects, the
     tuple destructures (ready,_) twice and
     (before,_), (expected_key,expected_value),
     (path,access), (k,v) once each, and the sole
     two-parameter key+_ retain scrub.  Opening
     contexts map 17, any 13, flat_map 12, find 11,
     and_then 11, filter 10, filter_map 7 -- the
     iterator adapters (map/any/flat_map/find/
     filter/filter_map/find_map/all/retain) hold 73
     of the 106 openings, round 34's iterator
     closure arguments; the 4 move openings are
     respond_with 3 and the mount_oauth and 1, and
     the one let-bound opening is the
     mock_startup_bundle layer.  Closing bodies
     expr 85 against block 21, 5 of the blocks
     +typed (the 4 move responders and the let-bound
     contents) -- no typed parameter ever fronts an
     expression body, and no return type is spelled
     after any closing pipe.
   - Empty_closure_open_pipe 13 and
     Empty_closure_close_pipe 13, the same 7 helpers
     (11 async against 2 sync on each side): every
     empty closure of round 46, each spelling the
     adjacent pair a reader could mistake for a
     logical-or.  Contexts with_context 10 (the
     format! failure labels of the scenario helpers),
     or_else 1, ok_or_else 1, and the sole
     immediately-invoked iife in
     worktree_start_and_fork; bodies expr 9 against
     block 4.  No empty closure is move or async,
     and the pair never splits across lines.
   - Or_pattern_pipe 39 in 3 helpers, every one
     async: daemon_startup 27, assert_pat_registry_
     reload 11, respond_to_queue_request 1 -- the
     only pipe kind confined to three helpers.
     Matches separators 25 (string alternatives 24,
     the command-word dispatch spine, plus the one
     PatCredentialChange Logout|Unchanged) against
     match-arm separators 14 (string 2, the
     mismatch-command table, and variant 12: the
     PatCredentialChange and QueueResponse
     dispatches and the WebSearchMode Live|Indexed).
     Left heads string 26, Rotate and
     UnavailableReplacement 3 each, Logout and
     SwitchAccount 2 each, Live/Unchanged/Success 1
     each; right heads string 26 in all (24 matches
     plus 2 match-arm).  The 39 separators are
     exactly the joints of round 51's 20 or-patterns
     holding 59 alternatives; no or-pattern occurs
     in a let, if-let, while-let, for or closure
     parameter pattern, and no leading pipe opens an
     arm.
   - Logical_or_left_pipe 20 and
     Logical_or_right_pipe 20, the same 7 helpers
     (17 async against 3 sync on each side):
     daemon_startup 11 of the 20 operators,
     run_cloud_sandbox_command 3, worktree_start_
     and_fork 2, wait_for_exit/for_backend/
     sandbox_unavailable/sandbox_available 1 each.
     Left heads matches 4 and literal 4 (the
     command-word dispatch and the string
     comparisons), success/Some/contains 2 each,
     mismatch/custom_oss/elevated_launch/is_ok_and/
     is_empty/paren 1 each; right heads paren 3 (the
     grouped mismatch and cfg! operands),
     bootstrap_config/command/input+deref/stderr 2
     each.  Depth never exceeds 5 and 11 of the 20
     sit at depth 0 -- the shallow guard layer, in
     contrast to the closure pipes reaching depth 8.
     No bitwise-or, or-assign or closure-parameter
     or-pattern pipe occurs anywhere: every single
     pipe is a closure delimiter or an or-pattern
     separator, and every adjacent pair is an empty
     closure or a logical-or, decided by the token
     before it.
   - 67 distinct subjects, () and string 26 each
     the modes (the empty-closure pairs and the
     string alternatives), then request/metric 18
     each counting both delimiters; only 3 singleton
     subjects (Live, Unchanged, Success, the
     one-off left alternatives).  51 distinct
     details, body:expr 94 the mode, then
     matches:string 24, body:block 20, ctx:map 17;
     15 singleton details.  Brace depth 0 holds 116
     entries, 1 holds 90, 2 holds 49, 3 holds 18, 4
     holds 10, 5 holds 14, 6 holds 4, 7 holds 14, 8
     the deepest 2.  Kinds per helper: 27 carry two
     (the open/close closure pairs), 3 four, 1 three
     (assert_pat_registry_reload, closures plus
     or-patterns), 1 six (worktree_start_and_fork,
     no or-pattern), 1 seven (daemon_startup, every
     kind), 1 one (respond_to_queue_request, the
     lone or-pattern separator), 107 none.  Doctor
     carries nothing, exec only closure pipes (52
     parameterised plus the one empty pair, no
     or-pattern or logical-or), support only the
     pid empty pair and the wait_for_exit logical-or
     pair.

   Outside the taxonomy, counted here: the 141
   bodies spell 317 pipe characters outside strings
   and comments and every one is entered above --
   212 closure parameter delimiters, 26 inside the
   13 empty-closure pairs, 39 or-pattern separators
   and 40 inside the 20 logical-or operators; no
   pipe hides in an attribute, a format string
   outside the masked literals, or a macro
   definition, and signature pipes (none exist in
   Rust signatures) sit outside the body by
   construction.  Recheck of rounds 34/40/46/51/59
   against this extractor (registered, earlier
   rounds not rewritten): the row set, order and
   async flags reproduce round 59 exactly; the 119
   closures reproduce round 46 helper for helper --
   subject, context, body form and opening depth
   agree on all 119, plain 102, empty 13 and move 4
   as its kind split, the 73 iterator-adapter
   openings as round 34's closure arguments; the 39
   or-pattern separators are round 51's 251 single
   pipes minus the 212 closure delimiters, its 20
   or-patterns and 59 alternatives from the joint
   side; the 20 logical-or operators reproduce
   round 40's Or_or count, helper set, left heads
   and depths exactly, its rhs naming the terminal
   chain head (starts_with, as_deref, contains)
   where this round names the first right-hand head
   (state, bootstrap_config, stderr) -- the same 20
   operators read from opposite ends of the right
   operand, registered here rather than rewritten
   there.  Extractor deviations found and fixed
   this round, each pinned by the goldens: the
   adjacent empty-closure pair first read as a
   logical-or until the preceding open paren was
   required to decide, the two comma-led closure
   openings (the map_or fallback and the
   run_cloud_sandbox_command callback) first lost
   their context until the enclosing call paren was
   recovered, and the matches! variant separator
   first read as a match arm until the matches!
   span was tracked.  The 漏登记 is the pipe
   layer itself: 317 separators no round registered
   as a surface, in particular the 39 or-pattern
   joints and the 26 empty-closure halves that
   masquerade as logical-or.  No production
   deviation found this round (test-only surface, no
   production cli code touched).  Goldens cross-check
   the row set against the round-20 Helper_fn
   registry and the round-59 rows (exact set and
   order equality on file/name/line, async
   agreement), pin every kind, subject and shape,
   per-domain splits and depths.  Nothing here runs
   a test; live replay of the 424 stays with the
   differential loop.

   Reuse: ococ has no codex live-test surface;
   nothing carried verbatim per lion criterion, no
   link to ocaml_opencode_lib.  New-write share:
   100% (helper pipe data is upstream semantics
   copied 1:1; pattern, key and head names and
   counts only, no fixture values). *)


type helper_pipe_kind =
  | Closure_open_pipe
  | Closure_close_pipe
  | Empty_closure_open_pipe
  | Empty_closure_close_pipe
  | Or_pattern_pipe
  | Logical_or_left_pipe
  | Logical_or_right_pipe

type helper_pipe_domain =
  | Doctor_helper
  | Integration_helper
  | Exec_helper
  | Support_helper

type live_helper_pipe_case = {
  hpi_file : string;
  hpi_name : string;
  hpi_line : int;
  hpi_async : bool;
  hpi_entries :
    (helper_pipe_kind * string * string * int) list;
      (* kind, parameter/left-alternative/left-hand
         head, ctx/body/alternative/rhs form, brace
         depth, in body order *)
}

let hpi file name line async_ entries =
  {
    hpi_file = file;
    hpi_name = name;
    hpi_line = line;
    hpi_async = async_;
    hpi_entries = entries;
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

let live_helper_pipe_cases =
  [

    (* cli/tests/app_server.rs *)
    hpi "cli/tests/app_server.rs" "codex_command" 14 false
      [];

    (* cli/tests/app_server_daemon/package.rs *)
    hpi "cli/tests/app_server_daemon/package.rs" "packaged_daemon_launch" 21 false
      [];

    (* cli/tests/app_server_daemon/support.rs *)
    hpi "cli/tests/app_server_daemon/support.rs" "new" 24 false
      [];
    hpi "cli/tests/app_server_daemon/support.rs" "command" 75 false
      [];
    hpi "cli/tests/app_server_daemon/support.rs" "lifecycle" 81 false
      [];
    hpi "cli/tests/app_server_daemon/support.rs" "pid" 94 false
      [(Empty_closure_open_pipe, "()", "ctx:with_context", 0);
       (Empty_closure_close_pipe, "()", "body:expr", 0)];
    hpi "cli/tests/app_server_daemon/support.rs" "drop" 104 false
      [];
    hpi "cli/tests/app_server_daemon/support.rs" "signal" 116 false
      [];
    hpi "cli/tests/app_server_daemon/support.rs" "wait_for_exit" 126 false
      [(Logical_or_left_pipe, "success", "rhs:state", 1);
       (Logical_or_right_pipe, "success", "rhs:state", 1)];

    (* cli/tests/app_server_daemon_windows.rs *)
    hpi "cli/tests/app_server_daemon_windows.rs" "drop" 56 false
      [];

    (* cli/tests/cloud_config.rs *)
    hpi "cli/tests/cloud_config.rs" "for_backend" 59 true
      [(Logical_or_left_pipe, "Some", "rhs:bootstrap_config", 0);
       (Logical_or_right_pipe, "Some", "rhs:bootstrap_config", 0)];
    hpi "cli/tests/cloud_config.rs" "new" 105 true
      [];
    hpi "cli/tests/cloud_config.rs" "command" 142 false
      [];
    hpi "cli/tests/cloud_config.rs" "output" 160 true
      [];
    hpi "cli/tests/cloud_config.rs" "assert_user_config_unchanged" 173 false
      [];
    hpi "cli/tests/cloud_config.rs" "mock_startup_bundle" 475 true
      [(Closure_open_pipe, "contents", "ctx:let", 0);
       (Closure_close_pipe, "contents", "body:block+typed", 0)];
    hpi "cli/tests/cloud_config.rs" "successful_json" 535 true
      [];
    hpi "cli/tests/cloud_config.rs" "check_registration" 764 true
      [(Closure_open_pipe, "request", "ctx:map", 0);
       (Closure_close_pipe, "request", "body:expr", 0)];

    (* cli/tests/common/remote_exec.rs *)
    hpi "cli/tests/common/remote_exec.rs" "start" 38 true
      [];
    hpi "cli/tests/common/remote_exec.rs" "caller_command" 109 false
      [];

    (* cli/tests/daemon_startup.rs *)
    hpi "cli/tests/daemon_startup.rs" "check_terminal_resume_procfs" 16 false
      [(Closure_open_pipe, "byte", "ctx:split", 1);
       (Closure_close_pipe, "byte", "body:expr", 1);
       (Closure_open_pipe, "entry", "ctx:any", 1);
       (Closure_close_pipe, "entry", "body:expr", 1)];
    hpi "cli/tests/daemon_startup.rs" "daemon_startup" 241 true
      [(Or_pattern_pipe, "string", "matches:string", 0);
       (Or_pattern_pipe, "string", "matches:string", 0);
       (Or_pattern_pipe, "string", "matches:string", 0);
       (Logical_or_left_pipe, "matches", "rhs:paren", 0);
       (Logical_or_right_pipe, "matches", "rhs:paren", 0);
       (Or_pattern_pipe, "string", "matches:string", 0);
       (Logical_or_left_pipe, "literal", "rhs:disabling", 0);
       (Logical_or_right_pipe, "literal", "rhs:disabling", 0);
       (Or_pattern_pipe, "string", "matches:string", 0);
       (Closure_open_pipe, "key+_", "ctx:retain", 1);
       (Closure_close_pipe, "key+_", "body:block", 1);
       (Or_pattern_pipe, "string", "matches:string", 2);
       (Or_pattern_pipe, "string", "matches:string", 2);
       (Or_pattern_pipe, "string", "matches:string", 0);
       (Or_pattern_pipe, "string", "matches:string", 0);
       (Or_pattern_pipe, "string", "matches:string", 0);
       (Or_pattern_pipe, "string", "matches:string", 0);
       (Or_pattern_pipe, "string", "matches:string", 0);
       (Or_pattern_pipe, "string", "matches:string", 0);
       (Or_pattern_pipe, "string", "matches:string", 0);
       (Or_pattern_pipe, "string", "matches:string", 0);
       (Logical_or_left_pipe, "matches", "rhs:mismatch", 0);
       (Logical_or_right_pipe, "matches", "rhs:mismatch", 0);
       (Logical_or_left_pipe, "mismatch", "rhs:custom_oss", 0);
       (Logical_or_right_pipe, "mismatch", "rhs:custom_oss", 0);
       (Logical_or_left_pipe, "custom_oss", "rhs:trust_restart", 0);
       (Logical_or_right_pipe, "custom_oss", "rhs:trust_restart", 0);
       (Closure_open_pipe, "_", "ctx:or_else", 1);
       (Closure_close_pipe, "_", "body:expr", 1);
       (Or_pattern_pipe, "string", "matches:string", 1);
       (Or_pattern_pipe, "string", "matches:string", 1);
       (Logical_or_left_pipe, "matches", "rhs:command", 1);
       (Logical_or_right_pipe, "matches", "rhs:command", 1);
       (Logical_or_left_pipe, "literal", "rhs:paren", 1);
       (Logical_or_right_pipe, "literal", "rhs:paren", 1);
       (Or_pattern_pipe, "string", "matches:string", 1);
       (Logical_or_left_pipe, "elevated_launch", "rhs:command", 1);
       (Logical_or_right_pipe, "elevated_launch", "rhs:command", 1);
       (Or_pattern_pipe, "string", "match_arm:string", 3);
       (Or_pattern_pipe, "string", "match_arm:string", 3);
       (Closure_open_pipe, "(ready,_)", "ctx:is_some_and", 4);
       (Closure_close_pipe, "(ready,_)", "body:expr", 4);
       (Closure_open_pipe, "end", "ctx:is_none_or", 3);
       (Closure_close_pipe, "end", "body:expr", 3);
       (Closure_open_pipe, "c", "ctx:filter", 3);
       (Closure_close_pipe, "c", "body:expr", 3);
       (Logical_or_left_pipe, "literal", "rhs:input+deref", 4);
       (Logical_or_right_pipe, "literal", "rhs:input+deref", 4);
       (Closure_open_pipe, "part", "ctx:any", 4);
       (Closure_close_pipe, "part", "body:block", 4);
       (Logical_or_left_pipe, "literal", "rhs:input+deref", 5);
       (Logical_or_right_pipe, "literal", "rhs:input+deref", 5);
       (Closure_open_pipe, "pid", "ctx:is_ok_and", 5);
       (Closure_close_pipe, "pid", "body:expr", 5);
       (Logical_or_left_pipe, "is_ok_and", "rhs:text", 5);
       (Logical_or_right_pipe, "is_ok_and", "rhs:text", 5);
       (Or_pattern_pipe, "string", "matches:string", 4);
       (Or_pattern_pipe, "string", "matches:string", 4);
       (Closure_open_pipe, "(before,_)", "ctx:is_some_and", 5);
       (Closure_close_pipe, "(before,_)", "body:expr", 5);
       (Closure_open_pipe, "s", "ctx:find", 5);
       (Closure_close_pipe, "s", "body:expr", 5);
       (Closure_open_pipe, "arg", "ctx:map", 5);
       (Closure_close_pipe, "arg", "body:expr", 5);
       (Closure_open_pipe, "line", "ctx:find", 6);
       (Closure_close_pipe, "line", "body:expr", 6);
       (Or_pattern_pipe, "string", "matches:string", 1);
       (Or_pattern_pipe, "string", "matches:string", 1);
       (Or_pattern_pipe, "string", "matches:string", 1);
       (Or_pattern_pipe, "string", "matches:string", 1);
       (Empty_closure_open_pipe, "()", "ctx:with_context", 1);
       (Empty_closure_close_pipe, "()", "body:expr", 1);
       (Closure_open_pipe, "(ready,_)", "ctx:map_or", 1);
       (Closure_close_pipe, "(ready,_)", "body:expr", 1);
       (Closure_open_pipe, "text", "ctx:any", 1);
       (Closure_close_pipe, "text", "body:expr", 1);
       (Or_pattern_pipe, "Live", "match_arm:Indexed", 2);
       (Closure_open_pipe, "tool", "ctx:find", 2);
       (Closure_close_pipe, "tool", "body:expr", 2);
       (Closure_open_pipe, "tool", "ctx:map", 2);
       (Closure_close_pipe, "tool", "body:expr", 2)];

    (* cli/tests/debug_clear_memories.rs *)
    hpi "cli/tests/debug_clear_memories.rs" "codex_command" 9 false
      [];

    (* cli/tests/debug_models.rs *)
    hpi "cli/tests/debug_models.rs" "codex_command" 6 false
      [];

    (* cli/tests/doctor_enterprise_network.rs *)
    hpi "cli/tests/doctor_enterprise_network.rs" "local_provider" 24 true
      [];
    hpi "cli/tests/doctor_enterprise_network.rs" "local_command" 46 false
      [];
    hpi "cli/tests/doctor_enterprise_network.rs" "doctor_report" 454 false
      [];

    (* cli/tests/doctor_path_safety.rs *)
    hpi "cli/tests/doctor_path_safety.rs" "new" 36 false
      [];
    hpi "cli/tests/doctor_path_safety.rs" "command" 118 false
      [];

    (* cli/tests/exec_server.rs *)
    hpi "cli/tests/exec_server.rs" "codex_command" 64 false
      [];
    hpi "cli/tests/exec_server.rs" "assert_pat_registry_reload" 219 true
      [(Or_pattern_pipe, "Logout", "matches:Unchanged", 0);
       (Or_pattern_pipe, "Rotate", "match_arm:UnavailableReplacement", 2);
       (Or_pattern_pipe, "UnavailableReplacement", "match_arm:SlowReplacement", 2);
       (Or_pattern_pipe, "Logout", "match_arm:Unchanged", 2);
       (Or_pattern_pipe, "Rotate", "match_arm:Unchanged", 1);
       (Or_pattern_pipe, "Unchanged", "match_arm:UnavailableReplacement", 1);
       (Or_pattern_pipe, "UnavailableReplacement", "match_arm:SlowReplacement", 1);
       (Or_pattern_pipe, "SwitchAccount", "match_arm:Logout", 1);
       (Closure_open_pipe, "_", "ctx:respond_with+move", 0);
       (Closure_close_pipe, "_", "body:block+typed", 0);
       (Or_pattern_pipe, "Rotate", "match_arm:SwitchAccount", 2);
       (Or_pattern_pipe, "SwitchAccount", "match_arm:UnavailableReplacement", 2);
       (Or_pattern_pipe, "UnavailableReplacement", "match_arm:SlowReplacement", 2);
       (Closure_open_pipe, "requests", "ctx:map", 0);
       (Closure_close_pipe, "requests", "body:expr", 0)];
    hpi "cli/tests/exec_server.rs" "accept_parent_lifetime_websocket" 1041 true
      [];
    hpi "cli/tests/exec_server.rs" "registered_parent_lifetime_executor_public_key" 1054 true
      [(Closure_open_pipe, "request", "ctx:find", 0);
       (Closure_close_pipe, "request", "body:expr", 0)];
    hpi "cli/tests/exec_server.rs" "proxy_parent_lifetime_relay" 1069 true
      [];
    hpi "cli/tests/exec_server.rs" "send_json_line" 1241 true
      [];
    hpi "cli/tests/exec_server.rs" "wait_for_response" 1300 true
      [];
    hpi "cli/tests/exec_server.rs" "assert_metric_point" 1320 false
      [(Closure_open_pipe, "payload", "ctx:flat_map", 0);
       (Closure_close_pipe, "payload", "body:expr", 0);
       (Closure_open_pipe, "resource", "ctx:flat_map", 0);
       (Closure_close_pipe, "resource", "body:expr", 0);
       (Closure_open_pipe, "scope", "ctx:flat_map", 0);
       (Closure_close_pipe, "scope", "body:expr", 0);
       (Closure_open_pipe, "metric", "ctx:filter", 0);
       (Closure_close_pipe, "metric", "body:expr", 0);
       (Closure_open_pipe, "metric", "ctx:flat_map", 0);
       (Closure_close_pipe, "metric", "body:block", 0);
       (Closure_open_pipe, "kind", "ctx:find_map", 1);
       (Closure_close_pipe, "kind", "body:expr", 1);
       (Closure_open_pipe, "point", "ctx:any", 0);
       (Closure_close_pipe, "point", "body:block", 0);
       (Closure_open_pipe, "(expected_key,expected_value)", "ctx:all", 1);
       (Closure_close_pipe, "(expected_key,expected_value)", "body:block", 1);
       (Closure_open_pipe, "actual", "ctx:any", 2);
       (Closure_close_pipe, "actual", "body:block", 2);
       (Empty_closure_open_pipe, "()", "ctx:or_else", 1);
       (Empty_closure_close_pipe, "()", "body:expr", 1);
       (Closure_open_pipe, "expected", "ctx:is_none_or", 1);
       (Closure_close_pipe, "expected", "body:expr", 1)];

    (* cli/tests/features.rs *)
    hpi "cli/tests/features.rs" "codex_command" 22 false
      [];

    (* cli/tests/login.rs *)
    hpi "cli/tests/login.rs" "codex_command" 33 false
      [];
    hpi "cli/tests/login.rs" "workload_identity_command" 39 false
      [];
    hpi "cli/tests/login.rs" "write_file_auth_config" 51 false
      [];
    hpi "cli/tests/login.rs" "read_auth_json" 59 false
      [];

    (* cli/tests/marketplace_add.rs *)
    hpi "cli/tests/marketplace_add.rs" "codex_command" 11 false
      [];
    hpi "cli/tests/marketplace_add.rs" "write_marketplace_source" 17 false
      [];

    (* cli/tests/marketplace_remove.rs *)
    hpi "cli/tests/marketplace_remove.rs" "codex_command" 12 false
      [];
    hpi "cli/tests/marketplace_remove.rs" "configured_marketplace_update" 18 false
      [];
    hpi "cli/tests/marketplace_remove.rs" "write_installed_marketplace" 27 false
      [];

    (* cli/tests/marketplace_upgrade.rs *)
    hpi "cli/tests/marketplace_upgrade.rs" "codex_command" 10 false
      [];

    (* cli/tests/mcp_add_remove.rs *)
    hpi "cli/tests/mcp_add_remove.rs" "codex_command" 17 false
      [];

    (* cli/tests/mcp_list.rs *)
    hpi "cli/tests/mcp_list.rs" "codex_command" 32 false
      [];
    hpi "cli/tests/mcp_list.rs" "configure_http_oauth_server" 38 true
      [];

    (* cli/tests/mcp_login.rs *)
    hpi "cli/tests/mcp_login.rs" "new" 41 true
      [];
    hpi "cli/tests/mcp_login.rs" "with_scopes" 45 true
      [(Closure_open_pipe, "secret", "ctx:map", 0);
       (Closure_close_pipe, "secret", "body:expr", 0)];
    hpi "cli/tests/mcp_login.rs" "mount_oauth" 75 true
      [(Closure_open_pipe, "request", "ctx:and+move", 0);
       (Closure_close_pipe, "request", "body:block+typed", 0)];
    hpi "cli/tests/mcp_login.rs" "mount_resource_metadata" 112 true
      [];
    hpi "cli/tests/mcp_login.rs" "start" 136 true
      [];
    hpi "cli/tests/mcp_login.rs" "read_authorization_url" 173 true
      [];
    hpi "cli/tests/mcp_login.rs" "callback" 201 false
      [];
    hpi "cli/tests/mcp_login.rs" "finish" 212 true
      [];
    hpi "cli/tests/mcp_login.rs" "assert_no_browser_exchanges_pasted_callback_and_saves_credentials" 332 true
      [(Closure_open_pipe, "r", "ctx:filter", 0);
       (Closure_close_pipe, "r", "body:expr", 0)];

    (* cli/tests/plugin_cli.rs *)
    hpi "cli/tests/plugin_cli.rs" "marketplace_list_row" 38 false
      [];
    hpi "cli/tests/plugin_cli.rs" "codex_command" 46 false
      [];
    hpi "cli/tests/plugin_cli.rs" "codex_command_in" 53 false
      [];
    hpi "cli/tests/plugin_cli.rs" "configured_local_marketplace" 59 false
      [];
    hpi "cli/tests/plugin_cli.rs" "write_plugins_enabled_config" 68 false
      [];
    hpi "cli/tests/plugin_cli.rs" "write_marketplace_source_with_manifest" 78 false
      [];
    hpi "cli/tests/plugin_cli.rs" "write_marketplace_source" 99 false
      [];
    hpi "cli/tests/plugin_cli.rs" "write_marketplace_source_with_explicit_empty_products" 117 false
      [];
    hpi "cli/tests/plugin_cli.rs" "setup_local_marketplace" 138 false
      [];
    hpi "cli/tests/plugin_cli.rs" "setup_unconfigured_local_marketplace" 152 false
      [];
    hpi "cli/tests/plugin_cli.rs" "setup_local_marketplace_with_explicit_empty_products" 160 false
      [];
    hpi "cli/tests/plugin_cli.rs" "setup_configured_marketplace_without_manifest" 174 false
      [];
    hpi "cli/tests/plugin_cli.rs" "setup_configured_marketplace_with_malformed_manifest" 187 false
      [];
    hpi "cli/tests/plugin_cli.rs" "setup_local_marketplace_with_implicit_system_roots" 209 false
      [];
    hpi "cli/tests/plugin_cli.rs" "setup_custom_marketplace_under_implicit_system_root" 244 false
      [];
    hpi "cli/tests/plugin_cli.rs" "remove_installed_plugin_config" 264 false
      [];
    hpi "cli/tests/plugin_cli.rs" "setup_configured_local_marketplace_with_missing_source" 288 false
      [];
    hpi "cli/tests/plugin_cli.rs" "setup_configured_local_marketplace_with_invalid_name" 302 false
      [];
    hpi "cli/tests/plugin_cli.rs" "assert_configured_marketplace_snapshot_failure" 317 false
      [];
    hpi "cli/tests/plugin_cli.rs" "assert_marketplace_failure" 332 false
      [];
    hpi "cli/tests/plugin_cli.rs" "assert_plugin_list_succeeds_when_stdout_closes_early" 654 true
      [(Closure_open_pipe, "index", "ctx:map", 0);
       (Closure_close_pipe, "index", "body:block", 0)];
    hpi "cli/tests/plugin_cli.rs" "sample_remote_plugin_bundle" 1194 false
      [];
    hpi "cli/tests/plugin_cli.rs" "new" 1222 true
      [];
    hpi "cli/tests/plugin_cli.rs" "write_local_curated_marketplace" 1262 false
      [];
    hpi "cli/tests/plugin_cli.rs" "run" 1295 true
      [];
    hpi "cli/tests/plugin_cli.rs" "success" 1309 true
      [];
    hpi "cli/tests/plugin_cli.rs" "expected_remote_installation" 1320 false
      [];

    (* cli/tests/queue.rs *)
    hpi "cli/tests/queue.rs" "socket_test_home" 31 false
      [];
    hpi "cli/tests/queue.rs" "respond_to_queue_request" 40 true
      [(Or_pattern_pipe, "Success", "match_arm:ResumeRejected", 1)];
    hpi "cli/tests/queue.rs" "run_remote_queue_command" 225 true
      [(Empty_closure_open_pipe, "()", "ctx:with_context", 0);
       (Empty_closure_close_pipe, "()", "body:expr", 0)];
    hpi "cli/tests/queue.rs" "wait_for_socket" 273 true
      [];
    hpi "cli/tests/queue.rs" "assert_queue_rejects_daemon_bypass" 991 true
      [];

    (* cli/tests/rollout_trace.rs *)
    hpi "cli/tests/rollout_trace.rs" "reduce_with_recording_binary" 333 true
      [];

    (* cli/tests/sandbox_cloud_config.rs *)
    hpi "cli/tests/sandbox_cloud_config.rs" "run_cloud_sandbox" 253 true
      [(Closure_open_pipe, "cmd", "ctx:run_cloud_sandbox_command", 0);
       (Closure_close_pipe, "cmd", "body:block", 0)];
    hpi "cli/tests/sandbox_cloud_config.rs" "run_cloud_sandbox_command" 271 true
      [(Logical_or_left_pipe, "Some", "rhs:bootstrap_config", 0);
       (Logical_or_right_pipe, "Some", "rhs:bootstrap_config", 0);
       (Closure_open_pipe, "request", "ctx:map", 0);
       (Closure_close_pipe, "request", "body:expr", 0);
       (Logical_or_left_pipe, "paren", "rhs:paren", 0);
       (Logical_or_right_pipe, "paren", "rhs:paren", 0);
       (Logical_or_left_pipe, "success", "rhs:nested_sandbox_unavailable", 0);
       (Logical_or_right_pipe, "success", "rhs:nested_sandbox_unavailable", 0)];

    (* cli/tests/sandbox_network_proxy.rs *)
    hpi "cli/tests/sandbox_network_proxy.rs" "sandbox_unavailable" 18 false
      [(Logical_or_left_pipe, "contains", "rhs:stderr", 0);
       (Logical_or_right_pipe, "contains", "rhs:stderr", 0)];

    (* cli/tests/sandbox_tty.rs *)
    hpi "cli/tests/sandbox_tty.rs" "run_probe" 93 true
      [];

    (* cli/tests/shared_sandbox_launcher.rs *)
    hpi "cli/tests/shared_sandbox_launcher.rs" "sandbox_available" 29 false
      [];
    hpi "cli/tests/shared_sandbox_launcher.rs" "sandbox_available" 46 false
      [(Logical_or_left_pipe, "contains", "rhs:stderr", 0);
       (Logical_or_right_pipe, "contains", "rhs:stderr", 0)];
    hpi "cli/tests/shared_sandbox_launcher.rs" "spawn_launcher" 95 false
      [];
    hpi "cli/tests/shared_sandbox_launcher.rs" "start_launcher" 111 true
      [];
    hpi "cli/tests/shared_sandbox_launcher.rs" "next_event" 120 true
      [];
    hpi "cli/tests/shared_sandbox_launcher.rs" "stop_launcher" 160 true
      [];

    (* cli/tests/update.rs *)
    hpi "cli/tests/update.rs" "codex_command" 6 false
      [];

    (* cli/tests/worktree.rs *)
    hpi "cli/tests/worktree.rs" "git" 20 false
      [];
    hpi "cli/tests/worktree.rs" "feed" 44 false
      [];
    hpi "cli/tests/worktree.rs" "rejected_start" 77 true
      [(Empty_closure_open_pipe, "()", "ctx:with_context", 0);
       (Empty_closure_close_pipe, "()", "body:expr", 0)];
    hpi "cli/tests/worktree.rs" "worktree_start_and_fork" 151 true
      [(Closure_open_pipe, "_", "ctx:or_else", 1);
       (Closure_close_pipe, "_", "body:expr", 1);
       (Closure_open_pipe, "request", "ctx:respond_with+move", 1);
       (Closure_close_pipe, "request", "body:block+typed", 1);
       (Closure_open_pipe, "request", "ctx:respond_with+move", 1);
       (Closure_close_pipe, "request", "body:block+typed", 1);
       (Empty_closure_open_pipe, "()", "ctx:iife", 2);
       (Empty_closure_close_pipe, "()", "body:block", 2);
       (Closure_open_pipe, "line", "ctx:filter_map", 3);
       (Closure_close_pipe, "line", "body:expr", 3);
       (Closure_open_pipe, "path", "ctx:find", 3);
       (Closure_close_pipe, "path", "body:block", 3);
       (Logical_or_left_pipe, "is_empty", "rhs:explicit_cd", 1);
       (Logical_or_right_pipe, "is_empty", "rhs:explicit_cd", 1);
       (Closure_open_pipe, "input", "ctx:is_some_and", 5);
       (Closure_close_pipe, "input", "body:block", 5);
       (Closure_open_pipe, "item", "ctx:any", 6);
       (Closure_close_pipe, "item", "body:block", 6);
       (Closure_open_pipe, "content", "ctx:is_some_and", 7);
       (Closure_close_pipe, "content", "body:block", 7);
       (Closure_open_pipe, "part", "ctx:any", 8);
       (Closure_close_pipe, "part", "body:expr", 8);
       (Closure_open_pipe, "result", "ctx:is_ok_and", 2);
       (Closure_close_pipe, "result", "body:expr", 2);
       (Empty_closure_open_pipe, "()", "ctx:with_context", 2);
       (Empty_closure_close_pipe, "()", "body:expr", 2);
       (Closure_open_pipe, "resource", "ctx:flat_map", 7);
       (Closure_close_pipe, "resource", "body:expr", 7);
       (Closure_open_pipe, "scope", "ctx:flat_map", 7);
       (Closure_close_pipe, "scope", "body:expr", 7);
       (Closure_open_pipe, "metric", "ctx:filter", 7);
       (Closure_close_pipe, "metric", "body:expr", 7);
       (Closure_open_pipe, "metric", "ctx:flat_map", 7);
       (Closure_close_pipe, "metric", "body:expr", 7);
       (Closure_open_pipe, "point", "ctx:any", 7);
       (Closure_close_pipe, "point", "body:expr", 7);
       (Closure_open_pipe, "attribute", "ctx:any", 7);
       (Closure_close_pipe, "attribute", "body:expr", 7);
       (Empty_closure_open_pipe, "()", "ctx:with_context", 3);
       (Empty_closure_close_pipe, "()", "body:expr", 3);
       (Closure_open_pipe, "result", "ctx:map", 1);
       (Closure_close_pipe, "result", "body:expr", 1);
       (Closure_open_pipe, "_", "ctx:map", 1);
       (Closure_close_pipe, "_", "body:expr", 1);
       (Logical_or_left_pipe, "matches", "rhs:renamed", 1);
       (Logical_or_right_pipe, "matches", "rhs:renamed", 1);
       (Empty_closure_open_pipe, "()", "ctx:with_context", 4);
       (Empty_closure_close_pipe, "()", "body:expr", 4);
       (Closure_open_pipe, "request", "ctx:filter", 1);
       (Closure_close_pipe, "request", "body:expr", 1);
       (Closure_open_pipe, "request", "ctx:map", 1);
       (Closure_close_pipe, "request", "body:expr", 1);
       (Closure_open_pipe, "payload", "ctx:flat_map", 2);
       (Closure_close_pipe, "payload", "body:expr", 2);
       (Closure_open_pipe, "resource", "ctx:flat_map", 2);
       (Closure_close_pipe, "resource", "body:expr", 2);
       (Closure_open_pipe, "scope", "ctx:flat_map", 2);
       (Closure_close_pipe, "scope", "body:expr", 2);
       (Closure_open_pipe, "metric", "ctx:find", 3);
       (Closure_close_pipe, "metric", "body:expr", 3);
       (Closure_open_pipe, "metric", "ctx:filter", 2);
       (Closure_close_pipe, "metric", "body:expr", 2);
       (Closure_open_pipe, "metric", "ctx:flat_map", 2);
       (Closure_close_pipe, "metric", "body:expr", 2);
       (Closure_open_pipe, "attribute", "ctx:map", 2);
       (Closure_close_pipe, "attribute", "body:block", 2);
       (Closure_open_pipe, "metric", "ctx:filter", 2);
       (Closure_close_pipe, "metric", "body:expr", 2);
       (Closure_open_pipe, "metric", "ctx:flat_map", 2);
       (Closure_close_pipe, "metric", "body:expr", 2);
       (Closure_open_pipe, "attribute", "ctx:map", 3);
       (Closure_close_pipe, "attribute", "body:block", 3);
       (Empty_closure_open_pipe, "()", "ctx:with_context", 1);
       (Empty_closure_close_pipe, "()", "body:block", 1);
       (Empty_closure_open_pipe, "()", "ctx:with_context", 1);
       (Empty_closure_close_pipe, "()", "body:block", 1);
       (Empty_closure_open_pipe, "()", "ctx:with_context", 1);
       (Empty_closure_close_pipe, "()", "body:block", 1);
       (Closure_open_pipe, "item", "ctx:filter_map", 1);
       (Closure_close_pipe, "item", "body:expr", 1);
       (Closure_open_pipe, "part", "ctx:filter_map", 1);
       (Closure_close_pipe, "part", "body:expr", 1);
       (Closure_open_pipe, "tool", "ctx:find", 1);
       (Closure_close_pipe, "tool", "body:expr", 1);
       (Closure_open_pipe, "tool", "ctx:map", 1);
       (Closure_close_pipe, "tool", "body:expr", 1);
       (Closure_open_pipe, "request", "ctx:any", 2);
       (Closure_close_pipe, "request", "body:expr", 2);
       (Closure_open_pipe, "r", "ctx:map", 2);
       (Closure_close_pipe, "r", "body:expr", 2);
       (Closure_open_pipe, "line", "ctx:filter_map", 2);
       (Closure_close_pipe, "line", "body:expr", 2);
       (Closure_open_pipe, "path", "ctx:find", 2);
       (Closure_close_pipe, "path", "body:block", 2);
       (Closure_open_pipe, "line", "ctx:any", 3);
       (Closure_close_pipe, "line", "body:expr", 3);
       (Closure_open_pipe, "line", "ctx:filter_map", 0);
       (Closure_close_pipe, "line", "body:expr", 0);
       (Closure_open_pipe, "path", "ctx:find", 0);
       (Closure_close_pipe, "path", "body:block", 0);
       (Closure_open_pipe, "line", "ctx:any", 1);
       (Closure_close_pipe, "line", "body:expr", 1)];
    hpi "cli/tests/worktree.rs" "drop" 279 false
      [];

    (* exec/tests/event_processor_with_json_output.rs *)
    hpi "exec/tests/event_processor_with_json_output.rs" "final_answer_events" 1596 false
      [];
    hpi "exec/tests/event_processor_with_json_output.rs" "check_streamed_final_message" 1831 false
      [];

    (* exec/tests/suite/approval_policy.rs *)
    hpi "exec/tests/suite/approval_policy.rs" "run_exec_with_config" 7 true
      [];
    hpi "exec/tests/suite/approval_policy.rs" "run_exec_with_auto_review_config" 34 true
      [];

    (* exec/tests/suite/completion_backfill_tests.rs *)
    hpi "exec/tests/suite/completion_backfill_tests.rs" "body_contains" 17 false
      [(Closure_open_pipe, "body", "ctx:is_ok_and", 0);
       (Closure_close_pipe, "body", "body:expr", 0)];

    (* exec/tests/suite/daybreak.rs *)
    hpi "exec/tests/suite/daybreak.rs" "started_thread" 9 false
      [(Closure_open_pipe, "line", "ctx:filter_map", 0);
       (Closure_close_pipe, "line", "body:expr", 0);
       (Closure_open_pipe, "event", "ctx:find", 0);
       (Closure_close_pipe, "event", "body:expr", 0);
       (Closure_open_pipe, "event", "ctx:and_then", 0);
       (Closure_close_pipe, "event", "body:expr", 0)];
    hpi "exec/tests/suite/daybreak.rs" "configured_daybreak_exec" 225 true
      [];

    (* exec/tests/suite/ephemeral.rs *)
    hpi "exec/tests/suite/ephemeral.rs" "exec_sse_response" 10 false
      [];
    hpi "exec/tests/suite/ephemeral.rs" "session_rollout_count" 18 false
      [(Closure_open_pipe, "entry", "ctx:filter", 0);
       (Closure_close_pipe, "entry", "body:expr", 0);
       (Closure_open_pipe, "entry", "ctx:filter", 0);
       (Closure_close_pipe, "entry", "body:expr", 0)];

    (* exec/tests/suite/resume.rs *)
    hpi "exec/tests/suite/resume.rs" "find_session_file_containing_marker" 20 false
      [(Closure_open_pipe, "t", "ctx:and_then", 2);
       (Closure_close_pipe, "t", "body:expr", 2);
       (Closure_open_pipe, "t", "ctx:and_then", 2);
       (Closure_close_pipe, "t", "body:expr", 2)];
    hpi "exec/tests/suite/resume.rs" "extract_conversation_id" 68 false
      [(Closure_open_pipe, "p", "ctx:and_then", 0);
       (Closure_close_pipe, "p", "body:expr", 0);
       (Closure_open_pipe, "v", "ctx:and_then", 0);
       (Closure_close_pipe, "v", "body:expr", 0)];
    hpi "exec/tests/suite/resume.rs" "last_user_image_count" 80 false
      [(Closure_open_pipe, "t", "ctx:and_then", 1);
       (Closure_close_pipe, "t", "body:expr", 1);
       (Closure_open_pipe, "t", "ctx:and_then", 1);
       (Closure_close_pipe, "t", "body:expr", 1);
       (Closure_open_pipe, "r", "ctx:and_then", 1);
       (Closure_close_pipe, "r", "body:expr", 1);
       (Closure_open_pipe, "v", "ctx:and_then", 1);
       (Closure_close_pipe, "v", "body:expr", 1);
       (Closure_open_pipe, "entry", "ctx:filter", 1);
       (Closure_close_pipe, "entry", "body:expr", 1);
       (Closure_open_pipe, "t", "ctx:and_then", 1);
       (Closure_close_pipe, "t", "body:expr", 1)];
    hpi "exec/tests/suite/resume.rs" "exec_sse_response" 113 false
      [];
    hpi "exec/tests/suite/resume.rs" "mount_exec_responses" 123 true
      [];

    (* exec/tests/suite/sandbox.rs *)
    hpi "exec/tests/suite/sandbox.rs" "spawn_command_under_sandbox" 15 true
      [(Closure_open_pipe, "err", "ctx:map_err", 0);
       (Closure_close_pipe, "err", "body:expr", 0);
       (Closure_open_pipe, "err", "ctx:map_err", 0);
       (Closure_close_pipe, "err", "body:expr", 0);
       (Empty_closure_open_pipe, "()", "ctx:ok_or_else", 0);
       (Empty_closure_close_pipe, "()", "body:expr", 0);
       (Closure_open_pipe, "err", "ctx:map_err", 0);
       (Closure_close_pipe, "err", "body:expr", 0)];
    hpi "exec/tests/suite/sandbox.rs" "linux_sandbox_test_env" 101 true
      [];
    hpi "exec/tests/suite/sandbox.rs" "can_apply_linux_sandbox_policy" 124 true
      [(Closure_open_pipe, "status", "ctx:map", 0);
       (Closure_close_pipe, "status", "body:expr", 0)];
    hpi "exec/tests/suite/sandbox.rs" "unix_sock_body" 419 false
      [];
    hpi "exec/tests/suite/sandbox.rs" "run_code_under_sandbox" 505 true
      [(Closure_open_pipe, "a", "ctx:any", 1);
       (Closure_close_pipe, "a", "body:expr", 1)];

    (* exec/tests/suite/seatbelt.rs *)
    hpi "exec/tests/suite/seatbelt.rs" "workspace_fixture" 122 false
      [];
    hpi "exec/tests/suite/seatbelt.rs" "permission_profile" 133 false
      [(Closure_open_pipe, "(path,access)", "ctx:map", 0);
       (Closure_close_pipe, "(path,access)", "body:expr", 0)];
    hpi "exec/tests/suite/seatbelt.rs" "denied_glob_profile" 154 false
      [];
    hpi "exec/tests/suite/seatbelt.rs" "run_sandboxed_command" 164 true
      [];
    hpi "exec/tests/suite/seatbelt.rs" "run_path_command" 184 true
      [];
    hpi "exec/tests/suite/seatbelt.rs" "assert_denied_read" 198 true
      [];
    hpi "exec/tests/suite/seatbelt.rs" "assert_file_contents" 212 false
      [];
    hpi "exec/tests/suite/seatbelt.rs" "run_shell_command" 216 true
      [];
    hpi "exec/tests/suite/seatbelt.rs" "run_after_policy_applied" 236 true
      [];

    (* exec/tests/suite/server_error_exit.rs *)
    hpi "exec/tests/suite/server_error_exit.rs" "command" 33 false
      [(Closure_open_pipe, "(k,v)", "ctx:filter_map", 0);
       (Closure_close_pipe, "(k,v)", "body:expr", 0);
       (Closure_open_pipe, "v", "ctx:map", 0);
       (Closure_close_pipe, "v", "body:expr", 0)];
    hpi "exec/tests/suite/server_error_exit.rs" "check_sigterm_cleanup" 102 true
      [];

    (* exec/tests/suite/worktree.rs *)
    hpi "exec/tests/suite/worktree.rs" "git" 24 false
      [];
    hpi "exec/tests/suite/worktree.rs" "started_thread" 43 false
      [(Closure_open_pipe, "event", "ctx:find", 0);
       (Closure_close_pipe, "event", "body:expr", 0);
       (Closure_open_pipe, "event", "ctx:and_then", 0);
       (Closure_close_pipe, "event", "body:expr", 0)];
  ]

let live_helper_pipe_case_count =
  List.length live_helper_pipe_cases

let key file name line =
  file ^ "\t" ^ name ^ "\t" ^ string_of_int line

let row_keys =
  List.sort String.compare
    (List.map
       (fun c -> key c.hpi_file c.hpi_name c.hpi_line)
       live_helper_pipe_cases)

let all_entries =
  List.concat_map (fun c -> c.hpi_entries)
    live_helper_pipe_cases

let kind_count kind =
  List.length
    (List.filter (fun (k, _, _, _) -> k = kind)
       all_entries)

let kind_cases kind =
  List.length
    (List.filter
       (fun c ->
         List.exists (fun (k, _, _, _) -> k = kind)
           c.hpi_entries)
       live_helper_pipe_cases)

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

let distinct strings =
  List.length (List.sort_uniq String.compare strings)

let domain_entries domain =
  List.fold_left
    (fun acc c ->
      acc
      + if domain_of_file c.hpi_file = domain then
          List.length c.hpi_entries
        else 0)
    0 live_helper_pipe_cases

let domain_kind_count domain kind =
  List.fold_left
    (fun acc c ->
      acc
      + if domain_of_file c.hpi_file = domain then
          List.length
            (List.filter
               (fun (k, _, _, _) -> k = kind)
               c.hpi_entries)
        else 0)
    0 live_helper_pipe_cases

let domain_rows domain =
  List.length
    (List.filter
       (fun c -> domain_of_file c.hpi_file = domain)
       live_helper_pipe_cases)

let domain_cases_with_entries domain =
  List.length
    (List.filter
       (fun c ->
         domain_of_file c.hpi_file = domain
         && c.hpi_entries <> [])
       live_helper_pipe_cases)

let cases_with_kind_count n =
  List.length
    (List.filter
       (fun c ->
         List.length
           (List.sort_uniq compare
              (List.map (fun (k, _, _, _) -> k)
                 c.hpi_entries))
         = n)
       live_helper_pipe_cases)

let entries_of_async async_ =
  List.fold_left
    (fun acc c ->
      acc
      + if c.hpi_async = async_ then
          List.length c.hpi_entries
        else 0)
    0 live_helper_pipe_cases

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
              c.hpi_entries)))
    0 live_helper_pipe_cases

let depth_count n =
  List.length
    (List.filter (fun (_, _, _, d) -> d = n)
       all_entries)

let live_helper_pipe_goldens_check () =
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
  let round59_keys =
    List.sort String.compare
      (List.map
         (fun c ->
           let open
             Codex_cli_live_test_helper_equals_surface
           in
           key c.heq_file c.heq_name c.heq_line)
         Codex_cli_live_test_helper_equals_surface
         .live_helper_equals_cases)
  in
  [
    ( "141 helper rows, set equals round-20 Helper_fn \
       registry and round-59 rows",
      live_helper_pipe_case_count = 141
      && row_keys = registry_keys
      && row_keys = round59_keys );
    ( "row order and async flags agree with round 59, \
       55 async",
      List.length
        (List.filter (fun c -> c.hpi_async)
           live_helper_pipe_cases)
      = 55
      && List.for_all2
           (fun c d ->
             let open
               Codex_cli_live_test_helper_equals_surface
             in
             c.hpi_file = d.heq_file
             && c.hpi_name = d.heq_name
             && c.hpi_line = d.heq_line
             && c.hpi_async = d.heq_async)
           live_helper_pipe_cases
           Codex_cli_live_test_helper_equals_surface
           .live_helper_equals_cases );
    ( "317 entries in 34 helpers, 107 spelling none",
      List.length all_entries = 317
      && List.length
           (List.filter
              (fun c -> c.hpi_entries <> [])
              live_helper_pipe_cases)
         = 34 );
    ( "async 241 against sync 76 entries, 19 async \
       and 15 sync helpers carrying",
      entries_of_async true = 241
      && entries_of_async false = 76
      && List.length
           (List.filter
              (fun c -> c.hpi_async && c.hpi_entries <> [])
              live_helper_pipe_cases)
         = 19
      && List.length
           (List.filter
              (fun c ->
                (not c.hpi_async) && c.hpi_entries <> [])
              live_helper_pipe_cases)
         = 15 );
    ( "259 integration, 54 exec, 4 support, 0 doctor \
       entries",
      domain_entries Integration_helper = 259
      && domain_entries Exec_helper = 54
      && domain_entries Support_helper = 4
      && domain_entries Doctor_helper = 0 );
    ( "95/32/5/9 rows, 20/12/0/2 carrying entries by \
       domain",
      domain_rows Integration_helper = 95
      && domain_rows Exec_helper = 32
      && domain_rows Doctor_helper = 5
      && domain_rows Support_helper = 9
      && domain_cases_with_entries Integration_helper
         = 20
      && domain_cases_with_entries Exec_helper = 12
      && domain_cases_with_entries Doctor_helper = 0
      && domain_cases_with_entries Support_helper = 2 );
    ( "39 files define helpers, 19 carry entries",
      distinct
        (List.map (fun c -> c.hpi_file)
           live_helper_pipe_cases)
      = 39
      && distinct
           (List.map (fun c -> c.hpi_file)
              (List.filter
                 (fun c -> c.hpi_entries <> [])
                 live_helper_pipe_cases))
         = 19 );
    ( "max 102 entries in one helper, top two hold \
       183, next 22",
      max_entries None = 102
      && List.fold_left
           (fun acc c ->
             acc
             + if
                 c.hpi_name = "worktree_start_and_fork"
                 || c.hpi_name = "daemon_startup"
               then List.length c.hpi_entries
               else 0)
           0 live_helper_pipe_cases
         = 183
      && List.for_all
           (fun c ->
             c.hpi_name <> "assert_metric_point"
             || List.length c.hpi_entries = 22)
           live_helper_pipe_cases );
    ( "Closure_open/close 106 each in 26: request and \
       metric 9, line 7, key+_ the two-parameter",
      kind_count Closure_open_pipe = 106
      && kind_count Closure_close_pipe = 106
      && kind_cases Closure_open_pipe = 26
      && kind_cases Closure_close_pipe = 26
      && kind_subject_count Closure_open_pipe "request"
         = 9
      && kind_subject_count Closure_open_pipe "metric"
         = 9
      && kind_subject_count Closure_open_pipe "line" = 7
      && kind_subject_count Closure_open_pipe "key+_"
         = 1
      && kind_subject_count Closure_open_pipe "(ready,_)"
         = 2 );
    ( "closure contexts map 17, any 13, flat_map 12, \
       move 4, let 1",
      kind_detail_count Closure_open_pipe "ctx:map" = 17
      && kind_detail_count Closure_open_pipe "ctx:any"
         = 13
      && kind_detail_count Closure_open_pipe
           "ctx:flat_map"
         = 12
      && kind_detail_contains_count Closure_open_pipe
           "+move"
         = 4
      && kind_detail_count Closure_open_pipe
           "ctx:respond_with+move"
         = 3
      && kind_detail_count Closure_open_pipe "ctx:let"
         = 1 );
    ( "closure bodies expr 85, block 21, typed block 5",
      kind_detail_count Closure_close_pipe "body:expr"
      = 85
      && kind_detail_count Closure_close_pipe "body:block"
         = 16
      && kind_detail_count Closure_close_pipe
           "body:block+typed"
         = 5 );
    ( "Empty_closure_open/close 13 each in 7: \
       with_context 10, iife 1, expr 9, block 4",
      kind_count Empty_closure_open_pipe = 13
      && kind_count Empty_closure_close_pipe = 13
      && kind_cases Empty_closure_open_pipe = 7
      && kind_detail_count Empty_closure_open_pipe
           "ctx:with_context"
         = 10
      && kind_detail_count Empty_closure_open_pipe
           "ctx:iife"
         = 1
      && kind_detail_count Empty_closure_close_pipe
           "body:expr"
         = 9
      && kind_detail_count Empty_closure_close_pipe
           "body:block"
         = 4
      && subject_count "()" = 26 );
    ( "closure layer 238 pipes: 212 parameterised, 26 \
       empty, body:expr 94 in all",
      kind_count Closure_open_pipe
      + kind_count Closure_close_pipe
      + kind_count Empty_closure_open_pipe
      + kind_count Empty_closure_close_pipe
      = 238
      && detail_count "body:expr" = 94
      && detail_count "body:block" = 20 );
    ( "Or_pattern_pipe 39 in 3, all async: matches 25, \
       match_arm 14, string left 26",
      kind_count Or_pattern_pipe = 39
      && kind_cases Or_pattern_pipe = 3
      && kind_detail_contains_count Or_pattern_pipe
           "matches:"
         = 25
      && kind_detail_contains_count Or_pattern_pipe
           "match_arm:"
         = 14
      && kind_subject_count Or_pattern_pipe "string"
         = 26
      && kind_detail_count Or_pattern_pipe
           "matches:string"
         = 24
      && kind_detail_count Or_pattern_pipe
           "matches:Unchanged"
         = 1
      && List.for_all
           (fun c ->
             (not
                (List.exists
                   (fun (k, _, _, _) -> k = Or_pattern_pipe)
                   c.hpi_entries))
             || c.hpi_async)
           live_helper_pipe_cases );
    ( "or-pattern variant joints: Rotate and \
       UnavailableReplacement 3, Logout 2",
      kind_subject_count Or_pattern_pipe "Rotate" = 3
      && kind_subject_count Or_pattern_pipe
           "UnavailableReplacement"
         = 3
      && kind_subject_count Or_pattern_pipe "Logout" = 2
      && kind_detail_count Or_pattern_pipe
           "match_arm:SlowReplacement"
         = 3
      && subject_count "string" = 26 );
    ( "Logical_or_left/right 20 each in 7: matches and \
       literal 4, rhs:paren 3",
      kind_count Logical_or_left_pipe = 20
      && kind_count Logical_or_right_pipe = 20
      && kind_cases Logical_or_left_pipe = 7
      && kind_subject_count Logical_or_left_pipe
           "matches"
         = 4
      && kind_subject_count Logical_or_left_pipe
           "literal"
         = 4
      && kind_detail_count Logical_or_left_pipe
           "rhs:paren"
         = 3
      && kind_detail_count Logical_or_left_pipe
           "rhs:input+deref"
         = 2
      && kind_detail_count Logical_or_left_pipe
           "rhs:bootstrap_config"
         = 2 );
    ( "single pipes 251, adjacent pairs 33: empty 13, \
       logical-or 20, no bitwise-or",
      kind_count Closure_open_pipe
      + kind_count Closure_close_pipe
      + kind_count Or_pattern_pipe
      = 251
      && kind_count Empty_closure_open_pipe
         + kind_count Logical_or_left_pipe
         = 33 );
    ( "two kinds 27 helpers, four 3, three/six/seven/ \
       one 1 each, empty 107",
      cases_with_kind_count 2 = 27
      && cases_with_kind_count 4 = 3
      && cases_with_kind_count 3 = 1
      && cases_with_kind_count 6 = 1
      && cases_with_kind_count 7 = 1
      && cases_with_kind_count 1 = 1
      && cases_with_kind_count 0 = 107 );
    ( "67 distinct subjects, () and string 26 the \
       modes; 51 distinct details, body:expr 94",
      distinct (List.map (fun (_, s, _, _) -> s)
                  all_entries)
      = 67
      && subject_count "()" = 26
      && subject_count "string" = 26
      && subject_count "request" = 18
      && distinct (List.map (fun (_, _, d, _) -> d)
                     all_entries)
         = 51
      && detail_count "body:expr" = 94 );
    ( "doctor nothing; exec closure pipes only; support \
       empty and logical-or pairs only",
      domain_kind_count Doctor_helper Closure_open_pipe
      = 0
      && domain_kind_count Exec_helper Or_pattern_pipe
         = 0
      && domain_kind_count Exec_helper
           Logical_or_left_pipe
         = 0
      && domain_kind_count Exec_helper Closure_open_pipe
         = 26
      && domain_kind_count Support_helper
           Empty_closure_open_pipe
         = 1
      && domain_kind_count Support_helper
           Logical_or_left_pipe
         = 1
      && domain_kind_count Integration_helper
           Or_pattern_pipe
         = 39 );
    ( "brace depth 0/1/2/3/4/5/6/7/8 as \
       116/90/49/18/10/14/4/14/2",
      depth_count 0 = 116
      && depth_count 1 = 90
      && depth_count 2 = 49
      && depth_count 3 = 18
      && depth_count 4 = 10
      && depth_count 5 = 14
      && depth_count 6 = 4
      && depth_count 7 = 14
      && depth_count 8 = 2 );
  ]
