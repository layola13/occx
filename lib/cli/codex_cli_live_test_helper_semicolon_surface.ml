(* Cli completeness deepening round 57: live-test
   helper-body semicolon surface (2026-12-25;
   upstream 52baeae).

   Remaining untranscribed cli surface was 0; rounds
   20/22/24/26-56 transcribed the helper definitions,
   imports, attributes and helper-body async/time,
   filesystem, JSON, network, environment/
   configuration, process-launch, assertion/failure,
   text, collection/iterator, conversion/ownership,
   control-flow, macro-invocation, scalar-literal,
   binding, value-operator, projection, method-call,
   free/path-call, constructor/variant, borrow/
   reference, closure, aggregate, explicit-type,
   postfix-operator, named-entry, pattern, brace-block,
   bracket-group, string-escape, comment and
   trailing-comma surfaces, but no round registered
   the semicolons the 141 helper fns themselves spell
   -- the statement terminators that close every let,
   assertion macro and fallible call, plus the six
   array-repeat separators that are not terminators
   at all.  This module transcribes that surface 1:1
   per helper, in body order, over all 67 live-test
   .rs files (string/comment/raw-string aware, nested
   fn bodies excluded from their parent and counted
   in their own row, closure bodies included,
   attribute spans excluded from the statement head;
   the fn census reconciles exactly 565 = 424 cases
   + 141 helpers, the (file, name, line) row set and
   order equal the round-20 Helper_fn set and the
   round-56 rows exactly with async agreement):
   1,245 entries in 125 helpers, the other 16
   spelling no semicolon in-body (single-expression
   bodies).  Async-led: 49 of 55 async helpers carry
   871 entries against 76 of 86 sync carrying 374.
   Domains integration 993 entries in 87 helpers,
   exec 178/24, doctor 29/5, support 45/9; 39 files
   define helpers, 38 carry entries; max 248 in
   worktree_start_and_fork, then daemon_startup 232
   -- the two scenario builders hold 480 of the
   1,245; the widest sync helper is
   packaged_daemon_launch at 66.  The kind is the
   statement class the semicolon closes (let,
   expression, macro, jump, assignment, item,
   control block, or array-repeat separator), the
   subject is the tail form the statement ends in
   (try, await, method:/path-call:/free-call:/macro:
   with the callee head, control-block:<keyword>,
   field:/name:/path:, string/number/bool/paren/
   array/index/block), the detail is what follows
   the semicolon and its placement (next:<form>/eol
   or /same-line), the int is the brace depth of the
   semicolon inside the helper body (0 at statement
   level).  Statement heads, tail heads and counts
   only, no argument or fixture values.

   - Let_semicolon 566 in 113 helpers: tails try
     198, method 141, path-call 80, control-block
     41 (let = if/match/let-else closings), macro
     32, await 25.  The 566 reconcile term for term
     with round 39: 552 statement bindings plus the
     14 let-else statements, in the same 113
     helpers; 11 of them carry a #[cfg] attribute
     prefix the statement head must skip.
   - Expression_semicolon 417 in 87 helpers: method
     178, try 176, await 39, macro 17 (a macro tail
     on a path-qualified or chained statement),
     free-call 5, path-call 1.
   - Macro_semicolon 177 in 42 helpers, every tail
     a macro head: assert 68, assert_eq 58, ensure
     37, eprintln 7, assert_ne 6, bail 1 -- the
     assertion layer of the helpers, 177 of round
     37's 375 macro invocations closing a statement
     of their own.
   - Jump_semicolon 48 in 21 helpers, never at
     depth 0: continue 23, return 22 (return
     free-call:Ok 17 of them), break 3.
   - Assignment_semicolon 16 in 10 helpers (method
     5, free-call:Some and bool 3 each);
     Item_semicolon 14 in 5 (use 12, the daemon
     const MODEL_LABEL, the worktree tuple struct
     StopDaemon); Array_semicolon 6 in 3, every
     one an array repeat [0; N] -- the only
     semicolons that separate rather than terminate,
     and the only same-line-next-number entries;
     Control_semicolon 1, the match statement in
     exec server_error_exit command -- every other
     control block in the helpers closes without a
     semicolon or as a let/assignment tail.
   - 162 distinct subjects, try 374 the mode (of
     round 49's 580 try operators, 374 close a
     statement; await 64 of its 191), then method
     324 in aggregate (join 43, push_back 32,
     insert 28), macro 228 in aggregate, path-call
     81 (new 41), await 64, control-block 42
     (else 29, match 13); 77 subjects are
     singletons.  19 distinct details: next:name/
     eol 524, next:let/eol 369, next:close-brace/
     eol 178, next:if/eol 88, next:for/eol 18,
     next:string/eol 13, next:body-end/eol 11;
     1,234 of the 1,245 end their line, the 11
     same-line exceptions the 6 array repeats and
     5 close-brace followers.  Brace depth 0 holds
     625 entries, 1 holds 242, 2 holds 180, 3 holds
     77, 4 holds 17, 5 holds 56, 6 holds 22, 7
     holds 12, 8 holds 13, 9 the deepest 1 (the
     daemon_startup terminal-resume check).  Kinds
     per helper: 22 carry one kind, 70 two, 17
     three, 13 four, 1 five, 2 six, 16 none.
     Doctor helpers spell let and expression only,
     no macro; support spells no assignment, item,
     array or control; the single control semicolon
     is exec.

   Outside the taxonomy, counted here: the 141
   bodies spell 1,246 semicolons in all, these
   1,245 plus the one inside the nested Drop impl
   in worktree_start_and_fork, counted in its own
   drop row; zero empty semicolons (no ;; anywhere)
   and zero statement semicolons at depth 0 closing
   a jump.  Recheck of rounds 20/37/39/49/56
   against this extractor (registered, earlier
   rounds not rewritten): the row set, order and
   async flags reproduce round 56 exactly; round
   39's 552 statement bindings plus 14 let-else
   equal the 566 Let_semicolon entries in the same
   113 helpers; round 37's macro invocations
   contain these 177 macro statements and round
   49's try/await operators these 374 try tails and
   64 await tails.  Extractor deviations found and
   fixed this round, each pinned by the goldens:
   #[cfg]-prefixed lets (11) first read as
   assignments, block statements followed by a new
   statement (if/impl closings) first swallowed the
   following statement head, turbofish callees
   (collect::<Vec<_>>(), Ok::<_, _>) first read as
   bare paren tails, and tuple-field calls
   (self.0.output()) first lost their method head
   to the number lexer.  The漏登记 is the
   semicolon layer itself: 1,245 terminators and
   separators no round registered as a surface, in
   particular the 177 assertion-macro statements
   and the 6 array repeats.  No production
   deviation found this round (test-only surface, no
   production cli code touched).  Goldens cross-check
   the row set against the round-20 Helper_fn
   registry and the round-56 rows (exact set and
   order equality on file/name/line, async
   agreement), pin every kind, subject and shape,
   per-domain splits and depths.  Nothing here runs
   a test; live replay of the 424 stays with the
   differential loop.

   Reuse: ococ has no codex live-test surface;
   nothing carried verbatim per lion criterion, no
   link to ocaml_opencode_lib.  New-write share:
   100% (helper semicolon data is upstream semantics
   copied 1:1; statement heads, tail heads and
   counts only, no argument values). *)


type helper_semicolon_kind =
  | Let_semicolon
  | Expression_semicolon
  | Macro_semicolon
  | Jump_semicolon
  | Assignment_semicolon
  | Item_semicolon
  | Array_semicolon
  | Control_semicolon

type helper_semicolon_domain =
  | Doctor_helper
  | Integration_helper
  | Exec_helper
  | Support_helper

type live_helper_semicolon_case = {
  hsemi_file : string;
  hsemi_name : string;
  hsemi_line : int;
  hsemi_async : bool;
  hsemi_entries :
    (helper_semicolon_kind * string * string * int)
      list;
      (* kind, tail form/head, next/placement detail,
         brace depth, in body order *)
}

let hsemi file name line async_ entries =
  {
    hsemi_file = file;
    hsemi_name = name;
    hsemi_line = line;
    hsemi_async = async_;
    hsemi_entries = entries;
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

let live_helper_semicolon_cases =
  [


    (* cli/tests/app_server.rs *)
    hsemi "cli/tests/app_server.rs" "codex_command" 14 false
      [(Let_semicolon, "path-call:new", "next:name/eol", 0); (Expression_semicolon, "method:env_remove", "next:name/eol", 0)];

    (* cli/tests/app_server_daemon/package.rs *)
    hsemi "cli/tests/app_server_daemon/package.rs" "packaged_daemon_launch" 21 false
      [(Let_semicolon, "try", "next:let/eol", 0); (Let_semicolon, "method:join", "next:let/eol", 0);
       (Let_semicolon, "control-block:else", "next:for/eol", 0); (Expression_semicolon, "try", "next:close-brace/eol", 1);
       (Expression_semicolon, "try", "next:name/eol", 0); (Assignment_semicolon, "method:join", "next:for/eol", 0);
       (Expression_semicolon, "try", "next:close-brace/eol", 1); (Let_semicolon, "macro:format", "next:name/eol", 0);
       (Expression_semicolon, "try", "next:if/eol", 0); (Expression_semicolon, "try", "next:name/eol", 1);
       (Expression_semicolon, "try", "next:close-brace/eol", 1); (Let_semicolon, "try", "next:let/eol", 0);
       (Let_semicolon, "method:join", "next:if/eol", 0); (Expression_semicolon, "try", "next:if/eol", 1);
       (Expression_semicolon, "try", "next:close-brace/eol", 3); (Expression_semicolon, "try", "next:let/eol", 0);
       (Let_semicolon, "try", "next:let/eol", 0); (Let_semicolon, "try", "next:name/eol", 0);
       (Macro_semicolon, "macro:ensure", "next:name/eol", 0); (Macro_semicolon, "macro:assert_eq", "next:let/eol", 0);
       (Let_semicolon, "try", "next:let/eol", 0); (Let_semicolon, "method:join", "next:let/eol", 0);
       (Let_semicolon, "control-block:match", "next:name/eol", 0); (Macro_semicolon, "macro:assert_eq", "next:name/eol", 0);
       (Macro_semicolon, "macro:assert_eq", "next:name/eol", 0); (Macro_semicolon, "macro:assert_eq", "next:name/eol", 0);
       (Macro_semicolon, "macro:assert", "next:let/eol", 0); (Macro_semicolon, "macro:assert", "next:name/eol", 2);
       (Let_semicolon, "control-block:match", "next:if/eol", 0); (Let_semicolon, "method:join", "next:let/eol", 1);
       (Let_semicolon, "method:join", "next:let/eol", 1); (Let_semicolon, "try", "next:let/eol", 1);
       (Let_semicolon, "try", "next:let/eol", 1); (Let_semicolon, "try", "next:let/eol", 1);
       (Let_semicolon, "try", "next:name/eol", 1); (Macro_semicolon, "macro:assert", "next:name/eol", 1);
       (Macro_semicolon, "macro:assert", "next:name/eol", 1); (Macro_semicolon, "macro:assert_eq", "next:name/eol", 1);
       (Macro_semicolon, "macro:assert_eq", "next:if/eol", 1); (Macro_semicolon, "macro:assert", "next:close-brace/eol", 2);
       (Expression_semicolon, "try", "next:let/eol", 1); (Let_semicolon, "try", "next:name/eol", 1);
       (Macro_semicolon, "macro:assert", "next:name/eol", 1); (Macro_semicolon, "macro:assert_eq", "next:name/eol", 1);
       (Macro_semicolon, "macro:assert_eq", "next:if/eol", 1); (Macro_semicolon, "macro:assert", "next:close-brace/eol", 2);
       (Expression_semicolon, "try", "next:let/eol", 1); (Let_semicolon, "try", "next:name/eol", 1);
       (Macro_semicolon, "macro:ensure", "next:let/eol", 1); (Let_semicolon, "try", "next:name/eol", 1);
       (Macro_semicolon, "macro:assert_eq", "next:name/eol", 1); (Macro_semicolon, "macro:assert_ne", "next:name/eol", 1);
       (Expression_semicolon, "try", "next:if/eol", 1); (Expression_semicolon, "try", "next:close-brace/eol", 2);
       (Macro_semicolon, "macro:assert", "next:name/eol", 1); (Macro_semicolon, "macro:assert", "next:name/eol", 1);
       (Macro_semicolon, "macro:assert_eq", "next:name/eol", 1); (Macro_semicolon, "macro:assert_ne", "next:name/eol", 1);
       (Macro_semicolon, "macro:assert", "next:name/eol", 1); (Macro_semicolon, "macro:assert_eq", "next:name/eol", 1);
       (Macro_semicolon, "macro:assert_eq", "next:if/eol", 1); (Macro_semicolon, "macro:assert_eq", "next:close-brace/eol", 2);
       (Macro_semicolon, "macro:assert_eq", "next:name/eol", 1); (Macro_semicolon, "macro:assert_eq", "next:name/eol", 1);
       (Macro_semicolon, "macro:assert_eq", "next:close-brace/eol", 1); (Macro_semicolon, "macro:assert_eq", "next:close-brace/eol", 1)];

    (* cli/tests/app_server_daemon/support.rs *)
    hsemi "cli/tests/app_server_daemon/support.rs" "new" 24 false
      [(Let_semicolon, "try", "next:let/eol", 0); (Let_semicolon, "try", "next:let/eol", 0);
       (Let_semicolon, "try", "next:let/eol", 0); (Let_semicolon, "control-block:else", "next:let/eol", 0);
       (Let_semicolon, "method:join", "next:let/eol", 0); (Let_semicolon, "macro:format", "next:let/eol", 0);
       (Let_semicolon, "method:join", "next:name/eol", 0); (Expression_semicolon, "try", "next:op:{/eol", 0);
       (Expression_semicolon, "try", "next:name/eol", 1); (Macro_semicolon, "macro:ensure", "next:close-brace/eol", 1);
       (Expression_semicolon, "try", "next:close-brace/eol", 1); (Expression_semicolon, "try", "next:name/eol", 0);
       (Expression_semicolon, "try", "next:let/eol", 0); (Let_semicolon, "method:join", "next:name/eol", 0);
       (Expression_semicolon, "try", "next:name/eol", 0); (Expression_semicolon, "try", "next:name/eol", 0)];
    hsemi "cli/tests/app_server_daemon/support.rs" "command" 75 false
      [(Let_semicolon, "path-call:new", "next:name/eol", 0); (Expression_semicolon, "method:env", "next:name/eol", 0)];
    hsemi "cli/tests/app_server_daemon/support.rs" "lifecycle" 81 false
      [(Let_semicolon, "try", "next:name/eol", 0); (Macro_semicolon, "macro:ensure", "next:name/eol", 0)];
    hsemi "cli/tests/app_server_daemon/support.rs" "pid" 94 false
      [(Let_semicolon, "try", "next:name/eol", 0)];
    hsemi "cli/tests/app_server_daemon/support.rs" "drop" 104 false
      [(Let_semicolon, "method:kill", "next:let/eol", 1); (Let_semicolon, "method:wait", "next:close-brace/eol", 1);
       (Let_semicolon, "method:lifecycle", "next:if/eol", 0); (Let_semicolon, "free-call:signal", "next:close-brace/eol", 1)];
    hsemi "cli/tests/app_server_daemon/support.rs" "signal" 116 false
      [(Let_semicolon, "try", "next:name/eol", 0); (Macro_semicolon, "macro:ensure", "next:name/eol", 0)];
    hsemi "cli/tests/app_server_daemon/support.rs" "wait_for_exit" 126 false
      [(Let_semicolon, "path-call:from_secs", "next:loop/eol", 0); (Let_semicolon, "try", "next:let/eol", 1);
       (Let_semicolon, "path-call:from_utf8_lossy", "next:if/eol", 1); (Jump_semicolon, "return:free-call:Ok", "next:close-brace/eol", 2);
       (Macro_semicolon, "macro:ensure", "next:name/eol", 1); (Expression_semicolon, "path-call:sleep", "next:close-brace/eol", 1)];

    (* cli/tests/app_server_daemon_windows.rs *)
    hsemi "cli/tests/app_server_daemon_windows.rs" "drop" 56 false
      [(Let_semicolon, "method:output", "next:body-end/eol", 0)];

    (* cli/tests/cloud_config.rs *)
    hsemi "cli/tests/cloud_config.rs" "for_backend" 59 true
      [(Let_semicolon, "await", "next:let/eol", 0); (Let_semicolon, "macro:format", "next:let/eol", 0);
       (Let_semicolon, "try", "next:let/eol", 0); (Let_semicolon, "macro:format", "next:name/eol", 0);
       (Expression_semicolon, "try", "next:let/eol", 0); (Let_semicolon, "try", "next:if/eol", 0);
       (Macro_semicolon, "macro:eprintln", "next:return/eol", 1); (Jump_semicolon, "return:free-call:Ok", "next:close-brace/eol", 1);
       (Expression_semicolon, "try", "next:let/eol", 0); (Let_semicolon, "macro:format", "next:name/eol", 0)];
    hsemi "cli/tests/cloud_config.rs" "new" 105 true
      [(Jump_semicolon, "return:free-call:Ok", "next:close-brace/eol", 1); (Let_semicolon, "control-block:else", "next:let/eol", 0);
       (Let_semicolon, "field:mcp_url", "next:let/eol", 0); (Let_semicolon, "macro:format", "next:name/eol", 0);
       (Expression_semicolon, "await", "next:name/eol", 0)];
    hsemi "cli/tests/cloud_config.rs" "command" 142 false
      [(Let_semicolon, "path-call:new", "next:name/eol", 0); (Expression_semicolon, "method:args", "next:name/eol", 0)];
    hsemi "cli/tests/cloud_config.rs" "output" 160 true
      [(Let_semicolon, "try", "next:name/eol", 0); (Macro_semicolon, "macro:ensure", "next:name/eol", 0)];
    hsemi "cli/tests/cloud_config.rs" "assert_user_config_unchanged" 173 false
      [(Macro_semicolon, "macro:assert_eq", "next:name/eol", 0)];
    hsemi "cli/tests/cloud_config.rs" "mock_startup_bundle" 475 true
      [(Expression_semicolon, "await", "next:let/eol", 0); (Let_semicolon, "block:|", "next:name/eol", 0);
       (Expression_semicolon, "await", "next:body-end/eol", 0)];
    hsemi "cli/tests/cloud_config.rs" "successful_json" 535 true
      [(Let_semicolon, "try", "next:name/eol", 0); (Macro_semicolon, "macro:ensure", "next:name/eol", 0)];
    hsemi "cli/tests/cloud_config.rs" "check_registration" 764 true
      [(Let_semicolon, "try", "next:let/eol", 0); (Let_semicolon, "field:server", "next:if/eol", 0);
       (Expression_semicolon, "await", "next:close-brace/eol", 1); (Expression_semicolon, "await", "next:name/eol", 0);
       (Expression_semicolon, "try", "next:let/eol", 0); (Let_semicolon, "try", "next:name/eol", 0);
       (Expression_semicolon, "method:env", "next:let/eol", 0); (Let_semicolon, "try", "next:let/eol", 0);
       (Let_semicolon, "path-call:from_utf8_lossy", "next:name/eol", 0); (Macro_semicolon, "macro:assert", "next:let/eol", 0);
       (Let_semicolon, "try", "next:let/eol", 0); (Let_semicolon, "method:collect", "next:name/eol", 0);
       (Macro_semicolon, "macro:assert_eq", "next:name/eol", 0)];

    (* cli/tests/common/remote_exec.rs *)
    hsemi "cli/tests/common/remote_exec.rs" "start" 38 true
      [(Let_semicolon, "await", "next:let/eol", 0); (Let_semicolon, "await", "next:name/eol", 0);
       (Expression_semicolon, "try", "next:let/eol", 0); (Let_semicolon, "try", "next:let/eol", 0);
       (Let_semicolon, "try", "next:name/eol", 0); (Expression_semicolon, "await", "next:close-brace/eol", 2);
       (Expression_semicolon, "try", "next:let/eol", 0); (Let_semicolon, "macro:format", "next:let/eol", 0);
       (Let_semicolon, "try", "next:let/eol", 0); (Let_semicolon, "try", "next:name/eol", 0)];
    hsemi "cli/tests/common/remote_exec.rs" "caller_command" 109 false
      [(Let_semicolon, "path-call:new", "next:name/eol", 0); (Expression_semicolon, "method:kill_on_drop", "next:name/eol", 0)];

    (* cli/tests/daemon_startup.rs *)
    hsemi "cli/tests/daemon_startup.rs" "check_terminal_resume_procfs" 16 false
      [(Let_semicolon, "path-call:from", "next:name/eol", 0); (Macro_semicolon, "macro:assert_eq", "next:name/eol", 0);
       (Macro_semicolon, "macro:assert_eq", "next:let/eol", 0); (Let_semicolon, "try", "next:for/eol", 0);
       (Let_semicolon, "macro:format", "next:name/eol", 1); (Macro_semicolon, "macro:ensure", "next:close-brace/eol", 1)];
    hsemi "cli/tests/daemon_startup.rs" "daemon_startup" 241 true
      [(Item_semicolon, "const:string", "next:let/eol", 0); (Let_semicolon, "try", "next:let/eol", 0);
       (Let_semicolon, "bool", "next:let/eol", 0); (Let_semicolon, "method:starts_with", "next:let/eol", 0);
       (Let_semicolon, "method:starts_with", "next:let/eol", 0); (Let_semicolon, "try", "next:let/eol", 0);
       (Let_semicolon, "try", "next:let/eol", 0); (Let_semicolon, "try", "next:let/eol", 0);
       (Let_semicolon, "try", "next:let/eol", 0); (Let_semicolon, "try", "next:name/eol", 0);
       (Expression_semicolon, "macro:ensure", "next:let/eol", 0); (Let_semicolon, "method:starts_with", "next:let/eol", 0);
       (Let_semicolon, "macro:matches", "next:let/eol", 0); (Let_semicolon, "macro:matches", "next:if/eol", 0);
       (Expression_semicolon, "try", "next:name/eol", 1); (Expression_semicolon, "try", "next:close-brace/eol", 1);
       (Let_semicolon, "control-block:else", "next:name/eol", 0); (Expression_semicolon, "try", "next:let/eol", 0);
       (Let_semicolon, "string", "next:let/eol", 0); (Let_semicolon, "macro:matches", "next:let/eol", 0);
       (Let_semicolon, "name:disabling", "next:if/eol", 0); (Expression_semicolon, "try", "next:close-brace/eol", 1);
       (Let_semicolon, "method:collect", "next:for/eol", 0); (Expression_semicolon, "method:remove", "next:close-brace/eol", 1);
       (Let_semicolon, "try", "next:if/eol", 0); (Expression_semicolon, "try", "next:name/eol", 1);
       (Expression_semicolon, "method:insert", "next:let/eol", 1); (Let_semicolon, "method:or_default", "next:op:*/eol", 1);
       (Assignment_semicolon, "macro:format", "next:close-brace/eol", 1); (Expression_semicolon, "method:insert", "next:name/eol", 0);
       (Expression_semicolon, "method:insert", "next:name/eol", 0); (Expression_semicolon, "method:insert", "next:name/eol", 0);
       (Expression_semicolon, "method:remove", "next:name/eol", 0); (Expression_semicolon, "method:remove", "next:let/eol", 0);
       (Let_semicolon, "string", "next:if/eol", 0); (Expression_semicolon, "method:retain", "next:name/eol", 1);
       (Expression_semicolon, "method:insert", "next:name/eol", 1); (Expression_semicolon, "method:insert", "next:name/eol", 1);
       (Expression_semicolon, "method:insert", "next:close-brace/eol", 1); (Let_semicolon, "macro-bracket:vec", "next:let/eol", 0);
       (Let_semicolon, "path-call:new", "next:if/eol", 0); (Let_semicolon, "method:join", "next:name/eol", 1);
       (Expression_semicolon, "try", "next:name/eol", 1); (Expression_semicolon, "try", "next:name/eol", 1);
       (Expression_semicolon, "try", "next:if/eol", 1); (Expression_semicolon, "try", "next:name/eol", 2);
       (Expression_semicolon, "try", "next:close-brace/eol", 2); (Let_semicolon, "method:join", "next:let/eol", 0);
       (Expression_semicolon, "method:insert", "next:name/eol", 3); (Expression_semicolon, "method:insert", "next:name/eol", 3);
       (Expression_semicolon, "method:remove", "next:name/eol", 3); (Expression_semicolon, "method:remove", "next:name/eol", 3);
       (Expression_semicolon, "method:insert", "next:name/eol", 3); (Expression_semicolon, "method:insert", "next:close-brace/eol", 3);
       (Let_semicolon, "try", "next:name/eol", 2); (Macro_semicolon, "macro:ensure", "next:name/eol", 2);
       (Let_semicolon, "control-block:else", "next:let/eol", 1); (Let_semicolon, "path-call:new_for_testing", "next:name/eol", 3);
       (Expression_semicolon, "try", "next:close-brace/eol", 3); (Let_semicolon, "string", "next:name/eol", 2);
       (Expression_semicolon, "method:extend", "next:string/eol", 2); (Expression_semicolon, "method:extend", "next:string/eol", 2);
       (Expression_semicolon, "method:extend", "next:name/eol", 2); (Expression_semicolon, "method:push_back", "next:string/eol", 2);
       (Expression_semicolon, "method:extend", "next:name/eol", 2); (Expression_semicolon, "method:push_back", "next:name/eol", 2);
       (Expression_semicolon, "method:push_back", "next:name/eol", 2); (Expression_semicolon, "method:push_back", "next:string/eol", 2);
       (Expression_semicolon, "method:extend", "next:if/eol", 2); (Expression_semicolon, "method:extend", "next:close-brace/eol", 3);
       (Expression_semicolon, "method:push_back", "next:string/eol", 2); (Expression_semicolon, "method:extend", "next:name/eol", 2);
       (Expression_semicolon, "method:push_back", "next:name/eol", 2); (Expression_semicolon, "method:push_back", "next:string/eol", 2);
       (Expression_semicolon, "method:push", "next:name/eol", 2); (Expression_semicolon, "method:push_back", "next:name/eol", 2);
       (Expression_semicolon, "method:push_back", "next:name/eol", 2); (Expression_semicolon, "method:push_back", "next:string/eol", 2);
       (Expression_semicolon, "method:push_back", "next:if/eol", 2); (Expression_semicolon, "method:push", "next:name/eol", 3);
       (Expression_semicolon, "method:push_front", "next:string/eol", 3); (Expression_semicolon, "method:push", "next:name/eol", 2);
       (Expression_semicolon, "method:push_back", "next:string/eol", 2); (Expression_semicolon, "method:extend", "next:name/eol", 2);
       (Expression_semicolon, "method:push_back", "next:name/eol", 2); (Expression_semicolon, "method:push_back", "next:name/eol", 2);
       (Expression_semicolon, "method:push_back", "next:name/eol", 2); (Expression_semicolon, "method:push_back", "next:name/eol", 2);
       (Expression_semicolon, "method:push_back", "next:name/eol", 2); (Expression_semicolon, "method:push_back", "next:name/eol", 2);
       (Expression_semicolon, "method:push_back", "next:name/eol", 2); (Expression_semicolon, "method:push_back", "next:name/eol", 2);
       (Expression_semicolon, "method:push_back", "next:string/eol", 2); (Expression_semicolon, "method:push", "next:name/eol", 3);
       (Expression_semicolon, "method:push_back", "next:close-brace/eol", 3); (Expression_semicolon, "method:push_back", "next:string/eol", 2);
       (Expression_semicolon, "method:push_back", "next:string/eol", 2); (Expression_semicolon, "method:extend", "next:let/eol", 2);
       (Let_semicolon, "control-block:match", "next:name/eol", 2); (Expression_semicolon, "method:push_back", "next:if/eol", 2);
       (Expression_semicolon, "method:push_back", "next:if/eol", 3); (Expression_semicolon, "method:remove", "next:name/eol", 2);
       (Expression_semicolon, "method:push_back", "next:name/eol", 2); (Expression_semicolon, "method:push_back", "next:name/eol", 2);
       (Expression_semicolon, "method:push_back", "next:string/eol", 2); (Expression_semicolon, "method:extend", "next:if/eol", 2);
       (Let_semicolon, "string", "next:let/eol", 3); (Let_semicolon, "method:join", "next:name/eol", 3);
       (Expression_semicolon, "try", "next:let/eol", 3); (Let_semicolon, "macro:json", "next:let/eol", 3);
       (Let_semicolon, "macro:json", "next:name/eol", 3); (Expression_semicolon, "try", "next:name/eol", 3);
       (Expression_semicolon, "method:push_back", "next:close-brace/eol", 3); (Expression_semicolon, "method:push_back", "next:close-brace/eol", 3);
       (Expression_semicolon, "method:push_back", "next:if/eol", 2); (Let_semicolon, "control-block:else", "next:let/eol", 1);
       (Expression_semicolon, "method:insert", "next:name/eol", 2); (Assignment_semicolon, "macro-bracket:vec", "next:name/eol", 2);
       (Let_semicolon, "control-block:else", "next:let/eol", 1); (Let_semicolon, "try", "next:let/eol", 1);
       (Let_semicolon, "field:exit_rx", "next:let/eol", 1); (Let_semicolon, "field:session", "next:let/eol", 1);
       (Let_semicolon, "method:writer_sender", "next:let/eol", 1); (Let_semicolon, "field:stdout_rx", "next:let/eol", 1);
       (Let_semicolon, "path-call:new", "next:let/eol", 1); (Let_semicolon, "path-call:new", "next:let/eol", 1);
       (Let_semicolon, "path-call:new", "next:let/eol", 1); (Let_semicolon, "macro-bracket:vec", "next:let/eol", 1);
       (Let_semicolon, "path-call:from_secs", "next:let/eol", 1); (Expression_semicolon, "try", "next:continue/eol", 5);
       (Jump_semicolon, "continue", "next:close-brace/eol", 5); (Let_semicolon, "macro-block:select", "next:let/eol", 3);
       (Let_semicolon, "control-block:else", "next:name/eol", 3); (Expression_semicolon, "method:push_str", "next:name/eol", 3);
       (Expression_semicolon, "method:process", "next:if/eol", 3); (Macro_semicolon, "macro:ensure", "next:close-brace/eol", 4);
       (Expression_semicolon, "try", "next:op:*/eol", 5); (Assignment_semicolon, "string", "next:close-brace/eol", 5);
       (Jump_semicolon, "continue", "next:close-brace/eol", 4); (Let_semicolon, "method:collect", "next:if/eol", 3);
       (Assignment_semicolon, "method:contents", "next:if/eol", 5); (Jump_semicolon, "continue", "next:close-brace/eol", 6);
       (Jump_semicolon, "continue", "next:close-brace/eol", 5); (Assignment_semicolon, "free-call:Some", "next:close-brace/eol", 6);
       (Jump_semicolon, "continue", "next:close-brace/eol", 6); (Jump_semicolon, "continue", "next:close-brace/eol", 6);
       (Assignment_semicolon, "free-call:Some", "next:let/eol", 5); (Let_semicolon, "try", "next:if/eol", 5);
       (Macro_semicolon, "macro:ensure", "next:close-brace/eol", 6); (Macro_semicolon, "macro:ensure", "next:close-brace/eol", 6);
       (Let_semicolon, "try", "next:name/eol", 5); (Macro_semicolon, "macro:ensure", "next:close-brace/eol", 5);
       (Expression_semicolon, "try", "next:close-brace/eol", 5); (Expression_semicolon, "method:pop_front", "next:name/eol", 4);
       (Expression_semicolon, "method:clear", "next:close-brace/eol", 4); (Macro_semicolon, "macro:ensure", "next:close-brace/eol", 5);
       (Let_semicolon, "string", "next:name/eol", 5); (Macro_semicolon, "macro:ensure", "next:close-brace/eol", 5);
       (Let_semicolon, "try", "next:name/eol", 5); (Macro_semicolon, "macro:ensure", "next:close-brace/eol", 5);
       (Let_semicolon, "method:replace", "next:let/eol", 5); (Let_semicolon, "method:join", "next:let/eol", 5);
       (Let_semicolon, "try", "next:name/eol", 5); (Expression_semicolon, "macro:assert_snapshot", "next:close-brace/eol", 6);
       (Expression_semicolon, "macro:with_settings", "next:close-brace/eol", 5); (Let_semicolon, "try", "next:name/eol", 5);
       (Macro_semicolon, "macro:ensure", "next:if/eol", 5); (Macro_semicolon, "macro:ensure", "next:close-brace/eol", 6);
       (Macro_semicolon, "macro:ensure", "next:if/eol", 6); (Let_semicolon, "try", "next:let/eol", 7);
       (Let_semicolon, "control-block:else", "next:name/eol", 7); (Macro_semicolon, "macro:assert_eq", "next:close-brace/eol", 7);
       (Macro_semicolon, "macro:ensure", "next:name/eol", 5); (Macro_semicolon, "macro:ensure", "next:close-brace/eol", 5);
       (Item_semicolon, "use:path-group", "next:use/eol", 5); (Item_semicolon, "use:path:Digest", "next:let/eol", 5);
       (Let_semicolon, "method:contents", "next:let/eol", 5); (Jump_semicolon, "continue", "next:close-brace/eol", 6);
       (Let_semicolon, "control-block:else", "next:name/eol", 5); (Macro_semicolon, "macro:ensure", "next:let/eol", 5);
       (Let_semicolon, "try", "next:let/eol", 5); (Let_semicolon, "method:join", "next:let/eol", 5);
       (Let_semicolon, "method:encode", "next:let/eol", 5); (Let_semicolon, "macro:format", "next:for/eol", 5);
       (Expression_semicolon, "try", "next:loop/eol", 6); (Let_semicolon, "try", "next:let/eol", 8);
       (Let_semicolon, "path-call:digest", "next:name/eol", 8); (Macro_semicolon, "macro:ensure", "next:let/eol", 8);
       (Let_semicolon, "try", "next:let/eol", 8); (Let_semicolon, "try", "next:name/eol", 8);
       (Macro_semicolon, "macro:ensure", "next:if/eol", 8); (Expression_semicolon, "try", "next:close-brace/eol", 9);
       (Let_semicolon, "try", "next:name/eol", 8); (Macro_semicolon, "macro:ensure", "next:name/eol", 8);
       (Macro_semicolon, "macro:ensure", "next:name/eol", 8); (Expression_semicolon, "method:clear", "next:break/eol", 8);
       (Jump_semicolon, "break", "next:close-brace/eol", 8); (Let_semicolon, "try", "next:name/eol", 7);
       (Expression_semicolon, "method:process", "next:name/eol", 7); (Expression_semicolon, "method:push_str", "next:close-brace/eol", 7);
       (Macro_semicolon, "macro:ensure", "next:close-brace/eol", 5); (Let_semicolon, "try", "next:name/eol", 5);
       (Macro_semicolon, "macro:ensure", "next:close-brace/eol", 5); (Macro_semicolon, "macro:ensure", "next:close-brace/eol", 5);
       (Macro_semicolon, "macro:ensure", "next:name/eol", 5); (Macro_semicolon, "macro:ensure", "next:close-brace/eol", 5);
       (Macro_semicolon, "macro:ensure", "next:close-brace/eol", 5); (Macro_semicolon, "macro:ensure", "next:if/eol", 5);
       (Let_semicolon, "method:contents", "next:let/eol", 6); (Let_semicolon, "try", "next:name/eol", 6);
       (Expression_semicolon, "macro:assert_snapshot", "next:close-brace/eol", 6); (Jump_semicolon, "return:free-call:Ok", "next:close-brace/eol", 4);
       (Let_semicolon, "await", "next:if/eol", 1); (Let_semicolon, "try", "next:name/eol", 2);
       (Macro_semicolon, "macro:ensure", "next:close-brace/eol", 2); (Let_semicolon, "await", "next:if/eol", 0);
       (Expression_semicolon, "method:terminate", "next:return/eol", 1); (Jump_semicolon, "return:free-call:Ok", "next:close-brace/eol", 1);
       (Let_semicolon, "try", "next:let/eol", 0); (Let_semicolon, "try", "next:name/eol", 0);
       (Expression_semicolon, "method:terminate", "next:name/eol", 0); (Expression_semicolon, "try", "next:if/eol", 0);
       (Let_semicolon, "await", "next:let/eol", 1); (Expression_semicolon, "macro:bail", "next:close-brace/eol", 2);
       (Let_semicolon, "control-block:else", "next:name/eol", 1); (Macro_semicolon, "macro:assert", "next:let/eol", 1);
       (Let_semicolon, "method:value", "next:let/eol", 1); (Let_semicolon, "control-block:match", "next:for/eol", 1);
       (Let_semicolon, "method:body_json", "next:let/eol", 2); (Let_semicolon, "method:find", "next:name/eol", 2);
       (Macro_semicolon, "macro:assert_eq", "next:close-brace/eol", 2); (Macro_semicolon, "macro:ensure", "next:name/eol", 0)];

    (* cli/tests/debug_clear_memories.rs *)
    hsemi "cli/tests/debug_clear_memories.rs" "codex_command" 9 false
      [(Let_semicolon, "path-call:new", "next:name/eol", 0); (Expression_semicolon, "method:env", "next:name/eol", 0)];

    (* cli/tests/debug_models.rs *)
    hsemi "cli/tests/debug_models.rs" "codex_command" 6 false
      [(Let_semicolon, "path-call:new", "next:name/eol", 0); (Expression_semicolon, "method:env", "next:name/eol", 0)];

    (* cli/tests/doctor_enterprise_network.rs *)
    hsemi "cli/tests/doctor_enterprise_network.rs" "local_provider" 24 true
      [(Let_semicolon, "await", "next:for/eol", 0); (Expression_semicolon, "await", "next:close-brace/eol", 1);
       (Let_semicolon, "try", "next:name/eol", 0); (Expression_semicolon, "try", "next:name/eol", 0)];
    hsemi "cli/tests/doctor_enterprise_network.rs" "local_command" 46 false
      [(Let_semicolon, "path-call:new", "next:name/eol", 0); (Expression_semicolon, "method:stdin", "next:for/eol", 0);
       (Expression_semicolon, "method:env_remove", "next:close-brace/eol", 1)];
    hsemi "cli/tests/doctor_enterprise_network.rs" "doctor_report" 454 false
      [(Let_semicolon, "try", "next:name/eol", 0)];

    (* cli/tests/doctor_path_safety.rs *)
    hsemi "cli/tests/doctor_path_safety.rs" "new" 36 false
      [(Let_semicolon, "try", "next:let/eol", 0); (Let_semicolon, "method:join", "next:name/eol", 0);
       (Expression_semicolon, "try", "next:let/eol", 0); (Let_semicolon, "method:join", "next:let/eol", 0);
       (Let_semicolon, "try", "next:op:{/eol", 0); (Expression_semicolon, "try", "next:name/eol", 1);
       (Expression_semicolon, "macro:ensure", "next:close-brace/eol", 1); (Expression_semicolon, "try", "next:close-brace/eol", 1);
       (Let_semicolon, "method:join", "next:let/eol", 0); (Let_semicolon, "method:join", "next:let/eol", 0);
       (Let_semicolon, "method:join", "next:name/eol", 0); (Expression_semicolon, "try", "next:name/eol", 0);
       (Expression_semicolon, "try", "next:name/eol", 0); (Expression_semicolon, "try", "next:for/eol", 0);
       (Let_semicolon, "method:join", "next:name/eol", 2); (Expression_semicolon, "try", "next:close-brace/eol", 2);
       (Expression_semicolon, "try", "next:close-brace/eol", 1); (Expression_semicolon, "try", "next:let/eol", 0);
       (Let_semicolon, "try", "next:name/eol", 0)];
    hsemi "cli/tests/doctor_path_safety.rs" "command" 118 false
      [(Let_semicolon, "path-call:new", "next:name/eol", 0); (Expression_semicolon, "method:timeout", "next:name/eol", 0)];

    (* cli/tests/exec_server.rs *)
    hsemi "cli/tests/exec_server.rs" "codex_command" 64 false
      [(Let_semicolon, "path-call:new", "next:name/eol", 0); (Expression_semicolon, "method:env", "next:name/eol", 0)];
    hsemi "cli/tests/exec_server.rs" "assert_pat_registry_reload" 219 true
      [(Let_semicolon, "try", "next:let/eol", 0); (Let_semicolon, "await", "next:name/eol", 0);
       (Expression_semicolon, "await", "next:name/eol", 0); (Expression_semicolon, "try", "next:let/eol", 0);
       (Let_semicolon, "method:join", "next:name/eol", 0); (Expression_semicolon, "try", "next:let/eol", 0);
       (Let_semicolon, "await", "next:name/eol", 0); (Expression_semicolon, "await", "next:name/eol", 0);
       (Expression_semicolon, "await", "next:if/eol", 0); (Let_semicolon, "control-block:match", "next:if/eol", 1);
       (Expression_semicolon, "await", "next:close-brace/eol", 2); (Let_semicolon, "method:set_body_json", "next:let/eol", 1);
       (Let_semicolon, "control-block:else", "next:name/eol", 1); (Expression_semicolon, "await", "next:close-brace/eol", 1);
       (Let_semicolon, "control-block:match", "next:let/eol", 0); (Let_semicolon, "control-block:else", "next:let/eol", 0);
       (Let_semicolon, "await", "next:let/eol", 0); (Let_semicolon, "string", "next:let/eol", 0);
       (Let_semicolon, "path-call:unbounded_channel", "next:name/eol", 0); (Let_semicolon, "control-block:match", "next:let/eol", 1);
       (Let_semicolon, "method:send", "next:name/eol", 1); (Expression_semicolon, "await", "next:name/eol", 0);
       (Expression_semicolon, "await", "next:let/eol", 0); (Let_semicolon, "path-call:new", "next:name/eol", 0);
       (Expression_semicolon, "method:kill_on_drop", "next:let/eol", 0); (Let_semicolon, "await", "next:name/eol", 0);
       (Macro_semicolon, "macro:assert", "next:let/eol", 0); (Let_semicolon, "try", "next:let/eol", 0);
       (Let_semicolon, "method:try_recv", "next:name/eol", 0); (Macro_semicolon, "macro:assert", "next:name/eol", 0);
       (Expression_semicolon, "try", "next:name/eol", 0); (Macro_semicolon, "macro:assert", "next:name/eol", 0);
       (Expression_semicolon, "await", "next:name/eol", 0); (Expression_semicolon, "await", "next:name/eol", 0);
       (Expression_semicolon, "await", "next:name/eol", 0); (Macro_semicolon, "macro:assert_eq", "next:name/eol", 0)];
    hsemi "cli/tests/exec_server.rs" "accept_parent_lifetime_websocket" 1041 true
      [(Let_semicolon, "try", "next:name/eol", 0)];
    hsemi "cli/tests/exec_server.rs" "registered_parent_lifetime_executor_public_key" 1054 true
      [(Let_semicolon, "try", "next:let/eol", 0); (Let_semicolon, "try", "next:let/eol", 0);
       (Let_semicolon, "try", "next:name/eol", 0)];
    hsemi "cli/tests/exec_server.rs" "proxy_parent_lifetime_relay" 1069 true
      [(Jump_semicolon, "break", "next:close-brace/eol", 4); (Let_semicolon, "control-block:else", "next:name/eol", 3);
       (Expression_semicolon, "try", "next:close-brace/eol", 3); (Jump_semicolon, "break", "next:close-brace/eol", 4);
       (Let_semicolon, "control-block:else", "next:name/eol", 3); (Expression_semicolon, "try", "next:close-brace/eol", 3)];
    hsemi "cli/tests/exec_server.rs" "send_json_line" 1241 true
      [(Let_semicolon, "try", "next:name/eol", 0); (Expression_semicolon, "method:push", "next:name/eol", 0);
       (Expression_semicolon, "try", "next:name/eol", 0); (Expression_semicolon, "try", "next:name/eol", 0)];
    hsemi "cli/tests/exec_server.rs" "wait_for_response" 1300 true
      [(Let_semicolon, "path-call:new", "next:if/eol", 1); (Expression_semicolon, "macro:bail", "next:close-brace/eol", 2);
       (Let_semicolon, "try", "next:if/eol", 1); (Expression_semicolon, "macro:ensure", "next:return/eol", 2);
       (Jump_semicolon, "return:free-call:Ok", "next:close-brace/eol", 2)];
    hsemi "cli/tests/exec_server.rs" "assert_metric_point" 1320 false
      [(Let_semicolon, "method:unwrap_or_default", "next:let/eol", 1); (Let_semicolon, "method:all", "next:let/eol", 1);
       (Let_semicolon, "method:or_else", "next:name/eol", 1); (Let_semicolon, "method:any", "next:name/eol", 0);
       (Macro_semicolon, "macro:assert", "next:body-end/eol", 0)];

    (* cli/tests/features.rs *)
    hsemi "cli/tests/features.rs" "codex_command" 22 false
      [(Let_semicolon, "path-call:new", "next:name/eol", 0); (Expression_semicolon, "method:env", "next:name/eol", 0)];

    (* cli/tests/login.rs *)
    hsemi "cli/tests/login.rs" "codex_command" 33 false
      [(Let_semicolon, "path-call:new", "next:name/eol", 0); (Expression_semicolon, "method:env", "next:name/eol", 0)];
    hsemi "cli/tests/login.rs" "workload_identity_command" 39 false
      [(Let_semicolon, "try", "next:name/eol", 0); (Expression_semicolon, "method:env", "next:name/eol", 0)];
    hsemi "cli/tests/login.rs" "write_file_auth_config" 51 false
      [(Expression_semicolon, "try", "next:name/eol", 0)];
    hsemi "cli/tests/login.rs" "read_auth_json" 59 false
      [(Let_semicolon, "try", "next:name/eol", 0)];

    (* cli/tests/marketplace_add.rs *)
    hsemi "cli/tests/marketplace_add.rs" "codex_command" 11 false
      [(Let_semicolon, "path-call:new", "next:name/eol", 0); (Expression_semicolon, "method:env", "next:name/eol", 0)];
    hsemi "cli/tests/marketplace_add.rs" "write_marketplace_source" 17 false
      [(Expression_semicolon, "try", "next:name/eol", 0); (Expression_semicolon, "try", "next:name/eol", 0);
       (Expression_semicolon, "try", "next:name/eol", 0); (Expression_semicolon, "try", "next:name/eol", 0);
       (Expression_semicolon, "try", "next:name/eol", 0)];

    (* cli/tests/marketplace_remove.rs *)
    hsemi "cli/tests/marketplace_remove.rs" "codex_command" 12 false
      [(Let_semicolon, "path-call:new", "next:name/eol", 0); (Expression_semicolon, "method:env", "next:name/eol", 0)];
    hsemi "cli/tests/marketplace_remove.rs" "configured_marketplace_update" 18 false [];
    hsemi "cli/tests/marketplace_remove.rs" "write_installed_marketplace" 27 false
      [(Let_semicolon, "method:join", "next:name/eol", 0); (Expression_semicolon, "try", "next:name/eol", 0);
       (Expression_semicolon, "try", "next:name/eol", 0); (Expression_semicolon, "try", "next:name/eol", 0)];

    (* cli/tests/marketplace_upgrade.rs *)
    hsemi "cli/tests/marketplace_upgrade.rs" "codex_command" 10 false
      [(Let_semicolon, "path-call:new", "next:name/eol", 0); (Expression_semicolon, "method:env", "next:name/eol", 0)];

    (* cli/tests/mcp_add_remove.rs *)
    hsemi "cli/tests/mcp_add_remove.rs" "codex_command" 17 false
      [(Let_semicolon, "path-call:new", "next:name/eol", 0); (Expression_semicolon, "method:env", "next:name/eol", 0)];

    (* cli/tests/mcp_list.rs *)
    hsemi "cli/tests/mcp_list.rs" "codex_command" 32 false
      [(Let_semicolon, "path-call:new", "next:name/eol", 0); (Expression_semicolon, "method:env", "next:name/eol", 0)];
    hsemi "cli/tests/mcp_list.rs" "configure_http_oauth_server" 38 true
      [(Let_semicolon, "try", "next:name/eol", 0); (Expression_semicolon, "method:insert", "next:name/eol", 0);
       (Expression_semicolon, "try", "next:name/eol", 0)];

    (* cli/tests/mcp_login.rs *)
    hsemi "cli/tests/mcp_login.rs" "new" 41 true [];
    hsemi "cli/tests/mcp_login.rs" "with_scopes" 45 true
      [(Let_semicolon, "await", "next:let/eol", 0); (Let_semicolon, "try", "next:let/eol", 0);
       (Let_semicolon, "macro:format", "next:let/eol", 0); (Let_semicolon, "method:unwrap_or_default", "next:let/eol", 0);
       (Let_semicolon, "control-block:else", "next:name/eol", 0); (Expression_semicolon, "try", "next:let/eol", 0);
       (Let_semicolon, "struct:Self", "next:name/eol", 0); (Expression_semicolon, "await", "next:name/eol", 0)];
    hsemi "cli/tests/mcp_login.rs" "mount_oauth" 75 true
      [(Expression_semicolon, "await", "next:name/eol", 0); (Let_semicolon, "method:collect", "next:name/eol", 1);
       (Expression_semicolon, "await", "next:body-end/eol", 0)];
    hsemi "cli/tests/mcp_login.rs" "mount_resource_metadata" 112 true
      [(Let_semicolon, "macro:format", "next:if/eol", 0); (Expression_semicolon, "method:push_str", "next:close-brace/eol", 1);
       (Expression_semicolon, "await", "next:name/eol", 0); (Expression_semicolon, "await", "next:body-end/eol", 0)];
    hsemi "cli/tests/mcp_login.rs" "start" 136 true
      [(Let_semicolon, "try", "next:let/eol", 0); (Let_semicolon, "path-call:new", "next:let/eol", 0);
       (Let_semicolon, "path-call:new", "next:let/eol", 0); (Let_semicolon, "path-call:new", "next:if/eol", 2);
       (Let_semicolon, "await", "next:close-brace/eol", 3); (Jump_semicolon, "return:free-call:Err", "next:close-brace/eol", 2);
       (Let_semicolon, "control-block:match", "next:name/eol", 0)];
    hsemi "cli/tests/mcp_login.rs" "read_authorization_url" 173 true
      [(Let_semicolon, "path-call:new", "next:if/eol", 2); (Macro_semicolon, "macro:bail", "next:close-brace/eol", 3);
       (Expression_semicolon, "method:push_str", "next:if/eol", 2); (Jump_semicolon, "return:free-call:Ok", "next:close-brace/eol", 3)];
    hsemi "cli/tests/mcp_login.rs" "callback" 201 false
      [(Let_semicolon, "method:collect", "next:let/eol", 0); (Let_semicolon, "try", "next:name/eol", 0);
       (Expression_semicolon, "method:append_pair", "next:name/eol", 0)];
    hsemi "cli/tests/mcp_login.rs" "finish" 212 true
      [(Let_semicolon, "try", "next:name/eol", 0); (Assignment_semicolon, "method:into_bytes", "next:name/eol", 0)];
    hsemi "cli/tests/mcp_login.rs" "assert_no_browser_exchanges_pasted_callback_and_saves_credentials" 332 true
      [(Let_semicolon, "try", "next:let/eol", 0); (Let_semicolon, "method:to_string", "next:let/eol", 0);
       (Let_semicolon, "method:collect", "next:name/eol", 0); (Macro_semicolon, "macro:assert_eq", "next:let/eol", 0);
       (Let_semicolon, "try", "next:name/eol", 0); (Expression_semicolon, "try", "next:let/eol", 0);
       (Let_semicolon, "try", "next:name/eol", 0); (Macro_semicolon, "macro:assert", "next:let/eol", 0);
       (Let_semicolon, "try", "next:let/eol", 0); (Let_semicolon, "try", "next:if/eol", 0);
       (Macro_semicolon, "macro:assert", "next:name/eol", 1); (Macro_semicolon, "macro:assert", "next:close-brace/eol", 1);
       (Expression_semicolon, "macro:assert_snapshot", "next:close-brace/eol", 1); (Macro_semicolon, "macro:assert", "next:let/eol", 0);
       (Let_semicolon, "try", "next:let/eol", 0); (Let_semicolon, "method:collect", "next:name/eol", 0);
       (Macro_semicolon, "macro:assert_eq", "next:let/eol", 0); (Let_semicolon, "method:collect", "next:let/eol", 0);
       (Let_semicolon, "try", "next:name/eol", 0); (Macro_semicolon, "macro:assert", "next:name/eol", 0);
       (Macro_semicolon, "macro:assert_eq", "next:name/eol", 0); (Macro_semicolon, "macro:assert", "next:let/eol", 0);
       (Let_semicolon, "path-call:from", "next:if/eol", 0); (Expression_semicolon, "method:insert", "next:close-brace/eol", 1);
       (Macro_semicolon, "macro:assert_eq", "next:let/eol", 0); (Let_semicolon, "try", "next:name/eol", 0);
       (Macro_semicolon, "macro:assert_eq", "next:name/eol", 0)];

    (* cli/tests/plugin_cli.rs *)
    hsemi "cli/tests/plugin_cli.rs" "marketplace_list_row" 38 false [];
    hsemi "cli/tests/plugin_cli.rs" "codex_command" 46 false
      [(Let_semicolon, "path-call:new", "next:name/eol", 0); (Expression_semicolon, "method:env", "next:name/eol", 0);
       (Expression_semicolon, "method:env", "next:name/eol", 0)];
    hsemi "cli/tests/plugin_cli.rs" "codex_command_in" 53 false
      [(Let_semicolon, "try", "next:name/eol", 0); (Expression_semicolon, "method:current_dir", "next:name/eol", 0)];
    hsemi "cli/tests/plugin_cli.rs" "configured_local_marketplace" 59 false [];
    hsemi "cli/tests/plugin_cli.rs" "write_plugins_enabled_config" 68 false
      [(Expression_semicolon, "try", "next:name/eol", 0)];
    hsemi "cli/tests/plugin_cli.rs" "write_marketplace_source_with_manifest" 78 false
      [(Expression_semicolon, "try", "next:name/eol", 0); (Expression_semicolon, "try", "next:name/eol", 0);
       (Expression_semicolon, "try", "next:name/eol", 0); (Expression_semicolon, "try", "next:name/eol", 0)];
    hsemi "cli/tests/plugin_cli.rs" "write_marketplace_source" 99 false [];
    hsemi "cli/tests/plugin_cli.rs" "write_marketplace_source_with_explicit_empty_products" 117 false [];
    hsemi "cli/tests/plugin_cli.rs" "setup_local_marketplace" 138 false
      [(Let_semicolon, "try", "next:let/eol", 0); (Let_semicolon, "try", "next:name/eol", 0);
       (Expression_semicolon, "try", "next:name/eol", 0); (Expression_semicolon, "try", "next:let/eol", 0);
       (Let_semicolon, "method:into_owned", "next:name/eol", 0); (Expression_semicolon, "try", "next:name/eol", 0)];
    hsemi "cli/tests/plugin_cli.rs" "setup_unconfigured_local_marketplace" 152 false
      [(Let_semicolon, "try", "next:let/eol", 0); (Let_semicolon, "try", "next:name/eol", 0);
       (Expression_semicolon, "try", "next:name/eol", 0); (Expression_semicolon, "try", "next:name/eol", 0)];
    hsemi "cli/tests/plugin_cli.rs" "setup_local_marketplace_with_explicit_empty_products" 160 false
      [(Let_semicolon, "try", "next:let/eol", 0); (Let_semicolon, "try", "next:name/eol", 0);
       (Expression_semicolon, "try", "next:name/eol", 0); (Expression_semicolon, "try", "next:let/eol", 0);
       (Let_semicolon, "method:into_owned", "next:name/eol", 0); (Expression_semicolon, "try", "next:name/eol", 0)];
    hsemi "cli/tests/plugin_cli.rs" "setup_configured_marketplace_without_manifest" 174 false
      [(Let_semicolon, "try", "next:let/eol", 0); (Let_semicolon, "try", "next:name/eol", 0);
       (Expression_semicolon, "try", "next:let/eol", 0); (Let_semicolon, "method:into_owned", "next:name/eol", 0);
       (Expression_semicolon, "try", "next:name/eol", 0)];
    hsemi "cli/tests/plugin_cli.rs" "setup_configured_marketplace_with_malformed_manifest" 187 false
      [(Let_semicolon, "try", "next:let/eol", 0); (Let_semicolon, "try", "next:name/eol", 0);
       (Expression_semicolon, "try", "next:name/eol", 0); (Expression_semicolon, "try", "next:name/eol", 0);
       (Expression_semicolon, "try", "next:let/eol", 0); (Let_semicolon, "method:into_owned", "next:name/eol", 0);
       (Expression_semicolon, "try", "next:name/eol", 0)];
    hsemi "cli/tests/plugin_cli.rs" "setup_local_marketplace_with_implicit_system_roots" 209 false
      [(Let_semicolon, "try", "next:let/eol", 0); (Let_semicolon, "method:join", "next:name/eol", 0);
       (Expression_semicolon, "try", "next:let/eol", 0); (Let_semicolon, "method:to_string", "next:name/eol", 0);
       (Expression_semicolon, "try", "next:let/eol", 0); (Let_semicolon, "try", "next:let/eol", 0);
       (Let_semicolon, "method:join", "next:name/eol", 0); (Expression_semicolon, "try", "next:let/eol", 0);
       (Let_semicolon, "method:to_string", "next:name/eol", 0); (Expression_semicolon, "try", "next:name/eol", 0)];
    hsemi "cli/tests/plugin_cli.rs" "setup_custom_marketplace_under_implicit_system_root" 244 false
      [(Let_semicolon, "try", "next:name/eol", 0); (Expression_semicolon, "try", "next:let/eol", 0);
       (Let_semicolon, "method:join", "next:name/eol", 0); (Expression_semicolon, "try", "next:let/eol", 0);
       (Let_semicolon, "method:to_string", "next:name/eol", 0); (Expression_semicolon, "try", "next:name/eol", 0)];
    hsemi "cli/tests/plugin_cli.rs" "remove_installed_plugin_config" 264 false
      [(Let_semicolon, "method:join", "next:let/eol", 0); (Let_semicolon, "macro:format", "next:let/eol", 0);
       (Let_semicolon, "try", "next:let/eol", 0); (Let_semicolon, "path-call:new", "next:let/eol", 0);
       (Let_semicolon, "bool", "next:for/eol", 0); (Assignment_semicolon, "bool", "next:continue/eol", 2);
       (Jump_semicolon, "continue", "next:close-brace/eol", 2); (Assignment_semicolon, "bool", "next:close-brace/eol", 2);
       (Expression_semicolon, "method:push", "next:close-brace/eol", 2); (Expression_semicolon, "try", "next:name/eol", 0)];
    hsemi "cli/tests/plugin_cli.rs" "setup_configured_local_marketplace_with_missing_source" 288 false
      [(Let_semicolon, "try", "next:name/eol", 0); (Expression_semicolon, "try", "next:name/eol", 0)];
    hsemi "cli/tests/plugin_cli.rs" "setup_configured_local_marketplace_with_invalid_name" 302 false
      [(Let_semicolon, "try", "next:name/eol", 0); (Expression_semicolon, "try", "next:name/eol", 0)];
    hsemi "cli/tests/plugin_cli.rs" "assert_configured_marketplace_snapshot_failure" 317 false
      [(Expression_semicolon, "method:stderr", "next:body-end/eol", 0)];
    hsemi "cli/tests/plugin_cli.rs" "assert_marketplace_failure" 332 false
      [(Expression_semicolon, "method:stderr", "next:body-end/eol", 0)];
    hsemi "cli/tests/plugin_cli.rs" "assert_plugin_list_succeeds_when_stdout_closes_early" 654 true
      [(Let_semicolon, "try", "next:let/eol", 0); (Let_semicolon, "method:collect", "next:name/eol", 0);
       (Expression_semicolon, "try", "next:let/eol", 0); (Let_semicolon, "method:success", "next:name/eol", 0);
       (Macro_semicolon, "macro:assert", "next:let/eol", 0); (Let_semicolon, "try", "next:let/eol", 0);
       (Let_semicolon, "try", "next:let/eol", 0); (Array_semicolon, "array:number", "next:number/same-line", 0);
       (Let_semicolon, "array", "next:name/eol", 0); (Expression_semicolon, "try", "next:name/eol", 0);
       (Expression_semicolon, "free-call:drop", "next:let/eol", 0); (Let_semicolon, "try", "next:name/eol", 0);
       (Macro_semicolon, "macro:assert", "next:name/eol", 0); (Macro_semicolon, "macro:assert", "next:name/eol", 0)];
    hsemi "cli/tests/plugin_cli.rs" "sample_remote_plugin_bundle" 1194 false
      [(Let_semicolon, "path-call:new", "next:for/eol", 0); (Let_semicolon, "path-call:new_gnu", "next:name/eol", 1);
       (Expression_semicolon, "method:set_size", "next:name/eol", 1); (Expression_semicolon, "method:set_mode", "next:name/eol", 1);
       (Expression_semicolon, "method:set_cksum", "next:name/eol", 1); (Expression_semicolon, "try", "next:close-brace/eol", 1)];
    hsemi "cli/tests/plugin_cli.rs" "new" 1222 true
      [(Let_semicolon, "try", "next:let/eol", 0); (Let_semicolon, "await", "next:name/eol", 0);
       (Expression_semicolon, "try", "next:name/eol", 0); (Expression_semicolon, "try", "next:let/eol", 0);
       (Let_semicolon, "macro:json", "next:name/eol", 0); (Expression_semicolon, "await", "next:name/eol", 0)];
    hsemi "cli/tests/plugin_cli.rs" "write_local_curated_marketplace" 1262 false
      [(Let_semicolon, "method:join", "next:let/eol", 0); (Let_semicolon, "macro:json", "next:name/eol", 0);
       (Expression_semicolon, "try", "next:name/eol", 0); (Expression_semicolon, "try", "next:name/eol", 0);
       (Assignment_semicolon, "macro:json", "next:name/eol", 0); (Expression_semicolon, "try", "next:name/eol", 0)];
    hsemi "cli/tests/plugin_cli.rs" "run" 1295 true [];
    hsemi "cli/tests/plugin_cli.rs" "success" 1309 true
      [(Let_semicolon, "try", "next:name/eol", 0); (Macro_semicolon, "macro:ensure", "next:name/eol", 0)];
    hsemi "cli/tests/plugin_cli.rs" "expected_remote_installation" 1320 false [];

    (* cli/tests/queue.rs *)
    hsemi "cli/tests/queue.rs" "socket_test_home" 31 false
      [(Let_semicolon, "try", "next:let/eol", 0); (Let_semicolon, "try", "next:name/eol", 0)];
    hsemi "cli/tests/queue.rs" "respond_to_queue_request" 40 true
      [(Let_semicolon, "try", "next:let/eol", 0); (Let_semicolon, "try", "next:let/eol", 0);
       (Let_semicolon, "try", "next:name/eol", 0); (Macro_semicolon, "macro:assert_eq", "next:name/eol", 0);
       (Macro_semicolon, "macro:assert_eq", "next:let/eol", 0); (Let_semicolon, "macro:json", "next:name/eol", 0);
       (Expression_semicolon, "try", "next:let/eol", 0); (Let_semicolon, "try", "next:let/eol", 0);
       (Let_semicolon, "try", "next:name/eol", 0); (Macro_semicolon, "macro:assert_eq", "next:let/eol", 0);
       (Let_semicolon, "try", "next:let/eol", 0); (Let_semicolon, "try", "next:name/eol", 0);
       (Macro_semicolon, "macro:assert_eq", "next:name/eol", 0); (Macro_semicolon, "macro:assert_eq", "next:let/eol", 0);
       (Let_semicolon, "control-block:match", "next:name/eol", 0); (Expression_semicolon, "try", "next:if/eol", 0);
       (Let_semicolon, "try", "next:let/eol", 2); (Let_semicolon, "try", "next:name/eol", 2);
       (Macro_semicolon, "macro:assert_eq", "next:name/eol", 2); (Macro_semicolon, "macro:assert_eq", "next:name/eol", 2);
       (Assignment_semicolon, "method:clone", "next:name/eol", 2); (Expression_semicolon, "try", "next:close-brace/eol", 2)];
    hsemi "cli/tests/queue.rs" "run_remote_queue_command" 225 true
      [(Let_semicolon, "try", "next:name/eol", 0); (Expression_semicolon, "try", "next:let/eol", 0);
       (Let_semicolon, "try", "next:let/eol", 0); (Let_semicolon, "macro:format", "next:let/eol", 0);
       (Let_semicolon, "macro:matches", "next:let/eol", 0); (Let_semicolon, "macro:matches", "next:let/eol", 0);
       (Let_semicolon, "method:to_path_buf", "next:let/eol", 0); (Let_semicolon, "try", "next:name/eol", 1);
       (Let_semicolon, "path-call:spawn", "next:let/eol", 0); (Let_semicolon, "control-block:else", "next:let/eol", 0);
       (Let_semicolon, "try", "next:let/eol", 0); (Let_semicolon, "try", "next:name/eol", 0)];
    hsemi "cli/tests/queue.rs" "wait_for_socket" 273 true
      [(Item_semicolon, "use:path:Duration", "next:use/eol", 0); (Item_semicolon, "use:path:timeout", "next:name/eol", 0);
       (Expression_semicolon, "await", "next:close-brace/eol", 2)];
    hsemi "cli/tests/queue.rs" "assert_queue_rejects_daemon_bypass" 991 true
      [(Let_semicolon, "try", "next:let/eol", 0); (Let_semicolon, "path-call:new_for_testing", "next:let/eol", 0);
       (Let_semicolon, "try", "next:name/eol", 0); (Expression_semicolon, "try", "next:let/eol", 0);
       (Let_semicolon, "try", "next:let/eol", 0); (Expression_semicolon, "free-call:drop", "next:close-brace/eol", 2);
       (Let_semicolon, "path-call:spawn", "next:let/eol", 0); (Let_semicolon, "path-call:new", "next:for/eol", 0);
       (Expression_semicolon, "method:env_remove", "next:close-brace/eol", 1); (Let_semicolon, "try", "next:name/eol", 0);
       (Expression_semicolon, "method:abort", "next:name/eol", 0); (Macro_semicolon, "macro:assert", "next:name/eol", 0);
       (Macro_semicolon, "macro:assert", "next:name/eol", 0); (Macro_semicolon, "macro:assert", "next:name/eol", 0)];

    (* cli/tests/rollout_trace.rs *)
    hsemi "cli/tests/rollout_trace.rs" "reduce_with_recording_binary" 333 true
      [(Let_semicolon, "try", "next:name/eol", 0); (Macro_semicolon, "macro:assert", "next:name/eol", 0)];

    (* cli/tests/sandbox_cloud_config.rs *)
    hsemi "cli/tests/sandbox_cloud_config.rs" "run_cloud_sandbox" 253 true
      [(Let_semicolon, "try", "next:let/eol", 0); (Expression_semicolon, "method:arg", "next:close-brace/eol", 1);
       (Jump_semicolon, "return:free-call:Ok", "next:close-brace/eol", 1); (Let_semicolon, "control-block:else", "next:if/eol", 0);
       (Macro_semicolon, "macro:assert", "next:close-brace/eol", 1)];
    hsemi "cli/tests/sandbox_cloud_config.rs" "run_cloud_sandbox_command" 271 true
      [(Let_semicolon, "await", "next:let/eol", 0); (Let_semicolon, "macro:format", "next:let/eol", 0);
       (Let_semicolon, "try", "next:name/eol", 0); (Expression_semicolon, "try", "next:let/eol", 0);
       (Let_semicolon, "try", "next:if/eol", 0); (Macro_semicolon, "macro:eprintln", "next:return/eol", 1);
       (Jump_semicolon, "return:free-call:Ok", "next:close-brace/eol", 1); (Expression_semicolon, "try", "next:name/eol", 0);
       (Expression_semicolon, "await", "next:let/eol", 0); (Let_semicolon, "macro:format", "next:let/eol", 0);
       (Let_semicolon, "path-call:new", "next:name/eol", 0); (Expression_semicolon, "method:arg", "next:name/eol", 0);
       (Expression_semicolon, "free-call:child", "next:let/eol", 0); (Let_semicolon, "try", "next:let/eol", 0);
       (Let_semicolon, "method:collect", "next:let/eol", 0); (Let_semicolon, "path-call:from_utf8_lossy", "next:let/eol", 0);
       (Let_semicolon, "paren", "next:name/eol", 0); (Macro_semicolon, "macro:assert", "next:name/eol", 0);
       (Expression_semicolon, "await", "next:name/eol", 0)];

    (* cli/tests/sandbox_network_proxy.rs *)
    hsemi "cli/tests/sandbox_network_proxy.rs" "sandbox_unavailable" 18 false
      [(Macro_semicolon, "macro:eprintln", "next:return/eol", 1); (Jump_semicolon, "return:free-call:Ok", "next:close-brace/eol", 1);
       (Let_semicolon, "try", "next:if/eol", 1); (Macro_semicolon, "macro:eprintln", "next:return/eol", 2);
       (Jump_semicolon, "return:free-call:Ok", "next:close-brace/eol", 2)];

    (* cli/tests/sandbox_tty.rs *)
    hsemi "cli/tests/sandbox_tty.rs" "run_probe" 93 true
      [(Let_semicolon, "try", "next:let/eol", 0); (Let_semicolon, "path-call:new", "next:let/eol", 0);
       (Let_semicolon, "bool", "next:let/eol", 0); (Expression_semicolon, "method:extend_from_slice", "next:if/eol", 2);
       (Expression_semicolon, "try", "next:name/eol", 3); (Assignment_semicolon, "bool", "next:close-brace/eol", 3);
       (Let_semicolon, "try", "next:let/eol", 0); (Let_semicolon, "path-call:from_utf8_lossy", "next:name/eol", 0);
       (Macro_semicolon, "macro:assert_eq", "next:name/eol", 0); (Macro_semicolon, "macro:assert", "next:name/eol", 0)];

    (* cli/tests/shared_sandbox_launcher.rs *)
    hsemi "cli/tests/shared_sandbox_launcher.rs" "sandbox_available" 29 false
      [(Let_semicolon, "try", "next:if/eol", 0); (Macro_semicolon, "macro:eprintln", "next:return/eol", 1);
       (Jump_semicolon, "return:free-call:Ok", "next:close-brace/eol", 1); (Expression_semicolon, "macro:ensure", "next:name/eol", 0)];
    hsemi "cli/tests/shared_sandbox_launcher.rs" "sandbox_available" 46 false
      [(Let_semicolon, "try", "next:name/eol", 0); (Expression_semicolon, "try", "next:let/eol", 0);
       (Let_semicolon, "try", "next:let/eol", 0); (Let_semicolon, "path-call:from_utf8_lossy", "next:if/eol", 0);
       (Macro_semicolon, "macro:eprintln", "next:return/eol", 1); (Jump_semicolon, "return:free-call:Ok", "next:close-brace/eol", 1);
       (Expression_semicolon, "macro:ensure", "next:name/eol", 0)];
    hsemi "cli/tests/shared_sandbox_launcher.rs" "spawn_launcher" 95 false
      [(Expression_semicolon, "try", "next:name/eol", 0)];
    hsemi "cli/tests/shared_sandbox_launcher.rs" "start_launcher" 111 true
      [(Let_semicolon, "try", "next:let/eol", 0); (Let_semicolon, "try", "next:let/eol", 0);
       (Let_semicolon, "method:lines", "next:name/eol", 0); (Macro_semicolon, "macro:assert_eq", "next:name/eol", 0)];
    hsemi "cli/tests/shared_sandbox_launcher.rs" "next_event" 120 true
      [(Let_semicolon, "try", "next:let/eol", 0); (Let_semicolon, "try", "next:name/eol", 0);
       (Macro_semicolon, "macro:assert_ne", "next:name/eol", 0)];
    hsemi "cli/tests/shared_sandbox_launcher.rs" "stop_launcher" 160 true
      [(Expression_semicolon, "free-call:drop", "next:name/eol", 0); (Macro_semicolon, "macro:assert", "next:name/eol", 0)];

    (* cli/tests/update.rs *)
    hsemi "cli/tests/update.rs" "codex_command" 6 false
      [(Let_semicolon, "path-call:new", "next:name/eol", 0); (Expression_semicolon, "method:env", "next:name/eol", 0)];

    (* cli/tests/worktree.rs *)
    hsemi "cli/tests/worktree.rs" "git" 20 false
      [(Let_semicolon, "try", "next:name/eol", 0); (Expression_semicolon, "macro:ensure", "next:name/eol", 0)];
    hsemi "cli/tests/worktree.rs" "feed" 44 false
      [(Let_semicolon, "path-call:new", "next:for/eol", 0); (Expression_semicolon, "method:push", "next:if/eol", 1);
       (Expression_semicolon, "method:extend_from_slice", "next:name/eol", 2); (Expression_semicolon, "method:clear", "next:close-brace/eol", 2);
       (Expression_semicolon, "method:extend_from_slice", "next:name/eol", 2); (Expression_semicolon, "method:clear", "next:close-brace/eol", 2);
       (Expression_semicolon, "method:remove", "next:close-brace/eol", 3)];
    hsemi "cli/tests/worktree.rs" "rejected_start" 77 true
      [(Let_semicolon, "try", "next:let/eol", 0); (Let_semicolon, "field:stdout_rx", "next:let/eol", 0);
       (Let_semicolon, "field:exit_rx", "next:let/eol", 0); (Let_semicolon, "path-call:new", "next:let/eol", 0);
       (Let_semicolon, "path-call:default", "next:let/eol", 0); (Expression_semicolon, "macro:ensure", "next:return/eol", 5);
       (Jump_semicolon, "return:free-call:Ok", "next:close-brace/eol", 5); (Let_semicolon, "control-block:else", "next:name/eol", 4);
       (Expression_semicolon, "method:push_str", "next:let/eol", 4); (Let_semicolon, "method:feed", "next:if/eol", 4);
       (Expression_semicolon, "try", "next:close-brace/same-line", 5); (Let_semicolon, "await", "next:if/eol", 0);
       (Let_semicolon, "macro:writeln", "next:close-brace/eol", 1); (Expression_semicolon, "method:terminate", "next:close-brace/eol", 1);
       (Macro_semicolon, "macro:assert_ne", "next:name/eol", 0)];
    hsemi "cli/tests/worktree.rs" "worktree_start_and_fork" 151 true
      [(Let_semicolon, "try", "next:let/eol", 0); (Let_semicolon, "try", "next:let/eol", 0);
       (Let_semicolon, "method:into_path_buf", "next:let/eol", 0); (Let_semicolon, "method:join", "next:let/eol", 0);
       (Let_semicolon, "method:join", "next:let/eol", 0); (Let_semicolon, "method:join", "next:for/eol", 0);
       (Expression_semicolon, "try", "next:close-brace/eol", 1); (Expression_semicolon, "try", "next:name/eol", 0);
       (Expression_semicolon, "try", "next:name/eol", 0); (Expression_semicolon, "try", "next:let/eol", 0);
       (Let_semicolon, "await", "next:name/eol", 0); (Expression_semicolon, "try", "next:name/eol", 0);
       (Expression_semicolon, "try", "next:name/eol", 0); (Expression_semicolon, "try", "next:name/eol", 0);
       (Expression_semicolon, "try", "next:name/eol", 0); (Expression_semicolon, "try", "next:name/eol", 0);
       (Expression_semicolon, "try", "next:name/eol", 0); (Expression_semicolon, "try", "next:name/eol", 0);
       (Expression_semicolon, "try", "next:name/eol", 0); (Expression_semicolon, "try", "next:let/eol", 0);
       (Let_semicolon, "try", "next:name/eol", 0); (Expression_semicolon, "macro:ensure", "next:let/eol", 0);
       (Let_semicolon, "method:collect", "next:name/eol", 0); (Expression_semicolon, "method:insert", "next:name/eol", 0);
       (Expression_semicolon, "method:insert", "next:name/eol", 0); (Expression_semicolon, "method:insert", "next:name/eol", 0);
       (Expression_semicolon, "method:insert", "next:name/eol", 0); (Expression_semicolon, "method:insert", "next:name/eol", 0);
       (Expression_semicolon, "method:insert", "next:name/eol", 0); (Expression_semicolon, "method:insert", "next:name/eol", 0);
       (Expression_semicolon, "method:insert", "next:for/eol", 0); (Expression_semicolon, "method:remove", "next:close-brace/eol", 1);
       (Item_semicolon, "struct:StopDaemon", "next:impl/eol", 0); (Let_semicolon, "method:join", "next:name/eol", 1);
       (Expression_semicolon, "try", "next:let/eol", 1); (Let_semicolon, "method:join", "next:name/eol", 1);
       (Expression_semicolon, "try", "next:name/eol", 1); (Expression_semicolon, "try", "next:name/eol", 1);
       (Expression_semicolon, "try", "next:name/eol", 1); (Expression_semicolon, "try", "next:let/eol", 1);
       (Let_semicolon, "path-call:new", "next:name/eol", 1); (Expression_semicolon, "method:args", "next:name/eol", 1);
       (Let_semicolon, "control-block:else", "next:let/eol", 0); (Let_semicolon, "macro-bracket:vec", "next:let/eol", 0);
       (Let_semicolon, "method:value", "next:let/eol", 0); (Let_semicolon, "name:None", "next:let/eol", 0);
       (Let_semicolon, "path-call:new", "next:let/eol", 0); (Let_semicolon, "string", "next:for/eol", 0);
       (Expression_semicolon, "try", "next:name/eol", 2); (Expression_semicolon, "try", "next:name/eol", 2);
       (Expression_semicolon, "try", "next:close-brace/eol", 2); (Let_semicolon, "path-call:unbounded_channel", "next:name/eol", 1);
       (Let_semicolon, "method:send", "next:name/eol", 2); (Expression_semicolon, "await", "next:name/eol", 1);
       (Expression_semicolon, "await", "next:let/eol", 1); (Let_semicolon, "path-call:unbounded_channel", "next:let/eol", 1);
       (Let_semicolon, "try", "next:let/eol", 1); (Let_semicolon, "method:clone", "next:let/eol", 1);
       (Let_semicolon, "method:join", "next:let/eol", 1); (Let_semicolon, "method:clone", "next:name/eol", 1);
       (Let_semicolon, "try", "next:let/eol", 3); (Let_semicolon, "method:to_owned", "next:let/eol", 3);
       (Let_semicolon, "try", "next:let/eol", 3); (Let_semicolon, "try", "next:name/eol", 3);
       (Let_semicolon, "paren", "next:let/eol", 2); (Let_semicolon, "method:send", "next:name/eol", 2);
       (Expression_semicolon, "await", "next:let/eol", 1); (Let_semicolon, "method:clone", "next:let/eol", 1);
       (Let_semicolon, "name:explicit_cd", "next:if/eol", 1); (Expression_semicolon, "method:push", "next:close-brace/eol", 2);
       (Expression_semicolon, "method:extend", "next:close-brace/eol", 2); (Expression_semicolon, "method:extend", "next:close-brace/eol", 2);
       (Expression_semicolon, "method:extend", "next:close-brace/eol", 2); (Expression_semicolon, "method:extend", "next:close-brace/eol", 2);
       (Expression_semicolon, "method:extend", "next:close-brace/eol", 2); (Expression_semicolon, "method:push", "next:if/eol", 1);
       (Let_semicolon, "try", "next:let/eol", 3); (Let_semicolon, "path-call:new_for_testing", "next:name/eol", 3);
       (Expression_semicolon, "try", "next:name/eol", 3); (Expression_semicolon, "try", "next:let/eol", 3);
       (Let_semicolon, "method:clone", "next:name/eol", 3); (Expression_semicolon, "method:extend", "next:let/eol", 3);
       (Let_semicolon, "method:clone", "next:name/eol", 3); (Expression_semicolon, "method:insert", "next:let/eol", 3);
       (Let_semicolon, "try", "next:name/eol", 3); (Macro_semicolon, "macro:assert", "next:close-brace/eol", 3);
       (Let_semicolon, "method:clone", "next:name/eol", 2); (Expression_semicolon, "method:extend", "next:name/eol", 2);
       (Expression_semicolon, "try", "next:name/eol", 2); (Macro_semicolon, "macro:assert", "next:close-brace/eol", 2);
       (Let_semicolon, "method:clone", "next:let/eol", 1); (Let_semicolon, "method:join", "next:let/eol", 1);
       (Let_semicolon, "method:state_db_path", "next:if/eol", 1); (Expression_semicolon, "try", "next:name/eol", 2);
       (Expression_semicolon, "try", "next:name/eol", 2); (Expression_semicolon, "method:insert", "next:close-brace/eol", 2);
       (Let_semicolon, "try", "next:let/eol", 1); (Let_semicolon, "field:session", "next:let/eol", 1);
       (Let_semicolon, "field:stdout_rx", "next:let/eol", 1); (Let_semicolon, "path-call:new", "next:let/eol", 1);
       (Let_semicolon, "path-call:default", "next:let/eol", 1); (Let_semicolon, "try", "next:let/eol", 5);
       (Let_semicolon, "try", "next:let/eol", 5); (Let_semicolon, "method:is_some_and", "next:if/eol", 5);
       (Jump_semicolon, "continue", "next:close-brace/eol", 6); (Jump_semicolon, "return:free-call:Ok", "next:close-brace/eol", 5);
       (Let_semicolon, "try", "next:let/eol", 5); (Let_semicolon, "path-call:from_utf8_lossy", "next:name/eol", 5);
       (Expression_semicolon, "method:push_str", "next:if/eol", 5); (Expression_semicolon, "macro:bail", "next:close-brace/eol", 6);
       (Let_semicolon, "method:feed", "next:if/eol", 5); (Expression_semicolon, "try", "next:close-brace/same-line", 6);
       (Let_semicolon, "await", "next:if/eol", 1); (Macro_semicolon, "macro:assert", "next:let/eol", 2);
       (Let_semicolon, "try", "next:name/eol", 2); (Macro_semicolon, "macro:assert_ne", "next:name/eol", 2);
       (Macro_semicolon, "macro:assert", "next:name/eol", 2); (Macro_semicolon, "macro:assert", "next:name/eol", 2);
       (Macro_semicolon, "macro:assert", "next:continue/eol", 2); (Jump_semicolon, "continue", "next:close-brace/eol", 2);
       (Expression_semicolon, "try", "next:let/eol", 3); (Let_semicolon, "try", "next:loop/eol", 3);
       (Jump_semicolon, "return:free-call:Ok", "next:close-brace/eol", 5); (Let_semicolon, "try", "next:name/eol", 6);
       (Expression_semicolon, "method:push_str", "next:let/eol", 6); (Let_semicolon, "method:feed", "next:if/eol", 6);
       (Expression_semicolon, "try", "next:close-brace/same-line", 7); (Let_semicolon, "control-block:else", "next:if/eol", 1);
       (Expression_semicolon, "try", "next:name/eol", 2); (Let_semicolon, "try", "next:name/eol", 4);
       (Expression_semicolon, "method:push_str", "next:let/eol", 4); (Let_semicolon, "method:feed", "next:if/eol", 4);
       (Expression_semicolon, "try", "next:close-brace/eol", 5); (Expression_semicolon, "try", "next:if/eol", 2);
       (Macro_semicolon, "macro:assert_eq", "next:close-brace/eol", 3); (Expression_semicolon, "try", "next:close-brace/eol", 2);
       (Let_semicolon, "path-call:now", "next:let/eol", 3); (Expression_semicolon, "try", "next:name/eol", 4);
       (Let_semicolon, "control-block:else", "next:name/eol", 3); (Let_semicolon, "try", "next:let/eol", 7);
       (Let_semicolon, "method:any", "next:if/eol", 7); (Jump_semicolon, "return:free-call:Ok", "next:close-brace/same-line", 8);
       (Let_semicolon, "try", "next:name/eol", 7); (Expression_semicolon, "method:push_str", "next:let/eol", 7);
       (Let_semicolon, "method:feed", "next:if/eol", 7); (Expression_semicolon, "try", "next:close-brace/same-line", 8);
       (Expression_semicolon, "try", "next:if/eol", 3); (Macro_semicolon, "macro:assert", "next:close-brace/eol", 4);
       (Let_semicolon, "method:map", "next:name/eol", 1); (Macro_semicolon, "macro:assert", "next:if/eol", 1);
       (Let_semicolon, "macro:writeln", "next:close-brace/eol", 2); (Expression_semicolon, "try", "next:name/eol", 4);
       (Let_semicolon, "try", "next:name/eol", 6); (Expression_semicolon, "method:push_str", "next:close-brace/eol", 6);
       (Expression_semicolon, "try", "next:close-brace/eol", 4); (Expression_semicolon, "try", "next:close-brace/eol", 3);
       (Expression_semicolon, "method:terminate", "next:close-brace/eol", 2); (Let_semicolon, "try", "next:let/eol", 1);
       (Expression_semicolon, "method:push_str", "next:close-brace/eol", 3); (Let_semicolon, "await", "next:let/eol", 1);
       (Let_semicolon, "method:contains", "next:name/eol", 1); (Macro_semicolon, "macro:assert_eq", "next:name/eol", 1);
       (Macro_semicolon, "macro:assert", "next:let/eol", 1); (Let_semicolon, "try", "next:if/eol", 1);
       (Let_semicolon, "method:collect", "next:if/eol", 2); (Let_semicolon, "try", "next:let/eol", 3);
       (Let_semicolon, "index", "next:name/eol", 3); (Macro_semicolon, "macro:assert_eq", "next:close-brace/eol", 3);
       (Let_semicolon, "try", "next:name/eol", 2); (Macro_semicolon, "macro:assert_eq", "next:let/eol", 2);
       (Let_semicolon, "try", "next:let/eol", 2); (Let_semicolon, "path-call:from", "next:if/eol", 2);
       (Expression_semicolon, "method:insert", "next:close-brace/eol", 3); (Expression_semicolon, "method:extend", "next:close-brace/eol", 3);
       (Macro_semicolon, "macro:assert_eq", "next:let/eol", 2); (Let_semicolon, "method:collect", "next:name/eol", 2);
       (Macro_semicolon, "macro:assert_eq", "next:for/eol", 2); (Macro_semicolon, "macro:assert_eq", "next:let/eol", 3);
       (Let_semicolon, "try", "next:let/eol", 3); (Let_semicolon, "index", "next:let/eol", 3);
       (Let_semicolon, "method:clone", "next:name/eol", 3); (Expression_semicolon, "method:insert", "next:match/eol", 3);
       (Expression_semicolon, "method:insert", "next:name/eol", 5); (Expression_semicolon, "method:insert", "next:close-brace/eol", 5);
       (Macro_semicolon, "macro:assert_eq", "next:close-brace/eol", 3); (Macro_semicolon, "macro:assert", "next:close-brace/eol", 2);
       (Let_semicolon, "try", "next:name/eol", 1); (Expression_semicolon, "try", "next:let/eol", 1);
       (Let_semicolon, "method:to_owned", "next:name/eol", 1); (Macro_semicolon, "macro:assert_ne", "next:name/eol", 1);
       (Macro_semicolon, "macro:assert_eq", "next:let/eol", 1); (Let_semicolon, "method:join", "next:if/eol", 1);
       (Let_semicolon, "method:replace", "next:name/eol", 2); (Macro_semicolon, "macro:assert", "next:close-brace/eol", 2);
       (Macro_semicolon, "macro:assert", "next:name/eol", 1); (Macro_semicolon, "macro:assert", "next:if/eol", 1);
       (Macro_semicolon, "macro:assert", "next:close-brace/eol", 2); (Macro_semicolon, "macro:assert_eq", "next:let/eol", 1);
       (Let_semicolon, "method:find", "next:let/eol", 1); (Let_semicolon, "control-block:else", "next:let/eol", 1);
       (Let_semicolon, "control-block:match", "next:name/eol", 1); (Macro_semicolon, "macro:assert_eq", "next:name/eol", 1);
       (Macro_semicolon, "macro:assert", "next:if/eol", 1); (Let_semicolon, "path-call:new_for_testing", "next:let/eol", 2);
       (Let_semicolon, "try", "next:name/eol", 2); (Expression_semicolon, "try", "next:name/eol", 2);
       (Expression_semicolon, "await", "next:let/eol", 2); (Let_semicolon, "method:join", "next:let/eol", 2);
       (Let_semicolon, "try", "next:name/eol", 2); (Expression_semicolon, "try", "next:let/eol", 2);
       (Let_semicolon, "method:join", "next:if/eol", 2); (Expression_semicolon, "try", "next:close-brace/eol", 3);
       (Let_semicolon, "method:len", "next:name/eol", 2); (Expression_semicolon, "await", "next:let/eol", 2);
       (Let_semicolon, "try", "next:name/eol", 2); (Expression_semicolon, "try", "next:name/eol", 2);
       (Macro_semicolon, "macro:assert", "next:name/eol", 2); (Macro_semicolon, "macro:assert_eq", "next:name/eol", 2);
       (Expression_semicolon, "await", "next:if/eol", 2); (Expression_semicolon, "try", "next:close-brace/eol", 3);
       (Let_semicolon, "method:len", "next:name/eol", 2); (Expression_semicolon, "await", "next:let/eol", 2);
       (Let_semicolon, "try", "next:let/eol", 2); (Let_semicolon, "try", "next:let/eol", 2);
       (Let_semicolon, "method:collect", "next:name/eol", 2); (Macro_semicolon, "macro:assert", "next:name/eol", 2);
       (Macro_semicolon, "macro:assert", "next:let/eol", 2); (Let_semicolon, "try", "next:let/eol", 2);
       (Let_semicolon, "try", "next:name/eol", 2); (Macro_semicolon, "macro:assert", "next:let/eol", 2);
       (Let_semicolon, "try", "next:name/eol", 2); (Macro_semicolon, "macro:assert", "next:name/eol", 2);
       (Expression_semicolon, "method:push", "next:name/eol", 2); (Expression_semicolon, "try", "next:if/eol", 2);
       (Expression_semicolon, "try", "next:close-brace/eol", 3); (Expression_semicolon, "method:push", "next:name/eol", 1);
       (Assignment_semicolon, "free-call:Some", "next:name/eol", 1); (Expression_semicolon, "await", "next:close-brace/eol", 1);
       (Expression_semicolon, "try", "next:name/eol", 0); (Expression_semicolon, "try", "next:name/eol", 0);
       (Expression_semicolon, "try", "next:let/eol", 0); (Let_semicolon, "try", "next:let/eol", 0);
       (Let_semicolon, "try", "next:let/eol", 0); (Let_semicolon, "try", "next:let/eol", 0);
       (Let_semicolon, "try", "next:name/eol", 0); (Macro_semicolon, "macro:assert", "next:name/eol", 0);
       (Macro_semicolon, "macro:assert", "next:name/eol", 0); (Macro_semicolon, "macro:assert", "next:name/eol", 0)];
    hsemi "cli/tests/worktree.rs" "drop" 279 false
      [(Let_semicolon, "method:output", "next:body-end/eol", 0)];

    (* exec/tests/event_processor_with_json_output.rs *)
    hsemi "exec/tests/event_processor_with_json_output.rs" "final_answer_events" 1596 false [];
    hsemi "exec/tests/event_processor_with_json_output.rs" "check_streamed_final_message" 1831 false
      [(Let_semicolon, "path-call:new", "next:let/eol", 0); (Let_semicolon, "method:collect_thread_events", "next:let/eol", 0);
       (Let_semicolon, "method:collect_thread_events", "next:name/eol", 0); (Macro_semicolon, "macro:assert_eq", "next:name/eol", 0);
       (Macro_semicolon, "macro:assert_eq", "next:body-end/eol", 0)];

    (* exec/tests/suite/approval_policy.rs *)
    hsemi "exec/tests/suite/approval_policy.rs" "run_exec_with_config" 7 true
      [(Let_semicolon, "free-call:test_codex_exec", "next:name/eol", 0); (Expression_semicolon, "try", "next:let/eol", 0);
       (Let_semicolon, "await", "next:let/eol", 0); (Let_semicolon, "path-call:sse", "next:let/eol", 0);
       (Let_semicolon, "await", "next:let/eol", 0); (Let_semicolon, "method:cmd_with_server", "next:let/eol", 0);
       (Let_semicolon, "try", "next:name/eol", 0); (Macro_semicolon, "macro:assert", "next:name/eol", 0)];
    hsemi "exec/tests/suite/approval_policy.rs" "run_exec_with_auto_review_config" 34 true
      [(Let_semicolon, "try", "next:name/eol", 0)];

    (* exec/tests/suite/completion_backfill_tests.rs *)
    hsemi "exec/tests/suite/completion_backfill_tests.rs" "body_contains" 17 false [];

    (* exec/tests/suite/daybreak.rs *)
    hsemi "exec/tests/suite/daybreak.rs" "started_thread" 9 false
      [(Macro_semicolon, "macro:assert", "next:name/eol", 0)];
    hsemi "exec/tests/suite/daybreak.rs" "configured_daybreak_exec" 225 true
      [(Let_semicolon, "free-call:test_codex_exec", "next:let/eol", 0); (Let_semicolon, "await", "next:let/eol", 0);
       (Let_semicolon, "macro:concat", "next:name/eol", 0); (Expression_semicolon, "try", "next:let/eol", 0);
       (Let_semicolon, "method:join", "next:name/eol", 0); (Expression_semicolon, "try", "next:name/eol", 0);
       (Expression_semicolon, "try", "next:name/eol", 0); (Expression_semicolon, "await", "next:name/eol", 0);
       (Expression_semicolon, "await", "next:name/eol", 0)];

    (* exec/tests/suite/ephemeral.rs *)
    hsemi "exec/tests/suite/ephemeral.rs" "exec_sse_response" 10 false [];
    hsemi "exec/tests/suite/ephemeral.rs" "session_rollout_count" 18 false
      [(Let_semicolon, "method:join", "next:if/eol", 0); (Jump_semicolon, "return:number", "next:close-brace/eol", 1)];

    (* exec/tests/suite/resume.rs *)
    hsemi "exec/tests/suite/resume.rs" "find_session_file_containing_marker" 20 false
      [(Let_semicolon, "control-block:match", "next:if/eol", 1); (Jump_semicolon, "continue", "next:close-brace/eol", 2);
       (Jump_semicolon, "continue", "next:close-brace/eol", 2); (Let_semicolon, "method:path", "next:let/eol", 1);
       (Jump_semicolon, "continue", "next:close-brace/eol", 2); (Let_semicolon, "control-block:else", "next:let/eol", 1);
       (Let_semicolon, "method:lines", "next:if/eol", 1); (Jump_semicolon, "continue", "next:close-brace/eol", 2);
       (Jump_semicolon, "continue", "next:close-brace/eol", 3); (Jump_semicolon, "continue", "next:close-brace/eol", 3);
       (Let_semicolon, "control-block:else", "next:if/eol", 2); (Jump_semicolon, "return:free-call:Some", "next:close-brace/eol", 3)];
    hsemi "exec/tests/suite/resume.rs" "extract_conversation_id" 68 false
      [(Let_semicolon, "method:unwrap", "next:let/eol", 0); (Let_semicolon, "method:lines", "next:let/eol", 0);
       (Let_semicolon, "method:expect", "next:let/eol", 0); (Let_semicolon, "method:expect", "next:name/eol", 0)];
    hsemi "exec/tests/suite/resume.rs" "last_user_image_count" 80 false
      [(Let_semicolon, "method:unwrap_or_default", "next:let/eol", 0); (Let_semicolon, "number", "next:for/eol", 0);
       (Jump_semicolon, "continue", "next:close-brace/eol", 2); (Jump_semicolon, "continue", "next:close-brace/eol", 2);
       (Let_semicolon, "control-block:else", "next:if/eol", 1); (Jump_semicolon, "continue", "next:close-brace/eol", 2);
       (Jump_semicolon, "continue", "next:close-brace/eol", 2); (Let_semicolon, "control-block:else", "next:if/eol", 1);
       (Jump_semicolon, "continue", "next:close-brace/eol", 2); (Jump_semicolon, "continue", "next:close-brace/eol", 2);
       (Jump_semicolon, "continue", "next:close-brace/eol", 2); (Let_semicolon, "control-block:else", "next:name/eol", 1);
       (Assignment_semicolon, "method:count", "next:close-brace/eol", 1)];
    hsemi "exec/tests/suite/resume.rs" "exec_sse_response" 113 false
      [(Let_semicolon, "macro:format", "next:let/eol", 0); (Let_semicolon, "macro:format", "next:name/eol", 0)];
    hsemi "exec/tests/suite/resume.rs" "mount_exec_responses" 123 true [];

    (* exec/tests/suite/sandbox.rs *)
    hsemi "exec/tests/suite/sandbox.rs" "spawn_command_under_sandbox" 15 true
      [(Item_semicolon, "use:path:ExecCapturePolicy", "next:use/eol", 0); (Item_semicolon, "use:path:ExecParams", "next:use/eol", 0);
       (Item_semicolon, "use:path:build_exec_request", "next:use/eol", 0); (Item_semicolon, "use:path:SandboxPermissions", "next:use/eol", 0);
       (Item_semicolon, "use:path:WindowsSandboxLevel", "next:use/eol", 0); (Item_semicolon, "use:path:Stdio", "next:let/eol", 0);
       (Let_semicolon, "free-call:Some", "next:let/eol", 0); (Let_semicolon, "name:None", "next:let/eol", 0);
       (Let_semicolon, "try", "next:let/eol", 0); (Let_semicolon, "try", "next:let/eol", 0);
       (Let_semicolon, "path-call:new", "next:if/eol", 0); (Expression_semicolon, "method:arg0", "next:close-brace/eol", 1);
       (Expression_semicolon, "method:args", "next:let/eol", 0); (Let_semicolon, "try", "next:name/eol", 0);
       (Expression_semicolon, "method:current_dir", "next:name/eol", 0); (Expression_semicolon, "method:env_clear", "next:name/eol", 0);
       (Expression_semicolon, "method:envs", "next:match/eol", 0); (Expression_semicolon, "method:stdin", "next:name/eol", 2);
       (Expression_semicolon, "method:stderr", "next:close-brace/eol", 2); (Expression_semicolon, "method:stderr", "next:close-brace/eol", 2)];
    hsemi "exec/tests/suite/sandbox.rs" "linux_sandbox_test_env" 101 true
      [(Let_semicolon, "try", "next:let/eol", 0); (Let_semicolon, "method:clone", "next:let/eol", 0);
       (Let_semicolon, "path-call:read_only", "next:if/eol", 0); (Jump_semicolon, "return:free-call:Some", "next:close-brace/eol", 1);
       (Macro_semicolon, "macro:eprintln", "next:name/eol", 0)];
    hsemi "exec/tests/suite/sandbox.rs" "can_apply_linux_sandbox_policy" 124 true
      [(Let_semicolon, "await", "next:let/eol", 0); (Jump_semicolon, "return:bool", "next:close-brace/eol", 1);
       (Let_semicolon, "control-block:else", "next:name/eol", 0)];
    hsemi "exec/tests/suite/sandbox.rs" "unix_sock_body" 419 false
      [(Array_semicolon, "array:number", "next:number/same-line", 1); (Let_semicolon, "array", "next:let/eol", 1);
       (Let_semicolon, "path-call:socketpair", "next:name/eol", 1); (Macro_semicolon, "macro:assert_eq", "next:let/eol", 1);
       (Let_semicolon, "string", "next:let/eol", 1); (Let_semicolon, "path-call:write", "next:name/eol", 1);
       (Macro_semicolon, "macro:assert", "next:let/eol", 1); (Array_semicolon, "array:number", "next:number/same-line", 1);
       (Let_semicolon, "array", "next:let/eol", 1); (Let_semicolon, "path-call:recvfrom", "next:name/eol", 1);
       (Macro_semicolon, "macro:assert", "next:let/eol", 1); (Let_semicolon, "index", "next:name/eol", 1);
       (Macro_semicolon, "macro:assert_eq", "next:let/eol", 1); (Array_semicolon, "array:number", "next:number/same-line", 1);
       (Let_semicolon, "array", "next:let/eol", 1); (Let_semicolon, "path-call:socketpair", "next:name/eol", 1);
       (Macro_semicolon, "macro:assert_eq", "next:let/eol", 1); (Let_semicolon, "path-call:write", "next:name/eol", 1);
       (Macro_semicolon, "macro:assert", "next:let/eol", 1); (Array_semicolon, "array:number", "next:number/same-line", 1);
       (Let_semicolon, "array", "next:let/eol", 1); (Let_semicolon, "path-call:recv", "next:name/eol", 1);
       (Macro_semicolon, "macro:assert", "next:let/eol", 1); (Let_semicolon, "path-call:close", "next:let/eol", 1);
       (Let_semicolon, "path-call:close", "next:let/eol", 1); (Let_semicolon, "path-call:close", "next:let/eol", 1);
       (Let_semicolon, "path-call:close", "next:close-brace/eol", 1)];
    hsemi "exec/tests/suite/sandbox.rs" "run_code_under_sandbox" 505 true
      [(Let_semicolon, "try", "next:let/eol", 1); (Let_semicolon, "macro-bracket:vec", "next:let/eol", 1);
       (Let_semicolon, "path:RedirectForShellTool", "next:if/eol", 1); (Expression_semicolon, "method:push", "next:name/eol", 2);
       (Assignment_semicolon, "path:Inherit", "next:close-brace/eol", 2); (Expression_semicolon, "method:push", "next:let/eol", 1);
       (Let_semicolon, "method:expect", "next:let/eol", 1); (Let_semicolon, "method:clone", "next:let/eol", 1);
       (Let_semicolon, "try", "next:let/eol", 1); (Let_semicolon, "try", "next:name/eol", 1);
       (Expression_semicolon, "await", "next:name/eol", 1)];

    (* exec/tests/suite/seatbelt.rs *)
    hsemi "exec/tests/suite/seatbelt.rs" "workspace_fixture" 122 false
      [(Let_semicolon, "method:expect", "next:let/eol", 0); (Let_semicolon, "method:join", "next:name/eol", 0);
       (Expression_semicolon, "method:expect", "next:let/eol", 0); (Let_semicolon, "method:expect", "next:op:(/eol", 0)];
    hsemi "exec/tests/suite/seatbelt.rs" "permission_profile" 133 false
      [(Let_semicolon, "path-call:read_only", "next:name/eol", 0); (Expression_semicolon, "method:push", "next:name/eol", 0);
       (Expression_semicolon, "method:extend", "next:name/eol", 0)];
    hsemi "exec/tests/suite/seatbelt.rs" "denied_glob_profile" 154 false [];
    hsemi "exec/tests/suite/seatbelt.rs" "run_sandboxed_command" 164 true [];
    hsemi "exec/tests/suite/seatbelt.rs" "run_path_command" 184 true [];
    hsemi "exec/tests/suite/seatbelt.rs" "assert_denied_read" 198 true
      [(Let_semicolon, "await", "next:name/eol", 0); (Macro_semicolon, "macro:assert", "next:name/eol", 0);
       (Macro_semicolon, "macro:assert", "next:body-end/eol", 0)];
    hsemi "exec/tests/suite/seatbelt.rs" "assert_file_contents" 212 false
      [(Macro_semicolon, "macro:assert_eq", "next:body-end/eol", 0)];
    hsemi "exec/tests/suite/seatbelt.rs" "run_shell_command" 216 true [];
    hsemi "exec/tests/suite/seatbelt.rs" "run_after_policy_applied" 236 true
      [(Let_semicolon, "method:to_string_lossy", "next:let/eol", 0); (Let_semicolon, "method:join", "next:let/eol", 0);
       (Let_semicolon, "method:join", "next:let/eol", 0); (Let_semicolon, "macro:format", "next:let/eol", 0);
       (Let_semicolon, "macro-bracket:vec", "next:name/eol", 0); (Expression_semicolon, "method:extend", "next:let/eol", 0);
       (Let_semicolon, "method:expect", "next:name/eol", 0); (Expression_semicolon, "await", "next:close-brace/eol", 2);
       (Expression_semicolon, "method:expect", "next:name/eol", 0); (Expression_semicolon, "free-call:setup", "next:name/eol", 0);
       (Expression_semicolon, "method:expect", "next:name/eol", 0)];

    (* exec/tests/suite/server_error_exit.rs *)
    hsemi "exec/tests/suite/server_error_exit.rs" "command" 33 false
      [(Let_semicolon, "method:cmd_with_server", "next:let/eol", 0); (Let_semicolon, "path-call:new", "next:name/eol", 0);
       (Expression_semicolon, "method:kill_on_drop", "next:match/eol", 0); (Control_semicolon, "control-block:match", "next:name/eol", 0)];
    hsemi "exec/tests/suite/server_error_exit.rs" "check_sigterm_cleanup" 102 true
      [(Item_semicolon, "use:path:Command", "next:use/eol", 0); (Item_semicolon, "use:path:timeout_at", "next:name/eol", 0);
       (Expression_semicolon, "macro:skip_if_no_network", "next:name/eol", 0); (Expression_semicolon, "macro:skip_if_sandbox", "next:let/eol", 0);
       (Let_semicolon, "free-call:test_codex_exec", "next:let/eol", 0); (Let_semicolon, "await", "next:let/eol", 0);
       (Let_semicolon, "method:join", "next:name/eol", 0); (Macro_semicolon, "macro:assert", "next:let/eol", 0);
       (Let_semicolon, "try", "next:let/eol", 0); (Let_semicolon, "method:repeat", "next:let/eol", 0);
       (Let_semicolon, "macro:json", "next:name/eol", 0); (Expression_semicolon, "await", "next:let/eol", 0);
       (Let_semicolon, "method:command", "next:name/eol", 0); (Expression_semicolon, "method:args", "next:name/eol", 0);
       (Expression_semicolon, "method:arg", "next:let/eol", 0); (Let_semicolon, "try", "next:name/eol", 0);
       (Expression_semicolon, "macro-block:select", "next:let/eol", 0); (Let_semicolon, "control-block:match", "next:name/eol", 0);
       (Array_semicolon, "array:number", "next:number/same-line", 0); (Expression_semicolon, "try", "next:let/eol", 0);
       (Let_semicolon, "method:to_string", "next:name/eol", 0); (Macro_semicolon, "macro:assert", "next:let/eol", 0);
       (Let_semicolon, "path-call:from_secs", "next:name/eol", 0); (Macro_semicolon, "macro:assert_eq", "next:name/eol", 0);
       (Macro_semicolon, "macro:assert_eq", "next:name/eol", 0)];

    (* exec/tests/suite/worktree.rs *)
    hsemi "exec/tests/suite/worktree.rs" "git" 24 false
      [(Let_semicolon, "try", "next:name/eol", 0); (Macro_semicolon, "macro:assert", "next:name/eol", 0)];
    hsemi "exec/tests/suite/worktree.rs" "started_thread" 43 false
      [(Macro_semicolon, "macro:assert", "next:let/eol", 0); (Let_semicolon, "try", "next:name/eol", 0)];
  ]


let live_helper_semicolon_case_count =
  List.length live_helper_semicolon_cases

let key file name line =
  file ^ "\t" ^ name ^ "\t" ^ string_of_int line

let row_keys =
  List.sort String.compare
    (List.map
       (fun c -> key c.hsemi_file c.hsemi_name c.hsemi_line)
       live_helper_semicolon_cases)

let all_entries =
  List.concat_map (fun c -> c.hsemi_entries)
    live_helper_semicolon_cases

let kind_count kind =
  List.length
    (List.filter (fun (k, _, _, _) -> k = kind)
       all_entries)

let kind_cases kind =
  List.length
    (List.filter
       (fun c ->
         List.exists (fun (k, _, _, _) -> k = kind)
           c.hsemi_entries)
       live_helper_semicolon_cases)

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

let kind_subject_count kind subject =
  List.length
    (List.filter
       (fun (k, s, _, _) -> k = kind && s = subject)
       all_entries)

let kind_subject_contains_count kind needle =
  List.length
    (List.filter
       (fun (k, s, _, _) -> k = kind && contains s needle)
       all_entries)

let detail_contains_count needle =
  List.length
    (List.filter
       (fun (_, _, d, _) -> contains d needle)
       all_entries)

let distinct strings =
  List.length (List.sort_uniq String.compare strings)

let domain_entries domain =
  List.fold_left
    (fun acc c ->
      acc
      + if domain_of_file c.hsemi_file = domain then
          List.length c.hsemi_entries
        else 0)
    0 live_helper_semicolon_cases

let domain_kind_count domain kind =
  List.fold_left
    (fun acc c ->
      acc
      + if domain_of_file c.hsemi_file = domain then
          List.length
            (List.filter
               (fun (k, _, _, _) -> k = kind)
               c.hsemi_entries)
        else 0)
    0 live_helper_semicolon_cases

let domain_rows domain =
  List.length
    (List.filter
       (fun c -> domain_of_file c.hsemi_file = domain)
       live_helper_semicolon_cases)

let domain_cases_with_entries domain =
  List.length
    (List.filter
       (fun c ->
         domain_of_file c.hsemi_file = domain
         && c.hsemi_entries <> [])
       live_helper_semicolon_cases)

let cases_with_kind_count n =
  List.length
    (List.filter
       (fun c ->
         List.length
           (List.sort_uniq compare
              (List.map (fun (k, _, _, _) -> k)
                 c.hsemi_entries))
         = n)
       live_helper_semicolon_cases)

let entries_of_async async_ =
  List.fold_left
    (fun acc c ->
      acc
      + if c.hsemi_async = async_ then
          List.length c.hsemi_entries
        else 0)
    0 live_helper_semicolon_cases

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
              c.hsemi_entries)))
    0 live_helper_semicolon_cases

let depth_count n =
  List.length
    (List.filter (fun (_, _, _, d) -> d = n)
       all_entries)


let live_helper_semicolon_goldens_check () =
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
  let round56_keys =
    List.sort String.compare
      (List.map
         (fun c ->
           let open
             Codex_cli_live_test_helper_trailing_comma_surface
           in
           key c.htrl_file c.htrl_name c.htrl_line)
         Codex_cli_live_test_helper_trailing_comma_surface
         .live_helper_trailing_comma_cases)
  in
  [
    ( "141 helper rows, set equals round-20 Helper_fn \
       registry and round-56 rows",
      live_helper_semicolon_case_count = 141
      && row_keys = registry_keys
      && row_keys = round56_keys );
    ( "row order and async flags agree with round 56, \
       55 async",
      List.length
        (List.filter (fun c -> c.hsemi_async)
           live_helper_semicolon_cases)
      = 55
      && List.for_all2
           (fun c d ->
             let open
               Codex_cli_live_test_helper_trailing_comma_surface
             in
             c.hsemi_file = d.htrl_file
             && c.hsemi_name = d.htrl_name
             && c.hsemi_line = d.htrl_line
             && c.hsemi_async = d.htrl_async)
           live_helper_semicolon_cases
           Codex_cli_live_test_helper_trailing_comma_surface
           .live_helper_trailing_comma_cases );
    ( "1245 entries in 125 helpers, 16 spelling none",
      List.length all_entries = 1245
      && List.length
           (List.filter
              (fun c -> c.hsemi_entries <> [])
              live_helper_semicolon_cases)
         = 125 );
    ( "async 871 against sync 374 entries, 49 async \
       and 76 sync helpers carrying",
      entries_of_async true = 871
      && entries_of_async false = 374
      && List.length
           (List.filter
              (fun c -> c.hsemi_async && c.hsemi_entries <> [])
              live_helper_semicolon_cases)
         = 49
      && List.length
           (List.filter
              (fun c ->
                (not c.hsemi_async) && c.hsemi_entries <> [])
              live_helper_semicolon_cases)
         = 76 );
    ( "993 integration, 178 exec, 45 support, 29 doctor \
       entries",
      domain_entries Integration_helper = 993
      && domain_entries Exec_helper = 178
      && domain_entries Support_helper = 45
      && domain_entries Doctor_helper = 29 );
    ( "95/32/5/9 rows, 87/24/5/9 carrying entries by \
       domain",
      domain_rows Integration_helper = 95
      && domain_rows Exec_helper = 32
      && domain_rows Doctor_helper = 5
      && domain_rows Support_helper = 9
      && domain_cases_with_entries Integration_helper
         = 87
      && domain_cases_with_entries Exec_helper = 24
      && domain_cases_with_entries Doctor_helper = 5
      && domain_cases_with_entries Support_helper
         = 9 );
    ( "39 files define helpers, 38 carry entries",
      distinct
        (List.map (fun c -> c.hsemi_file)
           live_helper_semicolon_cases)
      = 39
      && distinct
           (List.map (fun c -> c.hsemi_file)
              (List.filter
                 (fun c -> c.hsemi_entries <> [])
                 live_helper_semicolon_cases))
         = 38 );
    ( "max 248 entries in one helper, top two hold 480",
      max_entries None = 248
      && List.fold_left
           (fun acc c ->
             acc
             + if
                 c.hsemi_name = "worktree_start_and_fork"
                 || c.hsemi_name = "daemon_startup"
               then List.length c.hsemi_entries
               else 0)
           0 live_helper_semicolon_cases
         = 480 );
    ( "Let_semicolon 566 in 113: try tail 198, method \
       141, path-call 80, control-block 41",
      kind_count Let_semicolon = 566
      && kind_cases Let_semicolon = 113
      && kind_subject_count Let_semicolon "try"
         = 198
      && kind_subject_contains_count Let_semicolon
           "method:"
         = 141
      && kind_subject_contains_count Let_semicolon
           "path-call:"
         = 80
      && kind_subject_contains_count Let_semicolon
           "control-block:"
         = 41 );
    ( "Expression_semicolon 417 in 87: method 178, try \
       176, await 39, macro 17",
      kind_count Expression_semicolon = 417
      && kind_cases Expression_semicolon = 87
      && kind_subject_contains_count Expression_semicolon
           "method:"
         = 178
      && kind_subject_count Expression_semicolon "try"
         = 176
      && kind_subject_count Expression_semicolon "await"
         = 39
      && kind_subject_contains_count Expression_semicolon
           "macro:"
         = 17 );
    ( "Macro_semicolon 177 in 42: assert 68, assert_eq \
       58, ensure 37, eprintln 7",
      kind_count Macro_semicolon = 177
      && kind_cases Macro_semicolon = 42
      && kind_subject_count Macro_semicolon "macro:assert" = 68
      && kind_subject_count Macro_semicolon "macro:assert_eq" = 58
      && kind_subject_count Macro_semicolon "macro:ensure" = 37
      && kind_subject_count Macro_semicolon "macro:eprintln" = 7
      && kind_subject_count Macro_semicolon "macro:assert_ne" = 6
      && kind_subject_count Macro_semicolon "macro:bail" = 1 );
    ( "Jump_semicolon 48 in 21, never depth 0: continue \
       23, return Ok 17, break 3",
      kind_count Jump_semicolon = 48
      && kind_cases Jump_semicolon = 21
      && subject_count "continue" = 23
      && subject_count "return:free-call:Ok" = 17
      && subject_count "break" = 3
      && List.for_all
           (fun (k, _, _, d) ->
             k <> Jump_semicolon || d >= 1)
           all_entries );
    ( "Assignment 16, Item 14 with use 12, Array 6, \
       Control 1 the match statement",
      kind_count Assignment_semicolon = 16
      && kind_cases Assignment_semicolon = 10
      && kind_count Item_semicolon = 14
      && subject_contains_count "use:" = 12
      && subject_count "struct:StopDaemon" = 1
      && kind_count Array_semicolon = 6
      && kind_cases Array_semicolon = 3
      && subject_count "array:number" = 6
      && kind_count Control_semicolon = 1
      && subject_count "control-block:match" = 13 );
    ( "subjects try 374, method 324, macro 228, \
       path-call 81, await 64, control-block 42",
      subject_count "try" = 374
      && subject_contains_count "method:" = 324
      && subject_contains_count "macro:" = 228
      && subject_contains_count "path-call:" = 81
      && subject_count "path-call:new" = 41
      && subject_count "await" = 64
      && subject_contains_count "control-block:" = 42
      && subject_count "control-block:else" = 29 );
    ( "details next:name/eol 524, next:let/eol 369, \
       close-brace 178, if 88, body-end 11",
      detail_count "next:name/eol" = 524
      && detail_count "next:let/eol" = 369
      && detail_count "next:close-brace/eol" = 178
      && detail_count "next:if/eol" = 88
      && detail_count "next:for/eol" = 18
      && detail_count "next:body-end/eol" = 11
      && detail_contains_count "/eol" = 1234
      && detail_contains_count "/same-line" = 11
      && detail_count "next:number/same-line" = 6 );
    ( "one kind 22 helpers, two 70, three 17, four 13, \
       five 1, six 2, empty 16",
      cases_with_kind_count 1 = 22
      && cases_with_kind_count 2 = 70
      && cases_with_kind_count 3 = 17
      && cases_with_kind_count 4 = 13
      && cases_with_kind_count 5 = 1
      && cases_with_kind_count 6 = 2
      && cases_with_kind_count 0 = 16 );
    ( "162 distinct subjects, try 374 the mode; 19 \
       distinct details",
      distinct (List.map (fun (_, s, _, _) -> s)
                  all_entries)
      = 162
      && subject_count "try" = 374
      && subject_count "method:join" = 43
      && distinct (List.map (fun (_, _, d, _) -> d)
                     all_entries)
         = 19 );
    ( "doctor let and expression only; support no \
       assignment or item; control exec only",
      domain_kind_count Doctor_helper Macro_semicolon
      = 0
      && domain_kind_count Doctor_helper Let_semicolon
         = 14
      && domain_kind_count Doctor_helper
           Expression_semicolon
         = 15
      && domain_kind_count Support_helper
           Assignment_semicolon
         = 0
      && domain_kind_count Support_helper Item_semicolon
         = 0
      && domain_kind_count Exec_helper Control_semicolon
         = 1
      && domain_kind_count Integration_helper
           Let_semicolon
         = 434 );
    ( "brace depth 0/1/2/3/4/5/6/7/8/9 as \
       625/242/180/77/17/56/22/12/13/1",
      depth_count 0 = 625
      && depth_count 1 = 242
      && depth_count 2 = 180
      && depth_count 3 = 77
      && depth_count 4 = 17
      && depth_count 5 = 56
      && depth_count 6 = 22
      && depth_count 7 = 12
      && depth_count 8 = 13
      && depth_count 9 = 1 );
  ]
