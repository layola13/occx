(* Cli completeness deepening round 52: live-test
   helper-body brace-block surface (2026-12-25;
   upstream 52baeae).

   Remaining untranscribed cli surface was 0; rounds
   20/22/24/26-51 transcribed the helper definitions,
   imports, attributes and helper-body async/time,
   filesystem, JSON, network, environment/
   configuration, process-launch, assertion/failure,
   text, collection/iterator, conversion/ownership,
   control-flow, macro-invocation, scalar-literal,
   binding, value-operator, projection, method-call,
   free/path-call, constructor/variant, borrow/
   reference, closure, aggregate, explicit-type,
   postfix-operator, named-entry and pattern
   surfaces, but no round extracted the brace blocks
   the 141 helper fns themselves spell -- every
   if/else/for/while/loop/match/arm/closure/async/
   unsafe/let-else/plain/macro/impl block, each
   previously counted only as the keyword, pattern
   or closure of its own round's taxonomy (round 36
   kept the branching keywords, round 46 the
   closures, round 51 the arm patterns).  This
   module transcribes that surface 1:1 per helper,
   in body order, over all 67 live-test .rs files
   (string/comment/raw-string aware, nested fn
   bodies excluded from their parent and counted in
   their own row, closure bodies included, attribute
   spans excluded; the fn census reconciles exactly
   565 = 424 cases + 141 helpers, the (file, name,
   line) row set and order equal the round-20
   Helper_fn set and the round-51 rows exactly with
   async agreement): 380 entries in 53 helpers, the
   other 88 spelling no brace block in-body (their
   bodies are straight-line or expression-bodied
   closures only).  Async-led: 33 of 55 async
   helpers carry entries (305) against 20 of 86
   sync (75).  Domains integration 329 entries in
   34 helpers, exec 34/11, support 11/5, doctor
   6/3; 39 files define helpers, 21 carry entries;
   max 123 in daemon_startup, then
   worktree_start_and_fork 99 -- the two scenario
   helpers hold 222 of the 380.  The subject is the
   block introducer as written (the keyword, the
   macro name, the match scrutinee or arm parent
   head, the closure parameter head, the let-else
   pattern head), the detail is the condition/
   iterable/parent/diverge form with +flags where
   spelled, the int is the brace depth of the
   opening brace inside the helper body (0 at body
   top level; struct and json! braces count, so it
   is syntactic nesting, not block nesting alone).
   Braces that are not blocks stay out: json!
   object braces, struct literal/pattern braces,
   the insta settings brace, the one use-group
   brace and the one nested-fn brace (reconciled
   below); an if/else spelled inside a json! array
   value is a real block and is entered.

   - If_block 193 in 34 helpers (155 async against
     38 sync, the dispatch spine): plain condition
     61, has-else 74, else-if 33, and 34, negated
     23, let 18, matches! 16, or 12, cfg! 6 -- every
     flag count reproducing round 36 term for term.
     Else_block 41 in 10 (37 async): the else
     keywords reconcile exactly as 88 = 41 else
     blocks + 33 else-if heads + 14 let-else
     blocks.  Let_else_block 14 in 8: Some 9, Ok 4,
     the one array pattern; diverge continue 6,
     return/break 3 each, anyhow::bail and
     anyhow::ensure 1 each.
   - Loops: For_block 25 in 14 (iterable
     array-literal 17, name 3, call/path 2 each,
     the one &mut borrow drain; doctor's 3 entries
     are all for blocks), While_block 9 in 7
     (negated 6, let 3, one negated-and), Loop_block
     10 in 7, none labelled.  Match_block 15 in 10
     (arms 2 x8, 3 x5, 4 x2, 39 arms in all;
     scrutinee change 3, initial/mode 2 each),
     Arm_block 16 in 7: 10 select! branches and 6
     match arms spell a brace block, the other 38
     arms are expression-bodied.
   - Closure_block 25 in 8, all integration (the
     brace-bodied share of round 46's 119 closures,
     the other 94 expression-bodied): empty
     parameter 4, request/path 3 each, typed 5
     (4 of them move wiremock responders), the one
     tuple parameter.  Async_block 17 in 11, every
     one in an async helper (async move 2, the
     timeout/spawn futures), Macro_block 8 in 6
     (tokio::select! 7, insta allow_duplicates 1),
     Plain_block 4 in 3 (2 statement blocks around
     copy_executable, the with_settings! snapshot
     block, 1 nested block in a for body),
     Unsafe_block 2 in 2, both sync, Impl_block 1
     (impl Drop for StopDaemon inside
     worktree_start_and_fork).
     42 distinct subjects, if 193 the mode, 21
     singletons; 62 distinct details, cond:plain 61
     the mode.  Brace depth 0 holds 120 entries, 1
     holds 117, 2 holds 54, 3 holds 23, 4 holds 33,
     5 holds 20, 6 and 7 hold 6 each, 8 the one
     deepest.  Kinds per helper: 23 carry one kind,
     10 two, 12 three, 4 four, 1 five, 1 six, 2
     eleven (the scenario helpers, missing only
     unsafe/impl and unsafe/plain respectively); no
     helper spells all fourteen.

   Outside the taxonomy, counted here: the 487
   opening braces of the 141 bodies reconcile
   exactly as 380 block entries + 76 json! object
   braces + 27 struct-literal braces + 1 struct-
   pattern brace + 1 insta settings brace + 1
   use-group brace (use base64::{..} in
   daemon_startup) + 1 nested-fn brace (the Drop
   impl's drop, entered in its own row); the 196
   if keywords as 193 If_block plus round 36's 3
   guard ifs, which spell no block; the 88 else
   keywords as above.  Recheck of rounds
   36/44/46/50/51 against this extractor
   (registered, earlier rounds not rewritten):
   round 36's If 193, For 25, While 9, Loop 10,
   Match 15 with 39 arms, Let_else 14, else 88,
   guard-if 3 and every condition flag reproduce;
   round 44/50's 28 struct owner spans as the 27
   struct-literal plus 1 struct-pattern braces
   excluded here; round 46's 119 closures as 25
   Closure_block plus 94 expression bodies, round
   51's 39 match-arm and 14 select-arm patterns as
   the parents of the 6 + 10 Arm_block entries,
   its 19 if-let patterns inside the 18 let-flagged
   If_block entries (one let-chain spells two).
   The漏登记 is the block layer itself: 380 blocks
   no round registered as a surface, in particular
   the 41 else blocks, the 17 async blocks and the
   16 arm blocks.  No production deviation found
   this round (test-only surface, no production cli
   code touched).  Goldens cross-check the row set
   against the round-20 Helper_fn registry and the
   round-51 rows (exact set and order equality on
   file/name/line, async agreement), pin every
   kind, subject and flag shape, per-domain splits
   and depths.  Nothing here runs a test; live
   replay of the 424 stays with the differential
   loop.

   Reuse: ococ has no codex live-test surface;
   nothing carried verbatim per lion criterion, no
   link to ocaml_opencode_lib.  New-write share:
   100% (helper block data is upstream semantics
   copied 1:1; introducers, forms and counts only,
   no string or fixture values). *)

type helper_block_kind =
  | If_block
  | Else_block
  | For_block
  | Closure_block
  | Async_block
  | Arm_block
  | Match_block
  | Let_else_block
  | Loop_block
  | While_block
  | Macro_block
  | Plain_block
  | Unsafe_block
  | Impl_block

type helper_block_domain =
  | Doctor_helper
  | Integration_helper
  | Exec_helper
  | Support_helper

type live_helper_block_case = {
  hblk_file : string;
  hblk_name : string;
  hblk_line : int;
  hblk_async : bool;
  hblk_entries :
    (helper_block_kind * string * string * int) list;
      (* kind, introducer head, form detail, brace
         depth, in body order *)
}

let hblk file name line async_ entries =
  {
    hblk_file = file;
    hblk_name = name;
    hblk_line = line;
    hblk_async = async_;
    hblk_entries = entries;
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

let live_helper_block_cases =
  [


    (* cli/tests/app_server.rs *)
    hblk "cli/tests/app_server.rs" "codex_command" 14 false [];

    (* cli/tests/app_server_daemon/package.rs *)
    hblk "cli/tests/app_server_daemon/package.rs" "packaged_daemon_launch" 21 false
      [(If_block, "if", "cond:and+has-else", 0);
       (Else_block, "else", "form:else", 0);
       (For_block, "for", "iter:array-literal", 0);
       (For_block, "for", "iter:array-literal", 0);
       (If_block, "if", "cond:cfg+has-else", 0);
       (If_block, "if", "cond:else-if+cfg+has-else", 0);
       (Else_block, "else", "form:else", 0);
       (If_block, "if", "cond:and", 0);
       (If_block, "if", "cond:plain", 0);
       (If_block, "if", "cond:plain", 1);
       (For_block, "for", "iter:array-literal", 2);
       (Match_block, "initial", "arms:2", 0);
       (Match_block, "initial", "arms:2", 0);
       (Arm_block, "initial", "parent:match", 1);
       (If_block, "if", "cond:plain", 0);
       (If_block, "if", "cond:plain", 1);
       (If_block, "if", "cond:plain", 1);
       (If_block, "if", "cond:let", 1);
       (If_block, "if", "cond:plain", 1);
       (If_block, "if", "cond:plain", 0)];

    (* cli/tests/app_server_daemon/support.rs *)
    hblk "cli/tests/app_server_daemon/support.rs" "new" 24 false
      [(If_block, "if", "cond:cfg+has-else", 0);
       (Else_block, "else", "form:else", 0);
       (Plain_block, "block", "ctx:stmt", 0);
       (If_block, "if", "cond:plain", 0)];
    hblk "cli/tests/app_server_daemon/support.rs" "command" 75 false [];
    hblk "cli/tests/app_server_daemon/support.rs" "lifecycle" 81 false [];
    hblk "cli/tests/app_server_daemon/support.rs" "pid" 94 false [];
    hblk "cli/tests/app_server_daemon/support.rs" "drop" 104 false
      [(If_block, "if", "cond:let", 0);
       (If_block, "if", "cond:let", 0)];
    hblk "cli/tests/app_server_daemon/support.rs" "signal" 116 false
      [(Unsafe_block, "unsafe", "form:unsafe", 0)];
    hblk "cli/tests/app_server_daemon/support.rs" "wait_for_exit" 126 false
      [(Loop_block, "loop", "form:loop", 0);
       (If_block, "if", "cond:negated+or", 1)];

    (* cli/tests/app_server_daemon_windows.rs *)
    hblk "cli/tests/app_server_daemon_windows.rs" "drop" 56 false [];

    (* cli/tests/cloud_config.rs *)
    hblk "cli/tests/cloud_config.rs" "for_backend" 59 true
      [(If_block, "if", "cond:or", 0)];
    hblk "cli/tests/cloud_config.rs" "new" 105 true
      [(Let_else_block, "Some", "diverge:return", 0)];
    hblk "cli/tests/cloud_config.rs" "command" 142 false [];
    hblk "cli/tests/cloud_config.rs" "output" 160 true [];
    hblk "cli/tests/cloud_config.rs" "assert_user_config_unchanged" 173 false
      [];
    hblk "cli/tests/cloud_config.rs" "mock_startup_bundle" 475 true
      [(Closure_block, "contents", "form:closure+typed", 0)];
    hblk "cli/tests/cloud_config.rs" "successful_json" 535 true [];
    hblk "cli/tests/cloud_config.rs" "check_registration" 764 true
      [(If_block, "if", "cond:let", 0)];

    (* cli/tests/common/remote_exec.rs *)
    hblk "cli/tests/common/remote_exec.rs" "start" 38 true
      [(Async_block, "async", "form:async", 0);
       (While_block, "while", "cond:negated", 1)];
    hblk "cli/tests/common/remote_exec.rs" "caller_command" 109 false [];

    (* cli/tests/daemon_startup.rs *)
    hblk "cli/tests/daemon_startup.rs" "check_terminal_resume_procfs" 16 false
      [(For_block, "for", "iter:array-literal", 0)];
    hblk "cli/tests/daemon_startup.rs" "daemon_startup" 241 true
      [(If_block, "if", "cond:plain", 0);
       (If_block, "if", "cond:has-else", 0);
       (Else_block, "else", "form:else", 0);
       (If_block, "if", "cond:has-else", 0);
       (If_block, "if", "cond:else-if+has-else", 0);
       (If_block, "if", "cond:else-if+has-else", 0);
       (Else_block, "else", "form:else", 0);
       (If_block, "if", "cond:has-else", 0);
       (If_block, "if", "cond:else-if+let+has-else", 0);
       (If_block, "if", "cond:else-if+has-else", 0);
       (If_block, "if", "cond:else-if+matches+and+or+has-else", 0);
       (If_block, "if", "cond:else-if+has-else", 0);
       (Else_block, "else", "form:else", 0);
       (If_block, "if", "cond:has-else", 0);
       (If_block, "if", "cond:else-if+has-else", 0);
       (Else_block, "else", "form:else", 0);
       (If_block, "if", "cond:negated+and", 0);
       (For_block, "for", "iter:array-literal", 0);
       (If_block, "if", "cond:plain", 0);
       (If_block, "if", "cond:matches", 0);
       (Closure_block, "key", "form:closure", 1);
       (If_block, "if", "cond:matches+or", 0);
       (If_block, "if", "cond:cfg+has-else", 1);
       (Else_block, "else", "form:else", 1);
       (If_block, "if", "cond:plain", 1);
       (If_block, "if", "cond:has-else", 2);
       (Else_block, "else", "form:else", 2);
       (Async_block, "async", "form:async", 0);
       (If_block, "if", "cond:matches+and+or+has-else", 1);
       (If_block, "if", "cond:plain", 2);
       (Else_block, "else", "form:else", 1);
       (If_block, "if", "cond:has-else", 1);
       (If_block, "if", "cond:else-if+matches+has-else", 1);
       (If_block, "if", "cond:plain", 2);
       (If_block, "if", "cond:else-if+has-else", 1);
       (If_block, "if", "cond:else-if+has-else", 1);
       (If_block, "if", "cond:else-if+has-else", 1);
       (If_block, "if", "cond:else-if+has-else", 1);
       (If_block, "if", "cond:plain", 2);
       (If_block, "if", "cond:else-if+has-else", 1);
       (If_block, "if", "cond:else-if+has-else", 1);
       (If_block, "if", "cond:else-if+has-else", 1);
       (If_block, "if", "cond:has-else", 2);
       (Else_block, "else", "form:else", 2);
       (If_block, "if", "cond:else-if+has-else", 1);
       (If_block, "if", "cond:else-if+has-else", 1);
       (If_block, "if", "cond:else-if+and+or+has-else", 1);
       (If_block, "if", "cond:let", 2);
       (If_block, "if", "cond:else-if+has-else", 1);
       (If_block, "if", "cond:else-if+has-else", 1);
       (If_block, "if", "cond:and+has-else", 2);
       (Else_block, "else", "form:else", 2);
       (Match_block, "command", "arms:4", 2);
       (If_block, "if", "cond:has-else", 2);
       (Else_block, "else", "form:else", 2);
       (If_block, "if", "cond:has-else", 3);
       (Else_block, "else", "form:else", 3);
       (If_block, "if", "cond:else-if+has-else", 1);
       (If_block, "if", "cond:else-if+has-else", 1);
       (Else_block, "else", "form:else", 1);
       (If_block, "if", "cond:has-else", 2);
       (Else_block, "else", "form:else", 2);
       (If_block, "if", "cond:has-else", 2);
       (Else_block, "else", "form:else", 2);
       (If_block, "if", "cond:cfg+and+has-else", 1);
       (Else_block, "else", "form:else", 1);
       (If_block, "if", "cond:has-else", 1);
       (Else_block, "else", "form:else", 1);
       (Async_block, "async", "form:async", 1);
       (Loop_block, "loop", "form:loop", 2);
       (Macro_block, "select", "form:macro", 3);
       (Arm_block, "select", "parent:macro", 4);
       (Let_else_block, "Some", "diverge:break", 3);
       (If_block, "if", "cond:plain", 3);
       (For_block, "for", "iter:borrow", 3);
       (If_block, "if", "cond:negated+and", 4);
       (If_block, "if", "cond:and", 3);
       (If_block, "if", "cond:let+and+has-else", 3);
       (If_block, "if", "cond:and", 4);
       (If_block, "if", "cond:negated", 5);
       (Closure_block, "part", "form:closure", 4);
       (If_block, "if", "cond:and+or", 4);
       (If_block, "if", "cond:plain", 4);
       (If_block, "if", "cond:plain", 5);
       (If_block, "if", "cond:and", 5);
       (If_block, "if", "cond:and+or", 5);
       (If_block, "if", "cond:and", 4);
       (If_block, "if", "cond:has-else", 5);
       (Else_block, "else", "form:else", 5);
       (If_block, "if", "cond:and+has-else", 4);
       (Else_block, "else", "form:else", 4);
       (If_block, "if", "cond:else-if+and", 3);
       (If_block, "if", "cond:plain", 4);
       (If_block, "if", "cond:matches", 4);
       (If_block, "if", "cond:plain", 4);
       (If_block, "if", "cond:plain", 4);
       (Plain_block, "block", "ctx:arg+macro:with_settings", 5);
       (If_block, "if", "cond:has-else", 4);
       (If_block, "if", "cond:has-else", 5);
       (Else_block, "else", "form:else", 5);
       (If_block, "if", "cond:plain", 6);
       (If_block, "if", "cond:and+has-else", 7);
       (Else_block, "else", "form:else", 7);
       (If_block, "if", "cond:else-if+has-else", 4);
       (If_block, "if", "cond:else-if+has-else", 4);
       (Let_else_block, "Some", "diverge:continue", 5);
       (For_block, "for", "iter:array-literal", 5);
       (Loop_block, "loop", "form:loop", 6);
       (If_block, "if", "cond:let+and", 7);
       (If_block, "if", "cond:plain", 8);
       (If_block, "if", "cond:else-if+has-else", 4);
       (If_block, "if", "cond:else-if+has-else", 4);
       (If_block, "if", "cond:else-if+let+has-else", 4);
       (If_block, "if", "cond:else-if+has-else", 4);
       (If_block, "if", "cond:else-if+has-else", 4);
       (If_block, "if", "cond:else-if", 4);
       (If_block, "if", "cond:negated", 5);
       (If_block, "if", "cond:matches+and", 1);
       (If_block, "if", "cond:let+and", 0);
       (If_block, "if", "cond:let", 0);
       (Let_else_block, "array", "diverge:anyhow::bail", 1);
       (Match_block, "mode", "arms:3", 1);
       (For_block, "for", "iter:array-literal", 1)];

    (* cli/tests/debug_clear_memories.rs *)
    hblk "cli/tests/debug_clear_memories.rs" "codex_command" 9 false [];

    (* cli/tests/debug_models.rs *)
    hblk "cli/tests/debug_models.rs" "codex_command" 6 false [];

    (* cli/tests/doctor_enterprise_network.rs *)
    hblk "cli/tests/doctor_enterprise_network.rs" "local_provider" 24 true
      [(For_block, "for", "iter:array-literal", 0)];
    hblk "cli/tests/doctor_enterprise_network.rs" "local_command" 46 false
      [(For_block, "for", "iter:array-literal", 0)];
    hblk "cli/tests/doctor_enterprise_network.rs" "doctor_report" 454 false
      [];

    (* cli/tests/doctor_path_safety.rs *)
    hblk "cli/tests/doctor_path_safety.rs" "new" 36 false
      [(Plain_block, "block", "ctx:stmt", 0);
       (If_block, "if", "cond:plain", 0);
       (For_block, "for", "iter:array-literal", 0);
       (Plain_block, "block", "ctx:nested", 1)];
    hblk "cli/tests/doctor_path_safety.rs" "command" 118 false [];

    (* cli/tests/exec_server.rs *)
    hblk "cli/tests/exec_server.rs" "codex_command" 64 false [];
    hblk "cli/tests/exec_server.rs" "assert_pat_registry_reload" 219 true
      [(If_block, "if", "cond:matches+negated", 0);
       (Match_block, "change", "arms:3", 1);
       (If_block, "if", "cond:matches", 1);
       (If_block, "if", "cond:matches+has-else", 1);
       (Else_block, "else", "form:else", 1);
       (Match_block, "change", "arms:2", 0);
       (If_block, "if", "cond:matches+has-else", 0);
       (Else_block, "else", "form:else", 0);
       (Closure_block, "_", "form:closure+typed+move", 0);
       (Match_block, "change", "arms:3", 1)];
    hblk "cli/tests/exec_server.rs" "accept_parent_lifetime_websocket" 1041 true
      [];
    hblk "cli/tests/exec_server.rs" "registered_parent_lifetime_executor_public_key" 1054 true
      [];
    hblk "cli/tests/exec_server.rs" "proxy_parent_lifetime_relay" 1069 true
      [(Loop_block, "loop", "form:loop", 0);
       (Macro_block, "select", "form:macro", 1);
       (Arm_block, "select", "parent:macro", 2);
       (Let_else_block, "Some", "diverge:break", 3);
       (Arm_block, "select", "parent:macro", 2);
       (Let_else_block, "Some", "diverge:break", 3)];
    hblk "cli/tests/exec_server.rs" "send_json_line" 1241 true [];
    hblk "cli/tests/exec_server.rs" "wait_for_response" 1300 true
      [(Loop_block, "loop", "form:loop", 0);
       (If_block, "if", "cond:plain", 1);
       (If_block, "if", "cond:plain", 1)];
    hblk "cli/tests/exec_server.rs" "assert_metric_point" 1320 false
      [(Closure_block, "metric", "form:closure", 0);
       (Closure_block, "point", "form:closure", 0);
       (Closure_block, "expected_key", "form:closure+tuple", 1);
       (Closure_block, "actual", "form:closure", 2)];

    (* cli/tests/features.rs *)
    hblk "cli/tests/features.rs" "codex_command" 22 false [];

    (* cli/tests/login.rs *)
    hblk "cli/tests/login.rs" "codex_command" 33 false [];
    hblk "cli/tests/login.rs" "workload_identity_command" 39 false [];
    hblk "cli/tests/login.rs" "write_file_auth_config" 51 false [];
    hblk "cli/tests/login.rs" "read_auth_json" 59 false [];

    (* cli/tests/marketplace_add.rs *)
    hblk "cli/tests/marketplace_add.rs" "codex_command" 11 false [];
    hblk "cli/tests/marketplace_add.rs" "write_marketplace_source" 17 false
      [];

    (* cli/tests/marketplace_remove.rs *)
    hblk "cli/tests/marketplace_remove.rs" "codex_command" 12 false [];
    hblk "cli/tests/marketplace_remove.rs" "configured_marketplace_update" 18 false
      [];
    hblk "cli/tests/marketplace_remove.rs" "write_installed_marketplace" 27 false
      [];

    (* cli/tests/marketplace_upgrade.rs *)
    hblk "cli/tests/marketplace_upgrade.rs" "codex_command" 10 false [];

    (* cli/tests/mcp_add_remove.rs *)
    hblk "cli/tests/mcp_add_remove.rs" "codex_command" 17 false [];

    (* cli/tests/mcp_list.rs *)
    hblk "cli/tests/mcp_list.rs" "codex_command" 32 false [];
    hblk "cli/tests/mcp_list.rs" "configure_http_oauth_server" 38 true [];

    (* cli/tests/mcp_login.rs *)
    hblk "cli/tests/mcp_login.rs" "new" 41 true [];
    hblk "cli/tests/mcp_login.rs" "with_scopes" 45 true
      [(If_block, "if", "cond:has-else", 0);
       (Else_block, "else", "form:else", 0)];
    hblk "cli/tests/mcp_login.rs" "mount_oauth" 75 true
      [(If_block, "if", "cond:has-else", 1);
       (Else_block, "else", "form:else", 1);
       (Closure_block, "request", "form:closure+typed+move", 0)];
    hblk "cli/tests/mcp_login.rs" "mount_resource_metadata" 112 true
      [(If_block, "if", "cond:let", 0)];
    hblk "cli/tests/mcp_login.rs" "start" 136 true
      [(Match_block, "await", "arms:2", 0);
       (Arm_block, "await", "parent:match", 1);
       (If_block, "if", "cond:let", 2)];
    hblk "cli/tests/mcp_login.rs" "read_authorization_url" 173 true
      [(Async_block, "async", "form:async", 0);
       (Loop_block, "loop", "form:loop", 1);
       (If_block, "if", "cond:plain", 2);
       (If_block, "if", "cond:plain", 2)];
    hblk "cli/tests/mcp_login.rs" "callback" 201 false [];
    hblk "cli/tests/mcp_login.rs" "finish" 212 true
      [(Async_block, "async", "form:async", 0)];
    hblk "cli/tests/mcp_login.rs" "assert_no_browser_exchanges_pasted_callback_and_saves_credentials" 332 true
      [(If_block, "if", "cond:let", 0);
       (Macro_block, "allow_duplicates", "form:macro", 0);
       (If_block, "if", "cond:let", 0)];

    (* cli/tests/plugin_cli.rs *)
    hblk "cli/tests/plugin_cli.rs" "marketplace_list_row" 38 false [];
    hblk "cli/tests/plugin_cli.rs" "codex_command" 46 false [];
    hblk "cli/tests/plugin_cli.rs" "codex_command_in" 53 false [];
    hblk "cli/tests/plugin_cli.rs" "configured_local_marketplace" 59 false
      [];
    hblk "cli/tests/plugin_cli.rs" "write_plugins_enabled_config" 68 false
      [];
    hblk "cli/tests/plugin_cli.rs" "write_marketplace_source_with_manifest" 78 false
      [];
    hblk "cli/tests/plugin_cli.rs" "write_marketplace_source" 99 false [];
    hblk "cli/tests/plugin_cli.rs" "write_marketplace_source_with_explicit_empty_products" 117 false
      [];
    hblk "cli/tests/plugin_cli.rs" "setup_local_marketplace" 138 false [];
    hblk "cli/tests/plugin_cli.rs" "setup_unconfigured_local_marketplace" 152 false
      [];
    hblk "cli/tests/plugin_cli.rs" "setup_local_marketplace_with_explicit_empty_products" 160 false
      [];
    hblk "cli/tests/plugin_cli.rs" "setup_configured_marketplace_without_manifest" 174 false
      [];
    hblk "cli/tests/plugin_cli.rs" "setup_configured_marketplace_with_malformed_manifest" 187 false
      [];
    hblk "cli/tests/plugin_cli.rs" "setup_local_marketplace_with_implicit_system_roots" 209 false
      [];
    hblk "cli/tests/plugin_cli.rs" "setup_custom_marketplace_under_implicit_system_root" 244 false
      [];
    hblk "cli/tests/plugin_cli.rs" "remove_installed_plugin_config" 264 false
      [(For_block, "for", "iter:call", 0);
       (If_block, "if", "cond:plain", 1);
       (If_block, "if", "cond:and", 1);
       (If_block, "if", "cond:negated", 1)];
    hblk "cli/tests/plugin_cli.rs" "setup_configured_local_marketplace_with_missing_source" 288 false
      [];
    hblk "cli/tests/plugin_cli.rs" "setup_configured_local_marketplace_with_invalid_name" 302 false
      [];
    hblk "cli/tests/plugin_cli.rs" "assert_configured_marketplace_snapshot_failure" 317 false
      [];
    hblk "cli/tests/plugin_cli.rs" "assert_marketplace_failure" 332 false
      [];
    hblk "cli/tests/plugin_cli.rs" "assert_plugin_list_succeeds_when_stdout_closes_early" 654 true
      [(Closure_block, "index", "form:closure", 0)];
    hblk "cli/tests/plugin_cli.rs" "sample_remote_plugin_bundle" 1194 false
      [(For_block, "for", "iter:array-literal", 0)];
    hblk "cli/tests/plugin_cli.rs" "new" 1222 true [];
    hblk "cli/tests/plugin_cli.rs" "write_local_curated_marketplace" 1262 false
      [];
    hblk "cli/tests/plugin_cli.rs" "run" 1295 true [];
    hblk "cli/tests/plugin_cli.rs" "success" 1309 true [];
    hblk "cli/tests/plugin_cli.rs" "expected_remote_installation" 1320 false
      [];

    (* cli/tests/queue.rs *)
    hblk "cli/tests/queue.rs" "socket_test_home" 31 false [];
    hblk "cli/tests/queue.rs" "respond_to_queue_request" 40 true
      [(Match_block, "response", "arms:3", 0);
       (If_block, "if", "cond:matches", 0);
       (For_block, "for", "iter:array-literal", 1)];
    hblk "cli/tests/queue.rs" "run_remote_queue_command" 225 true
      [(Async_block, "async", "form:async+move", 0);
       (If_block, "if", "cond:has-else", 0);
       (Else_block, "else", "form:else", 0)];
    hblk "cli/tests/queue.rs" "wait_for_socket" 273 true
      [(Async_block, "async", "form:async", 0);
       (While_block, "while", "cond:negated", 1)];
    hblk "cli/tests/queue.rs" "assert_queue_rejects_daemon_bypass" 991 true
      [(Async_block, "async", "form:async+move", 0);
       (While_block, "while", "cond:let", 1);
       (For_block, "for", "iter:path", 0)];

    (* cli/tests/rollout_trace.rs *)
    hblk "cli/tests/rollout_trace.rs" "reduce_with_recording_binary" 333 true
      [];

    (* cli/tests/sandbox_cloud_config.rs *)
    hblk "cli/tests/sandbox_cloud_config.rs" "run_cloud_sandbox" 253 true
      [(Closure_block, "cmd", "form:closure", 0);
       (Let_else_block, "Some", "diverge:return", 0);
       (If_block, "if", "cond:plain", 0)];
    hblk "cli/tests/sandbox_cloud_config.rs" "run_cloud_sandbox_command" 271 true
      [(If_block, "if", "cond:or", 0)];

    (* cli/tests/sandbox_network_proxy.rs *)
    hblk "cli/tests/sandbox_network_proxy.rs" "sandbox_unavailable" 18 false
      [(If_block, "if", "cond:or", 0);
       (If_block, "if", "cond:plain", 0);
       (If_block, "if", "cond:plain", 1)];

    (* cli/tests/sandbox_tty.rs *)
    hblk "cli/tests/sandbox_tty.rs" "run_probe" 93 true
      [(Async_block, "async", "form:async", 0);
       (While_block, "while", "cond:let", 1);
       (If_block, "if", "cond:negated+and", 2)];

    (* cli/tests/shared_sandbox_launcher.rs *)
    hblk "cli/tests/shared_sandbox_launcher.rs" "sandbox_available" 29 false
      [(If_block, "if", "cond:negated+and", 0)];
    hblk "cli/tests/shared_sandbox_launcher.rs" "sandbox_available" 46 false
      [(If_block, "if", "cond:negated+and+or", 0)];
    hblk "cli/tests/shared_sandbox_launcher.rs" "spawn_launcher" 95 false
      [];
    hblk "cli/tests/shared_sandbox_launcher.rs" "start_launcher" 111 true
      [];
    hblk "cli/tests/shared_sandbox_launcher.rs" "next_event" 120 true [];
    hblk "cli/tests/shared_sandbox_launcher.rs" "stop_launcher" 160 true [];

    (* cli/tests/update.rs *)
    hblk "cli/tests/update.rs" "codex_command" 6 false [];

    (* cli/tests/worktree.rs *)
    hblk "cli/tests/worktree.rs" "git" 20 false [];
    hblk "cli/tests/worktree.rs" "feed" 44 false
      [(For_block, "for", "iter:name", 0);
       (If_block, "if", "cond:has-else", 1);
       (If_block, "if", "cond:else-if+has-else", 1);
       (Else_block, "else", "form:else", 1);
       (While_block, "while", "cond:negated+and", 2)];
    hblk "cli/tests/worktree.rs" "rejected_start" 77 true
      [(Async_block, "async", "form:async", 0);
       (Loop_block, "loop", "form:loop", 1);
       (Macro_block, "select", "form:macro", 2);
       (Arm_block, "select", "parent:macro", 3);
       (Let_else_block, "Some", "diverge:anyhow::ensure", 4);
       (If_block, "if", "cond:negated", 4);
       (If_block, "if", "cond:matches+negated", 0);
       (If_block, "if", "cond:plain", 0)];
    hblk "cli/tests/worktree.rs" "worktree_start_and_fork" 151 true
      [(For_block, "for", "iter:array-literal", 0);
       (For_block, "for", "iter:array-literal", 0);
       (Impl_block, "Drop", "form:impl", 0);
       (If_block, "if", "cond:has-else", 0);
       (If_block, "if", "cond:cfg+has-else", 1);
       (Else_block, "else", "form:else", 1);
       (Else_block, "else", "form:else", 0);
       (For_block, "for", "iter:array-literal", 0);
       (If_block, "if", "cond:plain", 1);
       (Closure_block, "request", "form:closure+typed+move", 1);
       (Closure_block, "request", "form:closure+typed+move", 1);
       (Closure_block, "empty", "form:closure", 2);
       (Closure_block, "path", "form:closure", 3);
       (If_block, "if", "cond:plain", 1);
       (If_block, "if", "cond:and", 1);
       (If_block, "if", "cond:has-else", 1);
       (If_block, "if", "cond:has-else", 2);
       (Else_block, "else", "form:else", 2);
       (Else_block, "else", "form:else", 1);
       (If_block, "if", "cond:plain", 1);
       (If_block, "if", "cond:plain", 1);
       (If_block, "if", "cond:plain", 1);
       (If_block, "if", "cond:plain", 2);
       (If_block, "if", "cond:and", 1);
       (Async_block, "async", "form:async", 1);
       (Loop_block, "loop", "form:loop", 2);
       (Macro_block, "select", "form:macro", 3);
       (Arm_block, "select", "parent:macro", 4);
       (Closure_block, "input", "form:closure", 5);
       (Closure_block, "item", "form:closure", 6);
       (Closure_block, "content", "form:closure", 7);
       (If_block, "if", "cond:negated", 5);
       (Arm_block, "select", "parent:macro", 4);
       (If_block, "if", "cond:and", 5);
       (If_block, "if", "cond:negated", 5);
       (If_block, "if", "cond:plain", 1);
       (If_block, "if", "cond:let+negated+and+has-else", 1);
       (Async_block, "async", "form:async", 2);
       (Loop_block, "loop", "form:loop", 3);
       (If_block, "if", "cond:plain", 4);
       (Macro_block, "select", "form:macro", 4);
       (Arm_block, "select", "parent:macro", 5);
       (If_block, "if", "cond:negated", 6);
       (Arm_block, "select", "parent:macro", 5);
       (Else_block, "else", "form:else", 1);
       (If_block, "if", "cond:matches+and", 1);
       (Async_block, "async", "form:async", 2);
       (While_block, "while", "cond:negated", 3);
       (If_block, "if", "cond:negated", 4);
       (If_block, "if", "cond:plain", 2);
       (If_block, "if", "cond:plain", 1);
       (For_block, "for", "iter:array-literal", 2);
       (If_block, "if", "cond:has-else", 3);
       (Else_block, "else", "form:else", 3);
       (Async_block, "async", "form:async", 3);
       (Loop_block, "loop", "form:loop", 4);
       (Macro_block, "select", "form:macro", 5);
       (Arm_block, "select", "parent:macro", 6);
       (If_block, "if", "cond:plain", 7);
       (Arm_block, "select", "parent:macro", 6);
       (If_block, "if", "cond:negated", 7);
       (If_block, "if", "cond:plain", 3);
       (If_block, "if", "cond:matches+negated+or", 1);
       (If_block, "if", "cond:matches+and+has-else", 1);
       (If_block, "if", "cond:negated+and+has-else", 2);
       (For_block, "for", "iter:array-literal", 3);
       (Async_block, "async", "form:async", 4);
       (While_block, "while", "cond:negated", 5);
       (Else_block, "else", "form:else", 2);
       (Else_block, "else", "form:else", 1);
       (Async_block, "async", "form:async", 1);
       (While_block, "while", "cond:let", 2);
       (If_block, "if", "cond:has-else", 1);
       (If_block, "if", "cond:plain", 2);
       (Closure_block, "attribute", "form:closure", 2);
       (If_block, "if", "cond:has-else", 2);
       (Else_block, "else", "form:else", 2);
       (If_block, "if", "cond:plain", 2);
       (If_block, "if", "cond:plain", 2);
       (For_block, "for", "iter:name", 2);
       (Closure_block, "attribute", "form:closure", 3);
       (Match_block, "reason", "arms:3", 3);
       (Arm_block, "reason", "parent:match", 4);
       (Arm_block, "reason", "parent:match", 4);
       (Else_block, "else", "form:else", 1);
       (Closure_block, "empty", "form:closure", 1);
       (Closure_block, "empty", "form:closure", 1);
       (Closure_block, "empty", "form:closure", 1);
       (If_block, "if", "cond:plain", 1);
       (If_block, "if", "cond:plain", 1);
       (If_block, "if", "cond:has-else", 1);
       (Else_block, "else", "form:else", 1);
       (Match_block, "mode", "arms:4", 1);
       (If_block, "if", "cond:plain", 1);
       (If_block, "if", "cond:plain", 2);
       (If_block, "if", "cond:plain", 2);
       (Closure_block, "path", "form:closure", 2);
       (If_block, "if", "cond:plain", 2);
       (Closure_block, "path", "form:closure", 0)];
    hblk "cli/tests/worktree.rs" "drop" 279 false [];

    (* exec/tests/event_processor_with_json_output.rs *)
    hblk "exec/tests/event_processor_with_json_output.rs" "final_answer_events" 1596 false
      [];
    hblk "exec/tests/event_processor_with_json_output.rs" "check_streamed_final_message" 1831 false
      [];

    (* exec/tests/suite/approval_policy.rs *)
    hblk "exec/tests/suite/approval_policy.rs" "run_exec_with_config" 7 true
      [];
    hblk "exec/tests/suite/approval_policy.rs" "run_exec_with_auto_review_config" 34 true
      [];

    (* exec/tests/suite/completion_backfill_tests.rs *)
    hblk "exec/tests/suite/completion_backfill_tests.rs" "body_contains" 17 false
      [];

    (* exec/tests/suite/daybreak.rs *)
    hblk "exec/tests/suite/daybreak.rs" "started_thread" 9 false [];
    hblk "exec/tests/suite/daybreak.rs" "configured_daybreak_exec" 225 true
      [];

    (* exec/tests/suite/ephemeral.rs *)
    hblk "exec/tests/suite/ephemeral.rs" "exec_sse_response" 10 false [];
    hblk "exec/tests/suite/ephemeral.rs" "session_rollout_count" 18 false
      [(If_block, "if", "cond:negated", 0)];

    (* exec/tests/suite/resume.rs *)
    hblk "exec/tests/suite/resume.rs" "find_session_file_containing_marker" 20 false
      [(For_block, "for", "iter:path", 0);
       (Match_block, "entry", "arms:2", 1);
       (If_block, "if", "cond:negated", 1);
       (If_block, "if", "cond:negated", 1);
       (Let_else_block, "Ok", "diverge:continue", 1);
       (If_block, "if", "cond:plain", 1);
       (For_block, "for", "iter:name", 1);
       (If_block, "if", "cond:plain", 2);
       (Let_else_block, "Ok", "diverge:continue", 2);
       (If_block, "if", "cond:let+and", 2)];
    hblk "exec/tests/suite/resume.rs" "extract_conversation_id" 68 false [];
    hblk "exec/tests/suite/resume.rs" "last_user_image_count" 80 false
      [(For_block, "for", "iter:call", 0);
       (If_block, "if", "cond:plain", 1);
       (Let_else_block, "Ok", "diverge:continue", 1);
       (If_block, "if", "cond:plain", 1);
       (Let_else_block, "Some", "diverge:continue", 1);
       (If_block, "if", "cond:plain", 1);
       (If_block, "if", "cond:plain", 1);
       (Let_else_block, "Some", "diverge:continue", 1)];
    hblk "exec/tests/suite/resume.rs" "exec_sse_response" 113 false [];
    hblk "exec/tests/suite/resume.rs" "mount_exec_responses" 123 true [];

    (* exec/tests/suite/sandbox.rs *)
    hblk "exec/tests/suite/sandbox.rs" "spawn_command_under_sandbox" 15 true
      [(If_block, "if", "cond:let", 0);
       (Match_block, "stdio_policy", "arms:2", 0);
       (Arm_block, "stdio_policy", "parent:match", 1);
       (Arm_block, "stdio_policy", "parent:match", 1)];
    hblk "exec/tests/suite/sandbox.rs" "linux_sandbox_test_env" 101 true
      [(If_block, "if", "cond:plain", 0)];
    hblk "exec/tests/suite/sandbox.rs" "can_apply_linux_sandbox_policy" 124 true
      [(Let_else_block, "Ok", "diverge:return", 0)];
    hblk "exec/tests/suite/sandbox.rs" "unix_sock_body" 419 false
      [(Unsafe_block, "unsafe", "form:unsafe", 0)];
    hblk "exec/tests/suite/sandbox.rs" "run_code_under_sandbox" 505 true
      [(If_block, "if", "cond:has-else", 0);
       (If_block, "if", "cond:plain", 1);
       (Else_block, "else", "form:else", 0)];

    (* exec/tests/suite/seatbelt.rs *)
    hblk "exec/tests/suite/seatbelt.rs" "workspace_fixture" 122 false [];
    hblk "exec/tests/suite/seatbelt.rs" "permission_profile" 133 false [];
    hblk "exec/tests/suite/seatbelt.rs" "denied_glob_profile" 154 false [];
    hblk "exec/tests/suite/seatbelt.rs" "run_sandboxed_command" 164 true [];
    hblk "exec/tests/suite/seatbelt.rs" "run_path_command" 184 true [];
    hblk "exec/tests/suite/seatbelt.rs" "assert_denied_read" 198 true [];
    hblk "exec/tests/suite/seatbelt.rs" "assert_file_contents" 212 false [];
    hblk "exec/tests/suite/seatbelt.rs" "run_shell_command" 216 true [];
    hblk "exec/tests/suite/seatbelt.rs" "run_after_policy_applied" 236 true
      [(Async_block, "async", "form:async", 0);
       (While_block, "while", "cond:negated", 1)];

    (* exec/tests/suite/server_error_exit.rs *)
    hblk "exec/tests/suite/server_error_exit.rs" "command" 33 false
      [(Match_block, "self", "arms:2", 0)];
    hblk "exec/tests/suite/server_error_exit.rs" "check_sigterm_cleanup" 102 true
      [(Macro_block, "select", "form:macro", 0);
       (Match_block, "pipe", "arms:2", 0)];

    (* exec/tests/suite/worktree.rs *)
    hblk "exec/tests/suite/worktree.rs" "git" 24 false [];
    hblk "exec/tests/suite/worktree.rs" "started_thread" 43 false [];
  ]

let live_helper_block_case_count =
  List.length live_helper_block_cases

let key file name line =
  file ^ "\t" ^ name ^ "\t" ^ string_of_int line

let row_keys =
  List.sort String.compare
    (List.map
       (fun c -> key c.hblk_file c.hblk_name c.hblk_line)
       live_helper_block_cases)

let all_entries =
  List.concat_map (fun c -> c.hblk_entries)
    live_helper_block_cases

let kind_count kind =
  List.length
    (List.filter (fun (k, _, _, _) -> k = kind)
       all_entries)

let kind_cases kind =
  List.length
    (List.filter
       (fun c ->
         List.exists (fun (k, _, _, _) -> k = kind)
           c.hblk_entries)
       live_helper_block_cases)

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
      + if domain_of_file c.hblk_file = domain then
          List.length c.hblk_entries
        else 0)
    0 live_helper_block_cases

let domain_kind_count domain kind =
  List.fold_left
    (fun acc c ->
      acc
      + if domain_of_file c.hblk_file = domain then
          List.length
            (List.filter
               (fun (k, _, _, _) -> k = kind)
               c.hblk_entries)
        else 0)
    0 live_helper_block_cases

let domain_rows domain =
  List.length
    (List.filter
       (fun c -> domain_of_file c.hblk_file = domain)
       live_helper_block_cases)

let domain_cases_with_entries domain =
  List.length
    (List.filter
       (fun c ->
         domain_of_file c.hblk_file = domain
         && c.hblk_entries <> [])
       live_helper_block_cases)

let cases_with_kind_count n =
  List.length
    (List.filter
       (fun c ->
         List.length
           (List.sort_uniq compare
              (List.map (fun (k, _, _, _) -> k)
                 c.hblk_entries))
         = n)
       live_helper_block_cases)

let entries_of_async async_ =
  List.fold_left
    (fun acc c ->
      acc
      + if c.hblk_async = async_ then
          List.length c.hblk_entries
        else 0)
    0 live_helper_block_cases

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
              c.hblk_entries)))
    0 live_helper_block_cases

let depth_count n =
  List.length
    (List.filter (fun (_, _, _, d) -> d = n)
       all_entries)


let live_helper_block_goldens_check () =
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
  let round51_keys =
    List.sort String.compare
      (List.map
         (fun c ->
           let open
             Codex_cli_live_test_helper_pattern_surface
           in
           key c.hpat_file c.hpat_name c.hpat_line)
         Codex_cli_live_test_helper_pattern_surface
         .live_helper_pattern_cases)
  in
  [
    ( "141 helper rows, set equals round-20 Helper_fn \
       registry and round-51 rows",
      live_helper_block_case_count = 141
      && row_keys = registry_keys
      && row_keys = round51_keys );
    ( "row order and async flags agree with round 51, \
       55 async",
      List.length
        (List.filter (fun c -> c.hblk_async)
           live_helper_block_cases)
      = 55
      && List.for_all2
           (fun c d ->
             let open
               Codex_cli_live_test_helper_pattern_surface
             in
             c.hblk_file = d.hpat_file
             && c.hblk_name = d.hpat_name
             && c.hblk_line = d.hpat_line
             && c.hblk_async = d.hpat_async)
           live_helper_block_cases
           Codex_cli_live_test_helper_pattern_surface
           .live_helper_pattern_cases );
    ( "380 entries in 53 helpers, 88 spelling none",
      List.length all_entries = 380
      && List.length
           (List.filter
              (fun c -> c.hblk_entries <> [])
              live_helper_block_cases)
         = 53 );
    ( "async 305 against sync 75 entries, 33 async \
       and 20 sync helpers carrying",
      entries_of_async true = 305
      && entries_of_async false = 75
      && List.length
           (List.filter
              (fun c -> c.hblk_async && c.hblk_entries <> [])
              live_helper_block_cases)
         = 33
      && List.length
           (List.filter
              (fun c ->
                (not c.hblk_async) && c.hblk_entries <> [])
              live_helper_block_cases)
         = 20 );
    ( "329 integration, 34 exec, 11 support, 6 doctor \
       entries",
      domain_entries Integration_helper = 329
      && domain_entries Exec_helper = 34
      && domain_entries Support_helper = 11
      && domain_entries Doctor_helper = 6 );
    ( "95/32/5/9 rows, 34/11/3/5 carrying entries by \
       domain",
      domain_rows Integration_helper = 95
      && domain_rows Exec_helper = 32
      && domain_rows Doctor_helper = 5
      && domain_rows Support_helper = 9
      && domain_cases_with_entries Integration_helper
         = 34
      && domain_cases_with_entries Exec_helper = 11
      && domain_cases_with_entries Doctor_helper = 3
      && domain_cases_with_entries Support_helper
         = 5 );
    ( "39 files define helpers, 21 carry entries",
      distinct
        (List.map (fun c -> c.hblk_file)
           live_helper_block_cases)
      = 39
      && distinct
           (List.map (fun c -> c.hblk_file)
              (List.filter
                 (fun c -> c.hblk_entries <> [])
                 live_helper_block_cases))
         = 21 );
    ( "max 123 entries in one helper, top two hold 222",
      max_entries None = 123
      && List.fold_left
           (fun acc c ->
             acc
             + if
                 c.hblk_name = "daemon_startup"
                 || c.hblk_name = "worktree_start_and_fork"
               then List.length c.hblk_entries
               else 0)
           0 live_helper_block_cases
         = 222 );
    ( "If_block 193 in 34, Else_block 41 in 10, \
       else-if 33, has-else 74",
      kind_count If_block = 193
      && kind_cases If_block = 34
      && kind_count Else_block = 41
      && kind_cases Else_block = 10
      && kind_detail_contains_count If_block "else-if"
         = 33
      && kind_detail_contains_count If_block "has-else"
         = 74 );
    ( "if flags plain 61, and 34, negated 23, let 18, \
       matches 16, or 12, cfg 6",
      kind_detail_count If_block "cond:plain" = 61
      && kind_detail_contains_count If_block "and" = 34
      && kind_detail_contains_count If_block "negated"
         = 23
      && kind_detail_contains_count If_block "let" = 18
      && kind_detail_contains_count If_block "matches"
         = 16
      && kind_detail_contains_count If_block "or" = 12
      && kind_detail_contains_count If_block "cfg" = 6 );
    ( "For_block 25 in 14, array-literal 17, doctor 3; \
       While_block 9, Loop_block 10",
      kind_count For_block = 25
      && kind_cases For_block = 14
      && kind_detail_count For_block "iter:array-literal"
         = 17
      && domain_kind_count Doctor_helper For_block = 3
      && kind_count While_block = 9
      && kind_count Loop_block = 10 );
    ( "Match_block 15 in 10, arms 2/3/4 as 8/5/2, \
       Arm_block 16, macro parent 10, match parent 6",
      kind_count Match_block = 15
      && kind_cases Match_block = 10
      && kind_detail_count Match_block "arms:2" = 8
      && kind_detail_count Match_block "arms:3" = 5
      && kind_detail_count Match_block "arms:4" = 2
      && kind_count Arm_block = 16
      && kind_detail_count Arm_block "parent:macro" = 10
      && kind_detail_count Arm_block "parent:match" = 6 );
    ( "Let_else_block 14 in 8: Some 9, Ok 4, array 1, \
       diverge continue 6",
      kind_count Let_else_block = 14
      && kind_cases Let_else_block = 8
      && kind_subject_count Let_else_block "Some" = 9
      && kind_subject_count Let_else_block "Ok" = 4
      && kind_subject_count Let_else_block "array" = 1
      && kind_detail_count Let_else_block
           "diverge:continue"
         = 6 );
    ( "Closure_block 25 in 8, all integration, empty 4, \
       typed 5, move 4",
      kind_count Closure_block = 25
      && kind_cases Closure_block = 8
      && domain_kind_count Integration_helper
           Closure_block
         = 25
      && kind_subject_count Closure_block "empty" = 4
      && kind_detail_contains_count Closure_block "typed"
         = 5
      && kind_detail_contains_count Closure_block "move"
         = 4 );
    ( "Async_block 17 in 11, Macro_block 8 select 7, \
       Plain_block 4, Unsafe_block 2, Impl_block 1",
      kind_count Async_block = 17
      && kind_cases Async_block = 11
      && kind_count Macro_block = 8
      && kind_subject_count Macro_block "select" = 7
      && kind_count Plain_block = 4
      && kind_count Unsafe_block = 2
      && kind_count Impl_block = 1
      && kind_subject_count Impl_block "Drop" = 1 );
    ( "one kind 23 helpers, two 10, three 12, four 4, \
       five 1, six 1, eleven 2, empty 88",
      cases_with_kind_count 1 = 23
      && cases_with_kind_count 2 = 10
      && cases_with_kind_count 3 = 12
      && cases_with_kind_count 4 = 4
      && cases_with_kind_count 5 = 1
      && cases_with_kind_count 6 = 1
      && cases_with_kind_count 11 = 2
      && cases_with_kind_count 14 = 0
      && cases_with_kind_count 0 = 88 );
    ( "42 distinct subjects, if 193 the mode, else 41, \
       21 singletons",
      distinct (List.map (fun (_, s, _, _) -> s)
                  all_entries)
      = 42
      && subject_count "if" = 193
      && subject_count "else" = 41
      && List.length
           (List.filter (fun (_, n) -> n = 1)
              subject_counts)
         = 21 );
    ( "62 distinct details, cond:plain 61 the mode, \
       form:else 41",
      distinct (List.map (fun (_, _, d, _) -> d)
                  all_entries)
      = 62
      && detail_count "cond:plain" = 61
      && detail_count "form:else" = 41 );
    ( "brace depth 0/1/2/3/4/5/6/7/8 as \
       120/117/54/23/33/20/6/6/1",
      depth_count 0 = 120
      && depth_count 1 = 117
      && depth_count 2 = 54
      && depth_count 3 = 23
      && depth_count 4 = 33
      && depth_count 5 = 20
      && depth_count 6 = 6
      && depth_count 7 = 6
      && depth_count 8 = 1 );
    ( "recheck rounds 36/51: if+else+let-else blocks \
       248, arms parented 16, closures 25",
      kind_count If_block + kind_count Else_block
      + kind_count Let_else_block
      = 248
      && kind_count Arm_block = 16
      && kind_count Closure_block = 25 );
  ]

